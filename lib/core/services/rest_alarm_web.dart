// @dart=3.3
import 'dart:js_interop';

@JS('restAlarm')
external _RestAlarmJs? get _js;

extension type _RestAlarmJs(JSObject _) implements JSObject {
  external void keepAwake(bool on);
  external void askPermission();
  external void schedule(int epochMs);
  external void cancel();
  external void beep();
}

/// Aviso de fin de descanso en el navegador (ver `web/rest_alarm.js`).
class RestAlarm {
  static void keepAwake(bool on) => _js?.keepAwake(on);
  static void askPermission() => _js?.askPermission();
  static void schedule(DateTime at) => _js?.schedule(at.millisecondsSinceEpoch);
  static void cancel() => _js?.cancel();
  static void beep() => _js?.beep();
}
