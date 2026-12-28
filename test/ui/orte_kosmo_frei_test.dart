import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/widgets.dart' show Key, RichText, ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/core/registry/place_registry.dart';
import 'package:muenzrakete/core/services/speech.dart';

import '../helfer/companion_pruefung.dart';
import 'helpers/ui_checks.dart' show LayoutWaechter, pumpeFuerGolden, zeilenVon;

/// Orte: Kosmo verdeckt nichts, alle Aktionen sind antippbar (Issue „Kosmo
/// überlappt interaktive Elemente“, AP1 – AK1 bis AK4).
///
/// Für jeden Ort der Registry und jeden der vier Viewports (800×1280 px und
/// 1920×1200 px, je Hoch- und Querformat) wird der Ort über den echten Ablauf
/// geöffnet – App starten, Charakter erstellen, Kachel antippen – mit einem
/// mehrzeiligen Kosmo-Text (300 Zeichen, per Test-Hook gesetzt, damit jede
/// Layoutvariante ihre Zeilengrenze erreicht). Nach Ende aller Animationen
/// prüft [pruefeCompanionFrei]:
///
/// - (a) Blase und Kosmo-Figur liegen vollständig in der reservierten Fläche,
/// - (b) die Fläche schneidet kein interaktives Element,
/// - (c) der Hit-Test in der Mitte jedes interaktiven Elements trifft es,
///     und kein Render-Objekt der Kosmo-Fläche liegt im Trefferpfad,
/// - (d) jedes interaktives Element ist mindestens 48×48 dp,
/// - (e) kein Overflow (`tester.takeException()` ist null, [LayoutWaechter]).
///
/// Ein zweiter Test tippt die Aktion des Orts (Startkarte des Minispiels)
/// und den Haus-Knopf wirklich an: Der Tipp öffnet das Minispiel bzw. die
/// Spielwelt – er trifft die Aktion, nicht Kosmo (AK2).
///
/// Bildschirmfotos (Regression, nach `build/abnahme-bilder/`): Im normalen
/// Lauf entsteht je Ort genau eines, im Viewport der Zielgeräte; die weiteren
/// Viewports laufen nur im langsamen Lauf (Issue „Testsuite verschlanken“,
/// AP1 – Tag `langsam`, `test/langsam/kosmo_fotos_langsam_test.dart`).
void main() {
  for (final ort in placeRegistry.places) {
    for (final viewport in companionViewports) {
      final wo = 'Ort „${ort.name}“, $viewport';

      testWidgets('AK1/AK3 $wo: Kosmo mit mehrzeiligem Hinweis verdeckt kein '
          'interaktives Element, alles ist mindestens 48 dp, kein Overflow', (
        tester,
      ) async {
        companionViewportSetzen(tester, viewport);
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);

        await ortMitKosmoTextOeffnen(tester, ort.id);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // Der Hinweis ist wirklich mehrzeilig und erreicht die Grenze der
        // Blase – sonst prüfte dieser Fall nichts.
        final absatz = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.byKey(const Key('companion_text')),
            matching: find.byType(RichText),
          ),
        );
        if (ort.id == 'bank') {
          // Die Bank hat ihren eigenen Rahmen mit Kosmo im Fluss (kein
          // Overlay, keine Begrenzung) – dort muss der Text mehrzeilig
          // sein, in den Orten am OrtRahmen erreicht er die Zeilengrenze.
          expect(
            zeilenVon(absatz),
            greaterThanOrEqualTo(2),
            reason:
                '$wo: Der 300-Zeichen-Text steht mehrzeilig in der '
                'Blase – der Fall „mehrzeiliger Kosmo-Text“ ist erreicht.',
          );
        } else {
          expect(
            find.byKey(const Key('companion_flaeche')),
            findsOneWidget,
            reason:
                '$wo: Der Ort reserviert die Kosmo-Fläche im Layout '
                '(Anforderung 1).',
          );
          expect(
            absatz.didExceedMaxLines,
            isTrue,
            reason:
                '$wo: Der 300-Zeichen-Text wird in der begrenzten Blase '
                'gekürzt – der Fall „mehrzeiliger Kosmo-Text“ ist erreicht.',
          );
        }

        pruefeCompanionFrei(tester, wo: wo);
        waechter.pruefen();
      });

      testWidgets(
        'AK2 $wo: Startkarte des Minispiels und Haus-Knopf lassen sich bei '
        'mehrzeiligem Hinweis antippen – der Tipp trifft die Aktion',
        (tester) async {
          companionViewportSetzen(tester, viewport);
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          final sprache = FakeSpeechService();

          await ortMitKosmoTextOeffnen(tester, ort.id, sprache: sprache);
          await tester.pumpAndSettle(const Duration(milliseconds: 400));

          // Die Aktion des Orts: die Startkarte des Minispiels (alle Orte
          // der Registry melden eines) – in ihrer Mitte tippen.
          final karten = find.byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key as ValueKey<String>).value.startsWith('spiel_karte_'),
          );
          expect(
            karten,
            findsOneWidget,
            reason: '$wo: Der Ort zeigt die Startkarte seines Minispiels.',
          );
          final aufrufeVorher = sprache.aufrufe.length;
          await tester.tap(karten.first, warnIfMissed: false);
          await tester.pumpAndSettle(const Duration(milliseconds: 400));

          final spiel = find.byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key as ValueKey<String>).value.startsWith('spiel_screen_'),
          );
          expect(
            spiel,
            findsOneWidget,
            reason:
                '$wo: Der Tipp auf die Startkarte öffnet das Minispiel – '
                'er trifft die Karte, nicht Kosmo.',
          );
          expect(
            sprache.aufrufe.length,
            greaterThan(aufrufeVorher),
            reason:
                '$wo: Im Minispiel liest Kosmo die Anleitung vor – der '
                'Screen ist wirklich gewechselt.',
          );

          // Zurück in den Ort, dann der Haus-Knopf: zurück in die Spielwelt.
          await tester.tap(find.byKey(const Key('spiel_zurueck_button')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.byKey(Key('ort_screen_${ort.id}')),
            findsOneWidget,
            reason: '$wo: Der Zurück-Kreis führt zurück in den Ort.',
          );
          await tester.tap(find.byKey(const Key('ort_zurueck_button')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.byKey(const Key('welt_zurueck_button')),
            findsOneWidget,
            reason:
                '$wo: Der Haus-Knopf ist trotz mehrzeiligem Hinweis '
                'antippbar und führt in die Spielwelt.',
          );
          expect(
            find.byKey(Key('ort_screen_${ort.id}')),
            findsNothing,
            reason: '$wo: Der Ort ist verlassen.',
          );
          waechter.pruefen();
        },
      );
    }
  }

  group('Regression: Bildschirmfotos der Orte mit mehrzeiligem Hinweis', () {
    // Fotos nach build/abnahme-bilder (nicht akzeptanzrelevant): Sie zeigen
    // die reservierte Fläche der Orte. Im normalen Lauf entsteht je Ort genau
    // ein Foto, im Viewport der Zielgeräte (quer_1920x1200); die Fotos in
    // den drei weiteren Viewports (Hochformat und 1280×800) tragen das Tag
    // `langsam` und liegen in
    // `test/langsam/kosmo_fotos_langsam_test.dart` (Issue „Testsuite
    // verschlanken“, AP1).
    setUpAll(() {
      autoUpdateGoldenFiles = true;
    });

    for (final ort in placeRegistry.places) {
      testWidgets('Foto Ort „${ort.name}“ mit mehrzeiligem Kosmo-Text – '
          '${fotoViewportNormal.name}', (tester) async {
        companionViewportSetzen(tester, fotoViewportNormal);
        await ortMitKosmoTextOeffnen(tester, ort.id);
        await pumpeFuerGolden(tester);
        await expectLater(
          find.byKey(Key('ort_screen_${ort.id}')),
          matchesGoldenFile(
            '../../build/abnahme-bilder/'
            'ap1-ort-${ort.id}-${fotoViewportNormal.name}.png',
          ),
        );
      });
    }
  });
}
