import 'dart:io';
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
import 'helpers/spiel_oeffnen.dart';
import 'helpers/ui_checks.dart';

/// Golden-Tests der Entwicklung – alle Screens mit Screenshot-Vergleich in
/// einer Datei (früher sechs Dateien `*_golden_test.dart`: weniger
/// Kompilier- und Startaufwand im `flutter test`-Lauf, gleiche Prüfungen).
///
/// Seit dem Issue „Testsuite verschlanken“ (AP1) steht hier je Screen genau
/// ein Golden, in der Auflösung der Zielgeräte (1920×1200,
/// [aufloesungNormal]) – das ist der normale Lauf
/// (`flutter test --exclude-tags langsam`). Die Vergleiche in der weiteren
/// Prüfgröße (1280×800) tragen das Tag `langsam` und liegen in
/// `test/langsam/goldens_langsam_test.dart`: Sie laufen nur vor dem Release
/// (`flutter test --tags langsam`), und jede Prüfgröße wird weiter
/// verglichen. Die Spielwelt (`welt_*`) hat ihr Golden wie bisher in
/// `welt_screen_ui_test.dart`.
///
/// Screenshot-Vergleich nach Ende aller Animationen bei fester Phase: Vor
/// dem Vergleich wird auf eine feste Animationsphase gepumpt
/// ([pumpeFuerGolden]); Entry- und Feier-Animationen sind endlich und nutzen
/// nur transform/opacity.
///
/// Inhalte:
/// - Start-Screens (UI-Überholung 2, Teil 2 – AP10, Akzeptanzkriterium 17):
///   `start_erstellung` – erster Start ohne Spielstand, Standard-Charakter;
///   `start_begruessung` – Spielstand ohne Fortschritt über den Haus-Knopf.
/// - Charakter-Screen „Garderobe“ (UI-Überholung AP3, Kriterium 11): Level-2-
///   Spielstand – der Hut ist freigeschaltet, Kappe und Brille zeigen Schloss
///   und Bedingung; nichts ist angezogen.
/// - Minispiel-Screens (UI-Überholung AP2, Kriterium 8): die Geldstadt in
///   Phase 1 (Zuordnen) steht für die Sortier-Phase mit denselben Bausteinen
///   (Kiste/Fach sind beide GameDropZone); dazu der Ort Geldstadt mit der
///   Auswahl-Karte des Minispiels.
/// - Bank-Screen „Sparschwein/Bank“ (UI-Überholung AP4, Kriterium 14):
///   Spielstand mit 2,00 € Taschengeld, leerem Sparschwein und 5,00-€-Sparziel
///   – dazu die Sparziel-Feier; seit Issue „Sparziel bleibt nach der Feier
///   bei 5 €“ (AP3, K8) außerdem die Feier über einem Stand über dem Ziel
///   (Anzeige links geklemmt: „5,00 € / 5,00 €“) und die Bank mit dem neuen
///   Ziel nach der Feier („11,40 € / 15,00 €“).
/// - Belohnungs-Momente (UI-Überholung AP5, Kriterium 17): kompletter Einkauf
///   (Apfel, mit 2 € bezahlt, Wechselgeld geholt) ohne Fehler → drei Sterne,
///   volle XP- und Geld-Zähler; dazu die Level-Feier über der Spielwelt.
///
/// Eine Stelle für die Goldens (Issue „Spielstand sicher speichern, …“, AP6,
/// Akzeptanzkriterien 11 und 12): Vergleichsbilder liegen im ganzen Projekt
/// ausschließlich unter `test/ui/goldens/`, und jeder Screen wird in jeder
/// Prüfgröße genau einmal gerendert und verglichen. Der Ort Geldstadt
/// (`minispiel_auswahl_*`) stand bisher nur in der Abnahme-Suite (dort die
/// ganze Orts-Ansicht, hier nur die Karte allein); seine vier Vergleichsbilder
/// sind unverändert hierher übernommen und ersetzen die Karten-Aufnahme. Die
/// Spielwelt (`welt_*` in `welt_screen_ui_test.dart`) hat ihr Golden
/// ebenfalls nur hier in `test/ui`. Der Struktur-Test am Anfang der Datei
/// hält das für die Suite der Entwicklung fest (alles unter `test/` außer
/// `test/abnahme/`): keine zweite Golden-Stelle, keine PNG außerhalb von
/// `test/ui/goldens/`, jede Datei genau ein Vergleich, keine Referenz ins
/// Leere, kein Analyzer als Prozess. Die Abnahme-Suite (Rolle Test) vergleicht
/// keine Goldens mehr: Die Doppelten unter `test/abnahme/goldens/` (34
/// Dateien) und der Analyzer-Test `ui2_analyze_ohne_befunde_test.dart` sind
/// entfernt, ihre doppelten Vergleiche ebenfalls. Projektweit prüft das
/// seitdem `test/abnahme/testsuite_ap6_goldens_eine_stelle_test.dart` (eine
/// Golden-Stelle, keine byte-identischen Doppelten, jede Golden-Datei genau
/// eine Testdatei); `test/abnahme/testsuite_ap6_kein_analyze_test.dart`, dass
/// keine Dart-Datei unter `test/` den Analyzer als Prozess startet.
///
/// Goldens aktualisieren: `flutter test --update-goldens test/ui` (normaler
/// Lauf) bzw. `flutter test --update-goldens test/langsam` (langsame
/// Prüfgröße).
void main() {
  test('Goldens der Entwicklung liegen nur unter test/ui/goldens, jede Datei '
      'gehört zu genau einem laufenden Vergleich, und kein Test der Entwicklung '
      'startet den Analyzer (Issue „Spielstand sicher speichern“, AP6 – '
      'AK11/AK12)', () {
    final wurzel = _projektVerzeichnis().path;
    String relativ(FileSystemEntity eintrag) =>
        eintrag.path.substring(wurzel.length + 1).replaceAll('\\', '/');
    // Zuständigkeit: Unter test/abnahme/ liegt die Suite der Rolle Test;
    // dieser Test hält die Struktur für alles andere unter test/ fest.
    final eintraege = Directory('$wurzel/test')
        .listSync(recursive: true)
        .where((eintrag) => !relativ(eintrag).startsWith('test/abnahme/'))
        .toList();
    List<File> dateien(String endung) => eintraege
        .whereType<File>()
        .where((datei) => datei.path.endsWith(endung))
        .toList();

    // (a) Eine Stelle: unter test/ (ohne die Abnahme-Suite) gibt es nur
    //     den Golden-Ordner test/ui/goldens und keine PNG außerhalb von ihm.
    final goldenOrdner =
        eintraege
            .whereType<Directory>()
            .map(relativ)
            .where((pfad) => pfad.endsWith('/goldens'))
            .toList()
          ..sort();
    expect(
      goldenOrdner,
      ['test/ui/goldens'],
      reason:
          'Vergleichsbilder der Entwicklung liegen nur in '
          'test/ui/goldens (AK12) – ein zweiter Golden-Ordner ist ein '
          'Doppel: ${goldenOrdner.join(', ')}',
    );
    final pngs = dateien('.png').map(relativ).toList()..sort();
    final fremde = pngs
        .where((pfad) => !pfad.startsWith('test/ui/goldens/'))
        .toList();
    expect(
      fremde,
      isEmpty,
      reason:
          'Unter test/ (ohne die Abnahme-Suite) liegen Vergleichsbilder '
          'nur in test/ui/goldens (AK12); diese PNG liegen daneben: '
          '${fremde.join(', ')}',
    );
    final goldens = pngs
        .where((pfad) => pfad.startsWith('test/ui/goldens/'))
        .toList();

    // (b) Genau einmal: Jede Golden-Datei wird in genau einer Testdatei
    //     der Entwicklung verglichen, und jede Referenz trifft eine Datei.
    //     Die Abnahmetests (Rolle Test) vergleichen seit dem Zusammenlegen
    //     keine Goldens mehr (AK12) – projektweit prüft das
    //     test/abnahme/testsuite_ap6_goldens_eine_stelle_test.dart; sie
    //     zählen hier nicht.
    final vergleicht = <String, Set<String>>{}; // Golden → Testdateien
    final muster = <({String datei, RegExp ausdruck})>[];
    for (final datei in dateien('.dart')) {
      final pfad = relativ(datei);
      // Nur ausführbarer Code zählt: Kommentar- und Dokumentationszeilen
      // dürfen keine Referenz vortäuschen.
      final code = datei
          .readAsStringSync()
          .split('\n')
          .where((zeile) => !zeile.trimLeft().startsWith('//'))
          .join('\n');
      final ordner = pfad.split('/')..removeLast();
      for (final treffer in _goldenAufruf.allMatches(code)) {
        final literal = treffer.group(1)!;
        // Fotos nach build/abnahme-bilder sind kein Vergleich (werden immer
        // geschrieben, nichts committet).
        if (literal.contains('abnahme-bilder')) continue;
        final ziel = _normalisieren([...ordner, ...literal.split('/')]);
        muster.add((
          datei: pfad,
          ausdruck: RegExp('^${_goldenMuster(ziel)}\$'),
        ));
      }
    }
    for (final eintrag in muster) {
      for (final golden in goldens) {
        if (eintrag.ausdruck.hasMatch(golden)) {
          vergleicht.putIfAbsent(golden, () => <String>{}).add(eintrag.datei);
        }
      }
    }
    final ohne = goldens
        .where((golden) => !vergleicht.containsKey(golden))
        .toList();
    expect(
      ohne,
      isEmpty,
      reason:
          'Jede Golden-Datei gehört zu einem laufenden Vergleich '
          '(AK12): ${ohne.join(', ')}',
    );
    final doppelt = goldens
        .where((golden) => (vergleicht[golden]?.length ?? 0) > 1)
        .toList();
    expect(
      doppelt,
      isEmpty,
      reason:
          'Jedes Golden wird in genau einer Testdatei verglichen, '
          'derselbe Screen nicht doppelt gerendert (AK12): '
          '${doppelt.map((g) => '$g ← ${vergleicht[g]!.join(', ')}').join('; ')}',
    );
    final insLeere = muster
        .where((eintrag) => !goldens.any(eintrag.ausdruck.hasMatch))
        .map((eintrag) => eintrag.datei)
        .toSet()
        .toList();
    expect(
      insLeere,
      isEmpty,
      reason:
          'Ein Golden-Vergleich zeigt auf keine vorhandene Datei '
          '(AK12): ${insLeere.join(', ')}',
    );

    // (c) Kein Analyzer als Prozess in der Suite der Entwicklung:
    //     `flutter analyze` führt die Factory separat aus (AK11); ein Test,
    //     der ihn startet, kostet den Kaltstart des Analyzers in jedem
    //     Testlauf.
    final prozess = RegExp(r'\bProcess\.(run|start|runSync|startSync)\s*\(');
    final analyzeArgument = RegExp(r'''['"]analyze['"]''');
    final starter = <String>[];
    for (final datei in dateien('.dart')) {
      final inhalt = datei.readAsStringSync();
      if (prozess.hasMatch(inhalt) && analyzeArgument.hasMatch(inhalt)) {
        starter.add(relativ(datei));
      }
    }
    expect(
      starter,
      isEmpty,
      reason:
          'Kein Test der Entwicklung startet flutter analyze als Prozess '
          '(AK11): ${starter.join(', ')}',
    );
  });

  group('Goldens: Start-Screens', () {
    testWidgets('Golden Charakter-Erstellung (erster Start) — quer_1920x1200', (
      tester,
    ) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesungNormal.groesse);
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
        wo: 'Golden Charakter-Erstellung — quer_1920x1200',
      );

      await expectLater(
        find.byType(StartScreen),
        matchesGoldenFile('goldens/start_erstellung_quer_1920x1200.png'),
      );
    });

    testWidgets('Golden Start-Begrüßung (mit Spielstand) — quer_1920x1200', (
      tester,
    ) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesungNormal.groesse);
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
        wo: 'Golden Start-Begrüßung — quer_1920x1200',
      );

      await expectLater(
        find.byType(StartScreen),
        matchesGoldenFile('goldens/start_begruessung_quer_1920x1200.png'),
      );
    });
  });

  // Issue „Alters-Dialog im Querformat“ (AP1, Akzeptanzkriterium 1 und 5):
  // Alters-Dialog und Charakterbogen haben seit dem Fix eigene Goldens – wie
  // jeder Screen im normalen Lauf genau eines, in der Auflösung der Zielgeräte
  // (1920×1200). Die weiteren Prüfgrößen des Kriteriums (1280×800 und
  // 2576×1189, Phone-Quer) liegen im langsamen Lauf
  // (`test/langsam/goldens_langsam_test.dart`); eine Hochformat-Größe
  // (800×1280) ist seit „AP7 – Hochformat-Prüfungen entfernen“ im Golden-Set
  // nicht mehr erlaubt – dort prüfen die Widget-Tests die Recte.
  group('Goldens: Alters-Dialog', () {
    testWidgets('Golden Alters-Dialog (erster Start) — quer_1920x1200', (
      tester,
    ) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesungNormal.groesse);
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
        wo: 'Golden Alters-Dialog — quer_1920x1200',
        pruefeOhneScrollable: true,
      );

      await expectLater(
        find.byType(MuenzRaketeApp),
        matchesGoldenFile('goldens/alters_dialog_quer_1920x1200.png'),
      );
    });

    testWidgets('Golden Charakterbogen — quer_1920x1200', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesungNormal.groesse);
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
        wo: 'Golden Charakterbogen — quer_1920x1200',
        pruefeOhneScrollable: true,
      );

      await expectLater(
        find.byType(MuenzRaketeApp),
        matchesGoldenFile('goldens/charakterbogen_quer_1920x1200.png'),
      );
    });
  });

  // Issue „Eltern-Bereich mit Erwachsenen-Sperre …“, AP1 (Entwurf: Goldens
  // für Sperre mit festem Seed und Eltern-Seite in der Fassung des Pakets).
  group('Goldens: Eltern-Bereich', () {
    testWidgets('Golden Sperre (Eltern-Bereich) — quer_1920x1200', (
      tester,
    ) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesungNormal.groesse);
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
        wo: 'Golden Sperre — quer_1920x1200',
        pruefeOhneScrollable: true,
      );

      await expectLater(
        find.byType(SperreScreen),
        matchesGoldenFile('goldens/sperre_quer_1920x1200.png'),
      );
    });

    testWidgets('Golden Eltern-Seite — quer_1920x1200', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesungNormal.groesse);
      await appStarten(tester);
      await erstenCharakterErstellen(tester);
      await tester.tap(find.byKey(const Key('eltern_knopf')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await sperreLoesen(tester);
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Eltern-Seite — quer_1920x1200',
        pruefeOhneScrollable: true,
      );

      await expectLater(
        find.byType(MuenzRaketeApp),
        matchesGoldenFile('goldens/eltern_quer_1920x1200.png'),
      );
    });
  });

  group('Goldens: Garderobe', () {
    testWidgets('Golden Garderobe — quer_1920x1200', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesungNormal.groesse);
      await garderobeOeffnen(tester, xp: 100); // Level 2 → Hut frei.
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Garderobe — quer_1920x1200',
      );

      await expectLater(
        find.byKey(const Key('ankleide_screen')),
        matchesGoldenFile('goldens/charakter_quer_1920x1200.png'),
      );
    });
  });

  group('Goldens: Minispiele', () {
    setUp(GeldstadtSortieren.rundeZuruecksetzen);

    testWidgets('Golden Ort Geldstadt — quer_1920x1200', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesungNormal.groesse);
      // Der echte Ablauf bis zum Ort: Die Kachel der Spielwelt öffnet die
      // Geldstadt mit Szene, Kosmo und der Auswahl-Karte des Minispiels.
      await ortGeldstadtOeffnen(tester);
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Ort Geldstadt — quer_1920x1200',
      );

      await expectLater(
        find.byKey(const Key('ort_screen_geldstadt')),
        matchesGoldenFile('goldens/minispiel_auswahl_quer_1920x1200.png'),
      );
    });

    testWidgets('Golden Geldstadt — quer_1920x1200', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesungNormal.groesse);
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
        wo: 'Golden Geldstadt — quer_1920x1200',
        pruefeOhneScrollable: true,
      );

      await expectLater(
        find.byKey(const Key('spiel_screen_geldstadt_sortieren')),
        matchesGoldenFile('goldens/minispiel_geldstadt_quer_1920x1200.png'),
      );
    });

    testWidgets('Golden Einkaufsladen — quer_1920x1200', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesungNormal.groesse);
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
        wo: 'Golden Einkaufsladen — quer_1920x1200',
      );

      await expectLater(
        find.byKey(const Key('spiel_screen_einkaufsladen_bezahlen')),
        matchesGoldenFile('goldens/minispiel_einkaufsladen_quer_1920x1200.png'),
      );
    });

    testWidgets('Golden Sparabenteuer — quer_1920x1200', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesungNormal.groesse);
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
        wo: 'Golden Sparabenteuer — quer_1920x1200',
      );

      await expectLater(
        find.byKey(const Key('spiel_screen_sparabenteuer_werfen')),
        matchesGoldenFile('goldens/minispiel_sparabenteuer_quer_1920x1200.png'),
      );
    });
  });

  group('Goldens: Bank', () {
    testWidgets('Golden Bank — quer_1920x1200', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesungNormal.groesse);
      await bankOeffnen(tester);
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Bank — quer_1920x1200',
      );

      await expectLater(
        find.byKey(const Key('ort_screen_bank')),
        matchesGoldenFile('goldens/bank_quer_1920x1200.png'),
      );
    });

    testWidgets('Golden Bank: Sparziel-Feier — quer_1920x1200', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesungNormal.groesse);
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
        wo: 'Golden Bank: Sparziel-Feier — quer_1920x1200',
      );

      await expectLater(
        find.byKey(const Key('ort_screen_bank')),
        matchesGoldenFile('goldens/bank_feier_quer_1920x1200.png'),
      );
    });

    // Issue „Sparziel bleibt nach der Feier bei 5 €“ (AP3, K8): Der Fall aus
    // dem Issue – 11,40 € im Schwein über dem 5,00-€-Ziel, Feier offen. Die
    // Sparziel-Zeile zeigt links nie mehr als das Ziel („5,00 € / 5,00 €“
    // statt „11,40 € / 5,00 €“), der Balken bleibt voll.
    testWidgets(
      'Golden Bank: Sparziel-Feier über dem Ziel (Anzeige geklemmt) — quer_1920x1200',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, aufloesungNormal.groesse);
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
        expect(
          find.text('11,40 € / 5,00 €'),
          findsNothing,
          reason: 'K8: Der Stand über dem Ziel erscheint links nicht.',
        );
        erwarteErweiterteLayoutRegeln(
          tester,
          wo: 'Golden Bank: Sparziel-Feier über dem Ziel — quer_1920x1200',
        );

        await expectLater(
          find.byKey(const Key('ort_screen_bank')),
          matchesGoldenFile('goldens/bank_feier_klemme_quer_1920x1200.png'),
        );
      },
    );

    // Derselbe Stand nach „Juhu!“: Das Ziel liegt in 5,00-€-Schritten über
    // dem Stand (AP1) – „11,40 € / 15,00 €“, Balken bei 76 %.
    testWidgets('Golden Bank: Neues Ziel nach der Feier — quer_1920x1200', (
      tester,
    ) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesungNormal.groesse);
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
        wo: 'Golden Bank: Neues Ziel nach der Feier — quer_1920x1200',
      );

      await expectLater(
        find.byKey(const Key('ort_screen_bank')),
        matchesGoldenFile('goldens/bank_neues_ziel_quer_1920x1200.png'),
      );
    });
  });

  group('Goldens: Belohnung', () {
    testWidgets('Golden Belohnung — quer_1920x1200', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesungNormal.groesse);
      await belohnungOeffnen(tester);
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      expect(find.byKey(const Key('belohnung')), findsOneWidget);
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Belohnung — quer_1920x1200',
        pruefeOhneScrollable: true,
      );

      // Der ganze Minispiel-Screen mit der Feier darüber (dieselbe Fläche wie
      // die Minispiel-Goldens aus AP2).
      await expectLater(
        find.byKey(const Key('spiel_screen_einkaufsladen_bezahlen')),
        matchesGoldenFile('goldens/belohnung_quer_1920x1200.png'),
      );
    });

    testWidgets('Golden Belohnung: Level-Feier — quer_1920x1200', (
      tester,
    ) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, aufloesungNormal.groesse);
      await levelFeierOeffnen(tester);
      await pumpeFuerGolden(tester);
      waechter.pruefen();
      expect(find.byKey(const Key('levelup_feier')), findsOneWidget);
      erwarteErweiterteLayoutRegeln(
        tester,
        wo: 'Golden Belohnung: Level-Feier — quer_1920x1200',
      );

      // Die Feier selbst füllt den Screen (Positioned.fill-Wurzel) – ihr
      // Golden zeigt die Spielwelt darunter mit.
      await expectLater(
        find.byKey(const Key('levelup_feier')),
        matchesGoldenFile('goldens/levelup_feier_quer_1920x1200.png'),
      );
    });
  });
}

/// `matchesGoldenFile('<literal>')` – erstes Zeichenketten-Literal des Aufrufs
/// (über Zeilenumbrüche hinweg).
final _goldenAufruf = RegExp(r'''matchesGoldenFile\(\s*['"]([^'"]*)['"]''');

/// Projektverzeichnis (mit `pubspec.yaml`), von `flutter test` aus nach oben
/// gesucht.
Directory _projektVerzeichnis() {
  var verzeichnis = Directory.current.absolute;
  while (true) {
    if (File('${verzeichnis.path}/pubspec.yaml').existsSync()) {
      return verzeichnis;
    }
    final eltern = verzeichnis.parent;
    if (eltern.path == verzeichnis.path) {
      fail(
        'Kein Projektverzeichnis mit pubspec.yaml oberhalb von '
        '${Directory.current.path} gefunden.',
      );
    }
    verzeichnis = eltern;
  }
}

/// Löst `.`- und `..`-Segmente auf und setzt die Teile mit `/` zusammen.
String _normalisieren(List<String> teile) {
  final stapel = <String>[];
  for (final teil in teile) {
    if (teil.isEmpty || teil == '.') continue;
    if (teil == '..') {
      stapel.removeLast();
      continue;
    }
    stapel.add(teil);
  }
  return stapel.join('/');
}

/// RegExp-Muster für einen Golden-Pfad (projektrelativ, ohne `$` am Ende):
/// Zeichen mit Regex-Bedeutung werden maskiert; eine Interpolation (`${…}`,
/// `$name`) steht für den Namen einer Prüfgröße (z. B. `${variant.name}`),
/// damit `bank_${…}.png` nicht auch `bank_feier_quer_1280x800.png` trifft.
String _goldenMuster(String pfad) {
  const platzhalter = '\u0000';
  final groessen = alleQuerPruefgroessen
      .map((groesse) => groesse.name)
      .join('|');
  final ohneInterpolation = pfad
      .replaceAll(RegExp(r'\$\{[^}]*\}'), platzhalter)
      .replaceAll(RegExp(r'\$[A-Za-z_][A-Za-z0-9_]*'), platzhalter);
  return ohneInterpolation
      .replaceAllMapped(RegExp(r'[\\^$.|?*+()\[\]{}]'), (m) => '\\${m[0]}')
      .replaceAll(platzhalter, '(?:$groessen)');
}
