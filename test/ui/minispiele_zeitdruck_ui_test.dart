import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/spiel_uhr.dart';

import 'helpers/spiel_oeffnen.dart' show ziehe;

/// Zeitdruck in den drei bisherigen Minispielen nach Alter (Issue „Sechs
/// neue Welten …“, AP7 – AK1 und AK3), gespielt wie ein Kind auf dem Tablet
/// mit der echten App:
///
/// - AK2: Mit 6 Jahren zeigt keines der drei Minispiele eine Uhr (kein
///   Zeitdruck) – sie laufen weiter wie bisher.
/// - AK1: Mit 8 Jahren zeigt jedes Minispiel die Uhr mit 40 Sekunden je Zug,
///   mit 10 Jahren mit 20 Sekunden (spürbarer Zeitdruck).
/// - AK1/AK3: Läuft die Uhr ab, ermutigt Kosmo per Sprachausgabe, die Uhr
///   startet neu, das Spiel bleibt ohne Lesen spielbar und endet in der
///   Belohnung; danach steht keine Uhr mehr.
void main() {
  /// Fire HD 10 quer (1920×1200 px bei DPR 1,5 – 1280×800 dp).
  void alsFireHd10(WidgetTester tester) {
    tester.view.physicalSize = const Size(1920, 1200);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  late FakeSpeechService sprache;

  /// Startet die App mit einem Spielstand für ein Kind mit [alter] direkt in
  /// der Spielwelt.
  Future<GameState> appMitAlter(WidgetTester tester, int alter) async {
    final persistenz = InMemoryPersistence();
    final stand = GameState(persistenz: persistenz, alter: alter);
    await stand.charakterErstellen(const Character());
    sprache = FakeSpeechService();
    await tester.pumpWidget(
      MuenzRaketeApp(
        key: UniqueKey(),
        sound: FakeSoundService(),
        sprache: sprache,
        persistenz: persistenz,
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget,
        reason: 'Mit Spielstand startet die App in der Spielwelt.');
    return stand;
  }

  /// Öffnet das Minispiel des Orts [ort] über seine Auswahl-Karte.
  Future<void> minispielOeffnen(
    WidgetTester tester, {
    required String ort,
    required String spiel,
  }) async {
    await tester.tap(find.byKey(Key('ort_karte_$ort')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(Key('spiel_karte_$spiel')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byKey(Key('spiel_screen_$spiel')), findsOneWidget,
        reason: 'Das Minispiel „$spiel“ ist offen.');
  }

  const spiele = [
    (ort: 'geldstadt', spiel: 'geldstadt_sortieren'),
    (ort: 'einkaufsladen', spiel: 'einkaufsladen_bezahlen'),
    (ort: 'bank', spiel: 'sparabenteuer_werfen'),
  ];

  String sekunden(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('spiel_uhr_sekunden'))).data!;

  testWidgets(
      'Mit 6 Jahren zeigt keines der drei Minispiele eine Uhr (AK2, AK3)',
      (tester) async {
    alsFireHd10(tester);
    await appMitAlter(tester, 6);
    for (final s in spiele) {
      await minispielOeffnen(tester, ort: s.ort, spiel: s.spiel);
      expect(find.byKey(SpielUhr.schluessel), findsNothing,
          reason: 'AK2: Alter 6 – „${s.spiel}“ hat keinen Zeitdruck.');
      expect(find.byKey(const Key('fortschritts-chip')), findsOneWidget,
          reason: 'AK3: Der Phasen-Chip bleibt.');
      await tester.tap(find.byKey(const Key('spiel_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(const Key('ort_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    }
  });

  testWidgets(
      'Mit 8 Jahren zeigt jedes Minispiel die Uhr mit 40 Sekunden, mit 10 Jahren mit 20 (AK1, AK2)',
      (tester) async {
    alsFireHd10(tester);
    for (final (alter, erwartet) in const [(8, '40'), (10, '20')]) {
      await appMitAlter(tester, alter);
      for (final s in spiele) {
        await minispielOeffnen(tester, ort: s.ort, spiel: s.spiel);
        expect(find.byKey(SpielUhr.schluessel), findsOneWidget,
            reason: 'AK1: Alter $alter – „${s.spiel}“ zeigt die Uhr.');
        // Der Bildschirm-Übergang (300 ms, pumpAndSettle) lässt die Uhr schon
        // ein paar Sekunden laufen – sie zeigt den Limit-Wert oder knapp darunter.
        final limit = int.parse(erwartet);
        expect(int.parse(sekunden(tester)), inInclusiveRange(limit - 10, limit),
            reason: 'AK2: Alter $alter – $erwartet Sekunden je Zug.');
        // Der Phasen-Chip ist das erste Kind der Fortschritts-Anzeige; die Uhr
        // steht rechts davon. Gemessen wird gegen den Zurück-Knopf und den Rand.
        final zurueck = tester.getRect(find.byKey(const Key('spiel_zurueck_button')));
        final uhr = tester.getRect(find.byKey(SpielUhr.schluessel));
        expect(zurueck.overlaps(uhr), isFalse,
            reason: 'R10: Uhr und Zurück-Knopf überlappen nicht.');
        expect((Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio).contains(uhr.bottomRight), isTrue,
            reason: 'R10: Die Uhr liegt vollständig auf dem Bildschirm.');
        final phaseRechteck = tester.getRect(find.byKey(const Key('fortschritts-chip')));
        expect(uhr.right, lessThanOrEqualTo(phaseRechteck.right + 0.5),
            reason: 'Die Uhr steht innerhalb der Fortschritts-Anzeige.');
        expect(uhr.height, greaterThanOrEqualTo(AppTouch.min),
            reason: 'R10: Die Uhr ist mindestens 48 dp hoch.');
        await tester.tap(find.byKey(const Key('spiel_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('ort_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
      }
    }
  });

  testWidgets(
      'Läuft die Uhr ab, ermutigt Kosmo, die Uhr startet neu und das Spiel bleibt spielbar (AK1, AK3)',
      (tester) async {
    alsFireHd10(tester);
    await appMitAlter(tester, 10);
    await minispielOeffnen(tester, ort: 'bank', spiel: 'sparabenteuer_werfen');
    expect(sprache.hatGesprochen(KosmoTexte.zeitUm), isFalse,
        reason: 'Vor Ablauf hat Kosmo nichts zur Uhr gesagt.');

    // 20 Sekunden warten (Alter 10): Die Uhr läuft ab.
    await tester.pump(const Duration(seconds: 20));
    expect(find.byKey(SpielUhr.schluessel), findsOneWidget,
        reason: 'AK1: Nach Ablauf bleibt die Uhr da.');
    expect(sekunden(tester), '20', reason: 'AK1: Die Uhr ist wieder voll.');
    expect(find.text(KosmoTexte.zeitUm), findsOneWidget,
        reason: 'AK3: Kosmo erklärt ohne Vorwurf in der Sprechblase.');
    expect(sprache.hatGesprochen(KosmoTexte.zeitUm), isTrue,
        reason: 'AK3: Kosmo liest den Zuspruch vor (ohne Lesen verständlich).');

    // Das Spiel läuft weiter: die Münzen landen im Schwein, Belohnung kommt
    // (Runde der ältesten Stufe mit 10 Jahren, AP7: Ziel 3,80 € aus 2 €,
    // 1 €, 50, 20 und 10 ct; der 20-€-Schein ist die Ablenk-Münze).
    for (final cent in const [200, 100, 50, 20, 10]) {
      await ziehe(
        tester,
        find.byKey(Key('geldstueck_$cent')),
        find.byKey(const Key('sparschwein_einzahlen')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    }
    expect(find.byKey(const Key('belohnung')), findsOneWidget,
        reason: 'AK3: Das Spiel endet in der Belohnung.');
    expect(find.byKey(SpielUhr.schluessel), findsNothing,
        reason: 'Nach Spielende steht keine Uhr mehr.');
    // Der Spielstand der App (geladen aus der Persistenz), nicht die Vorlage.
    final stand = ZustandScope.of(
      tester.element(find.byKey(const Key('spiel_screen_sparabenteuer_werfen'))),
    );
    expect(stand.sterne, 2,
        reason: 'AK1: Der Ablauf zählt wie ein Fehlversuch (2 Sterne).');
    expect(stand.sparschweinCent, 380,
        reason: 'AK3: Der Ablauf zieht nichts ab – das Spielgeld bleibt.');
    expect(stand.taschengeldCent, 230,
        reason: 'AK3: Die Belohnung (+0,30 €) kommt trotz Ablauf vollständig.');
    expect(tester.takeException(), isNull, reason: 'Kein Fehler im Spiel.');
  });
}
