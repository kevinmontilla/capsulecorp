import 'package:flutter/material.dart';
import '../../core/services/storage_service.dart';
import 'dart:convert';

class RoutineModel {
  final String id;
  final String title;
  final String description;
  final String muscleGroup;
  final TimeOfDay startTime;
  final int durationMinutes;
  final List<int> repeatDays; // 1=Mon, 7=Sun

  RoutineModel({
    required this.id,
    required this.title,
    required this.description,
    required this.muscleGroup,
    required this.startTime,
    required this.durationMinutes,
    required this.repeatDays,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'muscleGroup': muscleGroup,
    'startTime': '${startTime.hour}:${startTime.minute}',
    'durationMinutes': durationMinutes,
    'repeatDays': repeatDays,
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
    );
  }
}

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
  }

  Future<void> deleteRoutine(String id) async {
    final list = getAllRoutines();
    list.removeWhere((r) => r.id == id);
    await _persistRoutines(list);
  }

  Future<void> _persistRoutines(List<RoutineModel> list) async {
    _cachedRoutines = list;
    final jsonStr = jsonEncode(list.map((e) => e.toJson()).toList());
    await StorageService().setString(KEY_ROUTINES, jsonStr);
  }
}
