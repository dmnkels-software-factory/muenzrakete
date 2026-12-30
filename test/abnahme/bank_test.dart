import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/registry/place_registry.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/companion.dart' show KosmoTexte;

import '../helfer/alters_abfrage.dart';
import '../helfer/pruefgroessen.dart';
import '../helfer/symbol_finder.dart';
import 'ui2t2_ap8_kit.dart';
import 'ui_kit.dart';

/// Regressionssuite Bank (Issue „Testsuite verschlanken“, AP4).
///
/// Die Abnahmetests der Bank liegen seit AP4 in genau dieser einen Datei. Sie
/// fasst drei frühere Dateien mit zusammen 35 Tests zusammen (welcher frühere
/// Test worauf zeigt, steht in `test/REGRESSION.md`): `ui_ap4_bank_test`
/// (UI-Überholung, Kriterien 12 und 13), `ui_ap4_bank_golden_test`
/// (UI-Überholung, Kriterium 14) und `ui2t2_ap8_bank_hud_kisten_test`
/// (UI-Überholung 2, Teil 2, AP8 – Kriterien 5, 14 und 15: Bank-Abstände,
/// XP-Chip im HUD und Kisten-Raster in „Münzen sortieren“).
///
/// Vier weitere Bank-Funktionen aus früheren Dateien anderer Bereiche liegen
/// bereits in deren Suiten und werden hier nicht wiederholt: Kosmo mit
/// mehrzeiligem Hinweis in der Bank und das große Sparschwein mit Sparziel-
/// Anzeige in `orte_test.dart` (AP2); das Erreichen des echten Sparziels, die
/// nachgeholte Feier beim Betreten, die Einzahlung über Ortswechsel hinweg und
/// die Zwei-Finger-Einzahlung mit Neustart in `minispiele_test.dart` (AP3).
/// Umgekehrt stehen die HUD- (Kriterium 14) und Kisten-Tests (Kriterium 15)
/// aus `ui2t2_ap8_bank_hud_kisten_test` in dieser Suite, weil ihre Datei mit
/// AP4 entfernt ist.
///
/// Jede aktuelle Funktion hat hier genau einen Regressionstest; ein Test darf
/// mehrere Funktionen in einem Ablauf prüfen. Entfallen sind drei Arten von
/// Tests: solche im Hochformat (die App läuft seit AP7 des Issues „Spielstand
/// sicher speichern, …“ fest im Querformat), Doppelte (Bank-Abstände im
/// Golden-Ablauf und AK5-Bank-Lauf je Prüfgröße; Runde 1 der Kisten-Messung
/// als Teil des Zwei-Runden-Laufs) und die nebenbei gemachten Bildschirmfotos
/// (kein Prüfkriterium; die Golden-Vergleiche der Bank und der Sparziel-Feier
/// liegen seit AP1/AP6 in `test/ui/goldens_test.dart` und
/// `test/langsam/goldens_langsam_test.dart`).
///
/// Geprüft wird nur im Querformat, in den beiden Prüfgrößen der Zielgeräte
/// (1280×800 und 1920×1200 dp aus `test/helfer/pruefgroessen.dart`). Gemessen
/// wird an den sichtbaren Rechtecken, Texten und Fakes der echten App mit den
/// Kits dieser Abnahme (`ui_kit.dart`, `ui2t2_ap8_kit.dart`).
///
/// Die Stücke der Geldstadt richten sich seit AP7 des Issues „Sechs neue
/// Welten …“ nach dem Alter (R7, Annahme A2): Ein Kind mit 7 Jahren sortiert
/// 1 €, 2 € und 5 €; die Kisten-Tests spielen das Layout mit einem Kind von
/// 10 Jahren – fünf Stücke vom 5-ct-Stück bis zum 20-€-Schein, der Fall mit
/// dem meisten Inhalt, für den die Kistenreihe ausgelegt sein muss.
///
/// Funktion → Testname (jede Zeile nennt genau einen Test dieser Datei):
///
/// - Bank besteht die UI-Prüfung (Kriterium 12) und Overflow & SafeArea (Kriterium 13), kleine Prüfgröße: jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, Zieh-Objekt ≥ 64 dp, Drop-Ziel ≥ 96 dp, Geldsack links neben Sparschwein, keine Überschneidung, kein Overflow beim Einzahlen bis nach der Sparziel-Feier, Systemleisten frei → „Bank auf 1280×800 besteht die UI-Prüfung: jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, Zieh-Objekt mindestens 64 dp, Drop-Ziel mindestens 96 dp, Geldsack neben dem Sparschwein, keine Überschneidung, kein Overflow beim Einzahlen und Schließen der Sparziel-Feier, Systemleisten frei“
/// - Bank besteht die UI-Prüfung (Kriterium 12) und Overflow & SafeArea (Kriterium 13), große Prüfgröße: jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, Zieh-Objekt ≥ 64 dp, Drop-Ziel ≥ 96 dp, Geldsack links neben Sparschwein, keine Überschneidung, kein Overflow beim Einzahlen bis nach der Sparziel-Feier, Systemleisten frei → „Bank auf 1920×1200 besteht die UI-Prüfung: jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, Zieh-Objekt mindestens 64 dp, Drop-Ziel mindestens 96 dp, Geldsack neben dem Sparschwein, keine Überschneidung, kein Overflow beim Einzahlen und Schließen der Sparziel-Feier, Systemleisten frei“
/// - Durchspielen der Bank wie ein Kind (Kriterium 12): Kosmo begrüßt, 2 € einzahlen, Sparziel mit 5 € feiern (drei Sterne, Erfolgs-Jingle, Kosmos Lob, Weiter-Button treffbar ≥ 48 dp, Bank blockiert), Feier schließen, Sparabenteuer starten und zurück über die Bank in die Spielwelt → „Durchspielen der Bank auf 1280×800: einzahlen, Sparziel gefeiert mit drei Sternen, Jingle und Kosmos Lob bei blockierter Bank, Feier schließen, Sparabenteuer starten und zurück in die Spielwelt“
/// - Bank im Golden-Ablauf (Kriterium 14) und 12-dp-Abstände zwischen getrennten Blöcken (Kriterium 5), kleine Prüfgröße: Kopfzeile, Sparziel-Karte, Geldsack, Sparschwein-Karte, Startkarte „Sparabenteuer“ rechts neben der Kosmo-Leiste liegen mindestens 12 dp auseinander – vor und nach der Einzahlung von 2 € → „Bank im Golden-Ablauf auf 1280×800: Kopfzeile, Sparziel, Geldsack, Sparschwein, Startkarte und Kosmo-Leiste liegen mindestens 12 dp auseinander – vor und nach der Einzahlung“
/// - Bank im Golden-Ablauf (Kriterium 14) und 12-dp-Abstände zwischen getrennten Blöcken (Kriterium 5), große Prüfgröße: Kopfzeile, Sparziel-Karte, Geldsack, Sparschwein-Karte, Startkarte „Sparabenteuer“ rechts neben der Kosmo-Leiste liegen mindestens 12 dp auseinander – vor und nach der Einzahlung von 2 € → „Bank im Golden-Ablauf auf 1920×1200: Kopfzeile, Sparziel, Geldsack, Sparschwein, Startkarte und Kosmo-Leiste liegen mindestens 12 dp auseinander – vor und nach der Einzahlung“
/// - Sparziel-Feier in der Bank im Golden-Ablauf (Kriterium 14), kleine Prüfgröße: nach Einzahlung bis zum Ziel steht die Feier offen und alle Blöcke liegen mindestens 12 dp auseinander → „Sparziel-Feier in der Bank im Golden-Ablauf auf 1280×800: Feier steht offen und alle Blöcke liegen mindestens 12 dp auseinander“
/// - Bank bei knappem Platz (Kriterium 5): auf 1280×800 mit Systemleisten und vollem Geldsack (7,65 €) bleiben alle Abstände gegenüber dem geräumigen Fall mindestens 12 dp, keine Grafik wächst, das Sparschwein bleibt mindestens 48 dp groß → „Bank bei knappem Platz auf 1280×800 mit Systemleisten und vollem Geldsack (7,65 €): alle Abstände bleiben mindestens 12 dp, keine Grafik wächst, Sparschwein bleibt bedienbar“
/// - Gegenprobe Bank-Abstände (Kriterium 5): Die Messung meldet eine Startkarte 4 dp über der Kosmo-Blase und eine überlappende Szene, bei 12 dp überall bleibt sie still → „Gegenprobe Bank-Abstände: Die Messung meldet eine Startkarte 4 dp über der Kosmo-Blase und eine überlappende Szene, bei 12 dp bleibt sie still“
/// - Gegenprobe HUD-Chips (Kriterium 5): Die Messung meldet die drei HUD-Chips mit 8 dp (alter Stand), 1 dp und mit 0 dp (Übergreifen des XP-Chips), nicht aber mit 12 dp → „Gegenprobe HUD-Chips: Die Messung meldet die drei HUD-Chips mit 8 dp, 1 dp und 0 dp (Übergreifen), nicht aber mit 12 dp“
/// - XP-Chip im HUD beim ersten Start (Kriterium 14) und Spielwelt-Abstände (Kriterium 5), kleine Prüfgröße: Kreis „1“, „Level 1 · 0/100 XP“, leerer Balken, 0 Sterne, 2,00 €; alle Blöcke der Spielwelt liegen mindestens 12 dp auseinander → „XP-Chip im HUD beim ersten Start auf 1280×800: Kreis 1, Level 1 · 0/100 XP, leerer Balken, 0 Sterne, 2,00 €, alle Spielwelt-Blöcke 12 dp auseinander“
/// - XP-Chip im HUD beim ersten Start (Kriterium 14) und Spielwelt-Abstände (Kriterium 5), große Prüfgröße: Kreis „1“, „Level 1 · 0/100 XP“, leerer Balken, 0 Sterne, 2,00 €; alle Blöcke der Spielwelt liegen mindestens 12 dp auseinander → „XP-Chip im HUD beim ersten Start auf 1920×1200: Kreis 1, Level 1 · 0/100 XP, leerer Balken, 0 Sterne, 2,00 €, alle Spielwelt-Blöcke 12 dp auseinander“
/// - XP-Chip im HUD nach der Level-Feier (Kriterium 14) und Dialog-Abstand (Kriterium 5), kleine Prüfgröße: Kosmo liegt 12 dp über der Feier-Karte, nach „Weiter“ zeigt das HUD Kreis „2“, „Level 2 · 20/100 XP“ und Balken auf 20 % → „XP-Chip im HUD nach der Level-Feier auf 1280×800: Kosmo 12 dp über der Feier-Karte, nach Weiter zeigt das HUD Kreis 2, Level 2 · 20/100 XP und Balken auf 20 Prozent“
/// - XP-Chip im HUD nach der Level-Feier (Kriterium 14) und Dialog-Abstand (Kriterium 5), große Prüfgröße: Kosmo liegt 12 dp über der Feier-Karte, nach „Weiter“ zeigt das HUD Kreis „2“, „Level 2 · 20/100 XP“ und Balken auf 20 % → „XP-Chip im HUD nach der Level-Feier auf 1920×1200: Kosmo 12 dp über der Feier-Karte, nach Weiter zeigt das HUD Kreis 2, Level 2 · 20/100 XP und Balken auf 20 Prozent“
/// - XP-Chip im HUD bei fortgeschrittenem Spielstand (Kriterium 14) und 12-dp-Abstände der breiten HUD-Chips (Kriterium 5), kleine Prüfgröße: Level 13 · 95/100 XP, 456 Sterne, 123,45 € stehen lesbar nebeneinander, alle Spielwelt-Blöcke 12 dp auseinander → „XP-Chip im HUD bei fortgeschrittenem Spielstand auf 1280×800: Level 13 · 95/100 XP, 456 Sterne und 123,45 € lesbar nebeneinander, alle Blöcke 12 dp auseinander“
/// - XP-Chip im HUD bei fortgeschrittenem Spielstand (Kriterium 14) und 12-dp-Abstände der breiten HUD-Chips (Kriterium 5), große Prüfgröße: Level 13 · 95/100 XP, 456 Sterne, 123,45 € stehen lesbar nebeneinander, alle Spielwelt-Blöcke 12 dp auseinander → „XP-Chip im HUD bei fortgeschrittenem Spielstand auf 1920×1200: Level 13 · 95/100 XP, 456 Sterne und 123,45 € lesbar nebeneinander, alle Blöcke 12 dp auseinander“
/// - XP-Chip im HUD nach einer gewonnenen Runde „Münzen sortieren“ (Kriterium 14) und Dialog-Abstand der Belohnung (Kriterium 5): Kosmo liegt 12 dp über der Belohnungs-Karte, zurück in der Spielwelt zeigt das HUD 40/100 XP (Balken 40 %), drei Sterne und 2,50 € → „XP-Chip im HUD nach einer Runde Münzen sortieren auf 1280×800: Kosmo 12 dp über der Belohnungs-Karte, zurück in der Spielwelt stehen 40/100 XP, Balken 40 Prozent, drei Sterne und 2,50 €“
/// - Gegenprobe XP-Chip im HUD (Kriterium 14): Die Messung meldet den alten XP-Text (16 dp, gequetscht über dem Balken), einen zu kleinen Kreis und einen Kreis auf der Textzeile, beim Aufbau des Entwurfs bleibt sie still → „Gegenprobe XP-Chip im HUD: Die Messung meldet 16-dp-Text, gequetschten Balken, zu kleinen Kreis und Kreis auf dem Text, beim Entwurf bleibt sie still“
/// - Kisten und Regal-Fächer in „Münzen sortieren“ über zwei Runden (Kriterium 15) und Spielfeld-Abstände (Kriterium 5), kleine Prüfgröße (Kind mit 10 Jahren, Stufe mit dem meisten Inhalt): fünf gleich große Kisten und fünf Fächer in einer Reihe in Runde 1, nach „Nochmal“ die fünf Kisten des nächsten Sets (10 ct, 1 €, 5 €, 10 €, 20 €) gleich groß in einer Reihe in Runde 2; nach „Weiter“ zählt das HUD beide Runden (80/100 XP, sechs Sterne, 3,00 €) → „Kisten und Fächer in Münzen sortieren über zwei Runden auf 1280×800: fünf Kisten und Fächer in Runde 1, nach Nochmal fünf Kisten des nächsten Sets gleich groß in einer Reihe mit 12 dp Spielfeld-Abstand, HUD zählt beide Runden (80/100 XP, 3,00 €)“
/// - Kisten und Regal-Fächer in „Münzen sortieren“ über zwei Runden (Kriterium 15) und Spielfeld-Abstände (Kriterium 5), große Prüfgröße (Kind mit 10 Jahren): fünf gleich große Kisten und fünf Fächer in einer Reihe in Runde 1, nach „Nochmal“ die fünf Kisten des nächsten Sets gleich groß in einer Reihe in Runde 2; nach „Weiter“ zählt das HUD beide Runden (80/100 XP, sechs Sterne, 3,00 €) → „Kisten und Fächer in Münzen sortieren über zwei Runden auf 1920×1200: fünf Kisten und Fächer in Runde 1, nach Nochmal fünf Kisten des nächsten Sets gleich groß in einer Reihe mit 12 dp Spielfeld-Abstand, HUD zählt beide Runden (80/100 XP, 3,00 €)“
/// - Kisten nach falschem Zug in „Münzen sortieren“ (Kriterium 15) und Spielfeld-Abstände (Kriterium 5), kleine Prüfgröße (Kind mit 10 Jahren): 5 ct in die 20-€-Kiste – Kosmo erklärt es, die Kiste wackelt, die Kisten stehen gleich groß in einer Reihe mit 12 dp zur gewachsenen Kosmo-Leiste; richtig gezogen ist der Tipp weg → „Kisten nach falschem Zug in Münzen sortieren auf 1280×800: 5 ct in die 20-€-Kiste, Kisten bleiben gleich groß in einer Reihe mit 12 dp zur Kosmo-Leiste, richtig gezogen ist der Tipp weg“
/// - Kisten nach falschem Zug in „Münzen sortieren“ (Kriterium 15) und Spielfeld-Abstände (Kriterium 5), große Prüfgröße (Kind mit 10 Jahren): 5 ct in die 20-€-Kiste – Kosmo erklärt es, die Kiste wackelt, die Kisten stehen gleich groß in einer Reihe mit 12 dp zur gewachsenen Kosmo-Leiste; richtig gezogen ist der Tipp weg → „Kisten nach falschem Zug in Münzen sortieren auf 1920×1200: 5 ct in die 20-€-Kiste, Kisten bleiben gleich groß in einer Reihe mit 12 dp zur Kosmo-Leiste, richtig gezogen ist der Tipp weg“
/// - Kisten im knappen Querformat (Kriterium 15) mit Systemleisten auf 1280×800 (Kind mit 10 Jahren, Stufe mit dem meisten Inhalt): erste Runde fünf Kisten (5 ct bis 20-€-Schein), Kosmo 12 dp über der Belohnungs-Karte, nach „Nochmal“ fünf Kisten des nächsten Sets gleich groß in einer Reihe, jede mindestens 48×48 dp, Kopfzeile, Stücke, Kisten und Kosmo-Leiste mindestens 12 dp auseinander → „Kisten im knappen Querformat auf 1280×800 mit Systemleisten: fünf Kisten, Kosmo 12 dp über Belohnungs-Karte, nach Nochmal fünf Kisten des nächsten Sets gleich groß in einer Reihe und mindestens 48 dp groß“
/// - Gegenprobe Kisten-Raster (Kriterium 15): Die Messung meldet Kisten als 2 + 1 und 2 + 2, in Inhaltsgröße, mit ungleichen Abständen und 4 dp Abstand, bei gleich großer Reihe mit 12 dp bleibt sie still → „Gegenprobe Kisten-Raster: Die Messung meldet 2 + 1, 2 + 2, Inhaltsgröße, ungleiche Abstände und 4 dp, bei gleich großer Reihe mit 12 dp bleibt sie still“
void main() {
  // Deterministische Aufgaben für die Geldstadt: jede Runde beginnt mit Set 1
  // der Altersstufe (mit 7 Jahren 1 €, 2 €, 5 €; mit 10 Jahren 5 ct, 50 ct,
  // 2 €, 10 €, 20 €).
  setUp(GeldstadtSortieren.rundeZuruecksetzen);

  // ---- Bank: UI-Prüfung, Overflow & SafeArea und Durchspielen -------------

  testWidgets(
    'Bank auf 1280×800 besteht die UI-Prüfung: jedes interaktive Element '
    'sichtbar, unverdeckt und mindestens 48×48 dp, Zieh-Objekt mindestens '
    '64 dp, Drop-Ziel mindestens 96 dp, Geldsack neben dem Sparschwein, '
    'keine Überschneidung, kein Overflow beim Einzahlen und Schließen der '
    'Sparziel-Feier, Systemleisten frei',
    (tester) => _pruefeBankUiUndSafeArea(tester, querKlein),
  );

  testWidgets(
    'Bank auf 1920×1200 besteht die UI-Prüfung: jedes interaktive Element '
    'sichtbar, unverdeckt und mindestens 48×48 dp, Zieh-Objekt mindestens '
    '64 dp, Drop-Ziel mindestens 96 dp, Geldsack neben dem Sparschwein, '
    'keine Überschneidung, kein Overflow beim Einzahlen und Schließen der '
    'Sparziel-Feier, Systemleisten frei',
    (tester) => _pruefeBankUiUndSafeArea(tester, querGross),
  );

  testWidgets(
    'Durchspielen der Bank auf 1280×800: einzahlen, Sparziel gefeiert mit '
    'drei Sternen, Jingle und Kosmos Lob bei blockierter Bank, Feier '
    'schließen, Sparabenteuer starten und zurück in die Spielwelt',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      mitSystemleisten(tester);
      final sprache = FakeSpeechService();
      final sound = FakeSoundService();
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);

      // 1) Einzahlen: Die 2-€-Münze aus dem Geldsack in das Sparschwein
      //    ziehen – Kontostand und Füllstand wachsen sofort sichtbar,
      //    der Screen bleibt voll bedienbar.
      await _bankOeffnen(
        tester,
        sprache: sprache,
        sound: sound,
        taschengeldCent: 200,
        sparzielCent: 500,
      );
      expect(
        sprache.aufrufe,
        contains(KosmoTexte.bank),
        reason: 'Kosmo begrüßt in der Bank mit seinem Hinweis.',
      );
      await _zieheFinder(
        tester,
        find.byKey(const Key('geldsack_200')),
        find.byKey(const Key('sparschwein_einzahlen')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.text('2,00 € / 5,00 €'),
        findsOneWidget,
        reason: 'Der Kontostand wächst mit der Einzahlung.',
      );
      expect(
        find.byKey(const Key('geldsack_leer')),
        findsOneWidget,
        reason: 'Der geleerte Geldsack erklärt sich selbst.',
      );
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'Kurz vor dem Ziel (2 von 5 €) wird noch nicht gefeiert.',
      );
      pruefeBedienbarkeit(tester);
      pruefeKeineUeberlappung(tester);

      // 2) Sparziel feiern: Erreicht genau eine Einzahlung das Ziel,
      //    erscheint die Feier als modales Overlay mit Erfolgs-Jingle und
      //    Kosmos Lob – nur ihr Weiter-Button ist bedienbar.
      final aufrufeVorher = sprache.aufrufe.length;
      await _bankOeffnen(
        tester,
        sprache: sprache,
        sound: sound,
        taschengeldCent: 500,
        sparzielCent: 500,
      );
      await _zieheFinder(
        tester,
        find.byKey(const Key('geldsack_500')),
        find.byKey(const Key('sparschwein_einzahlen')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsOneWidget,
        reason: 'Das Erreichen des Sparziels wird gefeiert.',
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('sparziel_feier')),
          matching: symbol(Symbol.stern),
        ),
        findsNWidgets(3),
        reason: 'Die Feier zeigt drei große Sterne (eigene Symbole).',
      );
      expect(
        sound.hatGespielt(SoundEffekt.erfolg),
        isTrue,
        reason: 'Zum Sparziel-Ziel gibt es den Erfolgs-Jingle.',
      );
      expect(
        sprache.aufrufe.skip(aufrufeVorher),
        contains(KosmoTexte.sparzielErreicht),
        reason: 'Kosmo liest sein Lob zur Feier vor.',
      );
      _pruefeInteraktivFeier(tester);
      expect(
        find.byKey(const Key('ort_zurueck_button')).hitTestable(),
        findsNothing,
        reason: 'Die Feier blockiert die Bank darunter.',
      );

      // 3) „Juhu!“ schließt die Feier – der volle Kontostand bleibt, und das
      //    Ziel steigt über den Stand (Issue „Sparziel bleibt nach der Feier
      //    bei 5 €“, AP1): aus 5,00 € bei 5,00 € Ziel wird 10,00 €.
      await tester.tap(find.byKey(const Key('sparziel_feier_weiter')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('sparziel_feier')), findsNothing);
      expect(
        find.text('5,00 € / 10,00 €'),
        findsOneWidget,
        reason:
            'Nach der Feier bleibt der volle Kontostand sichtbar, und das '
            'Ziel liegt in 5,00-€-Schritten darüber (AP1) – nicht mehr '
            '„5,00 € / 5,00 €“.',
      );
      pruefeBedienbarkeit(tester);
      pruefeKeineUeberlappung(tester);

      // 4) Auswahl-Karte startet das Sparabenteuer-Minispiel …
      await tester.tap(find.byKey(const Key('bank_minigame_karte')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('spiel_screen_sparabenteuer_werfen')),
        findsOneWidget,
        reason: 'Die Auswahl-Karte muss das Sparabenteuer öffnen.',
      );

      // 5) … und der Weg zurück führt über die Bank in die Spielwelt.
      await tester.tap(find.byKey(const Key('spiel_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('ort_screen_bank')), findsOneWidget);
      await tester.tap(find.byKey(const Key('ort_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Der Haus-Button führt aus der Bank zurück in die Spielwelt.',
      );
      waechter.pruefen();
    },
  );

  // ---- Bank: 12-dp-Abstände im Golden-Ablauf, knapper Platz, Gegenproben --

  testWidgets(
    'Bank im Golden-Ablauf auf 1280×800: Kopfzeile, Sparziel, Geldsack, '
    'Sparschwein, Startkarte und Kosmo-Leiste liegen mindestens 12 dp '
    'auseinander – vor und nach der Einzahlung',
    (tester) => _pruefeBankAbstaendeUndGolden(tester, querKlein),
  );

  testWidgets(
    'Bank im Golden-Ablauf auf 1920×1200: Kopfzeile, Sparziel, Geldsack, '
    'Sparschwein, Startkarte und Kosmo-Leiste liegen mindestens 12 dp '
    'auseinander – vor und nach der Einzahlung',
    (tester) => _pruefeBankAbstaendeUndGolden(tester, querGross),
  );

  testWidgets(
    'Sparziel-Feier in der Bank im Golden-Ablauf auf 1280×800: Feier steht '
    'offen und alle Blöcke liegen mindestens 12 dp auseinander',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      await _bankOeffnen(tester, taschengeldCent: 500, sparzielCent: 500);
      await _zieheFinder(
        tester,
        find.byKey(const Key('geldsack_500')),
        find.byKey(const Key('sparschwein_einzahlen')),
      );

      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsOneWidget,
        reason: 'Im Golden steht die Feier nach dem Erreichen des Ziels offen.',
      );
      _pruefeBankAbstaende(tester, 'Sparziel-Feier ${querKlein.name}');
      expect(
        find.byKey(const Key('ort_screen_bank')),
        findsOneWidget,
        reason: 'Die Bank mit der offenen Sparziel-Feier steht.',
      );
    },
  );

  testWidgets(
    'Bank bei knappem Platz auf 1280×800 mit Systemleisten und vollem '
    'Geldsack (7,65 €): alle Abstände bleiben mindestens 12 dp, keine Grafik '
    'wächst, Sparschwein bleibt bedienbar',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      final waechter = FehlerKette();
      addTearDown(waechter.stoppen);

      Size schwein() =>
          tester.getSize(find.byKey(const Key('sparschwein_einzahlen')));
      Size sack() => tester.getSize(find.byKey(const Key('geldsack')));

      // Geräumig: voller Geldsack (7,65 €: 5-€-Schein, 2 €, 50 ct, 10 ct,
      // 5 ct) ohne Systemleisten – die Szene hat 80 dp mehr Höhe.
      await _appStartenMitPersistenz(
        tester,
        persistenz: await _spielstand(taschengeldCent: 765),
      );
      await _tippe(tester, 'ort_karte_bank');
      expect(
        find.byKey(const Key('geldsack_500')),
        findsOneWidget,
        reason: 'Der Geldsack zeigt die fünf Geldstücke.',
      );
      final geraeumig = messeBankBloecke(tester);
      final befundeGeraeumig = bankBefunde(geraeumig);
      expect(
        befundeGeraeumig,
        isEmpty,
        reason:
            'Bank (quer 1280×800 ohne Systemleisten, voller Geldsack), '
            'Kriterium 5: ${befundeGeraeumig.join(' ')}',
      );
      final schweinGeraeumig = schwein();
      final sackGeraeumig = sack();

      // Knapp: dieselben 7,65 € mit Status- und Navigationsleiste (80 dp
      // weniger Höhe).
      mitSystemleisten(tester);
      await _appStartenMitPersistenz(
        tester,
        persistenz: await _spielstand(taschengeldCent: 765),
      );
      await _tippe(tester, 'ort_karte_bank');
      expect(
        find.byKey(const Key('geldsack_500')),
        findsOneWidget,
        reason: 'Der Geldsack zeigt auch hier die fünf Geldstücke.',
      );

      final knapp = messeBankBloecke(tester);
      final befunde = bankBefunde(knapp);
      expect(
        befunde,
        isEmpty,
        reason:
            'Bank (quer 1280×800 mit Systemleisten, voller Geldsack), '
            'Kriterium 5: ${befunde.join(' ')}',
      );
      expect(
        knapp.kosmo.bottom,
        lessThanOrEqualTo(geraeumig.kosmo.bottom - 24),
        reason:
            'Mit Navigationsleiste (48 dp) muss die Kosmo-Leiste nach oben '
            'ausweichen: unten ${knapp.kosmo.bottom.toStringAsFixed(1)} dp '
            'statt ${geraeumig.kosmo.bottom.toStringAsFixed(1)} dp.',
      );
      final schweinKnapp = schwein();
      final sackKnapp = sack();
      expect(
        schweinKnapp.width,
        lessThanOrEqualTo(schweinGeraeumig.width + toleranz),
        reason:
            'Das Sparschwein wächst mit weniger Platz ($schweinGeraeumig → '
            '$schweinKnapp) – der Platz darf nicht aus den Abständen kommen.',
      );
      expect(
        sackKnapp.height,
        lessThanOrEqualTo(sackGeraeumig.height + toleranz),
        reason:
            'Der Geldsack wächst mit weniger Platz ($sackGeraeumig → '
            '$sackKnapp).',
      );
      expect(
        schweinKnapp.width,
        greaterThanOrEqualTo(touchMinimum - toleranz),
        reason:
            'Das Sparschwein bleibt auch im knappen Fall ein brauchbares '
            'Drop-Ziel (mindestens 48 dp): $schweinKnapp.',
      );
      waechter.pruefen();
    },
  );

  testWidgets(
    'Gegenprobe Bank-Abstände: Die Messung meldet eine Startkarte 4 dp über '
    'der Kosmo-Blase und eine überlappende Szene, bei 12 dp bleibt sie still',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      Rect r(double l, double t, double w, double h) =>
          Rect.fromLTWH(l, t, w, h);
      final alt = BankBloecke(
        kopfzeile: r(16, 12, 400, 56),
        sparziel: r(100, 100, 400, 104),
        geldsack: r(100, 200, 400, 280),
        schwein: r(100, 490, 400, 260),
        startkarte: r(300, 756, 400, 96),
        kosmo: r(16, 856, 1248, 104),
      );
      final befunde = bankBefunde(alt);
      expect(
        befunde.any(
          (b) =>
              b.contains('Startkarte') &&
              b.contains('Kosmo-Leiste') &&
              b.contains('4.0 dp'),
        ),
        isTrue,
        reason:
            'Die Messung muss den alten Abstand von 4 dp melden. '
            'Befunde: ${befunde.join(' ')}',
      );
      expect(
        befunde.any(
          (b) =>
              b.contains('Sparziel-Karte') &&
              b.contains('Geldsack') &&
              b.contains('überlappen'),
        ),
        isTrue,
        reason:
            'Die Messung muss die überlappende Szene melden. '
            'Befunde: ${befunde.join(' ')}',
      );
      expect(
        bankBefunde(
          BankBloecke(
            kopfzeile: r(16, 12, 400, 56),
            sparziel: r(100, 100, 400, 104),
            geldsack: r(100, 216, 400, 280),
            schwein: r(100, 508, 400, 260),
            startkarte: r(300, 780, 400, 96),
            kosmo: r(16, 888, 1248, 104),
          ),
        ),
        isEmpty,
        reason: 'Mit 12 dp überall ist die Messung still.',
      );
    },
  );

  testWidgets(
    'Gegenprobe HUD-Chips: Die Messung meldet die drei HUD-Chips mit 8 dp, '
    '1 dp und 0 dp (Übergreifen), nicht aber mit 12 dp',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      Widget chip(String schluessel, double breite) => Container(
        key: Key(schluessel),
        width: breite,
        height: 48,
        color: Colors.teal,
      );
      Widget leiste(double abstand, {double xpBreite = 220}) => MaterialApp(
        home: Scaffold(
          body: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                chip('hud_sterne', 80),
                SizedBox(width: abstand),
                chip('hud_xp', xpBreite),
                SizedBox(width: abstand),
                chip('hud_geld', 140),
              ],
            ),
          ),
        ),
      );
      Widget leisteUeberlappend() => MaterialApp(
        home: Scaffold(
          body: Center(
            child: Stack(
              children: [
                Positioned(left: 0, top: 0, child: chip('hud_sterne', 80)),
                Positioned(left: 92, top: 0, child: chip('hud_xp', 300)),
                Positioned(
                  left: 92 + 300 - 4,
                  top: 0,
                  child: chip('hud_geld', 140),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.pumpWidget(leiste(8));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      var befunde = hudChipBefunde(HudMessung(tester: tester));
      expect(
        befunde,
        hasLength(2),
        reason:
            'Mit 8 dp müssen beide Nachbarschaften gemeldet werden. '
            'Befunde: ${befunde.join(' ')}',
      );
      expect(
        befunde.every((b) => b.contains('8.0 dp auseinander')),
        isTrue,
        reason: 'Befunde: ${befunde.join(' ')}',
      );

      await tester.pumpWidget(leisteUeberlappend());
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      befunde = hudChipBefunde(HudMessung(tester: tester));
      expect(
        befunde.any(
          (b) =>
              b.contains('„hud_xp“ und „hud_geld“') &&
              b.contains('überlappen'),
        ),
        isTrue,
        reason:
            'Die Messung muss den übergreifenden XP-Chip melden. '
            'Befunde: ${befunde.join(' ')}',
      );

      await tester.pumpWidget(leiste(1));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      befunde = hudChipBefunde(HudMessung(tester: tester));
      expect(
        befunde,
        hasLength(2),
        reason:
            'Mit 1 dp müssen beide Nachbarschaften gemeldet werden. '
            'Befunde: ${befunde.join(' ')}',
      );
      expect(
        befunde.every((b) => b.contains('1.0 dp auseinander')),
        isTrue,
        reason: 'Befunde: ${befunde.join(' ')}',
      );

      await tester.pumpWidget(leiste(12, xpBreite: 300));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        hudChipBefunde(HudMessung(tester: tester)),
        isEmpty,
        reason: 'Zwischen den HUD-Chips stehen 12 dp (Kriterium 5).',
      );
    },
  );

  // ---- XP-Chip im HUD und Spielwelt-Abstände (AK14 & AK5) -----------------

  testWidgets(
    'XP-Chip im HUD beim ersten Start auf 1280×800: Kreis 1, Level 1 · '
    '0/100 XP, leerer Balken, 0 Sterne, 2,00 €, alle Spielwelt-Blöcke 12 dp '
    'auseinander',
    (tester) => _pruefeHudErsterStart(tester, querKlein),
  );

  testWidgets(
    'XP-Chip im HUD beim ersten Start auf 1920×1200: Kreis 1, Level 1 · '
    '0/100 XP, leerer Balken, 0 Sterne, 2,00 €, alle Spielwelt-Blöcke 12 dp '
    'auseinander',
    (tester) => _pruefeHudErsterStart(tester, querGross),
  );

  testWidgets(
    'XP-Chip im HUD nach der Level-Feier auf 1280×800: Kosmo 12 dp über der '
    'Feier-Karte, nach Weiter zeigt das HUD Kreis 2, Level 2 · 20/100 XP '
    'und Balken auf 20 Prozent',
    (tester) => _pruefeHudNachLevelFeier(tester, querKlein),
  );

  testWidgets(
    'XP-Chip im HUD nach der Level-Feier auf 1920×1200: Kosmo 12 dp über der '
    'Feier-Karte, nach Weiter zeigt das HUD Kreis 2, Level 2 · 20/100 XP '
    'und Balken auf 20 Prozent',
    (tester) => _pruefeHudNachLevelFeier(tester, querGross),
  );

  testWidgets(
    'XP-Chip im HUD bei fortgeschrittenem Spielstand auf 1280×800: Level 13 '
    '· 95/100 XP, 456 Sterne und 123,45 € lesbar nebeneinander, alle Blöcke '
    '12 dp auseinander',
    (tester) => _pruefeHudFortgeschritten(tester, querKlein),
  );

  testWidgets(
    'XP-Chip im HUD bei fortgeschrittenem Spielstand auf 1920×1200: Level 13 '
    '· 95/100 XP, 456 Sterne und 123,45 € lesbar nebeneinander, alle Blöcke '
    '12 dp auseinander',
    (tester) => _pruefeHudFortgeschritten(tester, querGross),
  );

  testWidgets(
    'XP-Chip im HUD nach einer Runde Münzen sortieren auf 1280×800: Kosmo '
    '12 dp über der Belohnungs-Karte, zurück in der Spielwelt stehen '
    '40/100 XP, Balken 40 Prozent, drei Sterne und 2,50 €',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      final waechter = FehlerKette();
      addTearDown(waechter.stoppen);

      await _ersterStartBisWelt(tester);
      _pruefeHud(tester, 'vor der Runde', 1, 0, fuellstand: 0);

      await _tippe(tester, 'ort_karte_geldstadt');
      await _tippe(tester, 'spiel_karte_geldstadt_sortieren');
      expect(
        find.byKey(const Key('phase_zuordnen')),
        findsOneWidget,
        reason: 'Das Minispiel beginnt mit dem Zuordnen.',
      );
      // Mit 7 Jahren (A2): 1 €, 2 €, 5 € – ganze Euro.
      await _zieheSchluessel(tester, 'geldstueck_100', 'kiste_100');
      await _zieheSchluessel(tester, 'geldstueck_200', 'kiste_200');
      await _zieheSchluessel(tester, 'geldstueck_500', 'kiste_500');
      expect(
        find.byKey(const Key('phase_sortieren')),
        findsOneWidget,
        reason: 'Alle Stücke zugeordnet – das Sortieren beginnt.',
      );
      await _zieheSchluessel(tester, 'geldstueck_100', 'fach_0');
      await _zieheSchluessel(tester, 'geldstueck_200', 'fach_1');
      await _zieheSchluessel(tester, 'geldstueck_500', 'fach_2');
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason: 'Die Runde ist geschafft – die Belohnung erscheint.',
      );
      await pumpeFuerGolden(tester);
      _pruefeDialogAbstand(
        tester,
        'Belohnung (quer 1280×800)',
        'belohnung_kosmo',
        'belohnung_karte',
      );

      await _tippe(tester, 'belohnung_weiter_button');
      expect(
        find.byKey(const Key('ort_screen_geldstadt')),
        findsOneWidget,
        reason: '„Weiter“ führt aus der Belohnung zurück in den Ort.',
      );
      await _tippe(tester, 'ort_zurueck_button');
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Der Haus-Knopf im Ort führt zurück in die Spielwelt.',
      );

      await pumpeFuerGolden(tester);
      _pruefeHud(tester, 'nach der Runde', 1, 40, fuellstand: 0.4);
      expect(
        textVon(tester, find.byKey(const Key('hud_sterne_zahl'))),
        '3',
        reason: 'Fehlerfreie Runde: drei Sterne.',
      );
      expect(
        textVon(tester, find.byKey(const Key('hud_geld_text'))),
        '2,50 €',
        reason: '2,00 € Startgeld plus 0,50 € Belohnung.',
      );
      waechter.pruefen();
    },
  );

  testWidgets(
    'Gegenprobe XP-Chip im HUD: Die Messung meldet 16-dp-Text, gequetschten '
    'Balken, zu kleinen Kreis und Kreis auf dem Text, beim Entwurf bleibt '
    'sie still',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      Widget kreis() => Container(
        key: const Key('hud_level_kreis'),
        width: 20,
        height: 20,
        color: Colors.teal,
        child: Text(
          '1',
          key: const Key('hud_level_kreis_zahl'),
          style: AppText.fliessFett,
        ),
      );
      Widget satz(double groesse) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Level 1',
            key: const Key('hud_level_zahl'),
            style: AppText.fliessFett,
          ),
          const SizedBox(width: 4),
          Text(
            '·',
            key: const Key('hud_xp_trenner'),
            style: AppText.fliessFett,
          ),
          const SizedBox(width: 4),
          Text(
            '0/100 XP',
            key: const Key('hud_xp_text'),
            style: AppText.fliessFett.copyWith(fontSize: groesse),
          ),
        ],
      );

      Widget alt(String variante) => MaterialApp(
        home: Scaffold(
          body: Center(
            child: Row(
              key: const Key('hud'),
              children: [
                Container(
                  key: const Key('hud_sterne'),
                  child: Text(
                    '0',
                    key: const Key('hud_sterne_zahl'),
                    style: AppText.fliessFett,
                  ),
                ),
                Container(
                  key: const Key('hud_xp'),
                  color: Colors.white24,
                  child: Stack(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                if (variante != 'kreis_auf_text') kreis(),
                                if (variante != 'kreis_auf_text')
                                  const SizedBox(width: 8),
                                satz(variante == 'kreis_auf_text' ? 18 : 16),
                              ],
                            ),
                            SizedBox(height: variante == 'ok' ? 4 : 0),
                            Container(
                              key: const Key('hud_xp_balken'),
                              height: 12,
                              width: 120,
                              color: Colors.purple,
                            ),
                          ],
                        ),
                      ),
                      if (variante == 'kreis_auf_text')
                        Positioned(left: 50, top: 14, child: kreis()),
                    ],
                  ),
                ),
                Container(
                  key: const Key('hud_geld'),
                  child: Text(
                    '2,00 €',
                    key: const Key('hud_geld_text'),
                    style: AppText.fliessFett,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      Widget altKreis(String variante) {
        if (variante != 'ok') return alt(variante);
        return MaterialApp(
          home: Scaffold(
            body: Center(
              child: Row(
                key: const Key('hud'),
                children: [
                  Container(
                    key: const Key('hud_sterne'),
                    child: Text(
                      '0',
                      key: const Key('hud_sterne_zahl'),
                      style: AppText.fliessFett,
                    ),
                  ),
                  Container(
                    key: const Key('hud_xp'),
                    color: Colors.white24,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            key: const Key('hud_level_kreis'),
                            width: 40,
                            height: 40,
                            color: Colors.teal,
                            alignment: Alignment.center,
                            child: Text(
                              '1',
                              key: const Key('hud_level_kreis_zahl'),
                              style: AppText.fliessFett,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Stack(
                            alignment: Alignment.bottomLeft,
                            children: [
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [satz(18), const SizedBox(height: 16)],
                              ),
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                height: 12,
                                child: Container(
                                  key: const Key('hud_xp_balken'),
                                  color: Colors.purple,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    key: const Key('hud_geld'),
                    child: Text(
                      '2,00 €',
                      key: const Key('hud_geld_text'),
                      style: AppText.fliessFett,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }

      await tester.pumpWidget(altKreis('alt'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      final befunde = hudBefunde(messeHud(tester), level: 1, xpImLevel: 0);
      expect(
        befunde.any((b) => b.contains('16.0 dp statt 18.0 dp')),
        isTrue,
        reason:
            'Die Messung muss den kleineren XP-Text melden. '
            'Befunde: ${befunde.join(' ')}',
      );
      expect(
        befunde.any((b) => b.contains('gequetscht')),
        isTrue,
        reason:
            'Die Messung muss den Balken ohne Luft unter dem Text melden. '
            'Befunde: ${befunde.join(' ')}',
      );
      expect(
        befunde.any((b) => b.contains('kaum größer')),
        isTrue,
        reason:
            'Die Messung muss den zu kleinen Kreis melden. '
            'Befunde: ${befunde.join(' ')}',
      );

      await tester.pumpWidget(altKreis('kreis_auf_text'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      final ueberdeckt = hudBefunde(messeHud(tester), level: 1, xpImLevel: 0);
      expect(
        ueberdeckt.any((b) => b.contains('berührt die Textzeile')),
        isTrue,
        reason:
            'Die Messung muss melden, dass der Kreis auf der Textzeile liegt. '
            'Befunde: ${ueberdeckt.join(' ')}',
      );

      await tester.pumpWidget(altKreis('ok'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      final ok = hudBefunde(messeHud(tester), level: 1, xpImLevel: 0);
      expect(
        ok,
        isEmpty,
        reason:
            'Der Chip im Aufbau des Entwurfs ist in Ordnung: ${ok.join(' ')}',
      );
    },
  );

  // ---- Kisten und Regal-Fächer in „Münzen sortieren“ (AK15 & AK5) ---------

  testWidgets(
    'Kisten und Fächer in Münzen sortieren über zwei Runden auf 1280×800: '
    'fünf Kisten und Fächer in Runde 1, nach Nochmal fünf Kisten des nächsten '
    'Sets gleich groß in einer Reihe mit 12 dp Spielfeld-Abstand, HUD zählt '
    'beide Runden (80/100 XP, 3,00 €)',
    (tester) => _pruefeKistenZweiRunden(tester, querKlein),
  );

  testWidgets(
    'Kisten und Fächer in Münzen sortieren über zwei Runden auf 1920×1200: '
    'fünf Kisten und Fächer in Runde 1, nach Nochmal fünf Kisten des nächsten '
    'Sets gleich groß in einer Reihe mit 12 dp Spielfeld-Abstand, HUD zählt '
    'beide Runden (80/100 XP, 3,00 €)',
    (tester) => _pruefeKistenZweiRunden(tester, querGross),
  );

  testWidgets(
    'Kisten nach falschem Zug in Münzen sortieren auf 1280×800: 5 ct in die '
    '20-€-Kiste, Kisten bleiben gleich groß in einer Reihe mit 12 dp zur '
    'Kosmo-Leiste, richtig gezogen ist der Tipp weg',
    (tester) => _pruefeKistenNachFehler(tester, querKlein),
  );

  testWidgets(
    'Kisten nach falschem Zug in Münzen sortieren auf 1920×1200: 5 ct in die '
    '20-€-Kiste, Kisten bleiben gleich groß in einer Reihe mit 12 dp zur '
    'Kosmo-Leiste, richtig gezogen ist der Tipp weg',
    (tester) => _pruefeKistenNachFehler(tester, querGross),
  );

  testWidgets(
    'Kisten im knappen Querformat auf 1280×800 mit Systemleisten: fünf '
    'Kisten, Kosmo 12 dp über Belohnungs-Karte, nach Nochmal fünf Kisten des '
    'nächsten Sets gleich groß in einer Reihe und mindestens 48 dp groß',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      mitSystemleisten(tester);
      final waechter = FehlerKette();
      addTearDown(waechter.stoppen);

      await _ersterStartBisWelt(tester, alter: 10);
      await _tippe(tester, 'ort_karte_geldstadt');
      await _tippe(tester, 'spiel_karte_geldstadt_sortieren');
      await pumpeFuerGolden(tester);

      // Erste Runde (fünf Kisten, 5 ct bis 20-€-Schein) im knappen Format:
      // Reihe und Abstände.
      var kisten = messeZiele(tester, 'kiste', name: 'Kisten');
      expect(kisten.boxen.map((b) => b.schluessel).toSet(), {
        'kiste_5',
        'kiste_50',
        'kiste_200',
        'kiste_1000',
        'kiste_2000',
      }, reason: 'Erste Runde mit 10 Jahren: 5 ct, 50 ct, 2 €, 10 € und 20 €.');
      var befunde = [
        ...zielBefunde(kisten, mindestAbstandZwischen: mindestAbstand),
        ...zielSichtbarkeit(tester, kisten),
      ];
      expect(
        befunde,
        isEmpty,
        reason:
            'Fünf Kisten (quer 1280×800 mit Systemleisten), Kriterium 15: '
            '${befunde.join(' ')}',
      );
      _pruefeSpielfeldAbstaende(
        tester,
        'quer 1280×800 mit Systemleisten',
        const [5, 50, 200, 1000, 2000],
        kisten.boxen
            .map((b) => b.rect)
            .reduce((a, b) => a.expandToInclude(b)),
      );

      // Das Kind gewinnt die Runde → Belohnung → „Nochmal“.
      await _zieheSchluessel(tester, 'geldstueck_5', 'kiste_5');
      await _zieheSchluessel(tester, 'geldstueck_50', 'kiste_50');
      await _zieheSchluessel(tester, 'geldstueck_200', 'kiste_200');
      await _zieheSchluessel(tester, 'geldstueck_1000', 'kiste_1000');
      await _zieheSchluessel(tester, 'geldstueck_2000', 'kiste_2000');
      await _zieheSchluessel(tester, 'geldstueck_5', 'fach_0');
      await _zieheSchluessel(tester, 'geldstueck_50', 'fach_1');
      await _zieheSchluessel(tester, 'geldstueck_200', 'fach_2');
      await _zieheSchluessel(tester, 'geldstueck_1000', 'fach_3');
      await _zieheSchluessel(tester, 'geldstueck_2000', 'fach_4');
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason: 'Die erste Runde ist geschafft – die Belohnung erscheint.',
      );
      await pumpeFuerGolden(tester);
      _pruefeDialogAbstand(
        tester,
        'Belohnung (quer 1280×800 mit Systemleisten)',
        'belohnung_kosmo',
        'belohnung_karte',
      );
      await _tippe(tester, 'belohnung_nochmal_button');
      expect(
        find.byKey(const Key('phase_zuordnen')),
        findsOneWidget,
        reason: '„Nochmal“ startet die zweite Runde.',
      );
      await pumpeFuerGolden(tester);

      // Fünf Kisten des nächsten Sets in einer Reihe – nicht 3 + 2.
      kisten = messeZiele(tester, 'kiste', name: 'Kisten');
      expect(kisten.boxen.map((b) => b.schluessel).toSet(), {
        'kiste_10',
        'kiste_100',
        'kiste_500',
        'kiste_1000',
        'kiste_2000',
      }, reason: 'Zweite Runde: die Kisten für 10 ct, 1 €, 5 €, 10 € und 20 €.');
      befunde = [
        ...zielBefunde(kisten, mindestAbstandZwischen: mindestAbstand),
        ...zielSichtbarkeit(tester, kisten),
      ];
      expect(
        befunde,
        isEmpty,
        reason:
            'Fünf Kisten der zweiten Runde (quer 1280×800 mit '
            'Systemleisten), Kriterium 15: ${befunde.join(' ')}',
      );
      _pruefeSpielfeldAbstaende(
        tester,
        'quer 1280×800 mit Systemleisten, zweite Runde',
        const [10, 100, 500, 1000, 2000],
        kisten.boxen
            .map((b) => b.rect)
            .reduce((a, b) => a.expandToInclude(b)),
      );
      for (final b in kisten.boxen) {
        expect(
          b.rect.width,
          greaterThanOrEqualTo(touchMinimum - toleranz),
          reason: '„${b.schluessel}“ ist nur ${b.rect.width} dp breit.',
        );
        expect(
          b.rect.height,
          greaterThanOrEqualTo(touchMinimum - toleranz),
          reason: '„${b.schluessel}“ ist nur ${b.rect.height} dp hoch.',
        );
      }
      waechter.pruefen();
    },
  );

  testWidgets(
    'Gegenprobe Kisten-Raster: Die Messung meldet 2 + 1, 2 + 2, '
    'Inhaltsgröße, ungleiche Abstände und 4 dp, bei gleich großer Reihe mit '
    '12 dp bleibt sie still',
    (tester) async {
      Widget kiste(String schluessel, double breite, double hoehe) =>
          DragTarget<int>(
            key: Key(schluessel),
            builder: (context, _, _) => SizedBox(
              width: breite,
              height: hoehe,
              child: const ColoredBox(color: Colors.orange),
            ),
          );
      Widget feld(Widget kind) => MaterialApp(
        home: Scaffold(body: Center(child: kind)),
      );
      Widget wrap(List<Widget> kisten, double abstand) => Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(spacing: abstand, runSpacing: abstand, children: kisten),
      );

      // (A) 2 + 1 wie im alten Querformat.
      await tester.pumpWidget(
        feld(
          SizedBox(
            width: 360,
            child: wrap([
              kiste('kiste_10', 144, 128),
              kiste('kiste_200', 144, 128),
              kiste('kiste_500', 144, 128),
            ], 12),
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      var befunde = zielBefunde(messeZiele(tester, 'kiste', name: 'Kisten'));
      expect(
        befunde.any((b) => b.contains('Reihen (2 + 1)')),
        isTrue,
        reason:
            'Die Messung muss die Verteilung 2 + 1 melden. '
            'Befunde: ${befunde.join(' ')}',
      );

      // (A2) 2 + 2 bei vier Kisten.
      await tester.pumpWidget(
        feld(
          SizedBox(
            width: 360,
            child: wrap([
              kiste('kiste_5', 144, 128),
              kiste('kiste_50', 144, 128),
              kiste('kiste_100', 144, 128),
              kiste('kiste_1000', 144, 128),
            ], 12),
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      befunde = zielBefunde(messeZiele(tester, 'kiste', name: 'Kisten'));
      expect(
        befunde.any((b) => b.contains('Reihen (2 + 2)')),
        isTrue,
        reason:
            'Die Messung muss die Verteilung 2 + 2 melden. '
            'Befunde: ${befunde.join(' ')}',
      );

      // (B) Inhaltsgröße, ungleiche und zu knappe Abstände.
      await tester.pumpWidget(
        feld(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              kiste('kiste_10', 110, 128),
              const SizedBox(width: 4),
              kiste('kiste_200', 144, 128),
              const SizedBox(width: 20),
              kiste('kiste_500', 130, 128),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      befunde = zielBefunde(
        messeZiele(tester, 'kiste', name: 'Kisten'),
        mindestAbstandZwischen: mindestAbstand,
      );
      expect(
        befunde.any((b) => b.contains('nicht gleich groß')),
        isTrue,
        reason:
            'Die Messung muss ungleiche Größen melden. '
            'Befunde: ${befunde.join(' ')}',
      );
      expect(
        befunde.any((b) => b.contains('Ungleiche Abstände')),
        isTrue,
        reason:
            'Die Messung muss ungleiche Abstände melden. '
            'Befunde: ${befunde.join(' ')}',
      );
      expect(
        befunde.any((b) => b.contains('4.0 dp auseinander')),
        isTrue,
        reason:
            'Die Messung muss den Abstand von 4 dp (Kriterium 5) melden. '
            'Befunde: ${befunde.join(' ')}',
      );

      // (C) Gleich groß in einer Reihe mit 12 dp Abstand: still.
      await tester.pumpWidget(
        feld(
          wrap([
            kiste('kiste_10', 144, 128),
            kiste('kiste_200', 144, 128),
            kiste('kiste_500', 144, 128),
          ], 12),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        zielBefunde(
          messeZiele(tester, 'kiste', name: 'Kisten'),
          mindestAbstandZwischen: mindestAbstand,
        ),
        isEmpty,
        reason: 'Gleich große Kisten in einer Reihe, 12 dp auseinander.',
      );
    },
  );
}

// ---- Gemeinsame Abläufe und Helfer ----------------------------------------

/// Interaktive Elemente, die die Bank laut Spezifikation/Entwurf haben muss.
const _erwarteteBankSchluessel = [
  'ort_zurueck_button',
  'bank_minigame_karte',
  'geldsack_200',
  'sparschwein_einzahlen',
  'companion_sprechblase',
];

/// Bereitet einen Spielstand mit Charakter, Geld und Fortschritt vor.
Future<InMemoryPersistence> _spielstand({
  int xp = 0,
  int sterne = 0,
  int taschengeldCent = 200,
  int sparschweinCent = 0,
  int sparzielCent = 500,
  bool levelAufstiegAusstehend = false,
}) async {
  final persistenz = InMemoryPersistence();
  final stand = GameState(
    persistenz: persistenz,
    xp: xp,
    sterne: sterne,
    taschengeldCent: taschengeldCent,
    sparschweinCent: sparschweinCent,
    sparzielCent: sparzielCent,
    levelAufstiegAusstehend: levelAufstiegAusstehend,
  );
  await stand.charakterErstellen(const Character());
  return persistenz;
}

/// Startet die App mit einer vorgefertigten Persistenz (oder leer für den
/// ersten Start).
Future<void> _appStartenMitPersistenz(
  WidgetTester tester, {
  InMemoryPersistence? persistenz,
  SpeechService? sprache,
  SoundService? sound,
}) async {
  await tester.pumpWidget(
    MuenzRaketeApp(
      sound: sound ?? FakeSoundService(),
      sprache: sprache ?? FakeSpeechService(),
      persistenz: persistenz ?? InMemoryPersistence(),
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

/// Startet die App mit Spielstand und tippt in der Spielwelt die Bank-Kachel
/// an (echter Ablauf).
Future<void> _bankOeffnen(
  WidgetTester tester, {
  int taschengeldCent = 200,
  int sparschweinCent = 0,
  int sparzielCent = 500,
  SpeechService? sprache,
  SoundService? sound,
}) async {
  await _appStartenMitPersistenz(
    tester,
    persistenz: await _spielstand(
      taschengeldCent: taschengeldCent,
      sparschweinCent: sparschweinCent,
      sparzielCent: sparzielCent,
    ),
    sprache: sprache,
    sound: sound,
  );
  await tester.tap(find.byKey(const Key('ort_karte_bank')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('ort_screen_bank')),
    findsOneWidget,
    reason: 'Die Bank-Kachel in der Spielwelt muss die Bank öffnen.',
  );
}

/// Erster Start: Charakter gestalten, Raketen-Button → Altersabfrage ([alter],
/// standardmäßig 7 Jahre) → Spielwelt.
Future<void> _ersterStartBisWelt(WidgetTester tester, {int alter = 7}) async {
  await _appStartenMitPersistenz(tester);
  expect(
    find.byKey(const Key('start_button')),
    findsOneWidget,
    reason: 'Ohne Spielstand startet die App in der Charakter-Erstellung.',
  );
  for (final schluessel in const ['frisur_chip_lang', 'haarfarbe_2']) {
    await tester.tap(find.byKey(Key(schluessel)));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }
  await tester.tap(find.byKey(const Key('start_button')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await alterBeantworten(tester, alter);
  expect(
    find.byKey(const Key('welt_zurueck_button')),
    findsOneWidget,
    reason: 'Nach dem Raketen-Start steht das Kind in der Spielwelt.',
  );
}

/// Tippt ein Element über seinen Key an und wartet die Rückmeldung ab.
Future<void> _tippe(WidgetTester tester, String schluessel) async {
  final finder = find.byKey(Key(schluessel));
  expect(
    finder.hitTestable(),
    findsOneWidget,
    reason: '„$schluessel“ muss antippbar sein (sichtbar, nicht verdeckt).',
  );
  await tester.tap(finder);
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

/// Zieht per Drag-and-drop [von] auf [zu] (ohne eigenes pumpAndSettle).
Future<void> _zieheFinder(WidgetTester tester, Finder von, Finder zu) async {
  final start = tester.getCenter(von);
  final ziel = tester.getCenter(zu);
  await tester.dragFrom(start, ziel - start);
}

/// Zieht per Drag-and-drop das Element mit Key [von] auf [zu] und wartet die
/// Animation ab.
Future<void> _zieheSchluessel(
  WidgetTester tester,
  String von,
  String zu,
) async {
  await _zieheFinder(tester, find.byKey(Key(von)), find.byKey(Key(zu)));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

/// Der Weiter-Button der Sparziel-Feier: sichtbar, unverdeckt und mindestens
/// 48×48 dp groß.
void _pruefeInteraktivFeier(WidgetTester tester) {
  final finder = find.byKey(const Key('sparziel_feier_weiter'));
  expect(finder, findsOneWidget);
  expect(
    finder.hitTestable(),
    findsOneWidget,
    reason: 'Der Weiter-Button der Feier muss sichtbar und treffbar sein.',
  );
  final box = tester.getRect(finder);
  expect(
    box.width,
    greaterThanOrEqualTo(touchMinimum),
    reason: 'Der Weiter-Button ist mindestens 48 dp breit.',
  );
  expect(
    box.height,
    greaterThanOrEqualTo(touchMinimum),
    reason: 'Der Weiter-Button ist mindestens 48 dp hoch.',
  );
}

/// Kriterien 12 und 13 (UI-Prüfung, Zieh-Objekt/Drop-Ziel, Geldsack neben
/// Sparschwein, Overflow & SafeArea bis nach der Sparziel-Feier) in einer
/// Prüfgröße des Querformats.
Future<void> _pruefeBankUiUndSafeArea(
  WidgetTester tester,
  Pruefgroesse groesse,
) async {
  alsAufloesung(tester, groesse.groesse);
  mitSystemleisten(tester);
  final waechter = LayoutWaechter();
  addTearDown(waechter.stoppen);

  // Teil 1: Startgeld (2,00 € Taschengeld, 5,00 € Sparziel) – alle
  // interaktiven Elemente sichtbar, unverdeckt, ≥ 48 dp, keine Überschneidung,
  // Zieh-Objekt ≥ 64 dp, Drop-Ziel ≥ 96 dp, Geldsack links neben Sparschwein.
  await _bankOeffnen(tester);
  expect(
    find.byKey(const Key('geldsack_200')),
    findsOneWidget,
    reason: 'Das Taschengeld liegt als ziehbare Münze im Geldsack.',
  );
  expect(find.byKey(const Key('geldsack_leer')), findsNothing);
  expect(
    find.text('0,00 € / 5,00 €'),
    findsOneWidget,
    reason: 'Der Kontostand startet bei null.',
  );
  for (final schluessel in _erwarteteBankSchluessel) {
    expect(
      find.byKey(Key(schluessel)),
      findsOneWidget,
      reason: 'Die Bank muss „$schluessel“ zeigen.',
    );
  }
  pruefeBedienbarkeit(tester);
  pruefeKeineUeberlappung(tester);
  pruefeSafeAreaEingehalten(tester);

  final muenze = tester.getRect(find.byKey(const Key('geldsack_200')));
  expect(
    muenze.width,
    greaterThanOrEqualTo(64),
    reason: 'Die ziehbare Münze ist ein Zieh-Objekt (≥ 64 dp breit).',
  );
  expect(
    muenze.height,
    greaterThanOrEqualTo(64),
    reason: 'Die ziehbare Münze ist ein Zieh-Objekt (≥ 64 dp hoch).',
  );
  final schweinZiel = tester.getRect(
    find.byKey(const Key('sparschwein_einzahlen')),
  );
  expect(
    schweinZiel.width,
    greaterThanOrEqualTo(96),
    reason: 'Das Sparschwein ist das Drop-Ziel (≥ 96 dp breit).',
  );
  expect(
    schweinZiel.height,
    greaterThanOrEqualTo(96),
    reason: 'Das Sparschwein ist das Drop-Ziel (≥ 96 dp hoch).',
  );
  final geldsack = tester.getRect(find.byKey(const Key('geldsack')));
  expect(
    geldsack.right,
    lessThanOrEqualTo(schweinZiel.left + 0.5),
    reason: 'Querformat: der Geldsack steht links vom Sparschwein.',
  );

  // Teil 2: Taschengeld = Sparziel (5,00 €) – einzahlen bis zur Feier und
  // Feier schließen ohne Overflow, Systemleisten frei.
  await _bankOeffnen(tester, taschengeldCent: 500, sparzielCent: 500);
  pruefeSafeAreaEingehalten(tester);
  await _zieheFinder(
    tester,
    find.byKey(const Key('geldsack_500')),
    find.byKey(const Key('sparschwein_einzahlen')),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.text('5,00 € / 5,00 €'),
    findsOneWidget,
    reason: 'Der Kontostand wächst mit der Einzahlung sofort sichtbar.',
  );
  expect(
    find.byKey(const Key('geldsack_leer')),
    findsOneWidget,
    reason: 'Ohne Taschengeld erklärt der Geldsack, was zu tun ist.',
  );
  expect(
    find.byKey(const Key('sparziel_feier')),
    findsOneWidget,
    reason: 'Das Erreichen des Sparziels wird gefeiert.',
  );
  pruefeSafeAreaEingehalten(tester);
  expect(
    tester.takeException(),
    isNull,
    reason: 'Beim Einzahlen darf keine Layout-Exception fliegen.',
  );

  await tester.tap(find.byKey(const Key('sparziel_feier_weiter')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(find.byKey(const Key('sparziel_feier')), findsNothing);
  pruefeSafeAreaEingehalten(tester);
  waechter.pruefen();
}

/// Prüft, dass alle Blöcke der Bank (inkl. Startkarte „Sparabenteuer“)
/// mindestens 12 dp auseinanderliegen.
BankBloecke _pruefeBankAbstaende(WidgetTester tester, String wo) {
  final bloecke = messeBankBloecke(tester);
  expect(
    bloecke.startkarte,
    isNotNull,
    reason: 'Die Bank zeigt die Startkarte „Sparabenteuer“ ($wo).',
  );
  final befunde = bankBefunde(bloecke);
  expect(
    befunde,
    isEmpty,
    reason: 'Bank ($wo), Kriterium 5: ${befunde.join(' ')}',
  );
  return bloecke;
}

/// Bank im Golden-Ablauf (Kriterium 14) und 12-dp-Abstände vor und nach der
/// Einzahlung (Kriterium 5) in einer Prüfgröße des Querformats.
Future<void> _pruefeBankAbstaendeUndGolden(
  WidgetTester tester,
  Pruefgroesse groesse,
) async {
  alsAufloesung(tester, groesse.groesse);
  final waechter = FehlerKette();
  addTearDown(waechter.stoppen);

  await _appStartenMitPersistenz(tester, persistenz: await _spielstand());
  expect(
    find.byKey(const Key('welt_zurueck_button')),
    findsOneWidget,
    reason: 'Mit Spielstand startet die App in der Spielwelt.',
  );
  await _tippe(tester, 'ort_karte_bank');
  expect(
    find.byKey(const Key('ort_screen_bank')),
    findsOneWidget,
    reason: 'Die Bank-Kachel öffnet die Bank.',
  );

  await pumpeFuerGolden(tester);
  final bloecke = _pruefeBankAbstaende(tester, groesse.name);

  // Issue-Fehler 8: Im Querformat steht die Startkarte mindestens 12 dp rechts
  // neben der Kosmo-Leiste.
  final karte = bloecke.startkarte!;
  final abstand = abstandZwischen(karte, bloecke.kosmo);
  expect(
    abstand,
    greaterThanOrEqualTo(mindestAbstand - toleranz),
    reason:
        'Startkarte „Sparabenteuer“ und Kosmo-Leiste liegen '
        '${abstand.toStringAsFixed(1)} dp auseinander.',
  );
  expect(
    karte.left,
    greaterThanOrEqualTo(bloecke.kosmo.right - toleranz),
    reason:
        'Im Querformat steht die Startkarte rechts neben der Kosmo-Leiste.',
  );

  // Nach dem Einzahlen der 2-€-Münze bleiben alle Blöcke mindestens 12 dp
  // auseinander.
  await _zieheSchluessel(tester, 'geldsack_200', 'sparschwein_einzahlen');
  expect(
    find.text('2,00 € / 5,00 €'),
    findsOneWidget,
    reason: 'Die Einzahlung aus dem Geldsack ist im Sparschwein gelandet.',
  );
  expect(
    find.byKey(const Key('geldsack_leer')),
    findsOneWidget,
    reason: 'Nach der Einzahlung ist der Geldsack leer.',
  );
  _pruefeBankAbstaende(tester, '${groesse.name} nach Einzahlung');
  waechter.pruefen();
}

/// Prüft Kriterium 14 (Fortschritts-Chip im HUD) und Kriterium 5 (12 dp
/// zwischen den drei HUD-Chips).
void _pruefeHud(
  WidgetTester tester,
  String wo,
  int level,
  int xpImLevel, {
  double? fuellstand,
}) {
  final m = messeHud(tester);
  final befunde = [
    ...hudBefunde(m, level: level, xpImLevel: xpImLevel),
    ...hudChipBefunde(m),
  ];
  expect(
    befunde,
    isEmpty,
    reason: 'Fortschritts-Chip im HUD ($wo): ${befunde.join(' ')}',
  );
  if (fuellstand != null) {
    expect(
      m.fuellstand(),
      closeTo(fuellstand, 0.02),
      reason:
          'Der Balken im HUD ($wo) steht auf '
          '${(fuellstand * 100).round()} % – $xpImLevel von 100 XP.',
    );
  }
}

/// Prüft Kriterium 5 auf der Spielwelt: Kopfzeile, die drei HUD-Chips,
/// Charakter-Mini, Garderoben-Knopf, Ortskacheln und Kosmo-Leiste liegen
/// mindestens 12 dp auseinander.
void _pruefeWeltAbstaende(WidgetTester tester, String groesse) {
  final zurueck = tester.getRect(find.byKey(const Key('welt_zurueck_button')));
  final hud = tester.getRect(find.byKey(const Key('hud')));
  final chips = {
    for (final schluessel in hudChips)
      'HUD-Chip „$schluessel“': tester.getRect(find.byKey(Key(schluessel))),
  };
  // Die eigene Figur oben rechts ist seit Issue „Garderobe oben rechts“
  // (Variante A) die reine Anzeige `charakter_anzeige` – Maße (48×48 dp) und
  // Position unverändert, nur der Schlüssel ist neu.
  final mini = tester.getRect(find.byKey(const Key('charakter_anzeige')));
  final knopf = tester.getRect(
    find.byKey(const Key('charakter_ankleiden_button')),
  );
  final kosmo = tester.getRect(find.byKey(const Key('companion')));
  final kacheln = {
    for (final ort in placeRegistry.places)
      'Kachel „${ort.name}“': tester.getRect(
        find.byKey(Key('ort_karte_${ort.id}')),
      ),
  };
  final kopfzeile = [
    zurueck,
    hud,
    mini,
    knopf,
  ].reduce((a, b) => a.expandToInclude(b));

  final befunde = <String>[];
  String dp(double w) => w.toStringAsFixed(1);
  void paar(String na, Rect a, String nb, Rect b) {
    if (ueberlappen(a, b)) {
      befunde.add('$na und $nb überlappen sich.');
      return;
    }
    final abstand = abstandZwischen(a, b);
    if (abstand < mindestAbstand - toleranz) {
      befunde.add('$na und $nb liegen nur ${dp(abstand)} dp auseinander.');
    }
  }

  paar('Charakter-Mini', mini, 'Garderoben-Knopf', knopf);
  paar('Zurück-Kreis', zurueck, 'HUD', hud);
  paar('HUD', hud, 'Charakter-Mini', mini);
  final chipListe = chips.entries.toList();
  for (var i = 0; i < chipListe.length; i++) {
    for (var j = i + 1; j < chipListe.length; j++) {
      paar(
        chipListe[i].key,
        chipListe[i].value,
        chipListe[j].key,
        chipListe[j].value,
      );
    }
    paar(chipListe[i].key, chipListe[i].value, 'Zurück-Kreis', zurueck);
    paar(chipListe[i].key, chipListe[i].value, 'Charakter-Mini', mini);
    paar(chipListe[i].key, chipListe[i].value, 'Garderoben-Knopf', knopf);
  }
  for (final e in kacheln.entries) {
    paar('Kopfzeile', kopfzeile, e.key, e.value);
    paar(e.key, e.value, 'Kosmo-Leiste', kosmo);
    for (final anderes in kacheln.entries) {
      if (anderes.key.compareTo(e.key) <= 0) continue;
      paar(e.key, e.value, anderes.key, anderes.value);
    }
  }
  expect(
    befunde,
    isEmpty,
    reason:
        'Spielwelt ($groesse), Kriterium 5 (12 dp zwischen getrennten '
        'Blöcken): ${befunde.join(' ')}',
  );
}

/// Prüft Kriterium 5 in einem Dialog (Belohnung, Level-Feier): Kosmo liegt
/// mindestens 12 dp über der Karte, die Karte ganz auf dem Bildschirm.
void _pruefeDialogAbstand(
  WidgetTester tester,
  String wo,
  String kosmoSchluessel,
  String kartenSchluessel,
) {
  final kosmo = tester.getRect(find.byKey(Key(kosmoSchluessel)));
  final karte = tester.getRect(find.byKey(Key(kartenSchluessel)));
  final abstand = abstandZwischen(kosmo, karte);
  expect(
    abstand,
    greaterThanOrEqualTo(mindestAbstand - toleranz),
    reason:
        '$wo: Kosmo und die Karte liegen nur '
        '${abstand.toStringAsFixed(1)} dp auseinander (Kriterium 5: '
        'mindestens 12 dp).',
  );
  expect(
    kosmo.bottom,
    lessThanOrEqualTo(karte.top + toleranz),
    reason: '$wo: Kosmo steht über der Karte, nicht daneben.',
  );
  final bild = bildschirm(tester);
  expect(
    bild.contains(karte.topLeft) && bild.contains(karte.bottomRight),
    isTrue,
    reason: '$wo: Die Karte $karte ragt aus dem Bildschirm $bild.',
  );
}

/// Prüft Kriterium 5 auf dem Spielfeld von „Münzen sortieren“.
void _pruefeSpielfeldAbstaende(
  WidgetTester tester,
  String groesse,
  List<int> stuecke,
  Rect ziele,
) {
  final kopfzeile = [
    tester.getRect(find.byKey(const Key('spiel_zurueck_button'))),
    tester.getRect(find.text('Münzen sortieren')),
    tester.getRect(find.byKey(const Key('phase_zuordnen'))),
  ].reduce((a, b) => a.expandToInclude(b));
  final stueckeRect = [
    for (final cent in stuecke)
      tester.getRect(find.byKey(Key('geldstueck_$cent'))),
  ].reduce((a, b) => a.expandToInclude(b));
  final kosmo = tester.getRect(find.byKey(const Key('companion')));
  final abstaende = <String>[];
  for (final (na, a, nb, b) in [
    ('Kopfzeile', kopfzeile, 'Geldstücken', stueckeRect),
    ('Geldstücke', stueckeRect, 'Ziel-Boxen', ziele),
    ('Ziel-Boxen', ziele, 'Kosmo-Leiste', kosmo),
    ('Kopfzeile', kopfzeile, 'Ziel-Boxen', ziele),
  ]) {
    final abstand = abstandZwischen(a, b);
    if (abstand < mindestAbstand - toleranz) {
      abstaende.add(
        '$na und $nb liegen nur ${abstand.toStringAsFixed(1)} dp auseinander.',
      );
    }
  }
  expect(
    abstaende,
    isEmpty,
    reason: 'Spielfeld ($groesse), Kriterium 5: ${abstaende.join(' ')}',
  );
}

/// Erster Start → Spielwelt: HUD-Anfangsstand und 12-dp-Spielwelt-Abstände.
Future<void> _pruefeHudErsterStart(
  WidgetTester tester,
  Pruefgroesse groesse,
) async {
  alsAufloesung(tester, groesse.groesse);
  final waechter = FehlerKette();
  addTearDown(waechter.stoppen);

  await _ersterStartBisWelt(tester);
  await pumpeFuerGolden(tester);
  _pruefeHud(tester, groesse.name, 1, 0, fuellstand: 0);
  expect(
    textVon(tester, find.byKey(const Key('hud_sterne_zahl'))),
    '0',
    reason: 'Ein neuer Spielstand hat keine Sterne.',
  );
  expect(
    textVon(tester, find.byKey(const Key('hud_geld_text'))),
    '2,00 €',
    reason: 'Ein neuer Spielstand startet mit 2,00 € Taschengeld.',
  );
  _pruefeWeltAbstaende(tester, groesse.name);
  waechter.pruefen();
}

/// Level-Feier → Weiter: Dialog-Abstand und neues Level im HUD.
Future<void> _pruefeHudNachLevelFeier(
  WidgetTester tester,
  Pruefgroesse groesse,
) async {
  alsAufloesung(tester, groesse.groesse);
  final waechter = FehlerKette();
  addTearDown(waechter.stoppen);

  await _appStartenMitPersistenz(
    tester,
    persistenz: await _spielstand(xp: 120, levelAufstiegAusstehend: true),
  );
  expect(
    find.byKey(const Key('levelup_feier')),
    findsOneWidget,
    reason: 'Der ungefeierte Aufstieg wird in der Spielwelt gefeiert.',
  );
  await pumpeFuerGolden(tester);
  expect(
    find.text('Level 2!'),
    findsOneWidget,
    reason: 'Die Feier kündigt Level 2 an.',
  );
  _pruefeDialogAbstand(
    tester,
    'Level-Feier (${groesse.name})',
    'levelup_kosmo',
    'levelup_karte',
  );

  await _tippe(tester, 'levelup_weiter');
  expect(
    find.byKey(const Key('levelup_feier')),
    findsNothing,
    reason: '„Weiter“ schließt die Level-Feier.',
  );
  _pruefeHud(tester, groesse.name, 2, 20, fuellstand: 0.2);
  waechter.pruefen();
}

/// Fortgeschrittener Spielstand (Level 13 · 95/100 XP, 456 Sterne, 123,45 €).
Future<void> _pruefeHudFortgeschritten(
  WidgetTester tester,
  Pruefgroesse groesse,
) async {
  alsAufloesung(tester, groesse.groesse);
  final waechter = FehlerKette();
  addTearDown(waechter.stoppen);

  await _appStartenMitPersistenz(
    tester,
    persistenz: await _spielstand(xp: 1295, sterne: 456, taschengeldCent: 12345),
  );
  expect(
    find.byKey(const Key('welt_zurueck_button')),
    findsOneWidget,
    reason: 'Mit Spielstand startet die App in der Spielwelt.',
  );
  await pumpeFuerGolden(tester);
  _pruefeHud(tester, groesse.name, 13, 95, fuellstand: 0.95);
  expect(
    textVon(tester, find.byKey(const Key('hud_sterne_zahl'))),
    '456',
    reason: 'Die Stern-Zahl steht im HUD.',
  );
  expect(
    textVon(tester, find.byKey(const Key('hud_geld_text'))),
    '123,45 €',
    reason: 'Der Betrag steht im Geld-Chip.',
  );
  _pruefeWeltAbstaende(tester, groesse.name);
  waechter.pruefen();
}

/// Kriterium 15 über zwei Runden in „Münzen sortieren“ – mit einem Kind von
/// 10 Jahren, der Stufe mit dem meisten Inhalt: fünf Kisten und fünf Fächer
/// in Runde 1, nach „Nochmal“ die fünf Kisten und Fächer des nächsten Sets in
/// Runde 2, jeweils mit Spielfeld-Abständen (Kriterium 5) und HUD-Prüfung am
/// Ende.
Future<void> _pruefeKistenZweiRunden(
  WidgetTester tester,
  Pruefgroesse groesse,
) async {
  alsAufloesung(tester, groesse.groesse);
  final waechter = FehlerKette();
  addTearDown(waechter.stoppen);

  await _ersterStartBisWelt(tester, alter: 10);
  await _tippe(tester, 'ort_karte_geldstadt');
  await _tippe(tester, 'spiel_karte_geldstadt_sortieren');
  expect(
    find.byKey(const Key('spiel_screen_geldstadt_sortieren')),
    findsOneWidget,
    reason: 'Die Auswahl-Karte startet „Münzen sortieren“.',
  );

  // Runde 1: fünf Kisten (5 ct, 50 ct, 2 €, 10 €, 20 €) gleich groß in einer
  // Reihe.
  await pumpeFuerGolden(tester);
  expect(
    find.text('Münzen sortieren'),
    findsOneWidget,
    reason: 'Der Screen heißt „Münzen sortieren“.',
  );
  var kisten = messeZiele(tester, 'kiste', name: 'Kisten');
  expect(kisten.boxen.map((b) => b.schluessel).toSet(), {
    'kiste_5',
    'kiste_50',
    'kiste_200',
    'kiste_1000',
    'kiste_2000',
  }, reason: 'Set 1 mit 10 Jahren: 5 ct, 50 ct, 2 €, 10 € und 20 €.');
  var befunde = [
    ...zielBefunde(kisten, mindestAbstandZwischen: mindestAbstand),
    ...zielSichtbarkeit(tester, kisten),
  ];
  expect(
    befunde,
    isEmpty,
    reason: 'Fünf Kisten (${groesse.name}), Kriterium 15: ${befunde.join(' ')}',
  );
  final kiste5 = kisten.boxen.firstWhere((b) => b.schluessel == 'kiste_5');
  final kiste2000 = kisten.boxen.firstWhere(
    (b) => b.schluessel == 'kiste_2000',
  );
  expect(
    kiste2000.rect.width,
    closeTo(kiste5.rect.width, toleranz),
    reason: 'Alle Kisten gleich breit, auch die mit dem 20-€-Schein.',
  );
  expect(
    kiste2000.rect.height,
    closeTo(kiste5.rect.height, toleranz),
    reason: 'Alle Kisten gleich hoch, auch die mit dem 20-€-Schein.',
  );
  _pruefeSpielfeldAbstaende(
    tester,
    '${groesse.name}, Runde 1',
    const [5, 50, 200, 1000, 2000],
    kisten.boxen.map((b) => b.rect).reduce((a, b) => a.expandToInclude(b)),
  );

  // Zuordnen → Phase Sortieren: fünf Fächer in einer Reihe.
  await _zieheSchluessel(tester, 'geldstueck_5', 'kiste_5');
  await _zieheSchluessel(tester, 'geldstueck_50', 'kiste_50');
  await _zieheSchluessel(tester, 'geldstueck_200', 'kiste_200');
  await _zieheSchluessel(tester, 'geldstueck_1000', 'kiste_1000');
  await _zieheSchluessel(tester, 'geldstueck_2000', 'kiste_2000');
  expect(
    find.byKey(const Key('phase_sortieren')),
    findsOneWidget,
    reason: 'Alle Stücke zugeordnet – das Sortieren beginnt.',
  );
  var faecher = messeZiele(tester, 'fach', name: 'Fächer');
  expect(faecher.boxen, hasLength(5));
  befunde = [
    ...zielBefunde(
      faecher,
      gleichHoch: false,
      mindestAbstandZwischen: mindestAbstand,
    ),
    ...zielSichtbarkeit(tester, faecher),
  ];
  expect(
    befunde,
    isEmpty,
    reason:
        'Fünf Fächer des Regals (${groesse.name}), Kriterium 15: '
        '${befunde.join(' ')}',
  );

  // Runde 1 beenden → Belohnung → „Nochmal“.
  await _zieheSchluessel(tester, 'geldstueck_5', 'fach_0');
  await _zieheSchluessel(tester, 'geldstueck_50', 'fach_1');
  await _zieheSchluessel(tester, 'geldstueck_200', 'fach_2');
  await _zieheSchluessel(tester, 'geldstueck_1000', 'fach_3');
  await _zieheSchluessel(tester, 'geldstueck_2000', 'fach_4');
  expect(
    find.byKey(const Key('belohnung')),
    findsOneWidget,
    reason: 'Die erste Runde ist geschafft – die Belohnung erscheint.',
  );
  await _tippe(tester, 'belohnung_nochmal_button');
  expect(
    find.byKey(const Key('belohnung')),
    findsNothing,
    reason: '„Nochmal“ schließt die Belohnung.',
  );
  expect(
    find.byKey(const Key('phase_zuordnen')),
    findsOneWidget,
    reason: '„Nochmal“ startet die nächste Runde mit dem Zuordnen.',
  );
  await pumpeFuerGolden(tester);

  // Runde 2: fünf Kisten des nächsten Sets (10 ct, 1 €, 5 €, 10 €, 20 €)
  // gleich groß in einer Reihe.
  kisten = messeZiele(tester, 'kiste', name: 'Kisten');
  expect(kisten.boxen.map((b) => b.schluessel).toSet(), {
    'kiste_10',
    'kiste_100',
    'kiste_500',
    'kiste_1000',
    'kiste_2000',
  }, reason: 'Zweite Runde: die Kisten für 10 ct, 1 €, 5 €, 10 € und 20 €.');
  befunde = [
    ...zielBefunde(kisten, mindestAbstandZwischen: mindestAbstand),
    ...zielSichtbarkeit(tester, kisten),
  ];
  expect(
    befunde,
    isEmpty,
    reason:
        'Fünf Kisten der zweiten Runde (${groesse.name}), Kriterium 15: '
        '${befunde.join(' ')}',
  );
  final kiste10 = kisten.boxen.firstWhere((b) => b.schluessel == 'kiste_10');
  final kiste1000 = kisten.boxen.firstWhere(
    (b) => b.schluessel == 'kiste_1000',
  );
  expect(
    kiste1000.rect.width,
    closeTo(kiste10.rect.width, toleranz),
    reason:
        'Die Kiste mit dem 10-€-Schein ist so breit wie die mit der '
        '10-ct-Münze.',
  );
  expect(
    kiste1000.rect.height,
    closeTo(kiste10.rect.height, toleranz),
    reason:
        'Die Kiste mit dem 10-€-Schein ist so hoch wie die mit der '
        '10-ct-Münze.',
  );
  _pruefeSpielfeldAbstaende(
    tester,
    '${groesse.name}, Runde 2',
    const [10, 100, 500, 1000, 2000],
    kisten.boxen.map((b) => b.rect).reduce((a, b) => a.expandToInclude(b)),
  );

  // Zuordnen → Phase Sortieren: fünf Fächer in einer Reihe.
  await _zieheSchluessel(tester, 'geldstueck_10', 'kiste_10');
  await _zieheSchluessel(tester, 'geldstueck_100', 'kiste_100');
  await _zieheSchluessel(tester, 'geldstueck_500', 'kiste_500');
  await _zieheSchluessel(tester, 'geldstueck_1000', 'kiste_1000');
  await _zieheSchluessel(tester, 'geldstueck_2000', 'kiste_2000');
  expect(
    find.byKey(const Key('phase_sortieren')),
    findsOneWidget,
    reason: 'Alle fünf Stücke zugeordnet – das Sortieren beginnt.',
  );
  faecher = messeZiele(tester, 'fach', name: 'Fächer');
  expect(faecher.boxen, hasLength(5), reason: 'Das Regal hat fünf Fächer.');
  befunde = [
    ...zielBefunde(
      faecher,
      gleichHoch: false,
      mindestAbstandZwischen: mindestAbstand,
    ),
    ...zielSichtbarkeit(tester, faecher),
  ];
  expect(
    befunde,
    isEmpty,
    reason:
        'Fünf Fächer des Regals (${groesse.name}), Kriterium 15: '
        '${befunde.join(' ')}',
  );

  // Runde 2 beenden → „Weiter“ → Ort → Spielwelt: HUD zählt beide Runden.
  await _zieheSchluessel(tester, 'geldstueck_10', 'fach_0');
  await _zieheSchluessel(tester, 'geldstueck_100', 'fach_1');
  await _zieheSchluessel(tester, 'geldstueck_500', 'fach_2');
  await _zieheSchluessel(tester, 'geldstueck_1000', 'fach_3');
  await _zieheSchluessel(tester, 'geldstueck_2000', 'fach_4');
  expect(
    find.byKey(const Key('belohnung')),
    findsOneWidget,
    reason: 'Die zweite Runde ist geschafft – die Belohnung erscheint.',
  );
  await _tippe(tester, 'belohnung_weiter_button');
  expect(
    find.byKey(const Key('ort_screen_geldstadt')),
    findsOneWidget,
    reason: '„Weiter“ führt aus der Belohnung zurück in den Ort.',
  );
  await _tippe(tester, 'ort_zurueck_button');
  expect(
    find.byKey(const Key('welt_zurueck_button')),
    findsOneWidget,
    reason: 'Der Haus-Knopf im Ort führt zurück in die Spielwelt.',
  );
  await pumpeFuerGolden(tester);
  _pruefeHud(tester, 'nach zwei Runden', 1, 80, fuellstand: 0.8);
  expect(
    textVon(tester, find.byKey(const Key('hud_sterne_zahl'))),
    '6',
    reason: 'Zwei fehlerfreie Runden: sechs Sterne.',
  );
  expect(
    textVon(tester, find.byKey(const Key('hud_geld_text'))),
    '3,00 €',
    reason: '2,00 € Startgeld plus zweimal 0,50 € Belohnung.',
  );
  waechter.pruefen();
}

/// Kisten nach falschem Zug (mit 10 Jahren: 5 ct in die 20-€-Kiste) und nach
/// anschließendem richtigem Zug in einer Prüfgröße des Querformats.
Future<void> _pruefeKistenNachFehler(
  WidgetTester tester,
  Pruefgroesse groesse,
) async {
  alsAufloesung(tester, groesse.groesse);
  final waechter = FehlerKette();
  addTearDown(waechter.stoppen);

  await _ersterStartBisWelt(tester, alter: 10);
  await _tippe(tester, 'ort_karte_geldstadt');
  await _tippe(tester, 'spiel_karte_geldstadt_sortieren');
  await pumpeFuerGolden(tester);

  Rect kistenRect() => messeZiele(
    tester,
    'kiste',
    name: 'Kisten',
  ).boxen.map((b) => b.rect).reduce((a, b) => a.expandToInclude(b));

  await _zieheSchluessel(tester, 'geldstueck_5', 'kiste_2000');
  expect(
    find.text(KosmoTexte.geldstadtTippKiste),
    findsOneWidget,
    reason: 'Kosmo erklärt den Fehler freundlich.',
  );
  expect(
    find.byKey(const Key('geldstueck_5')),
    findsOneWidget,
    reason: 'Das Stück liegt wieder in der Reihe – ziehbar.',
  );
  await pumpeFuerGolden(tester);

  final kisten = messeZiele(tester, 'kiste', name: 'Kisten');
  expect(kisten.boxen, hasLength(5), reason: 'Alle fünf Kisten stehen noch.');
  var befunde = [
    ...zielBefunde(kisten, mindestAbstandZwischen: mindestAbstand),
    ...zielSichtbarkeit(tester, kisten),
  ];
  expect(
    befunde,
    isEmpty,
    reason:
        'Kisten nach dem Fehler (${groesse.name}), Kriterium 15: '
        '${befunde.join(' ')}',
  );
  _pruefeSpielfeldAbstaende(
    tester,
    '${groesse.name}, nach dem Fehler',
    const [5, 50, 200, 1000, 2000],
    kistenRect(),
  );

  await _zieheSchluessel(tester, 'geldstueck_5', 'kiste_5');
  expect(
    find.text(KosmoTexte.geldstadtTippKiste),
    findsNothing,
    reason: 'Nach dem richtigen Zug ist der Tipp weg.',
  );
  expect(
    find.byKey(const Key('geldstueck_5')),
    findsNothing,
    reason: 'Die 5 ct liegen in der Kiste.',
  );
  final danach = messeZiele(tester, 'kiste', name: 'Kisten');
  befunde = [
    ...zielBefunde(danach, mindestAbstandZwischen: mindestAbstand),
    ...zielSichtbarkeit(tester, danach),
  ];
  expect(
    befunde,
    isEmpty,
    reason:
        'Kisten nach dem richtigen Zug (${groesse.name}), Kriterium 15: '
        '${befunde.join(' ')}',
  );
  _pruefeSpielfeldAbstaende(
    tester,
    '${groesse.name}, nach dem richtigen Zug',
    const [50, 200, 1000, 2000],
    kistenRect(),
  );
  waechter.pruefen();
}
