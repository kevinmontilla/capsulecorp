import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Aviso de fin de descanso en Android (ver `RestAlarm.kt`). En el resto de
/// sistemas solo avisa la propia pantalla.
class RestAlarm {
  static const _channel = MethodChannel('capsule/rest');

  static void _call(String method, [Object? argument]) {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    // Si el aviso falla, el entrenamiento sigue.
    _channel.invokeMethod<void>(method, argument).catchError((Object e) {
      debugPrint('Aviso de descanso: $e');
    });
  }

  static void keepAwake(bool on) => _call('keepAwake', on);
  static void askPermission() => _call('askPermission');
  static void schedule(DateTime at) => _call('schedule', at.millisecondsSinceEpoch);
  static void cancel() => _call('cancel');
  static void beep() => _call('beep');
}
