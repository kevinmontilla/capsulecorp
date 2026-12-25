/// Fuera de la web el descanso avisa solo con la app abierta.
class RestAlarm {
  static void keepAwake(bool on) {}
  static void askPermission() {}
  static void schedule(DateTime at) {}
  static void cancel() {}
  static void beep() {}
}
