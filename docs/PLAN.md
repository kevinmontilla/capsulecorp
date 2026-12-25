# Plan de implementación

La idea que ordena todo: **cada pantalla es un sitio de la nave** y cada control es una pieza física (botón con canto, palanca, monitor). La base marca el estilo.

## Hecho

| Área | Qué cambia |
|---|---|
| Poder | Cuentan series, kilos, tiempo, récords y racha. La inactividad baja la *forma* (hasta un 70 %), no lo entrenado. Stat enseña el desglose. |
| Registro | Muestra la última marca, precarga pesos, temporizador de descanso, repeticiones o tiempo, guardado automático y opción de seguir luego. Termina en un informe con poder y créditos. |
| Ritual semanal | Con los 7 días cubiertos (3 o más entrenados) aparece Auralis y eliges 1 de 3 deseos. Vale hasta el final de la semana siguiente. |
| Compañeros | 6 personajes originales. Se piden como deseo al llegar a su nivel de poder. El elegido aconseja en la base. |
| Créditos | Se ganan entrenando y se gastan en el hangar: escudos de racha y luces de los mandos. |
| Hábitos | Se guardan, se reinician cada día y se pueden editar. |
| Día y noche | Toda la nave cambia desde Perfil. |
| Sin conexión | La app abre y guarda sin internet; al volver la red, une lo local y la nube. La web guarda una copia de sí misma. |

## Reglas de poder

- Sesión: 100. Segunda del día: la mitad. Desde la tercera: 0.
- Esfuerzo: raíz cuadrada del volumen, máximo 200 por sesión.
- Tiempo: medio punto por minuto, hasta 120 minutos.
- Récord personal: 25, hasta 3 por sesión.
- Racha: 50 por día, hasta 30 días. Máximo 2 descansos seguidos.
- Forma: tras 3 días sin entrenar baja un 2 % diario, con suelo en 70 %.

Están en `lib/core/logic/power_engine.dart`. Los compañeros y precios, en `lib/core/logic/rewards.dart`.

## Registro de ejercicios

- Las sesiones guardadas se repiten, editan o borran desde la agenda. Al editar o borrar se ajusta el historial de cada ejercicio; el libro de créditos no se toca.
- Por tiempo: cronómetro o minutos a mano (`12:30`), y kilómetros en cardio.
- El calentamiento (llama) se guarda, pero no cuenta para volumen, récords ni poder. Las superseries descansan al cerrar la ronda.
- Nombres en español: `python tool/translate_names.py` genera `assets/data/names_es.json`. Las correcciones se escriben en `tool/names_manual.txt`.
- Fin de descanso (`web/rest_alarm.js`): mantiene la pantalla encendida, pita y vibra. Con la pantalla bloqueada intenta una notificación, pero el sistema puede dormir al navegador. En la app de Android lo garantiza `RestAlarm.kt`, que programa el aviso como un despertador.

## Reglas de diseño

- Lo que se pulsa sobresale (`ShipButton`, `shipKey`, `HullPanel`); lo que guarda o muestra datos va hundido (`InsetWell`, campos de texto).
- Ventanas: `ShipDialog`, `askShip` y `showShipSheet`, nunca `AlertDialog`.
- Naranja = acción principal o elegido; rojo = borrar; verde sobre CRT = datos vivos; LED = estado.
- Acabado «consola»: superficies lisas, sin degradados ni sombras difuminadas. El relieve sale de un canto sólido, una junta oscura y un filo de luz.
- Los bloques de una pantalla van unidos en una sola pieza con juntas (`ShipConsole`, `ShipSeam`), no como tarjetas sueltas.
- Verde fósforo solo dentro de `ShipScreen`.
- Texto en español, sin cursiva ni mayúsculas sostenidas, de 13 en adelante; el grosor máximo queda para títulos y cifras.
- Los colores salen de `ShipPalette`; el de cada músculo, de `muscleColor`, igual en cápsulas, filtros y agenda.
- Las cápsulas se dibujan una vez y se reutilizan; los GIF solo se mueven con la lista quieta.
- Toda animación larga se salta con un toque y respeta el movimiento reducido.

## Siguiente

1. **Guía con IA.** Hoy el compañero usa reglas locales. Para que converse hace falta un servidor (por ejemplo, una Cloud Function) que guarde la clave; nunca dentro de la app. Sin red, se mantienen las reglas actuales.
2. **Más cosas que conseguir con créditos:** decorado tras las ventanas, sonidos de la consola, accesorios para compañeros, retos semanales con premio y títulos de perfil.
3. **Sonido y vibración** en palancas, fin de descanso y ritual, con interruptor en Perfil.
4. **Avisos** de rutina y de racha en peligro.

## Probar sin tocar la nube

```
flutter run -d chrome --dart-define=LOCAL_ONLY=true
```

## Publicar

```
flutter build web --release --no-web-resources-cdn
firebase deploy --only hosting
```

`--no-web-resources-cdn` es necesario para que la web abra sin internet.

## APK de Android

- Cada subida a `main` o `estilos-catalogo` compila el APK en GitHub: pestaña Actions → «APK de Android» → última ejecución → Artifacts. Una etiqueta `v1.0.0` lo publica además en Releases.
- La firma se crea una vez con `tool/crear_firma.ps1`. Sin ella, cada APK obliga a desinstalar el anterior y se pierden los datos locales.
- La nube aún no funciona en Android: falta registrar la app en Firebase y completar `firebase_options.dart`. Mientras, guarda en el teléfono.
- El icono se dibuja con `python tool/make_icon.py`.
