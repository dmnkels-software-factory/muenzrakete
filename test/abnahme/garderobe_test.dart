import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/outfit.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/character_view.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';

import '../helfer/alters_abfrage.dart';
import '../helfer/pruefgroessen.dart';
import 'ui_kit.dart';

/// Regressionssuite Garderobe (Issue „Testsuite verschlanken“, AP5).
///
/// Die Abnahmetests der Garderobe liegen seit AP5 in genau dieser einen Datei.
/// Sie fasst vier frühere Dateien mit zusammen 25 Tests zusammen (welcher
/// frühere Test worauf zeigt, steht in `test/REGRESSION.md`):
/// `ap8_fortschritt_level_outfit_test` (Prototyp AP8, AK27–AK30: HUD,
/// Level-Aufstieg, Outfit-Freischaltung und Anlegen),
/// `ui_ap3_charakter_test` (UI-Überholung, Kriterien 9 und 10: UI-Prüfung,
/// Overflow & SafeArea und Durchspielen),
/// `ui_ap3_charakter_golden_test` (UI-Überholung, Kriterium 11: Garderobe im
/// Golden-Ablauf ohne Fortschritt) und
/// `ui2t2_ap7_garderobe_kopf_test` (UI-Überholung 2, Teil 2, AP7 – Kriterien
/// 10, 11 und 12: ein Kopf-Teil, gesperrt bleibt gesperrt, alter Spielstand
/// mit mehreren Kopf-Teilen, Kopfzeile ohne Kleiderbügel-Feld und Abstände).
///
/// Eine weitere Garderoben-Funktion aus einer früheren Datei eines anderen
/// Bereichs liegt bereits in deren Suite und wird hier nicht wiederholt:
/// „Garderobe: Dasselbe gesperrte Teil zweimal angetippt – Kosmo spricht den
/// Hinweis beide Mal“ (`kosmo_ap10_wiederholter_tipp_test.dart`) steht in
/// `minispiele_test.dart` (AP3). Umgekehrt liegen HUD-Anzeige (AK27) und
/// Level-Aufstieg (AK28) aus `ap8_fortschritt_level_outfit_test.dart` mit im
/// Durchspiel-Test dieser Suite, weil ihre Datei mit AP5 entfernt ist.
///
/// Jede aktuelle Funktion hat hier genau einen Regressionstest; ein Test darf
/// mehrere Funktionen in einem Ablauf prüfen. Entfallen sind drei Arten von
/// Tests: solche im Hochformat (sechs Tests in den beiden älteren UI-Dateien –
/// die App läuft seit AP7 des Issues „Spielstand sicher speichern, …“ fest im
/// Querformat), Doppelte (zwölf Geldstadt-Runden über fünf Durchläufe auf
/// einen gemeinsamen Durchlauf mit drei Runden verdichtet; UI-Prüfung und
/// Overflow & SafeArea je Prüfgröße zusammengelegt) und die nebenbei gemachten
/// Bildschirmfotos (kein Prüfkriterium; die Golden-Vergleiche der Garderobe
/// liegen seit AP1/AP6 in `test/ui/goldens_test.dart` und
/// `test/langsam/goldens_langsam_test.dart`).
///
/// Geprüft wird nur im Querformat, in den beiden Prüfgrößen der Zielgeräte
/// (1280×800 und 1920×1200 dp aus `test/helfer/pruefgroessen.dart`). Gemessen
/// wird an den sichtbaren Rechtecken, Texten und Fakes der echten App mit dem
/// Kit dieser Abnahme (`ui_kit.dart`).
///
/// Funktion → Testname (jede Zeile nennt genau einen Test dieser Datei):
///
/// - Fortschritt, Level-Aufstieg und Garderobe durchspielen (AP8 AK27–AK30 und UI-Überholung AK9): HUD zeigt Sterne, Level, XP und Geld von Anfang an und nach jeder Runde sofort, gesperrte Teile erklärt Kosmo freundlich mit Sprachausgabe und Hinweis-Sound ohne Kauf oder Abzug, die Kappe schaltet sich über sechs Sterne frei, nach drei Runden (120 XP) wird Level 2 mit Rakete, Fanfare und Kosmo-Lob gefeiert und der Zauberhut ist frei, der Zauberhut lässt sich anziehen (sofort in Vorschau, Spielwelt und Spielstand sichtbar, bedienbar ohne Überlappung) und wieder ausziehen, der Haus-Button führt zurück in die Spielwelt → „Fortschritt, Level-Aufstieg und Garderobe durchspielen auf 1280×800: HUD zeigt Sterne, Level, XP und Geld sofort nach jeder Runde, gesperrte Teile erklärt Kosmo freundlich, Kappe ab sechs Sternen und Zauberhut ab Level 2 mit Feier frei, Hut anziehen, in der Spielwelt tragen und wieder ausziehen“
/// - Garderobe besteht die UI-Prüfung (UI-Überholung AK9) und Overflow & SafeArea (AK10), kleine Prüfgröße: alle erwarteten Elemente vorhanden, Teile ohne Fortschritt gesperrt mit Bedingung (Level 2), jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, Outfit-Kacheln mindestens 64×64 dp, Figur links neben dem Kachel-Panel, keine Überschneidung, kein Overflow beim Scrollen, Systemleisten frei → „Garderobe auf 1280×800 besteht die UI-Prüfung: jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, Outfit-Kacheln mindestens 64×64 dp, Figur links neben dem Panel, keine Überschneidung, kein Overflow beim Scrollen, Systemleisten frei“
/// - Garderobe besteht die UI-Prüfung (UI-Überholung AK9) und Overflow & SafeArea (AK10), große Prüfgröße: alle erwarteten Elemente vorhanden, Teile ohne Fortschritt gesperrt mit Bedingung (Level 2), jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, Outfit-Kacheln mindestens 64×64 dp, Figur links neben dem Kachel-Panel, keine Überschneidung, kein Overflow beim Scrollen, Systemleisten frei → „Garderobe auf 1920×1200 besteht die UI-Prüfung: jedes interaktive Element sichtbar, unverdeckt und mindestens 48×48 dp, Outfit-Kacheln mindestens 64×64 dp, Figur links neben dem Panel, keine Überschneidung, kein Overflow beim Scrollen, Systemleisten frei“
/// - Garderobe im Golden-Ablauf ohne Fortschritt (UI-Überholung AK11), kleine Prüfgröße: Auswahl-Karte mit der Kopf-Reihe (Ohne, Zauberhut, Kappe, Sternbrille), Ohne aktiv und alle drei Teile gesperrt, kein Overflow nach fester Animationsphase → „Garderobe im Golden-Ablauf auf 1280×800 ohne Fortschritt: Auswahl-Karte mit Kopf-Reihe, Ohne aktiv und alle drei Teile gesperrt, kein Overflow nach fester Animationsphase“
/// - Garderobe im Golden-Ablauf ohne Fortschritt (UI-Überholung AK11), große Prüfgröße: Auswahl-Karte mit der Kopf-Reihe (Ohne, Zauberhut, Kappe, Sternbrille), Ohne aktiv und alle drei Teile gesperrt, kein Overflow nach fester Animationsphase → „Garderobe im Golden-Ablauf auf 1920×1200 ohne Fortschritt: Auswahl-Karte mit Kopf-Reihe, Ohne aktiv und alle drei Teile gesperrt, kein Overflow nach fester Animationsphase“
/// - Ein Kopf-Teil in der Reihe Kopf (UI-Überholung 2 Teil 2, AK10), kleine Prüfgröße: Zauberhut anziehen, Kappe ersetzt den Hut, Sternbrille ersetzt die Kappe, Ohne zieht alles ab – nach jedem Tipp ist genau eine Auswahl aktiv (inklusive Screenreader-Semantik), die Vorschau und der Spielstand tragen höchstens ein Teil, bedienbar ohne Überlappung, sichtbar in der Spielwelt und nach Neustart → „Ein Kopf-Teil in der Garderobe auf 1280×800: Zauberhut, Kappe, Sternbrille und Ohne lösen einander ab, immer höchstens ein Teil aktiv und gesichert – auch in der Spielwelt und nach Neustart“
/// - Ein Kopf-Teil in der Reihe Kopf (UI-Überholung 2 Teil 2, AK10), große Prüfgröße: Zauberhut anziehen, Kappe ersetzt den Hut, Sternbrille ersetzt die Kappe, Ohne zieht alles ab – nach jedem Tipp ist genau eine Auswahl aktiv (inklusive Screenreader-Semantik), die Vorschau und der Spielstand tragen höchstens ein Teil, bedienbar ohne Überlappung, sichtbar in der Spielwelt und nach Neustart → „Ein Kopf-Teil in der Garderobe auf 1920×1200: Zauberhut, Kappe, Sternbrille und Ohne lösen einander ab, immer höchstens ein Teil aktiv und gesichert – auch in der Spielwelt und nach Neustart“
/// - Gesperrte Kopf-Teile bleiben gesperrt (UI-Überholung 2 Teil 2, AK10), kleine Prüfgröße: ohne Fortschritt erklärt Kosmo jeden Tipp und nichts wird angezogen oder abgezogen; mit Zauberhut (Level 2) und gesperrter Kappe oder Sternbrille bleibt der Zauberhut sitzen und im Spielstand → „Gesperrt bleibt gesperrt in der Garderobe auf 1280×800: ohne Fortschritt zieht kein Tipp etwas an, mit Zauberhut und gesperrter Kappe oder Sternbrille bleibt der Zauberhut sitzen“
/// - Gesperrte Kopf-Teile bleiben gesperrt (UI-Überholung 2 Teil 2, AK10), große Prüfgröße: ohne Fortschritt erklärt Kosmo jeden Tipp und nichts wird angezogen oder abgezogen; mit Zauberhut (Level 2) und gesperrter Kappe oder Sternbrille bleibt der Zauberhut sitzen und im Spielstand → „Gesperrt bleibt gesperrt in der Garderobe auf 1920×1200: ohne Fortschritt zieht kein Tipp etwas an, mit Zauberhut und gesperrter Kappe oder Sternbrille bleibt der Zauberhut sitzen“
/// - Alter Spielstand mit mehreren Kopf-Teilen (UI-Überholung 2 Teil 2, AK11), kleine Prüfgröße: ein Spielstand mit Hut, Kappe und Sternbrille wird beim Laden dauerhaft auf das zuletzt angezogene Teil reduziert (geprüft in zwei Reihenfolgen, auch nach Neustart), danach ersetzt eine neue Wahl das Teil normal → „Alter Spielstand mit mehreren Kopf-Teilen auf 1280×800: beim Laden bleibt dauerhaft nur das zuletzt angezogene Teil, auch nach Neustart und in anderer Reihenfolge“
/// - Alter Spielstand mit mehreren Kopf-Teilen (UI-Überholung 2 Teil 2, AK11), große Prüfgröße: ein Spielstand mit Hut, Kappe und Sternbrille wird beim Laden dauerhaft auf das zuletzt angezogene Teil reduziert (geprüft in zwei Reihenfolgen, auch nach Neustart), danach ersetzt eine neue Wahl das Teil normal → „Alter Spielstand mit mehreren Kopf-Teilen auf 1920×1200: beim Laden bleibt dauerhaft nur das zuletzt angezogene Teil, auch nach Neustart und in anderer Reihenfolge“
/// - Kopfzeile ohne Kleiderbügel-Feld und Abstände der Garderobe (UI-Überholung 2 Teil 2, AK12), kleine Prüfgröße: Home-Knopf und ungekürzter Titel Deine Garderobe in der Kopfzeile ohne halbtransparentes Kleiderbügel-Feld, Vorschau und Auswahl-Karte nebeneinander auf gleicher Höhe mit mindestens 12 dp Abstand, alle vier Kacheln der Kopf-Reihe ohne Scrollen vollständig im Bild und mindestens 48×48 dp, bedienbar ohne Überlappung und Overflow → „Kopfzeile und Abstände der Garderobe auf 1280×800: Home-Knopf und Titel ohne Kleiderbügel-Feld, Vorschau und Kopf-Reihe nebeneinander mit mindestens 12 dp Abstand, alle vier Kacheln ohne Scrollen im Bild“
/// - Kopfzeile ohne Kleiderbügel-Feld und Abstände der Garderobe (UI-Überholung 2 Teil 2, AK12), große Prüfgröße: Home-Knopf und ungekürzter Titel Deine Garderobe in der Kopfzeile ohne halbtransparentes Kleiderbügel-Feld, Vorschau und Auswahl-Karte nebeneinander auf gleicher Höhe mit mindestens 12 dp Abstand, alle vier Kacheln der Kopf-Reihe ohne Scrollen vollständig im Bild und mindestens 48×48 dp, bedienbar ohne Überlappung und Overflow → „Kopfzeile und Abstände der Garderobe auf 1920×1200: Home-Knopf und Titel ohne Kleiderbügel-Feld, Vorschau und Kopf-Reihe nebeneinander mit mindestens 12 dp Abstand, alle vier Kacheln ohne Scrollen im Bild“
void main() {
  // Deterministische Aufgaben für die Geldstadt (Set 1: 10 ct, 2 €, 5 €).
  setUp(GeldstadtSortieren.rundeZuruecksetzen);

  // ---- Fortschritt, Level-Aufstieg und Garderobe durchspielen -------------

  testWidgets(
    'Fortschritt, Level-Aufstieg und Garderobe durchspielen auf 1280×800: '
    'HUD zeigt Sterne, Level, XP und Geld sofort nach jeder Runde, '
    'gesperrte Teile erklärt Kosmo freundlich, Kappe ab sechs Sternen und '
    'Zauberhut ab Level 2 mit Feier frei, Hut anziehen, in der Spielwelt '
    'tragen und wieder ausziehen',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      mitSystemleisten(tester);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);

      await _appNeuStarten(
        tester,
        persistenz: persistenz,
        sound: sound,
        sprache: sprache,
      );
      await _erstenCharakterErstellen(tester);

      // 1) HUD von Anfang an (AK27): Sterne, Level, XP-Balken und Geld.
      expect(find.byKey(const Key('hud')), findsOneWidget,
          reason: 'Die Spielwelt braucht das HUD mit dem Fortschritt.');
      expect(_hudText(tester, 'hud_sterne_zahl'), '0',
          reason: 'Noch kein Minispiel gespielt: null Sterne.');
      expect(_hudText(tester, 'hud_level_zahl'), 'Level 1');
      expect(_hudText(tester, 'hud_xp_text'), '0/100 XP');
      expect(_hudText(tester, 'hud_geld_text'), '2,00 €',
          reason: 'Start-Taschengeld 2,00 € (Annahme der Spezifikation).');
      expect(find.byKey(const Key('hud_xp_balken')), findsOneWidget,
          reason:
              'Der XP-Fortschritt ist ohne Lesen als wachsender Balken sehbar.');

      // „Jederzeit“: im Ort kein HUD, zurück in der Spielwelt unverändert da.
      await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('hud')), findsNothing,
          reason: 'Das HUD gehört zur Spielwelt-Übersicht.');
      await _zurueckZurWelt(tester);
      expect(find.byKey(const Key('hud')), findsOneWidget);
      expect(_hudText(tester, 'hud_geld_text'), '2,00 €');

      // 2) Garderobe ohne Fortschritt (AK29 / UI AK9): alle Teile gesperrt,
      //    Tipp auf gesperrten Hut wird freundlich erklärt und vorgelesen –
      //    kein Kauf, kein Abzug, nichts angezogen.
      await _garderobeOeffnen(tester);
      expect(find.byKey(const Key('outfit_gesperrt_hut')), findsOneWidget);
      expect(find.text('Level 2'), findsOneWidget,
          reason: 'Der Hut braucht Level 2.');
      expect(find.byKey(const Key('outfit_gesperrt_kappe')), findsOneWidget);
      expect(find.byKey(const Key('outfit_gesperrt_brille')), findsOneWidget);

      final aufrufeVorher = sprache.aufrufe.length;
      await tester.tap(find.byKey(const Key('outfit_karte_hut')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.text(KosmoTexte.outfitGesperrt), findsOneWidget,
          reason: 'Kosmo erklärt das gesperrte Teil in der Sprechblase.');
      expect(sprache.aufrufe.length, greaterThan(aufrufeVorher),
          reason: 'Die Erklärung wird vorgelesen.');
      expect(sprache.hatGesprochen(KosmoTexte.outfitGesperrt), isTrue,
          reason: 'Kosmos Hinweis wird im Wortlaut vorgelesen.');
      expect(sound.hatGespielt(SoundEffekt.hinweis), isTrue,
          reason: 'Der Hinweis-Sound ist freundlich, kein Straf-Geräusch.');
      expect(find.byKey(const Key('outfit_angelegt_hut')), findsNothing,
          reason: 'Ein gesperrtes Teil kann nicht heimlich angezogen werden.');
      var stand = await GameState.laden(persistenz);
      expect(stand.outfitAngelegt, isEmpty,
          reason: 'Ein gesperrtes Teil steht nicht im Spielstand.');
      expect(stand.sterne, 0, reason: 'Der Tipp kostet nichts.');

      await tester.tap(find.byKey(const Key('ankleide_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);

      // 3) Runde 1 Geldstadt (40 XP, 3 Sterne, +0,50 €): HUD wächst sofort
      //    (AK27), noch kein Level-Aufstieg und keine Fanfare (AK28).
      await _geldstadtRundeSpielen(tester);
      await _zurueckZurWelt(tester);
      expect(find.byKey(const Key('levelup_feier')), findsNothing,
          reason: '40 XP reichen nicht für Level 2 – keine Feier.');
      expect(sound.hatGespielt(SoundEffekt.levelUp), isFalse,
          reason: 'Die Fanfare gehört nur zum Aufstieg.');
      expect(_hudText(tester, 'hud_sterne_zahl'), '3',
          reason: 'Fehlerfreie Runde: drei Sterne.');
      expect(_hudText(tester, 'hud_level_zahl'), 'Level 1');
      expect(_hudText(tester, 'hud_xp_text'),
          '${GeldstadtSortieren.belohnungXp}/100 XP');
      expect(_hudText(tester, 'hud_geld_text'), '2,50 €',
          reason: 'Startgeld 2,00 € plus 0,50 € Belohnung, sofort ablesbar.');
      stand = await GameState.laden(persistenz);
      expect(stand.sterne, 3);
      expect(stand.xp, GeldstadtSortieren.belohnungXp);
      expect(stand.taschengeldCent, 200 + GeldstadtSortieren.belohnungCent);

      // 4) Runde 2 Geldstadt (80 XP, 6 Sterne): noch kein Level-Aufstieg
      //    (AK28), aber die Kappe schaltet sich über sechs Sterne frei (AK29).
      await _geldstadtRundeSpielen(tester);
      await _zurueckZurWelt(tester);
      expect(find.byKey(const Key('levelup_feier')), findsNothing,
          reason: '6 Sterne, aber nur 80 XP: noch kein Level-Aufstieg.');
      expect(_hudText(tester, 'hud_sterne_zahl'), '6');
      expect(_hudText(tester, 'hud_xp_text'), '80/100 XP');

      await _garderobeOeffnen(tester);
      expect(find.byKey(const Key('outfit_gesperrt_kappe')), findsNothing,
          reason: 'Mit 6 Sternen ist die Kappe nicht mehr gesperrt.');
      expect(find.text('zum Anziehen antippen'), findsOneWidget,
          reason: 'Die freie Kappe lädt zum Anziehen ein.');
      expect(find.byKey(const Key('outfit_gesperrt_hut')), findsOneWidget,
          reason: 'Der Hut wartet weiter auf Level 2.');
      expect(find.byKey(const Key('outfit_gesperrt_brille')), findsOneWidget,
          reason: 'Die Sternbrille braucht 12 Sterne.');
      expect(find.text('12'), findsOneWidget,
          reason: 'Die Sternbrille zeigt ihre Bedingung (12 Sterne).');
      stand = await GameState.laden(persistenz);
      expect(stand.sterne, 6);
      expect(stand.outfitFreigeschaltet(OutfitTeil.kappe), isTrue,
          reason: 'Die Kappe ist über 6 Sterne freigeschaltet.');
      expect(stand.outfitFreigeschaltet(OutfitTeil.hut), isFalse,
          reason: 'Der Hut wartet weiter auf Level 2.');

      await tester.tap(find.byKey(const Key('ankleide_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      // 5) Runde 3 Geldstadt (120 XP, 9 Sterne): Level 2 erreicht und mit
      //    Rakete, Fanfare und Kosmo-Lob gefeiert (AK28).
      await _geldstadtRundeSpielen(tester);
      await _zurueckZurWelt(tester);
      expect(find.byKey(const Key('levelup_feier')), findsOneWidget,
          reason: 'Der Level-Aufstieg muss sichtbar gefeiert werden.');
      expect(find.text('Level 2!'), findsOneWidget,
          reason: 'Das neue Level steht groß in der Feier.');
      expect(sound.hatGespielt(SoundEffekt.levelUp), isTrue,
          reason: 'Zum Aufstieg spielt die Fanfare.');
      expect(sprache.hatGesprochen(KosmoTexte.levelAufstieg(2)), isTrue,
          reason:
              'Kosmo lobt den Aufstieg auch sprachlich – ohne Lesen verständlich.');

      await tester.tap(find.byKey(const Key('levelup_weiter')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('levelup_feier')), findsNothing,
          reason: 'Nach „Weiter!“ ist die Feier vorbei.');
      expect(_hudText(tester, 'hud_level_zahl'), 'Level 2',
          reason: 'Nach der Feier zeigt das HUD das neue Level.');
      expect(_hudText(tester, 'hud_xp_text'), '20/100 XP',
          reason: '120 XP: 20 XP sind schon ins nächste Level geflossen.');
      stand = await GameState.laden(persistenz);
      expect(stand.xp, 3 * GeldstadtSortieren.belohnungXp);
      expect(stand.level, 2);
      expect(stand.levelAufstiegAusstehend, isFalse,
          reason: 'Die bestätigte Feier bleibt bestätigt.');

      // 6) Garderobe auf Level 2 (AK30 / UI AK9): Zauberhut und Kappe frei,
      //    Sternbrille (12 Sterne) noch gesperrt. Hut anziehen → sofort an
      //    Vorschau, im Spielstand und in der Spielwelt sichtbar; erneut in
      //    der Garderobe weiter an; zweiter Tipp zieht ihn aus; gesperrte
      //    Sternbrille erklärt; Haus-Button führt zurück in die Spielwelt.
      await _garderobeOeffnen(tester);
      expect(find.byKey(const Key('outfit_gesperrt_hut')), findsNothing,
          reason: 'Auf Level 2 ist der Hut freigeschaltet.');
      expect(find.byKey(const Key('outfit_gesperrt_brille')), findsOneWidget,
          reason: 'Mit 9 Sternen wartet die Sternbrille (12 Sterne) noch.');
      expect(find.text('zum Anziehen antippen'), findsWidgets,
          reason: 'Freigeschaltete Teile laden zum Anziehen ein.');
      expect(_getragen(tester, 'ankleide_vorschau'), isEmpty,
          reason: 'Vor dem Anlegen ist der Charakter ohne Outfit-Teil.');
      expect(find.byKey(const Key('outfit_angelegt_hut')), findsNothing);

      await tester.tap(find.byKey(const Key('outfit_karte_hut')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('outfit_angelegt_hut')), findsOneWidget,
          reason: 'Die Karte zeigt: angezogen.');
      expect(_getragen(tester, 'ankleide_vorschau'), contains(OutfitTeil.hut),
          reason: 'Der Hut sitzt sofort an der großen Vorschau.');
      stand = await GameState.laden(persistenz);
      expect(stand.outfitAngelegt, contains('hut'),
          reason: 'Das angelegte Outfit ist sofort gesichert.');
      pruefeBedienbarkeit(tester);
      pruefeKeineUeberlappung(tester);

      // Zurück in der Spielwelt trägt die kleine Figur den Hut weiter.
      await tester.tap(find.byKey(const Key('ankleide_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
      expect(_getragen(tester, 'charakter_figur'), contains(OutfitTeil.hut),
          reason: 'Der Hut bleibt außerhalb der Garderobe sichtbar.');

      // Erneut in die Garderobe: Hut noch an; zweiter Tipp zieht ihn aus.
      await _garderobeOeffnen(tester);
      expect(find.byKey(const Key('outfit_angelegt_hut')), findsOneWidget,
          reason: 'Beim erneuten Öffnen bleibt der Hut angezogen.');
      stand = await GameState.laden(persistenz);
      expect(stand.outfitAngezogen(OutfitTeil.hut), isTrue);

      await tester.tap(find.byKey(const Key('outfit_karte_hut')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('outfit_angelegt_hut')), findsNothing,
          reason: 'Der zweite Tipp zieht den Hut wieder aus.');

      await tester.tap(find.byKey(const Key('outfit_karte_brille')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.text(KosmoTexte.outfitGesperrt), findsOneWidget,
          reason: 'Die gesperrte Sternbrille wird weiter freundlich erklärt.');

      await tester.tap(find.byKey(const Key('ankleide_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget,
          reason: 'Der Haus-Button führt aus der Garderobe zurück in die Welt.');
      waechter.pruefen();
    },
  );

  // ---- UI-Prüfung, Overflow & SafeArea (UI-Überholung AK9 & AK10) ---------

  testWidgets(
    'Garderobe auf 1280×800 besteht die UI-Prüfung: jedes interaktive '
    'Element sichtbar, unverdeckt und mindestens 48×48 dp, Outfit-Kacheln '
    'mindestens 64×64 dp, Figur links neben dem Panel, keine Überschneidung, '
    'kein Overflow beim Scrollen, Systemleisten frei',
    (tester) => _pruefeGarderobeUiUndSafeArea(tester, querKlein),
  );

  testWidgets(
    'Garderobe auf 1920×1200 besteht die UI-Prüfung: jedes interaktive '
    'Element sichtbar, unverdeckt und mindestens 48×48 dp, Outfit-Kacheln '
    'mindestens 64×64 dp, Figur links neben dem Panel, keine Überschneidung, '
    'kein Overflow beim Scrollen, Systemleisten frei',
    (tester) => _pruefeGarderobeUiUndSafeArea(tester, querGross),
  );

  // ---- Golden-Ablauf ohne Fortschritt (UI-Überholung AK11) ----------------

  testWidgets(
    'Garderobe im Golden-Ablauf auf 1280×800 ohne Fortschritt: '
    'Auswahl-Karte mit Kopf-Reihe, Ohne aktiv und alle drei Teile gesperrt, '
    'kein Overflow nach fester Animationsphase',
    (tester) => _pruefeGarderobeGoldenAblauf(tester, querKlein),
  );

  testWidgets(
    'Garderobe im Golden-Ablauf auf 1920×1200 ohne Fortschritt: '
    'Auswahl-Karte mit Kopf-Reihe, Ohne aktiv und alle drei Teile gesperrt, '
    'kein Overflow nach fester Animationsphase',
    (tester) => _pruefeGarderobeGoldenAblauf(tester, querGross),
  );

  // ---- Reihe „Kopf“: ein Kopf-Teil, Gesperrt, Altstand, Kopfzeile (AP7) ---

  testWidgets(
    'Ein Kopf-Teil in der Garderobe auf 1280×800: Zauberhut, Kappe, '
    'Sternbrille und Ohne lösen einander ab, immer höchstens ein Teil aktiv '
    'und gesichert – auch in der Spielwelt und nach Neustart',
    (tester) => _pruefeEinKopfTeil(tester, querKlein),
  );

  testWidgets(
    'Ein Kopf-Teil in der Garderobe auf 1920×1200: Zauberhut, Kappe, '
    'Sternbrille und Ohne lösen einander ab, immer höchstens ein Teil aktiv '
    'und gesichert – auch in der Spielwelt und nach Neustart',
    (tester) => _pruefeEinKopfTeil(tester, querGross),
  );

  testWidgets(
    'Gesperrt bleibt gesperrt in der Garderobe auf 1280×800: ohne '
    'Fortschritt zieht kein Tipp etwas an, mit Zauberhut und gesperrter '
    'Kappe oder Sternbrille bleibt der Zauberhut sitzen',
    (tester) => _pruefeGesperrtBleibtGesperrt(tester, querKlein),
  );

  testWidgets(
    'Gesperrt bleibt gesperrt in der Garderobe auf 1920×1200: ohne '
    'Fortschritt zieht kein Tipp etwas an, mit Zauberhut und gesperrter '
    'Kappe oder Sternbrille bleibt der Zauberhut sitzen',
    (tester) => _pruefeGesperrtBleibtGesperrt(tester, querGross),
  );

  testWidgets(
    'Alter Spielstand mit mehreren Kopf-Teilen auf 1280×800: beim Laden '
    'bleibt dauerhaft nur das zuletzt angezogene Teil, auch nach Neustart '
    'und in anderer Reihenfolge',
    (tester) => _pruefeAlterSpielstandReduziert(tester, querKlein),
  );

  testWidgets(
    'Alter Spielstand mit mehreren Kopf-Teilen auf 1920×1200: beim Laden '
    'bleibt dauerhaft nur das zuletzt angezogene Teil, auch nach Neustart '
    'und in anderer Reihenfolge',
    (tester) => _pruefeAlterSpielstandReduziert(tester, querGross),
  );

  testWidgets(
    'Kopfzeile und Abstände der Garderobe auf 1280×800: Home-Knopf und '
    'Titel ohne Kleiderbügel-Feld, Vorschau und Kopf-Reihe nebeneinander '
    'mit mindestens 12 dp Abstand, alle vier Kacheln ohne Scrollen im Bild',
    (tester) => _pruefeKopfzeileUndAbstaende(tester, querKlein),
  );

  testWidgets(
    'Kopfzeile und Abstände der Garderobe auf 1920×1200: Home-Knopf und '
    'Titel ohne Kleiderbügel-Feld, Vorschau und Kopf-Reihe nebeneinander '
    'mit mindestens 12 dp Abstand, alle vier Kacheln ohne Scrollen im Bild',
    (tester) => _pruefeKopfzeileUndAbstaende(tester, querGross),
  );
}

// ---------------------------------------------------------------------------
// Konstanten und gemeinsame Helfer der Garderoben-Suite
// ---------------------------------------------------------------------------

/// Kantentoleranz in dp.
const double _toleranz = 0.5;

/// Mindestabstand zwischen Vorschau-Karte und Kopf-Reihe im Querformat.
const double _mindestAbstand = 12;

/// Eine Auswahl in der Kopfzeile gilt als „klar sichtbar“: vollständig deckend
/// und mindestens 24 dp groß.
const double _mindestDeckkraft = 0.9;
const double _mindestSymbolGroesse = 24;

/// Erwartete interaktive Elemente der Garderobe (UI-Überholung AK9).
const List<String> _erwarteteSchluessel = [
  'ankleide_zurueck_button',
  'companion_sprechblase',
  'outfit_karte_hut',
  'outfit_karte_kappe',
  'outfit_karte_brille',
];

/// Die Auswahlen der Reihe „Kopf“: ID im Spielstand → Name.
const Map<String, String> _auswahl = {
  'ohne': 'Ohne',
  'hut': 'Zauberhut',
  'kappe': 'Kappe',
  'brille': 'Sternbrille',
};

/// Die drei Kopf-Teile (ohne die Auswahl „Ohne“).
const List<String> _kopfTeile = ['hut', 'kappe', 'brille'];

Rect _bildschirm(WidgetTester tester) =>
    Offset.zero & (tester.view.physicalSize / tester.view.devicePixelRatio);

bool _enthaelt(Rect aussen, Rect innen) =>
    aussen.left <= innen.left + _toleranz &&
    aussen.top <= innen.top + _toleranz &&
    aussen.right >= innen.right - _toleranz &&
    aussen.bottom >= innen.bottom - _toleranz;

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _tippe(WidgetTester tester, String schluessel) async {
  final finder = find.byKey(Key(schluessel));
  expect(
    finder.hitTestable(),
    findsOneWidget,
    reason: '„$schluessel“ muss antippbar sein (sichtbar, nicht verdeckt).',
  );
  await tester.tap(finder);
  await _settle(tester);
}

Future<void> _appNeuStarten(
  WidgetTester tester, {
  PersistenceService? persistenz,
  SoundService? sound,
  SpeechService? sprache,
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

Future<void> _erstenCharakterErstellen(WidgetTester tester) async {
  expect(find.byKey(const Key('charakter_vorschau')), findsOneWidget,
      reason: 'Ohne Spielstand beginnt die App in der Charaktererstellung.');
  await tester.tap(find.byKey(const Key('frisur_chip_lang')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await tester.tap(find.byKey(const Key('haarfarbe_2')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await tester.tap(find.byKey(const Key('start_button')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await alterBeantworten(tester, 7);
  expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget,
      reason: 'Nach dem Raketen-Start steht das Kind in der Spielwelt.');
}

Future<InMemoryPersistence> _spielstand({
  int xp = 0,
  int sterne = 0,
  List<String>? angezogen,
}) async {
  final persistenz = InMemoryPersistence();
  final stand = GameState(persistenz: persistenz, xp: xp, sterne: sterne);
  await stand.charakterErstellen(const Character());
  if (angezogen != null) {
    await persistenz.save(stand.toJson()..['outfitAngelegt'] = angezogen);
  }
  return persistenz;
}

Future<void> _appMitStandStarten(
  WidgetTester tester,
  PersistenceService persistenz, {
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
  expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget,
      reason: 'Mit Spielstand startet die App direkt in der Spielwelt.');
}

Future<void> _garderobeOeffnen(WidgetTester tester) async {
  // Einstieg seit Issue „Garderobe oben rechts“ (Variante A): allein der
  // Kleidungs-Knopf öffnet die Garderobe, die Figur daneben ist nur Anzeige.
  await tester.tap(find.byKey(const Key('charakter_ankleiden_button')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(find.byKey(const Key('ankleide_screen')), findsOneWidget,
      reason: 'Der Kleidungs-Knopf muss die Garderobe öffnen.');
  expect(find.byKey(const Key('ankleide_vorschau')), findsOneWidget,
      reason: 'In der Garderobe steht das Kind als große Vorschau.');
}

Future<void> _garderobeAntippen(WidgetTester tester) async {
  await _tippe(tester, 'charakter_ankleiden_button');
  expect(find.byKey(const Key('ankleide_screen')), findsOneWidget,
      reason: 'Der Kleidungs-Knopf muss die Garderobe öffnen.');
  expect(find.byKey(const Key('ankleide_vorschau')), findsOneWidget,
      reason: 'In der Garderobe steht das Kind als große Vorschau.');
}

String _hudText(WidgetTester tester, String schluessel) =>
    tester.widget<Text>(find.byKey(Key(schluessel))).data!;

Set<OutfitTeil> _getragen(WidgetTester tester, String schluessel) =>
    tester.widget<CharacterView>(find.byKey(Key(schluessel))).outfits;

Future<void> _ziehe(WidgetTester tester, Finder von, Finder zu) async {
  final start = tester.getCenter(von);
  final ziel = tester.getCenter(zu);
  await tester.dragFrom(start, ziel - start);
}

List<int> _geldstueckeSammeln(WidgetTester tester) {
  const moegliche = [1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000];
  return [
    for (final cent in moegliche)
      if (find.byKey(Key('geldstueck_$cent')).evaluate().isNotEmpty) cent,
  ];
}

Future<void> _geldstadtRundeSpielen(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await tester
      .tap(find.byKey(Key('spiel_karte_${GeldstadtSortieren.idWert}')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));

  final stuecke = _geldstueckeSammeln(tester);
  expect(stuecke, isNotEmpty, reason: 'Die Runde braucht Geldstücke.');
  for (final cent in stuecke) {
    await _ziehe(
      tester,
      find.byKey(Key('geldstueck_$cent')),
      find.byKey(Key('kiste_$cent')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }
  expect(find.byKey(const Key('phase_sortieren')), findsOneWidget,
      reason: 'Nach dem Zuordnen kommt das Sortieren.');

  final sortiert = [...stuecke]..sort();
  for (final (i, cent) in sortiert.indexed) {
    await _ziehe(
      tester,
      find.byKey(Key('geldstueck_$cent')),
      find.byKey(Key('fach_$i')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }
  expect(find.byKey(const Key('belohnung')), findsOneWidget,
      reason: 'Die fehlerfreie Runde endet in der Belohnung.');

  await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(find.byKey(const Key('ort_screen_geldstadt')), findsOneWidget,
      reason: '„Weiter!“ führt zurück in die Geldstadt.');
}

Future<void> _zurueckZurWelt(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('ort_zurueck_button')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget,
      reason: 'Der Haus-Button führt zurück in die Spielwelt-Übersicht.');
}

List<String> _aktiveAuswahl(WidgetTester tester) => [
      for (final id in _auswahl.keys)
        if (find.byKey(Key('outfit_angelegt_$id')).evaluate().isNotEmpty) id,
    ];

/// Kriterium 10: In der Reihe „Kopf“ ist genau [id] aktiv (Status-Key, Text,
/// Screenreader-Semantik über der Kachel) und die große Vorschau trägt genau
/// dieses eine Teil (bei „ohne“ keins).
void _pruefeAuswahl(WidgetTester tester, String id) {
  final name = _auswahl[id];
  final aktiven = _aktiveAuswahl(tester);
  expect(
    aktiven,
    [id],
    reason: 'Genau eine Auswahl der Reihe „Kopf“ ist aktiv: „$name“ '
        '(gefunden: $aktiven).',
  );
  expect(
    find.text(id == 'ohne' ? 'ausgewählt' : 'angezogen'),
    findsOneWidget,
    reason: 'Der Status „${id == 'ohne' ? 'ausgewählt' : 'angezogen'}“ '
        'steht genau einmal da – nur unter „$name“.',
  );

  final ausgewaehlt = find.descendant(
    of: find.byKey(const Key('ankleide_auswahl_karte')),
    matching: find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.selected == true,
      description: 'Semantics „ausgewählt“',
    ),
  );
  expect(ausgewaehlt, findsOneWidget,
      reason: 'Genau eine Kachel der Reihe „Kopf“ gilt als ausgewählt.');
  final ausgewaehltElement = ausgewaehlt.evaluate().single;
  var ueberKachel = false;
  tester
      .element(find.byKey(Key('outfit_karte_$id')))
      .visitAncestorElements((vorfahre) {
    if (identical(vorfahre, ausgewaehltElement)) {
      ueberKachel = true;
      return false;
    }
    return true;
  });
  expect(ueberKachel, isTrue,
      reason: 'Die als ausgewählt markierte Kachel ist „$name“.');

  final outfits = _getragen(tester, 'ankleide_vorschau');
  final erwartet = id == 'ohne' ? <OutfitTeil>{} : {OutfitTeil.ausId(id)!};
  expect(
    outfits,
    erwartet,
    reason: 'Die große Vorschau trägt genau die Auswahl „$name“: '
        '$outfits statt $erwartet.',
  );
  expect(
    outfits.where((t) => t.kategorie == OutfitKategorie.kopf).length,
    lessThanOrEqualTo(1),
    reason: 'Auf dem Kopf der Vorschau sitzt höchstens ein Teil.',
  );
}

double _deckkraft(Element element) {
  var faktor = 1.0;
  element.visitAncestorElements((vorfahre) {
    final w = vorfahre.widget;
    if (w is Opacity) faktor *= w.opacity;
    if (w is AnimatedOpacity) faktor *= w.opacity;
    return true;
  });
  return faktor;
}

Rect _rectVon(Element element) {
  final box = element.renderObject! as RenderBox;
  return box.localToGlobal(Offset.zero) & box.size;
}

bool _istNachfahreVon(Element knoten, Element vorfahre) {
  var gefunden = false;
  knoten.visitAncestorElements((e) {
    if (identical(e, vorfahre)) {
      gefunden = true;
      return false;
    }
    return true;
  });
  return gefunden;
}

double _farbDeckkraft(Element element, Color? farbe) =>
    farbe?.a ?? IconTheme.of(element).color?.a ?? 1.0;

// ---------------------------------------------------------------------------
// Parametrisierte Abläufe der Garderobe (Querformat 1280×800 und 1920×1200)
// ---------------------------------------------------------------------------

Future<void> _pruefeGarderobeUiUndSafeArea(
  WidgetTester tester,
  Pruefgroesse groesse,
) async {
  alsAufloesung(tester, groesse.groesse);
  mitSystemleisten(tester);

  await _appNeuStarten(tester);
  expect(find.byKey(const Key('charakter_vorschau')), findsOneWidget,
      reason: 'Ohne Spielstand beginnt die App in der Charaktererstellung.');
  await tester.tap(find.byKey(const Key('frisur_chip_lang')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await tester.tap(find.byKey(const Key('haarfarbe_2')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));

  final waechter = LayoutWaechter();
  addTearDown(waechter.stoppen);
  await tester.tap(find.byKey(const Key('start_button')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await alterBeantworten(tester, 7);
  expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget,
      reason: 'Nach dem Raketen-Start steht das Kind in der Spielwelt.');

  await _garderobeOeffnen(tester);

  // Erwartete interaktive Elemente und Sperr-Bedingungen ohne Fortschritt.
  for (final schluessel in _erwarteteSchluessel) {
    expect(
      find.byKey(Key(schluessel)),
      findsOneWidget,
      reason: 'Die Garderobe muss „$schluessel“ zeigen.',
    );
  }
  for (final teil in OutfitTeil.values) {
    expect(find.byKey(Key('outfit_gesperrt_${teil.id}')), findsOneWidget,
        reason: '${teil.label} muss seine Bedingung zeigen.');
  }
  expect(find.text('Level 2'), findsOneWidget,
      reason: 'Der Hut nennt seine Bedingung: Rakete plus Level-Zahl.');

  // Harte UI-Regeln (AK9): Bedienbarkeit, keine Überlappung, Kacheln ≥ 64 dp,
  // Figur links neben dem Kachel-Panel im Querformat.
  pruefeBedienbarkeit(tester);
  pruefeKeineUeberlappung(tester);
  for (final teil in OutfitTeil.values) {
    final karte = find.byKey(Key('outfit_karte_${teil.id}'));
    final box = tester.renderObject<RenderBox>(karte);
    expect(box.size.width, greaterThanOrEqualTo(64),
        reason: 'Die Kachel ${teil.label} ist eine Item-Kachel (≥ 64 dp).');
    expect(box.size.height, greaterThanOrEqualTo(64),
        reason: 'Die Kachel ${teil.label} ist eine Item-Kachel (≥ 64 dp).');
  }
  final figur = tester.getRect(find.byKey(const Key('ankleide_vorschau')));
  final panel = tester.getRect(find.byKey(const Key('outfit_karte_hut')));
  expect(figur.right, lessThanOrEqualTo(panel.left + _toleranz),
      reason: 'Querformat: die Figur steht links vom Kachel-Panel.');

  // Overflow & SafeArea (AK10), auch beim Scrollen des Kachel-Panels.
  pruefeSafeAreaEingehalten(tester);
  final scrollen = find.byType(Scrollable).first;
  await tester.drag(scrollen, const Offset(0, -400));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await tester.drag(scrollen, const Offset(0, 400));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));

  expect(tester.takeException(), isNull,
      reason: 'Beim Scrollen der Garderobe darf keine Layout-Exception fliegen.');
  pruefeSafeAreaEingehalten(tester);
  waechter.pruefen();
}

Future<void> _pruefeGarderobeGoldenAblauf(
  WidgetTester tester,
  Pruefgroesse groesse,
) async {
  alsAufloesung(tester, groesse.groesse);

  await _appNeuStarten(tester);
  await _erstenCharakterErstellen(tester);
  await _garderobeOeffnen(tester);

  expect(find.byKey(const Key('ankleide_auswahl_karte')), findsOneWidget,
      reason: 'Die Karte mit der Reihe „Kopf“ steht in der Garderobe.');
  for (final id in _auswahl.keys) {
    expect(find.byKey(Key('outfit_karte_$id')), findsOneWidget,
        reason: 'Die Reihe „Kopf“ zeigt die Auswahl „$id“.');
  }
  expect(find.byKey(const Key('outfit_angelegt_ohne')), findsOneWidget,
      reason: 'Ohne Fortschritt ist „Ohne“ die aktive Auswahl.');
  for (final id in _kopfTeile) {
    expect(find.byKey(Key('outfit_gesperrt_$id')), findsOneWidget,
        reason: 'Ohne Fortschritt ist „$id“ gesperrt.');
  }

  final waechter = LayoutWaechter();
  addTearDown(waechter.stoppen);
  await pumpeFuerGolden(tester);
  waechter.pruefen();

  expect(find.byKey(const Key('ankleide_screen')), findsOneWidget,
      reason: 'Die Garderobe steht (${groesse.name}).');
}

Future<void> _pruefeEinKopfTeil(
  WidgetTester tester,
  Pruefgroesse groesse,
) async {
  alsAufloesung(tester, groesse.groesse);

  final persistenz = await _spielstand(xp: 200, sterne: 12);
  await _appMitStandStarten(tester, persistenz);
  expect(_getragen(tester, 'charakter_figur'), isEmpty,
      reason: 'Am Anfang trägt die Figur nichts auf dem Kopf.');
  await _garderobeAntippen(tester);

  for (final eintrag in _auswahl.entries) {
    final kachel = find.byKey(Key('outfit_karte_${eintrag.key}'));
    expect(kachel, findsOneWidget,
        reason: 'Die Reihe „Kopf“ bietet die Auswahl „${eintrag.value}“.');
    expect(
      find.descendant(of: kachel, matching: find.text(eintrag.value)),
      findsOneWidget,
      reason: 'Die Kachel „${eintrag.value}“ trägt ihren Namen aus dem Entwurf.',
    );
  }
  for (final id in _kopfTeile) {
    expect(find.byKey(Key('outfit_gesperrt_$id')), findsNothing,
        reason: 'Mit Level 3 und 12 Sternen ist „${_auswahl[id]}“ frei.');
  }
  _pruefeAuswahl(tester, 'ohne');

  // Zauberhut an → Kappe ersetzt ihn → Sternbrille ersetzt sie → Ohne.
  await _tippe(tester, 'outfit_karte_hut');
  _pruefeAuswahl(tester, 'hut');
  expect((await GameState.laden(persistenz)).outfitAngelegt, {'hut'},
      reason: 'Der Spielstand sichert genau den Zauberhut.');

  await _tippe(tester, 'outfit_karte_kappe');
  _pruefeAuswahl(tester, 'kappe');
  expect(find.byKey(const Key('outfit_angelegt_hut')), findsNothing,
      reason: 'Der Zauberhut wurde mit dem Anziehen der Kappe ausgezogen.');
  expect((await GameState.laden(persistenz)).outfitAngelegt, {'kappe'},
      reason: 'Der Spielstand sichert genau die Kappe.');

  await _tippe(tester, 'outfit_karte_brille');
  _pruefeAuswahl(tester, 'brille');
  expect(find.byKey(const Key('outfit_angelegt_kappe')), findsNothing,
      reason: 'Die Kappe wurde mit dem Anziehen der Sternbrille ausgezogen.');
  expect((await GameState.laden(persistenz)).outfitAngelegt, {'brille'},
      reason: 'Der Spielstand sichert genau die Sternbrille.');

  await _tippe(tester, 'outfit_karte_ohne');
  _pruefeAuswahl(tester, 'ohne');
  expect((await GameState.laden(persistenz)).outfitAngelegt, isEmpty,
      reason: '„Ohne“ zieht alles ab; der Spielstand ist leer.');

  // Noch einmal Zauberhut → Spielwelt → Neustart.
  await _tippe(tester, 'outfit_karte_hut');
  _pruefeAuswahl(tester, 'hut');
  pruefeBedienbarkeit(tester);
  pruefeKeineUeberlappung(tester);
  await _tippe(tester, 'ankleide_zurueck_button');
  expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget,
      reason: 'Der Haus-Button führt zurück in die Spielwelt.');
  expect(_getragen(tester, 'charakter_figur'), {OutfitTeil.hut},
      reason: 'In der Spielwelt trägt die Figur nur den Zauberhut.');

  await _appMitStandStarten(tester, persistenz, sitzung: 1);
  expect(_getragen(tester, 'charakter_figur'), {OutfitTeil.hut},
      reason: 'Nach dem Neustart trägt die Figur weiter nur den Zauberhut.');
  await _garderobeAntippen(tester);
  _pruefeAuswahl(tester, 'hut');

  expect(tester.takeException(), isNull,
      reason: 'Während des Ablaufs darf kein Overflow und keine '
          'Layout-Exception auftreten.');
}

Future<void> _pruefeGesperrtBleibtGesperrt(
  WidgetTester tester,
  Pruefgroesse groesse,
) async {
  alsAufloesung(tester, groesse.groesse);

  // Frischer Spielstand: alle drei Teile gesperrt.
  final frisch = await _spielstand();
  await _appMitStandStarten(tester, frisch);
  await _garderobeAntippen(tester);
  for (final id in _kopfTeile) {
    expect(find.byKey(Key('outfit_gesperrt_$id')), findsOneWidget,
        reason: 'Ohne Fortschritt ist „${_auswahl[id]}“ gesperrt.');
  }
  _pruefeAuswahl(tester, 'ohne');
  for (final id in _kopfTeile) {
    await _tippe(tester, 'outfit_karte_$id');
    expect(find.text(KosmoTexte.outfitGesperrt), findsOneWidget,
        reason: 'Ein Tipp auf die gesperrte „${_auswahl[id]}“ erklärt Kosmo '
            'freundlich.');
    expect(find.byKey(Key('outfit_gesperrt_$id')), findsOneWidget,
        reason: '„${_auswahl[id]}“ bleibt gesperrt.');
    _pruefeAuswahl(tester, 'ohne');
  }
  final stand = await GameState.laden(frisch);
  expect(stand.outfitAngelegt, isEmpty,
      reason: 'Kein gesperrtes Teil wurde heimlich angezogen.');
  expect(stand.sterne, 0, reason: 'Das Antippen kostet nichts.');

  // Level 2 (Hut frei), keine Sterne: Hut anziehen, dann gesperrte Kappe und
  // Sternbrille antippen – der Hut bleibt sitzen.
  final gemischt = await _spielstand(xp: 100);
  await _appMitStandStarten(tester, gemischt, sitzung: 1);
  await _garderobeAntippen(tester);
  expect(find.byKey(const Key('outfit_gesperrt_hut')), findsNothing,
      reason: 'Auf Level 2 ist der Zauberhut frei.');
  expect(find.byKey(const Key('outfit_gesperrt_kappe')), findsOneWidget,
      reason: 'Ohne Sterne ist die Kappe gesperrt.');
  expect(find.byKey(const Key('outfit_gesperrt_brille')), findsOneWidget,
      reason: 'Ohne Sterne ist die Sternbrille gesperrt.');
  await _tippe(tester, 'outfit_karte_hut');
  _pruefeAuswahl(tester, 'hut');
  for (final id in const ['kappe', 'brille']) {
    await _tippe(tester, 'outfit_karte_$id');
    expect(find.text(KosmoTexte.outfitGesperrt), findsOneWidget,
        reason: 'Ein Tipp auf die gesperrte „${_auswahl[id]}“ erklärt Kosmo '
            'freundlich.');
    expect(find.byKey(Key('outfit_gesperrt_$id')), findsOneWidget,
        reason: '„${_auswahl[id]}“ bleibt gesperrt.');
    _pruefeAuswahl(tester, 'hut');
    expect(_getragen(tester, 'ankleide_vorschau'), {OutfitTeil.hut},
        reason: 'Der Zauberhut bleibt sitzen, die gesperrte '
            '„${_auswahl[id]}“ ändert nichts.');
  }
  expect((await GameState.laden(gemischt)).outfitAngelegt, {'hut'},
      reason: 'Der Spielstand trägt unverändert nur den Zauberhut.');

  expect(tester.takeException(), isNull,
      reason: 'Während des Ablaufs darf kein Overflow und keine '
          'Layout-Exception auftreten.');
}

Future<void> _pruefeAlterSpielstandReduziert(
  WidgetTester tester,
  Pruefgroesse groesse,
) async {
  alsAufloesung(tester, groesse.groesse);

  // Spielstand mit allen drei Teilen in Reihenfolge des Anziehens:
  // zuletzt die Sternbrille.
  final alt = await _spielstand(
    xp: 200,
    sterne: 12,
    angezogen: ['hut', 'kappe', 'brille'],
  );
  await _appMitStandStarten(tester, alt);
  expect(_getragen(tester, 'charakter_figur'), {OutfitTeil.brille},
      reason: 'Beim Laden bleibt vom alten Stand nur das zuletzt angezogene '
          'Teil: die Sternbrille.');
  await _garderobeAntippen(tester);
  _pruefeAuswahl(tester, 'brille');
  expect(find.text('zum Anziehen antippen'), findsNWidgets(2),
      reason: 'Zauberhut und Kappe sind frei, aber nicht angezogen.');
  expect((await alt.load())!['outfitAngelegt'], ['brille'],
      reason: 'Die Reduktion ist dauerhaft gespeichert.');

  // Neustart: immer noch nur die Sternbrille.
  await _appMitStandStarten(tester, alt, sitzung: 1);
  expect(_getragen(tester, 'charakter_figur'), {OutfitTeil.brille},
      reason: 'Nach dem Neustart trägt die Figur weiter nur die Sternbrille.');
  await _garderobeAntippen(tester);
  _pruefeAuswahl(tester, 'brille');

  // Andere Reihenfolge: zuletzt die Kappe → die Kappe bleibt; danach ersetzt
  // der Zauberhut sie normal.
  final alt2 = await _spielstand(
    xp: 200,
    sterne: 12,
    angezogen: ['brille', 'hut', 'kappe'],
  );
  await _appMitStandStarten(tester, alt2, sitzung: 2);
  expect(_getragen(tester, 'charakter_figur'), {OutfitTeil.kappe},
      reason: 'Zuletzt angezogen war die Kappe – sie bleibt.');
  await _garderobeAntippen(tester);
  _pruefeAuswahl(tester, 'kappe');

  await _tippe(tester, 'outfit_karte_hut');
  _pruefeAuswahl(tester, 'hut');
  expect((await alt2.load())!['outfitAngelegt'], ['hut'],
      reason: 'Die neue Wahl ist gespeichert – genau ein Teil.');

  expect(tester.takeException(), isNull,
      reason: 'Während des Ablaufs darf kein Overflow und keine '
          'Layout-Exception auftreten.');
}

Future<void> _pruefeKopfzeileUndAbstaende(
  WidgetTester tester,
  Pruefgroesse groesse,
) async {
  alsAufloesung(tester, groesse.groesse);

  final persistenz = await _spielstand(xp: 100);
  await _appMitStandStarten(tester, persistenz);
  await _garderobeAntippen(tester);
  await pumpeFuerGolden(tester);

  final rand = _bildschirm(tester);
  final figurKarte =
      tester.getRect(find.byKey(const Key('ankleide_figur_karte')));
  final reiheKarte =
      tester.getRect(find.byKey(const Key('ankleide_auswahl_karte')));
  expect(figurKarte.isEmpty || reiheKarte.isEmpty, isFalse,
      reason: 'Vorschau-Karte und Karte mit der Kopf-Reihe stehen da.');

  final kopfzeile = Rect.fromLTWH(0, 0, rand.width, figurKarte.top);

  // Home-Knopf und ungekürzter Titel in der Kopfzeile.
  final home = find.byKey(const Key('ankleide_zurueck_button'));
  expect(home, findsOneWidget,
      reason: 'Der Home-Knopf steht in der Kopfzeile.');
  final homeRect = tester.getRect(home);
  expect(_enthaelt(kopfzeile, homeRect), isTrue,
      reason: 'Der Home-Knopf liegt in der Kopfzeile ($homeRect).');
  expect(home.hitTestable(), findsOneWidget,
      reason: 'Der Home-Knopf ist antippbar.');
  expect(homeRect.width, greaterThanOrEqualTo(touchMinimum));
  expect(homeRect.height, greaterThanOrEqualTo(touchMinimum));

  final titel = find.text('Deine Garderobe');
  expect(titel, findsOneWidget,
      reason: 'Der Titel „Deine Garderobe“ steht in der Kopfzeile.');
  final titelRect = tester.getRect(titel);
  expect(_enthaelt(kopfzeile.inflate(_toleranz), titelRect), isTrue,
      reason: 'Der Titel liegt vollständig in der Kopfzeile '
          '($titelRect, Kopfzeile $kopfzeile).');
  expect(titelRect.left, greaterThanOrEqualTo(homeRect.right),
      reason: 'Der Titel steht rechts vom Home-Knopf.');
  final titelAbsatz = tester.renderObject<RenderParagraph>(
    find.descendant(of: titel, matching: find.byType(RichText)),
  );
  expect(titelAbsatz.didExceedMaxLines, isFalse,
      reason: 'Der Titel ist nicht abgekürzt.');
  expect(titelAbsatz.textSize.width,
      lessThanOrEqualTo(titelAbsatz.size.width + _toleranz),
      reason: 'Der Titel passt in seine Box.');

  // Kein halbtransparentes, funktionsloses Kleiderbügel-Feld in der Kopfzeile.
  final homeElement = tester.element(home);
  final befunde = <String>[];
  for (final typ in [Icon, Image]) {
    for (final element in find.byType(typ).evaluate()) {
      if (!_enthaelt(kopfzeile, _rectVon(element))) continue;
      if (_istNachfahreVon(element, homeElement)) continue;
      final w = element.widget;
      final iconFarbe = w is Icon ? w.color : null;
      final rect = _rectVon(element);
      final deckel = _deckkraft(element) * _farbDeckkraft(element, iconFarbe);
      if (deckel < _mindestDeckkraft) {
        befunde.add(
          '$typ bei $rect ist nur ${deckel.toStringAsFixed(2)}-fach deckend – '
          'ein fast unsichtbares Feld.',
        );
      }
      if (w is Icon &&
          (rect.width < _mindestSymbolGroesse ||
              rect.height < _mindestSymbolGroesse)) {
        befunde.add(
          '$typ bei $rect ist kleiner als $_mindestSymbolGroesse dp – kein '
          'klares Symbol.',
        );
      }
      final abstand = rect.left > titelRect.right
          ? rect.left - titelRect.right
          : titelRect.left - rect.right;
      if (abstand > AppSpacing.s16 + _toleranz) {
        befunde.add(
          '$typ bei $rect liegt $abstand dp vom Titel entfernt – es steht '
          'nicht als Symbol neben dem Titel.',
        );
      }
    }
  }
  expect(
    befunde,
    isEmpty,
    reason: 'In der Garderoben-Kopfzeile darf kein fast unsichtiges, '
        'funktionsloses Kleiderbügel-Feld mehr stehen (entweder entfernt oder '
        'klar als Symbol neben dem Titel): ${befunde.join(' | ')}.',
  );

  // Querformat: Vorschau links, Auswahl-Karte rechts auf gleicher Höhe mit
  // mindestens 12 dp Abstand.
  final abstand = reiheKarte.left - figurKarte.right;
  expect(
    abstand,
    greaterThanOrEqualTo(_mindestAbstand - _toleranz),
    reason: 'Querformat stehen Vorschau und Kopf-Reihe nebeneinander mit '
        'mindestens $_mindestAbstand dp Abstand '
        '(gefunden ${abstand.toStringAsFixed(1)} dp).',
  );
  expect(figurKarte.top, closeTo(reiheKarte.top, _toleranz),
      reason: 'Querformat beginnen beide Karten auf gleicher Höhe.');

  // Alle vier Kacheln der Kopf-Reihe liegen vollständig im Bild ohne Scrollen.
  final reiheName =
      tester.getRect(find.byKey(const Key('ankleide_reihe_kopf')));
  for (final id in _auswahl.keys) {
    final kachel = find.byKey(Key('outfit_karte_$id'));
    final rect = tester.getRect(kachel);
    expect(
      _enthaelt(rand, rect),
      isTrue,
      reason: 'Die Kachel „${_auswahl[id]}“ liegt vollständig im Bild '
          '($rect, Bild $rand) – die Reihe braucht kein Scrollen.',
    );
    expect(
      rect.top,
      greaterThanOrEqualTo(reiheName.bottom - _toleranz),
      reason: 'Die Kachel „${_auswahl[id]}“ steht unter der Beschriftung der '
          'Reihe.',
    );
    expect(kachel.hitTestable(), findsOneWidget,
        reason: 'Die Kachel „${_auswahl[id]}“ ist antippbar.');
    expect(rect.height, greaterThanOrEqualTo(touchMinimum));
    expect(rect.width, greaterThanOrEqualTo(touchMinimum));
  }

  pruefeBedienbarkeit(tester);
  pruefeKeineUeberlappung(tester);

  expect(tester.takeException(), isNull,
      reason: 'In der Garderobe darf kein Overflow und keine Layout-Exception '
          'auftreten.');
}
