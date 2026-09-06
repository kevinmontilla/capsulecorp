import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/config/theme/app_colors.dart';
import '../../core/services/sync_service.dart';
import '../../core/services/gamification_service.dart';
import 'crt_terminal_container.dart';

// --- 1. FLOATING COCKPIT HEADER ---
class FloatingCockpitHeader extends StatelessWidget {
  final VoidCallback onProfileTap;

  const FloatingCockpitHeader({super.key, required this.onProfileTap});

  @override
  Widget build(BuildContext context) {
    final user = SyncService().currentUser;
    final userName = (user?.displayName?.isNotEmpty == true)
        ? user!.displayName!.toUpperCase()
        : 'GUERRERO Z';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          // Capsule Corp "C" Logo
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(color: AppColors.capsuleCorpBlue, width: 3),
              boxShadow: [
                BoxShadow(
                  color: AppColors.capsuleCorpBlue.withOpacity(0.15),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.capsuleCorpBlue, width: 3.5),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    child: Container(
                      width: 10,
                      height: 10,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 14),
          // Title & Subtitle
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  "CAPSULE CORP",
                  style: TextStyle(
                    color: AppColors.capsuleCorpBlue,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  userName,
                  style: const TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.4,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          // Avatar
          GestureDetector(
            onTap: onProfileTap,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.capsuleCorpBlue.withOpacity(0.4), width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: ClipOval(
                child: user?.photoURL != null
                    ? Image.network(
                        user!.photoURL!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _avatarFallback(userName),
                      )
                    : _avatarFallback(userName),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatarFallback(String name) {
    return Container(
      color: AppColors.capsuleCorpBlue,
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0] : 'C',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
    );
  }
}

// --- 2. MONITOR SCOUTER CRT ---
class CockpitScouterMonitor extends StatelessWidget {
  final Function(int) onNavigate;

  const CockpitScouterMonitor({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final power = GamificationService().getPowerLevel();
    final streak = GamificationService().getCurrentStreak();
    final weight = GamificationService().getLatestWeight();

    final powerStr = power > 9000 ? "OVER 9000!" : power.toInt().toString();
    final weightStr = weight > 0 ? weight.toStringAsFixed(1) : "--";

    return CrtTerminalContainer(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header Text
          const Text(
            "NIVEL DE PODER ACTUAL",
            style: TextStyle(
              color: AppColors.crtHeaderGreen,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              letterSpacing: 2.2,
            ),
          ),
          const SizedBox(height: 6),
          // Big Glow Number
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              powerStr,
              style: TextStyle(
                color: AppColors.crtTextGreen,
                fontSize: 68,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
                height: 1.0,
                shadows: [
                  Shadow(
                    color: AppColors.crtTextGreen.withOpacity(0.6),
                    blurRadius: 18,
                  ),
                  Shadow(
                    color: AppColors.crtTextGreen.withOpacity(0.3),
                    blurRadius: 36,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Animated EKG Wave
          const EkgWaveLine(height: 32),
          const SizedBox(height: 12),
          // Divider Line
          Container(
            height: 1,
            color: AppColors.crtGrid.withOpacity(0.6),
          ),
          const SizedBox(height: 12),
          // Bottom Stats: Peso & Racha
          Row(
            children: [
              // Peso
              Expanded(
                child: InkWell(
                  onTap: () => onNavigate(1), // Go to weight tracker
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "PESO",
                          style: TextStyle(
                            color: AppColors.crtSubtext,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              weightStr,
                              style: const TextStyle(
                                color: AppColors.crtTextGreen,
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Text(
                              "KG",
                              style: TextStyle(
                                color: Color(0xFF7C6CE6),
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Container(
                width: 1,
                height: 38,
                color: AppColors.crtGrid.withOpacity(0.6),
              ),
              // Racha
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 18, top: 4, bottom: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "RACHA",
                        style: TextStyle(
                          color: AppColors.crtSubtext,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            streak.toString(),
                            style: const TextStyle(
                              color: AppColors.crtTextGreen,
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            "DÍAS",
                            style: TextStyle(
                              color: Color(0xFF7C6CE6),
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// --- 3. 3D CLAYMORPHIC SCI-FI ACTION CARDS (FAITHFUL TO ORIGINAL REFERENCE) ---
class SciFiMissionCard extends StatefulWidget {
  final String subtitle;
  final String title;
  final IconData icon;
  final VoidCallback onTap;
  final bool isCompleted;

  const SciFiMissionCard({
    super.key,
    required this.subtitle,
    required this.title,
    required this.icon,
    required this.onTap,
    this.isCompleted = false,
  });

  @override
  State<SciFiMissionCard> createState() => _SciFiMissionCardState();
}

class _SciFiMissionCardState extends State<SciFiMissionCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          // 1. DUAL-LAYER OUTER 3D WHITE PLASTIC TRAY
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFFFFFFF),
                Color(0xFFF1F5F9),
                Color(0xFFE2E8F0),
                Color(0xFFCBD5E1),
              ],
              stops: [0.0, 0.25, 0.75, 1.0],
            ),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: Colors.white, width: 2.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.14),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: const Color(0xFF64748B).withOpacity(0.15),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 2. INSET / RECESSED ORANGE BUTTON BED
              Container(
                height: 98,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: LinearGradient(
                    colors: widget.isCompleted
                        ? [const Color(0xFF4ADE80), const Color(0xFF16A34A)]
                        : [const Color(0xFFECA338), const Color(0xFFE28B1E)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: widget.isCompleted
                        ? const Color(0xFF86EFAC)
                        : const Color(0xFFFFD59E),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  child: Row(
                    children: [
                      // Text info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              widget.subtitle.toUpperCase(),
                              style: TextStyle(
                                color: Colors.black.withOpacity(0.6),
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.title,
                              style: const TextStyle(
                                color: Color(0xFF1E293B),
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                fontStyle: FontStyle.italic,
                                letterSpacing: 0.6,
                                height: 1.1,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),

                      // 3. 3D CONCENTRIC DIAL / INDUSTRIAL PUSH BUTTON (from reference!)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 80),
                        transform: Matrix4.translationValues(0, _isPressed ? 3 : 0, 0),
                        width: 66,
                        height: 66,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          // Outer beveled ring
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFFE57B28),
                              Color(0xFFB55616),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.28),
                              blurRadius: _isPressed ? 4 : 8,
                              offset: Offset(0, _isPressed ? 2 : 5),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(5),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            // Middle metallic ring
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0xFFFFB366),
                                Color(0xFFC7641F),
                              ],
                            ),
                          ),
                          padding: const EdgeInsets.all(4),
                          child: Container(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              // Inner raised disc
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFFD3681D),
                                  Color(0xFFA8480D),
                                ],
                              ),
                            ),
                            child: Center(
                              child: Icon(
                                widget.icon,
                                color: Colors.white,
                                size: 28,
                                shadows: [
                                  Shadow(
                                    color: Colors.black.withOpacity(0.3),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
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

              const SizedBox(height: 6),

              // 4. DIAGONAL VENT SLATS IN BOTTOM RIGHT OF WHITE TRAY (from reference image!)
              Padding(
                padding: const EdgeInsets.only(right: 14.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: List.generate(
                    5,
                    (i) => Container(
                      margin: const EdgeInsets.only(left: 5),
                      width: 12,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFF94A3B8).withOpacity(0.45),
                        borderRadius: BorderRadius.circular(2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withOpacity(0.8),
                            offset: const Offset(0, 1),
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
    );
  }
}

// --- 4. 3D CLAYMORPHIC MINI ACTION CARDS (Libre & Descanso) ---
class SciFiMiniActionCard extends StatefulWidget {
  final String subtitle;
  final String title;
  final IconData icon;
  final Color bgColor;
  final Color accentColor;
  final VoidCallback onTap;

  const SciFiMiniActionCard({
    super.key,
    required this.subtitle,
    required this.title,
    required this.icon,
    required this.bgColor,
    required this.accentColor,
    required this.onTap,
  });

  @override
  State<SciFiMiniActionCard> createState() => _SciFiMiniActionCardState();
}

class _SciFiMiniActionCardState extends State<SciFiMiniActionCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          height: 96,
          decoration: BoxDecoration(
            // 3D White molded plastic base
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFFFFFFF),
                Color(0xFFF8FAFC),
                Color(0xFFF1F5F9),
                Color(0xFFE2E8F0),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white, width: 2.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.10),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: widget.accentColor.withOpacity(0.12),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Left Accent Color Ridge
              Positioned(
                left: 0,
                top: 18,
                bottom: 18,
                child: Container(
                  width: 5,
                  decoration: BoxDecoration(
                    color: widget.accentColor,
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(5),
                      bottomRight: Radius.circular(5),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: widget.accentColor.withOpacity(0.5),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    const SizedBox(width: 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            widget.subtitle.toUpperCase(),
                            style: TextStyle(
                              color: widget.accentColor,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            widget.title,
                            style: const TextStyle(
                              color: Color(0xFF1E293B),
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Recessed circular 3D icon button on the right
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.bgColor,
                        border: Border.all(
                          color: widget.accentColor.withOpacity(0.35),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          widget.icon,
                          color: widget.accentColor,
                          size: 24,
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
    );
  }
}

// --- 5. DRAGON BALL CEREMONIAL ALTAR (ZONA SUBTERRÁNEA // NÚCLEO) ---
// Altar ceremonial diegético integrado en el mamparo subterráneo sin líneas de borde artificiales:
// 1. Placa de Mamparo (Wall Plaque) anclada a la pared con telemetría.
// 2. Stand de Altar 3D Claymórfico: Cavidad rehundida en el mamparo con lecho de terciopelo imperial.
// 3. Efecto físico de hundimiento en tela ("como si en una tela se hundiera por el peso de las esferas").
// 4. Profundidad escalonada en Z con superposición (Fila 2 en frente de Fila 1, Fila 3 en frente de Fila 2).
// 5. Esferas pendientes translúcidas y parpadeando/respirando suavemente.
class CockpitDragonBallPedestal extends StatefulWidget {
  final List<int> statuses; // 7 días: 0=Pendiente, 1=Entrenado, 2=Descanso
  final int todayWeekday; // 1 a 7 (LUN a DOM)

  const CockpitDragonBallPedestal({
    super.key,
    required this.statuses,
    required this.todayWeekday,
  });

  @override
  State<CockpitDragonBallPedestal> createState() =>
      _CockpitDragonBallPedestalState();
}

class _CockpitDragonBallPedestalState extends State<CockpitDragonBallPedestal>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _pulseAnimation = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOutSine,
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dayNames = ['LUN', 'MAR', 'MIÉ', 'JUE', 'VIE', 'SÁB', 'DOM'];
    final collectedCount = widget.statuses.where((s) => s > 0).length;

    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ELEMENTO A: PLACA METÁLICA DE MAMPARO EN PARED
            _buildWallPlaque(collectedCount),

            const SizedBox(height: 12),

            // ELEMENTO B: STAND DE ALTAR SIN BORDES ARTIFICIALES CON SUPERPOSICIÓN EN Z
            _buildAltarStand(dayNames, collectedCount),
          ],
        );
      },
    );
  }

  // --- PLACA DE MAMPARO EN PARED CON PERNOS Y TELEMETRÍA ---
  Widget _buildWallPlaque(int collectedCount) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1E293B),
            Color(0xFF141F2B),
            Color(0xFF0A1017),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.60),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: const Color(0xFF00E5FF).withOpacity(0.08),
            blurRadius: 14,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              _buildHexBolt(),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF00E5FF),
                          boxShadow: [
                            BoxShadow(color: Color(0xFF00E5FF), blurRadius: 6),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        "ZONA SUBTERRÁNEA // NÚCLEO",
                        style: TextStyle(
                          color: Color(0xFF00E5FF),
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.8,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    "ALTAR DE LAS 7 ESFERAS",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5.5),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF3B1D04), Color(0xFF220F02)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF9500).withOpacity(0.24),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.star, color: Color(0xFFFF9500), size: 13),
                    const SizedBox(width: 5),
                    Text(
                      "$collectedCount/7 ACTIVAS",
                      style: const TextStyle(
                        color: Color(0xFFFF9500),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _buildHexBolt(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHexBolt() {
    return Container(
      width: 10,
      height: 10,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFF334155),
        boxShadow: [
          BoxShadow(color: Colors.black45, blurRadius: 2, offset: Offset(0, 1)),
        ],
      ),
      child: Center(
        child: Container(
          width: 3.5,
          height: 3.5,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFF94A3B8),
          ),
        ),
      ),
    );
  }

    // --- STAND 3D CLAYMÓRFICO: PEDESTAL FÍSICO 3D (PERSPECTIVA PRONUNCIADA, TERCIOPELO ROJO Y CUENCAS REALISTAS) ---
  Widget _buildAltarStand(List<String> dayNames, int collectedCount) {
    const double cushionTotalHeight = 274.0;
    const double rollStartY = 224.0; // Altura donde la superficie superior redondea suavemente hacia el frente
    const double insetTop = 72.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // =====================================================================
        // 1. COJÍN ACOLCHADO UNIFICADO (LECHO SUPERIOR + BORDE REDONDEADO + CARA FRONTAL)
        // Todo en una sola silueta continua sin uniones de 180° rígidas
        // =====================================================================
        ClipPath(
          clipper: const _AcolchadoCushionClipper(
            insetTop: insetTop,
            topRadius: 16.0,
            bottomRadius: 18.0,
            rollStartY: rollStartY,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final double width = constraints.maxWidth;
              final double cx = width / 2;

              // Centros de las 7 esferas en perspectiva profunda:
              // Fila 1 (Atrás, Y=44): más cerradas hacia el centro (cx ± 40)
              // Fila 2 (Medio, Y=116): intermedia (cx ± 78, cx)
              // Fila 3 (Frente, Y=186): base ancha (cx ± 56)
              final List<Offset> centers = [
                Offset(cx - 40, 44),  // 0: LUN (1 estrella)
                Offset(cx + 40, 44),  // 1: MAR (2 estrellas)
                Offset(cx - 78, 116), // 2: MIÉ (3 estrellas)
                Offset(cx, 116),      // 3: JUE (4 estrellas)
                Offset(cx + 78, 116), // 4: VIE (5 estrellas)
                Offset(cx - 56, 186), // 5: SÁB (6 estrellas)
                Offset(cx + 56, 186), // 6: DOM (7 estrellas)
              ];

              return SizedBox(
                width: width,
                height: cushionTotalHeight,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // A. LECHO Y COJÍN DE TERCIOPELO CONTINUO: POZOS GRAVITATORIOS, PLIEGUES RADIALES
                    // FIELES A LA FOTO DE REFERENCIA, REFLEJO CÁUSTICO ÁMBAR Y BORDE ACOLCHADO MULLIDO
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _UnifiedVelvetCushionPainter(
                          statuses: widget.statuses,
                          todayWeekday: widget.todayWeekday,
                          pulse: _pulseAnimation.value,
                          centers: centers,
                          insetTop: insetTop,
                          rollStartY: rollStartY,
                        ),
                      ),
                    ),

                    // B. LAS 7 ESFERAS APOYADAS Y ENCAJADAS DENTRO DE SUS RESPECTIVAS CUENCAS
                    _buildPositionedPod(0, 1, dayNames[0], centers[0]),
                    _buildPositionedPod(1, 2, dayNames[1], centers[1]),
                    _buildPositionedPod(2, 3, dayNames[2], centers[2]),
                    _buildPositionedPod(3, 4, dayNames[3], centers[3]),
                    _buildPositionedPod(4, 5, dayNames[4], centers[4]),
                    _buildPositionedPod(5, 6, dayNames[5], centers[5]),
                    _buildPositionedPod(6, 7, dayNames[6], centers[6]),
                  ],
                ),
              );
            },
          ),
        ),

        // =====================================================================
        // 2. CHASIS ESTRUCTURAL DE TITANIO (ANCLAJE INFERIOR INDUSTRIAL: 28px)
        // Se asienta directamente bajo el cojín acolchado, con pernos, conductos cian y nodo
        // =====================================================================
        Container(
          height: 28,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(18),
            ),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF2C3A4D), // Titanio aeroespacial cepillado
                Color(0xFF1A2432),
                Color(0xFF0C121A), // Base anclada al mamparo
              ],
            ),
            border: const Border(
              top: BorderSide(color: Color(0xFF475569), width: 1.0),
              bottom: BorderSide(color: Color(0xFF1E293B), width: 1.0),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.96),
                blurRadius: 36,
                offset: const Offset(0, 18),
              ),
              BoxShadow(
                color: Colors.black.withOpacity(0.65),
                blurRadius: 50,
                offset: const Offset(0, 28),
              ),
              BoxShadow(
                color: const Color(0xFF00E5FF).withOpacity(0.10),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildMiniHexBolt(),
                  const SizedBox(width: 8),
                  _buildMiniHexBolt(),
                ],
              ),
              // Conductos de energía cian y nodo central
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44,
                    height: 2.5,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(1.5),
                      color: const Color(0xFF00E5FF).withOpacity(0.70),
                      boxShadow: const [
                        BoxShadow(color: Color(0xFF00E5FF), blurRadius: 6),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFF00E5FF),
                      boxShadow: [
                        BoxShadow(color: Color(0xFF00E5FF), blurRadius: 8),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 44,
                    height: 2.5,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(1.5),
                      color: const Color(0xFF00E5FF).withOpacity(0.70),
                      boxShadow: const [
                        BoxShadow(color: Color(0xFF00E5FF), blurRadius: 6),
                      ],
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildMiniHexBolt(),
                  const SizedBox(width: 8),
                  _buildMiniHexBolt(),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMiniHexBolt() {
    return Container(
      width: 6,
      height: 6,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFF334155),
        boxShadow: [
          BoxShadow(
              color: Colors.black45, blurRadius: 1, offset: Offset(0, 0.5)),
        ],
      ),
      child: Center(
        child: Container(
          width: 2,
          height: 2,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFF94A3B8),
          ),
        ),
      ),
    );
  }

  Widget _buildPositionedPod(
      int index, int stars, String dayLabel, Offset center) {
    final status =
        index < widget.statuses.length ? widget.statuses[index] : 0;
    final isToday = widget.todayWeekday == (index + 1);

    return Positioned(
      left: center.dx - 28, // 56 / 2 = 28
      top: center.dy - 26, // Asienta la esfera 2px más adentro del lecho de tela
      child: _DragonBallPod(
        stars: stars,
        dayLabel: dayLabel,
        status: status,
        isToday: isToday,
        pulse: _pulseAnimation.value,
      ),
    );
  }
}

// --- CLIPPER DE SILUETA CONTINUA DE COJÍN ACOLCHADO EN PERSPECTIVA 3D ---
class _AcolchadoCushionClipper extends CustomClipper<Path> {
  final double insetTop;
  final double topRadius;
  final double bottomRadius;
  final double rollStartY;

  const _AcolchadoCushionClipper({
    this.insetTop = 72.0,
    this.topRadius = 16.0,
    this.bottomRadius = 18.0,
    this.rollStartY = 224.0,
  });

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final rTop = topRadius;
    final rBot = bottomRadius;

    final path = Path();
    // Esquina superior izquierda (rehundida hacia adentro insetTop)
    path.moveTo(insetTop + rTop, 0);
    // Borde superior horizontal
    path.lineTo(w - insetTop - rTop, 0);
    // Curva suave esquina superior derecha
    path.quadraticBezierTo(w - insetTop, 0, w - insetTop + (rTop * 0.65), rTop * 0.75);
    // Flanco lateral derecho en perspectiva descendente hasta el inicio del rollover frontal
    path.lineTo(w, rollStartY);
    // Cara vertical frontal derecha
    path.lineTo(w, h - rBot);
    // Esquina inferior derecha redondeada y acolchada
    path.quadraticBezierTo(w, h, w - rBot, h);
    // Borde inferior
    path.lineTo(rBot, h);
    // Esquina inferior izquierda redondeada y acolchada
    path.quadraticBezierTo(0, h, 0, h - rBot);
    // Cara vertical frontal izquierda
    path.lineTo(0, rollStartY);
    // Flanco lateral izquierdo en perspectiva ascendente hacia la esquina superior izquierda
    path.lineTo(insetTop - (rTop * 0.65), rTop * 0.75);
    // Curva suave esquina superior izquierda
    path.quadraticBezierTo(insetTop, 0, insetTop + rTop, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _AcolchadoCushionClipper oldClipper) =>
      oldClipper.insetTop != insetTop ||
      oldClipper.topRadius != topRadius ||
      oldClipper.bottomRadius != bottomRadius ||
      oldClipper.rollStartY != rollStartY;
}

// --- PINTOR UNIFICADO DEL LECHO Y COJÍN DE TERCIOPELO ROJO 3D ---
class _UnifiedVelvetCushionPainter extends CustomPainter {
  final List<int> statuses;
  final int todayWeekday;
  final double pulse;
  final List<Offset> centers;
  final double insetTop;
  final double rollStartY;

  _UnifiedVelvetCushionPainter({
    required this.statuses,
    required this.todayWeekday,
    required this.pulse,
    required this.centers,
    this.insetTop = 72.0,
    this.rollStartY = 224.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // 1. BASE DE TERCIOPELO ROJO IMPERIAL PROFUNDO (VOLUMEN CONTINUO RICO)
    final basePaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0.0, -0.28),
        radius: 1.30,
        colors: [
          Color(0xFFB0122A), // Carmesí imperial iluminado cenitalmente
          Color(0xFF820616), // Granate de terciopelo profundo
          Color(0xFF4C020D), // Penumbra rica
          Color(0xFF200005), // Sombra profunda de terciopelo
        ],
        stops: [0.0, 0.38, 0.72, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, basePaint);

    // 2. SOMBRA CENITAL DE PERSPECTIVA (Hacia el mamparo trasero de la nave)
    final topShadowPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.black.withOpacity(0.75),
          Colors.black.withOpacity(0.35),
          Colors.black.withOpacity(0.08),
          Colors.transparent,
        ],
        stops: const [0.0, 0.16, 0.35, 0.60],
      ).createShader(rect);
    canvas.drawRect(rect, topShadowPaint);

    // 3. ONDULACIONES Y PLIEGUES ORGÁNICOS DE TELA REALISTAS (ONDAS AMPLIAS Y HAMACAS)
    _drawBroadFabricWaves(canvas, size, centers);

    // 4. PLIEGUES RADIALES DE TENSIÓN ORGÁNICOS POR CADA ESFERA (FIEL A media_1788723103329.jpg)
    for (int i = 0; i < centers.length; i++) {
      _drawSphereTensionFolds(canvas, centers[i], i, size);
    }

    // 5. CUENCAS REALISTAS CON COLLAR ELEVADO, POZO CÓNCAVO, UMBRA DE CONTACTO Y REFLEJO CÁUSTICO ÁMBAR
    for (int i = 0; i < centers.length; i++) {
      final c = centers[i];
      final status = i < statuses.length ? statuses[i] : 0;
      final isToday = todayWeekday == (i + 1);
      _drawSunkenCuenca(canvas, c, status, isToday, pulse);
    }

    // 6. BORDE FRONTAL ACOLCHADO REDONDEADO (ROLLOVER CILÍNDRICO MULLIDO CONTINUO)
    // Sin costuras rígidas, con un suave brillo satinado cenital de terciopelo
    final rollSheenRect = Rect.fromLTWH(0, rollStartY - 10, size.width, 28.0);
    final rollSheenPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          const Color(0xFFFF5277).withOpacity(0.18),
          const Color(0xFFFF85A1).withOpacity(0.32),
          const Color(0xFFFF5277).withOpacity(0.14),
          Colors.transparent,
        ],
        stops: const [0.0, 0.28, 0.52, 0.78, 1.0],
      ).createShader(rollSheenRect)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);
    canvas.drawRect(rollSheenRect, rollSheenPaint);

    // 7. CARA VERTICAL FRONTAL DEL COJÍN (Y = rollStartY + 16 a size.height)
    final frontFaceRect = Rect.fromLTWH(0, rollStartY + 16, size.width, size.height - (rollStartY + 16));
    final frontFacePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF6B0413).withOpacity(0.50),
          const Color(0xFF42020A).withOpacity(0.75),
          const Color(0xFF1E0005).withOpacity(0.95),
          const Color(0xFF0A0002), // Sombra de unión con el chasis de titanio
        ],
        stops: const [0.0, 0.40, 0.75, 1.0],
      ).createShader(frontFaceRect);
    canvas.drawRect(frontFaceRect, frontFacePaint);

    // Pliegues verticales sutiles de tapicería en la cara frontal acolchada
    final cx = size.width / 2;
    final List<double> verticalTufts = [cx - 95, cx - 35, cx + 35, cx + 95];
    for (final vx in verticalTufts) {
      if (vx > 10 && vx < size.width - 10) {
        final tuftShadow = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.0
          ..color = const Color(0xFF040001).withOpacity(0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
        canvas.drawLine(
          Offset(vx, rollStartY + 12),
          Offset(vx + (vx > cx ? 4 : -4), size.height - 2),
          tuftShadow,
        );

        final tuftLight = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = const Color(0xFFFF5277).withOpacity(0.18)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);
        canvas.drawLine(
          Offset(vx - 1.5, rollStartY + 12),
          Offset(vx + (vx > cx ? 4 : -4) - 1.5, size.height - 2),
          tuftLight,
        );
      }
    }

    // Viñetas laterales para curvatura cilíndrica convexa en los costados
    final frontVignette = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Colors.black.withOpacity(0.45),
          Colors.transparent,
          Colors.black.withOpacity(0.45),
        ],
        stops: const [0.0, 0.20, 1.0],
      ).createShader(frontFaceRect);
    canvas.drawRect(frontFaceRect, frontVignette);

    // Hendidura física de unión con la base de titanio
    final bottomSeam = Paint()
      ..color = Colors.black.withOpacity(0.85)
      ..strokeWidth = 1.5;
    canvas.drawLine(
      Offset(0, size.height - 0.75),
      Offset(size.width, size.height - 0.75),
      bottomSeam,
    );
  }

  // --- ONDAS Y PLIEGUES ORGÁNICOS DE TELA REALISTAS (DRAPERÍA FÍSICA CONTINUA) ---
  void _drawBroadFabricWaves(Canvas canvas, Size size, List<Offset> centers) {
    if (centers.length < 7) return;

    final c0 = centers[0]; // LUN
    final c1 = centers[1]; // MAR
    final c2 = centers[2]; // MIÉ
    final c3 = centers[3]; // JUE (centro)
    final c4 = centers[4]; // VIE
    final c5 = centers[5]; // SÁB
    final c6 = centers[6]; // DOM
    final cx = size.width / 2;

    void drawFabricFold(Path path, {double shadowW = 7.5, double lightW = 3.8, double blur = 4.0, double opacity = 1.0}) {
      final wShadow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = shadowW
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF040001).withOpacity(0.52 * opacity)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur);

      final wHighlight = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = lightW
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFFF5277).withOpacity(0.24 * opacity)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur * 0.65);

      canvas.drawPath(path, wShadow);
      canvas.drawPath(path, wHighlight);
    }

    // A. Puentes de tensión catenarios entre LUN y MAR
    final pTop1 = Path()
      ..moveTo(c0.dx + 18, c0.dy + 6)
      ..quadraticBezierTo(cx, c0.dy + 15, c1.dx - 18, c1.dy + 6);
    drawFabricFold(pTop1, shadowW: 8.0, lightW: 4.0, blur: 4.5, opacity: 0.90);

    final pTop2 = Path()
      ..moveTo(c0.dx + 14, c0.dy + 18)
      ..quadraticBezierTo(cx, c0.dy + 28, c1.dx - 14, c1.dy + 18);
    drawFabricFold(pTop2, shadowW: 7.0, lightW: 3.5, blur: 4.0, opacity: 0.80);

    // B. Pliegues diagonales de tensión convergiendo desde LUN y MAR hacia JUE (Centro)
    final pDiagL = Path()
      ..moveTo(c0.dx + 8, c0.dy + 24)
      ..cubicTo(c0.dx + 20, (c0.dy + c3.dy) / 2, c3.dx - 22, c3.dy - 10, c3.dx - 12, c3.dy + 2);
    drawFabricFold(pDiagL, shadowW: 8.5, lightW: 4.2, blur: 4.5, opacity: 0.85);

    final pDiagR = Path()
      ..moveTo(c1.dx - 8, c1.dy + 24)
      ..cubicTo(c1.dx - 20, (c1.dy + c3.dy) / 2, c3.dx + 22, c3.dy - 10, c3.dx + 12, c3.dy + 2);
    drawFabricFold(pDiagR, shadowW: 8.5, lightW: 4.2, blur: 4.5, opacity: 0.85);

    // C. Puentes de tensión en la fila media (MIÉ ↔ JUE ↔ VIE)
    final pMidL1 = Path()
      ..moveTo(c2.dx + 20, c2.dy + 4)
      ..quadraticBezierTo((c2.dx + c3.dx) / 2, c2.dy + 14, c3.dx - 20, c3.dy + 4);
    drawFabricFold(pMidL1, shadowW: 8.0, lightW: 4.0, blur: 4.5, opacity: 0.85);

    final pMidL2 = Path()
      ..moveTo(c2.dx + 16, c2.dy + 18)
      ..quadraticBezierTo((c2.dx + c3.dx) / 2, c2.dy + 26, c3.dx - 16, c3.dy + 18);
    drawFabricFold(pMidL2, shadowW: 7.5, lightW: 3.8, blur: 4.0, opacity: 0.80);

    final pMidR1 = Path()
      ..moveTo(c3.dx + 20, c3.dy + 4)
      ..quadraticBezierTo((c3.dx + c4.dx) / 2, c4.dy + 14, c4.dx - 20, c4.dy + 4);
    drawFabricFold(pMidR1, shadowW: 8.0, lightW: 4.0, blur: 4.5, opacity: 0.85);

    final pMidR2 = Path()
      ..moveTo(c3.dx + 16, c3.dy + 18)
      ..quadraticBezierTo((c3.dx + c4.dx) / 2, c4.dy + 26, c4.dx - 16, c4.dy + 18);
    drawFabricFold(pMidR2, shadowW: 7.5, lightW: 3.8, blur: 4.0, opacity: 0.80);

    // D. Pliegues diagonales desde la fila media hacia SÁB y DOM
    final pLowDiagL = Path()
      ..moveTo(c3.dx - 14, c3.dy + 22)
      ..cubicTo((c3.dx + c5.dx) / 2, c3.dy + 38, c5.dx + 18, c5.dy - 12, c5.dx + 6, c5.dy - 4);
    drawFabricFold(pLowDiagL, shadowW: 8.5, lightW: 4.2, blur: 4.5, opacity: 0.85);

    final pLowDiagR = Path()
      ..moveTo(c3.dx + 14, c3.dy + 22)
      ..cubicTo((c3.dx + c6.dx) / 2, c3.dy + 38, c6.dx - 18, c6.dy - 12, c6.dx - 6, c6.dy - 4);
    drawFabricFold(pLowDiagR, shadowW: 8.5, lightW: 4.2, blur: 4.5, opacity: 0.85);

    final pLowOuterL = Path()
      ..moveTo(c2.dx + 4, c2.dy + 26)
      ..quadraticBezierTo(c5.dx - 18, (c2.dy + c5.dy) / 2, c5.dx - 12, c5.dy - 6);
    drawFabricFold(pLowOuterL, shadowW: 7.5, lightW: 3.8, blur: 4.0, opacity: 0.80);

    final pLowOuterR = Path()
      ..moveTo(c4.dx - 4, c4.dy + 26)
      ..quadraticBezierTo(c6.dx + 18, (c4.dy + c6.dy) / 2, c6.dx + 12, c6.dy - 6);
    drawFabricFold(pLowOuterR, shadowW: 7.5, lightW: 3.8, blur: 4.0, opacity: 0.80);

    // E. Hamacas suaves frontales entre SÁB y DOM
    final pFrontSwag1 = Path()
      ..moveTo(c5.dx + 18, c5.dy + 8)
      ..quadraticBezierTo(cx, c5.dy + 22, c6.dx - 18, c6.dy + 8);
    drawFabricFold(pFrontSwag1, shadowW: 9.0, lightW: 4.5, blur: 5.0, opacity: 0.90);

    final pFrontSwag2 = Path()
      ..moveTo(c5.dx + 12, c5.dy + 20)
      ..quadraticBezierTo(cx, c5.dy + 34, c6.dx - 12, c6.dy + 20);
    drawFabricFold(pFrontSwag2, shadowW: 8.0, lightW: 4.0, blur: 4.5, opacity: 0.80);

    // F. Drapería lateral exterior hacia los flancos en perspectiva
    drawFabricFold(
      Path()..moveTo(c2.dx - 18, c2.dy + 2)..cubicTo(c2.dx - 45, c2.dy + 12, insetTop * 0.75, c2.dy + 20, 24, c2.dy + 30),
      shadowW: 10.0, lightW: 5.0, blur: 5.5, opacity: 0.80,
    );
    drawFabricFold(
      Path()..moveTo(c5.dx - 20, c5.dy + 4)..cubicTo(c5.dx - 48, c5.dy + 16, 42, c5.dy + 24, 14, c5.dy + 34),
      shadowW: 11.0, lightW: 5.5, blur: 6.0, opacity: 0.85,
    );
    drawFabricFold(
      Path()..moveTo(c4.dx + 18, c4.dy + 2)..cubicTo(c4.dx + 45, c4.dy + 12, size.width - (insetTop * 0.75), c4.dy + 20, size.width - 24, c4.dy + 30),
      shadowW: 10.0, lightW: 5.0, blur: 5.5, opacity: 0.80,
    );
    drawFabricFold(
      Path()..moveTo(c6.dx + 20, c6.dy + 4)..cubicTo(c6.dx + 48, c6.dy + 16, size.width - 42, c6.dy + 24, size.width - 14, c6.dy + 34),
      shadowW: 11.0, lightW: 5.5, blur: 6.0, opacity: 0.85,
    );

    // G. Caídas frontales de tela fluyendo suavemente hacia el rollover frontal
    drawFabricFold(
      Path()..moveTo(c5.dx - 6, c5.dy + 20)..quadraticBezierTo(c5.dx - 14, rollStartY - 6, c5.dx - 22, rollStartY + 16),
      shadowW: 9.5, lightW: 4.8, blur: 5.0, opacity: 0.85,
    );
    drawFabricFold(
      Path()..moveTo(c5.dx + 8, c5.dy + 22)..quadraticBezierTo(cx - 16, rollStartY - 4, cx - 22, rollStartY + 18),
      shadowW: 9.0, lightW: 4.5, blur: 5.0, opacity: 0.80,
    );
    drawFabricFold(
      Path()..moveTo(c6.dx - 8, c6.dy + 22)..quadraticBezierTo(cx + 16, rollStartY - 4, cx + 22, rollStartY + 18),
      shadowW: 9.0, lightW: 4.5, blur: 5.0, opacity: 0.80,
    );
    drawFabricFold(
      Path()..moveTo(c6.dx + 6, c6.dy + 20)..quadraticBezierTo(c6.dx + 14, rollStartY - 6, c6.dx + 22, rollStartY + 16),
      shadowW: 9.5, lightW: 4.8, blur: 5.0, opacity: 0.85,
    );
  }

  // --- PLIEGUES LOCALES ORGÁNICOS ASIMÉTRICOS POR ESFERA ---
  void _drawSphereTensionFolds(Canvas canvas, Offset center, int index, Size size) {
    final sc = Offset(center.dx, center.dy + 4);

    // En tela real, cada esfera genera 3 a 4 frunces primarios asimétricos según su posición:
    final List<List<double>> puckerAnglesByIndex = [
      [2.35, 2.80, 3.14, -2.45], // LUN (0, atrás-izq): frunces hacia exterior izq y arriba
      [0.0, 0.35, 0.78, -0.68],  // MAR (1, atrás-der): frunces hacia exterior der y arriba
      [1.90, 2.50, 3.00, 1.45],  // MIÉ (2, medio-izq): frunces fanning hacia flanco izq y frente
      [1.25, 1.57, 1.88],        // JUE (3, centro): frunces descendentes hacia la apertura frontal
      [0.15, 0.65, 1.25, 1.68],  // VIE (4, medio-der): frunces fanning hacia flanco der y frente
      [1.30, 1.70, 2.15, 2.65],  // SÁB (5, frente-izq): frunces amplios cayendo al frente-izq
      [0.48, 0.98, 1.44, 1.84],  // DOM (6, frente-der): frunces amplios cayendo al frente-der
    ];

    final angles = index < puckerAnglesByIndex.length
        ? puckerAnglesByIndex[index]
        : [1.10, 1.57, 2.05];

    for (int i = 0; i < angles.length; i++) {
      final angle = angles[i];
      const double rStart = 28.0;
      final pStart = Offset(
        sc.dx + rStart * math.cos(angle),
        sc.dy + (rStart * 0.72) * math.sin(angle),
      );

      // Longitudes variables para asimetría orgánica
      final double foldLen = 18.0 + (i * 7.5) + (index % 3) * 4.0;
      final pEnd = Offset(
        sc.dx + (rStart + foldLen) * math.cos(angle),
        sc.dy + ((rStart + foldLen) * 0.72) * math.sin(angle),
      );

      final double waveSign = (i % 2 == 0) ? 1.0 : -1.0;
      final pMid = Offset(
        (pStart.dx + pEnd.dx) / 2 - (math.sin(angle) * 3.0 * waveSign),
        (pStart.dy + pEnd.dy) / 2 + (math.cos(angle) * 2.2 * waveSign),
      );

      final foldPath = Path()
        ..moveTo(pStart.dx, pStart.dy)
        ..quadraticBezierTo(pMid.dx, pMid.dy, pEnd.dx, pEnd.dy);

      final shadowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.2
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF030001).withOpacity(0.48)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.2);
      canvas.drawPath(foldPath, shadowPaint);

      const highlightShift = Offset(-1.2, -1.0);
      final highlightPath = Path()
        ..moveTo(pStart.dx + highlightShift.dx, pStart.dy + highlightShift.dy)
        ..quadraticBezierTo(pMid.dx + highlightShift.dx, pMid.dy + highlightShift.dy, pEnd.dx + highlightShift.dx, pEnd.dy + highlightShift.dy);

      final highlightPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFFF5277).withOpacity(0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.8);
      canvas.drawPath(highlightPath, highlightPaint);
    }
  }

  // --- CUENCAS REALISTAS Y REFLEJO CÁUSTICO ÁMBAR DONDE CADA ESFERA REPOSA HUNDIDA ---
  void _drawSunkenCuenca(Canvas canvas, Offset center, int status, bool isToday, double pulse) {
    final ballBottomY = center.dy + 32;

    // 1. POZO CÓNCAVO HUNDIDO EN EL TERCIOPELO (El peso hunde la tela alrededor y debajo de la esfera)
    final cuencaBounds = Rect.fromCenter(
      center: Offset(center.dx, center.dy + 10),
      width: 76,
      height: 44,
    );
    final cuencaPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF030001).withOpacity(0.85),
          const Color(0xFF140003).withOpacity(0.55),
          const Color(0xFF2E0108).withOpacity(0.25),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 0.75, 1.0],
      ).createShader(cuencaBounds);
    canvas.drawOval(cuencaBounds, cuencaPaint);

    // 2. SOMBRA DE CONTACTO DIRECTO (UMBRA DE APOYO ÍNTIMO - CERO ESPACIO VERTICAL)
    final contactUmbra = Paint()
      ..color = const Color(0xFF010000).withOpacity(0.96)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.8);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, ballBottomY - 0.5),
        width: 42,
        height: 10,
      ),
      contactUmbra,
    );

    final contactPenumbra = Paint()
      ..color = const Color(0xFF080001).withOpacity(0.68)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, ballBottomY + 2.0),
        width: 52,
        height: 14,
      ),
      contactPenumbra,
    );

    // 3. REFLEJO CÁUSTICO ÁMBAR DIFUSO (Luz refractada por la esfera de cristal sobre el terciopelo)
    // Ampliamente difuminado para iluminar la tela suavemente sin formar puntos o manchas duras
    if (status == 1) {
      final causticCenter = Offset(center.dx + 16, center.dy + 25);

      // Halo cálido amplio y difuso sobre el terciopelo carmesí
      final causticAura = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFD54F).withOpacity(0.35),
            const Color(0xFFFF9100).withOpacity(0.18),
            Colors.transparent,
          ],
          stops: const [0.0, 0.50, 1.0],
        ).createShader(Rect.fromCircle(center: causticCenter, radius: 28))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10.0);
      canvas.drawCircle(causticCenter, 28, causticAura);

      // Baño de luz cálida central difuminada (sin bordes duros ni aspecto de bola sólida)
      final causticSoftGlow = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFF59D).withOpacity(0.40),
            const Color(0xFFFFB300).withOpacity(0.20),
            Colors.transparent,
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(Rect.fromCircle(center: causticCenter, radius: 16))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.5);
      canvas.drawCircle(causticCenter, 16, causticSoftGlow);
    } else if (status == 0) {
      // Para esferas pendientes: tenue calidez ambiental difuminada que titila suavemente
      final causticCenter = Offset(center.dx + 14, center.dy + 24);
      final double pendingAlpha = 0.08 + (0.07 * pulse);
      final causticAura = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFB300).withOpacity(pendingAlpha),
            Colors.transparent,
          ],
          stops: const [0.0, 1.0],
        ).createShader(Rect.fromCircle(center: causticCenter, radius: 20))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0);
      canvas.drawCircle(causticCenter, 20, causticAura);
    }
  }

  @override
  bool shouldRepaint(covariant _UnifiedVelvetCushionPainter oldDelegate) {
    return oldDelegate.pulse != pulse ||
        oldDelegate.statuses != statuses ||
        oldDelegate.todayWeekday != todayWeekday ||
        oldDelegate.insetTop != insetTop ||
        oldDelegate.rollStartY != rollStartY;
  }
}

// --- DRAGON BALL POD (ESFERA 3D CLAY VOLUMÉTRICA ENCAJADA + PASTILLA DEL DÍA) ---
class _DragonBallPod extends StatelessWidget {
  final int stars;
  final String dayLabel;
  final int status; // 0=Pendiente (transparente pulsante), 1=Activa, 2=Descanso (piedra anime)
  final bool isToday;
  final double pulse;

  const _DragonBallPod({
    required this.stars,
    required this.dayLabel,
    required this.status,
    required this.isToday,
    required this.pulse,
  });

  @override
  Widget build(BuildContext context) {
    const double ballSize = 56.0;

    return SizedBox(
      width: ballSize,
      height: ballSize + 22,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          // 1. ESFERA 3D CLAY VOLUMÉTRICA (56x56) ASENTADA EN LA CUENCA
          Positioned(
            top: 2,
            child: SizedBox(
              width: ballSize,
              height: ballSize,
              child: CustomPaint(
                size: const Size(ballSize, ballSize),
                painter: _DragonBallPainter(
                  stars: stars,
                  status: status,
                  isToday: isToday,
                  pulse: pulse,
                ),
              ),
            ),
          ),

          // 2. BADGE "HOY" SI ES EL DÍA ACTUAL (SUPERPUESTO ARRIBA)
          if (isToday)
            Positioned(
              top: -6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF5722), Color(0xFFE64A19)],
                  ),
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF5722).withOpacity(0.85),
                      blurRadius: 6,
                    ),
                  ],
                ),
                child: const Text(
                  "HOY",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 7.0,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),

          // 3. PASTILLA DEL DÍA (LUN, MAR, etc.) ANCLADA AL PIE DE LA CUENCA
          Positioned(
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isToday
                      ? const [Color(0xFF831843), Color(0xFF500724)]
                      : (status > 0
                          ? const [Color(0xFF1E293B), Color(0xFF0F172A)]
                          : const [Color(0xFF141F2B), Color(0xFF0A1017)]),
                ),
                borderRadius: BorderRadius.circular(6),
                border: isToday
                    ? Border.all(color: const Color(0xFFFF9500), width: 1.2)
                    : null,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.60),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 4.5,
                    height: 4.5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: status == 1
                          ? const Color(0xFF4ADE80)
                          : (status == 2
                              ? const Color(0xFF94A3B8)
                              : const Color(0xFF475569)),
                      boxShadow: status == 1
                          ? const [
                              BoxShadow(color: Color(0xFF4ADE80), blurRadius: 4)
                            ]
                          : null,
                    ),
                  ),
                  const SizedBox(width: 3.5),
                  Text(
                    dayLabel,
                    style: TextStyle(
                      color: isToday
                          ? const Color(0xFFFF9500)
                          : (status > 0 ? Colors.white : const Color(0xFF94A3B8)),
                      fontSize: 8.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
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

// --- PINTOR DE ESFERAS 3D CLAY (CRISTAL ÁMBAR LUMINOSO, ACTIVAS Y PIEDRA ANIME) ---
class _DragonBallPainter extends CustomPainter {
  final int stars;
  final int status; // 0=Pendiente (transparente pulsante), 1=Activa, 2=Piedra (Descanso)
  final bool isToday;
  final double pulse; // 0.0 a 1.0 para la respiración de las pendientes

  _DragonBallPainter({
    required this.stars,
    required this.status,
    required this.isToday,
    this.pulse = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // =========================================================================
    // ESTADO 2: PIEDRA 3D CLAY (DÍA DE DESCANSO - ESFERA MINERAL PULIDA)
    // Volumétrica, mate, consistente con la perspectiva y luces del altar
    // =========================================================================
    if (status == 2) {
      _drawAnimeStoneBall(canvas, center, radius, size.width);
      return;
    }

    // =========================================================================
    // ESTADOS 1 (ACTIVA SÓLIDA) Y 0 (PENDIENTE - CRISTAL ÁMBAR TRANSLÚCIDO PULSANTE)
    // =========================================================================
    final bool isActive = status == 1;

    // 1. CUERPO ESFÉRICO 3D CLAYMÓRFICO
    final Paint spherePaint = Paint();
    if (isActive) {
      // Estado activo: esfera 3D completa, sólida, dorada y luminosa
      spherePaint.shader = const RadialGradient(
        center: Alignment(-0.35, -0.38),
        radius: 0.95,
        colors: [
          Color(0xFFFFFDE7), // Brillo cenital cálido
          Color(0xFFFFD54F), // Oro brillante
          Color(0xFFFF9800), // Naranja característico Dragon Ball
          Color(0xFFF57C00), // Ámbar medio
          Color(0xFFBF360C), // Sombra de oclusión en el borde opuesto
        ],
        stops: [0.0, 0.22, 0.55, 0.82, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, spherePaint);
    } else {
      // Estado 0: esfera de cristal ámbar claramente translúcida que titila suavemente
      // Permite ver el lecho de tela y la cuenca oscura de fondo a través de ella
      final double coreAlpha = 0.20 + (0.24 * pulse); // 0.20 a 0.44 (translúcida y respirando)
      final double rimAlpha = 0.45 + (0.28 * pulse);  // 0.45 a 0.73 (definición de borde vítreo)
      final double topAlpha = 0.50 + (0.40 * pulse);  // 0.50 a 0.90 (titileo cenital)

      spherePaint.shader = RadialGradient(
        center: const Alignment(-0.35, -0.38),
        radius: 0.98,
        colors: [
          Color(0xFFFFF9C4).withOpacity(topAlpha),        // Destello superior miel pulsante
          Color(0xFFFFD54F).withOpacity(coreAlpha * 1.15), // Brillo ámbar translúcido
          Color(0xFFFF9800).withOpacity(coreAlpha),        // Cuerpo transparente de cristal
          Color(0xFFF57C00).withOpacity(rimAlpha * 0.70),  // Densidad en la curvatura
          Color(0xFFBF360C).withOpacity(rimAlpha),         // Borde de cristal ámbar
        ],
        stops: const [0.0, 0.25, 0.58, 0.85, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, spherePaint);

      // Borde exterior fino de cristal reflectante (definición vítrea)
      final glassRimPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = SweepGradient(
          colors: [
            Color(0xFFFFE082).withOpacity(0.35 + 0.30 * pulse),
            Color(0xFFFF9800).withOpacity(0.18 + 0.15 * pulse),
            Color(0xFFBF360C).withOpacity(0.30 + 0.20 * pulse),
            Color(0xFFFFE082).withOpacity(0.35 + 0.30 * pulse),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius - 0.6, glassRimPaint);
    }

    // 1b. Sombra de contacto oclusivo en el polo inferior (asienta la esfera en el lecho)
    final bottomOcclusion = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, 0.95),
        radius: 0.50,
        colors: [
          Color(0xFF100002).withOpacity(isActive ? 0.68 : (0.25 + 0.15 * pulse)),
          Color(0xFF320106).withOpacity(isActive ? 0.38 : 0.12),
          Colors.transparent,
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, bottomOcclusion);

    // 1c. Reflejo interno secundario en cuadrante inferior derecho (rebote de luz cáustica)
    if (isActive) {
      final causticInternalBounce = Paint()
        ..shader = RadialGradient(
          center: const Alignment(0.45, 0.50),
          radius: 0.45,
          colors: [
            const Color(0xFFFFD54F).withOpacity(0.45),
            Colors.transparent,
          ],
          stops: const [0.0, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, causticInternalBounce);
    }

    // 2. BRILLO ESPECULAR CLAY DIFUSO (FEATHERED SPECULAR GLINT)
    final glintCenter =
        Offset(center.dx - radius * 0.34, center.dy - radius * 0.36);
    final double glintRadius = radius * 0.38;
    final double glintAlpha =
        isActive ? 0.92 : (0.35 + 0.40 * pulse);

    final glintPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withOpacity(glintAlpha),
          Colors.white.withOpacity(glintAlpha * 0.50),
          Colors.white.withOpacity(0.0),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: glintCenter, radius: glintRadius));
    canvas.drawCircle(glintCenter, glintRadius, glintPaint);

    final pinGlint = Paint()..color = Colors.white.withOpacity(isActive ? 0.95 : (0.45 + 0.35 * pulse));
    canvas.drawCircle(glintCenter, 2.2, pinGlint);

    // 3. ESTRELLAS ROJAS DE 5 PUNTAS INTEGRADAS EN EL VOLUMEN
    _drawStars(canvas, center, radius, isActive: isActive, pulse: pulse);
  }

  // --- DIBUJO DE ESFERA DE PIEDRA CLAY 3D (DÍA DE DESCANSO - ESTILO CONSISTENTE CON ALTAR) ---
  void _drawAnimeStoneBall(
      Canvas canvas, Offset center, double radius, double sizeW) {
    // 1. CUERPO VOLUMÉTRICO 3D CLAY DE PIEDRA MINERAL / GRANITO PULIDO
    // Idéntica iluminación y perspectiva que las esferas de cristal, pero con textura mineral mate
    final stonePaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.35, -0.38),
        radius: 0.96,
        colors: [
          Color(0xFFF1F5F9), // Luz cenital suave en piedra (Slate 100)
          Color(0xFFCBD5E1), // Gris caliza claro (Slate 300)
          Color(0xFF94A3B8), // Pizarra mineral intermedia (Slate 400)
          Color(0xFF64748B), // Tono medio de roca (Slate 500)
          Color(0xFF334155), // Sombra propia de la esfera (Slate 700)
          Color(0xFF1E293B), // Oclusión profunda en el cuadrante inferior (Slate 800)
        ],
        stops: [0.0, 0.18, 0.42, 0.68, 0.88, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, stonePaint);

    // 2. SOMBRA DE CONTACTO OCLUSIVO INFERIOR (Asienta la esfera de piedra en la cuenca de tela)
    final stoneBottomOcclusion = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, 0.95),
        radius: 0.50,
        colors: [
          const Color(0xFF0F172A).withOpacity(0.70),
          const Color(0xFF1E293B).withOpacity(0.35),
          Colors.transparent,
        ],
        stops: const [0.0, 0.60, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, stoneBottomOcclusion);

    // 3. BRILLO MATE CLAY DIFUSO (Sin destello punzante de vidrio, sino lustre mineral/cerámico)
    final matteSheenCenter =
        Offset(center.dx - radius * 0.34, center.dy - radius * 0.36);
    final double matteSheenRadius = radius * 0.40;
    final matteSheenPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withOpacity(0.48),
          Colors.white.withOpacity(0.18),
          Colors.transparent,
        ],
        stops: const [0.0, 0.50, 1.0],
      ).createShader(Rect.fromCircle(center: matteSheenCenter, radius: matteSheenRadius));
    canvas.drawCircle(matteSheenCenter, matteSheenRadius, matteSheenPaint);

    // 4. ESTRELLAS FOSILIZADAS / GRABADAS EN LA PIEDRA (DORMANTE)
    _drawStars(canvas, center, radius, isActive: false, pulse: pulse, isStone: true);
  }

  // --- DIBUJO DE ESTRELLAS DE 5 PUNTAS (ROJAS O GRABADAS EN PIEDRA) ---
  void _drawStars(Canvas canvas, Offset center, double radius,
      {required bool isActive, required double pulse, bool isStone = false}) {
    final double starRadius = radius * 0.18;
    final double starAlpha =
        isActive ? 1.0 : (isStone ? 0.55 : (0.22 + 0.38 * pulse));

    final Paint starPaint = Paint()
      ..color = isStone
          ? const Color(0xFF475569).withOpacity(starAlpha)
          : (isActive
              ? const Color(0xFFD50000)
              : const Color(0xFFD50000).withOpacity(starAlpha))
      ..style = PaintingStyle.fill;

    final Paint stoneStarBevel = Paint()
      ..color = Colors.white.withOpacity(0.20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    void drawStarAt(double dx, double dy) {
      final Offset pos = center + Offset(dx, dy);
      final Path p = Path();
      const int points = 5;
      const double step = math.pi / points;
      for (int i = 0; i < points * 2; i++) {
        final double r = (i % 2 == 0) ? starRadius : starRadius * 0.42;
        final double angle = -math.pi / 2 + (i * step);
        final double x = pos.dx + math.cos(angle) * r;
        final double y = pos.dy + math.sin(angle) * r;
        if (i == 0) {
          p.moveTo(x, y);
        } else {
          p.lineTo(x, y);
        }
      }
      p.close();
      canvas.drawPath(p, starPaint);
      if (isStone) {
        canvas.drawPath(p, stoneStarBevel);
      }
    }

    switch (stars) {
      case 1:
        drawStarAt(0, 0);
        break;
      case 2:
        drawStarAt(-radius * 0.28, 0);
        drawStarAt(radius * 0.28, 0);
        break;
      case 3:
        drawStarAt(0, -radius * 0.32);
        drawStarAt(-radius * 0.32, radius * 0.24);
        drawStarAt(radius * 0.32, radius * 0.24);
        break;
      case 4:
        drawStarAt(-radius * 0.26, -radius * 0.26);
        drawStarAt(radius * 0.26, -radius * 0.26);
        drawStarAt(-radius * 0.26, radius * 0.26);
        drawStarAt(radius * 0.26, radius * 0.26);
        break;
      case 5:
        drawStarAt(0, -radius * 0.38);
        drawStarAt(-radius * 0.36, -radius * 0.10);
        drawStarAt(radius * 0.36, -radius * 0.10);
        drawStarAt(-radius * 0.22, radius * 0.32);
        drawStarAt(radius * 0.22, radius * 0.32);
        break;
      case 6:
        drawStarAt(-radius * 0.26, -radius * 0.34);
        drawStarAt(radius * 0.26, -radius * 0.34);
        drawStarAt(-radius * 0.26, 0);
        drawStarAt(radius * 0.26, 0);
        drawStarAt(-radius * 0.26, radius * 0.34);
        drawStarAt(radius * 0.26, radius * 0.34);
        break;
      case 7:
        drawStarAt(0, 0);
        for (int i = 0; i < 6; i++) {
          final angle = i * (math.pi / 3);
          drawStarAt(math.cos(angle) * (radius * 0.40),
              math.sin(angle) * (radius * 0.40));
        }
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _DragonBallPainter oldDelegate) {
    return oldDelegate.stars != stars ||
        oldDelegate.status != status ||
        oldDelegate.isToday != isToday ||
        oldDelegate.pulse != pulse;
  }
}

// --- 6. TERMINAL CRT CLAYMÓRFICA DE PROTOCOLOS (CHECKLIST CAPSULE CORP) ---
// Construida con el lenguaje de diseño exacto de la Terminal Scouter (CrtTerminalContainer):
// - Chasis blanco claymórfico de plástico moldeado con doble sombra y bisel táctil
// - Pantalla CRT encastrada con bisel interior profundo y textura de fósforo cian
// - Barra de calibración y conmutadores táctiles cyber-clay sin textos ruidosos
// - Rejilla de ventilación y botón de encendido en el marco inferior
class CockpitMissionTerminalChecklist extends StatefulWidget {
  const CockpitMissionTerminalChecklist({super.key});

  @override
  State<CockpitMissionTerminalChecklist> createState() =>
      _CockpitMissionTerminalChecklistState();
}

class _CheckItem {
  String id;
  String label;
  bool isCompleted;

  _CheckItem({required this.id, required this.label, required this.isCompleted});
}

class _CockpitMissionTerminalChecklistState
    extends State<CockpitMissionTerminalChecklist> {
  final List<_CheckItem> _items = [
    _CheckItem(id: '1', label: 'Superávit Calórico de Alto Rendimiento', isCompleted: true),
    _CheckItem(id: '2', label: 'Ingesta de Creatina (5g) en Solución', isCompleted: true),
    _CheckItem(id: '3', label: '8h Sueño en Cápsula Regeneradora', isCompleted: false),
    _CheckItem(id: '4', label: 'Comprobación de Sincronización de Esferas', isCompleted: false),
    _CheckItem(id: '5', label: 'Calibración de Sensores de Gravedad 100G', isCompleted: true),
  ];

  void _addItem(String label) {
    if (label.trim().isEmpty) return;
    setState(() {
      _items.add(_CheckItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        label: label.trim(),
        isCompleted: false,
      ));
    });
  }

  void _showAddDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0C1924),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFF00E5FF), width: 1.5),
        ),
        title: const Row(
          children: [
            Icon(Icons.tune, color: Color(0xFF00E5FF), size: 20),
            SizedBox(width: 8),
            Text(
              "NUEVO PROTOCOLO // NÚCLEO",
              style: TextStyle(
                color: Color(0xFF00E5FF),
                fontSize: 13,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
        content: TextField(
          controller: ctrl,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            hintText: "Nombre de la directiva o protocolo...",
            hintStyle: TextStyle(color: Colors.white.withOpacity(0.4)),
            filled: true,
            fillColor: const Color(0xFF060D14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: const Color(0xFF00E5FF).withOpacity(0.4)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF00E5FF), width: 1.5),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("CANCELAR", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00E5FF),
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _addItem(ctrl.text);
            },
            child: const Text("REGISTRAR", style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final completedCount = _items.where((i) => i.isCompleted).length;
    final totalCount = _items.length;
    final progress = totalCount > 0 ? (completedCount / totalCount) : 0.0;

    final terminalConsole = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        // CHASIS CLAYMÓRFICO BLANCO MOLDEADO (IDÉNTICO A CRT SCOUTER MONITOR)
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFFFFF), // Blanco brillante superior
            Color(0xFFF6F8FA),
            Color(0xFFE9ECEF),
            Color(0xFFDDE2E6), // Sombra de curva plástica inferior
          ],
          stops: [0.0, 0.25, 0.75, 1.0],
        ),
        borderRadius: BorderRadius.circular(42),
        border: Border.all(
          color: Colors.white,
          width: 2.5,
        ),
        boxShadow: [
          // Sombra de contacto
          BoxShadow(
            color: Colors.black.withOpacity(0.18),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
          // Sombra ambiental de oclusión
          BoxShadow(
            color: const Color(0xFF64748B).withOpacity(0.15),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
          // Resplandor cian ambiental
          BoxShadow(
            color: const Color(0xFF00E5FF).withOpacity(0.08),
            blurRadius: 24,
            spreadRadius: 2,
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // PANTALLA CRT ENCASTRADA EN EL PLÁSTICO
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: const Color(0xFF102838),
                width: 2.0,
              ),
              boxShadow: [
                // Bisel interior profundo (pantalla hundida)
                BoxShadow(
                  color: Colors.black.withOpacity(0.65),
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
                      Color(0xFF0B1924),
                      Color(0xFF040A10),
                    ],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // CABECERA DE LA PANTALLA CRT
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF0F2636), Color(0xFF091724)],
                        ),
                        border: Border(
                          bottom: BorderSide(color: Color(0xFF163246), width: 1.0),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(0xFF00E5FF),
                                      boxShadow: [
                                        BoxShadow(color: Color(0xFF00E5FF), blurRadius: 6),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "CÁMARA DE GRAVEDAD // NÚCLEO",
                                        style: TextStyle(
                                          color: Color(0xFF00E5FF),
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 1.6,
                                        ),
                                      ),
                                      Text(
                                        "PROTOCOLOS DE MANTENIMIENTO",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0.8,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // BARRA DE CALIBRACIÓN DE PROTOCOLOS
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "VERIFICACIÓN: $completedCount DE $totalCount PROTOCOLOS",
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.65),
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              Text(
                                "${(progress * 100).toInt()}%",
                                style: const TextStyle(
                                  color: Color(0xFF00E5FF),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 4,
                              backgroundColor: const Color(0xFF050B10),
                              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF00E5FF)),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // LISTA DE PROTOCOLOS CON INTERRUPTORES CYBER-CLAYMÓRFICOS LIMPIOS
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      itemCount: _items.length,
                      separatorBuilder: (_, __) => Divider(
                        color: Colors.white.withOpacity(0.05),
                        height: 1,
                      ),
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        return InkWell(
                          onTap: () => setState(() => item.isCompleted = !item.isCompleted),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                            child: Row(
                              children: [
                                // Interruptor basculante táctil 3D
                                Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: item.isCompleted
                                        ? const Color(0xFF00E5FF)
                                        : const Color(0xFF112230),
                                    border: Border.all(
                                      color: item.isCompleted
                                          ? const Color(0xFF00E5FF)
                                          : const Color(0xFF334E68),
                                      width: 1.6,
                                    ),
                                    boxShadow: item.isCompleted
                                        ? [
                                            BoxShadow(
                                              color: const Color(0xFF00E5FF).withOpacity(0.65),
                                              blurRadius: 8,
                                            ),
                                          ]
                                        : [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(0.5),
                                              blurRadius: 3,
                                              offset: const Offset(0, 1),
                                            ),
                                          ],
                                  ),
                                  child: item.isCompleted
                                      ? const Center(
                                          child: Icon(Icons.check, size: 13, color: Colors.black),
                                        )
                                      : Center(
                                          child: Container(
                                            width: 5,
                                            height: 5,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Colors.white.withOpacity(0.25),
                                            ),
                                          ),
                                        ),
                                ),
                                const SizedBox(width: 12),

                                // Etiqueta limpia del protocolo
                                Expanded(
                                  child: Text(
                                    item.label,
                                    style: TextStyle(
                                      color: item.isCompleted
                                          ? const Color(0xFF7DD3FC).withOpacity(0.65)
                                          : Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.2,
                                      decoration: item.isCompleted ? TextDecoration.lineThrough : null,
                                      decorationColor: const Color(0xFF00E5FF),
                                    ),
                                  ),
                                ),

                                // Botón eliminar directiva
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, size: 16, color: Color(0xFF64748B)),
                                  hoverColor: Colors.red.withOpacity(0.2),
                                  onPressed: () => setState(() => _items.removeAt(index)),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),

                    // BOTÓN INSET PARA AÑADIR PROTOCOLO
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: InkWell(
                        onTap: _showAddDialog,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0F2838), Color(0xFF0A1B26)],
                            ),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFF00E5FF).withOpacity(0.40),
                              width: 1.2,
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_circle_outline, color: Color(0xFF00E5FF), size: 14),
                              SizedBox(width: 6),
                              Text(
                                "+ REGISTRAR NUEVO PROTOCOLO // NÚCLEO",
                                style: TextStyle(
                                  color: Color(0xFF00E5FF),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.8,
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
          ),

          const SizedBox(height: 10),

          // MARCO INFERIOR DE LA TERMINAL: 3 RANURAS DE VENTILACIÓN Y BOTÓN DE ENCENDIDO
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // 3 Ranuras de ventilación (idénticas a la terminal scouter)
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

                // Botón trapezoidal de encendido / estado
                Container(
                  width: 32,
                  height: 12,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(
                      color: const Color(0xFF94A3B8),
                      width: 1.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Container(
                      width: 8,
                      height: 3,
                      decoration: BoxDecoration(
                        color: const Color(0xFF00E5FF),
                        borderRadius: BorderRadius.circular(1),
                        boxShadow: const [
                          BoxShadow(color: Color(0xFF00E5FF), blurRadius: 4),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 1. CONSOLA PRINCIPAL CLAYMÓRFICA DE PROTOCOLOS
        terminalConsole,

        // 2. TUBO CLAYMÓRFICO 3D DE APOYO AL PISO DE LA NAVE (SIN BORDES 2D, CON ILUMINACIÓN Y SOMBRA REALISTA)
        Transform.translate(
          offset: const Offset(0, -6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Dos patas cilíndricas hidráulicas de soporte
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildHydraulicLeg(),
                  const SizedBox(width: 80),
                  _buildHydraulicLeg(),
                ],
              ),

              // Tubo horizontal cilíndrico de soporte (Puro Claymorfismo 3D sin bordes)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 24),
                height: 20,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF5A6B84), // Reflejo cenital en la cresta del cilindro
                      Color(0xFF3F4D60), // Tono medio
                      Color(0xFF242E3D), // Sombra del cuerpo cilíndrico
                      Color(0xFF101724), // Parte inferior en penumbra
                    ],
                  ),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    // Sombra de volumen y contacto físico profundo sobre la cubierta
                    BoxShadow(
                      color: Colors.black.withOpacity(0.92),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                    BoxShadow(
                      color: Colors.black.withOpacity(0.50),
                      blurRadius: 30,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildClayBolt(),
                        const SizedBox(width: 10),
                        _buildClayBolt(),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildClayBolt(),
                        const SizedBox(width: 10),
                        _buildClayBolt(),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHydraulicLeg() {
    return Container(
      width: 22,
      height: 18,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFF0F172A), // Sombra oclusión izquierda
            Color(0xFF334155),
            Color(0xFFE2E8F0), // Reflejo cilíndrico central brillante
            Color(0xFF64748B),
            Color(0xFF0F172A), // Sombra oclusión derecha
          ],
          stops: [0.0, 0.22, 0.50, 0.78, 1.0],
        ),
        borderRadius: BorderRadius.circular(3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.65),
            blurRadius: 6,
            offset: const Offset(2, 2),
          ),
        ],
      ),
    );
  }

  Widget _buildClayBolt() {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-0.35, -0.35),
          radius: 0.9,
          colors: [
            Color(0xFFE2E8F0), // Brillo cenital del remache
            Color(0xFF94A3B8),
            Color(0xFF475569),
            Color(0xFF1E293B),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.70),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
    );
  }
}

// --- 7. FLOATING BOTTOM NAVIGATION BAR ---
class FloatingCockpitNavBar extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onNavigate;

  const FloatingCockpitNavBar({
    super.key,
    required this.selectedIndex,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 20, right: 20, bottom: 24),
      height: 68,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(34),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _NavItem(
            icon: Icons.trip_origin,
            label: 'BASE',
            isActive: selectedIndex == 0,
            onTap: () => onNavigate(0),
          ),
          _NavItem(
            icon: Icons.fitness_center,
            label: 'CATÁLOGO',
            isActive: selectedIndex == 4,
            onTap: () => onNavigate(4),
          ),
          _NavItem(
            icon: Icons.bar_chart,
            label: 'STAT',
            isActive: selectedIndex == 2,
            onTap: () => onNavigate(2),
          ),
          _NavItem(
            icon: Icons.calendar_month,
            label: 'AGENDA',
            isActive: selectedIndex == 3,
            onTap: () => onNavigate(3),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const activePurple = Color(0xFF7C3AED); // Toriyama tech purple from reference
    const inactiveColor = Color(0xFF94A3B8);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? activePurple.withOpacity(0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isActive ? activePurple : inactiveColor,
              size: 24,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: isActive ? activePurple : inactiveColor,
                fontSize: 10,
                fontWeight: isActive ? FontWeight.w900 : FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
            if (isActive) ...[
              const SizedBox(height: 2),
              Container(
                width: 14,
                height: 2.5,
                decoration: BoxDecoration(
                  color: activePurple,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
