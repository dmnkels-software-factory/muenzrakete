import 'dart:io';

import 'package:flutter/services.dart' show AssetManifest, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/money/money.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/alters_abfrage.dart';
import '../ui/helpers/spiel_oeffnen.dart' show boxenMitPraefix;
import 'sentry_kit.dart' show dartDateien, ohneKommentare;
import 'ui_kit.dart';

/// Abnahme AP8 – Ungenutzte Grafiken entfernen (Issue „Spielstand sicher
/// speichern, Fehlerberichte schlanker, Tests schneller“).
///
/// Akzeptanzkriterium 16: „assets/images/schein_50.png, schein_100.png,
/// schein_200.png und assets/images/symbole/ sind aus dem Projekt und der
/// pubspec.yaml entfernt; alle Screens zeigen weiterhin alle benötigten
/// Grafiken.“ [test]
///
/// Zum Ordner `assets/images/symbole/`: Der Auftrag des Owners hebt die
/// Aufräumliste mit „sofern nirgends verwendet“ auf. Die 26 Symbole dieses
/// Ordners zeigt die App über `SymbolBild` überall (Sterne, Zurück-Knopf,
/// Vorlesen …) – er wird gebraucht, und die zweite Hälfte des Kriteriums
/// („alle Screens zeigen weiterhin alle benötigten Grafiken“) verlangt seinen
/// Bleib. Darum prüft diese Datei beides: Die drei ungenutzten Scheine sind
/// weg, der Symbol-Ordner bleibt vollständig und gebündelt.
///
/// Sechs Sichtweisen:
///
/// 1. **Entfernt** – schein_50/100/200 liegen weder unter `assets/` noch in
///    `pubspec.yaml` noch im Bündel der laufenden App.
/// 2. **Nichts hängt in der Luft** – jede Grafik, die der App-Quelltext
///    anfordert, liegt im Projekt, ist in `pubspec.yaml` gebündelt und im
///    Bündel; im Projekt liegen genau die Scheine, die das Spiel kennt.
/// 3. **Jedes Geldstück, jedes Symbol** – die acht Münzen, die drei Scheine
///    und alle 26 Symbole dekodieren ihr Bild aus dem Bündel.
/// 4. **Gespielt** – ein Kind öffnet die App zum ersten Mal und geht alle
///    Orte und Minispiele durch (Altersabfrage, Einkauf bis zur Belohnung,
///    Geldstadt, Bank, Sparabenteuer, Start-Screen, Neustart): Auf jedem
///    Bildschirm hat jede sichtbare Grafik ihr Bild (keine leere Fläche,
///    kein „Unable to load asset“).
/// 5. **Scheine im Spiel** – ein Kind mit 38,00 € Taschengeld sieht in der
///    Bank die Scheine zu 5, 10 und 20 € im Geldsack, zahlt den 5-€-Schein
///    ein; nach einem Neustart liegen die übrigen Scheine noch da.
/// 6. **Feiern** – die Level-Feier erscheint mit Kosmo und Sternen, „Weiter!“
///    führt in die Spielwelt; die Sparziel-Feier zeigt Sichtweise 5.
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium, lassen keinen Test scheitern.
void main() {
  autoUpdateGoldenFiles = true;

  /// Fire HD 10 quer (1920×1200 px, DPR 1,5 → 1280×800 dp).
  void alsFireHd10(WidgetTester tester) {
    tester.view.physicalSize = const Size(1920, 1200);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// Startet die App wie ein Kind sie öffnet – nur Sound und Sprachausgabe
  /// sind aufzeichnende Fakes, der Fortschritt liegt in [persistenz]. Eine
  /// neue [sitzung] wirkt wie ein Neustart (der Spielstand wird neu geladen).
  Future<void> appStarten(
    WidgetTester tester,
    InMemoryPersistence persistenz, {
    int sitzung = 0,
  }) async {
    await tester.pumpWidget(
      MuenzRaketeApp(
        sound: FakeSoundService(),
        sprache: FakeSpeechService(),
        persistenz: persistenz,
        sitzung: sitzung,
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Das Kind tippt den Knopf mit dem Schlüssel [schluessel] an.
  Future<void> tippe(WidgetTester tester, String schluessel) async {
    final knopf = find.byKey(Key(schluessel));
    expect(
      knopf,
      findsOneWidget,
      reason: 'Der Knopf „$schluessel“ steht auf dem Bildschirm.',
    );
    await tester.tap(knopf);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Das Kind zieht mit dem Finger [von] auf [zu].
  Future<void> ziehe(WidgetTester tester, Finder von, Finder zu) async {
    final start = tester.getCenter(von);
    final ziel = tester.getCenter(zu);
    await tester.dragFrom(start, ziel - start);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  group('AK16: Ungenutzte Grafiken sind entfernt', () {
    test(
      'AK16: schein_50, schein_100 und schein_200 liegen weder unter assets/ '
      'noch in pubspec.yaml noch im Bündel der laufenden App – die Scheine, '
      'die das Spiel braucht, sind weiter gebündelt',
      () async {
        final dateien = _dateienUnter('assets');

        // 1. Projekt: keine Datei dieses Namens, nirgends unter assets/.
        for (final name in _entfernteScheine) {
          final nochDa = dateien.where((pfad) => pfad.endsWith('/$name'));
          expect(
            nochDa,
            isEmpty,
            reason:
                'AK16: $name ist aus dem Projekt entfernt (noch da: '
                '${nochDa.toList()}).',
          );
        }

        // 2. pubspec.yaml nennt die entfernten Dateien nicht mehr.
        final pubspec = ohneKommentare(
          File('${_projekt().path}/pubspec.yaml').readAsStringSync(),
        );
        for (final name in _entfernteScheine) {
          expect(
            pubspec,
            isNot(contains(name)),
            reason: 'AK16: pubspec.yaml bündelt $name nicht mehr.',
          );
        }

        // 3. Bündel der laufenden App. In einem wiederverwendeten Arbeits-
        //    Verzeichnis bleiben alte Kopien unter build/unit_test_assets
        //    stehen („flutter test“ räumt Gelöschtes nicht weg) – dann sagt
        //    das Bündel über den Projektstand nichts aus.
        final alteKopien = _alteBauKopien();
        if (alteKopien.isNotEmpty) {
          debugPrint(
            'AK16: Bündel nicht geprüft – altes Bau-Verzeichnis mit Kopien '
            'der entfernten Scheine: $alteKopien',
          );
          return;
        }
        final gebuendelt = (await AssetManifest.loadFromAssetBundle(rootBundle))
            .listAssets()
            .toSet();
        final scheineDesSpiels = {
          for (final cent in Geld.scheinwerte)
            'assets/images/schein_${cent ~/ 100}.png',
        };
        expect(
          gebuendelt,
          containsAll(scheineDesSpiels),
          reason:
              'Das Bündel ist geladen und führt die Scheine, die das '
              'Spiel anfordert.',
        );
        for (final name in _entfernteScheine) {
          expect(
            gebuendelt.where((pfad) => pfad.endsWith('/$name')),
            isEmpty,
            reason: 'AK16: $name liegt nicht mehr im Bündel.',
          );
        }
      },
    );

    test('AK16: Jede Grafik, die der App-Quelltext anfordert, liegt weiter im '
        'Projekt, ist in pubspec.yaml gebündelt und im Bündel – der '
        'Symbol-Ordner bleibt, weil die App ihn braucht', () async {
      final projekt = _projekt().path;
      final eintraege = _pubspecAssets();
      final dateien = _dateienUnter('assets');
      expect(
        eintraege,
        containsAll([
          'assets/images',
          'assets/images/charakter',
          'assets/images/symbole',
        ]),
        reason:
            'Die Grafik-Ordner der App sind in pubspec.yaml eingetragen – '
            'sonst läge nichts von ihnen im Bündel.',
      );

      final befunde = <String>[];
      final festeGrafiken = <String>{};
      final ordnerPraefixe = <String>{};

      /// Ein Ordner-Präfix (fester Ordner vor einem Platzhalter oder ein
      /// Ordner-Literal): Der Ordner muss im Projekt liegen und selbst in
      /// pubspec.yaml eingetragen sein – Unterordner bündelt Flutter nicht
      /// mit.
      void pruefeOrdner(String ordner, String quelle) {
        final name = ordner.replaceAll(RegExp(r'/+$'), '');
        ordnerPraefixe.add(ordner);
        if (!Directory('$projekt/$name').existsSync()) {
          befunde.add('$quelle: Der Ordner $name fehlt im Projekt.');
        }
        if (!eintraege.contains(name)) {
          befunde.add(
            '$quelle: Der Ordner $name ist nicht in pubspec.yaml '
            'eingetragen – seine Dateien lägen nicht im Bündel.',
          );
        }
      }

      // Zeilen- und Blockkommentare sind leer; nur Zeichenketten zählen.
      for (final datei in dartDateien('lib')) {
        final texte = _zeichenketten(ohneKommentare(datei.readAsStringSync()));
        for (final text in texte) {
          if (!text.contains('assets/images/')) continue;
          final quelle = '${datei.path}: „$text“';
          if (text.contains(r'$')) {
            // Interpoliert: Der feste Ordner vor dem Platzhalter.
            final fest = text.substring(0, text.indexOf(r'$'));
            pruefeOrdner(fest.substring(0, fest.lastIndexOf('/') + 1), quelle);
          } else if (_bildEndung.hasMatch(text)) {
            // Feste Datei: muss im Projekt liegen und gebündelt sein.
            festeGrafiken.add(text);
            if (!dateien.contains(text)) {
              befunde.add('$quelle: Die Datei fehlt im Projekt.');
            }
            if (!eintraege.contains(text) &&
                !eintraege.contains(text.substring(0, text.lastIndexOf('/')))) {
              befunde.add('$quelle: nicht in pubspec.yaml gebündelt.');
            }
          } else {
            pruefeOrdner(text, quelle);
          }
        }
      }
      expect(
        befunde,
        isEmpty,
        reason:
            'AK16: Nach dem Aufräumen fordert die App nur Grafiken an, die '
            'es weiter gibt und die gebündelt sind: ${befunde.join(' ')}',
      );
      expect(
        festeGrafiken,
        containsAll([
          'assets/images/kosmo.png',
          'assets/images/stadt.png',
          'assets/images/laden.png',
          'assets/images/geldsack.png',
          'assets/images/schwein.png',
          'assets/images/weltraum.jpg',
        ]),
        reason:
            'Der Scan findet die festen Grafiken der App (Kosmo, Stadt, '
            'Laden, Geldsack, Sparschwein, Weltraum) – sonst prüfte er '
            'ins Leere.',
      );
      expect(
        ordnerPraefixe,
        containsAll(['assets/images/', 'assets/images/symbole/']),
        reason:
            'Der Scan findet die zusammengesetzten Pfade der Münzen, '
            'Scheine, Waren, Konfetti und Symbole.',
      );

      // Scheine: Im Projekt liegen genau die, die das Spiel anfordert.
      final scheineDesSpiels = {
        for (final cent in Geld.scheinwerte)
          'assets/images/schein_${cent ~/ 100}.png',
      };
      final scheineImProjekt = dateien.where(_scheinDatei.hasMatch).toSet();
      expect(
        scheineImProjekt,
        scheineDesSpiels,
        reason:
            'AK16: Im Projekt liegen nur die Scheine, die das Spiel kennt '
            '(5, 10 und 20 €) – die ungenutzten 50, 100 und 200 € sind '
            'weg: $scheineImProjekt',
      );

      // Symbole: Der Ordner bleibt, vollständig und gebündelt.
      final symbole = {for (final symbol in Symbol.values) symbol.assetName};
      expect(
        eintraege,
        contains('assets/images/symbole'),
        reason:
            'AK16 („sofern nirgends verwendet“): Der Symbol-Ordner ist in '
            'Gebrauch und bleibt darum in pubspec.yaml eingetragen.',
      );
      expect(
        _dateienUnter('assets/images/symbole'),
        symbole,
        reason:
            'AK16: Unter assets/images/symbole/ liegt für jedes der 26 '
            'Symbole genau eine Datei – keine fehlt, keine ist verwaist.',
      );

      // Bündel der laufenden App: alles Genannte ist wirklich drin.
      final gebuendelt = (await AssetManifest.loadFromAssetBundle(rootBundle))
          .listAssets()
          .toSet();
      for (final pfad in {...festeGrafiken, ...symbole, ...scheineDesSpiels}) {
        expect(
          gebuendelt,
          contains(pfad),
          reason: 'AK16: $pfad liegt im Bündel der laufenden App.',
        );
      }
    });

    testWidgets(
      'AK16: Jedes Geldstück des Spiels – die acht Münzen und die Scheine zu '
      '5, 10 und 20 € – und jedes der 26 Symbole zeigt sein Bild aus dem '
      'Bündel; andere Scheine braucht das Spiel nicht',
      (tester) async {
        alsFireHd10(tester);
        final stuecke = [...Geld.muenzwerte, ...Geld.scheinwerte];
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Wrap(
                  children: [
                    for (final cent in stuecke)
                      GeldStueckWidget(key: ValueKey<int>(cent), cent: cent),
                    for (final symbol in Symbol.values)
                      SymbolBild(
                        symbol,
                        key: ValueKey<String>('symbol_${symbol.name}'),
                        groesse: 40,
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
        await pumpeFuerGolden(tester);

        // Jedes Geldstück und jedes Symbol hat genau ein Bild – und zwar
        // alle verschieden.
        final bilder = <String, Element>{};
        for (final element in sichtbareBilder(tester)) {
          bilder[assetPfadVon(element)] = element;
        }
        expect(
          bilder,
          hasLength(stuecke.length + Symbol.values.length),
          reason:
              'AK16: ${stuecke.length} Geldstücke und ${Symbol.values.length} '
              'Symbole zeigen je ihre eigene Grafik.',
        );
        final dateien = _dateienUnter('assets');
        for (final eintrag in bilder.entries) {
          expect(
            eintrag.key,
            startsWith('assets/images/'),
            reason: 'AK16: ${eintrag.key} ist eine gebündelte Grafik.',
          );
          expect(
            bildGeladen(eintrag.value),
            isTrue,
            reason:
                'AK16: ${eintrag.key} ist im Bündel gefunden und dekodiert – '
                'das Bild erscheint.',
          );
          expect(
            dateien,
            contains(eintrag.key),
            reason: 'AK16: ${eintrag.key} liegt im Projekt.',
          );
        }

        final scheine = bilder.keys
            .where((pfad) => pfad.startsWith('assets/images/schein_'))
            .toSet();
        expect(scheine, isNotEmpty, reason: 'Das Spiel zeigt Scheine.');
        expect(
          dateien.where(_scheinDatei.hasMatch).toSet(),
          scheine,
          reason:
              'AK16: Im Projekt liegen genau die Scheine, die das Spiel '
              'anfordert – kein verwaister (50, 100, 200 €): $scheine',
        );
      },
    );
  });

  testWidgets(
    'AK16: Kind öffnet die App zum ersten Mal und spielt nach dem Aufräumen '
    'alle Orte und Minispiele durch – auf jedem Bildschirm erscheint jede '
    'Grafik: Charakter, Kosmo, Münzen, Waren, Symbole, nichts bleibt leer',
    (tester) async {
      alsFireHd10(tester);
      final persistenz = InMemoryPersistence();
      final gesehenePfade = <String>{};
      final geseheneSymbole = <String>{};

      Future<void> pruefe(String bildschirm, {String? foto}) => _pruefeGrafiken(
        tester,
        bildschirm,
        foto: foto,
        gesehenePfade: gesehenePfade,
        geseheneSymbole: geseheneSymbole,
      );

      final welt = find.byKey(const Key('welt_zurueck_button'));
      final ortZurueck = find.byKey(const Key('ort_zurueck_button'));

      // Erster Start ohne Spielstand: Charakter-Erstellung mit Podest, Rakete
      // und den Symbol-Piktogrammen.
      await appStarten(tester, persistenz);
      expect(
        find.byKey(const Key('charakter_vorschau')),
        findsOneWidget,
        reason: 'Ohne Spielstand beginnt die App in der Charakter-Erstellung.',
      );
      await pruefe('Charakter-Erstellung', foto: 'ap8-charaktererstellung');

      // Das Kind probiert Frisur, Gesicht und Farben durch: jede Ebene des
      // Charakters kommt aus dem Bündel.
      for (final (was, schluessel) in [
        ('Frisur', 'frisur_chip_${Frisur.zipfel.name}'),
        ('Gesicht', 'gesicht_chip_${Gesichtsform.eckig.name}'),
        ('Haarfarbe', 'haarfarbe_2'),
        ('Anzugfarbe', 'anzugfarbe_3'),
      ]) {
        await tippe(tester, schluessel);
        await pruefe('Charakter-Erstellung: $was gewählt');
      }

      // Rakete → Altersabfrage → Spielwelt mit HUD, Kosmo und Orts-Kacheln.
      await tippe(tester, 'start_button');
      expect(
        find.byKey(const Key('alter_karte')),
        findsOneWidget,
        reason: 'Nach dem Raketen-Start fragt Kosmo das Alter.',
      );
      await pruefe('Altersabfrage');
      await alterBeantworten(tester, 7);
      expect(
        welt,
        findsOneWidget,
        reason: 'Nach dem Raketen-Start steht das Kind in der Spielwelt.',
      );
      await pruefe('Spielwelt', foto: 'ap8-spielwelt');

      // Garderobe: Charakter, Outfit-Kacheln und Symbole.
      await tippe(tester, 'charakter_ankleiden_button');
      expect(
        find.byKey(const Key('ankleide_screen')),
        findsOneWidget,
        reason: 'Der Garderoben-Knopf öffnet die Garderobe.',
      );
      await pruefe('Garderobe', foto: 'ap8-garderobe');
      await tippe(tester, 'ankleide_zurueck_button');
      expect(welt, findsOneWidget, reason: 'Zurück in der Spielwelt.');

      // Einkaufsladen: Ort mit Ladenszene, Minispiel mit Regal und Waren.
      await tippe(tester, 'ort_karte_einkaufsladen');
      expect(
        find.byKey(const Key('ort_screen_einkaufsladen')),
        findsOneWidget,
        reason: 'Die Kachel öffnet den Einkaufsladen.',
      );
      await pruefe('Ort Einkaufsladen');
      await tippe(tester, 'spiel_karte_einkaufsladen_bezahlen');
      expect(
        find.byKey(const Key('spiel_screen_einkaufsladen_bezahlen')),
        findsOneWidget,
        reason: 'Die Startkarte öffnet das Minispiel „Einkaufen“.',
      );
      await pruefe(
        'Minispiel Einkaufsladen: Ware wählen',
        foto: 'ap8-einkaufsladen-minispiel',
      );

      // Apfel kaufen: 2 € auf die Kasse, Wechselgeld aus der Schublade –
      // auf jedem Zwischen-Schritt sind Münzen, Kasse und Fach gezeichnet.
      await tippe(tester, 'ware_apfel');
      expect(
        find.byKey(const Key('phase_bezahlen')),
        findsOneWidget,
        reason: 'Nach der Wahl der Ware beginnt das Bezahlen.',
      );
      expect(
        find.byKey(const Key('geldstueck_200')),
        findsOneWidget,
        reason: 'Für den Apfel liegt die 2-€-Münze im Beutel.',
      );
      await pruefe('Minispiel Einkaufsladen: Bezahlen');
      await ziehe(
        tester,
        find.byKey(const Key('geldstueck_200')),
        find.byKey(const Key('kasse')),
      );
      expect(
        find.byKey(const Key('phase_wechselgeld')),
        findsOneWidget,
        reason: '2,00 € für 1,00 €: Die Wechselgeld-Phase öffnet sich.',
      );
      await pruefe('Minispiel Einkaufsladen: Wechselgeld');
      await ziehe(
        tester,
        find.byKey(const Key('schublade_100')),
        find.byKey(const Key('wechselgeld_fach')),
      );
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason: 'Der vollständige Einkauf endet in der Belohnung.',
      );
      await pruefe('Belohnung', foto: 'ap8-einkaufsladen-belohnung');

      // „Weiter!“ → Laden → Spielwelt.
      await tippe(tester, 'belohnung_weiter_button');
      expect(
        ortZurueck,
        findsOneWidget,
        reason: '„Weiter!“ führt zurück in den Einkaufsladen.',
      );
      await pruefe('Einkaufsladen nach dem Einkauf');
      await tippe(tester, 'ort_zurueck_button');
      expect(welt, findsOneWidget, reason: 'Zurück in der Spielwelt.');

      // Geldstadt: Ort mit Stadtszene, Minispiel mit Münzen und Kisten; die
      // erste Phase löst das Kind, damit auch das Regal erscheint.
      await tippe(tester, 'ort_karte_geldstadt');
      expect(
        find.byKey(const Key('ort_screen_geldstadt')),
        findsOneWidget,
        reason: 'Die Kachel öffnet die Geldstadt.',
      );
      await pruefe('Ort Geldstadt');
      await tippe(tester, 'spiel_karte_geldstadt_sortieren');
      expect(
        find.byKey(const Key('spiel_screen_geldstadt_sortieren')),
        findsOneWidget,
        reason: 'Die Startkarte öffnet das Minispiel „Geldstadt“.',
      );
      await pruefe('Minispiel Geldstadt: Zuordnen');
      for (final schluessel in boxenMitPraefix('geldstueck')) {
        await ziehe(
          tester,
          find.byKey(Key(schluessel)),
          find.byKey(
            Key('kiste_${schluessel.substring('geldstueck_'.length)}'),
          ),
        );
      }
      expect(
        find.byKey(const Key('phase_sortieren')),
        findsOneWidget,
        reason: 'Alle Stücke liegen in ihren Kisten – das Sortieren beginnt.',
      );
      await pruefe(
        'Minispiel Geldstadt: Regal',
        foto: 'ap8-geldstadt-sortieren',
      );
      await tippe(tester, 'spiel_zurueck_button');
      expect(
        ortZurueck,
        findsOneWidget,
        reason: 'Der Zurück-Knopf verlässt das Minispiel.',
      );
      await tippe(tester, 'ort_zurueck_button');
      expect(welt, findsOneWidget, reason: 'Zurück in der Spielwelt.');

      // Bank: Geldsack, Sparschwein, Minispiel-Karte; im Sparabenteuer wirft
      // das Kind eine Münze ins Schwein.
      await tippe(tester, 'ort_karte_bank');
      expect(
        find.byKey(const Key('ort_screen_bank')),
        findsOneWidget,
        reason: 'Die Kachel öffnet die Bank.',
      );
      await pruefe('Bank');
      await tippe(tester, 'bank_minigame_karte');
      expect(
        find.byKey(const Key('spiel_screen_sparabenteuer_werfen')),
        findsOneWidget,
        reason: 'Die Karte öffnet das Sparabenteuer.',
      );
      await pruefe('Minispiel Sparabenteuer');
      await ziehe(
        tester,
        find.byKey(const Key('geldstueck_100')),
        find.byKey(const Key('sparschwein_einzahlen')),
      );
      await pruefe('Minispiel Sparabenteuer: 1 € eingeworfen');
      await tippe(tester, 'spiel_zurueck_button');
      expect(
        ortZurueck,
        findsOneWidget,
        reason: 'Der Zurück-Knopf verlässt das Minispiel.',
      );
      await tippe(tester, 'ort_zurueck_button');
      expect(welt, findsOneWidget, reason: 'Zurück in der Spielwelt.');

      // Haus-Knopf → Start-Screen („Schön, dass du wieder da bist!“).
      await tippe(tester, 'welt_zurueck_button');
      expect(
        find.byKey(const Key('start_button')),
        findsOneWidget,
        reason: 'Der Haus-Knopf führt zurück zum Start-Screen.',
      );
      await pruefe('Start-Screen mit Spielstand');

      // Neustart: Der gespeicherte Charakter erscheint wieder, seine Ebenen
      // kommen erneut aus dem Bündel.
      await appStarten(tester, persistenz, sitzung: 1);
      expect(
        welt,
        findsOneWidget,
        reason: 'Nach dem Neustart landet das Kind in der Spielwelt.',
      );
      await pruefe('Spielwelt nach dem Neustart');

      // Das jüngere Kind sieht im Laden nur Apfel und Ball (Schwierigkeit nach
      // Alter). Mit zehn Jahren liegen alle drei Waren im Regal und mehr
      // verschiedene Münzen auf dem Tisch.
      final standGross = InMemoryPersistence();
      final gross = GameState(persistenz: standGross);
      await gross.charakterErstellen(const Character());
      await gross.alterSetzen(10);
      await appStarten(tester, standGross, sitzung: 2);
      await tippe(tester, 'ort_karte_einkaufsladen');
      await tippe(tester, 'spiel_karte_einkaufsladen_bezahlen');
      await pruefe('Minispiel Einkaufsladen mit zehn Jahren');
      await tippe(tester, 'spiel_zurueck_button');
      await tippe(tester, 'ort_zurueck_button');
      await tippe(tester, 'ort_karte_geldstadt');
      await tippe(tester, 'spiel_karte_geldstadt_sortieren');
      await pruefe('Minispiel Geldstadt mit zehn Jahren');

      // Der Rundgang hat alle Arten von Grafiken gezeigt – Szenen, Kosmo,
      // Waren, Münzen, Charakter-Ebenen und Symbole.
      expect(
        gesehenePfade,
        containsAll([
          'assets/images/kosmo.png',
          'assets/images/stadt.png',
          'assets/images/laden.png',
          'assets/images/geldsack.png',
          'assets/images/schwein.png',
          'assets/images/apfel.png',
          'assets/images/buch.png',
          'assets/images/ball.png',
        ]),
        reason:
            'AK16: Szenen, Kosmo, Geldsack, Sparschwein und alle drei Waren '
            'sind auf dem Bildschirm erschienen.',
      );
      expect(
        gesehenePfade
            .where((p) => p.startsWith('assets/images/charakter/'))
            .length,
        greaterThanOrEqualTo(3),
        reason: 'AK16: Die Ebenen des Charakters sind erschienen.',
      );
      expect(
        gesehenePfade
            .where((p) => p.startsWith('assets/images/muenze_'))
            .length,
        greaterThanOrEqualTo(5),
        reason: 'AK16: Verschiedene Münzen sind erschienen.',
      );
      expect(
        geseheneSymbole.length,
        greaterThanOrEqualTo(6),
        reason:
            'AK16: Die eigenen Symbole (Sterne, Knöpfe, Vorlesen …) sind '
            'weiter überall zu sehen: $geseheneSymbole',
      );
      expect(
        gesehenePfade.where(_istEntfernterSchein).toList(),
        isEmpty,
        reason: 'AK16: Kein entfernter Schein ist erschienen.',
      );
    },
  );

  testWidgets(
    'AK16: Kind mit 38,00 € Taschengeld öffnet die Bank: Die Scheine zu 5, '
    '10 und 20 € und die Münzen liegen im Geldsack, der 5-€-Schein lässt '
    'sich einzahlen – nach einem Neustart liegen die übrigen Scheine noch da',
    (tester) async {
      alsFireHd10(tester);
      final persistenz = InMemoryPersistence();
      final gesehenePfade = <String>{};
      final geseheneSymbole = <String>{};

      /// Prüft den Bildschirm und liefert die Pfade seiner sichtbaren
      /// Grafiken.
      Future<Set<String>> pruefe(String bildschirm, {String? foto}) =>
          _pruefeGrafiken(
            tester,
            bildschirm,
            foto: foto,
            gesehenePfade: gesehenePfade,
            geseheneSymbole: geseheneSymbole,
          );

      // Ein Spielstand wie nach Wochen des Spielens: 38,00 € Taschengeld –
      // die Stückelung sind drei Scheine (20, 10, 5 €) und zwei Münzen.
      final stand = GameState(
        persistenz: persistenz,
        taschengeldCent: 3800,
        sparschweinCent: 0,
        sparzielCent: 500,
      );
      await stand.charakterErstellen(const Character());
      await appStarten(tester, persistenz);
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Mit Spielstand startet die App direkt in der Spielwelt.',
      );

      // In der Bank liegen die drei Scheine und zwei Münzen im Geldsack.
      await tippe(tester, 'ort_karte_bank');
      expect(
        find.byKey(const Key('ort_screen_bank')),
        findsOneWidget,
        reason: 'Die Bank-Kachel öffnet die Bank.',
      );
      for (final cent in const [2000, 1000, 500, 200, 100]) {
        expect(
          find.byKey(Key('geldsack_$cent')),
          findsOneWidget,
          reason: 'Ein Stück zu $cent Cent liegt im Geldsack.',
        );
      }
      final sichtbar = await pruefe(
        'Bank mit Scheinen',
        foto: 'ap8-bank-scheine',
      );
      expect(
        sichtbar,
        containsAll([
          'assets/images/schein_20.png',
          'assets/images/schein_10.png',
          'assets/images/schein_5.png',
        ]),
        reason:
            'AK16: Die Scheine zu 20, 10 und 5 € sind mit ihrem Bild aus dem '
            'Bündel zu sehen: $sichtbar',
      );
      expect(
        sichtbar.where(_istEntfernterSchein).toList(),
        isEmpty,
        reason: 'AK16: Kein entfernter Schein (50, 100, 200 €) erscheint.',
      );

      // Das Kind zahlt den 5-€-Schein ein: Das Sparziel (5 €) ist erreicht,
      // die Feier erscheint mit Kosmo, Geschenk und Konfetti.
      await ziehe(
        tester,
        find.byKey(const Key('geldsack_500')),
        find.byKey(const Key('sparschwein_einzahlen')),
      );
      expect(
        find.text('5,00 € / 5,00 €'),
        findsOneWidget,
        reason: 'Der 5-€-Schein ist einmal im Schwein.',
      );
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsOneWidget,
        reason: 'Die Einzahlung erreicht das Sparziel – die Feier erscheint.',
      );
      await pruefe('Sparziel-Feier', foto: 'ap8-sparziel-feier');

      // „Juhu!“ schließt die Feier; 20-€- und 10-€-Schein liegen noch da.
      await tippe(tester, 'sparziel_feier_weiter');
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: '„Juhu!“ schließt die Sparziel-Feier.',
      );
      expect(
        find.byKey(const Key('geldsack_2000')),
        findsOneWidget,
        reason: 'Der 20-€-Schein liegt noch im Geldsack.',
      );
      expect(
        find.byKey(const Key('geldsack_500')),
        findsNothing,
        reason: 'Der eingezahlte 5-€-Schein ist weg.',
      );
      await pruefe('Bank nach der Feier');

      // Neustart der App: Das Kind öffnet sie wieder und geht in die Bank.
      await appStarten(tester, persistenz, sitzung: 1);
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Nach dem Neustart landet das Kind in der Spielwelt.',
      );
      await tippe(tester, 'ort_karte_bank');
      expect(
        find.byKey(const Key('ort_screen_bank')),
        findsOneWidget,
        reason: 'Die Bank ist nach dem Neustart wieder offen.',
      );
      expect(
        find.byKey(const Key('geldsack_2000')),
        findsOneWidget,
        reason: 'AK16: Nach dem Neustart liegt der 20-€-Schein im Geldsack.',
      );
      expect(
        find.byKey(const Key('geldsack_1000')),
        findsOneWidget,
        reason: 'AK16: Nach dem Neustart liegt der 10-€-Schein im Geldsack.',
      );
      expect(
        find.byKey(const Key('geldsack_500')),
        findsNothing,
        reason: 'Der eingezahlte 5-€-Schein bleibt im Schwein.',
      );
      final nachNeustart = await pruefe('Bank nach dem Neustart');
      expect(
        nachNeustart,
        containsAll([
          'assets/images/schein_20.png',
          'assets/images/schein_10.png',
        ]),
        reason: 'AK16: Auch nach dem Neustart zeigen die Scheine ihr Bild.',
      );
      expect(
        nachNeustart,
        isNot(contains('assets/images/schein_5.png')),
        reason: 'Der 5-€-Schein liegt nicht mehr im Geldsack.',
      );
      final gesichert = await GameState.laden(persistenz);
      expect(
        gesichert.taschengeldCent,
        3300,
        reason:
            'Der 5-€-Schein ist genau einmal aus dem Taschengeld gewandert.',
      );
      expect(
        gesichert.sparschweinCent,
        500,
        reason: 'Der 5-€-Schein liegt genau einmal im Sparschwein.',
      );
    },
  );

  testWidgets(
    'AK16: Kind öffnet die App mit fälliger Level-Feier: Kosmo, Sterne und '
    'Symbole der Feier erscheinen, „Weiter!“ führt in die Spielwelt – jede '
    'Grafik da',
    (tester) async {
      alsFireHd10(tester);
      final persistenz = InMemoryPersistence();
      final gesehenePfade = <String>{};
      final geseheneSymbole = <String>{};

      Future<Set<String>> pruefe(String bildschirm) => _pruefeGrafiken(
        tester,
        bildschirm,
        gesehenePfade: gesehenePfade,
        geseheneSymbole: geseheneSymbole,
      );

      // Ein Spielstand mit fälligem, noch ungefeiertem Aufstieg – wie nach
      // „App während der Feier geschlossen“.
      final stand = GameState(
        persistenz: persistenz,
        xp: 120,
        levelAufstiegAusstehend: true,
      );
      await stand.charakterErstellen(const Character());
      await appStarten(tester, persistenz);
      expect(
        find.byKey(const Key('levelup_feier')),
        findsOneWidget,
        reason: 'Der ungefeierte Aufstieg wird in der Spielwelt gefeiert.',
      );
      final feier = await pruefe('Level-Feier');
      expect(
        feier,
        contains('assets/images/kosmo.png'),
        reason: 'AK16: Kosmo ist auf der Level-Feier zu sehen: $feier',
      );
      expect(
        geseheneSymbole,
        isNotEmpty,
        reason: 'AK16: Die Feier zeigt ihre eigenen Symbole (Sterne, Rakete).',
      );

      // „Weiter!“ beendet die Feier – die Spielwelt steht da.
      await tippe(tester, 'levelup_weiter');
      expect(
        find.byKey(const Key('levelup_feier')),
        findsNothing,
        reason: 'Nach „Weiter!“ ist die Feier vorbei.',
      );
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Das Kind steht wieder in der Spielwelt.',
      );
      await pruefe('Spielwelt nach der Feier');
    },
  );
}

/// Die im Auftrag genannten, nicht mehr gebrauchten Scheine.
const _entfernteScheine = ['schein_50.png', 'schein_100.png', 'schein_200.png'];

/// Dateinamen der Schein-Grafiken im Projekt.
final _scheinDatei = RegExp(r'^assets/images/schein_\d+\.png$');

/// Bild-Dateiendung am Ende eines Pfades.
final _bildEndung = RegExp(
  r'\.(png|jpe?g|webp|gif|svg)$',
  caseSensitive: false,
);

/// Zeigt der Pfad [pfad] einen der entfernten Scheine?
bool _istEntfernterSchein(String pfad) =>
    _entfernteScheine.any((name) => pfad.endsWith('/$name') || pfad == name);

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

/// Alle Dateien unter dem Projekt-Ordner [relativ], mit Schrägstrichen und
/// relativ zum Projektverzeichnis (z. B. `assets/images/kosmo.png`).
Set<String> _dateienUnter(String relativ) {
  final wurzel = _projekt().path;
  return {
    for (final datei in Directory(
      '$wurzel/$relativ',
    ).listSync(recursive: true).whereType<File>())
      datei.path.replaceAll('\\', '/').substring(wurzel.length + 1),
  };
}

/// Die Asset-Einträge (`- assets/…`) der pubspec.yaml, ohne Schrägstrich am
/// Ende; Kommentare zählen nicht.
Set<String> _pubspecAssets() {
  final eintraege = <String>{};
  final zeilen = File('${_projekt().path}/pubspec.yaml').readAsLinesSync();
  for (final zeile in zeilen) {
    final treffer = RegExp(r'^\s*-\s*(assets/\S*?)/*\s*$').firstMatch(zeile);
    if (treffer != null) eintraege.add(treffer.group(1)!);
  }
  return eintraege;
}

/// Alte Kopien der entfernten Scheine im Bau-Verzeichnis der Tests
/// (`build/unit_test_assets`): „flutter test“ räumt gelöschte Dateien dort
/// nicht weg. In einem frischen Checkout gibt es sie nicht.
Set<String> _alteBauKopien() {
  final ordner = Directory(
    '${_projekt().path}/build/unit_test_assets/assets/images',
  );
  if (!ordner.existsSync()) return const {};
  return {
    for (final datei in ordner.listSync().whereType<File>())
      datei.uri.pathSegments.last,
  }.where(_entfernteScheine.contains).toSet();
}

/// Inhalte aller Zeichenketten (einfach, doppelt, dreifach, roh) in
/// [quelle] – Grundlage des Scans nach Grafik-Pfaden.
List<String> _zeichenketten(String quelle) {
  final inhalte = <String>[];
  var i = 0;
  while (i < quelle.length) {
    final zeichen = quelle[i];
    final davorWort = i > 0 && RegExp(r'[A-Za-z0-9_$]').hasMatch(quelle[i - 1]);
    final roh =
        zeichen == 'r' &&
        !davorWort &&
        i + 1 < quelle.length &&
        (quelle[i + 1] == "'" || quelle[i + 1] == '"');
    if (roh) i++;
    final anfuehrung = quelle[i];
    if (anfuehrung != "'" && anfuehrung != '"') {
      i++;
      continue;
    }
    final dreifach = quelle.startsWith(anfuehrung * 3, i);
    final schluss = dreifach ? anfuehrung * 3 : anfuehrung;
    i += schluss.length;
    final puffer = StringBuffer();
    while (i < quelle.length) {
      if (!roh && quelle[i] == '\\' && i + 1 < quelle.length) {
        puffer.write(quelle.substring(i, i + 2));
        i += 2;
        continue;
      }
      if (quelle.startsWith(schluss, i)) {
        i += schluss.length;
        break;
      }
      puffer.write(quelle[i]);
      i++;
    }
    inhalte.add(puffer.toString());
  }
  return inhalte;
}

/// Prüft die Grafiken des aktuellen Bildschirms – was das Kind beim
/// Durchspielen auf jedem Bildschirm sieht:
///
/// - Jede sichtbare Grafik (`Image`) hat ihr dekodiertes Bild – keine leere
///   Fläche, kein „Unable to load asset“.
/// - Jedes angezeigte Symbol (`SymbolBild`) ist geladen.
/// - Keine Grafik der entfernten Scheine steht auf dem Bildschirm.
/// - Beim Aufbau des Bildschirms ist keine Layout-Exception aufgetreten.
///
/// Liefert die Pfade aller sichtbaren Grafiken des Bildschirms und sammelt
/// sie in [gesehenePfade] bzw. [geseheneSymbole]. Ein Bildschirmfoto ([foto])
/// entsteht nach `build/abnahme-bilder/` und lässt keinen Test scheitern.
Future<Set<String>> _pruefeGrafiken(
  WidgetTester tester,
  String bildschirm, {
  String? foto,
  required Set<String> gesehenePfade,
  required Set<String> geseheneSymbole,
}) async {
  final waechter = LayoutWaechter();
  addTearDown(waechter.stoppen);

  await pumpeFuerGolden(tester);

  final sichtbar = <String>{};
  final nichtGeladen = <String>[];
  for (final element in sichtbareBilder(tester)) {
    final pfad = assetPfadVon(element);
    sichtbar.add(pfad);
    gesehenePfade.add(pfad);
    if (!bildGeladen(element)) nichtGeladen.add(pfad);
  }

  /// Das Bild unter einem Widget-Element (genau eines).
  Element bildUnter(Element element) => find
      .descendant(
        of: find.byElementPredicate((e) => identical(e, element)),
        matching: find.byType(Image),
      )
      .evaluate()
      .single;

  for (final element in find.byType(SymbolBild).evaluate()) {
    final bild = bildUnter(element);
    final pfad = assetPfadVon(bild);
    geseheneSymbole.add(pfad);
    if (!bildGeladen(bild)) nichtGeladen.add(pfad);
  }

  final assetFehler = waechter.gefunden
      .where((f) => f.contains('nable to load asset'))
      .toList();
  waechter.pruefen();

  expect(
    sichtbar,
    isNotEmpty,
    reason: '$bildschirm: Auf dem Bildschirm gibt es Grafiken zu prüfen.',
  );
  expect(
    assetFehler,
    isEmpty,
    reason:
        '$bildschirm: Grafik nicht im Bündel gefunden („Unable to load '
        'asset“) – AK16: alle benötigten Grafiken müssen da sein: '
        '$assetFehler',
  );
  expect(
    nichtGeladen,
    isEmpty,
    reason:
        '$bildschirm: Diese Grafiken bleiben leer, obwohl sie geladen '
        'werden sollten (AK16): $nichtGeladen',
  );
  expect(
    sichtbar.where(_istEntfernterSchein).toList(),
    isEmpty,
    reason: '$bildschirm: Kein entfernter Schein steht auf dem Bildschirm.',
  );

  if (foto != null) await _fotografieren(tester, foto);
  return sichtbar;
}

/// Bildschirmfoto des aktuellen Bildschirms nach `build/abnahme-bilder/` –
/// kein Prüfkriterium, ein misslungenes Foto lässt keinen Test scheitern.
Future<void> _fotografieren(WidgetTester tester, String name) async {
  try {
    await pumpeFuerGolden(tester);
    await expectLater(
      find.byType(MuenzRaketeApp),
      matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
    );
  } catch (fehler) {
    debugPrint('Bildschirmfoto „$name“ konnte nicht entstehen: $fehler');
  }
}
