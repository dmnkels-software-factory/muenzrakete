import '../state/game_state.dart';
import '../state/ort_fortschritt.dart';
import '../welten/welt_id.dart';

/// Reine Fortschrittsregeln je Welt und Ort (Issue „Sechs neue Welten …“,
/// AP4, R1; Entwurf Abschnitt 1–3).
///
/// Freischaltung und Welt-Fortschritt werden nie separat gespeichert, sondern
/// immer aus dem Spielstand (`GameState.fortschritt`) abgeleitet – so gibt es
/// keine widersprüchlichen Stände, und jede Regel ist direkt mit Unit-Tests
/// prüfbar.
abstract final class FortschrittRegeln {
  /// Anzahl der geschafften Orte aus [orte] in der [welt] (0 bis
  /// `orte.length`, für eine Welt mit drei Orten also 0 bis 3).
  static int geschaffteOrte(
    GameState? stand,
    WeltId welt,
    List<String> orte,
  ) {
    if (stand == null || orte.isEmpty) return 0;
    var anzahl = 0;
    for (final ort in orte) {
      if (stand.ortFortschritt(welt, ort).geschafft) anzahl++;
    }
    return anzahl;
  }

  /// Sind alle [orte] der [welt] mindestens einmal geschafft?
  static bool weltAbgeschlossen(
    GameState? stand,
    WeltId welt,
    List<String> orte,
  ) =>
      orte.isNotEmpty && geschaffteOrte(stand, welt, orte) >= orte.length;

  /// Anteil der geschafften Orte in [welt] zwischen 0.0 und 1.0 (für den
  /// Fortschrittsring in der Übersicht).
  static double weltAnteil(
    GameState? stand,
    WeltId welt,
    List<String> orte,
  ) {
    if (orte.isEmpty) return 0;
    return geschaffteOrte(stand, welt, orte) / orte.length;
  }

  /// Fortschritt am einzelnen [ort] der [welt] – [OrtFortschritt.nichts],
  /// wenn noch kein Spielstand geladen oder der Ort noch offen ist.
  static OrtFortschritt fuerOrt(
    GameState? stand,
    WeltId welt,
    String ort,
  ) =>
      stand?.ortFortschritt(welt, ort) ?? OrtFortschritt.nichts;
}
