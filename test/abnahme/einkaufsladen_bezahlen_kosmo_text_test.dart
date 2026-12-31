import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';

import '../helfer/alters_abfrage.dart';
import '../helfer/pruefgroessen.dart';
import 'ui2t2_kit.dart' show fotografieren;
import 'ui_kit.dart';

/// Abnahme AP1 – „Kosmo-Texte im Einkaufsladen passen zur Situation“ (Issue
/// „Einkaufen: Kosmo-Texte passen nicht zur Situation“).
///
/// Im Bezahlen-Screen des Einkaufsladen sagte Kosmo zum Wechselgeld „Du hast
/// zu viel bezahlt!“ – ein Vorwurf, obwohl das Kind nur keine passende Münze
/// hatte – und fiel hinter der Belohnung auf den Text der ersten Phase
/// („Zieh Münzen auf die Kasse“) zurück. Jetzt lautet der Wechselgeld-Text
/// neutral („Jetzt bekommst du Geld zurück! Zieh es dir aus der Schublade.“)
/// und hinter der Belohnung bleibt der Text der letzten Phase stehen.
///
/// Gespielt wird wie ein Kind: App öffnen → Charakter → Alter → Spielwelt →
/// Kachel Einkaufsladen → Auswahl-Karte → Ware antippen → Münzen per Drag auf
/// die Kasse → Wechselgeld aus der Schublade ziehen → Belohnung. Die Sätze
/// werden **Zeichen für Zeichen** mit dem Wortlaut der Spezifikation
/// verglichen (Literale dieser Datei, nicht die Konstanten der App) – in
/// Kosmos Blase (`companion_text`), vollständig sichtbar (nicht gekürzt).
///
/// Preise und Beutel kommen aus dem Alters-Profil (nicht zufällig):
/// - Kind 6 (Stufe 6–7): Apfel 1,00 €, Beutel 2 € und 1 € – die Situation des
///   Issues (2-€-Münze auf die Kasse, Wechselgeld 1 €).
/// - Kind 8 (Stufe 8–9): Ball 5,50 €, Beutel 5 €, 2 €, 1 € – **keine**
///   Kombination bezahlt genau (es gibt keine passende Münze), Wechselgeld
///   1,50 € in zwei Stücken (1 € und 50 ct); Malbuch 2,20 €, Beutel 2 €,
///   50 ct, 20 ct – mit 2 € + 20 ct genau zahlbar.
///
/// Akzeptanzkriterien:
/// - **AK1:** Gab es keine passende Münze, lautet der Kosmo-Text der
///   Wechselgeld-Phase neutral: „Jetzt bekommst du Geld zurück! Zieh es dir
///   aus der Schublade.“ – Zeichen für Zeichen; „Du hast zu viel bezahlt!“
///   erscheint nirgends mehr.
/// - **AK2:** Nach Überzahlen und vollständigem Wechselgeld steht hinter der
///   Belohnung der Wechselgeld-Text statt „Zieh Münzen auf die Kasse“.
/// - **AK3:** Zahlt das Kind passend ohne Wechselgeld, zeigt die Phase hinter
///   der Belohnung unverändert den Bezahlen-Text.
///
/// (AK4 und AK5 sind Projektbefehle – `flutter test test/unit`, `flutter
/// analyze`, `flutter test --exclude-tags langsam`, `flutter test --tags
/// langsam` – und laufen ohne Test hier.)
///
/// Bildschirmfotos nach `build/abnahme-bilder/` (kein Prüfkriterium).
void main() {
  autoUpdateGoldenFiles = true;

  /// AK1: Der neue Satz der Wechselgeld-Phase – Zeichen für Zeichen aus der
  /// Spezifikation (nicht die Konstante der App).
  const wechselgeldText =
      'Jetzt bekommst du Geld zurück! Zieh es dir aus der Schublade.';

  /// Der Bezahlen-Text der Phase bezahlen (bleibt hinter der Belohnung, wenn
  /// kein Wechselgeld floss – AK3; darf nach Wechselgeld nicht zurückkommen –
  /// AK2).
  const bezahlenText =
      'Zieh Münzen auf die Kasse, bis der Preis bezahlt ist!';

  /// Der alte Vorwurf – darf nirgends mehr erscheinen (AK1).
  const alterWechselgeldText = 'Du hast zu viel bezahlt!';

  // ---- AK1 + AK2: Die Situation des Issues (Kind 6, Apfel, 2-€-Münze) -----

  testWidgets(
    'Einkaufen auf 1920×1200: Ein Kind (6) zahlt für den Apfel (1,00 €) mit '
    'der 2-€-Münze zu viel, weil es keine passende Münze nimmt – Kosmo sagt '
    'neutral „Jetzt bekommst du Geld zurück! Zieh es dir aus der Schublade.“ '
    'statt „Du hast zu viel bezahlt!“, das Kind holt das Wechselgeld aus der '
    'Schublade, und hinter der Belohnung bleibt dieser Satz stehen statt „Zieh '
    'Münzen auf die Kasse“ (AK1, AK2)',
    (tester) async {
      alsAufloesung(tester, querGross.groesse);
      final sprache = FakeSpeechService();
      await _einkaufsladenOeffnen(tester, alter: 6, sprache: sprache);

      // Bezahl-Phase: Kosmo erklärt das Bezahlen, die Kasse zeigt den Preis.
      await _tippe(tester, 'ware_apfel');
      expect(
        find.byKey(const Key('phase_bezahlen')),
        findsOneWidget,
        reason: 'Die Ware ist gewählt – die Bezahl-Phase steht.',
      );
      expect(
        find.text('noch 1,00 €'),
        findsOneWidget,
        reason: 'Der Apfel kostet 1,00 € (Stufe 6–7).',
      );
      expect(
        find.byKey(const Key('geldstueck_200')),
        findsOneWidget,
        reason: 'Die 2-€-Münze liegt ziehbar im Beutel.',
      );
      _pruefeKosmoText(
        tester,
        bezahlenText,
        wo: 'in der Bezahl-Phase',
        ak: 'AK2 (Ausgangslage)',
      );
      await _foto(tester, 'ap1-einkaufen-bezahlen-phase');

      // Zu viel gezahlt: Die Wechselgeld-Phase öffnet sich – Kosmo sagt den
      // neutralen Satz, Zeichen für Zeichen; der alte Vorwurf steht nirgends.
      await _ziehe(tester, 'geldstueck_200', 'kasse');
      expect(
        find.byKey(const Key('phase_wechselgeld')),
        findsOneWidget,
        reason: '2,00 € für 1,00 €: Die Wechselgeld-Phase öffnet sich.',
      );
      expect(
        find.text('noch 1,00 €'),
        findsOneWidget,
        reason: 'Das Wechselgeld beträgt 1,00 € (2,00 € − 1,00 €).',
      );
      _pruefeKosmoText(
        tester,
        wechselgeldText,
        wo: 'in der Wechselgeld-Phase',
        ak: 'AK1',
        darfNicht: [alterWechselgeldText, bezahlenText],
      );
      expect(
        sprache.hatGesprochen(wechselgeldText),
        isTrue,
        reason: 'AK1: Kosmo liest den neutralen Satz vor – so hört das Kind '
            'keinen Vorwurf (gesprochen wurde: ${sprache.aufrufe.toList()}).',
      );
      expect(
        sprache.hatGesprochen(alterWechselgeldText),
        isFalse,
        reason: 'AK1: Der alte Vorwurf wird nicht gesprochen.',
      );
      await _foto(tester, 'ap1-einkaufen-wechselgeld-phase');

      // Wechselgeld vollständig aus der Schublade: Die Belohnung erscheint –
      // und dahinter bleibt der Wechselgeld-Text stehen.
      await _ziehe(tester, 'schublade_100', 'wechselgeld_fach');
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason: 'Das vollständige Wechselgeld beendet den Einkauf.',
      );
      expect(
        find.text('Geschafft!'),
        findsOneWidget,
        reason: 'Die Belohnung meldet den Erfolg.',
      );
      _pruefeKosmoText(
        tester,
        wechselgeldText,
        wo: 'hinter der Belohnung',
        ak: 'AK2',
        darfNicht: [bezahlenText, alterWechselgeldText],
      );
      await _foto(tester, 'ap1-einkaufen-belohnung-nach-wechselgeld');
    },
  );

  // ---- AK1 + AK2: Keine passende Münze, Wechselgeld in zwei Stücken ------

  testWidgets(
    'Einkaufen auf 1280×800: Ein Kind (8) kann den Ball (5,50 €) mit keinem '
    'Stück im Beutel genau bezahlen, zahlt mit 5 € und 2 € zu viel – Kosmo sagt '
    'neutral „Jetzt bekommst du Geld zurück! Zieh es dir aus der Schublade.“; '
    'nach der 1-€-Münze bleibt es dabei, nach den 50 ct steht die Belohnung und '
    'dahinter weiter dieser Satz statt „Zieh Münzen auf die Kasse“ (AK1, AK2)',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      final sprache = FakeSpeechService();
      await _einkaufsladenOeffnen(tester, alter: 8, sprache: sprache);

      // Bezahl-Phase: Der Beutel hat 5 €, 2 € und 1 € – keine Kombination
      // ergibt 5,50 €, das Kind muss zu viel zahlen.
      await _tippe(tester, 'ware_ball');
      expect(
        find.byKey(const Key('phase_bezahlen')),
        findsOneWidget,
        reason: 'Die Ware ist gewählt – die Bezahl-Phase steht.',
      );
      expect(
        find.text('noch 5,50 €'),
        findsOneWidget,
        reason: 'Der Ball kostet 5,50 € (Stufe 8–9).',
      );
      for (final cent in const [500, 200, 100]) {
        expect(
          find.byKey(Key('geldstueck_$cent')),
          findsOneWidget,
          reason: 'Das Stück $cent Cent liegt ziehbar im Beutel – zusammen '
              'ergibt keine Kombination 5,50 €.',
        );
      }
      _pruefeKosmoText(
        tester,
        bezahlenText,
        wo: 'in der Bezahl-Phase',
        ak: 'AK2 (Ausgangslage)',
      );

      // Der 5-€-Schein: noch nicht zu viel – Kosmo bleibt beim Bezahlen.
      await _ziehe(tester, 'geldstueck_500', 'kasse');
      expect(
        find.text('noch 0,50 €'),
        findsOneWidget,
        reason: 'Nach dem 5-€-Schein fehlen noch 50 ct.',
      );
      expect(
        find.byKey(const Key('phase_wechselgeld')),
        findsNothing,
        reason: 'Noch ist nichts zu viel gezahlt – keine Wechselgeld-Phase.',
      );
      _pruefeKosmoText(
        tester,
        bezahlenText,
        wo: 'nach dem 5-€-Schein',
        ak: 'AK2 (Ausgangslage)',
      );

      // Die 2-€-Münze dazu: 7,00 € für 5,50 € – Wechselgeld-Phase mit dem
      // neutralen Satz.
      await _ziehe(tester, 'geldstueck_200', 'kasse');
      expect(
        find.byKey(const Key('phase_wechselgeld')),
        findsOneWidget,
        reason: '7,00 € für 5,50 €: Die Wechselgeld-Phase öffnet sich.',
      );
      expect(
        find.text('noch 1,50 €'),
        findsOneWidget,
        reason: 'Das Wechselgeld beträgt 1,50 € (7,00 € − 5,50 €).',
      );
      _pruefeKosmoText(
        tester,
        wechselgeldText,
        wo: 'in der Wechselgeld-Phase',
        ak: 'AK1',
        darfNicht: [alterWechselgeldText, bezahlenText],
      );
      expect(
        sprache.hatGesprochen(wechselgeldText),
        isTrue,
        reason: 'AK1: Kosmo liest den neutralen Satz vor.',
      );
      await _foto(tester, 'ap1-einkaufen-wechselgeld-phase-klein');

      // Erstes Wechselgeld (1 €): noch nicht vollständig – die Phase bleibt,
      // der Satz bleibt.
      await _ziehe(tester, 'schublade_100', 'wechselgeld_fach');
      expect(
        find.text('noch 0,50 €'),
        findsOneWidget,
        reason: 'Nach der 1-€-Münze fehlt noch der Rest des Wechselgelds.',
      );
      expect(
        find.byKey(const Key('belohnung')),
        findsNothing,
        reason: 'Das Wechselgeld ist noch nicht vollständig – keine Belohnung.',
      );
      _pruefeKosmoText(
        tester,
        wechselgeldText,
        wo: 'nach dem ersten Wechselgeld',
        ak: 'AK1',
      );

      // Letztes Wechselgeld (50 ct): Die Belohnung erscheint – und dahinter
      // bleibt der Wechselgeld-Text stehen.
      await _ziehe(tester, 'schublade_50', 'wechselgeld_fach');
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason: 'Das vollständige Wechselgeld beendet den Einkauf.',
      );
      expect(
        find.text('Geschafft!'),
        findsOneWidget,
        reason: 'Die Belohnung meldet den Erfolg.',
      );
      _pruefeKosmoText(
        tester,
        wechselgeldText,
        wo: 'hinter der Belohnung',
        ak: 'AK2',
        darfNicht: [bezahlenText, alterWechselgeldText],
      );
      await _foto(tester, 'ap1-einkaufen-belohnung-nach-wechselgeld-klein');
    },
  );

  // ---- AK3: Passende Zahlung ohne Wechselgeld ------------------------------

  testWidgets(
    'Einkaufen auf 1920×1200: Ein Kind (8) zahlt für das Malbuch (2,20 €) '
    'genau mit 2 € und 20 ct – ohne Wechselgeld zeigt Kosmo hinter der '
    'Belohnung unverändert den Bezahlen-Text „Zieh Münzen auf die Kasse, bis '
    'der Preis bezahlt ist!“ und nicht den Wechselgeld-Text (AK3)',
    (tester) async {
      alsAufloesung(tester, querGross.groesse);
      final sprache = FakeSpeechService();
      await _einkaufsladenOeffnen(tester, alter: 8, sprache: sprache);

      // Bezahl-Phase: Das Malbuch lässt sich mit 2 € + 20 ct genau bezahlen.
      await _tippe(tester, 'ware_malbuch');
      expect(
        find.byKey(const Key('phase_bezahlen')),
        findsOneWidget,
        reason: 'Die Ware ist gewählt – die Bezahl-Phase steht.',
      );
      expect(
        find.text('noch 2,20 €'),
        findsOneWidget,
        reason: 'Das Malbuch kostet 2,20 € (Stufe 8–9).',
      );
      for (final cent in const [200, 50, 20]) {
        expect(
          find.byKey(Key('geldstueck_$cent')),
          findsOneWidget,
          reason: 'Das Stück $cent Cent liegt ziehbar im Beutel.',
        );
      }
      _pruefeKosmoText(
        tester,
        bezahlenText,
        wo: 'in der Bezahl-Phase',
        ak: 'AK3 (Ausgangslage)',
      );

      // 2 €: noch nicht bezahlt – der Bezahlen-Text bleibt.
      await _ziehe(tester, 'geldstueck_200', 'kasse');
      expect(
        find.text('noch 0,20 €'),
        findsOneWidget,
        reason: 'Nach der 2-€-Münze fehlen noch 20 ct.',
      );
      _pruefeKosmoText(
        tester,
        bezahlenText,
        wo: 'nach der 2-€-Münze',
        ak: 'AK3 (Ausgangslage)',
      );

      // 20 ct dazu: genau bezahlt – die Belohnung erscheint ohne Wechselgeld-
      // Phase, und dahinter steht unverändert der Bezahlen-Text.
      await _ziehe(tester, 'geldstueck_20', 'kasse');
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason: 'Der genau bezahlte Einkauf endet in der Belohnung.',
      );
      expect(
        find.text('Geschafft!'),
        findsOneWidget,
        reason: 'Die Belohnung meldet den Erfolg.',
      );
      expect(
        find.byKey(const Key('phase_wechselgeld')),
        findsNothing,
        reason: 'Ohne Wechselgeld gab es keine Wechselgeld-Phase.',
      );
      _pruefeKosmoText(
        tester,
        bezahlenText,
        wo: 'hinter der Belohnung',
        ak: 'AK3',
        darfNicht: [wechselgeldText],
      );
      expect(
        sprache.hatGesprochen(wechselgeldText),
        isFalse,
        reason: 'AK3: Ohne Wechselgeld wurde der Wechselgeld-Satz nie '
            'gesprochen (gesprochen wurde: ${sprache.aufrufe.toList()}).',
      );
      await _foto(tester, 'ap1-einkaufen-belohnung-nach-exakter-zahlung');
    },
  );
}

// ---- Gemeinsame Abläufe und Helfer ------------------------------------------

/// Startet die App mit der zählenden Sprachausgabe und einer Persistenz.
Future<void> _appStarten(
  WidgetTester tester, {
  required FakeSpeechService sprache,
}) async {
  await tester.pumpWidget(
    MuenzRaketeApp(
      sound: FakeSoundService(),
      sprache: sprache,
      persistenz: InMemoryPersistence(),
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

/// Erster Start wie ein Kind ihn erlebt: Raketen-Button → Kosmo fragt das
/// Alter → Spielwelt.
Future<void> _charakterUndStart(WidgetTester tester, {required int alter}) async {
  expect(
    find.byKey(const Key('start_button')),
    findsOneWidget,
    reason: 'Ohne Spielstand startet die App in der Charakter-Erstellung.',
  );
  await _tippe(tester, 'start_button');
  await alterBeantworten(tester, alter);
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('welt_zurueck_button')),
    findsOneWidget,
    reason: 'Nach dem Raketen-Start steht das Kind in der Spielwelt.',
  );
}

/// Spielwelt → Kachel Einkaufsladen → Auswahl-Karte „Einkaufen“ → die Ware-
/// Auswahl des Minispiels steht.
Future<void> _einkaufsladenOeffnen(
  WidgetTester tester, {
  required int alter,
  required FakeSpeechService sprache,
}) async {
  await _appStarten(tester, sprache: sprache);
  await _charakterUndStart(tester, alter: alter);
  await _tippe(tester, 'ort_karte_einkaufsladen');
  expect(
    find.byKey(const Key('ort_screen_einkaufsladen')),
    findsOneWidget,
    reason: 'Die Kachel öffnet den Einkaufsladen.',
  );
  await _tippe(tester, 'spiel_karte_einkaufsladen_bezahlen');
  expect(
    find.byKey(const Key('spiel_screen_einkaufsladen_bezahlen')),
    findsOneWidget,
    reason: 'Die Auswahl-Karte muss das Minispiel öffnen.',
  );
  expect(
    find.byKey(const Key('phase_ware')),
    findsOneWidget,
    reason: 'Das Minispiel beginnt mit der Ware-Auswahl.',
  );
}

/// Tippt das Element mit Key [schluessel] an und wartet die Rückmeldung ab.
Future<void> _tippe(WidgetTester tester, String schluessel) async {
  final finder = find.byKey(Key(schluessel));
  expect(
    finder.hitTestable(),
    findsOneWidget,
    reason: '„$schluessel“ muss antippbar sein (sichtbar, nicht verdeckt).',
  );
  await tester.tap(finder);
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

/// Zieht das Element [von] auf [zu] (Drag-and-drop) und wartet die Animation.
Future<void> _ziehe(WidgetTester tester, String von, String zu) async {
  final start = tester.getCenter(find.byKey(Key(von)));
  final ziel = tester.getCenter(find.byKey(Key(zu)));
  await tester.dragFrom(start, ziel - start);
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

/// Der Text, der gerade in Kosmos Sprechblase steht.
String _blasenText(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('companion_text'))).data!;

/// Prüft Kosmos Satz [erwartet] Zeichen für Zeichen – in der Blase
/// (`companion_text`), als sichtbarer Text, vollständig (nicht gekürzt) – und
/// dass keiner der Sätze in [darfNicht] (auch nicht als Teil eines Satzes)
/// irgendwo auf dem Bildschirm steht. [wo] und [ak] benennen die Stelle in
/// den Meldungen.
void _pruefeKosmoText(
  WidgetTester tester,
  String erwartet, {
  required String wo,
  required String ak,
  List<String> darfNicht = const [],
}) {
  final blase = find.byKey(const Key('companion_text'));
  expect(
    blase,
    findsOneWidget,
    reason: '$ak: Genau eine Kosmo-Blase steht auf dem Bildschirm ($wo).',
  );
  expect(
    _blasenText(tester),
    erwartet,
    reason: '$ak: Kosmos Satz $wo muss Zeichen für Zeichen '
        '„$erwartet“ lauten – gefunden wurde „${_blasenText(tester)}“.',
  );
  expect(
    find.text(erwartet),
    findsOneWidget,
    reason: '$ak: Der Satz steht $wo genau einmal als Text da.',
  );
  expect(
    tester.renderObject<RenderParagraph>(blase).didExceedMaxLines,
    isFalse,
    reason: '$ak: Der Satz ist $wo vollständig zu lesen – nicht gekürzt.',
  );
  for (final text in darfNicht) {
    expect(
      find.textContaining(text),
      findsNothing,
      reason: '$ak: „$text“ darf $wo nirgends auf dem Bildschirm stehen.',
    );
  }
}

/// Bildschirmfoto nach `build/abnahme-bilder/` – kein Prüfkriterium, ein
/// misslungenes Foto lässt keinen Test scheitern.
Future<void> _foto(WidgetTester tester, String name) async {
  try {
    await fotografieren(tester, name);
  } catch (fehler) {
    printOnFailure('Bildschirmfoto „$name“ nicht entstanden: $fehler');
  }
}
