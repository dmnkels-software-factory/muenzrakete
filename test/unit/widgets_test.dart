// Sammel-Testdatei – entstanden aus diesen Dateien (je eine
// Funktion `gruppe*`, aufgerufen aus `main()`):
//  - ankleide_test.dart
//  - companion_flaeche_test.dart
//  - world_screen_test.dart
//  - alters_dialog_ui_test.dart (Issue „Sechs neue Welten“, AP2a)
// Dazu direkt hier entstanden: gruppeZiehObjektEinFinger (Issue „Spielstand
// sicher speichern, Fehlerberichte schlanker, Tests schneller“, AP5),
// gruppeAnzeigeBild (dasselbe Issue, AP9) und gruppeKosmoWiederholung
// (dasselbe Issue, AP10 – dazu ein Fall in gruppeAnkleide).
//
// Grund: `flutter test` kompiliert jede Testdatei einzeln (rund 10 s je
// Datei auf einem 2-Kern-Runner, seriell); wenige Dateien halten die
// Suite unter der Zeitgrenze der Werks-Prüfung. Testnamen und -inhalt
// sind unverändert.

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/outfit.dart';
import 'package:muenzrakete/ui/widgets/character_view.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/game_drag_item.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/companion_flaeche.dart';
import 'package:muenzrakete/ui/widgets/companion_text_override.dart';
import 'package:muenzrakete/ui/widgets/feier_layout.dart';
import '../helfer/companion_pruefung.dart';
import '../helfer/alters_abfrage.dart';
import 'package:muenzrakete/core/registry/modules.dart';
import 'package:muenzrakete/core/registry/place_registry.dart';
import 'package:muenzrakete/core/services/schaltbar.dart';
import 'package:muenzrakete/core/services/service_scope.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/ui/widgets/alters_dialog.dart';
import 'package:muenzrakete/ui/widgets/alters_picker.dart';
import 'package:muenzrakete/ui/widgets/back_circle_button.dart';
import 'package:muenzrakete/ui/widgets/charakterbogen.dart';
import 'package:muenzrakete/ui/widgets/anzeige_bild.dart';
import 'package:muenzrakete/ui/widgets/hud.dart';
import 'package:muenzrakete/ui/widgets/minigame_karte.dart';
import 'package:muenzrakete/ui/widgets/reward.dart';
import 'package:muenzrakete/ui/routes.dart';
import 'package:muenzrakete/ui/widgets/screen_scaffold.dart';
import 'package:muenzrakete/ui/widgets/spiel_geruest.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';
import 'package:muenzrakete/ui/widgets/weltraum_hintergrund.dart';
import 'package:muenzrakete/core/money/money.dart';
import 'package:muenzrakete/ui/screens/minigames/sparabenteuer/sparabenteuer_werfen.dart';
import 'package:muenzrakete/ui/screens/places/bank/bank.dart';
import '../helfer/layout_check.dart';
import '../helfer/pruefgroessen.dart';
import '../ui/helpers/ui_checks.dart'
    show LayoutWaechter, alsAufloesung, globaleBox, pruefeInteraktiv,
    pruefeKeineUeberlappung, zeilenVon;
import 'package:muenzrakete/ui/screens/eltern/eltern_screen.dart';
import 'package:muenzrakete/ui/screens/eltern/sperre_screen.dart';
import 'package:muenzrakete/ui/screens/eltern/ziffernfeld.dart';
// Eigene Symbole statt Material-Icons: `symbol(…)` für die Garderobe,
// `bildOhneSymbol()` für die Kosmo-Figur in der Leiste.
import '../helfer/symbol_finder.dart';

/// Garderobe des Charakters (AP8, AK29/AK30).
///
/// Gespielter Ablauf wie für ein Kind: App öffnen → in der Spielwelt den
/// Kleidungs-Knopf neben der eigenen Figur antippen → Garderobe mit großer
/// Vorschau und Outfit-Karten.
/// Gesperrte Teile erklären ihre Bedingung, freigeschaltete lassen sich per
/// Tipp anlegen und ablegen – sofort sichtbar am Charakter und gesichert.

void gruppeAnkleide() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Tablet-Format der Zielgeräte (Landscape, ~10 Zoll).
  void alsTablet(WidgetTester tester) {
    tester.view.physicalSize = const Size(2560, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// Legt einen Spielstand mit Fortschritt an, startet die App damit direkt
  /// in der Spielwelt (Anforderung 1) und liefert die injizierten Fakes.
  Future<(FakeSoundService, FakeSpeechService)> appStarten(
    WidgetTester tester, {
    required InMemoryPersistence persistenz,
    int xp = 0,
    int sterne = 0,
  }) async {
    final stand = GameState(persistenz: persistenz, xp: xp, sterne: sterne);
    await stand.charakterErstellen(const Character());
    await stand.alterSetzen(7); // mit Alter: direkter Start (AP2)

    final sound = FakeSoundService();
    final sprache = FakeSpeechService();
    await tester.pumpWidget(
      MuenzRaketeApp(sound: sound, sprache: sprache, persistenz: persistenz),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    return (sound, sprache);
  }

  Future<void> garderobeOeffnen(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('charakter_ankleiden_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ankleide_screen')),
      findsOneWidget,
      reason:
          'Der Kleidungs-Knopf in der Spielwelt öffnet die Garderobe '
          '(Issue „Garderobe oben rechts“, Variante A).',
    );
    expect(
      find.text(KosmoTexte.ankleide),
      findsOneWidget,
      reason: 'Kosmo erklärt die Garderobe als Text …',
    );
  }

  testWidgets(
    'Ohne Fortschritt sind alle Teile gesperrt – Kosmo erklärt freundlich, wie sie frei werden (AK29)',
    (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      final (_, sprache) = await appStarten(tester, persistenz: persistenz);

      await garderobeOeffnen(tester);
      expect(
        sprache.hatGesprochen(KosmoTexte.ankleide),
        isTrue,
        reason: '… und wird vorgelesen (Anforderung 6).',
      );

      // Alle drei Teile sind da, aber noch gesperrt.
      for (final teil in OutfitTeil.values) {
        expect(find.byKey(Key('outfit_karte_${teil.id}')), findsOneWidget);
        expect(
          find.byKey(Key('outfit_gesperrt_${teil.id}')),
          findsOneWidget,
          reason: '${teil.label} zeigt ein Schloss.',
        );
      }
      expect(
        find.text('Level 2'),
        findsOneWidget,
        reason: 'Der Hut nennt seine Bedingung: Rakete plus Level-Zahl.',
      );

      // Antippen eines gesperrten Teils: freundlicher Tipp statt Kauf oder
      // Vorwurf (Anforderung 14) – Kosmo erklärt per Text und Sprache.
      await tester.tap(find.byKey(const Key('outfit_karte_hut')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.text(KosmoTexte.outfitGesperrt), findsOneWidget);
      expect(sprache.hatGesprochen(KosmoTexte.outfitGesperrt), isTrue);
      expect(
        (await GameState.laden(persistenz)).outfitAngelegt,
        isEmpty,
        reason: 'Ein gesperrtes Teil lässt sich nicht anlegen.',
      );
    },
  );

  testWidgets(
    'Zweimaliges Antippen eines gesperrten Teils: Kosmo erklärt es beide Mal (AK21)',
    (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      final (_, sprache) = await appStarten(tester, persistenz: persistenz);

      await garderobeOeffnen(tester);
      // Nur die Erklärungen zählen – die Begrüßung der Garderobe nicht.
      int erklaerungen() => sprache.aufrufe
          .where((t) => t == KosmoTexte.outfitGesperrt)
          .length;
      expect(
        erklaerungen(),
        0,
        reason: 'Noch wurde kein gesperrtes Teil angetippt.',
      );

      // Erster Tipp auf den gesperrten Zauberhut: Kosmo erklärt freundlich.
      await tester.tap(find.byKey(const Key('outfit_karte_hut')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        erklaerungen(),
        1,
        reason: 'Der erste Fehler wird einmal vorgelesen (AK29).',
      );

      // Derselbe Fehler gleich noch einmal: derselbe Satz – aber Kosmo
      // spricht ihn wieder, statt stumm zu bleiben (AK21).
      await tester.tap(find.byKey(const Key('outfit_karte_hut')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.text(KosmoTexte.outfitGesperrt),
        findsOneWidget,
        reason: 'Der Tipp steht in der Blase.',
      );
      expect(
        erklaerungen(),
        2,
        reason: 'Macht das Kind denselben Fehler zweimal hintereinander, '
            'spricht Kosmo den Tipp beide Mal.',
      );

      // Auch ein anderes gesperrtes Teil ist ein neues Ereignis – gleicher
      // Satz, erneut vorgelesen.
      await tester.tap(find.byKey(const Key('outfit_karte_kappe')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        erklaerungen(),
        3,
        reason: 'Jeder neue Fehlversuch wird vorgelesen, nicht nur der erste.',
      );

      // Wie bisher: Nichts legt sich an, nichts kostet etwas.
      expect(
        (await GameState.laden(persistenz)).outfitAngelegt,
        isEmpty,
        reason: 'Die wiederholten Tipps ändern den Spielstand nicht.',
      );
    },
  );

  testWidgets(
    'Mit Level 2 schaltet sich der Hut frei, lässt sich anlegen und ist am Charakter sichtbar (AK29, AK30)',
    (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      await appStarten(tester, persistenz: persistenz, xp: 100);

      await garderobeOeffnen(tester);

      // Der Hut ist frei (Level 2), Kappe und Brille weiter gesperrt.
      expect(find.byKey(const Key('outfit_gesperrt_hut')), findsNothing);
      expect(find.byKey(const Key('outfit_gesperrt_kappe')), findsOneWidget);

      // Anlegen: sofort sichtbar in der Vorschau …
      await tester.tap(find.byKey(const Key('outfit_karte_hut')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('outfit_angelegt_hut')),
        findsOneWidget,
        reason: 'Die Karte zeigt den Hut als angezogen.',
      );
      expect(
        tester
            .widget<CharacterView>(find.byKey(const Key('ankleide_vorschau')))
            .outfits,
        contains(OutfitTeil.hut),
        reason: 'Die große Vorschau trägt den Hut (AK30).',
      );

      // … und sofort gesichert (Anforderung 13).
      var stand = await GameState.laden(persistenz);
      expect(stand.outfitAngelegt, {'hut'});
      expect(stand.outfitAngezogen(OutfitTeil.hut), isTrue);

      // Zurück in der Spielwelt trägt der kleine Charakter den Hut weiter.
      await tester.tap(find.byKey(const Key('ankleide_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
      expect(
        tester
            .widget<CharacterView>(find.byKey(const Key('charakter_figur')))
            .outfits,
        contains(OutfitTeil.hut),
        reason: 'Auch die kleine Figur in der Spielwelt trägt den Hut.',
      );
      stand = await GameState.laden(persistenz);
      expect(stand.outfitAngelegt, {
        'hut',
      }, reason: 'Der Haus-Button ändert nichts am Outfit.');

      // Zweiter Tipp zieht den Hut wieder aus.
      await garderobeOeffnen(tester);
      await tester.tap(find.byKey(const Key('outfit_karte_hut')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('outfit_angelegt_hut')), findsNothing);
      expect((await GameState.laden(persistenz)).outfitAngelegt, isEmpty);
    },
  );

  group('Reihe „Kopf“ (UI-Überholung 2, Teil 2 – AP7)', () {
    /// Angezogene Teile an der großen Vorschau.
    Set<OutfitTeil> vorschau(WidgetTester tester) => tester
        .widget<CharacterView>(find.byKey(const Key('ankleide_vorschau')))
        .outfits;

    testWidgets(
      'Genau eine Auswahl ist aktiv: ein neues Teil ersetzt das alte, „Ohne“ zieht alles ab (Kriterium 10)',
      (tester) async {
        alsTablet(tester);
        final persistenz = InMemoryPersistence();
        // Level 3 und 12 Sterne: Zauberhut, Kappe und Sternbrille sind frei.
        await appStarten(tester, persistenz: persistenz, xp: 200, sterne: 12);
        await garderobeOeffnen(tester);

        // Die Reihe „Kopf“: „Ohne“ plus alle drei Teile, „Ohne“ ist aktiv.
        expect(
          find.text('Ohne'),
          findsOneWidget,
          reason: 'Die Reihe „Kopf“ beginnt mit der Auswahl „Ohne“.',
        );
        expect(
          find.text('Zauberhut'),
          findsOneWidget,
          reason: 'Der Hut heißt wie im Entwurf „Zauberhut“.',
        );
        expect(
          find.text('KOPF'),
          findsOneWidget,
          reason: 'Die Reihe ist als „Kopf“ beschriftet.',
        );
        expect(
          find.byKey(const Key('outfit_angelegt_ohne')),
          findsOneWidget,
          reason: 'Ohne Kopf-Teil ist „Ohne“ die aktive Auswahl.',
        );
        for (final teil in OutfitTeil.values) {
          expect(
            find.byKey(Key('outfit_angelegt_${teil.id}')),
            findsNothing,
            reason: 'Nur eine Auswahl ist aktiv.',
          );
          expect(
            find.byKey(Key('outfit_gesperrt_${teil.id}')),
            findsNothing,
            reason: '${teil.label} ist mit Level 3 und 12 Sternen frei.',
          );
        }
        expect(
          symbol(Symbol.kleidung),
          findsNothing,
          reason: 'Das Kleiderbügel-Feld der Kopfzeile ist entfernt (Kriterium 12).',
        );
        expect(vorschau(tester), isEmpty);

        // Zauberhut tippen: „Ohne“ wird inaktiv, der Hut sitzt.
        await tester.tap(find.byKey(const Key('outfit_karte_hut')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('outfit_angelegt_hut')), findsOneWidget);
        expect(
          find.byKey(const Key('outfit_angelegt_ohne')),
          findsNothing,
          reason: 'Genau eine Auswahl ist aktiv.',
        );
        expect(vorschau(tester), {OutfitTeil.hut});

        // Kappe tippen: Sie ersetzt den Zauberhut – nie beide auf dem Kopf.
        await tester.tap(find.byKey(const Key('outfit_karte_kappe')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('outfit_angelegt_hut')),
          findsNothing,
          reason: 'Das vorherige Teil wird ausgezogen.',
        );
        expect(find.byKey(const Key('outfit_angelegt_kappe')), findsOneWidget);
        expect(vorschau(tester), {
          OutfitTeil.kappe,
        }, reason: 'Hut und Kappe überlagern sich nicht mehr.');
        expect((await GameState.laden(persistenz)).outfitAngelegt, {
          'kappe',
        }, reason: 'Der Tausch ist sofort gesichert (Anforderung 13).');

        // „Ohne“ tippen: alles auf dem Kopf kommt ab.
        await tester.tap(find.byKey(const Key('outfit_karte_ohne')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('outfit_angelegt_kappe')), findsNothing);
        expect(find.byKey(const Key('outfit_angelegt_ohne')), findsOneWidget);
        expect(vorschau(tester), isEmpty);
        expect((await GameState.laden(persistenz)).outfitAngelegt, isEmpty);

        // Der zweite Tipp auf das aktive Teil zieht es aus (wie bisher).
        await tester.tap(find.byKey(const Key('outfit_karte_brille')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(vorschau(tester), {OutfitTeil.brille});
        await tester.tap(find.byKey(const Key('outfit_karte_brille')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(vorschau(tester), isEmpty);
        expect(
          find.byKey(const Key('outfit_angelegt_ohne')),
          findsOneWidget,
          reason: 'Ohne Teil ist wieder „Ohne“ aktiv.',
        );
      },
    );

    testWidgets(
      'Ein gesperrtes Teil bleibt gesperrt und nimmt das getragene Teil nicht weg (Kriterium 10)',
      (tester) async {
        alsTablet(tester);
        final persistenz = InMemoryPersistence();
        await appStarten(tester, persistenz: persistenz, xp: 100); // Hut frei.
        await garderobeOeffnen(tester);
        await tester.tap(find.byKey(const Key('outfit_karte_hut')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(vorschau(tester), {OutfitTeil.hut});

        // Die Sternbrille ist gesperrt (12 Sterne): Kosmo erklärt, der Hut bleibt.
        await tester.tap(find.byKey(const Key('outfit_karte_brille')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.text(KosmoTexte.outfitGesperrt), findsOneWidget);
        expect(
          find.byKey(const Key('outfit_angelegt_hut')),
          findsOneWidget,
          reason: 'Der Tipp auf das gesperrte Teil ändert nichts am Hut.',
        );
        expect(vorschau(tester), {OutfitTeil.hut});
        expect((await GameState.laden(persistenz)).outfitAngelegt, {'hut'});
      },
    );

    testWidgets(
      'Alter Spielstand mit Hut, Kappe und Brille: beim Laden bleibt nur das zuletzt angezogene Teil (Kriterium 11)',
      (tester) async {
        alsTablet(tester);
        final persistenz = InMemoryPersistence();
        await persistenz.save({
          'version': 1,
          'character': const Character().toJson(),
          'xp': 200,
          'sterne': 12,
          'outfitAngelegt': <String>['hut', 'kappe', 'brille'],
          'alter': 7, // mit Alter startet die App direkt (AP2)
        });
        await tester.pumpWidget(
          MuenzRaketeApp(
            sound: FakeSoundService(),
            sprache: FakeSpeechService(),
            persistenz: persistenz,
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // Schon in der Spielwelt trägt die Figur nur die Brille …
        expect(
          tester
              .widget<CharacterView>(find.byKey(const Key('charakter_figur')))
              .outfits,
          {OutfitTeil.brille},
          reason: 'Das letzte der Liste ist das zuletzt angezogene Teil.',
        );
        // … und in der Garderobe ist genau diese Auswahl aktiv.
        await garderobeOeffnen(tester);
        expect(find.byKey(const Key('outfit_angelegt_brille')), findsOneWidget);
        expect(find.byKey(const Key('outfit_angelegt_hut')), findsNothing);
        expect(find.byKey(const Key('outfit_angelegt_kappe')), findsNothing);
        expect(find.byKey(const Key('outfit_angelegt_ohne')), findsNothing);
        expect(vorschau(tester), {OutfitTeil.brille});
        // Die Reduktion ist dauerhaft gesichert – nicht nur im Speicher.
        expect((await persistenz.load())!['outfitAngelegt'], ['brille']);
      },
    );
  });
}

/// Abkürzung für den 300-Zeichen-Text der Prüfhelfer.
const mehrzeiligerText = mehrzeiligerKosmoText;
/// Der gelegte Absatz des Blasentexts (für Zeilen und Auslassung).
RenderParagraph absatz(WidgetTester tester) =>
    tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byKey(const Key('companion_text')),
        matching: find.byType(RichText),
      ),
    );
/// Reservierte Kosmo-Fläche (Issue „Kosmo überlappt interaktive Elemente“,
/// AP1): Layoutwahl, Blasenhöhe, Rechteck-Helfer, Test-Hook und die
/// begrenzte Blase – die Logik hinter dem OrtRahmen.

void gruppeCompanionFlaeche() {
  group('companionLayoutFuer wählt die Variante aus den Maßen', () {
    test('Hochformat der Zielgeräte → Fußzeile', () {
      expect(
        companionLayoutFuer(breite: 768, hoehe: 1100),
        CompanionLayout.fusszeile,
        reason: '800×1280 dp hoch: Inhalt unter der Kopfzeile ist hoch.',
      );
      expect(
        companionLayoutFuer(breite: 1168, hoehe: 1650),
        CompanionLayout.fusszeile,
        reason: '1920×1200 px hoch (1200×1920 dp): Fußzeile.',
      );
    });

    test('Querformat der Zielgeräte ab 900 dp Breite → Seitenpalte', () {
      expect(
        companionLayoutFuer(breite: 1248, hoehe: 620),
        CompanionLayout.seitenpalte,
        reason: '1280×800 dp quer: Höhe knapp, Breite reicht.',
      );
      expect(
        companionLayoutFuer(breite: 900, hoehe: 500),
        CompanionLayout.seitenpalte,
        reason: 'Genau 900 dp breit zählen noch zur Palte.',
      );
    });

    test('Querformat unter 900 dp Breite bleibt Fußzeile', () {
      expect(
        companionLayoutFuer(breite: 899, hoehe: 600),
        CompanionLayout.fusszeile,
        reason: 'Zu schmal für eine 320-dp-Palte.',
      );
    });

    test(
      'Höhenstufen der Fußzeile: 600 voll, 400 kompakt, darunter minimal',
      () {
        expect(
          companionLayoutFuer(breite: 700, hoehe: 600),
          CompanionLayout.fusszeile,
          reason: 'Ab 600 dp Höhe passt die dreizeilige Blase.',
        );
        expect(
          companionLayoutFuer(breite: 700, hoehe: 599),
          CompanionLayout.fusszeileKompakt,
          reason: 'Unter 600 dp wird kompakt.',
        );
        expect(
          companionLayoutFuer(breite: 700, hoehe: 400),
          CompanionLayout.fusszeileKompakt,
          reason: 'Ab 400 dp noch kompakt.',
        );
        expect(
          companionLayoutFuer(breite: 700, hoehe: 399),
          CompanionLayout.fusszeileMinimal,
          reason: 'Unter 400 dp nur eine Zeile.',
        );
      },
    );
  });

  group('blasenHoeheFuer rechnet die Blasenhöhe nur aus dem Stil', () {
    test('maxLines × Zeilenhöhe plus zweimal Innenabstand', () {
      const stil = TextStyle(fontSize: 18, height: 1.4);
      expect(
        blasenHoeheFuer(stil, 3),
        closeTo(3 * 18 * 1.4 + 2 * companionBlasenInnenabstand, 0.001),
        reason: 'Beispiel aus dem Entwurf: 3 × 22,4 + 24 = 91,2 dp.',
      );
    });

    test('ohne height im Stil gilt das 1,2-Fache der Schriftgröße', () {
      expect(
        blasenHoeheFuer(const TextStyle(fontSize: 20), 1),
        closeTo(20 * 1.2 + 2 * companionBlasenInnenabstand, 0.001),
        reason: 'Fehlt die Zeilenhöhe, rechnet Flutter mit 1,2.',
      );
    });

    test('wächst mit maxLines, nie mit dem Text, und ist gecacht', () {
      final letzten = <double>[];
      for (var zeilen = 1; zeilen <= 5; zeilen++) {
        letzten.add(blasenHoeheFuer(kosmoBlasenStil, zeilen));
      }
      for (var i = 1; i < letzten.length; i++) {
        expect(
          letzten[i],
          greaterThan(letzten[i - 1]),
          reason: 'Mehr Zeilen bedeuten mehr Höhe (Zeile ${i + 1}).',
        );
      }
      expect(
        blasenHoeheFuer(kosmoBlasenStil, 3),
        blasenHoeheFuer(kosmoBlasenStil, 3),
        reason: ' Dieselbe Rechnung liefert dieselbe Höhe (gecacht).',
      );
    });

    test('die Fußzeilenhöhen passen zu Avatar und Blase', () {
      for (final layout in CompanionLayout.values.where(
        (l) => l != CompanionLayout.seitenpalte,
      )) {
        final hoehe = companionFusszeilenHoehe(layout);
        final avatar = companionAvatarGroesse[layout]!;
        final blase = blasenHoeheFuer(
          kosmoBlasenStil,
          companionMaxLines[layout]!,
        );
        expect(
          hoehe,
          closeTo(
            2 * companionFlaechenAbstand + (avatar > blase ? avatar : blase),
            0.001,
          ),
          reason: '$layout: Abstand, das Höhere aus Avatar/Blase, Abstand.',
        );
      }
      expect(
        companionFusszeilenHoehe(CompanionLayout.fusszeile),
        lessThan(130),
        reason:
            'Die Fußzeile kostet im Hochformat deutlich weniger als 130 dp.',
      );
    });
  });

  group('Rechteck-Helfer', () {
    const a = Rect.fromLTWH(0, 0, 100, 100);

    test('Kante an Kante ist keine Überlappung', () {
      expect(
        ueberlappenSichtbar(a, const Rect.fromLTWH(100, 0, 50, 50)),
        isFalse,
        reason: 'Berührung rechts zählt nicht.',
      );
      expect(
        ueberlappenSichtbar(a, const Rect.fromLTWH(0, 100, 50, 50)),
        isFalse,
        reason: 'Berührung unten zählt nicht.',
      );
    });

    test('Mehr als 0,5 dp in beide Richtungen ist eine Überlappung', () {
      expect(
        ueberlappenSichtbar(a, const Rect.fromLTWH(99, 99, 50, 50)),
        isTrue,
        reason: '1 dp Schnitt in beide Richtungen.',
      );
      expect(
        ueberlappenSichtbar(a, const Rect.fromLTWH(99.7, 0, 50, 50)),
        isFalse,
        reason: 'Nur 0,3 dp horizontal: Messrauschen.',
      );
    });

    test('liegtIn toleriert 0,5 dp', () {
      expect(
        liegtIn(const Rect.fromLTWH(-0.3, 0, 10, 10), a),
        isTrue,
        reason: '0,3 dp über dem Rand liegen in der Toleranz.',
      );
      expect(
        liegtIn(const Rect.fromLTWH(-1, 0, 10, 10), a),
        isFalse,
        reason: '1 dp außerhalb ist außerhalb.',
      );
    });
  });

  group('CompanionTextOverride zeigt nur die Anzeige anders', () {
    Widget baue(Widget kind) => MaterialApp(
      home: Scaffold(body: Center(child: kind)),
    );

    testWidgets('Der Override-Text erscheint, vorgelesen wird der Quelltext', (
      tester,
    ) async {
      final sprache = FakeSpeechService();
      await tester.pumpWidget(
        baue(
          mitKosmoText(
            Companion(text: 'Eigentlicher Hinweis', sprache: sprache),
            'Text nur für den Test',
          ),
        ),
      );
      await tester.pump();

      expect(
        find.text('Text nur für den Test'),
        findsOneWidget,
        reason: 'Die Blase zeigt den Override-Text.',
      );
      expect(
        find.text('Eigentlicher Hinweis'),
        findsNothing,
        reason: 'Der Quelltext steht nicht auf dem Bildschirm.',
      );
      expect(
        sprache.hatGesprochen('Eigentlicher Hinweis'),
        isTrue,
        reason: 'Vorgelesen wird der vollständige Quelltext (Entwurf 5).',
      );
      expect(
        sprache.hatGesprochen('Text nur für den Test'),
        isFalse,
        reason: 'Der Override ist nur Anzeige.',
      );
    });

    testWidgets('text: null ist inaktiv', (tester) async {
      await tester.pumpWidget(
        baue(
          const CompanionTextOverride(
            text: null,
            child: Companion(text: 'Eigener Text'),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.text('Eigener Text'),
        findsOneWidget,
        reason: 'Ohne Override-Text zeigt die Blase ihren eigenen Text.',
      );
    });

    testWidgets('KosmoTextSchalter wechselt den Text, ohne neu vorzulesen', (
      tester,
    ) async {
      final sprache = FakeSpeechService();
      await tester.pumpWidget(
        baue(
          KosmoTextSchalter(
            text: null,
            child: Companion(text: 'Eigener Text', sprache: sprache),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Eigener Text'), findsOneWidget);

      final schalter = KosmoTextSchalter.of(
        tester.element(find.byType(Companion)),
      );
      schalter.setzen(mehrzeiligerText);
      await tester.pump();

      expect(
        find.text('Eigener Text'),
        findsNothing,
        reason: 'Nach dem Umschalten zeigt die Blase den Test-Text.',
      );
      expect(
        find.textContaining('Hallo! Ich bin Kosmo'),
        findsOneWidget,
        reason: 'Der mehrzeilige Text steht in der Blase.',
      );
      expect(
        sprache.aufrufe.length,
        1,
        reason:
            'Nur der Quelltext wurde einmal vorgelesen – der Hook löst '
            'keine Sprachausgabe aus.',
      );
    });
  });

  group('Begrenzte Blase (Companion mit maxLines und blasenHoehe)', () {
    Widget zeile(Companion companion, {double breite = 768}) => MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: breite,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s16),
              child: companion,
            ),
          ),
        ),
      ),
    );

    testWidgets('Ein langer Text wird gekürzt, die Blase hält ihre Höhe', (
      tester,
    ) async {
      const hoehe = 3 * 18 * 1.3 + 24;
      Companion leiste(String text) => Companion(
        text: text,
        sprache: FakeSpeechService(),
        size: 84,
        maxLines: 3,
        blasenHoehe: blasenHoeheFuer(kosmoBlasenStil, 3),
        abstand: AppSpacing.s8,
      );

      await tester.pumpWidget(zeile(leiste('Kurz.')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      final kurz = tester.getRect(
        find.byKey(const Key('companion_sprechblase')),
      );
      expect(absatz(tester).didExceedMaxLines, isFalse);

      await tester.pumpWidget(zeile(leiste(mehrzeiligerText)));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      final lang = tester.getRect(
        find.byKey(const Key('companion_sprechblase')),
      );

      expect(
        absatz(tester).didExceedMaxLines,
        isTrue,
        reason: '300 Zeichen passen nicht in drei Zeilen – Auslassung.',
      );
      expect(
        lang.height,
        closeTo(hoehe, 0.01),
        reason: 'Die Blase hat genau die berechnete Höhe (3 Zeilen + 24).',
      );
      expect(
        kurz.height,
        closeTo(lang.height, 0.01),
        reason: 'Kurzer und langer Text geben dieselbe Höhe – nichts springt.',
      );
      expect(
        absatz(tester).size.height,
        lessThanOrEqualTo(hoehe - 20),
        reason: 'Der Text bleibt im Innenraum der Blase (20 dp Padding).',
      );
      expect(tester.takeException(), isNull, reason: 'Kein Overflow.');
    });

    testWidgets('Ohne maxLines verhält sich die Leiste wie bisher', (
      tester,
    ) async {
      await tester.pumpWidget(
        zeile(const Companion(text: KosmoTexte.sparabenteuerTippZuGross)),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        absatz(tester).didExceedMaxLines,
        isFalse,
        reason: 'Ohne Begrenzung wird nie gekürzt (AK13 der UI-Überholung).',
      );
      expect(
        tester.getRect(find.byKey(const Key('companion_sprechblase'))).height,
        greaterThanOrEqualTo(104 - 0.5),
        reason: 'Mindesthöhe bleibt die Figur (104 dp).',
      );
    });

    testWidgets('Vertikal steht die Blase unter Kosmo und füllt die Breite', (
      tester,
    ) async {
      await tester.pumpWidget(
        zeile(
          Companion(
            text: 'Hinweis',
            sprache: FakeSpeechService(),
            size: 84,
            maxLines: 4,
            blasenHoehe: blasenHoeheFuer(kosmoBlasenStil, 4),
            abstand: AppSpacing.s8,
            richtung: Axis.vertical,
          ),
          breite: 320,
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      // Nur die Kosmo-Figur – seit den eigenen Symbolen liegt auch das
      // Lautsprecher-Symbol als Bild in der Leiste.
      final figur = tester.getRect(
        find.descendant(
          of: find.byKey(const Key('companion')),
          matching: bildOhneSymbol(),
        ),
      );
      final blase = tester.getRect(
        find.byKey(const Key('companion_sprechblase')),
      );
      expect(
        blase.top,
        closeTo(figur.bottom + AppSpacing.s8, 0.5),
        reason: 'Die Blase beginnt 8 dp unter der Figur.',
      );
      expect(
        blase.left,
        closeTo(figur.left, 0.5),
        reason: 'Beide beginnen links bündig.',
      );
      expect(
        blase.width,
        closeTo(320 - 2 * AppSpacing.s16, 0.5),
        reason: 'Die Blase füllt die Breite der Palte.',
      );
    });
  });

  group('CompanionFlaeche hält Blase und Figur in ihrer Fläche', () {
    Widget flaeche(CompanionLayout layout, {String? text}) {
      final seitenpalte = layout == CompanionLayout.seitenpalte;
      return MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: seitenpalte ? companionPaltenBreite : 768,
              height: seitenpalte ? 600 : companionFusszeilenHoehe(layout),
              child: CompanionFlaeche(
                text: text ?? mehrzeiligerText,
                layout: layout,
              ),
            ),
          ),
        ),
      );
    }

    for (final layout in CompanionLayout.values) {
      testWidgets('$layout: mehrzeiliger Text bleibt in der Fläche', (
        tester,
      ) async {
        await tester.pumpWidget(flaeche(layout));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        final flaechenRect = tester.getRect(find.byType(CompanionFlaeche));
        final blase = tester.getRect(
          find.byKey(const Key('companion_sprechblase')),
        );
        final figur = tester.getRect(
          find.descendant(
            of: find.byKey(const Key('companion')),
            matching: bildOhneSymbol(),
          ),
        );
        expect(
          liegtIn(blase, flaechenRect),
          isTrue,
          reason:
              '$layout: Die Blase ($blase) liegt in der Fläche '
              '($flaechenRect).',
        );
        expect(
          liegtIn(figur, flaechenRect),
          isTrue,
          reason: '$layout: Die Figur liegt in der Fläche.',
        );
        expect(
          absatz(tester).didExceedMaxLines,
          isTrue,
          reason: '$layout: Der 300-Zeichen-Text wird gekürzt.',
        );
        expect(
          blase.height,
          closeTo(companionBlasenHoehe(layout), 0.01),
          reason: '$layout: Feste Blasenhöhe nach Zeilenlimit.',
        );
        expect(
          blase.height,
          greaterThanOrEqualTo(AppTouch.min),
          reason: '$layout: Die Blase ist der Vorlesen-Knopf – mindestens '
              '${AppTouch.min.toStringAsFixed(0)} dp hoch (AK3).',
        );
        expect(tester.takeException(), isNull, reason: 'Kein Overflow.');
      });
    }

    test('Die Blase ist in jeder Variante mindestens 48 dp hoch (AK3)', () {
      for (final layout in CompanionLayout.values) {
        expect(
          companionBlasenHoehe(layout),
          greaterThanOrEqualTo(AppTouch.min),
          reason: '$layout: Auch die einzeilige Minimal-Blase bleibt ein '
              'Touch-Ziel.',
        );
      }
      expect(
        companionBlasenHoehe(CompanionLayout.fusszeileMinimal),
        AppTouch.min,
        reason: 'Eine Zeile (23,4 dp + 24) liegt unter 48 dp – die Untergrenze '
            'greift.',
      );
    });

    testWidgets(
      'Mit flacher Bild-Demo in der Fußzeile füllt die Demo die Slot-Breite '
      'links, die Blase steht rechts daneben bis zum Rand',
      (tester) async {
        // Demo wie im Minispiel (Geldstadt, Sortieren): 222×76 dp.
        await tester.pumpWidget(demoZeile(const SizedBox(
          key: Key('demo'),
          width: 222,
          height: 76,
          child: Placeholder(),
        )));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        final flaeche = tester.getRect(find.byKey(const Key('flaeche')));
        final demo = tester.getRect(find.byKey(const Key('demo')));
        final blase = tester.getRect(
          find.byKey(const Key('companion_sprechblase')),
        );
        const layout = CompanionLayout.fusszeile;
        final slotHoehe =
            companionFusszeilenHoehe(layout) - 2 * companionFlaechenAbstand;
        expect(
          demo.width,
          closeTo(companionDemoBreite(layout), 0.5),
          reason: 'contain: Die flache Demo wird auf die Slot-Breite skaliert '
              '(nicht in ein Quadrat gestaucht).',
        );
        expect(
          demo.height,
          closeTo(76 * companionDemoBreite(layout) / 222, 0.5),
          reason: 'Das Seitenverhältnis der Demo bleibt.',
        );
        expect(
          demo.left,
          closeTo(flaeche.left, 0.5),
          reason: 'Die Demo steht links bündig in der Fußzeile.',
        );
        expect(
          demo.height,
          lessThanOrEqualTo(slotHoehe + 0.5),
          reason: 'Die Demo ragt nicht über den Slot hinaus.',
        );
        expect(
          blase.left,
          greaterThanOrEqualTo(demo.right + companionFlaechenAbstand - 0.5),
          reason: 'Mindestens 12 dp zwischen Demo und Blase '
              '(12-dp-Regel des Screen-Prüfers).',
        );
        expect(
          blase.right,
          closeTo(flaeche.right, 0.5),
          reason: 'Die Blase füllt die Breite bis zum rechten Rand.',
        );
        expect(
          ueberlappenSichtbar(demo, blase),
          isFalse,
          reason: 'Demo und Blase überlappen nicht.',
        );
      },
    );

    testWidgets(
      'Mit hoher Bild-Demo in der Fußzeile füllt die Demo die Slot-Höhe, '
      'Kosmo und Blase bleiben an ihrem Platz',
      (tester) async {
        // 100×60 dp: flacher als der Slot ist sie nicht – contain skaliert
        // sie auf die Slot-Höhe, Kosmo steht trotzdem am selben Platz.
        await tester.pumpWidget(demoZeile(const SizedBox(
          key: Key('demo'),
          width: 100,
          height: 60,
          child: Placeholder(),
        )));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        const layout = CompanionLayout.fusszeile;
        final flaeche = tester.getRect(find.byKey(const Key('flaeche')));
        final demo = tester.getRect(find.byKey(const Key('demo')));
        final figur = tester.getRect(
          find.descendant(
            of: find.byKey(const Key('companion')),
            // Kosmo ist das einzige Bild ohne Symbol (das Lautsprecher-Symbol
            // liegt seit den eigenen Symbolen ebenfalls als Image in der
            // Leiste).
            matching: bildOhneSymbol(),
          ),
        );
        final slotHoehe =
            companionFusszeilenHoehe(layout) - 2 * companionFlaechenAbstand;
        expect(demo.height, closeTo(slotHoehe, 0.5),
            reason: 'contain: skaliert auf die Slot-Höhe.');
        expect(demo.width, closeTo(100 * slotHoehe / 60, 0.5),
            reason: 'Seitenverhältnis bleibt.');
        expect(
          figur.left,
          closeTo(
            flaeche.left +
                companionDemoBreite(layout) +
                companionFlaechenAbstand,
            0.5,
          ),
          reason: 'Kosmo steht rechts vom festen Slot – unabhängig von der '
              'Demo-Größe bleibt die Blase an ihrem Platz.',
        );
      },
    );
  });
}

/// Fußzeile mit [demo] links in einer 768 dp breiten Zeile.
Widget demoZeile(Widget demo) => MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            key: const Key('flaeche'),
            width: 768,
            height: companionFusszeilenHoehe(CompanionLayout.fusszeile),
            child: CompanionFlaeche(
              text: mehrzeiligerText,
              layout: CompanionLayout.fusszeile,
              bildDemo: demo,
            ),
          ),
        ),
      ),
    );


/// Spielwelt-Übersicht und Ort-Screens (AP3, AK8–AK10).
///
/// Gespielter Ablauf wie für ein Kind: App öffnen → Charakter bestätigen →
/// Spielwelt mit den Ortskarten sehen → Ort antippen → im Ort mit dem
/// Haus-Button zurück in die Übersicht.
class _TestOrt extends Place {
  const _TestOrt(this.ortId);
  final String ortId;
  @override
  String get id => ortId;
  @override
  String get name => 'Spielplatz';
  @override
  Widget get pictogram => const SizedBox.shrink();
  @override
  Widget buildScreen(BuildContext context) => const SizedBox.shrink();
}

void gruppeWorldScreen() {
  late FakeSoundService sound;
  late InMemoryPersistence persistenz;

  setUp(() {
    sound = FakeSoundService();
    persistenz = InMemoryPersistence();
  });

  /// Startet die App und legt beim ersten Mal über den Start-Button einen
  /// Spielstand an – das Kind steht danach in der Spielwelt-Übersicht. Bei
  /// schon vorhandenem Spielstand startet die App direkt dort (Anf. 1).
  Future<void> weltOeffnen(WidgetTester tester) async {
    await tester.pumpWidget(
      MuenzRaketeApp(
        sound: sound,
        sprache: FakeSpeechService(),
        persistenz: persistenz,
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    if (find.byKey(const Key('start_button')).evaluate().isNotEmpty) {
      await tester.tap(find.byKey(const Key('start_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await alterBeantworten(tester, 7); // Altersabfrage (AP2)
    }
    expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
  }

  group('Spielwelt-Übersicht (AK8)', () {
    testWidgets('zeigt Ortskarten für Geldstadt, Einkaufsladen und Bank', (
      tester,
    ) async {
      await weltOeffnen(tester);

      for (final id in const ['geldstadt', 'einkaufsladen', 'bank']) {
        expect(
          find.byKey(Key('ort_karte_$id')),
          findsOneWidget,
          reason: 'Die Übersicht muss den Ort $id zeigen.',
        );
      }
      // Der eigene Charakter steht mit in der Welt.
      expect(find.byKey(const Key('charakter_figur')), findsOneWidget);
    });
  });

  group('Orte erreichen und zurück (AK9)', () {
    testWidgets(
      'jeder Ort ist per Touch erreichbar, der Haus-Button führt zurück',
      (tester) async {
        for (final id in const ['geldstadt', 'einkaufsladen', 'bank']) {
          await weltOeffnen(tester);
          await tester.tap(find.byKey(Key('ort_karte_$id')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));

          // Der Ort-Screen ist offen …
          expect(find.byKey(Key('ort_screen_$id')), findsOneWidget);
          expect(
            find.byKey(const Key('ort_karte_geldstadt')),
            findsNothing,
            reason: 'Die Übersicht ist verdeckt, solange der Ort offen ist.',
          );

          // … und der Haus-Button führt zurück in die Übersicht.
          await tester.tap(find.byKey(const Key('ort_zurueck_button')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(find.byKey(Key('ort_screen_$id')), findsNothing);
          expect(find.byKey(Key('ort_karte_$id')), findsOneWidget);
        }
      },
    );

    testWidgets('das Antippen einer Ortskarte löst einen Klick-Sound aus', (
      tester,
    ) async {
      await weltOeffnen(tester);
      await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(sound.hatGespielt(SoundEffekt.klick), isTrue);
    });
  });

  group('Bank mit großem Sparschwein (AK8)', () {
    testWidgets('zeigt Sparschwein und Sparziel-Anzeige', (tester) async {
      await weltOeffnen(tester);
      await tester.tap(find.byKey(const Key('ort_karte_bank')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(find.byKey(const Key('sparschwein')), findsOneWidget);
      expect(find.byKey(const Key('sparziel_anzeige')), findsOneWidget);
    });
  });

  group('Übersicht baut aus der Registry (AK10)', () {
    testWidgets(
      'ein zusätzlich registrierter Ort erscheint, ohne die Übersicht zu ändern',
      (tester) async {
        placeRegistry.registrieren(const _TestOrt('spielplatz'));
        addTearDown(placeRegistry.zuruecksetzen);

        await weltOeffnen(tester);

        expect(
          find.byKey(const Key('ort_karte_spielplatz')),
          findsOneWidget,
          reason:
              'Neue Orte dürfen nur angemeldet werden, die Übersicht '
              'selbst bleibt unverändert.',
        );
        expect(find.text('Spielplatz'), findsOneWidget);
      },
    );
  });

  group('Ort-Routen', () {
    testWidgets('eine bekannte Ort-ID öffnet den Ort-Screen', (tester) async {
      await weltOeffnen(tester);
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .pushNamed('/ort/bank');
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('ort_screen_bank')), findsOneWidget);
    });

    testWidgets('eine unbekannte Ort-ID landet in der Spielwelt', (
      tester,
    ) async {
      await weltOeffnen(tester);
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .pushNamed('/ort/gibtsnicht');
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
      expect(find.byKey(const Key('ort_zurueck_button')), findsNothing);
    });
  });

  // Issue „Eltern-Bereich mit Erwachsenen-Sperre, Ton-Schalter und Alter
  // fehlt“, AP1: Der Knopf oben rechts (`eltern_knopf`, „Für Eltern“) ersetzt
  // den bisherigen Alters-Knopf (`kosmo_knopf`) – rund, mindestens 48 dp, mit
  // dem Schloss-Symbol statt der Alters-Zahl – und öffnet die Sperre, nicht
  // mehr den Charakterbogen.
  group(
      'Knopf „Für Eltern“ oben rechts (Issue „Eltern-Bereich mit '
      'Erwachsenen-Sperre …“, AP1)', () {
    final knopf = find.byKey(const Key('eltern_knopf'));

    /// Das Symbol im Knopf – das Schloss.
    final symbol = find.descendant(of: knopf, matching: find.byType(SymbolBild));

    /// Startet die App mit einem Spielstand (Alter [alter]) – mit Alter steht
    /// das Kind in der Spielwelt.
    Future<void> appStarten(WidgetTester tester, {required int alter}) async {
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz);
      await stand.charakterErstellen(const Character(frisur: Frisur.locken));
      await stand.alterSetzen(alter);
      await tester.pumpWidget(
        MuenzRaketeApp(
          sound: FakeSoundService(),
          sprache: FakeSpeechService(),
          persistenz: persistenz,
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget,
          reason: 'Das Kind steht in der Spielwelt.');
    }

    /// Prüft den Knopf: vorhanden, antippbar, rund, mindestens
    /// [AppTouch.min], mit dem Schloss-Symbol – und der frühere Alters-Knopf
    /// (`kosmo_knopf`) ist weg.
    void pruefeKnopf(WidgetTester tester, {required String wo}) {
      expect(knopf, findsOneWidget,
          reason: '$wo: Der Knopf oben rechts trägt den Key eltern_knopf (AK1).');
      expect(knopf.hitTestable(), findsOneWidget,
          reason: '$wo: Der Knopf oben rechts ist antippbar (AK1).');
      expect(find.byKey(const Key('kosmo_knopf')), findsNothing,
          reason: '$wo: Der bisherige Alters-Knopf ist ersetzt (AK1).');
      final groesse = tester.getSize(knopf);
      expect(groesse.width, greaterThanOrEqualTo(AppTouch.min),
          reason: '$wo: Der Knopf ist mindestens ${AppTouch.min} dp breit (AK1).');
      expect(groesse.height, greaterThanOrEqualTo(AppTouch.min),
          reason: '$wo: Der Knopf ist mindestens ${AppTouch.min} dp hoch (AK1).');
      expect(groesse.width, closeTo(groesse.height, 0.5),
          reason: '$wo: Der Knopf ist rund – Breite und Höhe gleich (AK1).');

      // Rund: die Kreisfläche des Knopfs (wie beim BackCircleButton).
      final flaeche = find.descendant(
        of: knopf,
        matching: find.byType(DecoratedBox),
      );
      expect(flaeche, findsOneWidget,
          reason: '$wo: Der Knopf hat genau eine Kreisfläche.');
      final deko = tester.widget<DecoratedBox>(flaeche).decoration;
      expect(deko, isA<BoxDecoration>(),
          reason: '$wo: Die Fläche ist eine BoxDecoration mit Kreisform.');
      expect((deko as BoxDecoration).shape, BoxShape.circle,
          reason: '$wo: Die Fläche des Knopfs ist ein Kreis (AK1).');
      expect(deko.color, AppColors.karte,
          reason: '$wo: Die Kreisfläche hat die Farbe der runden Knöpfe.');

      // Das Schloss als Symbol; keine Zahl, kein Text.
      expect(symbol, findsOneWidget,
          reason: '$wo: Der Knopf zeigt genau ein Symbol (AK1).');
      expect(tester.widget<SymbolBild>(symbol).symbol, Symbol.schloss,
          reason: '$wo: Das Symbol ist das Schloss (AK1).');
      final knopfRect = tester.getRect(knopf);
      final symbolRect = tester.getRect(symbol);
      expect(
        knopfRect.contains(symbolRect.topLeft) &&
            knopfRect.contains(symbolRect.bottomRight),
        isTrue,
        reason: '$wo: Das Symbol ist vollständig im Knopf: '
            '$symbolRect in $knopfRect.',
      );
      expect(
        find.descendant(of: knopf, matching: find.byType(Text)),
        findsNothing,
        reason: '$wo: Der Knopf zeigt keine Alters-Zahl mehr (AK1).',
      );
    }

    for (final variante in pruefgroessen) {
      testWidgets(
          'Spielwelt: Der Knopf oben rechts ist rund, trägt den Key '
          'eltern_knopf mit dem Schloss statt der Alters-Zahl, mindestens '
          '48 dp; kosmo_knopf gibt es nicht mehr — ${variante.name} (AK1)',
          (tester) async {
            final waechter = LayoutWaechter();
            addTearDown(waechter.stoppen);
            alsAufloesung(tester, variante.groesse);
            await appStarten(tester, alter: 7);

            pruefeKnopf(tester, wo: 'Spielwelt (${variante.name})');

            // Für den Screenreader ist der Knopf ein Knopf mit Label
            // „Für Eltern“.
            final semantik = tester.ensureSemantics();
            final daten = tester.getSemantics(knopf).getSemanticsData();
            expect(daten.flagsCollection.isButton, isTrue,
                reason: 'Der Screenreader erkennt den Knopf als Knopf.');
            expect(daten.label, contains('Für Eltern'),
                reason: 'Der Semantik-Knoten des Knopfs nennt seinen Zweck.');
            semantik.dispose();
            waechter.pruefen();
          },
      );
    }

    testWidgets(
        'Spielwelt: Auch im kompakten Phone-Querformat trägt der Knopf das '
        'Schloss vollständig und bleibt antippbar — quer_844x390 (AK1)',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          setzePruefViewport(tester, phoneQuer844);
          await appStarten(tester, alter: 10);
          pruefeKnopf(tester, wo: 'Spielwelt (quer_844x390)');
          waechter.pruefen();
        },
    );

    testWidgets(
        'Spielwelt: Ein Tipp auf den Knopf „Für Eltern“ öffnet die Sperre '
        'mit Rechenaufgabe und Ziffernfeld – nicht den Charakterbogen (AK2)',
        (tester) async {
          alsAufloesung(tester, aufloesungNormal.groesse);
          await appStarten(tester, alter: 7);
          expect(find.byKey(const Key('alter_karte')), findsNothing,
              reason: 'Vorab: Kein Bogen offen.');

          await tester.tap(knopf);
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(find.byKey(const Key('sperre_screen')), findsOneWidget,
              reason: 'AK2: Der Knopf öffnet die Sperre.');
          expect(find.byKey(const Key('alter_karte')), findsNothing,
              reason: 'AK1: Der Charakterbogen des Kindes öffnet nicht mehr.');
          expect(find.byKey(const Key('charakterbogen_kopf')), findsNothing,
              reason: 'AK1: Das Alter lässt sich von der Spielwelt aus nicht '
                  'mehr ändern.');
          final aufgabe = tester
              .widget<Text>(find.byKey(const Key('sperre_aufgabe')))
              .data!;
          expect(RegExp(r'^\d{2} × \d{2}$').hasMatch(aufgabe), isTrue,
              reason: 'AK2: Die Sperre zeigt eine Aufgabe a × b ($aufgabe).');
          for (var z = 0; z <= 9; z++) {
            expect(find.byKey(Key('ziffer_$z')).hitTestable(), findsOneWidget,
                reason: 'AK2: Die Ziffer $z ist treffbar.');
          }
          expect(find.byKey(const Key('ziffernfeld_ok')), findsOneWidget,
              reason: 'AK2: „OK“ steht im Ziffernfeld.');
          expect(find.byKey(const Key('ziffernfeld_loeschen')), findsOneWidget,
              reason: 'AK2: „Löschen“ steht im Ziffernfeld.');
          expect(find.byKey(const Key('eltern_screen')), findsNothing,
              reason: 'AK2: Ohne Lösung ist die Eltern-Seite nicht offen.');
        },
    );

    testWidgets(
        'Spielwelt: Ohne gespeichertes Alter (Altstand) steht der Knopf '
        'ebenso und öffnet die Sperre',
        (tester) async {
          alsAufloesung(tester, aufloesungNormal.groesse);
          // Ein Altstand von vor der Altersabfrage (Spielstand mit Figur, aber
          // ohne Alter) wie in der Pflichtabfrage: Die App startet mit der
          // Abfrage; die Spielwelt wird wie über ihre Route betreten.
          final persistenz = InMemoryPersistence();
          final altstand = GameState(
            persistenz: persistenz,
            character: const Character(frisur: Frisur.locken),
          );
          await persistenz.speichern(
            () => {...altstand.toJson(), 'alter': null},
          );
          await tester.pumpWidget(
            MuenzRaketeApp(
              sound: FakeSoundService(),
              sprache: FakeSpeechService(),
              persistenz: persistenz,
            ),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(find.byKey(const Key('alters_abfrage_screen')), findsOneWidget,
              reason: 'Ohne Alter startet die App mit der Pflichtabfrage.');
          tester
              .state<NavigatorState>(find.byType(Navigator).first)
              .pushNamed(MrRoutes.welt);
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget,
              reason: 'Das Kind steht in der Spielwelt.');

          pruefeKnopf(tester, wo: 'Spielwelt ohne Alter');

          await tester.tap(knopf);
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(find.byKey(const Key('sperre_screen')), findsOneWidget,
              reason: 'Der Knopf öffnet auch ohne Alter die Sperre.');
          expect(find.byKey(const Key('alter_karte')), findsNothing,
              reason: 'Der Charakterbogen öffnet nicht mehr.');
        },
    );
  });
}


/// Alterspicker und Alters-Dialog (Issue „Sechs neue Welten …“, AP2a):
/// Das Alter wird per Antippen angegeben (6–10, ohne Tastatur) – fünf
/// große Zahlenknöpfe in einer Reihe; der Dialog fragt mit Kosmo und
/// Sprachausgabe, lässt sich ohne Wahl nicht wegklicken und bestätigt die
/// Wahl.
void gruppeAltersDialog() {
  group('Alterspicker (AP2, AK1 „per Antippen, ohne Tastatur“)', () {
    Map<String, Finder> knoepfe() => {
      for (final alter in wahlbareAlter)
        'Alter $alter': find.byKey(AltersPicker.schluessel(alter)),
    };

    for (final variante in pruefgroessen) {
      testWidgets(
        'Alterspicker zeigt fünf Zahlenknöpfe 6–10 in einer Reihe, jeder '
        'mindestens 72 dp, ohne Textfeld — ${variante.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          alsAufloesung(tester, variante.groesse);
          int? gewaehlt;

          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Center(
                  child: AltersPicker(onGewaehlt: (alter) => gewaehlt = alter),
                ),
              ),
            ),
          );

          expect(
            find.byType(TextField),
            findsNothing,
            reason: 'Das Alter wird angetippt, nicht getippt.',
          );
          final elemente = knoepfe();
          for (final eintrag in elemente.entries) {
            pruefeInteraktiv(
              tester,
              finder: eintrag.value,
              name: eintrag.key,
              minBreite: AltersPicker.knopfGroesse,
              minHoehe: AltersPicker.knopfGroesse,
            );
            expect(
              find.descendant(
                of: eintrag.value,
                matching: find.text(eintrag.key.substring('Alter '.length)),
              ),
              findsOneWidget,
              reason: '${eintrag.key} zeigt seine Zahl.',
            );
          }
          pruefeKeineUeberlappung(tester, interaktiv: elemente);

          // Eine Reihe: alle Knöpfe auf derselben Mittellinie.
          final mitte = globaleBox(tester, elemente['Alter 6']!).center.dy;
          for (final eintrag in elemente.entries) {
            expect(
              globaleBox(tester, eintrag.value).center.dy,
              closeTo(mitte, 0.5),
              reason: '${eintrag.key} steht in derselben Reihe.',
            );
          }
          waechter.pruefen();

          await tester.tap(elemente['Alter 7']!);
          expect(gewaehlt, 7, reason: 'Antippen meldet das Alter.');
        },
      );
    }
  });

  group('Alters-Dialog (AP2, AK1/AK2)', () {
    testWidgets(
      'Alters-Dialog fragt mit Kosmo und Sprachausgabe, lässt sich nicht '
      'wegklicken, bestätigt die Wahl und endet mit dem gewählten Alter',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, const Size(1280, 800));
        final sprache = FakeSpeechService();
        int? ergebnis;

        await tester.pumpWidget(
          ServiceScope(
            sprache: sprache,
            sound: FakeSoundService(),
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (context) => Center(
                    child: ElevatedButton(
                      key: const Key('oeffnen'),
                      onPressed: () async =>
                          ergebnis = await zeigeAltersDialog(context),
                      child: const Text('öffnen'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('oeffnen')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(find.byKey(const Key('alter_karte')), findsOneWidget);
        expect(
          find.text(KosmoTexte.alterFragen),
          findsOneWidget,
          reason: 'Kosmo fragt nach dem Alter.',
        );
        expect(
          sprache.hatGesprochen(KosmoTexte.alterFragen),
          isTrue,
          reason: 'Die Frage wird vorgelesen (ohne Lesen verständlich).',
        );
        expect(
          find.byKey(AltersDialog.weiterKnopf),
          findsNothing,
          reason: 'Ohne Wahl gibt es keinen Weiter-Knopf.',
        );
        expect(
          find.byKey(AltersDialog.schliessKnopf),
          findsNothing,
          reason: 'Die Pflichtabfrage zeigt keinen Schließen-Knopf (Issue '
              '„Alters-Dialog: ohne Auswahl nicht schließbar“).',
        );
        expect(find.byType(TextField), findsNothing);
        for (final alter in wahlbareAlter) {
          pruefeInteraktiv(
            tester,
            finder: find.byKey(AltersPicker.schluessel(alter)),
            name: 'Alter $alter',
            minBreite: AltersPicker.knopfGroesse,
            minHoehe: AltersPicker.knopfGroesse,
          );
        }

        // Wegklicken neben die Karte: bleibt.
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('alter_karte')),
          findsOneWidget,
          reason: 'Neben der Karte tippen schließt nichts.',
        );

        // Zurück-Taste: bleibt.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('alter_karte')),
          findsOneWidget,
          reason: 'Die Zurück-Taste schließt den Dialog nicht.',
        );

        await tester.tap(find.byKey(AltersPicker.schluessel(7)));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(AltersDialog.weiterKnopf),
          findsOneWidget,
          reason: 'Nach der Wahl erscheint „Los geht\'s!“.',
        );
        expect(
          find.text(KosmoTexte.alterBestaetigt(7)),
          findsOneWidget,
          reason: 'Kosmo bestätigt die Wahl.',
        );
        expect(
          sprache.hatGesprochen(KosmoTexte.alterBestaetigt(7)),
          isTrue,
          reason: 'Die Bestätigung wird vorgelesen.',
        );

        await tester.tap(find.byKey(AltersDialog.weiterKnopf));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('alter_karte')),
          findsNothing,
          reason: 'Der Dialog ist geschlossen.',
        );
        expect(ergebnis, 7, reason: 'Das gewählte Alter kommt zurück.');
        waechter.pruefen();
      },
    );
  });

  // Charakterbogen (Issue „Sechs neue Welten …“, AP3, R6, R10): derselbe
  // Alters-Dialog im Änder-Modus mit einem Kopf aus Figur und Alter – seit
  // dem Eltern-Bereich (AP1) ohne Knopf in der App, als Widget unverändert
  // und direkt geprüft. Harte Layout-Regeln auf
  // beiden Querformat-Zielauflösungen: jedes interaktive Element (fünf Zahlenknöpfe
  // 6–10, „Los geht's!“) sichtbar, treffbar, ≥ 48 dp (Knöpfe ≥ 72 dp), keine
  // Überlappungen, kein Overflow; Kopf, Kosmo und Picker liegen in der Karte.
  group('Charakterbogen (AP3, AK1 „per Antippen, ohne Tastatur“)', () {
    /// Startet die App mit Spielstand (Alter [alter]) – das Kind steht in
    /// der Spielwelt – und zeigt den Bogen direkt (seit dem Eltern-Bereich,
    /// AP1, führt kein Knopf der App mehr zu ihm).
    Future<void> bogenOeffnen(WidgetTester tester, {int alter = 7}) async {
      final persistenz = InMemoryPersistence();
      final vorlage = GameState(persistenz: persistenz);
      await vorlage.charakterErstellen(const Character(frisur: Frisur.locken));
      await vorlage.alterSetzen(alter);
      await tester.pumpWidget(
        MuenzRaketeApp(
          sound: FakeSoundService(),
          sprache: FakeSpeechService(),
          persistenz: persistenz,
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget,
          reason: 'Mit Alter startet die App in der Spielwelt.');
      await charakterbogenZeigen(tester);
    }

    /// Die interaktiven Elemente des Bogens nach der Wahl – seit Issue
    /// „Alters-Dialog: ohne Auswahl nicht schließbar“ auch der Schließen-Knopf.
    Map<String, Finder> interaktiv() => {
      'Schließen': find.byKey(AltersDialog.schliessKnopf),
      for (final alter in wahlbareAlter)
        'Alter $alter': find.byKey(AltersPicker.schluessel(alter)),
      'Los geht\'s!': find.byKey(AltersDialog.weiterKnopf),
    };

    for (final variante in pruefgroessen) {
      testWidgets(
        'Charakterbogen in allen Prüfgrößen bedienbar: Kopf, Kosmo und '
        'Picker in der Karte, Knöpfe ≥ 72 dp, „Los geht\'s!“ ≥ 48 dp, nichts '
        'überlappt, kein Overflow — ${variante.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          alsAufloesung(tester, variante.groesse);
          await bogenOeffnen(tester);

          final bild =
              Offset.zero & (variante.groesse);
          final karte = tester.getRect(find.byKey(const Key('alter_karte')));
          expect(
            bild.contains(karte.topLeft) && bild.contains(karte.bottomRight),
            isTrue,
            reason: 'Die Karte liegt vollständig im Bild (${variante.name}).',
          );
          // Kosmo der Karte (die Kosmo-Leiste der Spielwelt dahinter trägt
          // denselben Schlüssel).
          final karteFinder = find.byKey(const Key('alter_karte'));
          final inKarte = <String, Finder>{
            for (final key in const [
              'charakterbogen_kopf',
              'companion',
              'alters_picker',
            ])
              key: find.descendant(of: karteFinder, matching: find.byKey(Key(key))),
          };
          for (final (name, key) in const [
            ('Kopf', 'charakterbogen_kopf'),
            ('Kosmo-Leiste', 'companion'),
            ('Picker', 'alters_picker'),
          ]) {
            final rect = tester.getRect(inKarte[key]!);
            expect(
              karte.contains(rect.topLeft) && karte.contains(rect.bottomRight),
              isTrue,
              reason: '$name liegt in der Karte (${variante.name}): '
                  '$rect in $karte.',
            );
          }
          // Ohne Textfeld, keine Tastatur.
          expect(find.byType(TextField), findsNothing,
              reason: 'Das Alter wird angetippt, nicht getippt.');
          expect(find.byType(EditableText), findsNothing,
              reason: 'Kein Eingabefeld.');
          expect(tester.testTextInput.hasAnyClients, isFalse,
              reason: 'Keine Tastatur angemeldet.');
          // Kein Text im Fehlerstil (gelbe doppelte Unterstreichung): Jeder
          // Text der Karte hat einen Material-Vorfahren (die Karte liegt in
          // einer modalen Route ohne Scaffold) und keine Unterstreichung.
          for (final element in find
              .descendant(of: karteFinder, matching: find.byType(Text))
              .evaluate()) {
            final widget = element.widget as Text;
            expect(
              find.ancestor(
                of: find.byWidget(widget),
                matching: find.byType(Material),
              ),
              findsWidgets,
              reason: '„${widget.data}“ hat einen Material-Vorfahren.',
            );
            final ro = element.renderObject as RenderParagraph;
            final unterstrichen =
                ro.text.style?.decoration?.contains(TextDecoration.underline) ==
                    true;
            var spanUnterstrichen = false;
            ro.text.visitChildren((span) {
              final style = (span as TextSpan).style;
              if (style?.decoration?.contains(TextDecoration.underline) ==
                  true) {
                spanUnterstrichen = true;
              }
              return true;
            });
            expect(
              unterstrichen || spanUnterstrichen,
              isFalse,
              reason: '„${widget.data}“ ist nicht unterstrichen (Fehlerstil).',
            );
          }
          // Vor der Wahl: nur die fünf Zahlenknöpfe sind interaktiv.
          for (final eintrag in interaktiv().entries
              .where((e) => e.key.startsWith('Alter '))) {
            pruefeInteraktiv(
              tester,
              finder: eintrag.value,
              name: eintrag.key,
              minBreite: AltersPicker.knopfGroesse,
              minHoehe: AltersPicker.knopfGroesse,
            );
          }
          expect(find.byKey(AltersDialog.weiterKnopf), findsNothing,
              reason: 'Vor der Wahl gibt es keinen Weiter-Knopf.');

          // Nach der Wahl: alle interaktiven Elemente, nichts überlappt.
          await tester.tap(find.byKey(AltersPicker.schluessel(9)));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          final elemente = interaktiv();
          for (final eintrag in elemente.entries) {
            // Die fünf Zahlenknöpfe ≥ 72 dp; „Los geht's!“ und der
            // Schließen-Knopf ≥ 48 dp.
            final minimum = eintrag.key.startsWith('Alter ')
                ? AltersPicker.knopfGroesse
                : AppTouch.min;
            pruefeInteraktiv(
              tester,
              finder: eintrag.value,
              name: eintrag.key,
              minBreite: minimum,
              minHoehe: minimum,
            );
          }
          pruefeKeineUeberlappung(tester, interaktiv: elemente);
          // Der Kopf ist nicht interaktiv, darf aber keinen Knopf verdecken.
          final kopf = tester.getRect(find.byKey(const Key('charakterbogen_kopf')));
          for (final eintrag in elemente.entries) {
            expect(
              kopf.overlaps(globaleBox(tester, eintrag.value)),
              isFalse,
              reason: '${eintrag.key} liegt nicht unter dem Kopf.',
            );
          }
          waechter.pruefen();
        },
      );
    }
  });

  // Issue „Alters-Dialog: ohne Auswahl nicht schließbar“, AP1: Der über den
  // Kosmo-Knopf geöffnete Charakterbogen lässt sich ohne Wahl auf drei Wegen
  // schließen – Schließen-Knopf (Key `alter_schliessen`), Zurück-Geste und
  // Tipp neben die Karte –, ohne dass sich das Alter ändert. Die Pflichtabfrage
  // ohne gespeichertes Alter (`alters_abfrage_screen.dart`, unverändert)
  // zeigt keinen Schließen-Knopf und schließt auf keinem der Wege.
  group(
      'Charakterbogen schließbar (Issue „Alters-Dialog: ohne Auswahl nicht '
      'schließbar“)', () {
    /// Startet die App mit Spielstand (Alter [alter]) – das Kind steht in der
    /// Spielwelt – und zeigt den Bogen direkt (seit dem Eltern-Bereich, AP1,
    /// führt kein Knopf der App mehr zu ihm); liefert den
    /// Spielstand und die Persistenz für die Altersprüfung.
    Future<(GameState, InMemoryPersistence)> bogenOeffnen(
      WidgetTester tester, {
      int alter = 7,
    }) async {
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz);
      await stand.charakterErstellen(const Character(frisur: Frisur.locken));
      await stand.alterSetzen(alter);
      await tester.pumpWidget(
        MuenzRaketeApp(
          sound: FakeSoundService(),
          sprache: FakeSpeechService(),
          persistenz: persistenz,
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget,
          reason: 'Mit Alter startet die App in der Spielwelt.');
      await charakterbogenZeigen(tester);
      expect(find.byKey(AltersDialog.schliessKnopf), findsOneWidget,
          reason: 'Der Bogen zeigt den Schließen-Knopf.');
      return (stand, persistenz);
    }

    /// Prüft, dass der Bogen zu ist, die Spielwelt wieder bedienbar ist und
    /// das Alter [alter] unverändert ist – im Spielstand und in der Datei.
    Future<void> pruefeGeschlossen(
      WidgetTester tester,
      (GameState, InMemoryPersistence) app,
      int alter, {
      required String wo,
    }) async {
      final (stand, persistenz) = app;
      expect(find.byKey(const Key('alter_karte')), findsNothing,
          reason: '$wo: Der Bogen ist geschlossen.');
      expect(find.byKey(AltersDialog.schliessKnopf), findsNothing,
          reason: '$wo: Der Schließen-Knopf ist mit dem Bogen weg.');
      expect(find.byKey(const Key('welt_zurueck_button')).hitTestable(),
          findsOneWidget,
          reason: '$wo: Das Kind steht wieder in der bedienbaren Spielwelt.');
      expect(stand.alter, alter,
          reason: '$wo: Das Alter im Spielstand ist unverändert.');
      expect((await persistenz.load())?['alter'], alter,
          reason: '$wo: Auch in der Datei ist das Alter unverändert.');
    }

    testWidgets(
      'Charakterbogen: Der Schließen-Knopf (alter_schliessen, „Schließen“) '
      'steht oben links in der Karte, ist ≥ 48 dp treffbar und schließt den '
      'Bogen – das Alter bleibt (AK1)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, aufloesungNormal.groesse);
        final app = await bogenOeffnen(tester);

        final knopf = find.byKey(AltersDialog.schliessKnopf);
        final button = tester.widget<BackCircleButton>(knopf);
        expect(button.symbol, Symbol.pfeilLinks,
            reason: 'Der Knopf zeigt den Pfeil nach links.');
        expect(button.semantischesLabel, AltersDialog.schliessLabel,
            reason: 'Das Label lautet „Schließen“ (auch für den Screenreader).');
        expect(
          find.descendant(
            of: find.byKey(const Key('alter_karte')),
            matching: knopf,
          ),
          findsOneWidget,
          reason: 'Der Schließen-Knopf hängt in der Karte.',
        );
        // Eigene Zeile oben in der Karte, linksbündig (Entwurf, Abschnitt 5):
        // über dem Kopf, am linken Innenrand der Karte.
        final karte = tester.getRect(find.byKey(const Key('alter_karte')));
        final rect = tester.getRect(knopf);
        expect(karte.contains(rect.topLeft) && karte.contains(rect.bottomRight),
            isTrue, reason: 'Der Schließen-Knopf liegt in der Karte: $rect.');
        final kopf = tester.getRect(
          find.byKey(const Key('charakterbogen_kopf')),
        );
        expect(rect.bottom <= kopf.top, isTrue,
            reason: 'Der Schließen-Knopf steht über dem Kopf: $rect, $kopf.');
        expect(rect.left, closeTo(karte.left + AppSpacing.s24, 0.5),
            reason: 'Der Knopf sitzt linksbündig am Innenrand der Karte.');
        pruefeInteraktiv(tester, finder: knopf, name: 'Schließen');
        pruefeKeineUeberlappung(tester, interaktiv: {
          'Schließen': knopf,
          for (final alter in wahlbareAlter)
            'Alter $alter': find.byKey(
              AltersPicker.huellenSchluessel(
                alter,
                Charakterbogen.schluesselPraefix,
              ),
            ),
        });
        waechter.pruefen();

        await tester.tap(knopf);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        await pruefeGeschlossen(tester, app, 7, wo: 'Schließen per Knopf');
      },
    );

    testWidgets(
      'Charakterbogen: Die Zurück-Geste (handlePopRoute) schließt den Bogen – '
      'das Alter bleibt (AK2)',
      (tester) async {
        alsAufloesung(tester, aufloesungNormal.groesse);
        final app = await bogenOeffnen(tester);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        await pruefeGeschlossen(tester, app, 7, wo: 'Schließen per Zurück');
      },
    );

    testWidgets(
      'Charakterbogen: Ein Tipp neben die Karte schließt den Bogen – das Alter '
      'bleibt (AK3)',
      (tester) async {
        alsAufloesung(tester, aufloesungNormal.groesse);
        final app = await bogenOeffnen(tester);

        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        await pruefeGeschlossen(tester, app, 7, wo: 'Schließen per Rand-Tipp');
      },
    );

    testWidgets(
      'Pflichtabfrage ohne gespeichertes Alter: kein Schließen-Knopf, weder '
      'Zurück-Geste noch Tipp daneben schließt sie (AK4)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, aufloesungNormal.groesse);
        // Ein Altstand von vor der Altersabfrage: Spielstand mit Figur, aber
        // ohne Alter – die App startet mit der Pflichtabfrage.
        final persistenz = InMemoryPersistence();
        final altstand = GameState(
          persistenz: persistenz,
          character: const Character(frisur: Frisur.locken),
        );
        await persistenz.speichern(
          () => {...altstand.toJson(), 'alter': null},
        );
        await tester.pumpWidget(
          MuenzRaketeApp(
            sound: FakeSoundService(),
            sprache: FakeSpeechService(),
            persistenz: persistenz,
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        final karte = find.byKey(const Key('alter_karte'));
        expect(find.byKey(const Key('alters_abfrage_screen')), findsOneWidget,
            reason: 'Ohne Alter startet die App mit der Pflichtabfrage.');
        expect(karte, findsOneWidget, reason: 'Die Alters-Karte steht.');
        expect(find.byKey(AltersDialog.schliessKnopf), findsNothing,
            reason: 'AK4: Die Pflichtabfrage zeigt keinen Schließen-Knopf.');

        // Zurück-Geste: bleibt.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(karte, findsOneWidget,
            reason: 'AK4: Die Zurück-Geste schließt die Pflichtabfrage nicht.');

        // Tipp neben die Karte: bleibt.
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(karte, findsOneWidget,
            reason: 'AK4: Ein Tipp neben die Karte schließt die Pflichtabfrage '
                'nicht.');
        expect(find.byKey(const Key('welt_zurueck_button')), findsNothing,
            reason: 'Vor der Wahl steht die Spielwelt nicht.');
        expect((await persistenz.load())?['alter'], isNull,
            reason: 'Ohne Wahl ist kein Alter gespeichert.');
        waechter.pruefen();
      },
    );
  });

  // Issue „Alters-Dialog im Querformat“, AP1: Im Querformat ragten die
  // Zahlenknöpfe unter der Karte. Jetzt hat die Karte eine Mindesthöhe statt
  // einer festen, der Inhalt sitzt mittig, die Karte selbst ist mittig, und
  // bei knapper Höhe weichen zuerst die Abstände, dann Innenabstand (24 → 16)
  // und Kosmo-Figur – nie die Schriften. Geprüft in den drei Größen des
  // Akzeptanzkriteriums 1 (1280×800 und 2576×1189 quer, 800×1280 hoch) und
  // zusätzlich auf der kleinsten Phone-Quer-Größe mit Safe Area (Erkenntnis
  // „layout-overflow-bei-maximalinhalt“).
  group('Alters-Dialog im Querformat (Issue „Alters-Dialog im Querformat“, AP1)', () {
    /// Öffnet den Alters-Dialog modal (wie der Start-Screen) und liefert die
    /// gewählten Alter.
    Future<List<int>> dialogOeffnen(WidgetTester tester) async {
      final gewaehlt = <int>[];
      await tester.pumpWidget(
        ServiceScope(
          sprache: FakeSpeechService(),
          sound: FakeSoundService(),
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: ElevatedButton(
                    key: const Key('oeffnen'),
                    onPressed: () => zeigeAltersDialog(
                      context,
                      onGewaehlt: gewaehlt.add,
                    ),
                    child: const Text('öffnen'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('oeffnen')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      return gewaehlt;
    }

    /// Öffnet die App mit Alter 7 in der Spielwelt und den Charakterbogen
    /// direkt (seit dem Eltern-Bereich, AP1, führt kein Knopf der App mehr zu
    /// ihm); liefert den Spielstand.
    Future<GameState> bogenOeffnen(WidgetTester tester) async {
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz);
      await stand.charakterErstellen(const Character(frisur: Frisur.locken));
      await stand.alterSetzen(7);
      await tester.pumpWidget(
        MuenzRaketeApp(
          sound: FakeSoundService(),
          sprache: FakeSpeechService(),
          persistenz: persistenz,
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await charakterbogenZeigen(tester);
      return stand;
    }

    /// Prüft Akzeptanzkriterium 1–3 für die offene Ansicht: alle fünf
    /// Knöpfe (`alters_knopf_6` … `10`, mit [praefix]) liegen vollständig in
    /// der Karte, die Karte ist vertikal mittig, nichts überlappt oder
    /// überläuft, und die Schriften sind unverändert (Kosmo-Text 18, Knopf-
    /// Zahl 28).
    void pruefeKarte(
      WidgetTester tester,
      Size bild,
      String praefix, {
      required String wo,
    }) {
      final karte = tester.getRect(find.byKey(AltersDialog.kartenSchluessel(praefix)));
      expect(
        tester.getRect(find.byKey(const Key('alter_karte'))),
        karte,
        reason: '$wo: Die Karten-Hülle hat dieselbe Fläche wie die Karte.',
      );
      final karteInhalt = find.byKey(const Key('alter_karte'));
      for (final alter in wahlbareAlter) {
        final knopf = find.byKey(AltersPicker.huellenSchluessel(alter, praefix));
        expect(knopf, findsOneWidget,
            reason: '$wo: Knopf $alter hat den Schlüssel '
                '${AltersPicker.huellenSchluessel(alter, praefix)}.');
        final rect = tester.getRect(knopf);
        expect(
          rect.left >= karte.left &&
              rect.right <= karte.right &&
              rect.top >= karte.top &&
              rect.bottom <= karte.bottom,
          isTrue,
          reason: '$wo (AK1): Knopf $alter liegt vollständig in der Karte: '
              '$rect in $karte.',
        );
        expect(knopf.hitTestable(), findsOneWidget,
            reason: '$wo (AK4): Knopf $alter ist treffbar.');
        expect(
          find.descendant(of: karteInhalt, matching: knopf),
          findsOneWidget,
          reason: '$wo: Knopf $alter hängt in der Karte.',
        );
      }
      // Vertikal mittig innerhalb der Safe Area: gleicher Freiraum oben und
      // unten (Toleranz 1 dp).
      final dpr = tester.view.devicePixelRatio;
      final oben = karte.top - tester.view.padding.top / dpr;
      final unten =
          bild.height - tester.view.padding.bottom / dpr - karte.bottom;
      expect((oben - unten).abs(), lessThanOrEqualTo(1.0),
          reason: '$wo (AK2): Die Karte ist vertikal mittig '
              '(oben $oben, unten $unten).');
      // Kopf, Kosmo und Picker liegen in der Karte – im Charakterbogen auch
      // der Schließen-Knopf (Issue „Alters-Dialog: ohne Auswahl nicht
      // schließbar“), in jeder Anordnung.
      for (final schlussel in [
        'companion',
        'alters_picker',
        if (praefix == Charakterbogen.schluesselPraefix) 'charakterbogen_kopf',
        if (praefix == Charakterbogen.schluesselPraefix)
          'alter_schliessen',
      ]) {
        final rect = tester.getRect(
          find.descendant(
            of: karteInhalt,
            matching: find.byKey(Key(schlussel)),
          ),
        );
        expect(
          karte.contains(rect.topLeft) && karte.contains(rect.bottomRight),
          isTrue,
          reason: '$wo (AK2): „$schlussel“ liegt in der Karte: $rect in $karte.',
        );
      }
      // Schriften unverändert (AK3): Kosmo-Text 18, Knopf-Zahl 28.
      final kosmoText = tester.widget<Text>(
        find.descendant(
          of: find.byKey(AltersDialog.kosmoSchluessel(praefix)),
          matching: find.byType(Text),
        ),
      );
      expect(kosmoText.style?.fontSize, AppText.fliessFett.fontSize,
          reason: '$wo (AK3): Der Kosmo-Text behält seine Schriftgröße.');
      for (final alter in wahlbareAlter) {
        final zahl = tester.widget<Text>(
          find.descendant(
            of: find.byKey(AltersPicker.schluessel(alter)),
            matching: find.text('$alter'),
          ),
        );
        expect(zahl.style?.fontSize, AppText.titel.fontSize,
            reason: '$wo (AK3): Die große Zahl $alter behält ihre Schriftgröße.');
      }
    }

    for (final (bild, insets) in const [
      (Size(1280, 800), EdgeInsets.zero),
      (Size(2576, 1189), EdgeInsets.zero),
      (Size(800, 1280), EdgeInsets.zero),
      (Size(736, 414), EdgeInsets.fromLTRB(47, 24, 47, 34)),
    ]) {
      final name = '${bild.width.toInt()}×${bild.height.toInt()}';
      for (final bogen in [false, true]) {
        final ansicht = bogen ? 'Charakterbogen' : 'Alters-Dialog';
        final praefix = bogen ? Charakterbogen.schluesselPraefix : '';
        testWidgets(
          '$ansicht in $name: alle fünf Knöpfe liegen in der mittigen Karte, '
          'nichts überläuft, Schriften unverändert (AK1–AK3)',
          (tester) async {
            final waechter = LayoutWaechter();
            addTearDown(waechter.stoppen);
            setzePruefViewport(
              tester,
              Pruefgroesse(name: 'pruef', groesse: bild, insets: insets),
            );
            if (bogen) {
              await bogenOeffnen(tester);
            } else {
              await dialogOeffnen(tester);
            }
            expect(find.byKey(AltersDialog.kartenSchluessel(praefix)),
                findsOneWidget,
                reason: '$ansicht in $name: Die Karte ist offen.');
            expect(find.byKey(AltersDialog.kosmoSchluessel(praefix)),
                findsOneWidget,
                reason: '$ansicht in $name: Die Kosmo-Leiste trägt ihren '
                    'Testschlüssel.');
            pruefeKarte(tester, bild, praefix, wo: '$ansicht in $name');
            if (bogen) {
              // Die große Zahl des Kopfes behält ihre Schriftgröße (AK3).
              final zahl = tester.widget<Text>(
                find.descendant(
                  of: find.byKey(CharakterKopf.grosseZahlHuelle),
                  matching: find.byType(Text),
                ),
              );
              expect(zahl.style?.fontSize, AppText.display.fontSize,
                  reason: 'Charakterbogen in $name (AK3): Die große Zahl '
                      'behält ihre Schriftgröße.');
            }
            waechter.pruefen();
          },
        );
      }
    }

    testWidgets(
      'Alters-Dialog im Querformat: Ein Tipp auf den Knopf 10 setzt das Alter '
      'auf 10 (AK4)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, const Size(1280, 800));
        final gewaehlt = await dialogOeffnen(tester);

        await tester.tap(find.byKey(AltersPicker.huellenSchluessel(10)));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(gewaehlt, [10],
            reason: 'AK4: Der Tipp auf Knopf 10 meldet das Alter 10.');
        expect(find.byKey(AltersDialog.weiterKnopf), findsOneWidget,
            reason: 'Nach der Wahl erscheint „Los geht\'s!“.');
        // Auch mit „Los geht\'s!“ bleibt alles in der Karte.
        final karte = tester.getRect(find.byKey(AltersDialog.kartenSchluessel()));
        for (final alter in wahlbareAlter) {
          final rect = tester.getRect(
            find.byKey(AltersPicker.huellenSchluessel(alter)),
          );
          expect(
            karte.contains(rect.topLeft) && karte.contains(rect.bottomRight),
            isTrue,
            reason: 'AK1: Knopf $alter liegt auch nach der Wahl in der Karte.',
          );
        }
        final weiter = tester.getRect(find.byKey(AltersDialog.weiterKnopf));
        expect(
          karte.contains(weiter.topLeft) && karte.contains(weiter.bottomRight),
          isTrue,
          reason: 'AK2: „Los geht\'s!“ liegt in der Karte: $weiter in $karte.',
        );
        waechter.pruefen();
      },
    );

    testWidgets(
      'Charakterbogen im Querformat: Ein Tipp auf den Knopf 10 speichert das '
      'Alter 10 (AK4)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        setzePruefViewport(tester, querKlein);
        await bogenOeffnen(tester);

        await tester.tap(
          find.byKey(
            AltersPicker.huellenSchluessel(
              10,
              Charakterbogen.schluesselPraefix,
            ),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // Der Spielstand der App (geladen aus der Persistenz) trägt das Alter.
        final stand = tester.widget<Charakterbogen>(
          find.byType(Charakterbogen),
        ).stand;
        expect(stand.alter, 10,
            reason: 'AK4: Der Tipp auf Knopf 10 setzt das Alter auf 10.');
        expect(
          tester.widget<Text>(find.byKey(CharakterKopf.alterZahl)).data,
          '10',
          reason: 'Die große Zahl im Kopf folgt dem Tipp.',
        );
        waechter.pruefen();
      },
    );

    // Erkenntnis „layout-overflow-bei-maximalinhalt“: der volle Zustand der
    // Karte – nach der Wahl kommt „Los geht's!“ dazu – auf den drei
    // Phone-Quer-Größen mit Safe Area, der kleinsten Höhe des Projekts. Dort
    // schaltet die Karte auf die engen Abstände um (Innenabstand 16, kompakte
    // Kosmo-Leiste, Kopf neben Kosmo); Knöpfe, „Los geht's!“ und die Schriften
    // bleiben unverändert, alles liegt in der mittigen Karte, nichts
    // überlappt oder überläuft.
    for (final groesse in phoneQuerGroessen) {
      for (final bogen in [false, true]) {
        final ansicht = bogen ? 'Charakterbogen' : 'Alters-Dialog';
        final praefix = bogen ? Charakterbogen.schluesselPraefix : '';
        testWidgets(
          '$ansicht mit „Los geht\'s!“ in ${groesse.name} (Safe Area): alle '
          'fünf Knöpfe und der Weiter-Knopf liegen in der mittigen Karte, '
          'nichts überlappt oder überläuft, Schriften unverändert (AK1–AK3)',
          (tester) async {
            final waechter = LayoutWaechter();
            addTearDown(waechter.stoppen);
            setzePruefViewport(tester, groesse);
            if (bogen) {
              await bogenOeffnen(tester);
            } else {
              await dialogOeffnen(tester);
            }
            final wo = '$ansicht mit „Los geht\'s!“ in ${groesse.name}';

            await tester.tap(
              find.byKey(AltersPicker.huellenSchluessel(10, praefix)),
            );
            await tester.pumpAndSettle(const Duration(milliseconds: 400));

            final weiter = find.byKey(AltersDialog.weiterKnopf);
            expect(weiter, findsOneWidget,
                reason: '$wo: Nach der Wahl erscheint „Los geht\'s!“.');
            pruefeKarte(tester, groesse.groesse, praefix, wo: wo);
            // „Los geht's!“ liegt in der Karte, ist treffbar und groß genug.
            final karte = tester.getRect(
              find.byKey(AltersDialog.kartenSchluessel(praefix)),
            );
            final weiterRect = tester.getRect(weiter);
            expect(
              karte.contains(weiterRect.topLeft) &&
                  karte.contains(weiterRect.bottomRight),
              isTrue,
              reason: '$wo (AK1): „Los geht\'s!“ liegt in der Karte: '
                  '$weiterRect in $karte.',
            );
            expect(weiter.hitTestable(), findsOneWidget,
                reason: '$wo (AK4): „Los geht\'s!“ ist treffbar.');
            pruefeInteraktiv(
              tester,
              finder: weiter,
              name: 'Los geht\'s!',
              minBreite: AppTouch.min,
              minHoehe: AppTouch.min,
            );
            // Nichts überlappt: die fünf Knöpfe, „Los geht's!“ und – im
            // Charakterbogen – der Schließen-Knopf, der hier in der kompakten
            // Reihe neben Kopf und Kosmo steht.
            final schliessen = find.byKey(AltersDialog.schliessKnopf);
            if (bogen) {
              final rect = tester.getRect(schliessen);
              expect(
                karte.contains(rect.topLeft) && karte.contains(rect.bottomRight),
                isTrue,
                reason: '$wo: Der Schließen-Knopf liegt in der Karte: '
                    '$rect in $karte.',
              );
              pruefeInteraktiv(
                tester,
                finder: schliessen,
                name: 'Schließen',
              );
            }
            pruefeKeineUeberlappung(tester, interaktiv: {
              for (final alter in wahlbareAlter)
                'Alter $alter': find.byKey(
                  AltersPicker.huellenSchluessel(alter, praefix),
                ),
              'Los geht\'s!': weiter,
              if (bogen) 'Schließen': schliessen,
            });
            waechter.pruefen();
          },
        );
      }
    }
  });
}

// Zieh-Objekt der Minispiele: Ein Geldstück reagiert nur auf einen Finger
// zugleich (Issue „Spielstand sicher speichern, Fehlerberichte schlanker,
// Tests schneller“, AP5 – Eine Münze nur mit einem Finger ziehen, AK10).
//
// Mit zwei Fingern auf demselben Stück starteten früher zwei Zieh-Avatare;
// löste das Kind beide über der Kasse, zählte die Zahlung doppelt (2 € als
// 4 € bezahlt). Jetzt entsteht höchstens ein Avatar und das Ziel bekommt
// genau eine Übergabe – egal, wann der zweite Finger aufsetzt oder
// verschwindet –, und danach lässt sich das Stück ganz normal weiterziehen.

/// Seite mit einem Zieh-Objekt (2 €) über einem Drop-Ziel, das jede
/// Übergabe in [angenommen] schreibt. Mit [entfernen] verschwindet das Stück
/// nach der Übergabe aus dem Baum – wie die Kasse die bezahlte Münze aus dem
/// Beutel nimmt.
class _ZiehSeite extends StatefulWidget {
  const _ZiehSeite({required this.angenommen, this.entfernen = false});

  final List<int> angenommen;
  final bool entfernen;

  @override
  State<_ZiehSeite> createState() => _ZiehSeiteState();
}

class _ZiehSeiteState extends State<_ZiehSeite> {
  static const stueckKey = Key('stueck');
  static const zugKey = Key('zug');
  static const zielKey = Key('ziel');

  /// Das ruhende Stück (treffbar, 120×120 dp) und sein Zieh-Abbild.
  static const stueck = ColoredBox(
    color: AppColors.karte,
    child: SizedBox.expand(),
  );
  static const zug = ColoredBox(
    key: zugKey,
    color: AppColors.gold,
    child: SizedBox.expand(),
  );

  bool _da = true;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            const SizedBox(height: 40),
            Center(
              child: SizedBox(
                width: 120,
                height: 120,
                child: _da
                    ? GameDragItem<int>(
                        key: stueckKey,
                        daten: 200,
                        label: '2 Euro ziehen',
                        kind: stueck,
                        zug: const SizedBox(
                          width: 120,
                          height: 120,
                          child: zug,
                        ),
                      )
                    : const SizedBox.expand(),
              ),
            ),
            const Spacer(),
            Center(
              child: DragTarget<int>(
                key: zielKey,
                onWillAcceptWithDetails: (details) => true,
                onAcceptWithDetails: (details) {
                  widget.angenommen.add(details.data);
                  if (widget.entfernen) setState(() => _da = false);
                },
                builder: (context, kandidat, abgelehnt) =>
                    const SizedBox(width: 240, height: 240),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

void gruppeZiehObjektEinFinger() {
  final stueck = find.byKey(_ZiehSeiteState.stueckKey);
  final zug = find.byKey(_ZiehSeiteState.zugKey);
  final ziel = find.byKey(_ZiehSeiteState.zielKey);

  /// Ein Finger wandert wie ein echter: erst ein kleiner Schritt über die
  /// Erkennungsschwelle (der Zug beginnt), dann bis nach [nach].
  Future<void> zieheNach(TestGesture finger, Offset nach) async {
    await finger.moveBy(const Offset(24, 24));
    await finger.moveTo(nach);
  }

  /// Setzt zwei Finger in der Mitte des Stücks auf: beide, bevor irgendeiner
  /// zieht, oder – mit [zweiterWaehrendDesZugs] – der zweite, während der
  /// erste schon bis zum Ziel zieht.
  Future<(TestGesture, TestGesture)> fingerAufsetzen(
    WidgetTester tester, {
    bool zweiterWaehrendDesZugs = false,
  }) async {
    final von = tester.getCenter(stueck);
    final finger1 = await tester.startGesture(von, pointer: 1);
    if (zweiterWaehrendDesZugs) {
      await zieheNach(finger1, tester.getCenter(ziel));
      await tester.pump();
    }
    final finger2 = await tester.startGesture(von, pointer: 2);
    return (finger1, finger2);
  }

  testWidgets(
      'Setzen beide Finger vor dem Ziehen auf, entsteht ein Avatar und genau eine Übergabe (AK10)',
      (tester) async {
    final angenommen = <int>[];
    await tester.pumpWidget(_ZiehSeite(angenommen: angenommen));
    final (finger1, finger2) = await fingerAufsetzen(tester);
    final nach = tester.getCenter(ziel);

    await zieheNach(finger1, nach);
    await tester.pump();
    expect(zug, findsOneWidget, reason: 'Der erste Finger zieht das Stück.');

    await zieheNach(finger2, nach);
    await tester.pump();
    expect(
      zug,
      findsOneWidget,
      reason: 'Trotz zweier Finger hängt genau ein Stück unter den Fingern '
          '(AK10: kein zweiter Avatar).',
    );

    await finger1.up();
    await finger2.up();
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      angenommen,
      [200],
      reason: 'Das Ziel bekommt genau eine Übergabe: 2 € bleibt 2 €, nicht 4 €.',
    );
    expect(zug, findsNothing, reason: 'Nach dem Loslassen hängt nichts mehr.');
  });

  testWidgets(
      'Setzt der zweite Finger während des Zugs auf, löst er nichts aus (AK10)',
      (tester) async {
    final angenommen = <int>[];
    await tester.pumpWidget(_ZiehSeite(angenommen: angenommen));
    final (finger1, finger2) =
        await fingerAufsetzen(tester, zweiterWaehrendDesZugs: true);
    final nach = tester.getCenter(ziel);
    expect(zug, findsOneWidget, reason: 'Der erste Finger zieht das Stück.');

    await zieheNach(finger2, nach);
    await tester.pump();
    expect(
      zug,
      findsOneWidget,
      reason: 'Der zweite Finger startet keinen weiteren Avatar (AK10).',
    );

    // Der zweite Finger lässt zuerst los, dann der ziehende.
    await finger2.up();
    await finger1.up();
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      angenommen,
      [200],
      reason: 'Nur der ziehende Finger übergibt das Stück – genau einmal.',
    );
  });

  testWidgets(
      'Hebt der erste Finger über dem Ziel, zählt das genau einmal – auch wenn das Stück verschwindet und der zweite Finger noch auf ihm liegt (AK10)',
      (tester) async {
    final angenommen = <int>[];
    await tester.pumpWidget(_ZiehSeite(angenommen: angenommen, entfernen: true));
    final (finger1, finger2) = await fingerAufsetzen(tester);
    final nach = tester.getCenter(ziel);

    await zieheNach(finger1, nach);
    await zieheNach(finger2, nach);
    await finger1.up();
    await tester.pump();
    expect(angenommen, [200], reason: 'Die Zahlung zählt genau einmal.');
    expect(
      find.byType(GameDragItem<int>),
      findsNothing,
      reason: 'Das bezahlte Stück ist aus dem Baum – wie an der Kasse.',
    );

    // Der zweite Finger hebt erst jetzt ab, über dem Ziel.
    await finger2.up();
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      angenommen,
      [200],
      reason: 'Das Abheben des zweiten Fingers zählt keine zweite Zahlung.',
    );
  });

  testWidgets(
      'Hebt der zweite Finger ohne zu ziehen, zählt nur der ziehende Finger (AK10)',
      (tester) async {
    final angenommen = <int>[];
    await tester.pumpWidget(_ZiehSeite(angenommen: angenommen));
    final (finger1, finger2) = await fingerAufsetzen(tester);

    await finger2.up();
    await zieheNach(finger1, tester.getCenter(ziel));
    await tester.pump();
    expect(zug, findsOneWidget, reason: 'Ein Finger, ein Avatar.');

    await finger1.up();
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(angenommen, [200], reason: 'Genau eine Übergabe.');
  });

  testWidgets(
      'Nach einem Zwei-Finger-Versuch lässt sich das Stück wieder ganz normal ziehen (AK10)',
      (tester) async {
    final angenommen = <int>[];
    await tester.pumpWidget(_ZiehSeite(angenommen: angenommen));
    final (finger1, finger2) = await fingerAufsetzen(tester);

    // Beide Finger lassen rechts neben dem Ziel los: nichts wird übergeben.
    final daneben = tester.getCenter(ziel) + const Offset(280, 0);
    await zieheNach(finger1, daneben);
    await zieheNach(finger2, daneben);
    await finger1.up();
    await finger2.up();
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      angenommen,
      isEmpty,
      reason: 'Neben dem Ziel losgelassen: keine Übergabe.',
    );

    // Ein einzelner Finger zieht das Stück anschließend normal aufs Ziel.
    final von = tester.getCenter(stueck);
    final nach = tester.getCenter(ziel);
    await tester.dragFrom(von, nach - von);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      angenommen,
      [200],
      reason: 'Das Stück ist nach dem Zwei-Finger-Versuch weiter ziehbar.',
    );
  });
}

/// Große Bilder in Anzeigegröße dekodieren (Issue „Spielstand sicher
/// speichern, Fehlerberichte schlanker, Tests schneller“, AP9 – AK18).
///
/// Die Charakter-Ebenen (600×840 px) und der Weltraum-Hintergrund
/// (`weltraum.jpg`, 2400×2400 px) holen ihre Grafik als `ResizeImage`
/// (`anzeige_bild.dart`): dekodiert in der Größe, in der sie auf dem
/// Bildschirm stehen (Anzeige-Box in dp × Device-Pixel-Ratio), nie größer als
/// das Original und mit erhaltenem Seitenverhältnis. Layout und Größe der
/// Stellen bleiben unverändert.
void gruppeAnzeigeBild() {
  const ebene = 'assets/images/charakter/koerper_0.png';
  const ebenenGroesse = CharacterView.ebenenGroesse;
  const hintergrundGroesse = WeltraumHintergrund.bildGroesse;

  /// Dekodierte Größe in Pixeln von [quelle] – im echten Event-Loop
  /// aufgelöst wie ein Bild auf dem Bildschirm (`runAsync` nötig).
  Future<Bildgroesse> dekodiert(
    WidgetTester tester,
    ImageProvider<Object> quelle,
  ) async {
    final groesse = await tester.runAsync(() async {
      final stream = quelle.resolve(ImageConfiguration.empty);
      final fertig = Completer<Bildgroesse>();
      late final ImageStreamListener hoerer;
      hoerer = ImageStreamListener(
        (info, _) {
          stream.removeListener(hoerer);
          if (!fertig.isCompleted) {
            fertig.complete((
              breite: info.image.width,
              hoehe: info.image.height,
            ));
          }
        },
        onError: (Object fehler, StackTrace? stapel) {
          stream.removeListener(hoerer);
          if (!fertig.isCompleted) fertig.completeError(fehler, stapel);
        },
      );
      stream.addListener(hoerer);
      return fertig.future;
    });
    return groesse!;
  }

  /// Cache-Schlüssel einer Bild-Quelle (gleicher Schlüssel = dasselbe
  /// dekodierte Bild im Cache, keine zweite Dekodierung).
  Future<Object> schluessel(
    WidgetTester tester,
    ImageProvider<Object> quelle,
  ) async => (await tester.runAsync(
    () => quelle.obtainKey(ImageConfiguration.empty),
  ))!;

  /// Startet [kind] allein auf einem Screen von [physisch] px bei [dpr].
  Future<void> pumpen(
    WidgetTester tester,
    Widget kind, {
    required Size physisch,
    required double dpr,
  }) async {
    tester.view.physicalSize = physisch;
    tester.view.devicePixelRatio = dpr;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Center(child: kind)),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Die [ResizeImage] hinter dem Dekorationsbild des Hintergrunds.
  ResizeImage hintergrundQuelle(WidgetTester tester) {
    final deko = tester.widget<DecoratedBox>(
      find.descendant(
        of: find.byType(WeltraumHintergrund),
        matching: find.byType(DecoratedBox),
      ),
    );
    return ((deko.decoration as BoxDecoration).image!.image) as ResizeImage;
  }

  test('anzeigeGroesse rechnet die Anzeige-Box von dp in Pixel um: mal Device-Pixel-Ratio, je Seite aufgerundet, mindestens 1 px (AK18)', () {
    // Große Vorschau der Charakter-Erstellung: Figur 250 dp hoch, die
    // Ebenen im Verhältnis 5 : 7 dazu 178,6 dp breit.
    final fireHd = anzeigeGroesse(
      250 * 5 / 7,
      250,
      1.5,
      original: ebenenGroesse,
    );
    expect(
      fireHd,
      (breite: 268, hoehe: 375),
      reason:
          '178,57 dp × 1,5 = 267,86 px → aufgerundet 268 px breit, '
          '250 dp × 1,5 = 375 px hoch (AK18).',
    );
    expect(anzeigeGroesse(250 * 5 / 7, 250, 1, original: ebenenGroesse), (
      breite: 179,
      hoehe: 250,
    ), reason: 'Bei DPR 1 entspricht ein dp genau einem Pixel (AK18).');
    expect(anzeigeGroesse(40 * 5 / 7, 40, 2, original: ebenenGroesse), (
      breite: 58,
      hoehe: 80,
    ), reason: 'Charakter-Mini in der Spielwelt: 40 dp hoch bei DPR 2 (AK18).');
    expect(anzeigeGroesse(0.2, 0.2, 0.5, original: ebenenGroesse), (
      breite: 1,
      hoehe: 1,
    ), reason: 'Eine Bild-Quelle braucht mindestens 1 px (AK18).');
  });

  test('anzeigeGroesse deckt auf die Originalgröße ab, wenn die Anzeige größer ist als die Datei – im Seitenverhältnis (AK18)', () {
    expect(
      anzeigeGroesse(760 * 5 / 7, 760, 2, original: ebenenGroesse),
      (breite: 600, hoehe: 840),
      reason:
          'Große Garderoben-Vorschau (760 dp bei DPR 2 wären 1086 × '
          '1520 px): nicht größer als die Datei, 5 : 7 bleibt (AK18).',
    );
    expect(
      anzeigeGroesse(1280, 1280, 2, original: hintergrundGroesse),
      (breite: 2400, hoehe: 2400),
      reason:
          '2560 × 1600 px bei DPR 2 → 1280 dp Kante → 2560 px: gedeckelt '
          'auf die 2400 px der Datei (AK18).',
    );
    expect(anzeigeGroesse(2400, 2400, 1, original: hintergrundGroesse), (
      breite: 2400,
      hoehe: 2400,
    ), reason: 'Ein Screen von 2400 px Kante dekodiert die Datei vollständig.');
  });

  testWidgets(
    'CharacterView zeigt jede Ebene als ResizeImage in der Größe des Figuren-Rahmens, die Figur bleibt size × size (AK18)',
    (tester) async {
      await pumpen(
        tester,
        const CharacterView(
          character: Character(frisur: Frisur.zipfel),
          outfits: {OutfitTeil.brille, OutfitTeil.kappe, OutfitTeil.hut},
          size: 250,
        ),
        physisch: const Size(1920, 1200),
        dpr: 1.5,
      );

      final figur = find.byType(CharacterView);
      expect(
        tester.getSize(figur),
        const Size(250, 250),
        reason: 'Der Rahmen der Figur ist unverändert 250 × 250 dp (AK18).',
      );

      final bilder = find
          .descendant(of: figur, matching: find.byType(Image))
          .evaluate();
      expect(
        bilder,
        hasLength(9),
        reason:
            'Zöpfe mit Brille, Kappe und Hut: alle neun Ebenen stehen im '
            'Stapel (AK18).',
      );

      final pfade = <String>{};
      for (final element in bilder) {
        final quelle = (element.widget as Image).image;
        expect(
          quelle,
          isA<ResizeImage>(),
          reason:
              'Jede Ebene wird als ResizeImage in Anzeigegröße dekodiert '
              '(AK18).',
        );
        final resize = quelle as ResizeImage;
        expect(
          resize.width,
          268,
          reason:
              'Breite der Ebenen auf dem Bildschirm: 178,6 dp × 1,5 '
              '(AK18).',
        );
        expect(
          resize.height,
          375,
          reason: 'Höhe der Ebenen auf dem Bildschirm: 250 dp × 1,5 (AK18).',
        );
        expect(
          resize.width,
          lessThanOrEqualTo(ebenenGroesse.breite),
          reason: 'Nie breiter als das Original (600 px) (AK18).',
        );
        expect(
          resize.height,
          lessThanOrEqualTo(ebenenGroesse.hoehe),
          reason: 'Nie höher als das Original (840 px) (AK18).',
        );
        expect(
          resize.policy,
          ResizeImagePolicy.fit,
          reason: 'Das Seitenverhältnis des Originals bleibt erhalten (AK18).',
        );
        expect(
          resize.allowUpscaling,
          isFalse,
          reason: 'Größer als das Original wird nie dekodiert (AK18).',
        );
        final innen = resize.imageProvider;
        expect(
          innen,
          isA<AssetImage>(),
          reason: 'Unter der Größenangabe liegt die Asset-Datei (AK18).',
        );
        pfade.add((innen as AssetImage).assetName);
      }
      expect(
        pfade,
        {
          // Standard-Charakter mit Zöpfen: dunkelbraune Haare (Palette 1),
          // orangefarbener Anzug (Palette 0), rundes Gesicht.
          'assets/images/charakter/hinten_zipfel_1.png',
          'assets/images/charakter/koerper_0.png',
          'assets/images/charakter/knoepfe_0.png',
          'assets/images/charakter/kopf_rund.png',
          'assets/images/charakter/vorn_zipfel_1.png',
          'assets/images/charakter/gesicht.png',
          'assets/images/charakter/brille.png',
          'assets/images/charakter/kappe.png',
          'assets/images/charakter/hut.png',
        },
        reason:
            'Dieselben neun Ebenen wie bisher – nur dekodiert in '
            'Anzeigegröße (AK19: Anzeige unverändert).',
      );
    },
  );

  testWidgets(
    'WeltraumHintergrund holt das Bild als ResizeImage über der längeren Screen-Seite, cover bleibt (AK18)',
    (tester) async {
      await pumpen(
        tester,
        const WeltraumHintergrund(),
        physisch: const Size(1920, 1200),
        dpr: 1.5,
      );

      final deko = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(WeltraumHintergrund),
          matching: find.byType(DecoratedBox),
        ),
      );
      final bild = (deko.decoration as BoxDecoration).image!;
      expect(
        bild.fit,
        BoxFit.cover,
        reason: 'Der Hintergrund füllt den Screen weiter mit cover (AK19).',
      );
      final resize = bild.image as ResizeImage;
      // 1920 × 1200 px bei DPR 1,5 → 1280 × 800 dp; das quadratische Bild
      // steht als 1280 × 1280 dp über der breiten Seite → 1920 × 1920 px.
      expect(
        resize.width,
        1920,
        reason: 'Längere Screen-Seite in Pixeln (AK18).',
      );
      expect(resize.height, 1920, reason: 'Quadratisch wie das Original.');
      expect(
        resize.width,
        lessThanOrEqualTo(hintergrundGroesse.breite),
        reason: 'Nie größer als das Original (2400 px) (AK18).',
      );
      expect(
        resize.policy,
        ResizeImagePolicy.fit,
        reason: 'Das Seitenverhältnis bleibt erhalten (AK18).',
      );
      expect(
        resize.allowUpscaling,
        isFalse,
        reason: 'Größer als das Original wird nie dekodiert (AK18).',
      );
      expect(
        (resize.imageProvider as AssetImage).assetName,
        WeltraumHintergrund.asset,
        reason: 'Es ist weiterhin dieselbe Grafik-Datei (AK19).',
      );
    },
  );

  testWidgets(
    'Ein Screen mit 2560 px Kante bekommt den Hintergrund nicht größer als die 2400 px der Datei (AK18)',
    (tester) async {
      await pumpen(
        tester,
        const WeltraumHintergrund(),
        physisch: const Size(2560, 1600),
        dpr: 2,
      );
      final resize = hintergrundQuelle(tester);
      expect(
        resize.width,
        2400,
        reason: '1280 dp × 2 = 2560 px, gedeckelt auf die Datei (AK18).',
      );
      expect(
        resize.height,
        2400,
        reason: 'Auch die Höhe: nicht größer als das Original (AK18).',
      );
    },
  );

  testWidgets(
    'Größer als das Original angezeigt, dekodiert die Grafik trotzdem nicht größer als das Original – im Seitenverhältnis (AK18)',
    (tester) async {
      await pumpen(
        tester,
        const WeltraumHintergrund(),
        physisch: const Size(2560, 1600),
        dpr: 2,
      );
      final context = tester.element(find.byType(WeltraumHintergrund));

      // Wäre die Figur 760 dp hoch, stünden ihre Ebenen in 1086 × 1520 px auf
      // dem Screen – größer als die 600 × 840 px der Datei.
      final ebeneGross = anzeigeBildQuelle(
        context,
        ebene,
        breite: 760 * 5 / 7,
        hoehe: 760,
        original: ebenenGroesse,
      );
      // Der Hintergrund eines 2560-px-Screens: 2560 px Kante aus 2400 px Datei.
      final hintergrundGross = anzeigeBildQuelle(
        context,
        WeltraumHintergrund.asset,
        breite: 1280,
        hoehe: 1280,
        original: hintergrundGroesse,
      );
      expect(
        await dekodiert(tester, ebeneGross),
        (breite: 600, hoehe: 840),
        reason:
            'Charakter-Ebene: nicht größer als 600 × 840 px, das '
            'Seitenverhältnis 5 : 7 bleibt (AK18).',
      );
      expect(await dekodiert(tester, hintergrundGross), (
        breite: 2400,
        hoehe: 2400,
      ), reason: 'Hintergrund: nicht größer als 2400 × 2400 px (AK18).');
    },
  );

  testWidgets(
    'Klein angezeigt, dekodiert die Grafik wirklich in Anzeigegröße statt voll – im Seitenverhältnis (AK18)',
    (tester) async {
      await pumpen(
        tester,
        const CharacterView(character: Character(), size: 250),
        physisch: const Size(1920, 1200),
        dpr: 1.5,
      );
      final context = tester.element(find.byType(CharacterView));
      final ebeneKlein = anzeigeBildQuelle(
        context,
        ebene,
        breite: 250 * 5 / 7,
        hoehe: 250,
        original: ebenenGroesse,
      );

      final klein = await dekodiert(tester, ebeneKlein);
      expect(
        klein.hoehe,
        375,
        reason: '250 dp × DPR 1,5 = 375 px hoch statt 840 px (AK18).',
      );
      expect(
        klein.breite,
        inInclusiveRange(267, 268),
        reason:
            'Im Seitenverhältnis 5 : 7 zur Höhe (178,6 dp × 1,5 = 268 px; '
            'fit rundet auf ganze Pixel) (AK18).',
      );
    },
  );

  testWidgets(
    'Dieselbe Grafik in derselben Größe hat überall denselben Cache-Schlüssel – Geschwister teilen ein dekodiertes Bild (AK18)',
    (tester) async {
      await pumpen(
        tester,
        const CharacterView(character: Character(), size: 250),
        physisch: const Size(1920, 1200),
        dpr: 1.5,
      );
      final context = tester.element(find.byType(CharacterView));

      final a = anzeigeBildQuelle(
        context,
        ebene,
        breite: 250 * 5 / 7,
        hoehe: 250,
        original: ebenenGroesse,
      );
      final b = anzeigeBildQuelle(
        context,
        ebene,
        breite: 250 * 5 / 7,
        hoehe: 250,
        original: ebenenGroesse,
      );
      final andereGroesse = anzeigeBildQuelle(
        context,
        ebene,
        breite: 40 * 5 / 7,
        hoehe: 40,
        original: ebenenGroesse,
      );
      final andereDatei = anzeigeBildQuelle(
        context,
        'assets/images/charakter/gesicht.png',
        breite: 250 * 5 / 7,
        hoehe: 250,
        original: ebenenGroesse,
      );

      expect(
        await schluessel(tester, a),
        await schluessel(tester, b),
        reason:
            'Gleiche Datei in gleicher Größe: ein Cache-Eintrag, keine '
            'zweite Dekodierung (AK18).',
      );
      expect(
        await schluessel(tester, a),
        isNot(await schluessel(tester, andereGroesse)),
        reason: 'Andere Anzeigegröße: anderes dekodiertes Bild (AK18).',
      );
      expect(
        await schluessel(tester, a),
        isNot(await schluessel(tester, andereDatei)),
        reason: 'Andere Datei: anderes dekodiertes Bild (AK18).',
      );
    },
  );

  testWidgets(
    'Die Originalgrößen der großen Grafiken sind 600×840 px (Charakter-Ebenen) und 2400×2400 px (Weltraum-Hintergrund) (AK18)',
    (tester) async {
      // Nur den Bildkopf lesen (ohne Dekodieren): Breite und Höhe der Datei.
      Future<Bildgroesse> dateiGroesse(String pfad) async =>
          (await tester.runAsync(() async {
            final puffer = await ui.ImmutableBuffer.fromUint8List(
              File(pfad).readAsBytesSync(),
            );
            final beschreibung = await ui.ImageDescriptor.encoded(puffer);
            final groesse = (
              breite: beschreibung.width,
              hoehe: beschreibung.height,
            );
            beschreibung.dispose();
            puffer.dispose();
            return groesse;
          }))!;

      final ebenen = Directory('assets/images/charakter')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.png'))
          .toList();
      expect(ebenen, isNotEmpty, reason: 'Der Ordner der Ebenen existiert.');
      for (final datei in ebenen) {
        final groesse = await dateiGroesse(datei.path);
        expect(
          groesse,
          ebenenGroesse,
          reason:
              '${datei.path}: 600 × 840 px – die Originalgröße, auf die '
              'CharacterView die Dekodierung begrenzt (AK18).',
        );
      }
      expect(
        await dateiGroesse(WeltraumHintergrund.asset),
        hintergrundGroesse,
        reason:
            'weltraum.jpg ist quadratisch mit 2400 px Kante – die '
            'Originalgröße, auf die der Hintergrund begrenzt (AK18).',
      );
    },
  );
}

/// Kosmo wiederholt denselben Tipp (Issue „Spielstand sicher speichern,
/// Fehlerberichte schlanker, Tests schneller“, AP10 – AK21): Macht das Kind
/// denselben Fehler zweimal hintereinander, spricht Kosmo den Tipp beide Mal
/// – nachweisbar über die aufgezeichnete Sprachausgabe. Kosmo entscheidet
/// über die Ereignis-Nummer (`ereignisNr`) statt nur über den Text: Gleicher
/// Text mit neuer Nummer ist ein neues Ereignis. Ohne Nummer gilt weiter der
/// Textvergleich (Begrüßungen und Anleitungen).
void gruppeKosmoWiederholung() {
  const tipp = KosmoTexte.sparabenteuerTippZuGross;
  const anleitung = KosmoTexte.sparabenteuerAnleitung;

  /// Was die Leiste gerade bekommt; die Tests weisen es neu zu.
  ({String text, int? nr}) ereignis = (text: anleitung, nr: 0);

  /// Baut Kosmos Leiste bei jedem neuen Stand von [bau] neu – auch mit
  /// unverändertem Ereignis, wie ein Neuaufbau des Screens im Spiel.
  Widget leiste(ValueNotifier<int> bau, FakeSpeechService sprache) =>
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: ValueListenableBuilder<int>(
              valueListenable: bau,
              builder: (context, _, _) => Companion(
                text: ereignis.text,
                ereignisNr: ereignis.nr,
                sprache: sprache,
              ),
            ),
          ),
        ),
      );

  /// Startet die Leiste mit der Anleitung (Ereignis [nr], Standard 0) und
  /// liefert den Zähler fürs Neubauen und den aufzeichnenden Sprach-Fake.
  Future<(ValueNotifier<int>, FakeSpeechService)> starten(
    WidgetTester tester, {
    int? nr = 0,
  }) async {
    ereignis = (text: anleitung, nr: nr);
    final bau = ValueNotifier<int>(0);
    addTearDown(bau.dispose);
    final sprache = FakeSpeechService();
    await tester.pumpWidget(leiste(bau, sprache));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      sprache.aufrufe,
      [anleitung],
      reason: 'Beim Auftauchen liest Kosmo die Anleitung einmal vor.',
    );
    return (bau, sprache);
  }

  /// Neue Ereignis-Daten an die Leiste geben (ein Neuaufbau).
  void ereignisNeu(ValueNotifier<int> bau, {required String text, int? nr}) {
    ereignis = (text: text, nr: nr);
    bau.value++;
  }

  testWidgets(
      'Macht das Kind denselben Fehler zweimal, spricht Kosmo den Tipp beide Mal (AK21)',
      (tester) async {
    final (bau, sprache) = await starten(tester);

    // Erster Fehler: Die Nummer steigt von 0 auf 1, der Tipp erscheint.
    ereignisNeu(bau, text: tipp, nr: 1);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      sprache.aufrufe,
      [anleitung, tipp],
      reason: 'Der erste Fehler wird einmal vorgelesen.',
    );

    // Derselbe Fehler gleich noch einmal: gleicher Text, neue Nummer.
    ereignisNeu(bau, text: tipp, nr: 2);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      sprache.aufrufe,
      [anleitung, tipp, tipp],
      reason: 'Macht das Kind denselben Fehler zweimal hintereinander, '
          'spricht Kosmo den Tipp beide Mal (aufgezeichnete Sprachausgabe).',
    );
    expect(
      find.text(tipp),
      findsOneWidget,
      reason: 'In der Blase steht unverändert der Tipp.',
    );
  });

  testWidgets(
    'Neuer Text bei gleicher Ereignis-Nummer wird vorgelesen – die Anleitung nach einem richtigen Zug (AK21)',
    (tester) async {
      final (bau, sprache) = await starten(tester);

      // Fehler, dann richtig weiter: Der Tipp weicht der Anleitung, die
      // Nummer des (einzigen) Fehlers bleibt.
      ereignisNeu(bau, text: tipp, nr: 1);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      ereignisNeu(bau, text: anleitung, nr: 1);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        sprache.aufrufe,
        [anleitung, tipp, anleitung],
        reason: 'Ein neuer Text ist auch ohne neue Nummer ein neues Ereignis '
            '– die Phasen-Anleitung darf nie stumm bleiben.',
      );
    },
  );

  testWidgets(
    'Neuer Text und neue Nummer zusammen werden genau einmal vorgelesen',
    (tester) async {
      final (bau, sprache) = await starten(tester);

      ereignisNeu(bau, text: tipp, nr: 1);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        sprache.aufrufe,
        [anleitung, tipp],
        reason: 'Text und Nummer ändern sich in einem Zug – eine Ansage, '
            'nicht zwei.',
      );
    },
  );

  testWidgets(
    'Ein Neuaufbau ohne neues Ereignis (gleicher Text, gleiche Nummer) bleibt stumm',
    (tester) async {
      final (bau, sprache) = await starten(tester);

      ereignisNeu(bau, text: anleitung, nr: 0);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        sprache.aufrufe,
        [anleitung],
        reason: 'Ein Neuaufbau des Screens ist kein neues Ereignis – Kosmo '
            'wiederholt sich nicht von selbst.',
      );
    },
  );

  testWidgets(
    'Ohne Ereignis-Nummer gilt weiter der Textvergleich: derselbe Text wird nicht erneut vorgelesen',
    (tester) async {
      // Begrüßungen und Anleitungen übergeben nie eine Nummer (null).
      final (bau, sprache) = await starten(tester, nr: null);

      ereignisNeu(bau, text: anleitung, nr: null);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        sprache.aufrufe,
        [anleitung],
        reason: 'Ohne Nummer und mit gleichem Text schweigt Kosmo – '
            'bisheriges Verhalten für Screens ohne Fehler-Ereignisse.',
      );
      ereignisNeu(bau, text: tipp, nr: null);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        sprache.aufrufe,
        [anleitung, tipp],
        reason: 'Ein neuer Text wird ohne Nummer vorgelesen, wie bisher.',
      );
    },
  );
}

/// Layout-Gerüst und Maßberechnung für Phone-Quer (UI-Überholung 2, Teil 3 –
/// AP1, Entwurf Abschnitt 3, 4 und 7): Breakpoint 480 dp, Kopf-/Fußzeilenhöhe,
/// Münz- und Kistengrößen sowie strukturelle Trennung von Inhalt und Fußzeile.
void gruppeSpielGeruest() {
  group('SpielGeruest: Höhen- und Größenberechnung (AP1)', () {
    test('Breakpoint 480 dp trennt Phone-Quer (kompakt) von Tablet', () {
      expect(
        istSpielGeruestKompakt(479),
        isTrue,
        reason: 'Unter 480 dp verfügbarer Höhe gilt der kompakte Modus.',
      );
      expect(
        istSpielGeruestKompakt(480),
        isFalse,
        reason: 'Ab 480 dp verfügbarer Höhe bleibt das Tablet-Layout aktiv.',
      );
      for (final hoehe in const [332.0, 356.0, 370.0, 390.0, 414.0, 428.0]) {
        expect(
          istSpielGeruestKompakt(hoehe),
          isTrue,
          reason: 'Phone-Quer-Höhe $hoehe dp nutzt den kompakten Modus.',
        );
      }
      for (final hoehe in const [728.0, 800.0, 1128.0, 1200.0, 1280.0]) {
        expect(
          istSpielGeruestKompakt(hoehe),
          isFalse,
          reason: 'Tablet-Höhe $hoehe dp bleibt im Tablet-Modus.',
        );
      }
    });

    test('Kopfzeilen- und Fußzeilenhöhen je Breakpoint', () {
      expect(
        spielFusszeilenHoehe(479),
        64,
        reason: 'Phone-Quer-Fußzeile ist 64 dp hoch.',
      );
      expect(
        spielFusszeilenHoehe(480),
        96,
        reason: 'Tablet-Fußzeile ab 480 dp ist 96 dp hoch.',
      );
      expect(
        spielKopfzeilenHoehe(332),
        56,
        reason: 'Kopfzeile hat 56 dp Mindesthöhe.',
      );
      expect(
        spielKopfzeilenHoehe(800),
        56,
        reason: 'Kopfzeile hat auch auf Tablets 56 dp Mindesthöhe.',
      );
    });

    test(
      'berechneSortierenMasse behält auf Tablets die unveränderten Maße bei',
      () {
        final tablet = berechneSortierenMasse(
          verfuegbareBreite: 688,
          verfuegbareHoehe: 620,
          anzahlKisten: 4,
          kompakt: false,
        );
        expect(tablet.muenzGroesse, 84, reason: 'Münzen bleiben 84 dp.');
        expect(tablet.kisteBreite, 144, reason: 'Kisten bleiben 144 dp breit.');
        expect(tablet.kisteHoehe, 128, reason: 'Kisten bleiben 128 dp hoch.');
        expect(tablet.fachBreite, 128, reason: 'Fächer bleiben 128 dp breit.');
        expect(
          tablet.fachHoehe(0),
          AppTouch.zielBox,
          reason: 'Erstes Regal-Fach bleibt 96 dp hoch.',
        );
        expect(
          tablet.fachHoehe(3),
          144,
          reason: 'Viertes Regal-Fach bleibt 96 + 3 × 16 = 144 dp hoch.',
        );
        expect(
          tablet.zeilenAbstand,
          AppSpacing.s24,
          reason: 'Zeilenabstand bleibt 24 dp.',
        );
      },
    );

    test(
      'berechneSortierenMasse hält auf allen Phone-Quer-Flächen Münzen (48–64 dp) und 4 Kisten/Fächer ohne Überlauf',
      () {
        for (final (name, breite, hoehe) in const [
          ('844×390 nutzbar', 726.0, 188.0),
          ('736×414 nutzbar', 618.0, 203.0),
          ('926×428 nutzbar', 808.0, 226.0),
        ]) {
          final m = berechneSortierenMasse(
            verfuegbareBreite: breite,
            verfuegbareHoehe: hoehe,
            anzahlKisten: 4,
            kompakt: true,
          );
          expect(
            m.muenzGroesse,
            inInclusiveRange(AppTouch.min, AppTouch.ziehObjekt),
            reason: '$name: Münzdurchmesser liegt in clamp(48…64) dp.',
          );
          expect(
            m.kisteHoehe,
            104,
            reason: '$name: Kistenhöhe laut Entwurf 104 dp.',
          );
          expect(
            4 * m.kisteBreite + 3 * m.kistenAbstand,
            lessThanOrEqualTo(breite + 0.5),
            reason: '$name: Vier Kisten mit 12 dp passen in die Breite.',
          );
          expect(
            m.muenzGroesse + m.zeilenAbstand + m.kisteHoehe,
            lessThanOrEqualTo(hoehe + 0.5),
            reason: '$name: Münz-Reihe + Abstand + Kisten passen in die Höhe.',
          );
          expect(
            m.muenzGroesse + m.zeilenAbstand + m.fachHoehe(3),
            lessThanOrEqualTo(hoehe + 0.5),
            reason: '$name: Münz-Reihe + Abstand + 4. Fach passen in die Höhe.',
          );
          expect(
            m.fachHoehe(0),
            greaterThanOrEqualTo(AppTouch.zielBox),
            reason: '$name: Kleinstes Fach bleibt ≥ 96 dp.',
          );
        }

        // Extrem knappe Höhe (< 164 dp): Kisten fallen auf 96 dp, Münzen ≥ 48.
        final knapp = berechneSortierenMasse(
          verfuegbareBreite: 500,
          verfuegbareHoehe: 156,
          anzahlKisten: 4,
          kompakt: true,
        );
        expect(knapp.kisteHoehe, AppTouch.zielBox);
        expect(knapp.muenzGroesse, AppTouch.min);
        expect(
          knapp.muenzGroesse + knapp.zeilenAbstand + knapp.kisteHoehe,
          lessThanOrEqualTo(156.5),
          reason: 'Auch bei 156 dp Höhe kein Überlauf.',
        );
      },
    );

    testWidgets(
      'SpielGeruest trennt Kopf, Inhalt und Fußzeile strukturell innerhalb der Safe Area ohne Scrollable',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, const Size(844, 390));
        tester.view.padding = const FakeViewPadding(
          left: 47,
          top: 24,
          right: 47,
          bottom: 34,
        );
        addTearDown(tester.view.resetPadding);

        bool? gesehenKompakt;
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(),
            home: SpielGeruest(
              kopf: const SizedBox(key: Key('test_kopf'), height: 56),
              inhalt: Builder(
                builder: (context) {
                  gesehenKompakt = SpielGeruest.istKompakt(context);
                  return const SizedBox.expand(key: Key('test_inhalt'));
                },
              ),
              fusszeile: const SizedBox.expand(key: Key('test_fuss')),
            ),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(
          gesehenKompakt,
          isTrue,
          reason: 'Bei 844×390 (332 dp nutzbar) meldet SpielGeruest kompakt.',
        );
        final kopf = tester.getRect(find.byKey(const Key('test_kopf')));
        final inhalt = tester.getRect(find.byKey(const Key('test_inhalt')));
        final fuss = tester.getRect(find.byKey(const Key('test_fuss')));
        expect(
          kopf.top,
          greaterThanOrEqualTo(24.0),
          reason: 'Kopfzeile respektiert oberes Safe-Area-Inset.',
        );
        expect(
          kopf.left,
          greaterThanOrEqualTo(47.0),
          reason: 'Kopfzeile respektiert linkes Safe-Area-Inset.',
        );
        expect(
          fuss.bottom,
          lessThanOrEqualTo(390.0 - 34.0),
          reason: 'Fußzeile respektiert unteres Safe-Area-Inset.',
        );
        expect(
          fuss.right,
          lessThanOrEqualTo(844.0 - 47.0),
          reason: 'Fußzeile respektiert rechtes Safe-Area-Inset.',
        );
        expect(
          fuss.height,
          closeTo(64.0, 0.5),
          reason: 'Fußzeile ist im Phone-Querformat fest 64 dp hoch.',
        );
        expect(
          inhalt.top,
          greaterThanOrEqualTo(kopf.bottom),
          reason: 'Inhalt beginnt unterhalb der Kopfzeile.',
        );
        expect(
          inhalt.bottom,
          lessThanOrEqualTo(fuss.top),
          reason: 'Inhalt endet strukturell oberhalb der Fußzeile.',
        );
        expect(
          find.byType(Scrollable),
          findsNothing,
          reason: 'SpielGeruest braucht kein Scrollable.',
        );
        waechter.pruefen();
      },
    );

    testWidgets(
      'SpielGeruestFusszeile zeigt auch den längsten Kosmo-Tipp bei 736×414 dp ohne Abschneiden in 64 dp Höhe (AP3)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, const Size(736, 414));
        tester.view.padding = const FakeViewPadding(
          left: 47,
          top: 24,
          right: 47,
          bottom: 34,
        );
        tester.view.viewPadding = const FakeViewPadding(
          left: 47,
          top: 24,
          right: 47,
          bottom: 34,
        );
        addTearDown(tester.view.resetPadding);
        addTearDown(tester.view.resetViewPadding);

        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(),
            home: SpielGeruest(
              kopf: const SizedBox(height: 56),
              inhalt: const SizedBox.expand(),
              fusszeile: SpielGeruestFusszeile(
                links: Container(
                  key: const Key('fortschritts-chip'),
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  alignment: Alignment.center,
                  child: const Text('Wechselgeld'),
                ),
                kosmoText: KosmoTexte.sparabenteuerTippZuGross,
                sprache: FakeSpeechService(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        final absatz = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.byKey(const Key('companion_text')),
            matching: find.byType(RichText),
          ),
        );
        expect(
          absatz.didExceedMaxLines,
          isFalse,
          reason: 'Auch der längste Kosmo-Tipp (89 Zeichen) darf auf 736×414 dp '
              'nicht abgeschnitten werden.',
        );
        final flaeche = tester.getRect(find.byKey(const Key('companion_flaeche')));
        final rakete = tester.getRect(find.byKey(const Key('maskottchen')));
        final leiste = tester.getRect(find.byKey(const Key('hinweis-leiste')));
        expect(flaeche.height, closeTo(64.0, 0.5));
        expect(liegtIn(rakete, flaeche), isTrue);
        expect(liegtIn(leiste, flaeche), isTrue);
        expect(ueberlappenSichtbar(rakete, leiste), isFalse);
        waechter.pruefen();
      },
    );

    testWidgets(
      'Kompakte HudBar und MinigameKarte halten 56-dp-Kopfzeile und Touch-Minima ein (AP3)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        final stand = GameState(sterne: 456, xp: 1295, taschengeldCent: 12345);

        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(),
            home: ZustandScope(
              spielstand: stand,
              child: Scaffold(
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const HudBar(kompakt: true),
                      const SizedBox(height: 16),
                      const MinigameKarte(
                        minigame: SparAbenteuerWerfen(),
                        kompakt: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        final hudRect = tester.getRect(find.byKey(const Key('hud')));
        final karteRect = tester.getRect(
          find.byKey(const Key('spiel_karte_sparabenteuer_werfen')),
        );
        expect(
          hudRect.height,
          lessThanOrEqualTo(56.0),
          reason: 'Kompakte HudBar passt in die 56-dp-Kopfzeile.',
        );
        expect(
          karteRect.height,
          greaterThanOrEqualTo(AppTouch.comfort - 0.5),
          reason: 'Kompakte MinigameKarte hält 56 dp Touch-Höhe ein.',
        );
        expect(
          karteRect.height,
          lessThanOrEqualTo(60.0),
          reason: 'Kompakte MinigameKarte passt in die Bank-Kopfzeile.',
        );
        waechter.pruefen();
      },
    );

    test(
      'stapelGeldstuecke fasst gleiche Stückelungen in Reihenfolge zusammen und begrenzt Einträge auf höchstens 11 Euro-Nennwerte (AP3)',
      () {
        expect(
          stapelGeldstuecke(const []),
          isEmpty,
          reason: 'Leerer Geldsack liefert keine Stapel.',
        );
        expect(
          stapelGeldstuecke(Geld.stueckeln(12345)),
          const [
            (cent: 2000, anzahl: 6),
            (cent: 200, anzahl: 1),
            (cent: 100, anzahl: 1),
            (cent: 20, anzahl: 2),
            (cent: 5, anzahl: 1),
          ],
          reason:
              '123,45 € werden auf fünf Nennwerte mit 6×20 € und 2×20 ct '
              'gestapelt.',
        );
        expect(
          stapelGeldstuecke(Geld.stueckeln(1885)),
          const [
            (cent: 1000, anzahl: 1),
            (cent: 500, anzahl: 1),
            (cent: 200, anzahl: 1),
            (cent: 100, anzahl: 1),
            (cent: 50, anzahl: 1),
            (cent: 20, anzahl: 1),
            (cent: 10, anzahl: 1),
            (cent: 5, anzahl: 1),
          ],
          reason: '18,85 € behalten alle acht einzelnen Nennwerte in Reihenfolge.',
        );
        // Extrembetrag mit allen 11 bekannten Euro-Nennwerten zugleich.
        final extrem = stapelGeldstuecke(Geld.stueckeln(199888));
        expect(
          extrem.length,
          11,
          reason:
              'Auch 1998,88 € überschreiten nie die 11 Euro-Nennwerte der App.',
        );
        expect(
          extrem.first,
          const (cent: 2000, anzahl: 99),
          reason: '99 × 20 € werden in einem einzigen Eintrag gebündelt.',
        );
      },
    );
  });

  // Review zu Pull Request #71: Erschien oder verschwand ein Overlay
  // (Level-Feier, Belohnung), baute das Gerüst den ganzen Inhalt neu auf –
  // Kosmo (Companion) im Inhalt las seinen Satz dann noch einmal vor, über
  // dem Lob aus dem Overlay. Der Inhalt bleibt jetzt an seiner Stelle.
  group('ScreenScaffold: Overlay kommt und geht, der Inhalt bleibt', () {
    testWidgets(
      'Der Inhalt wird nicht neu aufgebaut, Kosmo wiederholt seinen Satz nicht und bleibt hinter dem Overlay unbedienbar',
      (tester) async {
        final sprache = FakeSpeechService();
        final aufbauten = <int>[];
        var tipps = 0;
        Widget baum(Widget? overlay) => MaterialApp(
          theme: buildAppTheme(),
          home: ServiceScope(
            sound: FakeSoundService(),
            sprache: sprache,
            child: ScreenScaffold(
              body: Column(
                children: [
                  _Lebenszeichen(
                    beimStart: () => aufbauten.add(aufbauten.length + 1),
                  ),
                  Expanded(
                    child: Companion(text: KosmoTexte.welt, sprache: sprache),
                  ),
                  SizedBox(
                    width: AppTouch.comfort,
                    height: AppTouch.comfort,
                    child: InkWell(
                      key: const Key('inhalt_knopf'),
                      onTap: () => tipps++,
                    ),
                  ),
                ],
              ),
              overlay: overlay,
            ),
          ),
        );

        await tester.pumpWidget(baum(null));
        await tester.pumpAndSettle();
        expect(aufbauten, [1], reason: 'Der Inhalt steht einmal im Baum.');
        expect(
          sprache.aufrufe,
          [KosmoTexte.welt],
          reason: 'Kosmo liest seinen Satz einmal vor.',
        );

        // Overlay erscheint: Nur das Overlay hat das Wort.
        await tester.pumpWidget(
          baum(BelohnungsOverlay(sterne: 3, xpGewinn: 40, centGewinn: 50)),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('belohnung')), findsOneWidget);
        expect(
          aufbauten,
          [1],
          reason: 'Der Inhalt wurde nicht neu aufgebaut.',
        );
        expect(
          sprache.aufrufe,
          [KosmoTexte.welt, KosmoTexte.belohnung],
          reason:
              'Das Lob aus dem Overlay ist Kosmos einzige neue Ansage – der '
              'Satz des Inhalts darunter wird nicht wiederholt.',
        );
        expect(
          find.byKey(const Key('inhalt_knopf')).hitTestable(),
          findsNothing,
          reason: 'Hinter dem Overlay ist der Inhalt unbedienbar (Absorber).',
        );
        await tester.tap(
          find.byKey(const Key('inhalt_knopf'), skipOffstage: false),
          warnIfMissed: false,
        );
        expect(
          tipps,
          0,
          reason: 'Der Tipp hinter dem Overlay erreicht den Knopf nicht.',
        );

        // Overlay verschwindet: Der Inhalt ist unverändert da und bedienbar.
        await tester.pumpWidget(baum(null));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('belohnung')), findsNothing);
        expect(
          aufbauten,
          [1],
          reason: 'Der Inhalt bleibt dieselbe Instanz.',
        );
        expect(
          sprache.aufrufe.length,
          2,
          reason:
              'Ohne Overlay spricht Kosmo den Satz des Inhalts nicht erneut.',
        );
        expect(
          find.byKey(const Key('inhalt_knopf')).hitTestable(),
          findsOneWidget,
          reason: 'Ohne Overlay ist der Knopf wieder treffbar.',
        );
        await tester.tap(find.byKey(const Key('inhalt_knopf')));
        expect(tipps, 1, reason: 'Der Tipp erreicht den Knopf.');
      },
    );
  });
}

/// Ergebnis-Dialog „Geschafft!“ für Phone-Quer und Tablets (UI-Überholung 2,
/// Teil 3 – AP2, Entwurf Abschnitt 3, 4 und 7): Variantenwahl an der
/// 520-dp-Schwelle (`waehleDialogVariante`), Safe-Area-Grenzen, kein
/// Scrollable und vollständige Rakete in beiden Varianten.
void gruppeErgebnisDialog() {
  group('Ergebnis-Dialog: Variantenwahl und Aufbau (AP2, AK5–AK7)', () {
    test(
      'waehleDialogVariante trennt kompakt (< 520 dp) von aufrecht (≥ 520 dp)',
      () {
        expect(
          waehleDialogVariante(519),
          ErgebnisDialogVariante.kompakt,
          reason: 'Unterhalb von 520 dp gilt die kompakte Zweispalter-Variante.',
        );
        expect(
          waehleDialogVariante(519.9),
          ErgebnisDialogVariante.kompakt,
          reason: 'Knapp unter 520 dp bleibt kompakt.',
        );
        expect(
          waehleDialogVariante(520),
          ErgebnisDialogVariante.aufrecht,
          reason: 'Ab genau 520 dp gilt die aufrechte Variante.',
        );
        for (final hoehe in const [332.0, 356.0, 370.0, 390.0, 414.0, 428.0]) {
          expect(
            waehleDialogVariante(hoehe),
            ErgebnisDialogVariante.kompakt,
            reason: 'Phone-Quer-Höhe $hoehe dp nutzt die kompakte Variante.',
          );
        }
        for (final hoehe in const [720.0, 800.0, 1120.0, 1200.0, 1840.0]) {
          expect(
            waehleDialogVariante(hoehe),
            ErgebnisDialogVariante.aufrecht,
            reason: 'Tablet-Höhe $hoehe dp nutzt die aufrechte Variante.',
          );
        }
      },
    );

    Widget baueDialog({Widget? abzeichen, VoidCallback? beimNochmal}) =>
        MaterialApp(
          theme: buildAppTheme(),
          home: ServiceScope(
            sound: FakeSoundService(),
            sprache: FakeSpeechService(),
            child: ScreenScaffold(
              body: const SizedBox.expand(),
              overlay: BelohnungsOverlay(
                sterne: 3,
                xpGewinn: 40,
                centGewinn: 50,
                beimNochmal: beimNochmal,
                abzeichen: abzeichen,
              ),
            ),
          ),
        );

    testWidgets(
      'Schwellenprobe 519 dp vs. 520 dp: kompakt legt Rakete links in die Karte, aufrecht 12 dp darüber – ohne Scrollable und ohne Overflow',
      (tester) async {
        // 519 dp verfügbar → kompakt.
        final waechterKompakt = LayoutWaechter();
        addTearDown(waechterKompakt.stoppen);
        alsAufloesung(tester, const Size(844, 519));
        await tester.pumpWidget(baueDialog(beimNochmal: () {}));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(
          find.byType(Scrollable),
          findsNothing,
          reason: 'Kompakter Dialog braucht kein Scrollable.',
        );
        final dialogKompakt = tester.getRect(
          find.byKey(const Key('ergebnis-dialog')),
        );
        final karteKompakt = tester.getRect(
          find.byKey(const Key('belohnung_karte')),
        );
        final raketeKompakt = tester.getRect(
          find.byKey(const Key('dialog-rakete')),
        );
        final titelKompakt = tester.getRect(
          find.byKey(const Key('belohnung_titel')),
        );
        expect(
          liegtIn(raketeKompakt, karteKompakt),
          isTrue,
          reason: 'Bei 519 dp (kompakt) liegt die Rakete vollständig auf der Karte.',
        );
        expect(
          liegtIn(raketeKompakt, dialogKompakt),
          isTrue,
          reason: 'Rakete liegt vollständig im Dialog.',
        );
        expect(
          raketeKompakt.right,
          lessThanOrEqualTo(titelKompakt.left + 0.5),
          reason: 'Zweispalter: Rakete links neben dem Titel.',
        );
        expect(
          karteKompakt.width,
          lessThanOrEqualTo(ergebnisDialogKompaktMaxBreite + 0.5),
          reason: 'Kompakte Karte höchstens 560 dp breit.',
        );
        expect(
          tester.getRect(find.byKey(const Key('dialog-nochmal'))).height,
          greaterThanOrEqualTo(AppTouch.comfort - 0.5),
          reason: 'Nochmal-Knopf mindestens 56 dp hoch.',
        );
        expect(
          tester.getRect(find.byKey(const Key('dialog-weiter'))).height,
          greaterThanOrEqualTo(AppTouch.comfort - 0.5),
          reason: 'Weiter-Knopf mindestens 56 dp hoch.',
        );
        waechterKompakt.pruefen();

        // 520 dp verfügbar (auch mit Sparabenteuer-Abzeichen) → aufrecht.
        final waechterAufrecht = LayoutWaechter();
        addTearDown(waechterAufrecht.stoppen);
        alsAufloesung(tester, const Size(844, 520));
        await tester.pumpWidget(
          baueDialog(
            beimNochmal: () {},
            abzeichen: const SymbolBild(
              Symbol.geschenk,
              key: Key('ziel_erreicht'),
              groesse: 64,
            ),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(
          find.byType(Scrollable),
          findsNothing,
          reason: 'Aufrechter Dialog braucht kein Scrollable.',
        );
        final dialogAufrecht = tester.getRect(
          find.byKey(const Key('ergebnis-dialog')),
        );
        final karteAufrecht = tester.getRect(
          find.byKey(const Key('belohnung_karte')),
        );
        final raketeAufrecht = tester.getRect(
          find.byKey(const Key('dialog-rakete')),
        );
        expect(
          liegtIn(raketeAufrecht, dialogAufrecht),
          isTrue,
          reason: 'Rakete ist vollständig Teil von ergebnis-dialog.',
        );
        expect(
          karteAufrecht.top - raketeAufrecht.bottom,
          closeTo(AppSpacing.s12, 0.5),
          reason: 'Ab 520 dp (aufrecht) steht die Rakete 12 dp über der Karte.',
        );
        expect(
          liegtIn(dialogAufrecht, const Rect.fromLTWH(0, 0, 844, 520)),
          isTrue,
          reason: 'Auch am genauen Breakpoint 520 dp mit Abzeichen kein Überlauf.',
        );
        waechterAufrecht.pruefen();
      },
    );

    testWidgets(
      'Kompakter Dialog mit Abzeichen (Sparabenteuer) und ohne Nochmal-Knopf passt auf 844×390 mit Safe-Area-Insets',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, const Size(844, 390));
        tester.view.padding = const FakeViewPadding(
          left: 47,
          top: 24,
          right: 47,
          bottom: 34,
        );
        tester.view.viewPadding = const FakeViewPadding(
          left: 47,
          top: 24,
          right: 47,
          bottom: 34,
        );
        addTearDown(tester.view.resetPadding);
        addTearDown(tester.view.resetViewPadding);

        await tester.pumpWidget(
          baueDialog(
            abzeichen: const SymbolBild(
              Symbol.geschenk,
              key: Key('ziel_erreicht'),
              groesse: 64,
            ),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        const safeArea = Rect.fromLTRB(47, 24, 844 - 47, 390 - 34);
        final dialog = tester.getRect(find.byKey(const Key('ergebnis-dialog')));
        final rakete = tester.getRect(find.byKey(const Key('dialog-rakete')));
        final abzeichenRect = tester.getRect(
          find.byKey(const Key('ziel_erreicht')),
        );
        expect(find.byType(Scrollable), findsNothing);
        expect(
          liegtIn(dialog, safeArea),
          isTrue,
          reason: 'Dialog ($dialog) liegt vollständig in SafeArea ($safeArea).',
        );
        expect(
          liegtIn(rakete, dialog),
          isTrue,
          reason: 'Rakete liegt vollständig im Dialog.',
        );
        expect(
          liegtIn(abzeichenRect, dialog),
          isTrue,
          reason: 'Abzeichen liegt vollständig im Dialog.',
        );
        expect(
          ueberlappenSichtbar(rakete, abzeichenRect),
          isFalse,
          reason: 'Rakete überlappt das Abzeichen nicht.',
        );
        expect(
          find.byKey(const Key('dialog-weiter')).hitTestable(),
          findsOneWidget,
          reason: 'Weiter-Knopf ist ohne Scrollen treffbar.',
        );
        waechter.pruefen();
      },
    );

    testWidgets(
      'Belohnung mit Geldgewinn zeigt im Geld-Chip (belohnung_geld) dieselbe '
      'Münze wie die Geld-Anzeige des HUD statt des Sparschweins – 28 dp '
      'kompakt, 40 dp aufrecht (Issue „Belohnungsgeld zeigt ein Sparschwein, '
      'landet aber im Geldbeutel“, AK1)',
      (tester) async {
        /// HUD und Belohnungsfenster gemeinsam – wie im Minispiel, wo die
        /// Kopfzeile mit dem Geld-Chip unter dem Overlay steht.
        Widget baum(GameState stand) => MaterialApp(
          theme: buildAppTheme(),
          home: ServiceScope(
            sound: FakeSoundService(),
            sprache: FakeSpeechService(),
            child: ZustandScope(
              spielstand: stand,
              child: ScreenScaffold(
                body: const Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.s8),
                    child: HudBar(),
                  ),
                ),
                overlay: BelohnungsOverlay(
                  sterne: 3,
                  xpGewinn: 40,
                  centGewinn: 30,
                ),
              ),
            ),
          ),
        );

        String bildPfad(Key bereich) =>
            (tester
                        .widget<Image>(
                          find.descendant(
                            of: find.byKey(bereich),
                            matching: find.byType(Image),
                          ),
                        )
                        .image
                    as AssetImage)
                .assetName;

        // (kompakt: 844×390 → 28 dp) und (aufrecht: 1920×1200 → 40 dp).
        for (final (name, groesse, expected) in const [
          ('kompakt', Size(844, 390), Size(28, 28)),
          ('aufrecht', Size(1920, 1200), Size(40, 40)),
        ]) {
          alsAufloesung(tester, groesse);
          await tester.pumpWidget(
            baum(GameState(taschengeldCent: 230, persistenz: null)),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));

          expect(
            bildPfad(const Key('hud_geld')),
            'assets/images/muenze_symbol.png',
            reason: '$name: Referenz – so rendert CoinChip im HUD die Münze.',
          );
          expect(
            bildPfad(const Key('belohnung_geld')),
            bildPfad(const Key('hud_geld')),
            reason:
                '$name (AK1): Der Geld-Chip der Belohnung zeigt dasselbe '
                'Münz-Bild wie die Geld-Anzeige oben.',
          );
          expect(
            find.descendant(
              of: find.byKey(const Key('belohnung_geld')),
              matching: find.byWidgetPredicate(
                (w) => w is SymbolBild && w.symbol == Symbol.sparschwein,
              ),
            ),
            findsNothing,
            reason:
                '$name (AK1): Kein Sparschwein neben dem Geldgewinn – er '
                'wird als Taschengeld gebucht, nicht ins Sparschwein.',
          );
          expect(
            tester.getSize(
              find.descendant(
                of: find.byKey(const Key('belohnung_geld')),
                matching: find.byType(Image),
              ),
            ),
            expected,
            reason: '$name (AK1): Größe der Münze unverändert ($expected).',
          );
        }
      },
    );
  });
}

/// Reine Check-Helfer für Überlappungen nicht bedienbarer Elemente,
/// Dialog-Überlauf und Phone-Quer-Prüfgrößen (UI-Überholung 2, Teil 3 – AP4,
/// Entwurf Abschnitt 7, Akzeptanzkriterien 10 und 11): ohne Widget-Baum prüfbar.
void gruppeLayoutCheck() {
  group('Layout-Check: Reine Funktionen für Überlappung & Dialog-Überlauf (AP4, AK10/AK11)', () {
    test(
      'rechteckeUeberlappen und istRandberuehrung: reine Randberührung gilt nicht als Überlappung',
      () {
        const links = Rect.fromLTWH(10, 20, 100, 50); // right=110, bottom=70
        const rechtsBuendig = Rect.fromLTWH(110, 20, 100, 50);
        const untenBuendig = Rect.fromLTWH(10, 70, 100, 50);
        const eckeBuendig = Rect.fromLTWH(110, 70, 50, 50);
        const getrennt = Rect.fromLTWH(130, 20, 100, 50);
        const minikante = Rect.fromLTWH(109.6, 20, 100, 50); // 0,4 dp ≤ 0,5 dp
        const ueberlappend = Rect.fromLTWH(105, 20, 100, 50); // 5×50 dp

        expect(
          rechteckeUeberlappen(links, rechtsBuendig),
          isFalse,
          reason: 'Horizontale Kante an Kante gilt nicht als Überlappung.',
        );
        expect(
          istRandberuehrung(links, rechtsBuendig),
          isTrue,
          reason: 'Horizontale Kante an Kante ist eine reine Randberührung.',
        );
        expect(
          rechteckeUeberlappen(links, untenBuendig),
          isFalse,
          reason: 'Vertikale Kante an Kante gilt nicht als Überlappung.',
        );
        expect(
          istRandberuehrung(links, untenBuendig),
          isTrue,
          reason: 'Vertikale Kante an Kante ist eine reine Randberührung.',
        );
        expect(
          rechteckeUeberlappen(links, eckeBuendig),
          isFalse,
          reason: 'Eckenberührung gilt nicht als Überlappung.',
        );
        expect(
          rechteckeUeberlappen(links, getrennt),
          isFalse,
          reason: 'Getrennte Rechtecke überlappen nicht.',
        );
        expect(
          istRandberuehrung(links, getrennt),
          isFalse,
          reason: '20 dp Abstand ist keine Randberührung.',
        );
        expect(
          rechteckeUeberlappen(links, minikante),
          isFalse,
          reason: 'Rundungsabweichung ≤ 0,5 dp gilt nicht als Überlappung.',
        );
        expect(
          rechteckeUeberlappen(links, ueberlappend),
          isTrue,
          reason: '5×50 dp Überschneidung muss als Überlappung gemeldet werden.',
        );
        expect(
          istRandberuehrung(links, ueberlappend),
          isFalse,
          reason: 'Echte Überlappung ist keine bloße Randberührung.',
        );
        expect(
          rechteckeUeberlappen(links, Rect.zero),
          isFalse,
          reason: 'Leeres Rechteck überlappt nichts.',
        );
      },
    );

    test(
      'ueberlappungsCheckNichtBedienbar und kistenUeberLeisteCheck: sauberes Layout still, Gegenproben schlagen an',
      () {
        // Sauberes Phone-Quer-Layout (844×390 mit Safe Area 47/24/34):
        // Kisten enden bei y=280, Fußzeile beginnt bei y=288 (Chip, Rakete, Leiste).
        const kisten = <String, Rect>{
          'kiste-5': Rect.fromLTWH(100, 176, 144, 104),
          'kiste-50': Rect.fromLTWH(256, 176, 144, 104),
          'kiste-100': Rect.fromLTWH(412, 176, 144, 104),
          'kiste-1000': Rect.fromLTWH(568, 176, 144, 104),
        };
        const rasterSauber = Rect.fromLTWH(100, 176, 612, 104);
        const fusszeileSauber = <String, Rect>{
          'Fortschritts-Chip': Rect.fromLTWH(59, 300, 110, 40),
          'Rakete': Rect.fromLTWH(181, 288, 56, 64),
          'Hinweis-Leiste': Rect.fromLTWH(245, 296, 540, 48),
        };
        expect(
          ueberlappungsCheckNichtBedienbar(
            nichtBedienbar: fusszeileSauber,
            ziele: kisten,
          ),
          isEmpty,
          reason: 'Sauberes Layout ohne Überlappung liefert keine Befunde.',
        );
        expect(
          kistenUeberLeisteCheck(
            kistenRaster: rasterSauber,
            hinweisLeiste: fusszeileSauber['Hinweis-Leiste']!,
          ),
          isEmpty,
          reason: 'Kisten-Raster endet oberhalb der Hinweis-Leiste.',
        );
        // Randberührung (Raster-Unterkante == Leisten-Oberkante) gilt nicht als Fehler.
        expect(
          kistenUeberLeisteCheck(
            kistenRaster: const Rect.fromLTWH(100, 176, 612, 120),
            hinweisLeiste: const Rect.fromLTWH(245, 296, 540, 48),
          ),
          isEmpty,
          reason: 'Kante an Kante (y=296) gilt nicht als Überlappung.',
        );

        // Gegenprobe 1 (Screenshot 3 aus Issue #63): Hinweis-Leiste liegt über
        // der unteren Hälfte aller vier Kisten, Rakete überlappt linken Rand von kiste-5.
        const leisteUeberKisten = Rect.fromLTWH(140, 240, 620, 64);
        const raketeUeberKiste5 = Rect.fromLTWH(80, 230, 56, 64);
        const chipUeberRakete = Rect.fromLTWH(40, 245, 70, 40);
        final befundeUeberlappt = ueberlappungsCheckNichtBedienbar(
          nichtBedienbar: const {
            'Hinweis-Leiste': leisteUeberKisten,
            'Rakete': raketeUeberKiste5,
            'Fortschritts-Chip': chipUeberRakete,
          },
          ziele: kisten,
        );
        expect(
          befundeUeberlappt.where((b) => b.contains('Hinweis-Leiste')),
          hasLength(4),
          reason: 'Hinweis-Leiste über allen vier Kisten meldet alle vier.',
        );
        expect(
          befundeUeberlappt.any(
            (b) => b.contains('Rakete') && b.contains('kiste-5'),
          ),
          isTrue,
          reason: 'Rakete über kiste-5 wird gemeldet.',
        );
        expect(
          befundeUeberlappt.any(
            (b) => b.contains('Fortschritts-Chip') && b.contains('Rakete'),
          ),
          isTrue,
          reason: 'Fortschritts-Chip über Rakete wird paarweise gemeldet.',
        );
        expect(
          kistenUeberLeisteCheck(
            kistenRaster: rasterSauber,
            hinweisLeiste: leisteUeberKisten,
          ),
          isNotEmpty,
          reason: 'Kisten-Raster ragt unter die Hinweis-Leiste → Befund.',
        );
      },
    );

    test(
      'dialogUeberlaufCheck und dialogInhaltUndRaketeCheck: sauber still, Überlauf und halbe Rakete schlagen an',
      () {
        const phoneGroesse = Size(844, 390);
        const phoneInsets = phoneQuerSafeAreaInsets; // 47 / 24 / 47 / 34
        // Erlaubte Fläche: x ∈ [47, 797], y ∈ [24, 356].

        // Sauberer kompakter Phone-Quer-Dialog (Rakete links in der Karte).
        const dialogSauber = Rect.fromLTWH(142, 72, 560, 236); // bottom=308 ≤ 356
        const raketeInKarte = Rect.fromLTWH(158, 118, 108, 144);
        const inhalteSauber = <String, Rect>{
          'Titel': Rect.fromLTWH(340, 88, 160, 32),
          'Nochmal': Rect.fromLTWH(282, 236, 196, 56),
          'Weiter!': Rect.fromLTWH(490, 236, 196, 56),
        };
        expect(
          dialogInhaltUndRaketeCheck(
            dialog: dialogSauber,
            karte: dialogSauber,
            bildschirm: phoneGroesse,
            insets: phoneInsets,
            rakete: raketeInKarte,
            inhalte: inhalteSauber,
          ),
          isEmpty,
          reason: 'Kompakter Dialog innerhalb der Safe Area ist ohne Befund.',
        );

        // Exakt bündig auf den Safe-Area-Grenzen: erlaubt.
        expect(
          dialogUeberlaufCheck(
            dialog: const Rect.fromLTRB(47, 24, 797, 356),
            bildschirm: phoneGroesse,
            insets: phoneInsets,
          ),
          isEmpty,
          reason: 'Exakt innerhalb der Safe Area (24..356) ist erlaubt.',
        );

        // Gegenprobe 1 (Screenshot 1 aus Issue #63): Dialog bündig am
        // Bildschirmrand (untere Kante 390 > 390 − 34 = 356), Home-Balken verletzt.
        final buendigAmRand = dialogUeberlaufCheck(
          dialog: const Rect.fromLTWH(142, 30, 560, 360),
          bildschirm: phoneGroesse,
          insets: phoneInsets,
        );
        expect(
          buendigAmRand.any((b) => b.contains('untere Kante')),
          isTrue,
          reason: 'Untere Dialog-Kante 390 > 356 (Home-Balken) muss anschlagen.',
        );

        // Gegenprobe 2 (Screenshot 2 aus Issue #63): Dialog ragt über die
        // Bildschirm-Unterkante hinaus (bottom=440), Rakete von Statusleiste
        // abgeschnitten (top=6 < 24) und halb hinter der Karte.
        final ueberlauf = dialogInhaltUndRaketeCheck(
          dialog: const Rect.fromLTWH(142, 6, 560, 434),
          karte: const Rect.fromLTWH(142, 90, 560, 350),
          bildschirm: phoneGroesse,
          insets: phoneInsets,
          rakete: const Rect.fromLTWH(366, 6, 112, 120), // ragt 36 dp in Karte!
          inhalte: const {
            'Nochmal': Rect.fromLTWH(180, 370, 200, 56),
            'Weiter!': Rect.fromLTWH(400, 370, 200, 56),
          },
        );
        expect(
          ueberlauf.any((b) => b.contains('untere Kante')),
          isTrue,
          reason: 'Dialog-Überlauf unten muss anschlagen.',
        );
        expect(
          ueberlauf.any(
            (b) => b.contains('Dialog-Rakete') && b.contains('obere Kante'),
          ),
          isTrue,
          reason: 'Von der Statusleiste abgeschnittene Rakete muss anschlagen.',
        );
        expect(
          ueberlauf.any((b) => b.contains('halb hinter/über')),
          isTrue,
          reason: 'Rakete halb hinter der Karte muss anschlagen.',
        );
      },
    );

    test(
      'Prüfgrößen: drei Phone-Quer-Größen (844×390, 926×428, 736×414) mit Insets 47/24/34, Tablet-Liste unverändert',
      () {
        expect(
          pruefgroessen.map((p) => p.name).toList(),
          ['quer_1280x800', 'quer_1920x1200'],
          reason: 'Bestehende Tablet-Prüfgrößen bleiben unverändert (Anf. 12).',
        );
        expect(
          phoneQuerGroessen.map((p) => p.name).toList(),
          ['quer_844x390', 'quer_926x428', 'quer_736x414'],
          reason: 'Alle drei Phone-Quer-Größen aus der Spezifikation (AK11).',
        );
        for (final g in phoneQuerGroessen) {
          expect(
            g.insets,
            const EdgeInsets.fromLTRB(47, 24, 47, 34),
            reason: '${g.name}: konservative Safe-Area-Insets 47/24/34 dp.',
          );
          expect(
            g.groesse.width,
            greaterThan(g.groesse.height),
            reason: '${g.name} ist Querformat.',
          );
        }
        expect(
          siebenPruefgroessen,
          hasLength(7),
          reason: 'Vier Tablet-Größen plus drei Phone-Quer-Größen.',
        );
      },
    );
  });
}

/// Platzierungsregel der Level-Feier (Issue „Level-Aufstieg-Feier im
/// Querformat: Rakete verdeckt Kopfzeile“, AP1 – Akzeptanzkriterien 1 und 2):
/// Die Karte steht bei ausreichend Platz vertikal mittig, bei knappem Platz
/// schiebt die Klemmregel die Gruppe unter die Kopfzeile, und die
/// Mindestabstände halten in beiden Querformat-Größen und im Hochformat.
void gruppeFeierLayout() {
  /// Höhe der Karte (gemessen: rund 340 dp mit 72 dp Innenabstand oben).
  const kartenHoehe = 340.0;

  /// Gruppenhöhe aus Kartenhöhe: Kosmo (110), Luft zur Karte (12 + 55 – die
  /// Rakete sitzt dazwischen) kommen dazu.
  double gruppe(double karte) => karte + FeierLayout.vorDerKarte;

  group('Karte vertikal mittig (AK1)', () {
    test('Bei ausreichend Platz liegt die Karte genau in der Mitte zwischen Kopfzeile und unterem Rand', () {
      const query = FeierLayoutQuery(
        kopfzeileUnten: 76, // Statusleiste 0 + Kopfhöhe 76 (Tablet)
        bildUnten: 800,
        gruppenHoehe: 340 + 177, // Karte 340, Kosmo 110, Luft 12, Überstand 55
      );
      final werte = berechneFeierLayout(query);
      expect(
        werte.kartenOben,
        closeTo(268, 0.01),
        reason: 'Fläche 76–800 (724 dp), Karte 340 dp: (724 − 340) / 2 = 192 '
            'dp über der Kopfzeile → Karte von 268 bis 608.',
      );
      expect(
        (werte.kartenOben + werte.kartenUnten(query.gruppenHoehe)) / 2,
        closeTo((76 + 800) / 2, 0.01),
        reason: 'Die Kartenmitte liegt in der Flächenmitte (438).',
      );
      expect(
        werte.gruppenOben,
        closeTo(268 - 177, 0.01),
        reason: 'Kosmo beginnt 177 dp über der Karte (110 Kosmo + 12 Luft + 55 Rakete).',
      );
      expect(
        werte.raketeOben,
        closeTo(268 - 55, 0.01),
        reason: 'Die Rakete ragt 55 dp über die Kartenoberkante.',
      );
    });

    test('Die Regel hängt nur von der Fläche ab: mehr Platz darunter verschiebt die Karte mit der Mitte', () {
      for (final bildUnten in [1189.0, 1232.0, 1920.0]) {
        final werte = berechneFeierLayout(
          FeierLayoutQuery(
            kopfzeileUnten: 76,
            bildUnten: bildUnten,
            gruppenHoehe: gruppe(kartenHoehe),
          ),
        );
        final mitte = (werte.kartenOben + werte.kartenUnten(gruppe(kartenHoehe))) / 2;
        expect(
          mitte,
          closeTo((76 + bildUnten) / 2, 0.01),
          reason: 'Bildhöhe $bildUnten: Die Kartenmitte ${mitte.toStringAsFixed(1)} '
              'liegt in der Flächenmitte.',
        );
      }
    });
  });

  group('Klemmregel (AK1, AK2)', () {
    test('Bei knappem Platz schiebt die Regel die Gruppe so weit nach unten, dass Kosmo und Rakete die Kopfzeile freihalten', () {
      // Fläche 76–640 (564 dp): Zentriert läge die Karte bei 188, Kosmo
      // damit bei 11 – mitten in der Kopfzeile (bis 76).
      const query = FeierLayoutQuery(
        kopfzeileUnten: 76,
        bildUnten: 640,
        gruppenHoehe: 340 + 177,
      );
      final werte = berechneFeierLayout(query);
      expect(
        werte.kartenOben,
        closeTo(265, 0.01),
        reason: 'Karte bei 76 + 12 + 177 = 265: Kosmo hat 12 dp Luft zur '
            'Kopfzeile.',
      );
      expect(
        werte.gruppenOben - query.kopfzeileUnten,
        greaterThanOrEqualTo(FeierLayout.minAbstandKopfzeile),
        reason: 'Kosmo hält den Mindestabstand zur Kopfzeile.',
      );
      expect(
        werte.raketeOben - query.kopfzeileUnten,
        greaterThanOrEqualTo(FeierLayout.minAbstandKopfzeile),
        reason: 'Die Regel des Entwurfs (kartenOben − 55 ≥ kopfzeileUnten + 12) '
            'ist enthalten: Die Rakete hält Luft zur Kopfzeile.',
      );
      expect(
        werte.kartenUnten(query.gruppenHoehe) + FeierLayout.minAbstandUnten,
        lessThanOrEqualTo(query.bildUnten + 0.01),
        reason: 'Die Karte hält unten weiterhin 12 dp Luft (605 + 12 ≤ 640).',
      );
    });

    test('Passt beides nicht, geht die Kopfzeile vor: Die Gruppe wird nicht zurück unter die Kopfzeile gezogen', () {
      // Fläche 76–500 (424 dp) ist für Kopfzeilen-Abstand und Kartenende zu
      // kurz (die Gruppe bräuchte 12 + 177 + 340 + 12 = 541 dp).
      const query = FeierLayoutQuery(
        kopfzeileUnten: 76,
        bildUnten: 500,
        gruppenHoehe: 340 + 177,
      );
      final werte = berechneFeierLayout(query);
      expect(
        werte.kartenOben,
        closeTo(265, 0.01),
        reason: 'Die Kopfzeilen-Regel (der Fehler aus dem Issue) geht vor; '
            'die Karte ragt dann unten aus dem Bild – auf den Zielgrößen '
            'kommt es nicht dazu.',
      );
      expect(
        werte.raketeOben,
        closeTo(265 - 55, 0.01),
        reason: 'Die Rakete sitzt weiter auf der Kartenoberkante.',
      );
    });
  });

  group('Mindestabstände auf den Prüfgrößen (AK1, AK2, AK5)', () {
    test('In 1280×800, 2576×1189, 1920×1200 und im Hochformat halten Kosmo, Rakete und Karte ihre Abstände', () {
      const groessen = <(String, double, double)>[
        ('quer_1280x800', 76, 800),
        ('quer_2576x1189', 76, 1189),
        ('quer_1920x1200', 76, 1200),
        ('hoch_800x1280 (mit Systemleisten 32/48)', 32 + 76, 1280 - 48),
        ('hoch_1200x1920 (mit Systemleisten 32/48)', 32 + 76, 1920 - 48),
      ];
      for (final (name, kopfzeileUnten, bildUnten) in groessen) {
        final werte = berechneFeierLayout(
          FeierLayoutQuery(
            kopfzeileUnten: kopfzeileUnten,
            bildUnten: bildUnten,
            gruppenHoehe: gruppe(kartenHoehe),
          ),
        );
        expect(
          werte.gruppenOben - kopfzeileUnten,
          greaterThanOrEqualTo(FeierLayout.minAbstandKopfzeile),
          reason: '$name: Kosmo hält 12 dp Luft zur Kopfzeile.',
        );
        expect(
          werte.raketeObenStart - kopfzeileUnten,
          greaterThanOrEqualTo(FeierLayout.minAbstandKopfzeile),
          reason: '$name: Auch am Start der Animation (10 dp tiefer) hält die '
              'Rakete 12 dp Luft zur Kopfzeile.',
        );
        expect(
          werte.kartenUnten(gruppe(kartenHoehe)) + FeierLayout.minAbstandUnten,
          lessThanOrEqualTo(bildUnten),
          reason: '$name: Die Karte (mit „Weiter!“) endet 12 dp über dem '
              'unteren Rand.',
        );
        expect(
          werte.kartenOben,
          closeTo(kopfzeileUnten + (bildUnten - kopfzeileUnten - kartenHoehe) / 2, 0.01),
          reason: '$name: Genug Platz – die Karte steht mittig, ohne Klemme.',
        );
      }
    });
  });

  group('Konstanten (AK2)', () {
    test('Die Rakete ist ein Halbbadge (55 dp über der Karte) und lässt dem ersten Text Luft', () {
      expect(
        FeierLayout.raketeGroesse,
        110,
        reason: 'Die Rakete ist 110 dp klein (Issue: „etwa 110 dp“).',
      );
      expect(
        FeierLayout.raketeUeberstand,
        FeierLayout.raketeGroesse / 2,
        reason: 'Die halbe Rakete ragt über die Kartenoberkante.',
      );
      expect(
        FeierLayout.kartenInnenOben - FeierLayout.raketeUeberstand,
        greaterThanOrEqualTo(17),
        reason: 'Am Anker bleiben 17 dp zwischen der Rakete und dem ersten '
            'Text.',
      );
      expect(
        FeierLayout.kartenInnenOben -
            FeierLayout.raketeUeberstand -
            FeierLayout.raketeKorridor,
        greaterThan(0),
        reason: 'Am Start der Animation (Rakete 10 dp tiefer) überdeckt die '
            'Rakete den ersten Text nicht.',
      );
      expect(
        FeierLayout.minAbstandKopfzeile - FeierLayout.raketeKorridor,
        greaterThan(0),
        reason: 'Am Start der Animation (10 dp tiefer als der Anker) bleibt '
            'die Luft zur Kopfzeile positiv.',
      );
      expect(
        FeierLayout.kosmoAbstand,
        greaterThanOrEqualTo(FeierLayout.raketeKorridor),
        reason: 'Kosmo sitzt über der Rakete; die Rakete bewegt sich nie in '
            'Kosmo hinein.',
      );
    });

    test('Die Kartenbreite ist gedeckelt und passt neben Kosmo in die schmalste Prüfgröße', () {
      expect(
        FeierLayout.kartenMaxBreite,
        560,
        reason: 'Obergrenze der Kartenbreite (Entwurf).',
      );
      expect(
        FeierLayout.kartenMaxBreite,
        lessThan(1280),
        reason: 'Die Karte passt in die Breite der kleinsten Prüfgröße.',
      );
    });

    test('raketeOben senkt die Rakete um höchstens den Korridor', () {
      expect(FeierLayout.raketeOben(300), 245, reason: 'Anker: 55 über der Karte.');
      expect(
        FeierLayout.raketeOben(300, hub: 10),
        255,
        reason: 'Start: 10 dp unter dem Anker.',
      );
      expect(
        FeierLayout.raketeOben(300, hub: 40),
        255,
        reason: 'Mehr als der Korridor wird begrenzt.',
      );
      expect(
        FeierLayout.raketeOben(300, hub: -5),
        245,
        reason: 'Über den Anker hinaus gibt es keine Bewegung.',
      );
    });
  });
}

/// Eltern-Bereich hinter der Erwachsenen-Sperre (Issue „Eltern-Bereich mit
/// Erwachsenen-Sperre, Ton-Schalter und Alter fehlt“, AP1): Sperre und
/// Eltern-Seite als Bausteine – Aufgabenziehung, Ziffernfeld, Fehlerzähler,
/// Schließen nach drei Fehlern und Alters-Picker. Den echten Weg über die
/// App (Knopf „Für Eltern“ → Sperre → Eltern-Seite → Neustart) prüft die
/// Gruppe „AP3 – Alter später ändern“ in `kern_modell_test.dart`.
void gruppeElternBereich() {
  group('Sperre: Rechenaufgabe a × b mit Faktoren 12–19 (AK2)', () {
    test('zieheAufgabe liefert für 200 Seeds beide Faktoren aus 12–19, '
        'verschieden, und mit demselben Seed dieselbe Aufgabe', () {
      for (var seed = 0; seed < 200; seed++) {
        final aufgabe = zieheAufgabe(math.Random(seed));
        expect(aufgabe.a, inInclusiveRange(12, 19),
            reason: 'Seed $seed: Faktor a liegt in 12–19.');
        expect(aufgabe.b, inInclusiveRange(12, 19),
            reason: 'Seed $seed: Faktor b liegt in 12–19.');
        expect(aufgabe.b, isNot(aufgabe.a),
            reason: 'Seed $seed: Die Faktoren sind verschieden.');
        expect(zieheAufgabe(math.Random(seed)), aufgabe,
            reason: 'Seed $seed: derselbe Seed zieht dieselbe Aufgabe.');
      }
    });

    test('Über 10 000 Ziehungen kommt jede Zahl 12–19 vor, Mittelwert und '
        'Extreme liegen im Zielbereich (keine Schieflage des Zufalls)', () {
      const ziehungen = 10000;
      final random = math.Random(2026);
      final a = <int>[];
      final b = <int>[];
      for (var i = 0; i < ziehungen; i++) {
        final aufgabe = zieheAufgabe(random);
        a.add(aufgabe.a);
        b.add(aufgabe.b);
      }
      for (final reihe in [a, b]) {
        final mittel = reihe.reduce((x, y) => x + y) / reihe.length;
        expect(mittel, closeTo(15.5, 0.1),
            reason: 'Mittelwert der Faktoren liegt nahe 15,5 (12–19).');
        expect(reihe.reduce(math.min), 12, reason: 'Das Minimum ist 12.');
        expect(reihe.reduce(math.max), 19, reason: 'Das Maximum ist 19.');
        for (var wert = 12; wert <= 19; wert++) {
          expect(reihe.contains(wert), isTrue,
              reason: 'Jede Zahl 12–19 kommt vor ($wert fehlt).');
        }
      }
      for (var i = 0; i < ziehungen; i++) {
        if (a[i] == b[i]) {
          fail('Ziehung $i: gleiche Faktoren ${a[i]} × ${b[i]}.');
        }
      }
    });

    test('SperreAufgabe rechnet Lösung und Aufgabentext', () {
      const aufgabe = SperreAufgabe(17, 14);
      expect(aufgabe.loesung, 238);
      expect(aufgabe.text, '17 × 14');
      expect(aufgabe, const SperreAufgabe(17, 14));
      expect(aufgabe.hashCode, const SperreAufgabe(17, 14).hashCode);
      expect(aufgabe.toString(), 'SperreAufgabe(17 × 14)');
    });
  });

  group('Sperre-Screen mit festem Seed (AK2, AK3)', () {
    /// Startet eine Mini-App: eine Heimat-Seite mit einem Knopf, der die
    /// Sperre über ihre Route öffnet, dazu die Route der Eltern-Seite – wie
    /// in der App ersetzt die richtige Lösung die Sperre durch die Seite.
    Future<(FakeSoundService, FakeSpeechService)> appBauen(
      WidgetTester tester, {
      math.Random? random,
      GameState? stand,
      void Function(WidgetTester)? viewport,
    }) async {
      if (viewport != null) viewport(tester);
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await tester.pumpWidget(
        ServiceScope(
          sound: sound,
          sprache: sprache,
          child: ZustandScope(
            spielstand: stand ?? GameState(persistenz: null),
            child: MaterialApp(
              home: Scaffold(
                key: const Key('heim'),
                body: Builder(
                  builder: (context) => Center(
                    child: TextButton(
                      key: const Key('oeffnen'),
                      onPressed: () => Navigator.of(context)
                          .pushNamed(MrRoutes.elternSperre),
                      child: const Text('Sperre öffnen'),
                    ),
                  ),
                ),
              ),
              routes: {
                MrRoutes.elternSperre: (_) =>
                    SperreScreen(random: random, sound: sound),
                MrRoutes.elternBereich: (_) => ElternScreen(sound: sound),
              },
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('oeffnen')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(SperreScreen.schluessel), findsOneWidget,
          reason: 'Die Sperre ist geöffnet.');
      return (sound, sprache);
    }

    /// Die Aufgabe, die die Sperre gerade zeigt: (a, b).
    (int, int) aufgabe(WidgetTester tester) {
      final teile = tester
          .widget<Text>(find.byKey(SperreScreen.aufgabeSchluessel))
          .data!
          .split(' × ');
      return (int.parse(teile[0]), int.parse(teile[1]));
    }

    /// Die getippte Eingabe (oder den Platzhalter, wenn leer).
    String eingabe(WidgetTester tester) => tester
        .widget<Text>(find.byKey(SperreScreen.eingabeTextSchluessel))
        .data!;

    /// Tippt die [ziffern] der Reihe nach (ohne „OK“).
    Future<void> tippe(WidgetTester tester, String ziffern) async {
      for (final z in ziffern.split('')) {
        await tester.tap(find.byKey(Ziffernfeld.zifferSchluessel(int.parse(z))));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> ok(WidgetTester tester) async {
      await tester.tap(find.byKey(Ziffernfeld.okSchluessel));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    }

    testWidgets('Der Screen zeigt genau die Aufgabe des injizzierten Zufalls '
        '(Seed 7) mit Einleitung, Eingabezeile und Ziffernfeld 1–9, Löschen, '
        '0, OK', (tester) async {
      alsAufloesung(tester, const Size(1280, 800));
      await appBauen(tester, random: math.Random(7));

      final erwartet = zieheAufgabe(math.Random(7));
      expect(find.text(SperreScreen.einleitung), findsOneWidget,
          reason: 'Die Einleitung „Wie viel ist“ steht über der Aufgabe.');
      expect(find.text(erwartet.text), findsOneWidget,
          reason: 'Mit festem Seed steht die gezogene Aufgabe im Bild '
              '(AK2, Determinismus für Goldens und Tests).');
      expect(find.text(SperreScreen.titel), findsOneWidget,
          reason: 'Der Titel heißt „Für Eltern“.');
      expect(find.text(SperreScreen.platzhalter), findsOneWidget,
          reason: 'Die leere Eingabezeile zeigt den Platzhalter.');
      expect(find.byKey(SperreScreen.hinweisSchluessel), findsNothing,
          reason: 'Vor dem ersten Fehler gibt es keinen Hinweis.');
      expect(find.byKey(Ziffernfeld.schluessel), findsOneWidget,
          reason: 'Das Ziffernfeld steht im Screen (AK2).');
      for (var z = 0; z <= 9; z++) {
        expect(find.byKey(Ziffernfeld.zifferSchluessel(z)).hitTestable(),
            findsOneWidget,
            reason: 'Die Ziffer $z ist eine eigene, treffbare Taste (AK2).');
      }
      expect(find.text('Löschen'), findsOneWidget,
          reason: 'Die Texttaste „Löschen“ steht im Feld.');
      expect(find.text('OK'), findsOneWidget,
          reason: 'Die Texttaste „OK“ steht im Feld.');
      expect(find.byIcon(Icons.backspace), findsNothing,
          reason: 'Keine Material-Icons im Ziffernfeld (Konventionen).');
      expect(find.byIcon(Icons.check), findsNothing,
          reason: 'Keine Material-Icons im Ziffernfeld (Konventionen).');
    });

    testWidgets('Ziffern hängen an, höchstens drei Stellen; „Löschen“ '
        'entfernt die letzte Ziffer, bei leerer Eingabe passiert nichts; '
        '„OK“ ohne Eingabe macht nichts', (tester) async {
      alsAufloesung(tester, const Size(1280, 800));
      await appBauen(tester, random: math.Random(1));
      final vorher = aufgabe(tester);

      await tippe(tester, '19');
      expect(eingabe(tester), '19', reason: 'Die Ziffern stehen in der Reihe.');
      await tippe(tester, '734');
      expect(eingabe(tester), '197',
          reason: 'Nach drei Stellen ignoriert die Sperre weitere Ziffern '
              '(19 × 18 = 342 hat höchstens drei Stellen).');

      await tester.tap(find.byKey(Ziffernfeld.loeschenSchluessel));
      await tester.pump(const Duration(milliseconds: 100));
      expect(eingabe(tester), '19', reason: '„Löschen“ entfernt die letzte.');

      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byKey(Ziffernfeld.loeschenSchluessel));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(eingabe(tester), SperreScreen.platzhalter,
          reason: 'Auch der vierte Tipp auf „Löschen“ bleibt bei leerer '
              'Eingabe – nichts passiert, kein Fehler.');

      await ok(tester);
      expect(aufgabe(tester), vorher,
          reason: '„OK“ mit leerer Eingabe wertet nichts: dieselbe Aufgabe.');
      expect(find.byKey(SperreScreen.hinweisSchluessel), findsNothing,
          reason: 'Kein Fehler gezählt.');
      expect(find.byKey(SperreScreen.schluessel), findsOneWidget,
          reason: 'Die Sperre bleibt offen.');
      expect(find.byKey(ElternScreen.schluessel), findsNothing,
          reason: 'Die Eltern-Seite ist nicht offen.');
    });

    testWidgets('Drei falsche Lösungen: nach jedem Fehler kommt eine neue '
        'Aufgabe, die Eingabe ist leer und der Hinweis nennt die restlichen '
        'Versuche; nach dem dritten schließt die Sperre – die Eltern-Seite '
        'öffnete nie (AK3)', (tester) async {
      alsAufloesung(tester, const Size(1280, 800));
      await appBauen(tester, random: math.Random(3));

      var alt = aufgabe(tester);
      for (var fehler = 1; fehler <= SperreScreen.maxFehler; fehler++) {
        await tippe(tester, '${alt.$1 * alt.$2 + 1}');
        await ok(tester);

        expect(find.byKey(ElternScreen.schluessel), findsNothing,
            reason: 'Fehler $fehler: Eine falsche Lösung öffnet nichts (AK3).');
        if (fehler < SperreScreen.maxFehler) {
          expect(find.byKey(SperreScreen.schluessel), findsOneWidget,
              reason: 'Fehler $fehler: Die Sperre bleibt offen.');
          expect(find.text(SperreScreen.hinweisNachFehler(fehler)),
              findsOneWidget,
              reason: 'Fehler $fehler: Der Hinweis nennt die restlichen '
                  'Versuche (${SperreScreen.hinweisNachFehler(fehler)}).');
          final neu = aufgabe(tester);
          expect(neu, isNot(alt),
              reason: 'Fehler $fehler: Nach dem Fehler kommt eine neue '
                  'Aufgabe.');
          expect(eingabe(tester), SperreScreen.platzhalter,
              reason: 'Fehler $fehler: Die Eingabe ist geleert.');
          alt = neu;
        }
      }
      expect(find.byKey(SperreScreen.schluessel), findsNothing,
          reason: 'Nach dem dritten Fehler ist die Sperre weg (AK3).');
      expect(find.byKey(const Key('heim')), findsOneWidget,
          reason: 'Die Sperre schließt zurück zum Bildschirm darunter.');
    });

    testWidgets('Die richtige Lösung ersetzt die Sperre durch die '
        'Eltern-Seite – „Zurück“ dort führt nicht erneut zur Sperre (AK4)',
        (tester) async {
      alsAufloesung(tester, const Size(1280, 800));
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz, alter: 6);
      await appBauen(tester, random: math.Random(5), stand: stand);

      final (a, b) = aufgabe(tester);
      await tippe(tester, '${a * b}');
      await ok(tester);

      expect(find.byKey(SperreScreen.schluessel), findsNothing,
          reason: 'Die Sperre weicht der Eltern-Seite.');
      expect(find.byKey(ElternScreen.schluessel), findsOneWidget,
          reason: 'Die richtige Lösung öffnet die Eltern-Seite (AK4).');
      expect(find.text('Für Eltern'), findsOneWidget,
          reason: 'Die Eltern-Seite trägt den Titel „Für Eltern“.');
      expect(find.byKey(const Key('alter_karte')), findsNothing,
          reason: 'Es ist die Eltern-Seite, nicht der frühere Charakterbogen.');
      for (final alter in wahlbareAlter) {
        expect(find.byKey(AltersPicker.schluessel(alter)), findsOneWidget,
            reason: 'Das Alter $alter ist im Alters-Picker antippbar (AK4).');
      }
      expect(find.text(ElternScreen.alterLabel), findsOneWidget,
          reason: 'Die Zeile nennt ihren Zweck: „Alter des Kindes“.');

      await tester.tap(find.byKey(ElternScreen.zurueckSchluessel));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(ElternScreen.schluessel), findsNothing,
          reason: '„Zurück“ schließt die Eltern-Seite.');
      expect(find.byKey(SperreScreen.schluessel), findsNothing,
          reason: '„Zurück“ führt nicht erneut auf die Sperre.');
      expect(find.byKey(const Key('heim')), findsOneWidget,
          reason: 'Der Bildschirm darunter ist wieder da.');
    });

    testWidgets('Die Sperre liest die Aufgabe nicht vor und spielt beim Tipp '
        'den Klick-Sound', (tester) async {
      alsAufloesung(tester, const Size(1280, 800));
      final (sound, sprache) = await appBauen(tester, random: math.Random(2));

      expect(sprache.aufrufe, isEmpty,
          reason: 'Die Aufgabe wird Kindern nicht vorgelesen (Annahme).');
      expect(sound.abgespielt, isEmpty,
          reason: 'Ohne Tipp gibt es keinen Sound.');

      await tester.tap(find.byKey(Ziffernfeld.zifferSchluessel(1)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(sound.abgespielt, [SoundEffekt.klick],
          reason: 'Der Zifferntipp spielt den kurzen Klick.');
      await tester.tap(find.byKey(Ziffernfeld.loeschenSchluessel));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(Ziffernfeld.okSchluessel));
      await tester.pump(const Duration(milliseconds: 100));
      expect(sound.abgespielt.length, 3,
          reason: 'Auch „Löschen“ und „OK“ spielen den Klick.');
      expect(sprache.aufrufe, isEmpty,
          reason: 'Auch nach Tipps bleibt die Sprachausgabe stumm.');

      await tester.tap(find.byKey(SperreScreen.zurueckSchluessel));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(SperreScreen.schluessel), findsNothing,
          reason: '„Zurück“ schließt die Sperre.');
      expect(sound.abgespielt.length, 4,
          reason: 'Auch „Zurück“ spielt den Klick.');
    });

    testWidgets('Im Phone-Querformat (844×390 mit Systemleisten) bleibt die '
        'Sperre ohne Overflow bedienbar: alle Tasten treffbar, „Löschen“ und '
        '„OK“ einzeilig, nichts überschneidet sich', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      await appBauen(tester, random: math.Random(7), viewport: (t) {
        setzePruefViewport(t, phoneQuer844);
      });
      waechter.pruefen();

      for (var z = 0; z <= 9; z++) {
        final taste = find.byKey(Ziffernfeld.zifferSchluessel(z));
        expect(taste.hitTestable(), findsOneWidget,
            reason: 'Die Ziffer $z ist treffbar.');
        expect(tester.getSize(taste).height, greaterThanOrEqualTo(AppTouch.min),
            reason: 'Die Zelle der Ziffer $z bleibt mindestens 48 dp hoch.');
      }
      for (final key in [Ziffernfeld.loeschenSchluessel, Ziffernfeld.okSchluessel]) {
        expect(find.byKey(key).hitTestable(), findsOneWidget,
            reason: 'Die Texttaste $key ist treffbar.');
      }
      for (final text in ['Löschen', 'OK']) {
        final zeilen = zeilenVon(
          tester.renderObject<RenderParagraph>(find.text(text)),
        );
        expect(zeilen, 1, reason: '„$text“ steht in einer Zeile ($zeilen).');
      }
      // Aufgabe, Eingabe und Feld überlappen sich nicht (Rechtecke über die
      // Ecken, damit die Verkleinerung durch die FittedBox mitzählt).
      final feld = tester.getRect(find.byKey(Ziffernfeld.schluessel));
      final aufgabenRect =
          tester.getRect(find.byKey(SperreScreen.aufgabeSchluessel));
      final eingabeRect =
          tester.getRect(find.byKey(SperreScreen.eingabeSchluessel));
      expect(aufgabenRect.overlaps(feld), isFalse,
          reason: 'Die Aufgabe liegt nicht unter dem Ziffernfeld.');
      expect(eingabeRect.overlaps(feld), isFalse,
          reason: 'Die Eingabezeile liegt nicht unter dem Ziffernfeld.');
      expect(aufgabenRect.overlaps(eingabeRect), isFalse,
          reason: 'Aufgabe und Eingabezeile liegen getrennt.');
      expect(feld.bottom, lessThanOrEqualTo(390 - phoneQuer844.insets.bottom),
          reason: 'Das Feld endet über der unteren Systemleiste.');
    });

    // Erkenntnis „layout-overflow-bei-maximalinhalt“: der volle Zustand der
    // Sperre – drei getippte Ziffern, der Fehler-Hinweis und das Schütteln
    // der Eingabezeile – auf der kleinsten Phone-Quer-Größe mit Safe Area.
    testWidgets(
        'Im Phone-Querformat (844×390 mit Systemleisten) bleibt die Sperre '
        'mit maximalem Inhalt ohne Overflow: drei Ziffern in der Eingabe, '
        'der Fehler-Hinweis und das Schütteln verdecken nichts und lassen '
        '„OK“ treffbar', (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      await appBauen(tester, random: math.Random(7), viewport: (t) {
        setzePruefViewport(t, phoneQuer844);
      });

      final (a, b) = aufgabe(tester);
      await tippe(tester, '${a * b + 1}');
      expect(eingabe(tester).length, SperreScreen.maxStellen,
          reason: 'Drei Stellen stehen in der Eingabe (maximaler Inhalt).');
      // „OK“ wertet falsch: Hinweis blendet ein (200 ms), Eingabe schüttelt
      // (300 ms) – während der Animationen und danach darf nichts überlaufen.
      await tester.tap(find.byKey(Ziffernfeld.okSchluessel));
      await tester.pump(const Duration(milliseconds: 100));
      waechter.pruefen();
      await tester.pump(const Duration(milliseconds: 300));
      waechter.pruefen();

      expect(find.byKey(SperreScreen.hinweisSchluessel), findsOneWidget,
          reason: 'Der Hinweis nach dem ersten Fehler steht im Screen.');
      final hinweis = tester.getRect(find.byKey(SperreScreen.hinweisSchluessel));
      final eingabeRect =
          tester.getRect(find.byKey(SperreScreen.eingabeSchluessel));
      final feld = tester.getRect(find.byKey(Ziffernfeld.schluessel));
      expect(hinweis.overlaps(eingabeRect), isFalse,
          reason: 'Hinweis und Eingabezeile liegen getrennt.');
      expect(hinweis.overlaps(feld), isFalse,
          reason: 'Der Hinweis liegt nicht unter dem Ziffernfeld.');
      expect(find.byKey(Ziffernfeld.okSchluessel).hitTestable(), findsOneWidget,
          reason: '„OK“ bleibt treffbar.');
      expect(find.byKey(SperreScreen.zurueckSchluessel).hitTestable(),
          findsOneWidget, reason: '„Zurück“ bleibt treffbar.');
      expect(tester.takeException(), isNull, reason: 'Kein Overflow.');
    });

    // Befund der Rolle Test zu #16: 844×390 dp mit den Tablet-Systemleisten
    // (32/48 dp – die Testgröße „Phone quer“ der älteren Abnahmetests) lassen
    // dem Ziffernfeld nur 214 dp; vier 48-dp-Zellen mit 8-dp-Lücke brauchen
    // aber 216 dp → „A RenderFlex overflowed by 2.0 pixels on the bottom“.
    // Der Screen muss dem Feld die Höhe freigeben (Außenpadding und Abstand
    // zur Kopfzeile schrumpfen bei knapper Höhe), das Feld selbst darf nie
    // überlaufen.
    testWidgets(
        'Auf 844×390 dp mit Tablet-Systemleisten (32/48 dp) bleibt die Sperre '
        'ohne Overflow: Das Ziffernfeld passt in die Höhe, jede Taste ist '
        'treffbar und mindestens 48 dp hoch, „Zurück“ bleibt treffbar (AK2)',
        (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      await appBauen(tester, random: math.Random(7), viewport: (t) {
        setzePruefViewport(t, phoneQuer844, insets: tabletSystemleistenInsets);
      });
      waechter.pruefen();
      expect(tester.takeException(), isNull, reason: 'Kein Overflow.');

      final feld = tester.getRect(find.byKey(Ziffernfeld.schluessel));
      expect(
        feld.bottom,
        lessThanOrEqualTo(390 - tabletSystemleistenInsets.bottom),
        reason: 'Das Feld endet über der unteren Systemleiste '
            '(${390 - tabletSystemleistenInsets.bottom} dp).',
      );
      expect(
        feld.top,
        greaterThanOrEqualTo(tabletSystemleistenInsets.top),
        reason: 'Das Feld beginnt unter der Statusleiste.',
      );
      for (var z = 0; z <= 9; z++) {
        final taste = find.byKey(Ziffernfeld.zifferSchluessel(z));
        expect(taste.hitTestable(), findsOneWidget,
            reason: 'Die Ziffer $z ist treffbar.');
        expect(tester.getSize(taste).height, greaterThanOrEqualTo(AppTouch.min),
            reason: 'Die Zelle der Ziffer $z bleibt mindestens 48 dp hoch.');
      }
      for (final key in [Ziffernfeld.loeschenSchluessel, Ziffernfeld.okSchluessel]) {
        expect(find.byKey(key).hitTestable(), findsOneWidget,
            reason: 'Die Texttaste $key ist treffbar.');
        expect(tester.getSize(find.byKey(key)).height,
            greaterThanOrEqualTo(AppTouch.min),
            reason: 'Die Texttaste $key bleibt mindestens 48 dp hoch.');
      }
      for (final text in ['Löschen', 'OK']) {
        final zeilen = zeilenVon(
          tester.renderObject<RenderParagraph>(find.text(text)),
        );
        expect(zeilen, 1, reason: '„$text“ steht in einer Zeile ($zeilen).');
      }
      expect(find.byKey(SperreScreen.zurueckSchluessel).hitTestable(),
          findsOneWidget, reason: '„Zurück“ bleibt treffbar.');
      expect(find.byKey(SperreScreen.aufgabeSchluessel).hitTestable(),
          findsOneWidget, reason: 'Die Aufgabe steht im Screen.');
      // Das Feld nutzt die freigegebene Höhe: Die Lücken sind die enge
      // 8-dp-Lücke (nicht kleiner), die Zellen höher als das Touch-Minimum.
      final zellen = [
        for (var z = 0; z <= 9; z++)
          tester.getSize(find.byKey(Ziffernfeld.zifferSchluessel(z))).height,
      ];
      expect(zellen.every((h) => h > AppTouch.min), isTrue,
          reason: 'Bei 310 dp Safe-Area-Höhe reichen die Zellen über 48 dp '
              'hoch (Zellen: $zellen).');

      // Maximaler Inhalt (Erkenntnis „layout-overflow-bei-maximalinhalt“):
      // drei getippte Ziffern, ein Fehler mit Hinweis und Schütteln – auch
      // während der Animationen kein Overflow, „OK“ und „Zurück“ treffbar.
      final (a, b) = aufgabe(tester);
      await tippe(tester, '${a * b + 1}');
      await tester.tap(find.byKey(Ziffernfeld.okSchluessel));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull,
          reason: 'Kein Overflow, während Hinweis und Schütteln laufen.');
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull,
          reason: 'Kein Overflow nach dem Schütteln.');
      expect(find.byKey(SperreScreen.hinweisSchluessel), findsOneWidget,
          reason: 'Der Hinweis nach dem ersten Fehler steht im Screen.');
      final hinweis = tester.getRect(find.byKey(SperreScreen.hinweisSchluessel));
      expect(hinweis.overlaps(feld), isFalse,
          reason: 'Der Hinweis liegt nicht unter dem Ziffernfeld.');
      expect(find.byKey(Ziffernfeld.okSchluessel).hitTestable(), findsOneWidget,
          reason: '„OK“ bleibt treffbar.');
      expect(find.byKey(SperreScreen.zurueckSchluessel).hitTestable(),
          findsOneWidget, reason: '„Zurück“ bleibt treffbar.');
    });

    test('Ziffernfeld.layout passt das Feld in jede Höhe ab vier Touch-'
        'Minima ein: große Lücke bei Platz, enge Lücke bei knapper Höhe, '
        'als letzte Reserve die Lücke, die übrig bleibt – nie Overflow', () {
      // Tablet: quadratische Zellen aus der Breite, große Lücke.
      var l = Ziffernfeld.layout(breite: Ziffernfeld.feldBreiteMax, hoehe: 600);
      expect(l.zelle, const Size(104, 104), reason: 'Tablet: 104er Zellen.');
      expect(l.luecke, Ziffernfeld.luecke, reason: 'Tablet: 16-dp-Lücke.');

      // Phone quer mit Projekt-Insets (47/24/34): Höhe reicht für enge Lücke.
      l = Ziffernfeld.layout(breite: Ziffernfeld.feldBreiteMax, hoehe: 236);
      expect(l.luecke, Ziffernfeld.lueckeEng, reason: 'Eng: 8-dp-Lücke.');
      expect(l.zelle.height, closeTo((236 - 24) / 4, 0.001),
          reason: 'Zellen teilen sich die Höhe (53 dp).');

      // Der Befund: 214 dp – weniger als vier 48-dp-Zellen mit drei 8-dp-
      // Lücken (216 dp). Die Lücke schrumpft auf das, was übrig bleibt.
      l = Ziffernfeld.layout(breite: Ziffernfeld.feldBreiteMax, hoehe: 214);
      expect(l.zelle.height, AppTouch.min, reason: 'Zellen auf das Minimum.');
      expect(l.luecke, closeTo((214 - 4 * AppTouch.min) / 3, 0.001),
          reason: 'Die Lücke ist der Rest (7,33 dp).');
      expect(4 * l.zelle.height + 3 * l.luecke, lessThanOrEqualTo(214),
          reason: 'Das Feld passt in 214 dp.');

      // Äußerster Fall: genau vier Touch-Minima, Lücke 0 – noch ohne Overflow.
      l = Ziffernfeld.layout(
        breite: Ziffernfeld.feldBreiteMax,
        hoehe: 4 * AppTouch.min,
      );
      expect(l.luecke, 0, reason: 'Kein Platz für eine Lücke.');
      expect(4 * l.zelle.height + 3 * l.luecke, 4 * AppTouch.min,
          reason: 'Das Feld passt genau.');

      expect(Ziffernfeld.minHoehe, 216,
          reason: 'minHoehe: vier 48-dp-Zellen mit drei 8-dp-Lücken.');
    });
  });

  group('Eltern-Seite: Schalter und Alters-Picker speichern sofort (AK4, AP2: AK6)', () {
    /// Baut die Seite isoliert über [stand] mit Fakes; liefert den Ton-Fake
    /// und den Sprach-Fake (mit `stop`-Zählung). Die Dienste liegen wie in
    /// der App hinter den Schalter-Wrappern (`schaltbar.dart`) im
    /// ServiceScope; ohne [stand] gibt es keinen ZustandScope.
    Future<(FakeSoundService, _StopZaehlendeSprache)> seiteBauen(
      WidgetTester tester, {
      required GameState? stand,
      void Function(WidgetTester)? viewport,
    }) async {
      if (viewport != null) viewport(tester);
      final sound = FakeSoundService();
      final sprache = _StopZaehlendeSprache();
      Widget kind = const MaterialApp(home: ElternScreen());
      if (stand != null) {
        kind = ZustandScope(spielstand: stand, child: kind);
      }
      await tester.pumpWidget(
        ServiceScope(
          sound: SchaltbarerSoundService(
            sound,
            an: () => stand?.soundAn ?? true,
          ),
          sprache: SchaltbarerSpeechService(
            sprache,
            an: () => stand?.spracheAn ?? true,
          ),
          child: kind,
        ),
      );
      return (sound, sprache);
    }

    Color farbe(WidgetTester tester, int alter) => tester
        .widget<Material>(
          find.descendant(
            of: find.byKey(AltersPicker.schluessel(alter)),
            matching: find.byType(Material),
          ),
        )
        .color!;

    bool schalter(WidgetTester tester, Key schluessel) =>
        tester.widget<Switch>(find.byKey(schluessel)).value;

    testWidgets('Das gespeicherte Alter ist hervorgehoben; ein Tipp auf eine '
        'andere Zahl speichert sofort und hebt sie hervor – ohne '
        'Speichern-Knopf, ohne Tastatur; die Schalter „Töne“ und '
        '„Sprachausgabe“ stehen daneben und zeigen den Spielstand (AK4, AK6)',
        (tester) async {
      alsAufloesung(tester, const Size(1280, 800));
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz, alter: 7);
      final (sound, _) = await seiteBauen(tester, stand: stand);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(find.byKey(ElternScreen.kartenSchluessel), findsOneWidget,
          reason: 'Die Einstellungskarte steht im Screen.');
      expect(farbe(tester, 7), AppColors.aktion,
          reason: 'Das gespeicherte Alter 7 ist voreingestellt und '
              'hervorgehoben.');
      expect(farbe(tester, 6), isNot(AppColors.aktion),
          reason: 'Nur das gespeicherte Alter ist hervorgehoben.');
      // AP2: die beiden Schalter sind da, zeigen „an“ (Standard) und stehen
      // untereinander über dem Alters-Picker.
      expect(find.text(ElternScreen.toeneLabel), findsOneWidget,
          reason: 'AP2: Der Schalter „Töne“ steht in der Karte.');
      expect(find.text(ElternScreen.spracheLabel), findsOneWidget,
          reason: 'AP2: Der Schalter „Sprachausgabe“ steht in der Karte.');
      expect(find.byType(Switch), findsNWidgets(2),
          reason: 'AP2: genau zwei Schalter (keine toten Elemente mehr).');
      expect(schalter(tester, ElternScreen.toeneSchluessel), isTrue,
          reason: 'AK6: „Töne“ zeigt den Spielstand (Standard an).');
      expect(schalter(tester, ElternScreen.spracheSchluessel), isTrue,
          reason: 'AK6: „Sprachausgabe“ zeigt den Spielstand (Standard an).');
      final toene = tester.getRect(find.byKey(ElternScreen.toeneSchluessel));
      final sprache =
          tester.getRect(find.byKey(ElternScreen.spracheSchluessel));
      expect(sprache.top, greaterThanOrEqualTo(toene.bottom - 0.5),
          reason: 'Tablet: Die Schalter stehen untereinander.');
      final picker = tester.getRect(find.byKey(const Key('alters_picker')));
      expect(picker.top, greaterThanOrEqualTo(sprache.bottom - 0.5),
          reason: 'Der Alters-Picker steht unter den Schaltern.');
      expect(find.byType(TextField), findsNothing,
          reason: 'Ohne Tastatur: nur Antippen.');
      expect(find.byType(EditableText), findsNothing,
          reason: 'Kein Eingabefeld.');

      await tester.tap(find.byKey(AltersPicker.schluessel(10)));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(stand.alter, 10, reason: 'Der Tipp speichert das Alter sofort.');
      expect((await persistenz.load())?['alter'], 10,
          reason: 'Das Alter steht in der Datei (überlebt den Neustart).');
      expect(farbe(tester, 10), AppColors.aktion,
          reason: 'Die getippte Zahl 10 ist jetzt hervorgehoben.');
      expect(farbe(tester, 7), isNot(AppColors.aktion),
          reason: 'Das bisherige Alter 7 ist nicht mehr hervorgehoben.');
      expect(sound.abgespielt, [SoundEffekt.klick],
          reason: 'Der Tipp spielt den Klick-Sound.');
    });

    testWidgets('AP2: Ein Tipp auf „Töne“ und „Sprachausgabe“ speichert sofort '
        'in Datei und Spielstand, die Schalter folgen dem Spielstand; beim '
        'Ausschalten der Sprache wird stop() gerufen, der Klick danach ist '
        'stumm (AK6, AK7)', (tester) async {
      alsAufloesung(tester, const Size(1280, 800));
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz, alter: 7);
      final (sound, sprache) = await seiteBauen(tester, stand: stand);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(persistenz.saveCalls, 0, reason: 'Vorab: nichts gespeichert.');

      // Töne aus.
      await tester.tap(find.byKey(ElternScreen.toeneSchluessel));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(stand.soundAn, isFalse, reason: 'AK6: Der Spielstand steht auf aus.');
      expect((await persistenz.load())?['soundAn'], isFalse,
          reason: 'AK6: sofort gespeichert (überlebt den Neustart).');
      expect(schalter(tester, ElternScreen.toeneSchluessel), isFalse,
          reason: 'Der Schalter folgt dem Spielstand.');
      expect(schalter(tester, ElternScreen.spracheSchluessel), isTrue,
          reason: 'Der andere Schalter bleibt unberührt.');
      expect(sound.abgespielt, isEmpty,
          reason: 'AK7: Der Klick nach dem Ausschalten kommt nicht mehr an.');
      expect(persistenz.saveCalls, 1, reason: 'Ein Speichervorgang je Tipp.');

      // Sprache aus: stop() beendet eine laufende Ausgabe.
      await tester.tap(find.byKey(ElternScreen.spracheSchluessel));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(stand.spracheAn, isFalse);
      expect((await persistenz.load())?['spracheAn'], isFalse,
          reason: 'AK6: sofort gespeichert.');
      expect(sprache.stops, 1,
          reason: 'AK7: stop bleibt wirksam – Ausschalten beendet die Ausgabe.');
      expect(sound.abgespielt, isEmpty, reason: 'Töne sind aus: kein Klick.');
      expect(persistenz.saveCalls, 2);

      // Töne wieder an: der Klick des Tipps ist zu hören.
      await tester.tap(find.byKey(ElternScreen.toeneSchluessel));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(stand.soundAn, isTrue);
      expect(sound.abgespielt, [SoundEffekt.klick],
          reason: 'Beim Einschalten ist der Klick zu hören.');
      expect((await persistenz.load())?['soundAn'], isTrue);

      // Ändert sich der Spielstand von außen, folgen die Schalter.
      await stand.setSpracheAn(true);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(schalter(tester, ElternScreen.spracheSchluessel), isTrue,
          reason: 'Die Schalter zeigen den Spielstand, nicht eigenen Zustand.');
      expect(find.byType(TextField), findsNothing,
          reason: 'Auch mit Schaltern: keine Tastatur.');
    });

    testWidgets('Ohne Spielstand im Baum zeigt die Seite den Picker ohne '
        'Auswahl und die Schalter nicht bedienbar; ein Tipp wirft nicht',
        (tester) async {
      alsAufloesung(tester, const Size(1280, 800));
      await seiteBauen(tester, stand: null);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(ElternScreen.kartenSchluessel), findsOneWidget,
          reason: 'Die Seite baut auch ohne ZustandScope.');
      for (final schluessel in [
        ElternScreen.toeneSchluessel,
        ElternScreen.spracheSchluessel,
      ]) {
        final schalterWidget = tester.widget<Switch>(find.byKey(schluessel));
        expect(schalterWidget.value, isTrue,
            reason: 'Ohne Spielstand gelten die Schalter als „an“.');
        expect(schalterWidget.onChanged, isNull,
            reason: 'Ohne Spielstand gibt es nichts zu speichern.');
      }
      await tester.tap(find.byKey(ElternScreen.toeneSchluessel));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(ElternScreen.schluessel), findsOneWidget,
          reason: 'Der Tipp auf den Schalter ohne Spielstand wirft nicht.');
      await tester.tap(find.byKey(AltersPicker.schluessel(8)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(ElternScreen.schluessel), findsOneWidget,
          reason: 'Der Tipp ohne Spielstand wirft nicht.');
    });

    test('istKompakt: Tablets (720 dp Safe Area) bleiben im Normalmaß, die '
        'Phone-Quer-Größen (310–370 dp) und das Pixel 7 Pro (rund 354 dp) '
        'bauen kompakt; die Schwelle ist das Normalmaß plus Luft', () {
      expect(ElternScreen.hoeheKomfortabel, closeTo(394, 0.001),
          reason: '32 + 48 + 16 + 48 + 112 + 16 + 26 + 16 + 72 = 386 dp '
              'Normalmaß, plus 8 dp Luft.');
      expect(ElternScreen.istKompakt(720), isFalse,
          reason: '1280×800 mit Tablet-Leisten: 800 − 32 − 48 = 720 dp.');
      expect(ElternScreen.istKompakt(1120), isFalse,
          reason: '1920×1200 mit Tablet-Leisten: 1120 dp.');
      expect(ElternScreen.istKompakt(332), isTrue,
          reason: '844×390 mit Phone-Insets (24/34): 332 dp.');
      expect(ElternScreen.istKompakt(310), isTrue,
          reason: '844×390 mit Tablet-Leisten (32/48): 310 dp.');
      expect(ElternScreen.istKompakt(370), isTrue,
          reason: '926×428 mit Phone-Insets: 370 dp.');
      expect(ElternScreen.istKompakt(354), isTrue,
          reason: 'Pixel 7 Pro quer (412 dp hoch, Insets 24/34): 354 dp.');
      expect(ElternScreen.istKompakt(394), isFalse,
          reason: 'Ab der Schwelle gilt das Normalmaß.');
    });

    // Erkenntnis „layout-overflow-bei-maximalinhalt“: Die Karte mit beiden
    // Schaltern und dem Alters-Picker (das gespeicherte Alter 10, der
    // breiteste Wert) auf den drei Phone-Quer-Größen mit Safe Area sowie
    // der älteren Testgröße „Phone quer“ mit Tablet-Leisten – ohne Overflow,
    // alles treffbar, Schalter mindestens 48 dp hoch.
    final faelle = <({Pruefgroesse groesse, EdgeInsets insets, String zusatz})>[
      for (final g in phoneQuerGroessen)
        (groesse: g, insets: g.insets, zusatz: ''),
      (
        groesse: phoneQuer844,
        insets: tabletSystemleistenInsets,
        zusatz: ', Tablet-Leisten 32/48',
      ),
    ];
    for (final fall in faelle) {
      final groesse = fall.groesse;
      testWidgets(
          'Eltern-Seite im Phone-Querformat (${groesse.name}${fall.zusatz}): '
          'Schalter nebeneinander, alles treffbar, kein Overflow (AK6)',
          (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        final persistenz = InMemoryPersistence();
        await seiteBauen(
          tester,
          stand: GameState(persistenz: persistenz, alter: 10),
          viewport: (t) => setzePruefViewport(t, groesse, insets: fall.insets),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        waechter.pruefen();
        expect(tester.takeException(), isNull, reason: 'Kein Overflow.');

        final screen = groesse.groesse;
        final insets = fall.insets;
        for (final schluessel in const [
          'eltern_zurueck',
          'eltern_karte',
          'alters_picker',
        ]) {
          final rect = tester.getRect(find.byKey(Key(schluessel)));
          expect(
            rect.top >= insets.top - 0.5 &&
                rect.bottom <= screen.height - insets.bottom + 0.5,
            isTrue,
            reason: '„$schluessel“ steht ohne Scrollen in der Safe Area '
                '($rect bei $screen, Insets $insets).',
          );
        }
        for (final schluessel in [
          ElternScreen.toeneSchluessel,
          ElternScreen.spracheSchluessel,
        ]) {
          final f = find.byKey(schluessel);
          expect(f.hitTestable(), findsOneWidget,
              reason: 'Der Schalter $schluessel ist treffbar.');
          expect(tester.getSize(f).height, greaterThanOrEqualTo(AppTouch.min),
              reason: 'Der Schalter $schluessel ist mindestens 48 dp hoch.');
          expect(tester.getSize(f).width, greaterThanOrEqualTo(AppTouch.min),
              reason: 'Der Schalter $schluessel ist mindestens 48 dp breit.');
        }
        final toene = tester.getRect(find.byKey(ElternScreen.toeneSchluessel));
        final sprache =
            tester.getRect(find.byKey(ElternScreen.spracheSchluessel));
        expect(toene.right, lessThanOrEqualTo(sprache.left),
            reason: 'Kompakt: Die Schalter stehen nebeneinander, nicht übereinander.');
        expect(toene.top, closeTo(sprache.top, 0.5),
            reason: 'Kompakt: Beide Schalter in einer Reihe.');
        for (final alter in wahlbareAlter) {
          expect(find.byKey(AltersPicker.schluessel(alter)).hitTestable(),
              findsOneWidget,
              reason: 'Der Knopf $alter ist treffbar.');
        }
        expect(farbe(tester, 10), AppColors.aktion,
            reason: 'Das gespeicherte Alter 10 ist hervorgehoben.');
        for (final text in [ElternScreen.toeneLabel, ElternScreen.spracheLabel]) {
          final zeilen = zeilenVon(
            tester.renderObject<RenderParagraph>(find.text(text)),
          );
          expect(zeilen, 1, reason: '„$text“ steht in einer Zeile ($zeilen).');
        }
        // Auch bedienen: Töne ausschalten geht im kompakten Layout.
        await tester.tap(find.byKey(ElternScreen.toeneSchluessel));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect((await persistenz.load())?['soundAn'], isFalse,
            reason: 'Der Schalter ist im kompakten Layout bedienbar.');
        waechter.pruefen();
      });
    }
  });
}

/// Erweitert den [FakeSpeechService] um eine Zählung der `stop`-Aufrufe
/// (AP2 des Issues „Eltern-Bereich …“: „stop bleibt wirksam“, AK7); `speak`
/// zeichnet ohne den `stop` der Basisklasse auf.
class _StopZaehlendeSprache extends FakeSpeechService {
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
  gruppeAnkleide();
  gruppeCompanionFlaeche();
  gruppeWorldScreen();
  gruppeAltersDialog();
  gruppeZiehObjektEinFinger();
  gruppeAnzeigeBild();
  gruppeKosmoWiederholung();
  gruppeSpielGeruest();
  gruppeErgebnisDialog();
  gruppeLayoutCheck();
  gruppeFeierLayout();
  gruppeElternBereich();
}

/// Meldet jedes Aufbauen seines Zustands (Probe, ob ein Widget im Baum
/// bleiben oder neu entstehen darf – siehe Gruppe „ScreenScaffold“).
class _Lebenszeichen extends StatefulWidget {
  const _Lebenszeichen({required this.beimStart});

  /// Wird in `initState` aufgerufen.
  final VoidCallback beimStart;

  @override
  State<_Lebenszeichen> createState() => _LebenszeichenState();
}

class _LebenszeichenState extends State<_Lebenszeichen> {
  @override
  void initState() {
    super.initState();
    widget.beimStart();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
