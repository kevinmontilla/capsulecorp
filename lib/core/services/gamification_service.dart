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
    // Formula: 
    // Base 500
    // + (Total Sessions * 100)
    // + (Total Minutes / 10)
    // + (Consistency Streak * 50)
    
    final sessions = _workoutRepo.getAll();
    double power = 500;
    
    power += sessions.length * 100;
    
    int totalMinutes = sessions.fold(0, (sum, s) => sum + s.durationMinutes);
    power += totalMinutes / 10;

    int streak = getCurrentStreak();
    power += streak * 50;
    
    // Cap at 9000 initially to allow "It's over 9000!" moment later? 
    // Just kidding, let it grow.
    return power;
  }

  int getCurrentStreak() {
    // Simple logic: Check days back from today
    int streak = 0;
    final now = DateTime.now();
    
    // Check up to 365 days back
    for (int i = 0; i < 365; i++) {
       final date = now.subtract(Duration(days: i));
       final dayOfWeek = date.weekday; // 1-7
       
       // 1. Check if we used the Home Screen buttons (simple status)
       // Note: Current storage uses 'day_status_X' where X is weekday 1-7.
       // This resets every week, so it's not good for long streaks.
       // We need a better persistence for daily logs if we want long streaks.
       // BUT, we can check WorkoutRepository for sessions on that date.
       
       final hasSession = _workoutRepo.getForDate(date).isNotEmpty;
       
       // For "Rest" status, we don't have a repo history yet (only weekly reset status).
       // PHASE 4 ENHANCEMENT: We should probably log "Rest" days permanently too? 
       // For now, let's rely on Workout Sessions for streak.
       
       if (hasSession) {
         streak++;
       } else {
         // Allow 1 day gap? Or strict? 
         // If it's today and no session yet, don't break streak from yesterday.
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
    // For now, we still use the weekly status
    final today = DateTime.now().weekday;
    await _storage.setInt('day_status_$today', 2);
    // TODO: Persist rest days in a dedicated 'RestRepository' for long-term tracking
  }

  // Check if today has training
  bool hasTrainedToday() {
    final now = DateTime.now();
    return _workoutRepo.getForDate(now).isNotEmpty;
  }
}
