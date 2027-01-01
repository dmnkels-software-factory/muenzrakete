/// Zustand und Regeln von „Angebots-Detektiv“ (Issue „Sechs neue Welten mit
/// 18 Minispielen“, AP9; Entwurf Abschnitt 3 „VergleichZustand“ und
/// Abschnitt 4 „Angebots-Detektiv“).
///
/// Reine Logik ohne UI: Ein Sonderangebot – ein rotes Prozent-Schild mit
/// einem Angebotspreis – steht neben dem normalen Preis derselben [Ware].
/// Gezeigt werden beide Preise als Münz-Reihen; das Kind rechnet nicht, es
/// vergleicht die Reihen und urteilt: „Wirklich billiger!“
/// ([DetektivWahl.billiger]) oder „Schwindel!“ ([DetektivWahl.schwindel]).
/// Richtig → ein Stern ([AngebotsDetektivErgebnis.richtig]), mit „Weiter“
/// ([weiter]) kommt der nächste Fall; falsch → ein Fehlversuch
/// ([AngebotsDetektivErgebnis.falsch]), beide Preise werden hervorgehoben
/// (Aufklärung per Münzvergleich) und das Kind versucht es noch einmal.
/// Nach dem letzten Fall ist der Ort geschafft (Sterne nach der Regel des
/// Spielstands, `GameState.sterneFuerFehler`, über die Zahl der
/// Fehlversuche).
///
/// Ware, Preise und die Art des Angebots ([AngebotArt]: wirklich billiger,
/// gleich teuer oder sogar teurer) kommen ausschließlich aus dem injizierten
/// [Random] (im Test mit festem Seed, in der App ohne) – je Spiel gibt es
/// mindestens ein echtes Angebot und mindestens einen Schwindel, damit das
/// Kind beide Seiten des Detektivs erlebt.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../state/game_state.dart';
import 'packung_logik.dart' show PackungVorrat;
import 'welt4_schwierigkeit.dart';
import 'zwei_laeden_logik.dart' show Ware;

/// Abschnitt des Spiels.
enum AngebotsDetektivPhase {
  /// Kosmo erklärt den Fall, das Kind startet mit „Los!“.
  intro,

  /// Das Kind vergleicht und urteilt.
  spielen,

  /// Alle Fälle geschafft – Feier.
  geschafft,
}

/// Die Art eines Angebots: Nur [billiger] ist wirklich billiger; [gleich] und
/// [teurer] sind Schwindel – das Prozent-Schild verspricht etwas, das die
/// Münzen nicht halten.
enum AngebotArt {
  /// Wirklich billiger: Der Angebotspreis liegt unter dem Normalpreis.
  billiger('billiger'),

  /// Schwindel: Der Angebotspreis ist genauso hoch wie der Normalpreis.
  gleich('gleich'),

  /// Schwindel: Der Angebotspreis ist höher als der Normalpreis.
  teurer('teurer');

  const AngebotArt(this.name);

  /// Name der Art (für Tests und Diagnose).
  final String name;

  /// Ist das Angebot wirklich billiger?
  bool get wirklichBilliger => this == AngebotArt.billiger;

  /// Ist das Angebot ein Schwindel?
  bool get schwindel => !wirklichBilliger;
}

/// Der Urteilsspruch des Kindes über ein Angebot.
enum DetektivWahl {
  /// „Wirklich billiger!“ – die Lupe.
  billiger('billig'),

  /// „Schwindel!“ – das X.
  schwindel('schwindel');

  const DetektivWahl(this.name);

  /// Kürzel des Schlüssels (`detektiv_wahl_<name>`, Bild
  /// `detektiv_<name>.png`).
  final String name;
}

/// Ergebnis eines Urteils.
enum AngebotsDetektivErgebnis {
  /// Das Urteil stimmt – Stern, „Weiter“.
  richtig,

  /// Das Urteil stimmt nicht – Fehlversuch, noch einmal.
  falsch,

  /// In dieser Phase wird nichts mehr urteilt.
  geschlossen,
}

/// Ergebnis des Weiter-Knopfs.
enum AngebotsDetektivWeiterErgebnis {
  /// Der nächste Fall steht.
  naechster,

  /// Es war der letzte Fall – der Ort ist geschafft.
  geschafft,

  /// In dieser Phase gibt es kein Weiter (Intro, ohne richtiges Urteil,
  /// Feier).
  geschlossen,
}

/// Ein Fall: eine Ware mit ihrem normalen Preis und dem Preis hinter dem
/// Prozent-Schild (beide in Cent). [art] sagt, ob das Angebot wirklich
/// billiger ist.
class AngebotsFall {
  const AngebotsFall({
    required this.ware,
    required this.normalpreis,
    required this.angebotspreis,
  }) : assert(normalpreis > 0, 'Der Normalpreis liegt über null: $normalpreis'),
       assert(angebotspreis > 0, 'Der Angebotspreis liegt über null: $angebotspreis');

  /// Die Ware dieses Falls (Bild im Fach und auf der Normalpreis-Karte).
  final Ware ware;

  /// Der normale Preis der Ware (Cent) – auf der Glas-Karte.
  final int normalpreis;

  /// Der Preis hinter dem Prozent-Schild (Cent).
  final int angebotspreis;

  /// Die Art des Angebots.
  AngebotArt get art => angebotspreis < normalpreis
      ? AngebotArt.billiger
      : angebotspreis == normalpreis
      ? AngebotArt.gleich
      : AngebotArt.teurer;

  /// Ist das Angebot wirklich billiger?
  bool get wirklichBilliger => art.wirklichBilliger;

  /// Ist das Angebot ein Schwindel?
  bool get schwindel => art.schwindel;

  /// Unterschied der beiden Preise (Cent, positiv).
  int get unterschied => (normalpreis - angebotspreis).abs();

  @override
  String toString() =>
      'AngebotsFall(${ware.id}: normal $normalpreis, Angebot $angebotspreis, '
      '${art.name})';
}

/// Zustand von „Angebots-Detektiv“ einer Sitzung (flüchtig, nichts davon
/// wird gespeichert – nur das Ergebnis geht über den Spielstand).
class AngebotsDetektivZustand extends ChangeNotifier {
  AngebotsDetektivZustand({required this.werte, Random? random})
    : assert(
        werte.minUnterschiedCent >= 1 && werte.minUnterschiedCent % 50 == 0,
        'Der kleinste Unterschied liegt im Schritt: $werte',
      ),
      assert(
        werte.maxCent - werte.minCent >= werte.minUnterschiedCent,
        'Der Preisbereich hat Platz für einen Unterschied: $werte',
      ),
      assert(
        werte.faelle >= 2,
        'Ein Spiel braucht mindestens zwei Fälle – ein echtes Angebot und '
        'einen Schwindel: $werte',
      ),
      assert(
        werte.faelle <= PackungVorrat.alle.length,
        'Mehr Fälle als Waren im Vorrat: ${werte.faelle} > '
        '${PackungVorrat.alle.length}',
      ),
      _random = random ?? Random() {
    _neueFaelle();
  }

  /// Die Werte der Altersstufe (Zahl der Fälle, Preisbereiche, Unterschied,
  /// Aufschlag).
  final AngebotsDetektivWerte werte;

  /// Quelle von Waren, Preisen und der Art der Angebote.
  final Random _random;

  AngebotsDetektivPhase _phase = AngebotsDetektivPhase.intro;

  /// Die Fälle dieses Spiels in Reihenfolge.
  List<AngebotsFall> _faelle = const [];

  /// Fehlversuche je Fall (Index → Zahl), auch nach „Weiter“ erhalten.
  List<int> _fehlerJeFall = const [];

  /// Nummer des laufenden Falls (0-basiert); nach dem letzten richtigen
  /// Urteil bleibt er der letzte bis „Weiter“.
  int _index = 0;

  /// Wurde der laufende Fall schon richtig gelöst?
  bool _geloest = false;

  /// Das letzte Urteil im laufenden Fall (für die Rückmeldung der
  /// Oberfläche); `null`, solange nicht geurteilt.
  DetektivWahl? _letzteWahl;

  int _fehler = 0;
  int _sterne = 0;

  AngebotsDetektivPhase get phase => _phase;

  /// Die Fälle dieses Spiels in Reihenfolge (unveränderlich).
  List<AngebotsFall> get faelle => List.unmodifiable(_faelle);

  /// Nummer des laufenden Falls (0-basiert).
  int get index => _index;

  /// Der laufende Fall.
  AngebotsFall get fall => _faelle[_index];

  /// Ist der laufende Fall schon richtig gelöst („Weiter“ / „Fertig!“)?
  bool get geloest => _geloest;

  /// Das letzte Urteil im laufenden Fall; `null`, solange nicht geurteilt
  /// und nach „Weiter“.
  DetektivWahl? get letzteWahl => _letzteWahl;

  /// Fehlversuche im laufenden Fall (für das Hervorheben der Preise).
  int get fehlerImFall => _fehlerJeFall[_index];

  /// Fehlversuche dieses Spiels.
  int get fehler => _fehler;

  /// Sterne des Durchlaufs (1–3 nach `geschafft`, sonst 0).
  int get sterne => _sterne;

  /// Ist der laufende Fall der letzte?
  bool get letzter => _index >= _faelle.length - 1;

  /// Das richtige Urteil für den laufenden Fall.
  DetektivWahl get richtigeWahl =>
      fall.wirklichBilliger ? DetektivWahl.billiger : DetektivWahl.schwindel;

  /// Zahl der gelösten Fälle (für die Fortschritts-Anzeige): gelöste vor dem
  /// laufenden plus der laufende, wenn er gelöst ist.
  int get geloeste => _index + (_geloest ? 1 : 0);

  /// Ist der Fall an [i] schon gelöst (inklusive des laufenden)?
  bool istGeloest(int i) => i < _index || (i == _index && _geloest);

  /// Startet das Spiel: Die Knöpfe lassen sich antippen.
  void start() {
    if (_phase != AngebotsDetektivPhase.intro) return;
    _phase = AngebotsDetektivPhase.spielen;
    notifyListeners();
  }

  /// Das Kind urteilt [wahl]: Stimmt es mit der Art des Angebots überein, ist
  /// der Fall gelöst (Stern); sonst zählt ein Fehlversuch und das Kind
  /// versucht noch einmal. Ein weiteres Urteil nach der Lösung ändert nichts.
  AngebotsDetektivErgebnis urteilen(DetektivWahl wahl) {
    if (_phase != AngebotsDetektivPhase.spielen || _geloest) {
      return AngebotsDetektivErgebnis.geschlossen;
    }
    _letzteWahl = wahl;
    if (wahl != richtigeWahl) {
      _fehler++;
      _fehlerJeFall[_index]++;
      notifyListeners();
      return AngebotsDetektivErgebnis.falsch;
    }
    _geloest = true;
    notifyListeners();
    return AngebotsDetektivErgebnis.richtig;
  }

  /// „Weiter“ nach einem richtigen Urteil: der nächste Fall steht (gleiche
  /// Phase, frische Ware); nach dem letzten ist der Ort geschafft (Sterne
  /// über die Fehlversuche). Ohne richtiges Urteil, im Intro und in der
  /// Feier ändert ein Tipp nichts.
  AngebotsDetektivWeiterErgebnis weiter() {
    if (_phase != AngebotsDetektivPhase.spielen || !_geloest) {
      return AngebotsDetektivWeiterErgebnis.geschlossen;
    }
    if (letzter) {
      _phase = AngebotsDetektivPhase.geschafft;
      _sterne = GameState.sterneFuerFehler(_fehler);
      notifyListeners();
      return AngebotsDetektivWeiterErgebnis.geschafft;
    }
    _index++;
    _geloest = false;
    _letzteWahl = null;
    notifyListeners();
    return AngebotsDetektivWeiterErgebnis.naechster;
  }

  /// „Nochmal“ – aus der Feier: ein neues Spiel mit frischen Fällen, gleich
  /// im Spiel (das Kind kennt die Regel); Fehlversuche und Sterne stehen
  /// wieder am Anfang. Im Intro und im laufenden Spiel ändert ein Tipp nichts.
  void nochmal() {
    if (_phase != AngebotsDetektivPhase.geschafft) return;
    _neueFaelle();
    _phase = AngebotsDetektivPhase.spielen;
    notifyListeners();
  }

  /// Alle Preis-Paare der Stufe für ein Angebot der Art [art]: Der
  /// Normalpreis liegt im Schritt zwischen Mindest- und Höchstwert; ein
  /// echtes Angebot ist um mindestens [AngebotsDetektivWerte.minUnterschiedCent]
  /// (und nie unter dem Mindestpreis) billiger, ein Schwindel kostet
  /// dasselbe oder bis zu [AngebotsDetektivWerte.maxAufschlagCent] mehr (und
  /// nie über dem Höchstwert).
  ///
  /// Als reine Funktion öffentlich, damit der Unit-Test die Ausgewogenheit
  /// der Stufen prüfen kann (jede Art hat Kandidaten – sonst könnte der
  /// Zufall sie nie ziehen).
  static List<({int normalpreis, int angebotspreis})> kandidaten(
    AngebotsDetektivWerte werte, {
    required AngebotArt art,
  }) {
    final liste = <({int normalpreis, int angebotspreis})>[];
    final schritt = werte.schrittCent;
    for (var normal = werte.minCent; normal <= werte.maxCent; normal += schritt) {
      switch (art) {
        case AngebotArt.billiger:
          for (var vorteil = werte.minUnterschiedCent;
              vorteil <= werte.maxUnterschiedCent && normal - vorteil >= werte.minCent;
              vorteil += schritt) {
            liste.add((normalpreis: normal, angebotspreis: normal - vorteil));
          }
        case AngebotArt.gleich:
          liste.add((normalpreis: normal, angebotspreis: normal));
        case AngebotArt.teurer:
          for (var aufschlag = schritt;
              aufschlag <= werte.maxAufschlagCent && normal + aufschlag <= werte.maxCent;
              aufschlag += schritt) {
            liste.add((normalpreis: normal, angebotspreis: normal + aufschlag));
          }
      }
    }
    return liste;
  }

  /// Legt die Fälle an: je Fall eine andere Ware – der Vorrat wird gemischt
  /// und ohne Zurücklegen gezogen, damit das Kind die Fächer der Waren-Reihe
  /// paarweise ohne Lesen unterscheidet – und eine zufällige Art des Angebots
  /// aus [kandidaten]. Die Arten werden so gezogen, dass jedes Spiel
  /// mindestens ein echtes Angebot und mindestens einen Schwindel hat (die
  /// ersten beiden Fälle stehen fest, die übrigen zieht der Zufall aus allen
  /// drei Arten, dann wird die Reihenfolge gemischt) – sonst könnte ein Spiel
  /// nur Schwindel zeigen und das Kind müsste gar nicht vergleichen.
  void _neueFaelle() {
    final vorrat = List<Ware>.of(PackungVorrat.alle)..shuffle(_random);
    final arten = <AngebotArt>[
      AngebotArt.billiger,
      _random.nextBool() ? AngebotArt.gleich : AngebotArt.teurer,
      for (var i = 2; i < werte.faelle; i++) AngebotArt.values[_random.nextInt(AngebotArt.values.length)],
    ]..shuffle(_random);
    final liste = <AngebotsFall>[];
    for (var i = 0; i < werte.faelle; i++) {
      final art = arten[i];
      final moeglichkeiten = kandidaten(werte, art: art);
      assert(
        moeglichkeiten.isNotEmpty,
        'Keine Preis-Kombination für $werte (Angebot ${art.name})',
      );
      final wahl = moeglichkeiten[_random.nextInt(moeglichkeiten.length)];
      liste.add(
        AngebotsFall(
          ware: vorrat[i],
          normalpreis: wahl.normalpreis,
          angebotspreis: wahl.angebotspreis,
        ),
      );
    }
    _faelle = liste;
    _fehlerJeFall = List.filled(liste.length, 0);
    _index = 0;
    _geloest = false;
    _letzteWahl = null;
    _fehler = 0;
    _sterne = 0;
  }
}
