import 'package:flutter/foundation.dart';
import 'dart:convert';
import '../services/storage_service.dart';
import '../../data/repository/workout_repository.dart';
import '../../data/models/workout_session_model.dart';

class GamificationService {
  static final GamificationService _instance = GamificationService._internal();
  factory GamificationService() => _instance;
  GamificationService._internal();

  final WorkoutRepository _workoutRepo = WorkoutRepository();
  final StorageService _storage = StorageService();

  // --- Core Stats ---

  double getPowerLevel() {
    final now = DateTime.now();
    final sessions = _workoutRepo.getAll();
    double power = 0;
    
    power += sessions.length * 100;
    
    int totalMinutes = sessions.fold(0, (sum, s) => sum + s.durationMinutes);
    power += totalMinutes / 10;

    int streak = getCurrentStreak();
    power += streak * 50;

    // Nutrition bonus (10 power per weight log, max 300)
    final weightLogStr = _storage.getString('weight_log_v1');
    if (weightLogStr != null) {
      try {
        final List<dynamic> weightLogs = jsonDecode(weightLogStr);
        double bonus = weightLogs.length * 10.0;
        if (bonus > 300) bonus = 300;
        power += bonus;
      } catch (_) {}
    }
    
    // Apply Decay
    if (sessions.isNotEmpty) {
      sessions.sort((a, b) => a.date.compareTo(b.date));
      final lastSession = sessions.last;
      final daysSinceLast = now.difference(lastSession.date).inDays;
      if (daysSinceLast > 3) {
        power -= (daysSinceLast - 3) * 50;
      }
    }
    
    return power < 0 ? 0 : power;
  }

  Map<String, double> getPowerBreakdown() {
    final now = DateTime.now();
    final sessions = _workoutRepo.getAll();
    double sessionsPower = sessions.length * 100.0;
    int totalMinutes = sessions.fold(0, (sum, s) => sum + s.durationMinutes);
    double minutesPower = totalMinutes / 10.0;
    double streakPower = getCurrentStreak() * 50.0;
    
    double nutritionPower = 0.0;
    final weightLogStr = _storage.getString('weight_log_v1');
    if (weightLogStr != null) {
      try {
        final List<dynamic> weightLogs = jsonDecode(weightLogStr);
        nutritionPower = weightLogs.length * 10.0;
        if (nutritionPower > 300) nutritionPower = 300;
      } catch (_) {}
    }
    
    double decayPower = 0.0;
    if (sessions.isNotEmpty) {
      sessions.sort((a, b) => a.date.compareTo(b.date));
      final lastSession = sessions.last;
      final daysSinceLast = now.difference(lastSession.date).inDays;
      if (daysSinceLast > 3) {
        decayPower = (daysSinceLast - 3) * 50.0;
      }
    }
    
    return {
      'Sesiones Completadas': sessionsPower,
      'Tiempo Entrenado': minutesPower,
      'Racha Actual': streakPower,
      'Registros Físicos': nutritionPower,
      'Penalización por Inactividad': -decayPower,
    };
  }

  List<Map<String, dynamic>> getPowerEvents() {
    final List<Map<String, dynamic>> events = [];
    final sessions = _workoutRepo.getAll();
    
    for (var s in sessions) {
      events.add({
        'date': s.date,
        'title': 'Entrenamiento Completado',
        'points': 100.0,
      });
      if (s.durationMinutes > 0) {
        events.add({
          'date': s.date.add(const Duration(minutes: 1)),
          'title': 'Tiempo (${s.durationMinutes} min)',
          'points': s.durationMinutes / 10.0,
        });
      }
    }

    final weightLogStr = _storage.getString('weight_log_v1');
    if (weightLogStr != null) {
      try {
        final List<dynamic> weightLogs = jsonDecode(weightLogStr);
        for (var w in weightLogs) {
          events.add({
            'date': DateTime.parse(w['date']),
            'title': 'Registro de Peso',
            'points': 10.0,
          });
        }
      } catch (_) {}
    }

    events.sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
    return events;
  }

  List<double> getPowerLevelHistory() {
    final now = DateTime.now();
    List<double> history = [];
    // Last 6 months
    for (int i = 5; i >= 0; i--) {
      // Last day of that month
      DateTime date = DateTime(now.year, now.month - i + 1, 0, 23, 59, 59); 
      if (date.isAfter(now)) {
        date = now;
      }
      double p = _calculatePowerAt(date);
      history.add(p);
    }
    return history;
  }

  List<double> getPowerLevelHistoryWeekly() {
    final now = DateTime.now();
    List<double> history = [];
    // Last 6 weeks
    for (int i = 5; i >= 0; i--) {
      DateTime date = now.subtract(Duration(days: i * 7));
      if (date.isAfter(now)) {
        date = now;
      }
      double p = _calculatePowerAt(date);
      history.add(p);
    }
    return history;
  }

  double _calculatePowerAt(DateTime targetDate) {
    final sessions = _workoutRepo.getAll().where((s) => s.date.isBefore(targetDate) || s.date.isAtSameMomentAs(targetDate)).toList();
    double power = 0;
    power += sessions.length * 100;
    int totalMinutes = sessions.fold(0, (sum, s) => sum + s.durationMinutes);
    power += totalMinutes / 10;
    
    // Power Decay: Penalize for days of inactivity
    if (sessions.isNotEmpty) {
      sessions.sort((a, b) => a.date.compareTo(b.date));
      final lastSession = sessions.last;
      final daysSinceLast = targetDate.difference(lastSession.date).inDays;
      if (daysSinceLast > 3) {
        // Start decaying after 3 days of rest
        power -= (daysSinceLast - 3) * 50;
      }
    }
    
    return power < 0 ? 0 : power; // Minimum power is 0
  }

  String getPowerLevelTrend() {
    final now = DateTime.now();
    final endOfLastMonth = DateTime(now.year, now.month, 0, 23, 59, 59);
    double lastMonthPower = _calculatePowerAt(endOfLastMonth);
    double currentPower = getPowerLevel(); // includes streak

    if (lastMonthPower == 0) {
       if (currentPower > 0) return "+100%";
       return "0%";
    }
    
    double percent = ((currentPower - lastMonthPower) / lastMonthPower) * 100;
    if (percent >= 0) return "+${percent.toStringAsFixed(0)}%";
    return "${percent.toStringAsFixed(0)}%";
  }

  String getPowerLevelTrendWeekly() {
    final now = DateTime.now();
    final endOfLastWeek = now.subtract(Duration(days: 7));
    double lastWeekPower = _calculatePowerAt(endOfLastWeek);
    double currentPower = getPowerLevel(); 

    if (lastWeekPower == 0) {
       if (currentPower > 0) return "+100%";
       return "0%";
    }
    
    double percent = ((currentPower - lastWeekPower) / lastWeekPower) * 100;
    if (percent >= 0) return "+${percent.toStringAsFixed(0)}%";
    return "${percent.toStringAsFixed(0)}%";
  }

  int getCurrentStreak() {
    int streak = 0;
    final now = DateTime.now();
    
    // Check up to 365 days back
    for (int i = 0; i < 365; i++) {
       final date = now.subtract(Duration(days: i));
       
       // 1. Check WorkoutRepository for sessions
       final hasSession = _workoutRepo.getForDate(date).isNotEmpty;
       
       // 2. Check Storage for explicit Rest Day
       final dayKey = 'day_status_${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
       final isRestDay = _storage.getInt(dayKey) == 2;
       
       if (hasSession || isRestDay) {
         streak++;
       } else {
         // If it's today and no session/rest yet, don't break streak from yesterday.
         if (i == 0) continue;
         
         break; // Streak broken
       }
    }
    return streak;
  }

  double getLatestWeight() {
    final jsonStr = _storage.getString('weight_log_v1');
    if (jsonStr == null) return 0.0;
    try {
      final List<dynamic> decoded = jsonDecode(jsonStr);
      if (decoded.isEmpty) return 0.0;
      
      // Manual sort to be safe
      decoded.sort((a, b) => DateTime.parse(a['date']).compareTo(DateTime.parse(b['date'])));
      
      return decoded.last['weight'].toDouble();
    } catch (_) {
      return 0.0;
    }
  }

  // --- Actions ---

  Future<void> logRestDay() async {
    final now = DateTime.now();
    final todayKey = 'day_status_${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    await _storage.setInt(todayKey, 2);
    // TODO: Persist rest days in a dedicated 'RestRepository' for long-term tracking
  }

  // Check if today has training
  bool hasTrainedToday() {
    final now = DateTime.now();
    return _workoutRepo.getForDate(now).isNotEmpty;
  }
}
