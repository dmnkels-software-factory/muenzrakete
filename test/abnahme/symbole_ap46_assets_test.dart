import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import 'ui_kit.dart' show bildGeladen, loeseBilderAuf;

/// Abnahme „Eigene Symbole statt Material-Icons und keine Zeichnungen im
/// Code“ (Issue 46), Akzeptanzkriterium 2:
///
/// „Alle Symbole kommen über das zentrale Symbol-Widget aus
/// `assets/images/symbole/`“ [test]
///
/// Zwei Sichtweisen:
///
/// 1. **Der Asset-Ordner**: Jedes der 26 Symbole des `Symbol`-Enums liegt als
///    PNG (256×256 px, transparenter Hintergrund, laut Spezifikation) unter
///    `assets/images/symbole/<name>.png`, und der Ordner ist in `pubspec.yaml`
///    eingetragen – sonst wäre die Datei nicht im Bündel.
/// 2. **Das zentrale Widget**: `SymbolBild` zeigt genau diese PNG-Datei als
///    `AssetImage` – ohne Farbe, Tint oder Farbfilter –, in der verlangten
///    Kantenlänge, und das Bild wird im Bündel wirklich gefunden und
///    dekodiert (eine fehlende Datei meldet der Test-Runner als
///    „Unable to load asset“). Platzhalter (`gedaempft`) liegen in einer
///    `Opacity` von 0,35.
void main() {
  test(
    'AK2 Jedes der 26 Symbole liegt als 256×256-PNG mit transparentem Hintergrund unter assets/images/symbole/ und ist in pubspec.yaml eingetragen',
    () async {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(
        pubspec,
        contains('assets/images/symbole/'),
        reason: 'Der Symbol-Ordner muss in pubspec.yaml eingetragen sein, '
            'sonst landen die Dateien nicht im Asset-Bündel.',
      );

      expect(
        Symbol.values.length,
        26,
        reason: 'Die Spezifikation nennt 26 Symbole – der Enum muss sie alle '
            'führen.',
      );
      final dateien = Directory('assets/images/symbole')
          .listSync()
          .whereType<File>()
          .where((datei) => datei.path.endsWith('.png'))
          .map((datei) => datei.uri.pathSegments.last)
          .toSet();
      expect(
        dateien.length,
        26,
        reason: 'Unter assets/images/symbole/ liegen genau 26 PNG-Dateien: '
            '${dateien.toList()..sort()}',
      );

      for (final symbol in Symbol.values) {
        final pfad = symbol.assetName;
        expect(
          pfad,
          startsWith('assets/images/symbole/'),
          reason: '${symbol.name}: Der Pfad liegt im Symbol-Ordner ($pfad).',
        );
        expect(
          pfad,
          endsWith('.png'),
          reason: '${symbol.name}: Der Pfad nennt eine PNG-Datei ($pfad).',
        );
        final datei = File(pfad);
        expect(
          datei.existsSync(),
          isTrue,
          reason: '${symbol.name}: Die Datei $pfad fehlt.',
        );
        expect(
          dateien,
          contains(pfad.split('/').last),
          reason: '${symbol.name}: $pfad gehört zum Ordner '
              'assets/images/symbole/.',
        );

        // Dekodieren: 256×256 px, transparente Ecken, nicht leer.
        final codec = await ui.instantiateImageCodec(datei.readAsBytesSync());
        final frame = await codec.getNextFrame();
        final bild = frame.image;
        expect(
          bild.width,
          256,
          reason: '${symbol.name}: Breite 256 px laut Spezifikation.',
        );
        expect(
          bild.height,
          256,
          reason: '${symbol.name}: Höhe 256 px laut Spezifikation '
              '(quadratisch).',
        );
        final bytes =
            await bild.toByteData(format: ui.ImageByteFormat.rawRgba);
        final rgba = bytes!.buffer.asUint8List();
        int alpha(int x, int y) => rgba[(y * bild.width + x) * 4 + 3];
        for (final ecke in [
          (0, 0),
          (bild.width - 1, 0),
          (0, bild.height - 1),
          (bild.width - 1, bild.height - 1),
        ]) {
          expect(
            alpha(ecke.$1, ecke.$2),
            0,
            reason: '${symbol.name}: Transparenter Hintergrund – die Ecke '
                '${ecke.$1}/${ecke.$2} ist durchsichtig.',
          );
        }
        var deckend = 0;
        for (var i = 3; i < rgba.length; i += 4) {
          if (rgba[i] > 200) deckend++;
        }
        expect(
          deckend,
          greaterThan(bild.width * bild.height ~/ 20),
          reason: '${symbol.name}: Das Symbol hat sichtbare Pixel (mehr als '
              '5 % der Fläche), es ist kein leeres Bild.',
        );
        bild.dispose();
        codec.dispose();
      }
    },
  );

  testWidgets(
    'AK2 SymbolBild zeigt genau die PNG-Datei des Symbols aus assets/images/symbole/ – ohne Farbe oder Tint, Platzhalter mit Opacity 0,35',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Wrap(
              children: [
                for (final symbol in Symbol.values)
                  SymbolBild(
                    symbol,
                    key: ValueKey<String>('symbol_${symbol.name}'),
                    groesse: 40,
                  ),
                const SymbolBild(
                  Symbol.stern,
                  key: ValueKey<String>('symbol_stern_gedaempft'),
                  groesse: 40,
                  gedaempft: true,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await loeseBilderAuf(tester);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      for (final symbol in Symbol.values) {
        final finder = find.byKey(ValueKey<String>('symbol_${symbol.name}'));
        expect(
          finder,
          findsOneWidget,
          reason: '${symbol.name}: SymbolBild wird gebaut.',
        );
        expect(
          tester.widget<SymbolBild>(finder).symbol,
          symbol,
          reason: '${symbol.name}: Das Widget führt sein Symbol.',
        );
        expect(
          tester.getSize(finder),
          const Size(40, 40),
          reason: '${symbol.name}: Kantenlänge 40 dp in Breite und Höhe.',
        );

        // Genau ein Image, und zwar die PNG-Datei des Symbols.
        final bild = find.descendant(of: finder, matching: find.byType(Image));
        expect(
          bild,
          findsOneWidget,
          reason: '${symbol.name}: SymbolBild zeigt genau ein Image.',
        );
        final provider = tester.widget<Image>(bild).image;
        expect(
          provider,
          isA<AssetImage>(),
          reason: '${symbol.name}: Das Bild ist ein AssetImage aus dem '
              'Bündel.',
        );
        provider as AssetImage;
        expect(
          provider.assetName,
          symbol.assetName,
          reason: '${symbol.name}: Pfad im Bündel.',
        );
        expect(
          provider.assetName,
          startsWith('assets/images/symbole/'),
          reason: '${symbol.name}: Der Pfad liegt im Symbol-Ordner '
              '(${provider.assetName}).',
        );
        expect(
          bildGeladen(bild.evaluate().single),
          isTrue,
          reason: '${symbol.name}: ${provider.assetName} ist im Bündel '
              'gefunden und dekodiert – das Symbol wird gezeichnet.',
        );

        // Keine Farbe, kein Tint: weder Farbfilter noch Icon-Theme im Widget.
        expect(
          find.descendant(of: finder, matching: find.byType(ColorFiltered)),
          findsNothing,
          reason: '${symbol.name}: SymbolBild tintet das Symbol nicht '
              '(kein ColorFiltered) – es ist farbig fertig.',
        );
        expect(
          find.descendant(of: finder, matching: find.byType(IconTheme)),
          findsNothing,
          reason: '${symbol.name}: SymbolBild gibt keine Icon-Farbe vor.',
        );
      }

      // Platzhalter: Opacity 0,35 um das Bild; sonst keine Opacity.
      final gedaempft =
          find.byKey(const ValueKey<String>('symbol_stern_gedaempft'));
      final opazitaet =
          find.descendant(of: gedaempft, matching: find.byType(Opacity));
      expect(
        opazitaet,
        findsOneWidget,
        reason: 'Ein gedämpftes Symbol liegt in einer Opacity.',
      );
      expect(
        tester.widget<Opacity>(opazitaet).opacity,
        SymbolBild.platzhalterOpazitaet,
        reason: 'Die Platzhalter-Deckkraft ist 0,35 (wie bisher Alpha 0,35).',
      );
      expect(
        tester.widget<Opacity>(opazitaet).opacity,
        0.35,
        reason: 'Die Platzhalter-Deckkraft ist 0,35.',
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('symbol_stern')),
          matching: find.byType(Opacity),
        ),
        findsNothing,
        reason: 'Ein normales Symbol ist nicht gedämpft.',
      );
    },
  );
}
