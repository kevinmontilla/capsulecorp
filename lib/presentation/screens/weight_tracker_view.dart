import '../../core/config/theme/ship_palette.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:async';
import 'package:intl/intl.dart';
import '../../core/config/theme/app_colors.dart';
import '../widgets/ship_kit.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/sync_service.dart';

// --- Model ---
class WeightEntry {
  final String id;
  final DateTime date;
  final double weight;

  WeightEntry({required this.id, required this.date, required this.weight});

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date.toIso8601String(),
    'weight': weight,
  };

  factory WeightEntry.fromJson(Map<String, dynamic> json) => WeightEntry(
    id: json['id'],
    date: DateTime.parse(json['date']),
    weight: json['weight'].toDouble(),
  );
}

class WeightTrackerView extends StatefulWidget {
  final VoidCallback? onBack;
  const WeightTrackerView({super.key, this.onBack});

  @override
  State<WeightTrackerView> createState() => _WeightTrackerViewState();
}

class _WeightTrackerViewState extends State<WeightTrackerView> {
  List<WeightEntry> _entries = [];
  bool _showAll = false;
  double? _targetWeight;

  late StreamSubscription<String> _syncSub;

  @override
  void initState() {
    super.initState();
    _targetWeight = StorageService().getDouble('user_target_weight');
    _loadData();
    
    _syncSub = SyncService().onSyncUpdate.listen((key) {
      if (key == 'weight_log_v1') {
        if (mounted) _loadData();
      }
    });
  }

  @override
  void dispose() {
    _syncSub.cancel();
    super.dispose();
  }

  void _loadData() {
    final jsonStr = StorageService().getString('weight_log_v1');
    if (jsonStr != null) {
      try {
        final List<dynamic> decoded = jsonDecode(jsonStr);
        setState(() {
          _entries = decoded.map((e) => WeightEntry.fromJson(e)).toList();
          // Sort by date ascending
          _entries.sort((a, b) => a.date.compareTo(b.date));
        });
      } catch (e) {
        _seedData();
      }
    } else {
      _seedData();
    }
  }

  void _seedData() {
    setState(() {
      _entries = [];
    });
  }

  void _saveData() {
    final jsonStr = jsonEncode(_entries.map((e) => e.toJson()).toList());
    StorageService().setString('weight_log_v1', jsonStr);
  }

  void _addEntry(double weight, {DateTime? date}) {
    final newEntry = WeightEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      date: date ?? DateTime.now(),
      weight: weight,
    );
    setState(() {
      _entries.add(newEntry);
      _entries.sort((a, b) => a.date.compareTo(b.date));
    });
    _saveData();
    SyncService().pushWeightLog(newEntry.toJson());
  }

  void _editEntry(WeightEntry entry, double newWeight, DateTime newDate) {
    final newEntry = WeightEntry(id: entry.id, date: newDate, weight: newWeight);
    setState(() {
      final index = _entries.indexWhere((e) => e.id == entry.id);
      if (index != -1) {
        _entries[index] = newEntry;
        _entries.sort((a, b) => a.date.compareTo(b.date));
      }
    });
    _saveData();
    SyncService().pushWeightLog(newEntry.toJson());
  }

  void _deleteEntry(String id) {
    setState(() {
        _entries.removeWhere((e) => e.id == id);
    });
    _saveData();
    SyncService().deleteWeightLog(id);
  }

  Widget _kiloField(TextEditingController controller) => TextField(
        controller: controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
        textAlign: TextAlign.center,
        decoration: const InputDecoration(hintText: '00.0', suffixText: 'kg'),
      );

  static double? _kilos(TextEditingController c) {
    final v = double.tryParse(c.text.replaceAll(',', '.'));
    return v != null && v > 0 ? v : null;
  }

  void _weightDialog(WeightEntry? entry) {
    final controller = TextEditingController(text: entry?.weight.toString());
    DateTime date = entry?.date ?? DateTime.now();
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => ShipDialog(
          title: entry == null ? 'Registrar peso' : 'Editar peso',
          actions: [
            if (entry == null)
              ShipAction('Cancelar', () => Navigator.pop(context), kind: ShipActionKind.plain)
            else
              ShipAction('Eliminar', () {
                _deleteEntry(entry.id);
                Navigator.pop(context);
              }, kind: ShipActionKind.danger),
            ShipAction('Guardar', () {
              final val = _kilos(controller);
              if (val == null) return;
              if (entry == null) {
                _addEntry(val, date: date);
              } else {
                _editEntry(entry, val, date);
              }
              Navigator.pop(context);
            }),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _kiloField(controller),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(2000),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) setStateDialog(() => date = picked);
                },
                icon: const Icon(Icons.calendar_today, size: 17),
                label: Text(DateFormat('dd/MM/yyyy').format(date)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showTargetWeightDialog() {
    final controller = TextEditingController(text: _targetWeight?.toString() ?? '');
    showDialog(
      context: context,
      builder: (context) => ShipDialog(
        title: 'Peso objetivo',
        actions: [
          if (_targetWeight != null)
            ShipAction('Quitar', () {
              StorageService().remove('user_target_weight');
              setState(() => _targetWeight = null);
              Navigator.pop(context);
            }, kind: ShipActionKind.danger)
          else
            ShipAction('Cancelar', () => Navigator.pop(context), kind: ShipActionKind.plain),
          ShipAction('Guardar', () {
            final val = _kilos(controller);
            if (val == null) return;
            StorageService().setDouble('user_target_weight', val);
            setState(() => _targetWeight = val);
            Navigator.pop(context);
          }),
        ],
        child: _kiloField(controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    // Del más reciente al más antiguo.
    final history = _entries.reversed.toList();
    final visible = _showAll ? history : history.take(6).toList();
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
                    title: 'Peso',
                    onBack: widget.onBack ?? () => Navigator.pop(context),
                    actions: [
                      TextButton.icon(
                        onPressed: _showTargetWeightDialog,
                        icon: const Icon(Icons.flag, size: 18),
                        label: const Text('Objetivo',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: _WeightScreen(entries: _entries, targetWeight: _targetWeight),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: ShipButton(
                      label: _entries.isEmpty ? 'Anotar el primer peso' : 'Anotar peso',
                      icon: Icons.add,
                      onTap: () => _weightDialog(null),
                    ),
                  ),
                ],
              ),
              if (history.isNotEmpty) ...[
                const SizedBox(height: 16),
                ShipConsole(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
                      child: Text('Historial',
                          style: TextStyle(
                              color: ship.ink, fontSize: 17, fontWeight: FontWeight.w700)),
                    ),
                    for (final (i, e) in visible.indexed)
                      _WeightRow(
                        entry: e,
                        previous: i + 1 < history.length ? history[i + 1] : null,
                        onTap: () => _weightDialog(e),
                      ),
                    if (history.length > 6)
                      TextButton(
                        style: TextButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                        onPressed: () => setState(() => _showAll = !_showAll),
                        child: Text(_showAll ? 'Ver menos' : 'Ver los ${history.length} registros',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

const _months = [
  'ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic' //
];
String _day(DateTime d) => '${d.day} ${_months[d.month - 1]}';

/// Diferencia con signo: «+0.4 kg», «−1.2 kg».
String _delta(double v) =>
    '${v > 0 ? '+' : v < 0 ? '−' : ''}${v.abs().toStringAsFixed(1)} kg';

/// Un registro. Tocar para corregirlo o borrarlo.
class _WeightRow extends StatelessWidget {
  final WeightEntry entry;
  final WeightEntry? previous;
  final VoidCallback onTap;
  const _WeightRow({required this.entry, required this.previous, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
        child: Row(
          children: [
            Expanded(
              child: Text('${_day(entry.date)} ${entry.date.year}',
                  style: TextStyle(color: ship.inkSoft, fontSize: 15)),
            ),
            Text(previous == null ? 'Inicial' : _delta(entry.weight - previous!.weight),
                style: TextStyle(color: ship.inkSoft, fontSize: 14)),
            SizedBox(
              width: 86,
              child: Text('${entry.weight.toStringAsFixed(1)} kg',
                  textAlign: TextAlign.right,
                  style: TextStyle(color: ship.ink, fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            Icon(Icons.chevron_right, color: ship.inkSoft, size: 20),
          ],
        ),
      ),
    );
  }
}

/// Pantalla con el peso actual, el objetivo y la gráfica.
class _WeightScreen extends StatefulWidget {
  final List<WeightEntry> entries;
  final double? targetWeight;
  const _WeightScreen({required this.entries, this.targetWeight});

  @override
  State<_WeightScreen> createState() => _WeightScreenState();
}

class _WeightScreenState extends State<_WeightScreen> {
  int _viewMode = 1; // 0 esta semana, 1 últimos 30 días con registro.

  static const _soft = TextStyle(color: AppColors.crtSubtext, fontSize: 14);

  @override
  Widget build(BuildContext context) {
    if (widget.entries.isEmpty) {
      return const ShipScreen(
        padding: EdgeInsets.symmetric(vertical: 34, horizontal: 20),
        child: Text('Todavía no hay registros. Anota el primero para ver tu evolución.',
            textAlign: TextAlign.center, style: _soft),
      );
    }
    final latest = widget.entries.last;
    final first = widget.entries.first;
    final target = widget.targetWeight;

    List<FlSpot> spots = [];
    Map<int, String> xLabels = {};
    
    bool hasData = false;

    if (_viewMode == 0) {
      // --- WEEKLY LOGIC (Mon-Sun) ---
      final now = DateTime.now();
      final currentMonday = now.subtract(Duration(days: now.weekday - 1));
      final startOfWeek = DateTime(currentMonday.year, currentMonday.month, currentMonday.day);
      final endOfWeek = startOfWeek.add(const Duration(days: 7));

      Map<int, double> weeklyData = {};
      for (var entry in widget.entries) {
        if (entry.date.isAfter(startOfWeek.subtract(const Duration(seconds: 1))) && 
            entry.date.isBefore(endOfWeek)) {
          int index = entry.date.weekday - 1;
          weeklyData[index] = entry.weight;
        }
      }

      weeklyData.forEach((index, weight) {
        spots.add(FlSpot(index.toDouble(), weight));
      });
      spots.sort((a, b) => a.x.compareTo(b.x));
      
      // X Labels are fixed Mon..Sun
      xLabels = {
        0: 'Lun', 1: 'Mar', 2: 'Mié', 3: 'Jue', 4: 'Vie', 5: 'Sáb', 6: 'Dom'
      };

    } else if (_viewMode == 1) {
       // --- LAST 30 RECORDED DAYS LOGIC ---
       // User requirement: "Show the last 30 days IN WHICH records exist".
       // If fewer than 30, show what is available.
       
       // 1. Group by Day (yyyy-MM-dd) to avoid duplicates and get daily latest
       Map<String, WeightEntry> dailyEntries = {};
       
       for (var entry in widget.entries) {
          final key = DateFormat('yyyy-MM-dd').format(entry.date);
          // Keep latest per day
          if (!dailyEntries.containsKey(key) || entry.date.isAfter(dailyEntries[key]!.date)) {
            dailyEntries[key] = entry;
          }
       }
       
       // 2. Sort keys chronologically
       final sortedKeys = dailyEntries.keys.toList()..sort();
       
       // 3. Take last 30
       final startIdx = sortedKeys.length > 30 ? sortedKeys.length - 30 : 0;
       final last30Keys = sortedKeys.sublist(startIdx);
       
       // 4. Create Spots
       for (int i = 0; i < last30Keys.length; i++) {
         final key = last30Keys[i];
         final entry = dailyEntries[key]!;
         spots.add(FlSpot(i.toDouble(), entry.weight));
         
         // Labels: Show maybe 4-5 labels sparsely?
         if (i == 0 || i == last30Keys.length - 1 || i == (last30Keys.length / 2).round()) {
           xLabels[i] = _day(entry.date);
         }
       }
    }

    if (spots.isNotEmpty) {
      hasData = true;
    }

    double minWeight = double.infinity;
    double maxWeight = double.negativeInfinity;
    if (spots.isNotEmpty) {
      for (var spot in spots) {
        if (spot.y < minWeight) minWeight = spot.y;
        if (spot.y > maxWeight) maxWeight = spot.y;
      }
    }
    if (widget.targetWeight != null) {
      if (widget.targetWeight! < minWeight) minWeight = widget.targetWeight!;
      if (widget.targetWeight! > maxWeight) maxWeight = widget.targetWeight!;
    }
    
    // Fallbacks if no data and no target
    if (minWeight == double.infinity) minWeight = 0;
    if (maxWeight == double.negativeInfinity) maxWeight = 100;
    
    // Add Padding to Y Axis
    if (minWeight == maxWeight) {
      if (minWeight == 0) {
        maxWeight = 10;
      } else {
        minWeight -= 5;
        maxWeight += 5;
      }
    } else {
      double range = maxWeight - minWeight;
      minWeight -= range * 0.5;
      maxWeight += range * 0.5;
      if (minWeight < 0) minWeight = 0;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ShipScreen(
          padding: const EdgeInsets.fromLTRB(18, 14, 10, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Peso actual', style: _soft),
              Text('${latest.weight.toStringAsFixed(1)} kg',
                  style: const TextStyle(
                      color: AppColors.crtTextGreen,
                      fontSize: 42,
                      height: 1.15,
                      fontWeight: FontWeight.w900)),
              if (widget.entries.length > 1)
                Text('${_delta(latest.weight - first.weight)} desde el ${_day(first.date)}',
                    style: _soft),
              if (target != null)
                Text(
                    (latest.weight - target).abs() < 0.05
                        ? 'Objetivo de ${target.toStringAsFixed(1)} kg cumplido'
                        : 'Objetivo ${target.toStringAsFixed(1)} kg: faltan '
                            '${(latest.weight - target).abs().toStringAsFixed(1)} kg',
                    style: _soft),
              const SizedBox(height: 14),
              SizedBox(
                height: 170,
                child: hasData
                    ? LineChart(_chart(spots, xLabels, minWeight, maxWeight))
                    : const Center(child: Text('Sin registros esta semana.', style: _soft)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ShipTabs(
          items: const [(null, 'Esta semana'), (null, 'Últimos 30')],
          index: _viewMode,
          onChanged: (i) => setState(() => _viewMode = i),
        ),
      ],
    );
  }

  LineChartData _chart(
          List<FlSpot> spots, Map<int, String> labels, double minWeight, double maxWeight) =>
      LineChartData(
        minY: minWeight,
        maxY: maxWeight,
        minX: 0,
        maxX: _viewMode == 0 ? 6 : spots.length.toDouble() - 1,
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: AppColors.crtGrid, strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(),
          topTitles: const AxisTitles(),
          rightTitles: AxisTitles(
              sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 44,
                  getTitlesWidget: (v, meta) => v == meta.max || v == meta.min
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Text(v.toStringAsFixed(1), softWrap: false, style: _axis)))),
          bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                  showTitles: true,
                  interval: 1,
                  reservedSize: 28,
                  getTitlesWidget: (v, meta) => v % 1 != 0 || labels[v.toInt()] == null
                      ? const SizedBox.shrink()
                      : SideTitleWidget(
                          meta: meta,
                          fitInside: SideTitleFitInsideData.fromTitleMeta(meta),
                          child: Text(labels[v.toInt()]!, style: _axis)))),
        ),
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
                LineTooltipItem('${s.y.toStringAsFixed(1)} kg',
                    const TextStyle(color: AppColors.crtTextGreen, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            preventCurveOverShooting: true,
            color: AppColors.crtTextGreen,
            barWidth: 2.5,
            dotData: FlDotData(
                getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                    radius: 3.5, color: AppColors.crtTextGreen, strokeWidth: 0)),
          ),
        ],
        extraLinesData: ExtraLinesData(horizontalLines: [
          if (widget.targetWeight != null)
            HorizontalLine(
              y: widget.targetWeight!,
              color: AppColors.actionOrange,
              strokeWidth: 1.5,
              dashArray: [5, 5],
              label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.topLeft,
                  style: const TextStyle(color: AppColors.actionOrange, fontSize: 13),
                  labelResolver: (_) => 'Objetivo'),
            ),
        ]),
      );

  static const _axis = TextStyle(color: AppColors.crtSubtext, fontSize: 13);
}
