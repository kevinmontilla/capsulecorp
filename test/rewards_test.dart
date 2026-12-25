import 'dart:convert';
import 'package:capsule_corp_training/core/logic/checklist.dart';
import 'package:capsule_corp_training/core/logic/power_engine.dart';
import 'package:capsule_corp_training/core/logic/rewards.dart';
import 'package:capsule_corp_training/core/services/gamification_service.dart';
import 'package:capsule_corp_training/core/services/reward_service.dart';
import 'package:capsule_corp_training/core/services/storage_service.dart';
import 'package:capsule_corp_training/core/utils/sync_merger.dart';
import 'package:capsule_corp_training/data/repository/workout_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'power_engine_test.dart' show session;

Future<void> seed(Iterable<DateTime> days) async {
  SharedPreferences.setMockInitialValues({
    StorageService.sessionKey: jsonEncode([
      for (final d in days) session(PowerEngine.dayKey(d), d).toJson()
    ]),
  });
  await StorageService().init();
  WorkoutRepository().clearCache();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('siempre hay 3 deseos y no cambian al reabrir', () {
    for (final power in [0.0, 600.0, 20000.0]) {
      final owned = {'tolva'};
      final a = wishesFor(week: '2026-03-09', power: power, owned: owned);
      final b = wishesFor(week: '2026-03-09', power: power, owned: owned);
      expect(a.length, 3);
      expect(a.map((w) => w.title), b.map((w) => w.title));
    }
    final all = {...companions.map((c) => c.id), ...ledAccents.map((l) => l.id)};
    expect(wishesFor(week: 'x', power: 99999, owned: all).length, 3);
  });

  test('no se ofrece un compañero por encima de tu poder', () {
    final w = wishesFor(week: 'x', power: 499, owned: {'tolva'});
    expect(w.any((x) => x.kind == RewardKind.companion), isFalse);
  });

  test('una semana completa concede un solo deseo', () async {
    final last = PowerEngine.mondayOf(DateTime.now());
    final monday = DateTime(last.year, last.month, last.day - 7);
    await seed([for (int i = 0; i < 7; i++) DateTime(monday.year, monday.month, monday.day + i, 9)]);
    final r = RewardService();
    expect(r.pendingWeek(), monday);
    final before = r.credits;
    final wish = r.wishes(monday).firstWhere((w) => w.kind == RewardKind.credits);
    expect(await r.claim(monday, wish), isTrue);
    expect(r.credits, before + wish.amount);
    expect(await r.claim(monday, wish), isFalse);
    expect(r.pendingWeek(), isNull);
  });

  test('una semana incompleta no concede nada', () async {
    await seed([DateTime.now()]);
    final monday = PowerEngine.mondayOf(DateTime.now());
    expect(await RewardService().claim(monday, const Wish(RewardKind.credits, amount: 500)), isFalse);
  });

  test('el escudo salva la racha y se gasta una vez', () async {
    final now = DateTime.now();
    await seed([for (int i = 2; i < 12; i++) DateTime(now.year, now.month, now.day - i, 0, 1)]);
    final r = RewardService();
    expect(GamificationService().getCurrentStreak(), 0);
    expect(await r.protectStreak(), isFalse, reason: 'sin escudos');
    expect(await r.buyShield(), isTrue);
    expect(await r.protectStreak(), isTrue);
    expect(await r.protectStreak(), isFalse);
    expect(r.shields, 0);
    expect(GamificationService().getCurrentStreak(), 10);
  });

  test('no se puede comprar sin créditos', () async {
    await seed([]);
    expect(await RewardService().buyShield(), isFalse);
    expect(await RewardService().buyLed('jade'), isFalse);
  });

  test('fusionar dos dispositivos no pierde ni duplica', () {
    final a = jsonEncode({'wish_1': {'credits': 5}, 'x': {'shields': 1}});
    final b = jsonEncode({'wish_1': {'credits': 5}, 'y': {'credits': 2}});
    expect(SyncMerger.ledger(a, b), SyncMerger.ledger(b, a));
    expect((jsonDecode(SyncMerger.ledger(a, b)) as Map).keys, ['wish_1', 'x', 'y']);

    final merged = SyncMerger.exercises([
      {'id': '1', 'logs': [{'date': '2026-01-02', 'type': 'Weight'}]}
    ], [
      {'id': '1', 'logs': [{'date': '2026-01-01', 'type': 'Weight'}]},
      {'id': '2', 'logs': []}
    ]);
    expect(merged.length, 2);
    expect((merged.firstWhere((e) => e['id'] == '1')['logs'] as List).length, 2);
  });

  test('la lista de hábitos se guarda y tolera datos dañados', () {
    const items = [CheckItem(id: '1', label: 'Agua', doneOn: '2026-03-10')];
    expect(ChecklistCodec.decode(ChecklistCodec.encode(items)).single.doneOn, '2026-03-10');
    expect(ChecklistCodec.decode('{roto'), isNotEmpty);
    expect(ChecklistCodec.decode('[]'), isEmpty);
  });
}
