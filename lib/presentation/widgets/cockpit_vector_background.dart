import 'dart:math' as math;
import 'package:flutter/material.dart';

/// 100% Native Vector Scenic Background for Capsule Corp Spaceship.
/// Renders crisp, infinite-resolution graphics on any screen (mobile, tablet, 4K PC)
/// with ZERO raster image blur.
///
/// Features:
/// 1. Upper Cockpit: Curved white hull, oval windows looking out to Capsule Corp HQ,
///    side computer consoles with radar, and red tiled platform with the circular alcantarilla hatch.
/// 2. Lower Subterranean Deck: Industrial red girder beams, hydraulic conduit bundles,
///    glowing cyan reactor energy lines, and subterranean reactor chamber.
class CockpitVectorScenicBackground extends StatelessWidget {
  const CockpitVectorScenicBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: CustomPaint(
        painter: const _CockpitVectorPainter(),
      ),
    );
  }
}

class _CockpitVectorPainter extends CustomPainter {
  const _CockpitVectorPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Umbrales verticales calibrados para una transición suave y continua:
    // 1. Cabina de mando blanca (desciende holgadamente por debajo de los botones con margen de respiro): 0 a 650px
    // 2. Plataforma técnica con la escotilla / alcantarilla circular: 650px a 810px
    // 3. Zona subterránea del reactor: 810px en adelante (mamparos limpios de titanio y rieles)
    const double cockpitH = 650.0;
    const double floorY = cockpitH;
    const double floorH = 160.0;
    const double subDeckY = floorY + floorH; // 810.0

    // =========================================================================
    // SECCIÓN 1: CABINA SUPERIOR (Cabina de Mando)
    // =========================================================================
    _drawUpperCockpit(canvas, w, cockpitH);

    // =========================================================================
    // SECCIÓN 2: PLATAFORMA MECÁNICA Y ESCOTILLA / ALCANTARILLA CIRCULAR
    // =========================================================================
    _drawTransitionPlatformAndHatch(canvas, w, floorY, floorH);

    // =========================================================================
    // SECCIÓN 3: ZONA SUBTERRÁNEA LIMPIA (MAMPAROS DE TITANIO Y CABLES)
    // =========================================================================
    if (h > subDeckY) {
      _drawSubterraneanDeck(canvas, w, subDeckY, h - subDeckY);
    }
  }

  // --- 1. UPPER COCKPIT PAINTING ---
  void _drawUpperCockpit(Canvas canvas, double w, double h) {
    // 1.1 Base Cockpit Wall Gradient (Clean Toriyama off-white)
    final wallPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFFF1F5F9), // Crisp light tech white
          Color(0xFFE2E8F0),
          Color(0xFFD3DDE6), // Slightly deeper at lower wall
        ],
        stops: [0.0, 0.65, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), wallPaint);

    // 1.2 Structural Ceiling Arch
    final archPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, 55)
      ..cubicTo(w * 0.7, 75, w * 0.3, 75, 0, 55)
      ..close();
    final archPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFCAD5E2), Color(0xFFE2E8F0)],
      ).createShader(Rect.fromLTWH(0, 0, w, 75));
    canvas.drawPath(archPath, archPaint);

    // Ceiling vent grille
    final ventPaint = Paint()
      ..color = const Color(0xFF94A3B8).withOpacity(0.5)
      ..strokeWidth = 2.0;
    final ventRect = Rect.fromCenter(center: Offset(w / 2, 32), width: 110, height: 18);
    canvas.drawRRect(RRect.fromRectAndRadius(ventRect, const Radius.circular(6)), ventPaint);
    for (double vx = ventRect.left + 8; vx < ventRect.right - 6; vx += 7) {
      canvas.drawLine(Offset(vx, ventRect.top + 3), Offset(vx, ventRect.bottom - 3), ventPaint);
    }

    // 1.3 Wall Seams and Panel Lines
    final seamPaint = Paint()
      ..color = const Color(0xFFB0BEC5).withOpacity(0.4)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, h * 0.42), Offset(w, h * 0.42), seamPaint);
    canvas.drawLine(Offset(0, h * 0.76), Offset(w, h * 0.76), seamPaint);

    // Vertical panel seams
    canvas.drawLine(Offset(w * 0.22, 55), Offset(w * 0.22, h), seamPaint);
    canvas.drawLine(Offset(w * 0.78, 55), Offset(w * 0.78, h), seamPaint);

    // 1.4 Panoramic Oval Windows (Left & Right)
    final double winW = math.min(w * 0.20, 85.0);
    final double winH = math.min(h * 0.50, 240.0);
    final double winY = h * 0.16;

    // Left Oval Window
    _drawPanoramicWindow(canvas, Rect.fromLTWH(18, winY, winW, winH), isLeft: true);

    // Right Oval Window (With Capsule Corp headquarters outside!)
    _drawPanoramicWindow(canvas, Rect.fromLTWH(w - winW - 18, winY, winW, winH), isLeft: false);

    // 1.5 Side Console Desks (Consolas de Mando Laterales)
    _drawSideConsole(canvas, 0, h * 0.60, w * 0.25, h * 0.40, isLeft: true);
    _drawSideConsole(canvas, w * 0.75, h * 0.60, w * 0.25, h * 0.40, isLeft: false);
  }

  // --- OVAL WINDOW WITH CAPSULE CORP OUTSIDE LANDSCAPE ---
  void _drawPanoramicWindow(Canvas canvas, Rect r, {required bool isLeft}) {
    // Window Frame (Deep Purple / Metallic Trim like in reference)
    final outerRRect = RRect.fromRectAndRadius(r, Radius.circular(r.width / 2));
    final framePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF9C27B0), Color(0xFF673AB7), Color(0xFF311B92)],
      ).createShader(r);
    canvas.drawRRect(outerRRect, framePaint);

    // Inner Glass Area
    final innerRRect = RRect.fromRectAndRadius(r.deflate(6), Radius.circular((r.width - 12) / 2));
    canvas.save();
    canvas.clipRRect(innerRRect);

    // Sky gradient inside window
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF29B6F6), Color(0xFF81D4FA), Color(0xFFE1F5FE)],
      ).createShader(r);
    canvas.drawRect(r, skyPaint);

    // Clouds
    final cloudPaint = Paint()..color = Colors.white.withOpacity(0.85);
    canvas.drawCircle(Offset(r.left + r.width * 0.4, r.top + r.height * 0.35), 18, cloudPaint);
    canvas.drawCircle(Offset(r.left + r.width * 0.6, r.top + r.height * 0.38), 24, cloudPaint);

    // Distant Anime Green Mountains
    final mountainPath = Path()
      ..moveTo(r.left, r.bottom)
      ..lineTo(r.left, r.top + r.height * 0.55)
      ..quadraticBezierTo(r.left + r.width * 0.3, r.top + r.height * 0.42, r.left + r.width * 0.6, r.top + r.height * 0.52)
      ..quadraticBezierTo(r.left + r.width * 0.8, r.top + r.height * 0.46, r.right, r.top + r.height * 0.58)
      ..lineTo(r.right, r.bottom)
      ..close();
    final mountainPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF43A047), Color(0xFF2E7D32), Color(0xFF1B5E20)],
      ).createShader(r);
    canvas.drawPath(mountainPath, mountainPaint);

    // If Right Window: Draw Capsule Corp Headquarters Dome/Tower!
    if (!isLeft) {
      final towerX = r.left + r.width * 0.45;
      final towerY = r.top + r.height * 0.62;
      // Dome building
      final towerPaint = Paint()..color = Colors.white;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(towerX - 12, towerY, 24, 38), const Radius.circular(10)),
        towerPaint,
      );
      // Dome roof
      final domePaint = Paint()..color = const Color(0xFF0288D1);
      canvas.drawCircle(Offset(towerX, towerY + 4), 9, domePaint);
      // Capsule Corp 'C' logo on tower
      final cPaint = Paint()
        ..color = const Color(0xFF0288D1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(Offset(towerX, towerY + 16), 4.5, cPaint);
    }

    // Glass Specular Sheen (Curved highlight)
    final glassSheen = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withOpacity(0.45),
          Colors.white.withOpacity(0.0),
        ],
        stops: const [0.0, 0.55],
      ).createShader(r);
    canvas.drawRect(r, glassSheen);

    canvas.restore();
  }

  // --- SIDE COMPUTER CONSOLES ---
  void _drawSideConsole(Canvas canvas, double x, double y, double w, double h, {required bool isLeft}) {
    final consolePath = Path();
    if (isLeft) {
      consolePath.moveTo(x, y + 25);
      consolePath.lineTo(x + w, y);
      consolePath.lineTo(x + w, y + h);
      consolePath.lineTo(x, y + h);
    } else {
      consolePath.moveTo(x + w, y + 25);
      consolePath.lineTo(x, y);
      consolePath.lineTo(x, y + h);
      consolePath.lineTo(x + w, y + h);
    }
    consolePath.close();

    final consolePaint = Paint()
      ..shader = LinearGradient(
        begin: isLeft ? Alignment.centerLeft : Alignment.centerRight,
        end: isLeft ? Alignment.centerRight : Alignment.centerLeft,
        colors: const [Color(0xFFCAD5E2), Color(0xFFE2E8F0)],
      ).createShader(Rect.fromLTWH(x, y, w, h));
    canvas.drawPath(consolePath, consolePaint);

    // Green Radar CRT on the console
    final radarRect = isLeft
        ? Rect.fromLTWH(x + 6, y + 38, w - 16, 48)
        : Rect.fromLTWH(x + 10, y + 38, w - 16, 48);
    final radarRRect = RRect.fromRectAndRadius(radarRect, const Radius.circular(8));
    final radarPaint = Paint()..color = const Color(0xFF0A241B);
    canvas.drawRRect(radarRRect, radarPaint);

    // Radar grid lines
    final linePaint = Paint()
      ..color = const Color(0xFF10B981).withOpacity(0.6)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(radarRect.center, 12, linePaint);
    canvas.drawLine(Offset(radarRect.left, radarRect.center.dy), Offset(radarRect.right, radarRect.center.dy), linePaint);
    canvas.drawLine(Offset(radarRect.center.dx, radarRect.top), Offset(radarRect.center.dx, radarRect.bottom), linePaint);
  }

  // --- 2. PLATAFORMA MECÁNICA Y ESCOTILLA / ALCANTARILLA CON PROFUNDIDAD 3D ---
  void _drawTransitionPlatformAndHatch(Canvas canvas, double w, double y, double h) {
    final floorRect = Rect.fromLTWH(0, y, w, h);

    // 1. Suelo técnico de aleación de titanio/acero en perspectiva
    final floorPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFFD3DDE6), // Continuación suave de la cabina
          Color(0xFF94A3B8),
          Color(0xFF475569),
          Color(0xFF1E293B), // Sombra hacia la cubierta inferior
        ],
        stops: [0.0, 0.30, 0.65, 1.0],
      ).createShader(floorRect);
    canvas.drawRect(floorRect, floorPaint);

    // Línea de unión superior
    final topSeamPaint = Paint()
      ..color = const Color(0xFFB0BEC5).withOpacity(0.5)
      ..strokeWidth = 1.4;
    canvas.drawLine(Offset(0, y), Offset(w, y), topSeamPaint);

    // Líneas de paneles de suelo en perspectiva cónica
    final tilePaint = Paint()
      ..color = Colors.black.withOpacity(0.22)
      ..strokeWidth = 1.4;
    canvas.drawLine(Offset(w * 0.28, y), Offset(w * 0.18, y + h), tilePaint);
    canvas.drawLine(Offset(w * 0.72, y), Offset(w * 0.82, y + h), tilePaint);

    // Línea transversal de paneles en el piso
    final transversePaint = Paint()
      ..color = Colors.black.withOpacity(0.15)
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(0, y + h * 0.50), Offset(w, y + h * 0.50), transversePaint);

    // =========================================================================
    // ESCOTILLA / ALCANTARILLA CON PROFUNDIDAD 3D REAL (POZO EN PERSPECTIVA)
    // =========================================================================
    final hatchCenter = Offset(w / 2, y + 80.0);
    const double rx = 58.0; // Radio horizontal en perspectiva
    const double ry = 34.0; // Radio vertical en perspectiva (fuga cónica del piso)
    const double shaftDepth = 16.0; // Profundidad física del pozo hacia abajo

    // 2.1 Resplandor cian emanando desde las profundidades del reactor
    final glowRect = Rect.fromCenter(center: hatchCenter, width: rx * 2.8, height: ry * 3.0);
    final underglowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF00E5FF).withOpacity(0.35),
          const Color(0xFF00E5FF).withOpacity(0.10),
          Colors.transparent,
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(glowRect);
    canvas.drawOval(glowRect, underglowPaint);

    // 2.2 Sombra de contacto del pozo sobre las placas del suelo (Cavidad hundida)
    final floorSocketRect = Rect.fromCenter(center: hatchCenter, width: (rx + 8) * 2, height: (ry + 6) * 2);
    final floorShadowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.black.withOpacity(0.60),
          Colors.transparent,
        ],
        stops: const [0.70, 1.0],
      ).createShader(floorSocketRect);
    canvas.drawOval(floorSocketRect, floorShadowPaint);

    // 2.3 Brida exterior / Anillo de acero de montaje al nivel del suelo
    final outerRingRect = Rect.fromCenter(center: hatchCenter, width: rx * 2, height: ry * 2);
    final flangePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFFE2E8F0), // Borde superior iluminado por la luz de la cabina
          Color(0xFF94A3B8),
          Color(0xFF475569), // Borde inferior en sombra
        ],
      ).createShader(outerRingRect);
    canvas.drawOval(outerRingRect, flangePaint);

    // Bisel exterior metálico
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = Colors.white.withOpacity(0.85);
    canvas.drawOval(outerRingRect, rimPaint);

    // 8 Pernos de anclaje de alta resistencia alrededor de la brida
    final boltBase = Paint()..color = const Color(0xFF1E293B);
    final boltHead = Paint()..color = const Color(0xFFCBD5E1);
    for (int i = 0; i < 8; i++) {
      final angle = i * (math.pi / 4);
      final bx = hatchCenter.dx + math.cos(angle) * (rx - 5);
      final by = hatchCenter.dy + math.sin(angle) * (ry - 4);
      canvas.drawCircle(Offset(bx, by), 3.0, boltBase);
      canvas.drawCircle(Offset(bx, by - 0.5), 1.4, boltHead);
    }

    // 2.4 PARED CILÍNDRICA INTERIOR DEL POZO (CREA LA PROFUNDIDAD 3D HACIA EL SUBSUELO)
    // El agujero desciende verticalmente en el piso:
    final innerRx = rx * 0.78;
    final innerRy = ry * 0.78;
    final topHoleCenter = hatchCenter;
    final bottomHoleCenter = Offset(hatchCenter.dx, hatchCenter.dy + shaftDepth);

    // Cilindro del pozo (lado visible de la pared interior del tubo)
    final cylinderPath = Path()
      ..moveTo(topHoleCenter.dx - innerRx, topHoleCenter.dy)
      ..arcTo(
        Rect.fromCenter(center: topHoleCenter, width: innerRx * 2, height: innerRy * 2),
        math.pi,
        -math.pi,
        false,
      )
      ..lineTo(bottomHoleCenter.dx + innerRx, bottomHoleCenter.dy)
      ..arcTo(
        Rect.fromCenter(center: bottomHoleCenter, width: innerRx * 2, height: innerRy * 2),
        0,
        math.pi,
        false,
      )
      ..close();

    final wallPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [
          Color(0xFF070E14), // Sombra oscura profunda en la parte superior del pozo
          Color(0xFF162534), // Pared de acero iluminada hacia abajo
          Color(0xFF243B50),
        ],
        stops: const [0.0, 0.50, 1.0],
      ).createShader(Rect.fromLTWH(hatchCenter.dx - innerRx, hatchCenter.dy, innerRx * 2, shaftDepth + innerRy * 2));
    canvas.drawPath(cylinderPath, wallPaint);

    // 2.5 FONDO OSCURO DEL POZO Y REJILLA HUNDIDA (SUBTERRÁNEA)
    final bottomHoleRect = Rect.fromCenter(center: bottomHoleCenter, width: innerRx * 2, height: innerRy * 2);

    // Abismo negro del fondo
    final deepShaftPaint = Paint()..color = const Color(0xFF03070A);
    canvas.drawOval(bottomHoleRect, deepShaftPaint);

    // Luz del núcleo subterráneo y conducto de energía visible al fondo
    final coreBeamPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF00E5FF).withOpacity(0.70),
          const Color(0xFF00E5FF).withOpacity(0.20),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(bottomHoleRect);
    canvas.drawOval(bottomHoleRect, coreBeamPaint);

    // 2.6 REJILLA DE ACERO HUNDIDA DENTRO DEL POZO
    final gridPaint = Paint()
      ..color = const Color(0xFF64748B).withOpacity(0.85)
      ..strokeWidth = 1.6;
    final gridHighlight = Paint()
      ..color = const Color(0xFFCBD5E1).withOpacity(0.50)
      ..strokeWidth = 0.8;

    canvas.save();
    canvas.clipPath(Path()..addOval(bottomHoleRect));

    // Barras verticales de la rejilla
    for (double gx = -innerRx; gx <= innerRx; gx += 8) {
      final p1 = Offset(bottomHoleCenter.dx + gx, bottomHoleCenter.dy - innerRy);
      final p2 = Offset(bottomHoleCenter.dx + gx, bottomHoleCenter.dy + innerRy);
      canvas.drawLine(p1, p2, gridPaint);
      canvas.drawLine(Offset(p1.dx + 0.8, p1.dy), Offset(p2.dx + 0.8, p2.dy), gridHighlight);
    }

    // Barras horizontales en perspectiva
    for (double gy = -innerRy; gy <= innerRy; gy += 6) {
      final p1 = Offset(bottomHoleCenter.dx - innerRx, bottomHoleCenter.dy + gy);
      final p2 = Offset(bottomHoleCenter.dx + innerRx, bottomHoleCenter.dy + gy);
      canvas.drawLine(p1, p2, gridPaint);
    }
    canvas.restore();

    // Sombra de oclusión proyectada por el borde del piso sobre la rejilla
    final dropShadowPath = Path()
      ..addOval(bottomHoleRect);
    final shaftShadow = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.black.withOpacity(0.85),
          Colors.transparent,
        ],
        stops: const [0.0, 0.65],
      ).createShader(bottomHoleRect);
    canvas.drawPath(dropShadowPath, shaftShadow);

    // Borde biselado inferior del orificio que refleja la luz
    final bottomLipPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0xFF00E5FF).withOpacity(0.60);
    canvas.drawOval(bottomHoleRect, bottomLipPaint);

    // VIGA DE MAMPARO DIVISORIA (Titanio biselado sin cortes bruscos)
    final double beamY = y + h - 14;
    final beamRect = Rect.fromLTWH(0, beamY, w, 20);
    final beamPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF64748B),
          Color(0xFF334155),
          Color(0xFF0F172A),
        ],
      ).createShader(beamRect);
    canvas.drawRect(beamRect, beamPaint);

    // Remaches de acero en la viga
    final rivetPaint = Paint()..color = const Color(0xFF94A3B8);
    for (double rx = 24; rx < w - 10; rx += 40) {
      canvas.drawCircle(Offset(rx, beamY + 7), 2.0, rivetPaint);
    }
  }

  // --- 3. ZONA SUBTERRÁNEA LIMPIA (MAMPAROS DE TITANIO, RIELES Y LUZ CIAN) ---
  void _drawSubterraneanDeck(Canvas canvas, double w, double y, double h) {
    final subRect = Rect.fromLTWH(0, y, w, h);

    // 3.1 Fondo de mamparo de titanio oscuro Capsule Corp
    final subPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF0F1923), // Penumbra inicial continua
          Color(0xFF0A1118),
          Color(0xFF060B10),
          Color(0xFF04070B),
        ],
        stops: [0.0, 0.20, 0.65, 1.0],
      ).createShader(subRect);
    canvas.drawRect(subRect, subPaint);

    // 3.2 Placas de blindaje con líneas de unión y remaches discretos
    final seamPaint = Paint()
      ..color = const Color(0xFF1E293B).withOpacity(0.40)
      ..strokeWidth = 1.0;
    final seamRivet = Paint()..color = const Color(0xFF334155).withOpacity(0.5);
    for (double sy = y + 80; sy < y + h; sy += 150) {
      canvas.drawLine(Offset(0, sy), Offset(w, sy), seamPaint);
      for (double rx = 40; rx < w - 20; rx += 60) {
        canvas.drawCircle(Offset(rx, sy), 1.5, seamRivet);
      }
    }

    // 3.3 RIELES VERTICALES DE MONTAJE ESTRUCTURAL
    final railPaint = Paint()
      ..shader = LinearGradient(
        colors: const [Color(0xFF334155), Color(0xFF1E293B), Color(0xFF0F172A)],
      ).createShader(subRect);
    final railHighlight = Paint()
      ..color = const Color(0xFF64748B).withOpacity(0.45)
      ..strokeWidth = 1.2;
    final boltHole = Paint()..color = const Color(0xFF070D14);

    final leftRailX = w * 0.20;
    final rightRailX = w * 0.80 - 14;
    canvas.drawRect(Rect.fromLTWH(leftRailX, y, 14, h), railPaint);
    canvas.drawLine(Offset(leftRailX, y), Offset(leftRailX, y + h), railHighlight);

    canvas.drawRect(Rect.fromLTWH(rightRailX, y, 14, h), railPaint);
    canvas.drawLine(Offset(rightRailX, y), Offset(rightRailX, y + h), railHighlight);

    for (double by = y + 24; by < y + h; by += 48) {
      canvas.drawCircle(Offset(leftRailX + 7, by), 2.2, boltHole);
      canvas.drawCircle(Offset(rightRailX + 7, by), 2.2, boltHole);
    }

    // 3.4 CONDUCTOS VERTICALES DE ENERGÍA CIAN CONTINUA
    final cyanGlowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = const Color(0xFF00E5FF).withOpacity(0.75);
    final cyanSoftGlow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.0
      ..color = const Color(0xFF00E5FF).withOpacity(0.14);

    canvas.drawLine(Offset(w * 0.12, y), Offset(w * 0.12, y + h), cyanSoftGlow);
    canvas.drawLine(Offset(w * 0.12, y), Offset(w * 0.12, y + h), cyanGlowPaint);

    canvas.drawLine(Offset(w * 0.88, y), Offset(w * 0.88, y + h), cyanSoftGlow);
    canvas.drawLine(Offset(w * 0.88, y), Offset(w * 0.88, y + h), cyanGlowPaint);

    // 3.5 AURAS AMBIENTALES DE LUZ SUAVE EN EL NÚCLEO
    final auraPedestal = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF00E5FF).withOpacity(0.10),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: Offset(w / 2, y + 200), radius: 200));
    canvas.drawCircle(Offset(w / 2, y + 200), 200, auraPedestal);

    final auraChecklist = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF00E5FF).withOpacity(0.08),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: Offset(w / 2, y + 600), radius: 220));
    canvas.drawCircle(Offset(w / 2, y + 600), 220, auraChecklist);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
