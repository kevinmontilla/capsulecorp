import 'dart:convert';
import 'package:flutter/services.dart';
import '../../models/exercise.dart';

class ExerciseService {
  static final ExerciseService _instance = ExerciseService._internal();
  factory ExerciseService() => _instance;
  ExerciseService._internal();

  List<Exercise>? _cachedExercises;

  Future<List<Exercise>> getExercises() async {
    if (_cachedExercises != null) {
      return _cachedExercises!;
    }
    try {
      final String jsonString = await rootBundle.loadString('assets/data/exercises_es.json');
      final List<dynamic> jsonList = jsonDecode(jsonString);
      _cachedExercises = jsonList.map((e) => Exercise.fromJson(e)).toList();
      return _cachedExercises!;
    } catch (e) {
      print("Error loading exercises: $e");
      return [];
    }
  }

  Future<Exercise?> getExerciseById(String id) async {
    final exercises = await getExercises();
    try {
      return exercises.firstWhere((e) => e.id == id);
    } catch (e) {
      return null;
    }
  }
}
