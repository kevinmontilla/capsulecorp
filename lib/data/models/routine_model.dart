import 'package:flutter/material.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/sync_service.dart';
import 'dart:convert';

class RoutineModel {
  final String id;
  final String title;
  final String description;
  final String muscleGroup;
  final TimeOfDay startTime;
  final int durationMinutes;
  final List<int> repeatDays; // 1=Mon, 7=Sun
  final List<RoutineExercise> exercises;

  RoutineModel({
    required this.id,
    required this.title,
    required this.description,
    required this.muscleGroup,
    required this.startTime,
    required this.durationMinutes,
    required this.repeatDays,
    this.exercises = const [],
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
  final int targetReps; // 0 means 'al fallo'
  final int targetDurationSeconds;

  RoutineExercise({
    required this.id,
    required this.exerciseId,
    required this.name,
    this.muscleGroup = 'Mixed',
    required this.type,
    this.targetSets = 0,
    this.targetReps = 0,
    this.targetDurationSeconds = 0,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'exerciseId': exerciseId,
    'name': name,
    'muscleGroup': muscleGroup,
    'type': type,
    'targetSets': targetSets,
    'targetReps': targetReps,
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
      targetDurationSeconds: json['targetDurationSeconds'] ?? 0,
    );
  }
}


