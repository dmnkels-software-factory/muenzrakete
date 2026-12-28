import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/spiel_uhr.dart';

import 'welten_ap5_kit.dart';
import 'welten_ap7_kit.dart';

/// Abnahme AP7 (Issue „Sechs neue Welten, Fortschritt je Welt, Raketenteile
/// und Schwierigkeit nach Alter“) – die drei bisherigen Minispiele bleiben
/// ohne Lesen spielbar.
///
/// - AK3: „Die drei bisherigen Minispiele bleiben ohne Lesen spielbar.“
///   (Entwurf Abschnitt 8: Jedes Spiel lässt sich ausschließlich über
///   Bild-Knöpfe lösen, alle Anweisungen kommen über die Sprachausgabe.)
///
/// Gespielt wie ein Kind auf dem Fire HD 10 (quer) mit der echten App und
/// echter Datei-Persistenz (Werkzeugkasten AP5):
///
/// 1. Kind mit 6 Jahren: Es öffnet Geldstadt, Einkaufsladen und
///    Sparabenteuer, hört Kosmo jede Phase per Sprachausgabe erklären, erkennt
///    jede Ware und jede Münze als Bild, tippt und zieht – nie tippt es
///    etwas ein – bis zur Belohnung; danach trägt der Ort in der Übersicht
///    ein Häkchen und der Fortschritt steht in der Datei. Gelöst wird ohne
///    feste Waren oder Beträge: gelesen wird nur, was auf dem Bildschirm
///    steht.
/// 2. Kind mit 10 Jahren: dasselbe mit der Uhr – in jedem Spiel läuft die
///    Uhr einmal ab (Kosmo sagt es), das Spiel lässt sich trotzdem zu Ende
///    spielen und endet in der Belohnung.
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium.
void main() {
  autoUpdateGoldenFiles = true;
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Prüft nach einem gelösten Minispiel den Weg zurück in die Übersicht und
  /// den Fortschritt: Häkchen am Ort, Ort in der Datei geschafft.
  Future<void> forschrittPruefen(Ap5Lauf lauf, String ort) async {
    await lauf.zurueckInDieUebersicht();
    await lauf.levelFeierWegWennDa();
    expect(
      find.descendant(
        of: find.byKey(Key('ort_karte_$ort')),
        matching: find.byKey(const Key('ort_haken')),
      ),
      findsOneWidget,
      reason: 'AK3: Der Ort „$ort“ trägt nach dem Spiel das Häkchen – ohne '
          'Lesen erkennbar.',
    );
    await lauf.warteAufDatei(
      (d) => lauf.dateiGeschaffteOrte(WeltId.welt1).contains(ort),
      'Der geschaffte Ort „$ort“',
    );
  }

  testWidgets(
    'AK3: Neues Kind (6) spielt Geldstadt, Einkaufsladen und Sparabenteuer nur mit Antippen und Ziehen – Kosmo erklärt jede Phase per Sprachausgabe, jede Ware und jede Münze ist ein Bild, keine Tastatur → Belohnung → Häkchen am Ort → Fortschritt in der Datei',
    (tester) async {
      final lauf = Ap5Lauf.starten(tester);
      await lauf.neuesKind(6);

      // Geldstadt: Zuordnen, dann Sortieren – beide Anwendungen per
      // Sprachausgabe.
      final geldstadt = ap7Spiele[0];
      GeldstadtSortieren.rundeZuruecksetzen();
      await lauf.ap7MinispielOeffnen(geldstadt);
      lauf.pruefeOhneTastatur('Geldstadt');
      lauf.pruefeGeldMitBild('geldstueck', 'Geldstadt');
      expect(
        lauf.sprache.hatGesprochen(KosmoTexte.geldstadtZuordnen),
        isTrue,
        reason: 'AK3: Kosmo liest die Anleitung zum Zuordnen vor.',
      );
      await lauf.fotografieren('ap7-ohne-lesen-geldstadt-anleitung');
      // Jedes Geldstück in seine Kiste, dann der Größe nach ins Regal.
      const moegliche = [1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000, 5000];
      final stuecke = [
        for (final cent in moegliche)
          if (find.byKey(Key('geldstueck_$cent')).evaluate().isNotEmpty) cent,
      ];
      expect(stuecke, isNotEmpty, reason: 'Die Geldstadt legt Geldstücke aus.');
      for (final cent in stuecke) {
        await lauf.ziehe(
          find.byKey(Key('geldstueck_$cent')),
          find.byKey(Key('kiste_$cent')),
        );
      }
      expect(
        lauf.sprache.hatGesprochen(KosmoTexte.geldstadtSortieren),
        isTrue,
        reason: 'AK3: Kosmo liest die Anleitung zum Sortieren vor.',
      );
      final sortiert = [...stuecke]..sort();
      for (final (i, cent) in sortiert.indexed) {
        await lauf.ziehe(
          find.byKey(Key('geldstueck_$cent')),
          find.byKey(Key('fach_$i')),
        );
      }
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason: 'AK3: Die Geldstadt ist ohne Lesen zu Ende gespielt.',
      );
      await forschrittPruefen(lauf, Welt1Orte.geldstadt);

      // Einkaufsladen: Ware wählen, bezahlen, Wechselgeld holen.
      final einkaufsladen = ap7Spiele[1];
      await lauf.ap7MinispielOeffnen(einkaufsladen);
      lauf.pruefeOhneTastatur('Einkaufsladen');
      lauf.pruefeWarenMitBild('Einkaufsladen');
      expect(
        lauf.sprache.hatGesprochen(KosmoTexte.einkaufsladenWaehlen),
        isTrue,
        reason: 'AK3: Kosmo liest die Anleitung zum Wählen vor.',
      );
      final wechselgeld = await lauf.einkaufsladenLoesen();
      expect(
        lauf.sprache.hatGesprochen(KosmoTexte.einkaufsladenBezahlen),
        isTrue,
        reason: 'AK3: Kosmo liest die Anleitung zum Bezahlen vor.',
      );
      if (wechselgeld) {
        expect(
          lauf.sprache.hatGesprochen(KosmoTexte.einkaufsladenWechselgeld),
          isTrue,
          reason: 'AK3: Kosmo liest auch die Anleitung zum Wechselgeld vor.',
        );
      }
      await forschrittPruefen(lauf, Welt1Orte.einkaufsladen);

      // Sparabenteuer: Münzen ins Sparschwein.
      final bank = ap7Spiele[2];
      await lauf.ap7MinispielOeffnen(bank);
      lauf.pruefeOhneTastatur('Sparabenteuer');
      lauf.pruefeGeldMitBild('geldstueck', 'Sparabenteuer');
      expect(
        lauf.sprache.hatGesprochen(KosmoTexte.sparabenteuerAnleitung),
        isTrue,
        reason: 'AK3: Kosmo liest die Anleitung zum Sparen vor.',
      );
      await lauf.sparabenteuerLoesen();
      await forschrittPruefen(lauf, Welt1Orte.bank);

      expect(
        find.byKey(const Key('ort_haken')),
        findsNWidgets(3),
        reason: 'AK3: Alle drei Orte tragen das Häkchen.',
      );
      expect(tester.takeException(), isNull, reason: 'Kein Fehler im Spiel.');
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  testWidgets(
    'AK3: Kind (10) spielt die drei Minispiele mit Uhr – in jedem Spiel läuft die Uhr einmal ab, Kosmo sagt es per Sprachausgabe, das Spiel lässt sich ohne Lesen zu Ende spielen → Belohnung → Häkchen am Ort',
    (tester) async {
      final lauf = Ap5Lauf.starten(tester);
      await lauf.neuesKind(10);

      // Geldstadt mit Uhr.
      final geldstadt = ap7Spiele[0];
      GeldstadtSortieren.rundeZuruecksetzen();
      await lauf.ap7MinispielOeffnen(geldstadt);
      lauf.pruefeUhr('Geldstadt, Alter 10');
      lauf.pruefeOhneTastatur('Geldstadt');
      lauf.pruefeGeldMitBild('geldstueck', 'Geldstadt');
      await lauf.uhrAblaufenLassen();
      expect(
        find.text(KosmoTexte.zeitUm),
        findsOneWidget,
        reason: 'AK3: Kosmo sagt nach dem Ablauf, dass die Uhr von vorn '
            'beginnt – ohne Vorwurf.',
      );
      await lauf.fotografieren('ap7-geldstadt-alter10-uhr-abgelaufen');
      const moegliche = [1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000, 5000];
      final stuecke = [
        for (final cent in moegliche)
          if (find.byKey(Key('geldstueck_$cent')).evaluate().isNotEmpty) cent,
      ];
      for (final cent in stuecke) {
        await lauf.ziehe(
          find.byKey(Key('geldstueck_$cent')),
          find.byKey(Key('kiste_$cent')),
        );
      }
      final sortiert = [...stuecke]..sort();
      for (final (i, cent) in sortiert.indexed) {
        await lauf.ziehe(
          find.byKey(Key('geldstueck_$cent')),
          find.byKey(Key('fach_$i')),
        );
      }
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason: 'AK3: Die Geldstadt ist nach dem Ablauf der Uhr ohne Lesen '
            'zu Ende gespielt.',
      );
      expect(
        find.byKey(SpielUhr.schluessel),
        findsNothing,
        reason: 'Nach Spielende steht keine Uhr mehr.',
      );
      await forschrittPruefen(lauf, Welt1Orte.geldstadt);

      // Einkaufsladen mit Uhr.
      final einkaufsladen = ap7Spiele[1];
      await lauf.ap7MinispielOeffnen(einkaufsladen);
      lauf.pruefeUhr('Einkaufsladen, Alter 10');
      lauf.pruefeOhneTastatur('Einkaufsladen');
      lauf.pruefeWarenMitBild('Einkaufsladen');
      await lauf.uhrAblaufenLassen();
      await lauf.einkaufsladenLoesen();
      expect(
        find.byKey(SpielUhr.schluessel),
        findsNothing,
        reason: 'Nach Spielende steht keine Uhr mehr.',
      );
      await lauf.fotografieren('ap7-ohne-lesen-belohnung-alter10');
      await forschrittPruefen(lauf, Welt1Orte.einkaufsladen);

      // Sparabenteuer mit Uhr.
      final bank = ap7Spiele[2];
      await lauf.ap7MinispielOeffnen(bank);
      lauf.pruefeUhr('Sparabenteuer, Alter 10');
      lauf.pruefeOhneTastatur('Sparabenteuer');
      lauf.pruefeGeldMitBild('geldstueck', 'Sparabenteuer');
      await lauf.uhrAblaufenLassen();
      await lauf.sparabenteuerLoesen();
      expect(
        find.byKey(SpielUhr.schluessel),
        findsNothing,
        reason: 'Nach Spielende steht keine Uhr mehr.',
      );
      await forschrittPruefen(lauf, Welt1Orte.bank);

      expect(tester.takeException(), isNull, reason: 'Kein Fehler im Spiel.');
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );
}
