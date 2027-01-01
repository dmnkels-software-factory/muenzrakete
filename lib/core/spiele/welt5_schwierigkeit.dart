/// Schwierigkeit der Minispiele des Fleißsterns (Welt 5) nach Alter (Issue
/// „Sechs neue Welten mit 18 Minispielen“, AP10; Werte aus Tabelle 1 der
/// Spezifikation, Spalte 1–3 über `tabelle_stufe.dart`).
///
/// Reine Daten ohne UI: Die Spiele lesen beim Start die Werte ihrer Stufe aus
/// dem [SchwierigkeitsProfil] des Kindes und kennen selbst keine Zahlen.
library;

import '../state/alter_stufe.dart';

/// Werte der Jobs („Blumen gießen“, „Roboter putzen“, „Pakete sortieren“) für
/// eine Altersstufe (Tabelle 1, Zeile „Jobs (je Job)“; AP10).
///
/// Jeder Job besteht aus [einheiten] gleichartigen Arbeitsschritten (Blumen,
/// Flecken, Pakete), die das Kind in [zeitLimit] Sekunden schafft; jede
/// Einheit bringt [lohnCentJeEinheit] Lohn in den Lohntopf. Mehr Stufe heißt
/// weniger Zeit, mehr Einheiten und (ab Stufe 3) doppelten Lohn – die Regel
/// (alle Einheiten vor Ablauf der Uhr) bleibt dieselbe. Beim Pakete sortieren
/// wählt das Kind aus [kisten] Kisten die mit dem Farbpunkt des Pakets.
class JobsWerte {
  const JobsWerte({
    required this.zeitLimit,
    required this.einheiten,
    required this.lohnCentJeEinheit,
    required this.kisten,
  });

  /// Zeitlimit je Job (Renndauer): 60 / 50 / 45 s.
  final Duration zeitLimit;

  /// Zahl der Einheiten je Job: 3 / 4 / 5.
  final int einheiten;

  /// Lohn je erledigter Einheit (Cent): 1 / 1 / 2 €.
  final int lohnCentJeEinheit;

  /// Zahl der Kisten beim Pakete sortieren (Auswahlmöglichkeiten): 2 / 3 / 3.
  final int kisten;

  /// Höchster Lohn eines Jobs (Cent): alle Einheiten erledigt.
  int get maxLohnCent => einheiten * lohnCentJeEinheit;

  @override
  bool operator ==(Object other) =>
      other is JobsWerte &&
      other.zeitLimit == zeitLimit &&
      other.einheiten == einheiten &&
      other.lohnCentJeEinheit == lohnCentJeEinheit &&
      other.kisten == kisten;

  @override
  int get hashCode =>
      Object.hash(zeitLimit, einheiten, lohnCentJeEinheit, kisten);

  @override
  String toString() =>
      'JobsWerte(${zeitLimit.inSeconds} s, $einheiten Einheiten, '
      '$lohnCentJeEinheit Cent je Einheit, $kisten Kisten)';
}

/// Jobs-Regeln: die Werte je Altersstufe.
abstract final class JobsRegeln {
  JobsRegeln._();

  /// Tabelle 1, Zeile „Jobs (je Job)“: Stufe 1 „60 s, 3 Einheiten, 1 € je
  /// Einheit“, Stufe 2 „50 s, 4 Einheiten, 1 €“, Stufe 3 „45 s, 5 Einheiten,
  /// 2 €“. Die Zahl der Kisten füllt die Spezifikation nach ihrer Begründung
  /// („kleine Auswahl“ bis Stufe 2, ab Stufe 3 mehr Auswahlmöglichkeiten).
  static const Map<Altersstufe, JobsWerte> werte = {
    Altersstufe.jahr6bis7: JobsWerte(
      zeitLimit: Duration(seconds: 60),
      einheiten: 3,
      lohnCentJeEinheit: 100,
      kisten: 2,
    ),
    Altersstufe.jahr8bis9: JobsWerte(
      zeitLimit: Duration(seconds: 50),
      einheiten: 4,
      lohnCentJeEinheit: 100,
      kisten: 3,
    ),
    Altersstufe.jahr10: JobsWerte(
      zeitLimit: Duration(seconds: 45),
      einheiten: 5,
      lohnCentJeEinheit: 200,
      kisten: 3,
    ),
  };

  /// Die Jobs-Werte der Stufe von [stufe].
  static JobsWerte fuer(Altersstufe stufe) => werte[stufe]!;
}
