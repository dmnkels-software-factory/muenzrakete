import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';

import '../helfer/alters_abfrage.dart';
import '../helfer/symbol_finder.dart';

/// Abnahme AP4 – Begleitfigur und Vorlesefunktion.
///
/// - AK11: „Die Begleitfigur gibt Hinweise als kurze Dialoge; der Text
///   erscheint und die Sprachausgabe wird ausgelöst.“
///
/// Gespielter Ablauf wie für ein Kind: App zum ersten Mal öffnen → eigenen
/// Charakter gestalten → Raketen-Button drücken → Kosmo begrüßt in der
/// Spielwelt mit Sprechblase (Text + Lautsprecher-Symbol) und liest den
/// Hinweis vor. Danach fliegt das Kind in jeden Ort und Kosmo erklärt auch
/// dort – jeweils mit sichtbarem Text und ausgelöster Sprachausgabe. Ein
/// Tipp auf die Sprechblase lässt Kosmo den Hinweis erneut vorlesen, weil
/// Kinder nicht lesen müssen, um den Hinweis zu verstehen (Anforderung 6).
///
/// Die Sprachausgabe wird über den injizierten FakeSpeechService
/// nachgewiesen (Umgebung „keine“: kein Lautsprecher, kein Android-TTS).
/// AK12 (TTS auf dem Fire HD 10 hörbar) ist manuell zu prüfen.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Tablet-Format der Zielgeräte (Landscape, ~10 Zoll).
  void alsTablet(WidgetTester tester) {
    tester.view.physicalSize = const Size(2560, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// Startet die App wie ein Kind sie öffnen würde – mit einem Fake für die
  /// Sprachausgabe, der jeden Vorlese-Aufruf protokolliert.
  Future<void> appStarten(
    WidgetTester tester, {
    required InMemoryPersistence persistenz,
    required FakeSpeechService sprache,
  }) async {
    await tester.pumpWidget(MuenzRaketeApp(
      sprache: sprache,
      sound: FakeSoundService(),
      persistenz: persistenz,
    ));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Erster Start ohne Spielstand: das Kind gestaltet kurz den Charakter und
  /// drückt den großen Raketen-Button. Danach steht es in der Spielwelt.
  Future<void> erstenCharakterErstellen(WidgetTester tester) async {
    expect(find.byKey(const Key('charakter_vorschau')), findsOneWidget,
        reason: 'Ohne Spielstand beginnt die App in der Charaktererstellung.');
    await tester.tap(find.byKey(const Key('frisur_chip_lang')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('haarfarbe_2')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('start_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await alterBeantworten(tester, 7);
    expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget,
        reason: 'Nach dem Raketen-Start steht das Kind in der Spielwelt.');
  }

  group('AP4 – Begleitfigur in der Spielwelt (AK11)', () {
    testWidgets(
      'Kosmo begrüßt das Kind nach der Charaktererstellung: Sprechblase mit Text und Lautsprecher-Symbol, der Hinweis wird vorgelesen',
      (tester) async {
        alsTablet(tester);
        final sprache = FakeSpeechService();
        await appStarten(
          tester,
          persistenz: InMemoryPersistence(),
          sprache: sprache,
        );
        await erstenCharakterErstellen(tester);

        // Kosmo ist da: Figur …
        expect(find.byKey(const Key('companion')), findsOneWidget,
            reason: 'Die Begleitfigur muss in der Spielwelt erscheinen.');
        // … mit Sprechblase …
        expect(find.byKey(const Key('companion_sprechblase')), findsOneWidget);
        // … in der der Hinweistext steht (nicht nur unsichtbar im Zustand) …
        expect(find.byKey(const Key('companion_text')), findsOneWidget);
        expect(find.text(KosmoTexte.welt), findsOneWidget,
            reason: 'Der Hinweistext muss als Text in der Blase stehen.');
        // … und einem Lautsprecher-Symbol als Piktogramm fürs Vorlesen.
        expect(find.byKey(const Key('companion_vorlesen')), findsOneWidget,
            reason:
                'Ohne Lesekenntnisse muss erkennbar sein, dass vorgelesen '
                'wird (Lautsprecher-Symbol).');
        expect(symbol(Symbol.lautsprecher), findsOneWidget,
            reason: 'Das Vorlesen-Piktogramm ist das eigene Lautsprecher-'
                'Symbol (statt des früheren Material-Icons).');

        // Und der Hinweis wurde tatsächlich vorgelesen (Sprachausgabe
        // ausgelöst, nicht nur Text angezeigt).
        expect(sprache.hatGesprochen(KosmoTexte.welt), isTrue,
            reason:
                'Die Sprachausgabe muss zum Hinweistext ausgelöst werden.');
      },
    );

    testWidgets(
      'Ein Tipp auf die Sprechblase lässt Kosmo den Hinweis erneut vorlesen',
      (tester) async {
        alsTablet(tester);
        final sprache = FakeSpeechService();
        await appStarten(
          tester,
          persistenz: InMemoryPersistence(),
          sprache: sprache,
        );
        await erstenCharakterErstellen(tester);
        expect(sprache.hatGesprochen(KosmoTexte.welt), isTrue);

        final vorAbgang =
            sprache.aufrufe.where((t) => t == KosmoTexte.welt).length;

        // Das Kind kann nicht lesen und tippt auf die Blase mit dem
        // Lautsprecher-Symbol: Kosmo sagt den Hinweis noch einmal.
        await tester.tap(find.byKey(const Key('companion_sprechblase')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.pump();

        final nachAbgang =
            sprache.aufrufe.where((t) => t == KosmoTexte.welt).length;
        expect(nachAbgang, greaterThan(vorAbgang),
            reason:
                'Antippen der Sprechblase muss die Sprachausgabe wiederholen, '
                'sonst versteht ein Kind ohne Lesekenntnisse den Hinweis '
                'nicht erneut.');
      },
    );
  });

  group('AP4 – Begleitfigur in den Orten (AK11)', () {
    testWidgets(
      'In jedem Ort begrüßt Kosmo mit dem ortsspezifischen Hinweis als Text und Sprachausgabe',
      (tester) async {
        alsTablet(tester);
        final sprache = FakeSpeechService();
        await appStarten(
          tester,
          persistenz: InMemoryPersistence(),
          sprache: sprache,
        );
        await erstenCharakterErstellen(tester);

        // Der Hinweistext je Ort (aus der Spezifikation des Screens).
        const hinweise = <String, String>{
          'geldstadt': KosmoTexte.geldstadt,
          'einkaufsladen': KosmoTexte.einkaufsladen,
          'bank': KosmoTexte.bank,
        };

        for (final eintrag in hinweise.entries) {
          final ort = eintrag.key;
          final hinweis = eintrag.value;

          // Das Kind fliegt in den Ort.
          await tester.tap(find.byKey(Key('ort_karte_$ort')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));

          // Kosmo ist auch hier: Sprechblase mit Text …
          expect(find.byKey(const Key('companion')), findsOneWidget,
              reason: 'Kosmo muss auch im Ort $ort erscheinen.');
          expect(find.byKey(const Key('companion_sprechblase')), findsOneWidget);
          expect(find.text(hinweis), findsOneWidget,
              reason:
                  'Im Ort $ort muss Kosmos Hinweistext in der Blase stehen.');
          expect(find.byKey(const Key('companion_vorlesen')), findsOneWidget);

          // … und die Sprachausgabe wurde dafür ausgelöst.
          expect(sprache.hatGesprochen(hinweis), isTrue,
              reason:
                  'Im Ort $ort muss der Hinweis vorgelesen werden.');

          // Zurück in die Übersicht für den nächsten Ort.
          await tester.tap(find.byKey(const Key('ort_zurueck_button')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(find.byKey(Key('ort_karte_$ort')), findsOneWidget);
        }
      },
    );
  });
}
