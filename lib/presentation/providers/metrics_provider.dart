import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repository/exercise_repository.dart';

class MetricsData {
  final double forceVolume; 
  final double forceTrend;
  final Map<String, double> muscleDistribution; 

  final double cardioMinutes;
  final double cardioTrend;

  final int workoutDays;
  final double workoutDaysTrend;

  final String favoriteMuscle;
  final int favoriteMuscleCount;

  final double intensityAvg;
  final double intensityTrend;

  MetricsData({
    required this.forceVolume,
    required this.forceTrend,
    required this.muscleDistribution,
    required this.cardioMinutes,
    required this.cardioTrend,
    required this.workoutDays,
    required this.workoutDaysTrend,
    required this.favoriteMuscle,
    required this.favoriteMuscleCount,
    required this.intensityAvg,
    required this.intensityTrend,
  });
}

final metricsProvider = Provider.family<MetricsData, DateTime>((ref, selectedDate) {
  final exercises = ExerciseRepository().getAll();
  
  final currentMonthDate = DateTime(selectedDate.year, selectedDate.month);
  final prevMonthDate = DateTime(selectedDate.year, selectedDate.month - 1);
  
  // Storage variables for current month
  double currForceVol = 0;
  Map<String, double> currMuscleDist = {};
  double currCardioMin = 0;
  Set<String> currWorkoutDays = {};
  Map<String, int> currMuscleCount = {};
  int currWeightLogCount = 0;

  // Storage variables for previous month
  double prevForceVol = 0;
  double prevCardioMin = 0;
  Set<String> prevWorkoutDays = {};
  int prevWeightLogCount = 0;
  double prevIntensitySum = 0;

  for (var ex in exercises) {
    for (var log in ex.logs) {
      final logDate = DateTime(log.date.year, log.date.month);
      final isCurrent = logDate == currentMonthDate;
      final isPrev = logDate == prevMonthDate;
      
      if (!isCurrent && !isPrev) continue;

      final dayString = "${log.date.year}-${log.date.month}-${log.date.day}";
      
      if (isCurrent) currWorkoutDays.add(dayString);
      if (isPrev) prevWorkoutDays.add(dayString);

      if (log.type == 'Weight') {
        if (isCurrent) {
          currForceVol += log.value;
          currWeightLogCount++;
          currMuscleDist[ex.muscleGroup] = (currMuscleDist[ex.muscleGroup] ?? 0) + log.value;
          currMuscleCount[ex.muscleGroup] = (currMuscleCount[ex.muscleGroup] ?? 0) + 1;
        } else if (isPrev) {
          prevForceVol += log.value;
          prevWeightLogCount++;
          prevIntensitySum += log.value;
        }
      } else if (log.type == 'Time' || log.type == 'Cardio') {
        if (isCurrent) {
          currCardioMin += log.value;
        } else if (isPrev) {
          prevCardioMin += log.value;
        }
      }
    }
  }

  // Calculate Force Trend
  double forceTrend = 0;
  if (prevForceVol > 0) {
    forceTrend = ((currForceVol - prevForceVol) / prevForceVol) * 100;
  } else {
    forceTrend = currForceVol > 0 ? 100 : 0;
  }

  // Calculate Cardio Trend
  double cardioTrend = 0;
  if (prevCardioMin > 0) {
    cardioTrend = ((currCardioMin - prevCardioMin) / prevCardioMin) * 100;
  } else {
    cardioTrend = currCardioMin > 0 ? 100 : 0;
  }

  // Calculate Workout Days Trend
  double daysTrend = 0;
  if (prevWorkoutDays.isNotEmpty) {
    daysTrend = ((currWorkoutDays.length - prevWorkoutDays.length) / prevWorkoutDays.length) * 100;
  } else {
    daysTrend = currWorkoutDays.isNotEmpty ? 100 : 0;
  }

  // Favorite Muscle
  String favMuscle = "Ninguno";
  int favCount = 0;
  double maxVol = 0;
  currMuscleDist.forEach((muscle, vol) {
    if (vol > maxVol) {
      maxVol = vol;
      favMuscle = muscle;
      favCount = currMuscleCount[muscle] ?? 0;
    }
  });

  // Intensity
  double currIntensity = currWeightLogCount > 0 ? currForceVol / currWeightLogCount : 0;
  double prevIntensity = prevWeightLogCount > 0 ? prevIntensitySum / prevWeightLogCount : 0;
  double intensityTrend = 0;
  if (prevIntensity > 0) {
    intensityTrend = ((currIntensity - prevIntensity) / prevIntensity) * 100;
  } else {
    intensityTrend = currIntensity > 0 ? 100 : 0;
  }

  return MetricsData(
    forceVolume: currForceVol,
    forceTrend: forceTrend,
    muscleDistribution: currMuscleDist,
    cardioMinutes: currCardioMin,
    cardioTrend: cardioTrend,
    workoutDays: currWorkoutDays.length,
    workoutDaysTrend: daysTrend,
    favoriteMuscle: favMuscle,
    favoriteMuscleCount: favCount,
    intensityAvg: currIntensity,
    intensityTrend: intensityTrend,
  );
});
