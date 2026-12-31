/// Schwierigkeit der Minispiele des Wunschmonds (Welt 2) nach Alter (Issue
/// „Sechs neue Welten mit 18 Minispielen“, AP1 und AP2; Werte aus Tabelle 1
/// der Spezifikation, Spalte 1–3 über `tabelle_stufe.dart`).
///
/// Reine Daten ohne UI: Die Spiele lesen beim Start die Werte ihrer Stufe aus
/// dem [SchwierigkeitsProfil] des Kindes und kennen selbst keine Beträge.
/// Die Wunschliste-Werte (AP3) kommen in diese Datei, wenn das Paket gebaut
/// wird.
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

/// Werte des Sparschwein-Rennens für eine Altersstufe (Tabelle 1, Zeile
/// „Sparschwein-Rennen“; Issue „Sechs neue Welten mit 18 Minispielen“, AP2).
///
/// Das Rennen ist die Renndauer lang offen ([zeitLimit]): An jeder von
/// [stationen] Stationen bekommt das Kind eine Münze ([stationCent]) und
/// entscheidet, sie zu sparen oder auszugeben. Ist der [zielCent] erreicht,
/// hebt die Rakete ab und das Rennen ist geschafft – sonst nach Ablauf der
/// Zeit oder nach der letzten Station „Nochmal“.
class RennenWerte {
  const RennenWerte({
    required this.zeitLimit,
    required this.stationen,
    required this.stationCent,
    required this.zielCent,
  });

  /// Renndauer: das Zeitlimit des Rennens ab „Los!“ – 30 / 40 / 50 s.
  final Duration zeitLimit;

  /// Anzahl der Stationen (Runden): 3 / 4 / 5.
  final int stationen;

  /// Münze je Station in Cent: 1 € / 1 € / 2 €.
  final int stationCent;

  /// Zielbetrag in Cent: 2 € / 3 € / 4 €.
  final int zielCent;

  /// Umso viel wächst die Rakete je gespartem Euro (Entwurf: 15 %).
  static const double wachstumJeEuro = 0.15;

  /// Maßstab der Rakete nach [gespartCent]: 1,0 ohne Sparen, je Euro um
  /// [wachstumJeEuro] mehr (1 € → 1,15, 2 € → 1,3 …). Reine Funktion, damit
  /// Logik-Tests und Oberfläche dieselbe Zahl sehen.
  static double raketeMassstab(int gespartCent) =>
      1 + wachstumJeEuro * gespartCent / 100;

  @override
  bool operator ==(Object other) =>
      other is RennenWerte &&
      other.zeitLimit == zeitLimit &&
      other.stationen == stationen &&
      other.stationCent == stationCent &&
      other.zielCent == zielCent;

  @override
  int get hashCode =>
      Object.hash(zeitLimit, stationen, stationCent, zielCent);

  @override
  String toString() =>
      'RennenWerte(${zeitLimit.inSeconds} s, $stationen Stationen, '
      'Münze $stationCent ct, Ziel $zielCent ct)';
}

/// Sparschwein-Rennen-Regeln: die Werte je Altersstufe.
abstract final class RennenRegeln {
  RennenRegeln._();

  /// Tabelle 1, Zeile „Sparschwein-Rennen“: Stufe 1 „30 s, 3 Stationen,
  /// 1 € je Station, Ziel 2 €“, Stufe 2 „40 s, 4 Stationen, 1 €, Ziel 3 €“,
  /// Stufe 3 „50 s, 5 Stationen, 2 €, Ziel 4 €“. In jeder Stufe lässt das
  /// Geld aller Stationen ein Ausgeben zu, ohne das Ziel zu gefährden.
  static const Map<Altersstufe, RennenWerte> werte = {
    Altersstufe.jahr6bis7: RennenWerte(
      zeitLimit: Duration(seconds: 30),
      stationen: 3,
      stationCent: 100,
      zielCent: 200,
    ),
    Altersstufe.jahr8bis9: RennenWerte(
      zeitLimit: Duration(seconds: 40),
      stationen: 4,
      stationCent: 100,
      zielCent: 300,
    ),
    Altersstufe.jahr10: RennenWerte(
      zeitLimit: Duration(seconds: 50),
      stationen: 5,
      stationCent: 200,
      zielCent: 400,
    ),
  };

  /// Die Rennen-Werte der Stufe von [stufe].
  static RennenWerte fuer(Altersstufe stufe) => werte[stufe]!;
}
