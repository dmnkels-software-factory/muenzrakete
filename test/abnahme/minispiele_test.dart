import 'package:flutter/rendering.dart' show RenderBox, RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/money/money.dart';
import 'package:muenzrakete/core/registry/minigame_registry.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/ui/screens/minigames/einkaufsladen/einkaufsladen_bezahlen.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/screens/minigames/sparabenteuer/sparabenteuer_werfen.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';

import '../helfer/alters_abfrage.dart';
import '../helfer/companion_pruefung.dart';
import '../helfer/pruefgroessen.dart';
import '../helfer/symbol_finder.dart';
import 'ui2t2_ap8_kit.dart'
    show
        bildschirm,
        messeZiele,
        mindestAbstand,
        textVon,
        toleranz,
        ueberlappen,
        zeilenZahl,
        zielBefunde,
        zielSichtbarkeit;
import 'ui2t2_kit.dart' show ziehe;
import 'ui_kit.dart';

/// Regressionssuite Minispiele (Issue „Testsuite verschlanken“, AP3).
///
/// Die Abnahmetests der drei Minispiele („Münzen sortieren“, „Einkaufen“,
/// „Sparabenteuer“) liegen seit AP3 in genau dieser einen Datei. Sie fasst
/// acht frühere Dateien mit zusammen 103 Tests zusammen (welcher frühere Test
/// worauf zeigt, steht in `test/REGRESSION.md`): `ap5_minispiel_geldstadt_test`
/// (erste Lieferung, AK13–AK16), `ap6_minispiel_einkaufsladen_test` (erste
/// Lieferung, AK17–AK21), `ap7_minispiel_sparabenteuer_test` (erste Lieferung,
/// AK22–AK26 – mit der Bank-Einzahlung und der Sparziel-Feier der Bank),
/// `ui_ap2_minispiele_test` (UI-Überholung, Kriterien 6 und 7),
/// `ui_ap2_minispiele_golden_test` (UI-Überholung, Kriterium 8),
/// `kosmo_ap2_minispiele_test` (Issue „Kosmo-Texte überlappen interaktive
/// Elemente“, AK5–AK7), `ziehen_ap5_ein_finger_test` (Issue „Spielstand sicher
/// speichern …“, AP5, AK10) und `kosmo_ap10_wiederholter_tipp_test` (dasselbe
/// Issue, AP10, AK21 – inklusive des einen Garderoben-Tests der Datei).
///
/// Jede aktuelle Funktion hat hier genau einen Regressionstest; ein Test darf
/// mehrere Funktionen in einem Ablauf prüfen. Entfallen sind drei Arten von
/// Tests: solche im Hochformat (die App läuft seit AP7 des Issues „Spielstand
/// sicher speichern, …“ fest im Querformat), Doppelte (gleicher Screen,
/// gleiche Schritte, gleiche Erwartung – die Zählung je Viewport und je
/// Phase) und die nebenbei gemachten Bildschirmfotos (kein Prüfkriterium; das
/// Foto und der Golden-Vergleich je Screen liegen seit AP1 in
/// `testsuite_ap1_bildschirmfotos_test`, `test/ui/minispiele_kosmo_frei_test`
/// und `test/ui/goldens_test`). Die Fehler-Tests wiederholen jeden Fehler
/// gleich mit (AK21): Kosmo spricht denselben Tipp beide Mal.
///
/// Geprüft wird nur im Querformat, in den beiden Prüfgrößen der Zielgeräte
/// (1280×800 und 1920×1200 dp aus `test/helfer/pruefgroessen.dart`). Die
/// Abläufe spielen wie ein Kind: App öffnen, Charakter gestalten, Rakete
/// starten, Kachel antippen, Startkarte antippen, Münzen ziehen. Gemessen wird
/// an den sichtbaren Rechtecken, Texten und Fakes der echten App, mit den Kits
/// dieser Abnahme (`ui_kit.dart`, `ui2t2_kit.dart`, `ui2t2_ap8_kit.dart`) und
/// der Kosmo-Prüfung aus `test/helfer/companion_pruefung.dart`.
///
/// Die Schwierigkeit der drei Minispiele richtet sich seit AP7 des Issues
/// „Sechs neue Welten …“ nach dem Alter (R7, Annahme A2). Die Abläufe spielen
/// deshalb als Kind mit 8 Jahren (Stufe 8–9, die mittlere Stufe): die Geldstadt
/// mit vier Stücken (Set 1: 50 ct, 1 €, 5 €, 10 €; Set 2: 10 ct, 2 €, 5 €,
/// 10 €), der Einkaufsladen mit Apfel 1,50 €, Malbuch 2,20 € und Ball 5,50 €,
/// das Sparabenteuer mit dem Rundenziel 2,80 €
/// (`SparAbenteuerWerfen.rundenZielCent`) – und mit der Spiel-Uhr (40 s je
/// Zug), die ab 8 Jahren neben dem Phasen-Chip steht. Die Werte je Altersstufe
/// prüft `welten_ap7_werte_test.dart`; hier sind sie nur der Stoff, an dem die
/// Regressionen gemessen werden.
///
/// Funktion → Testname (jede Zeile nennt genau einen Test dieser Datei):
///
/// - Die Prüfliste deckt jedes Minispiel der Registry ab → „Die Prüfliste der Suite deckt jedes Minispiel der Registry ab – Münzen sortieren, Einkaufen und Sparabenteuer stehen mit ihrem Weg durch die App in der Liste“
/// - Kosmo mit mehrzeiligem Hinweis im Minispiel Münzen sortieren, kleine Prüfgröße: verdeckt kein interaktives Element, alles mindestens 48×48 dp, kein Overflow; die Blase liest den vollständigen Hinweis vor, Ziehen in beiden Phasen, die Knöpfe der Belohnung und der Zurück-Kreis sind antippbar – der Tipp trifft das Spiel, nicht Kosmo → „Kosmo mit mehrzeiligem Hinweis im Minispiel Münzen sortieren auf 1280×800: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow – die Blase liest vor, Züge und Tipps treffen das Spiel, die Knöpfe der Belohnung sind frei und der Zurück-Kreis führt in den Ort“
/// - Kosmo mit mehrzeiligem Hinweis im Minispiel Münzen sortieren, große Prüfgröße: verdeckt kein interaktives Element, alles mindestens 48×48 dp, kein Overflow; die Blase liest den vollständigen Hinweis vor, Ziehen in beiden Phasen, die Knöpfe der Belohnung und der Zurück-Kreis sind antippbar – der Tipp trifft das Spiel, nicht Kosmo → „Kosmo mit mehrzeiligem Hinweis im Minispiel Münzen sortieren auf 1920×1200: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow – die Blase liest vor, Züge und Tipps treffen das Spiel, die Knöpfe der Belohnung sind frei und der Zurück-Kreis führt in den Ort“
/// - Kosmo mit mehrzeiligem Hinweis im Minispiel Einkaufen, kleine Prüfgröße: verdeckt kein interaktives Element, alles mindestens 48×48 dp, kein Overflow; die Blase liest den vollständigen Hinweis vor, Tippen der Ware, Ziehen auf die Kasse, die Knöpfe der Belohnung und der Zurück-Kreis sind antippbar – der Tipp trifft das Spiel, nicht Kosmo → „Kosmo mit mehrzeiligem Hinweis im Minispiel Einkaufen auf 1280×800: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow – die Blase liest vor, Züge und Tipps treffen das Spiel, die Knöpfe der Belohnung sind frei und der Zurück-Kreis führt in den Ort“
/// - Kosmo mit mehrzeiligem Hinweis im Minispiel Einkaufen, große Prüfgröße: verdeckt kein interaktives Element, alles mindestens 48×48 dp, kein Overflow; die Blase liest den vollständigen Hinweis vor, Tippen der Ware, Ziehen auf die Kasse, die Knöpfe der Belohnung und der Zurück-Kreis sind antippbar – der Tipp trifft das Spiel, nicht Kosmo → „Kosmo mit mehrzeiligem Hinweis im Minispiel Einkaufen auf 1920×1200: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow – die Blase liest vor, Züge und Tipps treffen das Spiel, die Knöpfe der Belohnung sind frei und der Zurück-Kreis führt in den Ort“
/// - Kosmo mit mehrzeiligem Hinweis im Minispiel Sparabenteuer, kleine Prüfgröße: verdeckt kein interaktives Element, alles mindestens 48×48 dp, kein Overflow; die Blase liest den vollständigen Hinweis vor, Werfen ins Sparschwein, die Knöpfe der Belohnung und der Zurück-Kreis sind antippbar – der Tipp trifft das Spiel, nicht Kosmo → „Kosmo mit mehrzeiligem Hinweis im Minispiel Sparabenteuer auf 1280×800: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow – die Blase liest vor, Züge und Tipps treffen das Spiel, die Knöpfe der Belohnung sind frei und der Zurück-Kreis führt in den Ort“
/// - Kosmo mit mehrzeiligem Hinweis im Minispiel Sparabenteuer, große Prüfgröße: verdeckt kein interaktives Element, alles mindestens 48×48 dp, kein Overflow; die Blase liest den vollständigen Hinweis vor, Werfen ins Sparschwein, die Knöpfe der Belohnung und der Zurück-Kreis sind antippbar – der Tipp trifft das Spiel, nicht Kosmo → „Kosmo mit mehrzeiligem Hinweis im Minispiel Sparabenteuer auf 1920×1200: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow – die Blase liest vor, Züge und Tipps treffen das Spiel, die Knöpfe der Belohnung sind frei und der Zurück-Kreis führt in den Ort“
/// - UI-Prüfung der Minispiele (Kriterium 6) und Overflow & SafeArea (Kriterium 7) in Münzen sortieren, kleine Prüfgröße: in beiden Phasen ist jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, keine Überschneidung, kein Overflow bis zur Belohnung, Systemleisten frei → „Münzen sortieren auf 1280×800 besteht die UI-Prüfung: in jeder Phase ist jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, keine Überschneidung, kein Overflow bis zur Belohnung, Systemleisten frei“
/// - UI-Prüfung der Minispiele (Kriterium 6) und Overflow & SafeArea (Kriterium 7) in Münzen sortieren, große Prüfgröße: in beiden Phasen ist jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, keine Überschneidung, kein Overflow bis zur Belohnung, Systemleisten frei → „Münzen sortieren auf 1920×1200 besteht die UI-Prüfung: in jeder Phase ist jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, keine Überschneidung, kein Overflow bis zur Belohnung, Systemleisten frei“
/// - UI-Prüfung der Minispiele (Kriterium 6) und Overflow & SafeArea (Kriterium 7) in Einkaufen, kleine Prüfgröße: in allen drei Phasen (Ware wählen, Bezahlen, Wechselgeld) ist jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, keine Überschneidung, kein Overflow bis zur Belohnung, Systemleisten frei → „Einkaufen auf 1280×800 besteht die UI-Prüfung: in jeder Phase ist jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, keine Überschneidung, kein Overflow bis zur Belohnung, Systemleisten frei“
/// - UI-Prüfung der Minispiele (Kriterium 6) und Overflow & SafeArea (Kriterium 7) in Einkaufen, große Prüfgröße: in allen drei Phasen (Ware wählen, Bezahlen, Wechselgeld) ist jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, keine Überschneidung, kein Overflow bis zur Belohnung, Systemleisten frei → „Einkaufen auf 1920×1200 besteht die UI-Prüfung: in jeder Phase ist jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, keine Überschneidung, kein Overflow bis zur Belohnung, Systemleisten frei“
/// - UI-Prüfung der Minispiele (Kriterium 6) und Overflow & SafeArea (Kriterium 7) in Sparabenteuer, kleine Prüfgröße: in der Phase Werfen ist jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, keine Überschneidung, kein Overflow bis zur Belohnung, Systemleisten frei → „Sparabenteuer auf 1280×800 besteht die UI-Prüfung: in jeder Phase ist jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, keine Überschneidung, kein Overflow bis zur Belohnung, Systemleisten frei“
/// - UI-Prüfung der Minispiele (Kriterium 6) und Overflow & SafeArea (Kriterium 7) in Sparabenteuer, große Prüfgröße: in der Phase Werfen ist jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, keine Überschneidung, kein Overflow bis zur Belohnung, Systemleisten frei → „Sparabenteuer auf 1920×1200 besteht die UI-Prüfung: in jeder Phase ist jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, keine Überschneidung, kein Overflow bis zur Belohnung, Systemleisten frei“
/// - Auswahl-Karte im Ort (Kriterium 6), kleine Prüfgröße: sichtbar, unverdeckt, mindestens 48 dp breit und 96 dp hoch, führt ins Minispiel; Ort Geldstadt im Golden-Ablauf (Kriterium 8): Kosmo überdeckt weder Szene noch Startkarte → „Auswahl-Karte im Ort Geldstadt auf 1280×800 im Golden-Ablauf: sichtbar, treffbar und mindestens 96 dp hoch, führt ins Minispiel – Kosmo überdeckt weder Szene noch Startkarte“
/// - Auswahl-Karte im Ort (Kriterium 6), große Prüfgröße: sichtbar, unverdeckt, mindestens 48 dp breit und 96 dp hoch, führt ins Minispiel; Ort Geldstadt im Golden-Ablauf (Kriterium 8): Kosmo überdeckt weder Szene noch Startkarte → „Auswahl-Karte im Ort Geldstadt auf 1920×1200 im Golden-Ablauf: sichtbar, treffbar und mindestens 96 dp hoch, führt ins Minispiel – Kosmo überdeckt weder Szene noch Startkarte“
/// - Münzen sortieren im Golden-Ablauf (Kriterium 8), kleine Prüfgröße: gleich große Kisten in einer Reihe mit gleichen Abständen, Kosmo-Fläche frei vom Spielfeld → „Münzen sortieren im Golden-Ablauf auf 1280×800: gleich große Kisten in einer Reihe, Kosmo-Fläche frei vom Spielfeld“
/// - Münzen sortieren im Golden-Ablauf (Kriterium 8), große Prüfgröße: gleich große Kisten in einer Reihe mit gleichen Abständen, Kosmo-Fläche frei vom Spielfeld → „Münzen sortieren im Golden-Ablauf auf 1920×1200: gleich große Kisten in einer Reihe, Kosmo-Fläche frei vom Spielfeld“
/// - Einkaufen im Golden-Ablauf (Kriterium 8), kleine Prüfgröße: Kosmo-Fläche liegt links neben dem Spielfeld, Blase bleibt in der Fläche → „Einkaufen im Golden-Ablauf auf 1280×800: Kosmo-Fläche frei vom Spielfeld“
/// - Einkaufen im Golden-Ablauf (Kriterium 8), große Prüfgröße: Kosmo-Fläche liegt links neben dem Spielfeld, Blase bleibt in der Fläche → „Einkaufen im Golden-Ablauf auf 1920×1200: Kosmo-Fläche frei vom Spielfeld“
/// - Sparabenteuer im Golden-Ablauf (Kriterium 8), kleine Prüfgröße: der Rest-Betrag des Sparziels steht lesbar da (eine Zeile, nicht abgekürzt, nicht vom Fortschrittsbalken überdeckt, Textstil des Kartennamens) → „Sparabenteuer im Golden-Ablauf auf 1280×800: der Rest-Betrag des Sparziels steht lesbar da“
/// - Sparabenteuer im Golden-Ablauf (Kriterium 8), große Prüfgröße: der Rest-Betrag des Sparziels steht lesbar da (eine Zeile, nicht abgekürzt, nicht vom Fortschrittsbalken überdeckt, Textstil des Kartennamens) → „Sparabenteuer im Golden-Ablauf auf 1920×1200: der Rest-Betrag des Sparziels steht lesbar da“
/// - Zuordnen und Sortieren per Drag-and-drop (AK13): Münzen und Scheine in die Kiste mit der gleichen Zahl, danach nach Wert ins Regal; Anleitung ohne Lesekenntnisse (AK14): Piktogramm-Demo und Sprachausgabe in beiden Phasen; Belohnung sofort nach Abschluss (AK16): Sterne, XP und Taschengeld mit Animation (hochzählende Zähler), Jingle und Stimme, Fortschritt sofort gesichert → „Münzen sortieren fehlerfrei durchspielen: Münzen und Scheine per Drag-and-drop in die Kiste mit der gleichen Zahl, danach nach Wert ins Regal – die Anleitung steht in beiden Phasen als Bild-Demo neben Kosmo und wird vorgelesen, die Belohnung erscheint sofort mit Sternen, XP und Taschengeld und ist gesichert“
/// - Falsche Zuordnung wird freundlich erklärt (AK15): Kosmos Tipp als Text und Sprachausgabe, Hinweis-Sound, das Stück kommt zurück, Wiederholung ist jederzeit möglich, keine Bestrafung (kein Abzug, die Runde bleibt gewinnbar); derselbe Fehler zweimal hintereinander (AK21): Kosmo spricht denselben Tipp beide Mal – beim Zuordnen und im Regal → „Münzen sortieren: Falsch gezogen – Kosmo erklärt den Fehler freundlich als Text mit Sprachausgabe, spricht denselben Tipp beim zweiten Fehler noch einmal, das Stück kommt zurück, nichts wird abgezogen und die Runde bleibt gewinnbar“
/// - Durchspielen der Belohnung (Kriterium 6): Nochmal und Weiter in der Belohnung sind sichtbar, treffbar und mindestens 48×48 dp und überlappen sich nicht; Wiederholung (AK16): Nochmal startet eine neue Runde mit anderen Stücken, Weiter führt zurück in den Ort → „Münzen sortieren: Nochmal startet nach der Belohnung eine neue Runde mit anderen Stücken, Weiter führt zurück in die Geldstadt – beide Knöpfe sind treffbar und mindestens 48×48 dp“
/// - Ware wählen und mit Münzen per Drag-and-drop bezahlen (AK17), Wechselgeld zurückgeben (AK18), Anleitung ohne Lesekenntnisse in allen drei Phasen (AK19), Belohnung sofort nach Abschluss, gesichert und wiederholbar (AK21) → „Einkaufen durchspielen: Ware per Touch wählen, Münzen per Drag-and-drop auf die Kasse ziehen, zu viel gezahlt – die Schublade öffnet sich und das Kind holt genau das Wechselgeld zurück; die Anleitung steht in allen drei Phasen als Bild-Demo neben Kosmo und wird vorgelesen, die Belohnung erscheint sofort mit Sternen, XP und Taschengeld, ist gesichert und das Minispiel ist wiederholbar“
/// - Fehler wird freundlich erklärt (AK20): Kosmos Tipp als Text und Sprachausgabe, Hinweis-Sound, die Münze bleibt in der Schublade, Wiederholung ist jederzeit möglich, keine Bestrafung (kein Abzug, der Einkauf bleibt gewinnbar); derselbe Fehler zweimal hintereinander (AK21): Kosmo spricht denselben Tipp beide Mal → „Einkaufen: Zu große Münze aus der Schublade genommen – Kosmo erklärt den Fehler freundlich als Text mit Sprachausgabe, spricht denselben Tipp beim zweiten Fehler noch einmal, die Münze bleibt in der Schublade, nichts wird abgezogen und der Einkauf bleibt gewinnbar“
/// - Eine Münze nur mit einem Finger ziehen (AK10): dieselbe Münze mit zwei Fingern zugleich auf die Kasse gezogen – genau eine Zahlung → „Einkaufen: Dieselbe Münze mit zwei Fingern zugleich auf die Kasse gezogen – unter den Fingern hängt ein Stück und die Kasse zählt genau eine Zahlung, 5 € bleiben 5 € und nicht 10 €“
/// - Münzen per Drag-and-drop ins Sparschwein werfen (AK22): Füllstand und Sparguthaben wachsen sichtbar; Sparziel im Minispiel gefeiert (AK23): Sparziel erreicht mit Geschenk; Belohnung sofort nach Abschluss (AK26): Sterne, XP und Taschengeld, Fortschritt sofort gesichert, jede Runde belohnt erneut → „Sparabenteuer durchspielen: Münzen per Drag-and-drop ins Sparschwein geworfen – Füllstand und Sparguthaben wachsen mit jedem Wurf, die Belohnung erscheint sofort mit Sparziel erreicht und Geschenk, ist gesichert, und die nächste Runde belohnt erneut“
/// - Anleitung und Fehlermeldungen ohne Lesekenntnisse und freundlich (AK25); derselbe Fehler zweimal hintereinander (AK21): Kosmo spricht denselben Tipp beide Mal → „Sparabenteuer: Die Anleitung steht als Bild-Demo neben Kosmo und wird vorgelesen; eine zu große Münze wird freundlich abgelehnt – Kosmo spricht denselben Tipp beim zweiten Fehler noch einmal, die Münze bleibt liegen und nichts wird abgezogen“
/// - Erreichen des Sparziels wird in der Bank gefeiert (AK23) → „Bank: Das echte Sparziel wird gefeiert – das Kind erspielt eine Runde, zahlt sein Taschengeld ein, bis das Schwein voll ist, und die Feier erscheint sofort mit der letzten Einzahlung“
/// - In einer Sparabenteuer-Runde erreichtes Sparziel feiert die Bank beim nächsten Betreten (AK23) → „Bank: Wird das echte Sparziel in einer Sparabenteuer-Runde erreicht, feiert die Bank es beim nächsten Betreten – nichts geht verloren“
/// - Bank-Einzahlung: In der Bank kann verdientes Taschengeld ins Sparschwein eingezahlt werden, der Kontostand aktualisiert sich sofort (AK24) → „Bank: Taschengeld aus dem Geldsack ins Sparschwein gezogen – Kontostand und Anzeige ändern sich mit dem Drop sofort und bleiben über einen Ortswechsel hinweg“
/// - Eine Münze nur mit einem Finger ziehen in der Bank (AK10): die mit zwei Fingern gezogene Münze wandert genau einmal und überlebt den Neustart → „Bank: Dieselbe Münze mit zwei Fingern zugleich ins Sparschwein gezogen – das echte Taschengeld wandert genau einmal und steht so auch nach einem Neustart der App“
/// - Kosmo wiederholt denselben Tipp in der Garderobe (AK21): dasselbe gesperrte Teil zweimal angetippt → „Garderobe: Dasselbe gesperrte Teil zweimal angetippt – Kosmo spricht den Hinweis beide Mal“
void main() {
  // Deterministische Aufgaben für die Geldstadt: Set 1 zuerst (mit 8 Jahren:
  // 50 ct, 1 €, 5 €, 10 €) – die Abläufe ziehen genau diese Stücke.
  setUp(GeldstadtSortieren.rundeZuruecksetzen);

  // ---- Prüfliste -----------------------------------------------------------

  test('Die Prüfliste der Suite deckt jedes Minispiel der Registry ab – Münzen '
      'sortieren, Einkaufen und Sparabenteuer stehen mit ihrem Weg durch die App '
      'in der Liste', () {
    final screens = _spiele.map((s) => s.screen).toSet();
    expect(
      screens,
      unorderedEquals(
        MinigameRegistry().spiele.map((m) => Key('spiel_screen_${m.id}')),
      ),
      reason:
          'Jedes registrierte Minispiel muss in der Prüfung stehen – sonst '
          'ließe die Schleife über die Liste eines aus.',
    );
    for (final id in const [
      'geldstadt_sortieren',
      'einkaufsladen_bezahlen',
      'sparabenteuer_werfen',
    ]) {
      expect(
        screens,
        contains(Key('spiel_screen_$id')),
        reason:
            'Das Minispiel „$id“, das das Issue meint, steht in der '
            'Prüfung.',
      );
    }
  });

  // ---- Kosmo mit mehrzeiligem Hinweis in den Minispielen -------------------

  testWidgets(
    'Kosmo mit mehrzeiligem Hinweis im Minispiel Münzen sortieren auf '
    '1280×800: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow – die '
    'Blase liest vor, Züge und Tipps treffen das Spiel, die Knöpfe der '
    'Belohnung sind frei und der Zurück-Kreis führt in den Ort',
    (tester) async => _kosmoImMinispielPruefen(tester, _geldstadt, querKlein),
  );

  testWidgets(
    'Kosmo mit mehrzeiligem Hinweis im Minispiel Münzen sortieren auf '
    '1920×1200: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow – die '
    'Blase liest vor, Züge und Tipps treffen das Spiel, die Knöpfe der '
    'Belohnung sind frei und der Zurück-Kreis führt in den Ort',
    (tester) async => _kosmoImMinispielPruefen(tester, _geldstadt, querGross),
  );

  testWidgets(
    'Kosmo mit mehrzeiligem Hinweis im Minispiel Einkaufen auf '
    '1280×800: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow – die '
    'Blase liest vor, Züge und Tipps treffen das Spiel, die Knöpfe der '
    'Belohnung sind frei und der Zurück-Kreis führt in den Ort',
    (tester) async => _kosmoImMinispielPruefen(tester, _einkaufen, querKlein),
  );

  testWidgets(
    'Kosmo mit mehrzeiligem Hinweis im Minispiel Einkaufen auf '
    '1920×1200: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow – die '
    'Blase liest vor, Züge und Tipps treffen das Spiel, die Knöpfe der '
    'Belohnung sind frei und der Zurück-Kreis führt in den Ort',
    (tester) async => _kosmoImMinispielPruefen(tester, _einkaufen, querGross),
  );

  testWidgets(
    'Kosmo mit mehrzeiligem Hinweis im Minispiel Sparabenteuer auf '
    '1280×800: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow – die '
    'Blase liest vor, Züge und Tipps treffen das Spiel, die Knöpfe der '
    'Belohnung sind frei und der Zurück-Kreis führt in den Ort',
    (tester) async =>
        _kosmoImMinispielPruefen(tester, _sparabenteuer, querKlein),
  );

  testWidgets(
    'Kosmo mit mehrzeiligem Hinweis im Minispiel Sparabenteuer auf '
    '1920×1200: nichts verdeckt, alles mindestens 48×48 dp, kein Overflow – die '
    'Blase liest vor, Züge und Tipps treffen das Spiel, die Knöpfe der '
    'Belohnung sind frei und der Zurück-Kreis führt in den Ort',
    (tester) async =>
        _kosmoImMinispielPruefen(tester, _sparabenteuer, querGross),
  );

  // ---- UI-Prüfung und Overflow & SafeArea ----------------------------------

  testWidgets(
    'Münzen sortieren auf 1280×800 besteht die UI-Prüfung: in jeder Phase ist '
    'jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, '
    'keine Überschneidung, kein Overflow bis zur Belohnung, Systemleisten frei',
    (tester) async => _uiPruefungDurchfuehren(tester, _geldstadt, querKlein),
  );

  testWidgets(
    'Münzen sortieren auf 1920×1200 besteht die UI-Prüfung: in jeder Phase ist '
    'jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, '
    'keine Überschneidung, kein Overflow bis zur Belohnung, Systemleisten frei',
    (tester) async => _uiPruefungDurchfuehren(tester, _geldstadt, querGross),
  );

  testWidgets(
    'Einkaufen auf 1280×800 besteht die UI-Prüfung: in jeder Phase ist jedes '
    'interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, keine '
    'Überschneidung, kein Overflow bis zur Belohnung, Systemleisten frei',
    (tester) async => _uiPruefungDurchfuehren(tester, _einkaufen, querKlein),
  );

  testWidgets(
    'Einkaufen auf 1920×1200 besteht die UI-Prüfung: in jeder Phase ist jedes '
    'interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, keine '
    'Überschneidung, kein Overflow bis zur Belohnung, Systemleisten frei',
    (tester) async => _uiPruefungDurchfuehren(tester, _einkaufen, querGross),
  );

  testWidgets(
    'Sparabenteuer auf 1280×800 besteht die UI-Prüfung: in jeder Phase ist '
    'jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, '
    'keine Überschneidung, kein Overflow bis zur Belohnung, Systemleisten frei',
    (tester) async =>
        _uiPruefungDurchfuehren(tester, _sparabenteuer, querKlein),
  );

  testWidgets(
    'Sparabenteuer auf 1920×1200 besteht die UI-Prüfung: in jeder Phase ist '
    'jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, '
    'keine Überschneidung, kein Overflow bis zur Belohnung, Systemleisten frei',
    (tester) async =>
        _uiPruefungDurchfuehren(tester, _sparabenteuer, querGross),
  );

  // ---- Auswahl-Karte im Ort und Stand der Vergleichsbilder -----------------

  testWidgets(
    'Auswahl-Karte im Ort Geldstadt auf 1280×800 im Golden-Ablauf: sichtbar, '
    'treffbar und mindestens 96 dp hoch, führt ins Minispiel – Kosmo überdeckt '
    'weder Szene noch Startkarte',
    (tester) async => _auswahlKartePruefen(tester, querKlein),
  );

  testWidgets(
    'Auswahl-Karte im Ort Geldstadt auf 1920×1200 im Golden-Ablauf: sichtbar, '
    'treffbar und mindestens 96 dp hoch, führt ins Minispiel – Kosmo überdeckt '
    'weder Szene noch Startkarte',
    (tester) async => _auswahlKartePruefen(tester, querGross),
  );

  testWidgets(
    'Münzen sortieren im Golden-Ablauf auf 1280×800: gleich große Kisten in '
    'einer Reihe, Kosmo-Fläche frei vom Spielfeld',
    (tester) async => _kistenImGoldenAblaufPruefen(tester, querKlein),
  );

  testWidgets(
    'Münzen sortieren im Golden-Ablauf auf 1920×1200: gleich große Kisten in '
    'einer Reihe, Kosmo-Fläche frei vom Spielfeld',
    (tester) async => _kistenImGoldenAblaufPruefen(tester, querGross),
  );

  testWidgets(
    'Einkaufen im Golden-Ablauf auf 1280×800: Kosmo-Fläche frei vom Spielfeld',
    (tester) async =>
        _kosmoFlaecheImGoldenAblaufPruefen(tester, _einkaufen, querKlein),
  );

  testWidgets(
    'Einkaufen im Golden-Ablauf auf 1920×1200: Kosmo-Fläche frei vom Spielfeld',
    (tester) async =>
        _kosmoFlaecheImGoldenAblaufPruefen(tester, _einkaufen, querGross),
  );

  testWidgets(
    'Sparabenteuer im Golden-Ablauf auf 1280×800: der Rest-Betrag des '
    'Sparziels steht lesbar da',
    (tester) async => _restBetragImGoldenAblaufPruefen(tester, querKlein),
  );

  testWidgets(
    'Sparabenteuer im Golden-Ablauf auf 1920×1200: der Rest-Betrag des '
    'Sparziels steht lesbar da',
    (tester) async => _restBetragImGoldenAblaufPruefen(tester, querGross),
  );

  // ---- Münzen sortieren: Spielen, Anleitung, Fehler, Belohnung -------------

  testWidgets(
    'Münzen sortieren fehlerfrei durchspielen: Münzen und Scheine per '
    'Drag-and-drop in die Kiste mit der gleichen Zahl, danach nach Wert ins '
    'Regal – die Anleitung steht in beiden Phasen als Bild-Demo neben Kosmo '
    'und wird vorgelesen, die Belohnung erscheint sofort mit Sternen, XP und '
    'Taschengeld und ist gesichert',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await _appStarten(
        tester,
        persistenz: persistenz,
        sound: sound,
        sprache: sprache,
      );
      await _charakterUndStart(tester);
      await _minispielOeffnen(tester, _geldstadt);

      // Phase Zuordnen: Münzen UND Scheine liegen zum Ziehen bereit, die
      // Kisten tragen ihre Wertzahlen.
      expect(
        find.byKey(const Key('phase_zuordnen')),
        findsOneWidget,
        reason: 'Das Minispiel beginnt mit dem Zuordnen.',
      );
      for (final cent in const [50, 100, 500, 1000]) {
        expect(
          find.byKey(Key('geldstueck_$cent')),
          findsOneWidget,
          reason: 'Das Geldstück $cent Cent muss ziehbar sein.',
        );
      }
      expect(find.text('50 ct'), findsOneWidget);
      expect(find.text('1 €'), findsOneWidget);
      expect(find.text('5 €'), findsOneWidget);
      expect(find.text('10 €'), findsOneWidget);
      _anleitungPruefen(
        tester,
        sprache,
        KosmoTexte.geldstadtZuordnen,
        wo: 'Münzen sortieren (Zuordnen)',
      );

      // Jedes Stück in die Kiste mit der gleichen Zahl: Es verschwindet aus
      // der Reihe und jede richtige Zuordnung klingt wie Münz-Klirren.
      await ziehe(
        tester,
        find.byKey(const Key('geldstueck_50')),
        find.byKey(const Key('kiste_50')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('geldstueck_50')),
        findsNothing,
        reason: 'Richtig zugeordnetes Stück verschwindet aus der Reihe.',
      );
      expect(
        sound.hatGespielt(SoundEffekt.muenze),
        isTrue,
        reason: 'Jede richtige Zuordnung klingt wie Münz-Klirren.',
      );
      await ziehe(
        tester,
        find.byKey(const Key('geldstueck_100')),
        find.byKey(const Key('kiste_100')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(
        tester,
        find.byKey(const Key('geldstueck_500')),
        find.byKey(const Key('kiste_500')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(
        tester,
        find.byKey(const Key('geldstueck_1000')),
        find.byKey(const Key('kiste_1000')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      // Phase Sortieren: dieselben Stücke, jetzt nach Wert ins Regal – mit
      // neuer Anleitung als Demo und Stimme.
      expect(
        find.byKey(const Key('phase_sortieren')),
        findsOneWidget,
        reason: 'Nach der Zuordnung folgt die Sortier-Phase.',
      );
      _anleitungPruefen(
        tester,
        sprache,
        KosmoTexte.geldstadtSortieren,
        wo: 'Münzen sortieren (Regal)',
      );
      for (var i = 0; i < 4; i++) {
        expect(
          find.byKey(Key('fach_$i')),
          findsOneWidget,
          reason: 'Das Regal braucht vier Fächer (Set 1 der Stufe 8–9).',
        );
      }
      expect(
        find.byKey(const Key('geldstueck_1000')),
        findsOneWidget,
        reason: 'Der Schein (10 €) muss auch in Phase 2 wieder ziehbar sein.',
      );

      // Die letzten vier Züge: Die Belohnung erscheint SOFORT mit dem letzten
      // Fach – noch ohne Abwarten der Animation.
      await ziehe(
        tester,
        find.byKey(const Key('geldstueck_50')),
        find.byKey(const Key('fach_0')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(
        tester,
        find.byKey(const Key('geldstueck_100')),
        find.byKey(const Key('fach_1')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(
        tester,
        find.byKey(const Key('geldstueck_500')),
        find.byKey(const Key('fach_2')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(
        tester,
        find.byKey(const Key('geldstueck_1000')),
        find.byKey(const Key('fach_3')),
      );
      await tester.pump();
      await _belohnungPruefen(
        tester,
        sound: sound,
        sprache: sprache,
        titel: 'Geschafft!',
        sterne: 3,
        xp: GeldstadtSortieren.belohnungXp,
        geld: GeldstadtSortieren.belohnungCent,
      );

      // Der Fortschritt steht sofort im gesicherten Spielstand – noch bevor
      // das Kind „Weiter!“ drückt.
      final stand = await GameState.laden(persistenz);
      expect(
        stand.xp,
        GeldstadtSortieren.belohnungXp,
        reason: 'Die XP der Belohnung sind sofort gesichert.',
      );
      expect(
        stand.taschengeldCent,
        200 + GeldstadtSortieren.belohnungCent,
        reason: 'Startgeld 2,00 € plus die Belohnung – sofort gesichert.',
      );
      expect(stand.sterne, 3, reason: 'Fehlerfrei gibt es drei Sterne.');
    },
  );

  testWidgets(
    'Münzen sortieren: Falsch gezogen – Kosmo erklärt den Fehler freundlich '
    'als Text mit Sprachausgabe, spricht denselben Tipp beim zweiten Fehler '
    'noch einmal, das Stück kommt zurück, nichts wird abgezogen und die Runde '
    'bleibt gewinnbar',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await _appStarten(
        tester,
        persistenz: persistenz,
        sound: sound,
        sprache: sprache,
      );
      await _charakterUndStart(tester);
      await _minispielOeffnen(tester, _geldstadt);

      // Zuordnen: Die 50-Cent-Münze zweimal in die 1-Euro-Kiste – falsch.
      Future<void> falscheKiste() => ziehe(
        tester,
        find.byKey(const Key('geldstueck_50')),
        find.byKey(const Key('kiste_100')),
      );
      expect(
        _vorgelesen(sprache, KosmoTexte.geldstadtTippKiste),
        0,
        reason: 'Vor dem ersten Fehler wurde der Tipp nicht vorgelesen.',
      );
      await falscheKiste();
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      // Kosmo erklärt freundlich (Text + Sprachausgabe), der Hinweis-Sound
      // ist kein Straf-Geräusch.
      expect(
        find.text(KosmoTexte.geldstadtTippKiste),
        findsOneWidget,
        reason: 'Der freundliche Tipp muss in der Sprechblase stehen.',
      );
      expect(
        sprache.hatGesprochen(KosmoTexte.geldstadtTippKiste),
        isTrue,
        reason: 'Der Tipp muss vorgelesen werden – das Kind kann nicht lesen.',
      );
      expect(
        sound.hatGespielt(SoundEffekt.hinweis),
        isTrue,
        reason: 'Der Hinweis-Sound ist freundlich, kein Straf-Geräusch.',
      );

      // Das Stück ist nicht weggesperrt, und am Spielstand hat sich nichts
      // geändert: kein Abzug, keine Strafe.
      expect(
        find.byKey(const Key('geldstueck_50')),
        findsOneWidget,
        reason: 'Nach dem Fehler muss das Stück sofort wieder ziehbar sein.',
      );
      var stand = await GameState.laden(persistenz);
      expect(stand.sterne, 0, reason: 'Fehler dürfen nichts abziehen.');
      expect(stand.xp, 0);
      expect(stand.taschengeldCent, 200);

      // Derselbe Fehler noch einmal: derselbe Tipp – und Kosmo spricht ihn
      // trotzdem wieder.
      await _fehlerWiederholen(
        tester,
        sprache: sprache,
        tipp: KosmoTexte.geldstadtTippKiste,
        wo: 'Münzen sortieren (Zuordnen)',
        fehler: falscheKiste,
      );
      expect(
        find.byKey(const Key('phase_zuordnen')),
        findsOneWidget,
        reason: 'Die Runde steht weiter im Zuordnen.',
      );

      // Sofortige Wiederholung: dasselbe Stück geht jetzt richtig los.
      await ziehe(
        tester,
        find.byKey(const Key('geldstueck_50')),
        find.byKey(const Key('kiste_50')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('geldstueck_50')),
        findsNothing,
        reason: 'Die Wiederholung muss einfach gelingen.',
      );
      await ziehe(
        tester,
        find.byKey(const Key('geldstueck_100')),
        find.byKey(const Key('kiste_100')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(
        tester,
        find.byKey(const Key('geldstueck_500')),
        find.byKey(const Key('kiste_500')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(
        tester,
        find.byKey(const Key('geldstueck_1000')),
        find.byKey(const Key('kiste_1000')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('phase_sortieren')),
        findsOneWidget,
        reason: 'Nach der Zuordnung folgt die Sortier-Phase.',
      );

      // Regal: Die 1-€-Münze zweimal ins linke Fach (dort gehört die 50-ct-
      // Münze hin) – Kosmo erklärt freundlich die Richtung („weiter nach
      // rechts“).
      Future<void> falschesFach() => ziehe(
        tester,
        find.byKey(const Key('geldstueck_100')),
        find.byKey(const Key('fach_0')),
      );
      await falschesFach();
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.text(KosmoTexte.geldstadtTippRechts),
        findsOneWidget,
        reason: 'Der Tipp mit der Richtung steht in der Sprechblase.',
      );
      expect(
        _vorgelesen(sprache, KosmoTexte.geldstadtTippRechts),
        1,
        reason: 'Der erste Fehler im Regal wurde genau einmal vorgelesen.',
      );
      await _fehlerWiederholen(
        tester,
        sprache: sprache,
        tipp: KosmoTexte.geldstadtTippRechts,
        wo: 'Münzen sortieren (Regal)',
        fehler: falschesFach,
      );
      expect(
        find.byKey(const Key('geldstueck_100')),
        findsOneWidget,
        reason: 'Auch im Regal kommt das Stück zurück.',
      );

      // Trotz der Fehler bleibt das Spiel gewinnbar – die Belohnung fällt nur
      // kleiner aus (vier Fehlversuche: ein Stern), nie aus; Fehler kosten
      // keine XP und kein Geld.
      await _geldstadtSortieren(tester);
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason: 'Die Runde ist trotz der Fehler gewinnbar.',
      );
      expect(
        symbol(Symbol.stern),
        findsNWidgets(1),
        reason: 'Vier Fehlversuche: ein gefüllter Stern (eigenes Symbol).',
      );
      expect(
        symbol(Symbol.sternLeer),
        findsNWidgets(2),
        reason: 'Die beiden anderen Sternplätze bleiben als Umriss.',
      );
      stand = await GameState.laden(persistenz);
      expect(
        stand.xp,
        GeldstadtSortieren.belohnungXp,
        reason: 'Fehler kosten keine XP und kein Geld.',
      );
      expect(stand.taschengeldCent, 200 + GeldstadtSortieren.belohnungCent);
    },
  );

  testWidgets(
    'Münzen sortieren: Nochmal startet nach der Belohnung eine neue Runde mit '
    'anderen Stücken, Weiter führt zurück in die Geldstadt – beide Knöpfe sind '
    'treffbar und mindestens 48×48 dp',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      await _appStarten(tester);
      await _charakterUndStart(tester);
      await _minispielOeffnen(tester, _geldstadt);

      await _geldstadtZuordnen(tester);
      await _geldstadtSortieren(tester);
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason: 'Das Ende des Minispiels wird gefeiert.',
      );
      _belohnungsKnoepfePruefen(tester, wo: 'Münzen sortieren');

      // Nochmal beginnt wieder mit dem Zuordnen – mit dem anderen Aufgaben-Set
      // der Stufe 8–9 (Set 2: 10 ct, 2 €, 5 €, 10 €) statt der Stücke der
      // ersten Runde (Set 1: 50 ct, 1 €, 5 €, 10 €).
      final nochmal = find.byKey(const Key('belohnung_nochmal_button'));
      final weiter = find.byKey(const Key('belohnung_weiter_button'));
      await tester.tap(nochmal);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('phase_zuordnen')),
        findsOneWidget,
        reason: 'Nochmal beginnt wieder mit dem Zuordnen.',
      );
      for (final cent in const [10, 200, 500, 1000]) {
        expect(
          find.byKey(Key('geldstueck_$cent')),
          findsOneWidget,
          reason: 'Die zweite Runde bringt neue Geldstücke (Set 2).',
        );
      }
      expect(
        find.byKey(const Key('geldstueck_50')),
        findsNothing,
        reason: 'Die Stücke der ersten Runde sind weg.',
      );
      expect(
        find.byKey(const Key('geldstueck_100')),
        findsNothing,
        reason: 'Auch die 1-€-Münze der ersten Runde ist weg.',
      );

      // Die neue Runde lässt sich ebenfalls komplett durchspielen; Weiter
      // führt zurück in den Ort.
      final stuecke = _zahlenMitPraefix(tester, 'geldstueck');
      for (final cent in stuecke) {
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
        reason: 'Phase 1 der zweiten Runde ist gelöst.',
      );
      for (final (i, cent) in stuecke.indexed) {
        await ziehe(
          tester,
          find.byKey(Key('geldstueck_$cent')),
          find.byKey(Key('fach_$i')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
      }
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason: 'Auch die zweite Runde endet in der Belohnung.',
      );
      await tester.tap(weiter);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('ort_screen_geldstadt')),
        findsOneWidget,
        reason: 'Weiter führt zurück in den Ort.',
      );
      expect(
        find.byKey(_geldstadt.screen),
        findsNothing,
        reason: 'Das Minispiel ist geschlossen.',
      );

      // Und es kann jederzeit wieder gespielt werden.
      await tester.tap(find.byKey(_geldstadt.auswahlKarte));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('phase_zuordnen')),
        findsOneWidget,
        reason: 'Nach der Belohnung darf sofort eine neue Runde starten.',
      );
    },
  );

  // ---- Einkaufen: Spielen, Anleitung, Fehler, Belohnung --------------------

  testWidgets(
    'Einkaufen durchspielen: Ware per Touch wählen, Münzen per Drag-and-drop '
    'auf die Kasse ziehen, zu viel gezahlt – die Schublade öffnet sich und das '
    'Kind holt genau das Wechselgeld zurück; die Anleitung steht in allen drei '
    'Phasen als Bild-Demo neben Kosmo und wird vorgelesen, die Belohnung '
    'erscheint sofort mit Sternen, XP und Taschengeld, ist gesichert und das '
    'Minispiel ist wiederholbar',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await _appStarten(
        tester,
        persistenz: persistenz,
        sound: sound,
        sprache: sprache,
      );
      await _charakterUndStart(tester);
      await _minispielOeffnen(tester, _einkaufen);

      // Phase Ware wählen: drei Waren mit Preisschild (Münz-Reihe + Preis) –
      // das Kind wählt allein über Bilder und Zahlen, ohne zu lesen.
      expect(
        find.byKey(const Key('phase_ware')),
        findsOneWidget,
        reason: 'Das Minispiel beginnt mit der Ware-Auswahl.',
      );
      for (final id in const ['apfel', 'malbuch', 'ball']) {
        expect(
          find.byKey(Key('ware_$id')),
          findsOneWidget,
          reason: 'Die Ware $id muss per Touch wählbar sein.',
        );
        expect(
          find.byKey(Key('preis_$id')),
          findsOneWidget,
          reason: 'Jede Ware braucht ihr Preisschild mit Münz-Reihe.',
        );
      }
      expect(find.text('1,50 €'), findsOneWidget);
      expect(find.text('2,20 €'), findsOneWidget);
      expect(find.text('5,50 €'), findsOneWidget);
      _anleitungPruefen(
        tester,
        sprache,
        KosmoTexte.einkaufsladenWaehlen,
        wo: 'Einkaufen (Ware wählen)',
      );

      // Erste Runde: Das Malbuch (2,20 €) per Touch wählen …
      await tester.tap(find.byKey(const Key('ware_malbuch')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('phase_bezahlen')),
        findsOneWidget,
        reason: 'Nach der Wahl der Ware beginnt das Bezahlen.',
      );
      expect(
        find.byKey(const Key('ware_gewaehlt')),
        findsOneWidget,
        reason: 'Die gewählte Ware bleibt sichtbar.',
      );
      expect(
        find.byKey(const Key('preis_gewaehlt')),
        findsOneWidget,
        reason: 'Das Preisschild der gewählten Ware steht an der Kasse.',
      );
      expect(
        find.text('2,20 €'),
        findsOneWidget,
        reason: 'Der Preis der gewählten Ware steht an der Kasse.',
      );
      for (final cent in const [200, 50, 20]) {
        expect(
          find.byKey(Key('geldstueck_$cent')),
          findsOneWidget,
          reason: 'Die Münze $cent Cent muss ziehbar sein.',
        );
      }
      expect(
        find.text('noch 2,20 €'),
        findsOneWidget,
        reason: 'Der Rest-Zähler zeigt den noch offenen Preis.',
      );
      _anleitungPruefen(
        tester,
        sprache,
        KosmoTexte.einkaufsladenBezahlen,
        wo: 'Einkaufen (Bezahlen)',
      );

      // … und mit Münzen auf die Kasse ziehen: 2 €, dann 20 ct – der Preis ist
      // genau bezahlt (die 50 ct bleiben im Beutel), die Belohnung erscheint
      // sofort.
      await ziehe(
        tester,
        find.byKey(const Key('geldstueck_200')),
        find.byKey(const Key('kasse')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('geldstueck_200')),
        findsNothing,
        reason: 'Die gezogene Münze liegt jetzt auf der Kasse.',
      );
      expect(
        find.text('2,00 €'),
        findsOneWidget,
        reason: 'Das Kassen-Display zeigt die gezahlte Summe.',
      );
      expect(
        find.text('noch 0,20 €'),
        findsOneWidget,
        reason: 'Der Rest-Zähler zählt mit.',
      );
      expect(
        sound.hatGespielt(SoundEffekt.muenze),
        isTrue,
        reason: 'Das Einwerfen klingt wie Münz-Klirren.',
      );
      await ziehe(
        tester,
        find.byKey(const Key('geldstueck_20')),
        find.byKey(const Key('kasse')),
      );
      await tester.pump();
      expect(
        find.descendant(
          of: find.byKey(const Key('kasse_bezahlt')),
          matching: find.text('2,20 €'),
        ),
        findsOneWidget,
        reason: 'Das Kassen-Display zeigt die bezahlte Summe.',
      );
      expect(
        find.text('bezahlt!'),
        findsOneWidget,
        reason: 'Der Rest-Zähler meldet: bezahlt.',
      );
      await _belohnungPruefen(
        tester,
        sound: sound,
        sprache: sprache,
        titel: 'Geschafft!',
        sterne: 3,
        xp: EinkaufsladenBezahlen.belohnungXp,
        geld: EinkaufsladenBezahlen.belohnungCent,
      );
      final stand = await GameState.laden(persistenz);
      expect(
        stand.xp,
        EinkaufsladenBezahlen.belohnungXp,
        reason: 'Die XP der Belohnung sind sofort gesichert.',
      );
      expect(
        stand.taschengeldCent,
        200 + EinkaufsladenBezahlen.belohnungCent,
        reason: 'Startgeld plus die Belohnung – sofort gesichert.',
      );
      expect(stand.sterne, 3, reason: 'Fehlerfrei gekauft: drei Sterne.');

      // Weiter führt zurück in den Einkaufsladen …
      await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('ort_screen_einkaufsladen')),
        findsOneWidget,
        reason: 'Weiter führt zurück in den Einkaufsladen.',
      );
      expect(
        find.byKey(_einkaufen.screen),
        findsNothing,
        reason: 'Das Minispiel ist geschlossen.',
      );

      // … und das Minispiel kann jederzeit wieder gespielt werden.
      await tester.tap(find.byKey(_einkaufen.auswahlKarte));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('phase_ware')),
        findsOneWidget,
        reason: 'Nach der Belohnung darf sofort eine neue Runde starten.',
      );

      // Zweite Runde mit Wechselgeld: Der Ball (5,50 €) mit dem 5-€-Schein und
      // der 2-€-Münze bezahlt – zu viel gezahlt.
      await tester.tap(find.byKey(const Key('ware_ball')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.text('noch 5,50 €'), findsOneWidget);
      await ziehe(
        tester,
        find.byKey(const Key('geldstueck_500')),
        find.byKey(const Key('kasse')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.text('noch 0,50 €'),
        findsOneWidget,
        reason: 'Nach dem 5-€-Schein fehlen noch 50 ct.',
      );
      expect(
        find.byKey(const Key('phase_wechselgeld')),
        findsNothing,
        reason: 'Noch ist nichts zu viel gezahlt – keine Wechselgeld-Phase.',
      );
      await ziehe(
        tester,
        find.byKey(const Key('geldstueck_200')),
        find.byKey(const Key('kasse')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      // Die Wechselgeld-Phase öffnet sich, Kosmo erklärt, was passiert.
      expect(
        find.byKey(const Key('phase_wechselgeld')),
        findsOneWidget,
        reason: 'Zu viel gezahlt: Wechselgeld-Phase.',
      );
      _anleitungPruefen(
        tester,
        sprache,
        KosmoTexte.einkaufsladenWechselgeld,
        wo: 'Einkaufen (Wechselgeld)',
      );

      // Die Schublade hält das Wechselgeld: 1 € und 50 ct ergeben zusammen
      // genau 1,50 € (7,00 € − 5,50 €) – plus eine zu große Ablenk-Münze
      // (2 €).
      expect(find.byKey(const Key('schublade')), findsOneWidget);
      for (final cent in const [200, 100, 50]) {
        expect(
          find.byKey(Key('schublade_$cent')),
          findsOneWidget,
          reason: 'Die Münze $cent Cent liegt in der Schublade.',
        );
      }
      expect(
        find.text('noch 1,50 €'),
        findsOneWidget,
        reason: 'Der Rest-Zähler zeigt das ganze Wechselgeld (2 € − 0,50 €).',
      );

      // Das Kind holt genau den Rest zurück: die 1-€-Münze …
      await ziehe(
        tester,
        find.byKey(const Key('schublade_100')),
        find.byKey(const Key('wechselgeld_fach')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.text('noch 0,50 €'),
        findsOneWidget,
        reason: 'Nach der 1-€-Münze fehlt noch der Rest.',
      );
      expect(
        find.byKey(const Key('schublade_100')),
        findsNothing,
        reason: 'Die genommene Münze ist aus der Schublade weg.',
      );

      // … und die 50 ct – das Wechselgeld ist vollständig und der Kauf
      // schließt sofort ab.
      await ziehe(
        tester,
        find.byKey(const Key('schublade_50')),
        find.byKey(const Key('wechselgeld_fach')),
      );
      await tester.pump();
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason: 'Korrektes Wechselgeld beendet den Einkauf sofort.',
      );
      expect(
        find.text('Geschafft!'),
        findsOneWidget,
        reason: 'Die Belohnung meldet den Erfolg.',
      );
    },
  );

  testWidgets(
    'Einkaufen: Zu große Münze aus der Schublade genommen – Kosmo erklärt den '
    'Fehler freundlich als Text mit Sprachausgabe, spricht denselben Tipp beim '
    'zweiten Fehler noch einmal, die Münze bleibt in der Schublade, nichts '
    'wird abgezogen und der Einkauf bleibt gewinnbar',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await _appStarten(
        tester,
        persistenz: persistenz,
        sound: sound,
        sprache: sprache,
      );
      await _charakterUndStart(tester);
      await _minispielOeffnen(tester, _einkaufen);

      // Ball (5,50 €) mit dem 5-€-Schein und der 2-€-Münze bezahlen →
      // 1,50 € Wechselgeld.
      await tester.tap(find.byKey(const Key('ware_ball')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(
        tester,
        find.byKey(const Key('geldstueck_500')),
        find.byKey(const Key('kasse')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(
        tester,
        find.byKey(const Key('geldstueck_200')),
        find.byKey(const Key('kasse')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('phase_wechselgeld')),
        findsOneWidget,
        reason: 'Zu viel gezahlt – das Kind holt sein Wechselgeld.',
      );

      // Der Fehler: die 2-€-Münze aus der Schublade ist mehr als die 1,50 €
      // Wechselgeld – zweimal hintereinander.
      Future<void> zuVielNehmen() => ziehe(
        tester,
        find.byKey(const Key('schublade_200')),
        find.byKey(const Key('wechselgeld_fach')),
      );
      expect(
        _vorgelesen(sprache, KosmoTexte.einkaufsladenTippZuViel),
        0,
        reason: 'Vor dem ersten Fehler wurde der Tipp nicht vorgelesen.',
      );
      await zuVielNehmen();
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      // Kosmo erklärt freundlich (Text + Sprachausgabe), kein Vorwurf.
      expect(
        find.text(KosmoTexte.einkaufsladenTippZuViel),
        findsOneWidget,
        reason: 'Der freundliche Tipp muss in der Sprechblase stehen.',
      );
      expect(
        sprache.hatGesprochen(KosmoTexte.einkaufsladenTippZuViel),
        isTrue,
        reason: 'Der Tipp muss vorgelesen werden.',
      );
      expect(
        sound.hatGespielt(SoundEffekt.hinweis),
        isTrue,
        reason: 'Der Hinweis-Sound ist freundlich, kein Straf-Geräusch.',
      );

      // Die Münze ist nicht weggesperrt oder verbraucht: Sie bleibt in der
      // Schublade liegen, der Rest-Zähler steht unverändert da …
      expect(
        find.byKey(const Key('schublade_200')),
        findsOneWidget,
        reason: 'Die zu große Münze bleibt einfach in der Schublade.',
      );
      expect(find.text('noch 1,50 €'), findsOneWidget);

      // … und am Spielstand hat sich nichts geändert: kein Abzug, keine Strafe.
      var stand = await GameState.laden(persistenz);
      expect(stand.sterne, 0, reason: 'Fehler dürfen nichts abziehen.');
      expect(stand.xp, 0);
      expect(stand.taschengeldCent, 200);

      // Derselbe Fehler noch einmal: derselbe Tipp, beide Mal gesprochen.
      await _fehlerWiederholen(
        tester,
        sprache: sprache,
        tipp: KosmoTexte.einkaufsladenTippZuViel,
        wo: 'Einkaufen',
        fehler: zuVielNehmen,
      );
      expect(
        find.byKey(const Key('schublade_200')),
        findsOneWidget,
        reason: 'Die abgelehnte Münze liegt weiter in der Schublade.',
      );
      expect(
        find.text('noch 1,50 €'),
        findsOneWidget,
        reason: 'Am Rest-Zähler ändert die Wiederholung nichts.',
      );

      // Sofortige Wiederholung: jetzt die passenden Münzen nehmen.
      await ziehe(
        tester,
        find.byKey(const Key('schublade_100')),
        find.byKey(const Key('wechselgeld_fach')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.text('noch 0,50 €'), findsOneWidget);
      await ziehe(
        tester,
        find.byKey(const Key('schublade_50')),
        find.byKey(const Key('wechselgeld_fach')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      // Trotz Fehler bleibt der Einkauf gewinnbar – die Belohnung fällt nur
      // kleiner aus (zwei Sterne bei zwei Fehlversuchen), nie aus.
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason: 'Der Einkauf ist trotz der Fehler gewinnbar.',
      );
      expect(
        symbol(Symbol.stern),
        findsNWidgets(2),
        reason: 'Zwei Fehlversuche: zwei gefüllte Sterne (eigene Symbole).',
      );
      stand = await GameState.laden(persistenz);
      expect(
        stand.xp,
        EinkaufsladenBezahlen.belohnungXp,
        reason: 'Fehler kosten keine XP und kein Geld.',
      );
      expect(stand.taschengeldCent, 200 + EinkaufsladenBezahlen.belohnungCent);
    },
  );

  testWidgets(
    'Einkaufen: Dieselbe Münze mit zwei Fingern zugleich auf die Kasse '
    'gezogen – unter den Fingern hängt ein Stück und die Kasse zählt genau '
    'eine Zahlung, 5 € bleiben 5 € und nicht 10 €',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      await _appStarten(
        tester,
        persistenz: persistenz,
        sound: sound,
        sprache: FakeSpeechService(),
      );
      await _charakterUndStart(tester);
      await _minispielOeffnen(tester, _einkaufen);

      // Ball für 5,50 € – im Beutel der Runde liegen ein 5-€-Schein, eine
      // 2-€- und eine 1-€-Münze; die Kasse hat noch nichts bekommen.
      await tester.tap(find.byKey(const Key('ware_ball')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('phase_bezahlen')),
        findsOneWidget,
        reason: 'Nach der Wahl der Ware beginnt das Bezahlen.',
      );
      expect(
        find.byKey(const Key('geldstueck_500')),
        findsOneWidget,
        reason: 'Der 5-€-Schein liegt ziehbar im Beutel.',
      );
      expect(
        _kassenDisplay('0,00 €'),
        findsOneWidget,
        reason: 'Das Kassen-Display startet bei null.',
      );
      final klaengeVorher = _muenzKlaenge(sound);

      // Zwei Finger zugleich auf dem 5-€-Schein, beide wandern zur Kasse,
      // über der Kasse lässt der erste Finger los, einen Bild später der
      // zweite.
      await _zieheMitZweiFingern(
        tester,
        von: find.byKey(const Key('geldstueck_500')),
        zu: find.byKey(const Key('kasse')),
        unterwegs: () async {
          expect(
            _ziehAvatar,
            findsOneWidget,
            reason:
                'Unter den zwei Fingern hängt genau ein Stück – der zweite '
                'Finger startet keinen zweiten Zieh-Avatar.',
          );
          expect(
            _kassenDisplay('0,00 €'),
            findsOneWidget,
            reason: 'Während des Zugs hat die Kasse noch nichts bekommen.',
          );
        },
      );

      // Beide Finger haben über der Kasse losgelassen: genau eine Zahlung.
      _eineZahlungPruefen(
        tester,
        sound,
        klaengeVorher: klaengeVorher,
        anzeige: '5,00 €',
        anzeigeDoppelt: '10,00 €',
        stueck: 'geldstueck_500',
      );
      expect(
        find.byKey(const Key('phase_bezahlen')),
        findsOneWidget,
        reason: '5,00 € reichen noch nicht (5,50 €): Die Bezahl-Phase bleibt.',
      );
      expect(
        find.byKey(const Key('geldstueck_200')),
        findsOneWidget,
        reason: 'Die 2-€-Münze bleibt im Beutel.',
      );
      expect(
        find.byKey(const Key('geldstueck_100')),
        findsOneWidget,
        reason: 'Die 1-€-Münze bleibt im Beutel.',
      );

      // Die nächste Münze ebenfalls mit zwei Fingern – der zweite Finger setzt
      // erst auf, während der erste schon zieht, und lässt zuerst los.
      await _zieheMitZweiFingern(
        tester,
        von: find.byKey(const Key('geldstueck_200')),
        zu: find.byKey(const Key('kasse')),
        zweiterWaehrendDesZugs: true,
        zweiterLosZuerst: true,
        unterwegs: () async {
          expect(
            _ziehAvatar,
            findsOneWidget,
            reason:
                'Auch während des Zugs startet der zweite Finger keinen '
                'zweiten Zieh-Avatar.',
          );
        },
      );
      expect(
        find.byKey(const Key('phase_wechselgeld')),
        findsOneWidget,
        reason: '7,00 € für 5,50 €: Die Wechselgeld-Phase öffnet sich.',
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('wechselgeld_rest')),
          matching: find.text('noch 1,50 €'),
        ),
        findsOneWidget,
        reason:
            'Wechselgeld genau 1,50 € – mit einer doppelten 2-€-Zahlung '
            'wären es 3,50 €.',
      );

      // Der Einkauf endet normal in der Belohnung (Wechselgeld 1 € und 50 ct);
      // gesichert ist genau eine.
      await ziehe(
        tester,
        find.byKey(const Key('schublade_100')),
        find.byKey(const Key('wechselgeld_fach')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.descendant(
          of: find.byKey(const Key('wechselgeld_rest')),
          matching: find.text('noch 0,50 €'),
        ),
        findsOneWidget,
        reason: 'Nach der 1-€-Münze fehlt noch der Rest.',
      );
      await ziehe(
        tester,
        find.byKey(const Key('schublade_50')),
        find.byKey(const Key('wechselgeld_fach')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason:
            'Der Einkauf endet nach den Zwei-Finger-Zahlungen in der '
            'Belohnung.',
      );
      expect(
        find.text('Geschafft!'),
        findsOneWidget,
        reason: 'Die Belohnung meldet den Erfolg.',
      );
      final stand = await GameState.laden(persistenz);
      expect(
        stand.xp,
        EinkaufsladenBezahlen.belohnungXp,
        reason: 'Die Belohnung landet genau einmal im Spielstand.',
      );
      expect(
        stand.taschengeldCent,
        200 + EinkaufsladenBezahlen.belohnungCent,
        reason: 'Startgeld plus die Belohnung des Einkaufs.',
      );
      expect(stand.sterne, 3, reason: 'Kein Fehlversuch: drei Sterne.');

      // Nach den Zwei-Finger-Zahlungen lässt sich die nächste Runde ganz
      // normal mit einem Finger spielen.
      await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(_einkaufen.auswahlKarte));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('phase_ware')),
        findsOneWidget,
        reason: 'Eine neue Runde beginnt mit der Ware-Auswahl.',
      );
      await tester.tap(find.byKey(const Key('ware_apfel')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(
        tester,
        find.byKey(const Key('geldstueck_200')),
        find.byKey(const Key('kasse')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('phase_wechselgeld')),
        findsOneWidget,
        reason:
            'Die frische 2-€-Münze ist mit einem Finger ganz normal '
            'ziehbar.',
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('wechselgeld_rest')),
          matching: find.text('noch 0,50 €'),
        ),
        findsOneWidget,
        reason:
            'Wechselgeld genau 0,50 € (2,00 € − 1,50 €) – die Münze zählt '
            'einmal.',
      );
    },
  );

  // ---- Sparabenteuer: Spielen, Anleitung, Fehler, Belohnung ----------------

  testWidgets(
    'Sparabenteuer durchspielen: Münzen per Drag-and-drop ins Sparschwein '
    'geworfen – Füllstand und Sparguthaben wachsen mit jedem Wurf, die '
    'Belohnung erscheint sofort mit Sparziel erreicht und Geschenk, ist '
    'gesichert, und die nächste Runde belohnt erneut',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await _appStarten(
        tester,
        persistenz: persistenz,
        sound: sound,
        sprache: sprache,
      );
      await _charakterUndStart(tester);
      await _minispielOeffnen(tester, _sparabenteuer);
      expect(
        find.byKey(const Key('phase_werfen')),
        findsOneWidget,
        reason: 'Das Minispiel beginnt direkt mit dem Werfen.',
      );

      // Das Schwein der Runde ist leer, das Runden-Ziel (2,80 €) offen; die
      // 5-€-Münze ist die Ablenk-Münze darüber.
      expect(
        find.byKey(const Key('sparschwein_einzahlen')),
        findsOneWidget,
        reason: 'Das Sparschwein muss das Drop-Ziel sein.',
      );
      expect(
        find.text('im Schwein: 0,00 €'),
        findsOneWidget,
        reason: 'Der Füllstand startet bei null.',
      );
      expect(
        find.text('noch 2,80 €'),
        findsOneWidget,
        reason: 'Der Rest-Zähler nennt das Runden-Ziel.',
      );
      expect(
        find.byKey(const Key('geldstueck_500')),
        findsOneWidget,
        reason: 'Die Ablenk-Münze (5 €) liegt mit in der Reihe.',
      );

      // Erster Wurf: die 2-€-Münze mit dem Finger ins Schwein ziehen – das
      // Sparguthaben wächst mit dem Wurf sichtbar.
      await _muenzeWerfen(tester, 200);
      expect(
        find.text('im Schwein: 2,00 €'),
        findsOneWidget,
        reason: 'Das Sparguthaben wächst mit dem Wurf sichtbar.',
      );
      expect(
        find.text('noch 0,80 €'),
        findsOneWidget,
        reason: 'Der Rest-Zähler zählt mit.',
      );
      expect(
        find.byKey(const Key('geldstueck_200')),
        findsNothing,
        reason: 'Die geworfene Münze ist im Schwein, nicht mehr in der Reihe.',
      );
      expect(
        sound.hatGespielt(SoundEffekt.muenze),
        isTrue,
        reason: 'Das Landen im Schwein klingt wie Klirren.',
      );

      // Zweiter und dritter Wurf: 50 ct und 20 ct – der Füllstand wächst
      // weiter.
      await _muenzeWerfen(tester, 50);
      expect(find.text('im Schwein: 2,50 €'), findsOneWidget);
      expect(find.text('noch 0,30 €'), findsOneWidget);
      await _muenzeWerfen(tester, 20);
      expect(find.text('im Schwein: 2,70 €'), findsOneWidget);
      expect(find.text('noch 0,10 €'), findsOneWidget);

      // Letzter Wurf: Die Belohnung erscheint SOFORT mit dem vierten Wurf und
      // feiert das erreichte Runden-Sparziel.
      await ziehe(
        tester,
        find.byKey(const Key('geldstueck_10')),
        find.byKey(const Key('sparschwein_einzahlen')),
      );
      await tester.pump();
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason: 'Die Belohnung erscheint sofort mit dem letzten Wurf.',
      );
      expect(
        find.text('Sparziel erreicht!'),
        findsOneWidget,
        reason: 'Das erreichte Runden-Sparziel wird gefeiert.',
      );
      expect(
        find.byKey(const Key('ziel_erreicht')),
        findsOneWidget,
        reason: 'Das Geschenk-Piktogramm macht den Erfolg ohne Lesen klar.',
      );
      expect(
        sound.hatGespielt(SoundEffekt.erfolg),
        isTrue,
        reason: 'Der Erfolgs-Jingle muss spielen.',
      );
      expect(
        sprache.hatGesprochen(KosmoTexte.sparzielErreicht),
        isTrue,
        reason: 'Kosmo liest das Sparziel-Lob vor.',
      );
      await _belohnungPruefen(
        tester,
        sound: sound,
        sprache: sprache,
        titel: 'Sparziel erreicht!',
        sterne: 3,
        xp: SparAbenteuerWerfen.belohnungXp,
        geld: SparAbenteuerWerfen.belohnungCent,
      );

      // Der Fortschritt steht sofort im gesicherten Spielstand – noch bevor
      // das Kind „Weiter!“ drückt: XP, Sterne, Taschengeld …
      var stand = await GameState.laden(persistenz);
      expect(
        stand.xp,
        SparAbenteuerWerfen.belohnungXp,
        reason: 'Die XP der Belohnung sind sofort gesichert.',
      );
      expect(stand.sterne, 3, reason: 'Fehlerfrei gespart: drei Sterne.');
      expect(
        stand.taschengeldCent,
        200 + SparAbenteuerWerfen.belohnungCent,
        reason: 'Startgeld plus die Belohnung – sofort gesichert.',
      );
      // … und das gesparte Spielgeld der Runde bleibt zusätzlich im echten
      // Sparschwein der Bank.
      expect(
        stand.sparschweinCent,
        SparAbenteuerWerfen.rundenZielCent,
        reason: 'Das Spielgeld der Runde liegt im echten Sparschwein.',
      );

      // Weiter führt zurück in die Bank …
      await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('ort_screen_bank')),
        findsOneWidget,
        reason: 'Weiter führt zurück in die Bank.',
      );
      expect(
        find.byKey(_sparabenteuer.screen),
        findsNothing,
        reason: 'Das Minispiel ist geschlossen.',
      );

      // … und das Minispiel kann jederzeit wieder gespielt werden (neue Runde
      // beginnt wieder beim Werfen, mit leerem Runden-Schwein).
      await tester.tap(find.byKey(_sparabenteuer.auswahlKarte));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('phase_werfen')),
        findsOneWidget,
        reason: 'Nach der Belohnung darf sofort eine neue Runde starten.',
      );
      expect(
        find.text('im Schwein: 0,00 €'),
        findsOneWidget,
        reason: 'Die neue Runde startet mit einem leeren Runden-Schwein.',
      );

      // Die zweite Runde belohnt erneut – der Fortschritt wächst weiter.
      await _sparabenteuerWerfen(tester);
      await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      stand = await GameState.laden(persistenz);
      expect(
        stand.xp,
        2 * SparAbenteuerWerfen.belohnungXp,
        reason: 'Jede abgeschlossene Runde belohnt erneut.',
      );
      expect(
        stand.sparschweinCent,
        2 * SparAbenteuerWerfen.rundenZielCent,
        reason: 'Auch das echte Sparschwein wächst mit jeder Runde.',
      );
    },
  );

  testWidgets(
    'Sparabenteuer: Die Anleitung steht als Bild-Demo neben Kosmo und wird '
    'vorgelesen; eine zu große Münze wird freundlich abgelehnt – Kosmo spricht '
    'denselben Tipp beim zweiten Fehler noch einmal, die Münze bleibt liegen '
    'und nichts wird abgezogen',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await _appStarten(
        tester,
        persistenz: persistenz,
        sound: sound,
        sprache: sprache,
      );
      await _charakterUndStart(tester);
      await _minispielOeffnen(tester, _sparabenteuer);

      // Anleitung ohne Lesekenntnisse: Kosmo spricht (Text + Stimme), daneben
      // steht dieselbe Anleitung als Bild ohne Worte; das Runden-Ziel zeigt
      // ein Geschenk.
      _anleitungPruefen(
        tester,
        sprache,
        KosmoTexte.sparabenteuerAnleitung,
        wo: 'Sparabenteuer',
      );
      expect(
        find.byKey(const Key('sparziel_piktogramm')),
        findsOneWidget,
        reason: 'Das Runden-Ziel zeigt ein Geschenk – ohne zu lesen.',
      );
      expect(find.byKey(const Key('runden_ziel')), findsOneWidget);

      // Der Fehler: Die 5-€-Münze (die Ablenk-Münze der Runde) ist größer als
      // das offene Rundenziel (2,80 €) – sie passt nicht ins Schwein. Zweimal
      // hintereinander.
      Future<void> zuGrossWerfen() => ziehe(
        tester,
        find.byKey(const Key('geldstueck_500')),
        find.byKey(const Key('sparschwein_einzahlen')),
      );
      expect(
        _vorgelesen(sprache, KosmoTexte.sparabenteuerTippZuGross),
        0,
        reason: 'Vor dem ersten Fehler wurde der Tipp nicht vorgelesen.',
      );
      await zuGrossWerfen();
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      // Kosmo erklärt freundlich (Text + Sprachausgabe), kein Vorwurf.
      expect(
        find.text(KosmoTexte.sparabenteuerTippZuGross),
        findsOneWidget,
        reason: 'Der freundliche Tipp muss in der Sprechblase stehen.',
      );
      expect(
        sprache.hatGesprochen(KosmoTexte.sparabenteuerTippZuGross),
        isTrue,
        reason: 'Der Tipp muss vorgelesen werden.',
      );
      expect(
        sound.hatGespielt(SoundEffekt.hinweis),
        isTrue,
        reason: 'Der Hinweis-Sound ist freundlich, kein Straf-Geräusch.',
      );

      // Die Münze ist nicht weggesperrt oder verbraucht: Sie bleibt liegen …
      expect(
        find.byKey(const Key('geldstueck_500')),
        findsOneWidget,
        reason: 'Die abgelehnte Münze bleibt in der Reihe.',
      );
      // … und am Schwein hat sich nichts getan.
      expect(find.text('im Schwein: 0,00 €'), findsOneWidget);
      expect(find.text('noch 2,80 €'), findsOneWidget);

      // Am Spielstand hat sich nichts geändert: kein Abzug, keine Strafe.
      var stand = await GameState.laden(persistenz);
      expect(stand.sterne, 0, reason: 'Fehler dürfen nichts abziehen.');
      expect(stand.xp, 0);
      expect(stand.taschengeldCent, 200);
      expect(stand.sparschweinCent, 0);

      // Derselbe Fehler noch einmal: derselbe Tipp, beide Mal gesprochen.
      await _fehlerWiederholen(
        tester,
        sprache: sprache,
        tipp: KosmoTexte.sparabenteuerTippZuGross,
        wo: 'Sparabenteuer',
        fehler: zuGrossWerfen,
      );
      expect(
        find.byKey(const Key('geldstueck_500')),
        findsOneWidget,
        reason: 'Die abgelehnte Münze liegt weiter in der Reihe.',
      );

      // Sofortige Wiederholung: jetzt die passende 2-€-Münze werfen.
      await _muenzeWerfen(tester, 200);
      expect(
        find.text('im Schwein: 2,00 €'),
        findsOneWidget,
        reason: 'Nach dem Tipp klappt der richtige Wurf sofort.',
      );

      // Die Runde bleibt gewinnbar: die Belohnung fällt nur kleiner aus (zwei
      // Sterne bei zwei Fehlversuchen), nie aus.
      await _muenzeWerfen(tester, 50);
      await _muenzeWerfen(tester, 20);
      await _muenzeWerfen(tester, 10);
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason: 'Die Runde ist trotz der Fehler gewinnbar.',
      );
      expect(
        symbol(Symbol.stern),
        findsNWidgets(2),
        reason: 'Zwei Fehlversuche: zwei gefüllte Sterne (eigene Symbole).',
      );
      stand = await GameState.laden(persistenz);
      expect(
        stand.xp,
        SparAbenteuerWerfen.belohnungXp,
        reason: 'Fehler kosten keine XP und kein Geld.',
      );
      expect(stand.taschengeldCent, 200 + SparAbenteuerWerfen.belohnungCent);
    },
  );

  // ---- Bank: Sparziel-Feier, Einzahlung, Zwei-Finger-Einzahlung ------------

  testWidgets(
    'Bank: Das echte Sparziel wird gefeiert – das Kind erspielt eine Runde, '
    'zahlt sein Taschengeld ein, bis das Schwein voll ist, und die Feier '
    'erscheint sofort mit der letzten Einzahlung',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await _appStarten(
        tester,
        persistenz: persistenz,
        sound: sound,
        sprache: sprache,
      );
      await _charakterUndStart(tester);
      await _bankOeffnen(tester);

      // Eine Sparabenteuer-Runde spielen (mit 8 Jahren: Rundenziel 2,80 €):
      // Sie füllt das echte Schwein (2,80 €) und den Geldsack (2,00 € +
      // 0,30 €) – das echte Sparziel (5,00 €) ist noch nicht erreicht.
      await _rundeSpielen(tester);
      expect(
        find.text('2,80 € / 5,00 €'),
        findsOneWidget,
        reason: 'Die Runde der Bank füllt das echte Sparschwein.',
      );
      var stand = await GameState.laden(persistenz);
      expect(stand.sparschweinCent, SparAbenteuerWerfen.rundenZielCent);
      expect(
        stand.taschengeldCent,
        230,
        reason: 'Startgeld 2,00 € plus eine Belohnung 0,30 €.',
      );
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: '2,80 € von 5,00 €: Das echte Sparziel ist noch nicht erreicht.',
      );

      // Jetzt zahlt das Kind sein Taschengeld aus dem Geldsack ein: 2,00 € …
      await ziehe(
        tester,
        find.byKey(const Key('geldsack_200')),
        find.byKey(const Key('sparschwein_einzahlen')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.text('4,80 € / 5,00 €'),
        findsOneWidget,
        reason: 'Der Kontostand wächst mit jeder Einzahlung.',
      );
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'Kurz vor dem Ziel wird noch nicht gefeiert.',
      );

      // … und die letzte 20 ct – damit ist das Sparziel erreicht und die Feier
      // erscheint SOFORT mit dieser Einzahlung.
      await ziehe(
        tester,
        find.byKey(const Key('geldsack_20')),
        find.byKey(const Key('sparschwein_einzahlen')),
      );
      await tester.pump();
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsOneWidget,
        reason: 'Das Erreichen des Sparziels wird gefeiert.',
      );
      expect(find.text('Dein Sparziel ist erreicht!'), findsOneWidget);
      // Nur die Feier zählen: Das HUD der Bank dahinter zeigt ebenfalls ein
      // „stern“-Symbol.
      expect(
        find.descendant(
          of: find.byKey(const Key('sparziel_feier')),
          matching: symbol(Symbol.stern),
        ),
        findsNWidgets(3),
        reason: 'Die Feier zeigt Sterne (eigene Symbole).',
      );
      expect(
        sound.hatGespielt(SoundEffekt.erfolg),
        isTrue,
        reason: 'Zur Feier spielt der Erfolgs-Jingle.',
      );
      expect(
        sprache.hatGesprochen(KosmoTexte.sparzielErreicht),
        isTrue,
        reason: 'Kosmo spricht das Lob zur Feier.',
      );

      // „Juhu!“ schließt die Feier – die Bank zeigt den vollen Stand gegen
      // das neue, höhere Ziel (Issue „Sparziel bleibt nach der Feier bei
      // 5 €“, AP1): aus 5,00 € bei 5,00 € Ziel wird 10,00 €.
      await tester.tap(find.byKey(const Key('sparziel_feier_weiter')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('sparziel_feier')), findsNothing);
      expect(
        find.text('5,00 € / 10,00 €'),
        findsOneWidget,
        reason:
            'Nach der Feier bleibt der volle Kontostand sichtbar, und das '
            'Ziel liegt darüber (AP1) – nicht mehr „5,00 € / 5,00 €“.',
      );
      stand = await GameState.laden(persistenz);
      expect(stand.sparzielCent, 1000);
      expect(
        stand.sparzielErreicht,
        isFalse,
        reason: 'AP1: Das angehobene Ziel (10,00 €) ist noch nicht erreicht.',
      );
      expect(stand.sparschweinCent, 500);
    },
  );

  testWidgets(
    'Bank: Wird das echte Sparziel in einer Sparabenteuer-Runde erreicht, '
    'feiert die Bank es beim nächsten Betreten – nichts geht verloren',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await _appStarten(
        tester,
        persistenz: persistenz,
        sound: sound,
        sprache: sprache,
      );
      await _charakterUndStart(tester);
      await _bankOeffnen(tester);

      // Eine Runde füllt das echte Schwein auf 2,80 € …
      await _rundeSpielen(tester);
      // … dann 2,00 € aus dem Geldsack einzahlen: 4,80 € – kurz vorm Ziel.
      await ziehe(
        tester,
        find.byKey(const Key('geldsack_200')),
        find.byKey(const Key('sparschwein_einzahlen')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.text('4,80 € / 5,00 €'), findsOneWidget);
      expect(find.byKey(const Key('sparziel_feier')), findsNothing);

      // Eine weitere Runde schiebt das Schwein über das echte Ziel
      // (4,80 € + 2,80 € = 7,60 €) – erreicht AUSSERHALB der Bank.
      await tester.tap(find.byKey(_sparabenteuer.auswahlKarte));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await _sparabenteuerWerfen(tester);
      var stand = await GameState.laden(persistenz);
      expect(
        stand.sparschweinCent,
        760,
        reason: 'Die Runde füllt das echte Sparschwein über das Ziel.',
      );
      expect(stand.sparzielErreicht, isTrue);

      // Die Belohnung der Runde feiert zuerst ungestört …
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason: 'Die Belohnung der Runde steht.',
      );
      await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      // … und schon beim Betreten der Bank wird das echte Sparziel nachgeholt
      // gefeiert: Die Flag im Spielstand entscheidet.
      expect(
        find.byKey(const Key('ort_screen_bank')),
        findsOneWidget,
        reason: 'Weiter führt zurück in die Bank.',
      );
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsOneWidget,
        reason: 'Auch außerhalb der Bank erreichte Sparziele werden gefeiert.',
      );
      expect(find.text('Dein Sparziel ist erreicht!'), findsOneWidget);
      expect(sound.hatGespielt(SoundEffekt.erfolg), isTrue);
      expect(sprache.hatGesprochen(KosmoTexte.sparzielErreicht), isTrue);

      // „Juhu!“ bestätigt die Feier dauerhaft – und hebt das Ziel über den
      // Stand (Issue „Sparziel bleibt nach der Feier bei 5 €“, AP1): aus
      // 7,60 € bei 5,00 € Ziel wird 10,00 €.
      await tester.tap(find.byKey(const Key('sparziel_feier_weiter')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('sparziel_feier')), findsNothing);
      expect(
        find.text('7,60 € / 10,00 €'),
        findsOneWidget,
        reason:
            'Nach der Feier zeigt die Bank den Stand gegen das neue Ziel '
            '(AP1) – nicht mehr „7,60 € / 5,00 €“.',
      );
      stand = await GameState.laden(persistenz);
      expect(stand.sparschweinCent, 760);
      expect(stand.sparzielCent, 1000);
      expect(
        stand.sparzielErreicht,
        isFalse,
        reason: 'AP1: Das angehobene Ziel (10,00 €) ist noch nicht erreicht.',
      );
    },
  );

  testWidgets(
    'Bank: Taschengeld aus dem Geldsack ins Sparschwein gezogen – Kontostand '
    'und Anzeige ändern sich mit dem Drop sofort und bleiben über einen '
    'Ortswechsel hinweg',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      await _appStarten(
        tester,
        persistenz: persistenz,
        sound: sound,
        sprache: FakeSpeechService(),
      );
      await _charakterUndStart(tester);
      await _bankOeffnen(tester);

      // Der Geldsack hält das Start-Taschengeld (2,00 €) als ziehbare Münze.
      expect(find.byKey(const Key('geldsack')), findsOneWidget);
      expect(
        find.byKey(const Key('geldsack_200')),
        findsOneWidget,
        reason: 'Das Taschengeld liegt als Münze im Geldsack bereit.',
      );
      expect(
        find.text('0,00 € / 5,00 €'),
        findsOneWidget,
        reason: 'Das Sparschwein startet leer.',
      );

      // Die 2-€-Münze auf das große Sparschwein ziehen.
      await ziehe(
        tester,
        find.byKey(const Key('geldsack_200')),
        find.byKey(const Key('sparschwein_einzahlen')),
      );
      await tester.pump();

      // Der Kontostand aktualisiert sich mit dem Drop sofort – ohne Umweg.
      expect(
        find.text('2,00 € / 5,00 €'),
        findsOneWidget,
        reason: 'Die Sparziel-Anzeige steht schon im nächsten Frame.',
      );

      // Der Geldsack ist jetzt leer und sagt das freundlich per Bild. Das
      // Klirren der gelandeten Münze gehört zum Wurf dazu.
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('geldsack_leer')),
        findsOneWidget,
        reason: 'Ohne Taschengeld zeigt der Sack, dass gespielt werden muss.',
      );
      expect(
        sound.hatGespielt(SoundEffekt.muenze),
        isTrue,
        reason: 'Das Einwerfen in die Bank klingt wie Münz-Klirren.',
      );

      // Das Geld ist gewandert und sofort gesichert: vom Taschengeld ins
      // Sparschwein.
      final stand = await GameState.laden(persistenz);
      expect(
        stand.taschengeldCent,
        0,
        reason: 'Die eingezahlten 2,00 € sind vom Taschengeld weg.',
      );
      expect(
        stand.sparschweinCent,
        200,
        reason: '… und liegen im Sparschwein.',
      );

      // Ein Ortswechsel und eine Rückkehr ändern nichts am Kontostand.
      await tester.tap(find.byKey(const Key('ort_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await _bankOeffnen(tester);
      expect(
        find.text('2,00 € / 5,00 €'),
        findsOneWidget,
        reason: 'Der eingezahlte Betrag bleibt über den Ortswechsel hinweg.',
      );
    },
  );

  testWidgets(
    'Bank: Dieselbe Münze mit zwei Fingern zugleich ins Sparschwein gezogen – '
    'das echte Taschengeld wandert genau einmal und steht so auch nach einem '
    'Neustart der App',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      final persistenz = InMemoryPersistence();
      // Spielstand mit 4,00 € Taschengeld (zwei 2-€-Münzen) und dem Sparziel
      // 5,00 €: Die zweite Einzahlung derselben Münze würde durchgehen und
      // echtes Geld verschieben.
      final stand0 = GameState(
        persistenz: persistenz,
        taschengeldCent: 400,
        sparschweinCent: 0,
        sparzielCent: 500,
      );
      await stand0.charakterErstellen(const Character());
      final sound = FakeSoundService();
      await _appStarten(
        tester,
        persistenz: persistenz,
        sound: sound,
        sprache: FakeSpeechService(),
      );
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Mit Spielstand startet die App direkt in der Spielwelt.',
      );

      // In der Bank liegen zwei 2-€-Münzen im Geldsack, das Schwein ist leer.
      await _bankOeffnen(tester);
      expect(
        find.byKey(const Key('geldsack_200')),
        findsNWidgets(2),
        reason: 'Zwei 2-€-Münzen liegen im Geldsack.',
      );
      expect(
        find.text('0,00 € / 5,00 €'),
        findsOneWidget,
        reason: 'Der Kontostand startet bei null.',
      );

      // Die vordere 2-€-Münze mit zwei Fingern zugleich ins Sparschwein.
      await _zieheMitZweiFingern(
        tester,
        von: find.byKey(const Key('geldsack_200')).first,
        zu: find.byKey(const Key('sparschwein_einzahlen')),
        unterwegs: () async {
          expect(
            _ziehAvatar,
            findsOneWidget,
            reason: 'Genau ein Stück hängt unter den Fingern.',
          );
        },
      );

      expect(
        find.text('2,00 € / 5,00 €'),
        findsOneWidget,
        reason:
            'Die 2-€-Münze ist genau einmal im Schwein – 2 € bleiben 2 €, '
            'nicht 4 €.',
      );
      expect(
        find.text('4,00 € / 5,00 €'),
        findsNothing,
        reason: 'Keine doppelte Einzahlung.',
      );
      expect(
        find.byKey(const Key('geldsack_200')),
        findsOneWidget,
        reason:
            'Nur die gezogene Münze ist weg; die zweite 2-€-Münze bleibt '
            'im Geldsack.',
      );
      expect(
        find.byKey(const Key('geldsack_leer')),
        findsNothing,
        reason: 'Der Geldsack ist noch nicht leer.',
      );
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: '2,00 € von 5,00 €: Das Sparziel ist noch nicht erreicht.',
      );

      // Gesichert ist genau das: einmal 2,00 € verschoben.
      var gesichert = await GameState.laden(persistenz);
      expect(
        gesichert.taschengeldCent,
        200,
        reason: 'Das Taschengeld gibt die Münze genau einmal her.',
      );
      expect(
        gesichert.sparschweinCent,
        200,
        reason: 'Das Sparschwein bekommt die Münze genau einmal.',
      );

      // Neustart der App: Das Kind öffnet sie wieder und geht in die Bank.
      await _appStarten(
        tester,
        persistenz: persistenz,
        sound: sound,
        sprache: FakeSpeechService(),
        sitzung: 1,
      );
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Nach dem Neustart landet das Kind in der Spielwelt.',
      );
      await _bankOeffnen(tester);
      expect(
        find.text('2,00 € / 5,00 €'),
        findsOneWidget,
        reason:
            'Nach dem Neustart steht genau die eine Einzahlung im '
            'Schwein – nicht 4,00 €.',
      );
      expect(
        find.byKey(const Key('geldsack_200')),
        findsOneWidget,
        reason: 'Nach dem Neustart liegt genau eine 2-€-Münze im Geldsack.',
      );
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'Das Sparziel (5,00 €) ist noch nicht erreicht.',
      );
      gesichert = await GameState.laden(persistenz);
      expect(
        gesichert.taschengeldCent,
        200,
        reason: 'Nach dem Neustart: Taschengeld um genau eine Münze weniger.',
      );
      expect(
        gesichert.sparschweinCent,
        200,
        reason: 'Nach dem Neustart: genau eine Münze im Schwein.',
      );
    },
  );

  // ---- Garderobe: Kosmo wiederholt denselben Tipp --------------------------

  testWidgets(
    'Garderobe: Dasselbe gesperrte Teil zweimal angetippt – Kosmo spricht den '
    'Hinweis beide Mal',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      final sprache = FakeSpeechService();
      await _appStarten(tester, sprache: sprache);
      await _charakterUndStart(tester);

      // Das Kind öffnet über den Knopf an seiner Figur die Garderobe.
      await tester.tap(find.byKey(const Key('charakter_ankleiden_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('ankleide_screen')),
        findsOneWidget,
        reason: 'Der Knopf an der Figur öffnet die Garderobe.',
      );

      // Der Fehler: Der Zauberhut ist noch gesperrt – zweimal angetippt.
      Future<void> gesperrtTippen() async {
        await tester.tap(find.byKey(const Key('outfit_karte_hut')));
      }

      expect(
        _vorgelesen(sprache, KosmoTexte.outfitGesperrt),
        0,
        reason: 'Vor dem ersten Fehler wurde der Hinweis nicht vorgelesen.',
      );
      await gesperrtTippen();
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await _fehlerWiederholen(
        tester,
        sprache: sprache,
        tipp: KosmoTexte.outfitGesperrt,
        wo: 'Garderobe',
        fehler: gesperrtTippen,
      );
    },
  );
}

// ---------------------------------------------------------------------------
// Die drei Minispiele der Prüfung
// ---------------------------------------------------------------------------

/// Ein Phasen-Schritt einer Runde: der Key der Phase, die interaktiven
/// Elemente, die in ihr stehen müssen (außer Zurück-Kreis und Sprechblase,
/// die jeder Minispiel-Screen trägt), und das Spielen des Schritts – es
/// führt in die nächste Phase bzw. bis zur Belohnung.
typedef Schritt = ({
  String phase,
  List<String> elemente,
  Future<void> Function(WidgetTester tester) spielen,
});

/// Ein Minispiel der Prüfung: Name, Ort, Weg durch die App (Auswahl-Karte im
/// Ort, Screen-Key) und Kosmos Hinweise (Vorlesetexte) der ersten Phase sowie
/// nach dem ersten Schritt der Runde.
typedef Spiel = ({
  String name,
  String ortId,
  Key auswahlKarte,
  Key screen,
  String anleitung,
  String anleitungDanach,
  List<Schritt> schritte,
});

/// Alle Minispiele der Registry mit ihrem Weg durch der App und den Phasen
/// ihrer Runde.
const List<Spiel> _spiele = [_geldstadt, _einkaufen, _sparabenteuer];

const Spiel _geldstadt = (
  name: 'Münzen sortieren',
  ortId: 'geldstadt',
  auswahlKarte: Key('spiel_karte_geldstadt_sortieren'),
  screen: Key('spiel_screen_geldstadt_sortieren'),
  anleitung: KosmoTexte.geldstadtZuordnen,
  anleitungDanach: KosmoTexte.geldstadtSortieren,
  schritte: [
    (
      phase: 'phase_zuordnen',
      elemente: [
        'geldstueck_50',
        'geldstueck_100',
        'geldstueck_500',
        'geldstueck_1000',
        'kiste_50',
        'kiste_100',
        'kiste_500',
        'kiste_1000',
      ],
      spielen: _geldstadtZuordnen,
    ),
    (
      phase: 'phase_sortieren',
      elemente: [
        'fach_0',
        'fach_1',
        'fach_2',
        'fach_3',
        'geldstueck_50',
        'geldstueck_100',
        'geldstueck_500',
        'geldstueck_1000',
      ],
      spielen: _geldstadtSortieren,
    ),
  ],
);

const Spiel _einkaufen = (
  name: 'Einkaufen',
  ortId: 'einkaufsladen',
  auswahlKarte: Key('spiel_karte_einkaufsladen_bezahlen'),
  screen: Key('spiel_screen_einkaufsladen_bezahlen'),
  anleitung: KosmoTexte.einkaufsladenWaehlen,
  anleitungDanach: KosmoTexte.einkaufsladenBezahlen,
  schritte: [
    (
      phase: 'phase_ware',
      elemente: ['ware_apfel', 'ware_malbuch', 'ware_ball'],
      spielen: _einkaufsladenWareWaehlen,
    ),
    (
      phase: 'phase_bezahlen',
      elemente: [
        'kasse',
        'geldstueck_500',
        'geldstueck_200',
        'geldstueck_100',
      ],
      spielen: _einkaufsladenBezahlen,
    ),
    (
      phase: 'phase_wechselgeld',
      elemente: [
        'wechselgeld_fach',
        'schublade_200',
        'schublade_100',
        'schublade_50',
      ],
      spielen: _einkaufsladenWechselgeld,
    ),
  ],
);

const Spiel _sparabenteuer = (
  name: 'Sparabenteuer',
  ortId: 'bank',
  auswahlKarte: Key('bank_minigame_karte'),
  screen: Key('spiel_screen_sparabenteuer_werfen'),
  anleitung: KosmoTexte.sparabenteuerAnleitung,
  anleitungDanach: KosmoTexte.sparabenteuerAnleitung,
  schritte: [
    (
      phase: 'phase_werfen',
      elemente: [
        'sparschwein_einzahlen',
        'geldstueck_500',
        'geldstueck_200',
        'geldstueck_50',
        'geldstueck_20',
        'geldstueck_10',
      ],
      spielen: _sparabenteuerWerfen,
    ),
  ],
);

// ---------------------------------------------------------------------------
// Runden-Schritte: so spielt das Kind die Runde des Minispiels
// ---------------------------------------------------------------------------

/// Münzen sortieren, Phase Zuordnen: jedes Stück (Set 1 der Stufe 8–9: 50 ct,
/// 1 €, 5 €, 10 €) in die Kiste mit der gleichen Zahl.
Future<void> _geldstadtZuordnen(WidgetTester tester) async {
  for (final cent in const [50, 100, 500, 1000]) {
    await ziehe(
      tester,
      find.byKey(Key('geldstueck_$cent')),
      find.byKey(Key('kiste_$cent')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }
}

/// Münzen sortieren, Phase Sortieren: aufsteigend ins Regal.
Future<void> _geldstadtSortieren(WidgetTester tester) async {
  for (final (i, cent) in const [50, 100, 500, 1000].indexed) {
    await ziehe(
      tester,
      find.byKey(Key('geldstueck_$cent')),
      find.byKey(Key('fach_$i')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }
}

/// Einkaufen, Phase Ware wählen: den Ball (5,50 € in der Stufe 8–9) antippen
/// – im Beutel der Runde liegen ein 5-€-Schein, eine 2-€- und eine 1-€-Münze.
Future<void> _einkaufsladenWareWaehlen(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('ware_ball')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

/// Einkaufen, Phase Bezahlen: den 5-€-Schein und die 2-€-Münze auf die Kasse
/// ziehen – 7,00 € für 5,50 €: Die Wechselgeld-Phase öffnet sich.
Future<void> _einkaufsladenBezahlen(WidgetTester tester) async {
  for (final cent in const [500, 200]) {
    await ziehe(
      tester,
      find.byKey(Key('geldstueck_$cent')),
      find.byKey(const Key('kasse')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }
}

/// Einkaufen, Phase Wechselgeld: genau 1,50 € (1 € und 50 ct) aus der Schublade
/// holen (die 2-€-Münze darin ist die zu große Ablenk-Münze).
Future<void> _einkaufsladenWechselgeld(WidgetTester tester) async {
  for (final cent in const [100, 50]) {
    await ziehe(
      tester,
      find.byKey(Key('schublade_$cent')),
      find.byKey(const Key('wechselgeld_fach')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }
}

/// Sparabenteuer: eine Runde (2 € + 50 + 20 + 10 ct = 2,80 €, Stufe 8–9) ins
/// Sparschwein werfen.
Future<void> _sparabenteuerWerfen(WidgetTester tester) async {
  for (final cent in const [200, 50, 20, 10]) {
    await _muenzeWerfen(tester, cent);
  }
}

/// Wirft eine Runden-Münze per Drag-and-drop ins Schwein des Minispiels.
Future<void> _muenzeWerfen(WidgetTester tester, int cent) async {
  await ziehe(
    tester,
    find.byKey(Key('geldstueck_$cent')),
    find.byKey(const Key('sparschwein_einzahlen')),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

/// Spielt eine komplette Sparabenteuer-Runde und kehrt über „Weiter!“ in die
/// Bank zurück.
Future<void> _rundeSpielen(WidgetTester tester) async {
  await tester.tap(find.byKey(_sparabenteuer.auswahlKarte));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(_sparabenteuer.screen),
    findsOneWidget,
    reason: 'Die Startkarte muss das Minispiel öffnen.',
  );
  await _sparabenteuerWerfen(tester);
  expect(
    find.byKey(const Key('belohnung')),
    findsOneWidget,
    reason: 'Eine vollständige Runde endet in der Belohnung.',
  );
  await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('ort_screen_bank')),
    findsOneWidget,
    reason: 'Weiter führt zurück in die Bank.',
  );
}

// ---------------------------------------------------------------------------
// Weg durch die App
// ---------------------------------------------------------------------------

/// Startet die App wie ein Kind sie öffnet – mit Fakes, die jede
/// Sprachausgabe und jeden Soundeffekt protokollieren. Eine neue [sitzung]
/// wirkt wie ein Neustart der App (der Spielstand wird neu geladen).
Future<void> _appStarten(
  WidgetTester tester, {
  InMemoryPersistence? persistenz,
  FakeSoundService? sound,
  FakeSpeechService? sprache,
  int sitzung = 0,
}) async {
  await tester.pumpWidget(
    MuenzRaketeApp(
      sound: sound ?? FakeSoundService(),
      sprache: sprache ?? FakeSpeechService(),
      persistenz: persistenz ?? InMemoryPersistence(),
      sitzung: sitzung,
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

/// Erster Start ohne Spielstand: das Kind gestaltet kurz den Charakter per
/// Touch (eine Frisur, eine Haarfarbe – immer dieselben Taps, damit der
/// Zustand deterministisch ist), drückt den Raketen-Button und sagt Kosmo
/// sein Alter – standardmäßig 8 (Stufe 8–9, die mittlere Stufe: siehe
/// Dateikopf).
Future<void> _charakterUndStart(WidgetTester tester, {int alter = 8}) async {
  expect(
    find.byKey(const Key('charakter_vorschau')),
    findsOneWidget,
    reason: 'Ohne Spielstand beginnt die App in der Charaktererstellung.',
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

/// Öffnet das Minispiel [spiel] wie ein Kind: die Kachel des Orts in der
/// Spielwelt, dann die Startkarte des Minispiels – wie ein Kind, das nicht
/// liest: großes Piktogramm, großer Play-Pfeil.
Future<void> _minispielOeffnen(WidgetTester tester, Spiel spiel) async {
  await tester.tap(find.byKey(Key('ort_karte_${spiel.ortId}')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(Key('ort_screen_${spiel.ortId}')),
    findsOneWidget,
    reason: 'Die Kachel muss den Ort „${spiel.ortId}“ öffnen.',
  );
  await tester.tap(find.byKey(spiel.auswahlKarte));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(spiel.screen),
    findsOneWidget,
    reason: 'Die Startkarte muss das Minispiel öffnen.',
  );
}

/// Öffnet die Bank – dort wartet das große Sparschwein.
Future<void> _bankOeffnen(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('ort_karte_bank')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('ort_screen_bank')),
    findsOneWidget,
    reason: 'Die Bank muss per Touch erreichbar sein.',
  );
  expect(
    find.byKey(const Key('sparschwein')),
    findsOneWidget,
    reason: 'In der Bank steht das große Sparschwein.',
  );
}

// ---------------------------------------------------------------------------
// Kosmo mit mehrzeiligem Hinweis
// ---------------------------------------------------------------------------

/// Kosmo mit mehrzeiligem Hinweis im Minispiel [spiel] in der Prüfgröße
/// [groesse] (Issue „Kosmo-Texte überlappen interaktive Elemente und blockieren
/// Minispiele“, AP2):
///
/// 1. **Der Fall ist erreicht:** Der Hinweis steht auf mehreren Zeilen in
///    Kosmos Blase und ist länger, als die Blase zeigt; vorgelesen wird der
///    vollständige Text der Phase.
/// 2. **Kosmo verdeckt nichts:** Figur, Blase und Fläche schneiden kein
///    interaktives Element und nicht das Spielfeld, jeder Tipp trifft, alles
///    ist mindestens 48×48 dp, nichts ragt vom Bildschirm, kein Overflow
///    ([pruefeCompanionFrei]).
/// 3. **Das Kind spielt wirklich:** Die Blase antippen (Vorlesen), die Runde
///    bis zur Belohnung spielen, dort „Weiter“ antippen, wieder ins Spiel
///    gehen und den Zurück-Kreis tippen. Jede Aktion muss eintreten – kein
///    Tipp geht an Kosmo verloren; auch die Knöpfe der Belohnung sind frei.
Future<void> _kosmoImMinispielPruefen(
  WidgetTester tester,
  Spiel spiel,
  Pruefgroesse groesse,
) async {
  alsAufloesung(tester, groesse.groesse);
  final wo = 'Minispiel „${spiel.name}“ (${groesse.name})';
  final feld = find.byKey(const Key('spiel_feld'));
  final sprache = FakeSpeechService();
  final waechter = LayoutWaechter();
  addTearDown(waechter.stoppen);

  // Der Weg des Kindes wie in `minigameMitKosmoTextOeffnen` (App mit
  // mehrzeiligem Kosmo-Text, Charakter erstellen, Kachel, Auswahl-Karte) –
  // nur das Alter gibt diese Suite selbst vor (8 Jahre, Dateikopf).
  await appMitKosmoTextStarten(tester, sprache: sprache);
  await _charakterUndStart(tester);
  await tester.tap(find.byKey(Key('ort_karte_${spiel.ortId}')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await tester.tap(find.byKey(spiel.auswahlKarte));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(spiel.screen),
    findsOneWidget,
    reason: '$wo: Die Auswahl-Karte muss das Minispiel öffnen.',
  );

  // 1. Der Fall aus dem Issue ist wirklich erreicht.
  expect(
    zeilenZahl(_hinweis(tester)),
    greaterThanOrEqualTo(2),
    reason:
        '$wo: Der lange Hinweis steht auf mehreren Zeilen in Kosmos Blase – '
        'der Fall „mehrzeiliger Kosmo-Text“ ist erreicht.',
  );
  expect(
    _hinweis(tester).didExceedMaxLines,
    isTrue,
    reason:
        '$wo: Der 300-Zeichen-Text ist länger als die Blase zeigt – die Blase '
        'ist begrenzt und wächst nicht mit dem Text.',
  );
  expect(
    sprache.aufrufe,
    contains(spiel.anleitung),
    reason:
        '$wo: Kosmo liest beim Eintritt die Anleitung der ersten Phase vor – '
        'den vollen Quelltext, nicht die gekürzte Anzeige.',
  );

  // 2. Kosmo und Sprechblase verdecken kein interaktives Element.
  pruefeCompanionFrei(tester, wo: wo, spielfeld: feld);

  // Der Tipp auf die Blase trifft Kosmo (Vorlesen wiederholen), nicht das
  // Spielfeld: Die Runde bleibt unberührt.
  var aufrufeVorher = sprache.aufrufe.length;
  await tester.tap(find.byKey(const Key('companion_sprechblase')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    sprache.aufrufe.length,
    greaterThan(aufrufeVorher),
    reason: '$wo: Der Tipp auf die Blase wiederholt das Vorlesen.',
  );
  expect(
    sprache.aufrufe.last,
    spiel.anleitung,
    reason:
        '$wo: Vorgelesen wird der vollständige Hinweis der Phase – nicht die '
        'gekürzte Anzeige.',
  );
  expect(
    find.byKey(const Key('belohnung')),
    findsNothing,
    reason: '$wo: Der Tipp auf die Blase hat kein Spiel-Element ausgelöst.',
  );

  // 3. Das Kind spielt: Der erste Schritt der Runde trifft das Spiel – die
  // Züge auf dem Spielfeld kommen an, die nächste Phase steht.
  final schritte = spiel.schritte;
  await schritte.first.spielen(tester);
  var ersterPhasenwechsel = true;
  for (final schritt in schritte.skip(1)) {
    expect(
      find.byKey(Key(schritt.phase)),
      findsOneWidget,
      reason:
          '$wo: Die Züge auf dem Spielfeld sind angekommen – die Phase '
          '„${schritt.phase}“ steht.',
    );
    expect(
      zeilenZahl(_hinweis(tester)),
      greaterThanOrEqualTo(2),
      reason:
          '$wo: Kosmo zeigt auch nach dem Phasenwechsel den mehrzeiligen '
          'Hinweis.',
    );
    pruefeCompanionFrei(tester, wo: wo, spielfeld: feld);

    // Nach dem ersten Phasenwechsel: Der Tipp auf die Blase liest jetzt den
    // Hinweis der neuen Phase vor – den Quelltext, nicht die gekürzte
    // Anzeige.
    if (ersterPhasenwechsel) {
      ersterPhasenwechsel = false;
      aufrufeVorher = sprache.aufrufe.length;
      await tester.tap(find.byKey(const Key('companion_sprechblase')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        sprache.aufrufe.length,
        greaterThan(aufrufeVorher),
        reason: '$wo: Der Tipp auf die Blase wiederholt das Vorlesen.',
      );
      expect(
        sprache.aufrufe.last,
        spiel.anleitungDanach,
        reason:
            '$wo: Vorgelesen wird der vollständige Hinweis der aktuellen '
            'Phase (hier: ${spiel.anleitungDanach}).',
      );
    }
    await schritt.spielen(tester);
  }

  // Die Runde ist abgeschlossen → Belohnung. Ihre Knöpfe sind frei, treffbar
  // und mindestens 48×48 dp – auch neben dem mehrzeiligen Kosmo-Text.
  expect(
    find.byKey(const Key('belohnung')),
    findsOneWidget,
    reason: '$wo: Die vollständige Runde endet in der Belohnung.',
  );
  _belohnungsKnoepfePruefen(tester, wo: wo);
  final kosmoRechtecke = _kosmoRechtecke(tester);
  for (final schluessel in const [
    'belohnung_nochmal_button',
    'belohnung_weiter_button',
  ]) {
    final rechteck = tester.getRect(find.byKey(Key(schluessel)));
    for (final kosmo in kosmoRechtecke) {
      expect(
        ueberlappen(rechteck, kosmo),
        isFalse,
        reason:
            '$wo: Kosmo ($kosmo) überlappt den Knopf „$schluessel“ '
            '($rechteck) der Belohnung nicht.',
      );
    }
  }
  await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(Key('ort_screen_${spiel.ortId}')),
    findsOneWidget,
    reason: '$wo: „Weiter“ in der Belohnung führt zurück in den Ort.',
  );

  // Wieder ins Spiel, dann der Zurück-Kreis: zurück in den Ort.
  await tester.tap(find.byKey(spiel.auswahlKarte));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(spiel.screen),
    findsOneWidget,
    reason: '$wo: Die Auswahl-Karte öffnet das Minispiel erneut.',
  );
  expect(
    find.byKey(const Key('belohnung')),
    findsNothing,
    reason: '$wo: Der erneute Eintritt beginnt mit einer frischen Runde.',
  );
  await tester.tap(find.byKey(const Key('spiel_zurueck_button')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(Key('ort_screen_${spiel.ortId}')),
    findsOneWidget,
    reason:
        '$wo: Der Zurück-Kreis ist trotz mehrzeiligem Hinweis antippbar und '
        'führt zurück in den Ort – der Tipp trifft ihn, nicht Kosmo.',
  );

  // Während des ganzen Ablaufs im Minispiel darf kein Overflow auftreten.
  waechter.pruefen();
}

/// Der gezeigte Hinweis in Kosmos Blase.
RenderParagraph _hinweis(WidgetTester tester) =>
    tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byKey(const Key('companion_text')),
        matching: find.byType(RichText),
      ),
    );

/// Die Rechtecke, die Kosmo auf dem Bildschirm belegt: Leiste, Sprechblase,
/// reservierte Fläche und – in der Belohnung – Kosmos Figur des Overlays.
/// Nur eindeutig getroffene Schlüssel zählen.
List<Rect> _kosmoRechtecke(WidgetTester tester) {
  final rechtecke = <Rect>[];
  for (final schluessel in const [
    'companion',
    'companion_sprechblase',
    'companion_flaeche',
  ]) {
    final finder = find.byKey(Key(schluessel));
    if (finder.evaluate().length == 1) rechtecke.add(tester.getRect(finder));
  }
  for (final element in find.byKey(const Key('belohnung_kosmo')).evaluate()) {
    rechtecke.add(
      tester.getRect(find.byElementPredicate((e) => identical(e, element))),
    );
  }
  return rechtecke;
}

// ---------------------------------------------------------------------------
// UI-Prüfung, Overflow & SafeArea
// ---------------------------------------------------------------------------

/// Harte Layout-Regeln der Minispiele (UI-Überholung, Kriterien 6 und 7) in
/// der Prüfgröße [groesse], mit simulierten Status- und Navigationsleisten
/// (SafeArea): In jeder Phase der Runde ist jedes interaktive Element
/// sichtbar, unverdeckt (Hit-Test) und mindestens 48×48 dp, paarweise keine
/// Überschneidung (generisch über alle interaktiven Elemente des Baums, auch
/// Zieh-Objekte und Ablage-Zonen), kein Overflow (auch in der Belohnung), und
/// Systemleisten bleiben frei.
Future<void> _uiPruefungDurchfuehren(
  WidgetTester tester,
  Spiel spiel,
  Pruefgroesse groesse,
) async {
  alsAufloesung(tester, groesse.groesse);
  mitSystemleisten(tester);
  final wo = '${spiel.name} (${groesse.name})';
  await _appStarten(tester);
  await _charakterUndStart(tester);
  await tester.tap(find.byKey(Key('ort_karte_${spiel.ortId}')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));

  // Der Wächter läuft erst für das Minispiel (Charaktererstellung, Spielwelt
  // und Ort sind eigene Screens, nicht Teil dieser Prüfung).
  final waechter = LayoutWaechter();
  addTearDown(waechter.stoppen);
  await tester.tap(find.byKey(spiel.auswahlKarte));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(spiel.screen),
    findsOneWidget,
    reason: 'Die Auswahl-Karte muss das Minispiel öffnen ($wo).',
  );

  for (final schritt in spiel.schritte) {
    expect(
      find.byKey(Key(schritt.phase)),
      findsOneWidget,
      reason: '$wo: Die Phase „${schritt.phase}“ steht.',
    );
    // Die Elemente, die die Spezifikation je Phase verlangt – die generische
    // Prüfung darf keines davon übersehen.
    for (final schluessel in [
      'spiel_zurueck_button',
      'companion_sprechblase',
      ...schritt.elemente,
    ]) {
      expect(
        find.byKey(Key(schluessel)),
        findsOneWidget,
        reason: '$wo: Das Minispiel muss „$schluessel“ zeigen.',
      );
    }
    pruefeBedienbarkeit(tester);
    pruefeKeineUeberlappung(tester);
    pruefeSafeAreaEingehalten(tester);
    await schritt.spielen(tester);
  }

  // Auch der Ergebnis-Screen muss ohne Overflow in die Systemleisten laufen;
  // seine Knöpfe sind treffbar und mindestens 48×48 dp.
  expect(
    find.byKey(const Key('belohnung')),
    findsOneWidget,
    reason: '$wo: Die Runde endet in der Belohnung.',
  );
  _belohnungsKnoepfePruefen(tester, wo: wo);
  pruefeSafeAreaEingehalten(tester);

  expect(
    tester.takeException(),
    isNull,
    reason: '$wo: Beim Durchspielen darf keine Layout-Exception fliegen.',
  );
  waechter.pruefen();
}

/// Die Knöpfe „Nochmal“ und „Weiter“ der Belohnung: sichtbar, an ihrer Mitte
/// treffbar, hart mindestens 48×48 dp (Entwurfs-Ziel 56 dp hoch) und nicht
/// überlappend. (Unter dem modalen Feier-Overlay ist der Rest des Bildschirms
/// bewusst blockiert – geprüft werden die Overlay-Knöpfe.)
void _belohnungsKnoepfePruefen(WidgetTester tester, {required String wo}) {
  final knoepfe = {
    'Nochmal': find.byKey(const Key('belohnung_nochmal_button')),
    'Weiter': find.byKey(const Key('belohnung_weiter_button')),
  };
  for (final eintrag in knoepfe.entries) {
    expect(
      eintrag.value,
      findsOneWidget,
      reason:
          '$wo: Die Belohnung zeigt '
          '„${eintrag.key}“.',
    );
    expect(
      eintrag.value.hitTestable(),
      findsOneWidget,
      reason:
          '$wo: „${eintrag.key}“ muss sichtbar und an seiner Mitte '
          'treffbar sein.',
    );
    final box = tester.renderObject<RenderBox>(eintrag.value);
    expect(
      box.size.width,
      greaterThanOrEqualTo(touchMinimum),
      reason: '$wo: „${eintrag.key}“ ist zu schmal.',
    );
    expect(
      box.size.height,
      greaterThanOrEqualTo(touchMinimum),
      reason: '$wo: „${eintrag.key}“ ist zu klein.',
    );
  }
  final schnitt = tester
      .getRect(knoepfe['Nochmal']!)
      .intersect(tester.getRect(knoepfe['Weiter']!));
  expect(
    schnitt.isEmpty ||
        (schnitt.width <= toleranz || schnitt.height <= toleranz),
    isTrue,
    reason: '$wo: „Nochmal“ und „Weiter“ dürfen sich nicht überlappen.',
  );
}

// ---------------------------------------------------------------------------
// Stand der Vergleichsbilder (Golden-Ablauf)
// ---------------------------------------------------------------------------

/// Die Auswahl-Karte im Ort Geldstadt (UI-Überholung, Kriterium 6) und der
/// Stand des Vergleichsbilds des Orts (Kriterium 8) in der Prüfgröße
/// [groesse]: Die Karte ist sichtbar, treffbar, mindestens 48 dp breit und 96
/// dp hoch und führt ins Minispiel; Kosmo sitzt in seiner reservierten Fläche
/// (Querformat: Seitenpalte links neben der Szene) und überdeckt weder die
/// Szene noch die Startkarte, und nichts ragt über den Bildschirm.
Future<void> _auswahlKartePruefen(
  WidgetTester tester,
  Pruefgroesse groesse,
) async {
  alsAufloesung(tester, groesse.groesse);
  final wo = 'Auswahl-Karte im Ort Geldstadt (${groesse.name})';
  await _appStarten(tester);
  await _charakterUndStart(tester);
  await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('ort_screen_geldstadt')),
    findsOneWidget,
    reason: 'Die Geldstadt-Kachel öffnet den Ort ($wo).',
  );

  final waechter = LayoutWaechter();
  addTearDown(waechter.stoppen);
  await pumpeFuerGolden(tester);
  waechter.pruefen();

  // Die Auswahl-Karte ist der Einstieg ins Minispiel (Entwurf: Kartenliste
  // der Minispiele im Ort, mindestens 96 dp hoch).
  final karte = find.byKey(const Key('spiel_karte_geldstadt_sortieren'));
  expect(karte, findsOneWidget);
  expect(
    karte.hitTestable(),
    findsOneWidget,
    reason:
        '$wo: Die Auswahl-Karte muss sichtbar und an ihrer Mitte treffbar '
        'sein.',
  );
  final box = tester.renderObject<RenderBox>(karte);
  expect(
    box.size.width,
    greaterThanOrEqualTo(touchMinimum),
    reason: '$wo: Die Auswahl-Karte ist zu schmal.',
  );
  expect(
    box.size.height,
    greaterThanOrEqualTo(96),
    reason: '$wo: Auswahl-Karten sind laut Entwurf mindestens 96 dp hoch.',
  );

  // Der Stand der Baseline (Issue „Kosmo überlappt interaktive Elemente“,
  // AP1): Kosmo liegt im Ort in einer reservierten Fläche und überdeckt weder
  // die Szene noch die Startkarte.
  final kosmo = tester.getRect(find.byKey(const Key('companion')));
  final kartenRect = tester.getRect(karte);
  final szene = tester.getRect(
    find.byWidgetPredicate(
      (w) =>
          w is Image &&
          w.image is AssetImage &&
          (w.image as AssetImage).assetName == 'assets/images/stadt.png',
    ),
  );
  final bild = bildschirm(tester);
  expect(
    [
      if (ueberlappen(kosmo, kartenRect))
        'Kosmo $kosmo überlappt die Startkarte $kartenRect.',
      if (ueberlappen(kosmo, szene)) 'Kosmo $kosmo überlappt die Szene $szene.',
      if (ueberlappen(kartenRect, szene))
        'Die Startkarte $kartenRect überlappt die Szene $szene.',
      if (!liegtIn(kosmo, bild))
        'Kosmo ragt über den Bildschirm hinaus: $kosmo.',
    ],
    isEmpty,
    reason:
        '$wo: Kosmo sitzt in seiner reservierten Fläche außerhalb von '
        'Szene und Startkarte.',
  );

  // Der pixelweise Vergleich des Orts liegt einmal in
  // `test/ui/goldens_test.dart`. Und die Karte führt hinein.
  await tester.tap(karte);
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(_geldstadt.screen),
    findsOneWidget,
    reason: '$wo: Ein Tipp auf die Auswahl-Karte öffnet das Minispiel.',
  );
}

/// Der Stand des Vergleichsbilds von „Münzen sortieren“ (UI-Überholung 2,
/// Teil 2, AP8 – Kriterium 15; Kriterium 8 der UI-Überholung) in der
/// Prüfgröße [groesse]: Die Kisten stehen gleich groß in einer Reihe mit
/// gleichen Abständen (Set 1 der Stufe 8–9: 50 ct, 1 €, 5 €, 10 €), sichtbar
/// und erreichbar, und Kosmos Fläche liegt frei vom Spielfeld.
Future<void> _kistenImGoldenAblaufPruefen(
  WidgetTester tester,
  Pruefgroesse groesse,
) async {
  alsAufloesung(tester, groesse.groesse);
  await _appStarten(tester);
  await _charakterUndStart(tester);
  await _minispielOeffnen(tester, _geldstadt);

  final waechter = LayoutWaechter();
  await pumpeFuerGolden(tester);
  waechter.pruefen();

  final kisten = messeZiele(tester, 'kiste', name: 'Kisten');
  expect(kisten.boxen.map((b) => b.schluessel).toSet(), {
    'kiste_50',
    'kiste_100',
    'kiste_500',
    'kiste_1000',
  }, reason: 'Set 1 (8 Jahre): die Kisten für 50 ct, 1 €, 5 € und 10 €.');
  final befunde = [
    ..._kosmoFlaecheBefunde(tester),
    ...zielBefunde(kisten, mindestAbstandZwischen: mindestAbstand),
    ...zielSichtbarkeit(tester, kisten),
  ];
  expect(
    befunde,
    isEmpty,
    reason:
        'Münzen sortieren (${groesse.name}), Kriterien 15 und AP2: '
        '${befunde.join(' ')}',
  );

  // Der pixelweise Vergleich des Minispiels liegt einmal in
  // `test/ui/goldens_test.dart`.
  expect(
    find.byKey(_geldstadt.screen),
    findsOneWidget,
    reason: 'Das Minispiel „Münzen sortieren“ steht (${groesse.name}).',
  );
}

/// Der Stand des Vergleichsbilds von „Einkaufen“ (UI-Überholung, Kriterium 8)
/// in der Prüfgröße [groesse]: Kosmo liegt in seiner reservierten Fläche
/// außerhalb des Spielfelds – sonst würde eine alte Baseline die Fußzeile
/// neben der Demo segnen.
Future<void> _kosmoFlaecheImGoldenAblaufPruefen(
  WidgetTester tester,
  Spiel spiel,
  Pruefgroesse groesse,
) async {
  alsAufloesung(tester, groesse.groesse);
  await _appStarten(tester);
  await _charakterUndStart(tester);
  await _minispielOeffnen(tester, spiel);

  final waechter = LayoutWaechter();
  await pumpeFuerGolden(tester);
  waechter.pruefen();

  final befunde = _kosmoFlaecheBefunde(tester);
  expect(
    befunde,
    isEmpty,
    reason: '${spiel.name} (${groesse.name}), AP2: ${befunde.join(' ')}',
  );

  // Der pixelweise Vergleich des Minispiels liegt einmal in
  // `test/ui/goldens_test.dart`.
  expect(
    find.byKey(spiel.screen),
    findsOneWidget,
    reason: 'Das Minispiel „${spiel.name}“ steht (${groesse.name}).',
  );
}

/// Der Stand des Vergleichsbilds von „Sparabenteuer“ (UI-Überholung 2, Teil
/// 2, AP9 – Kriterien 3 und 4; Kriterium 8 der UI-Überholung) in der
/// Prüfgröße [groesse]: Der Rest-Betrag der Sparziel-Karte („noch 2,80 €“ –
/// das Rundenziel der Stufe 8–9) steht vollständig da (eine Zeile, nicht
/// abgekürzt), wird vom Fortschrittsbalken nicht überdeckt und trägt den
/// Textstil des Kartennamens „Sparziel“ – eine alte Baseline mit dem kaum
/// lesbaren lilanen Betrag würde so nicht mehr segnen.
Future<void> _restBetragImGoldenAblaufPruefen(
  WidgetTester tester,
  Pruefgroesse groesse,
) async {
  alsAufloesung(tester, groesse.groesse);
  await _appStarten(tester);
  await _charakterUndStart(tester);
  await _minispielOeffnen(tester, _sparabenteuer);

  final waechter = LayoutWaechter();
  await pumpeFuerGolden(tester);
  waechter.pruefen();

  final rest = find.byKey(const Key('sparziel_rest'));
  expect(rest, findsOneWidget, reason: 'Die Sparziel-Karte zeigt den Rest.');
  expect(textVon(tester, rest), 'noch 2,80 €');
  final restAbsatz = _absatzUnter(tester, rest);
  expect(
    restAbsatz.didExceedMaxLines,
    isFalse,
    reason: 'Kriterium 3: Der Rest-Betrag ist nicht abgekürzt.',
  );
  expect(
    zeilenZahl(restAbsatz),
    1,
    reason: 'Der Rest-Betrag steht in einer Zeile.',
  );
  final balken = find.descendant(
    of: find.byKey(const Key('runden_ziel')),
    matching: find.byType(ClipRRect),
  );
  expect(balken, findsOneWidget, reason: 'Die Karte trägt den Balken.');
  expect(
    ueberlappen(tester.getRect(balken), tester.getRect(rest)),
    isFalse,
    reason: 'Kriterium 4: Der Fortschrittsbalken überdeckt den Rest-Betrag.',
  );
  final kartenName = _absatzUnter(tester, find.text('Sparziel'));
  expect(
    restAbsatz.text.style?.color,
    kartenName.text.style?.color,
    reason: 'Der Rest-Betrag steht so hell wie der Kartenname (AP9).',
  );
  expect(
    restAbsatz.text.style?.fontSize,
    kartenName.text.style?.fontSize,
    reason: 'Der Rest-Betrag ist so groß wie der Kartenname (AP9).',
  );

  // Der pixelweise Vergleich des Minispiels liegt einmal in
  // `test/ui/goldens_test.dart`.
  expect(
    find.byKey(_sparabenteuer.screen),
    findsOneWidget,
    reason: 'Das Minispiel „Sparabenteuer“ steht (${groesse.name}).',
  );
}

/// Befunde gegen den AP2-Stand (Issue „Kosmo überlappt interaktive
/// Elemente“): Kosmos reservierte Fläche liegt links neben dem Spielfeld und
/// überlappt es nicht, und Kosmos Leiste und Sprechblase liegen vollständig
/// in ihr.
List<String> _kosmoFlaecheBefunde(WidgetTester tester) {
  final flaeche = find.byKey(const Key('companion_flaeche'));
  final feld = find.byKey(const Key('spiel_feld'));
  if (flaeche.evaluate().length != 1 || feld.evaluate().length != 1) {
    return [
      'Die Kosmo-Fläche (${flaeche.evaluate().length}×) oder das Spielfeld '
          '(${feld.evaluate().length}×) fehlt – der MinigameRahmen reserviert '
          'Kosmo keine Fläche.',
    ];
  }
  final f = tester.getRect(flaeche);
  final s = tester.getRect(feld);
  return [
    if (ueberlappen(f, s)) 'Kosmos Fläche $f überlappt das Spielfeld $s.',
    if (f.right > s.left + toleranz)
      'Kosmos Fläche $f liegt nicht links neben dem Spielfeld $s.',
    if (!liegtIn(tester.getRect(find.byKey(const Key('companion'))), f))
      'Kosmos Leiste ragt aus der reservierten Fläche $f.',
    if (!liegtIn(
      tester.getRect(find.byKey(const Key('companion_sprechblase'))),
      f,
    ))
      'Kosmos Sprechblase ragt aus der reservierten Fläche $f.',
  ];
}

/// Der erste gebaute Absatz (Text) unter [finder].
RenderParagraph _absatzUnter(WidgetTester tester, Finder finder) =>
    tester.renderObject<RenderParagraph>(
      find.descendant(of: finder, matching: find.byType(RichText)).first,
    );

// ---------------------------------------------------------------------------
// Anleitung, Fehler und Belohnung
// ---------------------------------------------------------------------------

/// Die Anleitung ohne Lesekenntnisse: Kosmo ist da, der [text] steht in seiner
/// Blase und wird vorgelesen, das Lautsprecher-Symbol zeigt das Vorlesen an,
/// und daneben steht dieselbe Anleitung als Bild-Demo.
void _anleitungPruefen(
  WidgetTester tester,
  FakeSpeechService sprache,
  String text, {
  required String wo,
}) {
  expect(
    find.byKey(const Key('companion')),
    findsOneWidget,
    reason: '$wo: Kosmo muss auch im Minispiel dabei sein.',
  );
  expect(
    find.text(text),
    findsOneWidget,
    reason: '$wo: Die Anleitung muss als Text in der Blase stehen.',
  );
  expect(
    sprache.hatGesprochen(text),
    isTrue,
    reason:
        '$wo: Die Anleitung muss vorgelesen werden, sonst versteht sie '
        'ein Kind ohne Lesekenntnisse nicht.',
  );
  expect(
    find.byKey(const Key('companion_vorlesen')),
    findsOneWidget,
    reason: '$wo: Das Lautsprecher-Symbol zeigt das Vorlesen an.',
  );
  expect(
    find.byKey(const Key('anleitung_demo')),
    findsOneWidget,
    reason:
        '$wo: Neben dem Text braucht es die Anleitung als '
        'Piktogramm-Demo.',
  );
}

/// Wie oft hat die Sprachausgabe [text] bisher vorgelesen?
int _vorgelesen(FakeSpeechService sprache, String text) =>
    sprache.aufrufe.where((t) => t == text).length;

/// Der Text, der gerade in Kosmos Sprechblase steht.
String _blasenText(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('companion_text'))).data!;

/// Der zweite Fehlversuch – derselbe Fehler wie eben, mit Pause dazwischen:
/// Kosmo hat den ersten Tipp zu Ende gesprochen, das Kind macht den Fehler
/// gleich noch einmal. Danach muss der Tipp zum zweiten Mal vorgelesen worden
/// sein, und es ist derselbe Satz geblieben (Issue „Spielstand sicher
/// speichern …“, AP10, AK21).
Future<void> _fehlerWiederholen(
  WidgetTester tester, {
  required FakeSpeechService sprache,
  required String tipp,
  required String wo,
  required Future<void> Function() fehler,
}) async {
  expect(
    _blasenText(tester),
    tipp,
    reason:
        '$wo: Nach dem ersten Fehler steht der Tipp in Kosmos Blase – '
        'der Fall „derselbe Tipp noch einmal“ ist erreicht.',
  );
  expect(
    _vorgelesen(sprache, tipp),
    1,
    reason: '$wo: Der erste Fehler wurde genau einmal vorgelesen.',
  );

  await fehler();
  await tester.pumpAndSettle(const Duration(milliseconds: 400));

  expect(
    _blasenText(tester),
    tipp,
    reason:
        '$wo: Auch nach dem zweiten Fehler steht derselbe Tipp in der '
        'Blase – Kosmo muss ihn dennoch wieder sprechen.',
  );
  expect(
    _vorgelesen(sprache, tipp),
    2,
    reason:
        '$wo: Macht das Kind denselben Fehler zweimal hintereinander, '
        'spricht Kosmo den Tipp beide Mal – vorgelesen wurde er aber nur '
        '${_vorgelesen(sprache, tipp)} Mal.',
  );
}

/// Die Belohnung direkt nach dem letzten Zug (noch ohne Abwarten der
/// Animation): Sie steht sofort, Jingle und Kosmos Lob-Stimme spielen, die
/// XP- und Geldzähler zählen hoch (erst null, am Ende die volle Belohnung),
/// und es zeigen sich [sterne] gefüllte Sterne. [titel] ist der Titel der
/// Feier („Geschafft!“ bzw. „Sparziel erreicht!“).
Future<void> _belohnungPruefen(
  WidgetTester tester, {
  required FakeSoundService sound,
  required FakeSpeechService sprache,
  required String titel,
  required int sterne,
  required int xp,
  required int geld,
}) async {
  expect(
    find.byKey(const Key('belohnung')),
    findsOneWidget,
    reason: 'Die Belohnung erscheint sofort mit dem letzten Zug.',
  );
  expect(
    find.text(titel),
    findsOneWidget,
    reason: 'Die Belohnung meldet den Erfolg mit ihrem Titel.',
  );
  expect(
    sound.hatGespielt(SoundEffekt.erfolg),
    isTrue,
    reason: 'Der Erfolgs-Jingle muss spielen.',
  );
  expect(
    sprache.hatGesprochen(KosmoTexte.belohnung) ||
        sprache.hatGesprochen(KosmoTexte.sparzielErreicht),
    isTrue,
    reason: 'Kosmos Lob-Stimme muss spielen.',
  );

  // Die Zähler zählen hoch (Animation): kurz nach dem Start stehen sie noch
  // bei null …
  await tester.pump(const Duration(milliseconds: 500));
  expect(
    find.text('+0 XP'),
    findsOneWidget,
    reason: 'XP- und Geldzähler müssen hochzählen, nicht einfach dastehen.',
  );
  expect(find.text('+0,00 €'), findsOneWidget);
  // … und am Ende zeigen sie die volle Belohnung.
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(find.text('+$xp XP'), findsOneWidget);
  expect(
    find.text('+${Geld.anzeigen(geld)}'),
    findsOneWidget,
    reason: 'Am Ende zeigen die Zähler die volle Belohnung an Taschengeld.',
  );
  expect(
    symbol(Symbol.stern),
    findsNWidgets(sterne),
    reason: 'Die Belohnung zeigt $sterne gefüllte Sterne (eigene Symbole).',
  );
}

/// Die Zahlen hinter den Bildschirm-Keys `<praefix>_<zahl>` (z. B.
/// `geldstueck_10`, `kiste_200`), aufsteigend – gelesen vom Bildschirm, damit
/// der Ablauf nicht vom Aufgaben-Set der Runde abhängt.
List<int> _zahlenMitPraefix(WidgetTester tester, String praefix) {
  final werte = <int>{};
  for (final element in find.byWidgetPredicate((w) {
    final schluessel = w.key;
    return schluessel is ValueKey<String> &&
        schluessel.value.startsWith('${praefix}_');
  }).evaluate()) {
    final teil = (element.widget.key as ValueKey<String>).value.substring(
      praefix.length + 1,
    );
    final zahl = int.tryParse(teil);
    if (zahl != null) werte.add(zahl);
  }
  return werte.toList()..sort();
}

// ---------------------------------------------------------------------------
// Eine Münze nur mit einem Finger ziehen
// ---------------------------------------------------------------------------

/// Der Zieh-Avatar einer Münze: das vergrößerte Stück (96 dp), das unter dem
/// Finger hängt – ruhende Münzen im Beutel sind 84 dp groß.
final Finder _ziehAvatar = find.byWidgetPredicate(
  (w) => w is GeldStueckWidget && w.groesse == 96,
);

/// Zieht das Stück [von] mit zwei Fingern zugleich auf das Ziel [zu]: Jeder
/// Finger setzt in der Mitte des Stücks auf; ein Finger bewegt sich erst ein
/// kleines Stück über die Erkennungsschwelle, dann bis zum Ziel. Mit
/// [zweiterWaehrendDesZugs] setzt der zweite Finger erst auf, während der
/// erste schon bis zum Ziel zieht. [unterwegs] läuft, nachdem beide Finger
/// über dem Ziel liegen. Löst [zweiterLosZuerst], hebt der nicht ziehende
/// Finger zuerst ab, sonst der ziehende – zwischen den beiden ein Bild, wie
/// auf dem Tablet.
Future<void> _zieheMitZweiFingern(
  WidgetTester tester, {
  required Finder von,
  required Finder zu,
  bool zweiterWaehrendDesZugs = false,
  bool zweiterLosZuerst = false,
  Future<void> Function()? unterwegs,
}) async {
  final start = tester.getCenter(von);
  final ziel = tester.getCenter(zu);
  Future<void> wandern(TestGesture finger) async {
    await finger.moveBy(const Offset(24, 24));
    await finger.moveTo(ziel);
  }

  final finger1 = await tester.startGesture(start, pointer: 1);
  if (zweiterWaehrendDesZugs) {
    await wandern(finger1);
    await tester.pump();
  }
  final finger2 = await tester.startGesture(start, pointer: 2);
  await wandern(finger1);
  await tester.pump();
  await wandern(finger2);
  await tester.pump();
  await unterwegs?.call();

  final zuerst = zweiterLosZuerst ? finger2 : finger1;
  final danach = zweiterLosZuerst ? finger1 : finger2;
  await zuerst.up();
  await tester.pump();
  await danach.up();
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

/// Wie oft der Münz-Klang gespielt wurde – einmal je gezählter Zahlung.
int _muenzKlaenge(FakeSoundService sound) =>
    sound.abgespielt.where((e) => e == SoundEffekt.muenze).length;

/// Das Display der Kasse mit dem Text [text] – die Summe der gezählten
/// Zahlungen (steht nur, solange die Bezahl-Phase offen ist).
Finder _kassenDisplay(String text) => find.descendant(
  of: find.byKey(const Key('kasse_bezahlt')),
  matching: find.text(text),
);

/// Nach der Zwei-Finger-Zahlung: Die Kasse zeigt genau [anzeige] (nicht
/// [anzeigeDoppelt]), der Rest-Zähler 0,50 €, die Bezahl-Phase steht noch, das
/// gezogene Stück [stueck] liegt nur noch in der Kasse und es gab genau einen
/// Münz-Klang.
void _eineZahlungPruefen(
  WidgetTester tester,
  FakeSoundService sound, {
  required int klaengeVorher,
  required String anzeige,
  required String anzeigeDoppelt,
  required String stueck,
}) {
  expect(
    _kassenDisplay(anzeige),
    findsOneWidget,
    reason:
        'Die Kasse zählt das Stück genau einmal – $anzeige bleiben $anzeige, '
        'nicht $anzeigeDoppelt.',
  );
  expect(
    _kassenDisplay(anzeigeDoppelt),
    findsNothing,
    reason: 'Keine doppelte Zahlung im Kassen-Display.',
  );
  expect(
    find.descendant(
      of: find.byKey(const Key('kasse_rest')),
      matching: find.text('noch 0,50 €'),
    ),
    findsOneWidget,
    reason: 'Rest-Zähler: 5,50 € Preis minus $anzeige gezahlt.',
  );
  expect(
    find.byKey(const Key('phase_wechselgeld')),
    findsNothing,
    reason:
        'Eine doppelte Zahlung ($anzeigeDoppelt) hätte sofort die '
        'Wechselgeld-Phase geöffnet.',
  );
  expect(
    find.byKey(Key(stueck)),
    findsNothing,
    reason: 'Das Stück liegt einmal in der Kasse, nicht mehr im Beutel.',
  );
  expect(
    _muenzKlaenge(sound),
    klaengeVorher + 1,
    reason: 'Ein Münz-Klang für genau eine Zahlung.',
  );
}
