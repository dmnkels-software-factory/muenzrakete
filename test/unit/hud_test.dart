import 'package:flutter/rendering.dart' show RenderParagraph, RenderBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/hud.dart';

import '../ui/helpers/ui_checks.dart';

/// HUD der Spielwelt (AP8, AK27): Sterne, Level, XP und Taschengeld sind
/// jederzeit ablesbar.
///
/// UI-Überholung 2, Teil 2 – AP8 (Kriterium 14): Der Fortschritts-Chip zeigt
/// Level-Kreis, Text und Balken lesbar nebeneinander – ein Kreis mit der
/// Level-Zahl, rechts daneben die Textzeile („Level N · X/100 XP“) und unter
/// ihr der Balken; alle HUD-Texte tragen dieselbe Schrift (vorher war der
/// XP-Text mit 16 dp kleiner als die übrigen und saß gequetscht über dem
/// Balken).
///
/// AP8 (Kriterium 5): Die drei Chips des HUD sind getrennte Blöcke mit fest
/// 12 dp Zwischenraum – auch mit breiten Werten und auf knappem Platz.
void main() {
  /// Baut das HUD allein auf dem Screen (800 dp breit, wie das kleinste
  /// Ziel-Tablet).
  Future<void> hudZeigen(WidgetTester tester, GameState stand) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ZustandScope(
          spielstand: stand,
          child: const Scaffold(body: Center(child: HudBar())),
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Schriftgröße des gebauten Texts mit [schluessel].
  double schriftgroesse(WidgetTester tester, String schluessel) => tester
      .renderObject<RenderParagraph>(
        find.descendant(
          of: find.byKey(Key(schluessel)),
          matching: find.byType(RichText),
        ),
      )
      .text
      .style!
      .fontSize!;

  /// Text eines HUD-Chips (wie das Abnahme-Kit ihn liest).
  String text(WidgetTester tester, String schluessel) =>
      tester.widget<Text>(find.byKey(Key(schluessel))).data!;

  Rect rect(WidgetTester tester, String schluessel) =>
      tester.getRect(find.byKey(Key(schluessel)));

  testWidgets(
    'HUD zeigt Sterne, Level, XP-Fortschritt und Taschengeld (AK27)',
    (tester) async {
      await hudZeigen(
        tester,
        GameState(sterne: 5, xp: 130, taschengeldCent: 340),
      );

      expect(find.byKey(const Key('hud')), findsOneWidget);
      expect(find.text('5'), findsOneWidget, reason: 'Fünf gesammelte Sterne.');
      expect(
        find.text('Level 2'),
        findsOneWidget,
        reason: '130 XP bedeuten Level 2.',
      );
      expect(
        find.text('30/100 XP'),
        findsOneWidget,
        reason: 'XP zählen ins aktuelle Level (130 % 100).',
      );
      expect(find.byKey(const Key('hud_xp_balken')), findsOneWidget);
      expect(
        find.text('3,40 €'),
        findsOneWidget,
        reason: 'Das Taschengeld steht im Geld-Chip.',
      );
    },
  );

  testWidgets('HUD baut mit jedem Fortschritt neu auf', (tester) async {
    final stand = GameState(persistenz: null);
    await hudZeigen(tester, stand);

    expect(find.text('0'), findsOneWidget);
    expect(find.text('Level 1'), findsOneWidget);
    expect(
      find.text('2,00 €'),
      findsOneWidget,
      reason: 'Startgeld laut Spezifikation.',
    );

    // Eine Belohnung ändert alle Ablese-Werte sofort (AK16 → AK27).
    await stand.gibBelohnung(xpGewinn: 40, centGewinn: 50, sterneGewinn: 3);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    expect(find.text('3'), findsOneWidget);
    expect(find.text('40/100 XP'), findsOneWidget);
    expect(
      find.text('2,50 €'),
      findsOneWidget,
      reason: 'Startgeld 2,00 € plus 0,50 € Belohnung.',
    );
    expect(
      text(tester, 'hud_level_kreis_zahl'),
      '1',
      reason: 'Der Level-Kreis zeigt das aktuelle Level.',
    );
  });

  // Issue „Spielstand sicher speichern, Fehlerberichte schlanker, Tests
  // schneller“, AP11 (Kriterium 22): Negative Beträge sind in der Oberfläche
  // mit führendem Minuszeichen lesbar – auch unter einem Euro, wo das
  // Vorzeichen bisher wegfiel („0,50 €“ statt „-0,50 €“).
  testWidgets('HUD zeigt ein negatives Taschengeld mit Minuszeichen (AK22)', (
    tester,
  ) async {
    await hudZeigen(tester, GameState(taschengeldCent: -50, persistenz: null));

    expect(
      text(tester, 'hud_geld_text'),
      '-0,50 €',
      reason: 'AK22: 50 Cent im Minus tragen das Minuszeichen vor dem Betrag.',
    );

    // Belohnung: Der Stand steigt auf 0 € – kein Minuszeichen mehr.
    await tester.pumpWidget(
      MaterialApp(
        home: ZustandScope(
          spielstand: GameState(taschengeldCent: 0, persistenz: null),
          child: const Scaffold(body: Center(child: HudBar())),
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    expect(
      text(tester, 'hud_geld_text'),
      '0,00 €',
      reason: 'AK22: Null ist kein negativer Betrag.',
    );
  });

  group('Fortschritts-Chip: Level-Kreis, Text und Balken (AP8, AK14)', () {
    testWidgets(
      'Der Level-Kreis steht links neben der Textzeile und zeigt die Level-Zahl',
      (tester) async {
        // 120 XP: Level 2, 20/100 XP.
        await hudZeigen(tester, GameState(xp: 120));

        final kreis = rect(tester, 'hud_level_kreis');
        final zahl = rect(tester, 'hud_level_kreis_zahl');
        final level = rect(tester, 'hud_level_zahl');

        expect(
          find.byKey(const Key('hud_level_kreis')),
          findsOneWidget,
          reason: 'Der Fortschritts-Chip trägt den Level-Kreis (Entwurf 02_welt_*).',
        );
        expect(
          text(tester, 'hud_level_kreis_zahl'),
          '2',
          reason: 'Im Kreis steht die Level-Zahl (120 XP = Level 2).',
        );
        expect(
          text(tester, 'hud_level_zahl'),
          'Level 2',
          reason: 'Die Textzeile nennt das Level ausgeschrieben.',
        );
        expect(
          text(tester, 'hud_xp_text'),
          '20/100 XP',
          reason: 'Die Textzeile nennt die XP im aktuellen Level.',
        );
        expect(
          kreis.contains(zahl.center),
          isTrue,
          reason: 'Die Level-Zahl sitzt im Kreis.',
        );
        expect(
          kreis.right,
          lessThanOrEqualTo(level.left + 0.5),
          reason: 'Der Level-Kreis steht links neben der Textzeile.',
        );
        expect(
          kreis.overlaps(level),
          isFalse,
          reason: 'Kreis und Textzeile überlappen sich nicht (8 dp Luft).',
        );
        expect(
          level.left - kreis.right,
          closeTo(AppSpacing.s8, 0.5),
          reason: '8 dp zwischen Kreis und Textzeile.',
        );
        expect(
          kreis.height,
          closeTo(40, 0.5),
          reason:
              'Der Kreis ist so hoch wie die Spalte aus Textzeile und Balken.',
        );
      },
    );

    testWidgets(
      'Die Textzeile steht in einem Stück über dem Balken, der Balken füllt ihre Breite',
      (tester) async {
        await hudZeigen(tester, GameState(xp: 20));

        final level = rect(tester, 'hud_level_zahl');
        final trenner = rect(tester, 'hud_xp_trenner');
        final xp = rect(tester, 'hud_xp_text');
        final balken = rect(tester, 'hud_xp_balken');
        final chip = rect(tester, 'hud_xp');

        // Textzeile: „Level 1 · 20/100 XP“ in Leserichtung, in einer Zeile.
        expect(
          level.top,
          closeTo(xp.top, 0.5),
          reason: '„Level 1“ und „20/100 XP“ stehen in einer Zeile.',
        );
        expect(
          level.bottom,
          closeTo(xp.bottom, 0.5),
          reason: 'Alle Texte der Zeile haben dieselbe Schrifthöhe.',
        );
        expect(
          level.right,
          lessThanOrEqualTo(trenner.left + 0.5),
          reason: 'Der Trenner folgt auf „Level 1“.',
        );
        expect(
          trenner.right,
          lessThanOrEqualTo(xp.left + 0.5),
          reason: '„20/100 XP“ folgt auf den Trenner.',
        );
        // Balken unter der Zeile, so breit wie die Zeile – nicht gequetscht.
        expect(
          balken.top,
          greaterThanOrEqualTo(xp.bottom + AppSpacing.s4 - 0.5),
          reason: 'Der Balken liegt mit 4 dp Luft unter der Textzeile.',
        );
        expect(
          balken.left,
          closeTo(level.left, 0.5),
          reason: 'Der Balken beginnt am Anfang der Textzeile.',
        );
        expect(
          balken.right,
          closeTo(xp.right, 0.5),
          reason: 'Der Balken ist so breit wie die Textzeile (Entwurf).',
        );
        expect(
          balken.height,
          closeTo(12, 0.5),
          reason: 'Der Balken bleibt 12 dp hoch.',
        );
        // Alles im Chip, nichts ragt heraus.
        expect(
          chip.contains(balken.bottomLeft),
          isTrue,
          reason: 'Der Balken liegt im Fortschritts-Chip.',
        );
        expect(
          chip.contains(level.topLeft),
          isTrue,
          reason: 'Die Textzeile liegt im Fortschritts-Chip.',
        );
        expect(
          chip.top,
          lessThanOrEqualTo(level.top - 4 + 0.5),
          reason: 'Die Textzeile hat ihren Innenabstand oben (4 dp).',
        );
        expect(
          chip.bottom,
          greaterThanOrEqualTo(balken.bottom + 4 - 0.5),
          reason: 'Der Balken hat seinen Innenabstand unten (4 dp).',
        );
      },
    );

    testWidgets(
      'Alle HUD-Texte tragen dieselbe Schriftgröße wie Sterne und Geld (18 dp)',
      (tester) async {
        await hudZeigen(tester, GameState(xp: 20));
        const schluessel = [
          'hud_level_kreis_zahl',
          'hud_level_zahl',
          'hud_xp_trenner',
          'hud_xp_text',
        ];
        final sterne = schriftgroesse(tester, 'hud_sterne_zahl');
        final geld = schriftgroesse(tester, 'hud_geld_text');
        expect(
          sterne,
          AppText.fliessFett.fontSize,
          reason: 'Die Stern-Zahl steht in der HUD-Schrift.',
        );
        expect(
          geld,
          AppText.fliessFett.fontSize,
          reason: 'Der Betrag steht in der HUD-Schrift.',
        );
        for (final key in schluessel) {
          expect(
            schriftgroesse(tester, key),
            sterne,
            reason:
                '„$key“ ist so groß wie die übrigen HUD-Texte '
                '(vorher: XP-Text 16 dp statt 18 dp).',
          );
        }
      },
    );

    testWidgets(
      'Auch mit den breitesten Werten wird kein HUD-Text umgebrochen, abgeschnitten oder verkleinert',
      (tester) async {
        // 9990 XP: Level 100 mit 90/100 XP; 1234,56 € Taschengeld – die
        // breitesten Werte, die das HUD anzeigen kann.
        await hudZeigen(
          tester,
          GameState(xp: 9990, sterne: 1234, taschengeldCent: 123456),
        );
        expect(text(tester, 'hud_level_zahl'), 'Level 100');
        expect(text(tester, 'hud_xp_text'), '90/100 XP');
        expect(text(tester, 'hud_geld_text'), '1234,56 €');
        for (final element in find.byType(RichText).evaluate()) {
          final ro = element.renderObject! as RenderParagraph;
          final plain = ro.text.toPlainText();
          expect(
            ro.didExceedMaxLines,
            isFalse,
            reason: '„$plain“ ist nicht abgeschnitten.',
          );
          expect(
            ro.maxLines,
            isNull,
            reason: '„$plain“ hat keine Zeilengrenze – es wird nie ellipsiert.',
          );
        }
        // Die FittedBox des HUD hat nicht verkleinert: Der Balken ist auf dem
        // Screen so hoch wie im Layout (12 dp).
        final balken = tester.renderObject<RenderBox>(
          find.byKey(const Key('hud_xp_balken')),
        );
        final kreis = tester.renderObject<RenderBox>(
          find.byKey(const Key('hud_level_kreis')),
        );
        expect(
          rect(tester, 'hud_xp_balken').height,
          closeTo(balken.size.height, 0.01),
          reason: 'Der Balken ist auf dem Screen 12 dp hoch (Skalierung 1).',
        );
        expect(
          rect(tester, 'hud_level_kreis').height,
          closeTo(kreis.size.height, 0.01),
          reason:
              'Der Level-Kreis ist auf dem Screen 40 dp hoch (Skalierung 1).',
        );
      },
    );
  });

  // Fester Zwischenraum zwischen den drei Chips (UI-Überholung 2, Teil 2 –
  // AP8, Kriterium 5): Review-Befund zu PR #40 – mit breiten Werten stieß der
  // Fortschritts-Chip ohne Abstand an den Geld-Chip.
  group('12 dp zwischen den HUD-Chips (AP8, AK5)', () {
    final breit = GameState(xp: 1295, sterne: 456, taschengeldCent: 12345);
    const chips = ['hud_sterne', 'hud_xp', 'hud_geld'];

    testWidgets(
      'Mit breiten Werten (Level 13 · 95/100 XP, 456 Sterne, 123,45 €) liegen die drei Chips genau 12 dp auseinander',
      (tester) async {
        await hudZeigen(tester, breit);

        expect(text(tester, 'hud_level_zahl'), 'Level 13');
        expect(text(tester, 'hud_xp_text'), '95/100 XP');
        expect(text(tester, 'hud_sterne_zahl'), '456');
        expect(text(tester, 'hud_geld_text'), '123,45 €');

        final bloecke = {for (final k in chips) k: rect(tester, k)};
        pruefeMindestAbstand(bloecke, wo: 'HUD mit breiten Werten');
        // Der Zwischenraum ist fest (nicht nur „mindestens“): 12 dp.
        expect(
          rect(tester, 'hud_xp').left - rect(tester, 'hud_sterne').right,
          closeTo(AppSpacing.s12, 0.01),
          reason: 'Fester Zwischenraum zwischen Sterne- und Fortschritts-Chip.',
        );
        expect(
          rect(tester, 'hud_geld').left - rect(tester, 'hud_xp').right,
          closeTo(AppSpacing.s12, 0.01),
          reason: 'Fester Zwischenraum zwischen Fortschritts- und Geld-Chip.',
        );
        // Alles in einer Zeile.
        for (final k in chips) {
          expect(
            rect(tester, k).center.dy,
            closeTo(rect(tester, 'hud').center.dy, 1),
            reason: '„$k“ steht in der einen HUD-Zeile.',
          );
        }
      },
    );

    testWidgets(
      'Bei zu schmaler Zeile bricht das HUD um, statt Zwischenraum oder Schrift zu schrumpfen',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        // 420 dp: Sterne- und Fortschritts-Chip passen zusammen, der
        // Geld-Chip nicht mehr daneben (früher hätte eine FittedBox das
        // ganze HUD samt Zwischenraum und Schrift verkleinert).
        await tester.pumpWidget(
          MaterialApp(
            home: ZustandScope(
              spielstand: breit,
              child: Scaffold(
                body: Align(
                  alignment: Alignment.topLeft,
                  child: const SizedBox(width: 420, child: HudBar()),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        final sterne = rect(tester, 'hud_sterne');
        final xp = rect(tester, 'hud_xp');
        final geld = rect(tester, 'hud_geld');
        expect(
          geld.top,
          greaterThanOrEqualTo(xp.bottom),
          reason: 'Der Geld-Chip liegt in einer zweiten Zeile.',
        );
        pruefeMindestAbstand({
          'hud_sterne': sterne,
          'hud_xp': xp,
          'hud_geld': geld,
        }, wo: 'HUD bei zu schmaler Zeile');
        expect(
          xp.left - sterne.right,
          closeTo(AppSpacing.s12, 0.01),
          reason: 'Der Zwischenraum bleibt 12 dp.',
        );
        expect(
          geld.top - xp.bottom,
          closeTo(AppSpacing.s12, 0.01),
          reason: 'Der Zeilenabstand ist ebenfalls 12 dp.',
        );
        for (final k in const [
          'hud_sterne_zahl',
          'hud_xp_text',
          'hud_geld_text',
        ]) {
          expect(
            schriftgroesse(tester, k),
            AppText.fliessFett.fontSize,
            reason: '„$k“ bleibt in der 18-dp-Schrift.',
          );
          expect(
            rect(tester, k).height,
            closeTo(
              tester.renderObject<RenderBox>(find.byKey(Key(k))).size.height,
              0.01,
            ),
            reason:
                '„$k“ ist auf dem Screen so hoch wie im Layout (nicht skaliert).',
          );
        }
        expect(
          rect(tester, 'hud').right,
          lessThanOrEqualTo(420.5),
          reason: 'Das HUD bleibt in der 420-dp-Zeile.',
        );
        waechter.pruefen();
      },
    );

    testWidgets(
      'Gegenprobe: Die Messung meldet zwei Chips, die sich mit 0 dp berühren',
      (tester) async {
        Rect r(double l, double t, double w, double h) =>
            Rect.fromLTWH(l, t, w, h);
        final befunde = abstandBefunde({
          'hud_sterne': r(96, 25, 86, 38),
          'hud_xp': r(182, 20, 240, 48),
          'hud_geld': r(422, 27, 127, 34),
        });
        expect(
          befunde.any(
            (b) =>
                b.contains('hud_sterne') &&
                b.contains('hud_xp') &&
                b.contains('0.0 dp'),
          ),
          isTrue,
          reason:
              'Sterne- und Fortschritts-Chip berühren sich: ${befunde.join(' ')}',
        );
        expect(
          befunde.any(
            (b) =>
                b.contains('hud_xp') &&
                b.contains('hud_geld') &&
                b.contains('0.0 dp'),
          ),
          isTrue,
          reason:
              'Fortschritts- und Geld-Chip berühren sich: ${befunde.join(' ')}',
        );
      },
    );
  });
}
