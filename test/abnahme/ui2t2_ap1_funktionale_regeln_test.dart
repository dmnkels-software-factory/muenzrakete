import 'package:flutter_test/flutter_test.dart';

import '../helfer/pruefgroessen.dart';
import '../helfer/screen_pruefer.dart';
import 'ui_kit.dart';

/// Abnahme der UI-Überholung 2 – Teil 2, AP1: Die funktionalen Regeln bleiben
/// streng.
///
/// Akzeptanzkriterium 3 (AP1): „Die bestehenden funktionalen Tests (Hit-Test,
/// 48 dp, Überlappung, Overflow) bleiben unverändert streng.“ [test]
///
/// Die Material-Fläche (`ScreenScaffold` setzt jetzt ein transparentes
/// `Scaffold`, Overlays liegen in einem `Stack` mit `AbsorbPointer`) darf
/// nichts an den harten Layout-Regeln ändern. Deshalb werden dieselben
/// ungebrochenen Helfer der Abnahme ([pruefeBedienbarkeit]: sichtbar, Mitte
/// treffbar, ≥ 48×48 dp; [pruefeKeineUeberlappung]; [LayoutWaechter] für
/// Overflow) über **jeden** Screen der App in allen vier Prüfgrößen
/// geschickt – mit dem echten Ablauf aus der Screen-Liste des Prüfers. Bei
/// den modalen Feiern (Belohnung, Level-Feier) zählt der erreichbare Bereich
/// des Overlays.
void main() {
  for (final fall in screenFaelle()) {
    for (final groesse in pruefgroessen) {
      testWidgets(
        'AK3 Funktionale Regeln auf ${fall.name} — ${groesse.name}: jedes interaktive Element sichtbar, unverdeckt, ≥ 48×48 dp, keine Überschneidung, kein Overflow',
        (tester) async {
          alsAufloesung(tester, groesse.groesse);
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);

          await fall.oeffnen(tester);

          pruefeBedienbarkeit(tester, bereich: fall.modal);
          pruefeKeineUeberlappung(tester, bereich: fall.modal);
          waechter.pruefen();
        },
      );
    }
  }
}
