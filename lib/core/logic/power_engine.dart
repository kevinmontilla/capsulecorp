import 'dart:math' as math;
import '../../data/models/workout_session_model.dart';

/// Resultado del cálculo de poder en una fecha.
class PowerReport {
  final double sessions;
  final double effort;
  final double time;
  final double records;
  final double streakBonus;
  final double physical;
  final int streak;

  /// 1.0 = en plena forma. Baja con la inactividad, nunca de [PowerEngine.minForm].
  final double form;

  const PowerReport({
    required this.sessions,
    required this.effort,
    required this.time,
    required this.records,
    required this.streakBonus,
    required this.physical,
    required this.streak,
    required this.form,
  });

  /// Lo que has construido entrenando. No baja al descansar: es lo que
  /// desbloquea recompensas.
  double get trained => sessions + effort + time + records + physical;
  double get raw => trained + streakBonus;
  double get total => raw * form;
}

class SessionScore {
  final double base;
  final double effort;
  final double time;
  final int records;
  final int credits;

  const SessionScore({
    required this.base,
    required this.effort,
    required this.time,
    required this.records,
    required this.credits,
  });

  double get recordPoints => records * PowerEngine.pointsPerRecord;
  double get total => base + effort + time + recordPoints;
}

/// Cálculo de poder. Funciones puras: no lee almacenamiento ni reloj.
class PowerEngine {
  static const double pointsPerSession = 100;
  static const double maxEffort = 200;
  static const double pointsPerRecord = 25;
  static const int maxRecordsPerSession = 3;
  static const double streakPerDay = 50;
  static const int maxStreakDays = 30;
  static const double maxPhysical = 300;
  static const int graceDays = 3;
  static const double minForm = 0.7;
  static const int maxRestInARow = 2;
  static const int minTrainedDaysPerWeek = 3;

  static DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

  static String dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static DateTime mondayOf(DateTime d) =>
      DateTime(d.year, d.month, d.day - (d.weekday - 1));

  static String weekKey(DateTime d) => dayKey(mondayOf(d));

  /// Días naturales entre dos fechas, sin que el cambio de hora lo descuadre.
  static int daysBetween(DateTime a, DateTime b) =>
      DateTime.utc(b.year, b.month, b.day)
          .difference(DateTime.utc(a.year, a.month, a.day))
          .inDays;

  /// Fuerza máxima estimada (fórmula de Epley) de un ejercicio registrado.
  static double strengthOf(Map<String, dynamic> ex) {
    // Las sesiones antiguas solo guardaban la media de las series.
    final weight = ((ex['bestWeight'] ?? ex['weight']) as num?)?.toDouble() ?? 0;
    final reps = ((ex['bestReps'] ?? ex['reps']) as num?)?.toDouble() ?? 0;
    if (ex['type'] != 'reps' || reps <= 0) return 0;
    return weight > 0 ? weight * (1 + reps / 30) : reps;
  }

  /// Puntúa cada sesión por id. El orden cronológico decide los récords.
  static Map<String, SessionScore> scoreAll(List<WorkoutSessionModel> input) {
    final sessions = [...input]..sort((a, b) => a.date.compareTo(b.date));
    final best = <String, double>{};
    final perDay = <String, int>{};
    final out = <String, SessionScore>{};

    for (final s in sessions) {
      final key = dayKey(s.date);
      final nth = perDay[key] = (perDay[key] ?? 0) + 1;
      // La 2ª sesión del día vale la mitad y desde la 3ª no suma, para que
      // no compense partir un entrenamiento en trozos.
      final factor = nth == 1 ? 1.0 : (nth == 2 ? 0.5 : 0.0);

      double volume = 0;
      int records = 0;
      for (final ex in s.completedExercises) {
        if (ex['type'] == 'reps') {
          volume += (ex['value'] as num?)?.toDouble() ?? 0;
        }
        // Peso corporal y con lastre se comparan por separado.
        final loaded = ((ex['weight'] as num?)?.toDouble() ?? 0) > 0;
        final id = '${ex['exerciseId'] ?? ex['name']}|$loaded';
        final strength = strengthOf(ex);
        final previous = best[id];
        if (strength > 0) {
          if (previous != null && strength > previous + 0.01) records++;
          best[id] = math.max(previous ?? 0, strength);
        }
      }

      final minutes = s.durationMinutes.clamp(0, 120);
      out[s.id] = SessionScore(
        base: pointsPerSession * factor,
        effort: math.min(maxEffort, math.sqrt(math.max(0, volume))) * factor,
        time: minutes / 2 * factor,
        records: factor == 0 ? 0 : math.min(records, maxRecordsPerSession),
        credits: nth == 1 ? 20 + math.min(s.durationMinutes, 60) ~/ 3 : 0,
      );
    }
    return out;
  }

  /// Racha hasta [now]. El descanso la mantiene, con un máximo de
  /// [maxRestInARow] días seguidos. Un día con escudo la conserva sin sumar.
  static int streak({
    required Set<String> trained,
    required Set<String> rest,
    required Set<String> shielded,
    required DateTime now,
  }) {
    int count = 0;
    int restRun = 0;
    for (int i = 0; i < 3650; i++) {
      final key = dayKey(DateTime(now.year, now.month, now.day - i));
      if (trained.contains(key)) {
        restRun = 0;
        count++;
      } else if (rest.contains(key)) {
        restRun++;
        if (restRun > maxRestInARow) break;
        count++;
      } else if (shielded.contains(key)) {
        restRun = 0;
      } else if (i > 0) {
        break; // Hoy todavía puede completarse; ayer ya no.
      }
    }
    return count;
  }

  static PowerReport report({
    required List<WorkoutSessionModel> sessions,
    required Set<String> restDays,
    required Set<String> shieldedDays,
    required List<DateTime> weightLogs,
    required DateTime at,
  }) {
    final past = sessions.where((s) => !s.date.isAfter(at)).toList();
    final scores = scoreAll(past).values;
    final trainedDays = past.map((s) => dayKey(s.date)).toSet();
    final days = streak(
        trained: trainedDays, rest: restDays, shielded: shieldedDays, now: at);

    double form = 1;
    if (past.isNotEmpty) {
      final last = past.map((s) => s.date).reduce((a, b) => a.isAfter(b) ? a : b);
      final idle = daysBetween(last, at) - graceDays;
      if (idle > 0) form = math.max(minForm, 1 - idle * 0.02);
    }

    double sum(double Function(SessionScore) f) =>
        scores.fold(0.0, (total, s) => total + f(s));

    return PowerReport(
      sessions: sum((s) => s.base),
      effort: sum((s) => s.effort),
      time: sum((s) => s.time),
      records: sum((s) => s.recordPoints),
      streakBonus: math.min(days, maxStreakDays) * streakPerDay,
      physical: math.min(
          maxPhysical, weightLogs.where((d) => !d.isAfter(at)).length * 10.0),
      streak: days,
      form: form,
    );
  }

  /// Una semana abre el ritual con los 7 días cubiertos y al menos
  /// [minTrainedDaysPerWeek] de ellos entrenados.
  static bool weekComplete(List<int> statuses) =>
      statuses.length == 7 &&
      statuses.every((s) => s > 0) &&
      statuses.where((s) => s == 1).length >= minTrainedDaysPerWeek;
}
