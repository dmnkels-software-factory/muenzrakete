import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

/// Eigenes Symbol-Widget (Issue „Eigene Symbole statt Material-Icons“): Jedes
/// Symbol hat eine PNG-Datei im Asset-Bündel, das Widget zeigt genau diese
/// Datei in der gewünschten Größe, ohne Farbe oder Tint, und Platzhalter
/// liegen in einer `Opacity` von 0,35.
void main() {
  testWidgets('SymbolBild zeigt die PNG-Datei des Symbols ohne Tint', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: SymbolBild(Symbol.stern, groesse: 30)),
        ),
      ),
    );

    final bild = tester.widget<Image>(find.byType(Image));
    expect(
      (bild.image as AssetImage).assetName,
      'assets/images/symbole/stern.png',
      reason: 'Das Widget zeigt die Datei des Symbols.',
    );
    expect(bild.color, isNull, reason: 'Die Symbole sind farbig fertig.');
    expect(bild.colorBlendMode, isNull, reason: 'Kein Tint.');
    expect(bild.width, 30, reason: 'Breite folgt groesse.');
    expect(bild.height, 30, reason: 'Höhe folgt groesse.');
    expect(
      tester.getSize(find.byType(SymbolBild)),
      const Size(30, 30),
      reason: 'Das Widget ist quadratisch in groesse.',
    );
  });

  testWidgets('Platzhalter-Symbol liegt in einer Opacity von 0,35', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SymbolBild(Symbol.tippen, groesse: 40, gedaempft: true),
          ),
        ),
      ),
    );

    final opazitaet = tester.widget<Opacity>(
      find.ancestor(of: find.byType(Image), matching: find.byType(Opacity)),
    );
    expect(
      opazitaet.opacity,
      SymbolBild.platzhalterOpazitaet,
      reason: 'Gedämpfte Platzhalter sind zu 0,35 sichtbar (AK).',
    );
    expect(opazitaet.opacity, 0.35, reason: 'Der Wert aus dem Issue.');
  });

  testWidgets(
    'SymbolBild in einem Knopf setzt kein Bild-Flag und keine eigene Semantik (AK3)',
    (tester) async {
      final semantik = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: IconButton(
                tooltip: 'Zurück',
                onPressed: () {},
                icon: const SymbolBild(Symbol.haus, groesse: 28),
              ),
            ),
          ),
        ),
      );

      try {
        // Das Bild ist aus der Semantik ausgeschlossen – wie vorher das Icon.
        final bild = tester.widget<Image>(find.byType(Image));
        expect(
          bild.excludeFromSemantics,
          isTrue,
          reason: 'Das Symbol ist dekorativ und meldet sich nicht als „Bild“.',
        );

        // Der Knopf-Knoten behält seinen Namen (Tooltip), die Knopf-Eigenschaft
        // und die Tipp-Aktion – und trägt kein „Bild“-Flag (AK3: Die Semantik
        // bleibt erhalten).
        final knopf = tester.getSemantics(find.byType(IconButton));
        expect(
          knopf,
          isSemantics(
            tooltip: 'Zurück',
            isButton: true,
            hasTapAction: true,
            isImage: false,
          ),
          reason: 'Der Vorleser darf den Knopf nicht zusätzlich als „Bild“ '
              'ansagen; der Name des Knopfs bleibt unverändert.',
        );

        // Das Symbol legt keinen eigenen Semantik-Knoten unter den Knopf.
        expect(
          tester.getSemantics(find.byType(SymbolBild)),
          same(knopf),
          reason: 'Unter dem Knopf liegt kein zweiter Knoten für das Symbol.',
        );
      } finally {
        semantik.dispose();
      }
    },
  );

  test('Jedes Symbol hat eine PNG-Datei im Ordner assets/images/symbole', () {
    for (final symbol in Symbol.values) {
      final datei = File(symbol.assetName);
      expect(
        datei.existsSync(),
        isTrue,
        reason: '${symbol.name} braucht ${symbol.assetName}.',
      );
    }
    expect(Symbol.values.length, 26, reason: '26 Symbole laut Issue.');
  });

  test(
    'Die Dateinamen sind snake_case, mehrteilige lowerCamelCase im Enum',
    () {
      for (final symbol in Symbol.values) {
        expect(
          RegExp(r'^[a-z]+(_[a-z]+)*\.png$')
              .hasMatch(symbol.assetName.split('/').last),
          isTrue,
          reason: '${symbol.assetName} ist snake_case.',
        );
      }
      expect(Symbol.sternLeer.assetName, endsWith('stern_leer.png'));
      expect(
        Symbol.pfeilRechtsAktion.assetName,
        endsWith('pfeil_rechts_aktion.png'),
      );
    },
  );

  test(
    'In lib/ gibt es keine Material-Icons und nichts gezeichnet im Code',
    () {
      final treffer = <String>[];
      for (final datei in Directory('lib').listSync(recursive: true)) {
        if (datei is! File || !datei.path.endsWith('.dart')) continue;
        final zeilen = datei.readAsLinesSync();
        for (var i = 0; i < zeilen.length; i++) {
          if (zeilen[i].contains('Icons.') ||
              zeilen[i].contains('CustomPainter')) {
            treffer.add('${datei.path}:${i + 1}: ${zeilen[i].trim()}');
          }
        }
      }
      expect(
        treffer,
        isEmpty,
        reason:
            'Akzeptanzkriterium: git grep "Icons\\.|CustomPainter" -- lib '
            'findet nichts. Gefunden: ${treffer.join(' | ')}',
      );
    },
  );
}
