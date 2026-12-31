// Sammel-Testdatei – entstanden aus diesen Dateien (je eine
// Funktion `gruppe*`, aufgerufen aus `main()`):
//  - asset_sound_test.dart
//  - assets_gebuendelt_test.dart
//  - companion_test.dart
//  - datei_persistenz_test.dart
//  - kosmo_audio_test.dart
//  - levelup_feier_test.dart
//  - levelup_feier_animation_test.dart
//  - services_fakes_test.dart
//  - tts_speech_test.dart
//  - app_navigation_test.dart
// Dazu direkt hier entstanden: gruppeVollbild (Issue „Statusleiste und
// Benachrichtigungen bleiben im Spiel sichtbar“, AP1 und AP2).
//
// Grund: `flutter test` kompiliert jede Testdatei einzeln (rund 10 s je
// Datei auf einem 2-Kern-Runner, seriell); wenige Dateien halten die
// Suite unter der Zeitgrenze der Werks-Prüfung. Testnamen und -inhalt
// sind unverändert.

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/core/services/asset_sound.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'dart:convert';
import 'dart:io';
import 'package:muenzrakete/ui/theme.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import '../ui/helpers/ui_checks.dart' show alsAufloesung, zeilenAnfaenge, zeilenVon;
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/dateisystem.dart';
import 'package:muenzrakete/core/services/kosmo_audio_index.g.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/ui/widgets/levelup_feier.dart';
import 'package:muenzrakete/ui/widgets/feier_layout.dart';
import '../helfer/pruefgroessen.dart';
import '../helfer/alters_abfrage.dart';
import '../helfer/symbol_finder.dart' show bildOhneSymbol;
import 'package:muenzrakete/core/fortschritt/freischaltung_regeln.dart';
import 'package:muenzrakete/core/rakete/raketen_regeln.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/core/services/tts_speech.dart';
import 'package:muenzrakete/core/services/vollbild.dart';
import 'package:muenzrakete/core/registry/minigame_registry.dart';
import 'package:muenzrakete/core/registry/place_registry.dart';
import 'package:muenzrakete/core/money/money.dart';
import 'package:muenzrakete/ui/routes.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';
import 'package:muenzrakete/main.dart' as app;
import '../abnahme/sentry_kit.dart' show geraetNachbilden;

/// Prüft die Sound-Assets: Jeder SoundEffekt zeigt auf eine eigene WAV-Datei,
/// die als Asset registriert und in der APK enthalten ist (Anforderung 15:
/// alle Medien liegen komplett in der APK – offline).

void gruppeAssetSound() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('jeder Effekt hat eine eigene WAV-Datei', () {
    const effekte = SoundEffekt.values;
    expect(effekte.length, AssetSoundService.dateien.length,
        reason: 'Jeder Effekt braucht eine Datei.');

    final pfade = <String>{};
    for (final effekt in effekte) {
      final pfad = AssetSoundService.dateien[effekt];
      expect(pfad, isNotNull, reason: '$effekt hat keinen Pfad.');
      expect(pfad!.endsWith('.wav'), isTrue, reason: '$effekt muss WAV sein.');
      expect(pfad.startsWith('sounds/'), isTrue);
      pfade.add(pfad);
    }
    expect(pfade.length, effekte.length,
        reason: 'Jede Effekt-Datei ist eindeutig.');
  });

  test('alle Sound-Dateien liegen als Assets in der APK', () async {
    for (final pfad in AssetSoundService.dateien.values) {
      final daten = await rootBundle.load('assets/$pfad');
      expect(daten.lengthInBytes, greaterThan(100),
          reason: 'assets/$pfad fehlt oder ist leer.');
      // WAV-Dateien beginnen mit „RIFF“.
      final kopf = daten.buffer.asUint8List(daten.offsetInBytes, 4);
      expect(String.fromCharCodes(kopf), 'RIFF',
          reason: 'assets/$pfad ist keine WAV-Datei.');
    }
  });
}


/// Gebündelte Grafiken und Schriften (UI-Überholung 2, Kriterium 4): Alle
/// Dateien unter `assets/` stehen in `pubspec.yaml`, lassen sich über den
/// Asset-Bundle laden und haben ein gültiges Dateiformat; Poppins ist die
/// Schrift, mit der Text wirklich gerendert wird (kein Fallback).
///
/// Die Schriften lädt `test/flutter_test_config.dart` vor jedem Test – hier
/// wird nur geprüft, was im Bundle ankommt.

void gruppeAssetsGebuendelt() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Gebündelte Assets (UI-Überholung 2, Kriterium 4)', () {
    test('Jede Datei unter assets/ steht im Asset-Manifest (pubspec.yaml)',
        () async {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final gebuendelt = manifest.listAssets().toSet();
      final dateien = Directory('assets')
          .listSync(recursive: true)
          .whereType<File>()
          .map((f) => f.path.replaceAll('\\', '/'))
          .toSet();
      expect(dateien, isNotEmpty, reason: 'Das Repo enthält Assets.');
      final fehlt = dateien.where((d) => !gebuendelt.contains(d)).toList()
        ..sort();
      expect(
        fehlt,
        isEmpty,
        reason: 'Diese Dateien liegen im Repo, sind aber nicht gebündelt '
            '(fehlender Eintrag in pubspec.yaml): $fehlt.',
      );
    });

    test('Jedes gebündelte Asset lädt und hat das Dateiformat seiner Endung',
        () async {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final assets = manifest
          .listAssets()
          .where((a) => a.startsWith('assets/'))
          .toList()
        ..sort();
      expect(assets, isNotEmpty, reason: 'Grafiken, Sounds und Schriften.');
      for (final asset in assets) {
        final daten = await rootBundle.load(asset);
        final bytes = daten.buffer
            .asUint8List(daten.offsetInBytes, daten.lengthInBytes);
        expect(bytes, isNotEmpty, reason: '$asset ist leer.');
        expect(
          _formatPasst(asset, bytes),
          isTrue,
          reason: '$asset trägt eine Endung, passt aber nicht zu diesem '
              'Dateiformat (kaputte oder umbenannte Datei).',
        );
      }
    });

    test('Poppins ist mit 400, 500 und 700 gebündelt', () async {
      final fontManifest = await rootBundle.loadStructuredData(
        'FontManifest.json',
        (roh) async => json.decode(roh) as List<dynamic>,
      );
      final familien = fontManifest.cast<Map<String, dynamic>>();
      final poppins = familien.where((f) => f['family'] == 'Poppins').toList();
      expect(
        poppins,
        hasLength(1),
        reason: 'Genau eine Poppins-Familie im Font-Manifest.',
      );
      final schnitte =
          (poppins.single['fonts'] as List).cast<Map<String, dynamic>>();
      final gewichte = {
        for (final schnitt in schnitte) schnitt['weight']: schnitt['asset'],
      };
      expect(gewichte.keys.toSet(), {400, 500, 700});
      for (final asset in gewichte.values) {
        final daten = await rootBundle.load(asset! as String);
        expect(daten.lengthInBytes, greaterThan(1000),
            reason: '$asset ist als Schriftdatei gebündelt.');
      }
    });

    test('Text in AppText rendert proportional in Poppins (kein Fallback)',
        () {
      double breite(String text) => (TextPainter(
            text: TextSpan(text: text, style: AppText.fliess),
            textDirection: TextDirection.ltr,
          )..layout())
              .width;

      // Die Ersatzschrift des Test-Runners setzt jedes Zeichen als
      // Quadrat – „iiii“ und „MMMM“ wären gleich breit. Poppins ist
      // proportional: „MMMM“ ist deutlich breiter.
      final verhaeltnis = breite('MMMM') / breite('iiii');
      expect(
        verhaeltnis,
        greaterThan(2.0),
        reason: 'Poppins muss geladen sein (Verhältnis MMMM/iiii = '
            '$verhaeltnis); 1,0 hieße Ersatzschrift statt Poppins.',
      );
    });

    test('Theme und Typografie-Skala nennen Poppins', () {
      expect(AppText.fontFamily, 'Poppins');
      const stile = [
        AppText.display,
        AppText.titel,
        AppText.karte,
        AppText.fliess,
        AppText.fliessFett,
        AppText.hinweis,
      ];
      for (final stil in stile) {
        expect(stil.fontFamily, 'Poppins', reason: 'Jede AppText-Stufe.');
      }
      expect(
        buildAppTheme().textTheme.bodyMedium?.fontFamily,
        'Poppins',
        reason: 'Das zentrale Theme setzt Poppins als Schrift.',
      );
    });
  });

  group('Gebündelte Grafiken ohne verwaiste Scheine (Issue „Spielstand sicher '
      'speichern …“, AP8, AK16)', () {
    // Die App fordert die Geldstück-Grafiken nicht namentlich an, sondern
    // setzt den Pfad aus dem Cent-Wert zusammen (`GeldStueckWidget`). Darum
    // steht das Widget am Anfang: Es liefert die Dateien, die die App
    // wirklich lädt – nur dafür liegen Scheine im Projekt.
    Future<Set<String>> angeforderteGeldstuecke(WidgetTester tester) async {
      final pfade = <String>{};
      for (final cent in [...Geld.muenzwerte, ...Geld.scheinwerte]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(child: GeldStueckWidget(cent: cent)),
            ),
          ),
        );
        final bild = tester.widget<Image>(find.byType(Image));
        pfade.add((bild.image as AssetImage).assetName);
      }
      return pfade;
    }

    testWidgets(
      'Jedes Geldstück des Spiels zeigt eine Grafik, die im Projekt liegt '
      '– und mehr Scheine liegen dort nicht (AK16)',
      (tester) async {
        final angefordert = await angeforderteGeldstuecke(tester);
        expect(
          angefordert,
          hasLength(Geld.muenzwerte.length + Geld.scheinwerte.length),
          reason: 'Jedes Geldstück hat seine eigene Grafikdatei.',
        );
        for (final pfad in angefordert) {
          expect(
            File(pfad).existsSync(),
            isTrue,
            reason:
                '$pfad wird von der App angefordert und muss im '
                'Projekt liegen (alle benötigten Grafiken bleiben da).',
          );
        }

        final scheineImProjekt = Directory('assets/images')
            .listSync()
            .whereType<File>()
            .map((f) => f.path.replaceAll('\\', '/'))
            .where((p) => p.startsWith('assets/images/schein_'))
            .toSet();
        final angeforderteScheine = angefordert
            .where((p) => p.startsWith('assets/images/schein_'))
            .toSet();
        expect(
          scheineImProjekt,
          angeforderteScheine,
          reason:
              'Im Projekt liegen genau die Schein-Grafiken, die das '
              'Spiel anfordert (${Geld.scheinwerte} Cent) – keine '
              'verwaisten (50, 100, 200 €).',
        );
      },
    );

    test(
      'Die ungenutzten Scheine 50, 100 und 200 € sind aus dem Projekt '
      'entfernt, und pubspec.yaml bündelt weiter den ganzen Ordner (AK16)',
      () {
        // Das Bündel folgt dem Ordner-Eintrag `assets/images/` in
        // pubspec.yaml – liegt eine Datei nicht mehr im Projekt, wird sie
        // auch nicht mehr gebündelt. (Ein bereits vorhandenes Bau-Verzeichnis
        // kann noch eine alte Kopie führen; das betrifft nur den lokalen
        // Inkrement-Bau, nicht das Projekt.)
        final pubspec = File('pubspec.yaml').readAsStringSync();
        const entfernt = ['schein_50.png', 'schein_100.png', 'schein_200.png'];
        for (final name in entfernt) {
          expect(
            File('assets/images/$name').existsSync(),
            isFalse,
            reason:
                'assets/images/$name ist aus dem Projekt entfernt '
                '(das Spiel kennt nur 5, 10 und 20 €).',
          );
          expect(
            pubspec,
            isNot(contains(name)),
            reason: 'pubspec.yaml nennt $name nicht.',
          );
        }
        expect(
          pubspec,
          contains('- assets/images/'),
          reason: 'Die übrigen Grafiken des Ordners sind weiter gebündelt.',
        );
      },
    );

    test(
      'Der Symbol-Ordner bleibt: Jede Grafik unter assets/images/symbole/ '
      'gehört zu einem Symbol der App (AK16: „sofern nirgends verwendet“)',
      () async {
        final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
        final gebuendelt = manifest.listAssets().toSet();
        final dateien = Directory('assets/images/symbole')
            .listSync()
            .whereType<File>()
            .map((f) => f.path.replaceAll('\\', '/'))
            .toSet();
        final symbole = Symbol.values.map((s) => s.assetName).toSet();
        expect(dateien, isNotEmpty, reason: 'Der Ordner existiert weiter.');
        expect(
          dateien,
          symbole,
          reason:
              'Die 26 Symbole sind über SymbolBild überall im Einsatz '
              '(zurück, Stern, Vorlesen …) – der Ordner wird gebraucht und '
              'enthält keine verwaiste Datei.',
        );
        for (final pfad in symbole) {
          expect(gebuendelt, contains(pfad), reason: '$pfad ist gebündelt.');
        }
      },
    );
  });
}

/// Passt der Dateianfang zur Endung des [pfad]s?
bool _formatPasst(String pfad, List<int> bytes) {
  bool beginnt(List<int> magie) {
    if (bytes.length < magie.length) return false;
    for (var i = 0; i < magie.length; i++) {
      if (bytes[i] != magie[i]) return false;
    }
    return true;
  }

  if (pfad.endsWith('.png')) return beginnt(const [0x89, 0x50, 0x4E, 0x47]);
  if (pfad.endsWith('.ttf')) return beginnt(const [0x00, 0x01, 0x00, 0x00]);
  if (pfad.endsWith('.otf')) return beginnt('OTTO'.codeUnits);
  if (pfad.endsWith('.wav')) return beginnt('RIFF'.codeUnits);
  if (pfad.endsWith('.mp3')) {
    // Entweder ID3-Tag oder direkt ein MPEG-Frame (Sync-Bits).
    return beginnt('ID3'.codeUnits) || (bytes.isNotEmpty && bytes[0] == 0xFF);
  }
  return true;
}


void gruppeCompanion() {
  // Hülle, damit der Companion wie in der App gebaut wird.
  Widget baue(Companion companion) =>
      MaterialApp(home: Scaffold(body: Center(child: companion)));

  testWidgets(
    'Kosmo zeigt den Hinweistext und liest ihn automatisch vor (AK11)',
    (tester) async {
      final sprache = FakeSpeechService();
      await tester.pumpWidget(
        baue(Companion(text: 'Hallo! Ich bin Kosmo.', sprache: sprache)),
      );
      await tester.pump();

      expect(find.byKey(const Key('companion')), findsOneWidget);
      expect(find.byKey(const Key('companion_text')), findsOneWidget);
      expect(find.text('Hallo! Ich bin Kosmo.'), findsOneWidget);
      // Lautsprecher-Symbol: Hinweis auch ohne Lesekenntnisse erkennbar.
      expect(find.byKey(const Key('companion_vorlesen')), findsOneWidget);
      expect(sprache.hatGesprochen('Hallo! Ich bin Kosmo.'), isTrue);
    },
  );

  testWidgets('Ein neuer Hinweis wird erneut vorgelesen', (tester) async {
    final sprache = FakeSpeechService();
    await tester.pumpWidget(
      baue(Companion(text: 'Erster Hinweis', sprache: sprache)),
    );
    await tester.pump();
    await tester.pumpWidget(
      baue(Companion(text: 'Zweiter Hinweis', sprache: sprache)),
    );
    await tester.pump();

    expect(find.text('Zweiter Hinweis'), findsOneWidget);
    expect(sprache.hatGesprochen('Erster Hinweis'), isTrue);
    expect(sprache.hatGesprochen('Zweiter Hinweis'), isTrue);
  });

  testWidgets(
    'Tippen auf die Sprechblase wiederholt die Sprachausgabe',
    (tester) async {
      final sprache = FakeSpeechService();
      await tester.pumpWidget(
        baue(Companion(text: 'Noch einmal bitte!', sprache: sprache)),
      );
      await tester.pump();
      final vorher = sprache.aufrufe.where((t) => t == 'Noch einmal bitte!').length;

      await tester.tap(find.byKey(const Key('companion_sprechblase')));
      await tester.pump();

      expect(
        sprache.aufrufe.where((t) => t == 'Noch einmal bitte!').length,
        vorher + 1,
      );
    },
  );

  testWidgets(
    'Ohne Sprachdienst bleibt der Text trotzdem sichtbar (Anforderung 6)',
    (tester) async {
      await tester.pumpWidget(
        baue(const Companion(text: 'Nur Text, ohne Ton.')),
      );
      await tester.pump();

      expect(find.text('Nur Text, ohne Ton.'), findsOneWidget);
      expect(find.byKey(const Key('companion_vorlesen')), findsOneWidget);
    },
  );

  test('Kosmo-Texte sind kurze Dialoge mit Ortsspezifischem Inhalt', () {
    // Kurze, kindgerechte Sätze je Screen – Grundlage für AK11 und die
    // Abnahmetests, die die Texte per Konstante prüfen.
    expect(KosmoTexte.welt, contains('Kosmo'));
    for (final text in [
      KosmoTexte.welt,
      KosmoTexte.geldstadt,
      KosmoTexte.einkaufsladen,
      KosmoTexte.bank,
    ]) {
      expect(text.length, lessThan(120), reason: 'Hinweise bleiben kurz: $text');
    }
  });

  // Kosmo-Leiste auf voller Breite (UI-Überholung 2, Teil 2 – AP3, Kriterium
  // 13): Die Blase nutzt die Breite, die der Screen ihr gibt, statt bei
  // 460 dp zu enden; ein Satz, der passt, steht in einer Zeile.
  group('Kosmo-Leiste auf voller Breite (AP3, AK13)', () {
    /// Setzt die Logische Größe des Testgeräts (DPR 1).
    void alsGroesse(WidgetTester tester, Size groesse) {
      tester.view.physicalSize = groesse;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    /// Leiste wie in den Screens: eigene Zeile über die ganze Breite
    /// ([spaltenBreite]) mit 16 dp Rand.
    Widget zeile(Companion companion, {double? spaltenBreite}) => MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: spaltenBreite,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s16),
              child: companion,
            ),
          ),
        ),
      ),
    );

    Rect blase(WidgetTester tester) =>
        tester.getRect(find.byKey(const Key('companion_sprechblase')));
    Rect kosmo(WidgetTester tester) => tester.getRect(
      // Nur die Kosmo-Figur – das Lautsprecher-Symbol ist seit den eigenen
      // Symbolen ebenfalls ein Bild in der Leiste.
      find.descendant(
        of: find.byKey(const Key('companion')),
        matching: bildOhneSymbol(),
      ),
    );

    RenderParagraph absatz(WidgetTester tester) =>
        tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.byKey(const Key('companion_text')),
            matching: find.byType(RichText),
          ),
        );

    testWidgets(
      'Kosmo-Leiste füllt die Breite: Blase reicht von Kosmo bis zum rechten Rand (AK13)',
      (tester) async {
        alsGroesse(tester, const Size(1920, 1200));
        await tester.pumpWidget(zeile(const Companion(text: KosmoTexte.welt)));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(
          blase(tester).left,
          closeTo(kosmo(tester).right + AppSpacing.s4, 0.5),
          reason: 'Die Blase beginnt direkt rechts neben Kosmo.',
        );
        expect(
          blase(tester).right,
          closeTo(1920 - AppSpacing.s16, 0.5),
          reason: 'Die Blase füllt die Breite bis zum Rand der Zeile.',
        );
        expect(
          blase(tester).width,
          greaterThan(460),
          reason: 'Die Blase ist breiter als die alte Obergrenze von 460 dp.',
        );
        expect(
          zeilenVon(absatz(tester)),
          1,
          reason: 'Ein Satz, der in eine Zeile passt, steht in einer Zeile.',
        );
      },
    );

    testWidgets(
      'Ein längerer Hinweis bricht an Wortgrenzen um und wird nie abgeschnitten (AK13)',
      (tester) async {
        // Schmale Zeile (wie die Minispiel-Fußzeile neben der Bild-Demo):
        // Der Tipp passt nicht in eine Zeile.
        alsGroesse(tester, const Size(1280, 800));
        await tester.pumpWidget(
          zeile(
            const Companion(text: KosmoTexte.sparabenteuerTippZuGross),
            spaltenBreite: 520,
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        final ro = absatz(tester);
        expect(ro.didExceedMaxLines, isFalse, reason: 'Keine Ellipse.');
        final anfaenge = zeilenAnfaenge(ro);
        expect(
          anfaenge,
          isNotEmpty,
          reason: 'Der Tipp braucht mehrere Zeilen.',
        );
        for (final stelle in anfaenge) {
          expect(
            KosmoTexte.sparabenteuerTippZuGross[stelle - 1],
            ' ',
            reason: 'Umbruch nur an einer Wortgrenze (Stelle $stelle).',
          );
        }
        // Die Blase endet weiterhin am Rand der Zeile.
        expect(
          blase(tester).right,
          closeTo(520 - AppSpacing.s16, 0.5),
          reason: 'Auch mehrzeilig füllt die Blase die Breite.',
        );
      },
    );

    testWidgets(
      'Die Blase ist so hoch wie Kosmo – die Leiste springt nicht, wenn Kosmo einen anderen Text sagt',
      (tester) async {
        alsGroesse(tester, const Size(1280, 800));
        await tester.pumpWidget(
          zeile(const Companion(text: 'Hallo!'), spaltenBreite: 640),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        final kurz = tester.getRect(find.byKey(const Key('companion')));
        final zeilenKurz = zeilenVon(absatz(tester));

        await tester.pumpWidget(
          zeile(
            const Companion(text: KosmoTexte.einkaufsladenWechselgeld),
            spaltenBreite: 640,
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        final lang = tester.getRect(find.byKey(const Key('companion')));

        expect(zeilenKurz, 1, reason: '„Hallo!“ passt in eine Zeile.');
        expect(
          zeilenVon(absatz(tester)),
          greaterThan(1),
          reason: 'Der längere Hinweis braucht mehrere Zeilen.',
        );
        expect(
          blase(tester).height,
          closeTo(kosmo(tester).height, 0.5),
          reason: 'Die Blase ist mindestens so hoch wie Kosmo (104 dp).',
        );
        expect(
          lang.height,
          closeTo(kurz.height, 0.5),
          reason: 'Kurzer und langer Hinweis geben dieselbe Leistenhöhe.',
        );
      },
    );

    testWidgets(
      'Ohne Breitengrenze des Elternteils (FittedBox) schrumpft die Blase auf ihren Text',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: FittedBox(
                fit: BoxFit.scaleDown,
                child: Companion(text: 'Hallo!', sprache: FakeSpeechService()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(tester.takeException(), isNull, reason: 'Kein Layout-Fehler.');
        expect(find.byKey(const Key('companion_sprechblase')), findsOneWidget);
        // Die Leiste ist nur so breit wie Kosmo plus Blase um den Text –
        // sie streckt sich nicht auf die 800 dp der Testfläche.
        expect(
          tester.getRect(find.byKey(const Key('companion'))).width,
          lessThan(400),
          reason:
              'Ohne Breite gibt es keinen Rest zu füllen – die Blase '
              'folgt ihrem Text.',
        );
        expect(
          tester.getRect(find.byKey(const Key('companion_sprechblase'))).width,
          lessThan(300),
          reason:
              'Die Blase schrumpft auf Text, Lautsprecher und Innenabstand.',
        );
      },
    );
  });
}


void gruppeDateiPersistenz() {
  late Directory tempVerzeichnis;

  setUp(() async {
    tempVerzeichnis = await Directory.systemTemp.createTemp('muenzrakete');
  });

  tearDown(() async {
    if (await tempVerzeichnis.exists()) {
      await tempVerzeichnis.delete(recursive: true);
    }
  });

  /// Produktiv zeigt der Provider auf das Application-Support-Verzeichnis
  /// (path_provider); im Test wird ein echtes Temp-Verzeichnis injiziert,
  /// damit Schreiben/Löschen echt geprüft wird.
  DateiPersistenz neuePersistenz() =>
      DateiPersistenz(verzeichnis: () async => tempVerzeichnis);

  group('DateiPersistenz (AP2 – JSON-Datei auf dem Gerät)', () {
    test('load liefert null, wenn noch kein Spielstand existiert', () async {
      final persistenz = neuePersistenz();
      expect(await persistenz.load(), isNull);
    });

    test('save und load: Spielstand überlebt eine neue Instanz (Neustart)',
        () async {
      final spielstand = <String, Object?>{
        'version': 1,
        'character': {
          'frisur': 'locken',
          'gesichtsform': 'oval',
          'haarfarbe': 4287608390,
          'anzugfarbe': 4293551997,
        },
        'taschengeldCent': 470,
        'sterne': 3,
        'outfitFrei': <String>['hut'],
      };

      await neuePersistenz().save(spielstand);

      // Neue Instanz = neuer App-Start mit demselben Verzeichnis.
      final geladen = await neuePersistenz().load();
      expect(geladen, spielstand);
      expect(geladen!['character'] is Map, isTrue);
    });

    test('Die Datei liegt als JSON im Verzeichnis', () async {
      await neuePersistenz().save(const <String, Object?>{'xp': 42});
      final datei = File(
          '${tempVerzeichnis.path}${Platform.pathSeparator}muenzrakete_spielstand.json');
      expect(await datei.exists(), isTrue);
      expect(await datei.readAsString(), contains('"xp": 42'));
    });

    test('clear entfernt den Spielstand', () async {
      final persistenz = neuePersistenz();
      await persistenz.save(const <String, Object?>{'xp': 1});
      await persistenz.clear();
      expect(await persistenz.load(), isNull);
    });

    test('clear funktioniert auch ohne bestehenden Spielstand', () async {
      await neuePersistenz().clear();
      expect(await neuePersistenz().load(), isNull);
    });

    test('Laden einer defekten Datei liefert null statt Absturz', () async {
      final datei = File(
          '${tempVerzeichnis.path}${Platform.pathSeparator}muenzrakete_spielstand.json');
      await datei.writeAsString('{kein gültiges json');
      expect(await neuePersistenz().load(), isNull);
    });
  });

  /// Issue „Spielstand sicher speichern“, AP1 – AK1: „Nach jedem Speichern
  /// liegt der Spielstand als vollständige, gültige JSON-Hauptdatei vor; die
  /// Zwischendatei ist verschwunden und der vorherige Stand liegt als
  /// Sicherungsdatei bereit.“
  group('DateiPersistenz – atomar speichern mit Sicherung (AP1, AK1)', () {
    File datei(String name) =>
        File('${tempVerzeichnis.path}${Platform.pathSeparator}$name');

    Map<String, Object?> stand(int xp) => <String, Object?>{
          'version': 1,
          'character': {'frisur': 'locken'},
          'taschengeldCent': 470,
          'xp': xp,
        };

    test('Erstes Speichern: Hauptdatei gültig, keine Zwischendatei, noch '
        'keine Sicherung', () async {
      await neuePersistenz().save(stand(1));

      final inhalt = await datei(DateiPersistenz.dateiName).readAsString();
      expect(jsonDecode(inhalt), stand(1),
          reason: 'Die Hauptdatei enthält den Stand als gültiges JSON.');
      expect(await datei(DateiPersistenz.zwischenDateiName).exists(), isFalse,
          reason: 'Die Zwischendatei ist nach dem Speichern verschwunden.');
      expect(await datei(DateiPersistenz.sicherungsDateiName).exists(), isFalse,
          reason: 'Ohne vorherigen Stand gibt es noch keine Sicherung.');
    });

    test('Zweites Speichern: Sicherung enthält den vorherigen Stand', () async {
      final persistenz = neuePersistenz();
      await persistenz.save(stand(1));
      await persistenz.save(stand(2));

      expect(jsonDecode(await datei(DateiPersistenz.dateiName).readAsString()),
          stand(2),
          reason: 'Hauptdatei = neuer Stand (AK1).');
      expect(
          jsonDecode(
              await datei(DateiPersistenz.sicherungsDateiName).readAsString()),
          stand(1),
          reason: 'Sicherung = vorheriger Stand (AK1).');
      expect(await datei(DateiPersistenz.zwischenDateiName).exists(), isFalse,
          reason: 'Die Zwischendatei ist verschwunden (AK1).');
    });

    test('Drittes Speichern: Sicherung rückt auf den zweiten Stand nach',
        () async {
      final persistenz = neuePersistenz();
      await persistenz.save(stand(1));
      await persistenz.save(stand(2));
      await persistenz.save(stand(3));

      expect(
          jsonDecode(
              await datei(DateiPersistenz.sicherungsDateiName).readAsString()),
          stand(2),
          reason: 'Die Sicherung hält immer den Stand vor dem letzten '
              'Speichern.');
      expect(jsonDecode(await datei(DateiPersistenz.dateiName).readAsString()),
          stand(3));
    });

    test('Jeder Speichervorgang hinterlässt eine vollständige Hauptdatei '
        '(kein Zwischenstand sichtbar)', () async {
      final persistenz = neuePersistenz();
      for (var xp = 1; xp <= 5; xp++) {
        await persistenz.save(stand(xp));
        final inhalt = await datei(DateiPersistenz.dateiName).readAsString();
        expect(jsonDecode(inhalt), stand(xp),
            reason: 'Nach Speichern $xp steht genau dieser Stand in der '
                'Hauptdatei.');
      }
    });
  });

  /// AP1 – AK2: „Ist die Hauptdatei leer oder abgeschnitten (abgebrochener
  /// Schreibvorgang), startet die App mit dem Stand aus der Sicherung.“
  group('DateiPersistenz – Fallback auf die Sicherung (AP1, AK2)', () {
    File datei(String name) =>
        File('${tempVerzeichnis.path}${Platform.pathSeparator}$name');

    Map<String, Object?> stand(int xp) => <String, Object?>{
          'version': 1,
          'character': {'frisur': 'locken'},
          'taschengeldCent': 470,
          'xp': xp,
          'alter': 7, // mit Alter startet die App direkt (AP2)
        };

    /// Speichert zweimal (Sicherung = Stand 1, Hauptdatei = Stand 2) und
    /// zerstört danach die Hauptdatei mit [zerstoeren].
    Future<DateiPersistenz> mitKaputterHauptdatei(
        Future<void> Function(File haupt) zerstoeren) async {
      final persistenz = neuePersistenz();
      await persistenz.save(stand(1));
      await persistenz.save(stand(2));
      await zerstoeren(datei(DateiPersistenz.dateiName));
      return neuePersistenz();
    }

    test('Leere Hauptdatei: Laden liefert den Stand aus der Sicherung',
        () async {
      final persistenz = await mitKaputterHauptdatei(
          (haupt) => haupt.writeAsString(''));
      expect(await persistenz.load(), stand(1),
          reason: 'Leere Datei = abgebrochener Schreibvorgang → Sicherung.');
    });

    test('Abgeschnittene Hauptdatei: Laden liefert den Stand aus der '
        'Sicherung', () async {
      final persistenz = await mitKaputterHauptdatei((haupt) async {
        final komplett = await haupt.readAsString();
        await haupt.writeAsString(komplett.substring(0, komplett.length ~/ 2));
      });
      expect(await persistenz.load(), stand(1),
          reason: 'Halbe Datei = abgebrochener Schreibvorgang → Sicherung.');
    });

    test('Ungültige Hauptdatei: Laden liefert den Stand aus der Sicherung',
        () async {
      final persistenz = await mitKaputterHauptdatei(
          (haupt) => haupt.writeAsString('{kein gültiges json'));
      expect(await persistenz.load(), stand(1),
          reason: 'Kaputte Hauptdatei → Sicherung statt Neustart.');
    });

    test('Nur Leerzeichen in der Hauptdatei zählt als leer', () async {
      final persistenz = await mitKaputterHauptdatei(
          (haupt) => haupt.writeAsString('  \n '));
      expect(await persistenz.load(), stand(1));
    });

    test('Hauptdatei fehlt ganz: Laden liefert den Stand aus der Sicherung',
        () async {
      final persistenz = await mitKaputterHauptdatei(
          (haupt) => haupt.delete());
      expect(await persistenz.load(), stand(1),
          reason: 'Auch ohne Hauptdatei geht der Fortschritt nicht verloren.');
    });

    test('Hauptdatei und Sicherung kaputt: Laden liefert null (Erststart)',
        () async {
      final persistenz = await mitKaputterHauptdatei(
          (haupt) => haupt.writeAsString('{'));
      await datei(DateiPersistenz.sicherungsDateiName).writeAsString('');
      expect(await persistenz.load(), isNull,
          reason: 'Ohne lesbaren Stand startet die App regulär.');
    });

    test('Lesbare Hauptdatei gewinnt gegen die Sicherung', () async {
      final persistenz = neuePersistenz();
      await persistenz.save(stand(1));
      await persistenz.save(stand(2));
      expect(await neuePersistenz().load(), stand(2),
          reason: 'Ist die Hauptdatei in Ordnung, kommt keine Sicherung zum '
              'Tragen.');
    });

    test('Hinterlassene Zwischendatei wird nicht geladen und beim nächsten '
        'Speichern überschrieben', () async {
      final persistenz = await mitKaputterHauptdatei(
          (haupt) => haupt.writeAsString(''));
      // Ein abgebrochener späterer Schreibvorgang hat eine halbe
      // Zwischendatei hinterlassen.
      await datei(DateiPersistenz.zwischenDateiName).writeAsString('{"xp": 9');

      expect(await persistenz.load(), stand(1),
          reason: 'Die Zwischendatei ist kein Stand und wird ignoriert.');
      await persistenz.save(stand(3));
      expect(await datei(DateiPersistenz.zwischenDateiName).exists(), isFalse,
          reason: 'Das nächste Speichern räumt die Zwischendatei auf.');
      expect(jsonDecode(await datei(DateiPersistenz.dateiName).readAsString()),
          stand(3));
      expect(
          jsonDecode(
              await datei(DateiPersistenz.sicherungsDateiName).readAsString()),
          stand(1),
          reason: 'Die kaputte (leere) Hauptdatei ersetzt die Sicherung '
              'nicht – der letzte gute Stand bleibt.');
    });

    test('Kaputte Hauptdatei wird nie zur Sicherung kopiert', () async {
      final persistenz = await mitKaputterHauptdatei(
          (haupt) => haupt.writeAsString('{kein gültiges json'));
      await persistenz.save(stand(3));

      expect(jsonDecode(await datei(DateiPersistenz.dateiName).readAsString()),
          stand(3),
          reason: 'Der neue Stand ersetzt die kaputte Hauptdatei.');
      expect(
          jsonDecode(
              await datei(DateiPersistenz.sicherungsDateiName).readAsString()),
          stand(1),
          reason: 'Die Sicherung bleibt der letzte gute Stand (Design: '
              'Validierung vor dem Sicherungskopieren).');
    });

    test('Abgebrochener Schreibvorgang lässt Hauptdatei und Sicherung '
        'unberührt', () async {
      final persistenz = neuePersistenz();
      await persistenz.save(stand(1));
      await persistenz.save(stand(2));

      // Speichervorgang, den das System mitten im Schreiben beendet.
      final abgebrochen = DateiPersistenz(
        verzeichnis: () async => tempVerzeichnis,
        dateisystem: _AbgebrochenesSchreiben(const IoDateisystem()),
      );
      await expectLater(abgebrochen.save(stand(3)),
          throwsA(isA<FileSystemException>()),
          reason: 'Der Fehler geht weiter zum Aufrufer (rethrow).');

      expect(jsonDecode(await datei(DateiPersistenz.dateiName).readAsString()),
          stand(2),
          reason: 'Hauptdatei noch der letzte gute Stand.');
      expect(
          jsonDecode(
              await datei(DateiPersistenz.sicherungsDateiName).readAsString()),
          stand(1),
          reason: 'Sicherung unverändert.');
      expect(await neuePersistenz().load(), stand(2),
          reason: 'Neu laden ergibt den letzten guten Stand.');
    });

    test('clear entfernt Hauptdatei, Sicherung und Zwischendatei', () async {
      final persistenz = neuePersistenz();
      await persistenz.save(stand(1));
      await persistenz.save(stand(2));
      await datei(DateiPersistenz.zwischenDateiName).writeAsString('x');
      await persistenz.clear();

      expect(await datei(DateiPersistenz.dateiName).exists(), isFalse);
      expect(await datei(DateiPersistenz.sicherungsDateiName).exists(), isFalse,
          reason: 'Sonst würde clear die Sicherung wieder laden.');
      expect(await datei(DateiPersistenz.zwischenDateiName).exists(), isFalse);
      expect(await neuePersistenz().load(), isNull);
    });

    testWidgets('Kind landet nach abgebrochenem Speichern mit dem Fortschritt '
        'aus der Sicherung im Spiel, nicht in der Charaktererstellung (AK2)',
        (tester) async {
      tester.view.physicalSize = const Size(1920, 1200);
      tester.view.devicePixelRatio = 1.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Zwei Speichervorgänge: Sicherung = Stand mit Fortschritt (470 Cent,
      // Charakter); dann wird die Hauptdatei beim dritten Speichern halb
      // geschrieben beendet. Dateisystem im Speicher, damit der Widget-Test
      // ohne echte Ein-/Ausgabe läuft (die echten Dateien prüfen die Tests
      // oben).
      final fs = _SpeicherDateisystem();
      final persistenz = DateiPersistenz(
        verzeichnis: () async => tempVerzeichnis,
        dateisystem: fs,
      );
      await persistenz.save(stand(1));
      await persistenz.save(stand(2));
      fs.dateien['${tempVerzeichnis.path}${Platform.pathSeparator}'
          '${DateiPersistenz.dateiName}'] = '{"version": 1, "c';

      await tester.pumpWidget(MuenzRaketeApp(
        persistenz: persistenz,
        sound: FakeSoundService(),
        sprache: FakeSpeechService(),
      ));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget,
          reason: 'Mit Stand aus der Sicherung startet die App in der '
              'Spielwelt, nicht in der Charaktererstellung.');
      expect(find.byKey(const Key('charakter_vorschau')), findsNothing,
          reason: 'Die Charaktererstellung erscheint nicht.');
      expect(find.text('4,70 €'), findsOneWidget,
          reason: 'Das Taschengeld (470 Cent) kommt aus der Sicherung – der '
              'Fortschritt ist da.');
    });
  });

  /// Issue „Spielstand sicher speichern“, AP2 – AK3: „Mindestens 20 schnelle
  /// Spielstand-Änderungen direkt hintereinander (ohne await): Nach dem
  /// Neuladen ist der neueste Stand vollständig und gültig in der
  /// Hauptdatei.“ AK4: „Speichervorgänge laufen strikt nacheinander: Ein
  /// Prüftest mit protokolliertem Dateizugriff belegt, dass nie zwei
  /// Schreibvorgänge gleichzeitig laufen.“
  group('DateiPersistenz – Speichern serialisieren (AP2, AK3, AK4)', () {
    File datei(String name) =>
        File('${tempVerzeichnis.path}${Platform.pathSeparator}$name');

    String pfad(String name) =>
        '${tempVerzeichnis.path}${Platform.pathSeparator}$name';

    Map<String, Object?> stand(int xp) => <String, Object?>{
          'version': 1,
          'character': {'frisur': 'locken'},
          'taschengeldCent': 470,
          'xp': xp,
          'alter': 7, // mit Alter startet die App direkt (AP2)
        };

    /// 21 schnelle Änderungen direkt hintereinander, wie die Oberfläche sie
    /// startet (Sparabenteuer: Einzahlen und Belohnung; Bank: schnelles
    /// Einzahlen) – alles ohne await. Liefert das Future des letzten
    /// Schreibvorgangs: Ist es abgeschlossen, sind alle vorherigen es auch.
    Future<void> schnelleAenderungen(GameState stand) {
      Future<void>? letztes;
      for (var i = 1; i <= 21; i++) {
        unawaited(stand.insSparschweinLegen(10));
        letztes = stand.gibBelohnung(xpGewinn: 1, centGewinn: 10, sterneGewinn: 1);
        unawaited(letztes);
      }
      return letztes!;
    }

    test(
      '21 schnelle Änderungen ohne await: In der Hauptdatei steht der '
      'neueste Stand vollständig, nach dem Neuladen ist er komplett da '
      '(AK3)',
      () async {
        final persistenz = neuePersistenz();
        final stand = GameState(
          persistenz: persistenz,
          character: const Character(),
          alter: 7, // mit Alter startet die App direkt (AP2)
        );
        await schnelleAenderungen(stand);

        final inhalt = await datei(DateiPersistenz.dateiName).readAsString();
        expect(jsonDecode(inhalt), stand.toJson(),
            reason: 'Die Hauptdatei ist gültiges JSON mit jedem Feld des '
                'neuesten Stands – nichts halb, nichts veraltet.');
        expect(await datei(DateiPersistenz.zwischenDateiName).exists(), isFalse,
            reason: 'Der letzte Schreibvorgang ist fertig: keine Zwischendatei.');

        final geladen = await GameState.laden(neuePersistenz());
        expect(geladen.toJson(), stand.toJson(),
            reason: 'Nach dem Neuladen (neue Instanz = App-Neustart) ist der '
                'neueste Stand vollständig da.');
        expect(geladen.sparschweinCent, 210, reason: '21 × 10 Cent im Schwein.');
        expect(geladen.xp, 21, reason: '21 × 1 XP.');
        expect(geladen.taschengeldCent, 410,
            reason: 'Startgeld 200 plus 21 × 10 Cent Belohnung.');
        expect(geladen.sterne, 21, reason: '21 × 1 Stern.');
      },
      // 42 sequenzielle echte Dateisystem-Schreibvorgänge mit flush: true
      // überschreiten unter Parallellast der Testsuite das 30-s-Standard-Timeout.
      timeout: const Timeout(Duration(minutes: 3)),
    );

    test(
      'Nie zwei Schreibvorgänge gleichzeitig: 21 Speicherungen ohne await '
      'mit protokolliertem Dateizugriff (AK4)',
      () async {
        final protokoll = _WachendesDateisystem(const IoDateisystem());
        final persistenz = DateiPersistenz(
          verzeichnis: () async => tempVerzeichnis,
          dateisystem: protokoll,
        );

        // Alles ohne await direkt hintereinander – wie die Oberfläche.
        final glieder = <Future<void>>[
          for (var xp = 1; xp <= 21; xp++) persistenz.save(stand(xp)),
        ];
        await Future.wait(glieder);

        expect(protokoll.schreibAufrufe, 21,
            reason: 'Jede Speicherung hat genau einmal geschrieben.');
        expect(protokoll.maxGleichzeitig, 1,
            reason: 'Nie liefen zwei Schreibvorgänge (schreiben, kopieren, '
                'umbenennen, löschen) zugleich – Ablauf: ${protokoll.ablauf}');
        expect(jsonDecode(await datei(DateiPersistenz.dateiName).readAsString()),
            stand(21),
            reason: 'Am Ende steht der neueste Stand in der Hauptdatei.');
      },
      // 21 sequenzielle echte Dateisystem-Schreibvorgänge mit flush: true
      // überschreiten unter Parallellast der Testsuite das 30-s-Standard-Timeout.
      timeout: const Timeout(Duration(minutes: 3)),
    );

    test('speichern liest den Stand erst, wenn der Vorgang an der Reihe ist',
        () async {
      final freigabe = Completer<void>();
      final gestartet = Completer<void>();
      final fs = _SpeicherDateisystem();
      final persistenz = DateiPersistenz(
        verzeichnis: () async => tempVerzeichnis,
        dateisystem: _WachendesDateisystem(fs, vorSchreiben: (aufruf) async {
          if (aufruf != 1) return;
          gestartet.complete();
          await freigabe.future;
        }),
      );

      var xp = 1;
      final erste = persistenz.speichern(() => stand(xp));
      await gestartet.future;
      // Der erste Vorgang hängt im Schreiben; der zweite reiht sich ein und
      // darf noch nicht geschrieben haben.
      xp = 2;
      final zweite = persistenz.speichern(() => stand(xp));
      xp = 3; // Änderung nach dem Einreihen, ohne eigenen Speichervorgang.

      expect(fs.dateien, isNot(contains(pfad(DateiPersistenz.dateiName))),
          reason: 'Solange der erste Vorgang läuft, schreibt kein zweiter.');
      freigabe.complete();
      await erste;
      await zweite;

      expect(
        fs.geschriebeneXp,
        [1, 3],
        reason: 'Der erste Vorgang schreibt den Stand zum Ausführungszeitpunkt '
            '(1), der zweite den dann neuesten (3) – nicht den Snapshot (2) '
            'vom Einreihen.',
      );
      expect(jsonDecode(fs.dateien[pfad(DateiPersistenz.dateiName)]!), stand(3),
          reason: 'In der Hauptdatei steht der neueste Stand.');
    });

    test(
      'Neustart-Simulation mit zwei Instanzen für denselben Ordner: Die halb '
      'geschriebene Zwischendatei der einen landet nie in der Hauptdatei – '
      'die Schreibvorgänge laufen auch über Instanzen strikt nacheinander '
      '(AK3)',
      () async {
        // Wie im Abnahmetest „Fortschritt je Ort“ unter Last: Die „alte“ App
        // speichert noch, während die „neu gestartete“ (neue Persistenz für
        // denselben Ordner) ihren ersten Stand wegschreibt. Das Dateisystem
        // schreibt jede Datei in zwei Hälften mit einem Takt Pause dazwischen
        // (langsamer Speicher); in der Pause des ersten Schreibens startet die
        // zweite Instanz ihr Speichern. Ohne gemeinsame Warteschlange
        // überschreibt die zweite die halbe Zwischendatei der ersten, und die
        // erste benennt diesen Rest über die Hauptdatei.
        final fs = _HalbesSchreiben();
        DateiPersistenz instanz() => DateiPersistenz(
              verzeichnis: () async => tempVerzeichnis,
              dateisystem: fs,
            );
        final alte = instanz();
        final neue = instanz();
        Future<void>? zweites;
        fs.beimErstenSchreiben = () async {
          zweites = neue.save(stand(2));
        };

        await alte.save(stand(1));
        await zweites;

        expect(
          fs.hauptdateiInhalte,
          hasLength(2),
          reason: 'Beide Speichervorgänge haben ihren Stand in die '
              'Hauptdatei umbenannt.',
        );
        for (final (nummer, inhalt) in fs.hauptdateiInhalte.indexed) {
          expect(
            () => jsonDecode(inhalt),
            returnsNormally,
            reason: 'Der ${nummer + 1}. Stand, der in der Hauptdatei landete, '
                'ist vollständig – keine halbe Zwischendatei der anderen '
                'Instanz: „$inhalt“.',
          );
        }
        expect(
          jsonDecode(fs.hauptdateiInhalte.first),
          stand(1),
          reason: 'Zuerst kommt der Stand der alten Instanz.',
        );
        expect(
          jsonDecode(fs.hauptdateiInhalte.last),
          stand(2),
          reason: 'Danach der Stand der neuen Instanz.',
        );
        expect(
          jsonDecode(fs.dateien[pfad(DateiPersistenz.dateiName)]!),
          stand(2),
          reason: 'Am Ende steht der neueste Stand in der Hauptdatei.',
        );
        expect(
          jsonDecode(fs.dateien[pfad(DateiPersistenz.sicherungsDateiName)]!),
          stand(1),
          reason: 'Die Sicherung hält den Stand vor dem letzten Speichern.',
        );
      },
    );

    test('Ein gescheitertes Glied reißt die Kette nicht: Der Fehler geht an '
        'den Aufrufer, die folgenden Vorgänge laufen weiter', () async {
      final persistenz = DateiPersistenz(
        verzeichnis: () async => tempVerzeichnis,
        dateisystem: _WachendesDateisystem(const IoDateisystem(),
            vorSchreiben: (aufruf) async {
          if (aufruf == 2) {
            throw const FileSystemException('Speicher mitten voll');
          }
        }),
      );

      // Drei Speicherungen ohne await; die zweite scheitert.
      final erste = persistenz.save(stand(1));
      final zweite = persistenz.save(stand(2));
      final dritte = persistenz.save(stand(3));
      await erste;
      await expectLater(zweite, throwsA(isA<FileSystemException>()),
          reason: 'Der Fehler des gescheiterten Glieds geht zum Aufrufer.');
      await dritte;

      expect(jsonDecode(await datei(DateiPersistenz.dateiName).readAsString()),
          stand(3),
          reason: 'Der dritte Vorgang lief trotzdem – neuester Stand da.');
      expect(
        jsonDecode(
            await datei(DateiPersistenz.sicherungsDateiName).readAsString()),
        stand(1),
        reason: 'Der zweite (gescheiterte) Vorgang hat nichts hinterlassen; '
            'Sicherung ist der Stand vor dem dritten Speichern.');
    });

    test('clear reiht sich hinter ausstehende Schreibvorgänge ein: Danach '
        'ist nichts mehr da', () async {
      final persistenz = neuePersistenz();
      unawaited(persistenz.save(stand(1)));
      unawaited(persistenz.save(stand(2)));
      await persistenz.clear();

      expect(await datei(DateiPersistenz.dateiName).exists(), isFalse,
          reason: 'Kein ausstehender Vorgang legt die Datei wieder an.');
      expect(await datei(DateiPersistenz.sicherungsDateiName).exists(),
          isFalse);
      expect(await datei(DateiPersistenz.zwischenDateiName).exists(), isFalse);
      expect(await neuePersistenz().load(), isNull);
    });

    testWidgets('Nach 21 schnellen Änderungen ohne await zeigt die App nach '
        'dem Neustart den neuesten Stand (AK3)', (tester) async {
      tester.view.physicalSize = const Size(1920, 1200);
      tester.view.devicePixelRatio = 1.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Dateisystem im Speicher: Der Widget-Test läuft ohne echte
      // Ein-/Ausgabe, die Warteschlange läuft über Microtasks mit.
      final fs = _SpeicherDateisystem();
      final persistenz = DateiPersistenz(
        verzeichnis: () async => tempVerzeichnis,
        dateisystem: fs,
      );
      final stand = GameState(
        persistenz: persistenz,
        character: const Character(),
        alter: 7, // mit Alter startet die App direkt (AP2)
      );
      await schnelleAenderungen(stand);

      Widget app(int sitzung) => MuenzRaketeApp(
            persistenz: persistenz,
            sound: FakeSoundService(),
            sprache: FakeSpeechService(),
            sitzung: sitzung,
          );

      await tester.pumpWidget(app(0));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.text('4,10 €'), findsOneWidget,
          reason: 'Das Taschengeld des neuesten Stands (200 + 210 Cent).');

      // „App neu öffnen“: Die App verwirft den Stand und lädt ihn aus der
      // Datei – der neueste Stand muss vollständig da sein.
      await tester.pumpWidget(app(1));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget,
          reason: 'Mit Spielstand startet die App in der Spielwelt.');
      expect(find.text('4,10 €'), findsOneWidget,
          reason: 'Taschengeld nach dem Neustart wie vor dem Neustart.');
      expect(find.text('21'), findsOneWidget,
          reason: 'Sterne (21) kommen aus der Hauptdatei.');
      expect(jsonDecode(fs.dateien[pfad(DateiPersistenz.dateiName)]!),
          stand.toJson(),
          reason: 'Die Hauptdatei hält den neuesten Stand vollständig.');
      expect(fs.dateien.containsKey(pfad(DateiPersistenz.zwischenDateiName)),
          isFalse, reason: 'Keine Zwischendatei übrig.');
    });
  });

  /// Issue „Spielstand sicher speichern, Fehlerberichte schlanker, Tests
  /// schneller“, AP3 – AK5: „Ein Spielstand mit einem Feld mit falschem Typ
  /// (z. B. Münzen als Text statt Zahl) wird geladen: Das Feld bekommt seinen
  /// Standardwert, und die App verlässt den Ladebildschirm in jedem Fall.“
  /// AK6: „Fehlt das Feld version oder hat es einen unbekannten Wert, wird
  /// der Stand trotzdem geladen; fehlende Felder werden mit Standardwerten
  /// ergänzt.“ – hier mit echten Dateien (DateiPersistenz, IoDateisystem).
  group('DateiPersistenz – Robust laden mit echten Dateien (AP3, AK5, AK6)', () {
    File datei(String name) =>
        File('${tempVerzeichnis.path}${Platform.pathSeparator}$name');

    test('Hauptdatei mit defekten Feldern lädt mit Standardwerten, statt das '
        'Laden abreißen zu lassen (AK5)', () async {
      await datei(DateiPersistenz.dateiName).writeAsString(jsonEncode({
        'version': 1,
        'character': {'frisur': 'locken'},
        'taschengeldCent': 'viele',
        'sterne': 12.5,
        'xp': 300,
        'outfitAngelegt': 'keine Liste',
      }));

      final stand = await GameState.laden(neuePersistenz());

      expect(stand.spielstandVorhanden, isTrue,
          reason: 'Der Charakter aus der Datei bleibt – Spielwelt, nicht '
              'Charaktererstellung.');
      expect(stand.character?.frisur, Frisur.locken);
      expect(stand.xp, 300, reason: 'Gesundes Feld kommt an.');
      expect(stand.taschengeldCent, 200,
          reason: 'Münzen als Text: Standardwert (Startgeld).');
      expect(stand.sterne, 0, reason: 'Kommazahl: Standardwert 0.');
      expect(stand.outfitAngelegt, isEmpty, reason: 'Keine Liste: leer.');
      expect(await datei(DateiPersistenz.sicherungsDateiName).exists(), isFalse,
          reason: 'Die Sicherung ist für abgebrochene Schreibvorgänge da – '
              'eine lesbare Hauptdatei mit defekten Feldern braucht sie '
              'nicht.');
    });

    test('Hauptdatei ohne version lädt trotzdem; die nächste Änderung '
        'schreibt die aktuelle Version (AK6)', () async {
      await datei(DateiPersistenz.dateiName).writeAsString(jsonEncode({
        'character': const Character().toJson(),
        'taschengeldCent': 470,
      }));

      final stand = await GameState.laden(neuePersistenz());

      expect(stand.spielstandVorhanden, isTrue,
          reason: 'Ohne version wird der Stand geladen.');
      expect(stand.taschengeldCent, 470, reason: 'Gesundes Feld kommt an.');
      expect(stand.sparzielCent, 500,
          reason: 'Fehlendes Feld wird mit dem Standardwert ergänzt.');
      expect(stand.outfitAngelegt, isEmpty,
          reason: 'Fehlende Liste wird ergänzt.');

      await stand.insSparschweinLegen(10);

      final inhalt = jsonDecode(await datei(DateiPersistenz.dateiName).readAsString()) as Map<String, Object?>;
      expect(inhalt['version'], GameState.aktuelleSpielstandVersion,
          reason: 'Die Datei trägt danach die Version dieser App.');
      expect(inhalt['sparschweinCent'], 10,
          reason: 'Und den Fortschritt aus dem geladenen Stand.');
    });

    testWidgets('App verlässt den Ladebildschirm mit einer Hauptdatei mit '
        'defekten Feldern und zeigt die Spielwelt (AK5)', (tester) async {
      tester.view.physicalSize = const Size(1920, 1200);
      tester.view.devicePixelRatio = 1.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Dateisystem im Speicher (keine echte Ein-/Ausgabe im Widget-Test).
      final fs = _SpeicherDateisystem();
      final persistenz = DateiPersistenz(
        verzeichnis: () async => tempVerzeichnis,
        dateisystem: fs,
      );
      await persistenz.save({
        'version': 1,
        'character': {'frisur': 'lang'},
        'taschengeldCent': 'viele',
        'xp': 300,
        'alter': 7, // mit Alter startet die App direkt (AP2)
      });

      await tester.pumpWidget(MuenzRaketeApp(
        persistenz: persistenz,
        sound: FakeSoundService(),
        sprache: FakeSpeechService(),
      ));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(find.byType(ZustandScope), findsOneWidget,
          reason: 'Der Ladebildschirm (ohne ZustandScope) ist verlassen.');
      expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget,
          reason: 'Mit dem Charakter aus der Hauptdatei startet die App in '
              'der Spielwelt.');
      expect(find.text('2,00 €'), findsOneWidget,
          reason: 'Defektes Taschengeld-Feld: Standardwert im HUD.');
      expect(find.text('Level 4'), findsOneWidget,
          reason: 'Gesundes XP-Feld (300) kommt an.');
      expect(tester.takeException(), isNull,
          reason: 'Kein unbehandelter Fehler beim Laden.');
    });
  });
}

/// Beobachtender Decorator für die Warteschlangen-Tests (AP2): Zählt die
/// gleichzeitig laufenden Schreibvorgänge (schreiben, kopieren, umbenennen,
/// löschen) und hält den Ablauf fest; jede Operation wartet zusätzlich einen
/// Timer-Takt, damit unserialisierte Aufrufe sicher überlappen würden.
/// [vorSchreiben] wird vor jedem Schreiben mit der Nummer des Aufrufs (1, 2,
/// …) aufgerufen – zum Wartenlassen oder Werfen.
class _WachendesDateisystem implements DateisystemPort {
  _WachendesDateisystem(this.inner, {this.vorSchreiben});

  final DateisystemPort inner;
  final Future<void> Function(int aufruf)? vorSchreiben;

  int _aktiv = 0;
  int maxGleichzeitig = 0;
  int schreibAufrufe = 0;
  final List<String> ablauf = <String>[];

  Future<T> _gemessen<T>(String name, Future<T> Function() vorgang) async {
    // Ein Takt warten: Läufen mehrere Vorgänge unserialisiert, überlappen
    // sie sich hier sicher und die Zählung sieht es.
    await Future<void>.delayed(Duration.zero);
    _aktiv++;
    ablauf.add('$name+');
    if (_aktiv > maxGleichzeitig) maxGleichzeitig = _aktiv;
    try {
      return await vorgang();
    } finally {
      _aktiv--;
      ablauf.add('$name-');
    }
  }

  @override
  Future<void> schreiben(String pfad, String inhalt) {
    schreibAufrufe++;
    return _gemessen('schreiben', () async {
      await vorSchreiben?.call(schreibAufrufe);
      await inner.schreiben(pfad, inhalt);
    });
  }

  @override
  Future<String> lesen(String pfad) => inner.lesen(pfad);

  @override
  Future<void> kopieren(String quelle, String ziel) =>
      _gemessen('kopieren', () => inner.kopieren(quelle, ziel));

  @override
  Future<void> umbenennen(String von, String nach) =>
      _gemessen('umbenennen', () => inner.umbenennen(von, nach));

  @override
  Future<bool> existiert(String pfad) => inner.existiert(pfad);

  @override
  Future<void> loeschen(String pfad) =>
      _gemessen('loeschen', () => inner.loeschen(pfad));
}

/// Dateisystem-Doppel für den abgebrochenen Schreibvorgang: legt die
/// Zwischendatei halb an und bricht dann ab (wie ein vom System beendetes
/// Speichern). Alles andere geht an [inner] weiter.
class _AbgebrochenesSchreiben implements DateisystemPort {
  const _AbgebrochenesSchreiben(this.inner);

  final DateisystemPort inner;

  @override
  Future<void> schreiben(String pfad, String inhalt) async {
    await File(pfad).writeAsString(inhalt.substring(0, inhalt.length ~/ 2));
    throw const FileSystemException('Speichern mitten im Schreiben beendet');
  }

  @override
  Future<String> lesen(String pfad) => inner.lesen(pfad);

  @override
  Future<void> kopieren(String quelle, String ziel) =>
      inner.kopieren(quelle, ziel);

  @override
  Future<void> umbenennen(String von, String nach) =>
      inner.umbenennen(von, nach);

  @override
  Future<bool> existiert(String pfad) => inner.existiert(pfad);

  @override
  Future<void> loeschen(String pfad) => inner.loeschen(pfad);
}

/// Dateisystem im Speicher (Pfad → Inhalt) für Widget-Tests ohne echte
/// Ein-/Ausgabe; verhält sich wie [IoDateisystem], die Dateien liegen zum
/// Manipulieren offen in [dateien].
class _SpeicherDateisystem implements DateisystemPort {
  final Map<String, String> dateien = <String, String>{};

  /// `xp` aus jedem geschriebenen Inhalt, in Reihenfolge der Schreibvorgänge
  /// (Warteschlangen-Tests, AP2).
  final List<Object?> geschriebeneXp = <Object?>[];

  @override
  Future<void> schreiben(String pfad, String inhalt) async {
    geschriebeneXp.add((jsonDecode(inhalt) as Map<String, Object?>)['xp']);
    dateien[pfad] = inhalt;
  }

  @override
  Future<String> lesen(String pfad) async =>
      dateien[pfad] ?? (throw FileSystemException('Datei fehlt', pfad));

  @override
  Future<void> kopieren(String quelle, String ziel) async {
    dateien[ziel] = dateien[quelle]!;
  }

  @override
  Future<void> umbenennen(String von, String nach) async {
    dateien[nach] = dateien.remove(von)!;
  }

  @override
  Future<bool> existiert(String pfad) async => dateien.containsKey(pfad);

  @override
  Future<void> loeschen(String pfad) async {
    dateien.remove(pfad);
  }
}

/// Dateisystem-Doppel für die Neustart-Simulation mit zwei Instanzen: Jedes
/// Schreiben erfolgt in zwei Hälften mit einem Takt Pause dazwischen (wie ein
/// langsamer Speicher unter Last); die Datei ist in der Pause halb da.
/// [beimErstenSchreiben] wird beim ersten Schreiben zwischen den Hälften
/// aufgerufen – dort startet der Test das Speichern der zweiten Instanz.
/// Jeder Inhalt, der per Umbenennen auf der Hauptdatei landet, wird in
/// [hauptdateiInhalte] festgehalten. Alles andere wie [_SpeicherDateisystem].
class _HalbesSchreiben implements DateisystemPort {
  final _SpeicherDateisystem inner = _SpeicherDateisystem();

  Future<void> Function()? beimErstenSchreiben;

  /// Inhalte der Hauptdatei nach jedem Umbenennen auf sie, in Reihenfolge.
  final List<String> hauptdateiInhalte = <String>[];

  bool _erstes = true;

  Map<String, String> get dateien => inner.dateien;

  @override
  Future<void> schreiben(String pfad, String inhalt) async {
    final haelfte = inhalt.length ~/ 2;
    inner.dateien[pfad] = inhalt.substring(0, haelfte);
    if (_erstes) {
      _erstes = false;
      await beimErstenSchreiben?.call();
    }
    await Future<void>.delayed(Duration.zero);
    inner.dateien[pfad] = '${inner.dateien[pfad]}${inhalt.substring(haelfte)}';
  }

  @override
  Future<String> lesen(String pfad) => inner.lesen(pfad);

  @override
  Future<void> kopieren(String quelle, String ziel) =>
      inner.kopieren(quelle, ziel);

  @override
  Future<void> umbenennen(String von, String nach) async {
    await inner.umbenennen(von, nach);
    if (nach.endsWith(DateiPersistenz.dateiName)) {
      hauptdateiInhalte.add(inner.dateien[nach]!);
    }
  }

  @override
  Future<bool> existiert(String pfad) => inner.existiert(pfad);

  @override
  Future<void> loeschen(String pfad) => inner.loeschen(pfad);
}


/// Kosmos Hinweise liegen als Sprachdateien in der App.
/// Ändert sich ein Text, muss er neu aufgenommen werden (als Ersatz mit
/// tool/kosmo_stimme/erzeuge.py, es ergänzt nur fehlende Sätze) – dieser
/// Test fällt dann auf.

void gruppeKosmoAudio() {
  final saetze = <String>[
    KosmoTexte.welt,
    KosmoTexte.geldstadt,
    KosmoTexte.einkaufsladen,
    KosmoTexte.bank,
    KosmoTexte.geldstadtZuordnen,
    KosmoTexte.geldstadtSortieren,
    KosmoTexte.geldstadtTippKiste,
    KosmoTexte.geldstadtTippRechts,
    KosmoTexte.geldstadtTippLinks,
    KosmoTexte.einkaufsladenWaehlen,
    KosmoTexte.einkaufsladenBezahlen,
    KosmoTexte.einkaufsladenWechselgeld,
    KosmoTexte.einkaufsladenTippZuViel,
    KosmoTexte.sparabenteuerAnleitung,
    KosmoTexte.sparabenteuerTippZuGross,
    KosmoTexte.zieheMuenze,
    KosmoTexte.sparzielErreicht,
    KosmoTexte.ankleide,
    KosmoTexte.outfitGesperrt,
    KosmoTexte.belohnung,
    for (var level = 2; level <= 50; level++) KosmoTexte.levelAufstieg(level),
    KosmoTexte.alterFragen,
    KosmoTexte.alterAendern,
    for (var alter = 6; alter <= 10; alter++) KosmoTexte.alterBestaetigt(alter),
    for (final welt in WeltId.values) ...[
      KosmoTexte.weltIntro(welt),
      KosmoTexte.weltGefeiert(welt, RaketenRegeln.teilFuer(welt)),
    ],
    // Jede gesperrte Welt mit jeder Welt davor, an der das Kind sein kann.
    for (final gesperrt in WeltId.values)
      for (final aktuell in WeltId.values.take(gesperrt.index))
        for (var orte = 1; orte <= 3; orte++)
          KosmoTexte.weltGesperrt(
            GesperrtGrund(
              welt: WeltKatalog.welt(gesperrt),
              aktuelleWelt: WeltKatalog.welt(aktuell),
              offeneOrte: orte,
            ),
          ),
  ];

  test('jeder Kosmo-Satz hat eine Sprachdatei', () {
    for (final satz in saetze) {
      expect(kosmoAudioDateien[satz], isNotNull, reason: 'Keine Sprachdatei für: $satz');
    }
  });

  test('alle Sprachdateien liegen in den Assets', () {
    for (final pfad in kosmoAudioDateien.values) {
      expect(File('assets/$pfad').existsSync(), isTrue, reason: 'Fehlt: assets/$pfad');
    }
  });
}


/// Level-Aufstieg und Sparziel-Feier außerhalb der Bank (AP8, AK28, AK23).

void gruppeLevelupFeier() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void alsTablet(WidgetTester tester) {
    tester.view.physicalSize = const Size(2560, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<(FakeSoundService, FakeSpeechService)> appStarten(
    WidgetTester tester, {
    required InMemoryPersistence persistenz,
    int xp = 0,
    int sparschweinCent = 0,
    bool levelAufstiegAusstehend = false,
  }) async {
    final stand = GameState(
      persistenz: persistenz,
      xp: xp,
      sparschweinCent: sparschweinCent,
      levelAufstiegAusstehend: levelAufstiegAusstehend,
    );
    await stand.charakterErstellen(const Character());
    await stand.alterSetzen(7); // mit Alter: direkter Start (AP2)

    final sound = FakeSoundService();
    final sprache = FakeSpeechService();
    await tester.pumpWidget(
      MuenzRaketeApp(sound: sound, sprache: sprache, persistenz: persistenz),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    return (sound, sprache);
  }

  /// Der lebende Spielstand aus dem Widget-Baum (über das HUD erreichbar).
  GameState standAusBaum(WidgetTester tester) =>
      ZustandScope.maybeOf(tester.element(find.byKey(const Key('hud'))))!;

  testWidgets(
    'Level-Aufstieg wird in der Spielwelt mit Rakete, Fanfare und Kosmo gefeiert (AK28)',
    (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      final (sound, sprache) = await appStarten(
        tester,
        persistenz: persistenz,
        xp: 80,
      );

      expect(
        find.text('Level 1'),
        findsOneWidget,
        reason: '80 XP sind noch Level 1.',
      );
      expect(find.byKey(const Key('levelup_feier')), findsNothing);

      // Die dritte Belohnung trägt über die Level-Grenze (100 XP).
      await standAusBaum(tester)
          .gibBelohnung(xpGewinn: 40, centGewinn: 50, sterneGewinn: 3);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(
        find.byKey(const Key('levelup_feier')),
        findsOneWidget,
        reason: 'Der Aufstieg wird sichtbar gefeiert.',
      );
      expect(find.byKey(const Key('levelup_titel')), findsOneWidget);
      expect(find.text('Level 2!'), findsOneWidget);
      expect(
        sound.hatGespielt(SoundEffekt.levelUp),
        isTrue,
        reason: 'Zur Feier spielt die Fanfare.',
      );
      expect(
        sprache.hatGesprochen(KosmoTexte.levelAufstieg(2)),
        isTrue,
        reason: 'Kosmo spricht das Lob zum neuen Level.',
      );
      expect(
        find.byKey(const Key('ort_karte_geldstadt')),
        findsOneWidget,
        reason: 'Die Feier liegt über der Spielwelt.',
      );

      // „Weiter!“ bestätigt die Feier – dauerhaft im Spielstand.
      await tester.tap(find.byKey(const Key('levelup_weiter')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('levelup_feier')), findsNothing);
      expect(
        find.text('Level 2'),
        findsOneWidget,
        reason: 'Das HUD zeigt danach das neue Level (AK27).',
      );
      final stand = await GameState.laden(persistenz);
      expect(stand.levelAufstiegAusstehend, isFalse);
      expect(stand.xp, 120);
    },
  );

  testWidgets(
    'Eine ungefeierte Level-Feier überlebt den App-Neustart (AK28, AK32)',
    (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      // Spielstand mit fälliger, noch ungefeierter Feier (z. B. App während
      // der Feier geschlossen): 120 XP, Flag gesetzt.
      final (_, sprache) = await appStarten(
        tester,
        persistenz: persistenz,
        xp: 120,
        levelAufstiegAusstehend: true,
      );

      // Auch nach dem Neustart feiert die Spielwelt den Aufstieg.
      expect(find.byKey(const Key('levelup_feier')), findsOneWidget);
      expect(sprache.hatGesprochen(KosmoTexte.levelAufstieg(2)), isTrue);

      await tester.tap(find.byKey(const Key('levelup_weiter')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        (await GameState.laden(persistenz)).levelAufstiegAusstehend,
        isFalse,
      );
    },
  );

  testWidgets(
    'Sparziel außerhalb der Bank erreicht: die Bank feiert beim Betreten (AK23, Review AP7)',
    (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      // 440 Cent im Schwein: eine Sparabenteuer-Runde (80 ct) übersteigt das
      // Ziel von 5,00 € – die Bank war dabei nicht offen.
      final (sound, _) = await appStarten(
        tester,
        persistenz: persistenz,
        sparschweinCent: 440,
      );
      final stand = standAusBaum(tester);

      await tester.tap(find.byKey(const Key('ort_karte_bank')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: '4,40 € sind noch nicht am Ziel.',
      );

      await stand.insSparschweinLegen(80);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      // Die Feier erscheint in der Bank, obwohl das Ziel außerhalb erreicht
      // wurde – und bleibt über den Neustart hinweg fällig.
      expect(find.byKey(const Key('sparziel_feier')), findsOneWidget);
      expect(find.text('Dein Sparziel ist erreicht!'), findsOneWidget);
      expect(sound.hatGespielt(SoundEffekt.erfolg), isTrue);
      expect((await GameState.laden(persistenz)).sparzielUngefeiert, isTrue);

      await tester.tap(find.byKey(const Key('sparziel_feier_weiter')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('sparziel_feier')), findsNothing);
      expect(
        (await GameState.laden(persistenz)).sparzielUngefeiert,
        isFalse,
        reason: 'Bestätigt ist bestätigt – keine zweite Feier.',
      );
    },
  );
}


/// Rakete der Level-Feier (Issue „Level-Aufstieg-Feier im Querformat: Rakete
/// verdeckt Kopfzeile“, AP1 – Akzeptanzkriterien 1, 2 und 3): Die Rakete ist
/// 110 dp klein (vorher 170), sitzt als Halbbadge auf der Kartenoberkante und
/// gleitet zu Beginn 10 dp zu ihrem Anker – innerhalb des Korridors überdeckt
/// sie weder einen Text der Karte noch die Kopfzeile des Screens dahinter.
///
/// Die Feier wird isoliert über einem Bildschirm-Inhalt aufgebaut (die Karte
/// hängt nur von `level` und `beimWeiter` ab), damit die Animation Schritt
/// für Schritt getaktet werden kann: Erster Frame = 0 %, danach je ein
/// Viertel der Dauer (550 ms) = 25, 50, 75 und 100 %.
///
/// „Überdeckt nicht“ heißt rechteckbasiert (Kriterium 2): Das Rechteck der
/// Rakete schneidet kein Text-Rechteck – in jeder Phase der Animation, nicht
/// nur am Ende. Dazu die Mal-Reihenfolge im Karten-Stapel: Die Rakete wird
/// nach dem Karten-Inhalt gemalt, ihre untere Hälfte bleibt auf der Karte
/// sichtbar.

void gruppeLevelupFeierAnimation() {
  const rakete = Key('levelup_rakete');
  const karte = Key('levelup_karte');
  const kosmo = Key('levelup_kosmo');

  /// Baut die Feier über einem Screen-Inhalt (wie `ScreenScaffold` es tut:
  /// Inhalt, Abdunkler-Overlay als `Positioned.fill` darüber) – oben links
  /// ein Text als Stellvertreter der Kopfzeile („20/100 XP“).
  Future<void> feierBauen(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
            children: [
              const Positioned(top: 0, left: 0, child: Text('20/100 XP')),
              LevelUpFeier(level: 2, beimWeiter: () {}),
            ],
          ),
        ),
      ),
    );
    // Frame 1 (Aufbau, Animation bei 0 %) und der erste Ticker-Schlag
    // (setzt die Startzeit, Wert bleibt 0 %) – danach zählt jede Pumpe.
    await tester.pump();
  }

  /// Rechtecke aller sichtbaren Texte: in der Karte und im Screen-Inhalt
  /// dahinter (Stellvertreter der Kopfzeile).
  List<Rect> textRechtecke(WidgetTester tester) => [
    for (final element in find.byType(RichText).evaluate())
      tester.getRect(find.byElementPredicate((e) => identical(e, element))),
  ];

  /// Mal-Reihenfolge im Karten-Stapel: Index des Karten-Inhalts und der
  /// Rakete.
  ({int inhalt, int rakete}) stapelReihenfolge(WidgetTester tester) {
    final raketeRo = tester.renderObject(find.byKey(rakete));
    final inhaltRo = tester.renderObject(
      find.descendant(of: find.byKey(karte), matching: find.byType(Column)),
    );
    final stapel = _stapelUm(raketeRo, inhaltRo)!;
    final kinder = stapel.getChildrenAsList();
    return (
      inhalt: kinder.indexOf(_kindUnter(inhaltRo, stapel)),
      rakete: kinder.indexOf(_kindUnter(raketeRo, stapel)),
    );
  }

  group('Endposition der Rakete (AP1, Kriterien 1 und 2)', () {
    for (final groesse in pruefgroessen) {
      testWidgets(
        'Rakete endet als 110-dp-Halbbadge auf der Kartenoberkante, mittig, '
        'ohne Text oder Kopfzeile zu überdecken — ${groesse.name} (AK1, AK2)',
        (tester) async {
          alsAufloesung(tester, groesse.groesse);
          await feierBauen(tester);
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            tester.hasRunningAnimations,
            isFalse,
            reason: 'Die Animation ist endlich – geprüft wird der Endzustand.',
          );

          final rect = tester.getRect(find.byKey(rakete));
          final kartenRect = tester.getRect(find.byKey(karte));
          final kosmoRect = tester.getRect(find.byKey(kosmo));
          final bildschirm = Offset.zero & groesse.groesse;
          const ueberstand = FeierLayout.raketeUeberstand;

          // Kriterium 1: Größe und Platzierung.
          expect(
            rect.size,
            const Size.square(FeierLayout.raketeGroesse),
            reason: 'Die Rakete ist 110 dp klein (vorher 170 dp).',
          );
          expect(
            rect.top,
            closeTo(kartenRect.top - ueberstand, 0.5),
            reason:
                'Die halbe Rakete ragt über die Kartenoberkante: Anker '
                '$ueberstand dp über dem Rand (Halbbadge).',
          );
          expect(
            rect.bottom,
            closeTo(kartenRect.top + ueberstand, 0.5),
            reason: 'Die andere Hälfte liegt auf der Karte.',
          );
          expect(
            rect.center.dx,
            closeTo(kartenRect.center.dx, 0.5),
            reason: 'Die Rakete sitzt mittig auf der Kartenoberkante.',
          );
          expect(
            bildschirm.contains(rect.topLeft) &&
                bildschirm.contains(rect.bottomRight),
            isTrue,
            reason: 'Die Rakete liegt vollständig im Bild ($rect).',
          );

          // Kriterium 2: kein Text unter der Rakete – in der Karte und im
          // Screen dahinter (Stellvertreter der Kopfzeile).
          for (final text in textRechtecke(tester)) {
            expect(
              rect.overlaps(text),
              isFalse,
              reason: 'Die Rakete ($rect) überdeckt den Text $text.',
            );
          }
          final titel = tester.getRect(find.byKey(const Key('levelup_titel')));
          expect(
            titel.top - rect.bottom,
            closeTo(FeierLayout.kartenInnenOben - ueberstand, 0.5),
            reason:
                'Zwischen der Unterkante der Rakete und dem ersten Text '
                'bleiben 17 dp Luft (Karten-Innenabstand oben 72 dp).',
          );

          // Kosmo über der Rakete, nicht auf ihr oder der Karte.
          expect(
            rect.top - kosmoRect.bottom,
            closeTo(FeierLayout.kosmoAbstand, 0.5),
            reason: 'Kosmo sitzt mit 12 dp Luft über der Rakete.',
          );
          expect(
            kosmoRect.overlaps(kartenRect),
            isFalse,
            reason: 'Kosmo steht über der Karte, nicht auf ihr.',
          );
          expect(
            kosmoRect.center.dx,
            closeTo(kartenRect.center.dx, 0.5),
            reason: 'Kosmo steht mittig.',
          );

          // Kriterium 1: „Weiter!“ vollständig im Bild.
          final weiter = tester.getRect(find.byKey(const Key('levelup_weiter')));
          expect(
            bildschirm.contains(weiter.topLeft) &&
                bildschirm.contains(weiter.bottomRight),
            isTrue,
            reason: 'Der „Weiter!“-Knopf ($weiter) liegt im Bild.',
          );
        },
      );
    }
  });

  testWidgets(
    'Sampling 0/25/50/75/100 % der Animation: Rakete bleibt im Korridor '
    '(Anker bis 10 dp darunter), überdeckt keinen Text, die Karte steht still '
    '(AK2, AK3)',
    (tester) async {
      alsAufloesung(tester, pruefgroessen.first.groesse);
      await feierBauen(tester);

      final karteRect = tester.getRect(find.byKey(karte));
      const anker = -FeierLayout.raketeUeberstand;
      // Erwartete Oberkante der Rakete relativ zur Karte bei Fortschritt v
      // (easeInCubic): 10 dp unter dem Anker → Anker.
      double erwartetRelativ(double v) =>
          anker +
          FeierLayout.raketeKorridor * (1 - Curves.easeInCubic.transform(v));

      final viertel = LevelUpFeier.flugDauer ~/ 4;
      final samples = <double>[];
      for (var schritt = 0; schritt <= 4; schritt++) {
        if (schritt > 0) await tester.pump(viertel);
        final v = schritt / 4;
        final rect = tester.getRect(find.byKey(rakete));
        samples.add(rect.top);

        // Korridor: nie über dem Anker, nie tiefer als 10 dp darunter.
        expect(
          rect.top,
          greaterThanOrEqualTo(karteRect.top + anker - 0.5),
          reason: '$v: Die Rakete ($rect) ragt über den Anker hinaus.',
        );
        expect(
          rect.top,
          lessThanOrEqualTo(
            karteRect.top + anker + FeierLayout.raketeKorridor + 0.5,
          ),
          reason: '$v: Die Rakete ($rect) verlässt den Korridor nach unten.',
        );
        expect(
          rect.top,
          closeTo(karteRect.top + erwartetRelativ(v), 0.5),
          reason:
              '$v: Die Animation folgt der getakteten Zeit (Dauer und Kurve '
              'unverändert, easeInCubic).',
        );
        // In jeder Phase: kein Text unter der Rakete.
        for (final text in textRechtecke(tester)) {
          expect(
            rect.overlaps(text),
            isFalse,
            reason: '$v: Die Rakete ($rect) überdeckt den Text $text.',
          );
        }
        // Die Karte steht still (nur die Rakete gleitet).
        expect(tester.getRect(find.byKey(karte)), karteRect);
        // Mal-Reihenfolge: Die Rakete wird nach dem Karten-Inhalt gemalt –
        // ihre untere Hälfte bleibt auf der Karte sichtbar.
        final reihenfolge = stapelReihenfolge(tester);
        expect(
          reihenfolge.rakete,
          greaterThan(reihenfolge.inhalt),
          reason: '$v: Die Rakete liegt im Karten-Stapel über dem Inhalt.',
        );
      }

      // Die Bewegung geht nach oben, ohne umzukehren …
      for (var i = 1; i < samples.length; i++) {
        expect(
          samples[i],
          lessThanOrEqualTo(samples[i - 1]),
          reason: 'Die Rakete gleitet durchgehend nach oben ($samples).',
        );
      }
      expect(
        samples.last,
        lessThan(samples.first),
        reason: 'Die Rakete hat sich vom Start (10 dp tiefer) zum Anker bewegt.',
      );
      // … und endet am Anker. Bei genau 100 % steht die Rakete am Ziel; der
      // Controller meldet den Abschluss erst im Ticker-Schlag danach (Flutter
      // gilt eine Animation erst nach Ablauf der Dauer als fertig). Ein Frame
      // später läuft nichts mehr.
      await tester.pump(const Duration(milliseconds: 1));
      expect(
        tester.hasRunningAnimations,
        isFalse,
        reason: 'Nach 100 % ist die Animation beendet.',
      );
      expect(
        tester.getRect(find.byKey(rakete)).top,
        closeTo(karteRect.top + anker, 0.5),
        reason: 'Die Rakete bleibt am Anker stehen (Halbbadge).',
      );
    },
  );
}

/// Der nächste `RenderStack` über [a], der auch [b] enthält.
RenderStack? _stapelUm(RenderObject a, RenderObject b) {
  RenderObject? p = a.parent;
  while (p != null) {
    if (p is RenderStack) {
      final kinder = p.getChildrenAsList();
      if (kinder.any((k) => k == b || _istVorfahre(k, b))) return p;
    }
    p = p.parent;
  }
  return null;
}

/// Das direkte Kind von [stapel], in dem [ro] liegt.
RenderBox _kindUnter(RenderObject ro, RenderStack stapel) {
  RenderObject p = ro;
  while (p.parent != stapel) {
    p = p.parent!;
  }
  return p as RenderBox;
}

bool _istVorfahre(RenderObject vorfahre, RenderObject kind) {
  RenderObject? p = kind.parent;
  while (p != null) {
    if (identical(p, vorfahre)) return true;
    p = p.parent;
  }
  return false;
}


void gruppeServicesFakes() {
  group('InMemoryPersistence', () {
    test('load liefert null, wenn noch nichts gespeichert wurde', () async {
      final persistenz = InMemoryPersistence();
      expect(await persistenz.load(), isNull);
    });

    test('save und load geben die gespeicherten Daten zurück', () async {
      final persistenz = InMemoryPersistence();
      await persistenz.save({
        'charakter': {'frisur': 1, 'haarfarbe': 3},
        'taschengeldCent': 200,
        'sterne': 2,
      });

      final geladen = await persistenz.load();

      expect(geladen, isNotNull);
      expect(geladen!['taschengeldCent'], 200);
      expect((geladen['charakter'] as Map<String, Object?>)['frisur'], 1);
    });

    test('load liefert eine Kopie, Änderungen am Original bleiben draußen',
        () async {
      final persistenz = InMemoryPersistence();
      final verschachtelt = <String, Object?>{'sterne': 1};
      await persistenz.save({'werte': verschachtelt});
      verschachtelt['sterne'] = 99;

      final geladen = await persistenz.load();
      expect((geladen!['werte'] as Map<String, Object?>)['sterne'], 1);
    });

    test('clear entfernt den Spielstand', () async {
      final persistenz = InMemoryPersistence();
      await persistenz.save({'taschengeldCent': 200});
      await persistenz.clear();
      expect(await persistenz.load(), isNull);
    });

    test('saveCalls zählt mit – Grundlage für „sofort gesichert“ (Anf. 13)',
        () async {
      final persistenz = InMemoryPersistence();
      await persistenz.save({});
      await persistenz.save({});
      expect(persistenz.saveCalls, 2);
    });

    test('speichern schreibt den Stand des Callbacks sofort wie save (AP2)',
        () async {
      final persistenz = InMemoryPersistence();
      await persistenz.speichern(() => {'xp': 7});
      expect((await persistenz.load())!['xp'], 7,
          reason: 'Ohne Warteschlange gilt der Stand zum Aufrufzeitpunkt.');
      expect(persistenz.saveCalls, 1,
          reason: 'speichern läuft über save und zählt mit.');
    });
  });

  group('FakeSpeechService', () {
    test('speak zeichnet Aufrufe auf (AK11)', () async {
      final sprache = FakeSpeechService();
      await sprache.speak('Willkommen bei MünzRakete!');
      await sprache.speak('Wirf die Münze ins Sparschwein.');

      expect(sprache.aufrufe, [
        'Willkommen bei MünzRakete!',
        'Wirf die Münze ins Sparschwein.',
      ]);
      expect(sprache.hatGesprochen('Willkommen bei MünzRakete!'), isTrue);
      expect(sprache.hatGesprochen('Unbekannter Text'), isFalse);
    });

    test('ist für Tests stets verfügbar', () async {
      expect(FakeSpeechService().verfuegbar, isTrue);
    });
  });

  group('FakeSoundService', () {
    test('play zeichnet Aufrufe auf (AK16)', () async {
      final sound = FakeSoundService();
      await sound.play(SoundEffekt.klick);
      await sound.play(SoundEffekt.erfolg);

      expect(sound.abgespielt, [SoundEffekt.klick, SoundEffekt.erfolg]);
      expect(sound.hatGespielt(SoundEffekt.erfolg), isTrue);
      expect(sound.hatGespielt(SoundEffekt.muenze), isFalse);
    });
  });
}


/// Prüft die Produktiv-Sprachausgabe gegen einen gemockten `flutter_tts`-
/// MethodChannel: So ist nachweisbar, dass deutsche Sprache eingestellt und
/// der Hinweis tatsächlich an das System-TTS übergeben wird (AK11/AK12),
/// ohne ein echtes Gerät.

void gruppeTtsSpeech() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const kanal = MethodChannel('flutter_tts');
  late List<MethodCall> aufrufe;
  late bool spracheVerfuegbar;

  setUp(() {
    aufrufe = [];
    spracheVerfuegbar = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(kanal, (aufruf) async {
      aufrufe.add(aufruf);
      switch (aufruf.method) {
        case 'isLanguageAvailable':
          return spracheVerfuegbar;
        default:
          return 1;
      }
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(kanal, null);
  });

  test('stellt Deutsch ein und übergibt den Text an das System-TTS',
      () async {
    final dienst = TtsSpeechService();
    await dienst.speak('Hallo, ich bin Kosmo.');

    expect(dienst.verfuegbar, isTrue);
    expect(
      aufrufe.any(
        (a) => a.method == 'setLanguage' && a.arguments == 'de-DE',
      ),
      isTrue,
      reason: 'Deutsche Sprache muss eingestellt sein.',
    );
    expect(
      aufrufe.any(
        (a) => a.method == 'speak' && a.arguments == 'Hallo, ich bin Kosmo.',
      ),
      isTrue,
      reason: 'Der Hinweis muss an das System-TTS übergeben werden.',
    );
  });

  test('ohne deutsche Stimme bleibt das Spiel nutzbar und spricht nicht',
      () async {
    spracheVerfuegbar = false;
    final dienst = TtsSpeechService();
    await dienst.speak('Du hörst mich nicht.');

    expect(dienst.verfuegbar, isFalse);
    expect(
      aufrufe.any((a) => a.method == 'speak'),
      isFalse,
      reason: 'Ohne Engine darf kein Sprech-Aufruf passieren.',
    );
  });
}


void gruppeAppNavigation() {
  group('MuenzRaketeApp Navigation (AK4)', () {
    late FakeSoundService sound;

    setUp(() {
      sound = FakeSoundService();
    });

    testWidgets('App startet auf dem Start-Screen mit Titel und Start-Button',
        (tester) async {
      await tester.pumpWidget(MuenzRaketeApp(sound: sound));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(find.text('MünzRakete'), findsOneWidget);
      expect(find.byKey(const Key('start_button')), findsOneWidget);
    });

    testWidgets('Start-Button führt in die Spielwelt und löst einen Klick aus',
        (tester) async {
      await tester.pumpWidget(MuenzRaketeApp(sound: sound));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      await tester.tap(find.byKey(const Key('start_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await alterBeantworten(tester, 7); // Altersabfrage (AP2)

      expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
      expect(sound.hatGespielt(SoundEffekt.klick), isTrue);
    });

    testWidgets('Von der Spielwelt führt der Haus-Button zurück zum Start',
        (tester) async {
      await tester.pumpWidget(MuenzRaketeApp(sound: sound));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      await tester.tap(find.byKey(const Key('start_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await alterBeantworten(tester, 7); // Altersabfrage (AP2)
      await tester.tap(find.byKey(const Key('welt_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(find.byKey(const Key('start_button')), findsOneWidget);
    });

    testWidgets('unbekannte Route landet auf dem Start-Screen', (tester) async {
      await tester.pumpWidget(MuenzRaketeApp(sound: sound));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      // Bewusst ohne await: pushNamed erfüllt sein Future erst beim Poppen
      // der Route – hier wird aber nur geschaut, was beim Öffnen erscheint.
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .pushNamed('/unbekannt');
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      // Der Fallback ist ein weiterer Start-Screen auf dem Stapel; der
      // darunterliegende ist offstage und wird von Findern ignoriert.
      expect(find.byKey(const Key('start_button')), findsOneWidget);
      expect(find.text('MünzRakete'), findsOneWidget);
    });

    test('Ort-Routen folgen dem Muster /ort/<id> (Vorbereitung AP3)', () {
      expect(MrRoutes.ort('geldstadt'), '/ort/geldstadt');
      expect(MrRoutes.ort('bank'), '/ort/bank');
      expect(MrRoutes.start, '/');
      expect(MrRoutes.welt, '/welt');
    });
  });
}


/// Vollbild (Issue „Statusleiste und Benachrichtigungen bleiben im Spiel
/// sichtbar“, AP1 – Akzeptanzkriterium 1): Beim Start sendet die App den
/// immersiven Modus (`SystemUiMode.immersiveSticky`) an das Gerät, damit
/// Status- und Navigationsleiste im Spiel nicht sichtbar sind.
///
/// Geprüft über den echten Einstieg `main()`: Der Platform-Kanal
/// „flutter/platform“ (SystemChrome) bekommt einen aufzeichnenden Handler;
/// das Gerät selbst ist wie in der Fehlerberichte-Abnahme nachgebildet
/// (`geraetNachbilden`: Verzeichnisse, TTS, Sound-Player), damit die App mit
/// ihren produktiven Diensten startet. Belegt wird, dass der Vollbild-Modus
/// gesendet wird – und zwar nach der Ausrichtung, wie es das Issue vorgibt.
///
/// AP2 (Akzeptanzkriterien 5 und 7): Das Vollbild hält auch über einen
/// Hintergrundwechsel – `app.dart` meldet einen `WidgetsBindingObserver` an,
/// der bei `AppLifecycleState.resumed` den Modus erneut setzt – und die
/// `SafeArea`-Ränder aller Screens bleiben, damit nichts unter Kamera-
/// Ausschnitt oder Gestenleiste rutscht. Der Lebenszyklus-Wechsel läuft wie
/// unter Android über `handleAppLifecycleStateChanged` (inactive → paused
/// beim Weggehen, inactive → resumed beim Zurückkommen); dass die App
/// wirklich aus dem Baum ist, prüft das Entfernen der Wurzel (`pumpWidget`).
void gruppeVollbild() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Pumpt, bis [bereit] zutrifft – zwischen den Schritten bekommt der echte
  /// Event-Loop Zeit für Datei-Zugriffe und Asset-Laden.
  Future<void> warteBis(WidgetTester tester, bool Function() bereit) async {
    for (var versuch = 0;
        versuch < 300 && !bereit();
        versuch++) {
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Startet die App über `main()` und wartet, bis der Start-Screen steht.
  Future<void> appStarten(WidgetTester tester) async {
    tester.binding.scheduleFrame();
    await tester.pump();
    await tester.runAsync(() async {
      await app.main();
      // runApp hängt den Baum an, der Spielstand wird aus der Datei geladen.
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await warteBis(
      tester,
      () => find.byKey(const Key('start_button')).evaluate().isNotEmpty,
    );
  }

  /// Temporärer Gerätespeicher mit automatischer Bereinigung.
  Directory geraeteSpeicher(String praefix) {
    final speicher = Directory.systemTemp.createTempSync(praefix);
    addTearDown(() {
      try {
        speicher.delete(recursive: true);
      } on FileSystemException {
        // Reste im Temporärverzeichnis sind für die Prüfung ohne Belang.
      }
    });
    return speicher;
  }

  /// Fire HD 10 quer (1920×1200 px, DPR 1,5 → 1280×800 dp).
  void alsFireHd10(WidgetTester tester) {
    tester.view.physicalSize = const Size(1920, 1200);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// Die bei SystemChrome („flutter/platform“) aufgezeichneten Aufrufe mit
  /// der Methode [methode].
  List<MethodCall> systemChromeAufrufe(List<MethodCall> aufrufe, String methode) =>
      aufrufe.where((a) => a.method == methode).toList();

  test('vollbildAktivieren() sendet genau SystemUiMode.immersiveSticky', () async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final aufrufe = <MethodCall>[];
    messenger.setMockMethodCallHandler(SystemChannels.platform, (aufruf) async {
      aufrufe.add(aufruf);
      return 1;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await vollbildAktivieren();

    expect(
      aufrufe.map((a) => a.method).toList(),
      ['SystemChrome.setEnabledSystemUIMode'],
      reason: 'Der Aufruf setzt genau den System-UI-Modus, nichts anderes '
          '(AK1).',
    );
    expect(
      aufrufe.single.arguments,
      'SystemUiMode.immersiveSticky',
      reason: 'Gesendet wird SystemUiMode.immersiveSticky (AK1): Leisten '
          'bleiben weg, Wischen vom Rand blendet sie kurz ein '
          '(Argumente: ${aufrufe.single.arguments}).',
    );
  });

  testWidgets(
    'AK1: Beim Start sendet die App SystemUiMode.immersiveSticky an das Gerät '
    '– nach der Querformat-Ausrichtung',
    (tester) async {
      alsFireHd10(tester);
      geraetNachbilden(geraeteSpeicher('muenzrakete_vollbild_start_'));

      // SystemChrome (flutter/platform) aufzeichnen: jeden Aufruf mit Methode
      // und Argumenten festhalten, das Gerät antwortet mit Erfolg.
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final aufrufe = <MethodCall>[];
      messenger.setMockMethodCallHandler(SystemChannels.platform, (aufruf) async {
        aufrufe.add(aufruf);
        return 1;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );

      await appStarten(tester);
      expect(
        find.byKey(const Key('start_button')),
        findsOneWidget,
        reason: 'Die App ist über den echten Einstieg gestartet.',
      );

      final modus = systemChromeAufrufe(aufrufe, 'SystemChrome.setEnabledSystemUIMode');
      expect(
        modus,
        isNotEmpty,
        reason: 'Beim Start aktiviert die App den immersiven Vollbild-Modus – '
            'Status- und Navigationsleiste bleiben im Spiel weg (AK1). '
            'Gesendete SystemChrome-Aufrufe: '
            '${aufrufe.map((a) => a.method).join(', ')}',
      );
      expect(
        modus.last.arguments,
        'SystemUiMode.immersiveSticky',
        reason: 'Gesendet wird genau SystemUiMode.immersiveSticky (AK1): '
            'Leisten bleiben weg, Wischen vom Rand blendet sie kurz ein '
            '(Argumente: ${modus.last.arguments}).',
      );
      expect(
        modus,
        hasLength(1),
        reason: 'Beim Start wird der Modus genau einmal gesetzt '
            '(gefundene Aufrufe: ${modus.length}).',
      );

      // Reihenfolge laut Issue: nach setPreferredOrientations, vor runApp –
      // der Modus steht, bevor der erste Screen erscheint.
      final ausrichtung =
          systemChromeAufrufe(aufrufe, 'SystemChrome.setPreferredOrientations');
      expect(
        ausrichtung,
        hasLength(1),
        reason: 'Die Querformat-Ausrichtung wird beim Start weiter genau einmal '
            'gesetzt.',
      );
      expect(
        aufrufe.indexOf(modus.single),
        greaterThan(aufrufe.indexOf(ausrichtung.single)),
        reason: 'vollbildAktivieren() läuft nach setPreferredOrientations (AK1).',
      );
      expect(
        find.byKey(const Key('start_button')),
        findsOneWidget,
        reason: 'Der erste Screen erscheint nach dem Vollbild-Aufruf: '
            'der Modus stand vor dem ersten Frame.',
      );

      // Die Sound-Player des produktiven Starts warten auf ein „prepared“ des
      // (nachgebildeten) Geräts, das nie kommt – ihre Vorbereitungs-Frist
      // (30 s) läuft ab, bevor der Test endet.
      await tester.pump(const Duration(seconds: 31));
    },
  );

  testWidgets(
    'AK5: Rückkehr aus dem Hintergrund – nach resumed sendet die App '
    'SystemUiMode.immersiveSticky erneut an das Gerät, nur bei resumed, bei '
    'jedem Wechsel, und nicht mehr nach dem Entfernen aus dem Baum',
    (tester) async {
      alsFireHd10(tester);
      geraetNachbilden(geraeteSpeicher('muenzrakete_vollbild_resumed_'));

      // SystemChrome (flutter/platform) aufzeichnen – derselbe Aufzeichner
      // wie beim Start-Fall (AK1).
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final aufrufe = <MethodCall>[];
      messenger.setMockMethodCallHandler(SystemChannels.platform, (aufruf) async {
        aufrufe.add(aufruf);
        return 1;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );

      /// Die Aufrufe, die den System-UI-Modus festlegen oder die Leisten
      /// zurückholen würden.
      Iterable<MethodCall> modusAufrufe() => aufrufe.where(
            (a) => const {
              'SystemChrome.setEnabledSystemUIMode',
              'SystemChrome.setEnabledSystemUIOverlays',
              'SystemChrome.restoreSystemUIOverlays',
            }.contains(a.method),
          );

      /// Meldet [zustaende] nacheinander an die App – wie unter Android:
      /// inactive → paused beim Weggehen, inactive → resumed beim Zurückkommen
      /// (erst paused, dann resumed: ohne Wechsel feuert der Observer nicht).
      Future<void> lebenszyklus(List<AppLifecycleState> zustaende) async {
        for (final zustand in zustaende) {
          tester.binding.handleAppLifecycleStateChanged(zustand);
          await tester.pump();
        }
      }

      // Start (AK1) und Spielen wie ein Kind: Start → „Fertig – los geht's!“
      // → Alter → Spielwelt.
      await appStarten(tester);
      await tester.tap(find.byKey(const Key('start_button')));
      await alterBeantworten(tester, 7);
      await warteBis(
        tester,
        () => find.byKey(const Key('welt_zurueck_button')).evaluate().isNotEmpty,
      );
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Das Kind spielt – die App steht im Hintergrund-Wechsel-Test '
            'in der Spielwelt.',
      );
      expect(
        modusAufrufe().map((a) => '${a.method} ${a.arguments}').toList(),
        ['SystemChrome.setEnabledSystemUIMode SystemUiMode.immersiveSticky'],
        reason: 'Ausgangslage: Beim Start wurde der Modus genau einmal gesetzt '
            '(AK1) – im Spiel selbst nicht noch einmal.',
      );

      // Weg in den Hintergrund (inactive → paused): Dort wird nichts gesendet.
      await lebenszyklus([
        AppLifecycleState.inactive,
        AppLifecycleState.paused,
      ]);
      expect(
        modusAufrufe(),
        hasLength(1),
        reason: 'Beim Weggehen (inactive, paused) bleibt es beim einen Aufruf '
            'vom Start – nur resumed setzt den Modus erneut (AK5).',
      );

      // Zurück (inactive → resumed): Der Modus geht erneut an das Gerät.
      await lebenszyklus([
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      expect(
        modusAufrufe(),
        hasLength(2),
        reason: 'Nach resumed hat die App den immersiven Modus ein zweites '
            'Mal gesendet (AK5) – gefunden: ${modusAufrufe().length} Aufrufe.',
      );
      expect(
        modusAufrufe().last.arguments,
        'SystemUiMode.immersiveSticky',
        reason: 'Erneut gesendet wird genau SystemUiMode.immersiveSticky (AK5): '
            'Leisten bleiben weg (Argumente: ${modusAufrufe().last.arguments}).',
      );

      // Kein einmaliger Effekt: Der nächste Wechsel setzt erneut.
      await lebenszyklus([
        AppLifecycleState.inactive,
        AppLifecycleState.paused,
      ]);
      await lebenszyklus([
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      expect(
        modusAufrufe(),
        hasLength(3),
        reason: 'Jede Rückkehr aus dem Hintergrund setzt den Modus erneut '
            '(AK5) – gefunden: ${modusAufrufe().length} Aufrufe.',
      );
      expect(
        modusAufrufe().map((a) => '${a.method} ${a.arguments}').toSet(),
        {'SystemChrome.setEnabledSystemUIMode SystemUiMode.immersiveSticky'},
        reason: 'Nie wurde ein anderer Modus gesendet oder die Leisten '
            'zurückgeholt (AK5): Die App bleibt im Vollbild.',
      );

      // Die App verschwindet aus dem Baum (anderer Baum, wie pumpWidget es
      // macht): Der Observer ist abgemeldet – resumed erreicht keinen toten
      // Zustand mehr.
      await tester.pumpWidget(const SizedBox());
      await lebenszyklus([
        AppLifecycleState.inactive,
        AppLifecycleState.paused,
      ]);
      await lebenszyklus([
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      expect(
        modusAufrufe(),
        hasLength(3),
        reason: 'Nach dem Entfernen der App aus dem Baum reagiert sie nicht '
            'mehr auf resumed – der Observer ist in dispose abgemeldet.',
      );
      expect(
        tester.takeException(),
        isNull,
        reason: 'Weder der Lebenszyklus-Wechsel noch das Entfernen wirft einen '
            'Fehler.',
      );

      // Die Sound-Player des produktiven Starts warten auf ein „prepared“ des
      // (nachgebildeten) Geräts, das nie kommt – ihre Vorbereitungs-Frist
      // (30 s) läuft ab, bevor der Test endet.
      await tester.pump(const Duration(seconds: 31));
    },
  );

  testWidgets(
    'AK7: SafeArea ist in allen Screens vorhanden – Start, Altersabfrage, '
    'Spielwelt, Garderobe, Eltern-Sperre, Eltern-Bereich, jeder Ort und jedes '
    'Minispiel',
    (tester) async {
      alsFireHd10(tester);
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();

      /// Startet die App mit [speicher] – frische Wurzel wie nach einem
      /// App-Neustart – und wartet, bis der Spielstand steht.
      Future<void> appStartenMit(PersistenceService speicher) async {
        await tester.pumpWidget(
          MuenzRaketeApp(
            key: UniqueKey(),
            sound: sound,
            sprache: sprache,
            persistenz: speicher,
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
      }

      /// Der Screen oben auf dem Stapel respektiert die Safe-Area.
      void pruefeSafeArea(String screen) {
        expect(
          find.byType(SafeArea),
          findsWidgets,
          reason: '„$screen“ liegt in einer SafeArea – nichts rutscht unter '
              'Kamera-Ausschnitt oder Gestenleiste (AK7).',
        );
      }

      bool sichtbar(String schluessel) =>
          find.byKey(Key(schluessel)).evaluate().isNotEmpty;

      // 1. Erster Start ohne Spielstand: die Charaktererstellung.
      await appStartenMit(InMemoryPersistence());
      expect(
        find.byKey(const Key('start_button')),
        findsOneWidget,
        reason: 'Ohne Spielstand startet die App im Start-Screen.',
      );
      pruefeSafeArea('Start-Screen');

      // 2. Spielstand ohne Alter (Altstand): die einmalige Altersabfrage –
      //    direkt so gespeichert, weil die App selbst immer ein Alter setzt.
      final altstand = InMemoryPersistence();
      final vorlage = GameState(
        persistenz: altstand,
        character: const Character(),
      );
      await altstand.speichern(() => {...vorlage.toJson(), 'alter': null});
      await appStartenMit(altstand);
      expect(
        find.byKey(const Key('alters_abfrage_screen')),
        findsOneWidget,
        reason: 'Ohne Alter startet die App in der Altersabfrage.',
      );
      pruefeSafeArea('Altersabfrage');

      // 3. Mit Spielstand und Alter: die Spielwelt – und von dort aus jeder
      //    weitere Screen über seine Route (Garderobe, Eltern-Sperre und
      //    -Bereich, jeder Ort aus der Registry, jedes Minispiel aus der
      //    Registry).
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz);
      await stand.charakterErstellen(const Character());
      await stand.alterSetzen(7);
      await appStartenMit(persistenz);
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Mit Alter startet die App in der Spielwelt.',
      );
      pruefeSafeArea('Spielwelt');

      final navigator =
          tester.state<NavigatorState>(find.byType(Navigator).first);
      final screens = [
        ('Garderobe', MrRoutes.ankleide, 'ankleide_screen'),
        ('Eltern-Sperre', MrRoutes.elternSperre, 'sperre_screen'),
        ('Eltern-Bereich', MrRoutes.elternBereich, 'eltern_screen'),
        for (final ort in placeRegistry.places)
          ('Ort ${ort.id}', MrRoutes.ort(ort.id), 'ort_screen_${ort.id}'),
        for (final spiel in minigameRegistry.spiele)
          (
            'Minispiel ${spiel.id}',
            MrRoutes.spiel(spiel.id),
            'spiel_screen_${spiel.id}',
          ),
      ];
      expect(
        screens.length,
        greaterThanOrEqualTo(8),
        reason: 'Garderobe, Sperre, Eltern-Bereich, drei Orte und drei '
            'Minispiele werden geprüft (gefunden: ${screens.length}).',
      );

      for (final (screen, route, schluessel) in screens) {
        // Bewusst ohne await: pushNamed erfüllt sein Future erst beim Poppen.
        unawaited(navigator.pushNamed(route));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(Key(schluessel)),
          findsOneWidget,
          reason: '„$screen“ ist über die Route $route geöffnet.',
        );
        pruefeSafeArea(screen);
        navigator.pop();
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          sichtbar('welt_zurueck_button'),
          isTrue,
          reason: 'Nach „$screen“ ist das Kind zurück in der Spielwelt.',
        );
      }
      expect(
        tester.takeException(),
        isNull,
        reason: 'Auf dem Weg durch die Screens fliegt kein Layout-Fehler.',
      );
    },
  );
}


void main() {
  gruppeAssetSound();
  gruppeAssetsGebuendelt();
  gruppeCompanion();
  gruppeDateiPersistenz();
  gruppeKosmoAudio();
  gruppeLevelupFeier();
  gruppeLevelupFeierAnimation();
  gruppeServicesFakes();
  gruppeTtsSpeech();
  gruppeAppNavigation();
  gruppeVollbild();
}
