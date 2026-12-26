import 'package:flutter/material.dart';

class RoutineModel {
  final String id;
  final String title;
  final String description;
  final String muscleGroup;
  final TimeOfDay startTime;
  final int durationMinutes;
  final List<int> repeatDays; // 1=Mon, 7=Sun
  final List<RoutineExercise> exercises;

  /// Descanso entre series; 0 usa el ajuste general.
  final int restSeconds;

  RoutineModel({
    required this.id,
    required this.title,
    required this.description,
    required this.muscleGroup,
    required this.startTime,
    required this.durationMinutes,
    required this.repeatDays,
    this.exercises = const [],
    this.restSeconds = 0,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'muscleGroup': muscleGroup,
    'startTime': '${startTime.hour}:${startTime.minute}',
    'durationMinutes': durationMinutes,
    'repeatDays': repeatDays,
    'exercises': exercises.map((e) => e.toJson()).toList(),
    'restSeconds': restSeconds,
  };

  factory RoutineModel.fromJson(Map<String, dynamic> json) {
    final t = (json['startTime'] as String).split(':');
    return RoutineModel(
      id: json['id'],
      title: json['title'],
      description: json['description'] ?? '',
      muscleGroup: json['muscleGroup'],
      startTime: TimeOfDay(hour: int.parse(t[0]), minute: int.parse(t[1])),
      durationMinutes: json['durationMinutes'],
      repeatDays: List<int>.from(json['repeatDays']),
      exercises: json['exercises'] != null ? (json['exercises'] as List).map((e) => RoutineExercise.fromJson(e)).toList() : [],
      restSeconds: json['restSeconds'] ?? 0,
    );
  }
}

class RoutineExercise {
  final String id; // Unique ID for this specific instance
  final String exerciseId; // ID from the dataset
  final String name; // Cached name for quick rendering
  final String muscleGroup;
  final String type; // 'reps' or 'time'
  final int targetSets;
  final int targetReps; // 0 = sin fijar

  /// Tope del rango («8-12»); 0 si es un número fijo.
  final int targetRepsMax;
  final bool toFailure;
  final int targetDurationSeconds;

  RoutineExercise({
    required this.id,
    required this.exerciseId,
    required this.name,
    this.muscleGroup = 'Mixed',
    required this.type,
    this.targetSets = 0,
    this.targetReps = 0,
    this.targetRepsMax = 0,
    this.toFailure = false,
    this.targetDurationSeconds = 0,
  });

  RoutineExercise copyWith({
    String? type,
    int? targetSets,
    int? targetReps,
    int? targetRepsMax,
    bool? toFailure,
    int? targetDurationSeconds,
  }) =>
      RoutineExercise(
        id: id,
        exerciseId: exerciseId,
        name: name,
        muscleGroup: muscleGroup,
        type: type ?? this.type,
        targetSets: targetSets ?? this.targetSets,
        targetReps: targetReps ?? this.targetReps,
        targetRepsMax: targetRepsMax ?? this.targetRepsMax,
        toFailure: toFailure ?? this.toFailure,
        targetDurationSeconds: targetDurationSeconds ?? this.targetDurationSeconds,
      );

  /// Repeticiones como se escriben: «10», «8-12», «al fallo» o vacío.
  String get repsText {
    if (toFailure) return 'al fallo';
    if (targetReps <= 0) return '';
    return targetRepsMax > targetReps ? '$targetReps-$targetRepsMax' : '$targetReps';
  }

  /// Entiende lo mismo que muestra [repsText].
  RoutineExercise withReps(String text) {
    final numbers = [
      for (final m in RegExp(r'\d+').allMatches(text)) int.tryParse(m[0]!) ?? 0
    ]..sort();
    return copyWith(
      toFailure: text.toLowerCase().contains('fallo'),
      targetReps: numbers.isEmpty ? 0 : numbers.first,
      targetRepsMax: numbers.length > 1 ? numbers.last : 0,
    );
  }

  /// Objetivo para enseñar en la sesión, o nulo si no hay ninguno.
  String? get goal {
    if (type != 'reps') return null;
    final series = targetSets > 0 ? '$targetSets ${targetSets == 1 ? 'serie' : 'series'}' : '';
    final reps = toFailure || repsText.isEmpty ? repsText : 'de $repsText';
    final text = '$series $reps'.trim();
    return text.isEmpty ? null : text;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'exerciseId': exerciseId,
    'name': name,
    'muscleGroup': muscleGroup,
    'type': type,
    'targetSets': targetSets,
    'targetReps': targetReps,
    'targetRepsMax': targetRepsMax,
    'toFailure': toFailure,
    'targetDurationSeconds': targetDurationSeconds,
  };

  factory RoutineExercise.fromJson(Map<String, dynamic> json) {
    return RoutineExercise(
      id: json['id'] ?? '',
      exerciseId: json['exerciseId'] ?? '',
      name: json['name'] ?? '',
      muscleGroup: json['muscleGroup'] ?? 'Mixed',
      type: json['type'] ?? 'reps',
      targetSets: json['targetSets'] ?? 0,
      targetReps: json['targetReps'] ?? 0,
      targetRepsMax: json['targetRepsMax'] ?? 0,
      toFailure: json['toFailure'] == true,
      targetDurationSeconds: json['targetDurationSeconds'] ?? 0,
    );
  }
}


