import 'package:flutter/material.dart';
import '../../core/config/theme/app_colors.dart';

/// Capsule Corp Tactical Datapad (Tablet) Dialog.
/// Deployed directly from a Hoi-Poi Capsule upon activation.
/// Features a chunky 3D claymorphic white tablet chassis, status LED,
/// high-definition exercise inspection viewport, badges, and structured tactical step-by-step instructions.
class CapsuleDatapadDialog extends StatelessWidget {
  final Map<String, dynamic> exerciseData;
  final VoidCallback? onSelect;

  const CapsuleDatapadDialog({
    super.key,
    required this.exerciseData,
    this.onSelect,
  });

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

  List<String> _parseInstructions(dynamic raw) {
    if (raw is List) {
      return raw.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
    }
    if (raw is String && raw.isNotEmpty) {
      final split = raw.split(RegExp(r'\r?\n|\. (?=[A-ZÁÉÍÓÚ])'));
      final cleaned = split.map((e) => e.trim()).where((e) => e.length > 5).toList();
      if (cleaned.isNotEmpty) return cleaned;
      return [raw];
    }
    return ["Calibración biométrica en curso. Ejecuta el movimiento con control postural."];
  }

  @override
  Widget build(BuildContext context) {
    final ex = exerciseData;
    final instructions = _parseInstructions(ex['instructions']);
    final rawId = ex['id']?.toString() ?? '001';
    final serial = rawId.padLeft(3, '0');

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 720),
        child: Container(
          decoration: BoxDecoration(
            // 3D Molded White Plastic Tablet Chassis (Akira Toriyama style hardware)
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFFFFFFF),
                Color(0xFFF8FAFC),
                Color(0xFFE2E8F0),
                Color(0xFFCBD5E1),
              ],
              stops: [0.0, 0.20, 0.75, 1.0],
            ),
            borderRadius: BorderRadius.circular(36),
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.4),
                blurRadius: 36,
                offset: const Offset(0, 16),
              ),
              BoxShadow(
                color: AppColors.capsuleCorpBlue.withOpacity(0.2),
                blurRadius: 18,
                spreadRadius: 2,
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ===============================================================
              // 1. TABLET TOP BEZEL: BRANDING, STATUS LED, CLOSE BUTTON
              // ===============================================================
              Row(
                children: [
                  // Capsule Corp Round Emblem
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: AppColors.capsuleCorpBlue, width: 2.2),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.capsuleCorpBlue.withOpacity(0.2),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.capsuleCorpBlue, width: 2.5),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            child: Container(
                              width: 6,
                              height: 6,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Datapad Model & Status
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          "CAPSULE CORP. DATAPAD",
                          style: TextStyle(
                            color: AppColors.capsuleCorpBlue,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            fontStyle: FontStyle.italic,
                            letterSpacing: 1.0,
                          ),
                        ),
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFF10B981),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF10B981).withOpacity(0.6),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              "UNIDAD CC-$serial // DESPLEGADA",
                              style: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.1,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Physical Circular Close Button
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFE2E8F0),
                        border: Border.all(color: Colors.white, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.12),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(Icons.close, color: Color(0xFF475569), size: 18),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ===============================================================
              // 2. RECESSED TABLET DISPLAY SCREEN
              // ===============================================================
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B131E),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: const Color(0xFF1E293B),
                      width: 2.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.6),
                        blurRadius: 10,
                        spreadRadius: -2,
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 2.1 Hero Exercise GIF Screen Viewport
                        Container(
                          height: 220,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            border: Border(
                              bottom: BorderSide(color: Color(0xFF1E293B), width: 1.5),
                            ),
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              if (ex['gifUrl'] != null)
                                Image.network(
                                  ex['gifUrl'],
                                  fit: BoxFit.contain,
                                  width: double.infinity,
                                  height: double.infinity,
                                  errorBuilder: (_, __, ___) => const Center(
                                    child: Icon(Icons.broken_image, color: Colors.grey, size: 48),
                                  ),
                                )
                              else
                                const Center(
                                  child: Icon(Icons.fitness_center, color: Colors.grey, size: 64),
                                ),
                              // Subtle Camera / Sensor HUD overlay
                              Positioned(
                                top: 10,
                                left: 12,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.65),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(Icons.videocam, color: Color(0xFF00E5FF), size: 12),
                                      SizedBox(width: 4),
                                      Text(
                                        "FEED BIOMECÁNICO HD",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // 2.2 Content: Title, Badges & Step-by-Step Instructions
                        Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Exercise Title
                              Text(
                                ex['name'].toString().toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  fontStyle: FontStyle.italic,
                                  letterSpacing: 0.8,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 10),

                              // Tactical Badges
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _DatapadBadge(
                                    icon: Icons.track_changes,
                                    label: _translateTarget(ex['target'] ?? 'General').toUpperCase(),
                                    color: const Color(0xFF0284C7),
                                  ),
                                  _DatapadBadge(
                                    icon: Icons.fitness_center,
                                    label: (ex['equipment'] ?? 'Corporal').toString().toUpperCase(),
                                    color: const Color(0xFF10B981),
                                  ),
                                  _DatapadBadge(
                                    icon: Icons.accessibility_new,
                                    label: (ex['bodyPart'] ?? 'Músculo').toString().toUpperCase(),
                                    color: const Color(0xFF8B5CF6),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),

                              // Divider
                              Container(
                                height: 1,
                                color: const Color(0xFF1E293B),
                              ),
                              const SizedBox(height: 16),

                              // Section Header
                              const Row(
                                children: [
                                  Icon(Icons.menu_book, color: Color(0xFF00E5FF), size: 16),
                                  SizedBox(width: 8),
                                  Text(
                                    "PROTOCOLO DE EJECUCIÓN TÉCNICA:",
                                    style: TextStyle(
                                      color: Color(0xFF00E5FF),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Formatted Numbered Steps
                              ...List.generate(instructions.length, (idx) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12.0),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 22,
                                        height: 22,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: const Color(0xFF00E5FF).withOpacity(0.15),
                                          border: Border.all(
                                            color: const Color(0xFF00E5FF).withOpacity(0.5),
                                            width: 1.5,
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            "${idx + 1}",
                                            style: const TextStyle(
                                              color: Color(0xFF00E5FF),
                                              fontSize: 10,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          instructions[idx],
                                          style: const TextStyle(
                                            color: Color(0xFFCBD5E1),
                                            fontSize: 13,
                                            height: 1.45,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),

                              const SizedBox(height: 12),

                              // Select / Add Button
                              if (onSelect != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: SizedBox(
                                    width: double.infinity,
                                    height: 48,
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.actionOrange,
                                        foregroundColor: Colors.black,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                        elevation: 6,
                                      ),
                                      onPressed: () {
                                        Navigator.pop(context);
                                        onSelect!();
                                      },
                                      icon: const Icon(Icons.check_circle_rounded, size: 20),
                                      label: const Text(
                                        "SELECCIONAR ESTE EJERCICIO",
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 13,
                                          letterSpacing: 1.0,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DatapadBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _DatapadBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.16),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.5), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 13),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}
