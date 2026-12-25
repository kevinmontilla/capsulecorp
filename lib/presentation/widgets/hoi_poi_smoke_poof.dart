import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Abre una ventana como si saliera de una cápsula: destello, humo de su color
/// y la ventana creciendo desde [origin]. Al cerrarla vuelve a encogerse allí.
Future<T?> showFromCapsule<T>({
  required BuildContext context,
  required Offset origin,
  required Color color,
  required WidgetBuilder builder,
}) {
  final still = MediaQuery.of(context).disableAnimations;
  final navigator = Navigator.of(context, rootNavigator: true);
  final box = navigator.context.findRenderObject() as RenderBox;
  final local = box.globalToLocal(origin);
  final anchor = Alignment(
      local.dx / box.size.width * 2 - 1, local.dy / box.size.height * 2 - 1);
  return navigator.push(RawDialogRoute<T>(
    barrierColor: Colors.black.withValues(alpha: 0.75),
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    transitionDuration: still ? Duration.zero : const Duration(milliseconds: 560),
    pageBuilder: (c, _, __) => SafeArea(child: Builder(builder: builder)),
    transitionBuilder: (_, animation, __, child) {
      if (still) return child;
      final closing = animation.status == AnimationStatus.reverse;
      final grow = CurvedAnimation(
        parent: animation,
        curve: const Interval(0.22, 1, curve: Curves.easeOutBack),
        reverseCurve: Curves.easeInCubic,
      );
      return Stack(
        fit: StackFit.expand,
        children: [
          FadeTransition(
            opacity: CurvedAnimation(
                parent: animation, curve: const Interval(0.2, 0.42), reverseCurve: Curves.easeIn),
            child: ScaleTransition(
              scale: Tween(begin: 0.05, end: 1.0).animate(grow),
              alignment: anchor,
              child: child,
            ),
          ),
          if (!closing)
            IgnorePointer(
              child: CustomPaint(
                painter: _BurstPainter(animation: animation, origin: local, color: color),
              ),
            ),
        ],
      );
    },
  ));
}

class _BurstPainter extends CustomPainter {
  final Animation<double> animation;
  final Offset origin;
  final Color color;
  _BurstPainter({required this.animation, required this.origin, required this.color})
      : super(repaint: animation);

  static const _count = 18;

  // Reparto fijo pero irregular, para que el humo no parezca una rueda.
  static double _noise(int i, int salt) {
    final v = math.sin(i * 127.1 + salt * 311.7) * 43758.5453;
    return v - v.floorToDouble();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    if (t <= 0 || t >= 1) return;

    // Chispas y onda: un instante.
    if (t < 0.45) {
      final k = Curves.easeOutCubic.transform(t / 0.45);
      canvas.drawCircle(
          origin,
          30 + 150 * k,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 7 * (1 - k)
            ..color = Color.lerp(Colors.white, color, k)!.withValues(alpha: 1 - k));
      final spark = Paint()
        ..color = Colors.white.withValues(alpha: 1 - k)
        ..strokeWidth = 3 * (1 - k) + 0.5
        ..strokeCap = StrokeCap.round;
      for (int i = 0; i < 12; i++) {
        final a = i / 12 * 2 * math.pi + _noise(i, 3) * 0.5;
        final d = Offset(math.cos(a), math.sin(a));
        final reach = 90 + 90 * _noise(i, 4);
        canvas.drawLine(origin + d * reach * k * 0.6, origin + d * reach * k, spark);
      }
    }

    // Tres capas: la del fondo con el color de la cápsula, la de delante blanca.
    final tints = [
      Color.lerp(color, Colors.white, 0.35)!,
      Color.lerp(color, Colors.white, 0.72)!,
      Colors.white,
    ];
    for (int layer = 0; layer < 3; layer++) {
      for (int i = 0; i < _count; i++) {
        final n = _noise(i, layer);
        final p = ((t - n * 0.12) / (0.88 - layer * 0.08)).clamp(0.0, 1.0);
        if (p <= 0 || p >= 1) continue;
        final out = Curves.easeOutCubic.transform(p);
        final angle = (i + n) / _count * 2 * math.pi + layer;
        final distance = (150 - layer * 38) * (0.55 + 0.6 * n);
        final center = origin +
            Offset(math.cos(angle) * distance, math.sin(angle) * distance * 0.75 - 24 * out) * out;
        final radius = (20 + 26 * _noise(i, layer + 7)) * (0.5 + out * 0.7) * (1 - p * p * 0.75);
        canvas.drawCircle(
            center, radius, Paint()..color = tints[layer].withValues(alpha: (1 - p * p) * 0.92));
      }
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => false;
}
