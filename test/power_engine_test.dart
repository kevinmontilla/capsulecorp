import 'package:capsule_corp_training/core/logic/power_engine.dart';
import 'package:capsule_corp_training/data/models/workout_session_model.dart';
import 'package:flutter_test/flutter_test.dart';

WorkoutSessionModel session(String id, DateTime date,
        {int minutes = 60, double volume = 0, double weight = 0, int reps = 0}) =>
    WorkoutSessionModel(
      id: id, title: id, description: '', muscleGroup: 'x', date: date,
      startTimeMinutes: 0, durationMinutes: minutes, calories: 0, intensity: 'High',
      completedExercises: [
        if (reps > 0)
          {'exerciseId': 'press', 'name': 'press', 'type': 'reps', 'value': volume, 'reps': reps, 'weight': weight}
      ],
    );

PowerReport report(List<WorkoutSessionModel> s, DateTime at, {Set<String> rest = const {}, Set<String> shield = const {}}) =>
    PowerEngine.report(sessions: s, restDays: rest, shieldedDays: shield, weightLogs: const [], at: at);

void main() {
  final day = DateTime(2026, 3, 10, 18);

  test('más volumen da más poder, con tope', () {
    double effort(double v) =>
        PowerEngine.scoreAll([session('a', day, volume: v, weight: 50, reps: 10)])['a']!.effort;
    expect(effort(9000), greaterThan(effort(1000)));
    expect(effort(1e9), PowerEngine.maxEffort);
  });

  test('partir el entrenamiento en trozos no compensa', () {
    final many = [for (int i = 0; i < 6; i++) session('$i', day.add(Duration(minutes: i)), minutes: 10)];
    final scores = PowerEngine.scoreAll(many);
    expect(scores['1']!.base, 50);
    expect(scores['5']!.total, 0);
    expect(scores.values.where((s) => s.credits > 0).length, 1);
  });

  test('solo superar una marca previa cuenta como récord', () {
    final scores = PowerEngine.scoreAll([
      session('a', day, weight: 50, reps: 10),
      session('b', day.add(const Duration(days: 1)), weight: 55, reps: 10),
      session('c', day.add(const Duration(days: 2)), weight: 55, reps: 10),
    ]);
    expect([scores['a']!.records, scores['b']!.records, scores['c']!.records], [0, 1, 0]);
  });

  test('la inactividad baja la forma hasta un suelo, no lo entrenado', () {
    final s = [session('a', day)];
    final now = report(s, day);
    final later = report(s, day.add(const Duration(days: 200)));
    expect(report(s, day.add(const Duration(days: 3))).form, 1);
    expect(later.form, PowerEngine.minForm);
    expect(later.trained, now.trained);
  });

  group('racha', () {
    int streak(List<int> trained, {List<int> rest = const [], List<int> shield = const []}) {
      Set<String> keys(List<int> d) => {for (final x in d) PowerEngine.dayKey(DateTime(2026, 3, 10 - x))};
      return PowerEngine.streak(trained: keys(trained), rest: keys(rest), shielded: keys(shield), now: day);
    }

    test('hoy sin entrenar no la rompe; ayer sí', () {
      expect(streak([1, 2]), 2);
      expect(streak([2, 3]), 0);
    });
    test('el descanso cuenta hasta 2 días seguidos', () {
      expect(streak([2], rest: [0, 1]), 3);
      expect(streak([3], rest: [0, 1, 2]), 2);
    });
    test('el escudo conserva sin sumar', () => expect(streak([0, 2], shield: [1]), 2));
    test('sobrevive al cambio de hora', () {
      final keys = {for (int i = 0; i < 300; i++) PowerEngine.dayKey(DateTime(2026, 11, 20 - i))};
      expect(PowerEngine.streak(trained: keys, rest: {}, shielded: {}, now: DateTime(2026, 11, 20, 0, 30)), 300);
    });
  });

  test('la semana exige 7 días cubiertos y 3 entrenados', () {
    expect(PowerEngine.weekComplete([1, 1, 1, 2, 2, 2, 2]), isTrue);
    expect(PowerEngine.weekComplete([1, 1, 2, 2, 2, 2, 2]), isFalse);
    expect(PowerEngine.weekComplete([1, 1, 1, 1, 1, 1, 0]), isFalse);
  });
}
