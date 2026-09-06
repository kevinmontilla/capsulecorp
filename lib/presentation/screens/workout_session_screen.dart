import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/config/theme/app_colors.dart';
import '../../data/models/routine_model.dart';
import '../../data/models/workout_session_model.dart';
import '../../data/models/exercise_model.dart';
import '../../data/repository/workout_repository.dart';
import '../../data/repository/exercise_repository.dart';
import '../../core/utils/effort_calculator.dart';
import 'catalog_view.dart';
import 'package:intl/intl.dart';

class WorkoutSetData {
  int reps;
  double weight;
  bool isCompleted;
  int durationSeconds;

  WorkoutSetData({
    required this.reps,
    required this.weight,
    this.isCompleted = false,
    this.durationSeconds = 0,
  });
}

class WorkoutActiveExercise {
  final String exerciseId;
  final String name;
  final String type; // 'reps' or 'time'
  final String muscleGroup;
  List<WorkoutSetData> sets;

  WorkoutActiveExercise({
    required this.exerciseId,
    required this.name,
    required this.type,
    required this.muscleGroup,
    required this.sets,
  });
}

class WorkoutSessionScreen extends StatefulWidget {
  final List<RoutineModel> routines;
  final bool isFreeWorkout;
  final VoidCallback onCompleted;

  const WorkoutSessionScreen({
    super.key,
    required this.routines,
    this.isFreeWorkout = false,
    required this.onCompleted,
  });

  @override
  State<WorkoutSessionScreen> createState() => _WorkoutSessionScreenState();
}

class _WorkoutSessionScreenState extends State<WorkoutSessionScreen> {
  List<WorkoutActiveExercise> _exercises = [];
  late DateTime _startTime;
  Timer? _timer;
  int _elapsedSeconds = 0;

  @override
  void initState() {
    super.initState();
    _startTime = DateTime.now();
    _startTimer();
    _initializeExercises();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _elapsedSeconds = DateTime.now().difference(_startTime).inSeconds;
        });
      }
    });
  }

  String _formatDuration(int seconds) {
    int m = seconds ~/ 60;
    int s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  void _initializeExercises() {
    if (widget.routines.isNotEmpty) {
      for (var routine in widget.routines) {
        for (var ex in routine.exercises) {
          List<WorkoutSetData> initialSets = [];
          if (ex.type == 'reps') {
            for (int i = 0; i < ex.targetSets; i++) {
              initialSets.add(WorkoutSetData(reps: ex.targetReps, weight: 0.0));
            }
          } else {
             initialSets.add(WorkoutSetData(reps: 0, weight: 0.0, durationSeconds: ex.targetDurationSeconds));
          }
          
          _exercises.add(WorkoutActiveExercise(
            exerciseId: ex.exerciseId,
            name: ex.name,
            type: ex.type,
            muscleGroup: ex.muscleGroup,
            sets: initialSets.isNotEmpty ? initialSets : [WorkoutSetData(reps: 0, weight: 0)],
          ));
        }
      }
    }
  }

  void _addExercise() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: const Text('SELECCIONAR EJERCICIO', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5, color: AppColors.primary, fontSize: 16)),
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            elevation: 0,
            iconTheme: const IconThemeData(color: AppColors.primary),
            centerTitle: true,
          ),
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: CatalogView(
            isSelectionMode: true,
            onSelect: (ex) {
              Navigator.pop(context);
              setState(() {
                _exercises.add(WorkoutActiveExercise(
                  exerciseId: ex['id'].toString(),
                  name: ex['name'] ?? '',
                  type: 'reps',
                  muscleGroup: ex['muscleGroup'] ?? 'Mixto',
                  sets: [WorkoutSetData(reps: 10, weight: 0.0)],
                ));
              });
            },
          ),
        ),
      ),
    );
  }

  void _finishWorkout() async {
    // 1. Calculate stats
    List<Map<String, dynamic>> completedList = [];
    final exerciseRepo = ExerciseRepository();

    for (var actEx in _exercises) {
      int totalSets = 0;
      int totalReps = 0;
      double totalWeight = 0.0;
      int totalDuration = 0;
      double valueToLog = 0.0;
      
      final completedSets = actEx.sets.where((s) => s.isCompleted).toList();
      if (completedSets.isEmpty) continue;

      if (actEx.type == 'reps') {
        for (var s in completedSets) {
          totalSets++;
          totalReps += s.reps;
          totalWeight += s.weight;
        }
        double avgWeight = totalWeight / totalSets;
        final basePoints = EffortCalculator.getBasePoints(actEx.name);
        valueToLog = (totalReps * (avgWeight + basePoints)).toDouble();

        completedList.add({
          'exerciseId': actEx.exerciseId,
          'name': actEx.name,
          'type': actEx.type,
          'value': valueToLog,
          'sets': totalSets,
          'reps': (totalReps / totalSets).round(), // average reps per set for legacy compatibility
          'weight': avgWeight,
          'durationSeconds': 0,
          'isCompleted': true,
        });
      } else {
        for (var s in completedSets) {
          totalSets++;
          totalDuration += s.durationSeconds;
        }
        valueToLog = totalDuration / 60.0;
        
        completedList.add({
          'exerciseId': actEx.exerciseId,
          'name': actEx.name,
          'type': actEx.type,
          'value': valueToLog,
          'sets': totalSets,
          'reps': 0,
          'weight': 0.0,
          'durationSeconds': totalDuration,
          'isCompleted': true,
        });
      }

      // Update Exercise history
      final targetExercise = exerciseRepo.getAll().where((e) => e.id == actEx.exerciseId).firstOrNull;
      if (targetExercise != null) {
        targetExercise.logs.add(ExerciseLog(
          date: _startTime,
          value: valueToLog,
          type: actEx.type == 'reps' ? 'Weight' : 'Time',
          reps: (totalReps / (totalSets > 0 ? totalSets : 1)).round(),
          sets: totalSets,
          weight: (totalWeight / (totalSets > 0 ? totalSets : 1)),
          durationSeconds: totalDuration,
        ));
        exerciseRepo.saveExercise(targetExercise);
      }
    }

    if (completedList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No hay series completadas.')));
      return;
    }

    final title = widget.routines.map((r) => r.title).join(', ');
    final muscleGroup = widget.routines.map((r) => r.muscleGroup).join(', ');
    int durationMins = _elapsedSeconds ~/ 60;
    if (durationMins == 0) durationMins = 1;
    final calories = durationMins * 8; 

    final session = WorkoutSessionModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title.isEmpty ? 'Entrenamiento Libre' : title,
      description: widget.isFreeWorkout ? 'Entrenamiento libre no planificado' : 'Misión del Día',
      muscleGroup: muscleGroup.isEmpty ? 'Full Body' : muscleGroup,
      date: _startTime,
      startTimeMinutes: _startTime.hour * 60 + _startTime.minute,
      durationMinutes: durationMins, 
      calories: calories,
      intensity: 'High',
      completedExercises: completedList,
    );

    await WorkoutRepository().saveSession(session);
    widget.onCompleted();

    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF070B14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF070B14),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          children: [
            Text(
              widget.isFreeWorkout ? "ENTRENAMIENTO LIBRE" : "CÁMARA DE GRAVEDAD - MISIÓN ACTIVA",
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: AppColors.actionOrange, letterSpacing: 1.8),
            ),
            const SizedBox(height: 2),
            Text(
              _formatDuration(_elapsedSeconds),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: AppColors.crtTextGreen,
                fontFamily: 'monospace',
                shadows: [Shadow(color: AppColors.crtTextGreen, blurRadius: 10)],
              ),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.actionOrange,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              ),
              onPressed: _finishWorkout,
              child: const Text("FINALIZAR", style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.0)),
            ),
          )
        ],
      ),

      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _exercises.length,
              itemBuilder: (context, exIndex) {
                final actEx = _exercises[exIndex];
                
                return Container(
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F261F),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.crtTextGreen.withOpacity(0.45), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.4),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                actEx.name.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.crtTextGreen,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.more_vert, color: Colors.grey),
                              onPressed: () {
                                setState(() { _exercises.removeAt(exIndex); });
                              },
                            )
                          ],
                        ),
                      ),
                      
                      // Table Headers
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Row(
                          children: [
                            const SizedBox(width: 40, child: Text("SET", style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold))),
                            if (actEx.type == 'reps') ...[
                              const Expanded(child: Text("KG", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold))),
                              const Expanded(child: Text("REPS", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold))),
                            ] else ...[
                              const Expanded(child: Text("TIEMPO (s)", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold))),
                            ],
                            const SizedBox(width: 50, child: Icon(Icons.check, color: Colors.grey, size: 16)),
                          ],
                        ),
                      ),
                      
                      // Sets Rows
                      ...List.generate(actEx.sets.length, (setIndex) {
                        final s = actEx.sets[setIndex];
                        return Container(
                          color: s.isCompleted ? AppColors.capsuleGreen.withOpacity(0.1) : (setIndex % 2 == 0 ? Colors.transparent : Colors.white.withOpacity(0.02)),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Row(
                            children: [
                              SizedBox(width: 40, child: Text("${setIndex + 1}", style: TextStyle(color: s.isCompleted ? AppColors.capsuleGreen : Colors.white, fontWeight: FontWeight.bold, fontSize: 16))),
                              if (actEx.type == 'reps') ...[
                                Expanded(
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(horizontal: 8),
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: s.isCompleted ? Colors.transparent : Colors.black.withOpacity(0.3),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: TextFormField(
                                      initialValue: s.weight > 0 ? s.weight.toString().replaceAll('.0', '') : '',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: s.isCompleted ? Colors.grey : Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                                      keyboardType: TextInputType.number,
                                      enabled: !s.isCompleted,
                                      decoration: const InputDecoration(border: InputBorder.none, isDense: true, hintText: '-', hintStyle: TextStyle(color: Colors.grey)),
                                      onChanged: (v) => s.weight = double.tryParse(v) ?? 0.0,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(horizontal: 8),
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: s.isCompleted ? Colors.transparent : Colors.black.withOpacity(0.3),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: TextFormField(
                                      initialValue: s.reps > 0 ? s.reps.toString() : '',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: s.isCompleted ? Colors.grey : Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                                      keyboardType: TextInputType.number,
                                      enabled: !s.isCompleted,
                                      decoration: const InputDecoration(border: InputBorder.none, isDense: true, hintText: '-', hintStyle: TextStyle(color: Colors.grey)),
                                      onChanged: (v) => s.reps = int.tryParse(v) ?? 0,
                                    ),
                                  ),
                                ),
                              ] else ...[
                                Expanded(
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(horizontal: 8),
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: s.isCompleted ? Colors.transparent : Colors.black.withOpacity(0.3),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: TextFormField(
                                      initialValue: s.durationSeconds > 0 ? s.durationSeconds.toString() : '',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: s.isCompleted ? Colors.grey : Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                                      keyboardType: TextInputType.number,
                                      enabled: !s.isCompleted,
                                      decoration: const InputDecoration(border: InputBorder.none, isDense: true, hintText: '-', hintStyle: TextStyle(color: Colors.grey)),
                                      onChanged: (v) => s.durationSeconds = int.tryParse(v) ?? 0,
                                    ),
                                  ),
                                ),
                              ],
                              SizedBox(
                                width: 50,
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      s.isCompleted = !s.isCompleted;
                                    });
                                  },
                                  child: Container(
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: s.isCompleted ? AppColors.capsuleGreen : AppColors.primary.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(Icons.check, color: s.isCompleted ? Colors.black : AppColors.primary, size: 20),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      
                      // Add Set Button
                      GestureDetector(
                        onTap: () {
                          setState(() {
                             final lastSet = actEx.sets.isNotEmpty ? actEx.sets.last : null;
                             actEx.sets.add(WorkoutSetData(
                               reps: lastSet?.reps ?? 10, 
                               weight: lastSet?.weight ?? 0.0,
                               durationSeconds: lastSet?.durationSeconds ?? 60
                             ));
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          alignment: Alignment.center,
                          child: const Text("+ AÑADIR SERIE", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.0)),
                        ),
                      )
                    ],
                  ),
                );
              },
            ),
          ),
          
          // Bottom Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16).copyWith(bottom: 32),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary.withOpacity(0.1),
                      foregroundColor: AppColors.primary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      side: BorderSide(color: AppColors.primary.withOpacity(0.3)),
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text("AÑADIR EJERCICIO", style: TextStyle(fontWeight: FontWeight.bold)),
                    onPressed: _addExercise,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
