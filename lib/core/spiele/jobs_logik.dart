/// Zustand und Regeln der Jobs auf dem Fleißstern (Issue „Sechs neue Welten
/// mit 18 Minispielen“, AP10; Entwurf Abschnitt 3 „JobsZustand“ und
/// Abschnitt 4 „Jobs (ein Ort, drei Spiele)“).
///
/// Reine Logik ohne UI und ohne eigene Uhr: Der Ort besteht aus drei Jobs –
/// Blumen gießen, Roboter putzen und Pakete sortieren –, die das Kind
/// nacheinander wählt ([jobWaehlen]) und in [JobsWerte.zeitLimit] schafft.
/// Jeder Job hat [JobsWerte.einheiten] Arbeitsschritte; jeder erledigte
/// Schritt bringt [JobsWerte.lohnCentJeEinheit] Lohn in den Lohntopf
/// ([lohnCent]). Sind alle drei Jobs erledigt, ist der Ort geschafft (Sterne
/// nach der Regel des Spielstands, `GameState.sterneFuerFehler`, über die
/// Fehlversuche und abgelaufenen Uhren).
///
/// - **Blumen gießen / Roboter putzen**: Das Kind tippt eine Einheit an
///   ([einheitErledigen]) – die Blume blüht, der Flecken ist weg.
/// - **Pakete sortieren**: Das Kind tippt die Kiste mit dem Farbpunkt des
///   Pakets an ([paketSortieren]); die falsche Kiste ist ein Fehlversuch
///   ([JobsErgebnis.falsch]), das Paket bleibt. Die Farbpunkte der Pakete
///   kommen ausschließlich aus dem injizierten [Random] (im Test mit festem
///   Seed, in der App ohne).
///
/// Läuft die Uhr des Screens ab ([zeitAbgelaufen]), endet der Job ohne
/// Erfolg – der schon verdiente Lohn bleibt, der Job steht wieder zur Wahl
/// und Kosmo bietet „Nochmal“ an. Die Uhr selbst kennt die Logik nicht: Der
/// Screen zeigt sie und meldet den Ablauf, dadurch bleibt die Logik ohne
/// Timer und im Unit-Test vollständig prüfbar.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../state/game_state.dart';
import 'welt5_schwierigkeit.dart';

/// Abschnitt des Spiels.
enum JobsPhase {
  /// Kosmo erklärt, das Kind startet mit „Los!“.
  intro,

  /// Das Kind wählt einen Job.
  wahl,

  /// Ein Job läuft: Einheiten warten, die Uhr tickt.
  spielen,

  /// Alle drei Jobs erledigt – Feier.
  geschafft,

  /// Die Zeit ist abgelaufen – Kosmo bietet „Nochmal“ an.
  nochmal,
}

/// Die drei Jobs des Fleißsterns.
enum JobArt {
  /// Blumen gießen: jede Blume antippen, sie blüht.
  blumen('blumen'),

  /// Roboter putzen: jeden Fleck antippen, er ist weg.
  roboter('roboter'),

  /// Pakete sortieren: jedes Paket in die Kiste mit demselben Farbpunkt.
  pakete('pakete');

  const JobArt(this.name);

  /// Kürzel des Schlüssels (`jobs_kachel_<name>`, Bild `jobs_<name>.png`).
  final String name;
}

/// Ergebnis eines Arbeitsschritts.
enum JobsErgebnis {
  /// Der Schritt zählt – Lohn in den Topf.
  ok,

  /// Die falsche Kiste – Fehlversuch, das Paket bleibt.
  falsch,

  /// In dieser Phase gibt es keinen Arbeitsschritt.
  geschlossen,
}

/// Zustand der Jobs einer Sitzung (flüchtig, nichts davon wird gespeichert –
/// nur das Ergebnis geht über den Spielstand).
class JobsZustand extends ChangeNotifier {
  JobsZustand({required this.werte, Random? random})
    : assert(werte.einheiten >= 1, 'Mindestens eine Einheit je Job: $werte'),
      assert(werte.kisten >= 2, 'Mindestens zwei Kisten: $werte'),
      _random = random ?? Random();

  /// Die Werte der Altersstufe (Zeitlimit, Einheiten, Lohn, Kisten).
  final JobsWerte werte;

  /// Quelle der Farbpunkte der Pakete.
  final Random _random;

  JobsPhase _phase = JobsPhase.intro;

  /// Der laufende Job; `null` außerhalb der Spiel- und Nochmal-Phase.
  JobArt? _job;

  /// Bereits erledigte Jobs in Reihenfolge.
  final List<JobArt> _erledigteJobs = <JobArt>[];

  /// Erledigte Einheiten im laufenden Job.
  int _erledigt = 0;

  /// Fehlversuche und abgelaufene Uhren dieses Spiels.
  int _fehler = 0;

  /// Lohn im Topf (Cent) – über alle Jobs.
  int _lohnCent = 0;

  /// Farbpunkt (Kisten-Index 0 … `kisten - 1`) des aktuellen Pakets; nur
  /// beim Pakete sortieren gesetzt.
  int? _paketFarbe;

  int _sterne = 0;

  JobsPhase get phase => _phase;

  /// Der laufende Job; `null`, solange keins gewählt ist.
  JobArt? get job => _job;

  /// Erledigte Jobs in Reihenfolge (unveränderlich).
  List<JobArt> get erledigteJobs => List.unmodifiable(_erledigteJobs);

  /// Ist [job] schon erledigt?
  bool istErledigt(JobArt job) => _erledigteJobs.contains(job);

  /// Erledigte Einheiten im laufenden Job.
  int get erledigt => _erledigt;

  /// Fehlversuche und abgelaufene Uhren dieses Spiels.
  int get fehler => _fehler;

  /// Lohn im Topf (Cent).
  int get lohnCent => _lohnCent;

  /// Sterne des Durchlaufs (1–3 nach `geschafft`, sonst 0).
  int get sterne => _sterne;

  /// Farbpunkt des aktuellen Pakets (Kisten-Index); `null` außerhalb des
  /// Pakete-Sortierens.
  int? get paketFarbe => _paketFarbe;

  /// Sind alle Einheiten des laufenden Jobs erledigt?
  bool get jobFertig => _job != null && _erledigt >= werte.einheiten;

  /// Anteil der Einheiten des laufenden Jobs, der schon erledigt ist.
  double get fortschritt => (_erledigt / werte.einheiten).clamp(0.0, 1.0);

  /// Startet das Spiel: Die Job-Wahl steht.
  void start() {
    if (_phase != JobsPhase.intro) return;
    _phase = JobsPhase.wahl;
    notifyListeners();
  }

  /// Das Kind wählt [job]: Die Uhr beginnt, die erste Einheit wartet (beim
  /// Pakete sortieren: das erste Paket mit seinem Farbpunkt). Ein schon
  /// erledigter Job oder ein Tipp außerhalb der Wahl ändert nichts.
  bool jobWaehlen(JobArt job) {
    if (_phase != JobsPhase.wahl || istErledigt(job)) return false;
    _job = job;
    _erledigt = 0;
    _phase = JobsPhase.spielen;
    _paketFarbe = job == JobArt.pakete ? _random.nextInt(werte.kisten) : null;
    notifyListeners();
    return true;
  }

  /// Blumen gießen und Roboter putzen: Das Kind tippt die Einheit an – sie
  /// zählt, der Lohn wandert in den Topf, und ist der Job damit fertig, steht
  /// die nächste Wahl (oder der Ort ist geschafft). Beim Pakete sortieren gibt
  /// es diesen Schritt nicht ([paketSortieren]).
  JobsErgebnis einheitErledigen() {
    if (_phase != JobsPhase.spielen || _job == JobArt.pakete || jobFertig) {
      return JobsErgebnis.geschlossen;
    }
    return _schritt();
  }

  /// Pakete sortieren: Das Kind tippt die Kiste [kiste] (0 … `kisten - 1`)
  /// an. Stimmt ihr Farbpunkt mit dem des Pakets überein, zählt das Paket und
  /// das nächste kommt; sonst ist es ein Fehlversuch, das Paket bleibt.
  JobsErgebnis paketSortieren(int kiste) {
    if (_phase != JobsPhase.spielen ||
        _job != JobArt.pakete ||
        jobFertig ||
        kiste < 0 ||
        kiste >= werte.kisten) {
      return JobsErgebnis.geschlossen;
    }
    if (kiste != _paketFarbe) {
      _fehler++;
      notifyListeners();
      return JobsErgebnis.falsch;
    }
    return _schritt();
  }

  /// Die Uhr des Screens ist abgelaufen: Der Job endet ohne Erfolg, der
  /// verdiente Lohn bleibt, Kosmo bietet „Nochmal“ an. Läuft kein Job,
  /// passiert nichts.
  void zeitAbgelaufen() {
    if (_phase != JobsPhase.spielen) return;
    _fehler++;
    _phase = JobsPhase.nochmal;
    notifyListeners();
  }

  /// „Nochmal“ – aus der Nochmal-Phase (Knopf im Spielfeld): zurück zur
  /// Job-Wahl; der abgebrochene Job steht wieder zur Wahl, der Lohn bleibt.
  void nochmal() {
    if (_phase != JobsPhase.nochmal) return;
    _job = null;
    _erledigt = 0;
    _paketFarbe = null;
    _phase = JobsPhase.wahl;
    notifyListeners();
  }

  /// „Nochmal“ – aus der Feier: ein neues Spiel mit leerem Topf, gleich in
  /// der Job-Wahl. Im laufenden Spiel ändert ein Tipp nichts.
  void neu() {
    if (_phase != JobsPhase.geschafft) return;
    _erledigteJobs.clear();
    _job = null;
    _erledigt = 0;
    _fehler = 0;
    _lohnCent = 0;
    _sterne = 0;
    _paketFarbe = null;
    _phase = JobsPhase.wahl;
    notifyListeners();
  }

  /// Ein zählender Schritt: Lohn in den Topf, Einheit zählen; ist der Job
  /// damit fertig, wird er erledigt und die nächste Wahl steht (oder der Ort
  /// ist geschafft); beim Pakete sortieren kommt das nächste Paket.
  JobsErgebnis _schritt() {
    _erledigt++;
    _lohnCent += werte.lohnCentJeEinheit;
    if (jobFertig) {
      _erledigteJobs.add(_job!);
      _job = null;
      _paketFarbe = null;
      _phase = _erledigteJobs.length >= JobArt.values.length
          ? JobsPhase.geschafft
          : JobsPhase.wahl;
      if (_phase == JobsPhase.geschafft) {
        _sterne = GameState.sterneFuerFehler(_fehler);
      }
    } else if (_job == JobArt.pakete) {
      _paketFarbe = _random.nextInt(werte.kisten);
    }
    notifyListeners();
    return JobsErgebnis.ok;
  }
}
