import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/theme/app_colors.dart';
import '../../data/repository/exercise_repository.dart';
import '../../data/models/exercise_model.dart';
import '../../core/services/gamification_service.dart';
import '../providers/metrics_provider.dart';
import 'weight_tracker_view.dart';

class StatsView extends ConsumerStatefulWidget {
  final Function(int)? onNavigate;
  const StatsView({super.key, this.onNavigate});

  @override
  ConsumerState<StatsView> createState() => _StatsViewState();
}

class _StatsViewState extends ConsumerState<StatsView> {
  // Real Data State
  List<ExerciseModel> _exercises = [];
  
  double _powerLevel = 0;
  List<double> _powerHistory = [];
  String _powerTrend = "0%";
  bool _isWeeklyPower = false;
  
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      _exercises = ExerciseRepository().getAll();
      _powerLevel = GamificationService().getPowerLevel();
      _powerHistory = _isWeeklyPower 
          ? GamificationService().getPowerLevelHistoryWeekly()
          : GamificationService().getPowerLevelHistory();
      _powerTrend = _isWeeklyPower 
          ? GamificationService().getPowerLevelTrendWeekly()
          : GamificationService().getPowerLevelTrend();
    });
  }

  void _addNewRecord(String exerciseName, String? muscleGroup, int sets, int reps, double weight) {
       final repo = ExerciseRepository();
       ExerciseModel? targetExercise;
       
       try {
         targetExercise = repo.getAll().firstWhere((e) => e.name == exerciseName);
       } catch (_) {
         // Create new if not found
         if (muscleGroup != null) {
            final newEx = ExerciseModel(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              name: exerciseName,
              muscleGroup: muscleGroup,
              logs: []
            );
            repo.saveExercise(newEx);
            targetExercise = newEx;
         }
       }
  
       if (targetExercise != null) {
          // Add Log
          final newLog = ExerciseLog(
            date: DateTime.now(),
            value: (sets * reps * weight) > 0 ? (sets * reps * weight) : (sets * reps).toDouble(),
            type: 'Weight',
            sets: sets,
            reps: reps,
            weight: weight
          );
          
          targetExercise.logs.add(newLog);
          repo.saveExercise(targetExercise);
       }

      _loadData();
  }

  @override
  Widget build(BuildContext context) {
    // Filter exercises that have logs in the selected month
    final monthlyExercises = _exercises.where((e) {
       return e.logs.any((l) => l.date.year == _selectedDate.year && l.date.month == _selectedDate.month);
    }).toList();

    // Sort by latest log in that month
    monthlyExercises.sort((a, b) {
       final lastLogA = a.logs.lastWhere((l) => l.date.year == _selectedDate.year && l.date.month == _selectedDate.month);
       final lastLogB = b.logs.lastWhere((l) => l.date.year == _selectedDate.year && l.date.month == _selectedDate.month);
       return lastLogB.date.compareTo(lastLogA.date);
    });

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 24, bottom: 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header / Transformation Gauge
            _TransformationGauge(powerLevel: _powerLevel),
            const SizedBox(height: 24),

            // Battle Power Trend Chart
            _BattlePowerTrendCard(
              powerLevel: _powerLevel, 
              powerHistory: _powerHistory, 
              powerTrend: _powerTrend,
              isWeekly: _isWeeklyPower,
              onToggle: () {
                setState(() {
                  _isWeeklyPower = !_isWeeklyPower;
                  _loadData();
                });
              },
            ),
            const SizedBox(height: 24),

            // Month Selector
            _MonthSelector(
              selectedDate: _selectedDate, 
              onMonthSelected: (d) {
                setState(() {
                  _selectedDate = d;
                });
              }
            ),
            const SizedBox(height: 24),

            // Training Log Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'REGISTRO DE ENTRENAMIENTO (${['ENE', 'FEB', 'MAR', 'ABR', 'MAY', 'JUN', 'JUL', 'AGO', 'SEP', 'OCT', 'NOV', 'DIC'][_selectedDate.month - 1]})',
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                  Text(
                    'SENSORES ACTIVOS',
                    style: TextStyle(
                      color: AppColors.primary.withOpacity( 0.6),
                      fontSize: 10,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Training Log List (Dynamic)
            if (monthlyExercises.isEmpty)
               Padding(
                 padding: const EdgeInsets.all(32.0),
                 child: Center(child: Text("SIN DATOS EN ${['ENERO', 'FEBRERO', 'MARZO', 'ABRIL', 'MAYO', 'JUNIO', 'JULIO', 'AGOSTO', 'SEPTIEMBRE', 'OCTUBRE', 'NOVIEMBRE', 'DICIEMBRE'][_selectedDate.month - 1]}", style: const TextStyle(color: Colors.grey, letterSpacing: 2))),
               )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  children: monthlyExercises.map((e) {
                     // Get last log of this month
                     final relevantLogs = e.logs.where((l) => l.date.year == _selectedDate.year && l.date.month == _selectedDate.month).toList();
                     // sort
                     relevantLogs.sort((a,b) => a.date.compareTo(b.date));
                     
                     String prev = "-";
                     String curr = "-";
                     IconData icon = Icons.fitness_center;
                     Color color = AppColors.primary;
                     
                     if (e.muscleGroup == 'Back' || e.muscleGroup == 'Espalda') { icon = Icons.vertical_align_bottom; color = AppColors.accentCyan; }
                     if (e.muscleGroup == 'Chest' || e.muscleGroup == 'Pecho') { icon = Icons.accessibility_new; color = AppColors.primary; }
                     if (e.muscleGroup == 'Legs' || e.muscleGroup == 'Piernas') { icon = Icons.directions_run; color = Colors.orange; }
                     if (e.muscleGroup == 'Shoulders' || e.muscleGroup == 'Hombros') { icon = Icons.accessibility; color = Colors.purple; }
                     if (e.muscleGroup == 'Arms' || e.muscleGroup == 'Brazos') { icon = Icons.fitness_center; color = Colors.red; }
                     if (e.muscleGroup == 'Cardio') { icon = Icons.directions_run; color = Colors.green; }
                     
                     if (relevantLogs.isNotEmpty) {
                        curr = relevantLogs.last.value.toString();
                        if (relevantLogs.length > 1) {
                           prev = relevantLogs[relevantLogs.length - 2].value.toString();
                        } else {
                           final allLogs = e.logs.where((l) => l.date.isBefore(relevantLogs.first.date)).toList();
                           if (allLogs.isNotEmpty) {
                              prev = allLogs.last.value.toString();
                           }
                        }
                     }

                     String subtitle = e.muscleGroup.toUpperCase();
                     if (subtitle == 'MIXED') subtitle = 'MIXTO';
                     else if (subtitle == 'CHEST') subtitle = 'PECHO';
                     else if (subtitle == 'BACK') subtitle = 'ESPALDA';
                     else if (subtitle == 'LEGS') subtitle = 'PIERNAS';
                     else if (subtitle == 'SHOULDERS') subtitle = 'HOMBROS';
                     else if (subtitle == 'ARMS') subtitle = 'BRAZOS';

                     final data = ExerciseData(
                       e,
                       e.name, 
                       subtitle, 
                       icon, 
                       prev, 
                       curr, 
                       0.8, // Mock progress
                       color
                     );
                     
                     return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: _ExerciseItem(data: data),
                    );
                  }).toList(),
                ),
              ),
            const SizedBox(height: 24),

            // Performance Metrics Header
             Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                'MÉTRICAS DE RENDIMIENTO',
                style: TextStyle(
                  color: Colors.grey[400],
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2.0, // Tracking 0.2em approx
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Performance Metrics Scroll
            _PerformanceMetricsScroll(selectedDate: _selectedDate),
            const SizedBox(height: 32),

            // Weight Tracker Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: InkWell(
                onTap: () {
                  if (widget.onNavigate != null) {
                    widget.onNavigate!(1);
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const WeightTrackerView(),
                      ),
                    ).then((_) => _loadData()); // Refresh stats if weight changed
                  }
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.scale, color: AppColors.primary),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("REGISTRO DE PESO", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.2)),
                            const SizedBox(height: 4),
                            Text("Ver gráfica y esquema", style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios, color: AppColors.primary, size: 16),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 90.0),
        child: FloatingActionButton(
          backgroundColor: AppColors.primary,
          onPressed: () => _showAddRecordSheet(context),
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }

  void _showAddRecordSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => _AddRecordForm(onSave: _addNewRecord),
    );
  }
}

class ExerciseData {
  final ExerciseModel model;
  final String title;
  final String subtitle;
  final IconData icon;
  final String prevWeight;
  final String currWeight;
  final double progress;
  final Color accentColor;

  ExerciseData(this.model, this.title, this.subtitle, this.icon, this.prevWeight, this.currWeight, this.progress, this.accentColor);

  ExerciseData copyWith({String? currWeight, String? prevWeight}) {
    return ExerciseData(model, title, subtitle, icon, prevWeight ?? this.prevWeight, currWeight ?? this.currWeight, progress, accentColor);
  }
}

class _AddRecordForm extends StatefulWidget {
  final Function(String, String?, int, int, double) onSave;
  const _AddRecordForm({required this.onSave});
  @override
  State<_AddRecordForm> createState() => _AddRecordFormState();
}

class _AddRecordFormState extends State<_AddRecordForm> {
  bool _isNewExercise = false;
  
  String? _selectedExerciseId;
  
  final _newExerciseController = TextEditingController();
  String _selectedMuscle = 'Pecho';

  final _setsController = TextEditingController(text: "1");
  final _repsController = TextEditingController();
  final _weightController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final exercises = ExerciseRepository().getAll();
    if (exercises.isNotEmpty) {
      _selectedExerciseId = exercises.first.id;
    } else {
      _isNewExercise = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final exercises = ExerciseRepository().getAll();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, top: 24, left: 24, right: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('REGISTRO DE COMBATE', style: TextStyle(color: AppColors.primary, fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _isNewExercise = !_isNewExercise;
                  });
                }, 
                icon: Icon(_isNewExercise ? Icons.list : Icons.add_circle, color: Colors.white, size: 16),
                label: Text(_isNewExercise ? 'Existente' : 'Crear Nuevo', style: const TextStyle(color: Colors.white, fontSize: 12)),
              )
            ],
          ),
          const SizedBox(height: 24),
          
          if (!_isNewExercise)
            DropdownButtonFormField<String>(
              value: _selectedExerciseId,
              dropdownColor: AppColors.surfaceDark,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'Seleccionar Ejercicio', labelStyle: TextStyle(color: Colors.grey)),
              items: exercises.map((e) => DropdownMenuItem(value: e.id, child: Text(e.name))).toList(),
              onChanged: (v) => setState(() => _selectedExerciseId = v),
            )
          else
            Column(
              children: [
                TextField(
                  controller: _newExerciseController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: 'Nombre del Ejercicio', labelStyle: TextStyle(color: Colors.grey)),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _selectedMuscle,
                  dropdownColor: AppColors.surfaceDark,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: 'Grupo Muscular', labelStyle: TextStyle(color: Colors.grey)),
                  items: ['Pecho', 'Espalda', 'Piernas', 'Cardio', 'Brazos', 'Hombros'].map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                  onChanged: (v) => setState(() => _selectedMuscle = v!),
                ),
              ],
            ),

          const SizedBox(height: 16),
          
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _setsController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: 'Series', labelStyle: TextStyle(color: Colors.grey)),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextField(
                  controller: _repsController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: 'Repeticiones', labelStyle: TextStyle(color: Colors.grey)),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextField(
                  controller: _weightController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: 'Peso (kg)', labelStyle: TextStyle(color: Colors.grey)),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
               style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
               onPressed: () {
                 int sets = int.tryParse(_setsController.text) ?? 0;
                 int reps = int.tryParse(_repsController.text) ?? 0;
                 double weight = double.tryParse(_weightController.text) ?? 0.0;
                 
                 if (sets == 0 && reps == 0 && weight == 0) return;
                 
                 String exerciseName;
                 String? muscleGroup;

                 if (_isNewExercise) {
                   if (_newExerciseController.text.isEmpty) return;
                   exerciseName = _newExerciseController.text;
                   muscleGroup = _selectedMuscle;
                   // Add to repo
                   final newEx = ExerciseModel(
                      id: DateTime.now().millisecondsSinceEpoch.toString(), 
                      name: exerciseName, 
                      muscleGroup: muscleGroup!,
                      logs: []
                   );
                   ExerciseRepository().saveExercise(newEx);
                 } else {
                   if (_selectedExerciseId == null) return;
                   final exercises = ExerciseRepository().getAll();
                   final ex = exercises.firstWhere((e) => e.id == _selectedExerciseId);
                   exerciseName = ex.name;
                   muscleGroup = ex.muscleGroup;
                 }
                 
                 widget.onSave(exerciseName, muscleGroup, sets, reps, weight);
                 Navigator.pop(context);
               },
               child: const Text('ACTUALIZAR BASE DE DATOS', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _TransformationGauge extends StatefulWidget {
  final double powerLevel;
  const _TransformationGauge({required this.powerLevel});

  @override
  State<_TransformationGauge> createState() => _TransformationGaugeState();
}

class _TransformationGaugeState extends State<_TransformationGauge> with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double p = widget.powerLevel;
    int level = 1;
    String formName = "BASE";
    String nextFormName = "KAIOKEN";
    double nextGoal = 1000;
    double progress = 0.0;
    List<Color> barColors = [Colors.grey[700]!, Colors.grey[400]!];
    Color glowColor = Colors.transparent;
    bool hasLightning = false;
    Color lightningColor = Colors.transparent;

    if (p < 1000) { 
      level = 1; formName = "BASE"; nextFormName = "KAIOKEN"; nextGoal = 1000; progress = p / 1000; 
      barColors = [Colors.grey[700]!, Colors.grey[400]!];
    } else if (p < 3000) { 
      level = 2; formName = "KAIOKEN"; nextFormName = "SSJ1"; nextGoal = 3000; progress = (p - 1000) / 2000; 
      barColors = [Colors.red[800]!, Colors.redAccent];
      glowColor = Colors.redAccent;
    } else if (p < 6000) { 
      level = 3; formName = "SSJ1"; nextFormName = "SSJ2"; nextGoal = 6000; progress = (p - 3000) / 3000; 
      barColors = [Colors.orange, Colors.yellow];
      glowColor = Colors.yellow;
    } else if (p < 10000) { 
      level = 4; formName = "SSJ2"; nextFormName = "SSJ3"; nextGoal = 10000; progress = (p - 6000) / 4000; 
      barColors = [Colors.orangeAccent, Colors.yellowAccent];
      glowColor = Colors.yellowAccent;
      hasLightning = true; lightningColor = Colors.blueAccent; 
    } else if (p < 15000) { 
      level = 5; formName = "SSJ3"; nextFormName = "SSJ4"; nextGoal = 15000; progress = (p - 10000) / 5000; 
      barColors = [Colors.deepOrange, Colors.yellow];
      glowColor = Colors.orangeAccent;
      hasLightning = true; lightningColor = Colors.yellowAccent; 
    } else if (p < 20000) { 
      level = 6; formName = "SSJ4"; nextFormName = "SSJ GOD"; nextGoal = 20000; progress = (p - 15000) / 5000; 
      barColors = [Colors.red[900]!, Colors.pink[400]!];
      glowColor = Colors.pinkAccent;
      hasLightning = true; lightningColor = Colors.yellowAccent; 
    } else if (p < 30000) {
      level = 7; formName = "SSJ GOD"; nextFormName = "SSJ BLUE"; nextGoal = 30000; progress = (p - 20000) / 10000;
      barColors = [Colors.red[700]!, Colors.redAccent];
      glowColor = Colors.redAccent;
    } else if (p < 45000) {
      level = 8; formName = "SSJ BLUE"; nextFormName = "ULTRA INSTINTO"; nextGoal = 45000; progress = (p - 30000) / 15000;
      barColors = [Colors.blue[700]!, Colors.cyanAccent];
      glowColor = Colors.cyanAccent;
    } else if (p < 60000) {
      level = 9; formName = "ULTRA INSTINTO"; nextFormName = "MUI (MASTERED)"; nextGoal = 60000; progress = (p - 45000) / 15000;
      barColors = [Colors.indigo, Colors.white];
      glowColor = Colors.indigoAccent;
    } else if (p < 80000) { 
      level = 10; formName = "MUI (MASTERED)"; nextFormName = "DIOS DE LA DESTRUCCIÓN"; nextGoal = 80000; progress = (p - 60000) / 20000; 
      barColors = [Colors.grey[400]!, Colors.white];
      glowColor = Colors.white;
    } else if (p < 110000) { 
      level = 11; formName = "DIOS DE LA DESTRUCCIÓN"; nextFormName = "ÁNGEL"; nextGoal = 110000; progress = (p - 80000) / 30000; 
      barColors = [Colors.purple[900]!, Colors.purpleAccent];
      glowColor = Colors.purpleAccent;
      hasLightning = true; lightningColor = Colors.deepPurpleAccent; 
    } else if (p < 150000) { 
      level = 12; formName = "ÁNGEL"; nextFormName = "ZENO-SAMA"; nextGoal = 150000; progress = (p - 110000) / 40000; 
      barColors = [Colors.lightBlueAccent, Colors.white];
      glowColor = Colors.lightBlueAccent;
    } else { 
      level = 13; formName = "ZENO-SAMA"; nextFormName = "MAX"; nextGoal = p; progress = 1.0; 
      barColors = [Colors.cyanAccent, Colors.purpleAccent]; 
      glowColor = Colors.white;
      hasLightning = true; lightningColor = Colors.white;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: AnimatedBuilder(
        animation: _animCtrl,
        builder: (context, child) {
          // Pulsating glow effect
          final pulse = 0.6 + 0.4 * math.sin(_animCtrl.value * 2 * math.pi);
          
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: barColors.last.withOpacity(0.3)),
              boxShadow: [
                BoxShadow(
                  color: glowColor.withOpacity(0.1 * pulse),
                  blurRadius: 15,
                  spreadRadius: 2,
                )
              ]
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.bolt, color: barColors.last, size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      'TRANSFORMACIÓN',
                      style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                    ),
                    const Spacer(),
                    Text(
                      formName,
                      style: TextStyle(
                        fontSize: 14, 
                        color: barColors.last, 
                        fontWeight: FontWeight.w900, 
                        fontStyle: FontStyle.italic, 
                        letterSpacing: 1.5, 
                        shadows: [Shadow(color: glowColor.withOpacity(pulse), blurRadius: 6)]
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      height: 12,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.4),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Stack(
                        children: [
                          FractionallySizedBox(
                            widthFactor: progress,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(6),
                                gradient: LinearGradient(colors: barColors),
                                boxShadow: [
                                   BoxShadow(color: glowColor.withOpacity(0.6 * pulse), blurRadius: 8),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (hasLightning)
                      Positioned.fill(
                        top: -10, bottom: -10,
                        child: CustomPaint(
                          painter: _LightningPainter(lightningColor),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      level < 13 ? 'PODER: ${p.toInt()} / ${nextGoal.toInt()}' : 'PODER: ${p.toInt()} (MAX)',
                      style: TextStyle(
                        fontSize: 14, 
                        color: Colors.white, 
                        fontWeight: FontWeight.w900, 
                        fontFamily: 'monospace',
                        letterSpacing: 1.0,
                        shadows: glowColor != Colors.transparent 
                           ? [Shadow(color: glowColor.withOpacity(0.4 + (0.6 * pulse)), blurRadius: 10)]
                           : null,
                      ),
                    ),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('SIGUIENTE', style: TextStyle(color: Colors.grey[600], fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.0)),
                          Text(
                            level < 13 ? nextFormName : 'MAX', 
                            style: TextStyle(color: Colors.grey[400], fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                            textAlign: TextAlign.right,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }
      ),
    );
  }
}

class _LightningPainter extends CustomPainter {
  final Color color;
  _LightningPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    // Generate a new layout every 150ms for lightning flickering effect
    int timeSeed = DateTime.now().millisecondsSinceEpoch ~/ 150; 
    final rand = math.Random(timeSeed);
    
    // 40% chance of no lightning at this exact moment to make it flash sporadically
    if (rand.nextDouble() > 0.6) return; 
    
    final paint = Paint()
      ..color = color.withOpacity(rand.nextDouble() * 0.5 + 0.5)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 2);

    // Draw 1 to 3 lightning arcs
    int numBolts = rand.nextInt(3) + 1;
    for(int i = 0; i < numBolts; i++) {
      final path = Path();
      double x = rand.nextDouble() * size.width;
      double y = -5.0 + rand.nextDouble() * 5.0; // Start slightly above
      path.moveTo(x, y);
      
      // Jagged lines
      for(int j = 0; j < 5; j++) {
        x += (rand.nextDouble() - 0.5) * 30; // move left/right
        y += (size.height + 10) / 4;         // move down
        path.lineTo(x, y);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_LightningPainter oldDelegate) => true; // Always repaint to animate
}

class _BattlePowerTrendCard extends StatelessWidget {
  final double powerLevel;
  final List<double> powerHistory;
  final String powerTrend;
  final bool isWeekly;
  final VoidCallback? onToggle;

  const _BattlePowerTrendCard({
    required this.powerLevel,
    required this.powerHistory,
    required this.powerTrend,
    this.isWeekly = false,
    this.onToggle,
  });

  void _showPowerBreakdownDialog(BuildContext context) {
    final theme = Theme.of(context);
    final breakdown = GamificationService().getPowerBreakdown();
    final events = GamificationService().getPowerEvents();
    
    showModalBottomSheet(
      context: context,
      backgroundColor: theme.cardColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.8,
          minChildSize: 0.5,
          maxChildSize: 0.9,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[600], borderRadius: BorderRadius.circular(2))),
                  ),
                  const SizedBox(height: 24),
                  Text("DESGLOSE DE PODER", style: TextStyle(color: theme.textTheme.bodyLarge?.color, fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                  const SizedBox(height: 16),
                  
                  // Summary Breakdown
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: theme.colorScheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.primary.withOpacity(0.3))),
                    child: Column(
                      children: breakdown.entries.map((e) {
                        final val = e.value;
                        final color = val >= 0 ? AppColors.capsuleGreen : Colors.redAccent;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(e.key, style: const TextStyle(fontSize: 12)),
                              Text(val > 0 ? '+${val.toStringAsFixed(1)}' : val.toStringAsFixed(1), style: TextStyle(color: color, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Event History List
                  const Text("HISTORIAL DE PUNTOS", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1)),
                  const SizedBox(height: 8),
                  Expanded(
                    child: events.isEmpty 
                      ? const Center(child: Text("No hay registros", style: TextStyle(color: Colors.grey)))
                      : ListView.builder(
                          controller: scrollController,
                          itemCount: events.length,
                          itemBuilder: (context, i) {
                            final ev = events[i];
                            final date = ev['date'] as DateTime;
                            final title = ev['title'] as String;
                            final points = ev['points'] as double;
                            
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                backgroundColor: AppColors.primary.withOpacity(0.1),
                                child: const Icon(Icons.flash_on, color: AppColors.primary, size: 16),
                              ),
                              title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                              subtitle: Text(DateFormat("dd MMM, h:mm a", "es").format(date).replaceAll('p. m.', 'pm').replaceAll('a. m.', 'am'), style: const TextStyle(fontSize: 12, color: Colors.grey)),
                              trailing: Text('+${points.toStringAsFixed(1)}', style: const TextStyle(color: AppColors.capsuleGreen, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
                            );
                          },
                        ),
                  ),
                ],
              ),
            );
          },
        );
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final int powerInt = powerLevel.toInt();
    final bool over9000 = powerInt > 9000;
    
    return InkWell(
      onTap: () => _showPowerBreakdownDialog(context),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16.0),
        height: 210, 
        decoration: BoxDecoration(
          color: const Color(0xFF081B15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.crtTextGreen.withOpacity(0.5), width: 1.5),
          boxShadow: [
             BoxShadow(color: AppColors.crtTextGreen.withOpacity(0.12), blurRadius: 18),
             BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 6)),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Header Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'TELEMETRÍA DE PODER',
                          style: TextStyle(color: AppColors.crtTextGreen, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 2.0, shadows: [Shadow(color: AppColors.crtTextGreen, blurRadius: 6)]),
                        ),
                        if (onToggle != null) ...[
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: onToggle,
                            borderRadius: BorderRadius.circular(4),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(color: AppColors.actionOrange.withOpacity(0.2), borderRadius: BorderRadius.circular(6), border: Border.all(color: AppColors.actionOrange.withOpacity(0.5))),
                              child: Text(isWeekly ? 'SEMANAL' : 'MENSUAL', style: const TextStyle(color: AppColors.actionOrange, fontSize: 9, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ]
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text('$powerInt', style: const TextStyle(color: AppColors.crtTextGreen, fontSize: 32, fontWeight: FontWeight.w900, height: 1)),
                        const SizedBox(width: 8),
                        if (over9000)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: AppColors.actionOrange.withOpacity(0.2), borderRadius: BorderRadius.circular(6), border: Border.all(color: AppColors.actionOrange)),
                            child: const Row(
                              children: [
                                Icon(Icons.bolt, color: AppColors.actionOrange, size: 12),
                                Text('OVER 9000!', style: TextStyle(color: AppColors.actionOrange, fontSize: 9, fontWeight: FontWeight.w900)),
                              ],
                            ),
                          )
                      ],
                    )
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                     Row(
                      children: [
                        Icon(powerTrend.startsWith('-') ? Icons.trending_down : Icons.trending_up, color: powerTrend.startsWith('-') ? Colors.redAccent : AppColors.crtTextGreen, size: 14),
                        Text(powerTrend, style: TextStyle(color: powerTrend.startsWith('-') ? Colors.redAccent : AppColors.crtTextGreen, fontSize: 14, fontWeight: FontWeight.w900)),
                      ],
                    ),
                    Text(isWeekly ? 'VS SEMANA ANTERIOR' : 'VS MES ANTERIOR', style: const TextStyle(color: AppColors.crtSubtext, fontSize: 9, fontWeight: FontWeight.bold)),
                  ],
                )
              ],
            ),
            
            const Spacer(),
            
            // Chart
            SizedBox(
              height: 85,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    getDrawingHorizontalLine: (_) => FlLine(color: const Color(0xFF13362B), strokeWidth: 0.8),
                    getDrawingVerticalLine: (_) => FlLine(color: const Color(0xFF13362B), strokeWidth: 0.8),
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 20,
                        interval: 1,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() < 0 || value.toInt() > 5) return const SizedBox.shrink();
                          final now = DateTime.now();
                          String label;
                          if (isWeekly) {
                            label = 'W${5 - value.toInt()}';
                          } else {
                            final date = DateTime(now.year, now.month - (5 - value.toInt()), 1);
                            final monthNames = ['ENE', 'FEB', 'MAR', 'ABR', 'MAY', 'JUN', 'JUL', 'AGO', 'SEP', 'OCT', 'NOV', 'DIC'];
                            label = monthNames[date.month - 1];
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6.0),
                            child: Text(label, style: const TextStyle(color: AppColors.crtSubtext, fontSize: 9, fontWeight: FontWeight.bold)),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  minY: 0,
                  maxY: (powerHistory.isEmpty || powerHistory.every((v) => v == 0)) 
                      ? 100 
                      : powerHistory.reduce(math.max) * 1.2,
                  lineBarsData: [
                    LineChartBarData(
                      spots: powerHistory.isEmpty 
                        ? const [FlSpot(0, 0)]
                        : powerHistory.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value)).toList(),
                      isCurved: true,
                      color: AppColors.crtTextGreen,
                      barWidth: 2.5,
                      isStrokeCapRound: true,
                      dotData: FlDotData(show: true, getDotPainter: (spot, percent, barData, index) {
                           return FlDotCirclePainter(radius: 3, color: AppColors.crtTextGreen, strokeWidth: 1, strokeColor: Colors.white);
                      }),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          colors: [AppColors.crtTextGreen.withOpacity(0.35), Colors.transparent],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

      ),
    );
  }
}

class _MonthSelector extends StatelessWidget {
  final DateTime selectedDate;
  final Function(DateTime) onMonthSelected;

  const _MonthSelector({required this.selectedDate, required this.onMonthSelected});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    List<DateTime> months = [];
    for (int i = 0; i < 6; i++) {
        months.add(DateTime(now.year, now.month - i, 1));
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: months.map((date) {
           final isSelected = date.year == selectedDate.year && date.month == selectedDate.month;
           // Manual spanish months if not using intl locale
           final monthNames = ['ENERO', 'FEBRERO', 'MARZO', 'ABRIL', 'MAYO', 'JUNIO', 'JULIO', 'AGOSTO', 'SEPTIEMBRE', 'OCTUBRE', 'NOVIEMBRE', 'DICIEMBRE'];
           final label = monthNames[date.month - 1]; // DateFormat('MMMM', 'es').format(date).toUpperCase();
           final year = date.year; 
           
           return Padding(
             padding: const EdgeInsets.only(right: 8.0),
             child: InkWell(
               onTap: () => onMonthSelected(date),
               borderRadius: BorderRadius.circular(16),
               child: Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary.withOpacity(0.1) : (Theme.of(context).brightness == Brightness.dark ? const Color(0xFF2D2D2D) : Theme.of(context).cardColor),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isSelected ? AppColors.primary.withOpacity(0.3) : Theme.of(context).dividerColor),
                ),
                child: Row(
                  children: [
                    if (isSelected) ...[
                       Text('AÑO $year - ', style: const TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.bold)),
                    ],
                    Text(label, style: TextStyle(color: isSelected ? AppColors.primary : Colors.grey[400], fontSize: 10, fontWeight: FontWeight.bold)),
                    if (isSelected) ...[
                      const SizedBox(width: 4),
                      const Icon(Icons.check, color: AppColors.primary, size: 12)
                    ]
                  ],
                ),
               ),
             ),
           );
        }).toList(),
      ),
    );
  }
}

class _ExerciseItem extends StatelessWidget {
  final ExerciseData data;

  const _ExerciseItem({required this.data});

  void _showExerciseDetail(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        final logs = List.from(data.model.logs)..sort((a,b) => b.date.compareTo(a.date));
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (context, scrollController) => Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(data.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary, letterSpacing: 1.5)),
                const SizedBox(height: 16),
                const Text("HISTORIAL DE SESIONES", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1)),
                const SizedBox(height: 8),
                Expanded(
                  child: logs.isEmpty 
                    ? const Center(child: Text("No hay registros", style: TextStyle(color: Colors.grey)))
                    : ListView.builder(
                        controller: scrollController,
                        itemCount: logs.length,
                        itemBuilder: (context, i) {
                          final log = logs[i];
                          String detail = "";
                          if (log.type == 'reps') detail = "${log.sets} series x ${log.reps} reps${log.weight > 0 ? ' @ ${log.weight} kg' : ''}";
                          else detail = "${log.durationSeconds ~/ 60} min ${log.durationSeconds % 60} sec";

                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              backgroundColor: AppColors.primary.withOpacity(0.1),
                              child: Icon(data.icon, color: AppColors.primary, size: 16),
                            ),
                            title: Text(DateFormat("d 'de' MMM, h:mm a", "es").format(log.date).replaceAll('p. m.', 'pm').replaceAll('a. m.', 'am'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            subtitle: Text(detail, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text("PODER", style: TextStyle(fontSize: 9, color: Colors.grey, fontWeight: FontWeight.bold)),
                                Text(log.value.toStringAsFixed(0), style: const TextStyle(color: AppColors.capsuleGreen, fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 16)),
                              ],
                            ),
                          );
                        },
                      ),
                ),
              ],
            ),
          ),
        );
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showExerciseDetail(context),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E1E1E) : Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: data.accentColor, width: 2)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)],
      ),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF2D2D2D) : Colors.grey[200],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1)),
            ),
            child: Icon(data.icon, color: Colors.grey[400], size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(data.title, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontWeight: FontWeight.bold, fontSize: 14)),
                Text(data.subtitle, style: TextStyle(color: Colors.grey[500], fontSize: 10, letterSpacing: 1.0)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                children: [
                   if (data.prevWeight != '-') ...[
                     Text(double.tryParse(data.prevWeight)?.toStringAsFixed(0) ?? data.prevWeight, style: TextStyle(color: Colors.grey[600], fontSize: 12, decoration: TextDecoration.lineThrough)),
                     const SizedBox(width: 4),
                     const Icon(Icons.arrow_forward, color: AppColors.primary, size: 12),
                     const SizedBox(width: 4),
                   ],
                   Text(double.tryParse(data.currWeight)?.toStringAsFixed(0) ?? data.currWeight, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontSize: 16, fontWeight: FontWeight.bold)),
                   const SizedBox(width: 4),
                   const Text("PTS", style: TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                height: 6,
                width: 64,
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark ? Colors.white.withOpacity(0.1) : Colors.black.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(3),
                ),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: data.progress,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.performanceGreen,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              )
            ],
          )
        ],
      ),
    ),
    );
  }
}

class _PerformanceMetricsScroll extends ConsumerWidget {
  final DateTime selectedDate;

  const _PerformanceMetricsScroll({required this.selectedDate});

  void _showMetricsBreakdown(BuildContext context, String title, Widget content) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[600], borderRadius: BorderRadius.circular(2))),
              ),
              const SizedBox(height: 24),
              Text(title, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
              const SizedBox(height: 16),
              content,
              const SizedBox(height: 32),
            ],
          ),
        );
      }
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metrics = ref.watch(metricsProvider(selectedDate));
    
    final cards = [
      _MetricCard(
        title: 'FUERZA',
        value: (metrics.forceVolume / 1000).toStringAsFixed(1),
        unit: 'Toneladas',
        trend: '${metrics.forceTrend >= 0 ? '+' : ''}${metrics.forceTrend.toStringAsFixed(1)}%',
        trendColor: AppColors.performanceGreen,
        child: const Icon(Icons.fitness_center, color: AppColors.performanceGreen, size: 14),
        onTap: () {
          _showMetricsBreakdown(context, "FUERZA - GRUPOS MUSCULARES", Column(
            children: metrics.muscleDistribution.entries.map((e) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(e.key, style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('${(e.value / 1000).toStringAsFixed(2)} Toneladas', style: const TextStyle(color: AppColors.performanceGreen, fontFamily: 'monospace')),
                ],
              ),
            )).toList(),
          ));
        },
      ),
      _MetricCard(
         title: 'RESISTENCIA',
         value: metrics.cardioMinutes.toStringAsFixed(0),
         unit: 'Minutos',
         trend: '${metrics.cardioTrend >= 0 ? '+' : ''}${metrics.cardioTrend.toStringAsFixed(1)}%',
         trendColor: AppColors.accentCyan,
         glowColor: AppColors.accentCyan,
         child: const Icon(Icons.directions_run, color: AppColors.accentCyan, size: 14),
         onTap: () {
            _showMetricsBreakdown(context, "RESISTENCIA CARDIO", Text("Has acumulado ${metrics.cardioMinutes.toStringAsFixed(0)} minutos de entrenamiento cardiovascular este mes."));
         },
      ),
      _MetricCard(
         title: 'FRECUENCIA',
         value: metrics.workoutDays.toString(),
         unit: 'Días activos',
         trend: '${metrics.workoutDaysTrend >= 0 ? '+' : ''}${metrics.workoutDaysTrend.toStringAsFixed(0)}%',
         trendColor: AppColors.primary,
         glowColor: AppColors.primary,
         child: const Icon(Icons.calendar_today, color: AppColors.primary, size: 14),
         onTap: () {
            _showMetricsBreakdown(context, "FRECUENCIA DE ENTRENAMIENTO", Text("Has registrado entrenamientos en ${metrics.workoutDays} días distintos durante este mes."));
         },
      ),
      _MetricCard(
         title: 'INTENSIDAD',
         value: metrics.intensityAvg.toStringAsFixed(1),
         unit: 'KG AVG',
         trend: '${metrics.intensityTrend >= 0 ? '+' : ''}${metrics.intensityTrend.toStringAsFixed(1)}%',
         trendColor: AppColors.performanceGreen,
         glowColor: AppColors.performanceGreen,
         child: const Icon(Icons.show_chart, color: AppColors.performanceGreen, size: 14),
         onTap: () {
            _showMetricsBreakdown(context, "INTENSIDAD PROMEDIO", Text("El peso promedio levantado por serie en tus ejercicios de fuerza es de ${metrics.intensityAvg.toStringAsFixed(1)} kg."));
         },
      ),
      _MetricCard(
         title: 'MÚSCULO ESTRELLA',
         value: metrics.favoriteMuscle,
         unit: '${metrics.favoriteMuscleCount} Sesiones',
         trend: 'Favorito',
         trendColor: AppColors.accentCyan,
         glowColor: AppColors.accentCyan,
         child: const Icon(Icons.star, color: AppColors.accentCyan, size: 14),
         onTap: () {
           _showMetricsBreakdown(context, "MÚSCULO MÁS ENTRENADO", Text("Tu grupo muscular más trabajado este mes es: ${metrics.favoriteMuscle}."));
         },
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > 850) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: cards.asMap().entries.map((e) => Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: e.key == cards.length - 1 ? 0 : 12),
                  child: e.value,
                ),
              )).toList(),
            ),
          );
        } else {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: cards.asMap().entries.map((e) => Padding(
                padding: EdgeInsets.only(right: e.key == cards.length - 1 ? 24 : 12),
                child: e.value,
              )).toList(),
            ),
          );
        }
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title, value, unit, trend;
  final Color trendColor;
  final Color? glowColor;
  final Widget child;
  final VoidCallback? onTap;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.unit,
    required this.trend,
    required this.trendColor,
    this.glowColor,
    required this.child,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 160,
        height: 110, 
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.5)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            children: [
              if (glowColor != null)
                 Positioned(
                   right: -30, top: -30,
                   child: Container(
                     width: 100, height: 100,
                     decoration: BoxDecoration(
                       shape: BoxShape.circle,
                       gradient: RadialGradient(
                         colors: [
                           glowColor!.withValues(alpha: 0.15),
                           glowColor!.withValues(alpha: 0.0),
                         ],
                         stops: const [0.0, 1.0],
                       ),
                     ),
                   ),
                 ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        child,
                        if (child is! SizedBox) const SizedBox(width: 6),
                        Expanded(
                          child: Text(title, style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 8, letterSpacing: 1.5, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          alignment: Alignment.centerLeft,
                          fit: BoxFit.scaleDown,
                          child: Text(value, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontSize: 24, fontWeight: FontWeight.bold, height: 1.1)),
                        ),
                        const SizedBox(height: 2),
                        Text(unit, style: TextStyle(color: Colors.grey[500], fontSize: 10, height: 1.0)),
                      ],
                    ),
                    Row(
                      children: [
                        Icon(Icons.trending_up, color: trendColor, size: 12),
                        const SizedBox(width: 4),
                        Text(trend, style: TextStyle(color: trendColor, fontSize: 10, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
