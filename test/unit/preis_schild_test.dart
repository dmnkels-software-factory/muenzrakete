import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/money/money.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/preis_schild.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

/// Preis-Schild (Issue „Sechs neue Welten mit 18 Minispielen“, AP1 – Baustein
/// `PreisSchild` des Entwurfs): Bild über der Münz-Reihe des Preises, ohne
/// Ziffer in den jüngsten Stufen, mit Ziffer ab Stufe 3; ohne Preis der
/// Platzhalter „noch nichts“. Die Karte füllt die Breite ihres Eltern und
/// überläuft auch mit dem größten Inhalt der Eisdiele (8 € mit Ziffer, 10
/// Jahre) in einer Drei(er)-Reihe auf dem Fire HD 10 nicht.
void main() {
  /// Findet die Münzen der Reihe im [bereich] in Reihenfolge (Schlüssel
  /// `muenz_0`, `muenz_1` …, wie in der Abnahme gelesen).
  List<GeldStueckWidget> muenzenIn(Finder bereich, WidgetTester tester) {
    final muenzen = <GeldStueckWidget>[];
    for (var i = 0; ; i++) {
      final muenze = find.descendant(
        of: bereich,
        matching: find.byKey(Key('muenz_$i')),
      );
      if (muenze.evaluate().isEmpty) break;
      muenzen.add(tester.widget<GeldStueckWidget>(muenze));
    }
    return muenzen;
  }

  /// Pumpt eine Reihe aus [Anzahl] Karten über die volle Breite von [groesse]
  /// in der [hoehe] dp hohen Theke – das Muster der Eisdiele.
  Future<void> reihePumpen(
    WidgetTester tester,
    List<Widget> karten, {
    required Size groesse,
    required double hoehe,
  }) async {
    await tester.binding.setSurfaceSize(groesse);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: groesse.width - 2 * AppSpacing.s24,
              height: hoehe,
              child: Row(
                children: [
                  for (final (i, karte) in karten.indexed) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.s12),
                    Expanded(child: karte),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('PreisSchild zeigt das Bild über dem Preis als Münz-Reihe – '
      'vier Münzen für 4 €, ohne Ziffer', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              height: 260,
              child: PreisSchild(
                key: Key('wunsch'),
                kind: SymbolBild(Symbol.geschenk, groesse: 112),
                preis: 400,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final karte = find.byKey(const Key('wunsch'));
    expect(
      karte,
      findsOneWidget,
      reason: 'Die Karte steht unter ihrem Schlüssel.',
    );
    expect(
      find.descendant(of: karte, matching: find.byType(SymbolBild)),
      findsOneWidget,
      reason: 'Das Bild (Piktogramm) steht auf der Karte.',
    );
    expect(
      find.descendant(of: karte, matching: find.byKey(PreisSchild.muenzReihe)),
      findsOneWidget,
      reason: 'Die Münz-Reihe des Preises steht auf der Karte.',
    );
    final muenzen = muenzenIn(karte, tester);
    expect(
      muenzen.map((m) => m.cent).toList(),
      Geld.stueckeln(400),
      reason:
          'Die Reihe zeigt die Stücke des Betrags wie MuenzReihe sie '
          'wählt – Standard (ab Stufe 3): größte Münze zuerst, 4 € als zwei '
          '2-€-Stücke; ohne Ziffer, weil mitZiffer hier nicht gesetzt ist.',
    );
    expect(
      muenzen.fold(0, (summe, m) => summe + m.cent),
      400,
      reason: 'Die Stücke ergeben zusammen den Preis.',
    );
    expect(
      find.descendant(
        of: karte,
        matching: find.byKey(const Key('muenz_reihe_ziffer')),
      ),
      findsNothing,
      reason: 'Ohne mitZiffer steht keine Ziffer da (jüngste Stufen).',
    );
    // Bild über Preis: Der untere Rand des Bildes liegt über dem oberen Rand
    // der Münz-Reihe.
    final bild = tester.getRect(
      find.descendant(of: karte, matching: find.byType(SymbolBild)),
    );
    final reihe = tester.getRect(
      find.descendant(of: karte, matching: find.byKey(PreisSchild.muenzReihe)),
    );
    expect(
      bild.bottom <= reihe.top,
      isTrue,
      reason: 'Das Bild steht über der Münz-Reihe ($bild über $reihe).',
    );
    expect(
      tester.takeException(),
      isNull,
      reason: 'Kein Layout-Fehler (kein Überlauf).',
    );
  });

  testWidgets('PreisSchild reicht einEuroStuecke an die Münz-Reihe durch: '
      '4 € in Stufe 1 als vier 1-€-Stücke, Summe 4 €, ohne Ziffer (Review '
      'PR #35)', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              height: 260,
              child: PreisSchild(
                key: Key('wunsch'),
                kind: SymbolBild(Symbol.geschenk, groesse: 112),
                preis: 400,
                einEuroStuecke: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final karte = find.byKey(const Key('wunsch'));
    final muenzen = muenzenIn(karte, tester);
    expect(
      muenzen.map((m) => m.cent).toList(),
      [100, 100, 100, 100],
      reason:
          'Mit einEuroStuecke (Stufen 1–2) zeigt die Karte jeden Euro als '
          'eigenes 1-€-Stück – zählbar ohne Wertzahl zu lesen.',
    );
    expect(
      muenzen.fold(0, (summe, m) => summe + m.cent),
      400,
      reason: 'Die Stücke ergeben zusammen unverändert den Preis.',
    );
    expect(
      find.byKey(const Key('muenz_4')),
      findsNothing,
      reason: 'Kein fünftes Stück.',
    );
    expect(
      find.descendant(
        of: karte,
        matching: find.byKey(const Key('muenz_reihe_ziffer')),
      ),
      findsNothing,
      reason: 'Ohne mitZiffer steht keine Ziffer da.',
    );
    expect(
      tester.takeException(),
      isNull,
      reason: 'Kein Layout-Fehler (kein Überlauf).',
    );
  });

  testWidgets('PreisSchild zeigt ab der dritten Stufe die Ziffer neben der '
      'Münz-Reihe (mitZiffer)', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              height: 260,
              child: PreisSchild(
                kind: SymbolBild(Symbol.geschenk, groesse: 112),
                preis: 600,
                mitZiffer: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final ziffer = find.byKey(const Key('muenz_reihe_ziffer'));
    expect(
      ziffer,
      findsOneWidget,
      reason: 'Mit mitZiffer steht die Ziffer da.',
    );
    expect(
      tester.widget<Text>(ziffer).data,
      '6 €',
      reason: 'Die Ziffer nennt den Preis kurz („6 €“).',
    );
    final muenzen = muenzenIn(find.byType(PreisSchild), tester);
    expect(
      muenzen.fold(0, (summe, m) => summe + m.cent),
      600,
      reason: 'Die Münzen stehen weiterhin daneben und ergeben 6 €.',
    );
  });

  testWidgets('PreisSchild ohne Preis zeigt den Platzhalter „noch nichts“ '
      'statt Münzen', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              height: 260,
              child: PreisSchild(
                key: Key('platzhalter'),
                kind: SymbolBild(Symbol.frage, groesse: 96, gedaempft: true),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final karte = find.byKey(const Key('platzhalter'));
    expect(
      find.descendant(
        of: karte,
        matching: find.byKey(const Key('muenz_reihe_leer')),
      ),
      findsOneWidget,
      reason: 'Ohne Preis steht der Platzhalter „noch nichts“ (leerer Stern).',
    );
    expect(
      find.descendant(of: karte, matching: find.byType(GeldStueckWidget)),
      findsNothing,
      reason: 'Ohne Preis steht keine Münze da.',
    );
    expect(
      tester.getSize(karte).height,
      260,
      reason: 'Die Karte füllt die Höhe ihres Eltern wie eine Karte mit Preis.',
    );
  });

  testWidgets('Drei PreisSchilder mit dem größten Inhalt der Eisdiele (10 '
      'Jahre: 8 € mit Ziffer, Eis 2 €, Wunsch 6 €) füllen die Theke auf dem '
      'Fire HD 10 ohne Überlauf', (tester) async {
    const groesse = Size(1280, 800);
    await reihePumpen(
      tester,
      const [
        PreisSchild(
          key: Key('eis'),
          kind: SymbolBild(Symbol.stern, groesse: 120),
          preis: 200,
          mitZiffer: true,
        ),
        PreisSchild(
          key: Key('wunsch'),
          kind: SymbolBild(Symbol.geschenk, groesse: 112),
          preis: 600,
          mitZiffer: true,
        ),
        PreisSchild(
          key: Key('gespart'),
          kind: SymbolBild(Symbol.sparschwein, groesse: 170),
          preis: 800,
          mitZiffer: true,
        ),
      ],
      groesse: groesse,
      hoehe: 320,
    );

    for (final name in const ['eis', 'wunsch', 'gespart']) {
      final rect = tester.getRect(find.byKey(Key(name)));
      expect(
        rect.height,
        lessThanOrEqualTo(320),
        reason:
            'Die Karte „$name“ passt in die Höhe der Theke (Inhalt plus '
            'Rand, mittig ausgerichtet wie in der Eisdiele).',
      );
      expect(
        rect.height,
        greaterThanOrEqualTo(AppTouch.min),
        reason: 'Die Karte „$name“ ist auch als Fläche deutlich sichtbar.',
      );
      expect(
        rect.width,
        closeTo(
          (groesse.width - 2 * AppSpacing.s24 - 2 * AppSpacing.s12) / 3,
          0.01,
        ),
        reason: 'Die Karte „$name“ nimmt ein Drittel der Thekenbreite.',
      );
      expect(
        rect.center.dy,
        closeTo(400, 0.01),
        reason: 'Die Karte „$name“ steht mittig in der Theke.',
      );
    }
    expect(
      tester.getRect(find.byKey(const Key('eis'))).right <=
          tester.getRect(find.byKey(const Key('wunsch'))).left,
      isTrue,
      reason: 'Die Karten überlappen nicht.',
    );
    expect(
      tester.getRect(find.byKey(const Key('wunsch'))).right <=
          tester.getRect(find.byKey(const Key('gespart'))).left,
      isTrue,
      reason: 'Auch Wunsch und Sparschwein überlappen nicht.',
    );
    expect(
      find.text('8 €'),
      findsOneWidget,
      reason: 'Das Gesparte (8 €) steht mit Ziffer da.',
    );
    final gespart = muenzenIn(find.byKey(const Key('gespart')), tester);
    expect(
      gespart.fold(0, (summe, m) => summe + m.cent),
      800,
      reason: 'Das Gesparte steht als Münz-Reihe da, die zusammen 8 € ergibt.',
    );
    expect(
      tester.takeException(),
      isNull,
      reason:
          'Kein Layout-Fehler – die Reihen verkleinern sich in der '
          'Karten-Spalte statt überzulaufen.',
    );
  });
}
