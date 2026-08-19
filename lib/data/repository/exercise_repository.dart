import 'dart:convert';
import '../../core/services/storage_service.dart';
import '../../data/models/exercise_model.dart';
import '../../core/services/sync_service.dart';

class ExerciseRepository {
  static final ExerciseRepository _instance = ExerciseRepository._internal();
  factory ExerciseRepository() => _instance;
  ExerciseRepository._internal();

  List<ExerciseModel> getAll() {
    final jsonStr = StorageService().getString(StorageService.exerciseKey);
    if (jsonStr == null) {
      _seedData(); 
      return _getSeededList();
    }
    
    try {
      final List<dynamic> decoded = jsonDecode(jsonStr);
      return decoded.map((e) => ExerciseModel.fromJson(e)).toList();
    } catch (e) {
      return [];
    }
  }

  void saveExercise(ExerciseModel exercise) {
    final current = getAll();
    final index = current.indexWhere((e) => e.id == exercise.id);
    
    if (index != -1) {
      current[index] = exercise;
    } else {
      current.add(exercise);
    }
    
    _saveList(current);
    
    // Cloud Sync
    SyncService().pushExercise(exercise);
  }

  void addExercise(String name, String muscleGroup) {
    // Legacy support or convenience
    final newExercise = ExerciseModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      muscleGroup: muscleGroup,
    );
    saveExercise(newExercise);
  }

  void _saveList(List<ExerciseModel> list) {
    final jsonList = list.map((e) => e.toJson()).toList();
    StorageService().setString(StorageService.exerciseKey, jsonEncode(jsonList));
  }

  List<ExerciseModel> _getSeededList() {
      return [
      ExerciseModel(id: '1', name: 'Bench Press', muscleGroup: 'Chest'),
      ExerciseModel(id: '2', name: 'Deadlift', muscleGroup: 'Back'),
      ExerciseModel(id: '3', name: 'Gravity Squats', muscleGroup: 'Legs'),
      ExerciseModel(id: '4', name: 'Overhead Press', muscleGroup: 'Shoulders'),
      ExerciseModel(id: '5', name: 'Hyperbolic Time Curl', muscleGroup: 'Arms'),
    ];
  }

  void _seedData() {
    _saveList(_getSeededList());
  }
}
