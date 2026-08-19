import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../core/config/theme/app_colors.dart';
import '../../data/repository/exercise_repository.dart';
import '../../data/models/exercise_model.dart';

class StatsView extends StatefulWidget {
  const StatsView({super.key});

  @override
  State<StatsView> createState() => _StatsViewState();
}

class _StatsViewState extends State<StatsView> {
  // Real Data State
  List<ExerciseModel> _exercises = [];
  String _totalVolume = "0.0";
  String _totalVolumeTrend = "+0%";
  String _intensity = "0.0";
  String _intensityTrend = "+0%";
  String _zFactor = "0";
  String _zFactorTrend = "+0%";
  
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      _exercises = ExerciseRepository().getAll();
      _calculateMetrics();
    });
  }

  void _calculateMetrics() {
    double totalVol = 0;
    int weightLogCount = 0;
    
    // Calculate Volume for the selected month
    for (var ex in _exercises) {
      for (var log in ex.logs) {
         if (log.date.year == _selectedDate.year && log.date.month == _selectedDate.month) {
            if (log.type == 'Weight') {
              totalVol += log.value;
              weightLogCount++;
            }
         }
      }
    }
    
    _totalVolume = (totalVol / 1000).toStringAsFixed(2); 
    _totalVolumeTrend = weightLogCount > 0 ? "+${(weightLogCount * 2)}%" : "0%";
    
    // Calculate Intensity (Avg Weight for now)
    double avgWeight = weightLogCount > 0 ? totalVol / weightLogCount : 0;
    _intensity = avgWeight.toStringAsFixed(1);
    _intensityTrend = weightLogCount > 0 ? "+${(avgWeight / 10).toStringAsFixed(0)}%" : "0%";
    
    // Calculate Z-Factor (Arbitrary Gamified Score: Vol/10 + Count*5)
    double zScore = (totalVol / 100) + (weightLogCount * 10);
    _zFactor = zScore.toStringAsFixed(0);
    _zFactorTrend = weightLogCount > 0 ? "+${(zScore / 20).toStringAsFixed(0)}%" : "0%";
  }

  void _addNewRecord(String exerciseName, String type, String value, String? muscleGroup) {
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
          value: double.tryParse(value) ?? 0,
          type: type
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
            const _TransformationGauge(),
            const SizedBox(height: 24),

            // Battle Power Trend Chart
            const _BattlePowerTrendCard(),
            const SizedBox(height: 24),

            // Month Selector
            _MonthSelector(
              selectedDate: _selectedDate, 
              onMonthSelected: (d) {
                setState(() {
                  _selectedDate = d;
                  _calculateMetrics();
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

                     final data = ExerciseData(
                       e.name, 
                       '${e.muscleGroup.toUpperCase()}', // Subtitle 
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
            _PerformanceMetricsScroll(
              volume: _totalVolume, 
              volumeTrend: _totalVolumeTrend, 
              intensity: _intensity,
              intensityTrend: _intensityTrend,
              zFactor: _zFactor,
              zFactorTrend: _zFactorTrend,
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
      backgroundColor: const Color(0xFF231810),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => _AddRecordForm(onSave: _addNewRecord),
    );
  }
}

class ExerciseData {
  final String title;
  final String subtitle;
  final IconData icon;
  final String prevWeight;
  final String currWeight;
  final double progress;
  final Color accentColor;

  ExerciseData(this.title, this.subtitle, this.icon, this.prevWeight, this.currWeight, this.progress, this.accentColor);

  ExerciseData copyWith({String? currWeight, String? prevWeight}) {
    return ExerciseData(title, subtitle, icon, prevWeight ?? this.prevWeight, currWeight ?? this.currWeight, progress, accentColor);
  }
}

class _AddRecordForm extends StatefulWidget {
  final Function(String, String, String, String?) onSave;
  const _AddRecordForm({required this.onSave});
  @override
  State<_AddRecordForm> createState() => _AddRecordFormState();
}

class _AddRecordFormState extends State<_AddRecordForm> {
  bool _isNewExercise = false;
  
  String? _selectedExerciseId;
  
  final _newExerciseController = TextEditingController();
  String _selectedMuscle = 'Pecho';

  String _recordType = 'Peso';
  final _valueController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final exercises = ExerciseRepository().getAll();
    if (exercises.isNotEmpty) {
      _selectedExerciseId = exercises.first.id;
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
                  decoration: const InputDecoration(labelText: 'Nombre del Ejercicio', labelStyle: TextStyle(color: Colors.grey), enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey))),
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
                child: DropdownButtonFormField<String>(
                  value: _recordType,
                  dropdownColor: AppColors.surfaceDark,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: 'Tipo', labelStyle: TextStyle(color: Colors.grey)),
                  items: ['Peso', 'Repeticiones'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => setState(() => _recordType = v!),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextField(
                  controller: _valueController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: 'Valor', labelStyle: TextStyle(color: Colors.grey), enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey))),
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
                 if (_valueController.text.isEmpty) return;
                 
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
                   final ex = exercises.firstWhere((e) => e.id == _selectedExerciseId);
                   exerciseName = ex.name;
                   muscleGroup = ex.muscleGroup;
                 }
                 
                 String typeInternal = _recordType == 'Peso' ? 'Weight' : 'Reps';
                 
                 widget.onSave(exerciseName, typeInternal, _valueController.text, muscleGroup);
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

class _TransformationGauge extends StatelessWidget {
  const _TransformationGauge();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
               Text(
                'MEDIDOR DE TRANSFORMACIÓN: SSJ2',
                style: TextStyle(fontSize: 10, color: AppColors.primary, fontWeight: FontWeight.bold, letterSpacing: 1.2),
              ),
               Text(
                '75%',
                style: TextStyle(fontSize: 10, color: Theme.of(context).textTheme.bodyLarge?.color, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Container(
            height: 6,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity( 0.4),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Stack(
              children: [
                FractionallySizedBox(
                  widthFactor: 0.75,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      gradient: LinearGradient(
                        colors: [AppColors.primary.withOpacity( 0.8), AppColors.primary],
                      ),
                      boxShadow: [
                         BoxShadow(color: AppColors.primary.withOpacity( 0.6), blurRadius: 8),
                      ],
                    ),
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

class _BattlePowerTrendCard extends StatelessWidget {
  const _BattlePowerTrendCard();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16.0),
      height: 200, 
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF231810) : Theme.of(context).cardColor, 
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withOpacity( 0.2)),
        boxShadow: [
           BoxShadow(color: AppColors.primary.withOpacity( 0.05), blurRadius: 10),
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
                  const Text(
                    'TENDENCIA DE PODER',
                    style: TextStyle(color: AppColors.accentCyan, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5, shadows: [Shadow(color: AppColors.accentCyan, blurRadius: 4)]),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text('9,001', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontSize: 32, fontWeight: FontWeight.bold, height: 1)),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        decoration: BoxDecoration(color: AppColors.primary.withOpacity( 0.1), borderRadius: BorderRadius.circular(4)),
                        child: const Row(
                          children: [
                            Icon(Icons.bolt, color: AppColors.primary, size: 12),
                            Text('MÁS DE 9000', style: TextStyle(color: AppColors.primary, fontSize: 9, fontWeight: FontWeight.bold)),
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
                      const Icon(Icons.trending_up, color: AppColors.performanceGreen, size: 14),
                      Text('+15%', style: TextStyle(color: AppColors.performanceGreen, fontSize: 14, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Text('VS MES ANTERIOR', style: TextStyle(color: Colors.grey[600], fontSize: 9, fontWeight: FontWeight.bold)),
                ],
              )
            ],
          ),
          
          const Spacer(),
          
          // Chart
          SizedBox(
            height: 80,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(show: false),
                titlesData: FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: const [
                       FlSpot(0, 5),
                       FlSpot(1, 4),
                       FlSpot(2, 6),
                       FlSpot(3, 3),
                       FlSpot(4, 5),
                       FlSpot(5, 7),
                       FlSpot(6, 6),
                       FlSpot(7, 8),
                       FlSpot(8, 10),
                    ],
                    isCurved: true,
                    color: AppColors.primary,
                    barWidth: 2,
                    isStrokeCapRound: true,
                    dotData: FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [AppColors.primary.withOpacity( 0.3), AppColors.primary.withOpacity( 0)],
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

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF231810) : Theme.of(context).cardColor,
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
                   Text(data.prevWeight, style: TextStyle(color: Colors.grey[600], fontSize: 12, decoration: TextDecoration.lineThrough)),
                   const SizedBox(width: 4),
                   const Icon(Icons.arrow_forward, color: AppColors.primary, size: 12),
                   const SizedBox(width: 4),
                   Text('${data.currWeight} lbs', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontSize: 16, fontWeight: FontWeight.bold)),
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
    );
  }
}

class _PerformanceMetricsScroll extends StatelessWidget {
  final String volume;
  final String volumeTrend;
  final String intensity;
  final String intensityTrend;
  final String zFactor;
  final String zFactorTrend;

  const _PerformanceMetricsScroll({
    required this.volume,
    required this.volumeTrend,
    required this.intensity,
    required this.intensityTrend,
    required this.zFactor,
    required this.zFactorTrend,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _MetricCard(
            title: 'VOLUMEN TOTAL',
            value: volume,
            unit: 'Toneladas',
            trend: volumeTrend,
            trendColor: AppColors.performanceGreen,
            child: const SizedBox.shrink(),
          ),
          const SizedBox(width: 12),
          _MetricCard(
             title: 'INTENSIDAD',
             value: intensity,
             unit: 'LBS AVG',
             trend: intensityTrend,
             trendColor: AppColors.accentCyan,
             glowColor: AppColors.accentCyan,
             child: const Icon(Icons.fitness_center, color: AppColors.accentCyan, size: 14),
          ),
          const SizedBox(width: 12),
          _MetricCard(
             title: 'FACTOR Z',
             value: zFactor,
             unit: '',
             trend: zFactorTrend,
             trendColor: AppColors.performanceGreen,
             glowColor: AppColors.primary,
             child: const Icon(Icons.show_chart, color: AppColors.primary, size: 14),
          ),
          const SizedBox(width: 24), // Spacer for end
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title, value, unit, trend;
  final Color trendColor;
  final Color? glowColor;
  final Widget child;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.unit,
    required this.trend,
    required this.trendColor,
    this.glowColor,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 160,
      height: 100, // Reduced slightly if needed, but flex column inside
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.5)),
      ),
      child: Stack(
        children: [
          if (glowColor != null)
             Positioned(
               right: -10, top: -10,
               child: Container(
                 width: 32, height: 32,
                 decoration: BoxDecoration(
                   color: glowColor!.withOpacity( 0.1),
                   shape: BoxShape.circle,
                   boxShadow: [BoxShadow(color: glowColor!.withOpacity( 0.2), blurRadius: 20)],
                 ),
               ),
             ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      child,
                      if (child is! SizedBox) const SizedBox(width: 6),
                      Text(title, style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 8, letterSpacing: 1.5, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(value, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontSize: 24, fontWeight: FontWeight.bold, height: 1.2)),
                      const SizedBox(width: 4),
                      Text(unit, style: TextStyle(color: Colors.grey[500], fontSize: 10)),
                    ],
                  ),
                ],
              ),
              Row(
                children: [
                  Icon(Icons.trending_up, color: trendColor, size: 12),
                  const SizedBox(width: 4),
                  Text(trend, style: TextStyle(color: trendColor, fontSize: 10, fontWeight: FontWeight.bold)),
                ],
              )
            ],
          )
        ],
      ),
    );
  }
}
