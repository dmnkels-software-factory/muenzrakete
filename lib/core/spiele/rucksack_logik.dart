/// Zustand und Regeln des Rucksack-Packens (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP4; Entwurf Abschnitt 3 „RucksackZustand“ und Abschnitt 4
/// „Rucksack packen“).
///
/// Reine Logik ohne UI: Das Kind packt den Rucksack für einen [Ausflug], den
/// eine Szene zeigt (Badetag, Wanderung, Regenspaziergang). Auf dem Tisch
/// liegen [RucksackWerte.gegenstaende] Sachen, [RucksackWerte.benoetigt] davon
/// braucht der Ausflug wirklich – alles, was zum Ausflug gehört, ist nötig,
/// der Rest sind Wünsche (Ball, Kuscheltier) oder Sachen für anderes Wetter.
/// Ein Tipp auf eine nötige Sache packt sie ein ([RucksackErgebnis.ok]), ein
/// Tipp auf eine andere lässt sie liegen ([RucksackErgebnis.falsch], die
/// Oberfläche wackelt, Kosmo erklärt ohne Vorwurf) und zählt als Fehlversuch.
/// Der Haken-Knopf ([fertig]) beendet das Packen: Ist alles Nötige drin, ist
/// der Ort geschafft, sonst fehlt noch etwas (Kosmo zeigt auf die Lücke, ein
/// Fehlversuch). Sterne nach der Regel des Spielstands
/// (`GameState.sterneFuerFehler`) über die Zahl der Fehlversuche.
///
/// Welcher Ausflug und welche Sachen auf dem Tisch liegen, kommt
/// ausschließlich aus dem injizierten [Random] (im Test mit festem Seed, in
/// der App ohne).
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../state/game_state.dart';
import 'welt3_schwierigkeit.dart';

/// Abschnitt des Rucksack-Packens.
enum RucksackPhase {
  /// Kosmo erklärt den Ausflug, das Kind startet mit „Los!“.
  intro,

  /// Das Kind packt; der Haken-Knopf ist da.
  spielen,

  /// Alles Nötige ist drin – Feier.
  geschafft,
}

/// Ergebnis eines Tippens auf eine Sache.
enum RucksackErgebnis {
  /// Die Sache ist nötig und liegt jetzt im Rucksack.
  ok,

  /// Die Sache braucht der Ausflug nicht – sie bleibt liegen.
  falsch,

  /// In dieser Phase wird nichts mehr eingepackt.
  geschlossen,
}

/// Ergebnis des Haken-Knopfs.
enum RucksackFertigErgebnis {
  /// Alles Nötige war drin – der Ort ist geschafft.
  geschafft,

  /// Es fehlt noch etwas Nötiges – Kosmo zeigt auf die Lücke.
  fehltNoch,

  /// In dieser Phase gibt es keinen Haken.
  geschlossen,
}

/// Eine Sache, die auf dem Tisch liegen kann: ein Bild und ihr Name.
class Gegenstand {
  const Gegenstand({required this.id, required this.name, this.bild});

  /// Stabile ID (Schlüssel der Kachel, `rucksack_gegenstand_<id>`) –
  /// zugleich der Name der Bild-Datei, wenn [bild] nicht gesetzt ist.
  final String id;

  /// Kindgerechter Name (Semantik der Kachel, Kosmo-Sätze).
  final String name;

  /// Name der Bild-Datei unter `assets/images/` ohne Endung; `null` → [id].
  final String? bild;

  /// Pfad der Bild-Datei im Asset-Bündel.
  String get asset => 'assets/images/${bild ?? id}.png';

  @override
  bool operator ==(Object other) =>
      other is Gegenstand && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);

  @override
  String toString() => 'Gegenstand($id)';
}

/// Der Vorrat aller Sachen (tools/gen_welt3_bilder.dart bzw. die Waren- und
/// Wunschbilder des Einkaufsladens und der Wunschliste) – die Reihenfolge
/// ist die des Vorrats, aus dem der Zufall zieht.
abstract final class RucksackVorrat {
  RucksackVorrat._();

  static const Gegenstand trinkflasche = Gegenstand(
    id: 'trinkflasche',
    name: 'Trinkflasche',
  );
  static const Gegenstand sonnenschutz = Gegenstand(
    id: 'sonnenschutz',
    name: 'Sonnenschutz',
  );
  static const Gegenstand sandalen = Gegenstand(id: 'sandalen', name: 'Sandalen');
  static const Gegenstand badehose = Gegenstand(id: 'badehose', name: 'Badehose');
  static const Gegenstand jacke = Gegenstand(id: 'jacke', name: 'Jacke');
  static const Gegenstand apfel = Gegenstand(id: 'apfel', name: 'Apfel');
  static const Gegenstand muetze = Gegenstand(id: 'muetze', name: 'Mütze');
  static const Gegenstand regenschirm = Gegenstand(
    id: 'regenschirm',
    name: 'Regenschirm',
  );
  static const Gegenstand gummistiefel = Gegenstand(
    id: 'gummistiefel',
    name: 'Gummistiefel',
  );
  static const Gegenstand ball = Gegenstand(id: 'ball', name: 'Ball');
  static const Gegenstand teddy = Gegenstand(id: 'teddy', name: 'Kuscheltier');
  static const Gegenstand buch = Gegenstand(id: 'buch', name: 'Buch');

  /// Alles, was auf den Tisch kommen kann.
  static const List<Gegenstand> alle = [
    trinkflasche,
    sonnenschutz,
    sandalen,
    badehose,
    jacke,
    apfel,
    muetze,
    regenschirm,
    gummistiefel,
    ball,
    teddy,
    buch,
  ];

  /// Die Sache mit der [id] – `null`, wenn es sie nicht gibt.
  static Gegenstand? finde(String id) {
    for (final gegenstand in alle) {
      if (gegenstand.id == id) return gegenstand;
    }
    return null;
  }
}

/// Ein Ausflug: eine Szene als Bild, Kosmos Ansage und die Sachen, die er
/// wirklich braucht. Jeder Ausflug braucht genau vier Sachen – so viel wie
/// die älteste Stufe verlangt (Tabelle 1: „8, davon 4“).
class Ausflug {
  const Ausflug({
    required this.id,
    required this.name,
    required this.ansage,
    required this.braucht,
  });

  /// Stabile ID (Schlüssel der Szene, `rucksack_szene_<id>` und Name der
  /// Bild-Datei `ausflug_<id>.png`).
  final String id;

  /// Name des Ausflugs (Semantik).
  final String name;

  /// Kosmos Ansage des Ausflugs – der Satz nennt das Ziel ohne Lesen.
  final String ansage;

  /// Die IDs der Sachen, die dieser Ausflug braucht.
  final Set<String> braucht;

  /// Pfad der Szenen-Bild-Datei im Asset-Bündel.
  String get asset => 'assets/images/ausflug_$id.png';

  @override
  String toString() => 'Ausflug($id)';
}

/// Die Ausflüge des Rucksack-Packens.
abstract final class Ausfluege {
  Ausfluege._();

  static const Ausflug see = Ausflug(
    id: 'see',
    name: 'Badetag am See',
    ansage: 'Wir gehen an den See!',
    braucht: {'trinkflasche', 'sonnenschutz', 'sandalen', 'badehose'},
  );
  static const Ausflug berge = Ausflug(
    id: 'berge',
    name: 'Wanderung in die Berge',
    ansage: 'Wir wandern in die Berge!',
    braucht: {'trinkflasche', 'jacke', 'apfel', 'muetze'},
  );
  static const Ausflug regen = Ausflug(
    id: 'regen',
    name: 'Spaziergang im Regen',
    ansage: 'Wir spazieren im Regen!',
    braucht: {'regenschirm', 'gummistiefel', 'jacke', 'trinkflasche'},
  );

  /// Alle Ausflüge – der Vorrat, aus dem der Zufall zieht.
  static const List<Ausflug> alle = [see, berge, regen];

  /// Die meisten Sachen, die ein Ausflug braucht (und jede Stufe verlangt).
  static int get maxBraucht => 4;
}

/// Zustand des Rucksack-Packens einer Sitzung (flüchtig, nichts davon wird
/// gespeichert – nur das Ergebnis geht über den Spielstand).
class RucksackZustand extends ChangeNotifier {
  RucksackZustand({required this.werte, Random? random})
    : assert(
        werte.benoetigt <= Ausfluege.maxBraucht,
        'Kein Ausflug braucht so viele Sachen: $werte',
      ),
      assert(
        werte.benoetigt >= 1 && werte.benoetigt < werte.gegenstaende,
        'Mindestens eine nötige und eine überflüssige Sache: $werte',
      ),
      _random = random ?? Random() {
    _neuerAusflug();
  }

  /// Die Werte der Altersstufe (Zahl der Sachen, Zahl der nötigen).
  final RucksackWerte werte;

  /// Quelle von Ausflug, Tisch-Auswahl und Reihenfolge.
  final Random _random;

  RucksackPhase _phase = RucksackPhase.intro;

  /// Der Ausflug dieser Runde.
  Ausflug _ausflug = Ausfluege.alle.first;

  /// Die Sachen auf dem Tisch in Liege-Reihenfolge (eingepackte bleiben als
  /// leere Plätze stehen, damit die übrigen nicht wandern).
  List<Gegenstand> _tisch = const [];

  /// Die IDs der Sachen, die dieser Ausflug braucht.
  Set<String> _benoetigt = const {};

  /// Die eingepackten nötigen Sachen in Reihenfolge des Einpackens.
  List<Gegenstand> _eingepackt = [];

  int _fehler = 0;
  int _sterne = 0;

  RucksackPhase get phase => _phase;

  /// Der Ausflug dieser Runde.
  Ausflug get ausflug => _ausflug;

  /// Die Sachen auf dem Tisch in Liege-Reihenfolge.
  List<Gegenstand> get tisch => _tisch;

  /// Die IDs der Sachen, die der Ausflug braucht.
  Set<String> get benoetigt => _benoetigt;

  /// Die eingepackten Sachen in Reihenfolge des Einpackens.
  List<Gegenstand> get eingepackt => List.unmodifiable(_eingepackt);

  /// Fehlversuche dieser Runde (überflüssige Sachen, zu früher Haken).
  int get fehler => _fehler;

  /// Sterne des Durchlaufs (1–3 nach `geschafft`, sonst 0).
  int get sterne => _sterne;

  /// Braucht der Ausflug diese Sache?
  bool istNoetig(Gegenstand gegenstand) => _benoetigt.contains(gegenstand.id);

  /// Liegt die Sache schon im Rucksack?
  bool istEingepackt(Gegenstand gegenstand) =>
      _eingepackt.any((g) => g.id == gegenstand.id);

  /// Liegt alles Nötige im Rucksack?
  bool get allesDrin => _eingepackt.length == _benoetigt.length;

  /// Startet das Packen: Die Kacheln lassen sich antippen.
  void start() {
    if (_phase != RucksackPhase.intro) return;
    _phase = RucksackPhase.spielen;
    notifyListeners();
  }

  /// Das Kind tippt [gegenstand] an: Eine nötige Sache wandert in den
  /// Rucksack, eine andere bleibt liegen und zählt als Fehlversuch. Eine
  /// bereits eingepackte oder nicht liegende Sache ändert nichts.
  RucksackErgebnis tippen(Gegenstand gegenstand) {
    if (_phase != RucksackPhase.spielen) return RucksackErgebnis.geschlossen;
    if (!_tisch.contains(gegenstand) || istEingepackt(gegenstand)) {
      return RucksackErgebnis.geschlossen;
    }
    if (!istNoetig(gegenstand)) {
      _fehler++;
      notifyListeners();
      return RucksackErgebnis.falsch;
    }
    _eingepackt.add(gegenstand);
    notifyListeners();
    return RucksackErgebnis.ok;
  }

  /// Der Haken-Knopf: Ist alles Nötige drin, ist der Ort geschafft (Sterne
  /// über die Fehlversuche); sonst fehlt noch etwas und der Versuch zählt
  /// als Fehlversuch.
  RucksackFertigErgebnis fertig() {
    if (_phase != RucksackPhase.spielen) return RucksackFertigErgebnis.geschlossen;
    if (!allesDrin) {
      _fehler++;
      notifyListeners();
      return RucksackFertigErgebnis.fehltNoch;
    }
    _phase = RucksackPhase.geschafft;
    _sterne = GameState.sterneFuerFehler(_fehler);
    notifyListeners();
    return RucksackFertigErgebnis.geschafft;
  }

  /// „Nochmal“ – aus der Feier: ein neuer Ausflug mit frisch gemischtem
  /// Tisch, gleich im Spiel (das Kind kennt die Regel); Fehlversuche und
  /// Sterne stehen wieder am Anfang. Im Intro und im laufenden Spiel ändert
  /// ein Tipp nichts.
  void nochmal() {
    if (_phase != RucksackPhase.geschafft) return;
    _neuerAusflug();
    _phase = RucksackPhase.spielen;
    notifyListeners();
  }

  /// Legt einen neuen Ausflug mit Tisch an: zufälliger Ausflug, davon
  /// zufällig so viele nötige Sachen wie die Stufe verlangt, dazu
  /// zufällig so viele andere aus dem Rest des Vorrats – gemischt.
  void _neuerAusflug() {
    _ausflug = Ausfluege.alle[_random.nextInt(Ausfluege.alle.length)];
    final noetige = [
      for (final gegenstand in RucksackVorrat.alle)
        if (_ausflug.braucht.contains(gegenstand.id)) gegenstand,
    ]..shuffle(_random);
    final rest = [
      for (final gegenstand in RucksackVorrat.alle)
        if (!_ausflug.braucht.contains(gegenstand.id)) gegenstand,
    ]..shuffle(_random);
    _benoetigt = {for (final g in noetige.take(werte.benoetigt)) g.id};
    _tisch = [...noetige.take(werte.benoetigt), ...rest.take(werte.ueberfluessig)]
      ..shuffle(_random);
    _eingepackt = [];
    _fehler = 0;
    _sterne = 0;
  }
}
