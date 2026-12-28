import '../fortschritt/freischaltung_regeln.dart';
import '../state/game_state.dart';
import '../welten/welt_id.dart';
import 'raketenteil.dart';

/// Reine Regeln der Rakete (Issue „Sechs neue Welten …“, AP6, R5; Annahme
/// A1): Welche Teile die Rakete trägt, ergibt sich allein aus dem
/// Fortschritt – für jede vollständig geschaffte Welt eins, in fester
/// Reihenfolge (Teil n für Welt n). Nichts davon wird gespeichert; so gibt
/// es keinen widersprüchlichen Zustand, und die Teile „überleben“ jeden
/// Neustart, weil sie mit dem Fortschritt wieder abgeleitet werden.
abstract final class RaketenRegeln {
  /// Das Teil, das die [welt] bringt (Teil n für Welt n).
  static Raketenteil teilFuer(WeltId welt) => Raketenteil.values[welt.index];

  /// Gehört das [teil] schon zur Rakete des Kindes? Ja, sobald die Welt
  /// dazu vollständig geschafft ist.
  static bool hatTeil(GameState? stand, Raketenteil teil) =>
      FreischaltungsRegeln.weltAbgeschlossen(stand, teil.welt);

  /// Alle Teile der Rakete in fester Reihenfolge (Gesamtfortschritt).
  static List<Raketenteil> teile(GameState? stand) => [
    for (final teil in Raketenteil.values)
      if (hatTeil(stand, teil)) teil,
  ];

  /// Anzahl der Teile (0 bis 7).
  static int anzahl(GameState? stand) => teile(stand).length;

  /// Das nächste noch fehlende Teil – `null`, wenn die Rakete komplett ist.
  static Raketenteil? naechstes(GameState? stand) {
    for (final teil in Raketenteil.values) {
      if (!hatTeil(stand, teil)) return teil;
    }
    return null;
  }
}
