import 'dart:math' as math;

import '../theme.dart';

/// Platzierung der Level-Aufstieg-Feier (Issue „Level-Aufstieg-Feier im
/// Querformat: Rakete verdeckt Kopfzeile“, AP1): reine Layout-Werte und die
/// Platzierungsregel als Rechnung ohne Widget-Code – so ist die Klemmregel in
/// Unit-Tests prüfbar ([berechneFeierLayout]).
///
/// Aufbau der Feier von oben nach unten, horizontal mittig: Kosmo, Luft, die
/// Karte – und die Rakete als Halbbadge auf der Kartenoberkante (die halbe
/// Rakete ragt über den Kartenrand, die andere Hälfte liegt auf der Karte;
/// der erste Text beginnt erst unter ihr). Die Karte wird in der Fläche
/// zwischen der Unterkante der Kopfzeile und dem unteren Safe-Area-Rand
/// vertikal zentriert. Reicht der Platz nicht, schiebt die Klemmregel die
/// Gruppe nach unten, bis sie die Kopfzeile freihält – sonst stünde die
/// Rakete über der Kopfzeile (der Fehler aus dem Issue).
class FeierLayout {
  FeierLayout._();

  /// Größe der Rakete in dp (quadratisch; vor AP1 waren es 170 dp).
  static const double raketeGroesse = 110;

  /// Überstand der Rakete über der Kartenoberkante: die halbe Rakete.
  static const double raketeUeberstand = raketeGroesse / 2;

  /// Vertikaler Korridor der Start-Animation der Rakete um ihren Anker: Die
  /// Rakete startet [raketeKorridor] dp unter dem Anker und gleitet zu ihm;
  /// weiter als [raketeKorridor] dp bewegt sie sich nie. So hält die
  /// Rechteck-Regel (kein Text, keine Kopfzeile unter der Rakete) in jeder
  /// Phase der Animation.
  static const double raketeKorridor = 10;

  /// Innenabstand der Karte oben (Kartenoberkante → erster Text): lässt der
  /// Unterkante der Rakete 17 dp Luft (72 − 55), am Start der Animation
  /// (Rakete 10 dp tiefer) noch 7 dp.
  static const double kartenInnenOben = 72;

  /// Obergrenze der Kartenbreite in dp; ist der Inhalt schmaler, bleibt die
  /// Karte schmaler (bisher rund 330 dp).
  static const double kartenMaxBreite = 560;

  /// Luft zwischen der Gruppe (Kosmo, Rakete) und der Unterkante der
  /// Kopfzeile – der Mindestabstand getrennter Blöcke.
  static const double minAbstandKopfzeile = AppSpacing.s12;

  /// Luft zwischen der Karte und dem unteren Safe-Area-Rand.
  static const double minAbstandUnten = AppSpacing.s12;

  /// Kosmo über der Rakete: Größe (quadratisch, unverändert) und Luft zur
  /// Rakete (bisher: Luft zur Karte; die Rakete sitzt jetzt auf der Karte).
  static const double kosmoGroesse = 110;
  static const double kosmoAbstand = AppSpacing.s12;

  /// Luft zwischen Kosmo und der Kartenoberkante: die Luft zur Rakete plus
  /// ihr Überstand – die Rakete sitzt zwischen beiden.
  static const double luftZurKarte = kosmoAbstand + raketeUeberstand;

  /// Höhe des Bereichs vor der Karte (Kosmo plus Luft).
  static const double vorDerKarte = kosmoGroesse + luftZurKarte;

  /// Obere Kante der Rakete zur Kartenoberkante [kartenOben]: der Anker
  /// ([hub] 0) liegt [raketeUeberstand] über der Karte; [hub] senkt die
  /// Rakete um bis zu [raketeKorridor] dp (Start der Animation).
  static double raketeOben(double kartenOben, {double hub = 0}) =>
      kartenOben -
      raketeUeberstand +
      math.min(raketeKorridor, math.max(0.0, hub));
}

/// Eingaben der Platzierungsregel, alle in dp vom oberen Bildrand.
class FeierLayoutQuery {
  const FeierLayoutQuery({
    required this.kopfzeileUnten,
    required this.bildUnten,
    required this.gruppenHoehe,
  });

  /// Unterkante der Kopfzeile des Screens dahinter (bei Safe Area inklusive
  /// Statusleiste); ohne Kopfzeile der obere Safe-Area-Rand.
  final double kopfzeileUnten;

  /// Unterer Safe-Area-Rand: Bildhöhe ohne Navigationsleiste.
  final double bildUnten;

  /// Gemessene Höhe der Gruppe aus Kosmo, Luft und Karte.
  final double gruppenHoehe;
}

/// Ergebnis der Platzierungsregel.
class FeierLayoutWerte {
  const FeierLayoutWerte({required this.gruppenOben});

  /// Abstand der Gruppenoberkante (Oberkante Kosmo) vom oberen Bildrand.
  final double gruppenOben;

  /// Oberkante der Karte.
  double get kartenOben => gruppenOben + FeierLayout.vorDerKarte;

  /// Unterkante der Karte.
  double kartenUnten(double gruppenHoehe) => gruppenOben + gruppenHoehe;

  /// Obere Kante der Rakete im Anker (Ende der Animation).
  double get raketeOben => FeierLayout.raketeOben(kartenOben);

  /// Obere Kante der Rakete am Start der Animation (unterer Korridorrand).
  double get raketeObenStart =>
      FeierLayout.raketeOben(kartenOben, hub: FeierLayout.raketeKorridor);
}

/// Platziert die Gruppe der Feier (Kosmo, Rakete, Karte) für [query]:
///
/// 1. Die Karte wird in der Fläche zwischen [FeierLayoutQuery.kopfzeileUnten]
///    und [FeierLayoutQuery.bildUnten] vertikal zentriert – „die Karte ist
///    vertikal mittig im Bild“.
/// 2. Klemmregel oben: Die Gruppe hält [FeierLayout.minAbstandKopfzeile] dp
///    Luft zur Kopfzeile (Kosmo eingeschlossen – die Rakete liegt unter
///    Kosmo und hält damit erst recht Luft, die Regel des Entwurfs
///    `kartenOben − 55 ≥ kopfzeileUnten + 12` ist darin enthalten). Reicht
///    der Platz für beides nicht, schiebt die Regel die Gruppe so weit nach
///    unten, bis die Kopfzeile frei ist.
/// 3. Klemmregel unten: Die Karte hält [FeierLayout.minAbstandUnten] dp Luft
///    zum unteren Rand – so weit das mit Regel 2 vereinbar ist. Die
///    Kopfzeilen-Regel geht vor, weil sie der Fehler aus dem Issue ist.
FeierLayoutWerte berechneFeierLayout(FeierLayoutQuery query) {
  final kartenHoehe = math.max(
    0.0,
    query.gruppenHoehe - FeierLayout.vorDerKarte,
  );
  final flaeche = math.max(0.0, query.bildUnten - query.kopfzeileUnten);

  // 1. Karte zentrieren.
  var kartenOben = query.kopfzeileUnten + (flaeche - kartenHoehe) / 2;

  // 2. Kopfzeile freihalten.
  final minKartenOben =
      query.kopfzeileUnten +
      FeierLayout.minAbstandKopfzeile +
      FeierLayout.vorDerKarte;
  kartenOben = math.max(kartenOben, minKartenOben);

  // 3. Unten Luft, so weit vereinbar.
  final maxKartenOben =
      query.bildUnten - FeierLayout.minAbstandUnten - kartenHoehe;
  if (maxKartenOben >= minKartenOben) {
    kartenOben = math.min(kartenOben, maxKartenOben);
  }

  return FeierLayoutWerte(gruppenOben: kartenOben - FeierLayout.vorDerKarte);
}
