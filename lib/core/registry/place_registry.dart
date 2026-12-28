import '../../ui/screens/places/bank/bank.dart';
import '../../ui/screens/places/einkaufsladen/einkaufsladen.dart';
import '../../ui/screens/places/geldstadt/geldstadt.dart';
import 'modules.dart';

/// Registry aller Orte der Spielwelt (AK10, Anforderung 4).
///
/// Die Übersicht erzeugt ihre Ortskarten ausschließlich aus
/// [places] – ein im Test zusätzlich registrierter Ort erscheint daher ohne
/// jede Änderung der Übersicht. Registrieren mit bereits vergebener ID
/// ersetzt den alten Eintrag (idempotent, auch bei mehrfachem App-Start).
class PlaceRegistry {
  PlaceRegistry({bool mitStandardorten = true}) {
    if (mitStandardorten) zuruecksetzen();
  }

  final List<Place> _orte = <Place>[];

  /// Alle registrierten Orte in Anzeige-Reihenfolge (unveränderlich).
  List<Place> get places => List.unmodifiable(_orte);

  /// Sucht den Ort mit [id] – `null`, wenn keiner registriert ist.
  Place? finde(String id) {
    for (final ort in _orte) {
      if (ort.id == id) return ort;
    }
    return null;
  }

  /// Meldet einen Ort an. Eine bereits vergebene ID wird ersetzt.
  void registrieren(Place ort) {
    final index = _orte.indexWhere((o) => o.id == ort.id);
    if (index >= 0) {
      _orte[index] = ort;
    } else {
      _orte.add(ort);
    }
  }

  /// Entfernt den Ort mit [id]; `true`, wenn es ihn gab.
  bool entfernen(String id) {
    final vorher = _orte.length;
    _orte.removeWhere((o) => o.id == id);
    return _orte.length != vorher;
  }

  /// Stellt die Standardorte des Prototyps wieder her (AK8) – auch der
  /// Aufräum-Hook für Tests, die zusätzliche Orte angemeldet haben.
  void zuruecksetzen() {
    _orte
      ..clear()
      ..addAll(const [GeldstadtOrt(), EinkaufsladenOrt(), BankOrt()]);
  }
}

/// Die zentrale Ort-Registry der App.
final placeRegistry = PlaceRegistry();
