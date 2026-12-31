/// Zustand und Regeln der Eisdiele (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP1; Entwurf Abschnitt 3 „EisdieleZustand“).
///
/// Reine Logik ohne UI: Jeden Spieltag bekommt das Kind 1 € Taschengeld und
/// entscheidet, ein Eis zu kaufen oder zu sparen. Ab Tag [EisdieleWerte.
/// wunschAbTag] wartet der große Wunsch; nach dem letzten Tag wird
/// bewertet: Reicht das Gesparte für den Wunsch, ist der Ort geschafft,
/// sonst bietet Kosmo „Nochmal“ an. „Nochmal“ startet in beiden Fällen eine
/// frische Sitzung – nach der Feier genauso wie nach einem Misserfolg (wie
/// „Nochmal“ in den Minispielen der ersten Welt). Sterne nach der Regel des
/// Spielstands (`GameState.sterneFuerFehler`): ohne Eis 3, mit Eis 2 – ein
/// Eis ist in jeder Stufe erlaubt, ohne den Wunsch zu gefährden.
library;

import 'package:material_ui/material_ui.dart';

import '../state/game_state.dart';
import 'welt2_schwierigkeit.dart';

/// Abschnitt der Eisdiele.
enum EisdielePhase {
  /// Kosmo erklärt, das Kind startet mit „Los!“.
  intro,

  /// Ein Spieltag: das Taschengeld ist da, das Kind entscheidet.
  spielen,

  /// Der Wunsch ist gekauft – Feier.
  geschafft,

  /// Das Geld reichte nicht – Kosmo bietet „Nochmal“ an.
  nochmal,
}

/// Ergebnis einer Entscheidung des Kindes.
enum EisdieleErgebnis {
  /// Die Aktion war erlaubt und der Tag ist vorbei.
  ok,

  /// Eis ohne genug Geld: freundlicher Hinweis, der Tag läuft weiter.
  keinGeld,

  /// In dieser Phase gibt es keine Entscheidung mehr.
  geschlossen,
}

/// Zustand der Eisdiele einer Sitzung (flüchtig, nichts davon wird
/// gespeichert – nur das Ergebnis geht über den Spielstand).
class EisdieleZustand extends ChangeNotifier {
  EisdieleZustand({required this.werte})
    : assert(
        werte.tage * EisdieleWerte.taschengeldCent >= werte.wunschCent,
        'Das Taschengeld aller Tage muss für den Wunsch reichen: $werte',
      );

  /// Die Werte der Altersstufe (Tage, Eis- und Wunschpreis).
  final EisdieleWerte werte;

  EisdielePhase _phase = EisdielePhase.intro;

  /// Der laufende Spieltag, 1-basiert (0 vor dem Start).
  int _tag = 0;

  /// Gespartes Spielgeld in Cent.
  int _gespartCent = 0;

  /// Gekaufte Eis dieser Sitzung.
  int _eisGegessen = 0;

  /// Sterne des erfolgreichen Durchlaufs (0, solange nicht geschafft).
  int _sterne = 0;

  EisdielePhase get phase => _phase;

  /// Der laufende Spieltag (1-basiert) oder 0 vor dem Start.
  int get tag => _tag;

  /// Gespartes Spielgeld in Cent.
  int get gespartCent => _gespartCent;

  /// Gekaufte Eis dieser Sitzung.
  int get eisGegessen => _eisGegessen;

  /// Sterne des Durchlaufs (1–3 nach `geschafft`, sonst 0).
  int get sterne => _sterne;

  /// Ist der große Wunsch schon sichtbar? Ab [EisdieleWerte.wunschAbTag] –
  /// im Spiel und auch in der Nochmal-Phase: Während Kosmo sagt, dass das
  /// Geld nicht reichte ([EisdielePhase.nochmal], Hinweis des Tests zu
  /// PR #33), soll das Kind den Wunschpreis mit seinem Sparschwein
  /// vergleichen können. Nicht im Intro (vor dem ersten Tag) und nicht nach
  /// dem Erfolg (dort deckt die Belohnung das Spielfeld ab).
  bool get wunschSichtbar =>
      (_phase == EisdielePhase.spielen || _phase == EisdielePhase.nochmal) &&
      _tag >= werte.wunschAbTag;

  /// Reicht das Gesparte für ein Eis?
  bool get eisBezahlbar => _gespartCent >= werte.eisCent;

  /// Reicht das Gesparte für den großen Wunsch?
  bool get wunschBezahlbar => _gespartCent >= werte.wunschCent;

  /// Ist der letzte Tag erreicht (die nächste Entscheidung bewertet)?
  bool get letzterTag => _tag >= werte.tage;

  /// Startet den ersten Tag: Das Taschengeld fliegt ein, Kosmo hört zu.
  void start() {
    if (_phase != EisdielePhase.intro) return;
    _phase = EisdielePhase.spielen;
    _neuerTag();
  }

  /// Eis kaufen: Nur mit genug Geld. Das Eis ist weg, der Tag ist vorbei.
  EisdieleErgebnis eisKaufen() {
    if (_phase != EisdielePhase.spielen) return EisdieleErgebnis.geschlossen;
    if (!eisBezahlbar) {
      notifyListeners();
      return EisdieleErgebnis.keinGeld;
    }
    _gespartCent -= werte.eisCent;
    _eisGegessen++;
    _tagEnde();
    return EisdieleErgebnis.ok;
  }

  /// Sparen: Das Geld bleibt, der Tag ist vorbei.
  EisdieleErgebnis sparen() {
    if (_phase != EisdielePhase.spielen) return EisdieleErgebnis.geschlossen;
    _tagEnde();
    return EisdieleErgebnis.ok;
  }

  /// „Nochmal“ – nach einem Misserfolg oder nach der Feier: frische Sitzung
  /// ab dem ersten Tag (Tag, Geld, Eis und Sterne zurückgesetzt). Im Intro
  /// und im laufenden Spiel ändert ein Tipp nichts.
  void nochmal() {
    if (_phase != EisdielePhase.nochmal && _phase != EisdielePhase.geschafft) {
      return;
    }
    _tag = 0;
    _gespartCent = 0;
    _eisGegessen = 0;
    _sterne = 0;
    _phase = EisdielePhase.spielen;
    _neuerTag();
  }

  /// Der Tag beginnt: 1 € Taschengeld kommt dazu.
  void _neuerTag() {
    _tag++;
    _gespartCent += EisdieleWerte.taschengeldCent;
    notifyListeners();
  }

  /// Ende eines Tags: nächster Tag oder – am letzten Tag – die Bewertung.
  void _tagEnde() {
    if (!letzterTag) {
      _neuerTag();
      return;
    }
    if (wunschBezahlbar) {
      _phase = EisdielePhase.geschafft;
      _sterne = GameState.sterneFuerFehler(_eisGegessen);
    } else {
      _phase = EisdielePhase.nochmal;
    }
    notifyListeners();
  }
}
