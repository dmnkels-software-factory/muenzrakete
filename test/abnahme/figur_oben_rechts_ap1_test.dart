import 'package:flutter/semantics.dart' show SemanticsAction, SemanticsNode;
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
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/alters_abfrage.dart';
import '../helfer/pruefgroessen.dart';
import '../helfer/symbol_finder.dart' show symbol;
import 'ui2t2_kit.dart' show fotografieren;
import 'ui_kit.dart' show LayoutWaechter, alsAufloesung, mitSystemleisten;

/// Abnahme AP1 des Issues „Garderobe oben rechts: nur ein Knopf führt in die
/// Garderobe“ (Variante A).
///
/// Oben rechts in der Spielwelt stehen die eigene Figur und daneben der
/// Kleidungs-Knopf. Gespielt wird wie ein Kind auf dem Tablet: App öffnen,
/// Charakter gestalten, Alter sagen, in der Spielwelt stehen – dann:
///
/// - **AK1:** Ein Tipp auf die Figur öffnet die Garderobe nicht (kein
///   Screenwechsel, kein Klick, keine Vorlese-Reaktion, keine Druck-Rückmeldung;
///   für den Vorleser ist die Figur die Anzeige „Deine Figur“ ohne Knopf-Rolle
///   und ohne Tipp-Aktion – Anforderungen 1 und 2).
/// - **AK2:** Ein Tipp auf den Kleidungs-Knopf (48 dp, Knopf mit Label)
///   öffnet die Garderobe; „Zurück zur Spielwelt“ führt zurück, erneut tippen
///   öffnet sie wieder.
/// - **AK3:** Garderobe und Kosmo-Knopf laufen unverändert weiter: Hut anziehen
///   → in der Spielwelt trägt die Figur ihn → Kosmo-Knopf öffnet den
///   Charakterbogen, das neue Alter liegt im Spielstand → Garderobe öffnet
///   weiter, der Hut bleibt an.
///
/// Beide Tablet-Prüfgrößen (1280×800 Fire HD 10, 1920×1200) mit Systemleisten.
/// Die Bildschirmfotos unter `build/abnahme-bilder/` sind kein Kriterium.
void main() {
  // Bildschirmfotos werden geschrieben, nicht verglichen (kein Kriterium).
  autoUpdateGoldenFiles = true;

  final figur = find.byKey(const Key('charakter_anzeige'));
  final garderobeKnopf = find.byKey(const Key('charakter_ankleiden_button'));
  final garderobe = find.byKey(const Key('ankleide_screen'));
  final welt = find.byKey(const Key('welt_zurueck_button'));

  for (final groesse in pruefgroessen) {
    testWidgets(
      'AP1 AK1 ($groesse): Erster Start → Spielwelt → Tipp auf die eigene Figur '
      'oben rechts öffnet die Garderobe nicht – das Kind steht weiter in der '
      'Spielwelt, kein Klick, keine Druck-Rückmeldung, für den Vorleser eine '
      'Anzeige „Deine Figur“ ohne Knopf und Tipp-Aktion',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, groesse.groesse);
        mitSystemleisten(tester);
        final sound = FakeSoundService();
        final sprache = FakeSpeechService();
        await _erstenCharakterErstellen(tester, sound: sound, sprache: sprache);
        final semantik = tester.ensureSemantics();

        // Die Figur steht oben rechts als 48×48-dp-Kreis, daneben (nicht
        // darüber) der Kleidungs-Knopf – Anordnung unverändert.
        expect(figur.hitTestable(), findsOneWidget,
            reason: 'AK1 ($groesse): Die eigene Figur steht sichtbar oben '
                'rechts in der Spielwelt.');
        final figurRect = tester.getRect(figur);
        expect(figurRect.width, closeTo(48, 0.5),
            reason: 'Die Figur bleibt 48 dp breit wie bisher ($groesse).');
        expect(figurRect.height, closeTo(48, 0.5),
            reason: 'Die Figur bleibt 48 dp hoch wie bisher ($groesse).');
        expect(garderobeKnopf.hitTestable(), findsOneWidget,
            reason: 'AK2 ($groesse): Der Kleidungs-Knopf steht antippbar '
                'neben der Figur.');
        final knopfRect = tester.getRect(garderobeKnopf);
        expect(knopfRect.left - figurRect.right, greaterThanOrEqualTo(12 - 0.5),
            reason: 'Figur und Kleidungs-Knopf liegen nebeneinander, mindestens '
                '12 dp auseinander ($groesse): ${knopfRect.left - figurRect.right}.');

        await _tippAufFigurTutNichts(
          tester,
          sound: sound,
          sprache: sprache,
          wo: '$groesse',
        );

        // Für den Vorleser (Anforderung 2): die Figur ist die Anzeige
        // „Deine Figur“ – keine Knopf-Rolle, keine Tipp-Aktion, nirgends
        // unter ihr.
        final knoten = tester.getSemantics(figur);
        final teilbaum = _teilbaum(knoten);
        expect(
          teilbaum.any((k) => k.label.contains('Deine Figur')),
          isTrue,
          reason: 'AK1 ($groesse): Die Figur trägt die Beschriftung '
              '„Deine Figur“ (Annahme der Spezifikation). Knoten: '
              '${teilbaum.map((k) => k.label).toList()}',
        );
        expect(
          teilbaum.any((k) => k.getSemanticsData().hasAction(SemanticsAction.tap)),
          isFalse,
          reason: 'AK1 ($groesse): Die Figur hat keine Tipp-Aktion in der '
              'Semantik (Anforderung 2).',
        );
        expect(
          teilbaum.any((k) => k.getSemanticsData().flagsCollection.isButton),
          isFalse,
          reason: 'AK1 ($groesse): Die Figur ist kein Knopf für den Vorleser '
              '(Anforderung 2).',
        );

        // Name mit „ap1-0-…“: Er sortiert in der alphabetischen Bildausgabe
        // der Factory vor den „ap1-00a-…“-Bildern früherer Pakete, damit die
        // Fotos dieses Pakets (höchstens 12 werden gezeigt) sichtbar sind.
        await fotografieren(tester, 'ap1-0-spielwelt-figur-${groesse.name}');
        waechter.pruefen();
        semantik.dispose();
      },
    );

    testWidgets(
      'AP1 AK2 ($groesse): Erster Start → Spielwelt → Tipp auf den Kleidungs-Knopf '
      'öffnet die Garderobe („Deine Garderobe“ mit Vorschau) → „Zurück zur '
      'Spielwelt“ → erneut tippen öffnet sie wieder',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, groesse.groesse);
        mitSystemleisten(tester);
        final sound = FakeSoundService();
        await _erstenCharakterErstellen(tester, sound: sound);
        final semantik = tester.ensureSemantics();

        // Der Kleidungs-Knopf: 48 dp, Kleidungs-Piktogramm, für den Vorleser
        // ein Knopf mit Label und Tipp-Aktion (unverändert).
        final knopfRect = tester.getRect(garderobeKnopf);
        expect(knopfRect.width, closeTo(48, 0.5),
            reason: 'AK2 ($groesse): Der Kleidungs-Knopf ist 48 dp breit.');
        expect(knopfRect.height, closeTo(48, 0.5),
            reason: 'AK2 ($groesse): Der Kleidungs-Knopf ist 48 dp hoch.');
        expect(
          find.descendant(of: garderobeKnopf, matching: symbol(Symbol.kleidung)),
          findsOneWidget,
          reason: 'AK2 ($groesse): Der Knopf trägt das Kleidungs-Piktogramm.',
        );
        final knoten = tester.getSemantics(garderobeKnopf);
        final teilbaum = _teilbaum(knoten);
        expect(
          teilbaum.any((k) => k.getSemanticsData().flagsCollection.isButton),
          isTrue,
          reason: 'AK2 ($groesse): Der Kleidungs-Knopf ist ein Knopf '
              '(für den Vorleser unverändert).',
        );
        expect(
          teilbaum.any((k) => k.getSemanticsData().hasAction(SemanticsAction.tap)),
          isTrue,
          reason: 'AK2 ($groesse): Der Kleidungs-Knopf hat eine Tipp-Aktion.',
        );
        expect(
          teilbaum.any((k) => k.label.contains('Charakter ankleiden')),
          isTrue,
          reason: 'AK2 ($groesse): Der Knopf trägt sein unverändertes Label '
              '„Charakter ankleiden“ (Spezifikation: funktional und optisch '
              'unverändert). Knoten: '
              '${teilbaum.map((k) => k.label).toList()}',
        );

        // Tipp → die Garderobe steht da: Titel, große Vorschau, Zurück-Knopf.
        final soundsVorher = sound.abgespielt.length;
        await tester.tap(garderobeKnopf);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(garderobe, findsOneWidget,
            reason: 'AK2 ($groesse): Der Tipp auf den Kleidungs-Knopf öffnet '
                'die Garderobe.');
        expect(
          find.text('Deine Garderobe'),
          findsOneWidget,
          reason: 'AK2 ($groesse): Die Garderobe zeigt ihren Titel '
              '„Deine Garderobe“ (unverändert).',
        );
        expect(
          find.byKey(const Key('ankleide_vorschau')),
          findsOneWidget,
          reason: 'AK2 ($groesse): In der Garderobe steht das Kind als große '
              'Vorschau (unverändert).',
        );
        expect(
          find.byKey(const Key('ankleide_zurueck_button')),
          findsOneWidget,
          reason: 'AK2 ($groesse): Der Zurück-Knopf der Garderobe steht da.',
        );
        expect(welt, findsNothing,
            reason: 'AK2 ($groesse): Die Spielwelt-Kopfzeile ist hinter der '
                'Garderobe nicht mehr da.');
        expect(sound.abgespielt.length, greaterThan(soundsVorher),
            reason: 'AK2 ($groesse): Der Tipp auf den Knopf löst den Klick aus.');
        await fotografieren(tester, 'ap1-0-garderobe-offen-${groesse.name}');

        // „Zurück zur Spielwelt“ → Spielwelt; erneut → Garderobe wieder auf.
        await tester.tap(find.byKey(const Key('ankleide_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(welt, findsOneWidget,
            reason: 'AK2 ($groesse): Der Zurück-Knopf führt in die Spielwelt.');
        expect(garderobe, findsNothing,
            reason: 'AK2 ($groesse): Die Garderobe ist geschlossen.');
        expect(figur, findsOneWidget,
            reason: 'AK2 ($groesse): Die Figur steht weiter oben rechts.');

        await tester.tap(garderobeKnopf);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(garderobe, findsOneWidget,
            reason: 'AK2 ($groesse): Erneutes Tippen des Kleidungs-Knopfs '
                'öffnet die Garderobe wieder.');
        await tester.tap(find.byKey(const Key('ankleide_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(welt, findsOneWidget,
            reason: 'AK2 ($groesse): Und wieder zurück in die Spielwelt.');

        waechter.pruefen();
        semantik.dispose();
      },
    );
  }

  testWidgets(
    'AP1 AK3 (quer_1280x800): Garderobe und Kosmo-Knopf laufen unverändert weiter '
    '– Hut in der Garderobe anziehen, die Figur in der Spielwelt trägt ihn, '
      'Kosmo-Knopf öffnet den Charakterbogen und das neue Alter liegt im '
      'Spielstand, danach öffnet der Kleidungs-Knopf die Garderobe weiter und '
      'der Tipp auf die Figur tut weiter nichts',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      mitSystemleisten(tester);
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz, xp: 120, sterne: 12);
      await stand.charakterErstellen(const Character());
      await stand.alterSetzen(7); // mit Alter startet die App in der Spielwelt
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await _appStarten(tester, persistenz: persistenz, sound: sound, sprache: sprache);
      expect(welt, findsOneWidget,
          reason: 'Mit Spielstand startet die App in der Spielwelt.');

      // Garderobe (AK30 unverändert): Auf Level 2 ist der Zauberhut frei,
      // anziehen → Karte zeigt „angezogen“, Vorschau und Spielstand tragen ihn.
      await tester.tap(garderobeKnopf);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(garderobe, findsOneWidget,
          reason: 'AK3: Der Kleidungs-Knopf öffnet die Garderobe.');
      expect(find.byKey(const Key('outfit_gesperrt_hut')), findsNothing,
          reason: 'AK3: Auf Level 2 ist der Zauberhut freigeschaltet.');
      await tester.tap(find.byKey(const Key('outfit_karte_hut')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('outfit_angelegt_hut')), findsOneWidget,
          reason: 'AK3: Der Zauberhut lässt sich anziehen (Garderobe unverändert).');
      final standMitHut = await GameState.laden(persistenz);
      expect(standMitHut.outfitAngezogen(OutfitTeil.hut), isTrue,
          reason: 'AK3: Der Hut ist im Spielstand gesichert.');
      await fotografieren(tester, 'ap1-0-garderobe-hut-angezogen');

      // Zurück → die kleine Figur oben rechts trägt den Hut weiter.
      await tester.tap(find.byKey(const Key('ankleide_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(welt, findsOneWidget,
          reason: 'AK3: Der Haus-Button führt aus der Garderobe in die Spielwelt.');
      expect(
        tester
            .widget<CharacterView>(
              find.descendant(of: figur, matching: find.byType(CharacterView)),
            )
            .outfits,
        contains(OutfitTeil.hut),
        reason: 'AK3: Die Figur oben rechts trägt den Hut (AK30 unverändert).',
      );
      await fotografieren(tester, 'ap1-0-spielwelt-mit-hut');

      // Kosmo-Knopf (unverändert): öffnet den Charakterbogen, Alter ändern,
      // „Los geht's!“ → Spielwelt; das Alter liegt im Spielstand.
      final alterVorher = (await GameState.laden(persistenz)).alter;
      expect(alterVorher, 7, reason: 'Ausgangspunkt: Alter 7.');
      await alterAendern(tester, 8);
      expect(welt, findsOneWidget,
          reason: 'AK3: Nach „Los geht\'s!“ steht das Kind wieder in der '
              'Spielwelt.');
      expect(garderobe, findsNothing,
          reason: 'AK3: Der Kosmo-Knopf öffnet den Charakterbogen, nicht die Garderobe.');
      expect((await GameState.laden(persistenz)).alter, 8,
          reason: 'AK3: Das neue Alter ist im Spielstand (Kosmo-Knopf unverändert).');

      // Danach gilt die neue Lage weiter: Figur tun nichts, Knopf öffnet.
      await _tippAufFigurTutNichts(tester, sound: sound, sprache: sprache, wo: 'nach dem Alter');
      await tester.tap(garderobeKnopf);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(garderobe, findsOneWidget,
          reason: 'AK3: Der Kleidungs-Knopf öffnet die Garderobe weiter.');
      expect(find.byKey(const Key('outfit_angelegt_hut')), findsOneWidget,
          reason: 'AK3: Der Hut bleibt beim erneuten Öffnen angezogen (AK30).');
      await tester.tap(find.byKey(const Key('ankleide_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      // Kosmo-Knopf erneut: Bogen öffnet und schließt wieder.
      await alterAendern(tester, 8);
      expect(welt, findsOneWidget,
          reason: 'AK3: Der Kosmo-Knopf funktioniert weiter.');

      waechter.pruefen();
    },
  );
}

/// Startet die App ohne Spielstand und legt mit dem Start-Button einen an:
/// „Fertig – los geht's!“ → Altersabfrage (7 Jahre) → Spielwelt.
Future<void> _erstenCharakterErstellen(
  WidgetTester tester, {
  required FakeSoundService sound,
  FakeSpeechService? sprache,
}) async {
  await _appStarten(
    tester,
    persistenz: InMemoryPersistence(),
    sound: sound,
    sprache: sprache ?? FakeSpeechService(),
  );
  await tester.tap(find.byKey(const Key('start_button')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await alterBeantworten(tester, 7);
  expect(
    find.byKey(const Key('welt_zurueck_button')),
    findsOneWidget,
    reason: 'Nach der Charakter-Gestaltung steht das Kind in der Spielwelt.',
  );
}

/// Startet die echte App mit Fakes (kein Internet, kein Gerät).
Future<void> _appStarten(
  WidgetTester tester, {
  required PersistenceService persistenz,
  required FakeSoundService sound,
  required FakeSpeechService sprache,
}) async {
  await tester.pumpWidget(
    MuenzRaketeApp(
      sound: sound,
      sprache: sprache,
      persistenz: persistenz,
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

/// Der Tipp des Kindes auf die eigene Figur oben rechts (AK1): Der Finger
/// trifft sie (keine Druck-Rückmeldung – sie zieht sich nicht zusammen wie
/// ein Knopf), und danach ist alles wie vorher: kein Screenwechsel (keine
/// Garderobe, kein Charakterbogen), die Spielwelt steht, kein Klick, nichts
/// wird vorgelesen. Dreimal getippt, damit auch ein gelegentliches
/// „Durchrutschen“ auf den Knopf daneben auffiele.
Future<void> _tippAufFigurTutNichts(
  WidgetTester tester, {
  required FakeSoundService sound,
  required FakeSpeechService sprache,
  required String wo,
}) async {
  final figur = find.byKey(const Key('charakter_anzeige'));
  final soundsVorher = sound.abgespielt.length;
  final spracheVorher = sprache.aufrufe.length;
  final rectVorher = _gemalteFlaeche(tester, figur);

  // Finger auf die Figur legen und halten: kein Schaltflächen-Feedback
  // (erster Frame startet die Rückmeldung, der zweite zeigt sie).
  final geste = await tester.startGesture(tester.getCenter(figur));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 80));
  final rectGedrueckt = _gemalteFlaeche(tester, figur);
  await geste.up();
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    rectGedrueckt.width,
    closeTo(rectVorher.width, 0.01),
    reason: 'AK1 ($wo): Unter dem Finger zieht sich die Figur nicht zusammen '
        '(kein Schaltflächen-Feedback).',
  );
  expect(
    rectGedrueckt.height,
    closeTo(rectVorher.height, 0.01),
    reason: 'AK1 ($wo): Unter dem Finger zieht sich die Figur nicht zusammen '
        '(kein Schaltflächen-Feedback).',
  );

  // Zweimal tippen wie ein Kind, das es noch einmal probiert.
  for (var i = 0; i < 2; i++) {
    await tester.tap(figur);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }
  expect(
    find.byKey(const Key('ankleide_screen')),
    findsNothing,
    reason: 'AK1 ($wo): Ein Tipp auf die Figur oben rechts öffnet die '
        'Garderobe nicht.',
  );
  expect(
    find.byKey(const Key('alter_karte')),
    findsNothing,
    reason: 'AK1 ($wo): Ein Tipp auf die Figur öffnet auch keinen anderen '
        'Screen (Charakterbogen).',
  );
  expect(
    find.byKey(const Key('welt_zurueck_button')),
    findsOneWidget,
    reason: 'AK1 ($wo): Das Kind steht weiter in der Spielwelt.',
  );
  expect(
    find.byKey(const Key('hud')),
    findsOneWidget,
    reason: 'AK1 ($wo): Die Spielwelt mit HUD ist unverändert zu sehen.',
  );
  expect(
    sound.abgespielt.length,
    soundsVorher,
    reason: 'AK1 ($wo): Der Tipp auf die Figur spielt keinen Klick und keinen '
        'anderen Sound.',
  );
  expect(
    sprache.aufrufe.length,
    spracheVorher,
    reason: 'AK1 ($wo): Der Tipp auf die Figur löst keine Vorlese-Reaktion aus.',
  );
}

/// Der Knoten und alle seine Nachfahr-Knoten.
List<SemanticsNode> _teilbaum(SemanticsNode knoten) {
  final liste = <SemanticsNode>[knoten];
  knoten.visitChildren((kind) {
    liste.addAll(_teilbaum(kind));
    return true;
  });
  return liste;
}

/// Die gemalte Fläche des Elements auf dem Screen: die Hülle über alle
/// untersten RenderBoxen (Blätter ohne eigene RenderBox-Kinder – die
/// tatsächlich gezeichneten Inhalte), über die Ecken in globale
/// Koordinaten transformiert. Eine Skalier-Rückmeldung („zieht sich unter
/// dem Finger zusammen“, wie bei den runden Knöpfen) schrumpft diese Fläche –
/// am Kleidungs-Knopf nachgemessen (24×24 dp → rund 23×23 dp), an der Figur
/// nicht.
Rect _gemalteFlaeche(WidgetTester tester, Finder finder) {
  final alle = find.descendant(
    of: finder,
    matchRoot: true,
    matching: find.byWidgetPredicate((_) => true),
  );
  Rect? huelle;
  for (final element in alle.evaluate()) {
    final ro = element.renderObject;
    if (ro is RenderBox && ro.hasSize && !_hatRenderBoxKind(ro)) {
      final obenLinks = ro.localToGlobal(Offset.zero);
      final untenRechts =
          ro.localToGlobal(Offset(ro.size.width, ro.size.height));
      final rect = Rect.fromPoints(obenLinks, untenRechts);
      huelle = huelle == null ? rect : huelle.expandToInclude(rect);
    }
  }
  expect(huelle, isNotNull,
      reason: 'Unter $finder muss sich etwas Gemaltes finden lassen.');
  return huelle!;
}

bool _hatRenderBoxKind(RenderObject ro) {
  var gefunden = false;
  ro.visitChildren((kind) {
    if (kind is RenderBox) gefunden = true;
  });
  return gefunden;
}
