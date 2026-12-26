import 'package:flutter/material.dart';
import '../core/services/exercise_catalog.dart';
import 'models/routine_model.dart';

/// Prefijo de las misiones de la rutina: volver a cargarla no las duplica.
const myWeekId = 'mi-semana-';

// (ejercicio del catálogo, series, repeticiones)
const _chest = [('0025', 4, '8-12'), ('0314', 4, '8-12'), ('0308', 3, '12-15')];
const _back = [
  ('0652', 4, 'al fallo'), ('0027', 4, '8-12'), ('2330', 3, '10-12'), ('1350', 3, '10-12'),
];
const _legs = [
  ('0043', 4, '8-12'), ('0739', 4, '10-12'), ('0085', 3, '10-12'), ('0585', 3, '12-15'),
  ('0586', 3, '12-15'),
];
const _shoulders = [('1457', 4, '8-12'), ('0334', 3, '12-15'), ('0310', 3, '12-15')];
const _triceps = [
  ('0814', 3, 'al fallo'), ('1723', 3, 'al fallo'), ('0061', 3, '10-12'), ('0201', 3, '10-12'),
];
const _biceps = [('0031', 3, '10-12'), ('0285', 3, '10-12')];

const _days = [
  ('Pecho y espalda', 90, [..._chest, ..._back]),
  ('Piernas', 60, _legs),
  ('Espalda y bíceps', 90, [..._back, ..._biceps]),
  ('Pecho y hombros', 90, [..._chest, ..._shoulders]),
  ('Piernas y brazos', 150, [..._legs, ..._triceps, ..._biceps]),
];

/// La rutina de lunes a viernes, con 3 minutos de descanso. Necesita el
/// catálogo ya cargado para los nombres y los grupos.
List<RoutineModel> myWeek(TimeOfDay time) => [
      for (final (i, (title, minutes, items)) in _days.indexed)
        () {
          final exercises = [
            for (final (id, sets, reps) in items)
              RoutineExercise(
                id: '$myWeekId${i + 1}-$id',
                exerciseId: id,
                name: ExerciseCatalog.nameFor(id, ''),
                muscleGroup: ExerciseCatalog.byId(id)?['muscleGroup'] ?? 'Mixto',
                type: 'reps',
                targetSets: sets,
              ).withReps(reps),
          ];
          final groups = {for (final e in exercises) e.muscleGroup};
          return RoutineModel(
            id: '$myWeekId${i + 1}',
            title: title,
            description: '',
            muscleGroup: groups.length == 1 ? groups.first : 'Mixto',
            startTime: time,
            durationMinutes: minutes,
            repeatDays: [i + 1],
            exercises: exercises,
            restSeconds: 180,
          );
        }(),
    ];
