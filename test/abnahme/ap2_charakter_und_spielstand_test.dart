import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/ui/widgets/character_view.dart';

import '../helfer/alters_abfrage.dart';

/// Abnahme AP2 – Charakter erstellen und Spielstand anlegen.
///
/// - AK5: „Beim ersten Start ohne Spielstand öffnet sich direkt die
///   Charaktererstellung.“
/// - AK6: „Aussehen und Farben sind rein per Touch wählbar und sofort am
///   Charakter sichtbar.“
/// - AK7: „Nach Bestätigen legt die App den Spielstand an und zeigt die
///   Spielwelt-Übersicht.“
///
/// Gespielter Ablauf wie für ein Kind: App zum ersten Mal öffnen → direkt
/// den eigenen Astronauten gestalten (Auswahl-Chips und Farbpunkte antippen,
/// jede Änderung sofort in der großen Vorschau sehen) → großen Raketen-Button
/// drücken → Spielwelt mit der eigenen Figur erleben. Der angelegte
/// Spielstand wird abschließend über einen simulierten App-Neustart
/// (neue App-Instanz mit derselben Persistenz) bestätigt.
///
/// Stand der Oberfläche: Seit AP6 der UI-Überholung 2 (Anforderung 9 „Blättern
/// mit Pfeilen und fester Breite von 250 dp entfällt“) steht jede Frisur und
/// jedes Gesicht als eigener Auswahl-Chip da (`frisur_chip_<Option>` bzw.
/// `gesicht_chip_<Option>`). Die Tests tippen diese Chips statt der früheren
/// Pfeile – die geprüften Abläufe (AK5–AK7) sind unverändert.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Tablet-Format der Zielgeräte (Landscape, ~10 Zoll).
  void alsTablet(WidgetTester tester) {
    tester.view.physicalSize = const Size(2560, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// Startet die App wie ein Kind sie öffnen würde.
  Future<void> appStarten(
    WidgetTester tester, {
    required InMemoryPersistence persistenz,
  }) async {
    await tester.pumpWidget(MuenzRaketeApp(
      sound: FakeSoundService(),
      sprache: FakeSpeechService(),
      persistenz: persistenz,
    ));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Der Charakter, den die Live-Vorschau gerade zeigt – genau das, was
  /// gemalt wird, ohne interne Zwischenwerte.
  Character vorschau(WidgetTester tester) {
    return tester
        .widget<CharacterView>(find.byKey(const Key('charakter_vorschau')))
        .character;
  }

  group('AP2 – Charaktererstellung (AK5)', () {
    testWidgets(
      'Erster Start ohne Spielstand zeigt direkt die Charaktererstellung – ohne jeden Zwischenschritt',
      (tester) async {
        alsTablet(tester);
        await appStarten(tester, persistenz: InMemoryPersistence());

        // Die Gestaltung ist sofort da: große Live-Vorschau, für jede Frisur
        // und jedes Gesicht ein Auswahl-Chip, Farbpaletten für Haare und
        // Anzug.
        expect(find.byKey(const Key('charakter_vorschau')), findsOneWidget);
        for (final f in Frisur.values) {
          expect(find.byKey(Key('frisur_chip_${f.name}')), findsOneWidget,
              reason: '„${f.kurzLabel}“ steht als eigener Auswahl-Chip da.');
        }
        for (final g in Gesichtsform.values) {
          expect(find.byKey(Key('gesicht_chip_${g.name}')), findsOneWidget,
              reason: '„${g.kurzLabel}“ steht als eigener Auswahl-Chip da.');
        }
        for (var i = 0; i < haarfarben.length; i++) {
          expect(find.byKey(Key('haarfarbe_$i')), findsOneWidget);
        }
        for (var i = 0; i < anzugfarben.length; i++) {
          expect(find.byKey(Key('anzugfarbe_$i')), findsOneWidget);
        }

        // Noch ist kein Spielstand angelegt: die Spielwelt ist nicht zu sehen.
        expect(find.byKey(const Key('welt_zurueck_button')), findsNothing);
        expect(find.byKey(const Key('charakter_figur')), findsNothing);
      },
    );
  });

  group('AP2 – Touch-Auswahl mit Live-Vorschau (AK6)', () {
    testWidgets(
      'Frisur und Gesicht sind per Chip-Tippen wählbar und sofort in der Vorschau sichtbar',
      (tester) async {
        alsTablet(tester);
        await appStarten(tester, persistenz: InMemoryPersistence());

        // Frisur: jeden Auswahl-Chip antippen – jede Auswahl muss sofort in
        // der Vorschau stehen, und zwar genau die des Chips.
        final frisuren = <Frisur>[];
        for (final f in Frisur.values) {
          await tester.tap(find.byKey(Key('frisur_chip_${f.name}')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          frisuren.add(vorschau(tester).frisur);
        }
        // Mind. 3 Optionen (Anforderung 2) und jede wirklich wählbar.
        expect(frisuren.toSet().length, greaterThanOrEqualTo(3));
        expect(frisuren.toSet(), Frisur.values.toSet());
        expect(frisuren, Frisur.values,
            reason: 'Jeder Chip wählt genau seine eigene Frisur.');

        // Eine andere Wahl ersetzt die vorherige und ist sofort sichtbar.
        await tester.tap(find.byKey(const Key('frisur_chip_kurz')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(vorschau(tester).frisur, Frisur.kurz);

        // Gesicht: ebenfalls alle Varianten per Touch erreichbar.
        final gesichter = <Gesichtsform>{};
        for (final g in Gesichtsform.values) {
          await tester.tap(find.byKey(Key('gesicht_chip_${g.name}')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          gesichter.add(vorschau(tester).gesichtsform);
        }
        expect(gesichter.length, greaterThanOrEqualTo(3));
        expect(gesichter, Gesichtsform.values.toSet());
      },
    );

    testWidgets(
      'Haar- und Anzugfarbe sind per Farbpunkt-Tipp wählbar und sofort sichtbar',
      (tester) async {
        alsTablet(tester);
        await appStarten(tester, persistenz: InMemoryPersistence());

        // Haarfarbe: jeden Farbpunkt der Palette antippen.
        for (var i = 0; i < haarfarben.length; i++) {
          await tester.tap(find.byKey(Key('haarfarbe_$i')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(vorschau(tester).haarfarbe, haarfarben[i],
              reason: 'Haarfarbe $i muss sofort in der Vorschau sichtbar '
                  'sein.');
        }

        // Anzugfarbe: jeden Farbpunkt der Palette antippen.
        for (var i = 0; i < anzugfarben.length; i++) {
          await tester.tap(find.byKey(Key('anzugfarbe_$i')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(vorschau(tester).anzugfarbe, anzugfarben[i],
              reason: 'Anzugfarbe $i muss sofort in der Vorschau sichtbar '
                  'sein.');
        }
      },
    );
  });

  group('AP2 – Bestätigen legt Spielstand an (AK7)', () {
    testWidgets(
      'Kind gestaltet den Charakter, drückt den Raketen-Button und landet in der Spielwelt mit der eigenen Figur; der Spielstand ist angelegt',
      (tester) async {
        alsTablet(tester);
        final persistenz = InMemoryPersistence();
        await appStarten(tester, persistenz: persistenz);

        // Das Kind gestaltet: Locken, eckiges Gesicht, rosa Haare, blauer
        // Anzug – jede Wahl sofort in der Vorschau.
        await tester.tap(find.byKey(const Key('frisur_chip_locken')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('gesicht_chip_eckig')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('haarfarbe_5')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('anzugfarbe_1')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        final entworfenerCharakter = vorschau(tester);
        expect(entworfenerCharakter.frisur, Frisur.locken);
        expect(entworfenerCharakter.gesichtsform, Gesichtsform.eckig);
        expect(entworfenerCharakter.haarfarbe, haarfarben[5]);
        expect(entworfenerCharakter.anzugfarbe, anzugfarben[1]);

        // Bestätigen: der große Raketen-Button startet ins Spiel.
        expect(persistenz.saveCalls, 0, reason:
            'Vor der Bestätigung darf noch kein Spielstand existieren.');
        await tester.tap(find.byKey(const Key('start_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await alterBeantworten(tester, 7);

        // Die Spielwelt-Übersicht ist zu sehen, mit der eigenen Figur.
        expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
        expect(find.byKey(const Key('charakter_figur')), findsOneWidget);
        final figurInDerWelt = tester
            .widget<CharacterView>(find.byKey(const Key('charakter_figur')))
            .character;
        expect(figurInDerWelt, entworfenerCharakter);

        // Der Spielstand wurde beim Bestätigen angelegt und gesichert.
        expect(persistenz.saveCalls, greaterThanOrEqualTo(1));
        final gespeichert = await persistenz.load();
        expect(gespeichert, isNotNull, reason:
            'Nach der Bestätigung muss ein Spielstand existieren.');
        expect(gespeichert!['character'], isNotNull);

        // Simulierter App-Neustart mit demselben Gerät: die App startet
        // direkt in der Spielwelt – der Spielstand trägt den entworfenen
        // Charakter.
        await appStarten(tester, persistenz: persistenz);
        expect(find.byKey(const Key('charakter_vorschau')), findsNothing,
            reason:
                'Mit vorhandenem Spielstand startet die App nicht mehr in '
                'der Erstellung.');
        expect(find.byKey(const Key('charakter_figur')), findsOneWidget);
        final figurNachNeustart = tester
            .widget<CharacterView>(find.byKey(const Key('charakter_figur')))
            .character;
        expect(figurNachNeustart, entworfenerCharakter);
      },
    );
  });
}
