import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/money/money.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/ui/screens/minigames/einkaufsladen/einkaufsladen_bezahlen.dart';
import 'package:muenzrakete/ui/screens/minigames/sparabenteuer/sparabenteuer_werfen.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/alters_abfrage.dart';
import '../helfer/pruefgroessen.dart';
import '../ui/helpers/spiel_oeffnen.dart' show ziehe;
import 'ui2t2_kit.dart' show fotografieren;
import 'ui_kit.dart'
    show
        LayoutWaechter,
        alsAufloesung,
        assetPfadVon,
        mitSystemleisten,
        pumpeFuerGolden;

/// Abnahme zu Issue „Belohnungsgeld zeigt ein Sparschwein, landet aber im
/// Geldbeutel“ (AP1 – Belohnung mit Geldgewinn zeigt die Münze statt des
/// Sparschweins).
///
/// Akzeptanzkriterien der Spezifikation:
///
/// - **AK1** „Gewinnt das Kind Taschengeld, zeigt das Belohnungsfenster im
///   Eintrag `belohnung_geld` dieselbe Münze wie die Geld-Anzeige oben im HUD
///   (Key `hud_geld`), in unveränderter Größe (28 kompakt, 40 sonst).“ [test]
/// - **AK2** „Wird der Geldgewinn an einer Stelle ins Sparschwein gebucht,
///   zeigt `belohnung_geld` dort weiterhin das Sparschwein-Symbol.“ [test]
///
/// Gespielt wird wie ein Kind – ein Weg über die echte Oberfläche (tippen,
/// ziehen): App öffnen → Charakter gestalten → Alter nennen → Spielwelt (hier
/// steht die Geld-Anzeige oben mit der Münze) → Einkaufsladen → Minispiel →
/// Einkauf bezahlen → Belohnungsfenster → „Weiter!“ → Ort → Spielwelt. An
/// jeder Station wird nur gelesen, was auf dem Bildschirm steht: das Bild im
/// Geld-Chip der Belohnung, seine Größe, der Betrag – und am Ende der Betrag
/// in der Geld-Anzeige des HUD.
///
/// AK2 ist an eine Bedingung gebunden („wird der Geldgewinn … ins Sparschwein
/// gebucht“). Die Vorab-Prüfung der Entwicklung und die eigene Prüfung im
/// Code sehen: `centGewinn` wird an allen drei Aufrufstellen (Einkaufsladen,
/// Geldstadt, Sparabenteuer) ausschließlich über `GameState.gibBelohnung` als
/// Taschengeld gebucht; ins Sparschwein geht nur das Spielgeld der
/// Sparabenteuer-Runde (`insSparschweinLegen`) – ein anderer Betrag, der nicht
/// in `belohnung_geld` angezeigt wird. Der AK2-Test spielt deshalb genau
/// dieses Sparabenteuer (die Situation aus dem Issue-Bildschirmfoto,
/// „+0,30 €“) und prüft, dass der angezeigte Geldgewinn im Geldbeutel landet
/// (HUD) und nur das Spielgeld im Sparschwein – die Münze also auch dort
/// zum Ort passt.
///
/// Bildschirmfotos (kein Prüfkriterium) landen nach `build/abnahme-bilder/`.
void main() {
  // Bildschirmfotos werden geschrieben, nicht verglichen (kein Kriterium).
  autoUpdateGoldenFiles = true;

  Finder key(String schluessel) => find.byKey(Key(schluessel));

  /// Das Belohnungsfenster.
  final belohnung = key('belohnung');

  /// Der Geld-Chip der Belohnung („+0,30 €“ mit Bild).
  final geldChip = key('belohnung_geld');

  /// Die Geld-Anzeige des HUD oben in der Spielwelt.
  final hudGeld = key('hud_geld');

  /// Sparschwein-Symbol.
  final sparschwein = find.byWidgetPredicate(
    (w) => w is SymbolBild && w.symbol == Symbol.sparschwein,
  );

  /// Das Bild des Geld-Chips der Belohnung.
  final bildImGeldChip = find.descendant(
    of: geldChip,
    matching: find.byType(Image),
  );

  /// Asset-Pfad des Münz-Bilds in [bereich] – dort muss genau ein `Image`
  /// liegen (sonst ist unklar, welches Bild gemeint ist).
  String bildPfad(Finder bereich, String name) {
    final bilder = find.descendant(of: bereich, matching: find.byType(Image));
    expect(bilder, findsOneWidget, reason: 'In $name liegt genau ein Bild.');
    return assetPfadVon(bilder.evaluate().single);
  }

  /// Betrag in der Geld-Anzeige des HUD („2,00 €“).
  String hudGeldText(WidgetTester tester) =>
      tester.widget<Text>(key('hud_geld_text')).data!;

  /// Startet die App wie ein Kind sie zum ersten Mal öffnet: ohne Spielstand
  /// → Charakter gestalten („Fertig – los geht's!“) → Alter nennen → Spielwelt.
  /// [persistenz] hält den Spielstand, damit er am Ende gelesen werden kann.
  Future<void> appStarten(
    WidgetTester tester,
    PersistenceService persistenz, {
    required int alter,
  }) async {
    await tester.pumpWidget(
      MuenzRaketeApp(
        sound: FakeSoundService(),
        sprache: FakeSpeechService(),
        persistenz: persistenz,
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(key('start_button'));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await alterBeantworten(tester, alter);
    expect(
      key('welt_zurueck_button'),
      findsOneWidget,
      reason: 'Nach dem Start steht das Kind in der Spielwelt.',
    );
  }

  /// Prüft den Geld-Chip der Belohnung (AK1): derselbe Bild-Pfad wie die
  /// Geld-Anzeige des HUD, in der unveränderten Größe [groesse], mit dem
  /// Betrag [betrag] daneben – und kein Sparschwein im Belohnungsfenster.
  void pruefeMuenze(
    WidgetTester tester, {
    required String wo,
    required String hudMuenze,
    required double groesse,
    required String betrag,
  }) {
    expect(
      geldChip,
      findsOneWidget,
      reason: '$wo: Der Geld-Chip (belohnung_geld) steht im Belohnungsfenster.',
    );
    expect(
      find.descendant(of: geldChip, matching: find.text(betrag)),
      findsOneWidget,
      reason: '$wo: Der Geld-Chip nennt den Geldgewinn „$betrag“.',
    );
    expect(
      bildImGeldChip,
      findsOneWidget,
      reason: '$wo (AK1): Im Geld-Chip liegt genau ein Bild.',
    );
    expect(
      assetPfadVon(bildImGeldChip.evaluate().single),
      hudMuenze,
      reason:
          '$wo (AK1): Der Geld-Chip der Belohnung zeigt dasselbe Bild wie '
          'die Geld-Anzeige oben im HUD (hud_geld).',
    );
    expect(
      tester.getSize(bildImGeldChip),
      Size.square(groesse),
      reason:
          '$wo (AK1): Die Münze im Geld-Chip ist unverändert '
          '${groesse.toInt()} dp groß.',
    );
    expect(
      find.descendant(of: belohnung, matching: sparschwein),
      findsNothing,
      reason:
          '$wo (AK1): Im Belohnungsfenster steht kein Sparschwein mehr – '
          'der Geldgewinn landet im Geldbeutel.',
    );
  }

  /// Spielt den Einkaufsladen (Kind mit 7 Jahren) wie in [spiel_oeffnen]:
  /// Apfel (1 €) mit der 2-€-Münze bezahlen, Wechselgeld (1 €) aus der
  /// Schublade holen – danach steht das Belohnungsfenster.
  Future<void> einkaufBisBelohnung(WidgetTester tester) async {
    await tester.tap(key('ort_karte_einkaufsladen'));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(key('spiel_karte_einkaufsladen_bezahlen'));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      key('spiel_screen_einkaufsladen_bezahlen'),
      findsOneWidget,
      reason: 'Die Auswahl-Karte öffnet den Einkaufsladen.',
    );
    await tester.tap(key('ware_apfel'));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await ziehe(tester, key('geldstueck_200'), key('kasse'));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      key('phase_wechselgeld'),
      findsOneWidget,
      reason: 'Zu viel gezahlt – die Wechselgeld-Phase öffnet sich.',
    );
    await ziehe(tester, key('schublade_100'), key('wechselgeld_fach'));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      belohnung,
      findsOneWidget,
      reason: 'Der vollständige Einkauf endet im Belohnungsfenster.',
    );
  }

  group('AK1: Belohnung mit Geldgewinn zeigt die Münze der Geld-Anzeige oben', () {
    // Aufrechte Variante (alle Tablet-Größen): Münze 40 dp.
    for (final groesse in pruefgroessen) {
      testWidgets(
        'Einkaufsladen gewinnen: belohnung_geld zeigt dieselbe Münze wie hud_geld, 40 dp, kein Sparschwein – der Geldgewinn steht danach in der Geld-Anzeige des HUD — ${groesse.name} (AK1)',
        (tester) async {
          alsAufloesung(tester, groesse.groesse);
          mitSystemleisten(tester);
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          final persistenz = InMemoryPersistence();

          // Erster Start → Spielwelt: Die Münze der Geld-Anzeige oben.
          await appStarten(tester, persistenz, alter: 7);
          final hudMuenze = bildPfad(
            hudGeld,
            'der Geld-Anzeige des HUD (hud_geld)',
          );
          final hudVorher = hudGeldText(tester);
          expect(
            hudMuenze,
            'assets/images/muenze_symbol.png',
            reason: 'Referenz: So rendert die Geld-Anzeige des HUD die Münze.',
          );
          expect(
            hudVorher,
            Geld.anzeigen(200),
            reason: 'Startgeld der Spielwelt laut Spezifikation (2,00 €).',
          );
          if (groesse == querKlein) {
            await fotografieren(tester, 'ap1-spielwelt-hud-muenze-1280x800');
          }

          // Einkaufsladen → Minispiel → Einkauf bezahlen → Belohnungsfenster.
          await einkaufBisBelohnung(tester);
          await pumpeFuerGolden(tester);
          expect(
            find.text('Geschafft!'),
            findsOneWidget,
            reason: 'Das Belohnungsfenster „Geschafft!“ steht.',
          );

          pruefeMuenze(
            tester,
            wo: groesse.name,
            hudMuenze: hudMuenze,
            groesse: 40,
            betrag: '+${Geld.anzeigen(EinkaufsladenBezahlen.belohnungCent)}',
          );
          await fotografieren(
            tester,
            'ap1-belohnung-geld-muenze-${groesse.name}',
          );

          // „Weiter!“ → zurück im Ort → „Zurück zur Spielwelt“: Der Gewinn
          // steht in der Geld-Anzeige oben – dem Ort, für den die Münze steht.
          await tester.tap(key('belohnung_weiter_button'));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            belohnung,
            findsNothing,
            reason: '„Weiter!“ schließt das Belohnungsfenster.',
          );
          expect(
            key('ort_screen_einkaufsladen'),
            findsOneWidget,
            reason: '„Weiter!“ führt zurück in den Einkaufsladen.',
          );
          await tester.tap(key('ort_zurueck_button'));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            key('welt_zurueck_button'),
            findsOneWidget,
            reason: '„Zurück zur Spielwelt“ führt in die Spielwelt.',
          );
          expect(
            bildPfad(hudGeld, 'der Geld-Anzeige des HUD (hud_geld)'),
            hudMuenze,
            reason:
                '${groesse.name}: Die Geld-Anzeige oben zeigt unverändert '
                'die Münze.',
          );
          expect(
            hudGeldText(tester),
            Geld.anzeigen(200 + EinkaufsladenBezahlen.belohnungCent),
            reason:
                '${groesse.name}: Der Geldgewinn (${Geld.anzeigen(EinkaufsladenBezahlen.belohnungCent)}) ist in der Geld-Anzeige des HUD angekommen – dort, wo die '
                'Münze des Belohnungsfensters hinzeigt.',
          );
          waechter.pruefen();
        },
      );
    }

    // Kompakte Variante (Phone-Quer unter 520 dp Höhe): Münze 28 dp.
    testWidgets(
      'Einkaufsladen gewinnen im kompakten Querformat: belohnung_geld zeigt dieselbe Münze wie hud_geld, 28 dp, kein Sparschwein — ${phoneQuer844.name} (AK1)',
      (tester) async {
        alsAufloesung(tester, phoneQuer844.groesse);
        final insets = phoneQuer844.insets;
        final leisten = FakeViewPadding(
          left: insets.left,
          top: insets.top,
          right: insets.right,
          bottom: insets.bottom,
        );
        tester.view.padding = leisten;
        tester.view.viewPadding = leisten;
        addTearDown(tester.view.resetPadding);
        addTearDown(tester.view.resetViewPadding);
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        final persistenz = InMemoryPersistence();

        await appStarten(tester, persistenz, alter: 7);
        final hudMuenze = bildPfad(
          hudGeld,
          'der Geld-Anzeige des HUD (hud_geld)',
        );

        await einkaufBisBelohnung(tester);
        await pumpeFuerGolden(tester);
        expect(
          key('belohnung_karte'),
          findsOneWidget,
          reason: 'Das Belohnungsfenster steht (kompakte Karte).',
        );

        pruefeMuenze(
          tester,
          wo: phoneQuer844.name,
          hudMuenze: hudMuenze,
          groesse: 28,
          betrag: '+${Geld.anzeigen(EinkaufsladenBezahlen.belohnungCent)}',
        );
        await fotografieren(
          tester,
          'ap1-belohnung-geld-muenze-${phoneQuer844.name}',
        );

        await tester.tap(key('belohnung_weiter_button'));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          key('ort_zurueck_button'),
          findsOneWidget,
          reason: '„Weiter!“ führt zurück in den Einkaufsladen.',
        );
        await tester.tap(key('ort_zurueck_button'));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          hudGeldText(tester),
          Geld.anzeigen(200 + EinkaufsladenBezahlen.belohnungCent),
          reason:
              '${phoneQuer844.name}: Der Geldgewinn ist in der '
              'Geld-Anzeige des HUD angekommen.',
        );
        waechter.pruefen();
      },
    );
  });

  testWidgets(
    'Sparabenteuer gewinnen – das einzige Minispiel, das Geld ins Sparschwein legt: belohnung_geld zeigt für den Geldgewinn (+0,30 €) die Münze, der Gewinn landet im HUD, nur das Spielgeld der Runde (3,00 €) im Sparschwein — quer_1280x800 (AK2)',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      mitSystemleisten(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      final persistenz = InMemoryPersistence();

      // Erster Start → Spielwelt.
      await appStarten(tester, persistenz, alter: 7);
      final hudMuenze = bildPfad(
        hudGeld,
        'der Geld-Anzeige des HUD (hud_geld)',
      );
      expect(hudGeldText(tester), Geld.anzeigen(200));

      // Spielwelt → Bank → „Sparabenteuer“.
      await tester.tap(key('ort_karte_bank'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await tester.tap(key('spiel_karte_sparabenteuer_werfen'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        key('spiel_screen_sparabenteuer_werfen'),
        findsOneWidget,
        reason: 'Die Auswahl-Karte öffnet das Sparabenteuer.',
      );

      // Runde des 7-jährigen Kindes (AP7): 3,00 € aus 2 € und 1 €; die 5-€-Münze
      // ist die Ablenk-Münze. Der letzte Wurf feiert das Runden-Ziel.
      await ziehe(tester, key('geldstueck_200'), key('sparschwein_einzahlen'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.text('noch 1,00 €'),
        findsOneWidget,
        reason: '2 € im Runden-Schwein – es fehlt noch 1 €.',
      );
      await ziehe(tester, key('geldstueck_100'), key('sparschwein_einzahlen'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        belohnung,
        findsOneWidget,
        reason: 'Der letzte Wurf öffnet das Belohnungsfenster.',
      );
      await pumpeFuerGolden(tester);
      expect(
        find.text('Sparziel erreicht!'),
        findsOneWidget,
        reason:
            'Das Belohnungsfenster feiert das Runden-Sparziel '
            '(das Bildschirmfoto des Issues: „+0,30 €“).',
      );

      // Der Geldgewinn der Belohnung ist Taschengeld – die Münze passt.
      pruefeMuenze(
        tester,
        wo: 'Sparabenteuer',
        hudMuenze: hudMuenze,
        groesse: 40,
        betrag: '+${Geld.anzeigen(SparAbenteuerWerfen.belohnungCent)}',
      );
      await fotografieren(
        tester,
        'ap1-sparabenteuer-belohnung-muenze-1280x800',
      );

      // Der gespeicherte Spielstand: Der angezeigte Geldgewinn ist im
      // Taschengeld (der Geldbeutel – HUD), im Sparschwein liegt nur das
      // Spielgeld der Runde, ein anderer Betrag.
      final stand = await GameState.laden(persistenz);
      expect(
        stand.taschengeldCent,
        200 + SparAbenteuerWerfen.belohnungCent,
        reason:
            'Der Geldgewinn der Belohnung (${Geld.anzeigen(SparAbenteuerWerfen.belohnungCent)}) ist als Taschengeld gebucht – genau der Betrag neben der Münze.',
      );
      expect(
        stand.sparschweinCent,
        300,
        reason:
            'Im Sparschwein liegt nur das Spielgeld der Runde (3,00 €) – '
            'der Geldgewinn wird nirgends ins Sparschwein gebucht.',
      );

      // „Weiter!“ → Bank zeigt das Spielgeld im Schwein; zurück in die
      // Spielwelt zeigt das HUD den Geldgewinn.
      await tester.tap(key('belohnung_weiter_button'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        key('ort_screen_bank'),
        findsOneWidget,
        reason: '„Weiter!“ führt zurück in die Bank.',
      );
      expect(
        find.byKey(const Key('sparziel_betrag')),
        findsOneWidget,
        reason: 'Die Bank zeigt den Füllstand des Sparschweins.',
      );
      expect(
        tester.widget<Text>(key('sparziel_betrag')).data,
        '${Geld.anzeigen(300)} / ${Geld.anzeigen(500)}',
        reason:
            'Im Sparschwein steht das Spielgeld der Runde (3,00 € von '
            '5,00 €) – nicht der Geldgewinn der Belohnung.',
      );
      await tester.tap(key('ort_zurueck_button'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        key('welt_zurueck_button'),
        findsOneWidget,
        reason: '„Zurück zur Spielwelt“ führt in die Spielwelt.',
      );
      expect(
        bildPfad(hudGeld, 'der Geld-Anzeige des HUD (hud_geld)'),
        hudMuenze,
        reason: 'Die Geld-Anzeige oben zeigt unverändert die Münze.',
      );
      expect(
        hudGeldText(tester),
        Geld.anzeigen(200 + SparAbenteuerWerfen.belohnungCent),
        reason:
            'Der Geldgewinn der Belohnung (${Geld.anzeigen(SparAbenteuerWerfen.belohnungCent)}) ist in der Geld-Anzeige des HUD angekommen – die Münze im '
            'Belohnungsfenster zeigt auf diesen Ort.',
      );
      waechter.pruefen();
    },
  );
}
