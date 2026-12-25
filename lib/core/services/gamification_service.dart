import 'dart:convert';
import '../logic/power_engine.dart';
import '../services/storage_service.dart';
import '../../data/models/workout_session_model.dart';
import '../../data/repository/workout_repository.dart';

/// Lee los datos guardados y delega el cálculo en [PowerEngine].
class GamificationService {
  static final GamificationService _instance = GamificationService._internal();
  factory GamificationService() => _instance;
  GamificationService._internal();

  final WorkoutRepository _workoutRepo = WorkoutRepository();
  final StorageService _storage = StorageService();

  // --- Entradas ---

  Set<String> _restDays() => _storage.keys
      .where((k) => k.startsWith('day_status_') && _storage.getInt(k) == 2)
      .map((k) => k.substring('day_status_'.length))
      .toSet();

  Set<String> shieldedDays() {
    final raw = _storage.getString('user_rewards_v1');
    if (raw == null) return {};
    try {
      return (jsonDecode(raw) as Map)
          .values
          .map((e) => (e as Map)['day'])
          .whereType<String>()
          .toSet();
    } catch (_) {
      return {};
    }
  }

  List<Map<String, dynamic>> _weightLogs() {
    final raw = _storage.getString('weight_log_v1');
    if (raw == null) return [];
    try {
      final logs = (jsonDecode(raw) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      logs.sort((a, b) =>
          DateTime.parse(a['date']).compareTo(DateTime.parse(b['date'])));
      return logs;
    } catch (_) {
      return [];
    }
  }

  // --- Poder ---

  PowerReport report({DateTime? at}) => PowerEngine.report(
        sessions: _workoutRepo.getAll(),
        restDays: _restDays(),
        shieldedDays: shieldedDays(),
        weightLogs:
            _weightLogs().map((w) => DateTime.parse(w['date'])).toList(),
        at: at ?? DateTime.now(),
      );

  double getPowerLevel() => report().total;
  int getCurrentStreak() => report().streak;

  SessionScore? scoreOf(String sessionId) =>
      PowerEngine.scoreAll(_workoutRepo.getAll())[sessionId];

  int earnedCredits() => PowerEngine.scoreAll(_workoutRepo.getAll())
      .values
      .fold(0, (total, s) => total + s.credits);

  Map<String, double> getPowerBreakdown() {
    final r = report();
    return {
      'Sesiones completadas': r.sessions,
      'Esfuerzo (series y kilos)': r.effort,
      'Tiempo entrenado': r.time,
      'Récords personales': r.records,
      'Racha actual': r.streakBonus,
      'Registros físicos': r.physical,
      'Inactividad': r.total - r.raw,
    };
  }

  List<Map<String, dynamic>> getPowerEvents() {
    final sessions = _workoutRepo.getAll();
    final scores = PowerEngine.scoreAll(sessions);
    final events = <Map<String, dynamic>>[
      for (final WorkoutSessionModel s in sessions)
        {
          'date': s.date,
          'title': '${s.title} (${s.durationMinutes} min)',
          'points': scores[s.id]!.total,
        },
      for (final w in _weightLogs())
        {
          'date': DateTime.parse(w['date']),
          'title': 'Registro de Peso',
          'points': 10.0,
        },
    ];
    events.sort((a, b) =>
        (b['date'] as DateTime).compareTo(a['date'] as DateTime));
    return events;
  }

  List<double> getPowerLevelHistory() {
    final now = DateTime.now();
    return [
      for (int i = 5; i >= 0; i--)
        report(
          at: i == 0
              ? now
              : DateTime(now.year, now.month - i + 1, 0, 23, 59, 59),
        ).total,
    ];
  }

  List<double> getPowerLevelHistoryWeekly() {
    final now = DateTime.now();
    return [
      for (int i = 5; i >= 0; i--)
        report(at: DateTime(now.year, now.month, now.day - i * 7, now.hour, now.minute, now.second))
            .total,
    ];
  }

  String _trendSince(DateTime date) {
    final before = report(at: date).total;
    final current = getPowerLevel();
    if (before == 0) return current > 0 ? '+100%' : '0%';
    final percent = (current - before) / before * 100;
    return '${percent >= 0 ? '+' : ''}${percent.toStringAsFixed(0)}%';
  }

  String getPowerLevelTrend() {
    final now = DateTime.now();
    return _trendSince(DateTime(now.year, now.month, 0, 23, 59, 59));
  }

  String getPowerLevelTrendWeekly() {
    final now = DateTime.now();
    return _trendSince(DateTime(now.year, now.month, now.day - 7, now.hour, now.minute));
  }

  double getLatestWeight() {
    final logs = _weightLogs();
    return logs.isEmpty ? 0 : (logs.last['weight'] as num).toDouble();
  }

  // --- Semana ---

  /// 0 = pendiente, 1 = entrenado, 2 = descanso.
  int statusOf(DateTime day) {
    if (_workoutRepo.getForDate(day).isNotEmpty) return 1;
    return _storage.getInt('day_status_${PowerEngine.dayKey(day)}') ?? 0;
  }

  List<int> weekStatuses(DateTime monday) => [
        for (int i = 0; i < 7; i++)
          DateTime(monday.year, monday.month, monday.day + i)
                  .isAfter(DateTime.now())
              ? 0
              : statusOf(DateTime(monday.year, monday.month, monday.day + i)),
      ];

  Future<void> logRestDay() => _storage.setInt(
      'day_status_${PowerEngine.dayKey(DateTime.now())}', 2);

  bool hasTrainedToday() => _workoutRepo.getForDate(DateTime.now()).isNotEmpty;
}
