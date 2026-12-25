import 'package:flutter/material.dart';
import '../../core/config/theme/ship_palette.dart';
import '../../core/services/exercise_catalog.dart';
import 'ship_kit.dart';

/// Ficha del ejercicio: la despliega su cápsula.
class CapsuleDatapadDialog extends StatelessWidget {
  final Map<String, dynamic> exerciseData;
  final VoidCallback? onSelect;

  const CapsuleDatapadDialog({super.key, required this.exerciseData, this.onSelect});

  Widget _poster(Map<String, dynamic> ex) {
    const fallback =
        Center(child: Icon(Icons.fitness_center, color: Color(0xFF7A8698), size: 48));
    final url = ExerciseCatalog.thumbnailOf(ex);
    if (url == null) return fallback;
    return Image.network(url,
        fit: BoxFit.contain,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => fallback);
  }

  List<String> _parseInstructions(dynamic raw) {
    if (raw is List) {
      return raw.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
    }
    if (raw is String && raw.isNotEmpty) {
      final cleaned = raw
          .split(RegExp(r'\r?\n|\. (?=[A-ZÁÉÍÓÚ])'))
          .map((e) => e.trim())
          .where((e) => e.length > 5)
          .toList();
      return cleaned.isEmpty ? [raw] : cleaned;
    }
    return ['Haz el movimiento despacio y con la postura controlada.'];
  }

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    final ex = exerciseData;
    final steps = _parseInstructions(ex['instructions']);

    Widget fact(String label, String value) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: ship.inkSoft, fontSize: 13)),
                Text(value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(color: ship.ink, fontSize: 14.5, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        );

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 720),
        child: HullPanel(
          radius: 26,
          padding: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Banda del color de la cápsula de la que sale.
              Container(height: 8, color: muscleColor(ex['muscleGroup'] as String?)),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 8, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(ExerciseCatalog.titleOf(ex),
                          style: TextStyle(
                              color: ship.ink,
                              fontSize: 20,
                              height: 1.15,
                              fontWeight: FontWeight.w900)),
                    ),
                    IconButton(
                      tooltip: 'Cerrar',
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close, color: ship.ink),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        height: 220,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: ship.line),
                        ),
                        child: ex['gifUrl'] == null
                            ? _poster(ex)
                            : Image.network(
                                ex['gifUrl'],
                                fit: BoxFit.contain,
                                width: double.infinity,
                                height: double.infinity,
                                // La miniatura mientras llega el GIF, o si no hay red.
                                frameBuilder: (_, child, frame, __) =>
                                    frame == null ? _poster(ex) : child,
                                errorBuilder: (_, __, ___) => _poster(ex),
                              ),
                      ),
                      const SizedBox(height: 6),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            fact('Músculo', ExerciseCatalog.label(ex['target'] ?? 'General')),
                            const ShipSeam(axis: Axis.vertical),
                            fact('Material',
                                ExerciseCatalog.label(ex['equipment'] ?? 'Sin material')),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      InsetWell(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Cómo se hace',
                                style: TextStyle(
                                    color: ship.ink, fontSize: 16, fontWeight: FontWeight.w700)),
                            for (final (i, step) in steps.indexed)
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      width: 26,
                                      child: Text('${i + 1}',
                                          style: TextStyle(
                                              color: ship.inkSoft,
                                              fontSize: 15,
                                              height: 1.4,
                                              fontWeight: FontWeight.w700)),
                                    ),
                                    Expanded(
                                      child: Text(step,
                                          style: TextStyle(
                                              color: ship.ink, fontSize: 15, height: 1.4)),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Fuera del texto desplazable: siempre a mano.
              if (onSelect != null) ...[
                const ShipSeam(),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: ShipButton(
                    label: 'Añadir ejercicio',
                    icon: Icons.add,
                    onTap: () {
                      Navigator.pop(context);
                      onSelect!();
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
