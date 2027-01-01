/// Zustand und Regeln von „Große oder kleine Packung“ (Issue „Sechs neue
/// Welten mit 18 Minispielen“, AP8; Entwurf Abschnitt 3 „VergleichZustand“
/// und Abschnitt 4 „Große oder kleine Packung“).
///
/// Reine Logik ohne UI: Zwei Packungen derselben [Ware] – eine große mit
/// mehr Stücken und eine kleine mit weniger – stehen nebeneinander. Gezeigt
/// werden die Stückzahl (als Stück-Symbole), der Gesamtpreis und der Preis
/// **je Stück** (jeweils als Münz-Reihe); das Kind rechnet nicht, es
/// vergleicht die Stückpreis-Reihen und tippt die Packung an, in der ein
/// Stück weniger kostet ([waehlen]). Richtig → ein Stern
/// ([PackungErgebnis.richtig]), mit „Weiter“ ([weiter]) kommt der nächste
/// Vergleich; falsch → ein Fehlversuch ([PackungErgebnis.falsch]), beide
/// Stückpreise werden hervorgehoben und das Kind versucht es noch einmal.
/// Nach dem letzten Vergleich ist der Ort geschafft (Sterne nach der Regel
/// des Spielstands, `GameState.sterneFuerFehler`, über die Zahl der
/// Fehlversuche).
///
/// Ware, Stückzahlen, Stückpreise und die Seite der günstigeren Packung
/// kommen ausschließlich aus dem injizierten [Random] (im Test mit festem
/// Seed, in der App ohne).
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../state/game_state.dart';
import 'welt4_schwierigkeit.dart';
import 'zwei_laeden_logik.dart' show Ware;

/// Abschnitt des Spiels.
enum PackungPhase {
  /// Kosmo erklärt den Vergleich, das Kind startet mit „Los!“.
  intro,

  /// Das Kind vergleicht und tippt.
  spielen,

  /// Alle Vergleiche geschafft – Feier.
  geschafft,
}

/// Die beiden Packungen – eine große (links) und eine kleine (rechts); welche
/// davon der Preis je Stück günstiger macht, zieht der Zufall.
enum Packung {
  /// Die große Packung (steht links, mehr Stücke).
  gross('gross'),

  /// Die kleine Packung (steht rechts, weniger Stücke).
  klein('klein');

  const Packung(this.name);

  /// Name der Packung (Schlüssel der Kachel `packung_wahl_<name>`, Bild
  /// `packung_<name>.png`).
  final String name;

  /// Pfad der Packungs-Grafik im Asset-Bündel (tools/gen_welt4_bilder.dart).
  String get asset => 'assets/images/packung_$name.png';
}

/// Ergebnis eines Tippens auf eine Packung.
enum PackungErgebnis {
  /// Die Packung hat den günstigeren Stückpreis – Stern, „Weiter“.
  richtig,

  /// Die Packung ist je Stück teurer – Fehlversuch, noch einmal.
  falsch,

  /// In dieser Phase wird nichts mehr gewählt.
  geschlossen,
}

/// Ergebnis des Weiter-Knopfs.
enum PackungWeiterErgebnis {
  /// Der nächste Vergleich steht.
  naechster,

  /// Es war der letzte Vergleich – der Ort ist geschafft.
  geschafft,

  /// In dieser Phase gibt es kein Weiter (Intro, ohne richtige Wahl, Feier).
  geschlossen,
}

/// Ein Vergleich: eine Ware in zwei Packungen. [stueckeGross] und
/// [stueckeKlein] sind die Stückzahlen, [stueckpreisGross] und
/// [stueckpreisKlein] die Preise je Stück in Cent; der Gesamtpreis einer
/// Packung ist Stückzahl × Stückpreis, [guenstig] die Packung mit dem
/// kleineren Stückpreis.
class PackungVergleich {
  const PackungVergleich({
    required this.ware,
    required this.stueckeGross,
    required this.stueckeKlein,
    required this.stueckpreisGross,
    required this.stueckpreisKlein,
  }) : assert(stueckeGross > stueckeKlein, 'Die große Packung hat nicht mehr Stücke: $stueckeGross vs. $stueckeKlein'),
       assert(
         stueckpreisGross != stueckpreisKlein,
         'Beide Packungen kosten je Stück dasselbe: $stueckpreisGross',
       );

  /// Die Ware dieses Vergleichs (Bild der Stück-Symbole und des Fachs).
  final Ware ware;

  /// Stückzahl der großen Packung.
  final int stueckeGross;

  /// Stückzahl der kleinen Packung.
  final int stueckeKlein;

  /// Preis je Stück in der großen Packung (Cent).
  final int stueckpreisGross;

  /// Preis je Stück in der kleinen Packung (Cent).
  final int stueckpreisKlein;

  /// Stückzahl der Packung [packung].
  int stuecke(Packung packung) =>
      packung == Packung.gross ? stueckeGross : stueckeKlein;

  /// Preis je Stück in der Packung [packung] (Cent).
  int stueckpreis(Packung packung) =>
      packung == Packung.gross ? stueckpreisGross : stueckpreisKlein;

  /// Gesamtpreis der Packung [packung] (Cent): Stückzahl × Stückpreis.
  int preis(Packung packung) => stuecke(packung) * stueckpreis(packung);

  /// Die Packung mit dem günstigeren Preis je Stück.
  Packung get guenstig =>
      stueckpreisGross < stueckpreisKlein ? Packung.gross : Packung.klein;

  /// Unterschied der Stückpreise (Cent, positiv).
  int get unterschied => (stueckpreisGross - stueckpreisKlein).abs();

  @override
  String toString() =>
      'PackungVergleich(${ware.id}: groß $stueckeGross × $stueckpreisGross, '
      'klein $stueckeKlein × $stueckpreisKlein)';
}

/// Der Vorrat aller Waren, die es in Packungen geben kann (die vorhandenen
/// Bilder) – die Reihenfolge ist die des Vorrats, aus dem der Zufall zieht.
abstract final class PackungVorrat {
  PackungVorrat._();

  static const Ware keks = Ware(id: 'keks', name: 'Kekse');
  static const Ware apfel = Ware(id: 'apfel', name: 'Äpfel');
  static const Ware bonbon = Ware(id: 'bonbon', name: 'Bonbons');
  static const Ware tomate = Ware(id: 'tomate', name: 'Tomaten');
  static const Ware banane = Ware(id: 'banane', name: 'Bananen');
  static const Ware saft = Ware(id: 'saft', name: 'Saft');
  static const Ware milch = Ware(id: 'milch', name: 'Milch');
  static const Ware brot = Ware(id: 'brot', name: 'Brot');
  static const Ware schokolade = Ware(id: 'schokolade', name: 'Schokolade');

  /// Alles, was in Packungen verkauft werden kann.
  static const List<Ware> alle = [
    keks,
    apfel,
    bonbon,
    tomate,
    banane,
    saft,
    milch,
    brot,
    schokolade,
  ];
}

/// Zustand von „Große oder kleine Packung“ einer Sitzung (flüchtig, nichts
/// davon wird gespeichert – nur das Ergebnis geht über den Spielstand).
class PackungZustand extends ChangeNotifier {
  PackungZustand({required this.werte, Random? random})
    : assert(
        werte.minStueckCent >= 1 && werte.minStueckCent % PackungWerte.schrittCent == 0,
        'Der kleinste Stückpreis liegt im Schritt: $werte',
      ),
      assert(
        werte.maxStueckCent - werte.minStueckCent >= werte.minUnterschiedCent,
        'Der Stückpreis-Bereich hat Platz für einen Unterschied: $werte',
      ),
      assert(werte.stueckePaare.isNotEmpty, 'Keine Stückzahl-Paare: $werte'),
      _random = random ?? Random() {
    _neueVergleiche();
  }

  /// Die Werte der Altersstufe (Zahl der Vergleiche, Preisbereiche,
  /// Stückzahl-Paare).
  final PackungWerte werte;

  /// Quelle von Waren, Stückzahlen, Stückpreisen und der günstigen Seite.
  final Random _random;

  PackungPhase _phase = PackungPhase.intro;

  /// Die Vergleiche dieses Spiels in Reihenfolge.
  List<PackungVergleich> _vergleiche = const [];

  /// Fehlversuche je Vergleich (Index → Zahl), auch nach „Weiter“ erhalten.
  List<int> _fehlerJeVergleich = const [];

  /// Nummer des laufenden Vergleichs (0-basiert); nach dem letzten richtigen
  /// Tipp bleibt er der letzte bis „Weiter“.
  int _index = 0;

  /// Wurde der laufende Vergleich schon richtig gelöst?
  bool _geloest = false;

  /// Die letzte Wahl im laufenden Vergleich (für die Rückmeldung der
  /// Oberfläche); `null`, solange nicht gewählt.
  Packung? _letzteWahl;

  int _fehler = 0;
  int _sterne = 0;

  PackungPhase get phase => _phase;

  /// Die Vergleiche dieses Spiels in Reihenfolge (unveränderlich).
  List<PackungVergleich> get vergleiche => List.unmodifiable(_vergleiche);

  /// Nummer des laufenden Vergleichs (0-basiert).
  int get index => _index;

  /// Der laufende Vergleich.
  PackungVergleich get vergleich => _vergleiche[_index];

  /// Ist der laufende Vergleich schon richtig gelöst („Weiter“ / „Fertig!“)?
  bool get geloest => _geloest;

  /// Die letzte Wahl im laufenden Vergleich; `null`, solange nicht gewählt
  /// und nach „Weiter“.
  Packung? get letzteWahl => _letzteWahl;

  /// Fehlversuche im laufenden Vergleich (für das Hervorheben der Stückpreise).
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

  /// Startet das Spiel: Die Packungen lassen sich antippen.
  void start() {
    if (_phase != PackungPhase.intro) return;
    _phase = PackungPhase.spielen;
    notifyListeners();
  }

  /// Das Kind tippt die Packung [packung] an: Ist ihr Stückpreis der
  /// günstigere, ist der Vergleich gelöst (Stern); sonst zählt ein
  /// Fehlversuch und das Kind versucht noch einmal. Ein weiterer Tipp nach
  /// der Lösung ändert nichts.
  PackungErgebnis waehlen(Packung packung) {
    if (_phase != PackungPhase.spielen || _geloest) {
      return PackungErgebnis.geschlossen;
    }
    _letzteWahl = packung;
    if (packung != vergleich.guenstig) {
      _fehler++;
      _fehlerJeVergleich[_index]++;
      notifyListeners();
      return PackungErgebnis.falsch;
    }
    _geloest = true;
    notifyListeners();
    return PackungErgebnis.richtig;
  }

  /// „Weiter“ nach einem richtigen Vergleich: der nächste Vergleich steht
  /// (gleiche Phase, frische Packungen); nach dem letzten ist der Ort
  /// geschafft (Sterne über die Fehlversuche). Ohne richtige Wahl, im Intro
  /// und in der Feier ändert ein Tipp nichts.
  PackungWeiterErgebnis weiter() {
    if (_phase != PackungPhase.spielen || !_geloest) {
      return PackungWeiterErgebnis.geschlossen;
    }
    if (letzter) {
      _phase = PackungPhase.geschafft;
      _sterne = GameState.sterneFuerFehler(_fehler);
      notifyListeners();
      return PackungWeiterErgebnis.geschafft;
    }
    _index++;
    _geloest = false;
    _letzteWahl = null;
    notifyListeners();
    return PackungWeiterErgebnis.naechster;
  }

  /// „Nochmal“ – aus der Feier: ein neues Spiel mit frischen Vergleichen,
  /// gleich im Spiel (das Kind kennt die Regel); Fehlversuche und Sterne
  /// stehen wieder am Anfang. Im Intro und im laufenden Spiel ändert ein
  /// Tipp nichts.
  void nochmal() {
    if (_phase != PackungPhase.geschafft) return;
    _neueVergleiche();
    _phase = PackungPhase.spielen;
    notifyListeners();
  }

  /// Alle Gültigen Stückzahl-/Stückpreis-Kombinationen der Stufe, bei denen
  /// die große ([grosseGuenstig]) oder die kleine Packung den günstigeren
  /// Stückpreis hat: Stückpreise im Schritt zwischen Mindest- und
  /// Höchstwert, Unterschied mindestens [PackungWerte.minUnterschiedCent],
  /// kein Gesamtpreis über [PackungWerte.maxCent].
  ///
  /// Als reine Funktion öffentlich, damit der Unit-Test die Ausgewogenheit
  /// der Stufen prüfen kann (jede Seite hat Kandidaten – sonst könnte der
  /// Zufall nie beide Seiten ziehen).
  static List<({int stueckeGross, int stueckeKlein, int preisGross, int preisKlein})>
  kandidaten(PackungWerte werte, {required bool grosseGuenstig}) {
    final liste = <({int stueckeGross, int stueckeKlein, int preisGross, int preisKlein})>[];
    const schritt = PackungWerte.schrittCent;
    for (final (stueckeGross, stueckeKlein) in werte.stueckePaare) {
      for (var billig = werte.minStueckCent;
          billig + werte.minUnterschiedCent <= werte.maxStueckCent;
          billig += schritt) {
        for (var teuer = billig + werte.minUnterschiedCent;
            teuer <= werte.maxStueckCent;
            teuer += schritt) {
          final preisGross = grosseGuenstig ? billig : teuer;
          final preisKlein = grosseGuenstig ? teuer : billig;
          if (stueckeGross * preisGross > werte.maxCent) continue;
          if (stueckeKlein * preisKlein > werte.maxCent) continue;
          liste.add((
            stueckeGross: stueckeGross,
            stueckeKlein: stueckeKlein,
            preisGross: preisGross,
            preisKlein: preisKlein,
          ));
        }
      }
    }
    return liste;
  }

  /// Legt die Vergleiche an: je Vergleich eine andere Ware – der Vorrat wird
  /// gemischt und ohne Zurücklegen gezogen, damit das Kind die Fächer der
  /// Waren-Reihe paarweise ohne Lesen unterscheidet (ein Spiel braucht
  /// höchstens so viele Vergleiche, wie der Vorrat Waren hat) –, dazu aus
  /// [kandidaten] eine zufällige Kombination; welche Packung den günstigeren
  /// Stückpreis hat, entscheidet der Zufall zu gleichen Teilen.
  void _neueVergleiche() {
    assert(
      werte.vergleiche <= PackungVorrat.alle.length,
      'Mehr Vergleiche als Waren im Vorrat: ${werte.vergleiche} > '
      '${PackungVorrat.alle.length}',
    );
    final vorrat = List<Ware>.of(PackungVorrat.alle)..shuffle(_random);
    final liste = <PackungVergleich>[];
    for (var i = 0; i < werte.vergleiche; i++) {
      final grosseGuenstig = _random.nextBool();
      final moeglichkeiten = kandidaten(werte, grosseGuenstig: grosseGuenstig);
      assert(
        moeglichkeiten.isNotEmpty,
        'Keine Stückpreis-Kombination für $werte '
        '(große Packung ${grosseGuenstig ? 'günstig' : 'teuer'})',
      );
      final wahl = moeglichkeiten[_random.nextInt(moeglichkeiten.length)];
      liste.add(
        PackungVergleich(
          ware: vorrat[i],
          stueckeGross: wahl.stueckeGross,
          stueckeKlein: wahl.stueckeKlein,
          stueckpreisGross: wahl.preisGross,
          stueckpreisKlein: wahl.preisKlein,
        ),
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
