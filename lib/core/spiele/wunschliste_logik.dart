/// Zustand und Regeln der Wunschliste (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP3; Entwurf Abschnitt 3 „WunschlisteZustand“ und Abschnitt 4
/// „Wunschliste“).
///
/// Reine Logik ohne UI: Auf der Liste liegen [WunschlisteWerte.anzahl] Wünsche
/// mit Bild und Preis in **ungeordneter** Reihenfolge. Das Kind legt sie in
/// die Rangleiste – erst der billigste, dann immer teurer ([legen]): Passt
/// der Wunsch an die nächste Stelle, rastet er ein; sonst springt er zurück
/// ([WunschErgebnis.falsch], die Oberfläche wackelt), und der Fehlversuch
/// zählt für die Sterne. Sind alle Wünsche in der Reihe, wählt das Kind eines
/// als Sparziel ([waehlen]) und sieht, wie viele Tage es dafür sparen muss
/// ([tageBisZiel] – [WunschlisteWerte.tageBis]). Damit ist der Ort geschafft;
/// Sterne nach der Regel des Spielstands (`GameState.sterneFuerFehler`) über
/// die Zahl der Fehlversuche: keine → 3, ein bis zwei → 2, sonst 1.
///
/// Die Wünsche – welche Bilder zu welchen Preisen gehören und in welcher
/// Reihenfolge sie auf dem Tisch liegen – kommen ausschließlich aus dem
/// injizierten [Random] (im Test mit festem Seed, in der App ohne); die Preise
/// sind ganze Euro aus dem Preisbereich der Stufe, alle verschieden.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../state/game_state.dart';
import 'welt2_schwierigkeit.dart';

/// Abschnitt der Wunschliste.
enum WunschlistePhase {
  /// Kosmo erklärt, das Kind startet mit „Los!“.
  intro,

  /// Die Wünsche liegen ungeordnet auf dem Tisch; das Kind sortiert.
  sortieren,

  /// Alle Wünsche stehen in der Reihe; das Kind tippt sein Sparziel an.
  waehlen,

  /// Das Sparziel steht, die Tage sind gezeigt – Feier.
  geschafft,
}

/// Ergebnis eines Legungs-Versuchs.
enum WunschErgebnis {
  /// Der Wunsch hat an der nächsten Stelle eingerastet.
  ok,

  /// Der Wunsch ist nicht der billigste der übrigen – er springt zurück.
  falsch,

  /// In dieser Phase wird nichts mehr gelegt.
  geschlossen,
}

/// Ergebnis der Wahl des Sparziels.
enum WahlErgebnis {
  /// Der Wunsch ist jetzt das Sparziel.
  ok,

  /// In dieser Phase wird nichts gewählt.
  geschlossen,
}

/// Die Bilder der Wünsche (`assets/images/<bild>.png`, tools/gen_welt2_bilder.
/// dart bzw. die Waren-Bilder des Einkaufsladens) – die Reihenfolge ist die
/// des Vorrats, aus dem der Zufall zieht.
const List<String> wunschBilder = ['ball', 'buch', 'eis', 'ballon', 'teddy'];

/// Ein Wunsch auf der Liste: ein Bild und sein Preis.
class Wunsch {
  const Wunsch({required this.bild, required this.cent});

  /// Bild-Datei des Wunschs (Name unter `assets/images/`, ohne Endung);
  /// zugleich die stabile ID (Schlüssel der Karte, `wunschliste_karte_<bild>`).
  final String bild;

  /// Preis in Cent (ganze Euro).
  final int cent;

  /// Pfad der Bild-Datei im Asset-Bündel.
  String get asset => 'assets/images/$bild.png';

  @override
  bool operator ==(Object other) =>
      other is Wunsch && other.bild == bild && other.cent == cent;

  @override
  int get hashCode => Object.hash(bild, cent);

  @override
  String toString() => 'Wunsch($bild, $cent ct)';
}

/// Zustand der Wunschliste einer Sitzung (flüchtig, nichts davon wird
/// gespeichert – nur das Ergebnis geht über den Spielstand).
class WunschlisteZustand extends ChangeNotifier {
  WunschlisteZustand({required this.werte, Random? random})
    : assert(
        werte.preisSchritte.length >= werte.anzahl,
        'Der Preisbereich muss genug verschiedene Preise für alle Wünsche '
        'haben: $werte',
      ),
      assert(
        wunschBilder.length >= werte.anzahl,
        'Es braucht mindestens so viele Bilder wie Wünsche: $werte',
      ),
      _random = random ?? Random() {
    _neueListe();
  }

  /// Die Werte der Altersstufe (Anzahl, Preisbereich, Taschengeld je Tag).
  final WunschlisteWerte werte;

  /// Quelle der Preise, Bilder und der Tisch-Reihenfolge.
  final Random _random;

  WunschlistePhase _phase = WunschlistePhase.intro;

  /// Die Wünsche, wie sie auf dem Tisch liegen (ungeordnet); gelegte
  /// verschwinden hier nicht – [gelegt] sagt, welche schon in der Reihe
  /// stehen, die Oberfläche lässt ihre Plätze leer.
  List<Wunsch> _tisch = const [];

  /// Die Wünsche in richtiger Reihenfolge (billigster zuerst), wie das Kind
  /// sie gelegt hat.
  List<Wunsch> _reihe = const [];

  /// Fehlversuche dieser Sitzung (zu teurer Wunsch an die nächste Stelle).
  int _fehler = 0;

  /// Der zuletzt abgelehnte Wunsch (springt zurück – die Oberfläche wackelt).
  Wunsch? _abgelehnt;

  /// Das gewählte Sparziel (nur in der Geschafft-Phase gesetzt).
  Wunsch? _sparziel;

  WunschlistePhase get phase => _phase;

  /// Die Wünsche auf dem Tisch in Liege-Reihenfolge.
  List<Wunsch> get tisch => List.unmodifiable(_tisch);

  /// Die richtig gelegten Wünsche – billigster zuerst.
  List<Wunsch> get reihe => List.unmodifiable(_reihe);

  /// Fehlversuche dieser Sitzung.
  int get fehler => _fehler;

  /// Der zuletzt abgelehnte Wunsch; `null`, seit die Sitzung neu begann oder
  /// ein Wunsch eingerastet ist.
  Wunsch? get abgelehnt => _abgelehnt;

  /// Das gewählte Sparziel; `null`, solange nicht gewählt.
  Wunsch? get sparziel => _sparziel;

  /// Tage bis zum Sparziel ([WunschlisteWerte.tageBis]); 0 ohne Sparziel.
  int get tageBisZiel => sparziel == null ? 0 : werte.tageBis(sparziel!.cent);

  /// Sterne des Durchlaufs (1–3 nach `geschafft`, sonst 0).
  int get sterne =>
      _phase == WunschlistePhase.geschafft
          ? GameState.sterneFuerFehler(_fehler)
          : 0;

  /// Die Wünsche, die noch auf dem Tisch liegen (nicht gelegt).
  List<Wunsch> get offene => [
    for (final w in _tisch)
      if (!_reihe.contains(w)) w,
  ];

  /// Der Wunsch, der an die nächste Stelle gehört: der billigste der
  /// offenen. `null`, wenn alle liegen.
  Wunsch? get naechsterErwartet {
    final offene = this.offene;
    if (offene.isEmpty) return null;
    return offene.reduce((a, b) => a.cent <= b.cent ? a : b);
  }

  /// Liegt [wunsch] schon richtig in der Reihe?
  bool gelegt(Wunsch wunsch) => _reihe.contains(wunsch);

  /// Ist [wunsch] der billigste der offenen – gehört also an die nächste
  /// Stelle?
  bool istErwartet(Wunsch wunsch) => wunsch == naechsterErwartet;

  /// Die richtige Reihenfolge aller Wünsche (billigster zuerst) – was das
  /// Kind am Ende vor sich hat.
  List<Wunsch> get loesung => [..._tisch]..sort((a, b) => a.cent - b.cent);

  /// Startet das Spiel: Die Wünsche sind da, das Kind darf legen.
  void start() {
    if (_phase != WunschlistePhase.intro) return;
    _phase = WunschlistePhase.sortieren;
    notifyListeners();
  }

  /// Das Kind legt [wunsch] an die nächste freie Stelle der Reihe. Ist es
  /// der billigste der offenen, rastet er ein; nach dem letzten wechselt das
  /// Spiel in die Wahl-Phase. Sonst springt er zurück: Der Fehlversuch zählt,
  /// der Wunsch bleibt auf dem Tisch ([abgelehnt] meldet ihn der Oberfläche).
  WunschErgebnis legen(Wunsch wunsch) {
    if (_phase != WunschlistePhase.sortieren) return WunschErgebnis.geschlossen;
    if (!_tisch.contains(wunsch) || gelegt(wunsch)) {
      return WunschErgebnis.geschlossen;
    }
    if (!istErwartet(wunsch)) {
      _fehler++;
      _abgelehnt = wunsch;
      notifyListeners();
      return WunschErgebnis.falsch;
    }
    _reihe.add(wunsch);
    _abgelehnt = null;
    if (_reihe.length == _tisch.length) _phase = WunschlistePhase.waehlen;
    notifyListeners();
    return WunschErgebnis.ok;
  }

  /// Das Kind wählt [wunsch] als Sparziel: Die Tage bis zum Ziel stehen
  /// fest, der Ort ist geschafft.
  WahlErgebnis waehlen(Wunsch wunsch) {
    if (_phase != WunschlistePhase.waehlen) return WahlErgebnis.geschlossen;
    if (!_reihe.contains(wunsch)) return WahlErgebnis.geschlossen;
    _sparziel = wunsch;
    _phase = WunschlistePhase.geschafft;
    notifyListeners();
    return WahlErgebnis.ok;
  }

  /// „Nochmal“ nach der Feier: eine frische Liste mit neu gemischten Preisen,
  /// Bildern und Tisch-Reihenfolge; Fehlversuche, Reihe und Sparziel sind
  /// zurückgesetzt, Kosmo erklärt erneut (Intro). Vor dem Ende ändert ein
  /// Tipp nichts.
  void nochmal() {
    if (_phase != WunschlistePhase.geschafft) return;
    _neueListe();
    _phase = WunschlistePhase.intro;
    notifyListeners();
  }

  /// Baut eine neue Liste: [anzahl] verschiedene Preise aus dem Preisbereich,
  /// jedem ein Bild, alles in zufälliger Tisch-Reihenfolge.
  void _neueListe() {
    final preise = [...werte.preisSchritte]..shuffle(_random);
    final bilder = [...wunschBilder]..shuffle(_random);
    final wuensche = <Wunsch>[
      for (var i = 0; i < werte.anzahl; i++)
        Wunsch(bild: bilder[i], cent: preise[i]),
    ];
    // Ein zweites Mischen, damit die Tisch-Reihenfolge nicht mit der
    // Preis-Reihenfolge des ersten Mischens korreliert.
    wuensche.shuffle(_random);
    _tisch = wuensche;
    _reihe = [];
    _fehler = 0;
    _abgelehnt = null;
    _sparziel = null;
  }
}
