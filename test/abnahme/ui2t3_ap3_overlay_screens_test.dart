import 'package:flutter/rendering.dart' show RenderBox, RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';

import 'ui2t2_ap9_kit.dart'
    show
        SichtbarArt,
        abgeschnittenBefunde,
        begrenztAufSicht,
        enthaelt,
        globalesRect,
        hatVorfahren,
        sammleSichtbare,
        toleranz,
        ueberlappungsBefunde,
        wortumbruchBefunde;
import 'ui2t2_kit.dart' show fotografieren, sammleTexte, ziehe;
import 'ui_kit.dart'
    show
        LayoutWaechter,
        alsAufloesung,
        sammleInteraktive,
        touchMinimum;

/// Abnahme zu UI-Überholung 2 – Teil 3, AP3 (Overlay-Muster auf übrigen
/// Screens ersetzen).
///
/// Prüft die beiden Akzeptanzkriterien von AP3 aus der Spezifikation auf allen
/// sieben Prüfgrößen (vier Tablet-Größen mit Systemleisten wie in #27: oben
/// 32, unten 48 dp; drei Phone-Quer-Größen 844×390, 926×428, 736×414 dp mit
/// Safe-Area-Insets oben 24, unten 34, links/rechts 47 dp) für alle sechs
/// übrigen Screen-Gruppen mit dem früheren Kosmo-Leisten-/Overlay-Muster
/// (sieben konkrete Screens):
///
/// - Spielwelt (`WorldScreen` – Startstand und Fortschritt mit breiten Werten)
/// - Ort Geldstadt (`GeldstadtOrt` / `OrtRahmen`)
/// - Ort Einkaufsladen (`EinkaufsladenOrt` / `OrtRahmen`)
/// - Ort Bank (`BankOrt` / `BankRahmen` – Startgeld, 7,65 €, 18,85 € mit 8
///   Stücken, leerer Geldsack 0 €, viel Geld 123,45 € wie `ort_bank_viel_geld`)
/// - Minispiel „Einkaufen“ (`EinkaufsladenBezahlenScreen` – alle drei Phasen,
///   inkl. Malbuch mit 3 Münzen, Zwischenstände und Fehler-Tipp)
/// - Minispiel „Sparabenteuer“ (`SparAbenteuerScreen` – Start, Fortschritt und
///   längster Kosmo-Tipp der App, auch während Animation)
/// - Garderobe (`AnkleideScreen` – gesperrt mit Tipp, freigeschaltet, angezogen)
///
/// Akzeptanzkriterien:
/// 8. Auf keinem Screen, der das fixierte Overlay-Muster nutzte, überlappt bei
///    den sieben Prüfgrößen ein Element ein anderes oder wird abgeschnitten.
/// 9. Kein Screen mit dem früheren Overlay-Muster braucht bei den sieben
///    Prüfgrößen Scrollen, um vollständig bedienbar zu sein.
///
/// Jeder Test startet die echte Anwendung (`MuenzRaketeApp`) direkt in der
/// Ziel-Prüfgröße (ohne Viewport-Wechsel für die Navigation) und spielt die
/// Abläufe wie ein Kind durch: tippen, ziehen, zurück.
///
/// Bildschirmfotos (kein Prüfkriterium, ≤ 8 Bilder) landen nach
/// `build/abnahme-bilder/`.
void main() {
  autoUpdateGoldenFiles = true;

  testWidgets(
    'AK8: Auf keinem Screen, der das fixierte Overlay-Muster nutzte, '
    'überlappt bei den sieben Prüfgrößen ein Element ein anderes oder wird '
    'abgeschnitten',
    (tester) async {
      final befunde = <String>[];

      for (final fall in _siebenGroessen) {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        _viewportSetzen(tester, fall);

        void layoutFehlerSammeln(String wo) {
          final fehler = tester.takeException();
          if (fehler != null) {
            befunde.add('$wo (AK8): Layout-/Render-Exception: $fehler');
          }
        }

        // 1. Spielwelt – Startstand (Level 1, 0 Sterne, 2,00 €).
        await _appInSpielweltStarten(tester);
        layoutFehlerSammeln('Spielwelt Start (${fall.name})');
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Spielwelt Start (${fall.name})',
          fall: fall,
          inhaltKeys: const [
            Key('hud'),
            Key('planeten_leiste'),
            Key('ort_karte_geldstadt'),
            Key('ort_karte_einkaufsladen'),
            Key('ort_karte_bank'),
          ],
        );

        // 2. Spielwelt – Fortschritt mit breiten Werten (Level 13, 456 Sterne,
        //    123,45 €) und allen drei geschafften Orten (Fortschritts-Abzeichen
        //    auf jeder Ortskachel).
        await _appInSpielweltStarten(
          tester,
          xp: 1295,
          sterne: 456,
          taschengeldCent: 12345,
          orteGeschafft: Welt1Orte.alle,
        );
        layoutFehlerSammeln('Spielwelt Fortschritt (${fall.name})');
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Spielwelt Fortschritt (${fall.name})',
          fall: fall,
          inhaltKeys: const [
            Key('hud'),
            Key('planeten_leiste'),
            Key('ort_karte_geldstadt'),
            Key('ort_karte_einkaufsladen'),
            Key('ort_karte_bank'),
          ],
        );
        if (fall.name == 'phone_quer_844x390') {
          await _foto(tester, 'ap3-01-spielwelt-844x390');
        }

        // 3. Ort Geldstadt (OrtRahmen).
        await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        layoutFehlerSammeln('Ort Geldstadt (${fall.name})');
        expect(
          find.byKey(const Key('ort_screen_geldstadt')),
          findsOneWidget,
          reason: '${fall.name} (AK8): Geldstadt-Ort geöffnet.',
        );
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Ort Geldstadt (${fall.name})',
          fall: fall,
          inhaltKeys: const [
            Key('ort_inhalt'),
            Key('spiel_karte_geldstadt_sortieren'),
          ],
        );
        if (fall.name == 'phone_quer_844x390') {
          await _foto(tester, 'ap3-02-ort-geldstadt-844x390');
        }

        // 4. Ort Einkaufsladen (OrtRahmen).
        await tester.tap(find.byKey(const Key('ort_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('ort_karte_einkaufsladen')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        layoutFehlerSammeln('Ort Einkaufsladen (${fall.name})');
        expect(
          find.byKey(const Key('ort_screen_einkaufsladen')),
          findsOneWidget,
          reason: '${fall.name} (AK8): Einkaufsladen-Ort geöffnet.',
        );
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Ort Einkaufsladen (${fall.name})',
          fall: fall,
          inhaltKeys: const [
            Key('ort_inhalt'),
            Key('spiel_karte_einkaufsladen_bezahlen'),
          ],
        );
        if (fall.name == 'phone_quer_736x414') {
          await _foto(tester, 'ap3-03-ort-einkaufsladen-736x414');
        }

        // 5. Minispiel „Einkaufen“ – Phase 1 (Ware wählen), Phase 2 (Bezahlen:
        //    Malbuch mit 3 Münzen + Zwischenstand nach 2 €), sowie Ball →
        //    Phase 3 (Wechselgeld: Schublade, Zwischenstand + Fehler-Tipp).
        await tester.tap(
          find.byKey(const Key('spiel_karte_einkaufsladen_bezahlen')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        layoutFehlerSammeln('Einkaufen Ware wählen (${fall.name})');
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Einkaufen Ware wählen (${fall.name})',
          fall: fall,
          mitFortschrittsChip: true,
          inhaltKeys: const [
            Key('ware_apfel'),
            Key('ware_malbuch'),
            Key('ware_ball'),
          ],
        );

        // Phase 2 mit Malbuch (3 Münzen: 2 €, 50 ct, 20 ct – Stufe 8–9).
        await tester.tap(find.byKey(const Key('ware_malbuch')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        layoutFehlerSammeln('Einkaufen Bezahlen Malbuch (${fall.name})');
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Einkaufen Bezahlen Malbuch (${fall.name})',
          fall: fall,
          mitFortschrittsChip: true,
          inhaltKeys: const [
            Key('ware_gewaehlt'),
            Key('kasse'),
            Key('geldstueck_200'),
            Key('geldstueck_50'),
            Key('geldstueck_20'),
          ],
        );
        // Eine Münze (2 €) auf die Kasse → Zwischenstand mit Münze in Kasse.
        await ziehe(
          tester,
          find.byKey(const Key('geldstueck_200')),
          find.byKey(const Key('kasse')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        layoutFehlerSammeln('Einkaufen Bezahlen Zwischenstand (${fall.name})');
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Einkaufen Bezahlen Zwischenstand (${fall.name})',
          fall: fall,
          mitFortschrittsChip: true,
          inhaltKeys: const [
            Key('ware_gewaehlt'),
            Key('kasse'),
            Key('geldstueck_50'),
            Key('geldstueck_20'),
          ],
        );
        if (fall.name == 'phone_quer_844x390') {
          await _foto(tester, 'ap3-05-einkaufen-bezahlen-844x390');
        }

        // Neu ins Minispiel mit Ball (5,50 €, mit 5 € + 2 € bezahlt →
        // 1,50 € Wechselgeld: 3 Münzen).
        await tester.tap(find.byKey(const Key('spiel_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(
          find.byKey(const Key('spiel_karte_einkaufsladen_bezahlen')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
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
        layoutFehlerSammeln('Einkaufen Wechselgeld (${fall.name})');
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Einkaufen Wechselgeld (${fall.name})',
          fall: fall,
          mitFortschrittsChip: true,
          inhaltKeys: const [
            Key('schublade'),
            Key('wechselgeld_fach'),
            Key('schublade_200'),
            Key('schublade_100'),
            Key('schublade_50'),
          ],
        );
        // Zu große Wechselgeld-Münze (2 €) → Tipp während & nach Animation.
        await ziehe(
          tester,
          find.byKey(const Key('schublade_200')),
          find.byKey(const Key('wechselgeld_fach')),
        );
        await tester.pump(const Duration(milliseconds: 200));
        layoutFehlerSammeln('Einkaufen Wechselgeld Tipp animiert (${fall.name})');
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Einkaufen Wechselgeld Tipp animiert (${fall.name})',
          fall: fall,
          mitFortschrittsChip: true,
          inhaltKeys: const [Key('schublade'), Key('wechselgeld_fach')],
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        layoutFehlerSammeln('Einkaufen Wechselgeld Tipp (${fall.name})');
        expect(
          find.text(KosmoTexte.einkaufsladenTippZuViel),
          findsOneWidget,
          reason: '${fall.name} (AK8): Tipp nach zu großer Wechselgeld-Münze.',
        );
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Einkaufen Wechselgeld Tipp (${fall.name})',
          fall: fall,
          mitFortschrittsChip: true,
          inhaltKeys: const [
            Key('schublade'),
            Key('wechselgeld_fach'),
            Key('schublade_200'),
            Key('schublade_100'),
            Key('schublade_50'),
          ],
        );
        if (fall.name == 'phone_quer_736x414') {
          await _foto(tester, 'ap3-06-einkaufen-wechselgeld-736x414');
        }
        // 1 € zurücknehmen → Zwischenstand mit Münze in Wechselgeld-Ablage.
        await ziehe(
          tester,
          find.byKey(const Key('schublade_100')),
          find.byKey(const Key('wechselgeld_fach')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        layoutFehlerSammeln('Einkaufen Wechselgeld Zwischenstand (${fall.name})');
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Einkaufen Wechselgeld Zwischenstand (${fall.name})',
          fall: fall,
          mitFortschrittsChip: true,
          inhaltKeys: const [
            Key('schublade'),
            Key('wechselgeld_fach'),
            Key('schublade_200'),
            Key('schublade_50'),
          ],
        );

        // 6. Ort Bank (BankRahmen) – 7,65 € (5 Stücke), leerer Geldsack (0 €),
        //    18,85 € (8 Stücke), viel Geld (123,45 € / 4,20 € wie
        //    ort_bank_viel_geld) und alle 11 Euro-Nennwerte zugleich (138,88 €).
        await _appInSpielweltStarten(tester, taschengeldCent: 765);
        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        layoutFehlerSammeln('Ort Bank 7,65 € (${fall.name})');
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Ort Bank 7,65 € (${fall.name})',
          fall: fall,
          inhaltKeys: const [
            Key('sparziel_anzeige'),
            Key('geldsack'),
            Key('sparschwein_einzahlen'),
            Key('bank_minigame_karte'),
          ],
        );

        // 7. Minispiel „Sparabenteuer“ – Start, Fortschritt (50+20 ct),
        //    abgelehnte 5-€-Münze (Ablenk-Stück, längster Kosmo-Tipp der App,
        //    auch während Kosmos Wipp-Animation).
        await tester.tap(find.byKey(const Key('bank_minigame_karte')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        layoutFehlerSammeln('Sparabenteuer Start (${fall.name})');
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Sparabenteuer Start (${fall.name})',
          fall: fall,
          mitFortschrittsChip: true,
          inhaltKeys: const [
            Key('runden_ziel'),
            Key('sparschwein_karte'),
            Key('sparschwein_einzahlen'),
            Key('geldstueck_500'),
            Key('geldstueck_200'),
            Key('geldstueck_50'),
            Key('geldstueck_20'),
            Key('geldstueck_10'),
          ],
        );
        await ziehe(
          tester,
          find.byKey(const Key('geldstueck_50')),
          find.byKey(const Key('sparschwein_einzahlen')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await ziehe(
          tester,
          find.byKey(const Key('geldstueck_20')),
          find.byKey(const Key('sparschwein_einzahlen')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        layoutFehlerSammeln('Sparabenteuer Fortschritt (${fall.name})');
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Sparabenteuer Fortschritt (${fall.name})',
          fall: fall,
          mitFortschrittsChip: true,
          inhaltKeys: const [
            Key('runden_ziel'),
            Key('sparschwein_karte'),
            Key('geldstueck_500'),
            Key('geldstueck_200'),
            Key('geldstueck_10'),
          ],
        );
        // 5 € ablehnen → längster Tipp (89 Zeichen).
        await ziehe(
          tester,
          find.byKey(const Key('geldstueck_500')),
          find.byKey(const Key('sparschwein_einzahlen')),
        );
        await tester.pump(const Duration(milliseconds: 200));
        layoutFehlerSammeln('Sparabenteuer Tipp animiert (${fall.name})');
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Sparabenteuer Tipp animiert (${fall.name})',
          fall: fall,
          mitFortschrittsChip: true,
          inhaltKeys: const [Key('runden_ziel'), Key('sparschwein_karte')],
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        layoutFehlerSammeln('Sparabenteuer Tipp (${fall.name})');
        expect(
          find.text(KosmoTexte.sparabenteuerTippZuGross),
          findsOneWidget,
          reason: '${fall.name} (AK8): Tipp nach abgelehnter 5-€-Münze.',
        );
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Sparabenteuer Tipp (${fall.name})',
          fall: fall,
          mitFortschrittsChip: true,
          inhaltKeys: const [
            Key('runden_ziel'),
            Key('sparschwein_karte'),
            Key('geldstueck_500'),
            Key('geldstueck_200'),
            Key('geldstueck_10'),
          ],
        );
        if (fall.name == 'phone_quer_844x390') {
          await _foto(tester, 'ap3-07-sparabenteuer-tipp-844x390');
        }

        // Bank mit leerem Geldsack (0 €).
        await _appInSpielweltStarten(tester, taschengeldCent: 0);
        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        layoutFehlerSammeln('Ort Bank leer (${fall.name})');
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Ort Bank leer (${fall.name})',
          fall: fall,
          inhaltKeys: const [
            Key('sparziel_anzeige'),
            Key('geldsack'),
            Key('geldsack_leer'),
            Key('sparschwein_einzahlen'),
            Key('bank_minigame_karte'),
          ],
        );

        // Bank mit 18,85 € (8 Geldstücke: 10 €, 5 €, 2 €, 1 €, 50 ct, 20 ct,
        // 10 ct, 5 ct – realer Spielstand mit zweizeiligem Geldsack).
        await _appInSpielweltStarten(tester, taschengeldCent: 1885);
        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        layoutFehlerSammeln('Ort Bank 18,85 € (${fall.name})');
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Ort Bank 18,85 € (${fall.name})',
          fall: fall,
          inhaltKeys: const [
            Key('sparziel_anzeige'),
            Key('geldsack'),
            Key('sparschwein_einzahlen'),
            Key('bank_minigame_karte'),
          ],
        );

        // Bank mit viel Geld (123,45 € / 4,20 € wie ort_bank_viel_geld in der
        // Screen-Prüfung, mit gestapelten Scheinen/Münzen im Kompaktmodus).
        await _appInSpielweltStarten(
          tester,
          taschengeldCent: 12345,
          sparschweinCent: 420,
        );
        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        layoutFehlerSammeln('Ort Bank viel Geld (${fall.name})');
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Ort Bank viel Geld (${fall.name})',
          fall: fall,
          inhaltKeys: const [
            Key('sparziel_anzeige'),
            Key('geldsack'),
            Key('sparschwein_einzahlen'),
            Key('bank_minigame_karte'),
          ],
        );
        if (fall.name == 'phone_quer_844x390') {
          await _foto(tester, 'ap3-04-ort-bank-844x390');
        }

        // Bank mit allen 11 Euro-Nennwerten gleichzeitig (138,88 € = 6× 20 €
        // plus 10 €, 5 €, 2 €, 1 €, 50 ct, 20 ct, 10 ct, 5 ct, 2 ct, 1 ct).
        await _appInSpielweltStarten(
          tester,
          taschengeldCent: 13888,
          sparschweinCent: 250,
        );
        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        layoutFehlerSammeln('Ort Bank alle 11 Nennwerte (${fall.name})');
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Ort Bank alle 11 Nennwerte (${fall.name})',
          fall: fall,
          inhaltKeys: const [
            Key('sparziel_anzeige'),
            Key('geldsack'),
            Key('sparschwein_einzahlen'),
            Key('bank_minigame_karte'),
          ],
        );

        // 8. Garderobe (AnkleideScreen) – gesperrt mit Tipp, sowie
        //    freigeschaltet (alle 4 Kacheln frei) und angezogen.
        await _appInSpielweltStarten(tester);
        await tester.tap(find.byKey(const Key('charakter_ankleiden_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        layoutFehlerSammeln('Garderobe gesperrt (${fall.name})');
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Garderobe gesperrt (${fall.name})',
          fall: fall,
          inhaltKeys: const [
            Key('ankleide_figur_karte'),
            Key('ankleide_auswahl_karte'),
            Key('outfit_karte_ohne'),
            Key('outfit_karte_hut'),
            Key('outfit_karte_kappe'),
            Key('outfit_karte_brille'),
          ],
        );
        await tester.tap(find.byKey(const Key('outfit_karte_hut')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        layoutFehlerSammeln('Garderobe gesperrt mit Tipp (${fall.name})');
        expect(
          find.text(KosmoTexte.outfitGesperrt),
          findsOneWidget,
          reason: '${fall.name} (AK8): Tipp bei gesperrtem Zauberhut.',
        );
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Garderobe gesperrt mit Tipp (${fall.name})',
          fall: fall,
          inhaltKeys: const [
            Key('ankleide_figur_karte'),
            Key('ankleide_auswahl_karte'),
            Key('outfit_karte_ohne'),
            Key('outfit_karte_hut'),
            Key('outfit_karte_kappe'),
            Key('outfit_karte_brille'),
          ],
        );

        // Freigeschaltete Garderobe (Level 3, 12 Sterne) + Hut anziehen.
        await _appInSpielweltStarten(tester, xp: 200, sterne: 12);
        await tester.tap(find.byKey(const Key('charakter_ankleiden_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        layoutFehlerSammeln('Garderobe freigeschaltet (${fall.name})');
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Garderobe freigeschaltet (${fall.name})',
          fall: fall,
          inhaltKeys: const [
            Key('ankleide_figur_karte'),
            Key('ankleide_auswahl_karte'),
            Key('outfit_karte_ohne'),
            Key('outfit_karte_hut'),
            Key('outfit_karte_kappe'),
            Key('outfit_karte_brille'),
          ],
        );
        await tester.tap(find.byKey(const Key('outfit_karte_hut')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        layoutFehlerSammeln('Garderobe Hut angezogen (${fall.name})');
        _sammleAk8Befunde(
          tester,
          befunde,
          wo: 'Garderobe Hut angezogen (${fall.name})',
          fall: fall,
          inhaltKeys: const [
            Key('ankleide_figur_karte'),
            Key('ankleide_auswahl_karte'),
            Key('outfit_karte_ohne'),
            Key('outfit_karte_hut'),
            Key('outfit_karte_kappe'),
            Key('outfit_karte_brille'),
          ],
        );
        if (fall.name == 'phone_quer_844x390') {
          await _foto(tester, 'ap3-08-garderobe-844x390');
        }

        waechter.stoppen();
      }

      expect(
        befunde,
        isEmpty,
        reason:
            'AK8-Befunde (${befunde.length}):\n - ${befunde.join('\n - ')}',
      );
    },
  );

  testWidgets(
    'AK9: Kein Screen mit dem früheren Overlay-Muster braucht bei den sieben '
    'Prüfgrößen Scrollen, um vollständig bedienbar zu sein',
    (tester) async {
      final befunde = <String>[];

      for (final fall in _siebenGroessen) {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        _viewportSetzen(tester, fall);

        final sprache = FakeSpeechService();
        // Start mit Level 3, 12 Sternen, 2,00 € Taschengeld: alle Garderoben-
        // Teile frei und Geldsack gefüllt, sodass jede echte Bedienung ohne
        // Scroll-Geste auf allen Screens direkt durchgespielt wird.
        await _appInSpielweltStarten(
          tester,
          sprache: sprache,
          xp: 200,
          sterne: 12,
          taschengeldCent: 200,
        );

        // 1. Spielwelt: kein Scrollzwang, Vorlesen antippbar, jeder Ort und
        //    Garderobe direkt erreichbar.
        _sammleAk9Befunde(
          tester,
          befunde,
          wo: 'Spielwelt (${fall.name})',
          fall: fall,
        );
        final vorherGesprochen = sprache.aufrufe.length;
        await tester.tap(find.byKey(const Key('hinweis-leiste')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          sprache.aufrufe.length,
          greaterThan(vorherGesprochen),
          reason:
              '${fall.name} (AK9): Hinweis-Leiste in der Spielwelt ist ohne '
              'Scrollen bedienbar.',
        );

        // 2. Spielwelt → Ort Geldstadt → Zurück.
        await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('ort_screen_geldstadt')), findsOneWidget);
        _sammleAk9Befunde(
          tester,
          befunde,
          wo: 'Ort Geldstadt (${fall.name})',
          fall: fall,
        );
        expect(
          find.byKey(const Key('spiel_karte_geldstadt_sortieren')).hitTestable(),
          findsOneWidget,
          reason:
              '${fall.name} (AK9): Minispiel-Startkarte in der Geldstadt ohne '
              'Scrollen treffbar.',
        );
        await tester.tap(find.byKey(const Key('ort_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // 3. Spielwelt → Ort Einkaufsladen → Minispiel Einkaufen (komplette
        //    Runde: Ware wählen → Bezahlen → Wechselgeld → Belohnung →
        //    Weiter → Zurück zur Spielwelt).
        await tester.tap(find.byKey(const Key('ort_karte_einkaufsladen')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ort_screen_einkaufsladen')),
          findsOneWidget,
        );
        _sammleAk9Befunde(
          tester,
          befunde,
          wo: 'Ort Einkaufsladen (${fall.name})',
          fall: fall,
        );
        await tester.tap(
          find.byKey(const Key('spiel_karte_einkaufsladen_bezahlen')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        _sammleAk9Befunde(
          tester,
          befunde,
          wo: 'Einkaufen Ware wählen (${fall.name})',
          fall: fall,
        );
        await tester.tap(find.byKey(const Key('ware_ball')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        _sammleAk9Befunde(
          tester,
          befunde,
          wo: 'Einkaufen Bezahlen (${fall.name})',
          fall: fall,
        );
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
        _sammleAk9Befunde(
          tester,
          befunde,
          wo: 'Einkaufen Wechselgeld (${fall.name})',
          fall: fall,
        );
        await ziehe(
          tester,
          find.byKey(const Key('schublade_100')),
          find.byKey(const Key('wechselgeld_fach')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await ziehe(
          tester,
          find.byKey(const Key('schublade_50')),
          find.byKey(const Key('wechselgeld_fach')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ergebnis-dialog')),
          findsOneWidget,
          reason:
              '${fall.name} (AK9): Minispiel Einkaufen lässt sich ohne Scrollen '
              'bis zum Ergebnis-Dialog durchspielen.',
        );
        await tester.tap(find.byKey(const Key('dialog-weiter')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('ort_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // 4. Spielwelt → Ort Bank (echte Einzahlung ins Sparschwein!) →
        //    Minispiel Sparabenteuer (komplette Runde: 2 € + 50 + 20 + 10 ct →
        //    Ergebnis-Dialog → Weiter → Zurück zur Spielwelt).
        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('ort_screen_bank')), findsOneWidget);
        _sammleAk9Befunde(
          tester,
          befunde,
          wo: 'Ort Bank (${fall.name})',
          fall: fall,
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
              '${fall.name} (AK9): In der Bank lässt sich eine Münze ohne '
              'Scrollen ins Sparschwein ziehen.',
        );
        await tester.tap(find.byKey(const Key('bank_minigame_karte')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        _sammleAk9Befunde(
          tester,
          befunde,
          wo: 'Sparabenteuer (${fall.name})',
          fall: fall,
        );
        for (final cent in const [200, 50, 20, 10]) {
          await ziehe(
            tester,
            find.byKey(Key('geldstueck_$cent')),
            find.byKey(const Key('sparschwein_einzahlen')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
        }
        expect(
          find.byKey(const Key('ergebnis-dialog')),
          findsOneWidget,
          reason:
              '${fall.name} (AK9): Sparabenteuer lässt sich ohne Scrollen bis '
              'zum Ergebnis-Dialog durchspielen.',
        );
        await tester.tap(find.byKey(const Key('dialog-weiter')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('ort_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // 5. Spielwelt → Garderobe: alle vier Kacheln (Hut, Kappe, Brille,
        //    Ohne) ohne Scrollen antippen → Zurück zur Spielwelt.
        await tester.tap(find.byKey(const Key('charakter_ankleiden_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('ankleide_screen')), findsOneWidget);
        _sammleAk9Befunde(
          tester,
          befunde,
          wo: 'Garderobe (${fall.name})',
          fall: fall,
        );
        for (final id in const ['hut', 'kappe', 'brille', 'ohne']) {
          await tester.tap(find.byKey(Key('outfit_karte_$id')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.byKey(Key('outfit_angelegt_$id')),
            findsOneWidget,
            reason:
                '${fall.name} (AK9): Garderoben-Kachel „$id“ ist ohne Scrollen '
                'bedienbar.',
          );
        }
        await tester.tap(find.byKey(const Key('ankleide_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason:
              '${fall.name} (AK9): Zurück aus der Garderobe führt ohne '
              'Scrollen in die Spielwelt.',
        );

        // 6. Bank mit größerem Taschengeld (18,85 €, 123,45 € wie
        //    ort_bank_viel_geld und 138,88 € mit allen 11 Euro-Nennwerten):
        //    alle Geldstücke müssen ohne Scrollen sichtbar, treffbar und per
        //    Drag ins Sparschwein einzahlbar bleiben.
        for (final (name, cent) in const [
          ('Ort Bank 18,85 €', 1885),
          ('Ort Bank viel Geld', 12345),
          ('Ort Bank alle 11 Nennwerte', 13888),
        ]) {
          await _appInSpielweltStarten(tester, taschengeldCent: cent);
          await tester.tap(find.byKey(const Key('ort_karte_bank')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          _sammleAk9Befunde(
            tester,
            befunde,
            wo: '$name (${fall.name})',
            fall: fall,
          );
          if (cent == 12345) {
            // Gestapelte 20-ct-Münze (2× auf Phone-Quer) ohne Scrollen ins
            // Sparschwein ziehen → Zähler verschwindet, Kontostand 0,20 €.
            await ziehe(
              tester,
              find.byKey(const Key('geldsack_20')).first,
              find.byKey(const Key('sparschwein_einzahlen')),
            );
            await tester.pumpAndSettle(const Duration(milliseconds: 400));
            expect(
              find.text('0,20 € / 5,00 €'),
              findsOneWidget,
              reason:
                  '${fall.name} (AK9): Gestapelte 20-ct-Münze lässt sich ohne '
                  'Scrollen aus dem vollen Geldsack einzahlen.',
            );
            if (fall.istPhoneQuer) {
              expect(
                find.byKey(const Key('geldsack_anzahl_20')),
                findsNothing,
                reason:
                    '${fall.name} (AK9): Nach Einzahlung einer der beiden '
                    '20-ct-Münzen verschwindet das 2×-Abzeichen.',
              );
              expect(
                find.text('6×'),
                findsOneWidget,
                reason:
                    '${fall.name} (AK9): Sechs 20-€-Scheine stehen als 6×-Stapel '
                    'bereit.',
              );
            }
            // Gestapelten 20-€-Schein (6× auf Phone-Quer) ohne Scrollen ins
            // Sparschwein ziehen → Sparziel-Feier schließen → 5× verbleiben.
            await ziehe(
              tester,
              find.byKey(const Key('geldsack_2000')).first,
              find.byKey(const Key('sparschwein_einzahlen')),
            );
            await tester.pumpAndSettle(const Duration(milliseconds: 400));
            expect(
              find.byKey(const Key('sparziel_feier_weiter')).hitTestable(),
              findsOneWidget,
              reason:
                  '${fall.name} (AK9): Sparziel-Feier nach 20-€-Einzahlung ist '
                  'ohne Scrollen bestätigbar.',
            );
            await tester.tap(find.byKey(const Key('sparziel_feier_weiter')));
            await tester.pumpAndSettle(const Duration(milliseconds: 400));
            // Issue „Sparziel bleibt nach der Feier bei 5 €“ (AP1): Die
            // bestätigte Feier hebt das Ziel in 5,00-€-Schritten über den
            // Stand (20,20 € = 2020 Cent) – aus 5,00 € wird 25,00 €.
            expect(
              find.text('20,20 € / 25,00 €'),
              findsOneWidget,
              reason:
                  '${fall.name} (AK9): Kontostand zeigt nach Einzahlung des '
                  'gestapelten 20-€-Scheins und bestätigter Feier '
                  '20,20 € / 25,00 € (AP1: Ziel über dem Stand).',
            );
            if (fall.istPhoneQuer) {
              expect(
                find.text('5×'),
                findsOneWidget,
                reason:
                    '${fall.name} (AK9): 20-€-Stapel zählt nach Einzahlung von '
                    '6× auf 5× herunter.',
              );
            }
          }
        }

        waechter.stoppen();
      }

      expect(
        befunde,
        isEmpty,
        reason:
            'AK9-Befunde (${befunde.length}):\n - ${befunde.join('\n - ')}',
      );
    },
  );
}

class _PruefFall {
  const _PruefFall({
    required this.name,
    required this.groesse,
    required this.insets,
    required this.istPhoneQuer,
  });

  final String name;
  final Size groesse;
  final FakeViewPadding insets;
  final bool istPhoneQuer;

  Rect get safeArea => Rect.fromLTRB(
    insets.left,
    insets.top,
    groesse.width - insets.right,
    groesse.height - insets.bottom,
  );
}

const List<_PruefFall> _siebenGroessen = [
  _PruefFall(
    name: 'tablet_hoch_800x1280',
    groesse: Size(800, 1280),
    insets: FakeViewPadding(top: 32, bottom: 48),
    istPhoneQuer: false,
  ),
  _PruefFall(
    name: 'tablet_hoch_1200x1920',
    groesse: Size(1200, 1920),
    insets: FakeViewPadding(top: 32, bottom: 48),
    istPhoneQuer: false,
  ),
  _PruefFall(
    name: 'tablet_quer_1280x800',
    groesse: Size(1280, 800),
    insets: FakeViewPadding(top: 32, bottom: 48),
    istPhoneQuer: false,
  ),
  _PruefFall(
    name: 'tablet_quer_1920x1200',
    groesse: Size(1920, 1200),
    insets: FakeViewPadding(top: 32, bottom: 48),
    istPhoneQuer: false,
  ),
  _PruefFall(
    name: 'phone_quer_844x390',
    groesse: Size(844, 390),
    insets: FakeViewPadding(left: 47, top: 24, right: 47, bottom: 34),
    istPhoneQuer: true,
  ),
  _PruefFall(
    name: 'phone_quer_926x428',
    groesse: Size(926, 428),
    insets: FakeViewPadding(left: 47, top: 24, right: 47, bottom: 34),
    istPhoneQuer: true,
  ),
  _PruefFall(
    name: 'phone_quer_736x414',
    groesse: Size(736, 414),
    insets: FakeViewPadding(left: 47, top: 24, right: 47, bottom: 34),
    istPhoneQuer: true,
  ),
];

void _viewportSetzen(WidgetTester tester, _PruefFall fall) {
  alsAufloesung(tester, fall.groesse);
  tester.view.padding = fall.insets;
  tester.view.viewPadding = fall.insets;
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
}

Future<void> _appInSpielweltStarten(
  WidgetTester tester, {
  FakeSpeechService? sprache,
  int xp = 0,
  int sterne = 0,
  int taschengeldCent = 200,
  int sparschweinCent = 0,
  List<String> orteGeschafft = const [],
}) async {
  final persistenz = InMemoryPersistence();
  final stand = GameState(
    persistenz: persistenz,
    xp: xp,
    sterne: sterne,
    taschengeldCent: taschengeldCent,
    sparschweinCent: sparschweinCent,
  );
  await stand.charakterErstellen(const Character());
  await stand.alterSetzen(8);
  for (final ort in orteGeschafft) {
    await stand.gibBelohnung(
      xpGewinn: 0,
      centGewinn: 0,
      sterneGewinn: 3,
      welt: Welt1Orte.welt,
      ort: ort,
    );
  }
  await tester.pumpWidget(
    MuenzRaketeApp(
      key: UniqueKey(),
      sound: FakeSoundService(),
      sprache: sprache ?? FakeSpeechService(),
      persistenz: persistenz,
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

bool _ueberlappt(Rect a, Rect b) {
  final schnitt = a.intersect(b);
  return !schnitt.isEmpty &&
      schnitt.width > toleranz &&
      schnitt.height > toleranz;
}

bool _liegtIn(Rect innen, Rect aussen) =>
    innen.left >= aussen.left - toleranz &&
    innen.top >= aussen.top - toleranz &&
    innen.right <= aussen.right + toleranz &&
    innen.bottom <= aussen.bottom + toleranz;

bool _istInTeilbaum(Element element, Element vorfahre) {
  if (identical(element, vorfahre)) return true;
  var gefunden = false;
  element.visitAncestorElements((e) {
    if (identical(e, vorfahre)) {
      gefunden = true;
      return false;
    }
    return true;
  });
  return gefunden;
}

Rect _transformierteBox(RenderBox box) {
  final transform = box.getTransformTo(null);
  return MatrixUtils.transformRect(transform, Offset.zero & box.size);
}

/// Sammelt alle AK8-Befunde für den aktuellen Screen, ohne beim ersten Fund
/// abzubrechen, damit alle betroffenen Screens und Prüfgrößen sichtbar werden.
void _sammleAk8Befunde(
  WidgetTester tester,
  List<String> befunde, {
  required String wo,
  required _PruefFall fall,
  required List<Key> inhaltKeys,
  bool mitFortschrittsChip = false,
}) {
  final raketeFinder = find.byKey(const Key('maskottchen'));
  final leisteFinder = find.byKey(const Key('hinweis-leiste'));
  if (raketeFinder.evaluate().length != 1) {
    befunde.add('$wo (AK8): Rakete (maskottchen) fehlt.');
    return;
  }
  if (leisteFinder.evaluate().length != 1) {
    befunde.add('$wo (AK8): Hinweis-Leiste (hinweis-leiste) fehlt.');
    return;
  }

  final leisteElement = leisteFinder.evaluate().single;
  final raketeRect = tester.getRect(raketeFinder);
  final leisteRect = tester.getRect(leisteFinder);

  final raketeBildFinder = find.descendant(
    of: raketeFinder,
    matching: find.byType(Image),
  );
  final raketeBildRect = raketeBildFinder.evaluate().length == 1
      ? _transformierteBox(tester.renderObject<RenderBox>(raketeBildFinder))
      : raketeRect;

  if (!_liegtIn(raketeRect, fall.safeArea)) {
    befunde.add(
      '$wo (AK8): Rakete ($raketeRect) liegt außerhalb der Safe Area '
      '(${fall.safeArea}).',
    );
  }
  if (!_liegtIn(leisteRect, fall.safeArea)) {
    befunde.add(
      '$wo (AK8): Hinweis-Leiste ($leisteRect) liegt außerhalb der Safe Area '
      '(${fall.safeArea}).',
    );
  }
  if (_ueberlappt(raketeRect, leisteRect) ||
      _ueberlappt(raketeBildRect, leisteRect)) {
    befunde.add(
      '$wo (AK8): Rakete ($raketeRect / $raketeBildRect) überlappt '
      'Hinweis-Leiste ($leisteRect).',
    );
  }

  if (fall.istPhoneQuer) {
    final kopfFinder = find.byKey(const Key('spiel-kopf'));
    final feldFinder = find.byKey(const Key('spiel_feld'));
    final fussFinder = find.byKey(const Key('companion_flaeche'));
    if (kopfFinder.evaluate().length == 1 &&
        feldFinder.evaluate().length == 1 &&
        fussFinder.evaluate().length == 1) {
      final kopfRect = tester.getRect(kopfFinder);
      final feldRect = tester.getRect(feldFinder);
      final fussRect = tester.getRect(fussFinder);
      if (!_liegtIn(kopfRect, fall.safeArea)) {
        befunde.add('$wo (AK8): Kopfzeile ($kopfRect) ragt aus Safe Area.');
      }
      if (!_liegtIn(fussRect, fall.safeArea)) {
        befunde.add('$wo (AK8): Fußzeile ($fussRect) ragt aus Safe Area.');
      }
      if (feldRect.top < kopfRect.bottom - toleranz) {
        befunde.add(
          '$wo (AK8): Spielbereich ($feldRect) überlappt Kopfzeile ($kopfRect).',
        );
      }
      if (feldRect.bottom > fussRect.top + toleranz) {
        befunde.add(
          '$wo (AK8): Spielbereich ($feldRect) endet nicht oberhalb der '
          'Fußzeile ($fussRect).',
        );
      }
    } else {
      befunde.add(
        '$wo (AK8): SpielGeruest-Slots (spiel-kopf/spiel_feld/companion_flaeche) '
        'nicht vollständig vorhanden.',
      );
    }
  }

  Rect? chipRect;
  if (mitFortschrittsChip) {
    final chipFinder = find.byKey(const Key('fortschritts-chip'));
    if (chipFinder.evaluate().length != 1) {
      befunde.add('$wo (AK8): Fortschritts-Chip fehlt.');
    } else {
      chipRect = tester.getRect(chipFinder);
      if (!_liegtIn(chipRect, fall.safeArea)) {
        befunde.add(
          '$wo (AK8): Fortschritts-Chip ($chipRect) liegt außerhalb der Safe '
          'Area (${fall.safeArea}).',
        );
      }
      if (_ueberlappt(chipRect, raketeRect) ||
          _ueberlappt(chipRect, raketeBildRect)) {
        befunde.add('$wo (AK8): Fortschritts-Chip überlappt Rakete.');
      }
      if (_ueberlappt(chipRect, leisteRect)) {
        befunde.add('$wo (AK8): Fortschritts-Chip überlappt Hinweis-Leiste.');
      }
    }
  }

  for (final key in inhaltKeys) {
    final finder = find.byKey(key);
    if (finder.evaluate().length != 1) {
      befunde.add('$wo (AK8): Element $key fehlt.');
      continue;
    }
    final rect = tester.getRect(finder);
    if (!_liegtIn(rect, fall.safeArea)) {
      befunde.add(
        '$wo (AK8): $key ($rect) ragt aus der Safe Area (${fall.safeArea}) '
        'hinaus.',
      );
    }
    if (_ueberlappt(raketeRect, rect) || _ueberlappt(raketeBildRect, rect)) {
      befunde.add('$wo (AK8): Rakete überlappt $key ($rect).');
    }
    if (_ueberlappt(leisteRect, rect)) {
      befunde.add('$wo (AK8): Hinweis-Leiste ($leisteRect) überlappt $key ($rect).');
    }
    if (chipRect != null && _ueberlappt(chipRect, rect)) {
      befunde.add('$wo (AK8): Fortschritts-Chip ($chipRect) überlappt $key ($rect).');
    }
  }

  final interaktive = sammleInteraktive(tester);
  for (final interaktiv in interaktive) {
    if (_ueberlappt(raketeRect, interaktiv.rect) ||
        _ueberlappt(raketeBildRect, interaktiv.rect)) {
      befunde.add(
        '$wo (AK8): Rakete überlappt bedienbares Element ${interaktiv.name} '
        '(${interaktiv.rect}).',
      );
    }
    if (!_istInTeilbaum(interaktiv.element, leisteElement) &&
        _ueberlappt(leisteRect, interaktiv.rect)) {
      befunde.add(
        '$wo (AK8): Hinweis-Leiste überlappt bedienbares Element '
        '${interaktiv.name} (${interaktiv.rect}).',
      );
    }
    if (chipRect != null && _ueberlappt(chipRect, interaktiv.rect)) {
      befunde.add(
        '$wo (AK8): Fortschritts-Chip überlappt bedienbares Element '
        '${interaktiv.name} (${interaktiv.rect}).',
      );
    }
  }
  for (var i = 0; i < interaktive.length; i++) {
    for (var j = i + 1; j < interaktive.length; j++) {
      if (_ueberlappt(interaktive[i].rect, interaktive[j].rect)) {
        befunde.add(
          '$wo (AK8): Bedienbare Elemente ${interaktive[i].name} und '
          '${interaktive[j].name} überlappen sich.',
        );
      }
    }
  }

  befunde.addAll(wortumbruchBefunde(tester, wo: wo));
  befunde.addAll(abgeschnittenBefunde(tester, wo: wo));
  befunde.addAll(ueberlappungsBefunde(tester, wo: wo));

  for (final fund in sammleTexte(tester)) {
    final unterstreichungen = fund.unterstreichungen();
    if (unterstreichungen.isNotEmpty) {
      befunde.add(
        '$wo (AK8): Fehlerstil an „${fund.kurz}“ '
        '(${unterstreichungen.join('; ')}).',
      );
    }
    if (!fund.hatMaterialVorfahren()) {
      befunde.add('$wo (AK8): „${fund.kurz}“ hat keinen Material-Vorfahren.');
    }
  }

  for (final s in sammleSichtbare(tester)) {
    if (s.art == SichtbarArt.text) {
      final ro = s.element.renderObject! as RenderParagraph;
      if (s.text!.contains('…')) {
        befunde.add('$wo (AK8): Text enthält „…“ (gekürzt): „${s.text}“.');
      }
      if (ro.didExceedMaxLines) {
        befunde.add('$wo (AK8): Text überschreitet maxLines: „${s.text}“.');
      }
      if (!enthaelt(s.rect, s.voll!)) {
        befunde.add(
          '$wo (AK8): Text „${s.text}“ ist beschnitten (voll ${s.voll}, '
          'sichtbar ${s.rect}).',
        );
      }
      if (!_liegtIn(s.voll!, fall.safeArea)) {
        befunde.add(
          '$wo (AK8): Text „${s.text}“ (${s.voll}) ragt aus der Safe Area '
          '(${fall.safeArea}) heraus.',
        );
      }
    } else if (s.art == SichtbarArt.bild) {
      if (!hatVorfahren(s.element, OverflowBox)) {
        final voll = globalesRect(s.element.renderObject!);
        if (voll != null) {
          final sichtbar = begrenztAufSicht(
            tester,
            s.element.renderObject!,
            voll,
          );
          if (sichtbar == null || !enthaelt(sichtbar, voll)) {
            befunde.add(
              '$wo (AK8): ${s.name} ist beschnitten (voll $voll, '
              'sichtbar $sichtbar).',
            );
          }
          if (!_liegtIn(voll, fall.safeArea)) {
            befunde.add(
              '$wo (AK8): ${s.name} ($voll) ragt aus der Safe Area '
              '(${fall.safeArea}) heraus.',
            );
          }
        }
      }
    }
  }
}

/// Sammelt alle AK9-Befunde für den aktuellen Screen.
void _sammleAk9Befunde(
  WidgetTester tester,
  List<String> befunde, {
  required String wo,
  required _PruefFall fall,
}) {
  final fehler = tester.takeException();
  if (fehler != null) {
    befunde.add('$wo (AK9): Layout-/Render-Exception: $fehler');
  }

  final scrollables = find.byType(Scrollable).evaluate().toList();
  if (fall.istPhoneQuer) {
    if (scrollables.isNotEmpty) {
      befunde.add(
        '$wo (AK9): Auf Phone-Quer liegt ein Scrollable im Baum '
        '(${scrollables.length}).',
      );
    }
  } else {
    for (final element in scrollables) {
      final state = (element as StatefulElement).state as ScrollableState;
      if (state.position.maxScrollExtent > toleranz) {
        befunde.add(
          '$wo (AK9): Ein Scrollable hat noch '
          '${state.position.maxScrollExtent.toStringAsFixed(1)} dp Scroll-Weg.',
        );
      }
    }
  }

  final interaktive = sammleInteraktive(tester);
  if (interaktive.isEmpty) {
    befunde.add('$wo (AK9): Keine bedienbaren Elemente gefunden.');
  }
  for (final element in interaktive) {
    if (!_liegtIn(element.rect, fall.safeArea)) {
      befunde.add(
        '$wo (AK9): ${element.name} (${element.rect}) ragt aus der Safe Area '
        '(${fall.safeArea}) heraus.',
      );
    }
    if (element.rect.width < touchMinimum - toleranz) {
      befunde.add(
        '$wo (AK9): ${element.name} ist nur ${element.rect.width} dp breit '
        '(Minimum $touchMinimum dp).',
      );
    }
    if (element.rect.height < touchMinimum - toleranz) {
      befunde.add(
        '$wo (AK9): ${element.name} ist nur ${element.rect.height} dp hoch '
        '(Minimum $touchMinimum dp).',
      );
    }
    if (element.finder.hitTestable().evaluate().length != 1) {
      befunde.add(
        '$wo (AK9): ${element.name} ist ohne Scroll-Geste nicht an seiner '
        'Mitte treffbar.',
      );
    }
  }
}

/// Bildschirmfoto nach `build/abnahme-bilder/` – kein Prüfkriterium, darf
/// keinen Test scheitern lassen.
Future<void> _foto(WidgetTester tester, String name) async {
  try {
    await fotografieren(tester, name);
  } on TestFailure catch (fehler) {
    printOnFailure('Bildschirmfoto „$name“ nicht entstanden: $fehler');
  }
}
