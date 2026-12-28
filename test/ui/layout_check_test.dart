import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';

import '../helfer/layout_check.dart';
import '../helfer/pruefgroessen.dart';
import 'helpers/spiel_oeffnen.dart';
import 'helpers/ui_checks.dart';

/// UI-Prüfung zu UI-Überholung 2 – Teil 3, AP4 (Akzeptanzkriterien 10 und 11):
///
/// 1. **Gegenproben am Widget-Baum (AK10):** Absichtlich überlappendes Layout
///    (Hinweis-Leiste, Rakete, Fortschritts-Chip über Kisten), absichtlich
///    überlaufender Dialog (unteres Safe-Area-Inset verletzt bzw. über die
///    Bildschirm-Unterkante hinaus), Rakete halb hinter der Karte / von der
///    Statusleiste abgeschnitten sowie eine defekte Dialog-Maske müssen alle
///    vom erweiterten Check (`test/helfer/layout_check.dart`) erkannt werden;
///    ein sauberes Layout (auch mit reiner Randberührung) liefert null Befunde.
/// 2. **Echte Screens auf allen drei Phone-Quer-Größen (844×390, 926×428,
///    736×414 dp mit Safe-Area-Insets 47/24/34 dp) plus Tablet-Quer mit
///    Systemleisten (32/48 dp) im normalen Lauf:** „Münzen sortieren“ (Set 2
///    mit vier Kisten in Zuordnen, Fehler-Tipp und Sortieren) und der
///    Ergebnis-Dialog „Geschafft!“ laufen vollständig ohne Befund. Die
///    pixelweisen Phone-Quer-Goldens liegen zusätzlich unter `test/ui/goldens/`
///    und werden in `test/langsam/goldens_langsam_test.dart` verglichen.
void main() {
  group('AP4 (AK10): Gegenproben am Widget-Baum schlagen an', () {
    testWidgets(
      'Absichtlich überlappende Hinweis-Leiste über Kisten wird erkannt',
      (tester) async {
        setzePruefViewport(tester, phoneQuer844);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    left: 60,
                    top: 170,
                    width: 600,
                    height: 110,
                    child: Row(
                      key: const Key('kisten-raster'),
                      children: [
                        Expanded(
                          child: Container(
                            key: const Key('kiste-5'),
                            color: Colors.blue,
                            child: const Center(child: Text('5 ct')),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            key: const Key('kiste-50'),
                            color: Colors.blue,
                            child: const Center(child: Text('50 ct')),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Fixiertes Overlay über der unteren Kisten-Hälfte (wie in
                  // Issue #63, Screenshot 3).
                  Positioned(
                    left: 60,
                    top: 245,
                    width: 600,
                    height: 56,
                    child: Container(
                      key: const Key('hinweis-leiste'),
                      color: Colors.black87,
                      child: const Center(
                        child: Text('Zieh jedes Geldstück in die Kiste!'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        final befunde = pruefeErweiterteLayoutRegeln(
          tester,
          wo: 'Gegenprobe Hinweis-Leiste über Kisten',
        );
        expect(
          befunde.any((b) => b.contains('Hinweis-Leiste') && b.contains('kiste-5')),
          isTrue,
          reason:
              'Überlappung zwischen Hinweis-Leiste und kiste-5 muss erkannt '
              'werden (Befunde: $befunde).',
        );
        expect(
          befunde.any((b) => b.contains('Kisten-Raster')),
          isTrue,
          reason:
              'Kisten-Raster unterhalb der Hinweis-Leiste muss erkannt werden '
              '(Befunde: $befunde).',
        );
      },
    );

    testWidgets(
      'Absichtlich überlappende Rakete und Fortschritts-Chip gegen Kiste werden erkannt',
      (tester) async {
        setzePruefViewport(tester, phoneQuer844);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    left: 100,
                    top: 160,
                    width: 144,
                    height: 104,
                    child: Container(
                      key: const Key('kiste-5'),
                      color: Colors.blue,
                    ),
                  ),
                  // Rakete überlappt den linken Rand der Kiste.
                  Positioned(
                    left: 80,
                    top: 200,
                    width: 56,
                    height: 64,
                    child: Container(
                      key: const Key('maskottchen'),
                      color: Colors.orange,
                    ),
                  ),
                  // Fortschritts-Chip überlappt Kiste und Rakete.
                  Positioned(
                    left: 90,
                    top: 220,
                    width: 100,
                    height: 40,
                    child: Container(
                      key: const Key('fortschritts-chip'),
                      color: Colors.purple,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        final befunde = pruefeErweiterteLayoutRegeln(
          tester,
          wo: 'Gegenprobe Rakete & Chip',
        );
        expect(
          befunde.any((b) => b.contains('Rakete') && b.contains('kiste-5')),
          isTrue,
          reason: 'Rakete über kiste-5 muss erkannt werden (Befunde: $befunde).',
        );
        expect(
          befunde.any(
            (b) => b.contains('Fortschritts-Chip') && b.contains('kiste-5'),
          ),
          isTrue,
          reason:
              'Fortschritts-Chip über kiste-5 muss erkannt werden '
              '(Befunde: $befunde).',
        );
      },
    );

    testWidgets(
      'Absichtlich überlaufender Dialog (bündig am Home-Balken und über Unterkante hinaus) sowie halbe Rakete werden erkannt',
      (tester) async {
        setzePruefViewport(tester, phoneQuer844); // 844×390, Insets 47/24/34
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned.fill(
                    key: const Key('belohnung'),
                    child: Stack(
                      children: [
                        // Dialog ignoriert Safe Area: oben bei y=10 (< 24),
                        // unten bei y=386 (> 390 - 34 = 356, verletzt Home-Balken).
                        Positioned(
                          left: 142,
                          top: 10,
                          width: 560,
                          height: 376,
                          child: KeyedSubtree(
                            key: const Key('ergebnis-dialog'),
                            child: Stack(
                              children: [
                                // Rakete oben in der Statusleiste und halb
                                // hinter der Dialog-Karte (Screenshot 1).
                                Positioned(
                                  left: 220,
                                  top: 0,
                                  width: 120,
                                  height: 120,
                                  child: Container(
                                    key: const Key('dialog-rakete'),
                                    color: Colors.orange,
                                  ),
                                ),
                                Positioned(
                                  left: 0,
                                  top: 80,
                                  width: 560,
                                  height: 296,
                                  child: Container(
                                    key: const Key('belohnung_karte'),
                                    color: Colors.indigo,
                                    alignment: Alignment.bottomCenter,
                                    child: ElevatedButton(
                                      key: const Key('dialog-weiter'),
                                      onPressed: () {},
                                      child: const Text('Weiter!'),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        final befunde = pruefeErweiterteLayoutRegeln(
          tester,
          wo: 'Gegenprobe Dialog-Überlauf & halbe Rakete',
        );
        expect(
          befunde.any((b) => b.contains('Dialog-Überlauf') && b.contains('untere Kante')),
          isTrue,
          reason:
              'Untere Dialog-Kante über (Höhe − unteres Inset) muss erkannt '
              'werden (Befunde: $befunde).',
        );
        expect(
          befunde.any((b) => b.contains('Dialog-Rakete') && b.contains('obere Kante')),
          isTrue,
          reason:
              'Rakete in der Statusleiste muss erkannt werden (Befunde: $befunde).',
        );
        expect(
          befunde.any((b) => b.contains('halb hinter/über')),
          isTrue,
          reason:
              'Rakete halb hinter der Dialog-Karte muss erkannt werden '
              '(Befunde: $befunde).',
        );
      },
    );

    testWidgets(
      'Absichtlich defekte Dialog-Maske (Hintergrund bleibt treffbar) wird erkannt',
      (tester) async {
        setzePruefViewport(tester, phoneQuer844);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Stack(
                children: [
                  // Hintergrund-Knopf OHNE AbsorbPointer/ModalBarrier.
                  Positioned(
                    left: 60,
                    top: 40,
                    child: ElevatedButton(
                      key: const Key('hintergrund_knopf'),
                      onPressed: () {},
                      child: const Text('Hinten'),
                    ),
                  ),
                  // Dialog schwebt mittig ohne sperrende Barriere.
                  Positioned(
                    left: 260,
                    top: 80,
                    width: 320,
                    height: 200,
                    child: Container(
                      key: const Key('ergebnis-dialog'),
                      color: Colors.indigo,
                      child: Container(
                        key: const Key('belohnung_karte'),
                        alignment: Alignment.center,
                        child: ElevatedButton(
                          key: const Key('dialog-weiter'),
                          onPressed: () {},
                          child: const Text('Weiter!'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        final befunde = pruefeErweiterteLayoutRegeln(
          tester,
          wo: 'Gegenprobe defekte Maske',
        );
        expect(
          befunde.any((b) => b.contains('Maske sperrt den Hintergrund nicht')),
          isTrue,
          reason:
              'Hintergrund-Knopf trotz offenem Dialog treffbar → Masken-Befund '
              '(Befunde: $befunde).',
        );
      },
    );

    testWidgets(
      'Saubere Gegenprobe: Kisten bündig über Hinweis-Leiste (Randberührung) liefert null Befunde',
      (tester) async {
        setzePruefViewport(tester, phoneQuer844);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Stack(
                children: [
                  // Kisten enden bei y=280, Leiste beginnt exakt bei y=280
                  // (reine Randberührung gilt nicht als Überlappung).
                  Positioned(
                    left: 60,
                    top: 176,
                    width: 600,
                    height: 104,
                    child: Row(
                      key: const Key('kisten-raster'),
                      children: [
                        Expanded(
                          child: InkWell(
                            key: const Key('kiste-5'),
                            onTap: () {},
                            child: const Center(child: Text('5 ct')),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: InkWell(
                            key: const Key('kiste-50'),
                            onTap: () {},
                            child: const Center(child: Text('50 ct')),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 60,
                    top: 280,
                    width: 100,
                    height: 40,
                    child: Container(
                      key: const Key('fortschritts-chip'),
                      color: Colors.purple,
                    ),
                  ),
                  Positioned(
                    left: 172,
                    top: 280,
                    width: 56,
                    height: 64,
                    child: Container(
                      key: const Key('maskottchen'),
                      color: Colors.orange,
                    ),
                  ),
                  Positioned(
                    left: 236,
                    top: 280,
                    width: 500,
                    height: 56,
                    child: Container(
                      key: const Key('hinweis-leiste'),
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        erwarteErweiterteLayoutRegeln(
          tester,
          wo: 'Saubere Gegenprobe (Randberührung)',
          pruefeOhneScrollable: true,
        );
      },
    );
  });

  group(
    'AP4 (AK10/AK11): Erweiterter Check auf „Münzen sortieren“ und Ergebnis-Dialog in Phone-Quer + Tablet mit Insets',
    () {
      setUp(GeldstadtSortieren.rundeZuruecksetzen);

      final pruefReihe = <Pruefgroesse>[
        ...phoneQuerGroessen,
        tabletQuerKleinMitInsets,
      ];

      for (final groesse in pruefReihe) {
        testWidgets(
          'Münzen sortieren (4 Kisten, Fehler-Tipp, Sortieren) und Ergebnis-Dialog „Geschafft!“ ohne Befund — ${groesse.name}',
          (tester) async {
            final waechter = LayoutWaechter();
            addTearDown(waechter.stoppen);
            setzePruefViewport(tester, groesse);

            await geldstadtVierKistenOeffnen(tester);
            erwarteErweiterteLayoutRegeln(
              tester,
              wo: 'Münzen sortieren Zuordnen (${groesse.name})',
              pruefeOhneScrollable: true,
            );

            // Fehler-Tipp auslösen und erneut prüfen (50 ct – kleinste Münze
            // von Set 1 der mittleren Stufe, AP7 – in die 10-€-Kiste).
            await ziehe(
              tester,
              find.byKey(const Key('muenze-50')),
              find.byKey(const Key('kiste-1000')),
            );
            await tester.pumpAndSettle(const Duration(milliseconds: 400));
            expect(find.text(KosmoTexte.geldstadtTippKiste), findsOneWidget);
            erwarteErweiterteLayoutRegeln(
              tester,
              wo: 'Münzen sortieren Fehler-Tipp (${groesse.name})',
              pruefeOhneScrollable: true,
            );

            // Phase 1 lösen → Phase 2 (Sortieren) prüfen.
            for (final cent in geldstadtVierWerte) {
              await ziehe(
                tester,
                find.byKey(Key('muenze-$cent')),
                find.byKey(Key('kiste-$cent')),
              );
              await tester.pumpAndSettle(const Duration(milliseconds: 400));
            }
            expect(find.byKey(const Key('phase_sortieren')), findsOneWidget);
            erwarteErweiterteLayoutRegeln(
              tester,
              wo: 'Münzen sortieren Sortieren (${groesse.name})',
              pruefeOhneScrollable: true,
            );

            // Phase 2 lösen → Ergebnis-Dialog „Geschafft!“ prüfen (inkl.
            // Dialog-Überlauf, Rakete und Masken-Hit-Test).
            for (final (i, cent) in geldstadtVierWerte.indexed) {
              await ziehe(
                tester,
                find.byKey(Key('muenze-$cent')),
                find.byKey(Key('fach_$i')),
              );
              await tester.pumpAndSettle(const Duration(milliseconds: 400));
            }
            expect(find.byKey(const Key('ergebnis-dialog')), findsOneWidget);
            erwarteErweiterteLayoutRegeln(
              tester,
              wo: 'Ergebnis-Dialog „Geschafft!“ (${groesse.name})',
              pruefeOhneScrollable: true,
              pruefeDialogMaskeMit: true,
            );

            waechter.pruefen();
          },
        );
      }
    },
  );
}
