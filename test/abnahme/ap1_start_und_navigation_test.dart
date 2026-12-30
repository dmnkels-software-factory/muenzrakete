import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/services/sound.dart';

import '../helfer/alters_abfrage.dart';

/// Abnahme AP1 – AK4: „Die App startet auf einen Start-Screen; die
/// Navigation ist angelegt.“
///
/// Gespielter Ablauf wie für ein Kind: App öffnen → Begrüßung mit großem
/// Start-Button sehen → antippen → Spielwelt erscheint → Haus-Button
/// antippen → zurück auf dem Start-Screen.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Tablet-Format der Zielgeräte (Landscape, ~10 Zoll).
  void alsTablet(WidgetTester tester) {
    tester.view.physicalSize = const Size(2560, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('AP1 – Start-Screen und Navigation (AK4)', () {
    testWidgets(
      'App öffnet direkt den Start-Screen: Titel und großer Start-Button sind sichtbar',
      (tester) async {
        alsTablet(tester);
        final sound = FakeSoundService();
        final sprache = FakeSpeechService();
        final persistenz = InMemoryPersistence();

        await tester.pumpWidget(MuenzRaketeApp(
          sound: sound,
          sprache: sprache,
          persistenz: persistenz,
        ));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // Der Start-Screen begrüßt das Kind mit Namen und Rakete.
        expect(find.text('MünzRakete'), findsOneWidget);
        final startButton = find.byKey(const Key('start_button'));
        expect(startButton, findsOneWidget);
        expect(tester.widget<ElevatedButton>(startButton).enabled, isTrue);

        // Noch ist die Spielwelt nicht zu sehen.
        expect(find.byKey(const Key('welt_zurueck_button')), findsNothing);
      },
    );

    testWidgets(
      'Kind tippt auf „Los geht’s!“, landet in der Spielwelt und kommt mit dem Haus-Button zurück',
      (tester) async {
        alsTablet(tester);
        final sound = FakeSoundService();
        final sprache = FakeSpeechService();
        final persistenz = InMemoryPersistence();

        await tester.pumpWidget(MuenzRaketeApp(
          sound: sound,
          sprache: sprache,
          persistenz: persistenz,
        ));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // Schritt 1: Start-Button antippen und Altersabfrage beantworten (AP2).
        await tester.tap(find.byKey(const Key('start_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await alterBeantworten(tester, 7);

        // Schritt 2: Der Spielwelt-Screen ist sichtbar (eigenes Zurück-Haus),
        // der Start-Screen ist weg. Das Wort „MünzRakete“ steht seit AP1 des
        // Issues „Planeten ohne sichtbare Namen, Auswahl kaum erkennbar“
        // weiter auf dem Bildschirm – aber genau einmal, als Name des
        // gewählten Planeten unter der Planeten-Reihe (Key planet_name), nicht
        // als Titel des Start-Screens.
        expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
        expect(
          find.byKey(const Key('start_button')),
          findsNothing,
          reason: 'Der Start-Screen mit seinem Start-Button ist weg.',
        );
        expect(
          find.text('MünzRakete'),
          findsOneWidget,
          reason:
              '„MünzRakete“ steht genau einmal da – der Titel des '
              'Start-Screens ist weg.',
        );
        expect(
          tester.widget<Text>(find.byKey(const Key('planet_name'))).data,
          'MünzRakete',
          reason: 'Das eine „MünzRakete“ ist der Name des gewählten Planeten.',
        );

        // Schritt 3: Haus-Button bringt das Kind zurück zum Start.
        await tester.tap(find.byKey(const Key('welt_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('start_button')), findsOneWidget);
        expect(find.text('MünzRakete'), findsOneWidget);
        expect(find.byKey(const Key('welt_zurueck_button')), findsNothing);
      },
    );
  });
}
