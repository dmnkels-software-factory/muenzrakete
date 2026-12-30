import 'package:flutter/widgets.dart' show Key;
import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/widgets/back_circle_button.dart';

import '../helfer/layout_check.dart';
import '../helfer/pruefgroessen.dart';
import '../helfer/symbol_finder.dart';
import 'helpers/spiel_oeffnen.dart';
import 'helpers/ui_checks.dart';

/// Zurück-Knopf der Minispiele (Issue „Haus-Symbol bedeutet mal Start, mal
/// einen Schritt zurück“, AP1 – Akzeptanzkriterien 1 und 2).
///
/// Das Haus bedeutet in der App nur noch „zur Spielwelt bzw. zum Start“. Der
/// Knopf oben links im Minispiel führt aber nur einen Schritt zurück – zum
/// Ort – und zeigt deshalb den linken Pfeil (`Symbol.pfeilLinks`) statt des
/// Hauses. Ziel, Trefferfläche und Label („Zurück zum Ort“) bleiben.
///
/// Die System-Zurück-Geste (Android) muss wie der Pfeil-Knopf zum Ort führen;
/// im Test löst sie `tester.binding.handlePopRoute()` aus – derselbe Weg,
/// den das Gerät einschlägt (`WidgetsBinding.handlePopRoute` → `Navigator
/// .maybePop`).
///
/// Alle drei Minispiele werden über den echten Ablauf geöffnet (Charakter
/// erstellen → Spielwelt → Ort → Auswahl-Karte); die Auflösung ist die der
/// Zielgeräte ([aufloesungNormal]), der Geldstadt-Kopf zusätzlich einmal im
/// kompakten Phone-Querformat.
void main() {
  final zurueck = find.byKey(const Key('spiel_zurueck_button'));

  /// Die drei Minispiele mit dem Weg dorthin: Kachel des Ortes in der
  /// Spielwelt, Auswahl-Karte im Ort, Key des Minispiel-Screens und Key des
  /// Ort-Screens (Ziel des Zurück-Knopfs).
  const spiele = [
    (
      name: 'Münzen sortieren',
      ortKarte: Key('ort_karte_geldstadt'),
      karte: Key('spiel_karte_geldstadt_sortieren'),
      screen: Key('spiel_screen_geldstadt_sortieren'),
      ort: Key('ort_screen_geldstadt'),
    ),
    (
      name: 'Einkaufen',
      ortKarte: Key('ort_karte_einkaufsladen'),
      karte: Key('spiel_karte_einkaufsladen_bezahlen'),
      screen: Key('spiel_screen_einkaufsladen_bezahlen'),
      ort: Key('ort_screen_einkaufsladen'),
    ),
    (
      name: 'Sparabenteuer',
      ortKarte: Key('ort_karte_bank'),
      karte: Key('bank_minigame_karte'),
      screen: Key('spiel_screen_sparabenteuer_werfen'),
      ort: Key('ort_screen_bank'),
    ),
  ];

  setUp(GeldstadtSortieren.rundeZuruecksetzen);

  /// Prüft, dass der Zurück-Knopf den linken Pfeil trägt – nicht das Haus –
  /// und weiter „Zurück zum Ort“ heißt.
  void erwartePfeil(WidgetTester tester, String wo) {
    final knopf = tester.widget<BackCircleButton>(zurueck);
    expect(
      knopf.symbol,
      Symbol.pfeilLinks,
      reason:
          '$wo (AK1): Der Zurück-Knopf zeigt den linken Pfeil, weil er '
          'nur einen Schritt zurück zum Ort führt.',
    );
    expect(
      find.descendant(of: zurueck, matching: symbol(Symbol.pfeilLinks)),
      findsOneWidget,
      reason: '$wo (AK1): Im Zurück-Knopf liegt genau ein Pfeil-links-Symbol.',
    );
    expect(
      find.descendant(of: zurueck, matching: symbol(Symbol.haus)),
      findsNothing,
      reason:
          '$wo (AK1): Im Zurück-Knopf liegt kein Haus mehr – das Haus '
          'bedeutet nur noch Spielwelt bzw. Start.',
    );
    expect(
      knopf.semantischesLabel,
      'Zurück zum Ort',
      reason: '$wo: Das Label für den Screenreader bleibt „Zurück zum Ort“.',
    );
  }

  group('Pfeil-Knopf im Minispiel (AK1)', () {
    for (final spiel in spiele) {
      testWidgets(
        'Minispiel ${spiel.name}: Zurück-Knopf zeigt den linken Pfeil statt '
        'des Hauses, ein Tipp führt zum Ort (AK1)',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          alsAufloesung(tester, aufloesungNormal.groesse);
          await minigameOeffnen(
            tester,
            ortKartenKey: spiel.ortKarte,
            spielKartenKey: spiel.karte,
            spielScreenKey: spiel.screen,
          );
          erwartePfeil(tester, 'Minispiel ${spiel.name}');
          // Auch sonst steht im Minispiel kein Haus: Der Pfeil ist das einzige
          // Zurück-Symbol des Screens.
          expect(
            symbol(Symbol.haus),
            findsNothing,
            reason:
                'Minispiel ${spiel.name} (AK1): Auf dem Screen liegt '
                'kein Haus-Symbol.',
          );

          await tester.tap(zurueck);
          await tester.pumpAndSettle(const Duration(milliseconds: 400));

          expect(
            find.byKey(spiel.ort),
            findsOneWidget,
            reason:
                'Minispiel ${spiel.name} (AK1): Der Pfeil-Knopf führt '
                'zum Ort.',
          );
          expect(
            find.byKey(spiel.screen),
            findsNothing,
            reason:
                'Minispiel ${spiel.name} (AK1): Das Minispiel ist '
                'verlassen.',
          );
          waechter.pruefen();
        },
      );
    }

    testWidgets(
      'Münzen sortieren im kompakten Phone-Querformat: Zurück-Knopf zeigt '
      'den linken Pfeil (AK1)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        setzePruefViewport(tester, phoneQuer844);
        await minigameOeffnen(
          tester,
          ortKartenKey: const Key('ort_karte_geldstadt'),
          spielKartenKey: const Key('spiel_karte_geldstadt_sortieren'),
          spielScreenKey: const Key('spiel_screen_geldstadt_sortieren'),
        );
        erwartePfeil(tester, 'Münzen sortieren (Phone-Quer 844×390)');
        waechter.pruefen();
      },
    );
  });

  group('Zurück-Geste im Minispiel (AK2)', () {
    for (final spiel in spiele) {
      testWidgets(
        'Minispiel ${spiel.name}: Die Zurück-Geste führt wie der Pfeil-Knopf '
        'zum Ort (AK2)',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          alsAufloesung(tester, aufloesungNormal.groesse);
          await minigameOeffnen(
            tester,
            ortKartenKey: spiel.ortKarte,
            spielKartenKey: spiel.karte,
            spielScreenKey: spiel.screen,
          );
          erwartePfeil(tester, 'Minispiel ${spiel.name}');

          // Die Geste des Geräts: System-Zurück an die App.
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle(const Duration(milliseconds: 400));

          expect(
            find.byKey(spiel.ort),
            findsOneWidget,
            reason:
                'Minispiel ${spiel.name} (AK2): Die Zurück-Geste führt '
                'wie der Pfeil-Knopf zum Ort.',
          );
          expect(
            find.byKey(spiel.screen),
            findsNothing,
            reason:
                'Minispiel ${spiel.name} (AK2): Das Minispiel ist '
                'verlassen.',
          );
          waechter.pruefen();
        },
      );
    }
  });
}
