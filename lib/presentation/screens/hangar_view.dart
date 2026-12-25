import 'package:flutter/material.dart';
import '../../core/config/theme/app_colors.dart';
import '../../core/config/theme/ship_palette.dart';
import '../../core/logic/rewards.dart';
import '../../core/services/gamification_service.dart';
import '../../core/services/reward_service.dart';
import '../widgets/companion_avatar.dart';
import '../widgets/ship_kit.dart';

/// Hangar: compañeros conseguidos y mejoras que se compran con créditos.
class HangarView extends StatefulWidget {
  const HangarView({super.key});

  @override
  State<HangarView> createState() => _HangarViewState();
}

class _HangarViewState extends State<HangarView> {
  final _rewards = RewardService();

  Future<void> _do(Future<Object?> action, String done) async {
    final result = await action;
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(result == false ? 'No tienes créditos suficientes.' : done)));
  }

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    final owned = _rewards.owned;
    final power = GamificationService().report().trained;
    final credits = _rewards.credits;
    final title = TextStyle(color: ship.ink, fontSize: 19, fontWeight: FontWeight.w900);
    final body = TextStyle(color: ship.inkSoft, fontSize: 14.5, height: 1.35);

    return Scaffold(
      backgroundColor: ship.wall,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: ShipBackdrop(
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 32),
                children: [
                  HullPanel(
                    padding: const EdgeInsets.only(right: 8),
                    child: ShipHeader(
                      title: 'Hangar',
                      onBack: () => Navigator.pop(context),
                      actions: [
                        Icon(Icons.toll,
                            color: ship.readable(AppColors.actionOrange), size: 20),
                        const SizedBox(width: 6),
                        Text('$credits', style: title, semanticsLabel: '$credits créditos'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text('Tripulación', style: title),
                  const SizedBox(height: 4),
                  Text('Se unen con los deseos de Auralis cuando tu poder entrenado llega a su nivel.',
                      style: body),
                  const SizedBox(height: 12),
                  LayoutBuilder(builder: (context, box) {
                    final width = (box.maxWidth - 12) / 2;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final c in companions)
                          SizedBox(
                            width: width,
                            child: _companionCard(c, owned.contains(c.id), power, ship),
                          ),
                      ],
                    );
                  }),
                  const SizedBox(height: 26),
                  Text('Mejoras de la nave', style: title),
                  const SizedBox(height: 12),
                  ShipConsole(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Icon(Icons.shield, size: 30, color: ship.ink),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Escudo de racha',
                                      style: title.copyWith(
                                          fontSize: 16, fontWeight: FontWeight.w700)),
                                  Text(
                                      'Se gasta solo si fallas un día. Tienes ${_rewards.shields}.',
                                      style: body),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              width: 104,
                              child: ShipButton(
                                label: '$shieldPrice',
                                icon: Icons.toll,
                                height: 42,
                                onTap: credits < shieldPrice
                                    ? null
                                    : () => _do(_rewards.buyShield(), 'Escudo listo.'),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Luces de los mandos',
                                style:
                                    title.copyWith(fontSize: 16, fontWeight: FontWeight.w700)),
                            Text('El color de la sección abierta en la barra de abajo.',
                                style: body),
                            const SizedBox(height: 8),
                            for (final l in ledAccents) _ledRow(l, owned, credits, ship),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _companionCard(Companion c, bool has, double power, ShipPalette ship) {
    final active = _rewards.companion.id == c.id;
    final reachable = power >= c.requiredPower;
    return HullPanel(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          CompanionAvatar(companion: c, size: 92, locked: !has),
          const SizedBox(height: 8),
          Text(c.name,
              style: TextStyle(color: ship.ink, fontSize: 17, fontWeight: FontWeight.w700)),
          Text(c.species,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: ship.inkSoft, fontSize: 13)),
          const SizedBox(height: 10),
          SizedBox(
            height: 43,
            child: has
                ? ShipButton(
                    label: active ? 'Es tu guía' : 'Elegir',
                    height: 38,
                    kind: active ? ShipActionKind.plain : ShipActionKind.primary,
                    onTap: () => _do(_rewards.selectCompanion(c.id), '${c.name} te acompaña.'),
                  )
                : Center(
                    child: Text(
                      reachable ? 'Pídelo en tu\npróximo deseo' : 'Poder ${c.requiredPower.toInt()}',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: ship.ink, fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _ledRow(LedAccent l, Set<String> owned, int credits, ShipPalette ship) {
    final has = owned.contains(l.id);
    final active = _rewards.led.id == l.id;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: Color(l.color),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Text(l.name,
                  style: TextStyle(color: ship.ink, fontSize: 15))),
          SizedBox(
            width: 104,
            child: ShipButton(
              label: active ? 'Encendidas' : (has ? 'Encender' : '$ledPrice'),
              icon: has ? null : Icons.toll,
              height: 38,
              kind: active ? ShipActionKind.plain : ShipActionKind.primary,
              onTap: has
                  ? () => _do(_rewards.selectLed(l.id), 'Luces cambiadas.')
                  : credits < ledPrice
                      ? null
                      : () => _do(_rewards.buyLed(l.id), '${l.name} es tuyo.'),
            ),
          ),
        ],
      ),
    );
  }
}
