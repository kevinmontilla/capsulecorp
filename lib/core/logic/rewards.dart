import 'dart:math' as math;

enum RewardKind { companion, credits, shields, led }

class Companion {
  final String id;
  final String name;
  final String species;
  final String trait;
  final double requiredPower;
  final int color;
  const Companion(this.id, this.name, this.species, this.trait,
      this.requiredPower, this.color);
}

class LedAccent {
  final String id;
  final String name;
  final int color;
  const LedAccent(this.id, this.name, this.color);
}

/// Criaturas originales de la nave, de la más accesible a la más difícil.
const companions = <Companion>[
  Companion('tolva', 'Tolva', 'Robot de mantenimiento', 'Directo y ordenado', 0, 0xFF38BDF8),
  Companion('brasa', 'Brasa', 'Zorrito de rescoldo', 'Pura energía', 500, 0xFFFB7185),
  Companion('musgo', 'Musgo', 'Gólem de jardín', 'Paciente y constante', 1500, 0xFF65A30D),
  Companion('voltia', 'Voltia', 'Ajolote eléctrico', 'Siempre pide una serie más', 4000, 0xFFF472B6),
  Companion('nocto', 'Nocto', 'Búho lunar', 'Cuida tu descanso', 8000, 0xFF818CF8),
  Companion('prisma', 'Prisma', 'Cría de Auralis', 'Ve lo que puedes llegar a ser', 15000, 0xFF2DD4BF),
];

const ledAccents = <LedAccent>[
  LedAccent('naranja', 'Naranja de serie', 0xFFF39A2B),
  LedAccent('violeta', 'Violeta', 0xFF7C3AED),
  LedAccent('cobalto', 'Cobalto', 0xFF2563EB),
  LedAccent('coral', 'Coral', 0xFFE11D48),
  LedAccent('jade', 'Jade', 0xFF0D9488),
  LedAccent('ambar', 'Ámbar', 0xFFD97706),
];

const int shieldPrice = 120;
const int ledPrice = 200;

Companion companionById(String? id) =>
    companions.firstWhere((c) => c.id == id, orElse: () => companions.first);

LedAccent ledById(String? id) =>
    ledAccents.firstWhere((c) => c.id == id, orElse: () => ledAccents.first);

class Wish {
  final RewardKind kind;
  final String? itemId;
  final int amount;
  const Wish(this.kind, {this.itemId, this.amount = 0});

  String get title => switch (kind) {
        RewardKind.companion => 'Un compañero: ${companionById(itemId).name}',
        RewardKind.credits => '$amount créditos',
        RewardKind.shields => '$amount escudos de racha',
        RewardKind.led => 'Luces ${ledById(itemId).name}',
      };

  String get detail => switch (kind) {
        RewardKind.companion =>
          '${companionById(itemId).species}. ${companionById(itemId).trait}.',
        RewardKind.credits => 'Para gastar en el hangar cuando quieras.',
        RewardKind.shields => 'Cada uno salva tu racha si fallas un día.',
        RewardKind.led => 'Cambia el color de los mandos de tu nave.',
      };
}

/// Los 3 deseos de una semana. Son siempre los mismos para la misma semana y
/// progreso: cerrar y volver a entrar no cambia la oferta.
List<Wish> wishesFor({
  required String week,
  required double power,
  required Set<String> owned,
}) {
  final seed = week.codeUnits.fold<int>(7, (h, c) => (h * 31 + c) & 0x7fffffff);

  final available = companions
      .where((c) => !owned.contains(c.id) && power >= c.requiredPower)
      .toList();
  final leds = ledAccents.where((l) => !owned.contains(l.id)).toList();
  final credits = 150 + math.min<int>(350, power ~/ 50);

  return [
    if (available.isNotEmpty)
      Wish(RewardKind.companion, itemId: available.last.id)
    else if (leds.isNotEmpty)
      Wish(RewardKind.led, itemId: leds[seed % leds.length].id)
    else
      const Wish(RewardKind.shields, amount: 4),
    Wish(RewardKind.credits, amount: credits),
    const Wish(RewardKind.shields, amount: 2),
  ];
}
