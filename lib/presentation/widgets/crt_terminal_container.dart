import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/config/theme/app_colors.dart';

/// Pulso del monitor.
class EkgWaveLine extends StatefulWidget {
  final double height;
  final Color color;

  const EkgWaveLine({
    super.key,
    this.height = 32,
    this.color = AppColors.crtTextGreen,
  });

  @override
  State<EkgWaveLine> createState() => _EkgWaveLineState();
}

class _EkgWaveLineState extends State<EkgWaveLine>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.value = 0.62;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return CustomPaint(
            painter: _AnimatedEkgPainter(
              progress: _controller.value,
              color: widget.color,
            ),
          );
        },
      ),
    );
  }
}

class _AnimatedEkgPainter extends CustomPainter {
  final double progress; // 0.0 to 1.0
  final Color color;

  _AnimatedEkgPainter({required this.progress, required this.color});

  double _getEkgY(double x, double w, double h) {
    final midY = h / 2;
    final cx = w / 2;
    const span = 42.0;

    if (x < cx - span || x > cx + span) {
      return midY;
    }

    final t = (x - (cx - span)) / (2 * span); // 0.0 to 1.0

    if (t < 0.20) {
      // P wave (gentle upward bump)
      return midY - 4.5 * math.sin((t / 0.20) * math.pi);
    } else if (t < 0.35) {
      // Flat segment
      return midY;
    } else if (t < 0.44) {
      // Q dip (small downward notch)
      return midY + 5.0 * math.sin(((t - 0.35) / 0.09) * math.pi);
    } else if (t < 0.54) {
      // Massive R spike!
      final rT = (t - 0.44) / 0.10;
      final peakHeight = h * 0.72;
      return midY - peakHeight * math.sin(rT * math.pi);
    } else if (t < 0.65) {
      // Deep S dip!
      final sT = (t - 0.54) / 0.11;
      final valleyDepth = h * 0.44;
      return midY + valleyDepth * math.sin(sT * math.pi);
    } else if (t < 0.76) {
      // Recovery flat
      return midY;
    } else if (t < 0.92) {
      // T wave (medium upward wave)
      final tT = (t - 0.76) / 0.16;
      return midY - 6.5 * math.sin(tT * math.pi);
    } else {
      return midY;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final fullPath = Path();
    fullPath.moveTo(0, h / 2);
    for (double x = 0; x <= w; x += 2.0) {
      fullPath.lineTo(x, _getEkgY(x, w, h));
    }

    Paint line(Color c, double width) => Paint()
      ..color = c
      ..strokeWidth = width
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(fullPath, line(color.withValues(alpha: 0.35), 1.5));

    // El haz recorre la línea y deja un rastro corto.
    final beamX = w * progress;
    final start = math.max(0.0, beamX - 70);
    final trail = Path()..moveTo(start, _getEkgY(start, w, h));
    for (double x = start; x <= beamX; x += 1.5) {
      trail.lineTo(x, _getEkgY(x, w, h));
    }
    canvas.drawPath(trail, line(color, 2.2));
    canvas.drawCircle(Offset(beamX, _getEkgY(beamX, w, h)), 3.2, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _AnimatedEkgPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
