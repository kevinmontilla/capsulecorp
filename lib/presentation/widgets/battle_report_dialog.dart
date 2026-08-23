import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/config/theme/app_colors.dart';
import '../../data/models/routine_model.dart';
import '../../data/repository/workout_repository.dart';
import '../../data/models/workout_session_model.dart';
import '../../data/repository/exercise_repository.dart';
import '../../data/models/exercise_model.dart';
import '../screens/catalog_view.dart';
import '../../core/utils/effort_calculator.dart';

class BattleReportDialog extends StatefulWidget {
  final DateTime date;
  final List<RoutineModel> routines;
  final bool isFreeWorkout;
  final VoidCallback onCompleted;

  const BattleReportDialog({super.key, required this.date, required this.routines, this.isFreeWorkout = false, required this.onCompleted});

  @override
  State<BattleReportDialog> createState() => _BattleReportDialogState();
}

class _BattleReportDialogState extends State<BattleReportDialog> {
  // Map of exercise ID to whether it was fully completed or not
  final Map<String, bool> _completedMap = {};
  // Map of exercise ID to the actual data logged
  final Map<String, Map<String, String>> _actualData = {};
  
  final List<RoutineExercise> _localExercises = [];
  final TextEditingController _durationController = TextEditingController();

  @override
  void dispose() {
    _durationController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    for (final r in widget.routines) {
      _localExercises.addAll(r.exercises);
    }
    for (final e in _localExercises) {
      _completedMap[e.id] = true; // default to true
    }
  }

  void _addExercise() {
     showModalBottomSheet(
       context: context,
       isScrollControlled: true,
       backgroundColor: const Color(0xFF1E1E1E),
       shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
       builder: (ctx) => FractionallySizedBox(
         heightFactor: 0.9,
         child: ClipRRect(
           borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
           child: CatalogView(
             isSelectionMode: true,
             onSelect: (ex) {
               Navigator.pop(ctx);
               setState(() {
                 final newEx = RoutineExercise(
                   id: DateTime.now().millisecondsSinceEpoch.toString(),
                   exerciseId: ex['id']?.toString() ?? '',
                   name: ex['name'] ?? 'Desconocido',
                   type: 'reps',
                   targetSets: 3,
                   targetReps: 10,
                   targetDurationSeconds: 0,
                 );
                 _localExercises.add(newEx);
                 _completedMap[newEx.id] = true;
               });
             },
           ),
         ),
       ),
     );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Theme.of(context).cardColor,
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(widget.isFreeWorkout ? 'ENTRENAMIENTO LIBRE' : 'REPORTE DE BATALLA', style: const TextStyle(fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, fontSize: 18))),
          const _RestTimerWidget(),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_localExercises.isEmpty)
               const Text('Día completado o no hay ejercicios registrados.')
            else
               Flexible(
                 child: ListView.builder(
                   shrinkWrap: true,
                   itemCount: _localExercises.length,
                   itemBuilder: (context, index) {
                     final ex = _localExercises[index];
                     final isCompleted = _completedMap[ex.id] ?? true;
                     
                     return Container(
                       margin: const EdgeInsets.only(bottom: 8),
                       padding: const EdgeInsets.all(8),
                       decoration: BoxDecoration(
                         color: Theme.of(context).dividerColor.withOpacity(0.1),
                         borderRadius: BorderRadius.circular(8),
                       ),
                       child: Column(
                         crossAxisAlignment: CrossAxisAlignment.start,
                         children: [
                           Row(
                             children: [
                               Expanded(child: Text(ex.name, style: const TextStyle(fontWeight: FontWeight.bold))),
                               Checkbox(
                                 value: isCompleted,
                                 activeColor: AppColors.capsuleGreen,
                                 onChanged: (v) {
                                   setState(() => _completedMap[ex.id] = v ?? false);
                                 },
                               ),
                             ],
                            ),
                            // Always show inputs so users can log actual weight/reps
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: ex.type == 'reps' ? Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      onChanged: (v) { _actualData[ex.id] ??= {}; _actualData[ex.id]!['sets'] = v; },
                                      decoration: const InputDecoration(hintText: 'Series', hintStyle: TextStyle(fontSize: 12), isDense: true),
                                      keyboardType: TextInputType.number,
                                    ),
                                  ),
                                   const SizedBox(width: 8),
                                   Expanded(
                                     child: TextField(
                                       onChanged: (v) { _actualData[ex.id] ??= {}; _actualData[ex.id]!['reps'] = v; },
                                       decoration: const InputDecoration(hintText: 'Reps', hintStyle: TextStyle(fontSize: 12), isDense: true),
                                       keyboardType: TextInputType.number,
                                     ),
                                   ),
                                   const SizedBox(width: 8),
                                   Expanded(
                                     child: TextField(
                                       onChanged: (v) { _actualData[ex.id] ??= {}; _actualData[ex.id]!['weight'] = v; },
                                       decoration: const InputDecoration(hintText: 'Peso (kg)', hintStyle: TextStyle(fontSize: 12), isDense: true),
                                       keyboardType: TextInputType.number,
                                     ),
                                   ),
                                 ],
                               ) : TextField(
                                 onChanged: (v) { _actualData[ex.id] ??= {}; _actualData[ex.id]!['duration'] = v; },
                                 decoration: const InputDecoration(hintText: '¿Cuánto tiempo lograste? (min)', hintStyle: TextStyle(fontSize: 12), isDense: true),
                                 keyboardType: TextInputType.number,
                               ),
                             ),
                         ],
                       ),
                     );
                   },
                 ),
               ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: _addExercise,
              icon: const Icon(Icons.add, color: AppColors.primary),
              label: const Text('AÑADIR EJERCICIO', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.timer, color: Colors.grey, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('DURACIÓN TOTAL (MINUTOS):', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                      const Text('(Opcional. Se calcula si se deja en blanco)', style: TextStyle(fontSize: 9, color: Colors.grey)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 80,
                  child: TextField(
                    controller: _durationController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: widget.isFreeWorkout ? 'Ej: 45' : 'Auto',
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
             Navigator.pop(context);
          },
          child: const Text('CANCELAR', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.capsuleGreen),
          onPressed: () async {
             if (_localExercises.isEmpty) {
               widget.onCompleted();
               Navigator.pop(context);
               return;
             }

             final workoutRepo = WorkoutRepository();
             final exerciseRepo = ExerciseRepository();

             List<Map<String, dynamic>> completedList = [];

             for (final ex in _localExercises) {
               final isCompleted = _completedMap[ex.id] ?? true;
               final data = _actualData[ex.id] ?? {};
               
               double valueToLog = 0;
               int sets = ex.targetSets;
               int reps = ex.targetReps;
               double weight = 0.0;
               int durationSecs = ex.targetDurationSeconds;

               if (data.isNotEmpty) {
                  if (ex.type == 'reps') {
                    sets = int.tryParse(data['sets'] ?? sets.toString()) ?? sets;
                    reps = int.tryParse(data['reps'] ?? reps.toString()) ?? reps;
                    weight = double.tryParse(data['weight'] ?? '0') ?? 0.0;
                    final basePoints = EffortCalculator.getBasePoints(ex.name);
                    valueToLog = (sets * reps * (weight + basePoints)).toDouble();
                  } else {
                    double durationMins = double.tryParse(data['duration'] ?? (durationSecs / 60).toString()) ?? (durationSecs / 60.0);
                    durationSecs = (durationMins * 60).toInt();
                    valueToLog = durationMins;
                  }
               } else if (isCompleted && !widget.isFreeWorkout) {
                  if (ex.type == 'reps') {
                    final basePoints = EffortCalculator.getBasePoints(ex.name);
                    valueToLog = (ex.targetSets * ex.targetReps * (weight + basePoints)).toDouble();
                  } else {
                    valueToLog = ex.targetDurationSeconds.toDouble() / 60;
                  }
               }

               if (valueToLog > 0 || (sets > 0 && reps > 0)) {
                 completedList.add({
                    'exerciseId': ex.exerciseId,
                    'name': ex.name,
                    'type': ex.type,
                    'value': valueToLog,
                    'sets': sets,
                    'reps': reps,
                    'weight': weight,
                    'durationSeconds': durationSecs,
                    'isCompleted': isCompleted,
                 });

                 final allExs = exerciseRepo.getAll();
                 ExerciseModel? targetExercise;
                 try {
                   targetExercise = allExs.firstWhere((e) => e.name == ex.name);
                 } catch (_) {
                   targetExercise = ExerciseModel(
                     id: DateTime.now().millisecondsSinceEpoch.toString() + ex.id,
                     name: ex.name,
                     muscleGroup: ex.muscleGroup, 
                     logs: []
                   );
                 }

                 targetExercise.logs.add(ExerciseLog(
                   date: widget.date,
                   value: valueToLog,
                   type: ex.type == 'reps' ? 'Weight' : 'Time',
                   sets: sets,
                   reps: reps,
                   weight: weight,
                   durationSeconds: durationSecs,
                 ));
                 
                 exerciseRepo.saveExercise(targetExercise);
               }
             }

             // Create a WorkoutSessionModel
             final title = widget.routines.map((r) => r.title).join(', ');
             final muscleGroup = widget.routines.map((r) => r.muscleGroup).join(', ');
             int totalDuration = widget.routines.fold(0, (sum, r) => sum + r.durationMinutes);
             
             // Override duration if user manually typed one
             int manualDuration = int.tryParse(_durationController.text) ?? 0;
             if (manualDuration > 0) {
               totalDuration = manualDuration;
             } else if (totalDuration == 0) {
               totalDuration = 45; // Default if nothing is set
             }
             
             final calories = totalDuration * 8; // Estimate

             final session = WorkoutSessionModel(
               id: DateTime.now().millisecondsSinceEpoch.toString(),
               title: title.isEmpty ? 'Entrenamiento Libre' : title,
               description: widget.isFreeWorkout ? 'Entrenamiento libre no planificado' : 'Reporte de Batalla',
               muscleGroup: muscleGroup.isEmpty ? 'Full Body' : muscleGroup,
               date: widget.date,
               startTimeMinutes: widget.date.hour * 60 + widget.date.minute,
               durationMinutes: totalDuration, 
               calories: calories,
               intensity: 'High',
               completedExercises: completedList,
             );
             await workoutRepo.saveSession(session);

             widget.onCompleted();
             if (context.mounted) {
               Navigator.pop(context);
             }
          },
          child: const Text('GUARDAR REPORTE', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}




class _RestTimerWidget extends StatefulWidget {
  const _RestTimerWidget();

  @override
  State<_RestTimerWidget> createState() => _RestTimerWidgetState();
}

class _RestTimerWidgetState extends State<_RestTimerWidget> {
  int _secondsLeft = 0;
  Timer? _timer;

  void _startTimer(int seconds) {
    _timer?.cancel();
    setState(() {
      _secondsLeft = seconds;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
         timer.cancel();
         return;
      }
      setState(() {
        if (_secondsLeft > 0) {
          _secondsLeft--;
        } else {
          timer.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _showTimerOptions() {
    showMenu(
      context: context,
      position: const RelativeRect.fromLTRB(100, 100, 0, 0),
      color: Theme.of(context).cardColor,
      items: [
        PopupMenuItem(value: 30, child: Text('30 Segundos', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color))),
        PopupMenuItem(value: 60, child: Text('60 Segundos', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color))),
        PopupMenuItem(value: 90, child: Text('90 Segundos', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color))),
        PopupMenuItem(value: 120, child: Text('2 Minutos', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color))),
        PopupMenuItem(value: 180, child: Text('3 Minutos', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color))),
        PopupMenuItem(value: 300, child: Text('5 Minutos', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color))),
        if (_secondsLeft > 0)
          const PopupMenuItem(value: 0, child: Text('Cancelar Timer', style: TextStyle(color: Colors.red))),
      ],
    ).then((val) {
       if (val != null) {
          if (val == 0) {
             _timer?.cancel();
             setState(() => _secondsLeft = 0);
          } else {
             _startTimer(val);
          }
       }
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasTimer = _secondsLeft > 0;
    
    return InkWell(
      onTap: _showTimerOptions,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: hasTimer ? AppColors.capsuleGreen.withOpacity(0.2) : Colors.transparent,
          border: Border.all(color: hasTimer ? AppColors.capsuleGreen : Colors.grey),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.timer, color: hasTimer ? AppColors.capsuleGreen : Colors.grey, size: 16),
            if (hasTimer) ...[
               const SizedBox(width: 4),
               Text(
                 '${(_secondsLeft ~/ 60).toString().padLeft(2, '0')}:${(_secondsLeft % 60).toString().padLeft(2, '0')}',
                 style: const TextStyle(color: AppColors.capsuleGreen, fontWeight: FontWeight.bold, fontSize: 12),
               )
            ]
          ],
        ),
      ),
    );
  }
}
