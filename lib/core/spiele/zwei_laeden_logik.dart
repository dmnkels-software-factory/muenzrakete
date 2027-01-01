/// Zustand und Regeln von „Zwei Läden“ (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP7; Entwurf Abschnitt 3 „VergleichZustand“ und Abschnitt 4
/// „Zwei Läden“).
///
/// Reine Logik ohne UI: Zwei Läden (ein roter und ein blauer) verkaufen
/// dieselbe [Ware] zu unterschiedlichen Preisen. Das Kind tippt den Laden an,
/// in dem es billiger ist ([waehlen]): Richtig → Kasse klingelt, ein Stern
/// ([ZweiLaedenErgebnis.richtig]), mit „Weiter“ ([weiter]) kommt der nächste
/// Vergleich; falsch → ein Fehlversuch ([ZweiLaedenErgebnis.falsch]), beide
/// Preise werden hervorgehoben und das Kind versucht es noch einmal. Nach dem
/// letzten Vergleich ist der Ort geschafft (Sterne nach der Regel des
/// Spielstands, `GameState.sterneFuerFehler`, über die Zahl der Fehlversuche).
///
/// Preise, Waren und die Seite des günstigeren Ladens kommen ausschließlich
/// aus dem injizierten [Random] (im Test mit festem Seed, in der App ohne).
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../state/game_state.dart';
import 'welt4_schwierigkeit.dart';

/// Abschnitt des Spiels.
enum ZweiLaedenPhase {
  /// Kosmo erklärt den Vergleich, das Kind startet mit „Los!“.
  intro,

  /// Das Kind vergleicht und tippt.
  spielen,

  /// Alle Vergleiche geschafft – Feier.
  geschafft,
}

/// Die beiden Läden – ein roter und ein blauer; der günstigere steht je
/// Vergleich zufällig links oder rechts.
enum Laden {
  /// Der rote Laden (steht links).
  rot('rot'),

  /// Der blaue Laden (steht rechts).
  blau('blau');

  const Laden(this.name);

  /// Name des Ladens (Schlüssel der Kachel `zweiLaeden_laden_<name>`, Bild
  /// `laden_<name>.png`).
  final String name;

  /// Pfad der Ladenfront-Grafik im Asset-Bündel.
  String get asset => 'assets/images/laden_$name.png';
}

/// Ergebnis eines Tippens auf einen Laden.
enum ZweiLaedenErgebnis {
  /// Der Laden ist der günstigere – Stern, „Weiter“.
  richtig,

  /// Der Laden ist teurer – Fehlversuch, noch einmal.

  falsch,

  /// In dieser Phase wird nichts mehr gewählt.
  geschlossen,
}

/// Ergebnis des Weiter-Knopfs.
enum ZweiLaedenWeiterErgebnis {
  /// Der nächste Vergleich steht.
  naechster,

  /// Es war der letzte Vergleich – der Ort ist geschafft.
  geschafft,

  /// In dieser Phase gibt es kein Weiter (Intro, ohne richtige Wahl, Feier).
  geschlossen,
}

/// Eine Ware, die in beiden Läden verkauft wird: ein Bild und ihr Name.
class Ware {
  const Ware({required this.id, required this.name, this.bild});

  /// Stabile ID (Schlüssel `zweiLaeden_ware_<id>`) – zugleich der Name der
  /// Bild-Datei, wenn [bild] nicht gesetzt ist.
  final String id;

  /// Kindgerechter Name (Semantik, Kosmo-Sätze).
  final String name;

  /// Name der Bild-Datei unter `assets/images/` ohne Endung; `null` → [id].
  final String? bild;

  /// Pfad der Bild-Datei im Asset-Bündel.
  String get asset => 'assets/images/${bild ?? id}.png';

  @override
  bool operator ==(Object other) =>
      other is Ware && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);

  @override
  String toString() => 'Ware($id)';
}

/// Der Vorrat aller Waren (die vorhandenen Bilder des Einkaufsladens, der
/// Wunschliste und des Brauchwas) – die Reihenfolge ist die des Vorrats, aus
/// dem der Zufall zieht.
abstract final class ZweiLaedenVorrat {
  ZweiLaedenVorrat._();

  static const Ware apfel = Ware(id: 'apfel', name: 'Apfel');
  static const Ware banane = Ware(id: 'banane', name: 'Banane');
  static const Ware brot = Ware(id: 'brot', name: 'Brot');
  static const Ware milch = Ware(id: 'milch', name: 'Milch');
  static const Ware kaese = Ware(id: 'kaese', name: 'Käse');
  static const Ware keks = Ware(id: 'keks', name: 'Keks');
  static const Ware eier = Ware(id: 'eier', name: 'Eier');
  static const Ware saft = Ware(id: 'saft', name: 'Saft');
  static const Ware tomate = Ware(id: 'tomate', name: 'Tomate');
  static const Ware bonbon = Ware(id: 'bonbon', name: 'Bonbon');
  static const Ware schokolade = Ware(id: 'schokolade', name: 'Schokolade');
  static const Ware eis = Ware(id: 'eis', name: 'Eis');
  static const Ware ball = Ware(id: 'ball', name: 'Ball');
  static const Ware ballon = Ware(id: 'ballon', name: 'Ballon');
  static const Ware teddy = Ware(id: 'teddy', name: 'Kuscheltier');
  static const Ware buch = Ware(id: 'buch', name: 'Buch');

  /// Alles, was in den Läden verkauft werden kann.
  static const List<Ware> alle = [
    apfel,
    banane,
    brot,
    milch,
    kaese,
    keks,
    eier,
    saft,
    tomate,
    bonbon,
    schokolade,
    eis,
    ball,
    ballon,
    teddy,
    buch,
  ];
}

/// Ein Vergleich: eine Ware in beiden Läden mit ihren Preisen. [rot] und
/// [blau] sind die Preise der Läden in Cent; [guenstig] ist der Laden mit
/// dem kleineren Preis.
class Vergleich {
  const Vergleich({
    required this.ware,
    required this.rot,
    required this.blau,
  }) : assert(rot != blau, 'Beide Läden verlangen denselben Preis: $rot');

  /// Die Ware dieses Vergleichs.
  final Ware ware;

  /// Preis im roten Laden (Cent).
  final int rot;

  /// Preis im blauen Laden (Cent).
  final int blau;

  /// Der günstigere Laden.
  Laden get guenstig => rot < blau ? Laden.rot : Laden.blau;

  /// Der Preis im Laden [laden] (Cent).
  int preis(Laden laden) => laden == Laden.rot ? rot : blau;

  /// Preisunterschied der beiden Läden (Cent, positiv).
  int get unterschied => (rot - blau).abs();

  @override
  String toString() => 'Vergleich(${ware.id}: rot $rot, blau $blau)';
}

/// Zustand von „Zwei Läden“ einer Sitzung (flüchtig, nichts davon wird
/// gespeichert – nur das Ergebnis geht über den Spielstand).
class ZweiLaedenZustand extends ChangeNotifier {
  ZweiLaedenZustand({required this.werte, Random? random})
    : assert(
        werte.minUnterschiedCent >= 1 && werte.minUnterschiedCent <= 100,
        'Unterschied zwischen 1 ct und 1 €: $werte',
      ),
      assert(
        werte.minCent >= werte.schrittCent,
        'Der kleinste Preis ist kein ganzer Schritt: $werte',
      ),
      assert(
        werte.maxCent - werte.minCent - werte.minUnterschiedCent >=
            werte.schrittCent,
        'Der Preisbereich hat Platz für mindestens zwei Unterschiede: $werte',
      ),
      _random = random ?? Random() {
    _neueVergleiche();
  }

  /// Die Werte der Altersstufe (Zahl der Vergleiche, Preisbereich,
  /// Mindest-Unterschied).
  final ZweiLaedenWerte werte;

  /// Quelle von Waren, Preisen, Unterschieden und Laden-Seiten.
  final Random _random;

  ZweiLaedenPhase _phase = ZweiLaedenPhase.intro;

  /// Die Vergleiche dieses Spiels in Reihenfolge.
  List<Vergleich> _vergleiche = const [];

  /// Fehlversuche je Vergleich (Index → Zahl), auch nach „Weiter“ erhalten.
  List<int> _fehlerJeVergleich = const [];

  /// Nummer des laufenden Vergleichs (0-basiert); nach dem letzten richtigen
  /// Tipp bleibt er der letzte bis „Weiter“.
  int _index = 0;

  /// Wurde der laufende Vergleich schon richtig gelöst?
  bool _geloest = false;

  /// Die letzte Wahl im laufenden Vergleich (für die Rückmeldung der
  /// Oberfläche); `null`, solange nicht gewählt.
  Laden? _letzteWahl;

  int _fehler = 0;
  int _sterne = 0;

  ZweiLaedenPhase get phase => _phase;

  /// Die Vergleiche dieses Spiels in Reihenfolge (unveränderlich).
  List<Vergleich> get vergleiche => List.unmodifiable(_vergleiche);

  /// Nummer des laufenden Vergleichs (0-basiert).
  int get index => _index;

  /// Der laufende Vergleich.
  Vergleich get vergleich => _vergleiche[_index];

  /// Ist der laufende Vergleich schon richtig gelöst („Weiter“ / „Fertig!“)?
  bool get geloest => _geloest;

  /// Die letzte Wahl im laufenden Vergleich; `null`, solange nicht gewählt
  /// und nach „Weiter“.
  Laden? get letzteWahl => _letzteWahl;

  /// Fehlversuche im laufenden Vergleich (für das Hervorheben der Preise).
  int get fehlerImVergleich => _fehlerJeVergleich[_index];

  /// Fehlversuche dieses Spiels.
  int get fehler => _fehler;

  /// Sterne des Durchlaufs (1–3 nach `geschafft`, sonst 0).
  int get sterne => _sterne;

  /// Ist der laufende Vergleich der letzte?
  bool get letzter => _index >= _vergleiche.length - 1;

  /// Zahl der richtigen Vergleiche (für die Fortschritts-Anzeige): gelöste
  /// vor dem laufenden plus der laufende, wenn er gelöst ist.
  int get geloeste => _index + (_geloest ? 1 : 0);

  /// Ist der Vergleich an [i] schon gelöst (inklusive des laufenden)?
  bool istGeloest(int i) => i < _index || (i == _index && _geloest);

  /// Startet das Spiel: Die Läden lassen sich antippen.
  void start() {
    if (_phase != ZweiLaedenPhase.intro) return;
    _phase = ZweiLaedenPhase.spielen;
    notifyListeners();
  }

  /// Das Kind tippt den Laden [laden] an: Ist er der günstigere, ist der
  /// Vergleich gelöst (Stern); sonst zählt ein Fehlversuch und das Kind
  /// versucht noch einmal. Ein weiterer Tipp nach der Lösung ändert nichts.
  ZweiLaedenErgebnis waehlen(Laden laden) {
    if (_phase != ZweiLaedenPhase.spielen || _geloest) {
      return ZweiLaedenErgebnis.geschlossen;
    }
    _letzteWahl = laden;
    if (laden != vergleich.guenstig) {
      _fehler++;
      _fehlerJeVergleich[_index]++;
      notifyListeners();
      return ZweiLaedenErgebnis.falsch;
    }
    _geloest = true;
    notifyListeners();
    return ZweiLaedenErgebnis.richtig;
  }

  /// „Weiter“ nach einem richtigen Vergleich: der nächste Vergleich steht
  /// (gleiche Phase, frische Läden); nach dem letzten ist der Ort geschafft
  /// (Sterne über die Fehlversuche). Ohne richtige Wahl, im Intro und in der
  /// Feier ändert ein Tipp nichts.
  ZweiLaedenWeiterErgebnis weiter() {
    if (_phase != ZweiLaedenPhase.spielen || !_geloest) {
      return ZweiLaedenWeiterErgebnis.geschlossen;
    }
    if (letzter) {
      _phase = ZweiLaedenPhase.geschafft;
      _sterne = GameState.sterneFuerFehler(_fehler);
      notifyListeners();
      return ZweiLaedenWeiterErgebnis.geschafft;
    }
    _index++;
    _geloest = false;
    _letzteWahl = null;
    notifyListeners();
    return ZweiLaedenWeiterErgebnis.naechster;
  }

  /// „Nochmal“ – aus der Feier: ein neues Spiel mit frischen Vergleichen,
  /// gleich im Spiel (das Kind kennt die Regel); Fehlversuche und Sterne
  /// stehen wieder am Anfang. Im Intro und im laufenden Spiel ändert ein
  /// Tipp nichts.
  void nochmal() {
    if (_phase != ZweiLaedenPhase.geschafft) return;
    _neueVergleiche();
    _phase = ZweiLaedenPhase.spielen;
    notifyListeners();
  }

  /// Legt die Vergleiche an: je Vergleich eine andere Ware – der Vorrat wird
  /// gemischt und ohne Zurücklegen gezogen, damit das Kind die Fächer der
  /// Waren-Reihe paarweise ohne Lesen unterscheidet (ein Spiel braucht höchstens
  /// so viele Vergleiche, wie der Vorrat Waren hat) –, ein günstiger Preis im
  /// Schritt der Stufe zwischen [ZweiLaedenWerte.minCent] und einer zufälligen
  /// Spanne unter [ZweiLaedenWerte.maxCent], dazu ein Unterschied von
  /// mindestens [ZweiLaedenWerte.minUnterschiedCent] – und die Seite des
  /// günstigeren Ladens zufällig.
  void _neueVergleiche() {
    assert(
      werte.vergleiche <= ZweiLaedenVorrat.alle.length,
      'Mehr Vergleiche als Waren im Vorrat: ${werte.vergleiche} > '
      '${ZweiLaedenVorrat.alle.length}',
    );
    final vorrat = List<Ware>.of(ZweiLaedenVorrat.alle)..shuffle(_random);
    final liste = <Vergleich>[];
    for (var i = 0; i < werte.vergleiche; i++) {
      final ware = vorrat[i];
      // Günstiger Preis: mindestens minCent, höchstens maxCent - Unterschied.
      // Der Unterschied: minUnterschied plus 0..x weitere Schritte, so dass
      // der teure Preis höchstens maxCent ist.
      final schritt = werte.schrittCent;
      final maxUnterschiedSchritte =
          (werte.maxUnterschiedCent ~/ schritt) + 1;
      final unterschied =
          werte.minUnterschiedCent + _random.nextInt(maxUnterschiedSchritte) * schritt;
      final guenstigRaum = werte.maxCent - unterschied - werte.minCent;
      final guenstig =
          werte.minCent + _random.nextInt(guenstigRaum ~/ schritt + 1) * schritt;
      final guenstigLinks = _random.nextBool();
      liste.add(
        guenstigLinks
            ? Vergleich(ware: ware, rot: guenstig, blau: guenstig + unterschied)
            : Vergleich(ware: ware, rot: guenstig + unterschied, blau: guenstig),
      );
    }
    _vergleiche = liste;
    _fehlerJeVergleich = List.filled(liste.length, 0);
    _index = 0;
    _geloest = false;
    _letzteWahl = null;
    _fehler = 0;
    _sterne = 0;
  }
}
