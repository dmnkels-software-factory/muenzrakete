/// Alter des Kindes, Altersstufe und Schwierigkeits-Profil (Issue „Sechs
/// neue Welten …“, R6, R7; Entwurf Abschnitt 3 und Annahme A2).
///
/// Reine Logik ohne UI: Das Alter (6–10) wird beim Start eines Minispiels in
/// eine [Altersstufe] und diese in ein [SchwierigkeitsProfil] übersetzt. Die
/// Spiele kennen keine eigenen Beträge – sie bekommen das Profil übergeben.
/// Das Alter selbst steht nur im lokalen Spielstand und kommt nie in einen
/// Fehlerbericht (R9, Filter in `lib/fehlerberichte.dart`).
library;

/// Jüngstes und ältestes wählbares Alter.
const int minAlter = 6;
const int maxAlter = 10;

/// Die wählbaren Alter in aufsteigender Reihenfolge (Alterspicker).
const List<int> wahlbareAlter = [minAlter, 7, 8, 9, maxAlter];

/// Alter, das ein vom Spielstand angelegter Charakter ohne Angabe bekommt
/// (`GameState.charakterErstellen`): die mittlere Stufe – dieselben Werte,
/// die ein Spiel ohne Alter ohnehin bekäme ([schwierigkeitsProfil]). In der
/// App fragt der Start immer zuerst (nicht wegklickbar); die Vorgabe sorgt
/// nur dafür, dass ein von dieser App geschriebener Stand immer vollständig
/// ist und `alter == null` eindeutig einen Altstand von vor dem Issue
/// bedeutet – nur er wird beim Start einmalig gefragt (R6).
const int standardAlter = 8;

/// Ist [alter] ein gültiges Alter (6–10)? `null` und alles andere ist ungültig
/// und wird vom Spielstand ignoriert.
bool istGueltigesAlter(int? alter) =>
    alter != null && alter >= minAlter && alter <= maxAlter;

/// Altersstufen der Schwierigkeit (Annahme A2).
enum Altersstufe { jahr6bis7, jahr8bis9, jahr10 }

/// Stufe für [alter]; `null` ohne gültiges Alter.
Altersstufe? altersstufe(int? alter) {
  if (!istGueltigesAlter(alter)) return null;
  if (alter! <= 7) return Altersstufe.jahr6bis7;
  if (alter <= 9) return Altersstufe.jahr8bis9;
  return Altersstufe.jahr10;
}

/// Zeitdruck eines Minispiels nach Altersstufe (A2).
enum Zeitdruck { keiner, leicht, spuerbar }

/// Schwierigkeitswerte eines Minispiels (Annahme A2): Beträge in Euro (ganze
/// Euro, von [minBetrag] bis [maxBetrag]), Anzahl der Auswahlmöglichkeiten,
/// Rundenzahl und Zeitdruck.
class SchwierigkeitsProfil {
  const SchwierigkeitsProfil({
    required this.stufe,
    required this.minBetrag,
    required this.maxBetrag,
    required this.auswahl,
    required this.rundenMin,
    required this.rundenMax,
    required this.zeitdruck,
  });

  /// Stufe, zu der die Werte gehören.
  final Altersstufe stufe;

  /// Kleinster vorkommender Betrag in Euro.
  final int minBetrag;

  /// Größter vorkommender Betrag in Euro.
  final int maxBetrag;

  /// Anzahl der Auswahlmöglichkeiten (Karten, Knöpfe).
  final int auswahl;

  /// Wenigste Runden eines Spiels.
  final int rundenMin;

  /// Meiste Runden eines Spiels.
  final int rundenMax;

  /// Zeitdruck des Spiels.
  final Zeitdruck zeitdruck;

  @override
  bool operator ==(Object other) =>
      other is SchwierigkeitsProfil &&
      other.stufe == stufe &&
      other.minBetrag == minBetrag &&
      other.maxBetrag == maxBetrag &&
      other.auswahl == auswahl &&
      other.rundenMin == rundenMin &&
      other.rundenMax == rundenMax &&
      other.zeitdruck == zeitdruck;

  @override
  int get hashCode => Object.hash(
    stufe,
    minBetrag,
    maxBetrag,
    auswahl,
    rundenMin,
    rundenMax,
    zeitdruck,
  );

  @override
  String toString() =>
      'SchwierigkeitsProfil(${stufe.name}, $minBetrag–$maxBetrag €, '
      '$auswahl Auswahl, $rundenMin–$rundenMax Runden, '
      'Zeitdruck ${zeitdruck.name})';
}

/// Die Profile je Altersstufe (Annahme A2).
///
/// - 6–7 Jahre: Beträge 1–5 €, 2 Auswahlmöglichkeiten, kein Zeitdruck,
///   3–4 Runden
/// - 8–9 Jahre: 1–10 €, 3 Möglichkeiten, leichter Zeitdruck, 4–5 Runden
/// - 10 Jahre: 1–20 €, 4 Möglichkeiten, spürbarer Zeitdruck, 5–6 Runden
const Map<Altersstufe, SchwierigkeitsProfil> schwierigkeitsProfile = {
  Altersstufe.jahr6bis7: SchwierigkeitsProfil(
    stufe: Altersstufe.jahr6bis7,
    minBetrag: 1,
    maxBetrag: 5,
    auswahl: 2,
    rundenMin: 3,
    rundenMax: 4,
    zeitdruck: Zeitdruck.keiner,
  ),
  Altersstufe.jahr8bis9: SchwierigkeitsProfil(
    stufe: Altersstufe.jahr8bis9,
    minBetrag: 1,
    maxBetrag: 10,
    auswahl: 3,
    rundenMin: 4,
    rundenMax: 5,
    zeitdruck: Zeitdruck.leicht,
  ),
  Altersstufe.jahr10: SchwierigkeitsProfil(
    stufe: Altersstufe.jahr10,
    minBetrag: 1,
    maxBetrag: 20,
    auswahl: 4,
    rundenMin: 5,
    rundenMax: 6,
    zeitdruck: Zeitdruck.spuerbar,
  ),
};

/// Profil für [alter]. Ohne gültiges Alter (noch nicht angegeben) gilt die
/// mittlere Stufe – ein Spiel startet so nie ohne Werte; sobald das Alter
/// feststeht, gelten dessen Werte (AP2/AP3).
SchwierigkeitsProfil schwierigkeitsProfil(int? alter) =>
    schwierigkeitsProfile[altersstufe(alter) ?? Altersstufe.jahr8bis9]!;
