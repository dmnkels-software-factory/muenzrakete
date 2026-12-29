import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Key, Size;
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/ui/screens/minigames/einkaufsladen/einkaufsladen_bezahlen.dart';

import 'ui2t2_ap8_kit.dart';
import 'ui_kit.dart';

/// Abnahme der UI-Überholung, AP5 – Layout-Messungen der Belohnungen im
/// Golden-Ablauf.
///
/// Akzeptanzkriterium 17 der Spezifikation: „Golden-Tests Belohnungen bei
/// beiden Auflösungen; committet.“ [test]
///
/// Ablauf wie für ein Kind: App öffnen → Charakter erstellen → in der
/// Spielwelt den Einkaufsladen antippen → Auswahl-Karte starten → Einkauf
/// fehlerfrei beenden (Apfel für 0,50 € mit 2 € bezahlt, Wechselgeld 1 € +
/// 50 ct geholt). Geprüft wird die Belohnungs-Karte über dem Minispiel bei
/// 800×1280 und 1920×1200, jeweils in Hoch- und Querformat; dazu einmal die
/// Level-Feier über der Spielwelt (Hochformat, kleinste Zielauflösung), wie
/// AP4 es für die Sparziel-Feier etabliert hat. Nach fester Animationsphase
/// (pumpAndSettle plus 400 ms; Sternenflug, Zähler und Konfetti sind endlich
/// und deterministisch geseedet) misst jeder Test an den Rechtecken, dass der
/// Stand der Referenz wirklich auf dem Bildschirm steht.
///
/// Issue „Spielstand sicher speichern, …“ (AP6, Akzeptanzkriterium 12): Die
/// Screenshot-Vergleiche der Belohnung und der Level-Feier liegen nur noch
/// einmal im Projekt – in `test/ui/goldens_test.dart` (Bilder
/// `test/ui/goldens/belohnung_*.png` und `levelup_feier_hoch_800x1280.png`,
/// byte-identisch mit den früheren Abnahme-Goldens). Der Ordner
/// `test/abnahme/goldens` ist entfernt. Diese Tests behalten Ablauf und
/// Messungen (Kosmo-Fläche, HUD hinter der Feier) und ziehen keinen zweiten
/// Vergleich mehr.
///
/// UI-Überholung 2, Teil 2 (AP1): Die Spielwelt hinter der Level-Feier hat
/// jetzt eine Material-Fläche – HUD- und Feier-Texte erscheinen ohne Flutters
/// Fehlerstil (gelbe doppelte Unterstreichung); das Level-Feier-Golden wurde
/// am 27.11.2026 neu erzeugt (die Belohnungs-Goldens sind unverändert).
///
/// UI-Überholung 2, Teil 2 (AP2, Kriterium 8): Die Spielwelt hinter der
/// Level-Feier zeigt die Ortskacheln im Aufbau des Entwurfs `02_welt_*`
/// (Name eine Zeile, Unterzeile, Grafik unten rechts, Raster bis zur
/// Kosmo-Leiste); das Level-Feier-Golden wurde dafür am 27.11.2026 erneut neu
/// erzeugt. Raketen-Endposition und Deckung der Feier-Karte prüft AP4.
///
/// UI-Überholung 2, Teil 2 (AP3, Kriterium 13): Die Kosmo-Sprechblase füllt
/// die Breite neben Kosmo bis zum Element rechts daneben bzw. zum Rand (vorher
/// höchstens 460 dp) – auch auf dem Screen hinter dem Abdunkler. Die
/// Baselines wurden dafür am 27.11.2026 neu erzeugt.
///
/// UI-Überholung 2, Teil 2 (AP4, Kriterien 6 und 7): Die Rakete der Level-Feier
/// ist nach dem Flug vollständig außerhalb des Bilds (vorher stand sie halb
/// über der Kopfzeile, vor der XP-Anzeige), und die Feier-Karte deckt ab –
/// keine Kachel-Ecke und kein Sparschwein der Spielwelt scheint mehr durch
/// sie hindurch. Das Level-Feier-Golden wurde dafür am 27.11.2026 neu erzeugt
/// (die Belohnungs-Goldens sind unverändert, die Belohnung ist AP5).
///
/// UI-Überholung 2, Teil 2 (AP5, Kriterium 7): Die Belohnungs-Karte deckt ab
/// – kein „Schublade“, keine Münze und kein „noch … €“ des Minispiels scheint
/// mehr durch „Geschafft!“, die Sterne und den XP-Chip hindurch (vorher
/// Farbe und Glas-Verlauf in einer Fläche, das Lila begann mit 55 %
/// Deckkraft). Kosmo sitzt mit 12 dp Abstand über der Karte statt auf ihrer
/// linken oberen Ecke. Die vier Belohnungs-Goldens wurden dafür am
/// 27.11.2026 neu erzeugt; das Level-Feier-Golden ist unverändert (AP4).
/// Die Deckung selbst prüft `ui2t2_ap5_belohnung_deckt_ab_test.dart`.
///
/// UI-Überholung 2, Teil 2 (AP8, Kriterien 14 und 5): Die Spielwelt hinter
/// der Level-Feier zeigt den neuen Fortschritts-Chip im HUD (Level-Kreis,
/// Text „Level 2 · 20/100 XP“ und Balken in der Schrift der übrigen
/// HUD-Texte; vorher XP-Text 16 dp ohne Kreis), und die drei HUD-Chips
/// stehen mit fest 12 dp Zwischenraum (vorher 8 dp; Review-Befund zu PR
/// #40). Das Level-Feier-Golden wurde dafür am 28.11.2026 neu erzeugt; vor
/// dem Vergleich prüft der Test, dass dieser Stand wirklich auf dem
/// Bildschirm steht (Messung aus dem AP8-Kit, dieselbe wie im Abnahmetest
/// `ui2t2_ap8_bank_hud_kisten_test.dart`). Die vier Belohnungs-Goldens sind
/// unverändert (die Belohnung zeigt kein HUD).
///
/// Kosmo-Layout (Issue „Kosmo überlappen interaktive Elemente und blockieren
/// Minispiele“, AP2): Der Einkaufsladen hinter der Belohnung hat seitdem die
/// reservierte Kosmo-Fläche (Hochformat Fußzeile mit Demo links und Blase bis
/// zum rechten Rand, Querformat Seitenpalte) statt der alten Fußzeile mit der
/// Demo rechts der Blase; der Hintergrund aller Goldens folgt außerdem der
/// freigegebenen Hintergrund-Änderung (`BoxFit.cover`). Die vier
/// Belohnungs-Goldens und das Level-Feier-Golden wurden dafür am 05.12.2026
/// neu erzeugt; vor dem Vergleich prüft der Test, dass Kosmos Fläche das
/// Spielfeld hinter der Belohnung nicht überlappt.
///
/// Sechs neue Welten (AP3, R6): Die Spielwelt hinter der Level-Feier zeigt
/// rechts oben den damaligen Kosmo-Knopf (48 dp, 12 dp rechts vom
/// Garderoben-Knopf) für den Charakterbogen. Das Level-Feier-Golden wurde
/// dafür am 08.12.2026 neu erzeugt; die vier Belohnungs-Goldens (über dem
/// Einkaufsladen) bleiben unverändert. Seit dem Issue „Eltern-Bereich mit
/// Erwachsenen-Sperre, Ton-Schalter und Alter fehlt“ (AP1) steht an seiner
/// Stelle der Knopf „Für Eltern“ (`eltern_knopf`); das Level-Feier-Golden
/// ist dafür erneut neu erzeugt.
void main() {
  Future<void> belohnungOeffnen(WidgetTester tester) async {
    final persistenz = InMemoryPersistence();
    final stand = GameState(persistenz: persistenz);
    await stand.charakterErstellen(const Character());
    await tester.pumpWidget(
      MuenzRaketeApp(
        sound: FakeSoundService(),
        sprache: FakeSpeechService(),
        persistenz: persistenz,
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('ort_karte_einkaufsladen')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(
      find.byKey(Key('spiel_karte_${EinkaufsladenBezahlen.idWert}')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    // Fehlerfreier Einkauf: Apfel mit der 2-€-Münze bezahlen, das Wechselgeld
    // (1 € + 50 ct) aus der Schublade holen – dann steht die Belohnung offen.
    await tester.tap(find.byKey(const Key('ware_apfel')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    Future<void> ziehe(Finder von, Finder zu) async {
      final start = tester.getCenter(von);
      final ziel = tester.getCenter(zu);
      await tester.dragFrom(start, ziel - start);
    }

    await ziehe(
      find.byKey(const Key('geldstueck_200')),
      find.byKey(const Key('kasse')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await ziehe(
      find.byKey(const Key('schublade_100')),
      find.byKey(const Key('wechselgeld_fach')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await ziehe(
      find.byKey(const Key('schublade_50')),
      find.byKey(const Key('wechselgeld_fach')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('belohnung')),
      findsOneWidget,
      reason: 'Der vollständige Einkauf endet in der Belohnungs-Feier.',
    );
  }

  /// Startet die App mit einem fälligen, noch ungefeierten Level-Aufstieg:
  /// Die Spielwelt erscheint direkt mit der Level-Feier als Overlay – wie
  /// nach „App während der Feier geschlossen“.
  Future<void> levelFeierOeffnen(WidgetTester tester) async {
    final persistenz = InMemoryPersistence();
    final stand = GameState(
      persistenz: persistenz,
      xp: 120,
      levelAufstiegAusstehend: true,
    );
    await stand.charakterErstellen(const Character());
    await tester.pumpWidget(
      MuenzRaketeApp(
        sound: FakeSoundService(),
        sprache: FakeSpeechService(),
        persistenz: persistenz,
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('levelup_feier')),
      findsOneWidget,
      reason: 'Der ungefeierte Aufstieg wird in der Spielwelt gefeiert.',
    );
  }

  for (final variant in zielAufloesungen) {
    testWidgets('AK17 Belohnung im Golden-Ablauf: Kosmos Fläche überlappt das Spielfeld '
        'hinter der Feier nicht — ${variant.name}', (tester) async {
      alsAufloesung(tester, variant.groesse);
      await belohnungOeffnen(tester);

      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      await pumpeFuerGolden(tester);
      waechter.pruefen();

      // Der Stand der Baseline (Issue „Kosmo überlappt interaktive Elemente“,
      // AP2): Der Einkaufsladen hinter der Feier hat die reservierte
      // Kosmo-Fläche außerhalb des Spielfelds – eine alte Baseline mit der
      // Fußzeile neben der Demo würde so nicht mehr gesegnet.
      final kosmoFlaeche = find.byKey(const Key('companion_flaeche'));
      final spielfeld = find.byKey(const Key('spiel_feld'));
      expect(
        kosmoFlaeche,
        findsOneWidget,
        reason: 'Hinter der Belohnung liegt die reservierte Kosmo-Fläche.',
      );
      expect(
        spielfeld,
        findsOneWidget,
        reason: 'Hinter der Belohnung liegt das Spielfeld.',
      );
      final flaecheRect = tester.getRect(kosmoFlaeche);
      final feldRect = tester.getRect(spielfeld);
      final schnitt = flaecheRect.intersect(feldRect);
      expect(
        !schnitt.isEmpty && schnitt.width > 0.5 && schnitt.height > 0.5,
        isFalse,
        reason: 'Kosmos Fläche $flaecheRect überlappt das Spielfeld $feldRect.',
      );

      // Der pixelweise Vergleich der Belohnung (der ganze Minispiel-Screen mit
      // der Feier darüber) liegt einmal in `test/ui/goldens_test.dart`
      // (AP6, Akzeptanzkriterium 12).
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason: 'Die Belohnungs-Feier steht (${variant.name}).',
      );
    });
  }

  testWidgets(
    'AK17 Level-Feier im Golden-Ablauf: Fortschritts-Chip und Kosmo-Knopf '
    'stehen in der Spielwelt dahinter — hoch_800x1280',
    (tester) async {
      alsAufloesung(tester, const Size(800, 1280));
      await levelFeierOeffnen(tester);

      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      await pumpeFuerGolden(tester);
      waechter.pruefen();

      // Der Stand der Baseline (AP8): Das HUD der Spielwelt hinter der Feier
      // trägt den Fortschritts-Chip mit Kreis „2“, „Level 2 · 20/100 XP“ und
      // Balken in der HUD-Schrift, die drei HUD-Chips 12 dp auseinander –
      // sonst würde eine alte Baseline den alten HUD-Stand segnen.
      final hud = messeHud(tester);
      final befunde = [
        ...hudBefunde(hud, level: 2, xpImLevel: 20),
        ...hudChipBefunde(hud),
      ];
      expect(
        befunde,
        isEmpty,
        reason:
            'Fortschritts-Chip im HUD hinter der Level-Feier '
            '(hoch_800x1280), Kriterien 14 und 5: ${befunde.join(' ')}',
      );
      expect(
        find.byKey(const Key('eltern_knopf')),
        findsOneWidget,
        reason: 'Die Spielwelt hinter der Feier trägt oben rechts den Knopf '
            '„Für Eltern“ (eltern_knopf) – seit dem Issue „Eltern-Bereich mit '
            'Erwachsenen-Sperre …“ (AP1) an Stelle des Kosmo-Knopfs.',
      );

      // Die Feier füllt den Screen (Positioned.fill-Wurzel) – ihr pixelweiser
      // Vergleich liegt einmal in `test/ui/goldens_test.dart` (AP6,
      // Akzeptanzkriterium 12).
      expect(
        find.byKey(const Key('levelup_feier')),
        findsOneWidget,
        reason: 'Die Level-Feier steht über der Spielwelt.',
      );
    },
  );
}
