import 'package:capsule_corp_training/presentation/screens/weight_tracker_view.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'rewards_test.dart' show seed;
import 'screens_test.dart' show show;

void main() {
  testWidgets('se registra un peso con coma y aparece como inicial', (t) async {
    final roboto = FontLoader('Roboto')..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf'));
    await t.runAsync(roboto.load);
    await seed([]);
    await show(t, const WeightTrackerView());
    await t.tap(find.text('Anotar el primer peso'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(EditableText), '78,5');
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(find.text('78.5 kg'), findsWidgets);
    expect(t.takeException(), isNull);
  });
}
