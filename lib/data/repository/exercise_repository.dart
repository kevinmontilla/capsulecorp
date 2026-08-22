import 'dart:convert';
import '../../core/services/storage_service.dart';
import '../../data/models/exercise_model.dart';
import '../../core/services/sync_service.dart';

class ExerciseRepository {
  static final ExerciseRepository _instance = ExerciseRepository._internal();
  factory ExerciseRepository() => _instance;
  ExerciseRepository._internal();

  List<ExerciseModel>? _inMemoryCache;

  List<ExerciseModel> getAll() {
    if (_inMemoryCache != null) return _inMemoryCache!;

    final jsonStr = StorageService().getString(StorageService.exerciseKey);
    if (jsonStr == null) {
      _seedData(); 
      _inMemoryCache = _getSeededList();
      return _inMemoryCache!;
    }
    
    try {
      final List<dynamic> decoded = jsonDecode(jsonStr);
      _inMemoryCache = decoded.map((e) => ExerciseModel.fromJson(e)).toList();
      return _inMemoryCache!;
    } catch (e) {
      return [];
    }
  }

  void clearCache() {
    _inMemoryCache = null;
  }

  void saveExercise(ExerciseModel exercise) {
    final current = getAll();
    final index = current.indexWhere((e) => e.id == exercise.id);
    
    if (index != -1) {
      current[index] = exercise;
    } else {
      current.add(exercise);
    }
    
    _inMemoryCache = current;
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
      return [];
  }

  void _seedData() {
    _saveList(_getSeededList());
  }
}
