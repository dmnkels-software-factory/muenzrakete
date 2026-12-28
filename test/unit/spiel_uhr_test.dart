import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/spiel_geruest.dart';
import 'package:muenzrakete/ui/widgets/spiel_uhr.dart';

/// Spiel-Uhr der Minispiele (Issue „Sechs neue Welten …“, AP7 – AK1): Der
/// Zeitdruck nach Alter ist sichtbar, läuft je Zug ab, startet nach jedem
/// Zug neu und ruft das Spiel einmal bei null – ohne Dauer-Animation, damit
/// Tests und Spielfeld zur Ruhe kommen.
void main() {
  Widget uhrImRahmen({
    required Duration limit,
    required int zug,
    VoidCallback? beiAbgelaufen,
    bool kompakt = false,
  }) => MaterialApp(
    home: Scaffold(
      body: Center(
        child: SpielUhr(
          limit: limit,
          zug: zug,
          beiAbgelaufen: beiAbgelaufen,
          kompakt: kompakt,
        ),
      ),
    ),
  );

  String sekunden(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('spiel_uhr_sekunden'))).data!;

  testWidgets('Die Uhr zeigt das Limit und zählt je Sekunde um eins herunter',
      (tester) async {
    await tester.pumpWidget(uhrImRahmen(limit: const Duration(seconds: 20), zug: 0));
    expect(find.byKey(SpielUhr.schluessel), findsOneWidget,
        reason: 'AK1: Mit Zeitdruck steht die Uhr im Spiel.');
    expect(sekunden(tester), '20', reason: 'AK2: Alter 10 – 20 Sekunden je Zug.');
    for (var erwartet = 19; erwartet >= 16; erwartet--) {
      await tester.pump(const Duration(seconds: 1));
      expect(sekunden(tester), '$erwartet',
          reason: 'AK1: Nach einer Sekunde sind $erwartet Sekunden übrig.');
    }
    expect(tester.takeException(), isNull, reason: 'Kein Layout-Fehler.');
  });

  testWidgets('pumpAndSettle kommt zur Ruhe, obwohl die Uhr tickt', (tester) async {
    await tester.pumpWidget(uhrImRahmen(limit: const Duration(seconds: 40), zug: 0));
    await tester.pumpAndSettle();
    expect(find.byKey(SpielUhr.schluessel), findsOneWidget,
        reason: 'AK1: Die Uhr läuft, ohne Dauer-Animation.');
  });

  testWidgets('Bei null ruft die Uhr das Spiel genau einmal auf und steht dann',
      (tester) async {
    var abgelaufen = 0;
    await tester.pumpWidget(
      uhrImRahmen(
        limit: const Duration(seconds: 3),
        zug: 0,
        beiAbgelaufen: () => abgelaufen++,
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(abgelaufen, 0, reason: 'Vor Ablauf passiert nichts.');
    await tester.pump(const Duration(seconds: 1));
    expect(abgelaufen, 1, reason: 'AK1: Bei null wird das Spiel informiert.');
    expect(sekunden(tester), '0', reason: 'Die Uhr steht auf null.');
    await tester.pump(const Duration(seconds: 10));
    expect(abgelaufen, 1,
        reason: 'Nach Ablauf läuft die Uhr nicht weiter (kein zweiter Aufruf).');
  });

  testWidgets('Ein neuer Zug startet die Uhr wieder voll', (tester) async {
    final zustand = ValueNotifier<int>(0);
    addTearDown(zustand.dispose);
    await tester.pumpWidget(
      ValueListenableBuilder<int>(
        valueListenable: zustand,
        builder: (context, zug, _) =>
            uhrImRahmen(limit: const Duration(seconds: 10), zug: zug),
      ),
    );
    await tester.pump(const Duration(seconds: 7));
    expect(sekunden(tester), '3', reason: 'Nach 7 Sekunden sind 3 übrig.');
    zustand.value = 1;
    await tester.pump();
    expect(sekunden(tester), '10', reason: 'AK1: Nach einem Zug ist die Uhr wieder voll.');
    await tester.pump(const Duration(seconds: 3));
    expect(sekunden(tester), '7', reason: 'Die neue Zeit läuft ab.');
  });

  testWidgets('Der Balken leert sich mit der Zeit und wechselt die Farbe',
      (tester) async {
    await tester.pumpWidget(uhrImRahmen(limit: const Duration(seconds: 20), zug: 0));
    Color? fuellung() => tester
        .widget<Container>(find.byKey(const Key('spiel_uhr_balken_fuellung')))
        .color;

    expect(fuellung(), AppColors.anzeigeText, reason: 'Am Anfang grün.');
    await tester.pump(const Duration(seconds: 12));
    expect(fuellung(), AppColors.gold, reason: 'Nach der Hälfte gold.');
    await tester.pump(const Duration(seconds: 4));
    expect(fuellung(), AppColors.fehler, reason: 'Im letzten Viertel rot.');
    final groesse = tester.getSize(find.byKey(SpielUhr.schluessel));
    expect(groesse.height, greaterThanOrEqualTo(AppTouch.min),
        reason: 'AK1: Die Uhr ist mindestens 48 dp hoch (R10).');
  });

  testWidgets('Ohne Zeitlimit zeigt phaseMitUhr nur den Phasen-Chip',
      (tester) async {
    const chip = SizedBox(key: Key('phase_test'), width: 50, height: 50);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: phaseMitUhr(
            phase: chip,
            zeitLimit: null,
            zug: 0,
            beiAbgelaufen: null,
            kompakt: false,
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('phase_test')), findsOneWidget,
        reason: 'AK2: Alter 6 – kein Zeitdruck, der Chip bleibt allein.');
    expect(find.byKey(SpielUhr.schluessel), findsNothing,
        reason: 'AK2: Alter 6 – keine Uhr im Spiel.');
  });

  testWidgets('Mit Zeitlimit steht die Uhr rechts vom Chip; nach Spielende nicht',
      (tester) async {
    Widget baue(Duration? limit, {bool fertig = false}) => MaterialApp(
      home: Scaffold(
        body: phaseMitUhr(
          phase: const SizedBox(key: Key('phase_test'), width: 50, height: 50),
          zeitLimit: limit,
          zug: 0,
          beiAbgelaufen: null,
          kompakt: false,
          fertig: fertig,
        ),
      ),
    );
    await tester.pumpWidget(baue(const Duration(seconds: 40)));
    final chip = tester.getRect(find.byKey(const Key('phase_test')));
    final uhr = tester.getRect(find.byKey(SpielUhr.schluessel));
    expect(uhr.left, greaterThanOrEqualTo(chip.right),
        reason: 'AK1: Alter 8 – die Uhr steht rechts vom Chip, ohne Überlappung.');
    expect(chip.overlaps(uhr), isFalse, reason: 'R10: keine Überlappung.');
    await tester.pumpWidget(baue(const Duration(seconds: 40), fertig: true));
    expect(find.byKey(SpielUhr.schluessel), findsNothing,
        reason: 'Nach Spielende steht keine Uhr mehr (die Feier ist ungestört).');
  });

  testWidgets('Die kompakte Uhr stapelt Zahl über Balken und bleibt schmal',
      (tester) async {
    await tester.pumpWidget(uhrImRahmen(
      limit: const Duration(seconds: 40),
      zug: 0,
      kompakt: true,
    ));
    final groesse = tester.getSize(find.byKey(SpielUhr.schluessel));
    expect(groesse.height, greaterThanOrEqualTo(AppTouch.min),
        reason: 'R10: Die kompakte Uhr ist mindestens 48 dp hoch.');
    expect(groesse.width, greaterThanOrEqualTo(AppTouch.min),
        reason: 'R10: Die kompakte Uhr ist mindestens 48 dp breit.');
    expect(groesse.width, lessThanOrEqualTo(AppSpacing.s48 + AppSpacing.s16),
        reason: 'Die kompakte Uhr ist höchstens 64 dp breit – sie teilt die '
            '64-dp-Fußzeile mit Kosmos Hinweis.');
    final zahl = tester.getRect(find.byKey(const Key('spiel_uhr_sekunden')));
    final balken = tester.getRect(find.byKey(const Key('spiel_uhr_balken')));
    expect(balken.top, greaterThanOrEqualTo(zahl.bottom),
        reason: 'Kompakt steht der Balken unter der Zahl, nicht daneben.');
    expect(zahl.overlaps(balken), isFalse, reason: 'R10: keine Überlappung.');
    expect(tester.takeException(), isNull, reason: 'Kein Layout-Fehler.');
  });

  testWidgets(
      'Mit der kompakten Uhr bleibt Kosmos längster Tipp im Phone-Quer-Format '
      'vollständig lesbar (736×414 mit Safe-Area-Rändern)', (tester) async {
    // Schmalstes Prüfformat der Abnahme (ui2t3_ap3): 736×414 dp mit 47 dp
    // Safe-Area links und rechts – die Fußzeile hat dort am wenigsten Platz.
    tester.view.physicalSize = const Size(736, 414);
    tester.view.devicePixelRatio = 1.0;
    const insets = FakeViewPadding(left: 47, top: 24, right: 47, bottom: 34);
    tester.view.padding = insets;
    tester.view.viewPadding = insets;
    addTearDown(tester.view.reset);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);

    // Phasen-Chip wie im Sparabenteuer (Piktogramm + „Sparen“, 40 dp hoch).
    final chip = Container(
      key: const Key('phase_werfen'),
      height: 40,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s8,
        vertical: AppSpacing.s4,
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: 20, height: 20),
          SizedBox(width: AppSpacing.s4),
          Text('Sparen', style: AppText.hinweisLeiste),
        ],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: Padding(
              // Außenabstand des SpielGeruest im Kompaktmodus.
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s12,
                AppSpacing.s4,
                AppSpacing.s12,
                AppSpacing.s4,
              ),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: SpielGeruestFusszeile(
                  links: phaseMitUhr(
                    phase: chip,
                    zeitLimit: const Duration(seconds: 40),
                    zug: 0,
                    beiAbgelaufen: null,
                    kompakt: true,
                  ),
                  kosmoText: KosmoTexte.sparabenteuerTippZuGross,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final text = tester.renderObject<RenderParagraph>(
      find.byKey(const Key('companion_text')),
    );
    expect(find.byKey(SpielUhr.schluessel), findsOneWidget,
        reason: 'AK1: Alter 8 – die Uhr steht in der Fußzeile.');
    expect(text.didExceedMaxLines, isFalse,
        reason: 'R10: Kosmos längster Tipp wird nicht abgeschnitten, obwohl '
            'die Uhr in der Fußzeile steht.');
    final uhr = tester.getRect(find.byKey(SpielUhr.schluessel));
    final leiste = tester.getRect(find.byKey(const Key('hinweis-leiste')));
    expect(uhr.overlaps(leiste), isFalse,
        reason: 'R10: Uhr und Hinweis-Leiste überlappen nicht.');
    expect(tester.takeException(), isNull, reason: 'Kein Layout-Fehler.');
  });
}
