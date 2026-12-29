import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/registry/minigame_registry.dart';
import 'package:muenzrakete/core/registry/modules.dart';
import 'package:muenzrakete/ui/screens/minigames/einkaufsladen/einkaufsladen_bezahlen.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/screens/minigames/sparabenteuer/sparabenteuer_werfen.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/minigame_karte.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/symbol_finder.dart';

/// Minispiel-Karte ohne Schwierigkeits-Sterne (Issue „Minispiel-Karten:
/// Schwierigkeits-Sterne sehen wie verdiente Sterne aus“, AP1 – AK1 bis AK3
/// und AK5): Die Karte zeigt keine Sterne mehr, ihre Semantik nennt nur das
/// Starten des Minispiels, das Modell (`Minigame.schwierigkeit`) bleibt
/// unverändert, und an der Stelle der Sterne bleibt kein Leerraum.
void main() {
  /// Findet die Sterne (voll oder leer), die bisher die Schwierigkeit zeigten.
  final sterne = find.byWidgetPredicate(
    (w) =>
        w is SymbolBild &&
        (w.symbol == Symbol.stern || w.symbol == Symbol.sternLeer),
    description: 'SymbolBild mit Symbol.stern oder Symbol.sternLeer',
  );

  Future<void> kartePumpen(
    WidgetTester tester,
    Minigame minigame, {
    bool kompakt = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: Center(
            child: MinigameKarte(minigame: minigame, kompakt: kompakt),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  // Die drei registrierten Minispiele decken alle Schwierigkeitsstufen ab
  // (1, 2, 3 Sterne) – vorher zeigte jede Karte so viele volle Sterne und
  // die übrigen als leeren Stern.
  const spiele = [
    SparAbenteuerWerfen(),
    GeldstadtSortieren(),
    EinkaufsladenBezahlen(),
  ];

  for (final spiel in spiele) {
    for (final kompakt in [false, true]) {
      testWidgets(
        'MinigameKarte „${spiel.name}“ (Schwierigkeit ${spiel.schwierigkeit}) '
        'zeigt keine Sterne – ${kompakt ? 'kompakt' : 'regulär'} (AK1)',
        (tester) async {
          await kartePumpen(tester, spiel, kompakt: kompakt);

          final karte = find.byKey(Key('spiel_karte_${spiel.id}'));
          expect(karte, findsOneWidget, reason: 'Die Karte steht im Baum.');
          expect(
            find.descendant(of: karte, matching: sterne),
            findsNothing,
            reason:
                'AK1: Die Karte zeigt kein SymbolBild mit Symbol.stern '
                'oder Symbol.sternLeer – Sterne stehen anderswo nur für '
                'erreichte Sterne.',
          );

          // Ohne Lesen verständlich (AK5): Vorschaubild, Name und Play
          // bleiben die Erkennungsmerkmale der Karte.
          expect(
            find.descendant(of: karte, matching: find.text(spiel.name)),
            findsOneWidget,
            reason: 'Der Name des Minispiels bleibt auf der Karte.',
          );
          expect(
            find.descendant(of: karte, matching: symbol(Symbol.play)),
            findsOneWidget,
            reason: 'Das Play-Symbol bleibt das Start-Signal der Karte.',
          );
        },
      );
    }
  }

  testWidgets(
    'MinigameKarte bleibt so hoch wie vorher – an der Stelle der Sterne '
    'entsteht kein Leerraum (AK5)',
    (tester) async {
      await kartePumpen(tester, const EinkaufsladenBezahlen());
      expect(
        tester.getSize(find.byType(MinigameKarte)).height,
        closeTo(96, 0.5),
        reason:
            'AK5: Die reguläre Karte bleibt 96 dp hoch (Vorschau 72 dp '
            '+ Innenabstand), sie schrumpft nicht und wächst nicht.',
      );
      expect(
        tester.getRect(find.text('Einkaufen')).center.dy -
            tester.getRect(find.byType(MinigameKarte)).center.dy,
        closeTo(0, 0.5),
        reason:
            'AK5: Der Name steht mittig in der Karte – kein freier Platz '
            'unter dem Namen, wo früher die Sterne standen.',
      );

      await kartePumpen(tester, const EinkaufsladenBezahlen(), kompakt: true);
      expect(
        tester.getSize(find.byType(MinigameKarte)).height,
        closeTo(AppTouch.comfort, 0.5),
        reason: 'AK5: Die kompakte Karte behält ihre 56 dp Touch-Höhe.',
      );
    },
  );

  testWidgets(
    'Semantik der MinigameKarte nennt das Starten des Minispiels ohne '
    'Schwierigkeit (AK2)',
    (tester) async {
      // Ohne eingeschaltete Semantik wäre der Knoten leer und der Test
      // trügerisch grün (Entwurf, Abschnitt 7).
      final semantik = tester.ensureSemantics();
      try {
        await kartePumpen(tester, const EinkaufsladenBezahlen());
        final karte = find.byKey(
          const Key('spiel_karte_einkaufsladen_bezahlen'),
        );
        final knoten = tester.getSemantics(karte);

        // Der Knoten der Karte trägt ihr Label und den Text des Namens
        // („Einkaufen“, wie bisher) – nicht mehr den Schwierigkeits-Teil.
        expect(
          knoten.label,
          startsWith('Minispiel Einkaufen starten'),
          reason: 'AK2: Die Karte sagt, welches Minispiel sie startet.',
        );
        expect(
          knoten.label,
          'Minispiel Einkaufen starten\nEinkaufen',
          reason:
              'AK2: Mehr als der Name steht im Semantik-Text der Karte '
              'nicht – kein „Schwierigkeit 3 von 3 Sternen“.',
        );
        expect(
          knoten.label,
          isNot(contains('Schwierigkeit')),
          reason: 'AK2: Kein Schwierigkeits-Anteil im Semantik-Text.',
        );
        expect(
          knoten.label,
          isNot(contains('Stern')),
          reason: 'AK2: Kein Sterne-Anteil im Semantik-Text.',
        );
        expect(
          knoten,
          isSemantics(isButton: true, hasTapAction: true),
          reason: 'Die Karte bleibt für den Vorleser ein antippbarer Knopf.',
        );
      } finally {
        semantik.dispose();
      }
    },
  );

  test('Minigame.schwierigkeit bleibt im Modell unverändert (AK3)', () {
    const erwartet = {
      SparAbenteuerWerfen.idWert: 1,
      GeldstadtSortieren.idWert: 2,
      EinkaufsladenBezahlen.idWert: 3,
    };
    for (final eintrag in erwartet.entries) {
      final spiel = minigameRegistry.finde(eintrag.key);
      expect(spiel, isNotNull, reason: '${eintrag.key} ist registriert.');
      expect(
        spiel!.schwierigkeit,
        eintrag.value,
        reason:
            'AK3: ${spiel.name} behält seine Schwierigkeit '
            '${eintrag.value} – es entfällt nur die Anzeige in der Karte.',
      );
    }
    expect(
      const _TestMinispiel(schwierigkeit: 2).schwierigkeit,
      2,
      reason: 'AK3: Eine angelegte Schwierigkeit kommt unverändert zurück.',
    );
    expect(
      const _TestMinispielOhneSchwierigkeit().schwierigkeit,
      1,
      reason: 'AK3: Der Standard (ein Stern) bleibt im Modell.',
    );
  });
}

/// Minispiel nur für den Modell-Test: Schwierigkeit wird gesetzt und
/// unverändert wieder gelesen.
class _TestMinispiel extends Minigame {
  const _TestMinispiel({required this.schwierigkeit});

  @override
  final int schwierigkeit;

  @override
  String get id => 'test_schwierigkeit';

  @override
  String get name => 'Test';

  @override
  Widget get pictogram => const SizedBox.shrink();

  @override
  Widget buildScreen(BuildContext context) => const SizedBox.shrink();
}

class _TestMinispielOhneSchwierigkeit extends Minigame {
  const _TestMinispielOhneSchwierigkeit();

  @override
  String get id => 'test_ohne_schwierigkeit';

  @override
  String get name => 'Test ohne Schwierigkeit';

  @override
  Widget get pictogram => const SizedBox.shrink();

  @override
  Widget buildScreen(BuildContext context) => const SizedBox.shrink();
}
