import 'dart:math' as math;
import 'package:flutter/material.dart';

/// 100% Native Vector Scenic Background depicting the Capsule Corp Spaceship Laboratory & Workbench.
/// Eliminates the flat black void and grounds the Hoi-Poi Briefcase firmly onto a high-tech
/// spacecraft laboratory console / workbench with realistic textures, docking guides, and lighting.
class SpaceshipWorkbenchBackground extends StatelessWidget {
  const SpaceshipWorkbenchBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox.expand(
      child: CustomPaint(
        painter: _SpaceshipWorkbenchPainter(),
      ),
    );
  }
}

class _SpaceshipWorkbenchPainter extends CustomPainter {
  const _SpaceshipWorkbenchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. UPPER SHIP BULKHEAD / WALL (Toriyama Cockpit Interior: 0 to ~105px)
    const double benchTopY = 100.0;

    // 1.1 Bulkhead Wall Gradient
    final wallPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFFF8FAFC), // Bright cockpit ceiling light
          Color(0xFFE2E8F0), // Toriyama crisp pearl white
          Color(0xFFCBD5E1), // Light aerospace slate
          Color(0xFF94A3B8), // Wall recess shadow
        ],
        stops: [0.0, 0.35, 0.80, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, benchTopY + 15));

    canvas.drawRect(Rect.fromLTWH(0, 0, w, benchTopY + 15), wallPaint);

    // 1.2 Bulkhead Panel Grooves & Seams
    final seamPaint = Paint()
      ..color = const Color(0xFF64748B).withValues(alpha: 0.40)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    canvas.drawLine(const Offset(0, 38), Offset(w, 38), seamPaint);
    canvas.drawLine(Offset(w * 0.20, 0), Offset(w * 0.20, 38), seamPaint);
    canvas.drawLine(Offset(w * 0.80, 0), Offset(w * 0.80, 38), seamPaint);

    // Status display stripe on bulkhead
    final statusLedPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFF00E5FF),
          Color(0xFF38BDF8),
          Color(0xFF0284C7),
        ],
      ).createShader(Rect.fromLTWH(w * 0.28, 36, w * 0.44, 3))
      ..strokeWidth = 2.4;
    canvas.drawLine(Offset(w * 0.28, 38), Offset(w * 0.72, 38), statusLedPaint);

    // 2. WORKBENCH SURFACE / TABLE BASE (Aerospace Titanium & Polymer Deck)
    final benchPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF334155), // Top chamfer highlight
          Color(0xFF1E293B), // Main titanium deck
          Color(0xFF151F30), // Mid workbench depth
          Color(0xFF0F172A), // Grounded floor foundation
        ],
        stops: [0.0, 0.12, 0.60, 1.0],
      ).createShader(Rect.fromLTWH(0, benchTopY, w, h - benchTopY));

    canvas.drawRect(Rect.fromLTWH(0, benchTopY, w, h - benchTopY), benchPaint);

    // 2.1 Bench Front Chamfer Bevel & Cyan Guide Rail
    final railBevelPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFF64748B),
          Color(0xFF00E5FF),
          Color(0xFF38BDF8),
          Color(0xFF64748B),
        ],
        stops: [0.0, 0.25, 0.75, 1.0],
      ).createShader(Rect.fromLTWH(0, benchTopY - 2, w, 4))
      ..strokeWidth = 2.6;
    canvas.drawLine(Offset(0, benchTopY), Offset(w, benchTopY), railBevelPaint);

    // Soft cyan glow along the rail
    final glowPaint = Paint()
      ..color = const Color(0xFF00E5FF).withValues(alpha: 0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawRect(Rect.fromLTWH(0, benchTopY - 2, w, 6), glowPaint);

    // 2.2 Sci-Fi Technical Grid Pattern / Diamond Texture on the Workbench Surface
    final gridLinePaint = Paint()
      ..color = const Color(0xFF334155).withValues(alpha: 0.35)
      ..strokeWidth = 0.9;

    // Subtle isometric diagonal crosshatch texture for physical table feel
    const double step = 28.0;
    for (double x = -h; x < w + h; x += step) {
      canvas.drawLine(
        Offset(x, benchTopY),
        Offset(x + (h - benchTopY) * 0.4, h),
        gridLinePaint,
      );
    }

    // Horizontal technical panel joints
    for (double y = benchTopY + 90; y < h; y += 120) {
      final linePaint = Paint()
        ..color = const Color(0xFF475569).withValues(alpha: 0.30)
        ..strokeWidth = 1.0;
      canvas.drawLine(Offset(0, y), Offset(w, y), linePaint);
    }

    // 2.3 Left and Right Illuminated Guide Tracks
    final trackGlowPaint = Paint()
      ..color = const Color(0xFF00E5FF).withValues(alpha: 0.12)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawRect(Rect.fromLTWH(6, benchTopY + 15, 3.5, h - benchTopY - 20), trackGlowPaint);
    canvas.drawRect(Rect.fromLTWH(w - 9.5, benchTopY + 15, 3.5, h - benchTopY - 20), trackGlowPaint);

    final trackLinePaint = Paint()
      ..color = const Color(0xFF00E5FF).withValues(alpha: 0.50)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(8, benchTopY + 15), Offset(8, h - 15), trackLinePaint);
    canvas.drawLine(Offset(w - 8, benchTopY + 15), Offset(w - 8, h - 15), trackLinePaint);

    // 2.4 Docking Bay Technical Alignment Markings (underneath / around briefcase)
    final markPaint = Paint()
      ..color = const Color(0xFF00E5FF).withValues(alpha: 0.40)
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;

    // Top-left dock bracket
    final tl = Path()
      ..moveTo(8, benchTopY + 35)
      ..lineTo(8, benchTopY + 15)
      ..lineTo(28, benchTopY + 15);
    canvas.drawPath(tl, markPaint);

    // Top-right dock bracket
    final tr = Path()
      ..moveTo(w - 8, benchTopY + 35)
      ..lineTo(w - 8, benchTopY + 15)
      ..lineTo(w - 28, benchTopY + 15);
    canvas.drawPath(tr, markPaint);

    // Bottom-left dock bracket
    final bl = Path()
      ..moveTo(8, h - 130)
      ..lineTo(8, h - 110)
      ..lineTo(28, h - 110);
    canvas.drawPath(bl, markPaint);

    // Bottom-right dock bracket
    final br = Path()
      ..moveTo(w - 8, h - 130)
      ..lineTo(w - 8, h - 110)
      ..lineTo(w - 28, h - 110);
    canvas.drawPath(br, markPaint);

    // Technical Decals
    final textPainter = TextPainter(
      text: TextSpan(
        text: "CAPSULE CORP. LAB // DOCK BAY 01 // MAG-LOCK ENGAGED",
        style: TextStyle(
          color: const Color(0xFF00E5FF).withValues(alpha: 0.45),
          fontSize: 8.0,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.4,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset(w * 0.08, benchTopY + 16));

    // 3. AMBIENT CONTACT SHADOW OF THE BRIEFCASE
    // Multi-layered shadow onto the workbench surface to give real physical weight
    final shadowRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.025, benchTopY + 14, w * 0.95, h - benchTopY - 115),
      const Radius.circular(42),
    );

    // 3.1 Wide ambient occlusion haze
    final diffuseShadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.65)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28);
    canvas.drawRRect(shadowRect, diffuseShadowPaint);

    // 3.2 Tight dark contact shadow under the base rim
    final contactShadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.85)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.drawRRect(shadowRect, contactShadowPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
