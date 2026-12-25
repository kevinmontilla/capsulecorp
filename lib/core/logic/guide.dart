/// Consejos del compañero. Reglas locales: funcionan sin conexión.
class GuideContext {
  final bool trainedToday;
  final bool restingToday;
  final int streak;
  final double form;
  final int trainedThisWeek;
  final int coveredThisWeek;
  final bool ritualReady;
  final int routinesToday;
  final int hour;
  final int shields;
  const GuideContext({
    required this.trainedToday,
    required this.restingToday,
    required this.streak,
    required this.form,
    required this.trainedThisWeek,
    required this.coveredThisWeek,
    required this.ritualReady,
    required this.routinesToday,
    required this.hour,
    required this.shields,
  });
}

String guideMessage(String companion, GuideContext c) {
  final String advice;
  if (c.ritualReady) {
    advice = 'Completaste una semana entera. Baja al altar y pide tu deseo.';
  } else if (c.trainedToday) {
    advice = 'Entrenamiento guardado. Come bien y duerme: ahí es donde creces.';
  } else if (c.restingToday) {
    advice = 'Hoy toca descansar. Un paseo suave cuenta como cuidarte.';
  } else if (c.form < 1) {
    advice = 'Tu forma está al ${(c.form * 100).round()} %. Una sesión corta la recupera.';
  } else if (c.streak > 0 && c.hour >= 19) {
    advice = 'Queda poco día y llevas ${c.streak} de racha. Entrena o marca descanso.';
  } else if (c.routinesToday > 0) {
    advice = c.routinesToday == 1
        ? 'Hay una misión en tu agenda de hoy.'
        : 'Hay ${c.routinesToday} misiones en tu agenda de hoy.';
  } else if (c.coveredThisWeek >= 4) {
    final left = 7 - c.coveredThisWeek;
    advice = left == 1 ? 'Te falta un día para el deseo.' : 'Te faltan $left días para el deseo.';
  } else {
    advice = 'Hoy no hay misión. Prueba un entrenamiento libre.';
  }
  final opener = switch (companion) {
    'brasa' => '¡Vamos! ',
    'musgo' => 'Con calma. ',
    'voltia' => '¡Chispa! ',
    'nocto' => 'Escucha. ',
    'prisma' => 'Lo veo claro. ',
    _ => '',
  };
  return '$opener$advice';
}
