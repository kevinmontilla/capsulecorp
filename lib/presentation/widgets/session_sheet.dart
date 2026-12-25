import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/config/theme/ship_palette.dart';
import '../../core/services/exercise_catalog.dart';
import '../../data/models/workout_session_model.dart';
import '../../data/repository/workout_repository.dart';
import '../screens/workout_session_screen.dart';
import 'ship_kit.dart';

String _number(double v) =>
    v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');

String _time(int seconds) => '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

/// Resumen de un ejercicio guardado, serie a serie.
String describeExercise(Map<String, dynamic> e) {
  final isReps = e['type'] == 'reps';
  final sets = (e['setList'] as List?)?.map((s) => Map<String, dynamic>.from(s as Map)).toList();
  final km = (e['km'] as num?)?.toDouble();
  if (!isReps) {
    return '${_time((e['durationSeconds'] as num?)?.toInt() ?? 0)}${km == null ? '' : ' · ${_number(km)} km'}';
  }
  String one(num reps, num weight) =>
      weight > 0 ? '${_number(weight.toDouble())} kg × $reps' : '$reps reps';
  if (sets == null) {
    return '${e['sets'] == 1 ? '1 serie' : '${e['sets']} series'} · ${one(e['reps'] as num? ?? 0, e['weight'] as num? ?? 0)}';
  }
  return sets
      .where((s) => s['m'] != true)
      .map((s) => one(s['r'] as num? ?? 0, s['w'] as num? ?? 0))
      .join('  ·  ');
}

/// Placa pulsable con una sesión guardada.
class SessionPlate extends StatelessWidget {
  final WorkoutSessionModel session;
  final VoidCallback onTap;
  const SessionPlate({super.key, required this.session, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    final count = session.completedExercises.length;
    return HullPanel(
      radius: 20,
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 13, 12, 13),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(session.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: ship.ink, fontSize: 16, fontWeight: FontWeight.w700)),
                    Text(
                        '${DateFormat('dd/MM/yyyy').format(session.date)} · '
                        '${session.durationMinutes} min · '
                        '${count == 1 ? '1 ejercicio' : '$count ejercicios'}',
                        style: TextStyle(color: ship.inkSoft, fontSize: 13.5)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: ship.inkSoft),
            ],
          ),
        ),
      ),
    );
  }
}

/// Detalle de una sesión guardada: repetir, corregir o borrar.
Future<void> showSessionSheet(
    BuildContext context, WorkoutSessionModel session, VoidCallback onChanged) {
  void open({required bool edit}) => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => WorkoutSessionScreen(
            routines: const [],
            editing: edit ? session : null,
            repeat: edit ? null : session,
            onCompleted: onChanged,
          ),
        ),
      );

  Future<void> repeat() async {
    if (WorkoutSessionScreen.hasDraft &&
        !await askShip(context,
            title: 'Entrenamiento a medias',
            message: 'Si empiezas otro, se pierde lo que llevabas marcado.',
            yes: 'Empezar otro',
            danger: true)) {
      return;
    }
    if (context.mounted) open(edit: false);
  }

  return showShipSheet(
    context,
    title: session.title,
    builder: (sheet) {
      final ship = ShipPalette.of(sheet);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
              '${DateFormat('dd/MM/yyyy').format(session.date)} · ${session.durationMinutes} min',
              style: TextStyle(color: ship.inkSoft, fontSize: 14.5)),
          const SizedBox(height: 10),
          InsetWell(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, e) in session.completedExercises.indexed) ...[
                  if (i > 0) const SizedBox(height: 12),
                  Text(
                      ExerciseCatalog.nameFor(
                          e['exerciseId'].toString(), (e['name'] ?? '').toString()),
                      style: TextStyle(
                          color: ship.ink, fontSize: 15.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(describeExercise(e), style: TextStyle(color: ship.inkSoft, fontSize: 14)),
                ],
                if (session.completedExercises.isEmpty)
                  Text('Sin ejercicios anotados.', style: TextStyle(color: ship.inkSoft)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (session.completedExercises.isNotEmpty) ...[
            Row(children: [
              Expanded(
                child: ShipButton(
                  label: 'Repetir',
                  icon: Icons.replay,
                  onTap: () {
                    Navigator.pop(sheet);
                    repeat();
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ShipButton(
                  label: 'Editar',
                  icon: Icons.edit,
                  kind: ShipActionKind.plain,
                  onTap: () {
                    Navigator.pop(sheet);
                    open(edit: true);
                  },
                ),
              ),
            ]),
            const SizedBox(height: 10),
          ],
          ShipButton(
            label: 'Borrar',
            icon: Icons.delete,
            kind: ShipActionKind.danger,
            onTap: () async {
              final sure = await askShip(sheet,
                  title: '¿Borrar este entrenamiento?',
                  message: 'Desaparece del historial y tu poder se recalcula. No se puede deshacer.',
                  yes: 'Borrar',
                  danger: true);
              if (!sure) return;
              await WorkoutRepository().deleteSession(session.id);
              onChanged();
              if (sheet.mounted) Navigator.pop(sheet);
            },
          ),
        ],
      );
    },
  );
}
