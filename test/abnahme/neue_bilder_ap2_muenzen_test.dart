import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:flutter/rendering.dart' show RenderImage;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/money/money.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';

import '../helfer/pruefgroessen.dart';
import '../ui/helpers/spiel_oeffnen.dart'
    show boxenMitPraefix, minigameOeffnen, ziehe;
import '../ui/helpers/ui_checks.dart' show LayoutWaechter, pumpeFuerGolden;
import 'ui2t2_kit.dart' show fotografieren;
import 'ui_kit.dart' show alsAufloesung, assetPfadVon, bildGeladen;

/// Abnahme AP2 des Issues „Neue Bilder übernehmen (App-Symbol, Münzen,
/// Charakter)“ – Neue Euro-Münzen übernehmen.
///
/// Was das Kind auf dem Tablet sieht, sind die acht Münz-Bilder
/// `assets/images/muenze_c1.png` … `muenze_e2.png` – in „Münzen sortieren“
/// (Geldstadt), im Einkaufsladen, im Sparabenteuer, in der Bank und auf der
/// Belohnung. Gespielt wird wie ein Kind: App öffnen → Charakter gestalten →
/// Rakete starten → Geldstadt-Kachel → Auswahl-Karte „Münzen sortieren“ →
/// Münzen ziehen. Jedes Geldstück, das dabei auf dem Bildschirm liegt, wird mit
/// seiner Datei verglichen – nicht mit einer Annahme aus dem Code.
///
/// - **K5:** Die acht Münz-Bilder sind ersetzt (SHA-256 wie die vom Owner
///   freigegebenen Vorlagen) und laden fehlerfrei –
///   als Dateien (PNG-Signatur, IHDR, IEND, vom Bilddekoder der Engine
///   entziffert) und in der App: Die drei Aufgaben-Sets der Geldstadt zeigen
///   zusammen sechs der acht Münzen und alle drei Scheine; alle acht Münzen
///   zeigt das Geldstück-Widget der App (`GeldStueckWidget`). Jedes Bild auf
///   dem Bildschirm ist geladen und pixelgleich mit seiner Datei dekodiert.
/// - **K6:** Der Bildschirm „Münzen sortieren“ zeigt die neuen Euro-Münzen,
///   ist pixelgleich mit dem neu erzeugten Golden
///   `test/ui/goldens/minispiel_geldstadt_quer_1920x1200.png` (derselbe
///   Vergleich, den `matchesGoldenFile` fährt – `GoldenFileComparator`, nur
///   ohne zweite Golden-Referenz in der Abnahme: jede Golden-Datei bleibt an
///   genau einer Stelle) – und die Runde lässt sich mit den neuen Bildern von
///   der Zuordnung bis zum Ergebnis spielen.
/// - **K7:** Die drei Geldschein-Bilder sind das freigegebene Spielgeld
///   (SHA-256), kein Schein kam hinzu – und die Scheine auf dem
///   Bildschirm zeigen genau diese Dateien.
///
/// K8 (echte Größenverhältnisse und Vergleich mit `V_muenzen.png` auf dem
/// Tablet) prüft der Owner manuell. Die Fotos `ap2-*.png` unter
/// `build/abnahme-bilder/` helfen beim Vergleich: alle acht Münzen im
/// Geldstück-Widget der App in Spielgröße mit Millimetern, die drei Aufgaben-
/// Sets der Geldstadt, die Sortier-Phase und das Ergebnis. Die Fotos sind
/// keine Prüfung und lassen keinen Test scheitern.
void main() {
  // Die Bildschirmfotos werden geschrieben, nicht verglichen (kein Kriterium).
  autoUpdateGoldenFiles = true;

  // Deterministische Aufgaben für die Geldstadt: Set 1 zuerst (10 ct, 2 €,
  // 5 €), dann Set 2 (5 ct, 50 ct, 1 €, 10 €), dann Set 3 (1 ct, 20 ct,
  // 1 €, 20 €) – wie in den Golden-Tests der Entwicklung.
  setUp(GeldstadtSortieren.rundeZuruecksetzen);

  group('K5: Die acht Münz-Bilder sind ersetzt und laden fehlerfrei', () {
    test(
      'K5: muenze_c1 … muenze_e2 sind gültige PNGs, dekodieren fehlerfrei und '
      'tragen die Prüfsumme der freigegebenen Vorlage',
      () async {
        final befunde = <String>[];
        for (final eintrag in _muenzPruefsummen.entries) {
          final name = eintrag.key;
          final datei = File('${_projekt().path}/assets/images/$name.png');
          if (!datei.existsSync()) {
            befunde.add('assets/images/$name.png fehlt.');
            continue;
          }
          final bytes = datei.readAsBytesSync();

          // Gültiges PNG: Signatur, IHDR-Block an erster Stelle, IEND am Ende.
          if (bytes.length < 45 ||
              String.fromCharCodes(bytes.sublist(0, 8)) != _pngSignatur) {
            befunde.add('$name.png trägt nicht die PNG-Signatur.');
            continue;
          }
          if (String.fromCharCodes(bytes.sublist(12, 16)) != 'IHDR') {
            befunde.add('$name.png beginnt nicht mit dem IHDR-Block.');
            continue;
          }
          if (String.fromCharCodes(
                bytes.sublist(bytes.length - 8, bytes.length - 4),
              ) !=
              'IEND') {
            befunde.add('$name.png endet nicht mit dem IEND-Block.');
          }

          // Laden fehlerfrei: der Bilddekoder der Engine entziffert das Bild.
          final bild = await _dekodiere(bytes);
          if (bild == null) {
            befunde.add('$name.png lässt sich nicht dekodieren.');
            continue;
          }
          if (bild.width <= 0 || bild.height <= 0) {
            befunde.add('$name.png dekodiert mit ${bild.width}×${bild.height}.');
          }
          bild.dispose();

          // Ersetzt: byte-identisch zur freigegebenen Vorlage (Prüfsumme der
          // Vorlagen, Stand der Übernahme).
          final summe = sha256.convert(bytes).toString();
          if (summe != eintrag.value) {
            befunde.add(
              '$name.png hat die Prüfsumme $summe, erwartet ${eintrag.value} '
              '(freigegebene Vorlage) – ersetzt durch etwas anderes?',
            );
          }
        }

        expect(
          befunde,
          isEmpty,
          reason:
              'K5: Die acht Münz-Bilder muenze_c1 … muenze_e2 sind ersetzt und '
              'laden fehlerfrei:\n${befunde.join('\n')}',
        );
      },
    );

    testWidgets(
      'K5: Erster Start → Charakter → Spielwelt → Geldstadt → „Münzen sortieren“: '
      'in den drei Aufgaben-Sets (10 Jahre) liegen sechs der acht Münzen und alle drei '
      'Scheine – jedes Bild auf dem Bildschirm ist geladen und pixelgleich mit '
      'der neuen Datei; alle acht Münzen laden im Geldstück-Widget der App',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, aufloesungNormal.groesse);

        // Set 1 (5 ct, 50 ct, 2 €, 10 €, 20 €): der Weg eines Kindes mit zehn
        // Jahren (Stufe mit den meisten Geldstücken) bis zum Minispiel.
        await _geldstadtOeffnen(tester, alter: 10);
        await pumpeFuerGolden(tester);
        await _pruefeGeldBilder(
          tester,
          'Geldstadt, Set 1 (Zuordnen)',
          muenzen: {'muenze_c5', 'muenze_c50', 'muenze_e2'},
          scheine: {'schein_10', 'schein_20'},
        );

        // Set 2 (10 ct, 1 €, 5 €, 10 €, 20 €): Zurück-Kreis, dann wieder hinein.
        await _zurueckUndWiederOeffnen(tester);
        await _pruefeGeldBilder(
          tester,
          'Geldstadt, Set 2 (Zuordnen)',
          muenzen: {'muenze_c10', 'muenze_e1'},
          scheine: {'schein_5', 'schein_10', 'schein_20'},
        );
        await foto(tester, 'ap2-geldstadt-set2-zuordnen-quer_1920x1200');

        // Set 3 (20 ct, 50 ct, 1 €, 5 €, 20 €).
        await _zurueckUndWiederOeffnen(tester);
        await _pruefeGeldBilder(
          tester,
          'Geldstadt, Set 3 (Zuordnen)',
          muenzen: {'muenze_c20', 'muenze_c50', 'muenze_e1'},
          scheine: {'schein_5', 'schein_20'},
        );
        await foto(tester, 'ap2-geldstadt-set3-zuordnen-quer_1920x1200');

        // Kein Bild hat beim Laden einen Fehler gemeldet.
        waechter.pruefen();
        expect(
          waechter.gefunden.where((m) => m.contains('Unable to load asset')),
          isEmpty,
          reason:
              'K5: Kein Geldstück-Bild der Geldstadt meldet „Unable to load '
              'asset“ – alle neuen Münzen und Scheine laden fehlerfrei.',
        );

        // Alle acht Münzen im Geldstück-Widget der App (1 ct und 2 ct liegen in
        // keinem Aufgaben-Set der Geldstadt): geladen und pixelgleich mit der
        // Datei – in Spielgröße (84 dp wie im Minispiel).
        final messungen = await _muenzReiheZeigen(tester);
        for (final name in _muenzPruefsummen.keys) {
          final elemente = _geldBilderAufDemBildschirm(
            tester,
          )['assets/images/$name.png'];
          expect(
            elemente,
            isNotNull,
            reason: 'K5: $name wird im Geldstück-Widget der App gebaut.',
          );
          for (final element in elemente!) {
            expect(
              bildGeladen(element),
              isTrue,
              reason: 'K5: $name lädt im Geldstück-Widget fehlerfrei '
                  '(RenderImage hat ein Bild).',
            );
            expect(
              await _pixelGleichDatei(tester, element),
              isTrue,
              reason:
                  'K5: Das Bild auf dem Bildschirm ist pixelgleich mit der '
                  'neuen Datei $name.png dekodiert.',
            );
          }
        }
        await foto(
          tester,
          'ap2-muenzen-alle-acht-im-spiel-quer_1920x1200',
          wurzel: find.byType(_MuenzReihe),
          extraPump: false,
        );
        expect(
          messungen.length,
          8,
          reason: 'Acht Münzen für das Foto des Größenvergleichs (K8).',
        );
      },
    );
  });

  group('K6: Der Bildschirm, der Münzen zeigt, zeigt die neuen Euro-Münzen – '
      'Golden neu erzeugt', () {
    testWidgets(
      'K6: „Münzen sortieren“ öffnen → die Münzen auf dem Bildschirm sind die '
      'neuen Euro-Münzen → der Bildschirm ist pixelgleich mit dem neu erzeugten '
      'Golden minispiel_geldstadt_quer_1920x1200 → die Runde lässt sich mit den '
      'neuen Bildern bis zum Ergebnis spielen',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, aufloesungNormal.groesse);

        // Derselbe Ablauf wie der Golden-Test der Entwicklung
        // (test/ui/goldens_test.dart, „Golden Geldstadt — quer_1920x1200“).
        await minigameOeffnen(
          tester,
          ortKartenKey: const Key('ort_karte_geldstadt'),
          spielKartenKey: const Key('spiel_karte_geldstadt_sortieren'),
          spielScreenKey: const Key('spiel_screen_geldstadt_sortieren'),
        );
        await pumpeFuerGolden(tester);
        waechter.pruefen();

        // Die Münzen auf dem Bildschirm sind die neuen: 1 € und 2 € aus
        // Set 1, jede pixelgleich mit ihrer (per Prüfsumme neuen) Datei.
        await _pruefeGeldBilder(
          tester,
          'Geldstadt, Set 1 (Zuordnen)',
          muenzen: {'muenze_e1', 'muenze_e2'},
          scheine: {'schein_5'},
        );
        for (final name in const ['muenze_e1', 'muenze_e2']) {
          expect(
            _pruefsumme('assets/images/$name.png'),
            _muenzPruefsummen[name],
            reason:
                'K6: $name.png auf dem Bildschirm ist die neue Euro-Münze '
                '(Prüfsumme der freigegebenen Vorlage).',
          );
        }

        // Das zugehörige Golden ist mit den neuen Bildern neu erzeugt: Der
        // aktuelle Bildschirm – mit den neuen Münzen – ist pixelgleich mit
        // der committeten Datei. Wäre das Golden noch das alte, würde der
        // Vergleich an den Münzflächen rot.
        await _pruefeGleichGolden(
          tester,
          find.byKey(const Key('spiel_screen_geldstadt_sortieren')),
          'minispiel_geldstadt_quer_1920x1200.png',
        );
        await foto(tester, 'ap2-geldstadt-zuordnen-quer_1920x1200');

        // Spielen mit den neuen Bildern: jedes Stück in seine Kiste.
        for (final key in boxenMitPraefix('geldstueck')) {
          final cent = key.substring('geldstueck_'.length);
          await ziehe(
            tester,
            find.byKey(Key(key)),
            find.byKey(Key('kiste_$cent')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
        }
        expect(
          find.byKey(const Key('phase_sortieren')),
          findsOneWidget,
          reason:
              'K6: Mit den neuen Bildern lässt sich die Zuordnung spielen – '
              'alle Stücke liegen in ihren Kisten, die Sortier-Phase beginnt.',
        );
        await pumpeFuerGolden(tester);
        await _pruefeGeldBilder(
          tester,
          'Geldstadt, Set 1 (Sortieren)',
          muenzen: {'muenze_e1', 'muenze_e2'},
          scheine: {'schein_5'},
        );
        await foto(tester, 'ap2-geldstadt-sortieren-quer_1920x1200');

        // Phase 2: ins Regal, nach Wert.
        for (final (i, cent) in const [100, 200, 500].indexed) {
          await ziehe(
            tester,
            find.byKey(Key('muenze-$cent')),
            find.byKey(Key('fach_$i')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
        }
        expect(
          find.byKey(const Key('ergebnis-dialog')),
          findsOneWidget,
          reason:
              'K6: Die Runde „Münzen sortieren“ ist mit den neuen Bildern bis '
              'zum Ergebnis spielbar.',
        );
        await foto(tester, 'ap2-geldstadt-ergebnis-quer_1920x1200');
      },
    );
  });

  group('K7: Die Geldschein-Bilder sind das freigegebene '
      'Spielgeld', () {
    test(
      'K7: schein_5, schein_10 und schein_20 – genau diese drei – tragen ihre '
      'Prüfsumme und laden weiterhin fehlerfrei',
      () async {
        final ordner = Directory('${_projekt().path}/assets/images');
        final scheine =
            ordner
                .listSync()
                .whereType<File>()
                .map((f) => f.uri.pathSegments.last)
                .where(RegExp(r'^schein_.*\.png$').hasMatch)
                .toList()
              ..sort();
        expect(
          scheine,
          ['schein_10.png', 'schein_20.png', 'schein_5.png'],
          reason:
              'K7: Unter assets/images/ liegen genau die drei Geldschein-'
              'Spielgeld-Bilder – kein Schein kam hinzu oder '
              'verschwand (gefunden: ${scheine.join(', ')}).',
        );

        final befunde = <String>[];
        for (final eintrag in _scheinPruefsummen.entries) {
          final bytes = File(
            '${_projekt().path}/assets/images/${eintrag.key}.png',
          ).readAsBytesSync();
          final summe = sha256.convert(bytes).toString();
          if (summe != eintrag.value) {
            befunde.add(
              '${eintrag.key}.png hat die Prüfsumme $summe, erwartet '
              '${eintrag.value} (Spielgeld) – der Auftrag tauscht '
              'nur die Münzen.',
            );
          }
          final bild = await _dekodiere(bytes);
          if (bild == null) {
            befunde.add('${eintrag.key}.png lässt sich nicht dekodieren.');
          } else {
            bild.dispose();
          }
        }
        expect(
          befunde,
          isEmpty,
          reason:
              'K7: Die Geldschein-Bilder unter assets/images/ sind das '
              'freigegebene Spielgeld:\n${befunde.join('\n')}',
        );
      },
    );
  });
}

// ---------------------------------------------------------------------------
// Abläufe
// ---------------------------------------------------------------------------

/// Der Weg eines Kindes bis „Münzen sortieren“: App öffnen, Charakter
/// gestalten, Rakete starten, Geldstadt-Kachel, Auswahl-Karte.
Future<void> _geldstadtOeffnen(WidgetTester tester, {int alter = 7}) => minigameOeffnen(
  tester,
  alter: alter,
  ortKartenKey: const Key('ort_karte_geldstadt'),
  spielKartenKey: const Key('spiel_karte_geldstadt_sortieren'),
  spielScreenKey: const Key('spiel_screen_geldstadt_sortieren'),
);

/// Zurück-Kreis des Minispiels (zurück in den Ort Geldstadt), dann die
/// Auswahl-Karte erneut – das nächste Aufgaben-Set steht.
Future<void> _zurueckUndWiederOeffnen(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('spiel_zurueck_button')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('ort_screen_geldstadt')),
    findsOneWidget,
    reason: 'Der Zurück-Kreis führt aus dem Minispiel in den Ort zurück.',
  );
  await tester.tap(find.byKey(const Key('spiel_karte_geldstadt_sortieren')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('spiel_screen_geldstadt_sortieren')),
    findsOneWidget,
    reason: 'Die Auswahl-Karte öffnet die nächste Runde „Münzen sortieren“.',
  );
  await pumpeFuerGolden(tester);
}

/// Zeigt alle acht Münzen im Geldstück-Widget der App (Spielgröße 84 dp) mit
/// Millimetern – das Foto für den Vergleich des Owners (K8) – und liefert die
/// gemessenen Durchmesser der Dateien (Dateiname → Messung).
Future<Map<String, _MuenzMessung>> _muenzReiheZeigen(
  WidgetTester tester,
) async {
  final messungen = (await tester.runAsync(() async {
    final result = <String, _MuenzMessung>{};
    for (final name in _muenzPruefsummen.keys) {
      final bytes = File(
        '${_projekt().path}/assets/images/$name.png',
      ).readAsBytesSync();
      final codec = await ui.instantiateImageCodec(bytes);
      final bild = (await codec.getNextFrame()).image;
      final rgba = await bild.toByteData(format: ui.ImageByteFormat.rawRgba);
      final pixel = rgba!.buffer.asUint8List();
      final breite = bild.width;
      final hoehe = bild.height;
      // Durchmesser: Breite der deckenden Pixel (Alpha ≥ 128) in der Mittelzeile.
      final zeile = hoehe ~/ 2;
      var links = 0, rechts = breite - 1;
      while (links < breite && pixel[(zeile * breite + links) * 4 + 3] < 128) {
        links++;
      }
      while (rechts > 0 && pixel[(zeile * breite + rechts) * 4 + 3] < 128) {
        rechts--;
      }
      result[name] = _MuenzMessung(
        seite: breite,
        durchmesser: rechts - links + 1,
      );
      bild.dispose();
      codec.dispose();
    }
    return result;
  }))!;
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Poppins', brightness: Brightness.dark),
      home: Scaffold(
        backgroundColor: AppColors.hintergrund,
        body: _MuenzReihe(messungen: messungen),
      ),
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await pumpeFuerGolden(tester);
  return messungen;
}

/// Bildschirmfoto nach `build/abnahme-bilder/` – kein Prüfkriterium, ein
/// misslungenes Foto lässt keinen Test scheitern. Standard: die ganze App
/// ([wurzel] `null`), sonst der Bereich des Finders.
Future<void> foto(
  WidgetTester tester,
  String name, {
  Finder? wurzel,
  bool extraPump = true,
}) async {
  try {
    if (wurzel == null) {
      await fotografieren(tester, name);
      return;
    }
    if (extraPump) await pumpeFuerGolden(tester);
    await expectLater(
      wurzel,
      matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
    );
  } catch (fehler) {
    printOnFailure('Bildschirmfoto „$name“ nicht entstanden: $fehler');
  }
}

// ---------------------------------------------------------------------------
// Prüfung der Geldstück-Bilder auf dem Bildschirm
// ---------------------------------------------------------------------------

/// Alle sichtbaren `Image`-Elemente, die eine Münz- oder Scheindatei zeigen:
/// Asset-Pfad → Elemente.
Map<String, List<Element>> _geldBilderAufDemBildschirm(WidgetTester tester) {
  final treffer = <String, List<Element>>{};
  for (final element in find.byType(Image).evaluate()) {
    final pfad = assetPfadVon(element);
    if (_muenzPfad.hasMatch(pfad) || _scheinPfad.hasMatch(pfad)) {
      treffer.putIfAbsent(pfad, () => []).add(element);
    }
  }
  return treffer;
}

String _dateiName(String pfad) =>
    pfad.split('/').last.replaceAll('.png', '');

/// Prüft, dass auf dem Bildschirm mindestens die Münzen [muenzen] und Scheine
/// [scheine] des Aufgaben-Sets liegen (Dateinamen ohne Endung – die Anleitungs-
/// Demo zeigt feste Münzen dazu) und jedes Geldstück-Bild auf dem Bildschirm
/// geladen und pixelgleich mit seiner Datei dekodiert ist.
Future<void> _pruefeGeldBilder(
  WidgetTester tester,
  String wo, {
  required Set<String> muenzen,
  required Set<String> scheine,
}) async {
  final bilder = _geldBilderAufDemBildschirm(tester);
  final gefundeneMuenzen = bilder.keys
      .where(_muenzPfad.hasMatch)
      .map(_dateiName)
      .toSet();
  final gefundeneScheine = bilder.keys
      .where(_scheinPfad.hasMatch)
      .map(_dateiName)
      .toSet();
  expect(
    gefundeneMuenzen.containsAll(muenzen),
    isTrue,
    reason:
        '$wo: Auf dem Bildschirm liegen die Münzen ${muenzen.join(', ')} '
        '(gefunden: ${gefundeneMuenzen.join(', ')}).',
  );
  expect(
    gefundeneScheine.containsAll(scheine),
    isTrue,
    reason:
        '$wo: Auf dem Bildschirm liegen die Scheine ${scheine.join(', ')} '
        '(gefunden: ${gefundeneScheine.join(', ')}).',
  );
  for (final eintrag in bilder.entries) {
    for (final element in eintrag.value) {
      expect(
        bildGeladen(element),
        isTrue,
        reason: '$wo: ${eintrag.key} ist geladen (kein leeres Bildfeld).',
      );
      expect(
        await _pixelGleichDatei(tester, element),
        isTrue,
        reason:
            '$wo: Das Bild ${eintrag.key} auf dem Bildschirm ist pixelgleich '
            'mit der Datei im Projekt dekodiert.',
      );
    }
  }
}

/// Ist das Bild, das [element] gerade zeigt, pixelgleich mit der Datei, auf
/// die sein Asset-Pfad zeigt (gleiche Maße, gleiche RGBA-Pixel)?
Future<bool> _pixelGleichDatei(WidgetTester tester, Element element) async {
  final roh = _renderImage(element);
  final bild = roh?.image;
  if (bild == null) return false;
  final pfad = assetPfadVon(element);
  final gleich = await tester.runAsync(() async {
    final codec = await ui.instantiateImageCodec(
      File('${_projekt().path}/$pfad').readAsBytesSync(),
    );
    final dateiBild = (await codec.getNextFrame()).image;
    final a = await bild.toByteData(format: ui.ImageByteFormat.rawRgba);
    final b = await dateiBild.toByteData(format: ui.ImageByteFormat.rawRgba);
    final ok =
        bild.width == dateiBild.width &&
        bild.height == dateiBild.height &&
        _bytesGleich(a!.buffer.asUint8List(), b!.buffer.asUint8List());
    codec.dispose();
    dateiBild.dispose();
    return ok;
  });
  return gleich ?? false;
}

/// Das `RenderImage` unter dem `Image`-Element [element] – oder `null`.
RenderImage? _renderImage(Element element) {
  RenderImage? gefunden;
  void suche(Element e) {
    e.visitChildren((c) {
      if (c.widget is RawImage) {
        gefunden = c.renderObject as RenderImage?;
      } else {
        suche(c);
      }
    });
  }

  suche(element);
  return gefunden;
}

// ---------------------------------------------------------------------------
// Golden-Vergleich ohne zweite Golden-Referenz
// ---------------------------------------------------------------------------

/// Der Bereich von [finder] ist pixelgleich mit dem committeten Golden
/// [goldenName] in `test/ui/goldens` – derselbe Vergleich, den
/// `matchesGoldenFile` fährt (`GoldenFileComparator`), nur ohne eine zweite
/// Golden-Referenz in der Abnahme-Suite (jede Golden-Datei bleibt an genau
/// einer Stelle).
Future<void> _pruefeGleichGolden(
  WidgetTester tester,
  Finder finder,
  String goldenName,
) async {
  final goldenDatei = File('${_projekt().path}/test/ui/goldens/$goldenName');
  expect(
    goldenDatei.existsSync(),
    isTrue,
    reason: 'Das Golden $goldenName liegt in der Golden-Suite '
        '(test/ui/goldens).',
  );
  final (breite: b, hoehe: h) = _pngGroesse(goldenDatei);
  expect(
    (b, h),
    (aufloesungNormal.groesse.width.toInt(), aufloesungNormal.groesse.height.toInt()),
    reason:
        'Das Golden $goldenName ist in der Auflösung der Zielgeräte erzeugt '
        '(1920×1200, devicePixelRatio 1) – gefunden $b×$h Pixel.',
  );

  final element = tester.element(finder);
  final png = await tester.runAsync(() async {
    final bild = await captureImage(element);
    final bytes = await bild.toByteData(format: ui.ImageByteFormat.png);
    bild.dispose();
    return bytes!.buffer.asUint8List();
  });
  final golden = goldenDatei.readAsBytesSync();
  final vergleich = await tester.runAsync(
    () => GoldenFileComparator.compareLists(png!, golden),
  );
  final bestanden = vergleich!.passed;
  final diff = vergleich.diffPercent;
  vergleich.dispose();
  expect(
    bestanden,
    isTrue,
    reason:
        'K6: Der Bildschirm mit den neuen Euro-Münzen ist pixelgleich mit dem '
        'neu erzeugten Golden $goldenName – Abweichung '
        '${diff.toStringAsFixed(3)} % der Pixel (Golden nicht neu erzeugt '
        'oder die Münzen auf dem Bildschirm sind nicht die neuen).',
  );
}

/// Maße eines PNG aus dem IHDR-Block (Breite und Höhe, je 4 Byte big endian).
({int breite, int hoehe}) _pngGroesse(File datei) {
  final bytes = datei.readAsBytesSync();
  expect(
    String.fromCharCodes(bytes.sublist(0, 8)),
    _pngSignatur,
    reason: '${datei.path} ist eine PNG-Datei.',
  );
  final kopf = ByteData.sublistView(bytes);
  return (breite: kopf.getUint32(16), hoehe: kopf.getUint32(20));
}

// ---------------------------------------------------------------------------
// Dateien
// ---------------------------------------------------------------------------

/// PNG-Signatur (8 Bytes).
const String _pngSignatur = '\x89PNG\r\n\x1a\n';

/// Die acht Münz-Bilder der App und die SHA-256 ihrer freigegebenen Vorlagen
/// (Stand der Übernahme; der Vorlagenordner selbst ist seit AP4 entfernt).
const Map<String, String> _muenzPruefsummen = {
  'muenze_c1': 'c947b05ded1cdd1dc1ee3e246263a966541068861bc6583c681a55daf5817f26',
  'muenze_c2': '8303d20630ff42a6387f5a1e2a8a403e8797c625648cb756ea5e6cdfd5a3706d',
  'muenze_c5': '9338a3ce67cc10e2cae6ed2491455e57a0c91c30b560368ec2c70f65db761886',
  'muenze_c10': 'c6e154e8b8efbf61ce203248b34dbf0ff58650dedf57472cf61616aaec3bf815',
  'muenze_c20': 'b924d60f85881bf421093c0dbebc1238d954c9a76fb1006807e4d7b45a446896',
  'muenze_c50': '9e2197124bdc8529458b43225503d0c7ad3ddaa9507431a6a87aab9d05cc90fb',
  'muenze_e1': 'd64ecad63f5296913a3f0854b1c1cc426e6021dde5711452c5045f0cb4bcfe74',
  'muenze_e2': '56fe4737735f911ab9b633ebbb8541b782a310fd4a9b5d945a881ce934c7da0c',
};

/// Die drei Geldschein-Bilder und ihre SHA-256: das Spielgeld aus
/// `docs/design/quellen/geld.py` (28.12.2026). Der Auftrag tauscht nur die
/// Münzen – diese Prüfsummen ändern sich nur mit neuem Spielgeld.
const Map<String, String> _scheinPruefsummen = {
  'schein_5': '00af6201d4e93d7e8410852859d160630daee319b4609f68227c5f20951ce363',
  'schein_10': '0452a783ef4a7eb16d36dcdcf2147d46431d86cc744bc9e3dd42eaaab02328e2',
  'schein_20': 'e963eb71b598a936999d70b847d4e76c635c47ac40c4a5f10bd4ffbd4e55c8f9',
};

/// Asset-Pfad einer der acht Münzen.
final RegExp _muenzPfad = RegExp(
  r'^assets/images/muenze_(c1|c2|c5|c10|c20|c50|e1|e2)\.png$',
);

/// Asset-Pfad eines Geldscheins.
final RegExp _scheinPfad = RegExp(r'^assets/images/schein_(5|10|20)\.png$');

/// SHA-256 der Datei [pfad] (projektrelativ).
String _pruefsumme(String pfad) =>
    sha256.convert(File('${_projekt().path}/$pfad').readAsBytesSync()).toString();

/// Dekodiert [bytes] mit dem Bilddekoder der Engine – `null`, wenn er das
/// Bild nicht entziffern kann.
Future<ui.Image?> _dekodiere(Uint8List bytes) async {
  try {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  } catch (_) {
    return null;
  }
}

bool _bytesGleich(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Projektverzeichnis (mit `pubspec.yaml`), von `flutter test` aus nach oben
/// gesucht.
Directory _projekt() {
  var verzeichnis = Directory.current.absolute;
  while (true) {
    if (File('${verzeichnis.path}/pubspec.yaml').existsSync()) {
      return verzeichnis;
    }
    final eltern = verzeichnis.parent;
    if (eltern.path == verzeichnis.path) {
      fail(
        'Kein Projektverzeichnis mit pubspec.yaml oberhalb von '
        '${Directory.current.path} gefunden.',
      );
    }
    verzeichnis = eltern;
  }
}

// ---------------------------------------------------------------------------
// Foto: alle acht Münzen im Geldstück-Widget der App
// ---------------------------------------------------------------------------

/// Messung einer Münz-Datei: Kantenlänge und Durchmesser der deckenden Pixel.
class _MuenzMessung {
  const _MuenzMessung({required this.seite, required this.durchmesser});

  /// Kantenlänge der Datei in Pixeln.
  final int seite;

  /// Breite der deckenden Pixel (Alpha ≥ 128) in der Mittelzeile.
  final int durchmesser;
}

/// Alle acht Euro-Münzen im `GeldStueckWidget` der App (84 dp wie im
/// Minispiel) untereinander mit Wert, echtem Durchmesser und der Größe, die
/// die Münze im Spiel hat – die Vorschau für den Vergleich des Owners mit
/// `V_muenzen.png` (K8).
class _MuenzReihe extends StatelessWidget {
  const _MuenzReihe({required this.messungen});

  /// Messungen je Dateiname (z. B. `muenze_c1`).
  final Map<String, _MuenzMessung> messungen;

  /// Werte in Cent mit Dateiname, echttem Durchmesser und Kürzel.
  static const List<({int cent, String datei, double mm, String kurz})> _werte = [
    (cent: 1, datei: 'muenze_c1', mm: 16.25, kurz: '1 ct'),
    (cent: 2, datei: 'muenze_c2', mm: 18.75, kurz: '2 ct'),
    (cent: 5, datei: 'muenze_c5', mm: 21.25, kurz: '5 ct'),
    (cent: 10, datei: 'muenze_c10', mm: 19.75, kurz: '10 ct'),
    (cent: 20, datei: 'muenze_c20', mm: 22.25, kurz: '20 ct'),
    (cent: 50, datei: 'muenze_c50', mm: 24.25, kurz: '50 ct'),
    (cent: 100, datei: 'muenze_e1', mm: 23.25, kurz: '1 €'),
    (cent: 200, datei: 'muenze_e2', mm: 25.75, kurz: '2 €'),
  ];

  /// Spielgröße der Münzen im Minispiel (dp).
  static const double _spielgroesse = 84;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Alle acht Euro-Münzen – GeldStueckWidget der App, Spielgröße '
            '84 dp (AP2, Issue „Neue Bilder übernehmen“)',
            style: AppText.titel,
          ),
          const SizedBox(height: 8),
          Text(
            'Die Bilder sind unverändert übernommen; die Größe je Münze '
            'rechnet das Widget wie bisher aus dem echten Durchmesser. '
            'Vergleich mit dem Vorschaubild V_muenzen.png (K8) – kein '
            'Prüfkriterium.',
            style: AppText.fliess,
          ),
          const SizedBox(height: 32),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final wert in _werte) ...[
                _Spalte(
                  cent: wert.cent,
                  kurz: wert.kurz,
                  mm: wert.mm,
                  imSpiel: _imSpiel(wert),
                ),
                const SizedBox(width: 32),
              ],
            ],
          ),
        ],
      ),
    );
  }

  /// Durchmesser der Münze [wert] auf dem Bildschirm (dp): Die Box des
  /// Widgets ist `84 · (mm·5,2+12)/(25,75·5,2+12)` groß, die Münze füllt
  /// davon den gemessenen Anteil der Datei aus.
  double _imSpiel(({int cent, String datei, double mm, String kurz}) wert) {
    const gross = 25.75 * 5.2 + 12;
    final anteil = (wert.mm * 5.2 + 12) / gross;
    final messung = messungen[wert.datei];
    final fuellung = messung == null ? 1.0 : messung.durchmesser / messung.seite;
    return _spielgroesse * anteil * fuellung;
  }
}

class _Spalte extends StatelessWidget {
  const _Spalte({
    required this.cent,
    required this.kurz,
    required this.mm,
    required this.imSpiel,
  });

  final int cent;
  final String kurz;
  final double mm;

  /// Durchmesser auf dem Bildschirm in dp.
  final double imSpiel;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 96,
            child: Center(
              child: GeldStueckWidget(cent: cent, groesse: _MuenzReihe._spielgroesse),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${Geld.wertzahl(cent)} ${Geld.einheit(cent)}',
            style: AppText.karte,
            textAlign: TextAlign.center,
          ),
          Text(
            'echt ${_mmText(mm)} mm',
            style: AppText.hinweis,
            textAlign: TextAlign.center,
          ),
          Text(
            'im Spiel Ø ${imSpiel.toStringAsFixed(0)} dp',
            style: AppText.hinweis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  static String _mmText(double mm) =>
      mm.toStringAsFixed(2).replaceAll('.', ',');
}
