import 'package:flutter/material.dart';

class WorkoutSessionModel {
  final String id;
  final String title;
  final String description;
  final String muscleGroup;
  final DateTime date;
  final int startTimeMinutes; // Store as minutes from midnight
  final int durationMinutes;
  final int calories;
  final String intensity;
  final List<Map<String, dynamic>> completedExercises; // New field for History

  WorkoutSessionModel({
    required this.id,
    required this.title,
    required this.description,
    required this.muscleGroup,
    required this.date,
    required this.startTimeMinutes,
    required this.durationMinutes,
    required this.calories,
    required this.intensity,
    this.completedExercises = const [],
  });

  TimeOfDay get startTime => TimeOfDay(hour: startTimeMinutes ~/ 60, minute: startTimeMinutes % 60);
  Duration get duration => Duration(minutes: durationMinutes);

  // JSON Serialization
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'muscleGroup': muscleGroup,
    'date': date.toIso8601String(),
    'startTimeMinutes': startTimeMinutes,
    'durationMinutes': durationMinutes,
    'calories': calories,
    'intensity': intensity,
    'completedExercises': completedExercises,
  };

  factory WorkoutSessionModel.fromJson(Map<String, dynamic> json) {
    return WorkoutSessionModel(
      id: json['id'],
      title: json['title'],
      description: json['description'] ?? '',
      muscleGroup: json['muscleGroup'],
      date: DateTime.parse(json['date']),
      startTimeMinutes: json['startTimeMinutes'],
      durationMinutes: json['durationMinutes'],
      calories: json['calories'],
      intensity: json['intensity'] ?? 'High',
      completedExercises: json['completedExercises'] != null 
          ? List<Map<String, dynamic>>.from(json['completedExercises']) 
          : [],
    );
  }
}
