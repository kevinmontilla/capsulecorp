import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/config/theme/app_colors.dart';
import '../../core/config/theme/ship_palette.dart';
import '../../core/services/exercise_catalog.dart';
import 'capsule_datapad_dialog.dart';
import 'exercise_thumb.dart';
import 'hoi_poi_smoke_poof.dart';

/// Cápsula Hoi-Poi en su hueco del maletín.
///
/// Cuerpo cerámico con el nombre impreso, tapa del color del grupo muscular
/// con la mirilla del ejercicio, y pulsador a la derecha. El volumen se dibuja
/// con una sombra de corte limpio: sin degradados ni desenfoques.
class HoiPoiCapsuleCard extends StatefulWidget {
  /// Alto total de la fila, con el hueco.
  static const double extent = 98;

  final Map<String, dynamic> exerciseData;
  final VoidCallback? onSelect;
  final bool isFavorite;
  final VoidCallback? onFavoriteToggle;

  /// Ya está en el entrenamiento: queda su hueco en la espuma.
  final bool taken;

  /// Encendido cuando la lista está quieta: entonces se mueven los GIF.
  final ValueNotifier<bool>? playing;

  const HoiPoiCapsuleCard({
    super.key,
    required this.exerciseData,
    this.onSelect,
    this.isFavorite = false,
    this.onFavoriteToggle,
    this.playing,
    this.taken = false,
  });

  @override
  State<HoiPoiCapsuleCard> createState() => _HoiPoiCapsuleCardState();
}

class _HoiPoiCapsuleCardState extends State<HoiPoiCapsuleCard>
    with SingleTickerProviderStateMixin {
  // Se hunde el pulsador, tiembla y la tapa se separa del cuerpo.
  late final _open = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
    reverseDuration: const Duration(milliseconds: 180),
  );
  late final Animation<double> _push = CurvedAnimation(
      parent: _open, curve: const Interval(0, 0.35, curve: Curves.easeOut));
  late final Animation<double> _split = CurvedAnimation(
      parent: _open, curve: const Interval(0.4, 1, curve: Curves.easeOutBack));

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  Color get _color => muscleColor(widget.exerciseData['muscleGroup'] as String?);

  Future<void> _activate() async {
    if (_open.isAnimating) return;
    HapticFeedback.lightImpact();
    if (!MediaQuery.of(context).disableAnimations) {
      await _open.forward();
      if (!mounted) return;
    }
    HapticFeedback.mediumImpact();
    final box = context.findRenderObject() as RenderBox;
    _open.reverse();
    await showFromCapsule<void>(
      context: context,
      origin: box.localToGlobal(Offset(CapsulePainter.joint, box.size.height / 2)),
      color: _color,
      builder: (_) => CapsuleDatapadDialog(
        exerciseData: widget.exerciseData,
        onSelect: widget.onSelect,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ex = widget.exerciseData;
    final ship = ShipPalette.of(context);
    final name = ExerciseCatalog.titleOf(ex);
    final detail = '${ExerciseCatalog.label(ex['target'] ?? 'General')} · '
        '${ExerciseCatalog.label(ex['equipment'] ?? 'Sin material')}';
    return Semantics(
      button: true,
      label: name,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _activate,
        child: AnimatedBuilder(
          animation: _open,
          builder: (_, child) {
            final t = _open.value;
            return CustomPaint(
              painter: CapsulePainter(
                color: _color,
                night: ship.night,
                taken: widget.taken,
                push: _push.value,
                split: _split.value,
              ),
              child: Transform.translate(
                offset: Offset(t == 0 ? 0 : math.sin(t * math.pi * 7) * 1.6 * t, 0),
                child: child,
              ),
            );
          },
          child: widget.taken ? _slot(name) : _face(ex, name, detail),
        ),
      ),
    );
  }

  Widget _face(Map<String, dynamic> ex, String name, String detail) => Stack(
        children: [
          Positioned.fromRect(
            rect: CapsulePainter.porthole,
            child: AnimatedBuilder(
              animation: _split,
              builder: (_, child) => Transform.translate(
                  offset: Offset(-CapsulePainter.gap * _split.value, 0), child: child),
              child: ClipOval(
                child: ExerciseThumb(
                  url: ExerciseCatalog.thumbnailOf(ex),
                  gifUrl: ex['gifUrl'] as String?,
                  playing: widget.playing,
                ),
              ),
            ),
          ),
          Positioned(
            left: CapsulePainter.joint + 12,
            right: widget.onFavoriteToggle == null ? 48 : 74,
            top: 10,
            bottom: 18,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: ShipPalette.plateInk,
                        fontSize: 15,
                        height: 1.15,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFF515C72), fontSize: 13)),
              ],
            ),
          ),
          if (widget.onFavoriteToggle != null)
            Positioned(
              right: 30,
              top: 0,
              bottom: 6,
              width: 46,
              child: Semantics(
                button: true,
                checked: widget.isFavorite,
                label: 'Favorito',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onFavoriteToggle,
                  child: Icon(
                    widget.isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: widget.isFavorite
                        ? AppColors.actionOrangeDark
                        : const Color(0xFF7A8698),
                    size: 26,
                  ),
                ),
              ),
            ),
        ],
      );

  // Se puede añadir otra vez.
  Widget _slot(String name) => Padding(
        padding: const EdgeInsets.fromLTRB(30, 8, 56, 8),
        child: Row(
          children: [
            Icon(Icons.check_circle, color: _color, size: 26),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: ShipPalette.deckInk, fontSize: 15, fontWeight: FontWeight.w500)),
                  const Text('Añadido',
                      style: TextStyle(color: ShipPalette.deckSoft, fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      );
}

/// Dibuja el hueco y la cápsula. [split] separa la tapa y deja ver la luz.
class CapsulePainter extends CustomPainter {
  final Color color;
  final bool night;
  final bool taken;
  final double push;
  final double split;
  const CapsulePainter({
    required this.color,
    required this.night,
    this.taken = false,
    this.push = 0,
    this.split = 0,
  });

  static const double joint = 88;
  static const double gap = 7;
  static const Rect porthole = Rect.fromLTWH(20, 20, 54, 54);

  static const _ink = Color(0xFF10192B);

  @override
  void paint(Canvas canvas, Size size) {
    final body = Rect.fromLTRB(10, 9, size.width - 32, size.height - 13);
    final pill = RRect.fromRectAndRadius(body, Radius.circular(body.height / 2));
    final midY = body.center.dy;

    // Hueco recortado en la espuma, con la silueta de la cápsula.
    final slot = Path.combine(
      PathOperation.union,
      Path()..addRRect(pill.inflate(5)),
      Path()
        ..addRRect(RRect.fromRectAndRadius(
            Rect.fromLTRB(body.right - 20, midY - 27, size.width - 3, midY + 27),
            const Radius.circular(11))),
    );
    canvas.drawPath(slot.shift(const Offset(0, 1.5)), Paint()..color = const Color(0xFF344056));
    canvas.drawPath(slot, Paint()..color = const Color(0xFF070B13));
    if (taken) return;

    // Pulsador: cuello y cabeza estriada.
    final x = body.right - 6 - push * 7;
    canvas.drawRect(Rect.fromLTRB(body.right - 12, midY - 13, x + 12, midY + 13),
        Paint()..color = const Color(0xFF66738A));
    final head = RRect.fromRectAndCorners(Rect.fromLTRB(x + 10, midY - 21, x + 29, midY + 21),
        topLeft: const Radius.circular(3),
        bottomLeft: const Radius.circular(3),
        topRight: const Radius.circular(9),
        bottomRight: const Radius.circular(9));
    _solid(canvas, head, const Color(0xFFC9D0D6), 7);
    for (final dx in [15.0, 20.0]) {
      canvas.drawRect(Rect.fromLTRB(x + dx, midY - 15, x + dx + 1.6, midY + 13),
          Paint()..color = const Color(0xFF7D8A9B));
    }

    // Luz de dentro, al separarse.
    if (split > 0) {
      canvas.drawRect(
          Rect.fromLTRB(joint - gap * split - 2, body.top + 3, joint + 4, body.bottom - 3),
          Paint()..color = Color.lerp(color, Colors.white, 0.85)!);
    }

    // Cuerpo cerámico.
    final shell = night ? const Color(0xFFDDE1E4) : const Color(0xFFF6F7F5);
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(joint, 0, size.width, size.height));
    _solid(canvas, pill, shell, 9);
    // Junta con la tapa.
    canvas.save();
    canvas.clipRRect(pill);
    canvas.drawRect(Rect.fromLTRB(joint, body.top, joint + 2, body.bottom), Paint()..color = _ink);
    canvas.restore();
    canvas.restore();

    // Tapa.
    canvas.save();
    canvas.translate(-gap * split, 0);
    canvas.clipRect(Rect.fromLTRB(0, 0, joint, size.height));
    _solid(canvas, pill, color, 9);
    canvas.drawArc(
        Rect.fromCircle(center: Offset(body.left + body.height / 2, midY), radius: body.height / 2 - 5),
        3.75,
        0.75,
        false,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.75)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 3);
    canvas.drawCircle(porthole.center, 30, Paint()..color = _ink);
    canvas.drawCircle(porthole.center, 27, Paint()..color = Colors.white);
    canvas.restore();
  }

  /// Color liso con la sombra propia siguiendo el contorno.
  void _solid(Canvas canvas, RRect shape, Color c, double shade) {
    canvas.save();
    canvas.clipRRect(shape);
    canvas.drawRRect(shape, Paint()..color = ShipPalette.shadeOf(c, 0.82));
    canvas.drawRRect(shape.shift(Offset(0, -shade)), Paint()..color = c);
    canvas.restore();
  }

  @override
  bool shouldRepaint(CapsulePainter old) =>
      old.color != color ||
      old.night != night ||
      old.taken != taken ||
      old.push != push ||
      old.split != split;
}
