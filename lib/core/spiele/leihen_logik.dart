/// Zustand und Regeln von „Leihen kostet etwas“ auf der Zinsinsel (Issue
/// „Sechs neue Welten mit 18 Minispielen“, AP14; Entwurf Abschnitt 3
/// „LeihZustand(geliehen, zurueck, differenz)“).
///
/// Reine Logik ohne UI: Kosmo leiht dem Kind [LeihWerte.geliehenCent] – in
/// gleich großen Stücken ([gelieheneStuecke]) –, das Kind gibt sie Stück für
/// Stück zurück ([muenzeZurueck]) und dazu aus seinem **eigenen** Beutel die
/// rote Münze ([kostenStuecke]): [LeihWerte.kostenCent], der Preis des
/// Leihens. Will das Kind ohne die rote Münze fertig sein ([fertigTippen]),
/// erklärt Kosmo, dass Geliehenes teurer zurückkommt – der Fehlversuch zählt.
/// Mit der letzten Münze ist der Ort geschafft – Sterne nach der Regel des
/// Spielstands (`GameState.sterneFuerFehler`). „Nochmal“ startet aus der
/// Belohnung eine frische Sitzung (wie „Nochmal“ in der Bäumchen-Bank).
library;

import 'package:material_ui/material_ui.dart';

import '../state/game_state.dart';
import 'welt6_schwierigkeit.dart';

/// Abschnitt des Spiels.
enum LeihPhase {
  /// Kosmo erklärt, das Kind startet mit „Los!“.
  intro,

  /// Kosmo hält das Geld hin – das Kind nimmt es.
  leihen,

  /// Das Geld liegt beim Kind; es legt die Stücke in die Rückgabe.
  zurueckgeben,

  /// Alles ist zurück – Feier.
  geschafft,
}

/// Ergebnis einer Handlung des Kindes.
enum LeihErgebnis {
  /// Die Aktion war erlaubt.
  ok,

  /// In dieser Phase gibt es diese Aktion nicht.
  geschlossen,

  /// Diese Münze liegt nicht mehr beim Kind (schon zurück oder nicht da).
  muenzeWeg,

  /// „Fertig“ ohne die rote Münze: freundlicher Hinweis, ein Fehlversuch.
  roteFehlt,
}

/// Zustand von „Leihen kostet etwas“ einer Sitzung (flüchtig, nichts davon
/// wird gespeichert – nur das Ergebnis geht über den Spielstand).
class LeihZustand extends ChangeNotifier {
  LeihZustand({required this.werte})
    : assert(
        werte.geliehenCent % werte.kostenCent == 0,
        'Die geliehenen Euro lassen sich in Kosten-Stücken zählen: $werte',
      ),
      assert(werte.zurueckCent == werte.geliehenCent + werte.kostenCent);

  /// Die Werte der Altersstufe (geliehener und zurückzugebender Betrag).
  final LeihWerte werte;

  LeihPhase _phase = LeihPhase.intro;

  /// Bereits zurückgegebene geliehene Stücke (0 bis [anzahlGeliehene]).
  int _gelieheneZurueck = 0;

  /// Ist die rote Münze schon zurück (0 nein, 1 ja)?
  int _roteZurueck = 0;

  /// „Fertig“ ohne die rote Münze in dieser Sitzung.
  int _fehler = 0;

  /// Sterne des erfolgreichen Durchlaufs (0, solange nicht geschafft).
  int _sterne = 0;

  LeihPhase get phase => _phase;

  /// Wert eines Stücks (Cent): In den Stufen 1–2 der ganze Euro, ab Stufe 3
  /// der Mehrpreis als Stück (2 €) – geliehene und rote Münze sind gleich
  /// groß, das Kind zählt Stücke statt zu rechnen.
  int get stueckCent => werte.kostenCent;

  /// Die geliehenen Stücke (Cent je Stück), alle gleich groß.
  List<int> get gelieheneStuecke =>
      List.filled(werte.geliehenCent ~/ stueckCent, stueckCent);

  /// Zahl der geliehenen Stücke.
  int get anzahlGeliehene => gelieheneStuecke.length;

  /// Die rote Münze aus dem eigenen Beutel des Kindes (Cent): der Preis des
  /// Leihens als ein Stück.
  List<int> get kostenStuecke => [werte.kostenCent];

  /// Bereits zurückgegebene geliehene Stücke (0 bis [anzahlGeliehene]).
  int get gelieheneZurueck => _gelieheneZurueck;

  /// Liegt die rote Münze schon in der Rückgabe?
  bool get roteZurueck => _roteZurueck > 0;

  /// Geliehene Stücke, die noch beim Kind liegen.
  int get gelieheneBeimKind => anzahlGeliehene - _gelieheneZurueck;

  /// Liegt die rote Münze noch im eigenen Beutel des Kindes? Erst wenn das
  /// Geld beim Kind ist, und bis es sie zurückgegeben hat.
  bool get roteBeimKind =>
      _phase == LeihPhase.zurueckgeben && !roteZurueck;

  /// Sind alle geliehenen Stücke zurück (ohne oder mit der roten Münze)?
  bool get gelieheneKomplett => _gelieheneZurueck == anzahlGeliehene;

  /// Ist alles zurück – geliehene Stücke und die rote Münze?
  bool get allesZurueck => gelieheneKomplett && roteZurueck;

  /// „Fertig“ ohne die rote Münze in dieser Sitzung.
  int get fehler => _fehler;

  /// Sterne des Durchlaufs (1–3 nach `geschafft`, sonst 0).
  int get sterne => _sterne;

  /// Startet das Spiel: Kosmo hält das Geld hin.
  void start() {
    if (_phase != LeihPhase.intro) return;
    _phase = LeihPhase.leihen;
    notifyListeners();
  }

  /// Das Kind nimmt das Geld: Die Stücke liegen bei ihm, die Rückgabe beginnt.
  LeihErgebnis geldNehmen() {
    if (_phase != LeihPhase.leihen) return LeihErgebnis.geschlossen;
    _phase = LeihPhase.zurueckgeben;
    notifyListeners();
    return LeihErgebnis.ok;
  }

  /// Das Kind legt ein Stück in die Rückgabe: ein geliehenes ([rote] == false)
  /// oder die rote Münze aus seinem eigenen Beutel ([rote]). Mit der letzten
  /// Münze ist der Ort geschafft.
  LeihErgebnis muenzeZurueck({required bool rote}) {
    if (_phase != LeihPhase.zurueckgeben) return LeihErgebnis.geschlossen;
    if (rote) {
      if (roteZurueck) return LeihErgebnis.muenzeWeg;
      _roteZurueck = 1;
    } else {
      if (gelieheneBeimKind == 0) return LeihErgebnis.muenzeWeg;
      _gelieheneZurueck++;
    }
    if (allesZurueck) {
      _phase = LeihPhase.geschafft;
      _sterne = GameState.sterneFuerFehler(_fehler);
    }
    notifyListeners();
    return LeihErgebnis.ok;
  }

  /// „Fertig“: Sind alle geliehenen Stücke zurück, aber die rote Münze
  /// nicht, fehlt der Preis des Leihens – Kosmo erklärt es, der Versuch
  /// zählt als Fehler. Sonst (noch Stücke beim Kind, oder schon alles zurück)
  /// tut der Knopf nichts.
  LeihErgebnis fertigTippen() {
    if (_phase != LeihPhase.zurueckgeben) return LeihErgebnis.geschlossen;
    if (!gelieheneKomplett || roteZurueck) return LeihErgebnis.geschlossen;
    _fehler++;
    notifyListeners();
    return LeihErgebnis.roteFehlt;
  }

  /// „Nochmal“ – aus der Feier: Kosmo hält das Geld wieder hin, nichts ist
  /// zurück, keine Fehler und Sterne. Im Intro und im laufenden Spiel ändert
  /// ein Tipp nichts.
  void nochmal() {
    if (_phase != LeihPhase.geschafft) return;
    _phase = LeihPhase.leihen;
    _gelieheneZurueck = 0;
    _roteZurueck = 0;
    _fehler = 0;
    _sterne = 0;
    notifyListeners();
  }
}
