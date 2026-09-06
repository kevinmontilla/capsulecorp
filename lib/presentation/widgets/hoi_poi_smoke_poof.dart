import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Authentic Dragon Ball "POOF!" Smoke Explosion Effect for Hoi-Poi Capsules.
/// Renders dynamic cartoon/anime puffy smoke clouds that burst outward rapidly (~450ms)
/// and dissipate cleanly, mimicking the iconic smoke burst when a capsule is deployed.
class HoiPoiSmokePoofOverlay extends StatefulWidget {
  final Offset origin;
  final VoidCallback onFinished;

  const HoiPoiSmokePoofOverlay({
    super.key,
    required this.origin,
    required this.onFinished,
  });

  @override
  State<HoiPoiSmokePoofOverlay> createState() => _HoiPoiSmokePoofOverlayState();
}

class _HoiPoiSmokePoofOverlayState extends State<HoiPoiSmokePoofOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<_SmokePuff> _puffs;

  @override
  void initState() {
    super.initState();
    final random = math.Random();
    // Generate 12-16 organic radial smoke puffs
    _puffs = List.generate(14, (i) {
      final angle = (i / 14) * 2 * math.pi + (random.nextDouble() - 0.5) * 0.4;
      final distance = 40.0 + random.nextDouble() * 55.0;
      final baseRadius = 22.0 + random.nextDouble() * 18.0;
      final delay = random.nextDouble() * 0.15;
      return _SmokePuff(
        targetOffset: Offset(math.cos(angle) * distance, math.sin(angle) * distance),
        baseRadius: baseRadius,
        delay: delay,
        shade: random.nextDouble() > 0.6 ? 0 : (random.nextDouble() > 0.5 ? 1 : 2),
      );
    });

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );

    _controller.forward().then((_) {
      if (mounted) {
        widget.onFinished();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          size: Size.infinite,
          painter: _SmokePoofPainter(
            progress: _controller.value,
            origin: widget.origin,
            puffs: _puffs,
          ),
        );
      },
    );
  }
}

class _SmokePuff {
  final Offset targetOffset;
  final double baseRadius;
  final double delay;
  final int shade; // 0 = bright white, 1 = light grey, 2 = soft cyan/tint

  _SmokePuff({
    required this.targetOffset,
    required this.baseRadius,
    required this.delay,
    required this.shade,
  });
}

class _SmokePoofPainter extends CustomPainter {
  final double progress; // 0.0 to 1.0
  final Offset origin;
  final List<_SmokePuff> puffs;

  _SmokePoofPainter({
    required this.progress,
    required this.origin,
    required this.puffs,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress >= 1.0) return;

    // 1. Initial Flash Ring (first 30% of animation)
    if (progress < 0.35) {
      final flashT = progress / 0.35;
      final flashRadius = 30.0 + flashT * 90.0;
      final flashAlpha = (1.0 - flashT).clamp(0.0, 1.0);

      final flashPaint = Paint()
        ..color = const Color(0xFF00E5FF).withOpacity(flashAlpha * 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.0 * (1.0 - flashT);
      canvas.drawCircle(origin, flashRadius, flashPaint);

      final coreFlash = Paint()
        ..color = Colors.white.withOpacity(flashAlpha * 0.8)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(origin, flashRadius * 0.4, coreFlash);
    }

    // 2. Cartoon / Anime Smoke Puffs
    for (final puff in puffs) {
      final puffProgress = ((progress - puff.delay) / (1.0 - puff.delay)).clamp(0.0, 1.0);
      if (puffProgress <= 0.0) continue;

      // Expand quickly, then slow down
      final expandCurve = Curves.easeOutCubic.transform(puffProgress);
      final currentPos = origin + puff.targetOffset * expandCurve;
      final currentRadius = puff.baseRadius * (0.4 + expandCurve * 0.8);

      // Fade out towards the end (last 50%)
      final fadeAlpha = puffProgress < 0.5
          ? 1.0
          : (1.0 - ((puffProgress - 0.5) / 0.5)).clamp(0.0, 1.0);

      if (fadeAlpha <= 0.0) continue;

      // Outer Darker / Anime Outline Ring
      final outlinePaint = Paint()
        ..color = const Color(0xFF64748B).withOpacity(fadeAlpha * 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;

      // Inner Puff Color
      Color bodyColor;
      switch (puff.shade) {
        case 0:
          bodyColor = Colors.white;
          break;
        case 1:
          bodyColor = const Color(0xFFF1F5F9);
          break;
        case 2:
        default:
          bodyColor = const Color(0xFFE2E8F0);
          break;
      }

      final fillPaint = Paint()
        ..color = bodyColor.withOpacity(fadeAlpha * 0.92)
        ..style = PaintingStyle.fill;

      // Soft shadow behind puff
      final shadowPaint = Paint()
        ..color = Colors.black.withOpacity(fadeAlpha * 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0);

      canvas.drawCircle(currentPos + const Offset(0, 3), currentRadius, shadowPaint);
      canvas.drawCircle(currentPos, currentRadius, fillPaint);
      canvas.drawCircle(currentPos, currentRadius, outlinePaint);

      // Inner specular glossy highlight on top of the puff bubble
      final highlightPaint = Paint()
        ..color = Colors.white.withOpacity(fadeAlpha * 0.75)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(
        currentPos - Offset(currentRadius * 0.28, currentRadius * 0.28),
        currentRadius * 0.35,
        highlightPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SmokePoofPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
