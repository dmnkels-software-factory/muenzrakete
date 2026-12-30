@Tags(['langsam'])
library;

import 'dart:math' show Random;

import 'package:flutter/widgets.dart' show Key;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/sound.dart' show FakeSoundService;
import 'package:muenzrakete/ui/screens/eltern/sperre_screen.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/screens/start_screen.dart';
import 'package:muenzrakete/ui/theme.dart' show buildAppTheme;

import '../helfer/alters_abfrage.dart' show charakterbogenZeigen, sperreLoesen;
import '../helfer/layout_check.dart';
import '../helfer/pruefgroessen.dart';
import '../ui/helpers/spiel_oeffnen.dart';
import '../ui/helpers/ui_checks.dart';

/// Goldens in der weiteren Prüfgröße (Issue „Testsuite verschlanken“, AP1):
/// jeder Screen noch einmal in 1280×800 ([aufloesungenLangsam]) – dieselben
/// Abläufe und Vergleichsbilder wie im normalen Lauf, nur die Auflösung ist
/// eine andere.
///
/// Diese Datei trägt das Tag `langsam` (deklariert in `dart_test.yaml`) und
/// läuft deshalb nur vor dem Release: `flutter test --tags langsam`. Der
/// normale Lauf (`flutter test --exclude-tags langsam`) vergleicht je Screen
/// genau ein Golden in der Auflösung der Zielgeräte (1920×1200) – die
/// Start-Screens, Garderobe, Minispiele, Bank und Belohnung in
/// `test/ui/goldens_test.dart`, die Spielwelt in
/// `test/ui/welt_screen_ui_test.dart`. Zusammen ist jeder Screen in jeder
/// Prüfgröße genau einmal verglichen; die Bilder bleiben unter
/// `test/ui/goldens/` (eine Golden-Stelle, siehe den Struktur-Test in
/// `test/ui/goldens_test.dart`).
///
/// Goldens aktualisieren: `flutter test --update-goldens test/langsam`.
void main() {
  /// Auflösung dieser Datei: die weitere Prüfgröße. Steht sie einmal nicht
  /// mehr allein da (neue Prüfgröße), meldet sich `.single` – dann braucht
  /// jede Prüfgröße ihre eigenen Goldens und Vergleiche in dieser Datei.
  final aufloesung = aufloesungenLangsam.single;

  group('Goldens (langsam): Start-Screens', () {
    testWidgets('Golden Charakter-Erstellung (erster Start) — quer_1280x800', (
      tester,
    ) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesung.groesse);
      await appStarten(tester);
      expect(
        find.byKey(const Key('charakter_auswahl_karte')),
        findsOneWidget,
        reason: 'Ohne Spielstand startet die App in der Charakter-Erstellung.',
      );
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Charakter-Erstellung — quer_1280x800',
      );

      await expectLater(
        find.byType(StartScreen),
        matchesGoldenFile('../ui/goldens/start_erstellung_quer_1280x800.png'),
      );
    });

    testWidgets('Golden Start-Begrüßung (mit Spielstand) — quer_1280x800', (
      tester,
    ) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesung.groesse);
      await startBegruessungOeffnen(tester);
      expect(
        find.text('Schön, dass du wieder da bist!'),
        findsOneWidget,
        reason: 'Mit Spielstand begrüßt der Start-Screen das Kind.',
      );
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Start-Begrüßung — quer_1280x800',
      );

      await expectLater(
        find.byType(StartScreen),
        matchesGoldenFile('../ui/goldens/start_begruessung_quer_1280x800.png'),
      );
    });
  });

  group('Goldens (langsam): Spielwelt', () {
    // Derselbe Ablauf wie `weltOeffnen` in welt_screen_ui_test.dart: App
    // ohne Spielstand, Start-Button, Altersabfrage – das Kind steht in der
    // Spielwelt.
    testWidgets('Spielwelt: Golden — quer_1280x800', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesung.groesse);
      await appStarten(tester);
      await erstenCharakterErstellen(tester);
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Spielwelt — quer_1280x800',
      );

      await expectLater(
        find.byKey(const Key('welt_zurueck_button')),
        matchesGoldenFile('../ui/goldens/welt_quer_1280x800.png'),
      );
    });
  });

  group('Goldens (langsam): Garderobe', () {
    testWidgets('Golden Garderobe — quer_1280x800', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesung.groesse);
      await garderobeOeffnen(tester, xp: 100); // Level 2 → Hut frei.
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Garderobe — quer_1280x800',
      );

      await expectLater(
        find.byKey(const Key('ankleide_screen')),
        matchesGoldenFile('../ui/goldens/charakter_quer_1280x800.png'),
      );
    });
  });

  group('Goldens (langsam): Minispiele', () {
    setUp(GeldstadtSortieren.rundeZuruecksetzen);

    testWidgets('Golden Ort Geldstadt — quer_1280x800', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesung.groesse);
      // Der echte Ablauf bis zum Ort: Die Kachel der Spielwelt öffnet die
      // Geldstadt mit Szene, Kosmo und der Auswahl-Karte des Minispiels.
      await ortGeldstadtOeffnen(tester);
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Ort Geldstadt — quer_1280x800',
      );

      await expectLater(
        find.byKey(const Key('ort_screen_geldstadt')),
        matchesGoldenFile('../ui/goldens/minispiel_auswahl_quer_1280x800.png'),
      );
    });

    testWidgets('Golden Geldstadt — quer_1280x800', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesung.groesse);
      await minigameOeffnen(
        tester,
        ortKartenKey: const Key('ort_karte_geldstadt'),
        spielKartenKey: const Key('spiel_karte_geldstadt_sortieren'),
        spielScreenKey: const Key('spiel_screen_geldstadt_sortieren'),
      );
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Geldstadt — quer_1280x800',
        pruefeOhneScrollable: true,
      );

      await expectLater(
        find.byKey(const Key('spiel_screen_geldstadt_sortieren')),
        matchesGoldenFile(
          '../ui/goldens/minispiel_geldstadt_quer_1280x800.png',
        ),
      );
    });

    testWidgets('Golden Einkaufsladen — quer_1280x800', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesung.groesse);
      await minigameOeffnen(
        tester,
        ortKartenKey: const Key('ort_karte_einkaufsladen'),
        spielKartenKey: const Key('spiel_karte_einkaufsladen_bezahlen'),
        spielScreenKey: const Key('spiel_screen_einkaufsladen_bezahlen'),
      );
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Einkaufsladen — quer_1280x800',
      );

      await expectLater(
        find.byKey(const Key('spiel_screen_einkaufsladen_bezahlen')),
        matchesGoldenFile(
          '../ui/goldens/minispiel_einkaufsladen_quer_1280x800.png',
        ),
      );
    });

    testWidgets('Golden Sparabenteuer — quer_1280x800', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesung.groesse);
      await minigameOeffnen(
        tester,
        ortKartenKey: const Key('ort_karte_bank'),
        spielKartenKey: const Key('bank_minigame_karte'),
        spielScreenKey: const Key('spiel_screen_sparabenteuer_werfen'),
      );
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Sparabenteuer — quer_1280x800',
      );

      await expectLater(
        find.byKey(const Key('spiel_screen_sparabenteuer_werfen')),
        matchesGoldenFile(
          '../ui/goldens/minispiel_sparabenteuer_quer_1280x800.png',
        ),
      );
    });
  });

  group('Goldens (langsam): Bank', () {
    testWidgets('Golden Bank — quer_1280x800', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesung.groesse);
      await bankOeffnen(tester);
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Bank — quer_1280x800',
      );

      await expectLater(
        find.byKey(const Key('ort_screen_bank')),
        matchesGoldenFile('../ui/goldens/bank_quer_1280x800.png'),
      );
    });

    testWidgets('Golden Bank: Sparziel-Feier — quer_1280x800', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesung.groesse);
      await bankOeffnen(tester, taschengeldCent: 500, sparzielCent: 500);
      await ziehe(
        tester,
        find.byKey(const Key('geldsack_500')),
        find.byKey(const Key('sparschwein_einzahlen')),
      );
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      expect(find.byKey(const Key('sparziel_feier')), findsOneWidget);
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Bank: Sparziel-Feier — quer_1280x800',
      );

      await expectLater(
        find.byKey(const Key('ort_screen_bank')),
        matchesGoldenFile('../ui/goldens/bank_feier_quer_1280x800.png'),
      );
    });

    // Issue „Sparziel bleibt nach der Feier bei 5 €“ (AP3, K8): derselbe
    // Ablauf wie im normalen Lauf – 11,40 € über dem 5,00-€-Ziel, Feier
    // offen, die Sparziel-Zeile links geklemmt („5,00 € / 5,00 €“).
    testWidgets(
      'Golden Bank: Sparziel-Feier über dem Ziel (Anzeige geklemmt) — quer_1280x800',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, aufloesung.groesse);
        await bankOeffnen(
          tester,
          sparschweinCent: 1140,
          sparzielCent: 500,
          sparzielUngefeiert: true,
        );
        await pumpeFuerGolden(tester);
        waechter.pruefen();
        expect(find.byKey(const Key('sparziel_feier')), findsOneWidget);
        expect(
          find.text('5,00 € / 5,00 €'),
          findsOneWidget,
          reason: 'K8: Links steht höchstens das Ziel, solange die Feier '
              'offen ist.',
        );
        erwarteErweiterteLayoutRegeln(
          tester,
          wo: 'Golden Bank: Sparziel-Feier über dem Ziel — quer_1280x800',
        );

        await expectLater(
          find.byKey(const Key('ort_screen_bank')),
          matchesGoldenFile('../ui/goldens/bank_feier_klemme_quer_1280x800.png'),
        );
      },
    );

    // Derselbe Stand nach „Juhu!“: „11,40 € / 15,00 €“ (AP1), Balken 76 %.
    testWidgets('Golden Bank: Neues Ziel nach der Feier — quer_1280x800', (
      tester,
    ) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesung.groesse);
      await bankOeffnen(
        tester,
        sparschweinCent: 1140,
        sparzielCent: 500,
        sparzielUngefeiert: true,
      );
      await tester.tap(find.byKey(const Key('sparziel_feier_weiter')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      expect(find.byKey(const Key('sparziel_feier')), findsNothing);
      expect(
        find.text('11,40 € / 15,00 €'),
        findsOneWidget,
        reason: 'K8: Nach der Feier steht der Stand gegen das neue Ziel.',
      );
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Bank: Neues Ziel nach der Feier — quer_1280x800',
      );

      await expectLater(
        find.byKey(const Key('ort_screen_bank')),
        matchesGoldenFile('../ui/goldens/bank_neues_ziel_quer_1280x800.png'),
      );
    });
  });

  group('Goldens (langsam): Belohnung', () {
    testWidgets('Golden Belohnung — quer_1280x800', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesung.groesse);
      await belohnungOeffnen(tester);
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      expect(find.byKey(const Key('belohnung')), findsOneWidget);
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Belohnung — quer_1280x800',
        pruefeOhneScrollable: true,
      );

      // Der ganze Minispiel-Screen mit der Feier darüber (dieselbe Fläche wie
      // die Minispiel-Goldens).
      await expectLater(
        find.byKey(const Key('spiel_screen_einkaufsladen_bezahlen')),
        matchesGoldenFile('../ui/goldens/belohnung_quer_1280x800.png'),
      );
    });

    testWidgets('Golden Belohnung: Level-Feier — quer_1280x800', (
      tester,
    ) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesung.groesse);
      await levelFeierOeffnen(tester);
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      expect(find.byKey(const Key('levelup_feier')), findsOneWidget);
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Belohnung: Level-Feier — quer_1280x800',
      );

      // Die Feier selbst füllt den Screen (Positioned.fill-Wurzel) – ihr
      // Golden zeigt die Spielwelt darunter mit.
      await expectLater(
        find.byKey(const Key('levelup_feier')),
        matchesGoldenFile('../ui/goldens/levelup_feier_quer_1280x800.png'),
      );
    });
  });

  // Issue „Level-Aufstieg-Feier im Querformat: Rakete verdeckt Kopfzeile“
  // (AP1, Akzeptanzkriterium 1): Die Feier hat ihr Golden in den beiden
  // Querformat-Größen des Kriteriums – 1280×800 ([aufloesung], oben in dieser
  // Datei) und 2576×1189 ([phoneQuerGross]); 1920×1200 liegt im normalen Lauf
  // (`test/ui/goldens_test.dart`).
  group('Goldens (langsam): Level-Feier', () {
    testWidgets('Golden Belohnung: Level-Feier — quer_2576x1189', (
      tester,
    ) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      setzePruefViewport(tester, phoneQuerGross);
      await levelFeierOeffnen(tester);
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      expect(find.byKey(const Key('levelup_feier')), findsOneWidget);
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Belohnung: Level-Feier — quer_2576x1189',
      );

      // Die Feier selbst füllt den Screen (Positioned.fill-Wurzel) – ihr
      // Golden zeigt die Spielwelt darunter mit.
      await expectLater(
        find.byKey(const Key('levelup_feier')),
        matchesGoldenFile('../ui/goldens/levelup_feier_quer_2576x1189.png'),
      );
    });
  });

  // UI-Überholung 2, Teil 3 – AP4 (Akzeptanzkriterium 11): Die drei
  // Phone-Quer-Größen (844×390, 926×428, 736×414 dp) mit Safe-Area-Insets
  // (oben 24, unten 34, links/rechts 47 dp) für „Münzen sortieren“ (Set 2 mit
  // vier Kisten: 5 ct, 50 ct, 1 €, 10 €) und den Ergebnis-Dialog „Geschafft!“.
  group('Goldens (langsam): Phone-Quer mit Safe-Area-Insets (AP4, AK11)', () {
    setUp(GeldstadtSortieren.rundeZuruecksetzen);

    Future<void> bereiteGeldstadtPhoneQuerVor(
      WidgetTester tester,
      Pruefgroesse groesse,
    ) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      setzePruefViewport(tester, groesse);
      await geldstadtVierKistenOeffnen(tester);
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Geldstadt (Phone-Quer) — ${groesse.name}',
        pruefeOhneScrollable: true,
      );
    }

    Future<void> bereiteBelohnungPhoneQuerVor(
      WidgetTester tester,
      Pruefgroesse groesse,
    ) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      setzePruefViewport(tester, groesse);
      await geldstadtBelohnungOeffnen(tester);
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Belohnung (Phone-Quer) — ${groesse.name}',
        pruefeOhneScrollable: true,
      );
    }

    testWidgets('Golden Geldstadt (4 Kisten) — quer_844x390', (tester) async {
      await bereiteGeldstadtPhoneQuerVor(tester, phoneQuer844);
      await expectLater(
        find.byKey(const Key('spiel_screen_geldstadt_sortieren')),
        matchesGoldenFile('../ui/goldens/minispiel_geldstadt_quer_844x390.png'),
      );
    });

    testWidgets('Golden Geldstadt (4 Kisten) — quer_926x428', (tester) async {
      await bereiteGeldstadtPhoneQuerVor(tester, phoneQuer926);
      await expectLater(
        find.byKey(const Key('spiel_screen_geldstadt_sortieren')),
        matchesGoldenFile('../ui/goldens/minispiel_geldstadt_quer_926x428.png'),
      );
    });

    testWidgets('Golden Geldstadt (4 Kisten) — quer_736x414', (tester) async {
      await bereiteGeldstadtPhoneQuerVor(tester, phoneQuer736);
      await expectLater(
        find.byKey(const Key('spiel_screen_geldstadt_sortieren')),
        matchesGoldenFile('../ui/goldens/minispiel_geldstadt_quer_736x414.png'),
      );
    });

    testWidgets('Golden Belohnung („Geschafft!“) — quer_844x390', (
      tester,
    ) async {
      await bereiteBelohnungPhoneQuerVor(tester, phoneQuer844);
      await expectLater(
        find.byKey(const Key('spiel_screen_geldstadt_sortieren')),
        matchesGoldenFile('../ui/goldens/belohnung_quer_844x390.png'),
      );
    });

    testWidgets('Golden Belohnung („Geschafft!“) — quer_926x428', (
      tester,
    ) async {
      await bereiteBelohnungPhoneQuerVor(tester, phoneQuer926);
      await expectLater(
        find.byKey(const Key('spiel_screen_geldstadt_sortieren')),
        matchesGoldenFile('../ui/goldens/belohnung_quer_926x428.png'),
      );
    });

    testWidgets('Golden Belohnung („Geschafft!“) — quer_736x414', (
      tester,
    ) async {
      await bereiteBelohnungPhoneQuerVor(tester, phoneQuer736);
      await expectLater(
        find.byKey(const Key('spiel_screen_geldstadt_sortieren')),
        matchesGoldenFile('../ui/goldens/belohnung_quer_736x414.png'),
      );
    });
  });

  // Issue „Alters-Dialog im Querformat“ (AP1, Akzeptanzkriterium 1 und 5):
  // Alters-Dialog und Charakterbogen in den weiteren Prüfgrößen 1280×800
  // ([aufloesung]) und 2576×1189 ([phoneQuerGross]); 1920×1200 liegt im
  // normalen Lauf (`test/ui/goldens_test.dart`).
  group('Goldens (langsam): Alters-Dialog', () {
    testWidgets('Golden Alters-Dialog (erster Start) — quer_1280x800', (
      tester,
    ) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesung.groesse);
      await appStarten(tester);
      await tester.tap(find.byKey(const Key('start_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('alter_karte')),
        findsOneWidget,
        reason: '„Fertig – los geht\'s!“ öffnet den Alters-Dialog.',
      );
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Alters-Dialog — quer_1280x800',
        pruefeOhneScrollable: true,
      );

      await expectLater(
        find.byType(MuenzRaketeApp),
        matchesGoldenFile('../ui/goldens/alters_dialog_quer_1280x800.png'),
      );
    });

    testWidgets('Golden Charakterbogen — quer_1280x800', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesung.groesse);
      await appStarten(tester);
      await erstenCharakterErstellen(tester);
      await charakterbogenZeigen(tester);
      expect(
        find.byKey(const Key('charakterbogen_kopf')),
        findsOneWidget,
        reason: 'Der Charakterbogen ist offen (direkt gezeigt, AP1).',
      );
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Charakterbogen — quer_1280x800',
        pruefeOhneScrollable: true,
      );

      await expectLater(
        find.byType(MuenzRaketeApp),
        matchesGoldenFile('../ui/goldens/charakterbogen_quer_1280x800.png'),
      );
    });

    // Issue „Eltern-Bereich mit Erwachsenen-Sperre …“, AP1: die Sperre mit
    // fester Aufgabe (Seed, damit das Bild fest ist) und die Eltern-Seite
    // über den echten Weg (Knopf „Für Eltern“ → Sperre lösen).
    testWidgets('Golden Sperre (Eltern-Bereich) — quer_1280x800', (
      tester,
    ) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesung.groesse);
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(),
          home: SperreScreen(random: Random(7), sound: FakeSoundService()),
        ),
      );
      expect(
        find.byKey(const Key('sperre_aufgabe')),
        findsOneWidget,
        reason: 'Die Sperre zeigt ihre Aufgabe.',
      );
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Sperre — quer_1280x800',
        pruefeOhneScrollable: true,
      );

      await expectLater(
        find.byType(SperreScreen),
        matchesGoldenFile('../ui/goldens/sperre_quer_1280x800.png'),
      );
    });

    testWidgets('Golden Eltern-Seite — quer_1280x800', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesung.groesse);
      await appStarten(tester);
      await erstenCharakterErstellen(tester);
      await tester.tap(find.byKey(const Key('eltern_knopf')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await sperreLoesen(tester);
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Eltern-Seite — quer_1280x800',
        pruefeOhneScrollable: true,
      );

      await expectLater(
        find.byType(MuenzRaketeApp),
        matchesGoldenFile('../ui/goldens/eltern_quer_1280x800.png'),
      );
    });

    testWidgets('Golden Alters-Dialog (erster Start) — quer_2576x1189', (
      tester,
    ) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      setzePruefViewport(tester, phoneQuerGross);
      await appStarten(tester);
      await tester.tap(find.byKey(const Key('start_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('alter_karte')),
        findsOneWidget,
        reason: '„Fertig – los geht\'s!“ öffnet den Alters-Dialog.',
      );
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Alters-Dialog — quer_2576x1189',
        pruefeOhneScrollable: true,
      );

      await expectLater(
        find.byType(MuenzRaketeApp),
        matchesGoldenFile('../ui/goldens/alters_dialog_quer_2576x1189.png'),
      );
    });

    testWidgets('Golden Charakterbogen — quer_2576x1189', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      setzePruefViewport(tester, phoneQuerGross);
      await appStarten(tester);
      await erstenCharakterErstellen(tester);
      await charakterbogenZeigen(tester);
      expect(
        find.byKey(const Key('charakterbogen_kopf')),
        findsOneWidget,
        reason: 'Der Charakterbogen ist offen (direkt gezeigt, AP1).',
      );
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Charakterbogen — quer_2576x1189',
        pruefeOhneScrollable: true,
      );

      await expectLater(
        find.byType(MuenzRaketeApp),
        matchesGoldenFile('../ui/goldens/charakterbogen_quer_2576x1189.png'),
      );
    });
  });
}
