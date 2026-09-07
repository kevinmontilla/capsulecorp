import 'package:flutter/material.dart';
import '../../core/config/theme/app_colors.dart';
import 'hoi_poi_smoke_poof.dart';
import 'capsule_datapad_dialog.dart';

/// 3D Claymorphic Hoi-Poi Capsule Card.
/// Faithful to Dragon Ball references (`media_1788730167950.png`) with deep physical skeuomorphism:
/// - Precision CNC-cut EVA foam cavity: Form-fitting pocket contouring the exact capsule and plunger silhouette (no outer card border)
/// - Volumetric 3D cylindrical Phong lighting: top curvature shadow, specular highlight band, diffuse body, core shadow, and underbelly bounce
/// - 3D Spherical white left dome with circular viewport inspection lens
/// - Seamless central colored sleeve with padded typography, official Capsule Corp emblem, and watermark serial
/// - Spacious right white shoulder with centered, tactile favorite star button (never cramped against plunger)
/// - 3D Circular knurled dial plunger with cylindrical flutes, elliptical cap rim, and elastic compression animation
/// - Zero external sci-fi clutter or slot debug text
class HoiPoiCapsuleCard extends StatefulWidget {
  final Map<String, dynamic> exerciseData;
  final VoidCallback? onSelect;
  final bool isFavorite;
  final VoidCallback? onFavoriteToggle;
  final int slotIndex;

  const HoiPoiCapsuleCard({
    super.key,
    required this.exerciseData,
    this.onSelect,
    this.isFavorite = false,
    this.onFavoriteToggle,
    this.slotIndex = 1,
  });

  @override
  State<HoiPoiCapsuleCard> createState() => _HoiPoiCapsuleCardState();
}

class _HoiPoiCapsuleCardState extends State<HoiPoiCapsuleCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _springController;
  late Animation<double> _plungerPush;
  late Animation<double> _capsuleDepression;
  bool _isSmokeActive = false;
  bool _isStarPressed = false;
  Offset _cardCenter = Offset.zero;

  @override
  void initState() {
    super.initState();
    _springController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
    );

    // Plunger compresses inward into the collar
    _plungerPush = Tween<double>(begin: 0.0, end: -11.0).animate(
      CurvedAnimation(parent: _springController, curve: Curves.easeInOutCubic),
    );

    // Tactile depth depression for the capsule when pressed
    _capsuleDepression = Tween<double>(begin: 1.0, end: 0.985).animate(
      CurvedAnimation(parent: _springController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _springController.dispose();
    super.dispose();
  }

  void _triggerHoiPoiActivation() async {
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox != null) {
      final size = renderBox.size;
      _cardCenter = Offset(size.width * 0.5, size.height * 0.5);
    }

    await _springController.forward();

    if (mounted) {
      setState(() => _isSmokeActive = true);
    }

    _springController.reverse();

    await Future.delayed(const Duration(milliseconds: 260));
    if (!mounted) return;

    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.75),
      builder: (ctx) => CapsuleDatapadDialog(
        exerciseData: widget.exerciseData,
        onSelect: widget.onSelect,
      ),
    );
  }

  Color _getSleeveColor(String? muscle) {
    switch (muscle?.toLowerCase()) {
      case 'pecho':
      case 'pectorales':
      case 'pectorals':
        return const Color(0xFF0284C7); // Electric Cyan
      case 'espalda':
      case 'dorsales':
      case 'back':
        return const Color(0xFFEA580C); // Hoi-Poi Orange
      case 'piernas':
      case 'cuádriceps':
      case 'glúteos':
      case 'legs':
        return const Color(0xFF7C3AED); // Toriyama Purple
      case 'hombros':
      case 'delts':
        return const Color(0xFFDC2626); // Capsule Crimson
      case 'brazos':
      case 'bíceps':
      case 'tríceps':
      case 'arms':
        return const Color(0xFF16A34A); // Namek Green
      case 'abdomen':
      case 'abs':
      case 'core':
        return const Color(0xFFD97706); // Amber Gold
      case 'cardio':
        return const Color(0xFF06B6D4); // Pulse Teal
      default:
        return const Color(0xFF0284C7);
    }
  }

  String _translateTarget(String val) {
    switch (val.toLowerCase()) {
      case 'pectorals':
        return 'Pectorales';
      case 'biceps':
        return 'Bíceps';
      case 'triceps':
        return 'Tríceps';
      case 'quads':
        return 'Cuádriceps';
      case 'glutes':
        return 'Glúteos';
      case 'hamstrings':
        return 'Isquiotibiales';
      case 'calves':
        return 'Gemelos';
      case 'abs':
        return 'Abdomen';
      case 'delts':
        return 'Hombros';
      case 'lats':
        return 'Dorsales';
      default:
        return val;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ex = widget.exerciseData;
    final sleeveColor = _getSleeveColor(ex['muscleGroup'] ?? ex['target']);
    final rawId = ex['id']?.toString() ?? '001';
    final serial = rawId.padLeft(3, '0');

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
      child: AnimatedBuilder(
        animation: _springController,
        builder: (context, child) {
          return Transform.scale(
            scale: _capsuleDepression.value,
            child: child,
          );
        },
        child: SizedBox(
          height: 94,
          child: CustomPaint(
            painter: _PrecisionFoamCavityPainter(accentColor: sleeveColor),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.centerLeft,
                children: [
                  // ===========================================================
                  // 1. UNIFIED 3D CYLINDRICAL CAPSULE BODY
                  // ===========================================================
                  Positioned(
                    left: 2,
                    top: 2,
                    bottom: 2,
                    right: 36, // Clearance for neck and circular plunger dial
                    child: GestureDetector(
                      onTap: _triggerHoiPoiActivation,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(39),
                          // Deep 3D Contact Shadow cast inside the form-fitting cavity
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.90),
                              blurRadius: 16,
                              offset: const Offset(0, 9),
                              spreadRadius: -2,
                            ),
                            BoxShadow(
                              color: sleeveColor.withOpacity(0.28),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(39),
                          child: Stack(
                            children: [
                              // 1.1 THREE-SEGMENT BODY WITH UNIFIED PHONG CYLINDRICAL LIGHTING
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // -------------------------------------------
                                  // LEFT: 3D Hemispherical White Dome (Width: 74)
                                  // -------------------------------------------
                                  Container(
                                    width: 74,
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Color(0xFFB8C5D6), // Top curvature rim shadow
                                          Color(0xFFFFFFFF), // High specular crest
                                          Color(0xFFF1F5F9), // Body diffuse
                                          Color(0xFFE2E8F0),
                                          Color(0xFF58667A), // Deep core shadow
                                          Color(0xFF94A3B8), // Underbelly ground bounce
                                        ],
                                        stops: [0.0, 0.18, 0.42, 0.65, 0.86, 1.0],
                                      ),
                                    ),
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        // Spherical radial highlight on hemisphere
                                        Positioned.fill(
                                          child: Container(
                                            decoration: BoxDecoration(
                                              gradient: RadialGradient(
                                                center: const Alignment(-0.45, -0.45),
                                                radius: 0.70,
                                                colors: [
                                                  Colors.white.withOpacity(0.90),
                                                  Colors.white.withOpacity(0.0),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),

                                        // Inset Circular Inspection Viewport Lens
                                        Container(
                                          width: 50,
                                          height: 50,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: const LinearGradient(
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                              colors: [
                                                Color(0xFFFFFFFF),
                                                Color(0xFFCBD5E1),
                                                Color(0xFF64748B),
                                              ],
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(0.40),
                                                blurRadius: 6,
                                                offset: const Offset(0, 3),
                                              ),
                                              BoxShadow(
                                                color: Colors.white.withOpacity(0.95),
                                                blurRadius: 2,
                                                offset: const Offset(0, -1),
                                              ),
                                            ],
                                          ),
                                          padding: const EdgeInsets.all(2.6),
                                          child: Container(
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Colors.white,
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black.withOpacity(0.45),
                                                  blurRadius: 4,
                                                  offset: const Offset(0, 2),
                                                ),
                                              ],
                                            ),
                                            clipBehavior: Clip.antiAlias,
                                            child: Stack(
                                              fit: StackFit.expand,
                                              children: [
                                                ex['gifUrl'] != null
                                                    ? Image.network(
                                                        ex['gifUrl'],
                                                        fit: BoxFit.cover,
                                                        cacheWidth: 120,
                                                        cacheHeight: 120,
                                                        gaplessPlayback: true,
                                                        filterQuality: FilterQuality.medium,
                                                        errorBuilder: (_, __, ___) => const Center(
                                                          child: Icon(Icons.fitness_center, color: Colors.grey, size: 20),
                                                        ),
                                                      )
                                                    : const Center(
                                                        child: Icon(Icons.fitness_center, color: AppColors.capsuleCorpBlue, size: 20),
                                                      ),
                                                // Glass dome lens reflection arc
                                                Positioned(
                                                  top: 0,
                                                  left: 0,
                                                  right: 0,
                                                  height: 20,
                                                  child: Container(
                                                    decoration: BoxDecoration(
                                                      gradient: LinearGradient(
                                                        begin: Alignment.topCenter,
                                                        end: Alignment.bottomCenter,
                                                        colors: [
                                                          Colors.white.withOpacity(0.55),
                                                          Colors.white.withOpacity(0.0),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Micro-molded Plastic Seam 1 (Real interlocking joint)
                                  Container(
                                    width: 1.8,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.black.withOpacity(0.35),
                                          Colors.black.withOpacity(0.65),
                                          Colors.black.withOpacity(0.40),
                                        ],
                                      ),
                                    ),
                                  ),

                                  // -------------------------------------------
                                  // CENTER: Anodized Colored Metallic Sleeve
                                  // -------------------------------------------
                                  Expanded(
                                    child: Container(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Color.lerp(sleeveColor, Colors.black, 0.28)!, // Top curvature
                                            Color.lerp(sleeveColor, Colors.white, 0.72)!, // Specular crest line
                                            sleeveColor,                                  // Diffuse body
                                            Color.lerp(sleeveColor, Colors.black, 0.20)!,
                                            Color.lerp(sleeveColor, Colors.black, 0.65)!, // Core shadow
                                            Color.lerp(sleeveColor, Colors.black, 0.32)!, // Underbelly bounce
                                          ],
                                          stops: const [0.0, 0.18, 0.42, 0.65, 0.86, 1.0],
                                        ),
                                      ),
                                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
                                      child: Stack(
                                        alignment: Alignment.centerLeft,
                                        children: [
                                          // Watermark Serial Number in Background
                                          Positioned(
                                            right: 4,
                                            top: 1,
                                            child: IgnorePointer(
                                              child: Text(
                                                serial,
                                                style: TextStyle(
                                                  fontSize: 36,
                                                  fontWeight: FontWeight.w900,
                                                  fontStyle: FontStyle.italic,
                                                  letterSpacing: -1.2,
                                                  color: Colors.white.withOpacity(0.11),
                                                ),
                                              ),
                                            ),
                                          ),

                                          // Padded Diegetic Typography
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              // Official Capsule Corp Silk-screen Emblem
                                              Row(
                                                children: [
                                                  Container(
                                                    width: 12,
                                                    height: 12,
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      border: Border.all(color: Colors.white.withOpacity(0.95), width: 1.5),
                                                    ),
                                                    child: Center(
                                                      child: Container(
                                                        width: 4.5,
                                                        height: 4.5,
                                                        decoration: BoxDecoration(
                                                          shape: BoxShape.circle,
                                                          border: Border.all(color: Colors.white.withOpacity(0.95), width: 1.1),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 5),
                                                  Text(
                                                    "CAPSULE CORP.",
                                                    style: TextStyle(
                                                      color: Colors.white.withOpacity(0.95),
                                                      fontSize: 8.5,
                                                      fontWeight: FontWeight.w900,
                                                      letterSpacing: 1.3,
                                                      shadows: const [
                                                        Shadow(color: Colors.black54, blurRadius: 3, offset: Offset(0, 1)),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 2),

                                              // Exercise Name
                                              Text(
                                                ex['name'].toString().toUpperCase(),
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 12.0,
                                                  fontWeight: FontWeight.w900,
                                                  fontStyle: FontStyle.italic,
                                                  letterSpacing: 0.3,
                                                  height: 1.1,
                                                  shadows: [
                                                    Shadow(
                                                      color: Colors.black54,
                                                      blurRadius: 4,
                                                      offset: Offset(0, 1.5),
                                                    ),
                                                  ],
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 3),

                                              // Tactile Badges for Target & Equipment
                                              Row(
                                                children: [
                                                  _TactileChip(
                                                    label: _translateTarget(ex['target'] ?? 'General').toUpperCase(),
                                                  ),
                                                  const SizedBox(width: 5),
                                                  _TactileChip(
                                                    label: (ex['equipment'] ?? 'Corporal').toString().toUpperCase(),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  // Micro-molded Plastic Seam 2
                                  Container(
                                    width: 1.8,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.black.withOpacity(0.35),
                                          Colors.black.withOpacity(0.65),
                                          Colors.black.withOpacity(0.40),
                                        ],
                                      ),
                                    ),
                                  ),

                                  // -------------------------------------------
                                  // RIGHT: 3D White Shoulder (Spacious Width: 76)
                                  // -------------------------------------------
                                  Container(
                                    width: 76,
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Color(0xFFB8C5D6), // Top curvature
                                          Color(0xFFFFFFFF), // Specular crest
                                          Color(0xFFF1F5F9), // Diffuse body
                                          Color(0xFFE2E8F0),
                                          Color(0xFF58667A), // Core shadow
                                          Color(0xFF94A3B8), // Underbelly bounce
                                        ],
                                        stops: [0.0, 0.18, 0.42, 0.65, 0.86, 1.0],
                                      ),
                                    ),
                                    child: Align(
                                      alignment: const Alignment(-0.35, 0.0), // Generously centered, far from right collar (26px clearance)
                                      child: widget.onFavoriteToggle != null
                                          ? GestureDetector(
                                              onTapDown: (_) => setState(() => _isStarPressed = true),
                                              onTapUp: (_) {
                                                setState(() => _isStarPressed = false);
                                                widget.onFavoriteToggle!();
                                              },
                                              onTapCancel: () => setState(() => _isStarPressed = false),
                                              child: AnimatedScale(
                                                scale: _isStarPressed ? 0.86 : 1.0,
                                                duration: const Duration(milliseconds: 90),
                                                child: Container(
                                                  width: 32,
                                                  height: 32,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    gradient: const LinearGradient(
                                                      begin: Alignment.topCenter,
                                                      end: Alignment.bottomCenter,
                                                      colors: [
                                                        Color(0xFF94A3B8),
                                                        Color(0xFFE2E8F0),
                                                        Color(0xFFFFFFFF),
                                                      ],
                                                    ),
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: Colors.black.withOpacity(0.35),
                                                        blurRadius: 4,
                                                        offset: const Offset(0, 2),
                                                      ),
                                                    ],
                                                  ),
                                                  padding: const EdgeInsets.all(2.4),
                                                  child: Container(
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      gradient: widget.isFavorite
                                                          ? const LinearGradient(
                                                              begin: Alignment.topLeft,
                                                              end: Alignment.bottomRight,
                                                              colors: [Color(0xFFFFEE88), Color(0xFFF59E0B), Color(0xFFB45309)],
                                                            )
                                                          : const LinearGradient(
                                                              begin: Alignment.topLeft,
                                                              end: Alignment.bottomRight,
                                                              colors: [Color(0xFFFFFFFF), Color(0xFFCBD5E1)],
                                                            ),
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: widget.isFavorite
                                                              ? const Color(0xFFF59E0B).withOpacity(0.6)
                                                              : Colors.black.withOpacity(0.15),
                                                          blurRadius: widget.isFavorite ? 6 : 2,
                                                          offset: const Offset(0, 1),
                                                        ),
                                                      ],
                                                    ),
                                                    child: Center(
                                                      child: Icon(
                                                        widget.isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
                                                        color: widget.isFavorite ? const Color(0xFF78350F) : const Color(0xFF64748B),
                                                        size: 18,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            )
                                          : const SizedBox.shrink(),
                                    ),
                                  ),
                                ],
                              ),

                              // 1.2 UNIFIED CONTINUOUS SPECULAR HIGHLIGHT BEAM
                              // Runs horizontally across dome, sleeve, and shoulder
                              Positioned(
                                top: 6,
                                left: 0,
                                right: 0,
                                height: 15,
                                child: IgnorePointer(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.white.withOpacity(0.60),
                                          Colors.white.withOpacity(0.18),
                                          Colors.white.withOpacity(0.0),
                                        ],
                                        stops: const [0.0, 0.40, 1.0],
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
                  ),

                  // ===========================================================
                  // 2. 3D CIRCULAR KNURLED PLUNGER (DISCO CILÍNDRICO EN 3D)
                  // ===========================================================
                  Positioned(
                    right: 0,
                    child: GestureDetector(
                      onTap: _triggerHoiPoiActivation,
                      child: AnimatedBuilder(
                        animation: _plungerPush,
                        builder: (context, child) {
                          return Transform.translate(
                            offset: Offset(_plungerPush.value, 0),
                            child: child,
                          );
                        },
                        child: const _PlungerAssembly3D(),
                      ),
                    ),
                  ),

                  // ===========================================================
                  // 3. ANIME SMOKE EXPLOSION ("POOF!")
                  // ===========================================================
                  if (_isSmokeActive)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: HoiPoiSmokePoofOverlay(
                          origin: _cardCenter,
                          onFinished: () {
                            if (mounted) {
                              setState(() => _isSmokeActive = false);
                            }
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 3D Circular Knurled Plunger Assembly.
/// Stepped white collar + mirror-chrome shaft + 3D circular knurled dial wheel.
class _PlungerAssembly3D extends StatelessWidget {
  const _PlungerAssembly3D();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // 1. Stepped Cylindrical White Neck Collar (emerging from right dome)
        Container(
          width: 9,
          height: 36,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFB8C5D6),
                Color(0xFFFFFFFF),
                Color(0xFFF1F5F9),
                Color(0xFFE2E8F0),
                Color(0xFF58667A),
                Color(0xFF94A3B8),
              ],
              stops: [0.0, 0.18, 0.42, 0.65, 0.86, 1.0],
            ),
            borderRadius: const BorderRadius.only(
              topRight: Radius.circular(5),
              bottomRight: Radius.circular(5),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.45),
                blurRadius: 4,
                offset: const Offset(1, 2),
              ),
            ],
          ),
        ),

        // 2. High-Polish Chrome Hydraulic Piston Stem
        Container(
          width: 6,
          height: 16,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFFFFFFF),
                Color(0xFFE2E8F0),
                Color(0xFF475569),
                Color(0xFF0F172A),
              ],
              stops: [0.0, 0.30, 0.70, 1.0],
            ),
          ),
        ),

        // 3. 3D Knurled Circular Dial (Disco con Estrías y Cara Circular/Elíptica)
        SizedBox(
          width: 24,
          height: 52,
          child: CustomPaint(
            painter: _CircularPlungerPainter(),
          ),
        ),
      ],
    );
  }
}

/// Custom Painter for the 3D Circular Plunger Dial.
/// Renders a true cylindrical wheel seen in 3D perspective:
/// - Cylindrical body with vertical knurling flutes
/// - Distinct elliptical circular cap rim on the right
/// - Inset push button and central stud
class _CircularPlungerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // 1. Contact Drop Shadow behind the dial
    final dialRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      const Radius.circular(8),
    );
    final shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.70)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawRRect(dialRRect.shift(const Offset(2, 4)), shadowPaint);

    // 2. Cylindrical Wheel Body with Curvature Lighting
    final bodyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFFB8C5D6),
          Color(0xFFFFFFFF),
          Color(0xFFF1F5F9),
          Color(0xFFE2E8F0),
          Color(0xFF58667A),
          Color(0xFF94A3B8),
        ],
        stops: [0.0, 0.18, 0.42, 0.65, 0.86, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawRRect(dialRRect, bodyPaint);

    // 3. Machined Knurling Flutes (Estrías Verticales con Relieve de Luz y Sombra)
    final fluteXs = [0.16, 0.34, 0.52, 0.70];
    for (final fx in fluteXs) {
      final x = size.width * fx;
      const top = 5.0;
      final bottom = size.height - 5.0;

      // Dark shadow groove
      final shadowLine = Paint()
        ..color = const Color(0xFF1E293B)
        ..strokeWidth = 1.8
        ..style = PaintingStyle.stroke;
      canvas.drawLine(Offset(x - 0.7, top), Offset(x - 0.7, bottom), shadowLine);

      // Specular highlight ridge
      final highlightLine = Paint()
        ..color = Colors.white.withOpacity(0.95)
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke;
      canvas.drawLine(Offset(x + 0.7, top), Offset(x + 0.7, bottom), highlightLine);
    }

    // 4. Right Circular / Elliptical Cap Rim (Visualizes the round circular face of the disc)
    final capRect = Rect.fromLTWH(size.width - 9, 1.5, 8.5, size.height - 3);
    final capRimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white,
          Color(0xFFCBD5E1),
          Color(0xFF475569),
        ],
        stops: [0.0, 0.35, 1.0],
      ).createShader(capRect);

    canvas.drawOval(capRect, capRimPaint);

    // 5. Inset Center Push Button on Cap Face
    final innerCapRect = Rect.fromLTWH(size.width - 7.5, 7, 5.5, size.height - 14);
    final innerButtonPaint = Paint()
      ..style = PaintingStyle.fill
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF475569),
          Color(0xFF1E293B),
          Color(0xFF0F172A),
        ],
      ).createShader(innerCapRect);
    canvas.drawOval(innerCapRect, innerButtonPaint);

    final innerCenter = Offset(size.width - 4.8, size.height * 0.5);
    final studPaint = Paint()
      ..color = Colors.white.withOpacity(0.9)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(innerCenter, 1.8, studPaint);

    // 6. Outer Beveled Edge Highlight
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white,
          Color(0x22FFFFFF),
          Color(0x66000000),
        ],
        stops: [0.0, 0.45, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawRRect(dialRRect, rimPaint);
  }

  @override
  bool shouldRepaint(covariant _CircularPlungerPainter oldDelegate) => false;
}

/// Custom Painter for the Precision Form-Fitting Foam Cavity.
/// Directly cuts a form-fitting recessed pocket into the continuous foam bed.
/// Exactly contours the silhouette of the capsule body and plunger.
/// Absolutely NO arbitrary middle notches or holes!
class _PrecisionFoamCavityPainter extends CustomPainter {
  final Color accentColor;

  _PrecisionFoamCavityPainter({required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Precision Form-Fitting Cavity Silhouette:
    // Snugly fits the capsule pill body + neck/plunger pocket on the right.
    const bodyLeft = 5.0;
    const bodyTop = 5.0;
    final bodyHeight = size.height - 10.0; // 84px
    final bodyWidth = size.width - 48.0;

    final bodyRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(bodyLeft, bodyTop, bodyWidth, bodyHeight),
      Radius.circular(bodyHeight * 0.5),
    );

    // Plunger socket on the right
    const plungerSocketWidth = 46.0;
    const plungerSocketHeight = 58.0;
    final plungerSocketTop = (size.height - plungerSocketHeight) * 0.5;
    final plungerRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width - 50.0, plungerSocketTop, plungerSocketWidth, plungerSocketHeight),
      const Radius.circular(12),
    );

    // Combine both into a SINGLE seamless form-fitting pocket!
    final cavityPath = Path.combine(
      PathOperation.union,
      Path()..addRRect(bodyRRect),
      Path()..addRRect(plungerRRect),
    );

    // 2. Sunken Floor of the Cavity
    final floorPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [
          Color(0xFF010204), // Sunken black floor
          Color(0xFF04070D),
          Color(0xFF010204),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(cavityPath, floorPaint);

    // 3. CNC Cut Wall Depth & Overhead Cavity Shadow
    canvas.save();
    canvas.clipPath(cavityPath);

    final wallShadow = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.black.withOpacity(0.95),
          Colors.black.withOpacity(0.55),
          Colors.transparent,
        ],
        stops: const [0.0, 0.35, 0.80],
      ).createShader(Rect.fromLTWH(0, 5, size.width, 38));

    canvas.drawRect(Rect.fromLTWH(0, 5, size.width, 38), wallShadow);

    // Subtle colored ambient bounce reflected inside the pocket
    final glowPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, 0.1),
        radius: 0.85,
        colors: [
          accentColor.withOpacity(0.18),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(cavityPath, glowPaint);

    canvas.restore();

    // 4. CNC Beveled Edge Chamfer (Machined foam bevel)
    // Top highlight rim
    final topRimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [
          Color(0x66FFFFFF), // Crisp chamfer reflection
          Color(0x2094A3B8),
          Colors.transparent,
        ],
        stops: const [0.0, 0.35, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(cavityPath, topRimPaint);

    // Bottom shadow rim
    final bottomRimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [
          Colors.transparent,
          Color(0x66000000),
          Color(0xCC000000),
        ],
        stops: const [0.0, 0.65, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(cavityPath, bottomRimPaint);
  }

  @override
  bool shouldRepaint(covariant _PrecisionFoamCavityPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor;
}

class _TactileChip extends StatelessWidget {
  final String label;

  const _TactileChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.38),
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 8.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
