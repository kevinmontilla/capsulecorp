import 'package:flutter/material.dart';
import '../../core/config/theme/app_colors.dart';
import 'hoi_poi_smoke_poof.dart';
import 'capsule_datapad_dialog.dart';

/// 3D Claymorphic Hoi-Poi Capsule Card.
/// Faithful to Dragon Ball references with deep physical skeuomorphism:
/// - Recessed molded EVA foam bed cavity that contours the horizontal capsule
/// - Chunky claymorphic white plastic chassis with cylindrical specular gloss
/// - Symmetrical centered colored sleeve (NO cluttered background numbers)
/// - Raised 3D molded thumbnail bezel with sunken inner socket (borde con relieve e incrustado)
/// - Recessed circular star socket with raised tactile golden push button (botón incrustado)
/// - Cylindrical neck collar with milled grooved plunger button pushing inward
/// - Performance-optimized image decoding (cacheWidth: 120, cacheHeight: 120)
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
      duration: const Duration(milliseconds: 150),
    );

    // Plunger pushes strictly INWARD to the left into the collar
    _plungerPush = Tween<double>(begin: 0.0, end: -12.0).animate(
      CurvedAnimation(parent: _springController, curve: Curves.easeInOutCubic),
    );

    // Tactile depth depression for the capsule
    _capsuleDepression = Tween<double>(begin: 1.0, end: 0.98).animate(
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
      margin: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Slot Header Label
          Padding(
            padding: const EdgeInsets.only(left: 14, bottom: 4),
            child: Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: sleeveColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: sleeveColor.withOpacity(0.6),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  "SLOT ${widget.slotIndex.toString().padLeft(2, '0')} // HOI-POI NO.$serial",
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                  ),
                ),
              ],
            ),
          ),

          // ===================================================================
          // 1. MOLDED EVA FOAM CAVITY (Goma Espuma Tallada con Profundidad)
          // ===================================================================
          AnimatedBuilder(
            animation: _springController,
            builder: (context, child) {
              return Transform.scale(
                scale: _capsuleDepression.value,
                child: child,
              );
            },
            child: Container(
              height: 98,
              decoration: BoxDecoration(
                // Dark recessed foam bed with inner shadow
                color: const Color(0xFF06090E),
                borderRadius: BorderRadius.circular(49),
                border: Border.all(
                  color: const Color(0xFF1E293B),
                  width: 1.8,
                ),
                boxShadow: [
                  // Deep inset foam shadow
                  BoxShadow(
                    color: Colors.black.withOpacity(0.85),
                    blurRadius: 10,
                    spreadRadius: -2,
                    offset: const Offset(0, 5),
                  ),
                  // Bottom bevel highlight rim of the foam bed
                  BoxShadow(
                    color: Colors.white.withOpacity(0.06),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(4, 5, 8, 5),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.centerLeft,
                children: [
                  // ===========================================================
                  // 2. CHUNKY CLAYMORPHIC 3D CAPSULE CHASSIS
                  // ===========================================================
                  GestureDetector(
                    onTap: _triggerHoiPoiActivation,
                    child: Container(
                      margin: const EdgeInsets.only(right: 30), // collar/plunger clearance
                      height: 86,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(43),
                        // 3D Molded Claymorphic White Plastic Gradient
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xFFFFFFFF), // Specular ridge
                            Color(0xFFF8FAFC),
                            Color(0xFFE2E8F0),
                            Color(0xFFCBD5E1), // Ambient curvature shadow
                          ],
                          stops: [0.0, 0.22, 0.70, 1.0],
                        ),
                        border: Border.all(
                          color: Colors.white,
                          width: 2.4, // Thick claymorphic rim!
                        ),
                        boxShadow: [
                          // Contact shadow on the foam
                          BoxShadow(
                            color: Colors.black.withOpacity(0.38),
                            blurRadius: 14,
                            offset: const Offset(0, 7),
                          ),
                          // Subtle colored ambient glow
                          BoxShadow(
                            color: sleeveColor.withOpacity(0.20),
                            blurRadius: 10,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(41),
                        child: Stack(
                          children: [
                            // 2.1 SYMMETRICAL THREE-PART ANATOMY
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Left 3D White Dome (Width: 62)
                                Container(
                                  width: 62,
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xFFFFFFFF),
                                        Color(0xFFF1F5F9),
                                        Color(0xFFE2E8F0),
                                        Color(0xFFCBD5E1),
                                      ],
                                      stops: [0.0, 0.25, 0.70, 1.0],
                                    ),
                                  ),
                                ),

                                // Silver Seam Divider 1
                                Container(
                                  width: 3,
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [Color(0xFFFFFFFF), Color(0xFF94A3B8), Color(0xFF475569)],
                                    ),
                                  ),
                                ),

                                // CENTER: Perfectly Centered Rich Colored Sleeve
                                Expanded(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Color.lerp(sleeveColor, Colors.white, 0.38)!,
                                          sleeveColor,
                                          Color.lerp(sleeveColor, Colors.black, 0.38)!,
                                        ],
                                        stops: const [0.0, 0.40, 1.0],
                                      ),
                                    ),
                                  ),
                                ),

                                // Silver Seam Divider 2
                                Container(
                                  width: 3,
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [Color(0xFFFFFFFF), Color(0xFF94A3B8), Color(0xFF475569)],
                                    ),
                                  ),
                                ),

                                // Right 3D White Shoulder (Width: 46)
                                Container(
                                  width: 46,
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xFFFFFFFF),
                                        Color(0xFFF1F5F9),
                                        Color(0xFFE2E8F0),
                                        Color(0xFFCBD5E1),
                                      ],
                                      stops: [0.0, 0.25, 0.70, 1.0],
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            // 2.2 Continuous Cylindrical Specular Gloss Arc
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              height: 16,
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.white.withOpacity(0.65),
                                      Colors.white.withOpacity(0.0),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            // 2.3 CONTENT: Molded Thumbnail Bezel + Titles/Chips + Recessed Star Button
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                              child: Row(
                                children: [
                                  // ===========================================
                                  // RAISED 3D MOLDED THUMBNAIL BEZEL WITH SUNKEN SOCKET
                                  // ===========================================
                                  Container(
                                    width: 62,
                                    height: 62,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      // Outer raised beveled lip
                                      gradient: const LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Color(0xFFFFFFFF),
                                          Color(0xFFF1F5F9),
                                          Color(0xFFCBD5E1),
                                        ],
                                      ),
                                      border: Border.all(color: Colors.white, width: 2.2),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.28),
                                          blurRadius: 6,
                                          offset: const Offset(0, 3),
                                        ),
                                        BoxShadow(
                                          color: Colors.white.withOpacity(0.8),
                                          blurRadius: 2,
                                          offset: const Offset(0, -1),
                                        ),
                                      ],
                                    ),
                                    padding: const EdgeInsets.all(3.5),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white,
                                        // Inner sunken socket shadow
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(0.4),
                                            blurRadius: 4,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: ex['gifUrl'] != null
                                          ? Image.network(
                                              ex['gifUrl'],
                                              fit: BoxFit.cover,
                                              // Performance optimizations for Flutter Web:
                                              cacheWidth: 120,
                                              cacheHeight: 120,
                                              gaplessPlayback: true,
                                              filterQuality: FilterQuality.medium,
                                              errorBuilder: (_, __, ___) => const Center(
                                                child: Icon(Icons.fitness_center, color: Colors.grey, size: 26),
                                              ),
                                            )
                                          : const Center(
                                              child: Icon(Icons.fitness_center, color: AppColors.capsuleCorpBlue, size: 26),
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),

                                  // ===========================================
                                  // CENTER: Clean Title, Capsule Corp Stamp, Chips
                                  // ===========================================
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        // Official Capsule Corp Brand Stamp
                                        Row(
                                          children: [
                                            Container(
                                              width: 13,
                                              height: 13,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                border: Border.all(color: Colors.white.withOpacity(0.85), width: 1.6),
                                              ),
                                              child: Center(
                                                child: Container(
                                                  width: 5,
                                                  height: 5,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    border: Border.all(color: Colors.white.withOpacity(0.85), width: 1.2),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              "CAPSULE CORP.",
                                              style: TextStyle(
                                                color: Colors.white.withOpacity(0.9),
                                                fontSize: 8.5,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 1.1,
                                                shadows: const [
                                                  Shadow(color: Colors.black38, blurRadius: 3, offset: Offset(0, 1)),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        // Exercise Title
                                        Text(
                                          ex['name'].toString().toUpperCase(),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w900,
                                            fontStyle: FontStyle.italic,
                                            letterSpacing: 0.5,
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
                                        const SizedBox(height: 5),
                                        // Tactile Chips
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
                                  ),

                                  // ===========================================
                                  // DEBOSSED CIRCULAR STAR BUTTON (Botón Incrustado)
                                  // ===========================================
                                  if (widget.onFavoriteToggle != null)
                                    GestureDetector(
                                      onTapDown: (_) => setState(() => _isStarPressed = true),
                                      onTapUp: (_) {
                                        setState(() => _isStarPressed = false);
                                        widget.onFavoriteToggle!();
                                      },
                                      onTapCancel: () => setState(() => _isStarPressed = false),
                                      child: AnimatedScale(
                                        scale: _isStarPressed ? 0.90 : 1.0,
                                        duration: const Duration(milliseconds: 90),
                                        child: Container(
                                          width: 36,
                                          height: 36,
                                          // Recessed socket in the white plastic shoulder
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: const LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                Color(0xFFCBD5E1),
                                                Color(0xFFE2E8F0),
                                                Color(0xFFFFFFFF),
                                              ],
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(0.3),
                                                blurRadius: 4,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          padding: const EdgeInsets.all(2.5),
                                          child: Container(
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              gradient: widget.isFavorite
                                                  ? const LinearGradient(
                                                      begin: Alignment.topLeft,
                                                      end: Alignment.bottomRight,
                                                      colors: [Color(0xFFFFE066), Color(0xFFF59E0B)],
                                                    )
                                                  : const LinearGradient(
                                                      begin: Alignment.topLeft,
                                                      end: Alignment.bottomRight,
                                                      colors: [Color(0xFFFFFFFF), Color(0xFFE2E8F0)],
                                                    ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: widget.isFavorite
                                                      ? const Color(0xFFF59E0B).withOpacity(0.5)
                                                      : Colors.black.withOpacity(0.12),
                                                  blurRadius: widget.isFavorite ? 6 : 2,
                                                  offset: const Offset(0, 1),
                                                ),
                                              ],
                                            ),
                                            child: Center(
                                              child: Icon(
                                                widget.isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
                                                color: widget.isFavorite ? const Color(0xFF78350F) : const Color(0xFF94A3B8),
                                                size: 20,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  const SizedBox(width: 4),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // ===========================================================
                  // 3. MECHANICAL COLLAR & GROOVED PLUNGER (Compresses Inward)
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
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Cylindrical White/Metal Collar
                            Container(
                              width: 9,
                              height: 40,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Color(0xFFFFFFFF), Color(0xFFE2E8F0), Color(0xFF94A3B8)],
                                ),
                                borderRadius: const BorderRadius.only(
                                  topRight: Radius.circular(5),
                                  bottomRight: Radius.circular(5),
                                ),
                                border: Border.all(color: Colors.white, width: 1.2),
                              ),
                            ),

                            // Steel Plunger Shaft
                            Container(
                              width: 6,
                              height: 20,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Color(0xFFE2E8F0), Color(0xFF64748B), Color(0xFF334155)],
                                ),
                              ),
                            ),

                            // Grooved / Milled Plunger Dial (Reference 1 & 2)
                            Container(
                              width: 18,
                              height: 50,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFFFFFFFF),
                                    Color(0xFFF1F5F9),
                                    Color(0xFFE2E8F0),
                                    Color(0xFF94A3B8),
                                  ],
                                  stops: [0.0, 0.25, 0.70, 1.0],
                                ),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: Colors.white, width: 1.8),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.35),
                                    blurRadius: 8,
                                    offset: const Offset(2, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                children: List.generate(
                                  4,
                                  (i) => Container(
                                    width: 1.8,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF64748B),
                                      borderRadius: BorderRadius.circular(1),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.white.withOpacity(0.8),
                                          offset: const Offset(0.5, 0.5),
                                        ),
                                      ],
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

                  // ===========================================================
                  // 4. ANIME SMOKE EXPLOSION ("POOF!")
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
        ],
      ),
    );
  }
}

class _TactileChip extends StatelessWidget {
  final String label;

  const _TactileChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.35),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white.withOpacity(0.35), width: 0.8),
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
