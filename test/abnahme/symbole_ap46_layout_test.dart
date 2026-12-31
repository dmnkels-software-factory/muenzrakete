import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/alters_abfrage.dart';
import '../helfer/pruefgroessen.dart';
import '../ui/helpers/spiel_oeffnen.dart'
    show
        appStarten,
        levelFeierOeffnen,
        sparzielFeierOeffnen,
        ziehe;
import 'ui2t2_ap8_kit.dart' show FehlerKette;
import 'ui2t2_kit.dart' show fotografieren;
import 'ui_kit.dart'
    show
        InteraktivElement,
        alsAufloesung,
        pruefeBedienbarkeit,
        pruefeKeineUeberlappung,
        pumpeFuerGolden,
        sammleInteraktive,
        touchMinimum;

/// Abnahme „Eigene Symbole statt Material-Icons und keine Zeichnungen im
/// Code“ (Issue 46), Akzeptanzkriterium 4:
///
/// „Alle interaktiven Elemente bleiben ≥ 48×48 dp, keine Überlappungen, kein
/// Overflow bei 800×1280 und 1920×1200 in beiden Ausrichtungen“ [test]
///
/// Die eigenen Symbole sind mehrteilige Grafiken mit eigenem Platzbedarf
/// (Material-Icons waren Schriftzeichen). Deshalb wird auf jedem Screen mit
/// Symbolen gemessen, was ein Kind am Tablett sieht:
///
/// - jedes Bedienelement (Knöpfe, Zieh-Stücke, Ablage-Zonen) ist vollständig
///   sichtbar, unverdeckt und mindestens 48×48 dp groß;
/// - keine zwei Bedienelemente überlappen sich;
/// - kein Overflow und keine Layout-Exception („RenderFlex overflowed“);
/// - jedes Symbol liegt vollständig in seinem Knopf, wenn es in einem liegt
///   – es ragt nicht heraus – und jedes freistehende Symbol (Deko neben Text,
///   Sterne, Piktogramm-Reihen der Anleitungen) überdeckt kein Bedienelement;
///   bei modalen Feiern (Belohnung, Level-Feier, Sparziel-Feier) gelten beide
///   Regeln für die Symbole der Feier gegen die Bedienelemente der Feier –
///   die abgedunkelte Spielwelt dahinter liegt unter dem Overlay und kann
///   dessen Knöpfe nicht verdecken;
/// - die Symbole der Symbol-Tabelle des Issues liegen wirklich auf dem Screen
///   (sonst prüfte dieser Test einen Screen ohne Symbole).
///
/// Die Level-Feier ist seit dem Blocker „Beim Level-Aufstieg liegt ‚Weiter!‘
/// außerhalb des Bildes“ (#106, AK3) überall antippbar: Ein GestureDetector
/// über der ganzen Fläche der Feier schließt sie. Er umschließt auch den
/// Knopf „Weiter!“ – [sammleInteraktive] fasst beide deshalb zu einem Ziel
/// (der Fläche) zusammen, und die allgemeine 48-dp- und Treffbarkeitsprüfung
/// sähe nur noch die Fläche. Der Knopf bleibt aber ein eigenes Bedienelement
/// und wird für die Level-Feier ausdrücklich geprüft ([pruefeWeiterKnopf]).
///
/// Gespielt wird wie ein Kind – ein Weg über die echte Oberfläche (tippen,
/// ziehen) in allen vier Größen (800×1280 und 1920×1200, jeweils hochkant und
/// quer): Erster Start → Spielwelt → Garderobe → Spielwelt → Einkaufsladen →
/// Minispiel → Einkauf bezahlen → Belohnung; dazu Level-Feier und
/// Sparziel-Feier der Bank.
void main() {
  // Bildschirmfotos werden geschrieben, nicht verglichen (kein Kriterium).
  autoUpdateGoldenFiles = true;

  /// Fester Endzustand nach allen Animationen, Bilder dekodiert (wie für die
  /// Goldens), damit die Maße den sichtbaren Elementen entsprechen.
  Future<void> pumpe(WidgetTester tester) => pumpeFuerGolden(tester);

  Finder key(String schluessel) => find.byKey(Key(schluessel));

  /// Globales Rechteck eines Symbol-Elements (wie [InteraktivElement.rect]).
  Rect globalRect(Element element) {
    final ro = element.renderObject! as RenderBox;
    return ro.localToGlobal(Offset.zero) & ro.size;
  }

  /// Liegt [element] unter einem interaktiven Element der Liste?
  InteraktivElement? knopfVon(Element element, List<InteraktivElement> ziele) {
    for (final ziel in ziele) {
      var drin = false;
      element.visitAncestorElements((a) {
        if (identical(a, ziel.element)) {
          drin = true;
          return false;
        }
        return true;
      });
      if (drin) return ziel;
    }
    return null;
  }

  /// Messung eines Screens mit Symbolen: die Regeln des Kriteriums für die
  /// Bedienelemente und die Lage der Symbole. [bereich] grenzt bei modalen
  /// Feiern auf das Overlay ein.
  void pruefeScreenMitSymbolen(
    WidgetTester tester,
    String wo, {
    required Map<Symbol, int> erwartet,
    Finder? bereich,
  }) {
    // Nicht ins Leere geprüft: die Symbole des Issues liegen auf dem Screen.
    for (final eintrag in erwartet.entries) {
      final finder = bereich == null
          ? find.byWidgetPredicate(
              (w) => w is SymbolBild && w.symbol == eintrag.key,
            )
          : find.descendant(
              of: bereich,
              matching: find.byWidgetPredicate(
                (w) => w is SymbolBild && w.symbol == eintrag.key,
              ),
            );
      expect(
        finder,
        findsNWidgets(eintrag.value),
        reason: '$wo: Das Symbol ${eintrag.key.name} liegt '
            '${eintrag.value}-mal auf dem Screen (Symbol-Tabelle des Issues).',
      );
    }

    // Die funktionalen Regeln: sichtbar, unverdeckt, ≥ 48 dp, keine zwei
    // überlappen sich.
    pruefeBedienbarkeit(tester, bereich: bereich);
    pruefeKeineUeberlappung(tester, bereich: bereich);

    // Die Lage der Symbole: im Knopf vollständig darin, sonst frei. Bei
    // einem modalen Overlay ([bereich]) nur die Symbole des Overlays: Die
    // Spielwelt dahinter ist abgedunkelt und liegt unter dem Overlay – ihre
    // Symbole können dessen Bedienelemente nicht verdecken. (Die Level-Feier
    // ist seit #106 überall antippbar; ihre Trefferfläche füllt das Bild,
    // sonst meldete die Regel jedes Symbol der Welt dahinter.)
    final ziele = sammleInteraktive(tester, bereich: bereich);
    final symbole = bereich == null
        ? find.byType(SymbolBild)
        : find.descendant(of: bereich, matching: find.byType(SymbolBild));
    var gezahlt = 0;
    for (final element in symbole.evaluate()) {
      final ro = element.renderObject;
      if (ro is! RenderBox || !ro.hasSize) continue;
      final rect = ro.localToGlobal(Offset.zero) & ro.size;
      if (rect.isEmpty) continue;
      gezahlt++;
      final knopf = knopfVon(element, ziele);
      final name = (element.widget as SymbolBild).symbol.name;
      if (knopf != null) {
        final fass = knopf.rect.inflate(0.5);
        expect(
          fass.contains(rect.topLeft) && fass.contains(rect.bottomRight),
          isTrue,
          reason: '$wo: Das Symbol $name liegt vollständig in seinem Knopf '
              '(${knopf.name}): Symbol $rect, Knopf ${knopf.rect}.',
        );
      } else {
        for (final ziel in ziele) {
          final schnitt = ziel.rect.intersect(rect);
          expect(
            schnitt.isEmpty || schnitt.width <= 0.5 || schnitt.height <= 0.5,
            isTrue,
            reason: '$wo: Das freistehende Symbol $name ($rect) überdeckt das '
                'Bedienelement ${ziel.name} (${ziel.rect}) – Schnitt $schnitt.',
          );
        }
      }
    }
    expect(
      gezahlt,
      greaterThan(0),
      reason: '$wo: Auf dem Screen liegen Symbole, sonst prüft dieses '
          'Kriterium hier nichts.',
    );
  }

  /// Prüft den Knopf „Weiter!“ der Level-Feier ausdrücklich (Blocker #106,
  /// AK3): Die Trefferfläche „Überall antippbar“ der Feier umschließt ihn,
  /// deshalb fasst [sammleInteraktive] beide zur Fläche zusammen und die
  /// allgemeine Prüfung ([pruefeBedienbarkeit]) sieht nur noch diese. Der
  /// Knopf bleibt aber ein eigenes Bedienelement: vollständig auf dem
  /// Screen, an seiner Mitte treffbar (ein Tap träfe ihn, nicht nur die
  /// Fläche), mindestens 48×48 dp, und sein Raketen-Symbol liegt vollständig
  /// darin.
  void pruefeWeiterKnopf(WidgetTester tester, String wo) {
    const name = 'Knopf „Weiter!“ (levelup_weiter)';
    final knopf = key('levelup_weiter');
    expect(knopf, findsOneWidget, reason: '$wo: Die Level-Feier hat $name.');
    final logisch =
        tester.view.physicalSize / tester.view.devicePixelRatio;
    final rect = tester.getRect(knopf);
    expect(
      rect.left >= -0.5 &&
          rect.top >= -0.5 &&
          rect.right <= logisch.width + 0.5 &&
          rect.bottom <= logisch.height + 0.5,
      isTrue,
      reason: '$wo: $name ragt über den Screen hinaus: $rect '
          '(Screen: $logisch).',
    );
    expect(
      knopf.hitTestable(),
      findsOneWidget,
      reason: '$wo: $name ist an seiner Mitte verdeckt oder außerhalb des '
          'Screens – ein Tap träfe ihn nicht.',
    );
    expect(
      rect.width,
      greaterThanOrEqualTo(touchMinimum),
      reason: '$wo: $name ist nur ${rect.width} dp breit – Minimum '
          '$touchMinimum dp.',
    );
    expect(
      rect.height,
      greaterThanOrEqualTo(touchMinimum),
      reason: '$wo: $name ist nur ${rect.height} dp hoch – Minimum '
          '$touchMinimum dp.',
    );
    final rakete = find.descendant(
      of: knopf,
      matching: find.byWidgetPredicate(
        (w) => w is SymbolBild && w.symbol == Symbol.rakete,
      ),
    );
    expect(
      rakete,
      findsOneWidget,
      reason: '$wo: $name trägt genau ein Raketen-Symbol.',
    );
    final symbolRect = globalRect(rakete.evaluate().single);
    final fass = rect.inflate(0.5);
    expect(
      fass.contains(symbolRect.topLeft) && fass.contains(symbolRect.bottomRight),
      isTrue,
      reason: '$wo: Das Raketen-Symbol liegt vollständig in $name: Symbol '
          '$symbolRect, Knopf $rect.',
    );
  }

  group('AK4 Screens mit Symbolen in allen vier Größen', () {
    for (final groesse in pruefgroessen) {
      final wo = '(${groesse.name})';

      testWidgets(
        'App durchspielen: Start → Spielwelt → Garderobe → Einkaufsladen → Belohnung – jedes Bedienelement ≥ 48×48 dp, nichts überlappt, kein Overflow, Symbole liegen in ihren Knöpfen — ${groesse.name}',
        (tester) async {
          alsAufloesung(tester, groesse.groesse);
          final kette = FehlerKette();
          addTearDown(kette.stoppen);

          await appStarten(tester);
          await pumpe(tester);
          pruefeScreenMitSymbolen(
            tester,
            'Start (Charakter gestalten) $wo',
            erwartet: {
              Symbol.rakete: 1,
              Symbol.schere: 1,
              Symbol.gesicht: 1,
              Symbol.pinsel: 1,
              Symbol.kleidung: 1,
            },
          );

          await tester.tap(key('start_button'));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await alterBeantworten(tester, 8);
          await pumpe(tester);
          pruefeScreenMitSymbolen(
            tester,
            'Spielwelt $wo',
            erwartet: {Symbol.haus: 1, Symbol.kleidung: 1, Symbol.stern: 1},
          );
          if (groesse.name == 'quer_1920x1200') {
            await fotografieren(tester, 'ap46-spielwelt-${groesse.name}');
          }

          await tester.tap(key('charakter_ankleiden_button'));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await pumpe(tester);
          pruefeScreenMitSymbolen(
            tester,
            'Garderobe $wo',
            erwartet: {Symbol.haus: 1, Symbol.schloss: 3, Symbol.rakete: 1},
          );

          await tester.tap(key('ankleide_zurueck_button'));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await tester.tap(key('ort_karte_einkaufsladen'));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await pumpe(tester);
          pruefeScreenMitSymbolen(
            tester,
            'Ort Einkaufsladen $wo',
            // Seit dem Issue „Minispiel-Karten: Schwierigkeits-Sterne sehen
            // wie verdiente Sterne aus“ zeigt die Karte keine Sterne mehr –
            // die drei Schwierigkeits-Sterne liegen nicht mehr auf dem
            // Screen; Haus und Play bleiben.
            erwartet: {Symbol.haus: 1, Symbol.play: 1},
          );
          expect(
            find.descendant(
              of: key('spiel_karte_einkaufsladen_bezahlen'),
              matching: find.byWidgetPredicate(
                (w) =>
                    w is SymbolBild &&
                    (w.symbol == Symbol.stern || w.symbol == Symbol.sternLeer),
              ),
            ),
            findsNothing,
            reason: 'Ort Einkaufsladen $wo: Die Minispiel-Karte zeigt keinen '
                'Schwierigkeits-Stern mehr (voll oder leer).',
          );

          await tester.tap(key('spiel_karte_einkaufsladen_bezahlen'));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await pumpe(tester);
          // Der Zurück-Knopf des Minispiels führt nur einen Schritt zurück
          // (zum Ort) und zeigt den linken Pfeil, nicht das Haus – das Haus
          // bedeutet nur noch Spielwelt bzw. Start (Issue „Haus-Symbol
          // bedeutet mal Start, mal einen Schritt zurück“). In der
          // Wechselgeld-Phase zeigt bereits die Piktogramm-Demo (Kasse ←
          // Münze) einen linken Pfeil – dort stehen deshalb zwei.
          pruefeScreenMitSymbolen(
            tester,
            'Minispiel Einkaufsladen $wo',
            erwartet: {Symbol.pfeilLinks: 1, Symbol.laden: 1},
          );
          expect(
            find.descendant(
              of: key('spiel_zurueck_button'),
              matching: find.byWidgetPredicate(
                (w) => w is SymbolBild && w.symbol == Symbol.pfeilLinks,
              ),
            ),
            findsOneWidget,
            reason: 'Minispiel Einkaufsladen $wo: Der linke Pfeil liegt im '
                'Zurück-Knopf.',
          );

          await tester.tap(key('ware_ball'));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await ziehe(tester, key('geldstueck_500'), key('kasse'));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await ziehe(tester, key('geldstueck_200'), key('kasse'));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await pumpe(tester);
          pruefeScreenMitSymbolen(
            tester,
            'Minispiel Einkaufsladen (Wechselgeld) $wo',
            erwartet: {Symbol.pfeilLinks: 2, Symbol.sparschwein: 2},
          );
          expect(
            find.descendant(
              of: key('spiel_zurueck_button'),
              matching: find.byWidgetPredicate(
                (w) => w is SymbolBild && w.symbol == Symbol.pfeilLinks,
              ),
            ),
            findsOneWidget,
            reason: 'Minispiel Einkaufsladen (Wechselgeld) $wo: Einer der '
                'beiden linken Pfeile liegt im Zurück-Knopf, der andere in '
                'der Piktogramm-Demo.',
          );

          await ziehe(tester, key('schublade_100'), key('wechselgeld_fach'));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await ziehe(tester, key('schublade_50'), key('wechselgeld_fach'));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(key('belohnung'), findsOneWidget);
          await pumpe(tester);
          // Seit dem Issue „Belohnungsgeld zeigt ein Sparschwein, landet aber
          // im Geldbeutel“ zeigt der Geld-Chip (belohnung_geld) die Münze der
          // Geld-Anzeige des HUD statt des Sparschweins – das Sparschwein
          // liegt auf dem Belohnungsscreen nicht mehr.
          pruefeScreenMitSymbolen(
            tester,
            'Belohnung $wo',
            erwartet: {
              Symbol.stern: 3,
              Symbol.rakete: 1,
              Symbol.nochmal: 1,
              Symbol.pfeilRechts: 1,
            },
            bereich: key('belohnung'),
          );
          expect(
            find.descendant(
              of: key('belohnung'),
              matching: find.byWidgetPredicate(
                (w) => w is SymbolBild && w.symbol == Symbol.sparschwein,
              ),
            ),
            findsNothing,
            reason: 'Belohnung $wo: Kein Sparschwein mehr im '
                'Belohnungsfenster (der Geldgewinn landet im Geldbeutel).',
          );
          kette.pruefen();
        },
      );

      testWidgets(
        'Level-Feier und Sparziel-Feier: Knöpfe mit Symbol ≥ 48×48 dp, nichts überlappt, kein Overflow — ${groesse.name}',
        (tester) async {
          alsAufloesung(tester, groesse.groesse);
          final kette = FehlerKette();
          addTearDown(kette.stoppen);

          await levelFeierOeffnen(tester);
          await pumpe(tester);
          pruefeScreenMitSymbolen(
            tester,
            'Level-Feier $wo',
            erwartet: {Symbol.stern: 3, Symbol.rakete: 1},
            bereich: key('levelup_feier'),
          );
          // Der Knopf „Weiter!“ liegt in der Tipp-überall-Fläche der Feier
          // (#106, AK3) und wird deshalb ausdrücklich geprüft.
          pruefeWeiterKnopf(tester, 'Level-Feier $wo');

          await sparzielFeierOeffnen(tester);
          await pumpe(tester);
          pruefeScreenMitSymbolen(
            tester,
            'Sparziel-Feier $wo',
            erwartet: {
              Symbol.geschenk: 1,
              Symbol.stern: 3,
              Symbol.pfeilRechtsAktion: 1,
            },
            bereich: key('sparziel_feier'),
          );
          kette.pruefen();
        },
      );
    }
  });
}

