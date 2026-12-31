import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/money/money.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/muenz_reihe.dart';

/// Münz-Reihe (Issue „Sechs neue Welten mit 18 Minispielen“, AP1 – Baustein
/// `MuenzReihe`): Review zu PR #35 – In den Stufen 1–2 der Tabelle 1
/// (`einEuroStuecke`) ist jeder ganze Euro ein eigenes 1-€-Stück, damit Kinder
/// Ziel, Preis und Gespartes zählen können („gezählt, nicht gerechnet“); ein
/// 2-€-Stück am Ziel sah für das Kind aus wie die 1 € an der Station. Ab
/// Stufe 3 (Standard) bleibt die größte Münze zuerst, 50 ct die halbe Münze.
void main() {
  /// Die Münzen der Reihe in [bereich] in Reihenfolge (Schlüssel `muenz_0`,
  /// `muenz_1` …, wie die Abnahme sie liest) – die Cent-Werte der Stücke.
  List<int> stueckeIn(WidgetTester tester, Finder bereich) {
    final stuecke = <int>[];
    for (var i = 0; ; i++) {
      final muenze = find.descendant(
        of: bereich,
        matching: find.byKey(Key('muenz_$i')),
      );
      if (muenze.evaluate().isEmpty) break;
      stuecke.add(tester.widget<GeldStueckWidget>(muenze).cent);
    }
    return stuecke;
  }

  /// Pumpt eine [MuenzReihe] mit [cent] über den Schlüssel `reihe`.
  Future<void> reihePumpen(
    WidgetTester tester,
    int cent, {
    bool einEuroStuecke = false,
    bool mitZiffer = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: Center(
            child: MuenzReihe(
              key: const Key('reihe'),
              cent: cent,
              einEuroStuecke: einEuroStuecke,
              mitZiffer: mitZiffer,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('MuenzReihe zeigt 200 ct in Stufe 1 (einEuroStuecke) als zwei 1-€-Stücke '
      '– zwei muenz_-Einträge à 100 ct, Summe unverändert 200 ct, kein drittes '
      'Stück und keine Ziffer (Review PR #35)', (tester) async {
    await reihePumpen(tester, 200, einEuroStuecke: true);
    final reihe = find.byKey(const Key('reihe'));

    final stuecke = stueckeIn(tester, reihe);
    expect(
      stuecke,
      [100, 100],
      reason:
          'Das Ziel 2 € der Stufe 1 besteht aus zwei 1-€-Stücken wie das '
          'Gesparte im Schwein – zählbar ohne Wertzahl zu lesen.',
    );
    expect(
      find.descendant(of: reihe, matching: find.byKey(const Key('muenz_2'))),
      findsNothing,
      reason: 'Kein drittes Stück.',
    );
    expect(
      stuecke.fold(0, (summe, cent) => summe + cent),
      200,
      reason: 'Die Stücke ergeben zusammen unverändert den Betrag.',
    );
    expect(
      find.descendant(
        of: reihe,
        matching: find.byKey(const Key('muenz_reihe_ziffer')),
      ),
      findsNothing,
      reason: 'Ohne mitZiffer steht keine Ziffer da (Stufen 1–2).',
    );
    expect(
      MuenzReihe(einEuroStuecke: true, cent: 200).stuecke,
      [100, 100],
      reason:
          'Die Stückelung der Reihe ist die zählbare (Geld.stueckelnZaehlbar).',
    );
  });

  testWidgets(
    'MuenzReihe zeigt ohne einEuroStuecke (ab Stufe 3) die größte Münze zuerst '
    '– 200 ct als ein 2-€-Stück mit Ziffer; die Standard-Stückelung ist '
    'unverändert',
    (tester) async {
      await reihePumpen(tester, 200, mitZiffer: true);
      final reihe = find.byKey(const Key('reihe'));

      expect(
        stueckeIn(tester, reihe),
        [200],
        reason:
            'Ab Stufe 3 bleibt es bei der bisherigen Stückelung '
            '(Geld.stueckeln) – die Ziffer steht daneben.',
      );
      final ziffer = find.descendant(
        of: reihe,
        matching: find.byKey(const Key('muenz_reihe_ziffer')),
      );
      expect(ziffer, findsOneWidget, reason: 'Ab Stufe 3 steht die Ziffer da.');
      expect(
        tester.widget<Text>(ziffer).data,
        '2 €',
        reason: 'Die Ziffer nennt den Betrag kurz.',
      );
      expect(
        MuenzReihe(cent: 200).stuecke,
        Geld.stueckeln(200),
        reason: 'Standard ist die bisherige Stückelung (größte Münze zuerst).',
      );
    },
  );

  testWidgets(
    'MuenzReihe mit einEuroStuecke zählt auch 3 € und 5 € in 1-€-Stücken und '
    'lässt 50 ct die halbe Münze (150 ct → 1 € und 50 ct)',
    (tester) async {
      expect(MuenzReihe(einEuroStuecke: true, cent: 300).stuecke, [
        100,
        100,
        100,
      ], reason: 'Ziel 3 € der Stufe 2: drei Stücke.');
      expect(MuenzReihe(einEuroStuecke: true, cent: 500).stuecke, [
        100,
        100,
        100,
        100,
        100,
      ], reason: 'Wunsch 5 € der Stufe 2: fünf Stücke.');
      expect(MuenzReihe(einEuroStuecke: true, cent: 150).stuecke, [
        100,
        50,
      ], reason: '50 ct bleiben die halbe Münze.');
      expect(MuenzReihe(einEuroStuecke: true, cent: 50).stuecke, [
        50,
      ], reason: 'Unter einem Euro zerfällt der Betrag wie bisher.');

      await reihePumpen(tester, 150, einEuroStuecke: true);
      expect(stueckeIn(tester, find.byKey(const Key('reihe'))), [
        100,
        50,
      ], reason: 'Die Reihe zeigt 1,50 € als 1-€-Stück und halbe Münze.');
    },
  );

  testWidgets(
    'MuenzReihe zeigt 0 ct mit einEuroStuecke als Platzhalter „noch nichts“ '
    'statt Münzen',
    (tester) async {
      await reihePumpen(tester, 0, einEuroStuecke: true);
      final reihe = find.byKey(const Key('reihe'));

      expect(
        find.descendant(
          of: reihe,
          matching: find.byKey(const Key('muenz_reihe_leer')),
        ),
        findsOneWidget,
        reason: 'Ohne Betrag steht der leere Stern (Reihe behält ihre Höhe).',
      );
      expect(
        find.descendant(of: reihe, matching: find.byType(GeldStueckWidget)),
        findsNothing,
        reason: 'Ohne Betrag steht keine Münze da.',
      );
    },
  );

  testWidgets(
    'MuenzReihe mit einEuroStuecke hält die Stücke in voller Größe, wenn die '
    'Fläche reicht (sechs 1-€-Stücke für 6 € in einer Karten-Spalte)',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(
            body: Center(
              child: SizedBox(
                width: 273,
                child: MuenzReihe(
                  key: Key('reihe'),
                  cent: 600,
                  einEuroStuecke: true,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final reihe = find.byKey(const Key('reihe'));
      expect(stueckeIn(tester, reihe), [
        100,
        100,
        100,
        100,
        100,
        100,
      ], reason: 'Das Gesparte nach sechs Tagen (Stufe 2) sind sechs Stücke.');
      for (var i = 0; i < 6; i++) {
        expect(
          tester.getSize(find.byKey(Key('muenz_$i'))),
          const Size(40, 40),
          reason:
              'Das Stück $i ist unverkleinert (40 dp) – die Reihe passt in '
              'die Karten-Spalte der Eisdiele, kein Scale-Down nötig.',
        );
      }
      expect(
        tester.getSize(reihe).width,
        lessThanOrEqualTo(273 + 0.5),
        reason: 'Die Reihe bleibt in der Breite ihrer Fläche.',
      );
      expect(
        tester.takeException(),
        isNull,
        reason: 'Kein Layout-Fehler (kein Überlauf).',
      );
    },
  );
}
