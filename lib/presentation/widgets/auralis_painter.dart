import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// Escena del ritual. [reveal] 0→1 es la invocación: siete luces giran, se
/// funden en un destello y de él nace Auralis, dragona-manta hecha de
/// constelaciones. [idle] es el aleteo continuo.
class AuralisPainter extends CustomPainter {
  final Animation<double> reveal;
  final Animation<double> idle;
  AuralisPainter(this.reveal, this.idle)
      : super(repaint: Listenable.merge([reveal, idle]));

  static const sky = Color(0xFF0F1520);
  static const violet = Color(0xFF7C5CFF);
  static const teal = Color(0xFF2DD4BF);
  static const coral = Color(0xFFFB7185);

  static final _stars = List.generate(90, (i) {
    final r = math.Random(i * 97 + 5);
    return (r.nextDouble(), r.nextDouble(), 0.4 + r.nextDouble() * 1.3);
  });

  double _phase(double a, double b, [Curve curve = Curves.easeInOut]) =>
      curve.transform(((reveal.value - a) / (b - a)).clamp(0.0, 1.0));

  @override
  void paint(Canvas canvas, Size size) {
    final t = idle.value * 2 * math.pi;
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = sky);
    for (final (x, y, r) in _stars) {
      final twinkle = 0.45 + 0.4 * math.sin(t * 2 + x * 40);
      canvas.drawCircle(Offset(x * w, y * h), r,
          Paint()..color = Colors.white.withValues(alpha: twinkle.clamp(0.0, 1.0)));
    }

    // Auralis ocupa solo lo que dejan libre los deseos, para no pisar el texto.
    final free = math.max(h - 475, 180.0);
    final unit = math.min(w * 0.94 / 400, free / 370);
    final center = Offset(w / 2, free - 200 * unit);
    final gather = _phase(0, 0.42, Curves.easeInCubic);
    final flash = _phase(0.36, 0.44) * (1 - _phase(0.44, 0.62));
    final born = _phase(0.44, 0.95, Curves.easeOutCubic);

    if (gather < 1) _lights(canvas, center, w, h, gather);
    if (born > 0) {
      canvas.save();
      canvas.translate(center.dx, center.dy + math.sin(t) * 7 + (1 - born) * 90);
      final s = unit * (0.35 + 0.65 * born);
      canvas.scale(s);
      final layer = born < 1;
      if (layer) {
        canvas.saveLayer(null, Paint()..color = Colors.white.withValues(alpha: born));
      }
      _auralis(canvas, t);
      if (layer) canvas.restore();
      canvas.restore();
    }
    if (flash > 0) {
      canvas.drawCircle(center, h * flash, Paint()..color = Colors.white.withValues(alpha: flash));
    }
  }

  void _lights(Canvas canvas, Offset center, double w, double h, double gather) {
    const colors = [coral, teal, violet, Color(0xFFFDE68A), Color(0xFF93C5FD), Color(0xFFF0ABFC), Color(0xFFA7F3D0)];
    for (int i = 0; i < 7; i++) {
      for (int trail = 5; trail >= 0; trail--) {
        final g = math.max(0.0, gather - trail * 0.012);
        final angle = i * 2 * math.pi / 7 + g * 11;
        final radius = w * 0.36 * (1 - g);
        final p = center +
            Offset(math.cos(angle) * radius,
                math.sin(angle) * radius * 0.6 + (1 - g) * h * 0.2);
        final fade = 1 - trail / 6;
        canvas.drawCircle(p, 9 * fade, Paint()..color = colors[i].withValues(alpha: fade));
      }
    }
  }

  void _auralis(Canvas canvas, double t) {
    final flap = math.sin(t) * 24;
    // Cola de cinta: una sola silueta que se afina, rematada en aleta.
    const steps = 30;
    Offset spine(double k) => Offset(math.sin(t + k * 4.2) * 46 * k, 58 + k * 118);
    final left = <Offset>[], right = <Offset>[];
    for (int i = 0; i <= steps; i++) {
      final k = i / steps;
      final d = spine(k + 0.01) - spine(k);
      final normal = Offset(-d.dy, d.dx) / d.distance;
      final half = 17 * (1 - k) + 1.5;
      left.add(spine(k) + normal * half);
      right.add(spine(k) - normal * half);
    }
    canvas.drawPath(
        Path()..addPolygon([...left, ...right.reversed], true),
        Paint()..color = const Color(0xFF5A3FD6));
    final end = spine(1), dir = spine(1) - spine(0.97);
    canvas.save();
    canvas.translate(end.dx, end.dy);
    canvas.rotate(math.atan2(dir.dy, dir.dx) - math.pi / 2);
    canvas.drawPath(
        Path()
          ..moveTo(0, -6)
          ..quadraticBezierTo(16, 2, 15, 20)
          ..quadraticBezierTo(5, 12, 0, 13)
          ..quadraticBezierTo(-5, 12, -15, 20)
          ..quadraticBezierTo(-16, 2, 0, -6),
        Paint()..color = coral);
    canvas.restore();

    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.scale(side, 1);
      final tip = Offset(186, -44 - flap);
      final wing = Path()
        ..moveTo(10, -34)
        ..cubicTo(62, -92 - flap * 0.6, 128, -92 - flap, tip.dx, tip.dy)
        ..cubicTo(152, -22 - flap * 0.6, 150, 6, 132, 34)
        ..quadraticBezierTo(112, 20, 98, 50)
        ..quadraticBezierTo(78, 34, 62, 66)
        ..quadraticBezierTo(38, 52, 8, 74)
        ..close();
      canvas.drawPath(
          wing,
          Paint()
            // Bandas de corte limpio, del cuerpo a la punta.
            ..shader = ui.Gradient.linear(const Offset(0, 0), tip, [
              violet, violet, const Color(0xFF4F7BFF), const Color(0xFF4F7BFF), teal, teal //
            ], const [0, 0.38, 0.38, 0.72, 0.72, 1]));
      canvas.drawPath(
          wing,
          Paint()
            ..color = const Color(0xFFC4F9F0).withValues(alpha: 0.7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
      // Constelación del ala.
      final nodes = [
        const Offset(26, -14),
        Offset(66, -48 - flap * 0.5),
        Offset(118, -58 - flap * 0.8),
        Offset(152, -42 - flap * 0.8),
        Offset(112, -8 - flap * 0.3),
        const Offset(70, 20),
      ];
      canvas.drawPoints(
          ui.PointMode.polygon,
          nodes,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.4)
            ..strokeWidth = 1.3);
      for (int i = 0; i < nodes.length; i++) {
        canvas.drawCircle(nodes[i], 2.6 + math.sin(t * 2 + i) * 0.9, Paint()..color = Colors.white);
      }
      canvas.restore();
    }

    final body = Path()
      ..moveTo(0, -62)
      ..cubicTo(40, -46, 36, 44, 0, 84)
      ..cubicTo(-36, 44, -40, -46, 0, -62);
    canvas.drawPath(
        body,
        Paint()
          ..shader = ui.Gradient.linear(const Offset(-40, 0), const Offset(40, 12), const [
            Color(0xFFA08BFF), Color(0xFFA08BFF), Color(0xFF6B4DE8), Color(0xFF6B4DE8) //
          ], const [0, 0.62, 0.62, 1]));
    canvas.drawCircle(
        const Offset(0, 6), 11 + math.sin(t * 2) * 2, Paint()..color = coral);
    canvas.drawCircle(const Offset(0, 6), 6, Paint()..color = const Color(0xFFFFE4E6));

    // Cresta de tres cristales.
    for (final (x, lean, len) in const [(-20.0, -17.0, 40.0), (20.0, 17.0, 40.0), (0.0, 0.0, 58.0)]) {
      canvas.drawPath(
          Path()
            ..moveTo(x - 8, -92)
            ..lineTo(x + lean, -98 - len)
            ..lineTo(x + 8, -92)
            ..close(),
          Paint()..color = coral);
    }
    // Cabeza en cuña, ancha arriba y hocico corto.
    final head = Path()
      ..moveTo(0, -102)
      ..cubicTo(34, -104, 46, -84, 36, -68)
      ..cubicTo(28, -52, 14, -36, 0, -34)
      ..cubicTo(-14, -36, -28, -52, -36, -68)
      ..cubicTo(-46, -84, -34, -104, 0, -102);
    canvas.drawPath(
        head,
        Paint()
          ..shader = ui.Gradient.linear(const Offset(-40, -70), const Offset(40, -58), const [
            Color(0xFFC9BCFF), Color(0xFFC9BCFF), Color(0xFF9F8BFF), Color(0xFF9F8BFF) //
          ], const [0, 0.66, 0.66, 1]));
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(side * 18, -72);
      canvas.rotate(side * -0.3);
      const eye = Rect.fromLTWH(-9, -5.5, 18, 11);
      canvas.drawOval(eye.inflate(2.5), Paint()..color = const Color(0xFF3B2BA8));
      canvas.drawOval(eye, Paint()..color = const Color(0xFFFFF7D6));
      canvas.drawOval(const Rect.fromLTWH(-2.5, -5, 5, 10), Paint()..color = const Color(0xFF2E1F7A));
      canvas.restore();
      canvas.drawCircle(Offset(side * 5, -44), 1.8, Paint()..color = const Color(0xFF3B2BA8));
    }
  }

  @override
  bool shouldRepaint(AuralisPainter old) => false;
}
