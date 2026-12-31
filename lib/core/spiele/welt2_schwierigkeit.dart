/// Schwierigkeit der Minispiele des Wunschmonds (Welt 2) nach Alter (Issue
/// „Sechs neue Welten mit 18 Minispielen“, AP1; Werte aus Tabelle 1 der
/// Spezifikation, Spalte 1–3 über `tabellenStufe.dart`).
///
/// Reine Daten ohne UI: Die Spiele lesen beim Start die Werte ihrer Stufe aus
/// dem [SchwierigkeitsProfil] des Kindes und kennen selbst keine Beträge.
/// Die Sparschwein-Rennen- und Wunschliste-Werte (AP2, AP3) kommen in diese
/// Datei, wenn ihre Pakete gebaut werden.
library;

import '../state/alter_stufe.dart';

/// Werte der Eisdiele für eine Altersstufe (Tabelle 1, Zeile „Eisdiele“).
class EisdieleWerte {
  const EisdieleWerte({
    required this.tage,
    required this.eisCent,
    required this.wunschCent,
  });

  /// Anzahl der Spieltage (Runden): 5 / 6 / 8.
  final int tage;

  /// Preis eines Eises in Cent: 1 € / 1 € / 2 €.
  final int eisCent;

  /// Preis des großen Wunschs in Cent: 4 € / 5 € / 6 €.
  final int wunschCent;

  /// Taschengeld je Spieltag in Cent: in jeder Stufe 1 €.
  static const int taschengeldCent = 100;

  /// Der Tag (1-basiert), ab dem der große Wunsch sichtbar wird: nach der
  /// halben Rundenzahl, aufgerundet (Annahme der Spezifikation) – 5 Tage →
  /// Tag 3, 6 Tage → Tag 3, 8 Tage → Tag 4. So kann das Kind vorher
  /// mindestens zweimal sparen oder kaufen.
  int get wunschAbTag => (tage + 1) ~/ 2;

  @override
  bool operator ==(Object other) =>
      other is EisdieleWerte &&
      other.tage == tage &&
      other.eisCent == eisCent &&
      other.wunschCent == wunschCent;

  @override
  int get hashCode => Object.hash(tage, eisCent, wunschCent);

  @override
  String toString() => 'EisdieleWerte($tage Tage, Eis $eisCent ct, '
      'Wunsch $wunschCent ct)';
}

/// Eisdiele-Regeln: die Werte je Altersstufe.
abstract final class EisdieleRegeln {
  EisdieleRegeln._();

  /// Tabelle 1, Zeile „Eisdiele“: Stufe 1 „5 Tage, Eis 1 €, Wunsch 4 €“,
  /// Stufe 2 „6 Tage, Eis 1 €, Wunsch 5 €“, Stufe 3 „8 Tage, Eis 2 €,
  /// Wunsch 6 €“. In jeder Stufe reicht das Taschengeld aller Tage genau
  /// für den Wunsch **plus ein Eis** – ein Eis ist erlaubt, zwei verhindern
  /// den Wunsch („Sparen heißt verzichten“).
  static const Map<Altersstufe, EisdieleWerte> werte = {
    Altersstufe.jahr6bis7: EisdieleWerte(tage: 5, eisCent: 100, wunschCent: 400),
    Altersstufe.jahr8bis9: EisdieleWerte(tage: 6, eisCent: 100, wunschCent: 500),
    Altersstufe.jahr10: EisdieleWerte(tage: 8, eisCent: 200, wunschCent: 600),
  };

  /// Die Eisdiele-Werte der Stufe von [stufe].
  static EisdieleWerte fuer(Altersstufe stufe) => werte[stufe]!;
}
