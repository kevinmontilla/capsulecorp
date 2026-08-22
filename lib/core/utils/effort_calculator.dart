class EffortCalculator {
  /// Devuelve los puntos base (equivalente a peso en KG) de un ejercicio.
  /// Esto asegura que una dominada sin peso valga ~75 puntos, y si le agregas
  /// 20kg de lastre, valga 95 puntos en total (75 + 20).
  static double getBasePoints(String exerciseName) {
    final name = exerciseName.toLowerCase();
    
    // Nivel DIOS (Calistenia Avanzada)
    if (name.contains('muscle up') || name.contains('front lever') || name.contains('planche') || name.contains('human flag')) {
      return 110.0;
    }
    
    // Nivel Alto (Calistenia Básica)
    if (name.contains('pull up') || name.contains('dominada') || name.contains('chin up')) {
      return 75.0; // Mover tu propio peso corporal
    }
    if (name.contains('dip') || name.contains('fondo')) {
      return 85.0; 
    }
    if (name.contains('push up') || name.contains('flexion')) {
      return 50.0; // Mueves aprox el 60-70% de tu peso
    }
    
    // Músculos pequeños / Aislamiento (Hombros, Brazos, Antebrazos)
    // Para que aislamientos puedan competir sin ser inflados
    if (name.contains('curl') || name.contains('lateral') || name.contains('extension') || name.contains('tricep') || name.contains('bicep') || name.contains('wrist')) {
      return 15.0; 
    }
    
    // Default (Halterofilia / Máquinas donde el peso lo pones 100% en discos)
    // El peso muerto, press de banca, etc., su esfuerzo principal vendrá de los KG que agregue el usuario.
    return 1.0;
  }
}
