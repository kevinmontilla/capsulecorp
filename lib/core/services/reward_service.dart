import 'dart:convert';
import '../logic/power_engine.dart';
import '../logic/rewards.dart';
import '../utils/sync_merger.dart';
import 'gamification_service.dart';
import 'storage_service.dart';

/// Recompensas como un libro de movimientos que solo crece. Funciona sin
/// conexión y dos dispositivos se fusionan uniendo entradas (ver [SyncMerger]).
class RewardService {
  static final RewardService _instance = RewardService._internal();
  factory RewardService() => _instance;
  RewardService._internal();

  static const ledgerKey = 'user_rewards_v1';
  static const companionKey = 'user_companion';
  static const ledKey = 'user_led_accent';

  final _storage = StorageService();
  final _game = GamificationService();

  Map<String, dynamic> _ledger() {
    final raw = _storage.getString(ledgerKey);
    if (raw == null) return {};
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> _add(String id, Map<String, dynamic> entry) async {
    final merged = SyncMerger.ledger(
        jsonEncode({id: {...entry, 'at': DateTime.now().toIso8601String()}}),
        _storage.getString(ledgerKey));
    await _storage.setString(ledgerKey, merged);
  }

  int _sum(String field) => _ledger().values.fold(
      0, (total, e) => total + (((e as Map)[field] as num?)?.toInt() ?? 0));

  int get credits => _game.earnedCredits() + _sum('credits');
  int get shields => _sum('shields');

  Set<String> get owned => {
        companions.first.id,
        ledAccents.first.id,
        'violeta', // Era el de serie: nadie lo pierde.
        for (final e in _ledger().values)
          if ((e as Map)['item'] != null) e['item'] as String,
      };

  Companion get companion {
    final id = _storage.getString(companionKey);
    return companionById(owned.contains(id) ? id : null);
  }

  LedAccent get led {
    final id = _storage.getString(ledKey);
    return ledById(owned.contains(id) ? id : null);
  }

  Future<void> selectCompanion(String id) => _storage.setString(companionKey, id);
  Future<void> selectLed(String id) => _storage.setString(ledKey, id);

  bool isClaimed(String week) => _ledger().containsKey('wish_$week');

  /// Lunes de la semana con ritual disponible. Incluye la anterior, por si la
  /// completaste un domingo por la noche.
  DateTime? pendingWeek([DateTime? now]) {
    final monday = PowerEngine.mondayOf(now ?? DateTime.now());
    for (final m in [DateTime(monday.year, monday.month, monday.day - 7), monday]) {
      if (!isClaimed(PowerEngine.dayKey(m)) &&
          PowerEngine.weekComplete(_game.weekStatuses(m))) {
        return m;
      }
    }
    return null;
  }

  List<Wish> wishes(DateTime monday) => wishesFor(
        week: PowerEngine.dayKey(monday),
        power: _game.report().trained,
        owned: owned,
      );

  Future<bool> claim(DateTime monday, Wish wish) async {
    final week = PowerEngine.dayKey(monday);
    if (isClaimed(week) || !PowerEngine.weekComplete(_game.weekStatuses(monday))) {
      return false;
    }
    await _add('wish_$week', {
      if (wish.kind == RewardKind.credits) 'credits': wish.amount,
      if (wish.kind == RewardKind.shields) 'shields': wish.amount,
      if (wish.itemId != null) 'item': wish.itemId,
    });
    return true;
  }

  Future<bool> buyShield() async {
    if (credits < shieldPrice) return false;
    await _add('buy_shield_${DateTime.now().microsecondsSinceEpoch}',
        {'credits': -shieldPrice, 'shields': 1});
    return true;
  }

  Future<bool> buyLed(String id) async {
    if (credits < ledPrice || owned.contains(id)) return false;
    await _add('buy_led_$id', {'credits': -ledPrice, 'item': id});
    return true;
  }

  /// Si ayer se perdió y había racha, gasta un escudo. Devuelve si lo usó.
  Future<bool> protectStreak([DateTime? clock]) async {
    final now = clock ?? DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final key = PowerEngine.dayKey(yesterday);
    if (shields <= 0 || _game.shieldedDays().contains(key)) return false;
    if (_game.statusOf(yesterday) != 0) return false;
    final before = DateTime(now.year, now.month, now.day - 2, 23, 59);
    // Exige que anteayer contara: streak() perdona el día en curso.
    if (_game.statusOf(before) == 0 || _game.report(at: before).streak == 0) {
      return false;
    }
    await _add('shield_$key', {'shields': -1, 'day': key});
    return true;
  }
}
