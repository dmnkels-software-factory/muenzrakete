import 'package:flutter/foundation.dart' show Key;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/widgets.dart' show RichText;
import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/core/registry/minigame_registry.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/companion_flaeche.dart';

import '../helfer/companion_pruefung.dart';
import 'helpers/minispiel_faelle.dart';
import 'helpers/spiel_oeffnen.dart' show ziehe;
import 'helpers/ui_checks.dart'
    show LayoutWaechter, abstandZwischen, pumpeFuerGolden, zeilenVon;

/// Minispiele: Kosmo verdeckt nichts, Spielfeld und Spiel-Buttons bleiben
/// benutzbar (Issue „Kosmo überlappt interaktive Elemente“, AP2 – AK5 bis
/// AK8).
///
/// Für jedes Minispiel der Registry und jeden der vier Viewports (800×1280 px
/// und 1920×1200 px, je Hoch- und Querformat) wird das Minispiel über den
/// echten Ablauf geöffnet – App starten, Charakter erstellen, Orts-Kachel,
/// Auswahl-Karte – mit einem mehrzeiligen Kosmo-Text (300 Zeichen, per
/// Test-Hook gesetzt, damit jede Layoutvariante ihre Zeilengrenze erreicht).
/// Nach Ende aller Animationen prüft [pruefeCompanionFrei]:
///
/// - (a) Blase und Kosmo-Figur liegen vollständig in der reservierten Fläche,
/// - (b) die Fläche schneidet kein interaktives Element,
/// - (c) der Hit-Test in der Mitte jedes interaktiven Elements trifft es,
///     und kein Render-Objekt der Kosmo-Fläche liegt im Trefferpfad,
/// - (d) jedes interaktive Element ist mindestens 48×48 dp,
/// - (e) kein Overflow (`tester.takeException()` ist null, [LayoutWaechter]),
/// - (f) das Spielfeld (`spiel_feld`) ist nicht leer und liegt mit mindestens
///     12 dp Abstand außerhalb der Kosmo-Fläche.
///
/// Ein zweiter Test spielt je Minispiel eine echte Runde (Ziehen und Tippen
/// auf dem Spielfeld, Phasenwechsel) und tippt den Zurück-Kreis: Jeder Tipp
/// trifft das Spiel, nicht Kosmo (AK6). Die Vorlesefunktion bekommt beim Tipp
/// auf die Blase den vollständigen Hinweis, nicht die gekürzte Anzeige.
/// Die Minispiele der Prüfung (Name, Weg durch die App, Vorlesetexte) stehen
/// in `helpers/minispiel_faelle.dart`.
///
/// Bildschirmfotos (Regression, nach `build/abnahme-bilder/`): Im normalen
/// Lauf entsteht je Minispiel genau eines, im Viewport der Zielgeräte; die
/// weiteren Viewports laufen nur im langsamen Lauf (Issue „Testsuite
/// verschlanken“, AP1 – Tag `langsam`,
/// `test/langsam/kosmo_fotos_langsam_test.dart`).
void main() {
  // Deterministische Aufgaben für die Geldstadt (Set der jüngsten Stufe, Kind
  // mit 7 Jahren – AP7: 1 €, 2 €, 5 €) – die Runde der AK6-Tests zieht genau
  // diese Stücke.
  setUp(GeldstadtSortieren.rundeZuruecksetzen);

  test('Die Prüfliste deckt jedes Minispiel der Registry ab (AK8)', () {
    expect(
      minispiele.map((s) => s.screen).toSet(),
      unorderedEquals(
        MinigameRegistry().spiele.map((m) => Key('spiel_screen_${m.id}')),
      ),
      reason: 'Jedes registrierte Minispiel muss in der Prüfung stehen – '
          'sonst ließe die Parametrisierung eines aus.',
    );
  });

  /// Spielt eine echte Runde des Minispiels auf dem Spielfeld: Ziehen und
  /// Tippen muss treffen, der Phasen-Chip wechselt.
  Future<void> rundeSpielen(WidgetTester tester, Spiel spiel) async {
    switch (spiel.ortId) {
      case 'geldstadt':
        // Phase 1 lösen: jedes Stück in seine Kiste → Sortier-Phase.
        for (final cent in const [100, 200, 500]) {
          await ziehe(
            tester,
            find.byKey(Key('geldstueck_$cent')),
            find.byKey(Key('kiste_$cent')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
        }
        expect(
          find.byKey(const Key('phase_sortieren')),
          findsOneWidget,
          reason: 'Die Züge auf dem Spielfeld sind angekommen.',
        );
      case 'einkaufsladen':
        // Ware antippen → Bezahlen; 2 € auf die Kasse → Wechselgeld.
        await tester.tap(find.byKey(const Key('ware_apfel')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('phase_bezahlen')),
          findsOneWidget,
          reason: 'Der Tipp auf die Ware ist angekommen.',
        );
        await ziehe(
          tester,
          find.byKey(const Key('geldstueck_200')),
          find.byKey(const Key('kasse')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('phase_wechselgeld')),
          findsOneWidget,
          reason: 'Der Zug auf die Kasse ist angekommen.',
        );
      case 'bank':
        // 2 € ins Sparschwein werfen → die Münze liegt nicht mehr oben
        // (Runde der jüngsten Stufe, Kind mit 7 Jahren – AP7: Ziel 3 € aus
        // 2 € und 1 €, Ablenk-Münze 5 €).
        await ziehe(
          tester,
          find.byKey(const Key('geldstueck_200')),
          find.byKey(const Key('sparschwein_einzahlen')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('geldstueck_200')),
          findsNothing,
          reason: 'Der Zug ins Sparschwein ist angekommen.',
        );
    }
  }

  for (final spiel in minispiele) {
    for (final viewport in companionViewports) {
      final wo = '${spiel.name}, $viewport';
      final quer = viewport.physisch.width > viewport.physisch.height;

      testWidgets(
        'AK5/AK7 $wo: Kosmo mit mehrzeiligem Hinweis verdeckt kein interaktives '
        'Element, das Spielfeld bleibt frei, alles ist mindestens 48 dp, '
        'kein Overflow', (tester) async {
          companionViewportSetzen(tester, viewport);
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);

          await minigameMitKosmoTextOeffnen(
            tester,
            ortKartenKey: spiel.ortKarte,
            spielKartenKey: spiel.auswahlKarte,
            spielScreenKey: spiel.screen,
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));

          // Der Fall aus dem Issue ist wirklich erreicht: Der Hinweis ist
          // mehrzeilig und erreicht die Zeilengrenze der Blase.
          final absatz = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.byKey(const Key('companion_text')),
              matching: find.byType(RichText),
            ),
          );
          expect(
            zeilenVon(absatz),
            greaterThanOrEqualTo(2),
            reason: '$wo: Der 300-Zeichen-Text steht mehrzeilig in der Blase.',
          );
          expect(
            absatz.didExceedMaxLines,
            isTrue,
            reason: '$wo: Der 300-Zeichen-Text wird in der begrenzten Blase '
                'gekürzt – der Fall „mehrzeiliger Kosmo-Text“ ist erreicht.',
          );

          // Die reservierte Fläche ist da und liegt, wie der Entwurf es für
          // das Format vorsieht: Hochformat Fußzeile unter dem Spielfeld,
          // Querformat Seitenpalte links davon – mit 12 dp Abstand.
          final flaeche = find.byKey(const Key('companion_flaeche'));
          expect(flaeche, findsOneWidget, reason: '$wo: Fläche reserviert.');
          final flaecheRect = tester.getRect(flaeche);
          final feldRect = tester.getRect(find.byKey(const Key('spiel_feld')));
          expect(
            flaecheRect.width,
            closeTo(quer ? companionPaltenBreite : viewport.logisch.width - 32, 0.5),
            reason: '$wo: Die Fläche hat die feste Breite der Variante.',
          );
          expect(
            flaecheRect.height,
            closeTo(quer ? feldRect.height : companionFusszeilenHoehe(CompanionLayout.fusszeile), 0.5),
            reason: '$wo: Die Fläche hat die feste Höhe der Variante – '
                'unabhängig vom Text.',
          );
          if (quer) {
            expect(flaecheRect.right, lessThanOrEqualTo(feldRect.left),
                reason: '$wo: Querformat – Kosmo steht links neben dem Spielfeld.');
          } else {
            expect(flaecheRect.top, greaterThanOrEqualTo(feldRect.bottom),
                reason: '$wo: Hochformat – Kosmo steht unter dem Spielfeld.');
          }
          expect(
            abstandZwischen(feldRect, flaecheRect),
            greaterThanOrEqualTo(AppSpacing.s12 - 0.5),
            reason: '$wo: Mindestens 12 dp zwischen Spielfeld und Kosmo-Fläche.',
          );

          pruefeCompanionFrei(
            tester,
            wo: wo,
            spielfeld: find.byKey(const Key('spiel_feld')),
          );
          waechter.pruefen();
        },
      );

      testWidgets(
        'AK6 $wo: Spielfeld und Spiel-Buttons lassen sich bei mehrzeiligem '
        'Hinweis bedienen – der Tipp trifft das Spiel, nicht Kosmo',
        (tester) async {
          companionViewportSetzen(tester, viewport);
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          final sprache = FakeSpeechService();

          await minigameMitKosmoTextOeffnen(
            tester,
            ortKartenKey: spiel.ortKarte,
            spielKartenKey: spiel.auswahlKarte,
            spielScreenKey: spiel.screen,
            sprache: sprache,
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));

          // Eine echte Runde: Ziehen und Tippen auf dem Spielfeld.
          await rundeSpielen(tester, spiel);
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          pruefeCompanionFrei(
            tester,
            wo: '$wo (nach der Runde)',
            spielfeld: find.byKey(const Key('spiel_feld')),
          );

          // Der Tipp auf die Blase liest den vollständigen Hinweis der
          // aktuellen Phase vor – nicht die gekürzte Anzeige (Entwurf 5).
          final aufrufeVorher = sprache.aufrufe.length;
          await tester.tap(find.byKey(const Key('companion_sprechblase')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            sprache.aufrufe.length,
            greaterThan(aufrufeVorher),
            reason: '$wo: Der Tipp auf die Blase wiederholt das Vorlesen.',
          );
          expect(
            sprache.aufrufe.last,
            spiel.anleitungNachRunde,
            reason: '$wo: Vorgelesen wird der Quelltext der aktuellen Phase, '
                'nicht die gekürzte Anzeige '
                '(hier: ${spiel.anleitungNachRunde}).',
          );

          // Der Zurück-Kreis ist antippbar und führt zurück in den Ort.
          await tester.tap(find.byKey(const Key('spiel_zurueck_button')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.byKey(Key('ort_screen_${spiel.ortId}')),
            findsOneWidget,
            reason: '$wo: Der Zurück-Kreis führt trotz mehrzeiligem Hinweis '
                'zurück in den Ort.',
          );
          waechter.pruefen();
        },
      );
    }
  }

  group('Drehen des Tablets: Der Spielzustand überlebt den Layout-Wechsel',
      () {
    for (final (von, nach) in [
      (companionViewports[0], companionViewports[1]),
      (companionViewports[1], companionViewports[0]),
    ]) {
      testWidgets(
        'Sparabenteuer: Eine geworfene Münze bleibt geworfen, wenn von $nach '
        'auf $von gedreht wird – Fußzeile ↔ Seitenpalte',
        (tester) async {
          companionViewportSetzen(tester, von);
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);

          await minigameMitKosmoTextOeffnen(
            tester,
            ortKartenKey: const Key('ort_karte_bank'),
            spielKartenKey: const Key('bank_minigame_karte'),
            spielScreenKey: const Key('spiel_screen_sparabenteuer_werfen'),
          );
          // 2 € ins Sparschwein (Kind mit 7 Jahren, AP7: Ziel 3 € aus 2 €
          // und 1 €, Ablenk-Münze 5 €).
          await ziehe(
            tester,
            find.byKey(const Key('geldstueck_200')),
            find.byKey(const Key('sparschwein_einzahlen')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(find.byKey(const Key('geldstueck_200')), findsNothing);

          // Drehen: derselbe Baum, andere Maße → andere Layoutvariante.
          tester.view.physicalSize = nach.physisch;
          tester.view.devicePixelRatio = nach.dpr;
          await tester.pumpAndSettle(const Duration(milliseconds: 400));

          final quer = nach.physisch.width > nach.physisch.height;
          final flaeche = tester.getRect(
            find.byKey(const Key('companion_flaeche')),
          );
          final feld = tester.getRect(find.byKey(const Key('spiel_feld')));
          expect(
            quer ? flaeche.right <= feld.left : flaeche.top >= feld.bottom,
            isTrue,
            reason: 'Nach dem Drehen gilt die Variante des neuen Formats.',
          );
          expect(
            find.byKey(const Key('geldstueck_200')),
            findsNothing,
            reason: 'Die geworfene Münze ist nach dem Drehen noch im Schwein '
                '(Risiko „Spielzustand überlebt den Wechsel“).',
          );
          expect(
            find.byKey(const Key('geldstueck_100')),
            findsOneWidget,
            reason: 'Die übrigen Münzen liegen weiterhin oben.',
          );
          pruefeCompanionFrei(
            tester,
            wo: 'Sparabenteuer nach dem Drehen ($nach)',
            spielfeld: find.byKey(const Key('spiel_feld')),
          );
          waechter.pruefen();
        },
      );
    }
  });

  group('Regression: Bildschirmfotos der Minispiele mit mehrzeiligem Hinweis',
      () {
    // Fotos nach build/abnahme-bilder (nicht akzeptanzrelevant): Sie zeigen
    // die reservierte Fläche – Fußzeile hoch, Seitenpalte quer – je
    // Minispiel. Im normalen Lauf entsteht je Minispiel genau ein Foto, im
    // Viewport der Zielgeräte (quer_1920x1200); die Fotos in den drei
    // weiteren Viewports (Hochformat und 1280×800) tragen das Tag `langsam`
    // und liegen in `test/langsam/kosmo_fotos_langsam_test.dart` (Issue
    // „Testsuite verschlanken“, AP1).
    setUpAll(() {
      autoUpdateGoldenFiles = true;
    });

    for (final spiel in minispiele) {
      testWidgets(
        'Foto ${spiel.name} mit mehrzeiligem Kosmo-Text – '
        '${fotoViewportNormal.name}',
        (tester) async {
          companionViewportSetzen(tester, fotoViewportNormal);
          await minigameMitKosmoTextOeffnen(
            tester,
            ortKartenKey: spiel.ortKarte,
            spielKartenKey: spiel.auswahlKarte,
            spielScreenKey: spiel.screen,
          );
          await pumpeFuerGolden(tester);
          await expectLater(
            find.byKey(spiel.screen),
            matchesGoldenFile(
              '../../build/abnahme-bilder/'
              'ap2-minispiel-${spiel.ortId}-${fotoViewportNormal.name}.png',
            ),
          );
        },
      );
    }
  });
}
