import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/config/theme/app_colors.dart';
import '../../core/config/theme/ship_palette.dart';
import '../../core/logic/rewards.dart';
import '../../core/services/reward_service.dart';
import '../widgets/auralis_painter.dart';
import '../widgets/companion_avatar.dart';
import '../widgets/ship_kit.dart';

/// Ritual semanal: Auralis aparece y concede 1 de 3 deseos.
class RitualScreen extends StatefulWidget {
  final DateTime monday;
  const RitualScreen({super.key, required this.monday});

  @override
  State<RitualScreen> createState() => _RitualScreenState();
}

class _RitualScreenState extends State<RitualScreen>
    with TickerProviderStateMixin {
  late final AnimationController _reveal = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 6500));
  late final AnimationController _idle =
      AnimationController(vsync: this, duration: const Duration(seconds: 5));
  late final List<Wish> _wishes = RewardService().wishes(widget.monday);

  bool _started = false;
  int? _selected;
  Wish? _granted;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _reveal.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) {
        HapticFeedback.heavyImpact();
        setState(() {});
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.of(context).disableAnimations) {
      _reveal.value = 1;
    } else {
      _idle.repeat();
      _reveal.forward();
    }
  }

  @override
  void dispose() {
    _reveal.dispose();
    _idle.dispose();
    super.dispose();
  }

  Future<void> _grant() async {
    if (_selected == null || _busy) return;
    setState(() => _busy = true);
    final wish = _wishes[_selected!];
    final ok = await RewardService().claim(widget.monday, wish);
    if (!mounted) return;
    if (!ok) {
      Navigator.pop(context);
      return;
    }
    HapticFeedback.heavyImpact();
    setState(() {
      _busy = false;
      _granted = wish;
    });
  }

  Future<void> _equip() async {
    final w = _granted!;
    if (w.kind == RewardKind.companion) {
      await RewardService().selectCompanion(w.itemId!);
    } else if (w.kind == RewardKind.led) {
      await RewardService().selectLed(w.itemId!);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final ready = _reveal.isCompleted;
    return Scaffold(
      backgroundColor: AuralisPainter.sky,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: ready ? null : () => _reveal.value = 1,
            child: Stack(
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(painter: AuralisPainter(_reveal, _idle)),
                  ),
                ),
                SafeArea(
                  child: ready
                      ? _panel()
                      : const Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: EdgeInsets.all(28),
                            child: Text('Toca para saltar',
                                style: TextStyle(color: ShipPalette.deckSoft)),
                          ),
                        ),
                ),
                if (ready && _granted == null)
                  SafeArea(
                    child: IconButton(
                      tooltip: 'Decidir más tarde',
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _panel() => Align(
        alignment: Alignment.bottomCenter,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: _granted == null ? _choices() : _result(),
        ),
      );

  Widget _choices() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Soy Auralis. Siete días, siete luces.\nElige un deseo.',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: Colors.white, fontSize: 18, height: 1.35, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          for (int i = 0; i < _wishes.length; i++) ...[
            _WishTile(
              wish: _wishes[i],
              selected: _selected == i,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _selected = i);
              },
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 6),
          ShipButton(
            label: 'Pedir este deseo',
            icon: Icons.auto_awesome,
            onTap: _selected == null || _busy ? null : _grant,
          ),
        ],
      );

  Widget _result() {
    final w = _granted!;
    final equippable = w.kind == RewardKind.companion || w.kind == RewardKind.led;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: _WishArt(wish: w, size: 130)),
        const SizedBox(height: 14),
        const Text('Deseo concedido',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.actionOrange, fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(w.title,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Text(w.detail,
            textAlign: TextAlign.center,
            style: const TextStyle(color: ShipPalette.deckSoft, fontSize: 15)),
        const SizedBox(height: 22),
        if (equippable) ...[
          ShipButton(
            label: w.kind == RewardKind.companion ? 'Que sea mi guía' : 'Encender estas luces',
            onTap: _equip,
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Guardar en el hangar', style: TextStyle(color: Colors.white)),
          ),
        ] else
          ShipButton(label: 'Volver a la nave', onTap: () => Navigator.pop(context)),
      ],
    );
  }
}

class _WishTile extends StatelessWidget {
  final Wish wish;
  final bool selected;
  final VoidCallback onTap;
  const _WishTile({required this.wish, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? const Color(0xFF26314A) : const Color(0xFF1B2434),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
                color: selected ? AppColors.actionOrange : const Color(0xFF3A465A),
                width: selected ? 2 : 1),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  _WishArt(wish: wish, size: 54),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(wish.title,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(wish.detail,
                            style: const TextStyle(color: ShipPalette.deckSoft, fontSize: 13.5)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _WishArt extends StatelessWidget {
  final Wish wish;
  final double size;
  const _WishArt({required this.wish, required this.size});

  @override
  Widget build(BuildContext context) {
    if (wish.kind == RewardKind.companion) {
      return CompanionAvatar(companion: companionById(wish.itemId), size: size);
    }
    final (icon, color) = switch (wish.kind) {
      RewardKind.credits => (Icons.toll, AppColors.actionOrange),
      RewardKind.shields => (Icons.shield, const Color(0xFF6FD3F2)),
      _ => (Icons.lightbulb, Color(ledById(wish.itemId).color)),
    };
    return SizedBox.square(
      dimension: size,
      child: Icon(icon, color: color, size: size * 0.72),
    );
  }
}
