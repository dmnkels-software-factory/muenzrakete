import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/primary_cta_button.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

/// Haupt-Button `PrimaryCtaButton` mit dem Schalter `symbolFarbe` (Sichtprüfung
/// zu PR #48, AP10 „Jobs“): Der weiße Kreispfeil „Nochmal“ ist auf der weißen
/// Pille unsichtbar. Mit `symbolFarbe` liegt das Symbol in einem
/// multiplikativen Farbfilter (aus Weiß wird genau die Farbe), das Bild
/// bleibt dasselbe; ohne den Schalter ist alles wie bisher – kein Filter.
void main() {
  Future<void> pump(WidgetTester tester, {Color? symbolFarbe}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: PrimaryCtaButton(
              label: 'Nochmal',
              symbol: Symbol.nochmal,
              symbolFarbe: symbolFarbe,
              onTap: () {},
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('PrimaryCtaButton ohne symbolFarbe zeigt das Symbol ohne Farbfilter', (
    tester,
  ) async {
    await pump(tester);

    expect(find.byType(ColorFiltered), findsNothing, reason: 'Standard: kein Filter.');
    expect(
      find.descendant(of: find.byType(PrimaryCtaButton), matching: find.byType(SymbolBild)),
      findsOneWidget,
      reason: 'Das Symbol steht neben der Beschriftung.',
    );
    expect(
      tester.widget<SymbolBild>(find.byType(SymbolBild)).symbol,
      Symbol.nochmal,
      reason: 'Dasselbe Symbol wie bisher.',
    );
  });

  testWidgets('PrimaryCtaButton mit symbolFarbe färbt das Symbol multiplikativ in dieser Farbe', (
    tester,
  ) async {
    await pump(tester, symbolFarbe: AppColors.aktionText);

    final filter = find.byKey(const Key('cta_symbol_farbe'));
    expect(filter, findsOneWidget, reason: 'Mit symbolFarbe liegt ein Farbfilter um das Symbol.');
    expect(
      tester.widget<ColorFiltered>(filter).colorFilter,
      const ColorFilter.mode(AppColors.aktionText, BlendMode.modulate),
      reason: 'Multiplikativ in Koralle – aus dem weißen Symbol wird das Koralle-Symbol.',
    );
    expect(
      find.descendant(of: filter, matching: find.byType(SymbolBild)),
      findsOneWidget,
      reason: 'Der Filter umschließt das Symbol; die Zeichnung bleibt erhalten.',
    );
    expect(
      find.descendant(of: filter, matching: find.byType(Image)),
      findsOneWidget,
      reason: 'Das Bild des Symbols wird weiter gezeigt (die PNG-Datei, nicht gezeichnet).',
    );
    expect(
      find.text('Nochmal'),
      findsOneWidget,
      reason: 'Die Beschriftung steht daneben.',
    );
  });
}
