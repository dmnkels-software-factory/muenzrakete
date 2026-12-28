import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/ui/widgets/spiel_uhr.dart';

import 'welten_ap5_kit.dart';
import 'welten_ap7_kit.dart';

/// Abnahme AP7 (Issue „Sechs neue Welten, Fortschritt je Welt, Raketenteile
/// und Schwierigkeit nach Alter“) – Beträge, Münzen, Auswahlmöglichkeiten und
/// Runden der drei bisherigen Minispiele nach Alter.
///
/// - AK1: „Einkaufsladen, Geldstadt und Bank/Sparabenteuer passen **Beträge,
///   Münzen, Auswahlmöglichkeiten** und Zeitdruck der Altersstufe an.“
/// - AK2: „Für Alter 6 und Alter 10 gelten die Schwierigkeitswerte aus den
///   Annahmen.“ – Annahme A2: 6–7 Jahre Beträge 1–5 €, ganze Euro,
///   2 Auswahlmöglichkeiten, kein Zeitdruck, 3–4 Runden; 10 Jahre Beträge
///   1–20 €, 4 Möglichkeiten, spürbarer Zeitdruck, 5–6 Runden.
///
/// Gelesen wird nur, was ein Kind auf dem Fire HD 10 (quer) sieht: die
/// Warenkarten im Regal und ihre Preisschilder, die Geldstücke auf dem
/// Tisch, das Sparziel, die Uhr. Die App läuft echt mit echter
/// Datei-Persistenz (Werkzeugkasten AP5); das Kind legt seinen Charakter mit
/// dem Alter an. Alle Abweichungen von A2 werden gesammelt und am Ende
/// gemeinsam gemeldet, damit ein Blick zeigt, was die Spiele je Alter noch
/// nicht anpassen.
///
/// Zur Lesart von A2 an den Spielen: „Auswahlmöglichkeiten“ sind die Waren im
/// Regal des Einkaufsladens; „Runden“ sind in der Geldstadt die Geldstücke
/// einer Runde (im Einkaufsladen und im Sparabenteuer nennt A2 keine Zahl).
/// „Beträge“ sind die Preise der Waren und das Sparziel; in der Geldstadt bei
/// ganzen Euro jedes Geldstück, mit Cent-Beträgen das größte Geldstück der
/// Runde (Münzen und Scheine bis 20 €).
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium.
void main() {
  autoUpdateGoldenFiles = true;
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Die Abweichungen eines Ablaufs von Annahme A2.
  List<String> maengel = <String>[];

  /// Meldet [text] als Abweichung, wenn [erfuellt] nicht zutrifft.
  void pruefe(bool erfuellt, String text) {
    if (!erfuellt) maengel.add(text);
  }

  String euro(int cent) =>
      '${cent ~/ 100}${cent % 100 == 0 ? '' : ',${(cent % 100).toString().padLeft(2, '0')}'} €';

  /// Was ein Kind im Einkaufsladen sieht: Waren im Regal und ihre Preise.
  List<({String ware, int preis})> angebotLesen(Ap5Lauf lauf) => [
    for (final ware in lauf.schluesselMitPraefix('ware'))
      (
        ware: ware,
        preis: lauf.geldCent(lauf.textIn(find.byKey(Key('preis_$ware')))) ?? -1,
      ),
  ];

  /// Prüft das Regal des Einkaufsladens gegen A2: [auswahl] Waren, jeder
  /// Preis im Bereich von [minCent] bis [maxCent], mit [ganzeEuro] ohne Cent.
  void pruefeAngebot(
    Ap5Lauf lauf, {
    required int alter,
    required int auswahl,
    required int minCent,
    required int maxCent,
    required bool ganzeEuro,
  }) {
    final angebot = angebotLesen(lauf);
    pruefe(
      angebot.length == auswahl,
      'Alter $alter – der Einkaufsladen bietet ${angebot.length} Waren '
      '(${angebot.map((a) => '${a.ware} ${euro(a.preis)}').join(', ')}), '
      'A2 verlangt $auswahl Auswahlmöglichkeiten.',
    );
    for (final ware in angebot) {
      pruefe(
        ware.preis >= minCent && ware.preis <= maxCent,
        'Alter $alter – der Preis der Ware „${ware.ware}“ '
        '(${euro(ware.preis)}) liegt nicht zwischen ${euro(minCent)} und '
        '${euro(maxCent)}.',
      );
      if (ganzeEuro) {
        pruefe(
          ware.preis % 100 == 0,
          'Alter $alter – der Preis der Ware „${ware.ware}“ '
          '(${euro(ware.preis)}) ist kein ganzer Euro.',
        );
      }
    }
  }

  /// Prüft die Geldstücke der Geldstadt gegen A2: [rundenMin] bis
  /// [rundenMax] Stücke, bei ganzen Euro jedes Stück ein ganzer Euro im
  /// Bereich von [minCent] bis [maxCent], sonst das größte Stück in dem
  /// Bereich.
  void pruefeGeldstadt(
    Ap5Lauf lauf, {
    required int alter,
    required int rundenMin,
    required int rundenMax,
    required int minCent,
    required int maxCent,
    required bool ganzeEuro,
  }) {
    final stuecke =
        lauf.schluesselMitPraefix('geldstueck').map(int.parse).toList()..sort();
    pruefe(
      stuecke.length >= rundenMin && stuecke.length <= rundenMax,
      'Alter $alter – die Geldstadt legt ${stuecke.length} Geldstücke auf '
      'den Tisch (${stuecke.map(euro).join(', ')}), A2 verlangt $rundenMin bis '
      '$rundenMax Runden.',
    );
    pruefe(
      stuecke.isNotEmpty && stuecke.last >= minCent && stuecke.last <= maxCent,
      'Alter $alter – das größte Geldstück der Geldstadt '
      '(${stuecke.isEmpty ? '–' : euro(stuecke.last)}) liegt nicht zwischen '
      '${euro(minCent)} und ${euro(maxCent)}.',
    );
    if (ganzeEuro) {
      for (final stueck in stuecke) {
        pruefe(
          stueck % 100 == 0 && stueck >= minCent && stueck <= maxCent,
          'Alter $alter – das Geldstück ${euro(stueck)} der Geldstadt ist '
          'kein ganzer Euro zwischen ${euro(minCent)} und ${euro(maxCent)}.',
        );
      }
    }
  }

  /// Das Sparziel der Runde, wie es das Kind zu Beginn liest (der offene
  /// Rest ist das Ziel).
  int sparziel(Ap5Lauf lauf) =>
      lauf.geldCent(lauf.textIn(find.byKey(const Key('sparziel_rest')))) ?? -1;

  /// Meldet die gesammelten Abweichungen – leer, wenn alles A2 entspricht.
  void abweichungenMelden(int alter) {
    expect(
      maengel,
      isEmpty,
      reason:
          'AK1, AK2: Mit Alter $alter passen die drei bisherigen '
          'Minispiele ihre Beträge, Münzen, Auswahlmöglichkeiten, Runden und '
          'den Zeitdruck nicht den Werten der Annahme A2 an:\n'
          '  - ${maengel.join('\n  - ')}',
    );
  }

  testWidgets(
    'AK1, AK2: Neues Kind (6) öffnet den Einkaufsladen → genau zwei Waren mit ganzen Euro zwischen 1 € und 5 €, keine Uhr → Geldstadt → drei bis vier Geldstücke, ganze Euro bis 5 €, keine Uhr → Sparabenteuer → Sparziel ein ganzer Euro bis 5 €, keine Uhr',
    (tester) async {
      maengel = <String>[];
      final lauf = Ap5Lauf.starten(tester);
      await lauf.neuesKind(6);

      final einkaufsladen = ap7Spiele[1];
      await lauf.ap7MinispielOeffnen(einkaufsladen);
      pruefeAngebot(
        lauf,
        alter: 6,
        auswahl: 2,
        minCent: 100,
        maxCent: 500,
        ganzeEuro: true,
      );
      pruefe(
        find.byKey(SpielUhr.schluessel).evaluate().isEmpty,
        'Alter 6 – im Einkaufsladen steht eine Uhr (A2: kein Zeitdruck).',
      );
      await lauf.spielVerlassen();

      final geldstadt = ap7Spiele[0];
      await lauf.ap7MinispielOeffnen(geldstadt);
      pruefeGeldstadt(
        lauf,
        alter: 6,
        rundenMin: 3,
        rundenMax: 4,
        minCent: 100,
        maxCent: 500,
        ganzeEuro: true,
      );
      pruefe(
        find.byKey(SpielUhr.schluessel).evaluate().isEmpty,
        'Alter 6 – in der Geldstadt steht eine Uhr (A2: kein Zeitdruck).',
      );
      await lauf.spielVerlassen();

      final bank = ap7Spiele[2];
      await lauf.ap7MinispielOeffnen(bank);
      final ziel = sparziel(lauf);
      pruefe(
        ziel >= 100 && ziel <= 500 && ziel % 100 == 0,
        'Alter 6 – das Sparziel (${euro(ziel)}) ist kein ganzer Euro zwischen '
        '1 € und 5 €.',
      );
      pruefe(
        find.byKey(SpielUhr.schluessel).evaluate().isEmpty,
        'Alter 6 – im Sparabenteuer steht eine Uhr (A2: kein Zeitdruck).',
      );
      await lauf.spielVerlassen();

      expect(tester.takeException(), isNull, reason: 'Kein Fehler im Spiel.');
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      abweichungenMelden(6);
    },
  );

  testWidgets(
    'AK1, AK2: Neues Kind (10) öffnet den Einkaufsladen → vier Waren, Preise bis 20 €, die Uhr → Geldstadt → fünf bis sechs Geldstücke, das größte bis 20 €, die Uhr → Sparabenteuer → Sparziel bis 20 €, die Uhr',
    (tester) async {
      maengel = <String>[];
      final lauf = Ap5Lauf.starten(tester);
      await lauf.neuesKind(10);

      final einkaufsladen = ap7Spiele[1];
      await lauf.ap7MinispielOeffnen(einkaufsladen);
      pruefeAngebot(
        lauf,
        alter: 10,
        auswahl: 4,
        minCent: 100,
        maxCent: 2000,
        ganzeEuro: false,
      );
      pruefe(
        find.byKey(SpielUhr.schluessel).evaluate().isNotEmpty,
        'Alter 10 – im Einkaufsladen steht keine Uhr (A2: spürbarer '
        'Zeitdruck).',
      );
      await lauf.fotografieren('ap7-werte-einkaufsladen-alter10');
      await lauf.spielVerlassen();

      final geldstadt = ap7Spiele[0];
      await lauf.ap7MinispielOeffnen(geldstadt);
      pruefeGeldstadt(
        lauf,
        alter: 10,
        rundenMin: 5,
        rundenMax: 6,
        minCent: 100,
        maxCent: 2000,
        ganzeEuro: false,
      );
      pruefe(
        find.byKey(SpielUhr.schluessel).evaluate().isNotEmpty,
        'Alter 10 – in der Geldstadt steht keine Uhr (A2: spürbarer '
        'Zeitdruck).',
      );
      await lauf.spielVerlassen();

      final bank = ap7Spiele[2];
      await lauf.ap7MinispielOeffnen(bank);
      final ziel = sparziel(lauf);
      pruefe(
        ziel >= 100 && ziel <= 2000,
        'Alter 10 – das Sparziel (${euro(ziel)}) liegt nicht zwischen 1 € '
        'und 20 €.',
      );
      pruefe(
        find.byKey(SpielUhr.schluessel).evaluate().isNotEmpty,
        'Alter 10 – im Sparabenteuer steht keine Uhr (A2: spürbarer '
        'Zeitdruck).',
      );
      await lauf.spielVerlassen();

      expect(tester.takeException(), isNull, reason: 'Kein Fehler im Spiel.');
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      abweichungenMelden(10);
    },
  );
}
