import '../../ui/screens/minigames/einkaufsladen/einkaufsladen_bezahlen.dart';
import '../../ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import '../../ui/screens/minigames/sparabenteuer/sparabenteuer_werfen.dart';
import 'modules.dart';

/// Registry aller Minispiele (AP5–AP7, gleiche Idee wie die Place-Registry).
///
/// Orte zeigen ihre Minispiel-Einstiege aus dieser Registry (`MinigameKarte`):
/// Ein neues Minispiel wird nur angemeldet – der Ort und die Spielwelt bleiben
/// unangetastet (Anforderung 4, modulare Erweiterbarkeit). Registrieren mit
/// bereits vergebener ID ersetzt den alten Eintrag (idempotent, auch bei
/// mehrfachem App-Start).
class MinigameRegistry {
  MinigameRegistry({bool mitStandardspielen = true}) {
    if (mitStandardspielen) zuruecksetzen();
  }

  final List<Minigame> _spiele = <Minigame>[];

  /// Alle registrierten Minispiele in Anzeige-Reihenfolge (unveränderlich).
  List<Minigame> get spiele => List.unmodifiable(_spiele);

  /// Sucht das Minispiel mit [id] – `null`, wenn keines registriert ist.
  Minigame? finde(String id) {
    for (final spiel in _spiele) {
      if (spiel.id == id) return spiel;
    }
    return null;
  }

  /// Meldet ein Minispiel an. Eine bereits vergebene ID wird ersetzt.
  void registrieren(Minigame spiel) {
    final index = _spiele.indexWhere((s) => s.id == spiel.id);
    if (index >= 0) {
      _spiele[index] = spiel;
    } else {
      _spiele.add(spiel);
    }
  }

  /// Entfernt das Minispiel mit [id]; `true`, wenn es eins gab.
  bool entfernen(String id) {
    final vorher = _spiele.length;
    _spiele.removeWhere((s) => s.id == id);
    return _spiele.length != vorher;
  }

  /// Stellt die Standardminispiele des Prototyps wieder her – auch der
  /// Aufräum-Hook für Tests, die zusätzliche Minispiele angemeldet haben.
  void zuruecksetzen() {
    _spiele
      ..clear()
      ..addAll(const [
    GeldstadtSortieren(),
    EinkaufsladenBezahlen(),
    SparAbenteuerWerfen(),
  ]);
  }
}

/// Die zentrale Minigame-Registry der App.
final minigameRegistry = MinigameRegistry();
