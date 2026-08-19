class ExerciseLog {
  final DateTime date;
  final double value; // Weight or Reps count
  final String type; // 'Weight' or 'Reps'

  ExerciseLog({required this.date, required this.value, required this.type});

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'value': value,
    'type': type,
  };

  factory ExerciseLog.fromJson(Map<String, dynamic> json) {
    return ExerciseLog(
      date: DateTime.parse(json['date']),
      value: (json['value'] as num).toDouble(),
      type: json['type'] as String,
    );
  }
}

class ExerciseModel {
  final String id;
  final String name;
  final String muscleGroup;
  final List<ExerciseLog> logs;

  ExerciseModel({
    required this.id,
    required this.name,
    required this.muscleGroup,
    List<ExerciseLog>? logs,
  }) : logs = logs ?? [];

  // JSON Serialization
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'muscleGroup': muscleGroup,
    'logs': logs.map((e) => e.toJson()).toList(),
  };

  factory ExerciseModel.fromJson(Map<String, dynamic> json) {
    var logsList = <ExerciseLog>[];
    if (json['logs'] != null) {
      logsList = (json['logs'] as List).map((e) => ExerciseLog.fromJson(e)).toList();
    }

    return ExerciseModel(
      id: json['id'] as String,
      name: json['name'] as String,
      muscleGroup: json['muscleGroup'] as String,
      logs: logsList,
    );
  }
}
