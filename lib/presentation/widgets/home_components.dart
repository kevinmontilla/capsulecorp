import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/config/theme/app_colors.dart';
import '../../core/config/theme/ship_palette.dart';
import '../../core/logic/checklist.dart';
import '../../core/logic/power_engine.dart';
import '../../core/services/gamification_service.dart';
import '../../core/services/reward_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/sync_service.dart';
import 'crt_terminal_container.dart';
import 'ship_kit.dart';

/// Cabecera de la consola: emblema, piloto, conexión y perfil.
class FloatingCockpitHeader extends StatelessWidget {
  final VoidCallback onProfileTap;
  const FloatingCockpitHeader({super.key, required this.onProfileTap});

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    final user = SyncService().currentUser;
    final name = user?.displayName?.isNotEmpty == true ? user!.displayName! : 'Guerrero Z';
    final initial = ColoredBox(
      color: AppColors.capsuleCorpBlue,
      child: Center(
        child: Text(name[0].toUpperCase(),
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18)),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(
        children: [
          const ShipEmblem(size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Capsule Corp',
                    style: TextStyle(color: ship.ink, fontSize: 19, fontWeight: FontWeight.w900)),
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: ship.inkSoft, fontSize: 14)),
              ],
            ),
          ),
          ValueListenableBuilder<bool>(
            valueListenable: SyncService().isOnline,
            builder: (_, online, __) => online
                ? const SizedBox.shrink()
                : Tooltip(
                    message: 'Sin conexión. Todo se guarda en el dispositivo.',
                    triggerMode: TooltipTriggerMode.tap,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Icon(Icons.cloud_off, color: ship.inkSoft, size: 22),
                    ),
                  ),
          ),
          Semantics(
            button: true,
            label: 'Perfil',
            excludeSemantics: true,
            onTap: onProfileTap,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onProfileTap,
              child: SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: ClipOval(
                    child: SizedBox(
                      width: 42,
                      height: 42,
                      child: user?.photoURL == null
                          ? initial
                          : Image.network(user!.photoURL!,
                              fit: BoxFit.cover, errorBuilder: (_, __, ___) => initial),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pantalla principal: poder, peso y racha.
class CockpitScouterMonitor extends StatelessWidget {
  final Function(int) onNavigate;
  const CockpitScouterMonitor({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final game = GamificationService();
    final weight = game.getLatestWeight();
    final streak = game.getCurrentStreak();

    Widget stat(String label, String value, String unit) => Padding(
          padding: const EdgeInsets.fromLTRB(18, 11, 12, 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: AppColors.crtSubtext, fontSize: 14)),
              Text.rich(TextSpan(
                text: value,
                style: const TextStyle(
                    color: AppColors.crtTextGreen, fontSize: 23, fontWeight: FontWeight.w700),
                children: [
                  TextSpan(
                      text: ' $unit',
                      style: const TextStyle(
                          color: AppColors.crtSubtext, fontSize: 14, fontWeight: FontWeight.w500)),
                ],
              )),
            ],
          ),
        );

    return Padding(
      padding: const EdgeInsets.all(12),
      child: ShipScreen(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Nivel de poder',
                      style: TextStyle(color: AppColors.crtSubtext, fontSize: 14)),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('${game.getPowerLevel().round()}',
                        style: const TextStyle(
                            color: AppColors.crtTextGreen,
                            fontSize: 60,
                            height: 1.1,
                            fontWeight: FontWeight.w900)),
                  ),
                  const SizedBox(height: 6),
                  const EkgWaveLine(height: 30),
                ],
              ),
            ),
            const ColoredBox(color: AppColors.crtGrid, child: SizedBox(height: 1)),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => onNavigate(1),
                      child: stat('Peso', weight > 0 ? weight.toStringAsFixed(1) : '--', 'kg'),
                    ),
                  ),
                  const ColoredBox(color: AppColors.crtGrid, child: SizedBox(width: 1)),
                  Expanded(child: stat('Racha', '$streak', streak == 1 ? 'día' : 'días')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mando secundario empotrado en la consola.
class ConsoleKey extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;
  const ConsoleKey({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: ship.readable(accent), size: 26),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style:
                          TextStyle(color: ship.ink, fontSize: 16, fontWeight: FontWeight.w700)),
                  Text(subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: ship.inkSoft, fontSize: 13.5)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bodega de la nave: cubierta oscura con su borde remachado.
class ShipDeck extends StatelessWidget {
  final Widget child;
  const ShipDeck({super.key, required this.child});

  @override
  Widget build(BuildContext context) => CustomPaint(
      painter: _DeckPainter(ShipPalette.of(context)),
      child: Material(type: MaterialType.transparency, child: child));
}

class _DeckPainter extends CustomPainter {
  final ShipPalette ship;
  const _DeckPainter(this.ship);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = ship.deck);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, 14), Paint()..color = ship.deckEdge);
    canvas.drawRect(Rect.fromLTWH(0, 14, size.width, 2), Paint()..color = ship.deckLow);
    final rivet = Paint()..color = const Color(0xFF8D9AB0);
    for (double x = 20; x < size.width; x += 40) {
      canvas.drawCircle(Offset(x, 7), 2.2, rivet);
    }
  }

  @override
  bool shouldRepaint(_DeckPainter old) => old.ship != ship;
}

/// Altar de la semana: una esfera por día en su bandeja.
class CockpitDragonBallPedestal extends StatelessWidget {
  /// Siete días: 0 pendiente, 1 entrenado, 2 descanso.
  final List<int> statuses;

  /// De 1 (lunes) a 7.
  final int todayWeekday;
  const CockpitDragonBallPedestal(
      {super.key, required this.statuses, required this.todayWeekday});

  static const _days = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
  static const _names = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];

  Widget _slot(int i) {
    final today = i == todayWeekday - 1;
    return Semantics(
      label: '${_names[i]}, ${const ['pendiente', 'entrenado', 'descanso'][statuses[i]]}',
      excludeSemantics: true,
      child: SizedBox(
        width: 72,
        child: Column(
          children: [
            CustomPaint(
              size: const Size.square(64),
              painter: DragonBallPainter(stars: i + 1, status: statuses[i], today: today),
            ),
            const SizedBox(height: 4),
            Text(today ? 'Hoy' : _days[i],
                style: TextStyle(
                    color: today ? const Color(0xFFFFD9A3) : const Color(0xFFF1C9CC),
                    fontSize: 14,
                    fontWeight: today ? FontWeight.w700 : FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final done = statuses.where((s) => s > 0).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DeckTitle('Altar de las 7 esferas', '$done de 7'),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.fromLTRB(6, 16, 6, 12),
          decoration: BoxDecoration(
            color: const Color(0xFF8F1F2C),
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [BoxShadow(color: Color(0xFF5C101B), offset: Offset(0, 4))],
          ),
          child: Column(
            children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                for (int i = 0; i < 4; i++) _slot(i),
              ]),
              const SizedBox(height: 10),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                for (int i = 4; i < 7; i++) _slot(i),
              ]),
            ],
          ),
        ),
      ],
    );
  }
}

class _DeckTitle extends StatelessWidget {
  final String title;
  final String count;
  const _DeckTitle(this.title, this.count);

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(title,
                style: const TextStyle(
                    color: ShipPalette.deckInk, fontSize: 18, fontWeight: FontWeight.w900)),
          ),
          Text(count, style: const TextStyle(color: ShipPalette.deckSoft, fontSize: 15)),
        ],
      );
}

/// Esfera en su hueco: ámbar si se entrenó, de piedra si se descansó.
class DragonBallPainter extends CustomPainter {
  final int stars;
  final int status;
  final bool today;
  const DragonBallPainter({required this.stars, required this.status, this.today = false});

  /// Centros de las estrellas, en radios de la esfera.
  static const _layouts = <List<Offset>>[
    [Offset(0, 0)],
    [Offset(-.25, -.16), Offset(.25, .18)],
    [Offset(0, -.28), Offset(-.29, .2), Offset(.29, .2)],
    [Offset(-.26, -.24), Offset(.26, -.24), Offset(-.26, .26), Offset(.26, .26)],
    [Offset(0, -.4), Offset(-.4, -.08), Offset(.4, -.08), Offset(-.25, .36), Offset(.25, .36)],
    [Offset(0, -.42), Offset(-.38, -.18), Offset(.38, -.18), Offset(-.38, .24), Offset(.38, .24), Offset(0, .44)],
    [Offset(0, 0), Offset(0, -.46), Offset(-.41, -.22), Offset(.41, -.22), Offset(-.41, .24), Offset(.41, .24), Offset(0, .47)],
  ];

  static Path _star(Offset c, double r) {
    final path = Path();
    for (int i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final p = c + Offset(math.cos(a), math.sin(a)) * (i.isEven ? r : r * 0.45);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final hole = size.width / 2 - 2;
    canvas.drawCircle(c.translate(0, 1.5), hole, Paint()..color = const Color(0xFFB04450));
    canvas.drawCircle(c, hole, Paint()..color = const Color(0xFF4E0D17));
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: hole)));
    canvas.drawCircle(c.translate(0, 2.5), hole, Paint()..color = const Color(0xFF6B1420));
    canvas.restore();
    if (today) {
      canvas.drawCircle(
          c,
          hole,
          Paint()
            ..color = AppColors.actionOrange
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5);
    }

    final r = hole - 5;
    final starSize = r * const [.46, .32, .29, .26, .23, .21, .2][stars - 1];
    final marks = Path();
    for (final o in _layouts[stars - 1]) {
      marks.addPath(_star(c + o * r, starSize), Offset.zero);
    }
    if (status == 0) {
      canvas.drawPath(marks, Paint()..color = const Color(0xFF9A3A46));
      return;
    }
    final amber = status == 1;
    final face = amber ? const Color(0xFFF7A81F) : const Color(0xFFB4BCC7);
    final shade = amber ? const Color(0xFFDD8412) : const Color(0xFF8B95A3);
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)));
    canvas.drawCircle(c, r, Paint()..color = shade);
    canvas.drawCircle(c + Offset(-r * .14, -r * .16), r, Paint()..color = face);
    canvas.restore();
    canvas.drawPath(marks, Paint()..color = amber ? const Color(0xFFC4231F) : const Color(0xFF5D6877));
    canvas.save();
    canvas.translate(c.dx - r * .5, c.dy - r * .58);
    canvas.rotate(-0.7);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: r * .42, height: r * .2),
        Paint()..color = Colors.white.withValues(alpha: amber ? 0.9 : 0.6));
    canvas.restore();
  }

  @override
  bool shouldRepaint(DragonBallPainter old) =>
      old.stars != stars || old.status != status || old.today != today;
}

/// Hábitos del día.
class CockpitMissionTerminalChecklist extends StatefulWidget {
  const CockpitMissionTerminalChecklist({super.key});

  @override
  State<CockpitMissionTerminalChecklist> createState() =>
      _CockpitMissionTerminalChecklistState();
}

class _CockpitMissionTerminalChecklistState
    extends State<CockpitMissionTerminalChecklist> {
  late List<CheckItem> _items = _load();

  List<CheckItem> _load() =>
      ChecklistCodec.decode(StorageService().getString(ChecklistCodec.storageKey));

  @override
  void didUpdateWidget(CockpitMissionTerminalChecklist old) {
    super.didUpdateWidget(old);
    _items = _load(); // Otro dispositivo pudo cambiarla.
  }

  String get _today => PowerEngine.dayKey(DateTime.now());

  void _update(List<CheckItem> items) {
    setState(() => _items = items);
    StorageService().setString(ChecklistCodec.storageKey, ChecklistCodec.encode(items));
  }

  void _toggle(CheckItem item) {
    HapticFeedback.lightImpact();
    final done = item.doneOn == _today;
    _update([
      for (final i in _items)
        i.id == item.id ? i.copyWith(doneOn: () => done ? null : _today) : i
    ]);
  }

  void _remove(CheckItem item) {
    final before = _items;
    _update([for (final i in _items) if (i.id != item.id) i]);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('Quitaste «${item.label}».'),
        action: SnackBarAction(label: 'Deshacer', onPressed: () => _update(before)),
      ));
  }

  Future<void> _edit([CheckItem? item]) async {
    final ctrl = TextEditingController(text: item?.label);
    final label = await showDialog<String>(
      context: context,
      builder: (c) => ShipDialog(
        title: item == null ? 'Nuevo hábito' : 'Editar hábito',
        actions: [
          ShipAction('Cancelar', () => Navigator.pop(c), kind: ShipActionKind.plain),
          ShipAction('Guardar', () => Navigator.pop(c, ctrl.text)),
        ],
        child: TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 60,
          decoration: const InputDecoration(hintText: 'Por ejemplo, estirar 10 minutos'),
          onSubmitted: (v) => Navigator.pop(c, v),
        ),
      ),
    );
    if (label == null || label.trim().isEmpty || !mounted) return;
    _update(item == null
        ? [
            ..._items,
            CheckItem(
                id: DateTime.now().millisecondsSinceEpoch.toString(), label: label.trim())
          ]
        : [
            for (final i in _items)
              i.id == item.id ? i.copyWith(label: label.trim()) : i
          ]);
  }

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    final done = _items.where((i) => i.doneOn == _today).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DeckTitle('Hábitos de hoy', '$done de ${_items.length}'),
        const SizedBox(height: 10),
        // Barra de energía: un segmento por hábito.
        Row(
          children: [
            for (int i = 0; i < _items.length; i++)
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  height: 6,
                  margin: EdgeInsets.only(left: i == 0 ? 0 : 3),
                  color: i < done ? AppColors.crtTextGreen : ship.deckEdge,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Material(
          color: ship.deckLow,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final item in _items) ...[
                _row(item, item.doneOn == _today),
                ColoredBox(color: ship.deck, child: const SizedBox(height: 1.5)),
              ],
              if (_items.isEmpty)
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Text('Añade los hábitos que quieras cumplir cada día.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: ShipPalette.deckSoft, fontSize: 14.5)),
                ),
              TextButton.icon(
                style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    shape: const RoundedRectangleBorder()),
                onPressed: _edit,
                icon: const Icon(Icons.add, color: AppColors.actionOrange, size: 20),
                label: const Text('Añadir hábito',
                    style: TextStyle(
                        color: AppColors.actionOrange,
                        fontSize: 15,
                        fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(CheckItem item, bool done) => Row(
        children: [
          Expanded(
            child: Semantics(
              checked: done,
              child: InkWell(
                onTap: () => _toggle(item),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
                  child: Row(
                    children: [
                      ShipLever(on: done),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(item.label,
                            style: TextStyle(
                                color: done ? ShipPalette.deckSoft : ShipPalette.deckInk,
                                fontSize: 15.5)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Opciones',
            icon: const Icon(Icons.more_vert, size: 20, color: ShipPalette.deckSoft),
            onSelected: (v) => v == 'edit' ? _edit(item) : _remove(item),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Editar')),
              PopupMenuItem(value: 'remove', child: Text('Quitar')),
            ],
          ),
        ],
      );
}

/// Barra de navegación. La sección abierta lleva el color de mandos elegido.
class FloatingCockpitNavBar extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onNavigate;
  const FloatingCockpitNavBar(
      {super.key, required this.selectedIndex, required this.onNavigate});

  static const _items = [
    (0, Icons.trip_origin, 'Base'),
    (4, Icons.fitness_center, 'Catálogo'),
    (2, Icons.bar_chart, 'Poder'),
    (3, Icons.calendar_month, 'Agenda'),
  ];

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    final led = Color(RewardService().led.color);
    final onLed = led.computeLuminance() > 0.25 ? ShipPalette.plateInk : Colors.white;
    // Un filo oscuro la separa de lo que pasa por debajo.
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 14),
      decoration: BoxDecoration(
        color: ship.hull,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ship.line, width: 1.5),
        boxShadow: [BoxShadow(color: ship.line, offset: const Offset(0, 2))],
      ),
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
      child: Row(
        children: [
          for (final (index, icon, label) in _items)
            Expanded(
              child: Semantics(
                button: true,
                selected: selectedIndex == index,
                label: label,
                excludeSemantics: true,
                onTap: () => onNavigate(index),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onNavigate(index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    height: 54,
                    decoration: selectedIndex == index
                        ? ship.plate(face: led, radius: 16)
                        : BoxDecoration(borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon,
                            size: 23, color: selectedIndex == index ? onLed : ship.inkSoft),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(label,
                              style: TextStyle(
                                  color: selectedIndex == index ? onLed : ship.inkSoft,
                                  fontSize: 13,
                                  height: 1.2,
                                  fontWeight: selectedIndex == index
                                      ? FontWeight.w700
                                      : FontWeight.w500)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
