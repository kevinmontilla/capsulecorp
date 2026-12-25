import 'package:flutter/material.dart';

/// Colores de la nave. Un solo material por superficie, sin degradados ni
/// desenfoques: el relieve sale de una junta oscura y un filo de luz.
class ShipPalette {
  final bool night;

  /// Paneles del casco y teclas que sobresalen de ellos.
  final Color hull;
  final Color key;

  /// Canto inferior de lo que sobresale, juntas y huecos.
  final Color line;
  final Color light;
  final Color inset;

  final Color ink;
  final Color inkSoft;

  /// Mamparo del fondo y sus juntas.
  final Color wall;
  final Color wallSeam;

  /// Bodega: siempre oscura.
  final Color deck;
  final Color deckLow;
  final Color deckEdge;

  const ShipPalette._({
    required this.night,
    required this.hull,
    required this.key,
    required this.line,
    required this.light,
    required this.inset,
    required this.ink,
    required this.inkSoft,
    required this.wall,
    required this.wallSeam,
    required this.deck,
    required this.deckLow,
    required this.deckEdge,
  });

  static const day = ShipPalette._(
    night: false,
    hull: Color(0xFFF3F4F2),
    key: Color(0xFFFFFFFF),
    line: Color(0xFFB9C1C8),
    light: Color(0xFFFFFFFF),
    inset: Color(0xFFE0E4E6),
    ink: Color(0xFF18233C),
    inkSoft: Color(0xFF515C72),
    wall: Color(0xFFD5DBDF),
    wallSeam: Color(0xFFC4CCD2),
    deck: Color(0xFF1B2434),
    deckLow: Color(0xFF141B28),
    deckEdge: Color(0xFF3A465A),
  );

  static const night_ = ShipPalette._(
    night: true,
    hull: Color(0xFF26314A),
    key: Color(0xFF33405F),
    line: Color(0xFF0E1420),
    light: Color(0xFF3A4865),
    inset: Color(0xFF182032),
    ink: Color(0xFFEEF2F8),
    inkSoft: Color(0xFFA7B3C7),
    wall: Color(0xFF131A27),
    wallSeam: Color(0xFF0D131D),
    deck: Color(0xFF0F1520),
    deckLow: Color(0xFF0B1019),
    deckEdge: Color(0xFF2B364A),
  );

  static ShipPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? night_ : day;

  /// Texto sobre la bodega y las pantallas.
  static const deckInk = Color(0xFFEEF2F6);
  static const deckSoft = Color(0xFFA3B0C3);

  /// Tinta sobre naranja y sobre la cápsula, de día y de noche.
  static const plateInk = Color(0xFF18233C);

  /// Canto de una pieza que sobresale.
  static Color edgeOf(Color face) => shadeOf(face, 0.8);

  /// El mismo color en sombra: más oscuro y algo más cálido, sin ensuciarse.
  static Color shadeOf(Color face, double k) {
    final c = HSLColor.fromColor(face);
    // Los blancos y grises se enfrían; si no, tiran a verde.
    if (c.saturation < 0.25) return Color.lerp(face, const Color(0xFF26324A), 1 - k)!;
    final warm = c.hue > 25 && c.hue < 65 ? c.hue - 5 : c.hue;
    return c.withHue(warm).withLightness(c.lightness * k).toColor();
  }

  /// Aclara los acentos de noche y oscurece los claros (el naranja) de día.
  Color readable(Color accent) {
    if (night) return Color.lerp(accent, Colors.white, 0.45)!;
    final l = accent.computeLuminance();
    return Color.lerp(accent, Colors.black, l > 0.35 ? 0.45 : l > 0.18 ? 0.3 : 0)!;
  }

  /// Pieza que sobresale: cara lisa y canto. [face] cambia su color.
  BoxDecoration plate({Color? face, double radius = 16, bool border = false}) => BoxDecoration(
        color: face ?? key,
        borderRadius: BorderRadius.circular(radius),
        border: border ? Border.all(color: line) : null,
        boxShadow: [
          BoxShadow(color: face == null ? line : edgeOf(face), offset: const Offset(0, 2)),
        ],
      );
}

/// Un color por grupo muscular, el mismo en cápsulas, filtros y agenda.
Color muscleColor(String? group) {
  final g = (group ?? '').toLowerCase();
  bool has(List<String> words) => words.any(g.contains);
  if (has(['pecho', 'pector', 'chest'])) return const Color(0xFF3F7CC9);
  if (has(['espalda', 'dorsal', 'back'])) return const Color(0xFFF39A2B);
  if (has(['pierna', 'cuád', 'glút', 'leg'])) return const Color(0xFF7D69C4);
  if (has(['hombro', 'delt', 'shoulder'])) return const Color(0xFFD8535A);
  if (has(['brazo', 'bíceps', 'tríceps', 'bicep', 'tricep', 'arm'])) return const Color(0xFF3FA46A);
  if (has(['abdom', 'abs', 'core'])) return const Color(0xFFE8BC3F);
  if (has(['cardio'])) return const Color(0xFF35A9BC);
  return const Color(0xFF71819A);
}

/// Canto de un hueco: junta oscura arriba y filo de luz debajo.
void paintInsetEdge(Canvas canvas, RRect shape, ShipPalette ship) {
  canvas.save();
  canvas.clipRRect(shape);
  canvas.drawDRRect(shape.inflate(4), shape.shift(const Offset(0, 1.5)), Paint()..color = ship.line);
  canvas.restore();
  canvas.save();
  canvas.clipRRect(shape.shift(const Offset(0, 1.2)));
  canvas.drawDRRect(
      shape.inflate(4).shift(const Offset(0, 2)), shape, Paint()..color = ship.light);
  canvas.restore();
}

/// Borde de los campos de texto: el campo queda hundido en el casco.
class InsetInputBorder extends OutlineInputBorder {
  final ShipPalette ship;
  const InsetInputBorder(this.ship, {super.borderSide = BorderSide.none})
      : super(borderRadius: const BorderRadius.all(Radius.circular(14)));

  @override
  InsetInputBorder copyWith({BorderSide? borderSide, BorderRadius? borderRadius, double? gapPadding}) =>
      InsetInputBorder(ship, borderSide: borderSide ?? this.borderSide);

  @override
  InsetInputBorder scale(double t) => InsetInputBorder(ship, borderSide: borderSide.scale(t));

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => a is InsetInputBorder
      ? InsetInputBorder(ship, borderSide: BorderSide.lerp(a.borderSide, borderSide, t))
      : super.lerpFrom(a, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => b is InsetInputBorder
      ? InsetInputBorder(b.ship, borderSide: BorderSide.lerp(borderSide, b.borderSide, t))
      : super.lerpTo(b, t);

  @override
  void paint(Canvas canvas, Rect rect,
      {double? gapStart, double gapExtent = 0, double gapPercentage = 0, TextDirection? textDirection}) {
    final shape = borderRadius.toRRect(rect);
    paintInsetEdge(canvas, shape, ship);
    if (borderSide.style != BorderStyle.none) {
      canvas.drawRRect(shape.deflate(borderSide.width / 2), borderSide.toPaint());
    }
  }

  @override
  bool operator ==(Object other) =>
      other is InsetInputBorder && other.ship == ship && other.borderSide == borderSide;

  @override
  int get hashCode => Object.hash(ship, borderSide);
}
