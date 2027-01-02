import '../../ui/screens/places/bank/bank.dart';
import '../../ui/screens/places/brauchwas/brauchwas_orte.dart';
import '../../ui/screens/places/einkaufsladen/einkaufsladen.dart';
import '../../ui/screens/places/fleissstern/fleissstern_orte.dart';
import '../../ui/screens/places/geldstadt/geldstadt.dart';
import '../../ui/screens/places/schnaepchenstern/schnaepchenstern_orte.dart';
import '../../ui/screens/places/wunschmond/eisdiele_screen.dart';
import '../../ui/screens/places/zinsinsel/zinsinsel_orte.dart';
import 'modules.dart';

/// Registry aller Orte der Spielwelt (AK10, Anforderung 4).
///
/// Die Übersicht erzeugt ihre Ortskarten der **bisherigen Welt**
/// ausschließlich aus [places] – ein im Test zusätzlich registrierter Ort
/// erscheint daher ohne jede Änderung der Übersicht. Registrieren mit
/// bereits vergebener ID ersetzt den alten Eintrag (idempotent, auch bei
/// mehrfachem App-Start).
///
/// Die Orte der sechs neuen Welten (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP1) liegen in [weltenOrte]: Die Übersicht zeigt sie über
/// den Welt-Katalog (`WeltKatalog.orte`), nicht über [places] – die
/// Übersicht der bisherigen Welt bleibt unverändert. [finde] kennt beide
/// Listen, der Routen-Führer (`/ort/<id>`) öffnet damit jeden Ort.
class PlaceRegistry {
  PlaceRegistry({bool mitStandardorten = true}) {
    if (mitStandardorten) zuruecksetzen();
  }

  final List<Place> _orte = <Place>[];
  final List<Place> _weltenOrte = <Place>[];

  /// Alle registrierten Orte der bisherigen Welt in Anzeige-Reihenfolge
  /// (unveränderlich).
  List<Place> get places => List.unmodifiable(_orte);

  /// Die registrierten Orte der neuen Welten (Wunschmond … Herzstern) in
  /// der Reihenfolge ihrer Anmeldung (unveränderlich).
  List<Place> get weltenOrte => List.unmodifiable(_weltenOrte);

  /// Sucht den Ort mit [id] – erst unter der bisherigen Welt, dann unter den
  /// neuen Welten; `null`, wenn keiner registriert ist.
  Place? finde(String id) {
    for (final ort in _orte) {
      if (ort.id == id) return ort;
    }
    for (final ort in _weltenOrte) {
      if (ort.id == id) return ort;
    }
    return null;
  }

  /// Meldet einen Ort der bisherigen Welt an. Eine bereits vergebene ID
  /// wird ersetzt.
  void registrieren(Place ort) {
    _anmelden(_orte, ort);
  }

  /// Meldet einen Ort einer neuen Welt an. Eine bereits vergebene ID wird
  /// ersetzt – so löst ein fertig gebautes Minispiel (AP2, AP3 …) seine
  /// „noch zu“-Kachel ab, ohne dass die Übersicht sich ändert.
  void weltenOrtRegistrieren(Place ort) {
    _anmelden(_weltenOrte, ort);
  }

  static void _anmelden(List<Place> liste, Place ort) {
    final index = liste.indexWhere((o) => o.id == ort.id);
    if (index >= 0) {
      liste[index] = ort;
    } else {
      liste.add(ort);
    }
  }

  /// Entfernt den Ort mit [id] aus beiden Listen; `true`, wenn es ihn gab.
  bool entfernen(String id) {
    final vorher = _orte.length + _weltenOrte.length;
    _orte.removeWhere((o) => o.id == id);
    _weltenOrte.removeWhere((o) => o.id == id);
    return _orte.length + _weltenOrte.length != vorher;
  }

  /// Stellt die Standardorte wieder her (AK8) – auch der Aufräum-Hook für
  /// Tests, die zusätzliche Orte angemeldet haben: die drei Orte der
  /// bisherigen Welt, die bereits gebauten Orte der neuen Welten (Wunschmond,
  /// Brauchwas, Schnäppchen-Stern und Fleißstern komplett, AP1 bis AP12 –
  /// Jobs, Fleiß-Uhr und Limonadenstand spielbar; Zinsinsel mit der
  /// Bäumchen-Bank und Leihen kostet etwas spielbar, Sparen-oder-Leihen noch
  /// zu, AP13 und AP14).
  void zuruecksetzen() {
    _orte
      ..clear()
      ..addAll(const [GeldstadtOrt(), EinkaufsladenOrt(), BankOrt()]);
    _weltenOrte
      ..clear()
      ..addAll(wunschmondOrte)
      ..addAll(brauchwasOrte)
      ..addAll(schnaepchenSternOrte)
      ..addAll(fleissSternOrte)
      ..addAll(zinsinselOrte);
  }
}

/// Die zentrale Ort-Registry der App.
final placeRegistry = PlaceRegistry();
