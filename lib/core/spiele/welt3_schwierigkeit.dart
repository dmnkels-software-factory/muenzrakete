/// Schwierigkeit der Minispiele des Brauchwas (Welt 3) nach Alter (Issue
/// „Sechs neue Welten mit 18 Minispielen“, AP4 bis AP6; Werte aus Tabelle 1
/// der Spezifikation, Spalte 1–3 über `tabelle_stufe.dart`).
///
/// Reine Daten ohne UI: Die Spiele lesen beim Start die Werte ihrer Stufe aus
/// dem [SchwierigkeitsProfil] des Kindes und kennen selbst keine Zahlen.
library;

import '../state/alter_stufe.dart';

/// Werte des Rucksack-Packens für eine Altersstufe (Tabelle 1, Zeile
/// „Rucksack packen“).
///
/// Auf dem Tisch liegen [gegenstaende] Kacheln mit Dingen, [benoetigt] davon
/// braucht das Kind für den Ausflug wirklich – der Rest sind Wünsche oder
/// Sachen für anderes Wetter. Mehr Stufe heißt mehr Auswahl und mehr
/// Nötiges, keine neue Regel.
class RucksackWerte {
  const RucksackWerte({required this.gegenstaende, required this.benoetigt});

  /// Zahl der Kacheln auf dem Tisch: 4 / 6 / 8.
  final int gegenstaende;

  /// Zahl der Dinge, die der Ausflug wirklich braucht: 2 / 3 / 4.
  final int benoetigt;

  /// Zahl der Sachen, die das Kind **nicht** braucht (Wünsche, falsches
  /// Wetter) – die Versuchung auf dem Tisch.
  int get ueberfluessig => gegenstaende - benoetigt;

  @override
  bool operator ==(Object other) =>
      other is RucksackWerte &&
      other.gegenstaende == gegenstaende &&
      other.benoetigt == benoetigt;

  @override
  int get hashCode => Object.hash(gegenstaende, benoetigt);

  @override
  String toString() =>
      'RucksackWerte($gegenstaende Gegenstände, $benoetigt nötig)';
}

/// Rucksack-Regeln: die Werte je Altersstufe.
abstract final class RucksackRegeln {
  RucksackRegeln._();

  /// Tabelle 1, Zeile „Rucksack packen“: Stufe 1 „4 Gegenstände, 2 nötig“,
  /// Stufe 2 „6, davon 3“, Stufe 3 „8, davon 4“. In jeder Stufe stehen
  /// mindestens so viele Versuchungen wie nötige Sachen – das Kind muss
  /// auswählen, nicht nur alles einpacken.
  static const Map<Altersstufe, RucksackWerte> werte = {
    Altersstufe.jahr6bis7: RucksackWerte(gegenstaende: 4, benoetigt: 2),
    Altersstufe.jahr8bis9: RucksackWerte(gegenstaende: 6, benoetigt: 3),
    Altersstufe.jahr10: RucksackWerte(gegenstaende: 8, benoetigt: 4),
  };

  /// Die Rucksack-Werte der Stufe von [stufe].
  static RucksackWerte fuer(Altersstufe stufe) => werte[stufe]!;
}

/// Werte des Einkaufswagens für eine Altersstufe (Tabelle 1, Zeile
/// „Einkaufswagen“; AP5).
///
/// Das Kind hat [budgetCent] Geld für den Einkauf; im Regal stehen
/// [artikel] Waren, [benoetigt] davon stehen auf dem Einkaufszettel. Mehr
/// Stufe heißt mehr Geld, mehr Auswahl und mehr auf dem Zettel – die Regel
/// (erst das Nötige, das Geld ist begrenzt) bleibt dieselbe.
class EinkaufswagenWerte {
  const EinkaufswagenWerte({
    required this.budgetCent,
    required this.artikel,
    required this.benoetigt,
  });

  /// Geld für den Einkauf: 5 / 8 / 12 €.
  final int budgetCent;

  /// Zahl der Waren im Regal: 4 / 6 / 8.
  final int artikel;

  /// Zahl der Waren auf dem Einkaufszettel: 3 / 4 / 5.
  final int benoetigt;

  /// Zahl der Waren im Regal, die **nicht** auf dem Zettel stehen (Wünsche
  /// wie Bonbon oder Ball): 1 / 2 / 3.
  int get wuensche => artikel - benoetigt;

  @override
  bool operator ==(Object other) =>
      other is EinkaufswagenWerte &&
      other.budgetCent == budgetCent &&
      other.artikel == artikel &&
      other.benoetigt == benoetigt;

  @override
  int get hashCode => Object.hash(budgetCent, artikel, benoetigt);

  @override
  String toString() =>
      'EinkaufswagenWerte($budgetCent Cent, $artikel Artikel, '
      '$benoetigt nötig)';
}

/// Einkaufswagen-Regeln: die Werte je Altersstufe (AP5).
abstract final class EinkaufswagenRegeln {
  EinkaufswagenRegeln._();

  /// Tabelle 1, Zeile „Einkaufswagen“: Stufe 1 „5 € Budget, 4 Artikel,
  /// 3 nötig“, Stufe 2 „8 €, 6 Artikel, 4 nötig“, Stufe 3 „12 €, 8 Artikel,
  /// 5 nötig“. In jeder Stufe steht mindestens ein Wunsch im Regal – das
  /// Kind muss auswählen, nicht nur alles in den Wagen legen.
  static const Map<Altersstufe, EinkaufswagenWerte> werte = {
    Altersstufe.jahr6bis7: EinkaufswagenWerte(
      budgetCent: 500,
      artikel: 4,
      benoetigt: 3,
    ),
    Altersstufe.jahr8bis9: EinkaufswagenWerte(
      budgetCent: 800,
      artikel: 6,
      benoetigt: 4,
    ),
    Altersstufe.jahr10: EinkaufswagenWerte(
      budgetCent: 1200,
      artikel: 8,
      benoetigt: 5,
    ),
  };

  /// Die Einkaufswagen-Werte der Stufe von [stufe].
  static EinkaufswagenWerte fuer(Altersstufe stufe) => werte[stufe]!;
}

/// Werte von „Kosmo hat Hunger“ für eine Altersstufe (Tabelle 1, Zeile
/// „Kosmo hat Hunger“; AP6).
///
/// Kosmo hat in [runden] Runden Hunger; in jeder steht das Kind vor
/// [snacks] Tellern, [gesund] davon tun Kosmo gut (Brot, Apfel), der Rest
/// sind Süßigkeiten (Bonbon, Schokolade), die ihm Zahnweh bringen. Mehr
/// Stufe heißt mehr Runden und ab Stufe 3 ein dritter Teller – die Regel
/// (gesund macht satt, Süßes macht Zahnweh) bleibt dieselbe.
class KosmoHungerWerte {
  const KosmoHungerWerte({
    required this.runden,
    required this.snacks,
    required this.gesund,
  });

  /// Zahl der Runden: 3 / 4 / 4.
  final int runden;

  /// Zahl der Teller je Runde (Auswahlmöglichkeiten): 2 / 2 / 3.
  final int snacks;

  /// Zahl der gesunden Teller je Runde: 1 / 1 / 2.
  final int gesund;

  /// Zahl der Süßigkeiten je Runde: 1 / 1 / 1.
  int get suess => snacks - gesund;

  @override
  bool operator ==(Object other) =>
      other is KosmoHungerWerte &&
      other.runden == runden &&
      other.snacks == snacks &&
      other.gesund == gesund;

  @override
  int get hashCode => Object.hash(runden, snacks, gesund);

  @override
  String toString() =>
      'KosmoHungerWerte($runden Runden, $snacks Teller, $gesund gesund)';
}

/// Kosmo-hat-Hunger-Regeln: die Werte je Altersstufe (AP6).
abstract final class KosmoHungerRegeln {
  KosmoHungerRegeln._();

  /// Tabelle 1, Zeile „Kosmo hat Hunger“: Stufe 1 „3 Runden, 2 Snacks“,
  /// Stufe 2 „4 Runden, 2 Snacks“, Stufe 3 „4 Runden, 3 Snacks“. In jeder
  /// Stufe steht mindestens ein gesunder und ein süßer Teller – das Kind
  /// muss sich entscheiden.
  static const Map<Altersstufe, KosmoHungerWerte> werte = {
    Altersstufe.jahr6bis7: KosmoHungerWerte(runden: 3, snacks: 2, gesund: 1),
    Altersstufe.jahr8bis9: KosmoHungerWerte(runden: 4, snacks: 2, gesund: 1),
    Altersstufe.jahr10: KosmoHungerWerte(runden: 4, snacks: 3, gesund: 2),
  };

  /// Die Kosmo-hat-Hunger-Werte der Stufe von [stufe].
  static KosmoHungerWerte fuer(Altersstufe stufe) => werte[stufe]!;
}
