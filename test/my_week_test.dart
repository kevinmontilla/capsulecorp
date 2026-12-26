import 'package:capsule_corp_training/core/services/exercise_catalog.dart';
import 'package:capsule_corp_training/core/services/storage_service.dart';
import 'package:capsule_corp_training/data/models/exercise_model.dart';
import 'package:capsule_corp_training/data/models/routine_model.dart';
import 'package:capsule_corp_training/data/models/workout_session_model.dart';
import 'package:capsule_corp_training/data/my_week.dart';
import 'package:capsule_corp_training/data/repository/agenda_repository.dart';
import 'package:capsule_corp_training/data/repository/exercise_repository.dart';
import 'package:capsule_corp_training/data/repository/workout_repository.dart';
import 'package:capsule_corp_training/presentation/screens/agenda_view.dart';
import 'package:capsule_corp_training/presentation/screens/workout_session_screen.dart';
import 'package:capsule_corp_training/presentation/widgets/exercise_progress.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'rewards_test.dart' show seed;
import 'screens_test.dart' show show;

Future<void> _settle(WidgetTester t) async {
  for (int i = 0; i < 5; i++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

const _time = TimeOfDay(hour: 18, minute: 0);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Con la fuente real; la de pruebas es más ancha y da falsos desbordes.
  setUpAll(() async {
    final roboto = FontLoader('Roboto');
    for (final w in ['Regular', 'Medium', 'Bold', 'Black', 'Italic', 'BlackItalic']) {
      roboto.addFont(rootBundle.load('assets/fonts/Roboto-$w.ttf'));
    }
    await roboto.load();
  });

  test('las repeticiones se escriben como número, rango o al fallo', () {
    final ex = RoutineExercise(id: 'a', exerciseId: 'a', name: 'a', type: 'reps', targetSets: 4);
    expect(ex.withReps('8-12').goal, '4 series de 8-12');
    expect(ex.withReps('8 a 12').repsText, '8-12');
    expect(ex.withReps('10').goal, '4 series de 10');
    expect(ex.withReps('Al fallo').goal, '4 series al fallo');
    expect(ex.withReps('').goal, '4 series');
    final back = RoutineExercise.fromJson(ex.withReps('8-12').toJson());
    expect((back.targetReps, back.targetRepsMax, back.toFailure), (8, 12, false));
    // Las rutinas guardadas antes no traen los campos nuevos.
    final old = RoutineExercise.fromJson({'id': 'a', 'type': 'reps', 'targetReps': 10});
    expect(old.repsText, '10');
  });

  test('la semana usa ejercicios reales, con sus series y descanso', () async {
    await ExerciseCatalog.load();
    final week = myWeek(_time);
    expect([for (final r in week) r.repeatDays.single], [1, 2, 3, 4, 5]);
    expect([for (final r in week) r.exercises.length], [7, 5, 6, 6, 11]);
    expect([for (final r in week) r.exercises.fold(0, (n, e) => n + e.targetSets)],
        [25, 17, 20, 21, 35]);
    for (final r in week) {
      expect(r.restSeconds, 180);
      expect(RoutineModel.fromJson(r.toJson()).restSeconds, 180);
      for (final e in r.exercises) {
        expect(ExerciseCatalog.byId(e.exerciseId), isNotNull, reason: e.id);
        expect(e.name, isNotEmpty);
        expect(e.repsText, isNotEmpty);
      }
    }
  });

  testWidgets('se carga desde la agenda una sola vez', (t) async {
    await seed([]);
    AgendaRepository.clearCache();
    await initializeDateFormatting('es');
    await t.runAsync(ExerciseCatalog.load);
    await show(t, const Scaffold(body: AgendaView()));
    await t.tap(find.text('Misión'));
    await _settle(t);
    await t.tap(find.text('Cargar mi rutina semanal'));
    await _settle(t);
    await t.tap(find.text('Cargar'));
    await _settle(t);
    // El catálogo se cargó fuera del reloj simulado.
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
    await _settle(t);
    expect(AgendaRepository().getAllRoutines().length, 5);
    await t.tap(find.text('Misión'));
    await _settle(t);
    expect(find.text('Cargar mi rutina semanal'), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('la sesión enseña el objetivo, descansa 3 minutos y recuerda el peso', (t) async {
    await seed([]);
    await t.runAsync(ExerciseCatalog.load);
    ExerciseRepository().clearCache();
    await WorkoutRepository().saveSession(WorkoutSessionModel.fromJson({
      'id': 's', 'title': 'x', 'muscleGroup': 'PECHO', 'date': '2026-01-05T18:00:00.000',
      'startTimeMinutes': 1080, 'durationMinutes': 60, 'calories': 0,
      'completedExercises': [
        {
          'exerciseId': '0025', 'name': 'x', 'type': 'reps', 'sets': 2, 'value': 1, 'weight': 60,
          'setList': [
            {'r': 11, 'w': 60, 'd': 0},
            {'r': 6, 'w': 62.5, 'd': 0},
          ],
        }
      ],
    }));
    await show(t, WorkoutSessionScreen(routines: [myWeek(_time).first], onCompleted: () {}));
    expect(find.text('Objetivo: 4 series de 8-12'), findsWidgets);
    final fields = find.byType(TextField);
    String at(int i) => t.widget<TextField>(fields.at(i)).controller!.text;
    // Dentro del rango se respeta lo anterior; por debajo se propone el mínimo.
    expect([at(0), at(1), at(2), at(3)], ['60', '11', '62.5', '8']);
    await t.ensureVisible(find.bySemanticsLabel('Serie 1 hecha').first);
    await _settle(t);
    await t.tap(find.bySemanticsLabel('Serie 1 hecha').first);
    await _settle(t);
    expect(find.textContaining(RegExp(r'Descanso 0(3:00|2:5\d)')), findsOneWidget);
    // Ajustarlo aquí no cambia el descanso general.
    await t.tap(find.byTooltip('15 segundos menos'));
    await t.pump();
    expect(StorageService().getInt('rest_seconds'), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('la evolución une sesiones y registros sueltos', (t) async {
    await seed([]);
    Map<String, dynamic> done(double kg, int reps) => {
          'exerciseId': '0025', 'type': 'reps', 'bestWeight': kg, 'bestReps': reps,
          'setList': [{'r': reps, 'w': kg, 'd': 0}],
        };
    for (final (i, kg) in [60.0, 62.5].indexed) {
      await WorkoutRepository().saveSession(WorkoutSessionModel.fromJson({
        'id': '$i', 'title': 'x', 'muscleGroup': 'PECHO', 'date': '2026-02-0${i + 1}T18:00:00.000',
        'startTimeMinutes': 1080, 'durationMinutes': 60, 'calories': 0,
        'completedExercises': [done(kg, 10)],
      }));
    }
    ExerciseLog log(DateTime d) =>
        ExerciseLog(date: d, value: 1, type: 'Weight', sets: 3, reps: 8, weight: 55);
    final ex = ExerciseModel(id: '0025', name: 'Press', muscleGroup: 'PECHO', logs: [
      log(DateTime(2026, 1, 5)),
      log(DateTime(2026, 2, 1, 18)), // El de la propia sesión no se repite.
    ]);
    final (unit, points) = progressSeries(progressOf(ex));
    expect(unit, 'kg');
    expect([for (final p in points) p.$2], [55, 60, 62.5]);

    await show(t, Builder(
        builder: (c) => TextButton(
            onPressed: () => showExerciseProgress(c, ex), child: const Text('ver'))));
    await t.tap(find.text('ver'));
    await _settle(t);
    expect(find.text('Mejor serie: de 55 a 62.5 kg'), findsOneWidget);
    expect(find.text('62.5 kg × 10'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
