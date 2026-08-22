class ExerciseLog {
  final DateTime date;
  final double value; // legacy support (Total weight/reps)
  final String type; // 'Weight', 'Reps', 'Time'
  final int sets;
  final int reps;
  final double weight;
  final int durationSeconds;

  ExerciseLog({
    required this.date, 
    required this.value, 
    required this.type,
    this.sets = 1,
    this.reps = 0,
    this.weight = 0.0,
    this.durationSeconds = 0,
  });

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'value': value,
    'type': type,
    'sets': sets,
    'reps': reps,
    'weight': weight,
    'durationSeconds': durationSeconds,
  };

  factory ExerciseLog.fromJson(Map<String, dynamic> json) {
    return ExerciseLog(
      date: DateTime.parse(json['date']),
      value: (json['value'] as num).toDouble(),
      type: json['type'] as String,
      sets: json['sets'] ?? 1,
      reps: json['reps'] ?? 0,
      weight: (json['weight'] as num?)?.toDouble() ?? 0.0,
      durationSeconds: json['durationSeconds'] ?? 0,
    );
  }
}

class ExerciseModel {
  final String id;
  final String name;
  final String muscleGroup;
  final double difficultyMultiplier;
  final List<ExerciseLog> logs;

  ExerciseModel({
    required this.id,
    required this.name,
    required this.muscleGroup,
    this.difficultyMultiplier = 1.0,
    List<ExerciseLog>? logs,
  }) : logs = logs ?? [];

  // JSON Serialization
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'muscleGroup': muscleGroup,
    'difficultyMultiplier': difficultyMultiplier,
    'logs': logs.map((l) => l.toJson()).toList(),
  };

  factory ExerciseModel.fromJson(Map<String, dynamic> json) {
    return ExerciseModel(
      id: json['id'] as String,
      name: json['name'] as String,
      muscleGroup: json['muscleGroup'] as String,
      difficultyMultiplier: (json['difficultyMultiplier'] as num?)?.toDouble() ?? 1.0,
      logs: (json['logs'] as List?)?.map((l) => ExerciseLog.fromJson(l)).toList() ?? [],
    );
  }
}
