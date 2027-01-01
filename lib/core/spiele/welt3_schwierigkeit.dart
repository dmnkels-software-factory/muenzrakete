/// Schwierigkeit der Minispiele des Brauchwas (Welt 3) nach Alter (Issue
/// „Sechs neue Welten mit 18 Minispielen“, AP4; Werte aus Tabelle 1 der
/// Spezifikation, Spalte 1–3 über `tabelle_stufe.dart`).
///
/// Reine Daten ohne UI: Die Spiele lesen beim Start die Werte ihrer Stufe aus
/// dem [SchwierigkeitsProfil] des Kindes und kennen selbst keine Zahlen. Die
/// Werte der weiteren Orte (Einkaufswagen, Kosmo hat Hunger) kommen mit ihren
/// Paketen dazu.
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
