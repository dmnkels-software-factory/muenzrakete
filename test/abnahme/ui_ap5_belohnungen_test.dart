import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/ui/screens/minigames/einkaufsladen/einkaufsladen_bezahlen.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';

import '../helfer/alters_abfrage.dart';
import '../helfer/symbol_finder.dart';

import 'ui_kit.dart';

/// Abnahme der UI-Überholung, AP5 – Belohnungen.
///
/// Akzeptanzkriterien der Spezifikation (UI-Überholung):
///
/// - **Kriterium 15:** „Belohnungen: UI-Prüfung wie Kriterium 3.“ – jedes
///   interaktive Element sichtbar und nicht verdeckt (Hit-Test erfolgreich),
///   paarweise keine Überschneidung, alle Touch-Targets ≥ 48x48 dp. [test]
/// - **Kriterium 16:** „Belohnungen: kein Overflow wie Kriterium 4.“ – kein
///   Overflow bei 800x1280 und 1920x1200, Hoch- und Querformat; SafeArea
///   beachtet. [test]
///
/// „Belohnungen“ ist in der App der Belohnungs-Moment: die Feier-Karte, die
/// jedes Minispiel beschließt (`belohnung`), plus die Level-Feier in der
/// Spielwelt (`levelup_feier`). Beide laufen als modale Overlays und blockieren
/// den Screen darunter – die generische Prüfung wird deshalb auf den
/// erreichbaren Bereich des Overlays begrenzt, und zusätzlich wird nachgewiesen,
/// dass das Darunterliegende wirklich gesperrt ist (dann kann sich auch nichts
/// dort Verdecktes mehr treffen lassen).
///
/// Gespielter Ablauf wie für ein Kind: App öffnen → Charakter erstellen → in
/// der Spielwelt den Einkaufsladen antippen → die Auswahl-Karte starten →
/// Einkauf vollständig durchspielen (Ware wählen, zu viel zahlen,
/// Wechselgeld holen) → Belohnungs-Karte steht offen. Für die Level-Feier:
/// Einkauf mit 80 Start-XP gewinnen (40 XP Belohnung → Level 2) → zurück in
/// die Spielwelt → Level-Feier steht offen.
void main() {
  /// Startet die App wie ein Kind sie öffnet – mit Fakes, die jede
  /// Sprachausgabe und jeden Soundeffekt protokollieren (Umgebung „keine“).
  /// Mit [xp] und [levelAufstiegAusstehend] lässt sich Fortschritt mitgeben,
  /// ohne ihn vorher erspielen zu müssen.
  Future<void> appStarten(
    WidgetTester tester, {
    int xp = 0,
    bool levelAufstiegAusstehend = false,
    bool mitSpielstand = true,
    SpeechService? sprache,
    SoundService? sound,
    PersistenceService? persistenz,
  }) async {
    final speicher = persistenz ?? InMemoryPersistence();
    if (mitSpielstand) {
      final stand = GameState(
        persistenz: speicher,
        xp: xp,
        levelAufstiegAusstehend: levelAufstiegAusstehend,
      );
      await stand.charakterErstellen(const Character());
    }
    await tester.pumpWidget(
      MuenzRaketeApp(
        sound: sound ?? FakeSoundService(),
        sprache: sprache ?? FakeSpeechService(),
        persistenz: speicher,
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Erster Start ohne Spielstand: kurze Charakter-Gestaltung, dann Start.
  Future<void> erstenCharakterErstellen(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('start_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await alterBeantworten(tester, 8);
    expect(
      find.byKey(const Key('welt_zurueck_button')),
      findsOneWidget,
      reason: 'Nach dem Start steht das Kind in der Spielwelt.',
    );
  }

  /// Zieht per Drag-and-drop (Finger) [von] auf [zu].
  Future<void> ziehe(WidgetTester tester, Finder von, Finder zu) async {
    final start = tester.getCenter(von);
    final ziel = tester.getCenter(zu);
    await tester.dragFrom(start, ziel - start);
  }

  /// Spielt den Einkauf deterministisch bis zur Belohnungs-Karte: Ball
  /// (5,50 €, Stufe 8–9) mit dem 5-€-Schein und der 2-€-Münze bezahlen, dann
  /// das Wechselgeld (1 € + 50 ct) aus der Schublade holen – fehlerfrei, also
  /// mit drei Sternen.
  Future<void> belohnungErspielen(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('ort_karte_einkaufsladen')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(
      find.byKey(Key('spiel_karte_${EinkaufsladenBezahlen.idWert}')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(Key('spiel_screen_${EinkaufsladenBezahlen.idWert}')),
      findsOneWidget,
      reason: 'Die Auswahl-Karte muss das Minispiel öffnen.',
    );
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
      find.byKey(const Key('belohnung')),
      findsOneWidget,
      reason: 'Der vollständige Einkauf endet in der Belohnungs-Feier.',
    );
  }

  /// Spielt die Belohnung über den echten Ablauf frei (App-Start mit
  /// vorhandenem Spielstand – das Kind kennt die App schon).
  Future<void> belohnungOeffnen(
    WidgetTester tester, {
    int xp = 0,
    SpeechService? sprache,
    SoundService? sound,
    PersistenceService? persistenz,
  }) async {
    await appStarten(
      tester,
      xp: xp,
      sprache: sprache,
      sound: sound,
      persistenz: persistenz,
    );
    expect(
      find.byKey(const Key('welt_zurueck_button')),
      findsOneWidget,
      reason: 'Mit Spielstand startet die App direkt in der Spielwelt.',
    );
    await belohnungErspielen(tester);
  }

  /// Der Bereich der Belohnungs-Karte (alles, was das Kind erreichen kann,
  /// solange die Feier offen ist).
  final Finder belohnungsBereich = find.byKey(const Key('belohnung'));

  /// Der Bereich der Level-Feier.
  final Finder levelFeierBereich = find.byKey(const Key('levelup_feier'));

  /// Interaktive Elemente, die die Belohnung laut Spezifikation/Entwurf haben
  /// muss („Nochmal“/„Weiter“) – die generische Prüfung darf keines
  /// übersehen.
  const erwarteteBelohnungsSchluessel = [
    'belohnung_nochmal_button',
    'belohnung_weiter_button',
  ];

  for (final variant in zielAufloesungen) {
    testWidgets(
      'AK15 UI-Prüfung: Belohnung — jedes interaktive Element sichtbar, unverdeckt, ≥ 48×48 dp, keine Überschneidung — ${variant.name}',
      (tester) async {
        alsAufloesung(tester, variant.groesse);
        mitSystemleisten(tester);
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        await belohnungOeffnen(tester);

        // Die Karte zeigt die erspielte Belohnung vollständig: Titel, drei
        // Sterne, XP- und Geld-Zähler am Ende der Zähl-Animation.
        expect(
          find.byKey(const Key('belohnung_titel')),
          findsOneWidget,
          reason: 'Die Belohnungs-Karte braucht ihren Titel.',
        );
        expect(
          symbol(Symbol.stern),
          findsNWidgets(3),
          reason: 'Fehlerfrei gespielt gibt es drei Sterne (eigene Symbole).',
        );
        expect(symbol(Symbol.sternLeer), findsNothing);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.text('+${EinkaufsladenBezahlen.belohnungXp} XP'),
          findsOneWidget,
          reason: 'Der XP-Zähler zählt bis zur vollen Belohnung hoch.',
        );
        expect(
          find.text('+0,80 €'),
          findsOneWidget,
          reason: 'Der Geld-Zähler zählt bis zur vollen Belohnung hoch.',
        );

        for (final schluessel in erwarteteBelohnungsSchluessel) {
          expect(
            find.byKey(Key(schluessel)),
            findsOneWidget,
            reason: 'Die Belohnung muss „$schluessel“ zeigen.',
          );
        }

        // Solange die Feier offen ist, ist das Minispiel darunter gesperrt
        // (die Feier verhält sich wie ein Dialog) – nichts Verdecktes kann
        // dort noch ein Touch-Target sein.
        expect(
          find.byKey(const Key('spiel_zurueck_button')).hitTestable(),
          findsNothing,
          reason: 'Die Belohnungs-Karte sperrt die Bedienung darunter.',
        );

        // Hart geprüfte Regeln im erreichbaren Bereich der Feier (generisch
        // über ALLE interaktiven Elemente des Overlays).
        pruefeBedienbarkeit(tester, bereich: belohnungsBereich);
        pruefeKeineUeberlappung(tester, bereich: belohnungsBereich);

        // Entwurf „Minispiele“, Ergebnis-Screen: „Nochmal“/„Weiter“ je 56 dp
        // hoch – 48 dp bleiben hart geprüftes Minimum (Variante A).
        for (final schluessel in erwarteteBelohnungsSchluessel) {
          final box = tester.getRect(find.byKey(Key(schluessel)));
          expect(box.height, greaterThanOrEqualTo(56),
              reason: '„$schluessel“ ist eine Haupt-Aktion (≥ 56 dp hoch).');
        }
        waechter.pruefen();
      },
    );

    testWidgets(
      'AK15 UI-Prüfung: Level-Feier — Weiter-Button sichtbar, unverdeckt, ≥ 48×48 dp, keine Überschneidung — ${variant.name}',
      (tester) async {
        alsAufloesung(tester, variant.groesse);
        mitSystemleisten(tester);
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);

        // App nach einem noch ungefeierten Level-Aufstieg neu starten (wie
        // „App während der Feier geschlossen“): Die Spielwelt erscheint
        // direkt mit der Level-Feier als maximalem Overlay.
        await appStarten(tester, xp: 120, levelAufstiegAusstehend: true);
        expect(
          find.byKey(const Key('levelup_feier')),
          findsOneWidget,
          reason: 'Der ungefeierte Aufstieg wird in der Spielwelt gefeiert.',
        );
        expect(
          find.text('Level 2!'),
          findsOneWidget,
          reason: 'Die Feier nennt das neue Level (120 XP → Level 2).',
        );

        // Die Spielwelt darunter ist gesperrt, solange die Feier offen ist.
        expect(
          find.byKey(const Key('charakter_ankleiden_button')).hitTestable(),
          findsNothing,
          reason: 'Die Level-Feier sperrt die Spielwelt darunter.',
        );

        pruefeBedienbarkeit(tester, bereich: levelFeierBereich);
        pruefeKeineUeberlappung(tester, bereich: levelFeierBereich);
        final weiter = tester.getRect(find.byKey(const Key('levelup_weiter')));
        expect(weiter.height, greaterThanOrEqualTo(56),
            reason: 'Der Weiter-Button ist die Haupt-Aktion (≥ 56 dp hoch).');
        waechter.pruefen();
      },
    );

    testWidgets(
      'AK16 Overflow & SafeArea: Belohnung ohne Overflow, Systemleisten frei — ${variant.name}',
      (tester) async {
        alsAufloesung(tester, variant.groesse);
        mitSystemleisten(tester);
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        await belohnungOeffnen(tester);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        pruefeSafeAreaEingehalten(tester, bereich: belohnungsBereich);

        // „Weiter!“ bedienen wie ein Kind: Die Feier schließt und führt
        // zurück in den Ort – ohne Overflow, Systemleisten bleiben frei.
        await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ort_screen_einkaufsladen')),
          findsOneWidget,
          reason: '„Weiter!“ führt aus der Feier zurück in den Ort.',
        );
        pruefeSafeAreaEingehalten(tester);
        expect(tester.takeException(), isNull,
            reason: 'Beim Schließen der Feier darf keine Exception fliegen.');
        waechter.pruefen();
      },
    );

    testWidgets(
      'AK16 Overflow & SafeArea: Level-Feier ohne Overflow, Systemleisten frei — ${variant.name}',
      (tester) async {
        alsAufloesung(tester, variant.groesse);
        mitSystemleisten(tester);
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        await appStarten(tester, xp: 120, levelAufstiegAusstehend: true);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        pruefeSafeAreaEingehalten(tester, bereich: levelFeierBereich);

        // Feier bestätigen: Die Spielwelt darunter ist wieder bedienbar.
        await tester.tap(find.byKey(const Key('levelup_weiter')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('levelup_feier')), findsNothing);
        expect(
          find.byKey(const Key('charakter_ankleiden_button')).hitTestable(),
          findsOneWidget,
          reason: 'Nach der Feier ist die Spielwelt wieder bedienbar.',
        );
        pruefeSafeAreaEingehalten(tester);
        expect(tester.takeException(), isNull);
        waechter.pruefen();
      },
    );
  }

  group('Durchspielen wie ein Kind (800×1280)', () {
    testWidgets(
      'Belohnung erleben: Einkauf beendet → Sterne/XP/Geld sichtbar und angesagt → „Nochmal“ → zweite Runde → „Weiter!“ zurück in den Ort',
      (tester) async {
        alsAufloesung(tester, const Size(800, 1280));
        mitSystemleisten(tester);
        final sprache = FakeSpeechService();
        final sound = FakeSoundService();
        final persistenz = InMemoryPersistence();
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);

        // 1) Der allererste Einkauf des Kinds endet in der Belohnung – mit
        //    Erfolgs-Jingle und Koskos Lob (Text, Ton, Animation zusammen).
        await appStarten(
          tester,
          mitSpielstand: false,
          sprache: sprache,
          sound: sound,
          persistenz: persistenz,
        );
        await erstenCharakterErstellen(tester);
        await belohnungErspielen(tester);
        expect(sound.hatGespielt(SoundEffekt.erfolg), isTrue,
            reason: 'Zur Belohnung spielt der Erfolgs-Jingle.');
        expect(
          sprache.aufrufe,
          contains(KosmoTexte.belohnung),
          reason: 'Kosmo liest sein Lob zur Belohnung vor.',
        );

        // 2) Der Fortschritt steht sofort im gesicherten Spielstand, noch
        //    bevor das Kind „Weiter!“ drückt.
        final stand = await GameState.laden(persistenz);
        expect(stand.xp, EinkaufsladenBezahlen.belohnungXp);
        expect(
          stand.taschengeldCent,
          200 + EinkaufsladenBezahlen.belohnungCent,
          reason: 'Das Taschengeld wächst um die Belohnung.',
        );

        // 3) „Nochmal“ startet einen frischen Einkauf (wieder Ware wählen) …
        await tester.tap(find.byKey(const Key('belohnung_nochmal_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('phase_ware')),
          findsOneWidget,
          reason: '„Nochmal“ beginnt den Einkauf von vorn.',
        );
        expect(
          find.byKey(const Key('belohnung')),
          findsNothing,
          reason: 'Die Feier schließt mit „Nochmal“.',
        );

        // 4) … die zweite Runde endet wieder in der Belohnung, und
        //    „Weiter!“ führt zurück in den Ort.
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
        expect(find.byKey(const Key('belohnung')), findsOneWidget);
        await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ort_screen_einkaufsladen')),
          findsOneWidget,
          reason: '„Weiter!“ führt zurück in den Ort.',
        );
        waechter.pruefen();
      },
    );

    testWidgets(
      'Level-Feier erleben: Belohnung weg → Level-Aufstieg in der Spielwelt gefeiert → „Weiter!“ schließt und gibt die Spielwelt frei',
      (tester) async {
        alsAufloesung(tester, const Size(800, 1280));
        mitSystemleisten(tester);
        final sprache = FakeSpeechService();
        final sound = FakeSoundService();
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);

        // 1) Mit 80 Start-XP bringt der fehlerfreie Einkauf (40 XP) das Kind
        //    auf Level 2 – erst die Belohnungs-Karte, danach die Level-Feier.
        await belohnungOeffnen(
          tester,
          xp: 80,
          sprache: sprache,
          sound: sound,
        );
        expect(
          find.byKey(const Key('levelup_feier')),
          findsNothing,
          reason: 'Zuerst feiert die Belohnungs-Karte ungestört.',
        );
        await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // 2) Zurück in die Spielwelt: Der Aufstieg wird gefeiert – mit
        //    Fanfare, Koskos Lob und dem neuen Level im Titel.
        await tester.tap(find.byKey(const Key('ort_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('levelup_feier')),
          findsOneWidget,
          reason: 'Nach dem Ort wird der Level-Aufstieg in der Spielwelt '
              'gefeiert.',
        );
        expect(find.text('Level 2!'), findsOneWidget);
        expect(sound.hatGespielt(SoundEffekt.levelUp), isTrue,
            reason: 'Zum Level-Aufstieg spielt die Fanfare.');
        expect(
          sprache.aufrufe,
          contains(KosmoTexte.levelAufstieg(2)),
          reason: 'Kosmo liest sein Lob zum Aufstieg vor.',
        );

        // 3) Auch die offene Level-Feier hält alle harten Regeln ein.
        pruefeBedienbarkeit(tester, bereich: levelFeierBereich);
        pruefeKeineUeberlappung(tester, bereich: levelFeierBereich);

        // 4) „Weiter!“ schließt die Feier – die Spielwelt ist frei.
        await tester.tap(find.byKey(const Key('levelup_weiter')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('levelup_feier')), findsNothing);
        expect(
          find.byKey(const Key('charakter_ankleiden_button')).hitTestable(),
          findsOneWidget,
          reason: 'Nach der Feier ist die Spielwelt wieder bedienbar.',
        );
        waechter.pruefen();
      },
    );
  });
}
