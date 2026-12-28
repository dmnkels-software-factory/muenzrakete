import '../state/game_state.dart';
import '../welten/welt_katalog.dart';
import '../welten/welt_id.dart';
import 'fortschritt_regeln.dart';

/// Warum eine Welt noch gesperrt ist (Issue „Sechs neue Welten …“, AP5, R2;
/// Annahme A5): welche Welt das Kind als Nächstes schaffen muss und wie viele
/// Orte dort noch offen sind. Die Übersicht setzt daraus Kosmos Hinweis.
class GesperrtGrund {
  const GesperrtGrund({
    required this.welt,
    required this.aktuelleWelt,
    required this.offeneOrte,
  });

  /// Die gesperrte Welt.
  final Welt welt;

  /// Die Welt, an der das Kind gerade ist: die erste freie Welt, die noch
  /// nicht abgeschlossen ist. Ihre offenen Orte sind das, was fehlt.
  final Welt aktuelleWelt;

  /// Anzahl der noch offenen Orte in [aktuelleWelt] (1 bis 3).
  final int offeneOrte;
}

/// Reine Freischaltungsregeln für die sieben Welten (Issue „Sechs neue
/// Welten …“, AP5, R2; Entwurf Abschnitt 1 und 3).
///
/// Wie die Fortschrittsregeln werden auch Freigabe und Welt-Abschluss nie
/// gespeichert, sondern aus dem Spielstand abgeleitet: Die erste Welt ist
/// immer frei; jede weitere schaltet frei, sobald **alle drei Orte** der Welt
/// davor mindestens einmal geschafft sind. Gesperrte Planeten bleiben
/// sichtbar; was fehlt, liefert [gesperrtGrund].
abstract final class FreischaltungsRegeln {
  /// Ist [welt] offen? Die erste Welt immer; sonst, wenn die Welt davor
  /// abgeschlossen ist.
  static bool istFreigeschaltet(GameState? stand, WeltId welt) {
    if (welt.index <= 0) return true;
    final vorgaenger = WeltId.values[welt.index - 1];
    return weltAbgeschlossen(stand, vorgaenger);
  }

  /// Sind alle drei Orte der [welt] mindestens einmal geschafft? (Aus dem
  /// Katalog, ohne die Orts-IDs selbst zu kennen.)
  static bool weltAbgeschlossen(GameState? stand, WeltId welt) =>
      FortschrittRegeln.weltAbgeschlossen(stand, welt, WeltKatalog.orte(welt));

  /// Anzahl der geschafften Orte der [welt] (0 bis 3) – für den Ring.
  static int geschaffteOrte(GameState? stand, WeltId welt) =>
      FortschrittRegeln.geschaffteOrte(stand, welt, WeltKatalog.orte(welt));

  /// Anzahl der noch offenen Orte der [welt] (0 bis 3).
  static int offeneOrte(GameState? stand, WeltId welt) =>
      WeltKatalog.orte(welt).length - geschaffteOrte(stand, welt);

  /// Die Welt, an der das Kind gerade ist: die erste freie Welt, die noch
  /// nicht abgeschlossen ist. Sind alle Welten frei und vollständig, ist es
  /// die letzte. Ohne Spielstand (noch nichts gespielt) die erste.
  ///
  /// Hinter einer freien, abgeschlossenen Welt kommt immer die nächste frei
  /// (oder keine mehr) – die erste freie, offene Welt ist damit immer die,
  /// an der es weitergeht.
  static WeltId aktuelleWelt(GameState? stand) {
    for (final welt in WeltId.values) {
      if (istFreigeschaltet(stand, welt) && !weltAbgeschlossen(stand, welt)) {
        return welt;
      }
    }
    return WeltId.values.last;
  }

  /// Warum [welt] noch gesperrt ist – `null`, wenn sie frei ist. Es fehlen
  /// immer die offenen Orte der [aktuelleWelt] (Annahme A5: kindgerecht
  /// sagen, was noch zu schaffen ist).
  static GesperrtGrund? gesperrtGrund(GameState? stand, WeltId welt) {
    if (istFreigeschaltet(stand, welt)) return null;
    final aktuelle = aktuelleWelt(stand);
    return GesperrtGrund(
      welt: WeltKatalog.welt(welt),
      aktuelleWelt: WeltKatalog.welt(aktuelle),
      offeneOrte: offeneOrte(stand, aktuelle),
    );
  }
}
