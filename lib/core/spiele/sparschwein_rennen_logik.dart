/// Zustand und Regeln des Sparschwein-Rennens (Issue „Sechs neue Welten mit
/// 18 Minispielen“, AP2; Entwurf Abschnitt 3 „RennenZustand“).
///
/// Reine Logik ohne UI und ohne eigene Uhr: Nach „Los!“ steht das Kind an
/// der ersten Station und bekommt eine Münze; es entscheidet **sparen** (die
/// Münze wandert ins Sparschwein, die Rakete wächst – [RennenWerte.
/// raketeMassstab]) oder **ausgeben** (die Münze ist weg, die Rakete bleibt,
/// wie sie ist – kein weiterer Nachteil). Mit jeder Entscheidung fliegt die
/// Rakete zur nächsten Station. Das Rennen endet auf drei Wegen:
///
/// - **geschafft**: Der Zielbetrag ist erreicht (auch mitten im Rennen – das
///   Rennen endet mit dem Ziel, Annahme der Spezifikation); Sterne nach der
///   Regel des Spielstands (`GameState.sterneFuerFehler`) über die Zahl der
///   Ausgaben: keine → 3, ein bis zwei → 2, sonst 1.
/// - **nochmal**: Die Zeit ist abgelaufen ([zeitAbgelaufen], von der Uhr des
///   Screens gemeldet) oder die letzte Station ist vorbei, ohne dass das Ziel
///   erreicht wurde ([RennenEnde.zeitUm] bzw. [RennenEnde.zielVerfehlt]).
///
/// „Nochmal“ startet nach beiden Enden eine frische Fahrt bei Station 1 mit
/// leerem Schwein – nach der Feier genauso wie nach einem Misserfolg (wie in
/// der Eisdiele). Die Uhr selbst kennt die Logik nicht: Der Screen zeigt sie
/// und meldet den Ablauf, dadurch bleibt die Logik ohne Timer und im Unit-Test
/// vollständig prüfbar.
library;

import 'package:material_ui/material_ui.dart';

import '../state/game_state.dart';
import 'welt2_schwierigkeit.dart';

/// Abschnitt des Rennens.
enum RennenPhase {
  /// Kosmo erklärt, das Kind startet mit „Los!“.
  intro,

  /// Das Rennen läuft: eine Münze liegt an der Station, das Kind entscheidet.
  fahren,

  /// Das Ziel ist erreicht – Feier.
  geschafft,

  /// Zeit um oder Ziel verfehlt – Kosmo bietet „Nochmal“ an.
  nochmal,
}

/// Ergebnis einer Entscheidung des Kindes.
enum RennenErgebnis {
  /// Die Aktion war erlaubt, die Rakete fliegt zur nächsten Station.
  ok,

  /// In dieser Phase gibt es keine Entscheidung mehr.
  geschlossen,
}

/// Warum das Rennen ohne Erfolg endete.
enum RennenEnde {
  /// Das Zeitlimit ist abgelaufen.
  zeitUm,

  /// Alle Stationen sind vorbei, das Ziel wurde nicht erreicht.
  zielVerfehlt,
}

/// Zustand des Sparschwein-Rennens einer Sitzung (flüchtig, nichts davon
/// wird gespeichert – nur das Ergebnis geht über den Spielstand).
class RennenZustand extends ChangeNotifier {
  RennenZustand({required this.werte})
    : assert(
        werte.stationen * werte.stationCent >= werte.zielCent,
        'Das Geld aller Stationen muss für das Ziel reichen: $werte',
      );

  /// Die Werte der Altersstufe (Zeitlimit, Stationen, Münze, Ziel).
  final RennenWerte werte;

  RennenPhase _phase = RennenPhase.intro;

  /// Die laufende Station, 1-basiert (0 vor dem Start). Nach dem Ende bleibt
  /// sie stehen, wo die Rakete stehen blieb.
  int _station = 0;

  /// Gespartes Spielgeld in Cent.
  int _gespartCent = 0;

  /// Ausgegebene Münzen dieser Sitzung.
  int _ausgegeben = 0;

  /// Warum das Rennen ohne Erfolg endete (nur in der Nochmal-Phase gesetzt).
  RennenEnde? _ende;

  /// Sterne des erfolgreichen Durchlaufs (0, solange nicht geschafft).
  int _sterne = 0;

  RennenPhase get phase => _phase;

  /// Die laufende Station (1-basiert) oder 0 vor dem Start; nach dem Ende
  /// die Station, an der die Rakete stehen blieb.
  int get station => _station;

  /// Gespartes Spielgeld in Cent.
  int get gespartCent => _gespartCent;

  /// Ausgegebene Münzen dieser Sitzung.
  int get ausgegeben => _ausgegeben;

  /// Warum das Rennen ohne Erfolg endete; `null`, solange es läuft oder
  /// geschafft ist.
  RennenEnde? get ende => _ende;

  /// Sterne des Durchlaufs (1–3 nach `geschafft`, sonst 0).
  int get sterne => _sterne;

  /// Maßstab der Rakete: 1,0 plus 15 % je gespartem Euro.
  double get raketeMassstab => RennenWerte.raketeMassstab(_gespartCent);

  /// Anteil des Ziels, der schon im Schwein liegt (0,0–1,0).
  double get fortschritt => (_gespartCent / werte.zielCent).clamp(0.0, 1.0);

  /// Liegt eine Entscheidung an? (Rennen läuft und eine Station ist offen.)
  bool get entscheidungOffen => _phase == RennenPhase.fahren;

  /// Reicht das Gesparte für das Ziel?
  bool get zielErreicht => _gespartCent >= werte.zielCent;

  /// Ist die laufende Station die letzte?
  bool get letzteStation => _station >= werte.stationen;

  /// Startet das Rennen: Station 1, erste Münze.
  void start() {
    if (_phase != RennenPhase.intro) return;
    _phase = RennenPhase.fahren;
    _station = 1;
    notifyListeners();
  }

  /// Sparen: Die Münze wandert ins Schwein, die Rakete wächst; ist das Ziel
  /// damit erreicht, hebt die Rakete ab (geschafft), sonst geht es zur
  /// nächsten Station – oder, nach der letzten, in die Nochmal-Phase.
  RennenErgebnis sparen() {
    if (_phase != RennenPhase.fahren) return RennenErgebnis.geschlossen;
    _gespartCent += werte.stationCent;
    _weiter();
    return RennenErgebnis.ok;
  }

  /// Ausgeben: Die Münze ist weg, das Schwein bleibt, wie es war; die Rakete
  /// fliegt zur nächsten Station (nach der letzten: Nochmal-Phase).
  RennenErgebnis ausgeben() {
    if (_phase != RennenPhase.fahren) return RennenErgebnis.geschlossen;
    _ausgegeben++;
    _weiter();
    return RennenErgebnis.ok;
  }

  /// Die Uhr des Screens ist abgelaufen: Das Rennen endet ohne Erfolg, Kosmo
  /// bietet „Nochmal“ an. Läuft das Rennen nicht mehr, passiert nichts.
  void zeitAbgelaufen() {
    if (_phase != RennenPhase.fahren) return;
    _ende = RennenEnde.zeitUm;
    _phase = RennenPhase.nochmal;
    notifyListeners();
  }

  /// „Nochmal“ – nach einem Misserfolg oder nach der Feier: frische Fahrt ab
  /// Station 1 (Geld, Ausgaben und Sterne zurückgesetzt). Im Intro und im
  /// laufenden Rennen ändert ein Tipp nichts.
  void nochmal() {
    if (_phase != RennenPhase.nochmal && _phase != RennenPhase.geschafft) {
      return;
    }
    _gespartCent = 0;
    _ausgegeben = 0;
    _sterne = 0;
    _ende = null;
    _station = 1;
    _phase = RennenPhase.fahren;
    notifyListeners();
  }

  /// Nach einer Entscheidung: Ziel erreicht → geschafft; sonst nächste
  /// Station oder – nach der letzten – Nochmal-Phase.
  void _weiter() {
    if (zielErreicht) {
      _phase = RennenPhase.geschafft;
      _sterne = GameState.sterneFuerFehler(_ausgegeben);
    } else if (letzteStation) {
      _ende = RennenEnde.zielVerfehlt;
      _phase = RennenPhase.nochmal;
    } else {
      _station++;
    }
    notifyListeners();
  }
}
