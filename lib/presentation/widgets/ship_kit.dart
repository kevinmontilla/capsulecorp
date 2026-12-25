import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/config/theme/app_colors.dart';
import '../../core/config/theme/ship_palette.dart';

/// Mamparo interior de la nave: fondo común de las pantallas.
class ShipBackdrop extends StatelessWidget {
  final Widget child;
  const ShipBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _BulkheadPainter(ShipPalette.of(context)),
        child: child,
      );
}

class _BulkheadPainter extends CustomPainter {
  final ShipPalette ship;
  const _BulkheadPainter(this.ship);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = ship.wall);
    final seam = Paint()..color = ship.wallSeam;
    for (final x in [size.width * 0.13, size.width * 0.87]) {
      canvas.drawRect(Rect.fromLTWH(x - 1, 0, 2, size.height), seam);
    }
  }

  @override
  bool shouldRepaint(_BulkheadPainter old) => old.ship != ship;
}

/// Panel del casco.
class HullPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  const HullPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 24,
  });

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    return DecoratedBox(
      decoration: ship.plate(face: ship.hull, radius: radius).copyWith(
          boxShadow: [BoxShadow(color: ship.line, offset: const Offset(0, 2))]),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Material(
          type: MaterialType.transparency,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Varias secciones en una sola pieza, separadas por juntas del casco.
class ShipConsole extends StatelessWidget {
  final List<Widget> children;
  final double radius;
  const ShipConsole({super.key, required this.children, this.radius = 26});

  @override
  Widget build(BuildContext context) => HullPanel(
        radius: radius,
        padding: EdgeInsets.zero,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, c) in children.indexed) ...[if (i > 0) const ShipSeam(), c],
          ],
        ),
      );
}

/// Junta entre dos piezas: surco oscuro y filo de luz.
class ShipSeam extends StatelessWidget {
  final Axis axis;
  const ShipSeam({super.key, this.axis = Axis.horizontal});

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    final flat = axis == Axis.horizontal;
    Widget bar(Color c) => ColoredBox(
        color: c, child: SizedBox(width: flat ? double.infinity : 1, height: flat ? 1 : double.infinity));
    return Flex(
      direction: flat ? Axis.vertical : Axis.horizontal,
      mainAxisSize: MainAxisSize.min,
      children: [bar(ship.line), bar(ship.light)],
    );
  }
}

/// Pantalla encastrada: datos vivos, siempre oscura.
class ShipScreen extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  const ShipScreen({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _ScreenPainter(ShipPalette.of(context), radius),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Material(
            type: MaterialType.transparency,
            child: Padding(padding: padding, child: child),
          ),
        ),
      );
}

class _ScreenPainter extends CustomPainter {
  final ShipPalette ship;
  final double radius;
  const _ScreenPainter(this.ship, this.radius);

  @override
  void paint(Canvas canvas, Size size) {
    final shape = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    canvas.drawRRect(shape.shift(const Offset(0, 1.5)), Paint()..color = ship.light);
    canvas.drawRRect(shape, Paint()..color = const Color(0xFF050D0A));
    canvas.save();
    canvas.clipRRect(shape);
    canvas.drawRRect(shape.shift(const Offset(0, 2)), Paint()..color = AppColors.crtBgDark);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ScreenPainter old) => old.ship != ship || old.radius != radius;
}

/// Emblema de Capsule Corp.
class ShipEmblem extends StatelessWidget {
  final double size;
  const ShipEmblem({super.key, this.size = 42});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _EmblemPainter());
}

class _EmblemPainter extends CustomPainter {
  const _EmblemPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 40);
    const c = Offset(20, 20);
    canvas.drawCircle(c, 20, Paint()..color = AppColors.capsuleCorpBlue);
    canvas.drawCircle(c, 16.4, Paint()..color = Colors.white);
    canvas.drawArc(
        Rect.fromCircle(center: c, radius: 8.2),
        0.75,
        4.78,
        false,
        Paint()
          ..color = AppColors.capsuleCorpBlue
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.2);
  }

  @override
  bool shouldRepaint(_EmblemPainter old) => false;
}

/// Tecla física: tiene canto y se hunde al pulsarla.
class ShipButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final ShipActionKind kind;

  /// Solo para teclas con color propio (el ritual); lo normal es [kind].
  final Color? color;
  final double height;
  const ShipButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.kind = ShipActionKind.primary,
    this.color,
    this.height = 50,
  });

  @override
  State<ShipButton> createState() => _ShipButtonState();
}

class _ShipButtonState extends State<ShipButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    final enabled = widget.onTap != null;
    final plain = widget.color == null && widget.kind == ShipActionKind.plain;
    final face = widget.color ??
        switch (widget.kind) {
          ShipActionKind.primary => AppColors.actionOrange,
          ShipActionKind.plain => ship.key,
          ShipActionKind.danger => AppColors.danger,
        };
    final ink = plain
        ? ship.ink
        : widget.kind == ShipActionKind.danger
            ? Colors.white
            : ShipPalette.plateInk;
    const depth = 3.0;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => setState(() => _down = true) : null,
          onTapCancel: () => setState(() => _down = false),
          onTapUp: enabled
              ? (_) {
                  setState(() => _down = false);
                  HapticFeedback.lightImpact();
                  widget.onTap!();
                }
              : null,
          child: SizedBox(
            height: widget.height + depth,
            child: Stack(
              children: [
                Positioned.fill(
                  top: depth,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                        color: plain ? ship.line : ShipPalette.edgeOf(face),
                        borderRadius: BorderRadius.circular(16)),
                  ),
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 70),
                  left: 0,
                  right: 0,
                  top: _down ? depth : 0,
                  height: widget.height,
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration:
                        BoxDecoration(color: face, borderRadius: BorderRadius.circular(16)),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (widget.icon != null) ...[
                            Icon(widget.icon, color: ink, size: 20),
                            const SizedBox(width: 8),
                          ],
                          Text(widget.label,
                              style: TextStyle(
                                  color: ink, fontSize: 16, fontWeight: FontWeight.w700)),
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
    );
  }
}

/// Selector de una opción: carril hundido con la elegida sobresaliendo.
class ShipTabs extends StatelessWidget {
  final List<(IconData?, String)> items;
  final int index;
  final ValueChanged<int> onChanged;

  /// Sin texto: solo el icono, con el nombre como ayuda.
  final bool iconsOnly;
  const ShipTabs({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.iconsOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    Widget tab(int i) {
      final (icon, label) = items[i];
      final on = i == index;
      final ink = on ? ShipPalette.plateInk : ship.inkSoft;
      return Semantics(
        button: true,
        selected: on,
        label: label,
        excludeSemantics: true,
        onTap: () => onChanged(i),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            height: 40,
            constraints: const BoxConstraints(minWidth: 46),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: on
                ? ship.plate(face: AppColors.actionOrange, radius: 12)
                : BoxDecoration(borderRadius: BorderRadius.circular(12)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) Icon(icon, size: 20, color: ink),
                if (icon != null && !iconsOnly) const SizedBox(width: 6),
                if (!iconsOnly)
                  Flexible(
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: ink,
                            fontSize: 14.5,
                            fontWeight: on ? FontWeight.w700 : FontWeight.w500)),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return InsetWell(
      radius: 16,
      padding: const EdgeInsets.fromLTRB(4, 5, 4, 5),
      child: Row(
        mainAxisSize: iconsOnly ? MainAxisSize.min : MainAxisSize.max,
        children: [
          for (int i = 0; i < items.length; i++) iconsOnly ? tab(i) : Expanded(child: tab(i)),
        ],
      ),
    );
  }
}

/// Título de pantalla con sus mandos a la derecha.
class ShipHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onBack;
  final List<Widget> actions;
  const ShipHeader({super.key, required this.title, this.onBack, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(onBack == null ? 16 : 6, 8, 10, 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            if (onBack != null)
              IconButton(
                tooltip: 'Volver',
                icon: Icon(Icons.arrow_back, color: ship.ink),
                onPressed: onBack,
              ),
            Expanded(
              child: Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: ship.ink, fontSize: 21, fontWeight: FontWeight.w900)),
            ),
            ...actions,
          ],
        ),
      ),
    );
  }
}

/// Interruptor de la consola.
class ShipLever extends StatelessWidget {
  final bool on;
  final Color color;
  const ShipLever({super.key, required this.on, this.color = AppColors.crtTextGreen});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 48,
        height: 44,
        child: Center(
          child: Container(
            width: 48,
            height: 28,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
                color: const Color(0xFF070C14), borderRadius: BorderRadius.circular(14)),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              alignment: on ? Alignment.centerRight : Alignment.centerLeft,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                    shape: BoxShape.circle, color: on ? color : const Color(0xFF8A98AB)),
              ),
            ),
          ),
        ),
      );
}

/// Hueco moldeado en el casco: lo contrario de [HullPanel]. Todo lo que guarda
/// información o se rellena va hundido; todo lo que se pulsa, sobresale.
class InsetWell extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  const InsetWell({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = 14,
  });

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    return CustomPaint(
      painter: _WellPainter(ship, radius),
      child: Padding(
        padding: padding,
        child: Material(type: MaterialType.transparency, child: child),
      ),
    );
  }
}

class _WellPainter extends CustomPainter {
  final ShipPalette ship;
  final double radius;
  const _WellPainter(this.ship, this.radius);

  @override
  void paint(Canvas canvas, Size size) {
    final shape = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    canvas.drawRRect(shape, Paint()..color = ship.inset);
    paintInsetEdge(canvas, shape, ship);
  }

  @override
  bool shouldRepaint(_WellPainter old) => old.ship != ship || old.radius != radius;
}

enum ShipActionKind { primary, plain, danger }

class ShipAction {
  final String label;
  final VoidCallback? onTap;
  final ShipActionKind kind;
  const ShipAction(this.label, this.onTap, {this.kind = ShipActionKind.primary});
}

/// Ventana de la nave: placa del casco con pantalla hundida y teclas físicas.
class ShipDialog extends StatelessWidget {
  final String title;
  final String? message;
  final Widget? child;
  final List<ShipAction> actions;
  const ShipDialog({
    super.key,
    required this.title,
    this.message,
    this.child,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    Widget button(ShipAction a) => ShipButton(
          label: a.label,
          onTap: a.onTap,
          height: 46,
          kind: a.kind,
        );
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(),
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: HullPanel(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                child: Text(title,
                    style: TextStyle(
                        color: ship.ink, fontSize: 19, fontWeight: FontWeight.w900)),
              ),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (message != null)
                          Text(message!,
                              style: TextStyle(color: ship.inkSoft, fontSize: 15.5, height: 1.4)),
                        if (message != null && child != null) const SizedBox(height: 12),
                        if (child != null) child!,
                      ],
                    ),
                  ),
                ),
              ),
              if (actions.isNotEmpty) const SizedBox(height: 16),
              if (actions.length == 2)
                Row(children: [
                  Expanded(child: button(actions[0])),
                  const SizedBox(width: 12),
                  Expanded(child: button(actions[1])),
                ])
              else
                for (final (i, a) in actions.indexed) ...[
                  if (i > 0) const SizedBox(height: 9),
                  button(a),
                ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Pregunta con dos salidas. Devuelve verdadero solo si se confirma.
Future<bool> askShip(
  BuildContext context, {
  required String title,
  required String message,
  required String yes,
  String no = 'Cancelar',
  bool danger = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => ShipDialog(
        title: title,
        message: message,
        actions: [
          ShipAction(no, () => Navigator.pop(c), kind: ShipActionKind.plain),
          ShipAction(yes, () => Navigator.pop(c, true),
              kind: danger ? ShipActionKind.danger : ShipActionKind.primary),
        ],
      ),
    ) ??
    false;

/// Bandeja que sale de la parte baja de la consola.
Future<T?> showShipSheet<T>(BuildContext context,
        {required String title, required WidgetBuilder builder}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 500),
      builder: (c) {
        final ship = ShipPalette.of(c);
        return Container(
          decoration: BoxDecoration(
            color: ship.hull,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          ),
          padding: EdgeInsets.fromLTRB(18, 10, 18, 18 + MediaQuery.viewInsetsOf(c).bottom),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: CustomPaint(
                    size: const Size(54, 8),
                    painter: _WellPainter(ship, 4),
                  ),
                ),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(
                    child: Text(title,
                        style: TextStyle(
                            color: ship.ink, fontSize: 20, fontWeight: FontWeight.w900)),
                  ),
                ]),
                const SizedBox(height: 14),
                Flexible(child: SingleChildScrollView(child: builder(c))),
              ],
            ),
          ),
        );
      },
    );

/// Testigo de estado.
class ShipLed extends StatelessWidget {
  final Color color;
  final double size;
  const ShipLed({super.key, this.color = AppColors.crtTextGreen, this.size = 9});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      );
}

/// Tecla de la nave: sobresale en reposo y se pone naranja al elegirla.
BoxDecoration shipKey(ShipPalette ship, {bool active = false, double radius = 14, Color? color}) =>
    ship.plate(face: active ? AppColors.actionOrange : color, radius: radius);
