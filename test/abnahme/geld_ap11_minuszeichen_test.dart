import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/ui/screens/minigames/einkaufsladen/einkaufsladen_bezahlen.dart';

import 'ui_kit.dart' show pumpeFuerGolden;

/// Abnahme AP11 – Negativer Betrag mit Minuszeichen (Issue „Spielstand sicher
/// speichern, Fehlerberichte schlanker, Tests schneller“).
///
/// Akzeptanzkriterium 22: „Negative Beträge werden mit führendem Minuszeichen
/// formatiert (z. B. -12,50 €).“
///
/// Im regulären Spiel kommt kein Betrag unter null vor (Einzahlen und
/// Wechselgeld lehnen zu große Stücke ab, Belohnungen sind feste positive
/// Werte). Der Betrag steht deshalb als gespeicherter Spielstand bereit: Das
/// Kind öffnet die App und liest sein Taschengeld im Geld-Chip des HUD der
/// Spielwelt – dort steht der gespeicherte Betrag auf dem Bildschirm.
///
/// - 12,50 € im Minus: „-12,50 €“ (das Beispiel des Kriteriums). Danach
///   kauft das Kind im Einkaufsladen einen Ball (Belohnung 0,80 €) und liest
///   „-11,70 €“; nach einem Neustart der App steht dasselbe auf dem
///   Bildschirm und im gespeicherten Stand.
/// - Weitere Beträge im Minus, auch unter einem Euro (bisher fiel das
///   Vorzeichen dort weg): „-0,50 €“, „-0,01 €“, …
/// - Null und Beträge im Plus als Gegenprobe: kein Minuszeichen.
///
/// Jeder Betrag wird über einen echten App-Start mit gespeichertem Stand
/// geprüft – im Querformat des Fire HD 10 und des Lenovo Tab M10 Plus; nur
/// Sound und Sprachausgabe sind aufzeichnende Fakes.
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium.
void main() {
  // Bildschirmfotos werden geschrieben, nicht verglichen (kein Kriterium).
  autoUpdateGoldenFiles = true;
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Das Tablet des Kindes im Querformat: [fireHd10] ist das Fire HD 10
  /// (1920×1200 px bei DPR 1,5 → 1280×800 dp), sonst das Lenovo Tab M10 Plus
  /// (1920×1200 dp).
  void alsTablet(WidgetTester tester, {bool fireHd10 = true}) {
    tester.view.physicalSize = const Size(1920, 1200);
    tester.view.devicePixelRatio = fireHd10 ? 1.5 : 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// Der „Gerätespeicher“ des Kindes: ein gespeicherter Spielstand mit
  /// fertigem Charakter und [taschengeldCent] Taschengeld – angelegt und
  /// gesichert, wie die App ihn nach dem Spielen hinterlässt.
  Future<InMemoryPersistence> speicherMitTaschengeld(int taschengeldCent) async {
    final persistenz = InMemoryPersistence();
    final stand = GameState(
      persistenz: persistenz,
      taschengeldCent: taschengeldCent,
    );
    await stand.charakterErstellen(const Character());
    return persistenz;
  }

  /// Öffnet die App wie ein Kind sie öffnet: Der Spielstand wird aus dem
  /// Speicher geladen. Eine neue [sitzung] wirkt wie ein Neustart der App.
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

  /// Prüft, dass das Kind mit seinem Spielstand in der Spielwelt gelandet ist
  /// – nicht in der Charaktererstellung, nicht auf der Altersabfrage.
  void inDerSpielwelt(WidgetTester tester) {
    expect(
      find.byKey(const Key('welt_zurueck_button')),
      findsOneWidget,
      reason: 'Mit Spielstand startet die App direkt in der Spielwelt.',
    );
    expect(
      find.byKey(const Key('charakter_vorschau')),
      findsNothing,
      reason: 'Das Kind landet nicht in der Charaktererstellung.',
    );
    expect(
      find.byKey(const Key('alters_abfrage_screen')),
      findsNothing,
      reason: 'Der Stand trägt ein Alter – keine Altersabfrage.',
    );
  }

  /// Der Betrag, der im Geld-Chip des HUD auf dem Bildschirm steht.
  String geldChip(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('hud_geld_text'))).data!;

  /// Prüft den Geld-Chip der Spielwelt (AK22): Er ist sichtbar und nicht
  /// verdeckt und zeigt wörtlich [erwartet].
  void pruefeGeldChip(
    WidgetTester tester,
    String erwartet, {
    required String grund,
  }) {
    expect(
      find.byKey(const Key('hud_geld_text')).hitTestable(),
      findsOneWidget,
      reason: 'Der Betrag im Geld-Chip des HUD ist sichtbar und nicht '
          'verdeckt.',
    );
    expect(geldChip(tester), erwartet, reason: grund);
  }

  /// Zieht per Drag-and-drop das Stück [von] auf das Ziel [zu] – der Finger
  /// des Kindes vom Stück zur Ablage.
  Future<void> ziehe(WidgetTester tester, Finder von, Finder zu) async {
    final start = tester.getCenter(von);
    final ziel = tester.getCenter(zu);
    await tester.dragFrom(start, ziel - start);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Bildschirmfoto des aktuellen Bildschirms – oder nur von [bereich] –
  /// nach `build/abnahme-bilder/`; darf nie scheitern (kein Prüfkriterium).
  Future<void> fotografieren(
    WidgetTester tester,
    String name, {
    Finder? bereich,
  }) async {
    try {
      await pumpeFuerGolden(tester);
      await expectLater(
        bereich ?? find.byType(MuenzRaketeApp),
        matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
      );
    } catch (e) {
      debugPrint('Bildschirmfoto $name konnte nicht erstellt werden: $e');
    }
  }

  group('AP11 – Negativer Betrag mit Minuszeichen (AK22)', () {
    testWidgets(
      'Kind öffnet die App mit 12,50 € Taschengeld im Minus: Der Geld-Chip der Spielwelt zeigt „-12,50 €“ mit führendem Minus – nach einem Einkauf mit Belohnung „-11,70 €“ und ebenso nach einem Neustart der App (AK22)',
      (tester) async {
        alsTablet(tester);
        final persistenz = await speicherMitTaschengeld(-1250);

        // App öffnen: Das Kind landet mit seinem Stand in der Spielwelt und
        // liest sein Taschengeld im HUD.
        await appStarten(tester, persistenz: persistenz);
        inDerSpielwelt(tester);
        pruefeGeldChip(
          tester,
          '-12,50 €',
          grund: 'AK22: 12,50 € im Minus stehen mit führendem Minuszeichen im '
              'Geld-Chip (das Beispiel des Kriteriums).',
        );
        expect(
          find.text('12,50 €'),
          findsNothing,
          reason: 'AK22: Ohne Minuszeichen wäre der Betrag als Guthaben lesbar.',
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('hud')),
            matching: find.text('-12,50 €'),
          ),
          findsOneWidget,
          reason: 'AK22: Der negative Betrag steht im HUD der Spielwelt.',
        );
        await fotografieren(tester, 'ap11-spielwelt-hud-minus-12-50');
        await fotografieren(
          tester,
          'ap11-hud-minus-12-50',
          bereich: find.byKey(const Key('hud')),
        );

        // Das Kind kauft im Einkaufsladen einen Ball (5,50 €, Stufe 8–9):
        // Beutel der Runde [5 €, 2 €, 1 €] – 5 € und 1 € auf die Kasse,
        // 50 ct Wechselgeld zurückholen.
        await tester.tap(find.byKey(const Key('ort_karte_einkaufsladen')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ort_screen_einkaufsladen')),
          findsOneWidget,
          reason: 'Die Einkaufsladen-Kachel öffnet den Laden.',
        );
        await tester.tap(
          find.byKey(Key('spiel_karte_${EinkaufsladenBezahlen.idWert}')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('ware_ball')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('phase_bezahlen')),
          findsOneWidget,
          reason: 'Nach der Wahl des Balls beginnt das Bezahlen.',
        );
        await ziehe(
          tester,
          find.byKey(const Key('geldstueck_500')),
          find.byKey(const Key('kasse')),
        );
        await ziehe(
          tester,
          find.byKey(const Key('geldstueck_100')),
          find.byKey(const Key('kasse')),
        );
        expect(
          find.byKey(const Key('phase_wechselgeld')),
          findsOneWidget,
          reason: '6,00 € für 5,50 €: Die Wechselgeld-Phase öffnet sich.',
        );
        await ziehe(
          tester,
          find.byKey(const Key('schublade_50')),
          find.byKey(const Key('wechselgeld_fach')),
        );

        // Der Einkauf ist geschafft; die Belohnung nennt ihren positiven
        // Betrag mit Plus (unverändert).
        expect(
          find.text('Geschafft!'),
          findsOneWidget,
          reason: 'Die Belohnung meldet den Erfolg.',
        );
        expect(
          find.text('+0,80 €'),
          findsOneWidget,
          reason: 'Die Belohnung des Einkaufsladens sind 0,80 € – ein positiver '
              'Betrag, mit Plus und ohne Minus.',
        );
        await fotografieren(tester, 'ap11-einkaufsladen-belohnung-plus-0-80');
        await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ort_screen_einkaufsladen')),
          findsOneWidget,
          reason: '„Weiter!“ führt zurück in den Einkaufsladen.',
        );

        // Zurück in die Spielwelt: Das Taschengeld ist um die Belohnung
        // gestiegen und steht weiter im Minus – mit Minuszeichen.
        await tester.tap(find.byKey(const Key('ort_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        inDerSpielwelt(tester);
        pruefeGeldChip(
          tester,
          '-11,70 €',
          grund: 'AK22: -12,50 € + 0,80 € Belohnung = -11,70 € – der neue Betrag '
              'steht weiter mit führendem Minuszeichen im Geld-Chip.',
        );
        expect(
          find.text('11,70 €'),
          findsNothing,
          reason: 'AK22: Ohne Minuszeichen wäre der Betrag als Guthaben lesbar.',
        );
        await fotografieren(tester, 'ap11-spielwelt-hud-minus-11-70');

        // Neustart der App: Das Kind öffnet sie wieder und liest denselben
        // Betrag – auch im gespeicherten Stand steht er weiter im Minus.
        await appStarten(tester, persistenz: persistenz, sitzung: 1);
        inDerSpielwelt(tester);
        pruefeGeldChip(
          tester,
          '-11,70 €',
          grund: 'AK22: Nach dem Neustart zeigt der Geld-Chip den negativen Betrag '
              'weiter mit führendem Minuszeichen.',
        );
        final gesichert = await GameState.laden(persistenz);
        expect(
          gesichert.taschengeldCent,
          -1170,
          reason: 'Im gespeicherten Stand steht der Betrag nach dem Einkauf.',
        );
      },
    );

    // Weitere negative Beträge über einen echten App-Start – abwechselnd auf
    // Fire HD 10 und Lenovo Tab M10 Plus (beide Querformat).
    const negativeBetaege = <({int cent, String text})>[
      (cent: -50, text: '-0,50 €'),
      (cent: -1, text: '-0,01 €'),
      (cent: -99, text: '-0,99 €'),
      (cent: -100, text: '-1,00 €'),
      (cent: -2000, text: '-20,00 €'),
      (cent: -12345, text: '-123,45 €'),
    ];
    for (var i = 0; i < negativeBetaege.length; i++) {
      final fall = negativeBetaege[i];
      final fireHd10 = i.isEven;
      testWidgets(
        'Kind öffnet die App mit ${fall.text} Taschengeld im Minus auf dem '
        '${fireHd10 ? 'Fire HD 10' : 'Lenovo Tab M10 Plus'}: Der Geld-Chip der '
        'Spielwelt zeigt „${fall.text}“ mit führendem Minus (AK22)',
        (tester) async {
          alsTablet(tester, fireHd10: fireHd10);
          final persistenz = await speicherMitTaschengeld(fall.cent);

          await appStarten(tester, persistenz: persistenz);
          inDerSpielwelt(tester);
          pruefeGeldChip(
            tester,
            fall.text,
            grund: 'AK22: ${-fall.cent} Cent im Minus stehen als „${fall.text}“ '
                'mit führendem Minuszeichen im Geld-Chip.',
          );
          expect(
            find.text(fall.text.substring(1)),
            findsNothing,
            reason: 'AK22: Nirgends steht der Betrag ohne Minuszeichen – er '
                'würde als Guthaben gelesen.',
          );
          // Gegenprobe des Finders: Der negative Betrag steht wirklich im HUD.
          expect(
            find.descendant(
              of: find.byKey(const Key('hud')),
              matching: find.text(fall.text),
            ),
            findsOneWidget,
            reason: 'AK22: Der negative Betrag steht im HUD der Spielwelt.',
          );
          if (fall.cent == -50 || fall.cent == -1) {
            await fotografieren(
              tester,
              'ap11-hud-minus-${fall.cent == -50 ? '0-50' : '0-01'}',
              bereich: find.byKey(const Key('hud')),
            );
          }
        },
      );
    }

    // Gegenprobe: Null und Beträge im Plus tragen kein Minuszeichen (die
    // Anzeige ist außer für negative Beträge unverändert).
    const positiveBetaege = <({int cent, String text})>[
      (cent: 0, text: '0,00 €'),
      (cent: 50, text: '0,50 €'),
      (cent: 1250, text: '12,50 €'),
      (cent: 2000, text: '20,00 €'),
    ];
    for (var i = 0; i < positiveBetaege.length; i++) {
      final fall = positiveBetaege[i];
      final fireHd10 = i.isEven;
      testWidgets(
        'Kind öffnet die App mit ${fall.text} Taschengeld (nicht im Minus) auf '
        'dem ${fireHd10 ? 'Fire HD 10' : 'Lenovo Tab M10 Plus'}: Der Geld-Chip '
        'der Spielwelt zeigt „${fall.text}“ ohne Minuszeichen (AK22)',
        (tester) async {
          alsTablet(tester, fireHd10: fireHd10);
          final persistenz = await speicherMitTaschengeld(fall.cent);

          await appStarten(tester, persistenz: persistenz);
          inDerSpielwelt(tester);
          pruefeGeldChip(
            tester,
            fall.text,
            grund: 'AK22: Ein Betrag von null oder im Plus trägt kein '
                'Minuszeichen.',
          );
          expect(
            geldChip(tester).startsWith('-'),
            isFalse,
            reason: 'AK22: Kein führendes Minuszeichen bei einem Betrag ab null.',
          );
        },
      );
    }
  });
}
