import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/registry/modules.dart';
import 'package:muenzrakete/core/registry/place_registry.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/ui/screens/places/ort_rahmen.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/sparschwein.dart';

import '../helfer/alters_abfrage.dart';
import '../helfer/companion_pruefung.dart';
import '../helfer/pruefgroessen.dart';
import '../helfer/symbol_finder.dart';
import 'ui2t2_ap8_kit.dart'
    show
        abstandZwischen,
        hudBefunde,
        hudChipBefunde,
        messeHud,
        mindestAbstand,
        toleranz,
        zeilenZahl;
import 'ui2t2_kit.dart' show TextFund, ziehe;
import 'ui_kit.dart';

/// Regressionssuite Orte (Issue „Testsuite verschlanken“, AP2).
///
/// Die Abnahmetests der Orte liegen seit AP2 in genau dieser einen Datei. Sie
/// fasst fünf frühere Dateien mit zusammen 47 Tests zusammen (welcher frühere
/// Test worauf zeigt, steht in `test/REGRESSION.md`): `ap3_spielwelt_orte_test`
/// (erste Lieferung, AP8 bis AP10), `kosmo_ap1_orte_test` (Issue „Kosmo-Texte
/// überlappen interaktive Elemente“, AP1 bis AP3), `ui2t2_ap2_ortskacheln_test`
/// (UI-Überholung 2, Teil 2, Kriterium 8), `ui_ap1_spielwelt_test`
/// (UI-Überholung, Kriterien 3 und 4) und `ui_ap1_spielwelt_golden_test`
/// (UI-Überholung, Kriterium 5).
///
/// Jede aktuelle Funktion hat hier genau einen Regressionstest; ein Test darf
/// mehrere Funktionen in einem Ablauf prüfen. Entfallen sind drei Arten von
/// Tests: solche im Hochformat (die App läuft seit AP7 des Issues „Spielstand
/// sicher speichern, …“ fest im Querformat), Doppelte (gleicher Screen,
/// gleiche Schritte, gleiche Erwartung) und die nebenbei gemachten
/// Bildschirmfotos (kein Prüfkriterium; das Foto und der Golden-Vergleich je
/// Screen liegen seit AP1 in `testsuite_ap1_bildschirmfotos_test`,
/// `test/ui/orte_kosmo_frei_test` und `test/ui/goldens_test`).
///
/// Geprüft wird nur im Querformat, in den beiden Prüfgrößen der Zielgeräte
/// (1280×800 und 1920×1200 dp aus `test/helfer/pruefgroessen.dart`). Die
/// Abläufe spielen wie ein Kind: App öffnen, Charakter gestalten, Rakete
/// starten, Kachel antippen, zurück. Gemessen wird an den sichtbaren
/// Rechtecken und Texten der echten App, mit den Kits dieser Abnahme
/// (`ui_kit.dart`, `ui2t2_kit.dart`, `ui2t2_ap8_kit.dart`) und der Kosmo-
/// Prüfung aus `test/helfer/companion_pruefung.dart`.
///
/// Funktion → Testname (jede Zeile nennt genau einen Test dieser Datei):
///
/// - Spielwelt-Übersicht aus der Registry: jeder Ort des Issues (Geldstadt, Einkaufsladen, Bank) als Kachel mit Namen, die Bank-Karte mit Sparschwein, die eigene Figur steht in der Welt → „Erster Start → Charakter → Spielwelt: Die Übersicht zeigt jeden Ort der Registry als Kachel mit Namen, die Bank mit Sparschwein – und die eigene Figur steht in der Welt“
/// - In der Bank wartet bei mehrzeiligem Kosmo-Hinweis (kleine Prüfgröße) das große Sparschwein mit Sparziel-Anzeige und Geschenk-Symbol → „Kosmo mit mehrzeiligem Hinweis in der Bank auf 1280×800: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow – großes Sparschwein mit Sparziel, Münze, Startkarte und Haus-Knopf lassen sich antippen“
/// - Durchspielen der Spielwelt: jeder Ort ist per Touch erreichbar (die Kachel öffnet ihn), der Haus-Button führt zurück; Kosmos Sprechblase liest wieder vor, Garderobe öffnet und schließt, Haus-Button und Rakete wechseln zwischen Start und Welt → „Durchspielen der Spielwelt auf 1280×800: Sprechblase liest wieder vor, jede Ortskarte öffnet den Ort und der Haus-Button führt zurück, Garderobe öffnet und schließt, Haus-Button und Rakete wechseln zwischen Start und Welt“
/// - Übersicht baut ihre Orte aus der Registry: ein zusätzlich registrierter Ort erscheint, ohne dass die Übersicht geändert wird → „Ein zusätzlich registrierter Ort erscheint in der Übersicht und ist spielbar – die Übersicht selbst bleibt unangetastet“
/// - Kosmo mit mehrzeiligem Hinweis in der Geldstadt, kleine Prüfgröße: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow; Startkarte und Haus-Knopf sind antippbar → „Kosmo mit mehrzeiligem Hinweis in der Geldstadt auf 1280×800: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow – Startkarte und Haus-Knopf lassen sich antippen“
/// - Kosmo mit mehrzeiligem Hinweis in der Geldstadt, große Prüfgröße: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow; Startkarte und Haus-Knopf sind antippbar → „Kosmo mit mehrzeiligem Hinweis in der Geldstadt auf 1920×1200: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow – Startkarte und Haus-Knopf lassen sich antippen“
/// - Kosmo mit mehrzeiligem Hinweis im Einkaufsladen, kleine Prüfgröße: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow; Startkarte und Haus-Knopf sind antippbar → „Kosmo mit mehrzeiligem Hinweis im Einkaufsladen auf 1280×800: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow – Startkarte und Haus-Knopf lassen sich antippen“
/// - Kosmo mit mehrzeiligem Hinweis im Einkaufsladen, große Prüfgröße: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow; Startkarte und Haus-Knopf sind antippbar → „Kosmo mit mehrzeiligem Hinweis im Einkaufsladen auf 1920×1200: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow – Startkarte und Haus-Knopf lassen sich antippen“
/// - Kosmo mit mehrzeiligem Hinweis in der Bank, große Prüfgröße: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow; die Münze lässt sich ins Sparschwein einzahlen (der Kontostand steigt), Startkarte und Haus-Knopf sind antippbar → „Kosmo mit mehrzeiligem Hinweis in der Bank auf 1920×1200: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow – großes Sparschwein mit Sparziel, Münze, Startkarte und Haus-Knopf lassen sich antippen“
/// - Ortskacheln im Entwurfsaufbau, kleine Prüfgröße: Name in einer Zeile über die volle Breite, Unterzeile, Grafik unten rechts, Raster füllt die Fläche bis zur Kosmo-Leiste → „Ortskacheln im Entwurfsaufbau auf 1280×800: Name in einer Zeile über die volle Breite, Unterzeile, Grafik unten rechts, Raster füllt die Fläche bis zur Kosmo-Leiste“
/// - Ortskacheln im Entwurfsaufbau, große Prüfgröße: Name in einer Zeile über die volle Breite, Unterzeile, Grafik unten rechts, Raster füllt die Fläche bis zur Kosmo-Leiste → „Ortskacheln im Entwurfsaufbau auf 1920×1200: Name in einer Zeile über die volle Breite, Unterzeile, Grafik unten rechts, Raster füllt die Fläche bis zur Kosmo-Leiste“
/// - Nach dem Weg zurück aus einem Ort stehen die Kacheln unverändert (kein Wortumbruch im Namen, nichts abgeschnitten) → „Nach dem Weg zurück aus jedem Ort stehen die Kacheln unverändert – kein Wortumbruch im Namen, nichts abgeschnitten“
/// - Gegenprobe der Kachel-Messung: Die Messung sieht einen Wortumbruch mitten im Wort und eine Ellipse → „Gegenprobe der Kachel-Messung: Ein Wortumbruch im Wort und eine Ellipse werden gesehen“
/// - Spielwelt-Übersicht besteht die UI-Prüfung, kleine Prüfgröße: jedes interaktive Element sichtbar und unverdeckt, keine Überschneidung, alle Touch-Targets mindestens 48×48 dp, kein Overflow (auch beim Scrollen), Systemleisten frei (SafeArea) → „Spielwelt auf 1280×800 besteht die UI-Prüfung: jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, keine Überschneidung, kein Overflow beim Scrollen, Systemleisten frei“
/// - Spielwelt-Übersicht besteht die UI-Prüfung, große Prüfgröße: jedes interaktive Element sichtbar und unverdeckt, keine Überschneidung, alle Touch-Targets mindestens 48×48 dp, kein Overflow (auch beim Scrollen), Systemleisten frei (SafeArea) → „Spielwelt auf 1920×1200 besteht die UI-Prüfung: jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, keine Überschneidung, kein Overflow beim Scrollen, Systemleisten frei“
/// - Spielwelt-Übersicht im Golden-Ablauf, kleine Prüfgröße: HUD-Chips, Kopf-Knöpfe (Garderobe, Für Eltern) und Planeten-Leiste stehen wie im Vergleichsbild → „Spielwelt im Golden-Ablauf auf 1280×800: HUD-Chips, Kopf-Knöpfe und Planeten-Leiste stehen wie im Vergleichsbild“
/// - Spielwelt-Übersicht im Golden-Ablauf, große Prüfgröße: HUD-Chips, Kopf-Knöpfe (Garderobe, Für Eltern) und Planeten-Leiste stehen wie im Vergleichsbild → „Spielwelt im Golden-Ablauf auf 1920×1200: HUD-Chips, Kopf-Knöpfe und Planeten-Leiste stehen wie im Vergleichsbild“
void main() {
  // ---- Spielwelt-Übersicht ------------------------------------------------

  testWidgets(
    'Erster Start → Charakter → Spielwelt: Die Übersicht zeigt jeden Ort der '
    'Registry als Kachel mit Namen, die Bank mit Sparschwein – und die eigene '
    'Figur steht in der Welt',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      await _spielweltOeffnen(tester);

      // Die Orte, die das Issue nennt, stehen in der Registry – sonst liefe
      // die Schleife über die Registry an ihnen vorbei.
      final ids = placeRegistry.places.map((o) => o.id).toSet();
      expect(
        ids,
        containsAll(_genannteOrte),
        reason: 'Die Registry muss die Orte des Issues kennen: $ids.',
      );

      // Jeder Ort der Registry ist als Karte mit seinem Namen zu sehen.
      for (final ort in placeRegistry.places) {
        final kachel = find.byKey(Key('ort_karte_${ort.id}'));
        expect(
          kachel,
          findsOneWidget,
          reason: 'Die Übersicht muss den Ort ${ort.id} als Karte zeigen.',
        );
        expect(
          find.descendant(of: kachel, matching: find.text(ort.name)),
          findsOneWidget,
          reason: 'Die Karte von „${ort.name}“ trägt ihren Namen.',
        );
      }

      // Die Bank-Karte zeigt ihr Sparschwein – auch ohne Lesekenntnisse
      // klar, dass dort die Bank mit dem Schwein ist.
      final bankKarte = find.byKey(const Key('ort_karte_bank'));
      expect(
        find.descendant(of: bankKarte, matching: find.byType(Sparschwein)),
        findsOneWidget,
        reason: 'Die Bank-Karte braucht das Sparschwein-Piktogramm.',
      );

      // Und die eigene Figur steht mit in der Welt.
      expect(
        find.byKey(const Key('charakter_figur')),
        findsOneWidget,
        reason: 'Die eigene Figur steht in der Spielwelt.',
      );
    },
  );

  testWidgets(
    'Ein zusätzlich registrierter Ort erscheint in der Übersicht und ist '
    'spielbar – die Übersicht selbst bleibt unangetastet',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);

      // Nur anmelden – mehr tut ein neuer Ort nicht. Die Übersicht wird
      // nicht verändert und kennt diesen Ort nicht.
      placeRegistry.registrieren(const _SpielplatzOrt());
      addTearDown(placeRegistry.zuruecksetzen);

      await _spielweltOeffnen(tester);

      // Der neue Ort erscheint neben den Standardorten.
      for (final id in _genannteOrte) {
        expect(
          find.byKey(Key('ort_karte_$id')),
          findsOneWidget,
          reason: 'Der Standardort $id steht weiter in der Übersicht.',
        );
      }
      expect(
        find.byKey(const Key('ort_karte_spielplatz')),
        findsOneWidget,
        reason:
            'Ein neu angemeldeter Ort muss ohne Änderung der Übersicht '
            'erscheinen.',
      );
      expect(
        find.text('Spielplatz'),
        findsOneWidget,
        reason: 'Die Karte des neuen Ortes trägt seinen Namen.',
      );

      // Und er verhält sich wie jeder andere Ort: antippen, dann offen.
      await tester.tap(find.byKey(const Key('ort_karte_spielplatz')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('ort_screen_spielplatz')),
        findsOneWidget,
        reason: 'Der neu angemeldete Ort lässt sich öffnen.',
      );

      // Haus-Button zurück in die Übersicht mit allen vier Karten.
      await tester.tap(find.byKey(const Key('ort_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('ort_screen_spielplatz')),
        findsNothing,
        reason: 'Der Haus-Button verlässt den neuen Ort.',
      );
      for (final id in const ['geldstadt', 'einkaufsladen', 'bank', 'spielplatz']) {
        expect(
          find.byKey(Key('ort_karte_$id')),
          findsOneWidget,
          reason: 'Zurück in der Übersicht ist die Karte $id wieder da.',
        );
      }
    },
  );

  testWidgets(
    'Durchspielen der Spielwelt auf 1280×800: Sprechblase liest wieder vor, '
    'jede Ortskarte öffnet den Ort und der Haus-Button führt zurück, Garderobe '
    'öffnet und schließt, Haus-Button und Rakete wechseln zwischen Start und '
    'Welt',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      mitSystemleisten(tester);
      final sprache = FakeSpeechService();
      await _spielweltOeffnen(tester, sprache: sprache);

      // Kosmos Sprechblase wiederholt den Hinweis per Tap.
      final vorher = sprache.aufrufe.length;
      await tester.tap(find.byKey(const Key('companion_sprechblase')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        sprache.aufrufe.length,
        greaterThan(vorher),
        reason: 'Ein Tap auf Kosmos Sprechblase muss erneut vorlesen.',
      );

      // Jede Ortskarte öffnet ihren Ort; der Haus-Button führt zurück.
      for (final id in _genannteOrte) {
        await tester.tap(find.byKey(Key('ort_karte_$id')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(Key('ort_screen_$id')),
          findsOneWidget,
          reason: 'Der Tap auf die Karte muss den Ort $id öffnen.',
        );
        await tester.tap(find.byKey(const Key('ort_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Zurück muss wieder die Spielwelt zeigen.',
        );
      }

      // Die eigene Figur oben rechts ist eine reine Anzeige (Issue
      // „Garderobe oben rechts“, Variante A): Ein Tap auf sie öffnet die
      // Garderobe nicht, das Kind steht weiter in der Spielwelt.
      await tester.tap(find.byKey(const Key('charakter_anzeige')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('ankleide_screen')),
        findsNothing,
        reason: 'Ein Tap auf die eigene Figur darf die Garderobe nicht öffnen.',
      );
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Nach dem Tap auf die Figur steht das Kind weiter in der '
            'Spielwelt.',
      );

      // Nur der Garderoben-Knopf (Kleidungs-Piktogramm neben der Figur)
      // öffnet die Garderobe.
      await tester.tap(find.byKey(const Key('charakter_ankleiden_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('ankleide_screen')),
        findsOneWidget,
        reason: 'Ein Tap auf den Garderoben-Knopf muss die Garderobe öffnen.',
      );
      await tester.tap(find.byKey(const Key('ankleide_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Der Zurück-Knopf der Garderobe führt in die Spielwelt.',
      );

      // Haus-Button führt zur Startfläche und wieder zurück in die Welt.
      await tester.tap(find.byKey(const Key('welt_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('start_button')),
        findsOneWidget,
        reason: 'Der Haus-Button muss aus der Spielwelt herausführen.',
      );
      await tester.tap(find.byKey(const Key('start_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Und der Raketen-Button zurück in die Spielwelt.',
      );
    },
  );

  // ---- Kosmo mit mehrzeiligem Hinweis in den Orten -------------------------

  testWidgets(
    'Kosmo mit mehrzeiligem Hinweis in der Geldstadt auf 1280×800: nichts '
    'verdeckt, alles mindestens 48×48 dp, kein Overflow – Startkarte und '
    'Haus-Knopf lassen sich antippen',
    (tester) async =>
        _kosmoOrtPruefen(tester, ortId: 'geldstadt', groesse: querKlein),
  );

  testWidgets(
    'Kosmo mit mehrzeiligem Hinweis in der Geldstadt auf 1920×1200: nichts '
    'verdeckt, alles mindestens 48×48 dp, kein Overflow – Startkarte und '
    'Haus-Knopf lassen sich antippen',
    (tester) async =>
        _kosmoOrtPruefen(tester, ortId: 'geldstadt', groesse: querGross),
  );

  testWidgets(
    'Kosmo mit mehrzeiligem Hinweis im Einkaufsladen auf 1280×800: nichts '
    'verdeckt, alles mindestens 48×48 dp, kein Overflow – Startkarte und '
    'Haus-Knopf lassen sich antippen',
    (tester) async =>
        _kosmoOrtPruefen(tester, ortId: 'einkaufsladen', groesse: querKlein),
  );

  testWidgets(
    'Kosmo mit mehrzeiligem Hinweis im Einkaufsladen auf 1920×1200: nichts '
    'verdeckt, alles mindestens 48×48 dp, kein Overflow – Startkarte und '
    'Haus-Knopf lassen sich antippen',
    (tester) async =>
        _kosmoOrtPruefen(tester, ortId: 'einkaufsladen', groesse: querGross),
  );

  testWidgets(
    'Kosmo mit mehrzeiligem Hinweis in der Bank auf 1280×800: nichts '
    'verdeckt, alles mindestens 48×48 dp, kein Overflow – großes Sparschwein '
    'mit Sparziel, Münze, Startkarte und Haus-Knopf lassen sich antippen',
    (tester) async => _kosmoOrtPruefen(tester, ortId: 'bank', groesse: querKlein),
  );

  testWidgets(
    'Kosmo mit mehrzeiligem Hinweis in der Bank auf 1920×1200: nichts '
    'verdeckt, alles mindestens 48×48 dp, kein Overflow – großes Sparschwein '
    'mit Sparziel, Münze, Startkarte und Haus-Knopf lassen sich antippen',
    (tester) async => _kosmoOrtPruefen(tester, ortId: 'bank', groesse: querGross),
  );

  // ---- Ortskacheln im Entwurfsaufbau --------------------------------------

  testWidgets(
    'Ortskacheln im Entwurfsaufbau auf 1280×800: Name in einer Zeile über die '
    'volle Breite, Unterzeile, Grafik unten rechts, Raster füllt die Fläche '
    'bis zur Kosmo-Leiste',
    (tester) async => _kachelnPruefen(tester, querKlein),
  );

  testWidgets(
    'Ortskacheln im Entwurfsaufbau auf 1920×1200: Name in einer Zeile über die '
    'volle Breite, Unterzeile, Grafik unten rechts, Raster füllt die Fläche '
    'bis zur Kosmo-Leiste',
    (tester) async => _kachelnPruefen(tester, querGross),
  );

  testWidgets(
    'Nach dem Weg zurück aus jedem Ort stehen die Kacheln unverändert – kein '
    'Wortumbruch im Namen, nichts abgeschnitten',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      await _spielweltOeffnen(tester);
      for (final ort in placeRegistry.places) {
        await tester.tap(find.byKey(Key('ort_karte_${ort.id}')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('ort_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
      }
      await pumpeFuerGolden(tester);
      for (final ort in placeRegistry.places) {
        final nameAbsatz = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.byKey(Key('ort_karte_${ort.id}')),
            matching: find.text(ort.name),
          ),
        );
        expect(
          zeilenZahl(nameAbsatz),
          1,
          reason:
              '„${ort.name}“ steht auch nach dem Zurückkommen in einer Zeile.',
        );
        expect(
          nameAbsatz.didExceedMaxLines,
          isFalse,
          reason:
              '„${ort.name}“ ist auch nach dem Zurückkommen nicht '
              'abgeschnitten.',
        );
      }
    },
  );

  testWidgets(
    'Gegenprobe der Kachel-Messung: Ein Wortumbruch im Wort und eine Ellipse '
    'werden gesehen',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      // „Einkaufsladen“ in eine 60 dp schmale Box: Flutter bricht zeichenweise.
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 60,
                child: Text('Einkaufsladen', softWrap: true),
              ),
            ),
          ),
        ),
      );
      final schmal = tester.renderObject<RenderParagraph>(
        find.text('Einkaufsladen'),
      );
      expect(
        zeilenZahl(schmal),
        greaterThan(1),
        reason: 'Der Text ist mehrzeilig.',
      );
      expect(
        TextFund(
          element: find.text('Einkaufsladen').evaluate().single,
          paragraph: schmal,
          text: 'Einkaufsladen',
        ).brichtImWortUm(),
        isTrue,
        reason:
            'Der Umbruch liegt mitten im Wort – genau der Fehler aus dem '
            'Issue; die Prüfung oben würde ihn melden.',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 60,
                child: Text(
                  'Einkaufsladen',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ),
      );
      final ellipse = tester.renderObject<RenderParagraph>(
        find.text('Einkaufsladen'),
      );
      expect(
        ellipse.didExceedMaxLines,
        isTrue,
        reason:
            'Der Name ist abgeschnitten – die Prüfung oben würde es melden.',
      );
    },
  );

  // ---- UI-Prüfung und Stand des Vergleichsbilds ---------------------------

  testWidgets(
    'Spielwelt auf 1280×800 besteht die UI-Prüfung: jedes interaktive Element '
    'sichtbar, unverdeckt und mindestens 48×48 dp, keine Überschneidung, kein '
    'Overflow beim Scrollen, Systemleisten frei',
    (tester) async => _uiPruefungDurchfuehren(tester, querKlein),
  );

  testWidgets(
    'Spielwelt auf 1920×1200 besteht die UI-Prüfung: jedes interaktive Element '
    'sichtbar, unverdeckt und mindestens 48×48 dp, keine Überschneidung, kein '
    'Overflow beim Scrollen, Systemleisten frei',
    (tester) async => _uiPruefungDurchfuehren(tester, querGross),
  );

  testWidgets(
    'Spielwelt im Golden-Ablauf auf 1280×800: HUD-Chips, Kopf-Knöpfe und '
    'Planeten-Leiste stehen wie im Vergleichsbild',
    (tester) async => _goldenAblaufPruefen(tester, querKlein),
  );

  testWidgets(
    'Spielwelt im Golden-Ablauf auf 1920×1200: HUD-Chips, Kopf-Knöpfe und '
    'Planeten-Leiste stehen wie im Vergleichsbild',
    (tester) async => _goldenAblaufPruefen(tester, querGross),
  );
}

/// Die Orte, die das Issue nennt: Geldstadt, Einkaufsladen und Bank.
const List<String> _genannteOrte = ['geldstadt', 'einkaufsladen', 'bank'];

/// Elemente, die die Spielwelt laut Spezifikation/Entwurf haben muss
/// (Kopfzeile: Zurück, Charakter-Mini, Garderoben-Knopf; Kachelraster aus der
/// Registry; Kosmo unten) – die generische UI-Prüfung darf keines davon
/// übersehen. Das Charakter-Mini ist seit Issue „Garderobe oben rechts“
/// (Variante A) die reine Anzeige `charakter_anzeige` (kein Knopf mehr); nur
/// der Garderoben-Knopf daneben öffnet die Garderobe.
const List<String> _erwarteteSchluessel = [
  'welt_zurueck_button',
  'charakter_anzeige',
  'charakter_ankleiden_button',
  'ort_karte_geldstadt',
  'ort_karte_einkaufsladen',
  'ort_karte_bank',
  'companion_sprechblase',
];

/// Startet die App wie ein Kind sie öffnet – mit Fakes, ohne Spielstand.
/// [sprache] kann mitgegeben werden, um die Vorlese-Aufrufe zu zählen.
Future<void> _appStarten(WidgetTester tester, {SpeechService? sprache}) async {
  await tester.pumpWidget(
    MuenzRaketeApp(
      sound: FakeSoundService(),
      sprache: sprache ?? FakeSpeechService(),
      persistenz: InMemoryPersistence(),
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

/// Erster Start ohne Spielstand: das Kind gestaltet kurz den Charakter (eine
/// Frisur, eine Haarfarbe – beides per Touch; immer dieselben Taps, damit der
/// Zustand deterministisch ist). Der Raketen-Button steht danach bereit.
Future<void> _charakterGestalten(WidgetTester tester) async {
  expect(
    find.byKey(const Key('charakter_vorschau')),
    findsOneWidget,
    reason: 'Ohne Spielstand beginnt die App in der Charaktererstellung.',
  );
  for (final schluessel in const ['frisur_chip_lang', 'haarfarbe_2']) {
    await tester.tap(find.byKey(Key(schluessel)));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }
}

/// Raketen-Button → Altersabfrage → Spielwelt-Übersicht.
Future<void> _inDieSpielweltStarten(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('start_button')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await alterBeantworten(tester, 7);
  expect(
    find.byKey(const Key('welt_zurueck_button')),
    findsOneWidget,
    reason: 'Nach dem Raketen-Start steht das Kind in der Spielwelt.',
  );
}

/// Öffnet die Spielwelt wie ein Kind: App → Charakter gestalten → Rakete.
Future<void> _spielweltOeffnen(
  WidgetTester tester, {
  SpeechService? sprache,
}) async {
  await _appStarten(tester, sprache: sprache);
  await _charakterGestalten(tester);
  await _inDieSpielweltStarten(tester);
}

/// Die Startkarte eines Minispiels im Ort (Key `spiel_karte_<id>`).
bool _istSpielKarte(Widget w) =>
    w.key is ValueKey<String> &&
    (w.key as ValueKey<String>).value.startsWith('spiel_karte_');

/// Ein geöffneter Minispiel-Screen (Key `spiel_screen_<id>`).
bool _istSpielScreen(Widget w) =>
    w.key is ValueKey<String> &&
    (w.key as ValueKey<String>).value.startsWith('spiel_screen_');

/// Kosmo mit mehrzeiligem Hinweis im Ort [ortId], in der Prüfgröße [groesse]:
///
/// 1. **Der Fall ist erreicht:** Der Hinweis steht auf mehreren Zeilen in
///    Kosmos Blase und ist, wo der Ort die Kosmo-Fläche reserviert, länger als
///    die Blase zeigt.
/// 2. **Kosmo verdeckt nichts:** Figur, Blase und Fläche schneiden kein
///    interaktives Element, jeder Tipp trifft, alles ist mindestens 48×48 dp,
///    nichts ragt vom Bildschirm, kein Overflow ([pruefeCompanionFrei]).
/// 3. **Bank:** Das große Sparschwein wartet mit Sparziel-Anzeige und
///    Geschenk-Symbol, und die Münze aus dem Geldsack lässt sich ins
///    Sparschwein einzahlen (der Kontostand steigt).
/// 4. **Aktionen sind antippbar:** Die Startkarte des Minispiels öffnet das
///    Minispiel, der Haus-Knopf führt in die Spielwelt – der Tipp trifft die
///    Aktion, nicht Kosmo.
Future<void> _kosmoOrtPruefen(
  WidgetTester tester, {
  required String ortId,
  required Pruefgroesse groesse,
}) async {
  alsAufloesung(tester, groesse.groesse);
  final wo = 'Ort „$ortId“ (${groesse.name})';
  final waechter = LayoutWaechter();
  addTearDown(waechter.stoppen);
  final sprache = FakeSpeechService();

  await ortMitKosmoTextOeffnen(tester, ortId, sprache: sprache);
  await tester.pumpAndSettle(const Duration(milliseconds: 400));

  // 1. Der Fall aus dem Issue ist wirklich erreicht.
  final absatz = tester.renderObject<RenderParagraph>(
    find.descendant(
      of: find.byKey(const Key('companion_text')),
      matching: find.byType(RichText),
    ),
  );
  expect(
    zeilenZahl(absatz),
    greaterThanOrEqualTo(2),
    reason:
        '$wo: Der lange Hinweis steht auf mehreren Zeilen in Kosmos Blase – '
        'der Fall „mehrzeiliger Kosmo-Text“ ist erreicht.',
  );
  if (find.byKey(const Key('companion_flaeche')).evaluate().isNotEmpty) {
    expect(
      absatz.didExceedMaxLines,
      isTrue,
      reason:
          '$wo: Der 300-Zeichen-Text ist länger als die Blase zeigt – die '
          'reservierte Fläche ist mit ihrem Maximum ausgelastet.',
    );
  }

  // 2. Kosmo und Sprechblase verdecken kein interaktives Element.
  pruefeCompanionFrei(tester, wo: wo);

  // 3. Bank: großes Sparschwein mit Sparziel-Anzeige; die Aktion des Ortes
  //    ist das Einzahlen – die Münze aus dem Geldsack ins Sparschwein.
  if (ortId == 'bank') {
    expect(
      find.byKey(const Key('sparschwein')),
      findsOneWidget,
      reason: '$wo: In der Bank wartet das Sparschwein.',
    );
    final sparschweinBreite = tester
        .getSize(find.byKey(const Key('sparschwein')))
        .width;
    expect(
      sparschweinBreite,
      greaterThan(280),
      reason:
          '$wo: Das Sparschwein der Bank muss groß sein (Entwurf: ~320 px), '
          'nicht ein kleines Piktogramm – es ist $sparschweinBreite dp breit.',
    );
    expect(
      find.byKey(const Key('sparziel_anzeige')),
      findsOneWidget,
      reason: '$wo: Die Bank zeigt das Sparziel.',
    );
    expect(
      symbol(Symbol.geschenk),
      findsOneWidget,
      reason: 'Das Geschenk-Piktogramm ist das eigene Geschenk-Symbol.',
    );

    expect(
      find.text('0,00 € / 5,00 €'),
      findsOneWidget,
      reason: 'Zu Beginn ist das Sparschwein leer (Sparziel 5,00 €).',
    );
    await ziehe(
      tester,
      find.byKey(const Key('geldsack_200')),
      find.byKey(const Key('sparschwein_einzahlen')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.text('2,00 € / 5,00 €'),
      findsOneWidget,
      reason:
          '$wo: Der Zug von der Münze ins Sparschwein trifft beide – 2,00 € '
          'sind eingezahlt, nicht Kosmo getroffen.',
    );
  }

  // 4. Die Startkarte des Minispiels: in ihrer Mitte tippen.
  final karte = find.byWidgetPredicate(_istSpielKarte);
  expect(
    karte,
    findsOneWidget,
    reason: '$wo: Der Ort zeigt die Startkarte seines Minispiels.',
  );
  final aufrufeVorher = sprache.aufrufe.length;
  await tester.tap(karte);
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byWidgetPredicate(_istSpielScreen),
    findsOneWidget,
    reason:
        '$wo: Der Tipp auf die Startkarte öffnet das Minispiel – er trifft '
        'die Karte, nicht Kosmo.',
  );
  expect(
    sprache.aufrufe.length,
    greaterThan(aufrufeVorher),
    reason:
        '$wo: Im Minispiel liest Kosmo die Anleitung vor – der Screen ist '
        'wirklich gewechselt.',
  );

  // Zurück in den Ort, dann der Haus-Knopf: zurück in die Spielwelt.
  await tester.tap(find.byKey(const Key('spiel_zurueck_button')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(Key('ort_screen_$ortId')),
    findsOneWidget,
    reason: '$wo: Der Zurück-Kreis im Minispiel führt in den Ort zurück.',
  );
  await tester.tap(find.byKey(const Key('ort_zurueck_button')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('welt_zurueck_button')),
    findsOneWidget,
    reason:
        '$wo: Der Haus-Knopf ist trotz mehrzeiligem Hinweis antippbar und '
        'führt in die Spielwelt – der Tipp trifft ihn, nicht Kosmo.',
  );
  expect(
    find.byKey(Key('ort_screen_$ortId')),
    findsNothing,
    reason: '$wo: Der Ort ist verlassen.',
  );

  // Während des ganzen Ablaufs im Ort darf kein Overflow auftreten.
  waechter.pruefen();
}

/// Mindestschriftgröße der Kachelnamen (Spezifikation, Annahmen: 18 dp).
const double _kachelNameMin = 18.0;

/// Mindestschriftgröße der Unterzeile (Entwurf: 14 dp, bis 12 dp kleiner).
const double _unterzeileMin = 12.0;

/// Luft zwischen Kachelraster und Kopfzeile bzw. Kosmo-Leiste: mindestens
/// 12 dp (Kriterium 5), höchstens 24 dp – sonst füllt das Raster die Fläche
/// nicht, sondern lässt sie leer.
const double _luftMin = 12.0;
const double _luftMax = 24.0;

/// Innenrand der Kachel (Abstand Text/Grafik zum Kachelrand).
const double _randMin = 8.0;
const double _randMax = 32.0;

/// Anteil der Kachelbreite, den die Grafik mindestens einnimmt (im Entwurf
/// etwa die Hälfte) – sie darf nicht klein in der Ecke stehen. Seit AP1 des
/// Issues „Planeten ohne sichtbare Namen, Auswahl kaum erkennbar“ steht
/// zwischen Planeten-Leiste und Raster die Zeile mit dem Namen des gewählten
/// Planeten (Entwurf Abschnitt 4); auf 1280×800 kostet sie das Raster rund
/// 22 dp Höhe, die Kacheln werden je Reihe etwa 11 dp niedriger und die
/// höhenbundene Grafik der Bank schrumpft von knapp 30 % auf 27,5 % der
/// Kachelbreite (170 von 618 dp). Der Schwellwert bleibt ein Viertel – klein
/// in der Ecke wäre weiterhin deutlich weniger.
const double _grafikMinAnteil = 0.25;

/// Anteil der Fläche zwischen Kopfzeile und Kosmo-Leiste, den das Raster
/// mindestens ausfüllt (mit 12–24 dp Luft sind es über 90 %).
const double _fuellMinAnteil = 0.8;

/// Unterzeilen der Orte aus dem Entwurf `02_welt_*` (die Beispieltexte des
/// Issues): Orts-ID → Text.
const Map<String, String> _unterzeilen = {
  'geldstadt': 'Münzen sortieren',
  'einkaufsladen': 'Bezahlen lernen',
  'bank': 'Sparen & Zinsen',
};

/// Liegt [wert] in den Grenzen (mit Kantentoleranz)?
bool _zwischen(double wert, double min, double max) =>
    wert >= min - toleranz && wert <= max + toleranz;

/// Findet genau das Element [element] (Identität).
Finder _dieses(Element element) =>
    find.byElementPredicate((e) => identical(e, element));

/// Alle nicht leeren Texte der Kachel [kachel] mit Rechteck.
List<({Element element, String text, Rect rect})> _texteInKachel(
  WidgetTester tester,
  Finder kachel,
) {
  final funde = <({Element element, String text, Rect rect})>[];
  for (final element
      in find.descendant(of: kachel, matching: find.byType(RichText)).evaluate()) {
    final ro = element.renderObject;
    if (ro is! RenderParagraph) continue;
    final text = ro.text.toPlainText(includeSemanticsLabels: false);
    if (text.trim().isEmpty) continue;
    funde.add((
      element: element,
      text: text,
      rect: tester.getRect(_dieses(element)),
    ));
  }
  return funde;
}

/// Ortskacheln im Entwurfsaufbau `02_welt_*` (UI-Überholung 2, Teil 2,
/// Kriterium 8) in der Prüfgröße [groesse]: Jede Kachel aus der Registry wird
/// nach Ende der Entry-Animation vermessen – ohne die Schlüssel der
/// Entwicklung, nur an den sichtbaren Texten, Bildern und Rechtecken:
///
/// - **Name:** eine Zeile, nicht abgeschnitten, nie mitten im Wort umgebrochen
///   (kein „Einkaufsl / aden“), Schrift mindestens 18 dp, Box über die volle
///   Kachelbreite (minus symmetrischer Innenrand), oben links.
/// - **Unterzeile:** der Text aus dem Entwurf, eine Zeile, unter dem Namen,
///   links bündig.
/// - **Grafik** (das größte Bild der Kachel): unten rechts, unter den Texten,
///   überdeckt keinen Text, füllt ihren Platz in der Kachel aus und nimmt
///   mindestens einen Viertel der Kachelbreite ein.
/// - **Raster:** alle Kacheln gleich groß, vom linken bis zum rechten Rand,
///   von der Kopfzeile bis zur Kosmo-Leiste – mindestens 12 dp Luft zu beiden,
///   höchstens 24 dp. Zwischen Planeten-Karte und Raster steht seit AP1 des
///   Issues „Planeten ohne sichtbare Namen, Auswahl kaum erkennbar“ der Name
///   des gewählten Planeten (`planet_name`): direkt unter der Karte, das
///   Raster mit seinem 8-dp-Innenrand direkt unter dem Namen.
Future<void> _kachelnPruefen(WidgetTester tester, Pruefgroesse groesse) async {
  alsAufloesung(tester, groesse.groesse);
  final waechter = LayoutWaechter();
  addTearDown(waechter.stoppen);
  await _spielweltOeffnen(tester);
  await pumpeFuerGolden(tester);
  expect(
    tester.hasRunningAnimations,
    isFalse,
    reason: 'Die Kacheln werden erst nach Ende der Entry-Animation vermessen.',
  );

  final orte = placeRegistry.places;
  expect(orte, isNotEmpty, reason: 'Die Registry kennt Orte.');
  final kosmo = tester.getRect(find.byKey(const Key('companion')));
  final kopfzeileUnten = [
    for (final schluessel in const [
      'welt_zurueck_button',
      'hud',
      'charakter_ankleiden_button',
    ])
      tester.getRect(find.byKey(Key(schluessel))).bottom,
  ].reduce(math.max);
  final kacheln = <Rect>[];

  for (final ort in orte) {
    final kachel = find.byKey(Key('ort_karte_${ort.id}'));
    final kachelRect = tester.getRect(kachel);
    final wo = 'Kachel „${ort.name}“ (${groesse.name})';
    kacheln.add(kachelRect);

    // Name: eine Zeile, vollständig, über die volle Breite.
    final nameFinder = find.descendant(of: kachel, matching: find.text(ort.name));
    expect(
      nameFinder,
      findsOneWidget,
      reason: '$wo zeigt ihren Namen „${ort.name}“.',
    );
    final nameRect = tester.getRect(nameFinder);
    final nameAbsatz = tester.renderObject<RenderParagraph>(nameFinder);
    expect(
      nameAbsatz.text.toPlainText(includeSemanticsLabels: false),
      ort.name,
      reason: '$wo: Der Name steht vollständig im Text.',
    );
    expect(
      zeilenZahl(nameAbsatz),
      1,
      reason:
          '$wo: Der Name steht in einer Zeile – kein „Einkaufsl / aden“ '
          'mitten im Wort.',
    );
    expect(
      TextFund(
        element: nameFinder.evaluate().single,
        paragraph: nameAbsatz,
        text: ort.name,
      ).brichtImWortUm(),
      isFalse,
      reason:
          '$wo: Der Name bricht nicht mitten im Wort um (unabhängige '
          'Gegenprobe an den Auswahl-Boxen).',
    );
    expect(
      nameAbsatz.didExceedMaxLines,
      isFalse,
      reason: '$wo: Der Name wird nicht abgeschnitten (keine Ellipse).',
    );
    expect(
      nameAbsatz.text.style?.fontSize ?? 0,
      greaterThanOrEqualTo(_kachelNameMin),
      reason:
          '$wo: Die Schrift bleibt lesbar (mindestens 18 dp), statt den '
          'Namen umzubrechen.',
    );
    final randLinks = nameRect.left - kachelRect.left;
    final randOben = nameRect.top - kachelRect.top;
    expect(
      _zwischen(randLinks, _randMin, _randMax),
      isTrue,
      reason: '$wo: Der Name beginnt links ($randLinks dp vom Rand).',
    );
    expect(
      _zwischen(randOben, _randMin, _randMax),
      isTrue,
      reason: '$wo: Der Name beginnt oben ($randOben dp vom Rand).',
    );
    expect(
      nameAbsatz.constraints.maxWidth,
      closeTo(kachelRect.width - 2 * randLinks, toleranz),
      reason:
          '$wo: Der Name hat die volle Kachelbreite zur Verfügung '
          '(Innenbreite ${kachelRect.width - 2 * randLinks} dp, nicht nur der '
          'Rest neben der Grafik) – bekommt er '
          '${nameAbsatz.constraints.maxWidth} dp.',
    );

    // Unterzeile: der Text unmittelbar unter dem Namen.
    final darunter = _texteInKachel(tester, kachel)
        .where((t) => t.text != ort.name)
        .where((t) => t.rect.top >= nameRect.bottom - toleranz)
        .toList()
      ..sort((a, b) => a.rect.top.compareTo(b.rect.top));
    expect(
      darunter,
      isNotEmpty,
      reason: '$wo: Unter dem Namen steht eine kurze Unterzeile.',
    );
    final unterzeile = darunter.first;
    final erwartet = _unterzeilen[ort.id];
    if (erwartet != null) {
      expect(
        unterzeile.text,
        erwartet,
        reason: '$wo: Die Unterzeile ist „$erwartet“ (Entwurf 02_welt_*).',
      );
    }
    final unterzeileAbsatz =
        unterzeile.element.renderObject! as RenderParagraph;
    expect(
      zeilenZahl(unterzeileAbsatz),
      1,
      reason:
          '$wo: Die Unterzeile „${unterzeile.text}“ steht in einer Zeile.',
    );
    expect(
      unterzeileAbsatz.didExceedMaxLines,
      isFalse,
      reason:
          '$wo: Die Unterzeile „${unterzeile.text}“ ist nicht abgeschnitten.',
    );
    expect(
      unterzeileAbsatz.text.style?.fontSize ?? 0,
      greaterThanOrEqualTo(_unterzeileMin),
      reason: '$wo: Die Unterzeile bleibt lesbar (mindestens 12 dp).',
    );
    expect(
      unterzeile.rect.left,
      closeTo(nameRect.left, toleranz),
      reason: '$wo: Die Unterzeile ist links bündig zum Namen.',
    );
    expect(
      unterzeile.rect.top,
      greaterThanOrEqualTo(nameRect.bottom - toleranz),
      reason: '$wo: Die Unterzeile steht unter dem Namen.',
    );

    // Grafik: das größte Bild der Kachel, unten rechts.
    final bilder = [
      for (final element
          in find.descendant(of: kachel, matching: find.byType(Image)).evaluate())
        tester.getRect(_dieses(element)),
    ]..sort(
      (a, b) => (b.width * b.height).compareTo(a.width * a.height),
    );
    expect(bilder, isNotEmpty, reason: '$wo zeigt eine Grafik.');
    final bild = bilder.first;
    // Die Grafik füllt ihren Platz in der Kachel (Key `kachel_grafik`) in
    // mindestens einer Richtung ganz aus – so weit, wie ihr Seitenverhältnis
    // es erlaubt – und hängt nicht klein irgendwo dazwischen.
    final grafikKasten = tester.getRect(
      find.descendant(
        of: kachel,
        matching: find.byKey(const Key('kachel_grafik')),
      ),
    );
    expect(
      bild.height >= grafikKasten.height - toleranz ||
          bild.width >= grafikKasten.width - toleranz,
      isTrue,
      reason:
          '$wo: Die Grafik füllt ihren Platz in der Kachel aus '
          '($bild in $grafikKasten) – sie füllt die Kachel unten rechts, '
          'statt sie ungenutzt zu lassen.',
    );
    expect(
      _zwischen(kachelRect.right - bild.right, 4, _randMax),
      isTrue,
      reason:
          '$wo: Die Grafik endet rechts '
          '(${kachelRect.right - bild.right} dp vom Rand) – sie steht unten '
          'rechts.',
    );
    expect(
      _zwischen(kachelRect.bottom - bild.bottom, 4, _randMax),
      isTrue,
      reason:
          '$wo: Die Grafik endet unten '
          '(${kachelRect.bottom - bild.bottom} dp vom Rand) – sie steht unten '
          'rechts.',
    );
    expect(
      bild.center.dx,
      greaterThan(kachelRect.center.dx),
      reason: '$wo: Die Grafik liegt in der rechten Kachelhälfte.',
    );
    expect(
      bild.center.dy,
      greaterThan(kachelRect.center.dy),
      reason: '$wo: Die Grafik liegt in der unteren Kachelhälfte.',
    );
    expect(
      bild.width,
      greaterThanOrEqualTo(_grafikMinAnteil * kachelRect.width),
      reason:
          '$wo: Die Grafik füllt die Kachel unten rechts '
          '(${bild.width} von ${kachelRect.width} dp breit), statt klein in '
          'der Ecke zu stehen.',
    );
    expect(
      bild.top,
      greaterThanOrEqualTo(unterzeile.rect.bottom - toleranz),
      reason:
          '$wo: Die Grafik beginnt unter der Unterzeile – nichts verdeckt '
          'einen Text.',
    );
    expect(
      bild.overlaps(nameRect) || bild.overlaps(unterzeile.rect),
      isFalse,
      reason: '$wo: Die Grafik überdeckt weder Namen noch Unterzeile.',
    );
  }

  // Raster: füllt die Fläche unter der Planeten-Leiste bis zur Kosmo-Leiste.
  // Sechs neue Welten (AP4, R1) legt zwischen Kopfzeile und Raster die
  // Planeten-Leiste mit dem Fortschrittsring von Welt 1; sie ist ein eigener
  // Block mit mindestens 12 dp Luft zu beiden. Seit AP1 des Issues
  // „Planeten ohne sichtbare Namen, Auswahl kaum erkennbar“ (Entwurf
  // Abschnitt 4) folgt auf die Karte einmal der Name des gewählten Planeten
  // (Key `planet_name`) und erst danach das Raster: Karte, Name und Raster
  // stehen direkt untereinander; die Luft zum Raster ist der 8-dp-Innenrand
  // des Rasters (AppSpacing.s8) unter dem Namen – der frühere 4-dp-Rand der
  // Leiste gehört jetzt zum Namen.
  final planet = tester.getRect(find.byKey(const Key('planet_welt1')));
  expect(
    _zwischen(planet.top - kopfzeileUnten, _luftMin, _luftMax),
    isTrue,
    reason:
        'Die Planeten-Karte liegt direkt unter der Kopfzeile '
        '(${planet.top - kopfzeileUnten} dp).',
  );
  final planetName = tester.getRect(find.byKey(const Key('planet_name')));
  expect(
    _zwischen(planetName.top - planet.bottom, 0, _luftMax),
    isTrue,
    reason:
        'Der Name des gewählten Planeten steht direkt unter der '
        'Planeten-Karte (${planetName.top - planet.bottom} dp) – zwischen '
        'beiden liegt nichts als der Rand der Leiste.',
  );
  expect(
    planetName.overlaps(planet),
    isFalse,
    reason:
        'Der Name des gewählten Planeten überdeckt die Planeten-Karte nicht '
        '($planetName gegenüber $planet).',
  );
  final oben = kacheln.map((r) => r.top).reduce(math.min);
  final unten = kacheln.map((r) => r.bottom).reduce(math.max);
  final links = kacheln.map((r) => r.left).reduce(math.min);
  final rechts = kacheln.map((r) => r.right).reduce(math.max);
  expect(
    _zwischen(oben - planetName.bottom, AppSpacing.s8, _luftMax),
    isTrue,
    reason:
        'Das Raster beginnt direkt unter dem Namen des gewählten Planeten '
        '(${oben - planetName.bottom} dp) – der Innenrand des Rasters.',
  );
  expect(
    _zwischen(kosmo.top - unten, _luftMin, _luftMax),
    isTrue,
    reason:
        'Das Raster füllt die Fläche bis zur Kosmo-Leiste: '
        '${kosmo.top - unten} dp Luft (mindestens 12, höchstens 24) – stand '
        'es vorher nur im oberen Drittel, blieb der Rest leer.',
  );
  expect(
    (unten - oben) / (kosmo.top - planet.bottom),
    greaterThanOrEqualTo(_fuellMinAnteil),
    reason:
        'Die Kacheln füllen die Höhe zwischen Kopfzeile und Kosmo-Leiste aus.',
  );
  expect(
    _zwischen(links, 0, _randMax),
    isTrue,
    reason: 'Das Raster beginnt am linken Rand ($links dp).',
  );
  expect(
    _zwischen(groesse.groesse.width - rechts, 0, _randMax),
    isTrue,
    reason: 'Das Raster endet am rechten Rand '
        '(${groesse.groesse.width - rechts} dp).',
  );
  final hoehen = kacheln.map((r) => r.height).toSet();
  final breiten = kacheln.map((r) => r.width).toSet();
  expect(
    hoehen.length,
    1,
    reason: 'Alle Kacheln sind gleich hoch (ein Raster): $hoehen.',
  );
  expect(
    breiten.length,
    1,
    reason: 'Alle Kacheln sind gleich breit (ein Raster): $breiten.',
  );
  for (var i = 0; i < kacheln.length; i++) {
    for (var j = i + 1; j < kacheln.length; j++) {
      final a = kacheln[i], b = kacheln[j];
      final ueberX = math.min(a.right, b.right) - math.max(a.left, b.left);
      final ueberY = math.min(a.bottom, b.bottom) - math.max(a.top, b.top);
      expect(
        ueberX > toleranz && ueberY > toleranz,
        isFalse,
        reason: 'Kacheln überlappen sich: $a und $b.',
      );
      if (ueberX > 0) {
        expect(
          math.max(b.top - a.bottom, a.top - b.bottom),
          greaterThanOrEqualTo(_luftMin - toleranz),
          reason:
              'Zwischen übereinanderliegenden Kacheln liegen mindestens '
              '12 dp: $a und $b.',
        );
      }
      if (ueberY > 0) {
        expect(
          math.max(b.left - a.right, a.left - b.right),
          greaterThanOrEqualTo(_luftMin - toleranz),
          reason:
              'Zwischen nebeneinanderliegenden Kacheln liegen mindestens '
              '12 dp: $a und $b.',
        );
      }
    }
  }
  waechter.pruefen();
}

/// Harte Layout-Regeln der Spielwelt-Übersicht (UI-Überholung, Kriterien 3
/// und 4) in der Prüfgröße [groesse], mit simulierten Status- und
/// Navigationsleisten (SafeArea):
///
/// - jedes interaktive Element sichtbar, unverdeckt (Hit-Test) und mindestens
///   48×48 dp, paarweise keine Überschneidung (generisch über alle
///   interaktiven Elemente des Baums),
/// - kein Overflow – auch beim Scrollen durch die Kacheln,
/// - Systemleisten frei (SafeArea beachtet).
Future<void> _uiPruefungDurchfuehren(
  WidgetTester tester,
  Pruefgroesse groesse,
) async {
  alsAufloesung(tester, groesse.groesse);
  mitSystemleisten(tester);

  // Charaktererstellung ohne Wächter (eigener Screen, nicht Teil dieser
  // Prüfung); der Wächter läuft erst für die Spielwelt.
  await _appStarten(tester);
  await _charakterGestalten(tester);
  final waechter = LayoutWaechter();
  addTearDown(waechter.stoppen);
  await _inDieSpielweltStarten(tester);

  // Die Übersicht zeigt alle Bereiche aus der Registry.
  for (final schluessel in _erwarteteSchluessel) {
    expect(
      find.byKey(Key(schluessel)),
      findsOneWidget,
      reason: 'Die Spielwelt muss „$schluessel“ zeigen (${groesse.name}).',
    );
  }

  // Hart geprüfte Regeln (generisch über ALLE interaktiven Elemente, auch
  // solche, die niemand aufgelistet hat).
  pruefeBedienbarkeit(tester);
  pruefeKeineUeberlappung(tester);

  // Scrollen durch die Kacheln darf nichts überlaufen lassen.
  final scrollen = find.byType(Scrollable).first;
  await tester.drag(scrollen, const Offset(0, -400));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await tester.drag(scrollen, const Offset(0, 400));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));

  expect(
    tester.takeException(),
    isNull,
    reason: 'Beim Scrollen der Spielwelt darf keine Layout-Exception fliegen.',
  );
  pruefeSafeAreaEingehalten(tester);
  waechter.pruefen();
}

/// Stand des Vergleichsbilds der Spielwelt-Übersicht (UI-Überholung, Kriterium
/// 5) in der Prüfgröße [groesse]: derselbe Ablauf wie der Golden-Test
/// (`test/ui/goldens_test.dart` vergleicht die Bilder `welt_*.png`), hier als
/// Messung an den Rechtecken – so segnet eine alte Baseline nicht einen
/// alten Stand:
///
/// - **HUD** (UI-Überholung 2, Teil 2, AP8): Fortschritts-Chip lesbar
///   nebeneinander in der HUD-Schrift, die drei HUD-Chips 12 dp auseinander.
/// - **Kopf-Knöpfe:** Charakter-Mini, Garderoben-Knopf (AP8) und Kosmo-Knopf
///   (Sechs neue Welten, AP3) je mindestens 12 dp voneinander.
/// - **Planeten-Leiste** (Sechs neue Welten, AP4): zwischen Kopfzeile und
///   Kachelraster, Welt 1 mit leerem Fortschrittsring, je mindestens 12 dp
///   Luft.
Future<void> _goldenAblaufPruefen(WidgetTester tester, Pruefgroesse groesse) async {
  alsAufloesung(tester, groesse.groesse);
  await _spielweltOeffnen(tester);

  final waechter = LayoutWaechter();
  await pumpeFuerGolden(tester);
  waechter.pruefen();

  // Der Stand der Baseline (AP8): Fortschritts-Chip im HUD lesbar
  // nebeneinander in der HUD-Schrift, die drei HUD-Chips 12 dp auseinander.
  final hud = messeHud(tester);
  final befunde = [
    ...hudBefunde(hud, level: 1, xpImLevel: 0),
    ...hudChipBefunde(hud),
  ];
  expect(
    befunde,
    isEmpty,
    reason:
        'Fortschritts-Chip im HUD (${groesse.name}), Kriterien 14 und 5: '
        '${befunde.join(' ')}',
  );
  expect(
    find.byKey(const Key('eltern_knopf')),
    findsOneWidget,
    reason:
        'Rechts oben steht der Knopf „Für Eltern“ (eltern_knopf) hinter der '
        'Erwachsenen-Sperre – seit dem Issue „Eltern-Bereich mit '
        'Erwachsenen-Sperre …“ (AP1) an Stelle des Kosmo-Knopfs '
        '(${groesse.name}).',
  );
  expect(
    find.byKey(const Key('kosmo_knopf')),
    findsNothing,
    reason:
        'Der frühere Alters-Knopf kosmo_knopf ist aus der Spielwelt weg '
        '(${groesse.name}).',
  );
  final abstaende = [
    ('Charakter-Mini und Garderoben-Knopf', 'charakter_anzeige', 'charakter_ankleiden_button'),
    ('Garderoben-Knopf und Knopf „Für Eltern“', 'charakter_ankleiden_button', 'eltern_knopf'),
  ];
  for (final (name, links, rechts) in abstaende) {
    final abstand = abstandZwischen(
      tester.getRect(find.byKey(Key(links))),
      tester.getRect(find.byKey(Key(rechts))),
    );
    expect(
      abstand,
      greaterThanOrEqualTo(mindestAbstand - toleranz),
      reason:
          '$name liegen ${abstand.toStringAsFixed(1)} dp auseinander '
          '(Kriterium 5: mindestens 12 dp, ${groesse.name}).',
    );
  }

  // Der Stand der Baseline (AP4, R1): die Planeten-Leiste mit Welt 1 und
  // seinem Fortschrittsring liegt zwischen Kopfzeile und Kachelraster; ein
  // frischer Charakter hat 0 von 3 Orten geschafft – der Ring ist leer.
  final leiste = find.byKey(const Key('planeten_leiste'));
  final planet = find.byKey(const Key('planet_welt1'));
  final ring = find.byKey(const Key('fortschritts_ring_welt1'));
  expect(
    leiste,
    findsOneWidget,
    reason: 'AP4: Die Übersicht trägt die Planeten-Leiste (${groesse.name}).',
  );
  expect(
    planet,
    findsOneWidget,
    reason: 'AP4: Welt 1 ist als Planet in der Leiste zu sehen.',
  );
  expect(
    ring,
    findsOneWidget,
    reason: 'AP4: Welt 1 trägt ihren Fortschrittsring.',
  );
  expect(
    find.descendant(of: planet, matching: find.byType(CircularProgressIndicator)),
    findsOneWidget,
    reason: 'AP4: Der Fortschrittsring zeichnet den Anteil geschaffter Orte.',
  );
  expect(
    tester
        .widget<CircularProgressIndicator>(
          find.descendant(
            of: ring,
            matching: find.byType(CircularProgressIndicator),
          ),
        )
        .value,
    closeTo(0, 0.001),
    reason:
        'AP4: Ein frischer Charakter steht bei 0 von 3 Orten – der Ring ist '
        'leer.',
  );
  expect(
    find.descendant(of: planet, matching: find.byType(Text)),
    findsNothing,
    reason: 'AP4: Der Planet zeigt seinen Fortschritt ohne Text.',
  );
  final planetRect = tester.getRect(planet);
  final kopfzeileUnten = tester.getRect(find.byKey(const Key('eltern_knopf'))).bottom;
  final kachelOben = tester.getRect(find.byKey(const Key('ort_karte_geldstadt'))).top;
  expect(
    planetRect.top - kopfzeileUnten,
    greaterThanOrEqualTo(mindestAbstand - toleranz),
    reason:
        'AP4: Die Planeten-Karte liegt mit mindestens 12 dp unter der '
        'Kopfzeile (${planetRect.top - kopfzeileUnten} dp).',
  );
  expect(
    kachelOben - planetRect.bottom,
    greaterThanOrEqualTo(mindestAbstand - toleranz),
    reason:
        'AP4: Das Kachelraster beginnt mindestens 12 dp unter der '
        'Planeten-Karte (${kachelOben - planetRect.bottom} dp).',
  );

  // Der pixelweise Vergleich des Screens liegt einmal in
  // `test/ui/goldens_test.dart`.
  expect(
    find.byKey(const Key('welt_zurueck_button')),
    findsOneWidget,
    reason: 'Die Spielwelt-Übersicht steht (${groesse.name}).',
  );
}

/// Ein zusätzlicher Ort für den Registry-Test: wie ein späterer Ort des
/// Projekts nur in der Registry angemeldet – Szene und Rückweg nutzt er aus
/// der App ([OrtRahmen] mit Haus-Button).
class _SpielplatzOrt extends Place {
  const _SpielplatzOrt();

  @override
  String get id => 'spielplatz';

  @override
  String get name => 'Spielplatz';

  @override
  Widget get pictogram => const SizedBox(
    width: 150,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Icon(Icons.sports_soccer, size: 120, color: MRColors.tinte),
    ),
  );

  @override
  Widget buildScreen(BuildContext context) => const OrtRahmen(
    ort: _SpielplatzOrt(),
    szene: Icon(Icons.sports_soccer, size: 200, color: MRColors.tinte),
  );
}
