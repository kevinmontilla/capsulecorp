import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/theme/app_colors.dart';
import '../../core/config/theme/ship_palette.dart';
import '../../data/repository/exercise_repository.dart';
import '../../data/models/exercise_model.dart';
import '../../core/services/gamification_service.dart';
import '../providers/metrics_provider.dart';
import 'weight_tracker_view.dart';
import '../../core/services/exercise_catalog.dart';
import '../widgets/exercise_progress.dart';
import '../widgets/ship_kit.dart';

class StatsView extends ConsumerStatefulWidget {
  final Function(int)? onNavigate;
  const StatsView({super.key, this.onNavigate});

  @override
  ConsumerState<StatsView> createState() => _StatsViewState();
}

class _StatsViewState extends ConsumerState<StatsView> {
  int _currentTab = 0; // 0 medidor, 1 registros, 2 cuerpo.
  bool _useClassicGauge = false; // El medidor clásico se conserva a petición.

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
    final ship = ShipPalette.of(context);
    return Scaffold(
      backgroundColor: ship.wall,
      body: ShipBackdrop(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 110),
            children: [
              ShipConsole(
                children: [
                  ShipHeader(
                    title: 'Poder',
                    actions: [
                      if (_currentTab == 0)
                        IconButton(
                          tooltip: 'Cambiar medidor',
                          icon: Icon(_useClassicGauge ? Icons.radar : Icons.linear_scale,
                              color: ship.ink),
                          onPressed: () => setState(() => _useClassicGauge = !_useClassicGauge),
                        ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: ShipTabs(
                      items: const [
                        (null, 'Scouter'),
                        (null, 'Registros'),
                        (null, 'Cuerpo'),
                      ],
                      index: _currentTab,
                      onChanged: (i) => setState(() => _currentTab = i),
                    ),
                  ),
                  ...switch (_currentTab) {
                    0 => _scouter(),
                    1 => _records(ship),
                    _ => _bodyStats(),
                  },
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _scouter() => [
        Padding(
          padding: const EdgeInsets.all(12),
          child: _useClassicGauge
              ? _ClassicTransformationGauge(powerLevel: _powerLevel)
              : _ScouterTransformationGauge(powerLevel: _powerLevel),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: _PowerTrend(
            history: _powerHistory,
            trend: _powerTrend,
            isWeekly: _isWeeklyPower,
            onToggle: () {
              _isWeeklyPower = !_isWeeklyPower;
              _loadData();
            },
          ),
        ),
        // De dónde sale el poder, para que el número se entienda.
        for (final e in GamificationService().getPowerBreakdown().entries)
          if (e.value.round() != 0)
            _MetricRow(e.key, '${e.value > 0 ? '+' : ''}${e.value.round()}',
                accent: e.value > 0 ? AppColors.actionMintAccent : AppColors.danger),
      ];

  List<Widget> _records(ShipPalette ship) {
    bool inMonth(ExerciseLog l) =>
        l.date.year == _selectedDate.year && l.date.month == _selectedDate.month;
    final rows = [
      for (final e in _exercises)
        if (e.logs.any(inMonth))
          (e, e.logs.where(inMonth).reduce((a, b) => b.date.isBefore(a.date) ? a : b))
    ]..sort((a, b) => b.$2.date.compareTo(a.$2.date));
    return [
      _MonthSelector(
          selectedDate: _selectedDate,
          onMonthSelected: (d) => setState(() => _selectedDate = d)),
      if (rows.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
          child: Text('Sin registros este mes.',
              textAlign: TextAlign.center,
              style: TextStyle(color: ship.inkSoft, fontSize: 15)),
        ),
      for (final (e, log) in rows)
        _MetricRow(ExerciseCatalog.nameFor(e.id, e.name), '${log.value.round()} pts',
            dot: muscleColor(e.muscleGroup), onTap: () => showExerciseProgress(context, e)),
      Padding(
        padding: const EdgeInsets.all(12),
        child: ShipButton(
          label: 'Nuevo registro',
          icon: Icons.add,
          onTap: () => showShipSheet(
            context,
            title: 'Nuevo registro',
            builder: (context) => _AddRecordForm(onSave: _addNewRecord),
          ),
        ),
      ),
    ];
  }

  List<Widget> _bodyStats() {
    final metrics = ref.watch(metricsProvider(_selectedDate));
    final weight = GamificationService().getLatestWeight();
    return [
      _MetricRow('Fuerza', '${(metrics.forceVolume / 1000).toStringAsFixed(1)} t'),
      _MetricRow('Resistencia', '${metrics.cardioMinutes.toStringAsFixed(0)} min'),
      _MetricRow('Músculo más trabajado', _sentence(metrics.favoriteMuscle)),
      _MetricRow(
        'Peso',
        weight > 0 ? '${weight.toStringAsFixed(1)} kg' : 'Anotar',
        onTap: () {
          if (widget.onNavigate != null) {
            widget.onNavigate!(1);
          } else {
            Navigator.push(
                    context, MaterialPageRoute(builder: (context) => const WeightTrackerView()))
                .then((_) => _loadData());
          }
        },
      ),
    ];
  }
}

class _PowerForm {
  final double from;
  final String name;
  final Color color;
  const _PowerForm(this.from, this.name, this.color);
}

const _forms = [
  _PowerForm(0, 'Base', AppColors.crtTextGreen),
  _PowerForm(1000, 'Kaioken', Color(0xFFFF7A6B)),
  _PowerForm(3000, 'SSJ 1', Color(0xFFFFE066)),
  _PowerForm(6000, 'SSJ 2/3', Color(0xFFFFB545)),
  _PowerForm(15000, 'SSJ God', Color(0xFFFF8590)),
  _PowerForm(30000, 'SSJ Blue', Color(0xFF6FD3F2)),
  _PowerForm(45000, 'Ultra', Color(0xFFD5C6FF)),
];

_PowerForm _formFor(double power) => _forms.lastWhere((f) => power >= f.from);

/// Fila de dato de la consola.
class _MetricRow extends StatelessWidget {
  final String label, value;
  final Color? accent;
  final Color? dot;
  final VoidCallback? onTap;
  const _MetricRow(this.label, this.value, {this.accent, this.dot, this.onTap});

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 50),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Row(
            children: [
              if (dot != null) ...[ShipLed(color: dot!, size: 10), const SizedBox(width: 12)],
              Expanded(child: Text(label, style: TextStyle(color: ship.ink, fontSize: 15.5))),
              const SizedBox(width: 12),
              Text(value,
                  style: TextStyle(
                      color: accent == null ? ship.ink : ship.readable(accent!),
                      fontSize: 16,
                      fontWeight: FontWeight.w700)),
              if (onTap != null) Icon(Icons.chevron_right, color: ship.inkSoft),
            ],
          ),
        ),
      ),
    );
  }
}

/// Medidor del scouter: anillos y un barrido que gira.
class _ScouterTransformationGauge extends StatefulWidget {
  final double powerLevel;
  const _ScouterTransformationGauge({required this.powerLevel});

  @override
  State<_ScouterTransformationGauge> createState() => _ScouterTransformationGaugeState();
}

class _ScouterTransformationGaugeState extends State<_ScouterTransformationGauge>
    with SingleTickerProviderStateMixin {
  late final _sweep = AnimationController(vsync: this, duration: const Duration(seconds: 5));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.of(context).disableAnimations ? _sweep.stop() : _sweep.repeat();
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final form = _formFor(widget.powerLevel);
    return ShipScreen(
      padding: EdgeInsets.zero,
      child: SizedBox(
        height: 230,
        width: double.infinity,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _ScouterRadarPainter(_sweep, form.color),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Nivel de poder',
                    style: TextStyle(color: AppColors.crtSubtext, fontSize: 14)),
                Text('${widget.powerLevel.round()}',
                    style: TextStyle(
                        color: form.color,
                        fontSize: 48,
                        height: 1.15,
                        fontWeight: FontWeight.w900)),
                Text(form.name,
                    style: TextStyle(
                        color: form.color, fontSize: 16, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScouterRadarPainter extends CustomPainter {
  final Animation<double> sweep;
  final Color color;
  _ScouterRadarPainter(this.sweep, this.color) : super(repaint: sweep);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.height / 2 - 10;
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), sweep.value * 2 * math.pi, 0.7, true,
        Paint()..color = color.withValues(alpha: 0.13));
    final ring = Paint()
      ..color = AppColors.crtGrid
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(c, r, ring);
    canvas.drawCircle(c, r * 0.72, ring);
    for (int i = 0; i < 36; i++) {
      final a = i * math.pi / 18;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + d * (r - (i % 3 == 0 ? 9 : 5)), c + d * r, ring);
    }
  }

  @override
  bool shouldRepaint(_ScouterRadarPainter old) => old.color != color;
}

/// Medidor clásico: avance hacia la siguiente transformación.
class _ClassicTransformationGauge extends StatelessWidget {
  final double powerLevel;
  const _ClassicTransformationGauge({required this.powerLevel});

  @override
  Widget build(BuildContext context) {
    final form = _formFor(powerLevel);
    final next = _forms.where((f) => f.from > powerLevel).firstOrNull;
    final progress = next == null ? 1.0 : (powerLevel - form.from) / (next.from - form.from);
    return ShipScreen(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Transformación',
                    style: TextStyle(color: AppColors.crtSubtext, fontSize: 14)),
              ),
              Text(form.name,
                  style: TextStyle(
                      color: form.color, fontSize: 17, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 12),
          // Veinte celdas: se llenan según te acercas.
          Row(
            children: [
              for (int i = 0; i < 20; i++)
                Expanded(
                  child: Container(
                    height: 16,
                    margin: EdgeInsets.only(left: i == 0 ? 0 : 3),
                    color: i < (progress * 20).ceil() ? form.color : AppColors.crtGrid,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
              next == null
                  ? 'Nivel máximo'
                  : 'Faltan ${(next.from - powerLevel).ceil()} para ${next.name}',
              style: const TextStyle(color: AppColors.crtSubtext, fontSize: 14)),
        ],
      ),
    );
  }
}

class _PowerTrend extends StatelessWidget {
  final List<double> history;
  final String trend;
  final bool isWeekly;
  final VoidCallback onToggle;
  const _PowerTrend(
      {required this.history,
      required this.trend,
      required this.isWeekly,
      required this.onToggle});

  @override
  Widget build(BuildContext context) => ShipScreen(
        padding: const EdgeInsets.fromLTRB(18, 6, 8, 16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(trend.length > 5 ? 'Evolución' : 'Evolución $trend',
                      style: const TextStyle(color: AppColors.crtSubtext, fontSize: 14)),
                ),
                TextButton.icon(
                  onPressed: onToggle,
                  icon: const Icon(Icons.swap_horiz, size: 18, color: AppColors.actionOrange),
                  label: Text(isWeekly ? 'Semanal' : 'Mensual',
                      style: const TextStyle(
                          color: AppColors.actionOrange,
                          fontSize: 14,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 90,
              child: LineChart(
                LineChartData(
                  gridData: const FlGridData(show: false),
                  titlesData: const FlTitlesData(show: false),
                  borderData: FlBorderData(show: false),
                  lineTouchData: LineTouchData(
                      getTouchedSpotIndicator: (_, spots) => [
                        for (final _ in spots)
                          const TouchedSpotIndicatorData(
                              FlLine(color: AppColors.crtSubtext, strokeWidth: 1), FlDotData(show: true)),
                      ],
                      touchTooltipData: LineTouchTooltipData(
                        getTooltipColor: (_) => AppColors.crtGrid,
                        fitInsideHorizontally: true,
                        fitInsideVertically: true,
                        getTooltipItems: (spots) => [
                          for (final s in spots)
                            LineTooltipItem('${s.y.round()}',
                                const TextStyle(color: AppColors.crtTextGreen, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  minY: 0,
                  lineBarsData: [
                    LineChartBarData(
                      spots: history.isEmpty
                          ? const [FlSpot(0, 0)]
                          : [for (final (i, v) in history.indexed) FlSpot(i.toDouble(), v)],
                      isCurved: true,
                      preventCurveOverShooting: true,
                      color: AppColors.crtTextGreen,
                      barWidth: 2.5,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(show: true, color: AppColors.crtGrid),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}

class _MonthSelector extends StatelessWidget {
  final DateTime selectedDate;
  final Function(DateTime) onMonthSelected;
  const _MonthSelector({required this.selectedDate, required this.onMonthSelected});

  static const _names = [
    'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic' //
  ];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final months = [for (int i = 5; i >= 0; i--) DateTime(now.year, now.month - i)];
    return Padding(
      padding: const EdgeInsets.all(12),
      child: ShipTabs(
        items: [for (final m in months) (null, _names[m.month - 1])],
        index: months.indexWhere(
            (m) => m.year == selectedDate.year && m.month == selectedDate.month),
        onChanged: (i) => onMonthSelected(months[i]),
      ),
    );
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
    if (exercises.isNotEmpty) { _selectedExerciseId = exercises.first.id; } else { _isNewExercise = true; }
  }

  @override
  Widget build(BuildContext context) {
    final exercises = ExerciseRepository().getAll();
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => setState(() => _isNewExercise = !_isNewExercise), 
                child: Text(_isNewExercise ? 'Elegir uno existente' : 'Crear ejercicio'),
              )
            ],
          ),
          const SizedBox(height: 16),
          if (!_isNewExercise)
            DropdownButtonFormField<String>(
              value: _selectedExerciseId,
              decoration: const InputDecoration(labelText: 'Seleccionar Ejercicio'),
              items: exercises.map((e) => DropdownMenuItem(value: e.id, child: Text(ExerciseCatalog.nameFor(e.id, e.name)))).toList(),
              onChanged: (v) => setState(() => _selectedExerciseId = v),
            )
          else
            Column(
              children: [
                TextField(controller: _newExerciseController, decoration: const InputDecoration(labelText: 'Nombre')),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _selectedMuscle,
                  decoration: const InputDecoration(labelText: 'Músculo'),
                  items: ['Pecho', 'Espalda', 'Piernas', 'Cardio', 'Brazos', 'Hombros'].map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                  onChanged: (v) => setState(() => _selectedMuscle = v!),
                ),
              ],
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: TextField(controller: _setsController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Series'))),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: _repsController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Reps'))),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: _weightController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Peso(kg)'))),
            ],
          ),
          const SizedBox(height: 24),
          ShipButton(
            label: 'Guardar registro',
            onTap: () {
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
                   final newEx = ExerciseModel(id: DateTime.now().millisecondsSinceEpoch.toString(), name: exerciseName, muscleGroup: muscleGroup!, logs: []);
                   ExerciseRepository().saveExercise(newEx);
                 } else {
                   if (_selectedExerciseId == null) return;
                   final ex = exercises.firstWhere((e) => e.id == _selectedExerciseId);
                   exerciseName = ex.name;
                   muscleGroup = ex.muscleGroup;
                 }
                 widget.onSave(exerciseName, muscleGroup, sets, reps, weight);
                 Navigator.pop(context);
               },
          ),
        ],
    );
  }
}

String _sentence(String s) =>
    s.length < 2 ? s : s[0].toUpperCase() + s.substring(1).toLowerCase();
