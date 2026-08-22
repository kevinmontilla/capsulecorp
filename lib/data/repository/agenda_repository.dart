import 'dart:convert';
import '../models/routine_model.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/sync_service.dart';

class AgendaRepository {
  static const String KEY_ROUTINES = 'routines_v1';
  
  // Singleton caching
  static List<RoutineModel>? _cachedRoutines;

  List<RoutineModel> getAllRoutines() {
    if (_cachedRoutines != null) return _cachedRoutines!;
    
    final jsonStr = StorageService().getString(KEY_ROUTINES);
    if (jsonStr == null) return [];
    
    try {
      final List<dynamic> decoded = jsonDecode(jsonStr);
      _cachedRoutines = decoded.map((e) => RoutineModel.fromJson(e)).toList();
      return _cachedRoutines!;
    } catch (e) {
      return [];
    }
  }



  Future<void> saveRoutine(RoutineModel routine) async {
    final list = getAllRoutines();
    final index = list.indexWhere((r) => r.id == routine.id);
    if (index >= 0) {
      list[index] = routine;
    } else {
      list.add(routine);
    }
    await _persistRoutines(list);
    SyncService().pushRoutine(routine.toJson());
  }

  Future<void> deleteRoutine(String id) async {
    final list = getAllRoutines();
    list.removeWhere((r) => r.id == id);
    await _persistRoutines(list);
    SyncService().deleteRoutine(id);
  }

  Future<void> _persistRoutines(List<RoutineModel> list) async {
    _cachedRoutines = list;
    final jsonStr = jsonEncode(list.map((e) => e.toJson()).toList());
    await StorageService().setString(KEY_ROUTINES, jsonStr);
  }

  static void clearCache() {
    _cachedRoutines = null;
  }
}
