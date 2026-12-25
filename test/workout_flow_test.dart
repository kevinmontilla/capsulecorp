import 'package:capsule_corp_training/core/services/exercise_catalog.dart';
import 'package:capsule_corp_training/core/services/storage_service.dart';
import 'package:capsule_corp_training/data/models/routine_model.dart';
import 'package:capsule_corp_training/data/repository/exercise_repository.dart';
import 'package:capsule_corp_training/data/repository/workout_repository.dart';
import 'package:capsule_corp_training/presentation/screens/catalog_view.dart';
import 'package:capsule_corp_training/presentation/screens/workout_session_screen.dart';
import 'package:capsule_corp_training/presentation/widgets/hoi_poi_capsule_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'rewards_test.dart' show seed;
import 'screens_test.dart' show show;

RoutineModel _routine({int sets = 0, int reps = 0}) => RoutineModel(
      id: 'r', title: 'Empuje', description: '', muscleGroup: 'PECHO',
      startTime: const TimeOfDay(hour: 8, minute: 0), durationMinutes: 30, repeatDays: const [1],
      exercises: [
        RoutineExercise(id: 'e', exerciseId: 'press', name: 'press', type: 'reps', targetSets: sets, targetReps: reps)
      ],
    );

// El reloj de la sesión no para nunca, así que pumpAndSettle no vale.
Future<void> _settle(WidgetTester t) async {
  for (int i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

Future<void> _finish(WidgetTester t) async {
  await t.tap(find.text('Terminar'));
  await _settle(t);
}

void main() {
  // Con la fuente real; la de pruebas es mucho más ancha y da falsos desbordes.
  setUpAll(() async {
    final roboto = FontLoader('Roboto');
    for (final w in ['Regular', 'Medium', 'Bold', 'Black', 'Italic', 'BlackItalic']) {
      roboto.addFont(rootBundle.load('assets/fonts/Roboto-$w.ttf'));
    }
    await roboto.load();
  });

  testWidgets('el catálogo salta al final sin construir los 1324 ejercicios', (t) async {
    await seed([]);
    final all = (await t.runAsync(ExerciseCatalog.load))!;
    await show(t, const CatalogView());
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
    await _settle(t);
    final scroll = t
        .widget<ListView>(find.byWidgetPredicate((w) => w is ListView && w.itemExtent != null))
        .controller!
        .position;
    scroll.jumpTo(scroll.maxScrollExtent);
    await t.pump();
    expect(scroll.maxScrollExtent, greaterThan(HoiPoiCapsuleCard.extent * (all.length - 20)));
    expect(find.byType(HoiPoiCapsuleCard, skipOffstage: false).evaluate().length, lessThan(16));
    // Recién llegado aún no se ha pedido ninguna miniatura.
    expect(find.byType(Image, skipOffstage: false), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  test('se busca en español y todos los ejercicios tienen grupo', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final all = await ExerciseCatalog.load();
    List<String> search(String q) => [
          for (final e in all)
            if (ExerciseCatalog.matches(e, ExerciseCatalog.parseQuery(q))) e['name'] as String
        ];
    expect(search('press de banca con barra'), contains('barbell bench press'));
    expect(search('sentadillas'), everyElement(contains('squat')));
    expect(search('sentadillas').length, greaterThan(50));
    expect(search('peso muerto'), contains('barbell deadlift'));
    expect(search('Flexiones'), contains('push up'));
    expect(search('dominadas').length, greaterThan(10));
    expect(search('zzzz'), isEmpty);
    expect(all.where((e) => e['muscleGroup'] == 'MIXTO'), isEmpty);
    expect(ExerciseCatalog.thumbnailOf(all.first), endsWith('/images/0001-2gPfomN.jpg'));
  });

  testWidgets('cada serie se propone con lo hecho la última vez', (t) async {
    await seed([]);
    ExerciseRepository().clearCache();
    await show(t, WorkoutSessionScreen(routines: [_routine(sets: 2)], onCompleted: () {}));
    // Rutina «al fallo» (0 repeticiones): propone 10 y deja marcar.
    final fields = find.byType(TextField);
    expect(t.widget<TextField>(fields.at(1)).controller!.text, '10');
    await t.enterText(fields.at(0), '60');
    await t.enterText(fields.at(2), '57.5');
    await t.enterText(fields.at(3), '8');
    await t.tap(find.bySemanticsLabel('Serie 1 hecha'));
    await t.pump(const Duration(milliseconds: 300));

    // Con series pendientes pregunta antes de terminar.
    await _finish(t);
    expect(find.text('¿Terminar ya?'), findsOneWidget);
    await t.tap(find.text('Seguir'));
    await _settle(t);
    expect(WorkoutRepository().getAll(), isEmpty);

    await t.tap(find.bySemanticsLabel('Serie 2 hecha'));
    await t.pump(const Duration(milliseconds: 300));
    await _finish(t);
    expect(find.text('Misión completada'), findsOneWidget);
    await t.pumpWidget(const SizedBox());

    await show(t, WorkoutSessionScreen(routines: [_routine()], onCompleted: () {}));
    expect([for (final f in t.widgetList<TextField>(find.byType(TextField))) f.controller!.text],
        ['60', '10', '57.5', '8']);
    expect(find.text('Última vez: 60 kg × 10 · 57.5 kg × 8'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('quitar un ejercicio se puede deshacer', (t) async {
    await seed([]);
    await show(t, WorkoutSessionScreen(routines: [_routine()], onCompleted: () {}));
    await t.tap(find.byTooltip('Opciones'));
    await _settle(t);
    await t.tap(find.text('Quitar ejercicio'));
    await _settle(t);
    expect(find.text('Press'), findsNothing);
    await t.tap(find.text('Deshacer'));
    await _settle(t);
    expect(find.text('Press'), findsOneWidget);
    expect(StorageService().getString(WorkoutSessionScreen.draftKey), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
