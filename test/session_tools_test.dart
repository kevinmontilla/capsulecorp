import 'package:capsule_corp_training/core/services/exercise_catalog.dart';
import 'package:capsule_corp_training/data/models/routine_model.dart';
import 'package:capsule_corp_training/data/repository/exercise_repository.dart';
import 'package:capsule_corp_training/data/repository/workout_repository.dart';
import 'package:capsule_corp_training/presentation/screens/workout_session_screen.dart';
import 'package:capsule_corp_training/presentation/widgets/session_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'rewards_test.dart' show seed;
import 'screens_test.dart' show show;

RoutineExercise _ex(String id, {String type = 'reps', String muscle = 'PECHO'}) => RoutineExercise(
    id: id, exerciseId: id, name: id, type: type, muscleGroup: muscle, targetSets: 1, targetReps: 10);

RoutineModel _routine(List<RoutineExercise> list) => RoutineModel(
      id: 'r', title: 'Empuje', description: '', muscleGroup: 'PECHO',
      startTime: const TimeOfDay(hour: 8, minute: 0), durationMinutes: 30, repeatDays: const [1],
      exercises: list,
    );

Future<void> _settle(WidgetTester t) async {
  for (int i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await _settle(t);
  await t.tap(f);
  await _settle(t);
}

Future<void> _start(WidgetTester t, List<RoutineExercise> list) async {
  await seed([]);
  ExerciseRepository().clearCache();
  await show(t, WorkoutSessionScreen(routines: [_routine(list)], onCompleted: () {}));
}

void main() {
  setUpAll(() async {
    final roboto = FontLoader('Roboto');
    for (final w in ['Regular', 'Medium', 'Bold', 'Black', 'Italic', 'BlackItalic']) {
      roboto.addFont(rootBundle.load('assets/fonts/Roboto-$w.ttf'));
    }
    await roboto.load();
  });

  test('el reloj entiende minutos, segundos y horas', () {
    expect(parseClock('12'), 720);
    expect(parseClock('1:30'), 90);
    expect(parseClock('1:02:00'), 3720);
    expect(parseClock(''), 0);
  });

  test('todos los ejercicios tienen nombre español y ninguno se repite', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final all = await ExerciseCatalog.load();
    final names = [for (final e in all) e['nameEs']];
    expect(names, everyElement(isA<String>()));
    expect(names.toSet().length, names.length);
    expect(ExerciseCatalog.nameFor('propio', 'Mi ejercicio'), 'Mi ejercicio');
  });

  testWidgets('el descanso programa el aviso de Android, lo ajusta y lo quita', (t) async {
    final calls = <MethodCall>[];
    const channel = MethodChannel('capsule/rest');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (c) async {
      calls.add(c);
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));

    await _start(t, [_ex('press'), _ex('remo')]);
    expect(calls.single.method, 'keepAwake');
    expect(calls.single.arguments, true);
    await t.enterText(find.byType(TextField).at(0), '60');
    calls.clear();
    await _tap(t, find.bySemanticsLabel('Serie 1 hecha').first);
    expect(calls.map((c) => c.method), ['askPermission', 'schedule']);
    final at = calls.last.arguments as int;
    expect(at, greaterThan(DateTime.now().millisecondsSinceEpoch + 60000));

    await _tap(t, find.byTooltip('15 segundos más'));
    expect(calls.last.arguments, at + 15000);
    await _tap(t, find.text('Saltar'));
    expect(calls.last.method, 'cancel');

    calls.clear();
    await t.pumpWidget(const SizedBox());
    expect(calls.map((c) => c.method), ['keepAwake', 'cancel']);
    expect(calls.first.arguments, false);
  });

  testWidgets('el calentamiento se guarda pero no suma', (t) async {
    await _start(t, [_ex('press')]);
    await t.enterText(find.byType(TextField).at(0), '60');
    await _tap(t, find.byTooltip('Opciones'));
    await _tap(t, find.text('Añadir calentamiento'));
    // La mitad del peso, y no ocupa número de serie.
    expect(t.widget<TextField>(find.byType(TextField).at(0)).controller!.text, '30');
    await _tap(t, find.bySemanticsLabel('Serie 1 hecha'));
    await _tap(t, find.bySemanticsLabel('Serie 2 hecha'));
    await _tap(t, find.text('Terminar'));
    final done = WorkoutRepository().getAll().single.completedExercises.single;
    expect(done['sets'], 1);
    expect(done['weight'], 60);
    expect(done['setList'], hasLength(2));
    final log = ExerciseRepository().getAll().single.logs.single;
    expect([log.sets, log.reps, log.weight], [1, 10, 60]);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('en una superserie solo se descansa al cerrar la ronda', (t) async {
    await _start(t, [_ex('uno'), _ex('dos')]);
    await _tap(t, find.byTooltip('Opciones').first);
    await _tap(t, find.text('Unir con el siguiente'));
    expect(find.text('Superserie'), findsOneWidget);
    await _tap(t, find.bySemanticsLabel('Serie 1 hecha').first);
    expect(find.text('Saltar'), findsNothing);
    await _tap(t, find.bySemanticsLabel('Serie 1 hecha').last);
    expect(find.text('Saltar'), findsOneWidget);
    await _tap(t, find.text('Terminar'));
    final saved = WorkoutRepository().getAll().single.completedExercises;
    expect(saved[0]['superset'], isNotNull);
    expect(saved[0]['superset'], saved[1]['superset']);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('cardio guarda tiempo y distancia; el cronómetro marca la serie', (t) async {
    await _start(t, [_ex('correr', type: 'time', muscle: 'CARDIO')]);
    await t.enterText(find.byType(TextField).at(0), '12:30');
    await t.enterText(find.byType(TextField).at(1), '2,5');
    await _tap(t, find.text('Serie'));
    await _tap(t, find.byTooltip('Cronometrar').last);
    await _tap(t, find.byTooltip('Parar y marcar'));
    await _tap(t, find.bySemanticsLabel('Serie 1 hecha'));
    await _tap(t, find.text('Terminar'));
    final sets = WorkoutRepository().getAll().single.completedExercises.single['setList'] as List;
    expect(sets.first['d'], 750);
    expect(sets.first['k'], 2.5);
    expect(sets.last['d'], lessThan(60));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('editar sustituye lo guardado y borrar lo quita del historial', (t) async {
    await _start(t, [_ex('press')]);
    await t.enterText(find.byType(TextField).at(0), '60');
    await _tap(t, find.bySemanticsLabel('Serie 1 hecha'));
    await _tap(t, find.text('Terminar'));
    await t.pumpWidget(const SizedBox());
    final first = WorkoutRepository().getAll().single;

    await show(t, WorkoutSessionScreen(routines: const [], editing: first, onCompleted: () {}));
    await _tap(t, find.bySemanticsLabel('Serie 1 hecha')); // Se desmarca para cambiarla.
    await t.enterText(find.byType(TextField).at(1), '70');
    await _tap(t, find.bySemanticsLabel('Serie 1 hecha'));
    await _tap(t, find.text('Guardar'));
    final edited = WorkoutRepository().getAll().single;
    expect(edited.id, first.id);
    expect(edited.date, first.date);
    expect(edited.completedExercises.single['weight'], 70);
    expect(ExerciseRepository().getAll().single.logs.single.weight, 70);
    await t.pumpWidget(const SizedBox());

    await show(t, Scaffold(body: Builder(builder: (c) => TextButton(
        onPressed: () => showSessionSheet(c, edited, () {}), child: const Text('abrir')))));
    await _tap(t, find.text('abrir'));
    expect(find.text('70 kg × 10'), findsOneWidget);
    await _tap(t, find.text('Borrar'));
    await _tap(t, find.text('Borrar').last);
    expect(WorkoutRepository().getAll(), isEmpty);
    expect(ExerciseRepository().getAll().single.logs, isEmpty);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('se reordenan los ejercicios arrastrando', (t) async {
    await _start(t, [_ex('uno'), _ex('dos')]);
    final g = await t.startGesture(t.getCenter(find.byTooltip('Arrastra para ordenar').first));
    await t.pump(const Duration(milliseconds: 100));
    for (int i = 0; i < 10; i++) {
      await g.moveBy(const Offset(0, 30));
      await t.pump(const Duration(milliseconds: 50));
    }
    await g.up();
    await _settle(t);
    expect(t.getTopLeft(find.text('Dos')).dy, lessThan(t.getTopLeft(find.text('Uno')).dy));
    await t.pumpWidget(const SizedBox());
  });
}
