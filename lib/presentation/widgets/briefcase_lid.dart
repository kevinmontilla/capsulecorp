import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/config/theme/app_colors.dart';
import '../../core/config/theme/ship_palette.dart';
import 'ship_kit.dart';

/// Maletín abierto en vertical: [lid] es la cara interior de la tapa, [base] el
/// fondo, y el asa y los cierres quedan abajo.
///
/// Se abre como uno de verdad: saltan los cierres, la tapa se levanta hacia
/// quien mira girando sobre la bisagra y cae arriba, donde se queda.
/// Un toque lo abre del todo.
class Briefcase extends StatefulWidget {
  final Widget lid;
  final Widget base;

  /// Empieza cerrado y se abre al estar [ready].
  final bool animate;
  final bool ready;

  const Briefcase({
    super.key,
    required this.lid,
    required this.base,
    this.animate = true,
    this.ready = true,
  });

  @override
  State<Briefcase> createState() => _BriefcaseState();
}

class _BriefcaseState extends State<Briefcase> with SingleTickerProviderStateMixin {
  // La primera vez se disfruta; las siguientes, no se hace esperar.
  static bool _seen = false;

  static const double _radius = 26;
  static const double _wall = 16;
  static const double _lidHeight = 176;

  late final _open = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _seen ? 620 : 1050),
  );
  late final _latch =
      CurvedAnimation(parent: _open, curve: const Interval(0.06, 0.26, curve: Curves.easeOutBack));
  late final _turn =
      CurvedAnimation(parent: _open, curve: const Interval(0.24, 1, curve: Curves.easeInOutSine));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _start();
  }

  @override
  void didUpdateWidget(Briefcase old) {
    super.didUpdateWidget(old);
    _start();
  }

  void _start() {
    if (_open.value > 0 || _open.isAnimating) return;
    if (!widget.animate || MediaQuery.of(context).disableAnimations) {
      _open.value = 1;
    } else if (widget.ready) {
      _seen = true;
      HapticFeedback.selectionClick();
      _open.forward();
    }
  }

  @override
  void dispose() {
    _latch.dispose();
    _turn.dispose();
    _open.dispose();
    super.dispose();
  }

  /// Giro con el borde libre acercándose a quien mira: crece un 16 %.
  static Matrix4 _swing(double angle, double height) => Matrix4.identity()
    ..setEntry(3, 2, 0.14 / height)
    ..rotateX(angle);

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    return AnimatedBuilder(
      animation: _open,
      builder: (context, _) {
        final angle = _turn.value * math.pi;
        final closed = angle < math.pi / 2;
        final still = _open.value >= 1;
        return GestureDetector(
          onTap: still ? null : () => _open.value = 1,
          child: AbsorbPointer(
            absorbing: !still,
            // Cerrado está centrado; baja a su sitio al desplegarse la tapa.
            child: Transform.translate(
              offset: Offset(0, -_lidHeight / 2 * (1 - _turn.value)),
              child: Column(
                children: [
                  Opacity(
                    opacity: closed ? 0 : 1,
                    child: Transform(
                      alignment: Alignment.bottomCenter,
                      transform: _swing(math.pi - angle, _lidHeight),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          HullPanel(
                              radius: _radius, padding: EdgeInsets.zero, child: widget.lid),
                          if (!still)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(_radius),
                                    color: const Color(0xFF26324A)
                                        .withValues(alpha: math.sin(angle) * 0.38),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const _Hinges(),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) => Stack(
                        clipBehavior: Clip.none,
                        fit: StackFit.expand,
                        children: [
                          widget.base,
                          if (closed) ..._outside(ship, angle, box.maxHeight),
                        ],
                      ),
                    ),
                  ),
                  _Clasps(open: _latch.value),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// La tapa por fuera, con su canto, hasta quedar de perfil.
  List<Widget> _outside(ShipPalette ship, double angle, double height) {
    final near = 1 / (1 - 0.14 * math.sin(angle));
    final edge = height * math.cos(angle) * near;
    final wall = _wall * math.sin(angle);
    return [
      // Sombra que la tapa deja sobre las cápsulas, justo bajo su borde.
      Positioned.fill(
        left: 10,
        right: 10,
        top: 10,
        bottom: 12,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(17),
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: double.infinity,
              height: math.max(0, edge + wall + 36 * math.sin(angle) - 10),
              child: const ColoredBox(color: Color(0x8C070B13)),
            ),
          ),
        ),
      ),
      // Canto de la tapa.
      Positioned(
        left: 0,
        right: 0,
        top: math.max(0, edge - _radius),
        height: math.min(edge, _radius) + wall,
        child: Transform.scale(
          scaleX: near,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: ShipPalette.edgeOf(ship.hull),
              borderRadius: BorderRadius.vertical(
                  bottom: Radius.elliptical(_radius, math.min(_radius, edge + wall))),
            ),
          ),
        ),
      ),
      Transform(
        alignment: Alignment.topCenter,
        transform: _swing(-angle, height),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: ship.hull,
            borderRadius: BorderRadius.circular(_radius),
            border: Border.all(color: ship.line, width: 1.5),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            // Marco estampado, para que se lea como tapa y no como tarjeta.
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(_radius - 10),
                border: Border.all(color: ship.line, width: 2),
              ),
              child: const Center(child: ShipEmblem(size: 132)),
            ),
          ),
        ),
      ),
    ];
  }
}

/// Bisagras entre la tapa y el fondo.
class _Hinges extends StatelessWidget {
  const _Hinges();

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    return SizedBox(
      height: 8,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (int i = 0; i < 2; i++)
            Container(
              width: 58,
              decoration: BoxDecoration(
                  color: ship.deckEdge, borderRadius: BorderRadius.circular(3)),
            ),
        ],
      ),
    );
  }
}

/// Asa y cierres. Cerrados muerden la tapa; abiertos cuelgan del fondo.
class _Clasps extends StatelessWidget {
  final double open;
  const _Clasps({required this.open});

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    final clasp = Transform.translate(
      offset: Offset(0, -20 + 14 * open),
      child: Container(
        width: 44,
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: ship.deckEdge,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: ship.deckLow, width: 1.5),
        ),
        child: Container(
          width: 20,
          height: 4,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            color: open > 0.5 ? AppColors.actionOrange : ship.deckLow,
          ),
        ),
      ),
    );
    return SizedBox(
      height: 24,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          clasp,
          CustomPaint(size: const Size(150, 24), painter: _HandlePainter(ship)),
          clasp,
        ],
      ),
    );
  }
}

class _HandlePainter extends CustomPainter {
  final ShipPalette ship;
  const _HandlePainter(this.ship);

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height - 8;
    final arch = Path()
      ..moveTo(12, 0)
      ..lineTo(12, y - 9)
      ..quadraticBezierTo(12, y, 24, y)
      ..lineTo(size.width - 24, y)
      ..quadraticBezierTo(size.width - 12, y, size.width - 12, y - 9)
      ..lineTo(size.width - 12, 0);
    canvas.drawPath(
        arch,
        Paint()
          ..color = ship.line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9);
    final grip = Rect.fromCenter(center: Offset(size.width / 2, y), width: 86, height: 14);
    canvas.drawRRect(
        RRect.fromRectAndRadius(grip, const Radius.circular(7)), Paint()..color = ship.deckEdge);
    final rib = Paint()..color = ship.deckLow;
    for (int i = 0; i < 7; i++) {
      canvas.drawRect(Rect.fromLTWH(grip.left + 16 + i * 8.6, y - 4, 2, 8), rib);
    }
  }

  @override
  bool shouldRepaint(_HandlePainter old) => old.ship != ship;
}
