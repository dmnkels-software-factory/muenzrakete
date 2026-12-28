import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/ui/theme.dart';

import 'ui_kit.dart';

/// Abnahme der UI-Überholung, AP6 – QA-Abschluss.
///
/// Akzeptanzkriterium der Spezifikation (UI-Überholung):
///
/// - **Kriterium 19:** „Die UI-Test-Suite liegt vollständig in
///   `test/abnahme`; `flutter analyze` und `flutter test` sind grün, und ein
///   Stand mit Überlappung, Tap-Failure, Target < 48x48 dp oder Golden-Diff
///   wird rot.“ [test]
///
/// Dieser Nachweis ist Teil der Suite selbst (bleibt also dauerhaft grün
/// prüfbar): Für jede Defektklasse wird ein minimaler, absichtlich
/// kaputter Stand durch **dieselben Prüfhelfer** geschickt, mit denen auch
/// die echten Screens geprüft werden ([pruefeBedienbarkeit],
/// [pruefeKeineUeberlappung], [LayoutWaechter] aus `ui_kit.dart`) – und es
/// wird verlangt, dass sie ROT werden. Eine Gruen-Kontrolle vorher zeigt,
/// dass die Helfer nicht einfach alles ablehnen.
///
/// Die vierte Defektklasse des Kriteriums, der **Golden-Diff**, ist durch
/// die committeten Golden-Tests je Screen abgesichert (jede sichtbare
/// optische Abweichung scheitert am Pixelvergleich); sie lässt sich nicht
/// als Selbsttest fällen, ohne den Aktualisierungs-Lauf
/// (`flutter test --update-goldens`) zu beschädigen – der Nachweis erfolgt
/// deshalb als echte Mutation am Anwendungscode und ist im Abnahme-Bericht
/// dokumentiert.
void main() {
  /// Ein interaktiver Knopf (InkWell) fester Groesse – wie ihn die Screens
  /// bauen, nur ohne Key-Abhaengigkeiten.
  Widget knopf(String name, double breite, double hoehe) => SizedBox(
        width: breite,
        height: hoehe,
        child: InkWell(key: Key(name), onTap: () {}),
      );

  /// Baut den geprüften Stand: eine 400×400-dp-Flaeche mit den gelieferten
  /// Stack-Kindern, zentriert im Scaffold unter dem zentralen Theme.
  Widget stand(List<Widget> kinder) => MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 400,
              height: 400,
              child: Stack(
                clipBehavior: Clip.none,
                children: kinder,
              ),
            ),
          ),
        ),
      );

  /// Ruft [pruefung] und liefert `true`, wenn sie die Suite rot macht
  /// (TestFailure wirft) – genau das muss fuer einen kaputten Stand gelten.
  bool wirdRot(void Function() pruefung) {
    var rot = false;
    try {
      pruefung();
    } on TestFailure {
      rot = true;
    }
    return rot;
  }

  testWidgets(
    'AK19 Rot-Nachweis, Gruen-Kontrolle: ein sauberer Stand bleibt gruen',
    (tester) async {
      alsAufloesung(tester, const Size(800, 1280));
      await tester.pumpWidget(stand([
        Positioned(left: 0, top: 0, child: knopf('sauber_a', 60, 60)),
        Positioned(left: 100, top: 0, child: knopf('sauber_b', 60, 60)),
      ]));

      // Kein Werfer: beide Helfer muessen ohne Fehler durchlaufen.
      pruefeBedienbarkeit(tester);
      pruefeKeineUeberlappung(tester);
    },
  );

  testWidgets(
    'AK19 Rot-Nachweis: zwei ueberlappende interaktive Elemente werden rot',
    (tester) async {
      alsAufloesung(tester, const Size(800, 1280));
      await tester.pumpWidget(stand([
        // Beide gross genug und einzeln treffbar – nur ihre Rechtecke
        // schneiden sich (20 dp in der Breite): genau der Bug aus dem
        // Issue („Elemente überlappen sich und sind kaum anklickbar“).
        Positioned(left: 0, top: 0, child: knopf('ueberlapp_a', 60, 60)),
        Positioned(left: 40, top: 0, child: knopf('ueberlapp_b', 60, 60)),
      ]));

      expect(
        wirdRot(() => pruefeKeineUeberlappung(tester)),
        isTrue,
        reason: 'Ein Stand mit ueberlappenden interaktiven Elementen muss '
            'die Suite rot machen.',
      );
    },
  );

  testWidgets(
    'AK19 Rot-Nachweis: ein verdecktes, nicht antippbares Element wird rot',
    (tester) async {
      alsAufloesung(tester, const Size(800, 1280));
      await tester.pumpWidget(stand([
        Positioned(left: 170, top: 170, child: knopf('verdeckt', 60, 60)),
        // Deckt den Knopf komplett ab: Ein Tap traf ihn nicht mehr.
        Positioned.fill(child: ColoredBox(color: AppColors.karte)),
      ]));

      expect(
        wirdRot(() => pruefeBedienbarkeit(tester)),
        isTrue,
        reason: 'Ein Stand mit einem verdeckten Element (Tap-Failure) muss '
            'die Suite rot machen.',
      );
    },
  );

  testWidgets(
    'AK19 Rot-Nachweis: ein Touch-Target unter 48×48 dp wird rot',
    (tester) async {
      alsAufloesung(tester, const Size(800, 1280));
      await tester.pumpWidget(stand([
        Positioned(left: 180, top: 180, child: knopf('zu_klein', 40, 40)),
      ]));

      expect(
        wirdRot(() => pruefeBedienbarkeit(tester)),
        isTrue,
        reason: 'Ein Stand mit einem interaktiven Element unter 48×48 dp '
            'muss die Suite rot machen.',
      );
    },
  );

  testWidgets(
    'AK19 Rot-Nachweis: RenderFlex-Overflow wird rot',
    (tester) async {
      alsAufloesung(tester, const Size(800, 1280));
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(
            body: Column(
              children: [
                SizedBox(width: 600, height: 600),
                SizedBox(width: 600, height: 600),
                SizedBox(width: 600, height: 600),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      // Der Wächter reicht die Overflow-Meldung zugleich an den bisherigen
      // Handler weiter (`flutter_test`, siehe [LayoutWaechter]) – diese
      // weitergereichte Meldung holt der Test hier ab, damit allein seine
      // eigene Erwartung zählt: Der Wächter muss den Overflow melden.
      final weitergereicht = tester.takeException();
      expect(
        weitergereicht.toString(),
        contains('overflowed'),
        reason: 'Die Overflow-Meldung wurde an flutter_test weitergereicht – '
            'ein Abnahmetest wird so sofort rot statt bis zum Timeout zu '
            'laufen.',
      );

      expect(
        wirdRot(waechter.pruefen),
        isTrue,
        reason: 'Ein Stand mit „RenderFlex overflowed“ muss die Suite rot '
            'machen.',
      );
    },
  );
}
