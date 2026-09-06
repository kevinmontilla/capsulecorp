import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/config/theme/app_colors.dart';

/// 3D Tactile CRT Monitor Container (Claymorphic Capsule Corp Terminal)
/// Faithfully recreated from the user's original reference:
/// - Chunky curved white plastic chassis with ambient claymorphic lighting
/// - 3 ventilation slits debossed on the bottom-left bezel
/// - Recessed trapezoid power button / LED on the bottom-center bezel
/// - Mini pedestal support foot at the base
/// - Inset dark green phosphorus CRT screen with radar grid & animated EKG heartbeat
class CrtTerminalContainer extends StatefulWidget {
  final Widget child;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry padding;
  final bool showEkg;

  const CrtTerminalContainer({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    this.showEkg = true,
  });

  @override
  State<CrtTerminalContainer> createState() => _CrtTerminalContainerState();
}

class _CrtTerminalContainerState extends State<CrtTerminalContainer>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 1. CHUNKY 3D WHITE PLASTIC MONITOR CHASSIS
        Container(
          width: widget.width ?? double.infinity,
          height: widget.height,
          decoration: BoxDecoration(
            // 3D Molded Plastic gradient: bright top light, soft ambient bottom shadow
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFFFFFFF), // Pure white top light
                Color(0xFFF6F8FA),
                Color(0xFFE9ECEF),
                Color(0xFFDDE2E6), // Shadowed lower curve
              ],
              stops: [0.0, 0.25, 0.75, 1.0],
            ),
            borderRadius: BorderRadius.circular(42),
            border: Border.all(
              color: Colors.white,
              width: 2.5,
            ),
            boxShadow: [
              // Contact shadow directly beneath the monitor
              BoxShadow(
                color: Colors.black.withOpacity(0.18),
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
              // Soft ambient occlusion shadow
              BoxShadow(
                color: const Color(0xFF64748B).withOpacity(0.15),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
              // CRT phosphorus green ambient glow
              BoxShadow(
                color: AppColors.crtTextGreen.withOpacity(0.08),
                blurRadius: 24,
                spreadRadius: 2,
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 2. INSET CRT MONITOR SCREEN (Sunken into the plastic)
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: const Color(0xFF133829),
                    width: 2.0,
                  ),
                  boxShadow: [
                    // Inner bevel shadow (recessed screen effect)
                    BoxShadow(
                      color: Colors.black.withOpacity(0.6),
                      blurRadius: 10,
                      spreadRadius: -2,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(26),
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0.0, -0.2),
                        radius: 1.15,
                        colors: [
                          AppColors.crtBg,
                          AppColors.crtBgDark,
                        ],
                      ),
                    ),
                    child: Stack(
                      children: [
                        // Radar Grid & Concentric Scope Circles
                        const Positioned.fill(
                          child: CustomPaint(
                            painter: _CrtGridPainter(),
                          ),
                        ),

                        // Animated Pulse Dot on the radar
                        Positioned.fill(
                          child: AnimatedBuilder(
                            animation: _pulseController,
                            builder: (context, child) {
                              return CustomPaint(
                                painter: _CrtPulsePainter(_pulseController.value),
                              );
                            },
                          ),
                        ),

                        // Screen Content (Power level, EKG wave, stats)
                        Padding(
                          padding: widget.padding,
                          child: widget.child,
                        ),

                        // Scanline & Glass Specular Sheen Overlay
                        Positioned.fill(
                          child: IgnorePointer(
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(26),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Colors.white.withOpacity(0.06),
                                    Colors.transparent,
                                  ],
                                  stops: const [0.0, 0.45],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // 3. BOTTOM BEZEL DETAILS: 3 VENT SLITS & RECESSED POWER BUTTON
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // 3 Vent Slits on bottom left (from reference image!)
                    Row(
                      children: List.generate(
                        3,
                        (i) => Container(
                          margin: const EdgeInsets.only(right: 6),
                          width: 4,
                          height: 14,
                          decoration: BoxDecoration(
                            color: const Color(0xFF94A3B8).withOpacity(0.55),
                            borderRadius: BorderRadius.circular(2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.white.withOpacity(0.8),
                                offset: const Offset(1, 1),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Recessed Power / Status Button in center (from reference image!)
                    Container(
                      width: 32,
                      height: 12,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: const Color(0xFF94A3B8).withOpacity(0.6),
                          width: 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.15),
                            offset: const Offset(0, 1),
                            blurRadius: 2,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Container(
                          width: 4,
                          height: 4,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.crtTextGreen,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.crtTextGreen,
                                blurRadius: 4,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Spacer for balance
                    const SizedBox(width: 30),
                  ],
                ),
              ),
            ],
          ),
        ),

        // 4. MONITOR PEDESTAL FOOT / MOUNT AT BASE
        Container(
          width: 70,
          height: 8,
          decoration: BoxDecoration(
            color: const Color(0xFFCAD5E2),
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(10),
              bottomRight: Radius.circular(10),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CrtGridPainter extends CustomPainter {
  const _CrtGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = AppColors.crtGrid.withOpacity(0.4)
      ..strokeWidth = 1.0;

    // Millimeter Grid
    const step = 20.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }

    // Concentric Radar Rings
    final center = Offset(size.width / 2, size.height * 0.45);
    final ringPaint = Paint()
      ..color = AppColors.crtGrid.withOpacity(0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawCircle(center, 40, ringPaint);
    canvas.drawCircle(center, 80, ringPaint);
    canvas.drawCircle(center, 120, ringPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CrtPulsePainter extends CustomPainter {
  final double progress;

  _CrtPulsePainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.45);
    final maxRadius = size.width * 0.45;
    final currentRadius = maxRadius * progress;
    final opacity = (1.0 - progress).clamp(0.0, 1.0) * 0.25;

    final pulsePaint = Paint()
      ..color = AppColors.crtTextGreen.withOpacity(opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    canvas.drawCircle(center, currentRadius, pulsePaint);
  }

  @override
  bool shouldRepaint(covariant _CrtPulsePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

/// Animated CRT Oscilloscope Heartbeat / EKG pulse wave line for Scouter monitor.
/// Renders a dynamic cardiac waveform with traveling electron beam, neon phosphor trail,
/// and breathing heartbeat pulse.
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
    )..repeat();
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

    // 1. Build the complete EKG Path
    final fullPath = Path();
    fullPath.moveTo(0, h / 2);
    for (double x = 0; x <= w; x += 2.0) {
      fullPath.lineTo(x, _getEkgY(x, w, h));
    }

    // 2. Persistent Ambient Phosphor Trace (Subtle glowing green)
    final dimGlow = Paint()
      ..color = color.withOpacity(0.20)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(fullPath, dimGlow);

    final dimLine = Paint()
      ..color = color.withOpacity(0.45)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(fullPath, dimLine);

    // 3. Phosphor Persistence Trail (Beam sweep effect)
    final beamX = w * progress;
    const trailWidth = 70.0;
    final trailStart = (beamX - trailWidth).clamp(0.0, w);

    if (beamX > trailStart) {
      final trailPath = Path();
      trailPath.moveTo(trailStart, _getEkgY(trailStart, w, h));
      for (double x = trailStart; x <= beamX; x += 1.5) {
        trailPath.lineTo(x, _getEkgY(x, w, h));
      }

      // Trail Glow
      final trailGlow = Paint()
        ..color = color.withOpacity(0.65)
        ..strokeWidth = 4.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(trailPath, trailGlow);

      // Trail Bright Core
      final trailCore = Paint()
        ..color = Colors.white.withOpacity(0.95)
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(trailPath, trailCore);
    }

    // 4. Leading Electron Beam Pulse Dot
    final beamY = _getEkgY(beamX, w, h);
    final beamCenter = Offset(beamX, beamY);

    // Outer Halo
    final haloPaint = Paint()
      ..color = color.withOpacity(0.6)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(beamCenter, 8, haloPaint);

    // Mid Glow
    final glowPaint = Paint()..color = color;
    canvas.drawCircle(beamCenter, 4, glowPaint);

    // Pure White Hot Center
    final corePaint = Paint()..color = Colors.white;
    canvas.drawCircle(beamCenter, 2.2, corePaint);
  }

  @override
  bool shouldRepaint(covariant _AnimatedEkgPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}


