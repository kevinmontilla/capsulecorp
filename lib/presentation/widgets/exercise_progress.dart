import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/config/theme/app_colors.dart';
import '../../core/config/theme/ship_palette.dart';
import '../../core/services/exercise_catalog.dart';
import '../../data/models/exercise_model.dart';
import '../../data/repository/workout_repository.dart';
import 'session_sheet.dart';
import 'ship_kit.dart';

typedef ProgressEntry = ({DateTime date, Map<String, dynamic> data});

/// Todo lo apuntado de un ejercicio, del más antiguo al más reciente: las
/// sesiones y los registros sueltos que no salieron de ninguna.
List<ProgressEntry> progressOf(ExerciseModel ex) {
  final out = <ProgressEntry>[
    for (final s in WorkoutRepository().getAll())
      for (final e in s.completedExercises)
        if (e['exerciseId'].toString() == ex.id) (date: s.date, data: e),
  ];
  final dates = {for (final e in out) e.date.millisecondsSinceEpoch};
  for (final l in ex.logs) {
    if (dates.contains(l.date.millisecondsSinceEpoch)) continue;
    out.add((
      date: l.date,
      data: {
        'type': l.type == 'Time' ? 'time' : 'reps',
        'sets': l.sets,
        'reps': l.reps,
        'weight': l.weight,
        'durationSeconds': l.durationSeconds,
      }
    ));
  }
  return out..sort((a, b) => a.date.compareTo(b.date));
}

double _of(Map<String, dynamic> e, String key) =>
    ((e['best$key'] ?? e[key.toLowerCase()]) as num?)?.toDouble() ?? 0;

/// Qué se dibuja: el peso de la mejor serie; sin peso, sus repeticiones; y
/// en los ejercicios por tiempo, los minutos.
(String, List<(DateTime, double)>) progressSeries(List<ProgressEntry> all) {
  if (all.isEmpty) return ('', []);
  final reps = all.last.data['type'] == 'reps';
  final same = all.where((e) => (e.data['type'] == 'reps') == reps);
  if (!reps) {
    return (
      'min',
      [
        for (final e in same)
          (e.date, ((e.data['durationSeconds'] as num?)?.toDouble() ?? 0) / 60)
      ]
    );
  }
  final loaded = same.any((e) => _of(e.data, 'Weight') > 0);
  return (
    loaded ? 'kg' : 'reps',
    [
      for (final e in same)
        if (!loaded || _of(e.data, 'Weight') > 0)
          (e.date, _of(e.data, loaded ? 'Weight' : 'Reps'))
    ]
  );
}

String _num(double v) =>
    v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');

/// Evolución de un ejercicio: gráfica y series de cada día.
Future<void> showExerciseProgress(BuildContext context, ExerciseModel ex) => showShipSheet(
      context,
      title: ExerciseCatalog.nameFor(ex.id, ex.name),
      builder: (sheet) {
        final ship = ShipPalette.of(sheet);
        final all = progressOf(ex);
        final (unit, points) = progressSeries(all);
        final day = DateFormat('dd/MM/yyyy');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (points.length > 1)
              ShipScreen(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        '${unit == 'min' ? 'Tiempo' : 'Mejor serie'}: '
                        'de ${_num(points.first.$2)} a ${_num(points.last.$2)} $unit',
                        style: const TextStyle(color: AppColors.crtTextGreen, fontSize: 15)),
                    const SizedBox(height: 14),
                    SizedBox(height: 120, child: _chart(points, unit)),
                  ],
                ),
              )
            else
              Text('Cuando lo hagas otro día verás aquí la gráfica.',
                  style: TextStyle(color: ship.inkSoft, fontSize: 14.5)),
            const SizedBox(height: 14),
            InsetWell(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, e) in all.reversed.take(30).indexed) ...[
                    if (i > 0) const SizedBox(height: 12),
                    Text(day.format(e.date),
                        style: TextStyle(
                            color: ship.ink, fontSize: 15, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(describeExercise(e.data),
                        style: TextStyle(color: ship.inkSoft, fontSize: 14.5, height: 1.35)),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );

Widget _chart(List<(DateTime, double)> points, String unit) {
  final start = points.first.$1;
  final values = [for (final p in points) p.$2]..sort();
  // Margen para que una subida pequeña se note sin exagerarla.
  final pad = (values.last - values.first) * 0.25 + values.last * 0.03 + 0.5;
  return LineChart(LineChartData(
    gridData: const FlGridData(show: false),
    titlesData: const FlTitlesData(show: false),
    borderData: FlBorderData(show: false),
    minY: (values.first - pad).clamp(0, double.infinity).toDouble(),
    maxY: values.last + pad,
    lineTouchData: LineTouchData(
      touchTooltipData: LineTouchTooltipData(
        getTooltipColor: (_) => AppColors.crtGrid,
        fitInsideHorizontally: true,
        fitInsideVertically: true,
        getTooltipItems: (spots) => [
          for (final s in spots)
            LineTooltipItem(
                '${_num(s.y)} $unit\n${DateFormat('dd/MM').format(points[s.spotIndex].$1)}',
                const TextStyle(color: AppColors.crtTextGreen, fontWeight: FontWeight.w700)),
        ],
      ),
    ),
    lineBarsData: [
      LineChartBarData(
        spots: [
          for (final (d, v) in points) FlSpot(d.difference(start).inMinutes / 1440, v)
        ],
        color: AppColors.crtTextGreen,
        barWidth: 2.5,
        dotData: FlDotData(
            getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                radius: 3.5, color: AppColors.crtTextGreen, strokeWidth: 0)),
        belowBarData: BarAreaData(show: true, color: AppColors.crtGrid),
      ),
    ],
  ));
}
