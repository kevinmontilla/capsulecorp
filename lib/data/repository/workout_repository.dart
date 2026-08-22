import 'dart:convert';
import '../../core/services/storage_service.dart';
import '../../data/models/workout_session_model.dart';
import '../../core/services/sync_service.dart';

class WorkoutRepository {
  static final WorkoutRepository _instance = WorkoutRepository._internal();
  factory WorkoutRepository() => _instance;
  WorkoutRepository._internal();

  List<WorkoutSessionModel>? _inMemoryCache;

  List<WorkoutSessionModel> getAll() {
    if (_inMemoryCache != null) return _inMemoryCache!;
    
    final jsonStr = StorageService().getString(StorageService.sessionKey);
    if (jsonStr == null) return [];
    
    try {
      final List<dynamic> decoded = jsonDecode(jsonStr);
      _inMemoryCache = decoded.map((e) => WorkoutSessionModel.fromJson(e)).toList();
      return _inMemoryCache!;
    } catch (e) {
      return [];
    }
  }

  void clearCache() {
    _inMemoryCache = null;
  }

  List<WorkoutSessionModel> getForDate(DateTime date) {
    // Naively filter for now since JSON is small list for single user
    final all = getAll();
    return all.where((s) => 
      s.date.year == date.year && 
      s.date.month == date.month && 
      s.date.day == date.day
    ).toList();
  }

  Future<void> saveSession(WorkoutSessionModel session) async {
    final all = getAll();
    
    // Check if updating
    final index = all.indexWhere((s) => s.id == session.id);
    if (index != -1) {
      all[index] = session;
    } else {
      all.add(session);
    }
    
    _inMemoryCache = all;
    _saveList(all);
    
    // Phase 3: Cloud Sync
    SyncService().pushSession(session);
  }

  Future<void> deleteSession(String id) async {
    final all = getAll();
    all.removeWhere((s) => s.id == id);
    _inMemoryCache = all;
    _saveList(all);
  }

  void _saveList(List<WorkoutSessionModel> list) {
    final jsonList = list.map((e) => e.toJson()).toList();
    StorageService().setString(StorageService.sessionKey, jsonEncode(jsonList));
  }
}
