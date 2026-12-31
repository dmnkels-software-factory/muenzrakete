// Sammel-Testdatei – entstanden aus diesen Dateien (je eine
// Funktion `gruppe*`, aufgerufen aus `main()`):
//  - character_test.dart
//  - character_creation_flow_test.dart
//  - companion_flow_test.dart
//  - game_state_test.dart
//  - money_test.dart
//  - outfit_test.dart
//  - belohnung_deckung_test.dart
//  - place_registry_test.dart
//  - minigame_registry_test.dart
//  - ap9_rundlauf_test.dart
//  - alter_test.dart (Issue „Sechs neue Welten“, AP2a)
//
// Grund: `flutter test` kompiliert jede Testdatei einzeln (rund 10 s je
// Datei auf einem 2-Kern-Runner, seriell); wenige Dateien halten die
// Suite unter der Zeitgrenze der Werks-Prüfung. Testnamen und -inhalt
// sind unverändert.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/schaltbar.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/ort_fortschritt.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/routes.dart';
import 'package:muenzrakete/ui/screens/character_creation/character_creation.dart';
import 'package:muenzrakete/ui/widgets/alters_dialog.dart';
import 'package:muenzrakete/ui/widgets/alters_picker.dart';
import 'package:muenzrakete/ui/widgets/character_view.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/core/state/outfit.dart';
import 'package:muenzrakete/core/money/money.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/dialog_karte.dart';
import 'package:muenzrakete/ui/widgets/reward.dart';
import 'package:muenzrakete/ui/widgets/screen_scaffold.dart';

import '../helfer/bild_pixels.dart';
import '../helfer/alters_abfrage.dart';
import '../helfer/pruefgroessen.dart';
import '../helfer/spielstand_0_2_0.dart';
import '../ui/helpers/ui_checks.dart' show alsAufloesung;

import 'package:muenzrakete/core/registry/modules.dart';
import 'package:muenzrakete/core/registry/place_registry.dart';
import 'package:muenzrakete/core/registry/minigame_registry.dart';
import 'package:muenzrakete/ui/screens/eltern/eltern_screen.dart';
import 'package:muenzrakete/ui/screens/minigames/einkaufsladen/einkaufsladen_bezahlen.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/screens/minigames/sparabenteuer/sparabenteuer_werfen.dart';

void gruppeCharacter() {
  group('Character-Modell (AP2, Anforderung 2)', () {
    test('Frisur bietet mindestens 3 Optionen (Entwurf: 4)', () {
      expect(Frisur.values.length, greaterThanOrEqualTo(3));
      expect(Frisur.values.length, 4);
    });

    test('Gesichtsform bietet mindestens 3 Optionen', () {
      expect(Gesichtsform.values.length, greaterThanOrEqualTo(3));
      expect(Gesichtsform.values.length, 3);
    });

    test('Farbpaletten bieten jeweils 6 Farben', () {
      expect(haarfarben.length, 6);
      expect(anzugfarben.length, 6);
      // Paletten ohne Duplikate, damit jede Wahl sichtbar etwas ändert.
      expect(haarfarben.toSet().length, 6);
      expect(anzugfarben.toSet().length, 6);
    });

    test('Jede Frisur und Gesichtsform hat ein Label für Semantics/TTS', () {
      for (final f in Frisur.values) {
        expect(f.label, isNotEmpty);
      }
      for (final g in Gesichtsform.values) {
        expect(g.label, isNotEmpty);
      }
    });

    test('Jede Frisur und Gesichtsform hat das Kurzlabel des Auswahl-Chips '
        '(Entwurf 01_charakter_*, AP6 der UI-Überholung 2)', () {
      expect(
        [for (final f in Frisur.values) f.kurzLabel],
        ['Kurz', 'Lang', 'Locken', 'Zöpfe'],
      );
      expect(
        [for (final g in Gesichtsform.values) g.kurzLabel],
        ['Rund', 'Oval', 'Eckig'],
      );
      // Das Kurzlabel ist im ausführlichen Label enthalten („label in name“
      // für die Sprachausgabe) und kurz genug für einen Chip in einer Reihe.
      for (final (kurz, lang) in [
        for (final f in Frisur.values) (f.kurzLabel, f.label),
        for (final g in Gesichtsform.values) (g.kurzLabel, g.label),
      ]) {
        expect(lang, startsWith(kurz));
        expect(kurz.length, lessThanOrEqualTo(7));
      }
    });

    test('copyWith ändert nur das gewählte Merkmal', () {
      const basis = Character();
      final geaendert = basis.copyWith(frisur: Frisur.locken);
      expect(geaendert.frisur, Frisur.locken);
      expect(geaendert.gesichtsform, basis.gesichtsform);
      expect(geaendert.haarfarbe, basis.haarfarbe);
      expect(geaendert.anzugfarbe, basis.anzugfarbe);
    });

    test('JSON-Roundtrip erhält alle Merkmale', () {
      const character = Character(
        frisur: Frisur.zipfel,
        gesichtsform: Gesichtsform.eckig,
        haarfarbe: Color(0xFFE7C86E),
        anzugfarbe: Color(0xFF9C7BD8),
      );
      final zurueck = Character.ausJson(character.toJson());
      expect(zurueck, character);
    });

    test('ausJson fällt bei unvollständigen Daten auf den Standard zurück', () {
      final character = Character.ausJson(const <String, Object?>{});
      expect(character, const Character());
    });
  });
}

void gruppeCharacterCreationFlow() {
  /// Tablet-Format der Zielgeräte (Landscape, ~10 Zoll).
  void alsTablet(WidgetTester tester) {
    tester.view.physicalSize = const Size(2560, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> appStarten(
    WidgetTester tester, {
    PersistenceService? persistenz,
    FakeSoundService? sound,
  }) async {
    alsTablet(tester);
    await tester.pumpWidget(
      MuenzRaketeApp(
        persistenz: persistenz ?? InMemoryPersistence(),
        sound: sound ?? FakeSoundService(),
        sprache: FakeSpeechService(),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  group('AP2 – Charaktererstellung (AK5, AK6, AK7)', () {
    testWidgets(
      'Erster Start ohne Spielstand zeigt direkt die Charaktererstellung (AK5)',
      (tester) async {
        await appStarten(tester);

        // Die Gestaltung ist sofort sichtbar: Live-Vorschau, Auswahl-Chips
        // (Frisur, Gesicht), Farbpaletten – dazu Titel und Bestätigen-Button
        // des Start-Screens. Die Pfeil-Karussells sind seit AP6 (UI-Überholung
        // 2, Teil 2) weg.
        expect(find.byKey(const Key('charakter_vorschau')), findsOneWidget);
        for (final f in Frisur.values) {
          expect(find.byKey(Key('frisur_chip_${f.name}')), findsOneWidget);
        }
        for (final g in Gesichtsform.values) {
          expect(find.byKey(Key('gesicht_chip_${g.name}')), findsOneWidget);
        }
        expect(find.byKey(const Key('frisur_vor')), findsNothing);
        expect(find.byKey(const Key('gesicht_vor')), findsNothing);
        expect(find.byKey(const Key('haarfarbe_0')), findsOneWidget);
        expect(find.byKey(const Key('anzugfarbe_5')), findsOneWidget);
        expect(find.byKey(const Key('start_button')), findsOneWidget);
        expect(find.byKey(const Key('welt_zurueck_button')), findsNothing);
      },
    );

    testWidgets(
      'Frisur-Wechsel per Touch ist sofort in der Vorschau sichtbar (AK6)',
      (tester) async {
        await appStarten(tester);

        Character vorschau() => tester
            .widget<CharacterView>(find.byKey(const Key('charakter_vorschau')))
            .character;
        final anfangs = vorschau();
        expect(anfangs.frisur, Frisur.kurz);

        // Jede Frisur ist als Chip direkt erreichbar (kein Blättern mehr).
        for (final f in Frisur.values) {
          await tester.tap(find.byKey(Key('frisur_chip_${f.name}')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            vorschau().frisur,
            f,
            reason: 'Chip „${f.kurzLabel}“ wählt die Frisur.',
          );
        }

        // Ein nochmaliger Tipp auf die aktive Auswahl ändert nichts.
        await tester.tap(find.byKey(const Key('frisur_chip_kurz')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(vorschau().frisur, Frisur.kurz);
      },
    );

    testWidgets(
      'Gesichtsform und Farben sind per Touch wählbar und sofort sichtbar (AK6)',
      (tester) async {
        await appStarten(tester);

        Character vorschau() => tester
            .widget<CharacterView>(find.byKey(const Key('charakter_vorschau')))
            .character;

        for (final g in Gesichtsform.values) {
          await tester.tap(find.byKey(Key('gesicht_chip_${g.name}')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            vorschau().gesichtsform,
            g,
            reason: 'Chip „${g.kurzLabel}“ wählt das Gesicht.',
          );
        }

        await tester.tap(find.byKey(const Key('haarfarbe_3')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(vorschau().haarfarbe, haarfarben[3]);

        await tester.tap(find.byKey(const Key('anzugfarbe_2')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(vorschau().anzugfarbe, anzugfarben[2]);
        expect(
          vorschau().haarfarbe,
          haarfarben[3],
          reason: 'Andere Palette bleibt unverändert',
        );
      },
    );

    testWidgets(
      'Bestätigen legt den Spielstand an und zeigt die Spielwelt (AK7)',
      (tester) async {
        final persistenz = InMemoryPersistence();
        final sound = FakeSoundService();
        await appStarten(tester, persistenz: persistenz, sound: sound);

        // Charakter individuell gestalten …
        await tester.tap(find.byKey(const Key('frisur_chip_lang')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('anzugfarbe_1')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // … und bestätigen: Raketen-Start-Button. Zuerst fragt Kosmo das Alter
        // (Issue „Sechs neue Welten …“, AP2) – per Antippen beantwortet.
        await tester.tap(find.byKey(const Key('start_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await alterBeantworten(tester, 7);

        // Spielwelt ist sichtbar, der Charakter steht dort.
        expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
        expect(find.byKey(const Key('charakter_figur')), findsOneWidget);
        expect(find.byKey(const Key('charakter_vorschau')), findsNothing);
        expect(sound.hatGespielt(SoundEffekt.klick), isTrue);

        // Der Spielstand wurde mit dem gestalteten Charakter gesichert.
        final gesichert = await persistenz.load();
        expect(gesichert, isNotNull);
        final stand = GameState.ausJson(gesichert!);
        expect(stand.spielstandVorhanden, isTrue);
        expect(stand.alter, 7, reason: 'Das Alter ist mit gespeichert (AP2).');
        expect(stand.character?.frisur, Frisur.lang);
        expect(stand.character?.anzugfarbe, anzugfarben[1]);
        expect(stand.taschengeldCent, 200, reason: 'Startgeld 2,00 €');
      },
    );

    testWidgets(
      'Mit vorhandenem Spielstand startet die App direkt in der Spielwelt (Anf. 1)',
      (tester) async {
        final persistenz = InMemoryPersistence();
        final vorab = GameState(persistenz: persistenz);
        await vorab.charakterErstellen(const Character(frisur: Frisur.locken));
        await vorab.alterSetzen(7); // mit Alter: direkter Start (AP2)

        await appStarten(tester, persistenz: persistenz);

        expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
        expect(find.byKey(const Key('charakter_figur')), findsOneWidget);
        expect(find.byKey(const Key('start_button')), findsNothing);
        expect(find.byKey(const Key('charakter_vorschau')), findsNothing);
      },
    );

    testWidgets(
      'Nach dem Bestätigen führt der Haus-Button zurück; erneut starten '
      'führt ohne erneute Erstellung in die Spielwelt',
      (tester) async {
        final persistenz = InMemoryPersistence();
        await appStarten(tester, persistenz: persistenz);

        await tester.tap(find.byKey(const Key('start_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await alterBeantworten(tester, 7); // Alter (AP2), dann Spielstand
        await tester.tap(find.byKey(const Key('welt_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // Wieder auf dem Start-Screen: Begrüßung ohne Erstellung (Spielstand
        // existiert bereits) und der bekannte Start-Button.
        expect(find.byKey(const Key('start_button')), findsOneWidget);
        expect(find.text('MünzRakete'), findsOneWidget);
        expect(find.byKey(const Key('charakter_vorschau')), findsNothing);

        await tester.tap(find.byKey(const Key('start_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
        expect(
          persistenz.saveCalls,
          2,
          reason: 'Alter und Spielstand (je ein Speichervorgang, AP2); der '
              'zweite Start legt keinen neuen Spielstand an',
        );
      },
    );
  });

  group('CharacterCreationPanel direkt', () {
    testWidgets('onGeaendert meldet jede Touch-Auswahl', (tester) async {
      var entwurf = const Character();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CharacterCreationPanel(
              entwurf: entwurf,
              onGeaendert: (c) => entwurf = c,
              sound: FakeSoundService(),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('haarfarbe_4')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(entwurf.haarfarbe, haarfarben[4]);
    });
  });
}

/// Kosmo im Zusammenspiel mit der App (Anforderung 5): Er erscheint in der
/// Spielwelt und in den Orten und liest jeden Hinweis über den injizierten
/// SpeechService vor – hier derselbe Fake, den auch die Abnahmetests nutzen.

void gruppeCompanionFlow() {
  testWidgets('Kosmo begleitet Spielwelt und Orte mit Text und Vorlesen', (
    tester,
  ) async {
    // Spielstand anlegen, damit die App direkt in der Spielwelt startet.
    final persistenz = InMemoryPersistence();
    final stand = await GameState.laden(persistenz);
    await stand.charakterErstellen(const Character());
    await stand.alterSetzen(7); // mit Alter: direkter Start (AP2)

    final sprache = FakeSpeechService();
    await tester.pumpWidget(
      MuenzRaketeApp(
        persistenz: persistenz,
        sprache: sprache,
        sound: FakeSoundService(),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    // Spielwelt: Kosmo begrüßt (AK11).
    expect(find.byKey(const Key('companion')), findsOneWidget);
    expect(find.text(KosmoTexte.welt), findsOneWidget);
    expect(sprache.hatGesprochen(KosmoTexte.welt), isTrue);

    // Ort betreten: ortsspezifischer Hinweis als Text + Sprachausgabe.
    await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text(KosmoTexte.geldstadt), findsOneWidget);
    expect(sprache.hatGesprochen(KosmoTexte.geldstadt), isTrue);

    // Zurück in die Spielwelt: Kosmo begrüßt erneut.
    await tester.tap(find.byKey(const Key('ort_zurueck_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text(KosmoTexte.welt), findsOneWidget);
  });

  testWidgets('Kosmo spricht auch in der Bank und im Laden', (tester) async {
    final persistenz = InMemoryPersistence();
    final stand = await GameState.laden(persistenz);
    await stand.charakterErstellen(const Character());
    await stand.alterSetzen(7); // mit Alter: direkter Start (AP2)

    final sprache = FakeSpeechService();
    await tester.pumpWidget(
      MuenzRaketeApp(
        persistenz: persistenz,
        sprache: sprache,
        sound: FakeSoundService(),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    for (final (karte, text) in const [
      (Key('ort_karte_bank'), KosmoTexte.bank),
      (Key('ort_karte_einkaufsladen'), KosmoTexte.einkaufsladen),
    ]) {
      await tester.tap(find.byKey(karte));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.text(text), findsOneWidget);
      expect(
        sprache.hatGesprochen(text),
        isTrue,
        reason: 'Kosmo muss in jedem Ort sprechen.',
      );
      await tester.tap(find.byKey(const Key('ort_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    }
  });
}

void gruppeGameState() {
  group('GameState (AP2)', () {
    test('Frischer Zustand ohne Spielstand startet mit 2,00 € Taschengeld', () {
      final stand = GameState();
      expect(stand.spielstandVorhanden, isFalse);
      expect(stand.character, isNull);
      expect(stand.taschengeldCent, 200);
      expect(stand.sparschweinCent, 0);
      expect(stand.sparzielCent, 500);
      expect(stand.sterne, 0);
      expect(stand.xp, 0);
      expect(stand.level, 1);
    });

    test('charakterErstellen legt den Spielstand an und sichert sofort (AK7, Anf. 13)', () async {
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz);
      const character = Character(
        frisur: Frisur.lang,
        anzugfarbe: Color(0xFF4FC3F7),
      );

      await stand.charakterErstellen(character);

      expect(stand.spielstandVorhanden, isTrue);
      expect(stand.character, character);
      expect(persistenz.saveCalls, 1);
      final gesichert = await persistenz.load();
      expect(gesichert, isNotNull);
      expect(gesichert!['character'], character.toJson());
      expect(gesichert['taschengeldCent'], 200);
      expect(gesichert['sparzielCent'], 500);
    });

    test(
      'charakterErstellen ohne Alter legt einen vollständigen Stand an: '
      'das Standard-Alter steht im Stand und in der Datei, die App startet '
      'direkt in der Spielwelt (Issue „Sechs neue Welten …“, R6)',
      () async {
        final persistenz = InMemoryPersistence();
        final stand = GameState(persistenz: persistenz);

        await stand.charakterErstellen(const Character());

        expect(stand.alter, standardAlter,
            reason: 'Ein von der App angelegter Stand ist nie ohne Alter.');
        expect((await persistenz.load())?['alter'], standardAlter,
            reason: 'Das Standard-Alter ist mit gespeichert.');
        expect(stand.schwierigkeit, schwierigkeitsProfil(standardAlter),
            reason: 'Die Werte entsprechen der mittleren Stufe.');
        expect(MuenzRaketeApp.startRouteFuer(stand), MrRoutes.welt,
            reason: 'Ohne Altstand startet die App in der Spielwelt – '
                'keine Altersabfrage.');
      },
    );

    test(
      'charakterErstellen übernimmt das vorher gewählte Alter unverändert '
      '(der Start fragt zuerst) und behält es beim erneuten Erstellen',
      () async {
        final persistenz = InMemoryPersistence();
        final stand = GameState(persistenz: persistenz);
        await stand.alterSetzen(6);

        await stand.charakterErstellen(const Character());
        await stand.charakterErstellen(const Character(frisur: Frisur.locken));

        expect(stand.alter, 6, reason: 'Die Wahl des Kindes bleibt.');
        expect(persistenz.saveCalls, 3,
            reason: 'Eine Wahl, zwei Anlagen – sonst kein Speichervorgang.');
      },
    );

    test(
      'Ein Altstand aus der Datei ohne Alter bleibt ohne Alter: Die App '
      'fragt ihn beim Start einmalig (Issue „Sechs neue Welten …“, R6)',
      () async {
        final persistenz = InMemoryPersistence();
        await persistenz.save({
          'version': 1,
          'character': const Character().toJson(),
          'taschengeldCent': 200,
          'sparschweinCent': 0,
          'sparzielCent': 500,
          'sterne': 0,
          'xp': 0,
        });

        final stand = await GameState.laden(persistenz);

        expect(stand.spielstandVorhanden, isTrue);
        expect(stand.alter, isNull, reason: 'Kein Altstand-Eintrag: kein Alter.');
        expect(MuenzRaketeApp.startRouteFuer(stand), MrRoutes.altersAbfrage,
            reason: 'Nur der Altstand wird beim Start gefragt.');
      },
    );

    test(
      'charakterErstellen benachrichtigt Zuhörer (UI aktualisiert sich)',
      () async {
        final stand = GameState(persistenz: InMemoryPersistence());
        var benachrichtigt = 0;
        stand.addListener(() => benachrichtigt++);

        await stand.charakterErstellen(const Character());

        expect(benachrichtigt, 1);
      },
    );

    test(
      'Erneutes Erstellen überschreibt Charakter, aber nicht den Fortschritt',
      () async {
        final stand = GameState(persistenz: InMemoryPersistence());
        await stand.charakterErstellen(const Character());
        stand.taschengeldCent = 500;
        stand.xp = 120;

        await stand.charakterErstellen(const Character(frisur: Frisur.locken));

        expect(stand.character?.frisur, Frisur.locken);
        expect(stand.taschengeldCent, 500);
        expect(stand.xp, 120);
      },
    );

    test('Level steigt alle 100 XP (Entwurf: Balancing)', () {
      expect(GameState(xp: 0).level, 1);
      expect(GameState(xp: 99).level, 1);
      expect(GameState(xp: 100).level, 2);
      expect(GameState(xp: 250).level, 3);
      expect(GameState(xp: 999).level, 10);
    });

    test(
      'laden: ohne gespeicherten Stand beginnt das Kind bei null (Anf. 1)',
      () async {
        final persistenz = InMemoryPersistence();
        final stand = await GameState.laden(persistenz);
        expect(stand.spielstandVorhanden, isFalse);
        expect(stand.character, isNull);
      },
    );

    test(
      'Persistenz-Roundtrip: kompletter Fortschritt überlebt das Neuladen',
      () async {
        final persistenz = InMemoryPersistence();
        final original = GameState(
          persistenz: persistenz,
          taschengeldCent: 470,
          sparschweinCent: 123,
          sparzielCent: 500,
          sterne: 7,
          xp: 260,
          outfitFrei: {'hut'},
          outfitAngelegt: {'hut'},
        );
        await original.charakterErstellen(
          const Character(
            frisur: Frisur.zipfel,
            gesichtsform: Gesichtsform.oval,
            haarfarbe: Color(0xFF3B3B46),
            anzugfarbe: Color(0xFF66BB6A),
          ),
        );

        final neu = await GameState.laden(persistenz);

        expect(neu.spielstandVorhanden, isTrue);
        expect(neu.character, original.character);
        expect(neu.taschengeldCent, 470);
        expect(neu.sparschweinCent, 123);
        expect(neu.sparzielCent, 500);
        expect(neu.sterne, 7);
        expect(neu.xp, 260);
        expect(neu.level, 3);
        expect(neu.outfitFrei, {'hut'});
        expect(neu.outfitAngelegt, {'hut'});
      },
    );

    test('ausJson verzeiht fehlende Felder (ältere Spielstände)', () {
      final stand = GameState.ausJson(const <String, Object?>{'xp': 150});
      expect(stand.xp, 150);
      expect(stand.taschengeldCent, 200);
      expect(stand.character, isNull);
    });
  });

  group('GameState – Belohnungen (AP5)', () {
    test(
      'gibBelohnung schreibt XP, Geld und Sterne fort und sichert sofort',
      () async {
        final persistenz = InMemoryPersistence();
        final stand = GameState(persistenz: persistenz);

        await stand.gibBelohnung(xpGewinn: 40, centGewinn: 50, sterneGewinn: 2);

        expect(stand.xp, 40);
        expect(stand.taschengeldCent, 250, reason: '2,00 € Startgeld + 0,50 €');
        expect(stand.sterne, 2);
        expect(stand.level, 1, reason: '40 XP reichen noch nicht für Level 2.');

        // AK16/Anforderung 13: Die Belohnung überlebt den Neustart.
        final neu = await GameState.laden(persistenz);
        expect(neu.xp, 40);
        expect(neu.taschengeldCent, 250);
        expect(neu.sterne, 2);
      },
    );

    test('gibBelohnung kann XP über die Level-Grenze tragen', () async {
      final stand = GameState();
      await stand.gibBelohnung(xpGewinn: 40, centGewinn: 50, sterneGewinn: 3);
      await stand.gibBelohnung(xpGewinn: 40, centGewinn: 80, sterneGewinn: 3);
      await stand.gibBelohnung(xpGewinn: 40, centGewinn: 30, sterneGewinn: 2);
      expect(stand.xp, 120);
      expect(stand.level, 2);
      expect(stand.taschengeldCent, 360);
      expect(stand.sterne, 8);
    });

    test(
      'gibBelohnung benachrichtigt Zuhörer (Belohnungs-Animation)',
      () async {
        final stand = GameState(persistenz: InMemoryPersistence());
        var benachrichtigt = 0;
        stand.addListener(() => benachrichtigt++);

        await stand.gibBelohnung(xpGewinn: 40, centGewinn: 50, sterneGewinn: 1);

        expect(benachrichtigt, 1);
      },
    );

    test(
      'sterneFuerFehler: 3 ohne Fehler, 2 bei ein bis zwei, 1 ab drei (nie 0)',
      () {
        expect(GameState.sterneFuerFehler(0), 3);
        expect(GameState.sterneFuerFehler(1), 2);
        expect(GameState.sterneFuerFehler(2), 2);
        expect(GameState.sterneFuerFehler(3), 1);
        expect(
          GameState.sterneFuerFehler(12),
          1,
          reason: 'Auch viele Versuche werden noch belohnt (Anforderung 14).',
        );
      },
    );
  });

  group('GameState – Fortschritt und Feiern (AP8)', () {
    test(
      'gibBelohnung über die Level-Grenze merkt den Aufstieg (AK28)',
      () async {
        final stand = GameState(persistenz: InMemoryPersistence());
        await stand.gibBelohnung(xpGewinn: 40, centGewinn: 50, sterneGewinn: 3);
        await stand.gibBelohnung(xpGewinn: 40, centGewinn: 50, sterneGewinn: 3);
        expect(
          stand.levelAufstiegAusstehend,
          isFalse,
          reason: '80 XP reichen noch nicht für Level 2.',
        );

        await stand.gibBelohnung(xpGewinn: 40, centGewinn: 50, sterneGewinn: 3);
        expect(stand.level, 2);
        expect(stand.levelAufstiegAusstehend, isTrue);

        // Bestätigen nimmt die Flag zurück – und sichert das sofort.
        final persistenz = InMemoryPersistence();
        final mitFlag = GameState(
          persistenz: persistenz,
          xp: 120,
          levelAufstiegAusstehend: true,
        );
        expect(mitFlag.levelAufstiegAusstehend, isTrue);
        await mitFlag.levelAufstiegGefeiert();
        expect(mitFlag.levelAufstiegAusstehend, isFalse);
        expect(
          (await GameState.laden(persistenz)).levelAufstiegAusstehend,
          isFalse,
        );
      },
    );

    test(
      'insSparschweinLegen über das Sparziel setzt die Feier-Flag (AK23)',
      () async {
        final persistenz = InMemoryPersistence();
        final stand = GameState(persistenz: persistenz, sparschweinCent: 440);
        await stand.insSparschweinLegen(30);
        expect(
          stand.sparzielUngefeiert,
          isFalse,
          reason: '470 Cent liegen noch unter dem Ziel.',
        );

        await stand.insSparschweinLegen(30);
        expect(stand.sparschweinCent, 500);
        expect(
          stand.sparzielUngefeiert,
          isTrue,
          reason: 'Außerhalb der Bank erreicht zählt – die Bank feiert später.',
        );

        // Auch über den Neustart hinweg bleibt die Feier fällig …
        expect((await GameState.laden(persistenz)).sparzielUngefeiert, isTrue);
        // … bis das Kind sie bestätigt.
        await stand.sparzielGefeiert();
        expect(stand.sparzielUngefeiert, isFalse);
        expect((await GameState.laden(persistenz)).sparzielUngefeiert, isFalse);
      },
    );

    test(
      'zahleEin über das Sparziel setzt die Feier-Flag genau einmal',
      () async {
        final stand = GameState(taschengeldCent: 200, sparschweinCent: 440);
        await stand.zahleEin(100);
        expect(stand.sparzielErreicht, isTrue);
        expect(stand.sparzielUngefeiert, isTrue);

        // Weitere Einzahlungen feiern das Ziel kein zweites Mal.
        await stand.sparzielGefeiert();
        await stand.zahleEin(60);
        expect(stand.sparzielUngefeiert, isFalse);
      },
    );

    test(
      'sparzielGefeiert hebt das Ziel in 500-Cent-Schritten über den Stand '
      'und das nächste Erreichen feiert wieder (Issue „Sparziel bleibt nach '
      'der Feier bei 5 €“, AP1, K1–K3)',
      () async {
        // Der Fall aus dem Issue: 11,40 € im Schwein, Ziel 5,00 €, Feier offen.
        final persistenz = InMemoryPersistence();
        final stand = GameState(
          persistenz: persistenz,
          sparschweinCent: 1140,
          sparzielCent: 500,
          sparzielUngefeiert: true,
        );

        await stand.sparzielGefeiert();

        expect(
          stand.sparzielCent,
          1500,
          reason: 'K1: 500 → 1000 → 1500, in 5,00-€-Schritten über den Stand.',
        );
        expect(
          stand.sparzielErreicht,
          isFalse,
          reason: 'K1: Nach der Feier liegt das Ziel über dem Stand.',
        );
        expect(
          (await GameState.laden(persistenz)).sparzielCent,
          1500,
          reason: 'K2: Das angehobene Ziel ist mit der Feier gespeichert.',
        );

        // Ein exakter Treffer hebt ebenfalls an („<=“): 15,00 € bei 15,00 €.
        final exakt = GameState(
          sparschweinCent: 1500,
          sparzielCent: 1500,
          sparzielUngefeiert: true,
        );
        await exakt.sparzielGefeiert();
        expect(
          exakt.sparzielCent,
          2000,
          reason: 'K1: Stand genau auf dem Ziel → das neue Ziel liegt darüber.',
        );

        // K3: Weitersparen bis unters neue Ziel – keine Feier …
        await stand.insSparschweinLegen(350);
        expect(stand.sparschweinCent, 1490);
        expect(
          stand.sparzielUngefeiert,
          isFalse,
          reason: 'K3: 14,90 € von 15,00 € – noch nicht gefeiert.',
        );
        // … die nächste Münze überspringt das Ziel (15,10 €): Feier wieder.
        await stand.insSparschweinLegen(20);
        expect(
          stand.sparzielUngefeiert,
          isTrue,
          reason: 'K3: Das neue Ziel ist erreicht – die Feier steht aus, auch '
              'ohne es genau zu treffen.',
        );
        await stand.sparzielGefeiert();
        expect(
          stand.sparzielCent,
          2000,
          reason: 'K3: Danach liegt das Ziel erneut über dem Stand.',
        );
        expect(stand.sparzielErreicht, isFalse, reason: 'K3: Nicht erreicht.');

        // Ein weiteres „Juhu!“ ohne offene Feier ändert das Ziel nicht
        // (idempotent) und speichert nur.
        await stand.sparzielGefeiert();
        expect(
          stand.sparzielCent,
          2000,
          reason: 'Liegt das Ziel schon über dem Stand, hebt es nicht weiter.',
        );
      },
    );

    test('Persistenz-Roundtrip der neuen Flags (AK32)', () async {
      final persistenz = InMemoryPersistence();
      final original = GameState(
        persistenz: persistenz,
        xp: 130,
        sparschweinCent: 520,
        levelAufstiegAusstehend: true,
        sparzielUngefeiert: true,
      );
      await original.charakterErstellen(const Character());

      final neu = await GameState.laden(persistenz);
      expect(neu.levelAufstiegAusstehend, isTrue);
      expect(neu.sparzielUngefeiert, isTrue);
    });
  });

  // Issue „Sparziel bleibt nach der Feier bei 5 €, Anzeige z. B. ‚11,40 € /
  // 5,00 €‘“, AP2 (K6, K7): Alte Spielstände über dem Ziel werden beim Laden
  // angehoben. Vor AP1 ließ die Feier das Ziel für immer bei 5,00 € – so
  // stieg der Stand weiter („11,40 € / 5,00 €“), ohne dass je wieder gefeiert
  // wurde. Beim Laden hebt [GameState.laden] das Ziel eines **bereits
  // gefeierten** Standes genauso an wie [GameState.sparzielGefeiert] (gleiche
  // Schleife, 500-Cent-Schritte strikt über den Stand) und sichert es; ein
  // noch **ungefeiertes** Ziel bleibt unverändert, damit die ausstehende
  // Feier erhalten bleibt.
  group('GameState – Sparziel beim Laden (Issue „Sparziel bleibt nach der '
      'Feier bei 5 €“, AP2)', () {
    /// Der Fall aus dem Issue als Datei: 11,40 € im Schwein bei 5,00 € Ziel,
    /// mit Charakter und Alter 7 (so startet die App direkt in der Spielwelt).
    Map<String, Object?> spielstandUeberZiel({
      required bool ungefeiert,
      int sparschweinCent = 1140,
      int sparzielCent = 500,
    }) => GameState(
      character: const Character(),
      alter: 7,
      sparschweinCent: sparschweinCent,
      sparzielCent: sparzielCent,
      sparzielUngefeiert: ungefeiert,
    ).toJson();

    test(
      'K6: Ein bereits gefeierter Stand über dem Ziel (11,40 € bei 5,00 €) '
      'bekommt beim Laden Ziel 15,00 € – gesichert; erneutes Laden ändert '
      'nichts mehr',
      () async {
        final persistenz = InMemoryPersistence();
        await persistenz.save(spielstandUeberZiel(ungefeiert: false));
        final speicherungenVorher = persistenz.saveCalls;

        final stand = await GameState.laden(persistenz);

        expect(stand.sparschweinCent, 1140, reason: 'K6: Der Stand bleibt.');
        expect(
          stand.sparzielCent,
          1500,
          reason: 'K6: 500 → 1000 → 1500, kleinstes Vielfaches von 500 über '
              'dem Stand.',
        );
        expect(
          stand.sparzielErreicht,
          isFalse,
          reason: 'K6: Nach dem Laden liegt das Ziel über dem Stand.',
        );
        expect(
          stand.sparzielUngefeiert,
          isFalse,
          reason: 'K6: Das alte Ziel war schon gefeiert – keine neue Feier.',
        );
        expect(
          persistenz.saveCalls,
          speicherungenVorher + 1,
          reason: 'K6: Die Anhebung ist genau ein Speichervorgang.',
        );
        final datei = (await persistenz.load())!;
        expect(datei['sparzielCent'], 1500, reason: 'K6: In der Datei 15,00 €.');
        expect(datei['sparschweinCent'], 1140, reason: 'K6: Stand unverändert.');
        expect(datei['sparzielUngefeiert'], isFalse, reason: 'K6: Flag bleibt.');
        expect(
          datei['version'],
          GameState.aktuelleSpielstandVersion,
          reason: 'K6: Die Datei trägt danach die Version dieser App.',
        );

        // Erneutes Laden („auch nach erneutem Laden“): idempotent, kein
        // weiterer Schreibvorgang.
        final erneut = await GameState.laden(persistenz);
        expect(
          erneut.sparzielCent,
          1500,
          reason: 'K6: Auch nach erneutem Laden bleibt das Ziel 15,00 €.',
        );
        expect(
          persistenz.saveCalls,
          speicherungenVorher + 1,
          reason: 'K6: Nichts mehr zu sichern – das Laden schreibt nicht.',
        );
      },
    );

    test(
      'K7: Ein noch ungefeiertes Ziel (11,40 € bei 5,00 €, Feier steht aus) '
      'bleibt beim Laden bei 5,00 €; erst die Feier hebt es auf 15,00 €',
      () async {
        final persistenz = InMemoryPersistence();
        await persistenz.save(spielstandUeberZiel(ungefeiert: true));
        final speicherungenVorher = persistenz.saveCalls;

        final stand = await GameState.laden(persistenz);

        expect(
          stand.sparzielCent,
          500,
          reason: 'K7: Das Ziel bleibt 5,00 € – die Feier bleibt fällig.',
        );
        expect(
          stand.sparzielUngefeiert,
          isTrue,
          reason: 'K7: Die Feier erscheint der Bank wie gewohnt.',
        );
        expect(
          stand.sparzielErreicht,
          isTrue,
          reason: 'K7: Das alte Ziel ist weiterhin erreicht.',
        );
        expect(
          persistenz.saveCalls,
          speicherungenVorher,
          reason: 'K7: Beim Laden wird nichts angehoben oder geschrieben.',
        );

        // „Juhu!“: Jetzt – wie in AP1 – hebt die Feier das Ziel an und
        // sichert es.
        await stand.sparzielGefeiert();
        expect(
          stand.sparzielCent,
          1500,
          reason: 'K7: Danach ist das Ziel 15,00 €.',
        );
        expect(stand.sparzielUngefeiert, isFalse);
        expect(
          (await persistenz.load())!['sparzielCent'],
          1500,
          reason: 'K7: Das neue Ziel ist gespeichert.',
        );
        expect(
          (await GameState.laden(persistenz)).sparzielCent,
          1500,
          reason: 'K7: Und überlebt den Neustart.',
        );
      },
    );

    test(
      'Die Anhebung beim Laden rechnet wie die nach der Feier: exakter '
      'Treffer hebt ebenfalls an, mehrere Schritte in einem Zug, und ein '
      'gefeierter Stand unter dem Ziel bleibt unverändert ohne Schreibvorgang',
      () async {
        // Unter dem Ziel (3,00 € bei 5,00 €, gefeiert): nichts zu heben.
        final unter = InMemoryPersistence();
        await unter.save(
          spielstandUeberZiel(
            ungefeiert: false,
            sparschweinCent: 300,
            sparzielCent: 500,
          ),
        );
        final standUnter = await GameState.laden(unter);
        expect(
          standUnter.sparzielCent,
          500,
          reason: 'Unter dem Ziel bleibt das Ziel.',
        );
        expect(unter.saveCalls, 1, reason: 'Das Laden schreibt nicht.');

        // Exakter Treffer (15,00 € bei 15,00 €, gefeiert): „<=“ hebt an.
        final exakt = InMemoryPersistence();
        await exakt.save(
          spielstandUeberZiel(
            ungefeiert: false,
            sparschweinCent: 1500,
            sparzielCent: 1500,
          ),
        );
        final standExakt = await GameState.laden(exakt);
        expect(
          standExakt.sparzielCent,
          2000,
          reason: 'Stand genau auf dem Ziel → neues Ziel liegt darüber.',
        );
        expect((await exakt.load())!['sparzielCent'], 2000);

        // Mehrere Schritte (29,90 € bei 5,00 €, gefeiert): 500 → … → 3000.
        final hoch = InMemoryPersistence();
        await hoch.save(
          spielstandUeberZiel(
            ungefeiert: false,
            sparschweinCent: 2990,
            sparzielCent: 500,
          ),
        );
        final standHoch = await GameState.laden(hoch);
        expect(
          standHoch.sparzielCent,
          3000,
          reason: 'Fünf Schritte in einem Zug: 500 → 3000.',
        );
        expect(
          standHoch.sparzielErreicht,
          isFalse,
          reason: 'Danach liegt das Ziel strikt über dem Stand.',
        );
      },
    );

    test(
      'Auch ein Altstand ohne das Feld sparzielUngefeiert (Version 1) gilt '
      'als gefeiert und wird angehoben – die Migration läuft vorher',
      () async {
        // Vor dem Flag (Version 1) gab es keine Feier-Flag; fehlt das Feld,
        // liest ausJson „false“ – der Stand über dem Ziel wird angehoben.
        final persistenz = InMemoryPersistence();
        await persistenz.save({
          'version': 1,
          'character': const Character().toJson(),
          'taschengeldCent': 200,
          'sparschweinCent': 1140,
          'sparzielCent': 500,
          'sterne': 0,
          'xp': 0,
        });

        final stand = await GameState.laden(persistenz);

        expect(
          stand.sparzielCent,
          1500,
          reason: 'Ohne Flag gilt das Ziel als gefeiert: 11,40 € → 15,00 €.',
        );
        expect(
          stand.sparzielUngefeiert,
          isFalse,
          reason: 'Ohne Feier-Flag steht keine Feier aus.',
        );
        final datei = (await persistenz.load())!;
        expect(datei['sparzielCent'], 1500, reason: 'Gesichert.');
        expect(
          datei['version'],
          GameState.aktuelleSpielstandVersion,
          reason: 'Mit demselben Speichervorgang ist der Stand migriert.',
        );
        expect(
          persistenz.saveCalls,
          2,
          reason: 'Ein Speichervorgang für Anhebung und Migration zusammen.',
        );
      },
    );
  });

  group('GameState – Outfits (AP8, AK29/AK30)', () {
    test('Freischaltung folgt Level und Sternen (AK29)', () {
      final frisch = GameState();
      expect(frisch.outfitFreigeschaltet(OutfitTeil.hut), isFalse);
      expect(frisch.outfitFreigeschaltet(OutfitTeil.kappe), isFalse);
      expect(frisch.outfitFreigeschaltet(OutfitTeil.brille), isFalse);

      final level2 = GameState(xp: 100);
      expect(level2.outfitFreigeschaltet(OutfitTeil.hut), isTrue);
      expect(level2.outfitFreigeschaltet(OutfitTeil.kappe), isFalse);

      final sternsammler = GameState(sterne: 12);
      expect(sternsammler.outfitFreigeschaltet(OutfitTeil.kappe), isTrue);
      expect(sternsammler.outfitFreigeschaltet(OutfitTeil.brille), isTrue);
    });

    test(
      'Anlegen nur freigeschalteter Teile, sofort gesichert (AK30)',
      () async {
        final persistenz = InMemoryPersistence();
        final stand = GameState(persistenz: persistenz);

        await stand.outfitAnlegen(OutfitTeil.hut);
        expect(
          stand.outfitAngezogen(OutfitTeil.hut),
          isFalse,
          reason: 'Ein gesperrtes Teil lässt sich nicht anlegen.',
        );

        stand.xp = 100; // Level 2 → Hut frei (AK29).
        await stand.outfitAnlegen(OutfitTeil.hut);
        expect(stand.outfitAngezogen(OutfitTeil.hut), isTrue);
        expect(stand.angezogeneOutfits, {OutfitTeil.hut});
        expect((await GameState.laden(persistenz)).outfitAngelegt, {
          'hut',
        }, reason: 'Das angelegte Outfit ist sofort gesichert (Anf. 13).');

        await stand.outfitAblegen(OutfitTeil.hut);
        expect(stand.outfitAngezogen(OutfitTeil.hut), isFalse);
        expect((await GameState.laden(persistenz)).outfitAngelegt, isEmpty);
      },
    );
  });

  group('GameState – ein Kopf-Teil (AP7, Kriterien 10 und 11)', () {
    /// Fortschritt, ab dem alle drei Kopf-Teile frei sind (Zauberhut ab
    /// Level 2, Kappe ab 6, Sternbrille ab 12 Sternen).
    GameState allesFrei(PersistenceService? persistenz) =>
        GameState(persistenz: persistenz, xp: 200, sterne: 12);

    test('Alle Teile gehören zur Kategorie Kopf und schließen sich aus', () {
      for (final teil in OutfitTeil.values) {
        expect(
          teil.kategorie,
          OutfitKategorie.kopf,
          reason: '${teil.label} sitzt auf dem Kopf.',
        );
      }
      expect(OutfitKategorie.kopf.label, 'Kopf');
    });

    test('Ein neues Kopf-Teil zieht das vorherige aus und ist sofort gesichert (Kriterium 10)', () async {
      final persistenz = InMemoryPersistence();
      final stand = allesFrei(persistenz);

      await stand.outfitAnlegen(OutfitTeil.hut);
      expect(stand.outfitDerKategorie(OutfitKategorie.kopf), OutfitTeil.hut);

      // Die Kappe ersetzt den Zauberhut – nie beide gleichzeitig.
      await stand.outfitAnlegen(OutfitTeil.kappe);
      expect(
        stand.outfitAngezogen(OutfitTeil.hut),
        isFalse,
        reason: 'Der Zauberhut wird ausgezogen, wenn die Kappe kommt.',
      );
      expect(stand.outfitAngezogen(OutfitTeil.kappe), isTrue);
      expect(stand.angezogeneOutfits, {
        OutfitTeil.kappe,
      }, reason: 'Auf dem Kopf ist genau ein Teil.');
      expect(stand.outfitDerKategorie(OutfitKategorie.kopf), OutfitTeil.kappe);
      expect((await GameState.laden(persistenz)).outfitAngelegt, {
        'kappe',
      }, reason: 'Der Tausch ist sofort gesichert (Anforderung 13).');

      // Auch der letzte Tausch lässt genau ein Teil angezogen.
      await stand.outfitAnlegen(OutfitTeil.brille);
      expect(stand.angezogeneOutfits, {OutfitTeil.brille});
    });

    test(
      '„Ohne“ zieht alles ab; ist nichts angezogen, passiert nichts',
      () async {
        final persistenz = InMemoryPersistence();
        final stand = allesFrei(persistenz);
        var benachrichtigt = 0;
        stand.addListener(() => benachrichtigt++);

        await stand.outfitKategorieAblegen(OutfitKategorie.kopf);
        expect(
          benachrichtigt,
          0,
          reason: 'Ohne angezogenes Teil gibt es nichts zu ändern.',
        );
        expect(persistenz.saveCalls, 0, reason: 'Nichts zu sichern.');

        await stand.outfitAnlegen(OutfitTeil.kappe);
        await stand.outfitKategorieAblegen(OutfitKategorie.kopf);
        expect(stand.angezogeneOutfits, isEmpty);
        expect(
          stand.outfitDerKategorie(OutfitKategorie.kopf),
          isNull,
          reason: '„Ohne“ ist der Zustand ohne Kopf-Teil.',
        );
        expect(
          benachrichtigt,
          2,
          reason: 'Anziehen und Ausziehen melden je einmal.',
        );
        expect((await GameState.laden(persistenz)).outfitAngelegt, isEmpty);
      },
    );

    test(
      'Ein gesperrtes Teil bleibt gesperrt und ändert das getragene Teil nicht',
      () async {
        final persistenz = InMemoryPersistence();
        final stand = GameState(persistenz: persistenz, xp: 100); // Hut frei.
        await stand.outfitAnlegen(OutfitTeil.hut);

        await stand.outfitAnlegen(OutfitTeil.brille); // 12 Sterne fehlen.
        expect(
          stand.outfitAngezogen(OutfitTeil.brille),
          isFalse,
          reason: 'Gesperrt bleibt gesperrt (AK29).',
        );
        expect(
          stand.outfitAngezogen(OutfitTeil.hut),
          isTrue,
          reason: 'Der Tipp auf das gesperrte Teil zieht den Hut nicht aus.',
        );
        expect((await GameState.laden(persistenz)).outfitAngelegt, {'hut'});
      },
    );

    test('Alter Spielstand mit mehreren Kopf-Teilen: beim Laden bleibt das zuletzt angezogene (Kriterium 11)', () async {
      final persistenz = InMemoryPersistence();
      await persistenz.save({
        'version': 1,
        'character': const Character().toJson(),
        'xp': 200,
        'sterne': 12,
        'outfitAngelegt': <String>['hut', 'kappe', 'brille'],
      });
      final speicherungenVorher = persistenz.saveCalls;

      final stand = await GameState.laden(persistenz);

      expect(stand.outfitAngelegt, {
        'brille',
      }, reason: 'Das letzte der Liste ist das zuletzt angezogene Teil.');
      expect(stand.angezogeneOutfits, {OutfitTeil.brille});
      expect(
        persistenz.saveCalls,
        speicherungenVorher + 1,
        reason: 'Die Reduktion wird dauerhaft gesichert.',
      );
      expect((await persistenz.load())!['outfitAngelegt'], ['brille']);
    });

    test('Reihenfolge der Liste entscheidet, unbekannte IDs bleiben', () {
      expect(
        GameState.ausJson(const {
          'outfitAngelegt': ['kappe', 'hut'],
        }).outfitAngelegt,
        {'hut'},
        reason: 'Zuletzt angezogen = hinten in der Liste.',
      );
      expect(
        GameState.ausJson(const {
          'outfitAngelegt': ['brille', 'zukuenftiges_teil', 'hut'],
        }).outfitAngelegt,
        {'hut', 'zukuenftiges_teil'},
        reason: 'Teile einer künftigen Version bleiben im Spielstand.',
      );
      expect(GameState(outfitAngelegt: {'hut', 'kappe'}).outfitAngelegt, {
        'kappe',
      }, reason: 'Die Invariante gilt für jeden Spielstand, auch ohne Laden.');
    });

    test(
      'Ohne Mehrfach-Teile lädt der Stand unverändert und speichert nichts',
      () async {
        final persistenz = InMemoryPersistence();
        await persistenz.save({
          'version': GameState.aktuelleSpielstandVersion,
          'character': const Character().toJson(),
          'outfitAngelegt': <String>['hut'],
        });
        final stand = await GameState.laden(persistenz);
        expect(stand.outfitAngelegt, {'hut'});
        expect(
          persistenz.saveCalls,
          1,
          reason:
              'Nur das Speichern des Tests – keine Migration nötig '
              '(aktueller Stand, kein Mehrfach-Teil).',
        );
      },
    );
  });
}

/// Robustes Laden und Versions-Auswertung (Issue „Spielstand sicher
/// speichern, Fehlerberichte schlanker, Tests schneller“, AP3 – AK5, AK6).
void gruppeRobustLaden() {
  /// Tablet-Format der Zielgeräte (Landscape, ~10 Zoll).
  void alsTablet(WidgetTester tester) {
    tester.view.physicalSize = const Size(2560, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// Fängt die Protokoll-Ausgabe der App auf (und stellt sie danach wieder
  /// her).
  List<String> protokollAufzeichnen() {
    final zeilen = <String>[];
    final vorher = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {
      zeilen.add(message ?? '');
    };
    addTearDown(() => debugPrint = vorher);
    return zeilen;
  }

  group('GameState.ausJson – Felder mit falschem Typ (AP3, AK5)', () {
    test('Wirft bei keinem Feld mit falschem Typ – jedes bekommt seinen '
        'Standardwert', () {
      // AK5: „Ein Spielstand mit einem Feld mit falschem Typ (z. B. Münzen
      // als Text statt Zahl) wird geladen: Das Feld bekommt seinen
      // Standardwert.“
      final stand = GameState.ausJson(const <String, Object?>{
        'taschengeldCent': 'viele',
        'sparschweinCent': '12',
        'sparzielCent': [500],
        'sterne': 1.5,
        'xp': true,
        'levelAufstiegAusstehend': 'ja',
        'sparzielUngefeiert': 1,
        'outfitFrei': 'hut',
        'outfitAngelegt': {'a': 1},
        'character': 'Emma',
      });

      expect(
        stand.taschengeldCent,
        200,
        reason: 'Taschengeld: Standardwert ist das Startgeld.',
      );
      expect(stand.sparschweinCent, 0, reason: 'Sparschwein: 0.');
      expect(
        stand.sparzielCent,
        500,
        reason: 'Sparziel: Standardwert ist das Startziel.',
      );
      expect(
        stand.sterne,
        0,
        reason:
            'Sterne: 0 – eine Kommazahl ist keine '
            'ganze Zahl.',
      );
      expect(stand.xp, 0, reason: 'XP: 0 – ein Wahrheitswert ist keine Zahl.');
      expect(
        stand.levelAufstiegAusstehend,
        isFalse,
        reason: 'Flag: false – ein Text ist kein Wahrheitswert.',
      );
      expect(
        stand.sparzielUngefeiert,
        isFalse,
        reason: 'Flag: false – eine Zahl ist kein Wahrheitswert.',
      );
      expect(
        stand.outfitFrei,
        isEmpty,
        reason:
            'Liste: leer – ein Text ist '
            'keine Liste.',
      );
      expect(
        stand.outfitAngelegt,
        isEmpty,
        reason: 'Liste: leer – ein Objekt ist keine Liste.',
      );
      expect(
        stand.character,
        const Character(),
        reason:
            'Verschachteltes Objekt: Standard-Instanz – das Kind '
            'landet mit seinem Fortschritt im Spiel.',
      );
      expect(
        stand.spielstandVorhanden,
        isTrue,
        reason: 'Mit Standard-Charakter gilt der Spielstand als vorhanden.',
      );
      expect(stand.level, 1, reason: 'Level aus 0 XP.');
    });

    test('Gesunde Felder überleben neben defekten', () {
      final stand = GameState.ausJson(const <String, Object?>{
        'taschengeldCent': 'viele',
        'sparschweinCent': 123,
        'xp': 300,
        'sterne': 7,
        'levelAufstiegAusstehend': true,
        'outfitAngelegt': ['hut'],
        'character': {'frisur': 'locken'},
      });

      expect(
        stand.taschengeldCent,
        200,
        reason:
            'Nur das defekte Feld '
            'fällt auf den Standardwert.',
      );
      expect(stand.sparschweinCent, 123, reason: 'Gesundes Feld bleibt.');
      expect(stand.xp, 300, reason: 'Gesundes Feld bleibt.');
      expect(stand.sterne, 7, reason: 'Gesundes Feld bleibt.');
      expect(
        stand.levelAufstiegAusstehend,
        isTrue,
        reason: 'Gesundes Feld bleibt.',
      );
      expect(stand.outfitAngelegt, {'hut'}, reason: 'Gesundes Feld bleibt.');
      expect(
        stand.character?.frisur,
        Frisur.locken,
        reason: 'Gesundes Feld im verschachtelten Objekt bleibt.',
      );
    });

    test(
      'Listen behalten ihre Zeichenketten, unpassende Einträge fallen weg',
      () {
        final stand = GameState.ausJson(const <String, Object?>{
          'outfitFrei': ['hut', 5, null, 'kappe', true],
          'outfitAngelegt': 'keine Liste',
        });
        expect(stand.outfitFrei, {
          'hut',
          'kappe',
        }, reason: 'Nur Zeichenketten sind IDs; der Rest fällt weg.');
        expect(stand.outfitAngelegt, isEmpty, reason: 'Keine Liste → leer.');
      },
    );

    test('Charakter: fehlt das Feld oder ist es null, beginnt die Erstellung; '
        'kaputte Felder ergeben den Standard-Astronauten', () {
      expect(
        GameState.ausJson(const <String, Object?>{}).character,
        isNull,
        reason:
            'Ohne Feld character (ganz alter Stand): Erstellung wie '
            'bisher.',
      );
      expect(
        GameState.ausJson(const <String, Object?>{'character': null}).character,
        isNull,
        reason:
            'Die App schreibt null, solange kein Charakter existiert – '
            'das ist kein Defekt.',
      );
      expect(
        GameState.ausJson(const <String, Object?>{'character': 42}).character,
        const Character(),
        reason: 'Kein Objekt → Standard-Instanz.',
      );
      expect(
        GameState.ausJson(const <String, Object?>{
          'character': {
            'frisur': 7,
            'gesichtsform': ['rund'],
            'haarfarbe': 'rot',
            'anzugfarbe': null,
          },
        }).character,
        const Character(),
        reason: 'Jedes Merkmal mit falschem Typ: Standardwert des Merkmals.',
      );
      expect(
        GameState.ausJson(const <String, Object?>{
          'character': {
            'frisur': 'zipfel',
            'gesichtsform': 3,
            'haarfarbe': 0xFFE7C86E,
          },
        }).character,
        const Character(frisur: Frisur.zipfel, haarfarbe: Color(0xFFE7C86E)),
        reason:
            'Gesunde Merkmale bleiben, defekte und fehlende fallen auf '
            'den Standard.',
      );
      expect(
        GameState.ausJson(const <String, Object?>{
          'character': {'frisur': 'zukuenftige_frisur'},
        }).character,
        const Character(),
        reason: 'Unbekannter Name (künftige Version) → Standardwert.',
      );
    });

    test('Defekte Felder werden protokolliert – nur Name und Typ, nie den '
        'Wert', () {
      final protokoll = protokollAufzeichnen();

      GameState.ausJson(const <String, Object?>{
        'taschengeldCent': 'geheimes_wort',
        'xp': 300,
        'character': {'haarfarbe': 'rot'},
      });
      // Fehlende Felder (ältere Spielstände) sind kein Defekt.
      GameState.ausJson(const <String, Object?>{'xp': 1});
      final text = protokoll.join('\n');

      expect(
        text,
        contains('„taschengeldCent“'),
        reason: 'Das defekte Feld wird beim Namen genannt.',
      );
      expect(
        text,
        contains('String statt Zahl'),
        reason: 'Mit Typ des Werts und erwartetem Typ.',
      );
      expect(
        text,
        contains('„haarfarbe“'),
        reason: 'Auch im verschachtelten Objekt wird protokolliert.',
      );
      expect(
        text,
        isNot(contains('geheimes_wort')),
        reason: 'Der Wert selbst wird nicht ausgegeben.',
      );
      expect(
        text,
        isNot(contains('„sterne“')),
        reason: 'Ein fehlendes Feld wird nicht als Defekt protokolliert.',
      );
    });
  });

  group('GameState – Version des Spielstands (AP3, AK6)', () {
    test('toJson schreibt die aktuelle Version', () {
      expect(
        GameState.aktuelleSpielstandVersion,
        3,
        reason:
            'Version 3 seit Issue „Sechs neue Welten“ (AP6): '
            'weltenUngefeiert; Version 2 (AP1): Welt-Struktur und Alter.',
      );
      expect(
        GameState().toJson()['version'],
        GameState.aktuelleSpielstandVersion,
        reason: 'Jeder Speichervorgang schreibt die aktuelle Version.',
      );
    });

    test('versionAusJson: fehlt das Feld oder ist es keine Zahl, gilt die '
        'älteste bekannte Version', () {
      expect(
        GameState.versionAusJson(const <String, Object?>{}),
        1,
        reason:
            'Ohne version: älteste Version – der Stand durchläuft '
            'alle Migrationsschritte.',
      );
      expect(
        GameState.versionAusJson(const <String, Object?>{'version': '1'}),
        1,
        reason: 'Text statt Zahl: älteste Version.',
      );
      expect(
        GameState.versionAusJson(const <String, Object?>{'version': 7}),
        7,
        reason: 'Eine Zahl wird ausgewertet, auch eine unbekannte.',
      );
      expect(
        GameState.versionAusJson(const <String, Object?>{'version': 0}),
        0,
        reason: 'Auch 0 und negative Werte werden ausgewertet.',
      );
      expect(
        GameState.versionAusJson(const <String, Object?>{'version': -3}),
        -3,
      );
    });

    test('Die Migrationstabelle hat den Schritt 1 → 2 (Übernahme in die '
        'Welt-Struktur) und lässt neuere Stände unverändert', () {
      expect(
        GameState.migrationen.keys,
        [1, 2],
        reason:
            'Schritt 1 → 2 (Issue „Sechs neue Welten“, AP1: Welt-Struktur) '
            'und 2 → 3 (AP6: weltenUngefeiert).',
      );
      expect(
        GameState.migriereSpielstand(const {'version': 1, 'xp': 40}),
        containsPair('fortschritt', isA<Map>()),
        reason: 'Der Schritt 1 → 2 ist die Übernahme in die Welt-Struktur.',
      );
      for (final json in const <Map<String, Object?>>[
        {'version': 7, 'xp': 5},
        {'version': 3, 'xp': 5},
      ]) {
        expect(
          GameState.migriereSpielstand(json),
          same(json),
          reason:
              'Ohne Migrationsschritt kommt die Map unverändert '
              'zurück: $json',
        );
      }
      // Schritt 2 → 3 (AP6): Ein Stand der Version 2 bekommt die (leere)
      // Liste der ausstehenden Welt-Feiern; alles andere bleibt.
      expect(
        GameState.migriereSpielstand(const {'version': 2, 'xp': 5}),
        {'version': 2, 'xp': 5, 'weltenUngefeiert': isEmpty},
        reason: 'Der Schritt 2 → 3 ergänzt nur „weltenUngefeiert“.',
      );
    });

    test('migriereSpielstand führt die Schritte von der gespeicherten bis '
        'zur aktuellen Version aus', () {
      Map<String, Object?> aufEins(Map<String, Object?> stand) => {
        ...stand,
        'xp': 99,
        'version': 1,
      };
      final schritte = <int, StandMigration>{0: aufEins};

      expect(
        GameState.migriereSpielstand(const <String, Object?>{
          'version': 0,
          'xp': 5,
        }, schritte: schritte),
        {'version': 1, 'xp': 99},
        reason: 'Stand der Version 0 wird über den Schritt 0 → 1 gehoben.',
      );
      expect(
        GameState.migriereSpielstand(const <String, Object?>{
          'version': 1,
          'xp': 5,
        }, schritte: schritte),
        {'version': 1, 'xp': 5},
        reason: 'Aktuelle Version: kein Schritt.',
      );
      expect(
        GameState.migriereSpielstand(const <String, Object?>{
          'version': 7,
          'xp': 5,
        }, schritte: schritte),
        {'version': 7, 'xp': 5},
        reason: 'Neuere Version: wird nicht angetastet.',
      );
      expect(
        GameState.migriereSpielstand(const <String, Object?>{
          'version': -1,
          'xp': 5,
        }, schritte: schritte),
        {'version': 1, 'xp': 99},
        reason:
            'Fehlt ein Schritt (hier für -1), wird er übersprungen, die '
            'folgenden laufen weiter.',
      );
      expect(
        GameState.migriereSpielstand(const <String, Object?>{
          'version': 1,
          'xp': 5,
        }, schritte: schritte),
        {'version': 1, 'xp': 5},
        reason:
            'Für Version 1 gibt es in dieser Tabelle keinen Schritt '
            '(nur 0 → 1) – unverändert.',
      );
      expect(
        GameState.migriereSpielstand(
          const <String, Object?>{'xp': 5},
          schritte: {
            1: (stand) => {...stand, 'version': 2},
          },
        ),
        {'xp': 5, 'version': 2},
        reason:
            'Ohne version gilt die älteste Version 1 – ihr Schritt '
            '(1 → 2) läuft.',
      );

      // Mehrere Schritte laufen in der Reihenfolge ihrer Version.
      final reihenfolge = <int>[];
      StandMigration schritt(int von) => (Map<String, Object?> stand) {
        reihenfolge.add(von);
        return {...stand, 'version': von + 1};
      };
      GameState.migriereSpielstand(
        const <String, Object?>{'version': -2},
        schritte: {-2: schritt(-2), -1: schritt(-1), 0: schritt(0)},
      );
      expect(
        reihenfolge,
        [-2, -1, 0],
        reason:
            'Aufsteigend von der gespeicherten bis zur aktuellen '
            'Version.',
      );
    });

    test('Fehlt version oder hat es einen unbekannten Wert, wird der Stand '
        'trotzdem geladen; fehlende Felder werden ergänzt (AK6)', () {
      // AK6: „Fehlt das Feld version oder hat es einen unbekannten Wert,
      // wird der Stand trotzdem geladen; fehlende Felder werden mit
      // Standardwerten ergänzt.“
      for (final version in <Object?>[null, 0, 7, -1, 'eins']) {
        final json = <String, Object?>{
          'version': ?version,
          'character': {'frisur': 'lang'},
          'xp': 300,
        };
        final stand = GameState.ausJson(json);
        expect(
          stand.spielstandVorhanden,
          isTrue,
          reason: 'Version $version: der Stand wird geladen.',
        );
        expect(
          stand.xp,
          300,
          reason:
              'Version $version: bekannte Felder '
              'kommen an.',
        );
        expect(
          stand.character?.frisur,
          Frisur.lang,
          reason:
              'Version $version: bekanntes verschachteltes Objekt '
              'kommt an.',
        );
        expect(
          stand.taschengeldCent,
          200,
          reason: 'Version $version: fehlendes Feld wird ergänzt.',
        );
        expect(
          stand.outfitAngelegt,
          isEmpty,
          reason: 'Version $version: fehlende Liste wird ergänzt.',
        );
      }
    });

    test('Feld einer neueren Version wird ignoriert; nach dem Speichern '
        'steht die aktuelle Version in der Datei', () async {
      final persistenz = InMemoryPersistence();
      await persistenz.save({
        'version': 7,
        'character': const Character().toJson(),
        'xp': 300,
        'zukunftsfeld': 'x',
      });

      final stand = await GameState.laden(persistenz);

      expect(
        stand.xp,
        300,
        reason:
            'Bekannte Felder einer neueren Version '
            'werden gelesen.',
      );
      expect(
        stand.toJson().containsKey('zukunftsfeld'),
        isFalse,
        reason: 'Unbekannte Felder werden ignoriert.',
      );
      expect(
        persistenz.saveCalls,
        1,
        reason: 'Das Laden selbst speichert nicht.',
      );

      await stand.gibBelohnung(xpGewinn: 1, centGewinn: 0, sterneGewinn: 1);

      expect(
        (await persistenz.load())!['version'],
        GameState.aktuelleSpielstandVersion,
        reason: 'Die nächste Änderung schreibt die Version dieser App.',
      );
      expect(
        (await persistenz.load())!['xp'],
        301,
        reason: 'Der Fortschritt aus dem geladenen Stand bleibt.',
      );
    });

    test('Stand ohne version überlebt Neustart und hat danach die aktuelle '
        'Version', () async {
      final persistenz = InMemoryPersistence();
      await persistenz.save({
        'character': const Character().toJson(),
        'sterne': 12,
      });

      final stand = await GameState.laden(persistenz);
      expect(stand.sterne, 12, reason: 'Der Stand lädt ohne version.');
      await stand.outfitAnlegen(OutfitTeil.brille);

      final neu = await GameState.laden(persistenz);
      expect(neu.outfitAngelegt, {'brille'}, reason: 'Roundtrip.');
      expect(
        (await persistenz.load())!['version'],
        GameState.aktuelleSpielstandVersion,
        reason:
            'Beim nächsten Speichern steht die aktuelle Version in der '
            'Datei.',
      );
    });
  });

  group('GameState.laden – verlässt den Ladebildschirm in jedem Fall', () {
    test(
      'Persistenz, deren load wirft: Standard-Spielstand statt Fehler',
      () async {
        final stand = await GameState.laden(_WerfendeLoadPersistenz());

        expect(
          stand.spielstandVorhanden,
          isFalse,
          reason: 'Regulärer Erststart mit Charaktererstellung.',
        );
        expect(
          stand.taschengeldCent,
          200,
          reason:
              'Startgeld des '
              'Standard-Spielstands.',
        );
        expect(
          stand.persistenz,
          isA<_WerfendeLoadPersistenz>(),
          reason: 'Die Persistenz bleibt verbunden – speichern geht weiter.',
        );
      },
    );

    test(
      'Defekter Spielstand in der Persistenz: lädt mit Standardwerten',
      () async {
        final persistenz = InMemoryPersistence();
        await persistenz.save({'taschengeldCent': 'viele', 'xp': 300});

        final stand = await GameState.laden(persistenz);

        expect(stand.xp, 300, reason: 'Gesundes Feld kommt an.');
        expect(
          stand.taschengeldCent,
          200,
          reason: 'Defektes Feld: Standardwert.',
        );
        expect(
          stand.spielstandVorhanden,
          isFalse,
          reason:
              'Ohne Charakter-Feld beginnt die Erstellung – Fortschritt '
              'bleibt.',
        );
      },
    );

    testWidgets('App verlässt den Ladebildschirm bei einem Spielstand mit '
        'defekten Feldern und zeigt die Spielwelt (AK5)', (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      await persistenz.save({
        'version': 1,
        'character': {'frisur': 'locken'},
        'taschengeldCent': 'viele',
        'sterne': 12.5,
        'xp': 300,
        'outfitAngelegt': 'keine Liste',
        'alter': 7, // mit Alter startet die App direkt (AP2)
      });

      await tester.pumpWidget(
        MuenzRaketeApp(
          persistenz: persistenz,
          sound: FakeSoundService(),
          sprache: FakeSpeechService(),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(
        find.byType(ZustandScope),
        findsOneWidget,
        reason: 'Der Ladebildschirm (ohne ZustandScope) ist verlassen.',
      );
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason:
            'Mit dem Charakter aus der Datei startet die App in der '
            'Spielwelt, nicht in der Charaktererstellung.',
      );
      expect(
        find.text('2,00 €'),
        findsOneWidget,
        reason: 'Defektes Taschengeld-Feld: Standardwert 2,00 € im HUD.',
      );
      expect(
        find.text('Level 4'),
        findsOneWidget,
        reason: 'Gesundes XP-Feld (300) kommt an.',
      );
      expect(
        tester.takeException(),
        isNull,
        reason: 'Kein unbehandelter Fehler beim Laden.',
      );
    });

    testWidgets('App verlässt den Ladebildschirm auch ohne version und '
        'startet mit dem Stand in der Spielwelt (AK6)', (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      await persistenz.save({
        'character': const Character().toJson(),
        'taschengeldCent': 470,
        'alter': 7, // mit Alter startet die App direkt (AP2)
      });

      await tester.pumpWidget(
        MuenzRaketeApp(
          persistenz: persistenz,
          sound: FakeSoundService(),
          sprache: FakeSpeechService(),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(
        find.byType(ZustandScope),
        findsOneWidget,
        reason: 'Der Ladebildschirm ist verlassen.',
      );
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Ohne version lädt der Stand trotzdem – Spielwelt.',
      );
      expect(
        find.text('4,70 €'),
        findsOneWidget,
        reason: 'Das Taschengeld aus der Datei steht im HUD.',
      );
    });

    testWidgets('Wirft die Persistenz beim Laden, landet die App auf dem '
        'Startbildschirm statt auf dem Ladebildschirm (AK5)', (tester) async {
      alsTablet(tester);

      await tester.pumpWidget(
        MuenzRaketeApp(
          persistenz: _WerfendeLoadPersistenz(),
          sound: FakeSoundService(),
          sprache: FakeSpeechService(),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(
        find.byType(ZustandScope),
        findsOneWidget,
        reason:
            'Der Ladebildschirm ist verlassen – die Fangstelle in '
            'GameState.laden liefert den Standard-Spielstand.',
      );
      expect(
        find.byKey(const Key('start_button')),
        findsOneWidget,
        reason:
            'Standard-Spielstand: regulärer Erststart mit '
            'Charaktererstellung.',
      );
      expect(
        find.text('MünzRakete'),
        findsOneWidget,
        reason: 'Der Startbildschirm steht.',
      );
      expect(
        tester.takeException(),
        isNull,
        reason: 'Kein unbehandelter Fehler.',
      );
    });
  });
}

/// Geld-Stückelung und -Formatierung (Anforderung 16, AP5).

void gruppeMoney() {
  group('Muenze und Schein (AP5)', () {
    test('Stückelung entspricht Anforderung 16', () {
      expect(Muenze.values.map((m) => m.cent), [1, 2, 5, 10, 20, 50, 100, 200]);
      expect(Schein.values.map((s) => s.cent), [500, 1000, 2000]);
      expect(Geld.muenzwerte, [1, 2, 5, 10, 20, 50, 100, 200]);
      expect(Geld.scheinwerte, [500, 1000, 2000]);
    });

    test('fuer() findet das passende Stück oder null', () {
      expect(Muenze.fuer(10)?.cent, 10);
      expect(Muenze.fuer(200)?.cent, 200);
      expect(Muenze.fuer(3), isNull, reason: '3 Cent gibt es nicht.');
      expect(Muenze.fuer(500), isNull, reason: '500 Cent ist ein Schein.');
      expect(Schein.fuer(1000)?.cent, 1000);
      expect(Schein.fuer(100), isNull);
    });

    test('istSchein und istBekannt', () {
      expect(Geld.istSchein(1), isFalse);
      expect(Geld.istSchein(200), isFalse);
      expect(Geld.istSchein(500), isTrue);
      expect(Geld.istSchein(2000), isTrue);
      expect(Geld.istBekannt(20), isTrue);
      expect(Geld.istBekannt(300), isFalse);
    });
  });

  group('Geld.anzeigen (AP5)', () {
    test('formatiert Cent-Beträge mit Komma', () {
      expect(Geld.anzeigen(0), '0,00 €');
      expect(Geld.anzeigen(1), '0,01 €');
      expect(Geld.anzeigen(50), '0,50 €');
      expect(Geld.anzeigen(125), '1,25 €');
      expect(Geld.anzeigen(200), '2,00 €');
      expect(Geld.anzeigen(2000), '20,00 €');
    });
  });

  group('Geld.anzeigen mit negativen Beträgen', () {
    // Issue „Spielstand sicher speichern, Fehlerberichte schlanker, Tests
    // schneller“, AP11 (Kriterium 22): Negative Beträge tragen ein führendes
    // Minuszeichen, z. B. „-12,50 €“.

    test('Negative Beträge tragen das Minuszeichen vor dem Betrag', () {
      expect(
        Geld.anzeigen(-1250),
        '-12,50 €',
        reason: 'AK22: Der Beispielbetrag -12,50 € aus dem Kriterium.',
      );
      expect(
        Geld.anzeigen(-100),
        '-1,00 €',
        reason: 'AK22: Minus vor dem vollen Euro-Betrag.',
      );
      expect(
        Geld.anzeigen(-123456),
        '-1234,56 €',
        reason: 'AK22: Auch große negative Beträge bleiben korrekt.',
      );
    });

    test('Negative Beträge unter einem Euro behalten das Minuszeichen', () {
      // Vorher fiel das Vorzeichen weg: „0,50 €“ statt „-0,50 €“, weil der
      // Euro-Teil 0 ist und der Cent-Teil ohne Vorzeichen gerechnet wurde.
      expect(
        Geld.anzeigen(-50),
        '-0,50 €',
        reason: 'AK22: 50 Cent im Minus sind kein Guthaben von 50 Cent.',
      );
      expect(
        Geld.anzeigen(-1),
        '-0,01 €',
        reason: 'AK22: Der kleinste negative Betrag trägt das Minus.',
      );
      expect(
        Geld.anzeigen(-99),
        '-0,99 €',
        reason: 'AK22: Größter Betrag unter einem Euro im Minus.',
      );
    });

    test('Null und positive Beträge zeigen kein Minuszeichen', () {
      expect(
        Geld.anzeigen(0),
        '0,00 €',
        reason: 'AK22: Null ist weder positiv noch negativ.',
      );
      expect(Geld.anzeigen(50), '0,50 €');
      expect(Geld.anzeigen(1250), '12,50 €');
      expect(
        Geld.anzeigen(1250),
        Geld.anzeigen(-1250).replaceFirst('-', ''),
        reason: 'AK22: Betrag und Gegenbetrag unterscheiden sich nur im '
            'Minuszeichen.',
      );
    });

    test('Jeder negative Betrag zeigt denselben Zahlenwert wie sein '
        'Gegenstück', () {
      for (final cent in [1, 5, 50, 99, 100, 101, 1250, 2000, 99999]) {
        expect(
          Geld.anzeigen(-cent),
          '-${Geld.anzeigen(cent)}',
          reason: 'AK22: -$cent Cent ist das Gegenteil von $cent Cent.',
        );
      }
    });
  });

  group('Wertzahl und Einheit für Kisten und Stücke (AP5)', () {
    test('Münzen unter 1 Euro zeigen Cent-Zahl', () {
      expect(Geld.wertzahl(1), '1');
      expect(Geld.wertzahl(50), '50');
      expect(Geld.einheit(50), 'ct');
    });

    test('Euro-Münzen und Scheine zeigen Euro-Zahl', () {
      expect(Geld.wertzahl(100), '1');
      expect(Geld.einheit(100), '€');
      expect(Geld.wertzahl(200), '2');
      expect(Geld.wertzahl(2000), '20');
      expect(Geld.einheit(2000), '€');
    });
  });

  group('Geld.stueckeln (AP6: Münz-Reihe und Wechselgeld)', () {
    test('zerlegt große Werte zuerst', () {
      expect(Geld.stueckeln(120), [100, 20]);
      expect(Geld.stueckeln(250), [200, 50]);
      expect(Geld.stueckeln(50), [50]);
      expect(Geld.stueckeln(150), [100, 50]);
      expect(Geld.stueckeln(80), [50, 20, 10]);
    });

    test('Summe der Stücke ergibt immer den Betrag zurück', () {
      for (final cent in [1, 3, 7, 30, 80, 120, 150, 250, 349, 2000]) {
        expect(
          Geld.stueckeln(cent).fold(0, (a, b) => a + b),
          cent,
          reason: 'Stückelung von $cent Cent muss aufgehen.',
        );
        for (final stueck in Geld.stueckeln(cent)) {
          expect(
            Geld.istBekannt(stueck),
            isTrue,
            reason: '$stueck muss ein echtes Geldstück sein.',
          );
        }
      }
    });

    test('0 Cent ergeben keine Stücke', () {
      expect(Geld.stueckeln(0), isEmpty);
    });

    group('Geld.stueckelnZaehlbar (Issue „Sechs neue Welten“, Review PR #35: '
        'Stufen 1–2 zählen Euro in 1-€-Stücken)', () {
      test('jeder ganze Euro ist ein eigenes 1-€-Stück, keine 2-€-Stücke', () {
        expect(Geld.stueckelnZaehlbar(200), [100, 100]);
        expect(Geld.stueckelnZaehlbar(300), [100, 100, 100]);
        expect(Geld.stueckelnZaehlbar(500), [100, 100, 100, 100, 100]);
        expect(Geld.stueckelnZaehlbar(100), [100]);
        expect(
          Geld.stueckelnZaehlbar(1000),
          [100, 100, 100, 100, 100, 100, 100, 100, 100, 100],
          reason: 'Auch 10 € bleiben zehn Münzen – kein Schein entsteht.',
        );
      });

      test('unter einem Euro zerfällt der Betrag wie stueckeln (50 ct halbe '
          'Münze)', () {
        expect(Geld.stueckelnZaehlbar(150), [100, 50]);
        expect(Geld.stueckelnZaehlbar(50), [50]);
        expect(Geld.stueckelnZaehlbar(120), [100, 20]);
        expect(Geld.stueckelnZaehlbar(5), [5]);
      });

      test('Summe der Stücke ergibt immer den Betrag, jedes Stück ist echt', () {
        for (final cent in [
          0, 1, 5, 50, 80, 100, 120, 150, 200, 250, 400, 600, 1234, 2000,
        ]) {
          final stuecke = Geld.stueckelnZaehlbar(cent);
          expect(
            stuecke.fold(0, (a, b) => a + b),
            cent,
            reason: 'Zählbare Stückelung von $cent Cent muss aufgehen.',
          );
          for (final stueck in stuecke) {
            expect(
              Geld.istBekannt(stueck),
              isTrue,
              reason: '$stueck muss ein echtes Geldstück sein.',
            );
            expect(
              stueck,
              lessThan(200),
              reason: 'Kein 2-€-Stück und kein Schein in der zählbaren '
                  'Stückelung.',
            );
          }
        }
      });

      test('0 Cent ergeben keine Stücke', () {
        expect(Geld.stueckelnZaehlbar(0), isEmpty);
      });
    });
  });
}

/// Outfit-Katalog (AP8, AK29): Freischaltung über Fortschritt.

void gruppeOutfit() {
  group('OutfitTeil (AP8)', () {
    test('stabile IDs für den Spielstand', () {
      expect(OutfitTeil.hut.id, 'hut');
      expect(OutfitTeil.kappe.id, 'kappe');
      expect(OutfitTeil.brille.id, 'brille');
    });

    test('Bedingungen folgen dem Entwurfs-Balancing', () {
      expect(OutfitTeil.hut.benoetigtesLevel, 2);
      expect(OutfitTeil.hut.benoetigteSterne, 0);
      expect(OutfitTeil.kappe.benoetigteSterne, 6);
      expect(OutfitTeil.brille.benoetigteSterne, 12);
    });

    test('freigeschaltet: Hut ab Level 2 – auch ohne Sterne (AK29)', () {
      expect(
        OutfitTeil.hut.freigeschaltet(level: 1, sterne: 0),
        isFalse,
        reason: 'Vor Level 2 ist der Hut noch gesperrt.',
      );
      expect(
        OutfitTeil.hut.freigeschaltet(level: 2, sterne: 0),
        isTrue,
        reason: 'Mit Level 2 schaltet sich der Hut von selbst frei.',
      );
    });

    test('freigeschaltet: Kappe ab 6 Sternen, Brille ab 12 Sternen', () {
      expect(OutfitTeil.kappe.freigeschaltet(level: 1, sterne: 5), isFalse);
      expect(OutfitTeil.kappe.freigeschaltet(level: 1, sterne: 6), isTrue);
      expect(OutfitTeil.brille.freigeschaltet(level: 5, sterne: 11), isFalse);
      expect(OutfitTeil.brille.freigeschaltet(level: 5, sterne: 12), isTrue);
    });

    test('ausId: bekannte IDs finden, unbekannte bleiben ignoriert', () {
      expect(OutfitTeil.ausId('hut'), OutfitTeil.hut);
      expect(OutfitTeil.ausId('kappe'), OutfitTeil.kappe);
      expect(OutfitTeil.ausId('zukuenftiges_teil'), isNull);
      expect(OutfitTeil.ausId(null), isNull);
    });

    test(
      'Namen wie im Entwurf 10_ankleide_*: Ohne, Zauberhut, Kappe, Sternbrille',
      () {
        expect(OutfitTeil.hut.label, 'Zauberhut');
        expect(OutfitTeil.kappe.label, 'Kappe');
        expect(OutfitTeil.brille.label, 'Sternbrille');
      },
    );

    test('Jedes Teil gehört zur Reihe Kopf (AP7, Kriterium 10)', () {
      expect(OutfitKategorie.kopf.label, 'Kopf');
      for (final teil in OutfitTeil.values) {
        expect(
          teil.kategorie,
          OutfitKategorie.kopf,
          reason: '${teil.label} sitzt auf dem Kopf.',
        );
      }
    });
  });
}

/// Belohnungs-Overlay nach dem Minispiel (UI-Überholung 2, Teil 2 – AP5,
/// Akzeptanzkriterium 7): Die Belohnungs-Karte lässt keinen Inhalt des
/// Screens dahinter durchscheinen; der Abdunkler bleibt.
///
/// Issue-Punkt 4: In der Belohnung nach dem Einkaufen standen „Schublade“,
/// eine Münze und „noch … €“ aus dem Minispiel sichtbar hinter „Geschafft!“,
/// den Sternen und dem XP-Chip – die Karte trug Farbe *und* Glas-Verlauf in
/// einer einzigen `BoxDecoration`, und Flutter malt dann nur den Verlauf,
/// dessen Lila mit 55 % Deckkraft beginnt.
///
/// Drei Nachweise, alle mit dem echten [BelohnungsOverlay] im echten Gerüst
/// ([ScreenScaffold], wie die Minispiele es einbauen) in allen
/// Prüfgrößen (Querformat), nach Ende aller Animationen (`pumpAndSettle`):
///
/// 1. **Struktur:** Die Karte der Belohnung ist eine [DialogKarte] (deckende
///    Unterlage unter dem Glas-Verlauf) mit eigenem Key; Kosmo sitzt mit
///    12 dp Abstand über der Karte, nicht auf ihrer Ecke (Kriterium 5), und
///    die Feier passt vollständig ins Bild (kein Scrollen nötig).
/// 2. **Pixel:** Derselbe Screen wird mit grünem und mit rotem Hintergrund
///    hinter dem Abdunkler gerendert. Innerhalb der Karte müssen alle Pixel
///    gleich bleiben (die Karte deckt ab); außerhalb müssen sie sich
///    unterscheiden (die Probe ist empfindlich). Gegenprobe: eine Karte im
///    alten Aufbau (Farbe und Verlauf in einer Fläche, gleiche Größe, gleicher
///    Platz) *muss* den Hintergrund durchlassen – sonst wäre das Issue nicht
///    reproduziert und die Probe blind.
/// 3. **Abdunkler:** Ohne Overlay ist der Screen an Stellen außerhalb der
///    Karte heller als mit – der Abdunkler ist geblieben.

void gruppeBelohnungDeckung() {
  const overlay = Key('belohnung');
  const karte = Key('belohnung_karte');
  const kosmo = Key('belohnung_kosmo');

  /// Innenrand der Karte, ab dem gemessen wird (hinter dem Ecken-Radius).
  final kartenRand = AppRadius.karte + 2;

  /// Der Screen hinter der Belohnung – wie im Einkaufsladen nach dem Kauf
  /// („Schublade“, eine Münze, „noch … €“): eine grelle Fläche in [farbe] mit
  /// weißem Text und einem weißen Kreis in Bildmitte (unter der Karte).
  Widget screen(Color farbe) => ColoredBox(
    color: farbe,
    child: Stack(
      children: [
        const Positioned(
          left: 40,
          top: 160,
          child: Text(
            'SCHUBLADE',
            style: TextStyle(fontSize: 72, color: Color(0xFFFFFFFF)),
          ),
        ),
        const Positioned(
          right: 60,
          bottom: 160,
          child: Text(
            'noch 0,80 €',
            style: TextStyle(fontSize: 72, color: Color(0xFFFFFFFF)),
          ),
        ),
        Center(
          child: Container(
            width: 300,
            height: 300,
            decoration: const BoxDecoration(
              color: Color(0xFFFFFFFF),
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    ),
  );

  /// Die Belohnung über dem Screen; mit [alteKarte] stattdessen der
  /// Abdunkler mit einer Karte im alten Aufbau (Deckfarbe und Glas-Verlauf in
  /// *einer* Fläche – Issue-Punkt 4) an derselben Stelle und in derselben
  /// Größe wie die Belohnungs-Karte (Gegenprobe).
  Widget baum(Color farbe, {Rect? alteKarte}) {
    if (alteKarte != null) {
      return MaterialApp(
        home: ScreenScaffold(
          body: screen(farbe),
          overlay: Positioned.fill(
            key: overlay,
            child: ColoredBox(
              color: AppColors.scrim,
              child: Stack(
                children: [
                  Positioned.fromRect(
                    rect: alteKarte,
                    child: DecoratedBox(
                      key: karte,
                      decoration: BoxDecoration(
                        color: AppColors.hintergrund,
                        gradient: DialogKarte.glasVerlauf,
                        borderRadius: DialogKarte.ecken,
                        border: Border.all(color: AppColors.glassRand),
                        boxShadow: AppShadows.dialog,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return MaterialApp(
      home: ScreenScaffold(
        body: screen(farbe),
        overlay: BelohnungsOverlay(sterne: 3, xpGewinn: 40, centGewinn: 80),
      ),
    );
  }

  testWidgets(
    'Die Belohnungs-Karte ist eine DialogKarte mit eigenem Key, Kosmo sitzt 12 dp über ihr (AK7, Kriterium 5)',
    (tester) async {
      alsAufloesung(tester, pruefgroessen.first.groesse);
      await tester.pumpWidget(baum(const Color(0xFF00FF00)));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      final dialogKarte = find.descendant(
        of: find.byKey(overlay),
        matching: find.byType(DialogKarte),
      );
      expect(
        dialogKarte,
        findsOneWidget,
        reason:
            'Die Karte der Belohnung ist eine DialogKarte (deckende '
            'Unterlage unter dem Glas-Verlauf) – derselbe Baustein wie in der '
            'Level-Feier.',
      );
      expect(
        find.byKey(karte),
        findsOneWidget,
        reason: 'Die Karte trägt ihren eigenen Key (belohnung_karte).',
      );
      expect(
        tester.widget<DialogKarte>(dialogKarte).key,
        karte,
        reason: 'Der Key sitzt an der DialogKarte selbst.',
      );
      expect(
        find.text('Geschafft!'),
        findsOneWidget,
        reason: 'Titel, Sterne und Zähler stehen unverändert in der Karte.',
      );
      expect(
        find.text('+40 XP'),
        findsOneWidget,
        reason: 'Der XP-Zähler steht am Endwert (Animation beendet).',
      );
      expect(
        find.text('+0,80 €'),
        findsOneWidget,
        reason: 'Der Geld-Zähler steht am Endwert (Animation beendet).',
      );
      expect(
        tester.widget<DialogKarte>(dialogKarte).child,
        isA<Padding>(),
        reason:
            'Der Inhalt der Karte (Padding und Spalte) ist unverändert '
            'das Kind der DialogKarte.',
      );

      // Kriterium 5: Kosmo 12 dp über der Karte, mittig – nicht auf der Ecke.
      final kosmoRect = tester.getRect(find.byKey(kosmo));
      final kartenRect = tester.getRect(find.byKey(karte));
      expect(
        kartenRect.top - kosmoRect.bottom,
        closeTo(AppSpacing.s12, 0.5),
        reason:
            'Kosmo sitzt mit dem Mindestabstand über der Karte (vorher '
            'schwebte er über der linken oberen Ecke).',
      );
      expect(
        kosmoRect.center.dx,
        closeTo(kartenRect.center.dx, 0.5),
        reason: 'Kosmo steht mittig über der Karte (wie in der Level-Feier).',
      );
      expect(
        kosmoRect.overlaps(kartenRect),
        isFalse,
        reason: 'Kosmo überdeckt keinen Teil der Karte.',
      );
    },
  );

  group('Belohnungs-Karte deckt ab (AK7)', () {
    for (final groesse in pruefgroessen) {
      testWidgets('Über grünem und rotem Screen zeigt die Belohnungs-Karte pixelgleich '
          'dasselbe Bild, außerhalb scheint der Screen durch den Abdunkler; der '
          'alte Aufbau ließ ihn durch — ${groesse.name}', (tester) async {
        alsAufloesung(tester, groesse.groesse);

        Future<({Bild bild, Rect karte, Rect kosmo})> aufnehmen(
          Color farbe, {
          Rect? alteKarte,
        }) async {
          await tester.pumpWidget(baum(farbe, alteKarte: alteKarte));
          // Alle Animationen der Feier sind endlich: Nach dem Settle steht
          // der Endzustand (Sterne, Zähler, Konfetti verblasst).
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            tester.hasRunningAnimations,
            isFalse,
            reason: 'Geprüft wird nach Ende aller Animationen.',
          );
          await bilderAufloesen(tester);
          return (
            bild: await bilddaten(tester, find.byKey(overlay)),
            karte: tester.getRect(find.byKey(karte)),
            kosmo: alteKarte == null
                ? tester.getRect(find.byKey(kosmo))
                : Rect.zero,
          );
        }

        final gruen = await aufnehmen(const Color(0xFF00FF00));
        final rot = await aufnehmen(const Color(0xFFFF0000));
        // Gegenprobe: der alte Aufbau (Farbe und Verlauf in einer Fläche)
        // an derselben Stelle und in derselben Größe.
        final altGruen = await aufnehmen(
          const Color(0xFF00FF00),
          alteKarte: gruen.karte,
        );
        final altRot = await aufnehmen(
          const Color(0xFFFF0000),
          alteKarte: gruen.karte,
        );

        final bildschirm = Offset.zero & groesse.groesse;

        // Die Feier passt vollständig ins Bild: Kosmo oben, Karte darunter,
        // nichts abgeschnitten (der Scroll-View muss nicht scrollen).
        expect(
          gruen.karte,
          rot.karte,
          reason: 'Die Karte liegt in beiden Aufnahmen an derselben Stelle.',
        );
        for (final (name, rect) in [
          ('Kosmo', gruen.kosmo),
          ('Karte', gruen.karte),
        ]) {
          expect(
            bildschirm.contains(rect.topLeft) &&
                bildschirm.contains(rect.bottomRight),
            isTrue,
            reason:
                '$name ($rect) liegt vollständig im Bild ($bildschirm) – '
                'die Feier wird nicht abgeschnitten.',
          );
        }
        expect(
          gruen.karte.top - gruen.kosmo.bottom,
          closeTo(AppSpacing.s12, 0.5),
          reason: 'Kosmo sitzt 12 dp über der Karte (Kriterium 5).',
        );

        // Die Probe ist empfindlich: Außerhalb der Karte scheint der Screen
        // durch den Abdunkler (grün vs. rot) – an den vier Ecken.
        final aussen = <Offset>[
          const Offset(20, 20),
          Offset(bildschirm.width - 20, 20),
          Offset(20, bildschirm.height - 20),
          Offset(bildschirm.width - 20, bildschirm.height - 20),
        ];
        for (final p in aussen) {
          expect(
            gruen.bild.an(p),
            isNot(rot.bild.an(p)),
            reason:
                'Außerhalb der Karte muss der Screen durch den Abdunkler '
                'sichtbar sein – sonst misst die Probe nichts ($p).',
          );
        }

        // Die Karte: kein Pixel hängt vom Screen dahinter ab. Gemessen im
        // Inneren (um den Ecken-Radius eingezogen) – in den gerundeten Ecken
        // liegt von Natur aus der Abdunkler, das ist Geometrie.
        final punkte = raster(
          gruen.karte,
          rand: kartenRand,
          schritt: 3,
        ).toList();
        expect(punkte, isNotEmpty);
        final durchscheinend = punkte
            .where((p) => gruen.bild.an(p) != rot.bild.an(p))
            .toList();
        expect(
          durchscheinend,
          isEmpty,
          reason:
              '${durchscheinend.length} von ${punkte.length} Pixeln der '
              'Karte ändern sich mit dem Screen dahinter – „Schublade“, '
              'Münze oder „noch … €“ scheinen durch die Karte (erste '
              'Stelle: ${durchscheinend.isEmpty ? '-' : durchscheinend.first}).',
        );

        // Gegenprobe: Der alte Aufbau ließ den Screen durch die Karte – so
        // entstand das Issue; die Probe muss das sehen.
        var altVerschieden = 0;
        for (final p in raster(altGruen.karte, rand: 6, schritt: 6)) {
          if (altGruen.bild.an(p) != altRot.bild.an(p)) altVerschieden++;
        }
        expect(
          altVerschieden,
          greaterThan(0),
          reason:
              'Der alte Aufbau (Farbe und Verlauf in einer Fläche) ist '
              'durchscheinend – die Probe wäre sonst blind.',
        );

        // Der Abdunkler bleibt: Ohne Overlay ist der Screen an denselben
        // Stellen heller als mit Feier.
        await tester.pumpWidget(
          MaterialApp(
            home: ScreenScaffold(body: screen(const Color(0xFF00FF00))),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        final ohne = await bilddaten(tester, find.byType(ScreenScaffold));
        int helligkeit(({int r, int g, int b, int a}) c) => c.r + c.g + c.b;
        for (final p in aussen) {
          expect(
            gruen.bild.an(p),
            isNot(ohne.an(p)),
            reason:
                'Mit Feier sieht die Stelle $p anders aus als ohne – '
                'sonst gäbe es keinen Abdunkler.',
          );
          expect(
            helligkeit(gruen.bild.an(p)),
            lessThan(helligkeit(ohne.an(p))),
            reason:
                'Mit Feier muss die Stelle $p dunkler sein als ohne '
                '(${gruen.bild.an(p)} vs. ${ohne.an(p)}) – der Abdunkler '
                'ist geblieben.',
          );
        }
      });
    }
  });
}

/// Registry der Orte (AP3): Die Spielwelt-Übersicht baut ihre Karten
/// ausschließlich daraus (AK10).
class _TestOrt extends Place {
  const _TestOrt(this.ortId, [this.ortName = 'Test-Ort']);
  final String ortId;
  final String ortName;
  @override
  String get id => ortId;
  @override
  String get name => ortName;
  @override
  Widget get pictogram => const SizedBox.shrink();
  @override
  Widget buildScreen(BuildContext context) => const SizedBox.shrink();
}

void gruppePlaceRegistry() {
  group('PlaceRegistry (AK8, AK10)', () {
    late PlaceRegistry registry;

    setUp(() {
      registry = PlaceRegistry();
    });

    test('enthält standardmäßig Geldstadt, Einkaufsladen und Bank (AK8)', () {
      expect(registry.places.map((o) => o.id).toList(), [
        'geldstadt',
        'einkaufsladen',
        'bank',
      ]);
      for (final ort in registry.places) {
        expect(
          ort.name,
          isNotEmpty,
          reason: 'Jeder Ort braucht einen Namen für die Karte.',
        );
        expect(
          ort.pictogram,
          isA<Widget>(),
          reason: 'Jeder Ort braucht ein Piktogramm.',
        );
      }
    });

    test('registrieren meldet einen zusätzlichen Ort an (AK10)', () {
      registry.registrieren(const _TestOrt('spielplatz'));
      expect(registry.places.length, 4);
      expect(registry.places.map((o) => o.id), contains('spielplatz'));
      expect(registry.finde('spielplatz'), isA<Place>());
    });

    test('jeder Standardort trägt seine Unterzeile für die Kachel '
        '(UI-Überholung 2, Teil 2 – AP2, AK8)', () {
      // Statische Zuordnung aus dem Entwurf 02_welt_*.
      const erwartet = {
        'geldstadt': 'Münzen sortieren',
        'einkaufsladen': 'Bezahlen lernen',
        'bank': 'Sparen & Zinsen',
      };
      for (final MapEntry(key: id, value: text) in erwartet.entries) {
        expect(
          registry.finde(id)?.unterzeile,
          text,
          reason:
              'Die Kachel von „$id“ zeigt die Unterzeile aus dem '
              'Entwurf.',
        );
      }
      expect(
        const _TestOrt('spielplatz').unterzeile,
        isEmpty,
        reason: 'Ein Ort ohne Unterzeile zeigt keine (Standard leer).',
      );
    });

    test('registrieren ersetzt einen Ort mit derselben ID', () {
      registry.registrieren(const _TestOrt('bank', 'Große Bank'));
      expect(
        registry.places.length,
        3,
        reason: 'Ersetzen darf keinen doppelten Eintrag erzeugen.',
      );
      expect(registry.finde('bank')?.name, 'Große Bank');
    });

    test('finde liefert null bei unbekannter ID', () {
      expect(registry.finde('gibtsnicht'), isNull);
    });

    test('entfernen nimmt genau den einen Ort heraus', () {
      expect(registry.entfernen('einkaufsladen'), isTrue);
      expect(registry.entfernen('einkaufsladen'), isFalse);
      expect(registry.places.map((o) => o.id).toList(), ['geldstadt', 'bank']);
    });

    test('zuruecksetzen stellt die Standardorte wieder her', () {
      registry.registrieren(const _TestOrt('spielplatz'));
      registry.entfernen('bank');
      registry.zuruecksetzen();
      expect(registry.places.map((o) => o.id).toList(), [
        'geldstadt',
        'einkaufsladen',
        'bank',
      ]);
    });
  });

  test('die globale placeRegistry startet mit den Standardorten', () {
    expect(placeRegistry.places.map((o) => o.id).toList(), [
      'geldstadt',
      'einkaufsladen',
      'bank',
    ]);
  });
}

/// Registry der Minispiele (AP5–AP7, gleiche Mechanik wie die Place-Registry).

void gruppeMinigameRegistry() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MinigameRegistry (AP5–AP7)', () {
    test('das Geldstadt-Minispiel ist standardmäßig registriert', () {
      final registry = MinigameRegistry();
      expect(
        registry.spiele.map((s) => s.id),
        contains(GeldstadtSortieren.idWert),
      );
      expect(
        registry.finde(GeldstadtSortieren.idWert),
        isA<GeldstadtSortieren>(),
      );
    });

    test('das Einkaufsladen-Minispiel ist standardmäßig registriert (AP6)', () {
      final registry = MinigameRegistry();
      expect(
        registry.spiele.map((s) => s.id),
        contains(EinkaufsladenBezahlen.idWert),
      );
      expect(
        registry.finde(EinkaufsladenBezahlen.idWert),
        isA<EinkaufsladenBezahlen>(),
      );
    });

    test('das Sparabenteuer-Minispiel ist standardmäßig registriert (AP7)', () {
      final registry = MinigameRegistry();
      expect(
        registry.spiele.map((s) => s.id),
        contains(SparAbenteuerWerfen.idWert),
      );
      expect(
        registry.finde(SparAbenteuerWerfen.idWert),
        isA<SparAbenteuerWerfen>(),
      );
    });

    test('finde liefert null für unbekannte IDs', () {
      expect(MinigameRegistry().finde('gibts_nicht'), isNull);
    });

    test('registrieren ersetzt einen Eintrag mit gleicher ID (idempotent)', () {
      final registry = MinigameRegistry();
      final anzahlVorher = registry.spiele.length;
      registry.registrieren(const GeldstadtSortieren());
      registry.registrieren(const GeldstadtSortieren());
      expect(
        registry.spiele.where((s) => s.id == GeldstadtSortieren.idWert),
        hasLength(1),
      );
      expect(registry.spiele.length, anzahlVorher);
    });

    test('entfernen nimmt ein Minispiel raus, zuruecksetzen stellt es her', () {
      final registry = MinigameRegistry();
      expect(registry.entfernen(GeldstadtSortieren.idWert), isTrue);
      expect(registry.finde(GeldstadtSortieren.idWert), isNull);
      expect(registry.entfernen(GeldstadtSortieren.idWert), isFalse);

      registry.zuruecksetzen();
      expect(registry.finde(GeldstadtSortieren.idWert), isNotNull);
    });

    test('zusätzliche Minispiele erscheinen neben den Standardspielen', () {
      final registry = MinigameRegistry();
      registry.registrieren(const _TestSpiel());
      expect(
        registry.spiele.map((s) => s.id),
        containsAll([GeldstadtSortieren.idWert, 'testspiel']),
      );
    });
  });
}

/// Minimales Test-Minispiel (nur für die Registry-Prüfung).
class _TestSpiel extends Minigame {
  const _TestSpiel();

  @override
  String get id => 'testspiel';

  @override
  String get name => 'Testspiel';

  @override
  Widget get pictogram => const SizedBox.shrink();

  @override
  Widget buildScreen(BuildContext context) => const SizedBox.shrink();
}

/// AP9 – Kompletter Rundlauf und Fortschritt über Neustart (AK31, AK32).
///
/// Gespielt wie von einem Kind, komplett in einem Zug und nur per Touch:
/// App öffnen → Charakter gestalten → Raketen-Button → Spielwelt → Geldstadt
/// antippen → Minispiel spielen → Belohnung erhalten → zurück in die Welt →
/// Bank antippen → Taschengeld ins Sparschwein einzahlen (Sparziel verfolgen).
///
/// Danach der App-Neustart (AK32), simuliert über `MuenzRaketeApp.sitzung`:
/// Die App lädt den Spielstand neu aus der Persistenz und startet wie nach
/// einem Neustart auf dem Gerät – Charakter, Outfits, Geld, Sterne/XP/Level
/// und Sparfortschritt müssen vollständig erhalten bleiben.

void gruppeAp9Rundlauf() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Jeder Test beginnt mit Aufgaben-Set 1 (deterministisch, AP5).
  setUp(GeldstadtSortieren.rundeZuruecksetzen);

  void alsTablet(WidgetTester tester) {
    tester.view.physicalSize = const Size(2560, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// Startet (oder startet neu) die App – [sitzung] erhöht wirkt wie ein
  /// App-Neustart (AK32).
  Future<void> appStarten(
    WidgetTester tester, {
    required InMemoryPersistence persistenz,
    required FakeSoundService sound,
    required FakeSpeechService sprache,
    int sitzung = 0,
  }) async {
    await tester.pumpWidget(
      MuenzRaketeApp(
        sound: sound,
        sprache: sprache,
        persistenz: persistenz,
        sitzung: sitzung,
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Der Charakter, den die Welt-Figur gerade trägt.
  Character figur(WidgetTester tester) => tester
      .widget<CharacterView>(find.byKey(const Key('charakter_figur')))
      .character;

  String hudText(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(Key(key))).data!;

  /// Zieht per Drag-and-drop das gefundene Stück [von] auf das Ziel [zu].
  Future<void> ziehe(WidgetTester tester, Finder von, Finder zu) async {
    final start = tester.getCenter(von);
    final ziel = tester.getCenter(zu);
    await tester.dragFrom(start, ziel - start);
  }

  /// Erster Start: Charakter per Touch gestalten (Locken, eckiges Gesicht,
  /// blonde Haare, blauer Anzug – bewusst anders als der Standard) und in
  /// die Spielwelt starten.
  Future<void> charakterGestalten(
    WidgetTester tester, {
    required InMemoryPersistence persistenz,
    required FakeSoundService sound,
    required FakeSpeechService sprache,
  }) async {
    await appStarten(
      tester,
      persistenz: persistenz,
      sound: sound,
      sprache: sprache,
    );
    expect(
      find.byKey(const Key('charakter_vorschau')),
      findsOneWidget,
      reason: 'Ohne Spielstand beginnt die App direkt in der Erstellung.',
    );

    await tester.tap(find.byKey(const Key('frisur_chip_locken')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('gesicht_chip_eckig')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('haarfarbe_3'))); // blond
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('anzugfarbe_1'))); // blau
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    await tester.tap(find.byKey(const Key('start_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await alterBeantworten(tester, 7); // Altersabfrage (AP2)
    expect(
      find.byKey(const Key('welt_zurueck_button')),
      findsOneWidget,
      reason: 'Nach der Erstellung steht das Kind in der Spielwelt.',
    );
  }

  /// Spielt eine Geldstadt-Runde mit dem Aufgaben-Set [set] fehlerfrei durch
  /// (Phase 1 zuordnen, Phase 2 sortieren) und quittiert die Belohnung.
  Future<void> geldstadtRundeSpielen(WidgetTester tester, List<int> set) async {
    await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(
      find.byKey(Key('spiel_karte_${GeldstadtSortieren.idWert}')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(Key('spiel_screen_${GeldstadtSortieren.idWert}')),
      findsOneWidget,
    );

    // Phase 1: jedes Stück in die Kiste mit der gleichen Wertzahl.
    for (final cent in set) {
      await ziehe(
        tester,
        find.byKey(Key('geldstueck_$cent')),
        find.byKey(Key('kiste_$cent')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    }
    expect(find.byKey(const Key('phase_sortieren')), findsOneWidget);

    // Phase 2: aufsteigend nach Wert ins Regal.
    final aufsteigend = [...set]..sort();
    for (final (i, cent) in aufsteigend.indexed) {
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
      reason: 'Jede abgeschlossene Runde feiert sofort (AK16).',
    );

    await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('ort_screen_geldstadt')), findsOneWidget);
    await tester.tap(find.byKey(const Key('ort_zurueck_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Zahlt in der Bank das komplette Taschengeld per Drag-and-drop ins
  /// Sparschwein ein (AK24) und geht zurück in die Welt. Der verbleibende
  /// Rest kommt nach jedem Drop aus dem gesicherten Spielstand.
  Future<void> allesInsSparschwein(
    WidgetTester tester,
    InMemoryPersistence persistenz,
  ) async {
    await tester.tap(find.byKey(const Key('ort_karte_bank')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('sparschwein')), findsOneWidget);

    var stand = await GameState.laden(persistenz);
    while (stand.taschengeldCent > 0) {
      final stuecke = Geld.stueckeln(stand.taschengeldCent);
      for (final cent in stuecke) {
        await ziehe(
          tester,
          find.byKey(Key('geldsack_$cent')),
          find.byKey(const Key('sparschwein_einzahlen')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
      }
      stand = await GameState.laden(persistenz);
    }
    expect(
      find.byKey(const Key('geldsack_leer')),
      findsOneWidget,
      reason: 'Alles Taschengeld ist im Sparschwein.',
    );

    await tester.tap(find.byKey(const Key('ort_zurueck_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  group('AP9 – Kompletter Rundlauf in einem Zug (AK31)', () {
    testWidgets(
      'Charakter erstellen → Ort wählen → Minispiel spielen → Belohnung → '
      'Geld ins Sparschwein einzahlen – alles nur per Touch',
      (tester) async {
        alsTablet(tester);
        final persistenz = InMemoryPersistence();
        final sound = FakeSoundService();
        final sprache = FakeSpeechService();

        await charakterGestalten(
          tester,
          persistenz: persistenz,
          sound: sound,
          sprache: sprache,
        );

        // Startzustand im HUD ablesbar (AK27): 2,00 € Taschengeld, 0 XP.
        expect(hudText(tester, 'hud_geld_text'), '2,00 €');
        expect(hudText(tester, 'hud_xp_text'), '0/100 XP');

        // Der gestaltete Charakter steht in der Welt.
        expect(figur(tester).frisur, Frisur.locken);

        // Eine fehlerfreie Geldstadt-Runde (Set 1 mit 7 Jahren, AP7:
        // 1 €, 2 €, 5 €).
        await geldstadtRundeSpielen(tester, const [100, 200, 500]);

        // Zurück in der Welt zeigt das HUD sofort die Belohnung.
        expect(hudText(tester, 'hud_sterne_zahl'), '3');
        expect(hudText(tester, 'hud_xp_text'), '40/100 XP');
        expect(hudText(tester, 'hud_geld_text'), '2,50 €');

        // Belohnung war sofort gesichert (Anforderung 13).
        var gesichert = await GameState.laden(persistenz);
        expect(gesichert.xp, 40);
        expect(gesichert.sterne, 3);
        expect(gesichert.taschengeldCent, 250);

        // Bank: alles verdiente Geld ins Sparschwein einzahlen (AK24) und
        // das Sparziel verfolgen – Kontostand wächst sichtbar.
        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await ziehe(
          tester,
          find.byKey(const Key('geldsack_200')),
          find.byKey(const Key('sparschwein_einzahlen')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.text('2,00 € / 5,00 €'),
          findsOneWidget,
          reason: 'Der Kontostand aktualisiert sich sofort.',
        );
        await ziehe(
          tester,
          find.byKey(const Key('geldsack_50')),
          find.byKey(const Key('sparschwein_einzahlen')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.text('2,50 € / 5,00 €'), findsOneWidget);
        expect(find.byKey(const Key('geldsack_leer')), findsOneWidget);

        gesichert = await GameState.laden(persistenz);
        expect(gesichert.sparschweinCent, 250);
        expect(
          gesichert.taschengeldCent,
          0,
          reason: 'Das Geld ist aus dem Geldsack ins Schwein gewandert.',
        );
      },
    );
  });

  group('AP9 – Fortschritt überlebt den App-Neustart (AK32)', () {
    testWidgets(
      'Nach dem Rundlauf startet die App direkt in der Spielwelt mit dem '
      'kompletten Fortschritt',
      (tester) async {
        alsTablet(tester);
        final persistenz = InMemoryPersistence();
        final sound = FakeSoundService();
        final sprache = FakeSpeechService();

        await charakterGestalten(
          tester,
          persistenz: persistenz,
          sound: sound,
          sprache: sprache,
        );
        await geldstadtRundeSpielen(tester, const [100, 200, 500]);
        await allesInsSparschwein(tester, persistenz);

        // App-Neustart: neue Sitzung lädt den Spielstand neu (AK32).
        await appStarten(
          tester,
          persistenz: persistenz,
          sound: sound,
          sprache: sprache,
          sitzung: 1,
        );

        expect(
          find.byKey(const Key('charakter_vorschau')),
          findsNothing,
          reason: 'Mit Spielstand startet die App direkt in der Welt.',
        );
        expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);

        // Charakter, Geld, Sterne/XP/Level und Sparfortschritt: alles da.
        final charakter = figur(tester);
        expect(charakter.frisur, Frisur.locken);
        expect(charakter.gesichtsform, Gesichtsform.eckig);
        expect(charakter.haarfarbe, const Color(0xFFE7C86E));
        expect(charakter.anzugfarbe, const Color(0xFF4FC3F7));

        expect(hudText(tester, 'hud_sterne_zahl'), '3');
        expect(hudText(tester, 'hud_level_zahl'), 'Level 1');
        expect(hudText(tester, 'hud_xp_text'), '40/100 XP');
        expect(hudText(tester, 'hud_geld_text'), '0,00 €');

        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.text('2,50 € / 5,00 €'),
          findsOneWidget,
          reason: 'Das Sparschwein ist nach dem Neustart noch gefüllt.',
        );
      },
    );

    testWidgets(
      'Neustart mitten im Minispiel: App startet frisch in der Spielwelt, '
      'ohne Abschluss gibt es keine Belohnung',
      (tester) async {
        alsTablet(tester);
        final persistenz = InMemoryPersistence();
        final sound = FakeSoundService();
        final sprache = FakeSpeechService();

        await charakterGestalten(
          tester,
          persistenz: persistenz,
          sound: sound,
          sprache: sprache,
        );

        // Minispiel starten und nur das erste Stück richtig ziehen.
        await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(
          find.byKey(Key('spiel_karte_${GeldstadtSortieren.idWert}')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await ziehe(
          tester,
          find.byKey(const Key('geldstueck_100')),
          find.byKey(const Key('kiste_100')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // App wird mitten im Spiel geschlossen und neu geöffnet.
        await appStarten(
          tester,
          persistenz: persistenz,
          sound: sound,
          sprache: sprache,
          sitzung: 1,
        );

        expect(
          find.byKey(Key('spiel_screen_${GeldstadtSortieren.idWert}')),
          findsNothing,
          reason:
              'Nach dem Neustart startet die App wie auf dem Gerät – '
              'nicht mitten im Minispiel.',
        );
        expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
        expect(hudText(tester, 'hud_sterne_zahl'), '0');
        expect(
          hudText(tester, 'hud_geld_text'),
          '2,00 €',
          reason: 'Ohne Abschluss bleibt die Belohnung aus.',
        );
        expect(
          figur(tester).frisur,
          Frisur.locken,
          reason: 'Der Charakter überlebt den Abbruch.',
        );
      },
    );

    testWidgets(
      'Neustart mit geleertem Speicher verhält sich wie der allererste Start',
      (tester) async {
        alsTablet(tester);
        final persistenz = InMemoryPersistence();
        final sound = FakeSoundService();
        final sprache = FakeSpeechService();

        await charakterGestalten(
          tester,
          persistenz: persistenz,
          sound: sound,
          sprache: sprache,
        );

        // Anderer Speicherort (z. B. neues Gerät): die App lädt neu und
        // beginnt ohne Spielstand in der Charaktererstellung.
        await appStarten(
          tester,
          persistenz: InMemoryPersistence(),
          sound: sound,
          sprache: sprache,
          sitzung: 1,
        );
        expect(find.byKey(const Key('charakter_vorschau')), findsOneWidget);
        expect(find.byKey(const Key('welt_zurueck_button')), findsNothing);
      },
    );
  });

  group('AP9 – Rundlauf mit Level-Aufstieg und Outfit über den Neustart '
      '(AK31, AK32)', () {
    testWidgets(
      'Drei Runden → Level 2 → Hut anlegen → Geld einzahlen → Neustart sichert '
      'alles',
      (tester) async {
        alsTablet(tester);
        final persistenz = InMemoryPersistence();
        final sound = FakeSoundService();
        final sprache = FakeSpeechService();

        await charakterGestalten(
          tester,
          persistenz: persistenz,
          sound: sound,
          sprache: sprache,
        );

        // Drei fehlerfreie Runden: 120 XP → Level 2 (Entwurf: Balancing). Mit
        // 7 Jahren hat die jüngste Stufe ein Aufgaben-Set (AP7, A2: ganze
        // Euro 1–5 €), jede Runde legt dasselbe Set auf den Tisch.
        await geldstadtRundeSpielen(tester, const [100, 200, 500]);
        await geldstadtRundeSpielen(tester, const [100, 200, 500]);
        await geldstadtRundeSpielen(tester, const [100, 200, 500]);

        // Der Aufstieg wird in der Spielwelt gefeiert (AK28) …
        expect(find.byKey(const Key('levelup_feier')), findsOneWidget);
        expect(sound.hatGespielt(SoundEffekt.levelUp), isTrue);
        await tester.tap(find.byKey(const Key('levelup_weiter')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(hudText(tester, 'hud_level_zahl'), 'Level 2');

        // … und schaltet den Hut frei (AK29): anlegen und sichtbar tragen
        // (AK30). In die Garderobe führt nur der Kleidungs-Knopf (Issue
        // „Garderobe oben rechts“, Variante A).
        await tester.tap(find.byKey(const Key('charakter_ankleiden_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('outfit_gesperrt_hut')),
          findsNothing,
          reason: 'Ab Level 2 ist der Hut freigeschaltet.',
        );
        await tester.tap(find.byKey(const Key('outfit_karte_hut')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('outfit_angelegt_hut')), findsOneWidget);
        await tester.tap(find.byKey(const Key('ankleide_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // Verdientes Geld (3,50 €) ins Sparschwein einzahlen.
        expect(hudText(tester, 'hud_geld_text'), '3,50 €');
        await allesInsSparschwein(tester, persistenz);

        // App-Neustart: Level, Hut, Sterne, XP und Sparfortschritt bleiben.
        await appStarten(
          tester,
          persistenz: persistenz,
          sound: sound,
          sprache: sprache,
          sitzung: 1,
        );

        expect(hudText(tester, 'hud_level_zahl'), 'Level 2');
        expect(hudText(tester, 'hud_sterne_zahl'), '9');
        expect(hudText(tester, 'hud_xp_text'), '20/100 XP');
        expect(hudText(tester, 'hud_geld_text'), '0,00 €');

        final angezogen = tester
            .widget<CharacterView>(find.byKey(const Key('charakter_figur')))
            .outfits;
        expect(
          angezogen,
          contains(OutfitTeil.hut),
          reason: 'Der Hut bleibt nach dem Neustart angezogen.',
        );

        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.text('3,50 € / 5,00 €'), findsOneWidget);
      },
    );
  });
}

/// Persistenz, deren `load` immer fehlschlägt (z. B. kein Zugriff auf den
/// Speicher) – das Laden darf damit nie hängen bleiben (AP3).
class _WerfendeLoadPersistenz implements PersistenceService {
  @override
  Future<void> save(Map<String, Object?> data) async {}

  @override
  Future<void> speichern(Map<String, Object?> Function() zustand) async {}

  @override
  Future<Map<String, Object?>?> load() async {
    throw StateError('Speicher nicht lesbar');
  }

  @override
  Future<void> clear() async {}
}

/// Issue „Sechs neue Welten, Fortschritt je Welt, Raketenteile und
/// Schwierigkeit nach Alter“, AP1 – Alten Spielstand übernehmen (R8).
///
/// Kriterien: Ein Spielstand ohne Welt-Struktur wird beim nächsten Start
/// übernommen (bisherige Welt = Welt 1, bereits gespielte Minispiele =
/// geschafft); danach funktioniert alles bisher Gebaute weiter und die App
/// startet normal; die App arbeitet komplett offline.
void gruppeWeltStrukturUebernahme() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(GeldstadtSortieren.rundeZuruecksetzen);

  /// Ein Spielstand, wie ihn die App vor der Welt-Struktur geschrieben hat
  /// (Version 1): Charakter, 130 XP, 5 Sterne, 3,40 € Taschengeld – das
  /// Kind hat gespielt, aber der Stand sagt nicht, welche Minispiele.
  Map<String, Object?> altstand({Object? version = 1}) => {
    'version': ?version,
    'character': const Character(
      frisur: Frisur.locken,
      gesichtsform: Gesichtsform.eckig,
    ).toJson(),
    'taschengeldCent': 340,
    'sparschweinCent': 0,
    'sparzielCent': 500,
    'sterne': 5,
    'xp': 130,
    'levelAufstiegAusstehend': false,
    'sparzielUngefeiert': false,
    'outfitFrei': <String>[],
    'outfitAngelegt': <String>[],
  };

  /// Der Fortschritt der ersten Welt, wie ihn die Übernahme schreibt.
  Map<String, Object?> uebernommenerFortschritt() => {
    'welt1': {
      for (final ort in Welt1Orte.alle) ort: {'geschafft': true, 'sterne': 1},
    },
  };

  group('AP1 – Welt-Struktur: WeltId und Orte der ersten Welt', () {
    test('Die sieben Welten stehen in fester Reihenfolge – die bisherige '
        'Welt zuerst (R2)', () {
      expect(WeltId.values.map((w) => w.name), [
        'welt1',
        'wunschmond',
        'brauchwas',
        'schnaepchenStern',
        'fleissStern',
        'zinsinsel',
        'herzstern',
      ], reason: 'Bisherige Welt, dann die sechs neuen Planeten.');
      for (final welt in WeltId.values) {
        expect(
          weltIdAusSchluessel(welt.name),
          welt,
          reason: 'Jede Welt liest sich über ihren Namen zurück.',
        );
      }
      expect(
        weltIdAusSchluessel('zuchtmond'),
        isNull,
        reason: 'Eine Welt einer künftigen Version fällt weg.',
      );
      expect(weltIdAusSchluessel(7), isNull, reason: 'Kein Text: kein Wert.');
    });

    test('Die Orts-IDs der ersten Welt sind die der registrierten Orte, '
        'und jedes Minispiel nennt seinen Ort', () {
      expect(Welt1Orte.alle, [
        'geldstadt',
        'einkaufsladen',
        'bank',
      ], reason: 'Anzeige-Reihenfolge der Übersicht.');
      for (final id in Welt1Orte.alle) {
        expect(
          placeRegistry.finde(id),
          isNotNull,
          reason: '„$id“ ist ein registrierter Ort (AK10).',
        );
      }
      expect(Welt1Orte.welt, WeltId.welt1);
      final gemeldete = [
        GeldstadtSortieren.ortIdWert,
        EinkaufsladenBezahlen.ortIdWert,
        SparAbenteuerWerfen.ortIdWert,
      ];
      expect(
        gemeldete.toSet(),
        Welt1Orte.alle.toSet(),
        reason:
            'Jeder Ort der ersten Welt bekommt seinen Fortschritt '
            'von genau einem Minispiel.',
      );
    });
  });

  group('AP1 – Welt-Struktur: Fortschritt und Alter im Spielstand', () {
    test('OrtFortschritt: geschafft mit Sternen, besseres Ergebnis bleibt, '
        'kaputte Einträge verzeihen', () {
      const offen = OrtFortschritt.nichts;
      expect(offen.geschafft, isFalse, reason: 'Ohne Spiel: offen.');
      expect(offen.sterne, 0);

      final zwei = offen.mitErgebnis(2);
      expect(zwei.geschafft, isTrue, reason: 'Ein Durchlauf genügt (R2).');
      expect(zwei.sterne, 2);
      expect(
        zwei.mitErgebnis(1).sterne,
        2,
        reason: 'Schwächerer Durchlauf verschlechtert nichts.',
      );
      expect(zwei.mitErgebnis(3).sterne, 3, reason: 'Besserer zählt.');
      expect(
        offen.mitErgebnis(9).sterne,
        OrtFortschritt.maxSterne,
        reason: 'Höchstens drei Sterne.',
      );
      expect(
        offen.mitErgebnis(0).sterne,
        1,
        reason: 'Jedes abgeschlossene Minispiel wird belohnt.',
      );

      expect(
        OrtFortschritt.ausJson({'geschafft': true, 'sterne': 3}),
        const OrtFortschritt(geschafft: true, sterne: 3),
        reason: 'Rundgang JSON → Objekt.',
      );
      expect(
        OrtFortschritt.ausJson({'sterne': 2}).geschafft,
        isTrue,
        reason: 'Sterne ohne Flag: gilt als geschafft.',
      );
      expect(
        OrtFortschritt.ausJson('kaputt'),
        offen,
        reason: 'Falscher Typ: offen, kein Absturz.',
      );
      expect(
        OrtFortschritt.ausJson({'sterne': 'viele'}),
        offen,
        reason: 'Sternzahl als Text: offen.',
      );
    });

    test('ortGeschafft merkt sich je Ort das beste Ergebnis, sichert sofort '
        'und lässt andere Orte und Welten in Ruhe', () async {
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz);

      expect(
        stand.ortFortschritt(WeltId.welt1, Welt1Orte.geldstadt),
        OrtFortschritt.nichts,
        reason: 'Noch nichts gespielt.',
      );

      await stand.ortGeschafft(WeltId.welt1, Welt1Orte.geldstadt, sterne: 2);

      expect(
        stand.ortFortschritt(WeltId.welt1, Welt1Orte.geldstadt),
        const OrtFortschritt(geschafft: true, sterne: 2),
        reason: 'Der Ort ist geschafft – mit seinem Ergebnis.',
      );
      expect(persistenz.saveCalls, 1, reason: 'Sofort gesichert (Anf. 13).');
      expect(
        stand.ortFortschritt(WeltId.welt1, Welt1Orte.bank),
        OrtFortschritt.nichts,
        reason: 'Der andere Ort bleibt offen.',
      );
      expect(
        stand.ortFortschritt(WeltId.wunschmond, Welt1Orte.geldstadt),
        OrtFortschritt.nichts,
        reason: 'Andere Welt, anderer Fortschritt.',
      );

      await stand.ortGeschafft(WeltId.welt1, Welt1Orte.geldstadt, sterne: 1);
      expect(
        stand.ortFortschritt(WeltId.welt1, Welt1Orte.geldstadt).sterne,
        2,
        reason: 'Das bessere Ergebnis bleibt.',
      );
      expect(
        persistenz.saveCalls,
        1,
        reason: 'Nichts geändert – kein Speichervorgang.',
      );

      await stand.ortGeschafft(WeltId.welt1, Welt1Orte.geldstadt, sterne: 3);
      expect(stand.ortFortschritt(WeltId.welt1, Welt1Orte.geldstadt).sterne, 3);
      expect(persistenz.saveCalls, 2, reason: 'Verbesserung wird gesichert.');

      final geladen = await GameState.laden(persistenz);
      expect(geladen.fortschritt, {
        WeltId.welt1: {
          Welt1Orte.geldstadt: const OrtFortschritt(geschafft: true, sterne: 3),
        },
      }, reason: 'Der Fortschritt überlebt den Rundgang (R8).');
    });

    test('Fortschritt und Alter überleben den Rundgang durch die Datei; '
        'kaputte Einträge fallen weg, der Rest bleibt', () async {
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz, alter: 8);
      await stand.ortGeschafft(Welt1Orte.welt, Welt1Orte.bank, sterne: 1);
      await stand.ortGeschafft(WeltId.wunschmond, 'eisdiele', sterne: 3);

      final geladen = await GameState.laden(persistenz);
      expect(
        geladen.fortschritt,
        stand.fortschritt,
        reason: 'Alle Welten und Orte kommen wieder.',
      );
      expect(geladen.alter, 8, reason: 'Das Alter steht im lokalen Stand.');

      final datei = (await persistenz.load())!;
      expect(datei['version'], GameState.aktuelleSpielstandVersion);
      expect(datei['fortschritt'], {
        'welt1': {
          'bank': {'geschafft': true, 'sterne': 1},
        },
        'wunschmond': {
          'eisdiele': {'geschafft': true, 'sterne': 3},
        },
      }, reason: 'Lesbare Struktur: Welt → Ort → Eintrag.');

      // Kaputte Einträge: Welten und Orte, die es nicht gibt, falsche Typen.
      final robust = GameState.ausJson({
        'character': const Character().toJson(),
        'fortschritt': {
          'welt1': {
            'geldstadt': 'kaputt',
            'bank': {'sterne': 2},
            42: {'geschafft': true, 'sterne': 3},
          },
          'zukunftswelt': {
            'ort': {'geschafft': true, 'sterne': 3},
          },
          'wunschmond': 'kein Objekt',
        },
        'alter': 'acht',
      });
      expect(robust.fortschritt, {
        WeltId.welt1: {
          Welt1Orte.bank: const OrtFortschritt(geschafft: true, sterne: 2),
        },
      }, reason: 'Nur der gültige Eintrag bleibt – kein Absturz.');
      expect(robust.alter, isNull, reason: 'Alter als Text: nicht angegeben.');
      expect(
        GameState.ausJson(const {'fortschritt': 'x'}).fortschritt,
        isEmpty,
        reason: 'Fortschritt als Text: leer.',
      );
      expect(
        GameState().alter,
        isNull,
        reason: 'Ohne Angabe ist das Alter nicht gesetzt (AP2 fragt).',
      );
    });
  });

  group('AP1 – Übernahme alter Spielstände (R8, Entwurf „Migration“)', () {
    test('Ein Spielstand der Version 1 ohne Welt-Struktur wird übernommen: '
        'bisherige Welt = Welt 1, gespielte Minispiele = geschafft, alles '
        'andere bleibt', () async {
      final persistenz = InMemoryPersistence();
      await persistenz.save(altstand());

      final stand = await GameState.laden(persistenz);

      expect(stand.fortschritt.keys, [
        WeltId.welt1,
      ], reason: 'Die bisherige Welt ist die erste Welt.');
      for (final ort in Welt1Orte.alle) {
        expect(
          stand.ortFortschritt(WeltId.welt1, ort),
          const OrtFortschritt(geschafft: true, sterne: 1),
          reason: '„$ort“ zählt als geschafft (1 Stern als Platzhalter).',
        );
      }
      // Alles bisher Gespeicherte kommt unverändert mit.
      expect(stand.character?.frisur, Frisur.locken);
      expect(stand.xp, 130);
      expect(stand.sterne, 5);
      expect(stand.taschengeldCent, 340);
      expect(stand.level, 2);
      expect(
        stand.alter,
        isNull,
        reason: 'Das Alter fragt erst AP2 ab – hier ist noch keins.',
      );
    });

    test(
      'Das Laden selbst schreibt nichts; die nächste Änderung sichert '
      'die neue Form, ein weiterer Start ohne Änderung übernimmt genauso',
      () async {
        final persistenz = InMemoryPersistence();
        await persistenz.save(altstand());
        final speicherungenVorher = persistenz.saveCalls;

        final stand = await GameState.laden(persistenz);

        expect(
          persistenz.saveCalls,
          speicherungenVorher,
          reason:
              'Der Start bleibt ohne Schreibvorgang – die Übernahme '
              'ist deterministisch und wiederholbar.',
        );
        expect(
          (await persistenz.load())!['version'],
          1,
          reason: 'Die Datei ist noch die alte.',
        );

        // Das Kind spielt weiter (hier: einzahlen) – jetzt steht die neue
        // Form in der Datei, mit allem aus dem alten Stand.
        await stand.zahleEin(100);

        final datei = (await persistenz.load())!;
        expect(persistenz.saveCalls, speicherungenVorher + 1);
        expect(
          datei['version'],
          GameState.aktuelleSpielstandVersion,
          reason: 'Die Datei trägt danach die Version dieser App.',
        );
        expect(
          datei['fortschritt'],
          uebernommenerFortschritt(),
          reason: 'Der Fortschritt steht in der ersten Welt.',
        );
        expect(datei['sterne'], 5, reason: 'Die Sterne bleiben oben.');
        expect(datei['xp'], 130);
        expect(datei['taschengeldCent'], 240);
        expect(datei['sparschweinCent'], 100);
        expect(
          datei['character'],
          altstand()['character'],
          reason: 'Der Charakter kommt mit.',
        );

        // Ohne Änderung dazwischen: der nächste Start übernimmt wieder –
        // mit demselben Ergebnis, und wieder ohne zu schreiben.
        final persistenz2 = InMemoryPersistence();
        await persistenz2.save(altstand());
        final nochmal = await GameState.laden(persistenz2);
        expect(
          nochmal.fortschritt,
          stand.fortschritt,
          reason: 'Die Übernahme ist wiederholbar (idempotent).',
        );
        expect(persistenz2.saveCalls, 1);
      },
    );

    test(
      'gibBelohnung mit Welt und Ort trägt den Fortschritt im selben '
      'Speichervorgang ein – ein Abschluss bleibt ein Schreibvorgang',
      () async {
        final persistenz = InMemoryPersistence();
        final stand = GameState(persistenz: persistenz);

        await stand.gibBelohnung(
          xpGewinn: 40,
          centGewinn: 50,
          sterneGewinn: 2,
          welt: Welt1Orte.welt,
          ort: Welt1Orte.geldstadt,
        );

        expect(
          persistenz.saveCalls,
          1,
          reason: 'Belohnung und Fortschritt in einem Speichervorgang.',
        );
        expect(
          stand.ortFortschritt(WeltId.welt1, Welt1Orte.geldstadt),
          const OrtFortschritt(geschafft: true, sterne: 2),
          reason: 'Der Ort ist mit dem Ergebnis des Durchlaufs geschafft.',
        );
        expect(stand.xp, 40);
        expect(stand.sterne, 2);

        // Ohne Welt und Ort bleibt alles wie bisher: nur die Belohnung.
        await stand.gibBelohnung(xpGewinn: 40, centGewinn: 50, sterneGewinn: 3);
        expect(persistenz.saveCalls, 2);
        expect(
          stand.ortFortschritt(WeltId.welt1, Welt1Orte.geldstadt).sterne,
          2,
          reason: 'Ohne Ort-Angabe ändert sich der Fortschritt nicht.',
        );
        expect(
          stand.ortFortschritt(WeltId.welt1, Welt1Orte.bank),
          OrtFortschritt.nichts,
        );
      },
    );

    test('Auch ein Stand ganz ohne version-Feld wird übernommen; die '
        'Übernahme ist idempotent', () async {
      final persistenz = InMemoryPersistence();
      await persistenz.save(altstand(version: null));
      final stand = await GameState.laden(persistenz);
      expect(
        stand.ortFortschritt(WeltId.welt1, Welt1Orte.einkaufsladen).geschafft,
        isTrue,
        reason:
            'Ganz alte Stände gelten als Version 1 und laufen durch '
            'den Migrationsschritt.',
      );

      final einmal = GameState.uebernimmAltenStand(altstand());
      final zweimal = GameState.uebernimmAltenStand(einmal);
      expect(
        zweimal,
        same(einmal),
        reason: 'Ein Stand mit Welt-Struktur kommt unverändert zurück.',
      );
      expect(einmal['character'], altstand()['character']);
      expect(
        einmal.containsKey('version'),
        isTrue,
        reason: 'Die Version setzt erst das Speichern (toJson).',
      );
    });

    test('Hat das Kind noch kein Minispiel gespielt, bleiben die Orte der '
        'ersten Welt offen', () async {
      for (final json in [
        {...altstand(), 'xp': 0, 'sterne': 0},
        {...altstand(version: null), 'xp': 0, 'sterne': 0},
        // Nur Sparen in der Bank ist kein Minispiel.
        {...altstand(), 'xp': 0, 'sterne': 0, 'sparschweinCent': 300},
      ]) {
        final persistenz = InMemoryPersistence();
        await persistenz.save(json);
        final stand = await GameState.laden(persistenz);
        for (final ort in Welt1Orte.alle) {
          expect(
            stand.ortFortschritt(WeltId.welt1, ort),
            OrtFortschritt.nichts,
            reason: 'Ohne gespieltes Minispiel ist „$ort“ offen.',
          );
        }
        expect(stand.fortschritt, isEmpty,
            reason: 'Nichts Gespieltes – nichts Geschafftes.');
        expect(persistenz.saveCalls, 1,
            reason: 'Das Laden selbst schreibt nichts.');
      }
    });

    test('Ein Stand mit Welt-Struktur (Version 2) lädt seinen Fortschritt '
        'unverändert und speichert beim Laden nichts', () async {
      final persistenz = InMemoryPersistence();
      await persistenz.save({
        ...altstand(version: GameState.aktuelleSpielstandVersion),
        'fortschritt': {
          'welt1': {
            'geldstadt': {'geschafft': true, 'sterne': 2},
            'bank': {'geschafft': true, 'sterne': 3},
          },
        },
        'alter': 7,
      });

      final stand = await GameState.laden(persistenz);

      expect(stand.fortschritt, {
        WeltId.welt1: {
          Welt1Orte.geldstadt: const OrtFortschritt(geschafft: true, sterne: 2),
          Welt1Orte.bank: const OrtFortschritt(geschafft: true, sterne: 3),
        },
      }, reason: 'Nur was gespeichert war, ist geschafft.');
      expect(
        stand.ortFortschritt(WeltId.welt1, Welt1Orte.einkaufsladen),
        OrtFortschritt.nichts,
        reason: 'Die Übernahme greift nicht mehr.',
      );
      expect(stand.alter, 7);
      expect(
        persistenz.saveCalls,
        1,
        reason:
            'Das Laden selbst speichert '
            'nicht – nichts zu übernehmen.',
      );
    });

    test('Ein Stand einer neueren Version bleibt unverändert (kein '
        'Fortschritt erfunden, nichts gesichert)', () async {
      final persistenz = InMemoryPersistence();
      await persistenz.save(altstand(version: 7));

      final stand = await GameState.laden(persistenz);

      expect(stand.xp, 130, reason: 'Bekannte Felder werden gelesen.');
      expect(
        stand.fortschritt,
        isEmpty,
        reason: 'Die neuere Version wird nicht angetastet.',
      );
      expect(persistenz.saveCalls, 1);
    });
  });

  group('AP1 – Nach der Übernahme funktioniert alles weiter (Widget-Tests)', () {
    void alsTablet(WidgetTester tester) {
      tester.view.physicalSize = const Size(2560, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    Future<void> appStarten(
      WidgetTester tester, {
      required InMemoryPersistence persistenz,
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
    }

    String hudText(WidgetTester tester, String key) =>
        tester.widget<Text>(find.byKey(Key(key))).data!;

    Future<void> ziehe(WidgetTester tester, Finder von, Finder zu) async {
      final start = tester.getCenter(von);
      final ziel = tester.getCenter(zu);
      await tester.dragFrom(start, ziel - start);
    }

    testWidgets(
      'Die App startet mit einem alten Spielstand normal in der Spielwelt: '
      'Der Fortschritt steht im HUD, die Bank nimmt Geld an, und alles '
      'übersteht den Neustart – ohne jeden Netzwerkzugriff',
      (tester) async {
        alsTablet(tester);

        // Jeder HTTP-Client würde hier auffliegen: Die Übernahme darf nur den
        // lokalen Spielstand anfassen (kein Server, kein Konto, kein Internet).
        final netz = _NetzFaenger();
        final vorher = HttpOverrides.current;
        HttpOverrides.global = netz;
        addTearDown(() => HttpOverrides.global = vorher);

        final persistenz = InMemoryPersistence();
        await persistenz.save(altstand());
        await appStarten(tester, persistenz: persistenz);
        // Der Altstand kennt kein Alter: Beim ersten Start fragt Kosmo es
        // einmal ab (Issue „Sechs neue Welten …“, AP2) – dann geht es weiter.
        await alterBeantworten(tester, 7);

        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason:
              'Mit übernommenem Spielstand (und Alter) in die Spielwelt '
              '(Anforderung 1).',
        );
        expect(find.text('5'), findsOneWidget, reason: 'Die fünf Sterne.');
        expect(find.text('Level 2'), findsOneWidget);
        expect(hudText(tester, 'hud_xp_text'), '30/100 XP');
        expect(
          hudText(tester, 'hud_geld_text'),
          '3,40 €',
          reason: 'Das Taschengeld kommt aus dem alten Stand.',
        );

        // Die drei Orte sind weiter da und lassen sich öffnen.
        for (final ort in Welt1Orte.alle) {
          expect(
            find.byKey(Key('ort_karte_$ort')),
            findsOneWidget,
            reason: 'Der Ort „$ort“ steht in der Übersicht (AK10).',
          );
        }
        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('sparschwein')),
          findsOneWidget,
          reason: 'Die Bank öffnet wie bisher.',
        );
        await ziehe(
          tester,
          find.byKey(const Key('geldsack_200')),
          find.byKey(const Key('sparschwein_einzahlen')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        var stand = await GameState.laden(persistenz);
        expect(stand.sparschweinCent, 200, reason: 'Einzahlen klappt weiter.');
        expect(stand.taschengeldCent, 140);
        expect(
          stand.ortFortschritt(WeltId.welt1, Welt1Orte.bank).geschafft,
          isTrue,
          reason: 'Der übernommene Fortschritt übersteht die Änderung.',
        );
        await tester.tap(find.byKey(const Key('ort_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // Neustart: alles kommt wieder, inklusive des Charakter-Astronauten.
        await appStarten(tester, persistenz: persistenz, sitzung: 1);
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Die App startet nach der Übernahme normal.',
        );
        expect(hudText(tester, 'hud_geld_text'), '1,40 €');
        stand = await GameState.laden(persistenz);
        expect(stand.character?.gesichtsform, Gesichtsform.eckig);
        expect(
          (await persistenz.load())!['fortschritt'],
          uebernommenerFortschritt(),
          reason: 'Der Fortschritt steht weiter in der ersten Welt.',
        );
        expect(
          netz.versuche,
          0,
          reason: 'Kein HTTP-Client: Die Übernahme läuft komplett offline.',
        );
      },
    );

    testWidgets(
      'Ein gespieltes Minispiel schreibt den Fortschritt seines Orts in '
      'die Welt-Struktur und übersteht den Neustart',
      (tester) async {
        alsTablet(tester);
        final persistenz = InMemoryPersistence();
        // Ein Kind, das mit dem neuen Format beginnt (Version 2, noch nichts
        // gespielt): Erst das Spiel trägt den Fortschritt ein.
        final stand = GameState(persistenz: persistenz);
        await stand.charakterErstellen(const Character());
        await stand.alterSetzen(7); // mit Alter: direkter Start (AP2)
        await appStarten(tester, persistenz: persistenz);

        expect(
          (await persistenz.load())!['fortschritt'],
          isEmpty,
          reason: 'Vor dem ersten Spiel ist kein Ort geschafft.',
        );

        // Eine fehlerfreie Geldstadt-Runde (Set 1 mit 7 Jahren, AP7:
        // 1 €, 2 €, 5 €).
        await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(
          find.byKey(Key('spiel_karte_${GeldstadtSortieren.idWert}')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        for (final cent in const [100, 200, 500]) {
          await ziehe(
            tester,
            find.byKey(Key('geldstueck_$cent')),
            find.byKey(Key('kiste_$cent')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
        }
        for (final (i, cent) in const [100, 200, 500].indexed) {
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
          reason: 'Das Minispiel schließt wie bisher mit der Belohnung.',
        );

        final nachDemSpiel = await GameState.laden(persistenz);
        final geldstadt = nachDemSpiel.ortFortschritt(
          WeltId.welt1,
          Welt1Orte.geldstadt,
        );
        expect(
          geldstadt.geschafft,
          isTrue,
          reason: 'Der Ort gilt als mindestens einmal geschafft (R2).',
        );
        expect(geldstadt.sterne, 3, reason: 'Fehlerfrei: drei Sterne.');
        expect(
          nachDemSpiel.ortFortschritt(WeltId.welt1, Welt1Orte.bank).geschafft,
          isFalse,
          reason: 'Die anderen Orte bleiben offen.',
        );
        expect(
          nachDemSpiel.sterne,
          3,
          reason: 'Die Sterne oben zählt die Belohnung wie bisher.',
        );

        // Neustart: der Fortschritt ist noch da.
        await appStarten(tester, persistenz: persistenz, sitzung: 1);
        final nachNeustart = await GameState.laden(persistenz);
        expect(
          nachNeustart.ortFortschritt(WeltId.welt1, Welt1Orte.geldstadt),
          const OrtFortschritt(geschafft: true, sterne: 3),
          reason: 'Der Fortschritt überlebt den Neustart (R8).',
        );
      },
    );
  });
}

/// Fängt jeden Versuch ab, einen HTTP-Client zu erzeugen – im Offline-Test
/// darf das nie passieren.
class _NetzFaenger extends HttpOverrides {
  int versuche = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    versuche++;
    throw StateError('Dieser Test darf kein Netzwerk benutzen.');
  }
}

/// Alter des Kindes (Issue „Sechs neue Welten …“, AP2a, R6/R7): speichern,
/// überleben, Stufen und Schwierigkeitswerte nach Annahme A2.
void gruppeAlter() {
  group('GameState.alterSetzen (AP2, AK3 „lokal gespeichert“)', () {
    test('Ein gültiges Alter wird übernommen, den Zuhörern gemeldet und '
        'sofort gespeichert', () async {
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz);
      var benachrichtigt = 0;
      stand.addListener(() => benachrichtigt++);

      await stand.alterSetzen(7);

      expect(stand.alter, 7, reason: 'Das Alter steht im Spielstand.');
      expect(benachrichtigt, 1, reason: 'Die Zuhörer werden benachrichtigt.');
      expect(persistenz.saveCalls, 1, reason: 'Der Stand sofort gesichert.');
      expect(
        (await persistenz.load())?['alter'],
        7,
        reason: 'Das Alter liegt in der Datei.',
      );
    });

    test('Ungültige Alter (5, 11, 0) werden ignoriert und nicht gespeichert',
        () async {
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz);

      await stand.alterSetzen(5);
      await stand.alterSetzen(11);
      await stand.alterSetzen(0);

      expect(stand.alter, isNull, reason: 'Kein ungültiges Alter.');
      expect(persistenz.saveCalls, 0, reason: 'Nichts zu speichern.');
    });

    test('Dasselbe Alter erneut zu setzen speichert nicht noch einmal',
        () async {
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz);
      await stand.alterSetzen(8);
      await stand.alterSetzen(8);

      expect(stand.alter, 8);
      expect(persistenz.saveCalls, 1, reason: 'Unverändert: kein Schreiben.');
    });

    test('Alter und Fortschritt überleben den Neustart (laden aus der '
        'Persistenz)', () async {
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz);
      await stand.charakterErstellen(const Character());
      await stand.alterSetzen(9);
      await stand.ortGeschafft(Welt1Orte.welt, Welt1Orte.alle.first, sterne: 2);

      final neu = await GameState.laden(persistenz);

      expect(neu.alter, 9, reason: 'Das Alter überlebt den Neustart.');
      expect(
        neu.ortFortschritt(Welt1Orte.welt, Welt1Orte.alle.first).sterne,
        2,
        reason: 'Der Fortschritt überlebt den Neustart.',
      );
    });

    test('Der JSON-Rundgang trägt das Alter: gesetzt, null und falscher Typ',
        () {
      expect(GameState.ausJson(GameState(alter: 10).toJson()).alter, 10,
          reason: 'Gesetztes Alter kommt zurück.');
      expect(GameState.ausJson(GameState().toJson()).alter, isNull,
          reason: 'Ohne Alter bleibt es null.');
      expect(GameState.ausJson({'alter': 'sieben'}).alter, isNull,
          reason: 'Kein Zahlwert gilt als nicht angegeben.');
    });
  });

  group('Altersstufe und Schwierigkeitsprofil (A2)', () {
    test('istGueltigesAlter erkennt 6–10', () {
      for (var alter = 6; alter <= 10; alter++) {
        expect(istGueltigesAlter(alter), isTrue, reason: '$alter ist gültig.');
      }
      expect(istGueltigesAlter(5), isFalse);
      expect(istGueltigesAlter(11), isFalse);
      expect(istGueltigesAlter(null), isFalse);
    });

    test('altersstufe teilt in 6–7, 8–9 und 10', () {
      expect(altersstufe(6), Altersstufe.jahr6bis7);
      expect(altersstufe(7), Altersstufe.jahr6bis7);
      expect(altersstufe(8), Altersstufe.jahr8bis9);
      expect(altersstufe(9), Altersstufe.jahr8bis9);
      expect(altersstufe(10), Altersstufe.jahr10);
      expect(altersstufe(null), isNull, reason: 'Ohne Alter keine Stufe.');
      expect(altersstufe(11), isNull);
    });

    test('Die Werte für 6, 8 und 10 entsprechen Annahme A2', () {
      final sechs = schwierigkeitsProfil(6);
      expect(sechs.stufe, Altersstufe.jahr6bis7);
      expect((sechs.minBetrag, sechs.maxBetrag), (1, 5));
      expect(sechs.auswahl, 2);
      expect((sechs.rundenMin, sechs.rundenMax), (3, 4));
      expect(sechs.zeitdruck, Zeitdruck.keiner);

      final acht = schwierigkeitsProfil(8);
      expect(acht.stufe, Altersstufe.jahr8bis9);
      expect((acht.minBetrag, acht.maxBetrag), (1, 10));
      expect(acht.auswahl, 3);
      expect((acht.rundenMin, acht.rundenMax), (4, 5));
      expect(acht.zeitdruck, Zeitdruck.leicht);

      final zehn = schwierigkeitsProfil(10);
      expect(zehn.stufe, Altersstufe.jahr10);
      expect((zehn.minBetrag, zehn.maxBetrag), (1, 20));
      expect(zehn.auswahl, 4);
      expect((zehn.rundenMin, zehn.rundenMax), (5, 6));
      expect(zehn.zeitdruck, Zeitdruck.spuerbar);
    });

    test('Ohne Alter gilt die mittlere Stufe, damit ein Spiel nie ohne '
        'Werte startet', () {
      expect(schwierigkeitsProfil(null), schwierigkeitsProfil(8));
    });
  });

  group('Altersabfrage im Start der App (AP2, AK1–AK3)', () {
    void alsTablet(WidgetTester tester) {
      tester.view.physicalSize = const Size(2560, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    Future<(InMemoryPersistence, FakeSpeechService)> appStarten(
      WidgetTester tester, {
      InMemoryPersistence? persistenz,
      bool mitSpielstand = false,
      int sitzung = 0,
    }) async {
      final speicher = persistenz ?? InMemoryPersistence();
      if (mitSpielstand) {
        // Ein Spielstand **ohne** Alter: wie ein Altstand von vor dem Issue
        // (AP1 übernimmt ihn, das Alter fehlt – AP2 fragt es ab). Die Datei
        // wird direkt so geschrieben, weil ein Stand, den diese App über
        // `charakterErstellen` anlegt, immer das Standard-Alter trägt – nur
        // ein Altstand von vor dem Issue hat kein `alter`.
        final altstand = GameState(
          persistenz: speicher,
          xp: 130,
          sterne: 5,
          character: const Character(frisur: Frisur.locken),
        );
        await speicher.speichern(() => {...altstand.toJson(), 'alter': null});
      }
      final sprache = FakeSpeechService();
      await tester.pumpWidget(
        MuenzRaketeApp(
          sound: FakeSoundService(),
          sprache: sprache,
          persistenz: speicher,
          sitzung: sitzung,
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      return (speicher, sprache);
    }

    testWidgets(
      'Ein Spielstand ohne Alter fragt beim Start genau einmal: Kosmo fragt '
      'per Sprachausgabe und Antippen, die Wahl wird gespeichert, der '
      'nächste Start landet direkt in der Spielwelt',
      (tester) async {
        alsTablet(tester);
        final (persistenz, sprache) = await appStarten(
          tester,
          mitSpielstand: true,
        );

        // Statt der Spielwelt: die Abfrage.
        expect(
          find.byKey(const Key('alters_abfrage_screen')),
          findsOneWidget,
          reason: 'Ohne Alter startet die App mit der Altersabfrage.',
        );
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsNothing,
          reason: 'Die Spielwelt kommt erst nach der Wahl.',
        );
        expect(
          find.byKey(const Key('alter_karte')),
          findsOneWidget,
          reason: 'Kosmos Karte steht im Vordergrund.',
        );
        expect(
          sprache.hatGesprochen(KosmoTexte.alterFragen),
          isTrue,
          reason: 'Kosmo liest die Frage vor (ohne Lesen verständlich, R6).',
        );
        expect(
          find.byType(TextField),
          findsNothing,
          reason: 'Das Alter wird angetippt, nicht getippt.',
        );
        expect(
          find.byKey(AltersDialog.weiterKnopf),
          findsNothing,
          reason: 'Ohne Wahl gibt es kein Weiter.',
        );

        // Wegklicken (Zurück-Taste) geht nicht.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('alter_karte')),
          findsOneWidget,
          reason: 'Die Abfrage lässt sich nicht wegklicken.',
        );
        expect(
          (await persistenz.load())?['alter'],
          isNull,
          reason: 'Ohne Wahl ist nichts gespeichert.',
        );

        await alterBeantworten(tester, 7);

        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Nach „Los geht\'s!“ steht das Kind in der Spielwelt.',
        );
        expect(
          find.byKey(const Key('alters_abfrage_screen')),
          findsNothing,
          reason: 'Die Abfrage ist weg.',
        );
        final datei = await persistenz.load();
        expect(datei?['alter'], 7, reason: 'Das Alter liegt im Spielstand.');
        expect(
          (datei?['character'] as Map?)?['frisur'],
          Frisur.locken.name,
          reason: 'Der Altstand (Charakter, Fortschritt) bleibt erhalten.',
        );
        expect(
          sprache.hatGesprochen(KosmoTexte.alterBestaetigt(7)),
          isTrue,
          reason: 'Kosmo bestätigt die Wahl per Sprachausgabe.',
        );

        // Neustart: kein erneutes Fragen.
        await appStarten(tester, persistenz: persistenz, sitzung: 1);
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Mit gesetztem Alter startet die App direkt in der Welt.',
        );
        expect(
          find.byKey(const Key('alters_abfrage_screen')),
          findsNothing,
          reason: 'Genau einmal gefragt – beim nächsten Start nicht mehr.',
        );
      },
    );

    testWidgets(
      'Bei der Charaktererstellung wird das Alter per Antippen angegeben '
      '(6–10, ohne Tastatur) und zusammen mit dem Spielstand gespeichert',
      (tester) async {
        alsTablet(tester);
        final (persistenz, sprache) = await appStarten(tester);

        expect(
          find.byKey(const Key('alters_abfrage_screen')),
          findsNothing,
          reason: 'Ohne Spielstand beginnt die Charaktererstellung wie bisher.',
        );
        await tester.tap(find.byKey(const Key('start_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(
          find.byKey(const Key('alter_karte')),
          findsOneWidget,
          reason: '„Fertig – los geht\'s!“ fragt zuerst das Alter.',
        );
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsNothing,
          reason: 'Ohne Alter geht es nicht in die Spielwelt.',
        );
        expect(
          find.byType(TextField),
          findsNothing,
          reason: 'Keine Tastatur: nur Antippen.',
        );
        expect(
          sprache.hatGesprochen(KosmoTexte.alterFragen),
          isTrue,
          reason: 'Kosmo liest die Frage vor.',
        );
        for (final alter in wahlbareAlter) {
          expect(
            find.byKey(AltersPicker.schluessel(alter)),
            findsOneWidget,
            reason: 'Das Alter $alter ist antippbar.',
          );
        }

        await alterBeantworten(tester, 10);

        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Nach der Wahl startet die App in die Spielwelt.',
        );
        final datei = await persistenz.load();
        expect(datei?['alter'], 10, reason: 'Das Alter ist gespeichert.');
        expect(
          datei?['character'],
          isNotNull,
          reason: 'Der Spielstand ist mit angelegt.',
        );

        // Neustart: direkt in die Spielwelt, keine Abfrage.
        await appStarten(tester, persistenz: persistenz, sitzung: 1);
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Alter und Spielstand überleben den Neustart.',
        );
        expect(
          find.byKey(const Key('alter_karte')),
          findsNothing,
          reason: 'Beim nächsten Start wird nicht noch einmal gefragt.',
        );
      },
    );

    test('Die Start-Route hängt allein vom Spielstand und dem Alter ab', () {
      expect(
        MuenzRaketeApp.startRouteFuer(GameState()),
        MrRoutes.start,
        reason: 'Ohne Spielstand: Charaktererstellung.',
      );
      expect(
        MuenzRaketeApp.startRouteFuer(GameState(alter: 7)),
        MrRoutes.start,
        reason: 'Alter ohne Spielstand (abgebrochene Erstellung): Erstellung.',
      );
      final stand = GameState()..character = const Character();
      expect(
        MuenzRaketeApp.startRouteFuer(stand),
        MrRoutes.altersAbfrage,
        reason: 'Spielstand ohne Alter: einmalige Abfrage.',
      );
      stand.alter = 8;
      expect(
        MuenzRaketeApp.startRouteFuer(stand),
        MrRoutes.welt,
        reason: 'Spielstand mit Alter: Spielwelt.',
      );
    });
  });

  // AP3 – Alter später ändern (Issue „Sechs neue Welten …“, R6, R7): In der
  // Spielwelt öffnet der Knopf „Für Eltern“ seit dem Issue „Eltern-Bereich mit
  // Erwachsenen-Sperre …“ (AP1) die Sperre und danach die Eltern-Seite mit dem
  // Alters-Picker (der frühere Charakterbogen ist nicht mehr erreichbar); die
  // getippte Zahl speichert `alterSetzen` sofort und überlebt den Neustart
  // (AK1). Die
  // Schwierigkeitswerte liefert der Spielstand immer aus dem aktuellen Alter
  // (`schwierigkeit`) – ein Minispiel, das nach der Änderung startet, bekommt
  // die neuen Werte (AK2); die Spiele lesen den Wert ab AP7 beim Start.
  group('AP3 – Alter später ändern (AK1 „per Antippen, bleibt erhalten“)', () {
    void alsTablet(WidgetTester tester) {
      tester.view.physicalSize = const Size(2560, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    /// Startet die App mit vorhandenem Spielstand und [alter] – das Kind
    /// steht direkt in der Spielwelt (kein Fragen mehr, AP2).
    Future<(InMemoryPersistence, FakeSpeechService)> appStarten(
      WidgetTester tester, {
      int alter = 7,
      InMemoryPersistence? persistenz,
      int sitzung = 0,
    }) async {
      final speicher = persistenz ?? InMemoryPersistence();
      if (persistenz == null) {
        final vorlage = GameState(persistenz: speicher, xp: 40, sterne: 3);
        await vorlage.charakterErstellen(
          const Character(frisur: Frisur.locken, anzugfarbe: Color(0xFFFF7A45)),
        );
        await vorlage.alterSetzen(alter);
      }
      final sprache = FakeSpeechService();
      await tester.pumpWidget(
        MuenzRaketeApp(
          sound: FakeSoundService(),
          sprache: sprache,
          persistenz: speicher,
          sitzung: sitzung,
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Mit Alter startet die App direkt in der Spielwelt.',
      );
      return (speicher, sprache);
    }

    test(
        'Nach alterSetzen liefert der Spielstand sofort die '
        'Schwierigkeitswerte des neuen Alters (AK2)', () async {
      final stand = GameState(alter: 6);
      expect(
        stand.schwierigkeit,
        schwierigkeitsProfile[Altersstufe.jahr6bis7],
        reason: 'Mit 6 Jahren gelten die Werte der jüngsten Stufe.',
      );

      await stand.alterSetzen(10);

      expect(
        stand.schwierigkeit,
        schwierigkeitsProfile[Altersstufe.jahr10],
        reason: 'Sofort nach der Änderung gelten die Werte für 10 Jahre '
            '(1–20 €, 4 Auswahlmöglichkeiten, 5–6 Runden, spürbarer Zeitdruck).',
      );
      expect(stand.schwierigkeit.stufe, Altersstufe.jahr10);

      await stand.alterSetzen(8);
      expect(
        stand.schwierigkeit,
        schwierigkeitsProfile[Altersstufe.jahr8bis9],
        reason: 'Auch zurück auf die mittlere Stufe.',
      );
    });

    test(
        'Das geänderte Alter und seine Schwierigkeitswerte überleben den '
        'Neustart (laden aus der Persistenz)', () async {
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz, alter: 6);
      await stand.alterSetzen(10);

      final neu = await GameState.laden(persistenz);

      expect(neu.alter, 10, reason: 'Das geänderte Alter kommt zurück (AK1).');
      expect(
        neu.schwierigkeit,
        schwierigkeitsProfile[Altersstufe.jahr10],
        reason: 'Nach dem Neustart gelten weiter die neuen Werte (AK2).',
      );
    });

    test('Ohne Alter gilt weiter die mittlere Stufe (Spiel startet nie ohne '
        'Werte)', () {
      expect(
        GameState().schwierigkeit,
        schwierigkeitsProfile[Altersstufe.jahr8bis9],
      );
    });

    /// Liefert (a, b) der Aufgabe, die die offene Sperre gerade zeigt.
    (int, int) aufgabe(WidgetTester tester) {
      final teile = tester
          .widget<Text>(find.byKey(const Key('sperre_aufgabe')))
          .data!
          .split(' × ');
      return (int.parse(teile[0]), int.parse(teile[1]));
    }

    /// Öffnet den Eltern-Bereich wie ein Erwachsener: Knopf „Für Eltern“ →
    /// Sperre lösen (die Aufgabe wird vom Bildschirm gelesen) → Eltern-Seite.
    Future<void> elternBereichOeffnen(WidgetTester tester) async {
      expect(
        find.byKey(const Key('eltern_knopf')),
        findsOneWidget,
        reason: 'AK1: In der Spielwelt gibt es den Knopf „Für Eltern“.',
      );
      await tester.tap(find.byKey(const Key('eltern_knopf')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('sperre_screen')),
        findsOneWidget,
        reason: 'Der Knopf „Für Eltern“ öffnet die Sperre.',
      );
      await sperreLoesen(tester);
    }

    /// Farbwert der Fläche des Zahlenknopfs [alter] im Alters-Picker
    /// (hervorgehoben: [AppColors.aktion]).
    Color knopfFarbe(WidgetTester tester, int alter) => tester
        .widget<Material>(
          find.descendant(
            of: find.byKey(AltersPicker.schluessel(alter)),
            matching: find.byType(Material),
          ),
        )
        .color!;

    testWidgets(
        'In der Spielwelt öffnet der Knopf „Für Eltern“ die Sperre, nicht '
        'den Charakterbogen; nach der richtigen Lösung öffnet sich die '
        'Eltern-Seite: das bisherige Alter ist hervorgehoben, die neue Zahl '
        'wird getippt (6–10, ohne Tastatur), gespeichert und überlebt den '
        'Neustart; „Zurück“ schließt die Seite (Issue „Eltern-Bereich mit '
        'Erwachsenen-Sperre …“, AP1)',
        (tester) async {
      alsTablet(tester);
      final (persistenz, sprache) = await appStarten(tester, alter: 7);

      // Der Knopf rechts oben heißt „Für Eltern“; der frühere Alters-Knopf
      // und der Charakterbogen des Kindes sind weg (AK1).
      expect(
        find.byKey(const Key('kosmo_knopf')),
        findsNothing,
        reason: 'AK1: Der bisherige Alters-Knopf ist ersetzt.',
      );
      expect(
        find.byKey(const Key('alter_karte')),
        findsNothing,
        reason: 'Vorab: Kein Bogen offen.',
      );

      await tester.tap(find.byKey(const Key('eltern_knopf')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      // Die Sperre: Rechenaufgabe mit Ziffernfeld, kein Bogen, keine
      // Sprachausgabe (die Aufgabe wird Kindern nicht vorgelesen).
      expect(
        find.byKey(const Key('sperre_screen')),
        findsOneWidget,
        reason: 'Der Knopf „Für Eltern“ öffnet die Sperre.',
      );
      expect(
        find.byKey(const Key('alter_karte')),
        findsNothing,
        reason: 'AK1: Der Charakterbogen öffnet sich von der Spielwelt aus '
            'nicht mehr.',
      );
      expect(
        find.byKey(const Key('ziffernfeld')),
        findsOneWidget,
        reason: 'Die Sperre hat ein Ziffernfeld.',
      );
      expect(
        sprache.aufrufe,
        isNot(contains(KosmoTexte.alterAendern)),
        reason: 'Die Sperre ruft Kosmo nicht auf.',
      );
      final (a, b) = aufgabe(tester);
      expect(a, inInclusiveRange(12, 19), reason: 'Faktor a liegt in 12–19.');
      expect(b, inInclusiveRange(12, 19), reason: 'Faktor b liegt in 12–19.');
      expect(a, isNot(b), reason: 'Die Faktoren sind verschieden.');

      // Eine falsche Lösung öffnet die Eltern-Seite nicht und ändert nichts.
      for (final ziffer in '${a * b + 1}'.split('')) {
        await tester.tap(find.byKey(Key('ziffer_$ziffer')));
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.tap(find.byKey(const Key('ziffernfeld_ok')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('eltern_screen')),
        findsNothing,
        reason: 'Eine falsche Lösung öffnet die Eltern-Seite nicht.',
      );
      expect(
        find.text('Das stimmt nicht. Noch 2 Versuche.'),
        findsOneWidget,
        reason: 'Der Hinweis nennt die restlichen Versuche.',
      );
      expect(
        (await persistenz.load())?['alter'],
        7,
        reason: 'Ohne Lösung ist das Alter unverändert.',
      );

      // Die richtige Lösung der neuen Aufgabe öffnet die Eltern-Seite.
      final (a2, b2) = aufgabe(tester);
      for (final ziffer in '${a2 * b2}'.split('')) {
        await tester.tap(find.byKey(Key('ziffer_$ziffer')));
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.tap(find.byKey(const Key('ziffernfeld_ok')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('sperre_screen')),
        findsNothing,
        reason: 'Die Sperre weicht der Eltern-Seite.',
      );
      expect(
        find.byKey(const Key('eltern_screen')),
        findsOneWidget,
        reason: 'Die richtige Lösung öffnet die Eltern-Seite.',
      );
      expect(
        find.text('Für Eltern'),
        findsOneWidget,
        reason: 'Die Eltern-Seite trägt den Titel „Für Eltern“.',
      );
      expect(
        find.byKey(const Key('alter_karte')),
        findsNothing,
        reason: 'Es ist die Eltern-Seite, nicht der frühere Charakterbogen.',
      );
      expect(
        knopfFarbe(tester, 7),
        AppColors.aktion,
        reason: 'Das bisherige Alter 7 ist hervorgehoben.',
      );
      expect(
        find.byKey(AltersDialog.weiterKnopf),
        findsNothing,
        reason: 'Es gibt kein Weiter – jeder Tipp speichert sofort.',
      );
      expect(
        find.byType(TextField),
        findsNothing,
        reason: 'Ohne Tastatur: nur Antippen.',
      );
      expect(
        find.byType(EditableText),
        findsNothing,
        reason: 'Kein Eingabefeld.',
      );
      for (final alter in wahlbareAlter) {
        expect(
          find.byKey(AltersPicker.schluessel(alter)),
          findsOneWidget,
          reason: 'Das Alter $alter ist antippbar.',
        );
      }

      // Die neue Zahl tippen: sofort gespeichert, die Zahl ist hervorgehoben.
      await tester.tap(find.byKey(AltersPicker.schluessel(10)));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        knopfFarbe(tester, 10),
        AppColors.aktion,
        reason: 'Das getippte Alter 10 ist hervorgehoben.',
      );
      expect(
        (await persistenz.load())?['alter'],
        10,
        reason: 'AK1: Der Tipp speichert das Alter sofort.',
      );

      // „Zurück“ schließt die Eltern-Seite – ohne erneut über die Sperre.
      await tester.tap(find.byKey(const Key('eltern_zurueck')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('eltern_screen')),
        findsNothing,
        reason: '„Zurück“ schließt die Eltern-Seite.',
      );
      expect(
        find.byKey(const Key('sperre_screen')),
        findsNothing,
        reason: '„Zurück“ führt nicht erneut auf die Sperre.',
      );
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Das Kind steht wieder in der Spielwelt.',
      );
      // Der übrige Stand ist unverändert.
      expect(find.text('3'), findsOneWidget, reason: 'Die Sterne bleiben.');
      expect(
        find.text('40/100 XP'),
        findsOneWidget,
        reason: 'Die XP bleiben.',
      );

      // Neustart: direkt in der Spielwelt, das geänderte Alter kommt aus der
      // Datei; die Eltern-Seite zeigt es hervorgehoben.
      final (persistenz2, _) = await appStarten(
        tester,
        persistenz: persistenz,
        sitzung: 1,
      );
      expect((await persistenz2.load())?['alter'], 10,
          reason: 'AK1: Das geänderte Alter überlebt den Neustart.');
      await elternBereichOeffnen(tester);
      expect(
        knopfFarbe(tester, 10),
        AppColors.aktion,
        reason: 'Nach dem Neustart ist das geänderte Alter hervorgehoben.',
      );
    });

    testWidgets(
        'Tippt man in der Eltern-Seite das bisherige Alter an, ändert sich '
        'nichts (kein zweiter Speichervorgang) und die Seite schließt '
        'regulär',
        (tester) async {
      alsTablet(tester);
      final (persistenz, _) = await appStarten(tester, alter: 8);
      await elternBereichOeffnen(tester);
      final speicherungenDavor = persistenz.saveCalls;

      await tester.tap(find.byKey(AltersPicker.schluessel(8)));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(const Key('eltern_zurueck')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Die Eltern-Seite ist geschlossen.',
      );
      expect((await persistenz.load())?['alter'], 8,
          reason: 'Das Alter ist unverändert.');
      expect(
        persistenz.saveCalls,
        speicherungenDavor,
        reason: 'Unverändertes Alter wird nicht erneut gespeichert.',
      );
    });

    testWidgets(
        'Nach der Änderung liefern alle drei Minispiele die neuen Werte: '
        'Jeder Minispiel-Screen der ersten Welt liest den Schwierigkeits-'
        'Stand aus demselben Spielstand (AK2)',
        (tester) async {
      alsTablet(tester);
      await appStarten(tester, alter: 6);
      final stand = tester
          .widget<ZustandScope>(find.byType(ZustandScope).first)
          .notifier!;
      expect(
        stand.schwierigkeit.maxBetrag,
        5,
        reason: 'Vorab: Mit 6 Jahren Beträge bis 5 €.',
      );

      await alterAendern(tester, 10);
      expect(
        stand.schwierigkeit.maxBetrag,
        20,
        reason: 'Nach der Änderung: Beträge bis 20 €.',
      );

      // Jedes Minispiel der ersten Welt starten (Geldstadt, Einkaufsladen,
      // Sparabenteuer): Der Screen steht unter demselben Spielstand, aus dem
      // ein Spiel seine Werte beim Start liest (`GameState.schwierigkeit`).
      for (final (ort, spiel, screen) in const [
        ('geldstadt', 'geldstadt_sortieren', 'spiel_screen_geldstadt_sortieren'),
        ('einkaufsladen', 'einkaufsladen_bezahlen',
            'spiel_screen_einkaufsladen_bezahlen'),
        ('bank', 'sparabenteuer_werfen', 'spiel_screen_sparabenteuer_werfen'),
      ]) {
        await tester.tap(find.byKey(Key('ort_karte_$ort')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(Key('spiel_karte_$spiel')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(Key(screen)),
          findsOneWidget,
          reason: 'Das Minispiel $spiel startet.',
        );
        expect(
          ZustandScope.of(
            tester.element(find.byKey(Key(screen))),
          ).schwierigkeit,
          schwierigkeitsProfile[Altersstufe.jahr10],
          reason: '$spiel bekommt beim Start die Werte für 10 Jahre (AK2).',
        );
        await tester.tap(find.byKey(const Key('spiel_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('ort_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Zurück in der Spielwelt.',
        );
      }
    });
  });
}

/// Blocker „Beim Level-Aufstieg liegt ‚Weiter!‘ außerhalb des Bildes, das
/// Kind hängt fest“, AP2 (AK5): Ein vor dem Update gespeicherter Spielstand
/// im Format 0.2.0 mit ausstehendem Level-Aufstieg kommt nach dem Update
/// weiter. Hier das Modell mit der Fixtur `test/helfer/spielstand_0_2_0.dart`
/// (Stand wie ihn 0.2.0 geschrieben hat): Der Stand wird gelesen, der
/// Aufstieg kommt an, „Weiter!“ verbraucht ihn dauerhaft, ein Neustart lädt
/// ihn ohne Feier. Der Ablauf in der echten App – Feier erscheint
/// vollständig, „Weiter!“ oder Tipp, Neustart, Ort und Minispiel öffnen –
/// liegt in `test/ui/levelup_feier_ui_test.dart` (Gruppe „AP2 – Level-Feier
/// mit einem Spielstand im Format 0.2.0“).
void gruppeAltspielstand020() {
  group('AP2 – Spielstand im Format 0.2.0 mit ausstehendem Aufstieg (AK5)', () {
    test('Der Stand 0.2.0 wird ohne Migration gelesen: Aufstieg, Level, XP, '
        'Sterne, Geld, Outfit, Fortschritt und Alter kommen an, der Start '
        'führt direkt in die Spielwelt', () async {
      final persistenz = InMemoryPersistence();
      await persistenz.save(spielstand020());

      final stand = await GameState.laden(persistenz);

      expect(
        stand.spielstandVorhanden,
        isTrue,
        reason: 'AK5: Der Charakter des Kindes ist da – kein Erststart.',
      );
      expect(
        stand.levelAufstiegAusstehend,
        isTrue,
        reason: 'AK5: Der ausstehende Aufstieg kommt an – die Feier wartet '
            'im Spielstand, wie nach „App während der Feier geschlossen“.',
      );
      expect(
        stand.level,
        spielstand020Level,
        reason: 'AK5: 830 XP sind Level 9 – die Feier feiert „Level 9!“ wie '
            'im Issue.',
      );
      expect(stand.xp, spielstand020Xp, reason: 'Der Fortschritt bleibt.');
      expect(stand.sterne, 27, reason: 'Die Sterne bleiben.');
      expect(stand.taschengeldCent, 1240, reason: 'Das Taschengeld bleibt.');
      expect(stand.sparschweinCent, 350, reason: 'Das Sparschwein bleibt.');
      expect(
        stand.sparzielErreicht,
        isFalse,
        reason: '3,50 € von 5,00 € – keine Sparziel-Feier schiebt sich vor '
            'die Level-Feier.',
      );
      expect(stand.alter, 6, reason: 'Das Alter bleibt (6, wie im Issue).');
      expect(
        stand.character,
        const Character(
          frisur: Frisur.locken,
          gesichtsform: Gesichtsform.oval,
          haarfarbe: Color(0xFFE7C86E),
          anzugfarbe: Color(0xFFFF7A45),
        ),
        reason: 'Der Charakter kommt unverändert an.',
      );
      expect(
        stand.outfitAngelegt,
        {'hut'},
        reason: 'Der angezogene Zauberhut bleibt, nichts anderes kommt dazu.',
      );
      for (final ort in Welt1Orte.alle) {
        expect(
          stand.ortFortschritt(WeltId.welt1, ort).geschafft,
          isTrue,
          reason: 'AK5: Ort $ort bleibt geschafft – kein Fortschritt verloren.',
        );
      }
      expect(
        stand.ortFortschritt(WeltId.welt1, Welt1Orte.bank).sterne,
        2,
        reason: 'Das beste Ergebnis am Ort bleibt.',
      );
      expect(
        stand.weltFeierAusstehend,
        isNull,
        reason: 'Keine Welt-Feier ausstehend – nach der Level-Feier kommt '
            'keine zweite Feier davor.',
      );
      expect(
        MuenzRaketeApp.startRouteFuer(stand),
        MrRoutes.welt,
        reason: 'AK5: Mit Charakter und Alter startet die App direkt in der '
            'Spielwelt – dort erscheint die Feier.',
      );
      expect(
        persistenz.saveCalls,
        1,
        reason: 'Das Laden schreibt nicht: Der einzige Schreibvorgang ist '
            'der Seed des Tests.',
      );
    });

    test('Auch ein Stand der Version 2 (vor dem Feld weltenUngefeiert) kommt '
        'mit dem Aufstieg an – die Migration ergänzt nur dieses Feld', () async {
      // Falls die 0.2.0 vor AP6 der Welten ausgeliefert wurde: Version 2 ohne
      // `weltenUngefeiert`. Der Aufstieg muss den Migrationsschritt 2 → 3
      // unverändert überstehen.
      final alterStand = spielstand020()
        ..['version'] = 2
        ..remove('weltenUngefeiert');
      final persistenz = InMemoryPersistence();
      await persistenz.save(alterStand);

      final stand = await GameState.laden(persistenz);

      expect(
        stand.levelAufstiegAusstehend,
        isTrue,
        reason: 'AK5: Der Aufstieg übersteht den Migrationsschritt 2 → 3.',
      );
      expect(stand.level, spielstand020Level, reason: 'Das Level bleibt.');
      expect(stand.weltenUngefeiert, isEmpty, reason: 'Das Feld ist ergänzt.');
      expect(
        MuenzRaketeApp.startRouteFuer(stand),
        MrRoutes.welt,
        reason: 'Auch dieser Stand startet direkt in der Spielwelt.',
      );
    });

    test('„Weiter!“ verbraucht den Aufstieg: Der gespeicherte Stand trägt '
        'levelAufstiegAusstehend false, ein Neustart lädt ihn ohne Feier und '
        'mit dem ganzen Fortschritt', () async {
      final persistenz = InMemoryPersistence();
      await persistenz.save(spielstand020());
      final stand = await GameState.laden(persistenz);

      // Was „Weiter!“ (und seit AP1 auch der Tipp) aufruft.
      await stand.levelAufstiegGefeiert();

      final datei = (await persistenz.load())!;
      expect(
        datei['levelAufstiegAusstehend'],
        isFalse,
        reason: 'AK5: Der Aufstieg ist im gespeicherten Stand abgeschlossen – '
            'bliebe er true, käme die Feier nach dem Neustart zurück.',
      );
      expect(
        datei['version'],
        GameState.aktuelleSpielstandVersion,
        reason: 'Der nächste Speichervorgang schreibt die aktuelle Version.',
      );
      expect(datei['xp'], spielstand020Xp, reason: 'Der Fortschritt bleibt.');
      expect(datei['sterne'], 27, reason: 'Die Sterne bleiben.');
      expect(datei['alter'], 6, reason: 'Das Alter bleibt.');
      expect(datei['outfitAngelegt'], ['hut'], reason: 'Das Outfit bleibt.');
      expect(
        datei['fortschritt'],
        spielstand020()['fortschritt'],
        reason: 'Der Fortschritt an den Orten bleibt.',
      );

      final neustart = await GameState.laden(persistenz);
      expect(
        neustart.levelAufstiegAusstehend,
        isFalse,
        reason: 'AK5: Nach dem Neustart erscheint die Feier nicht erneut.',
      );
      expect(
        neustart.level,
        spielstand020Level,
        reason: 'Das Level bleibt – das HUD zeigt weiter Level 9.',
      );
    });
  });
}

/// Issue „Eltern-Bereich mit Erwachsenen-Sperre, Ton-Schalter und Alter
/// fehlt“, AP2 – Töne und Sprachausgabe ausschalten und speichern (AK6–AK8):
/// die Felder `soundAn`/`spracheAn` im Spielstand, die Schalter-Wrapper um
/// die Dienste und der Nutzerfluss über die echte App (Knopf „Für Eltern“ →
/// Sperre → Eltern-Seite → Schalter; Zustand überlebt den Neustart).
void gruppeElternSchalter() {
  group('AP2 – soundAn und spracheAn im Spielstand (AK8)', () {
    test('Ein neuer Spielstand hat beide Schalter auf „an“', () {
      final stand = GameState();
      expect(stand.soundAn, isTrue, reason: 'Töne sind standardmäßig an.');
      expect(stand.spracheAn, isTrue,
          reason: 'Sprachausgabe ist standardmäßig an.');
    });

    test('setSoundAn und setSpracheAn setzen den Wert, benachrichtigen die '
        'Zuhörer und speichern sofort – wie levelAufstiegGefeiert; auch zurück '
        'auf „an“', () async {
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz, alter: 7);
      var benachrichtigt = 0;
      stand.addListener(() => benachrichtigt++);

      await stand.setSoundAn(false);
      expect(stand.soundAn, isFalse, reason: 'Der Wert steht sofort.');
      expect(benachrichtigt, 1, reason: 'Die Zuhörer sind benachrichtigt.');
      expect((await persistenz.load())?['soundAn'], isFalse,
          reason: 'Der Stand ist sofort gespeichert (Anforderung 13).');
      expect((await persistenz.load())?['spracheAn'], isTrue,
          reason: 'Der andere Schalter bleibt unberührt.');

      await stand.setSpracheAn(false);
      expect(stand.spracheAn, isFalse);
      expect(benachrichtigt, 2);
      expect((await persistenz.load())?['spracheAn'], isFalse);

      await stand.setSoundAn(true);
      expect(stand.soundAn, isTrue, reason: 'Zurück auf „an“ geht ebenso.');
      expect((await persistenz.load())?['soundAn'], isTrue);
      expect(benachrichtigt, 3);
      expect(persistenz.saveCalls, 3,
          reason: 'Jeder Setter-Aufruf ist ein Speichervorgang.');
    });

    test('toJson schreibt beide Felder, ausJson liest „an“ und „aus“ zurück '
        '(Roundtrip)', () {
      for (final an in [true, false]) {
        final json = GameState(soundAn: an, spracheAn: !an).toJson();
        expect(json['soundAn'], an, reason: 'soundAn steht in der Datei.');
        expect(json['spracheAn'], !an, reason: 'spracheAn steht in der Datei.');
        final geladen = GameState.ausJson(json);
        expect(geladen.soundAn, an, reason: 'soundAn kommt zurück (AK8).');
        expect(geladen.spracheAn, !an, reason: 'spracheAn kommt zurück (AK8).');
      }
    });

    test('Beide Werte überleben das Neuladen des Spielstands (AK8)', () async {
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz, alter: 7);
      await stand.setSoundAn(false);
      await stand.setSpracheAn(false);

      final neu = await GameState.laden(persistenz);
      expect(neu.soundAn, isFalse, reason: 'soundAn „aus“ kommt zurück.');
      expect(neu.spracheAn, isFalse, reason: 'spracheAn „aus“ kommt zurück.');

      // Nur einer zurück auf „an“ – der andere bleibt „aus“.
      await neu.setSoundAn(true);
      final wieder = await GameState.laden(persistenz);
      expect(wieder.soundAn, isTrue);
      expect(wieder.spracheAn, isFalse);
    });

    test('Ein alter Spielstand ohne die Felder lädt mit „an“ – direkt, über '
        'laden() und nach der Migration einer älteren Version (AK8)', () async {
      // Stand der Version 2 (vor AP6): durchläuft die Migration 2 → 3, kennt
      // aber weder soundAn noch spracheAn.
      final alt = <String, Object?>{
        'version': 2,
        'character': const Character().toJson(),
        'alter': 7,
        'fortschritt': <String, Object?>{},
      };
      final persistenz = InMemoryPersistence();
      await persistenz.save(alt);
      final geladen = await GameState.laden(persistenz);
      expect(geladen.soundAn, isTrue,
          reason: 'Ohne Feld gilt „Töne an“ – wie '
              '`json[\'soundAn\'] as bool? ?? true`.');
      expect(geladen.spracheAn, isTrue, reason: 'Ohne Feld gilt „Sprache an“.');

      final direkt = GameState.ausJson({'soundAn': false});
      expect(direkt.soundAn, isFalse, reason: 'Ein vorhandenes Feld zählt.');
      expect(direkt.spracheAn, isTrue,
          reason: 'Das fehlende zweite Feld fällt auf „an“.');
    });

    test('Ein Feld mit falschem Typ lädt mit „an“, statt das Laden '
        'abreißen zu lassen (wie die anderen Felder)', () {
      final stand = GameState.ausJson({'soundAn': 'nein', 'spracheAn': 0});
      expect(stand.soundAn, isTrue,
          reason: 'Text statt Wahrheitswert: Standardwert, kein Absturz.');
      expect(
          stand.spracheAn, isTrue, reason: 'Zahl statt Wahrheitswert: Standardwert.');
    });
  });

  group('AP2 – SchaltbarerSoundService und SchaltbarerSpeechService (AK7)', () {
    test('Töne aus: play tut nichts, der FakeSoundService bleibt leer; bei '
        '„an“ wird weitergeleitet; der Wrapper liest an() je Aufruf', () async {
      final fake = FakeSoundService();
      var an = false;
      final dienst = SchaltbarerSoundService(fake, an: () => an);

      await dienst.play(SoundEffekt.klick);
      await dienst.play(SoundEffekt.erfolg);
      expect(fake.abgespielt, isEmpty,
          reason: 'AK7: Töne aus – play stumm, der Fake bleibt leer.');

      an = true;
      await dienst.play(SoundEffekt.klick);
      expect(fake.abgespielt, [SoundEffekt.klick],
          reason: 'Bei „an“ kommt der Aufruf beim inneren Dienst an.');

      an = false;
      await dienst.play(SoundEffekt.muenze);
      expect(fake.abgespielt, [SoundEffekt.klick],
          reason: 'Erneut aus: nichts kommt dazu.');
    });

    test('Sprache aus: speak stumm (Fake bleibt leer), stop bleibt wirksam, '
        'verfuegbar kommt vom inneren Dienst; bei „an“ wird speak '
        'weitergeleitet', () async {
      final fake = _ProtokollSprache();
      var an = false;
      final dienst = SchaltbarerSpeechService(fake, an: () => an);

      await dienst.speak('Hallo, ich bin Kosmo.');
      expect(fake.aufrufe, isEmpty,
          reason: 'AK7: Sprache aus – speak stumm, der Fake bleibt leer.');
      await dienst.stop();
      expect(fake.stops, 1, reason: 'AK7: stop bleibt wirksam.');
      expect(dienst.verfuegbar, isTrue,
          reason: 'verfuegbar fragt den inneren Dienst ab.');

      an = true;
      await dienst.speak('Hallo, ich bin Kosmo.');
      expect(fake.aufrufe, ['Hallo, ich bin Kosmo.'],
          reason: 'Bei „an“ wird speak weitergeleitet.');
      await dienst.stop();
      expect(fake.stops, 2, reason: 'Auch bei „an“ geht stop hindurch.');
    });
  });

  group('AP2 – Über den Eltern-Bereich geschaltete Töne und Sprache wirken in '
      'der App und überleben den Neustart (AK6, AK7)', () {
    void alsTablet(WidgetTester tester) {
      tester.view.physicalSize = const Size(2560, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    /// Startet die App mit vorhandenem Spielstand (Alter 7, 40 XP, 3 Sterne)
    /// – das Kind steht direkt in der Spielwelt. Die Fakes [sound] und
    /// [sprache] bleiben dieselben über alle Sitzungen, wie ein Test sie
    /// der App übergibt.
    Future<InMemoryPersistence> appStarten(
      WidgetTester tester, {
      required FakeSoundService sound,
      required _ProtokollSprache sprache,
      InMemoryPersistence? persistenz,
      int sitzung = 0,
    }) async {
      final speicher = persistenz ?? InMemoryPersistence();
      if (persistenz == null) {
        final vorlage = GameState(persistenz: speicher, xp: 40, sterne: 3);
        await vorlage.charakterErstellen(const Character());
        await vorlage.alterSetzen(7);
      }
      await tester.pumpWidget(
        MuenzRaketeApp(
          sound: sound,
          sprache: sprache,
          persistenz: speicher,
          sitzung: sitzung,
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget,
          reason: 'Mit Alter startet die App direkt in der Spielwelt.');
      return speicher;
    }

    /// Öffnet den Eltern-Bereich wie ein Erwachsener: Knopf „Für Eltern“ →
    /// Sperre lösen (Aufgabe vom Bildschirm gelesen) → Eltern-Seite.
    Future<void> elternBereichOeffnen(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('eltern_knopf')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('sperre_screen')), findsOneWidget,
          reason: 'Der Knopf „Für Eltern“ öffnet die Sperre (AK6).');
      await sperreLoesen(tester);
      expect(find.byKey(const Key('eltern_screen')), findsOneWidget,
          reason: 'AK6: Hinter der Sperre liegt die Eltern-Seite mit dem '
              'Ton-Schalter.');
    }

    bool schalter(WidgetTester tester, Key schluessel) =>
        tester.widget<Switch>(find.byKey(schluessel)).value;

    Future<void> tippen(WidgetTester tester, Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    }

    testWidgets(
        'Töne aus: Der Schalter „Töne“ liegt hinter dem Knopf „Für Eltern“ '
        'und speichert sofort; danach bleibt der FakeSoundService bei jedem '
        'Tipp in Spielwelt, Sperre und Eltern-Seite leer – auch nach dem '
        'Neustart; Einschalten bringt den Ton zurück (AK6, AK7)',
        (tester) async {
      alsTablet(tester);
      final sound = FakeSoundService();
      final sprache = _ProtokollSprache();
      final persistenz =
          await appStarten(tester, sound: sound, sprache: sprache);

      // Vorab: Der Knopf „Für Eltern“ spielt den Klick (Töne an).
      await elternBereichOeffnen(tester);
      expect(find.text(ElternScreen.toeneLabel), findsOneWidget,
          reason: 'Die Eltern-Seite nennt den Schalter „Töne“.');
      expect(schalter(tester, ElternScreen.toeneSchluessel), isTrue,
          reason: 'Der Schalter zeigt den Spielstand: an.');
      expect(find.byKey(ElternScreen.spracheSchluessel), findsOneWidget,
          reason: 'Neben ihm steht der Schalter „Sprachausgabe“.');
      sound.abgespielt.clear();

      await tippen(tester, find.byKey(ElternScreen.toeneSchluessel));
      expect(schalter(tester, ElternScreen.toeneSchluessel), isFalse,
          reason: 'Der Schalter steht auf „aus“.');
      expect((await persistenz.load())?['soundAn'], isFalse,
          reason: 'AK6: Der Tipp speichert sofort.');
      expect(sound.abgespielt, isEmpty,
          reason: 'Der Klick nach dem Ausschalten ist bereits stumm.');

      // „Zurück“ (Klick) und der erneute Weg über die Sperre (Ziffern, OK):
      // nichts davon kommt beim Fake an.
      await tippen(tester, find.byKey(const Key('eltern_zurueck')));
      await elternBereichOeffnen(tester);
      expect(sound.abgespielt, isEmpty,
          reason: 'AK7: Töne aus – FakeSoundService bleibt leer.');

      // Neustart: Der Zustand kommt aus der Datei.
      await appStarten(tester,
          sound: sound, sprache: sprache, persistenz: persistenz, sitzung: 1);
      expect((await persistenz.load())?['soundAn'], isFalse,
          reason: 'AK6: Der Ton-Schalter-Zustand überlebt den Neustart.');
      await elternBereichOeffnen(tester);
      expect(schalter(tester, ElternScreen.toeneSchluessel), isFalse,
          reason: 'Nach dem Neustart zeigt der Schalter „aus“.');
      expect(sound.abgespielt, isEmpty,
          reason: 'AK7: Auch nach dem Neustart bleibt der Fake leer.');

      // Wieder einschalten: Der Klick des Tipps ist zu hören, danach spielt
      // die App wieder.
      await tippen(tester, find.byKey(ElternScreen.toeneSchluessel));
      expect(sound.abgespielt, [SoundEffekt.klick],
          reason: 'Beim Einschalten ist der Klick des Tipps zu hören.');
      expect((await persistenz.load())?['soundAn'], isTrue,
          reason: 'Auch das Einschalten speichert sofort.');
      await tippen(tester, find.byKey(const Key('eltern_zurueck')));
      await tippen(tester, find.byKey(const Key('eltern_knopf')));
      expect(sound.abgespielt.length, 3,
          reason: '„Zurück“ und der Knopf „Für Eltern“ spielen wieder.');
      expect(find.byKey(const Key('sperre_screen')), findsOneWidget,
          reason: 'Der Knopf öffnet weiter die Sperre.');
    });

    testWidgets(
        'Sprache aus: Der Schalter „Sprachausgabe“ speichert sofort und '
        'stoppt eine laufende Ausgabe; danach bleibt der FakeSpeechService '
        'beim Start, beim Tipp auf Kosmos Blase und nach dem Neustart leer – '
        'einschalten lässt Kosmo wieder sprechen (AK6, AK7)',
        (tester) async {
      alsTablet(tester);
      final sound = FakeSoundService();
      final sprache = _ProtokollSprache();
      final persistenz =
          await appStarten(tester, sound: sound, sprache: sprache);
      expect(sprache.hatGesprochen(KosmoTexte.welt), isTrue,
          reason: 'Vorab: Kosmo begrüßt beim Start (Sprache an).');
      final begruessungenVorher =
          sprache.aufrufe.where((t) => t == KosmoTexte.welt).length;
      expect(sprache.stops, 0, reason: 'Vorab hat niemand gestoppt.');

      await elternBereichOeffnen(tester);
      expect(find.text(ElternScreen.spracheLabel), findsOneWidget,
          reason: 'Die Eltern-Seite nennt den Schalter „Sprachausgabe“.');
      expect(schalter(tester, ElternScreen.spracheSchluessel), isTrue,
          reason: 'Der Schalter zeigt den Spielstand: an.');

      await tippen(tester, find.byKey(ElternScreen.spracheSchluessel));
      expect(schalter(tester, ElternScreen.spracheSchluessel), isFalse,
          reason: 'Der Schalter steht auf „aus“.');
      expect((await persistenz.load())?['spracheAn'], isFalse,
          reason: 'AK6: Der Tipp speichert sofort.');
      expect(sprache.stops, 1,
          reason: 'AK7: Beim Ausschalten endet eine laufende Ausgabe (stop).');
      final standVorNeustart = sprache.aufrufe.length;

      // Neustart: Kosmo begrüßt nicht mehr; die Blase bleibt bedienbar.
      await appStarten(tester,
          sound: sound, sprache: sprache, persistenz: persistenz, sitzung: 1);
      expect(sprache.aufrufe.length, standVorNeustart,
          reason: 'AK7: Sprache aus – FakeSpeechService bleibt leer.');
      expect(
        sprache.aufrufe.where((t) => t == KosmoTexte.welt).length,
        begruessungenVorher,
        reason: 'AK6: Nach dem Neustart bleibt die Sprachausgabe aus.',
      );
      await tippen(tester, find.byKey(const Key('companion_vorlesen')));
      expect(sprache.aufrufe.length, standVorNeustart,
          reason: 'AK7: Auch der Tipp auf Kosmos Lautsprecher bleibt stumm.');
      expect(find.text(KosmoTexte.welt), findsOneWidget,
          reason: 'Der Text steht trotzdem in der Blase (Anforderung 6).');

      // Wieder einschalten: Beim nächsten Start begrüßt Kosmo erneut.
      await elternBereichOeffnen(tester);
      expect(schalter(tester, ElternScreen.spracheSchluessel), isFalse,
          reason: 'Nach dem Neustart zeigt der Schalter „aus“.');
      await tippen(tester, find.byKey(ElternScreen.spracheSchluessel));
      expect((await persistenz.load())?['spracheAn'], isTrue,
          reason: 'Auch das Einschalten speichert sofort.');
      await appStarten(tester,
          sound: sound, sprache: sprache, persistenz: persistenz, sitzung: 2);
      expect(
        sprache.aufrufe.where((t) => t == KosmoTexte.welt).length,
        begruessungenVorher + 1,
        reason: 'Eingeschaltet: Kosmo begrüßt wieder.',
      );
    });
  });
}

/// Erweitert den [FakeSpeechService] um eine Zählung der `stop`-Aufrufe –
/// für den Nachweis, dass „stop bleibt wirksam“ (AK7) auch in der App gilt.
/// `speak` zeichnet hier **ohne** den `stop` der Basisklasse auf, damit die
/// Zählung nur die echten `stop`-Aufrufe der App trifft.
class _ProtokollSprache extends FakeSpeechService {
  int stops = 0;

  @override
  Future<void> speak(String text) async {
    aufrufe.add(text);
  }

  @override
  Future<void> stop() async {
    stops++;
  }
}

void main() {
  gruppeCharacter();
  gruppeCharacterCreationFlow();
  gruppeCompanionFlow();
  gruppeGameState();
  gruppeRobustLaden();
  gruppeMoney();
  gruppeOutfit();
  gruppeBelohnungDeckung();
  gruppePlaceRegistry();
  gruppeMinigameRegistry();
  gruppeAp9Rundlauf();
  gruppeWeltStrukturUebernahme();
  gruppeAlter();
  gruppeAltspielstand020();
  gruppeElternSchalter();
}
