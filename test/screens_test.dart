import 'dart:convert';
import 'package:capsule_corp_training/core/config/theme/app_theme.dart';
import 'package:capsule_corp_training/core/services/reward_service.dart';
import 'package:capsule_corp_training/core/services/storage_service.dart';
import 'package:capsule_corp_training/core/logic/power_engine.dart';
import 'package:capsule_corp_training/data/repository/exercise_repository.dart';
import 'package:capsule_corp_training/data/repository/workout_repository.dart';
import 'package:capsule_corp_training/data/models/routine_model.dart';
import 'package:capsule_corp_training/presentation/screens/hangar_view.dart';
import 'package:capsule_corp_training/presentation/screens/home_screen.dart';
import 'package:capsule_corp_training/presentation/screens/profile_view.dart';
import 'package:capsule_corp_training/presentation/screens/ritual_screen.dart';
import 'package:capsule_corp_training/presentation/screens/workout_session_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'rewards_test.dart' show seed;

Future<void> show(WidgetTester t, Widget w, {bool dark = false}) async {
  t.view.physicalSize = const Size(375, 812);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    child: MaterialApp(
      theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(disableAnimations: true), child: child!),
      home: w,
    ),
  ));
  await t.pump(const Duration(milliseconds: 100));
}

void main() {
  for (final dark in [false, true]) {
    testWidgets('base, hangar y perfil abren sin nube (noche: $dark)', (t) async {
      await seed([DateTime.now()]);
      for (final w in [const HomeScreen(), const HangarView(), const ProfileView()]) {
        await show(t, w, dark: dark);
        expect(t.takeException(), isNull, reason: '$w');
      }
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('el perfil acepta números enteros llegados de la nube', (t) async {
    await seed([DateTime.now()]);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('user_target_weight', 72);
    await prefs.setInt('user_height', 180);
    await show(t, const ProfileView());
    expect(t.takeException(), isNull);
    expect(find.text('72 kg'), findsOneWidget);
    expect(find.text('180 cm'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('el ritual concede el deseo elegido', (t) async {
    final m = PowerEngine.mondayOf(DateTime.now());
    final monday = DateTime(m.year, m.month, m.day - 7);
    await seed([for (int i = 0; i < 7; i++) DateTime(monday.year, monday.month, monday.day + i, 9)]);
    await show(t, RitualScreen(monday: monday));
    await t.tap(find.text('2 escudos de racha'));
    await t.pump();
    await t.tap(find.text('Pedir este deseo'));
    await t.pump(const Duration(milliseconds: 200));
    expect(find.text('Deseo concedido'), findsOneWidget);
    expect(RewardService().shields, 2);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('un ejercicio nuevo entra en el historial al terminar', (t) async {
    await seed([]);
    ExerciseRepository().clearCache();
    final routine = RoutineModel(
      id: 'r', title: 'Empuje', description: '', muscleGroup: 'PECHO',
      startTime: const TimeOfDay(hour: 8, minute: 0), durationMinutes: 30, repeatDays: const [1],
      exercises: [RoutineExercise(id: 'e', exerciseId: 'press', name: 'press', type: 'reps', targetSets: 1, targetReps: 8)],
    );
    await show(t, WorkoutSessionScreen(routines: [routine], onCompleted: () {}));
    await t.enterText(find.byType(TextField).first, '60');
    await t.tap(find.bySemanticsLabel('Serie 1 hecha'));
    await t.pump(const Duration(milliseconds: 300));
    expect(jsonDecode(StorageService().getString(WorkoutSessionScreen.draftKey)!)['title'], 'Empuje');
    await t.tap(find.text('Terminar'));
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Misión completada'), findsOneWidget);
    expect(WorkoutRepository().getAll().single.completedExercises.single['bestWeight'], 60);
    expect(ExerciseRepository().getAll().single.logs.single.weight, 60);
    expect(WorkoutSessionScreen.hasDraft, isFalse);
    await t.pumpWidget(const SizedBox());
  });
}
