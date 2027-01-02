/// Schwierigkeit der Minispiele des Fleißsterns (Welt 5) nach Alter (Issue
/// „Sechs neue Welten mit 18 Minispielen“, AP10 und AP11; Werte aus Tabelle 1
/// der Spezifikation, Spalte 1–3 über `tabelle_stufe.dart`).
///
/// Reine Daten ohne UI: Die Spiele lesen beim Start die Werte ihrer Stufe aus
/// dem [SchwierigkeitsProfil] des Kindes und kennen selbst keine Zahlen.
library;

import 'package:flutter/foundation.dart' show listEquals;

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

/// Werte der Fleiß-Uhr („Mehr Arbeit, mehr Lohn, einfache Uhr“) für eine
/// Altersstufe (Tabelle 1, Zeile „Mehr Arbeit, einfache Uhr“; AP11).
///
/// Der Ort hat [aufgaben] Aufgabenkarten mit den Löhnen [lohnCentJeAufgabe]
/// (in Reihenfolge der Karten). Das Kind erledigt sie, während die einfache
/// Uhr läuft: Jede Aufgabe kostet Arbeitzeit ([UhrZustand] kennt nur den
/// Ablauf, die Sekunden meldet der Screen), die Uhr füllt sich in
/// [zeitLimit]. Sind alle Aufgaben vor Ablauf erledigt, ist der Ort
/// geschafft – der Lohn ist der ganze Topf ([maxLohnCent]); mehr Stufe heißt
/// mehr Aufgaben, mehr Lohn und weniger Zeit.
class UhrWerte {
  const UhrWerte({required this.zeitLimit, required this.lohnCentJeAufgabe});

  /// Zeitlimit der Runde (die Uhr füllt sich in dieser Zeit): 90 / 80 / 70 s.
  final Duration zeitLimit;

  /// Lohn je Aufgabe in Cent, in der Reihenfolge der Karten – die Summe ist
  /// der Lohn der Tabelle (3 / 4 / 6 €): Stufe 1 und 2 bringen jede Aufgabe
  /// 1 €, ab Stufe 3 bringt die letzte (fünfte) Aufgabe 2 €.
  final List<int> lohnCentJeAufgabe;

  /// Zahl der Aufgaben (Karten): 3 / 4 / 5.
  int get aufgaben => lohnCentJeAufgabe.length;

  /// Höchster Lohn der Runde (Cent): alle Aufgaben erledigt.
  int get maxLohnCent =>
      lohnCentJeAufgabe.fold(0, (summe, cent) => summe + cent);

  @override
  bool operator ==(Object other) =>
      other is UhrWerte &&
      other.zeitLimit == zeitLimit &&
      listEquals(other.lohnCentJeAufgabe, lohnCentJeAufgabe);

  @override
  int get hashCode => Object.hash(zeitLimit, Object.hashAll(lohnCentJeAufgabe));

  @override
  String toString() =>
      'UhrWerte(${zeitLimit.inSeconds} s, $aufgaben Aufgaben, '
      '${lohnCentJeAufgabe.join('/')} Cent)';
}

/// Regeln der Fleiß-Uhr: die Werte je Altersstufe, die Viertel-Marken der
/// Uhr und die Sterne nach der übrig behaltenen Zeit.
abstract final class UhrRegeln {
  UhrRegeln._();

  /// Tabelle 1, Zeile „Mehr Arbeit, einfache Uhr“: Stufe 1 „3 Aufgaben in
  /// 90 s, Lohn 3 €“, Stufe 2 „4 Aufgaben in 80 s, 4 €“, Stufe 3 „5 Aufgaben
  /// in 70 s, 6 €“. Der Lohn der Zeile ist der Lohn der ganzen Runde; die
  /// Aufgaben bringen ihn in gleichen Teilen, den Rest (1 €) die letzte
  /// Aufgabe – so ist „mehr Arbeit = mehr Lohn“ an jeder Karte ablesbar und
  /// die Summe bleibt der Wert der Tabelle.
  static const Map<Altersstufe, UhrWerte> werte = {
    Altersstufe.jahr6bis7: UhrWerte(
      zeitLimit: Duration(seconds: 90),
      lohnCentJeAufgabe: [100, 100, 100],
    ),
    Altersstufe.jahr8bis9: UhrWerte(
      zeitLimit: Duration(seconds: 80),
      lohnCentJeAufgabe: [100, 100, 100, 100],
    ),
    Altersstufe.jahr10: UhrWerte(
      zeitLimit: Duration(seconds: 70),
      lohnCentJeAufgabe: [100, 100, 100, 100, 200],
    ),
  };

  /// Die Uhr-Werte der Stufe von [stufe].
  static UhrWerte fuer(Altersstufe stufe) => werte[stufe]!;

  /// Die Sekunden, in denen die Uhr „tickt“ (Entwurf: Ticken bei 25 / 50 /
  /// 75 %): die Viertel des [limit], aufgerundet (90 s → 23 / 45 / 68).
  static List<int> viertelMarken(Duration limit) => [
    for (var viertel = 1; viertel <= 3; viertel++)
      (limit.inSeconds * viertel / 4).ceil(),
  ];

  /// Sterne der Runde nach dem Anteil der Uhr, der bei der letzten
  /// erledigten Aufgabe noch übrig war ([restAnteil] 0–1): mindestens die Hälfte →
  /// 3 Sterne, mindestens ein Viertel → 2, sonst 1. Wer schnell arbeitet,
  /// behält Zeit – das ist der Lohn der Uhr („Mehr Arbeit kostet Zeit“).
  static int sterneFuerRest(double restAnteil) {
    if (restAnteil >= 0.5) return 3;
    if (restAnteil >= 0.25) return 2;
    return 1;
  }
}
