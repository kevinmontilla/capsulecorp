import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/logic/rewards.dart';

/// Dibuja a los compañeros. Personajes originales, 100 % vectoriales.
class CompanionAvatar extends StatefulWidget {
  final Companion companion;
  final double size;

  /// Silueta para los que aún no se han conseguido.
  final bool locked;
  const CompanionAvatar(
      {super.key, required this.companion, this.size = 96, this.locked = false});

  @override
  State<CompanionAvatar> createState() => _CompanionAvatarState();
}

class _CompanionAvatarState extends State<CompanionAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop =
      AnimationController(vsync: this, duration: const Duration(seconds: 4));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.locked || MediaQuery.of(context).disableAnimations) {
      _loop.stop();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final art = RepaintBoundary(
      child: CustomPaint(
        size: Size.square(widget.size),
        painter: _CompanionPainter(widget.companion, _loop),
      ),
    );
    return Semantics(
      image: true,
      label: widget.locked ? 'Compañero por descubrir' : widget.companion.name,
      child: widget.locked
          ? ColorFiltered(
              colorFilter:
                  const ColorFilter.mode(Color(0xFF64748B), BlendMode.srcIn),
              child: art)
          : art,
    );
  }
}

class _CompanionPainter extends CustomPainter {
  final Companion c;
  final Animation<double> loop;
  _CompanionPainter(this.c, this.loop) : super(repaint: loop);

  static const ink = Color(0xFF1E293B);

  @override
  void paint(Canvas canvas, Size size) {
    final t = loop.value * 2 * math.pi;
    canvas.save();
    canvas.scale(size.width / 100);
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(50, 95), width: 48, height: 7),
        Paint()..color = Colors.black.withValues(alpha: 0.22));
    canvas.translate(0, math.sin(t) * 1.5);
    switch (c.id) {
      case 'brasa':
        _brasa(canvas, t);
      case 'musgo':
        _musgo(canvas, t);
      case 'voltia':
        _voltia(canvas, t);
      case 'nocto':
        _nocto(canvas, t);
      case 'prisma':
        _prisma(canvas, t);
      default:
        _tolva(canvas, t);
    }
    canvas.restore();
  }

  Color get base => Color(c.color);
  Color get dark => Color.lerp(base, ink, 0.45)!;
  Color get light => Color.lerp(base, Colors.white, 0.6)!;

  Paint _fill(Color color) => Paint()..color = color;

  Paint _volume(Rect r, Color color) => Paint()
    // Dos tonos con corte limpio, como el resto de la nave.
    ..shader = RadialGradient(
      center: const Alignment(-0.35, -0.5),
      radius: 1.1,
      colors: [
        color,
        color,
        Color.lerp(color, ink, 0.2)!,
        Color.lerp(color, ink, 0.2)!,
      ],
      stops: const [0, 0.72, 0.72, 1],
    ).createShader(r);

  void _oval(Canvas canvas, double x, double y, double w, double h, Color color,
      {double angle = 0}) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(angle);
    final r = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    canvas.drawOval(r, _volume(r, color));
    canvas.restore();
  }

  void _path(Canvas canvas, List<double> p, Color color) {
    final path = Path()..moveTo(p[0], p[1]);
    for (int i = 2; i < p.length; i += 4) {
      path.quadraticBezierTo(p[i], p[i + 1], p[i + 2], p[i + 3]);
    }
    canvas.drawPath(path..close(), _volume(path.getBounds(), color));
  }

  void _eyes(Canvas canvas, double y, double gap, double r, {Color color = ink}) {
    // Parpadeo breve una vez por ciclo.
    final blink = loop.value > 0.94 ? 0.12 : 1.0;
    for (final x in [50 - gap, 50 + gap]) {
      canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: r * 1.7, height: r * 2 * blink),
          _fill(color));
      if (blink == 1) {
        canvas.drawCircle(Offset(x - r * 0.25, y - r * 0.4), r * 0.35, _fill(Colors.white));
      }
    }
  }

  void _smile(Canvas canvas, double y, double w) => canvas.drawArc(
      Rect.fromCenter(center: Offset(50, y), width: w, height: w * 0.7),
      0.2,
      math.pi - 0.4,
      false,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round);

  // Robot de mantenimiento con forma de tolva y una sola rueda.
  void _tolva(Canvas canvas, double t) {
    _oval(canvas, 50, 87, 20, 16, const Color(0xFF475569));
    canvas.drawCircle(const Offset(50, 87), 3, _fill(light));
    for (final s in [-1, 1]) {
      canvas.save();
      canvas.translate(50 + s * 27, 60);
      canvas.rotate(s * (0.35 + math.sin(t) * 0.18));
      final arm = RRect.fromRectAndRadius(
          const Rect.fromLTWH(-3.5, 0, 7, 20), const Radius.circular(4));
      canvas.drawRRect(arm, _fill(const Color(0xFF64748B)));
      canvas.drawCircle(const Offset(0, 21), 5, _fill(const Color(0xFFF59E0B)));
      canvas.restore();
    }
    _path(canvas, [22, 34, 50, 26, 78, 34, 76, 60, 62, 78, 50, 83, 38, 78, 24, 60, 22, 34],
        const Color(0xFFE2E8F0));
    final visor = RRect.fromRectAndRadius(
        const Rect.fromLTWH(29, 40, 42, 21), const Radius.circular(10));
    canvas.drawRRect(visor, _fill(ink));
    _eyes(canvas, 50, 9, 4.5, color: base);
    canvas.drawLine(const Offset(50, 30), const Offset(50, 18),
        Paint()..color = const Color(0xFF64748B)..strokeWidth = 2.5);
    canvas.drawCircle(const Offset(50, 15), 4.5 + math.sin(t * 2) * 0.6, _fill(base));
  }

  // Zorrito con cola de ascua.
  void _brasa(Canvas canvas, double t) {
    canvas.save();
    canvas.translate(68, 80);
    canvas.rotate(math.sin(t * 2) * 0.12);
    _path(canvas, [0, 6, 26, 4, 22, -16, 20, -34, 8, -40, 10, -22, -4, -16, -8, -6, 0, 6], base);
    _path(canvas, [6, -2, 18, -8, 13, -27, 3, -14, 6, -2],
        const Color(0xFFFDE68A));
    canvas.restore();
    _oval(canvas, 49, 79, 34, 28, base);
    _oval(canvas, 49, 83, 18, 18, const Color(0xFFFFF1E6));
    _path(canvas, [22, 42, 16, 14, 24, 12, 36, 20, 44, 32, 30, 34, 22, 42], dark);
    _path(canvas, [78, 42, 84, 14, 76, 12, 64, 20, 56, 32, 70, 34, 78, 42], dark);
    _oval(canvas, 50, 49, 60, 45, base);
    _path(canvas, [24, 54, 40, 50, 50, 60, 60, 50, 76, 54, 68, 72, 50, 72, 32, 72, 24, 54],
        const Color(0xFFFFF1E6));
    _eyes(canvas, 49, 13, 4.8);
    canvas.drawOval(Rect.fromCenter(center: const Offset(50, 58), width: 6, height: 4), _fill(ink));
    _smile(canvas, 61, 8);
  }

  // Gólem de piedra con jardín en la cabeza.
  void _musgo(Canvas canvas, double t) {
    const stone = Color(0xFFA8A29E);
    _oval(canvas, 36, 88, 18, 12, stone);
    _oval(canvas, 64, 88, 18, 12, stone);
    _oval(canvas, 19, 66, 16, 26, stone, angle: 0.2);
    _oval(canvas, 81, 66, 16, 26, stone, angle: -0.2);
    final body = RRect.fromRectAndRadius(
        const Rect.fromLTWH(24, 34, 52, 54), const Radius.circular(21));
    canvas.drawRRect(body, _volume(body.outerRect, stone));
    for (final m in [[30.0, 36.0, 22.0], [46.0, 31.0, 26.0], [65.0, 36.0, 24.0]]) {
      _oval(canvas, m[0], m[1], m[2], 17, base);
    }
    canvas.save();
    canvas.translate(48, 26);
    canvas.rotate(math.sin(t) * 0.12);
    canvas.drawLine(Offset.zero, const Offset(0, -13),
        Paint()..color = dark..strokeWidth = 2.4);
    _oval(canvas, -6, -14, 13, 7, light, angle: 0.5);
    _oval(canvas, 6, -16, 13, 7, base, angle: -0.5);
    canvas.restore();
    _eyes(canvas, 57, 11, 4.2);
    _smile(canvas, 65, 10);
  }

  // Ajolote con branquias que chisporrotean.
  void _voltia(Canvas canvas, double t) {
    _path(canvas, [58, 86, 88, 94, 92, 66, 78, 76, 60, 70], dark);
    _oval(canvas, 48, 80, 32, 26, base);
    for (final s in [-1.0, 1.0]) {
      for (int i = 0; i < 3; i++) {
        final a = -0.75 + i * 0.6 + math.sin(t + i) * 0.08;
        final from = Offset(50 + s * 27, 40 + i * 7.0);
        final to = from + Offset(s * math.cos(a) * 16, math.sin(a) * 16);
        canvas.drawLine(from, to, Paint()..color = dark..strokeWidth = 5..strokeCap = StrokeCap.round);
        final spark = 0.5 + 0.5 * math.sin(t * 3 + i * 2);
        canvas.drawCircle(to, 2.5 + spark * 1.5, _fill(const Color(0xFFFDE047)));
      }
    }
    _oval(canvas, 50, 48, 64, 43, base);
    _eyes(canvas, 47, 18, 4);
    _smile(canvas, 52, 18);
    canvas.drawCircle(const Offset(27, 56), 3.5, _fill(const Color(0xFFFDE047).withValues(alpha: 0.75)));
    canvas.drawCircle(const Offset(73, 56), 3.5, _fill(const Color(0xFFFDE047).withValues(alpha: 0.75)));
  }

  // Búho con la luna en el pecho.
  void _nocto(Canvas canvas, double t) {
    final flap = math.sin(t) * 0.1;
    _oval(canvas, 21, 64, 18, 40, dark, angle: 0.22 + flap);
    _oval(canvas, 79, 64, 18, 40, dark, angle: -0.22 - flap);
    _path(canvas, [50, 90, 22, 90, 24, 54, 22, 34, 20, 18, 34, 26, 50, 28, 66, 26, 80, 18, 78, 34, 76, 54, 78, 90, 50, 90], base);
    canvas.drawPath(
        Path.combine(
          PathOperation.difference,
          Path()..addOval(Rect.fromCircle(center: const Offset(50, 75), radius: 9)),
          Path()..addOval(Rect.fromCircle(center: const Offset(54, 72), radius: 8)),
        ),
        _fill(const Color(0xFFFEF3C7)));
    for (final x in [38.0, 62.0]) {
      canvas.drawCircle(Offset(x, 46), 12.5, _fill(const Color(0xFFEEF2FF)));
    }
    _eyes(canvas, 46, 12, 6.5);
    _path(canvas, [46, 53, 50, 50, 54, 53, 53, 58, 50, 61, 47, 58, 46, 53], const Color(0xFFF59E0B));
  }

  // Cría de Auralis: cuerpo de manta, alas anchas y cresta de cristal.
  void _prisma(Canvas canvas, double t) {
    final lift = math.sin(t) * 5;
    _path(canvas, [40, 52, 14, 34 - lift, 2, 48 - lift, 14, 60, 34, 76, 42, 72, 40, 52], const Color(0xFF8B5CF6));
    _path(canvas, [60, 52, 86, 34 - lift, 98, 48 - lift, 86, 60, 66, 76, 58, 72, 60, 52], const Color(0xFF8B5CF6));
    _path(canvas, [45, 78, 46, 94, 68, 95, 57, 88, 56, 76], const Color(0xFF6D28D9));
    _oval(canvas, 50, 70, 27, 32, base);
    _path(canvas, [44, 28, 46, 14, 50, 8, 54, 14, 56, 28, 50, 32, 44, 28], const Color(0xFFFB7185));
    _path(canvas, [31, 34, 28, 24, 31, 18, 38, 24, 41, 31, 36, 36, 31, 34], const Color(0xFFFDA4AF));
    _path(canvas, [69, 34, 72, 24, 69, 18, 62, 24, 59, 31, 64, 36, 69, 34], const Color(0xFFFDA4AF));
    _oval(canvas, 50, 46, 48, 37, base);
    _eyes(canvas, 46, 12, 5.2);
    _smile(canvas, 54, 9);
    for (final p in const [Offset(45, 72), Offset(54, 68), Offset(51, 79)]) {
      canvas.drawCircle(p, 1.6 + 0.6 * math.sin(t * 2 + p.dx), _fill(Colors.white));
    }
  }

  @override
  bool shouldRepaint(_CompanionPainter old) => old.c.id != c.id;
}
