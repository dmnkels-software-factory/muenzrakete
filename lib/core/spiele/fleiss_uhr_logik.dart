/// Zustand und Regeln der Fleiß-Uhr auf dem Fleißstern (Issue „Sechs neue
/// Welten mit 18 Minispielen“, AP11 „Mehr Arbeit, mehr Lohn, einfache Uhr“;
/// Entwurf Abschnitt 3 „UhrZustand“ und Abschnitt 4 „Mehr Arbeit, einfache
/// Uhr“).
///
/// Reine Logik ohne UI und ohne eigene Uhr: Der Ort besteht aus den
/// Aufgabenkarten der Altersstufe ([UhrWerte.lohnCentJeAufgabe] – drei bis
/// fünf Karten mit ihrem Lohn). Das Kind tippt eine Karte an
/// ([aufgabeStarten]), die Arbeit dauert eine kurze Zeit (der Screen zeigt
/// sie als Ring und meldet das Ende über [aufgabeFertig]), dann trägt die
/// Aufgabe ihren Lohn in den Topf ([lohnCent]). Die einfache Uhr läuft
/// währenddessen weiter: Der Screen meldet jede vergangene Sekunde über
/// [zeitSchritt], die Logik zählt sie ([vergangeneSekunden]), kennt die
/// Viertel-Marken („Ticken“) und das Ende ([UhrSchritt.abgelaufen]).
///
/// Sind alle Aufgaben erledigt, bevor die Uhr voll ist, ist der Ort
/// geschafft – Sterne nach der übrig behaltenen Zeit ([UhrRegeln.
/// sterneFuerRest]: schnell arbeiten behält Zeit). Läuft die Uhr vorher voll,
/// endet die Runde ohne Erfolg ([UhrPhase.nochmal]): Kosmo bietet „Nochmal“
/// an, die Runde beginnt von vorn (leerer Topf, Uhr auf null). Die Logik hat
/// keinen Timer – dadurch bleibt sie im Unit-Test vollständig prüfbar.
library;

import 'package:material_ui/material_ui.dart';

import 'welt5_schwierigkeit.dart';

/// Abschnitt des Spiels.
enum UhrPhase {
  /// Kosmo erklärt, die Uhr steht; das Kind startet mit „Los!“.
  intro,

  /// Die Uhr läuft, die Aufgaben warten.
  spielen,

  /// Alle Aufgaben vor Ablauf erledigt – Feier.
  geschafft,

  /// Die Uhr ist voll – Kosmo bietet „Nochmal“ an.
  nochmal,
}

/// Ergebnis eines Sekundenschritts der Uhr ([UhrZustand.zeitSchritt]).
enum UhrSchritt {
  /// Eine Sekunde vergangen, keine Marke.
  normal,

  /// Eine Viertel-Marke erreicht (25 / 50 / 75 %): die Uhr „tickt“.
  viertel,

  /// Die Uhr ist voll: die Runde endet.
  abgelaufen,
}

/// Zustand der Fleiß-Uhr einer Runde (flüchtig, nichts davon wird gespeichert
/// – nur das Ergebnis geht über den Spielstand).
class UhrZustand extends ChangeNotifier {
  UhrZustand({required this.werte})
    : _erledigt = List<bool>.filled(werte.aufgaben, false, growable: false);

  /// Die Werte der Altersstufe (Zeitlimit, Löhne je Aufgabe).
  final UhrWerte werte;

  UhrPhase _phase = UhrPhase.intro;

  /// Vergangene Sekunden der laufenden Runde (0 … `zeitLimit`).
  int _vergangeneSekunden = 0;

  /// Lohn im Topf (Cent) – die erledigten Aufgaben dieser Runde.
  int _lohnCent = 0;

  /// Welche Aufgaben erledigt sind (in Reihenfolge der Karten).
  final List<bool> _erledigt;

  /// Die Karte, an der gerade gearbeitet wird; `null`, wenn keine.
  int? _arbeit;

  int _sterne = 0;

  UhrPhase get phase => _phase;

  /// Vergangene Sekunden der Runde.
  int get vergangeneSekunden => _vergangeneSekunden;

  /// Übrig behaltene Sekunden (höchstens das Zeitlimit, nie negativ).
  int get restSekunden =>
      (werte.zeitLimit.inSeconds - _vergangeneSekunden).clamp(
        0,
        werte.zeitLimit.inSeconds,
      );

  /// Anteil der Uhr, der schon vergangen ist (0–1) – der Kreisbogen.
  double get uhrAnteil =>
      (_vergangeneSekunden / werte.zeitLimit.inSeconds).clamp(0.0, 1.0);

  /// Anteil der Uhr, der noch übrig ist (0–1).
  double get restAnteil => 1 - uhrAnteil;

  /// Lohn im Topf (Cent).
  int get lohnCent => _lohnCent;

  /// Ist die Aufgabe [index] (0 … `aufgaben - 1`) erledigt?
  bool istErledigt(int index) => _erledigt[index];

  /// Zahl der erledigten Aufgaben.
  int get erledigtAnzahl => _erledigt.where((e) => e).length;

  /// Sind alle Aufgaben erledigt?
  bool get alleErledigt => erledigtAnzahl == werte.aufgaben;

  /// Die Karte, an der gerade gearbeitet wird; `null`, wenn keine.
  int? get arbeit => _arbeit;

  /// Läuft die Uhr (nur in der Spiel-Phase)?
  bool get uhrLaeuft => _phase == UhrPhase.spielen;

  /// Sterne der Runde (1–3 nach `geschafft`, sonst 0).
  int get sterne => _sterne;

  /// „Los!“: Die Uhr beginnt zu laufen. Nur aus dem Intro.
  void start() {
    if (_phase != UhrPhase.intro) return;
    _phase = UhrPhase.spielen;
    notifyListeners();
  }

  /// Das Kind tippt die Karte [index] an: Die Arbeit beginnt (der Screen
  /// zeigt den Ring und meldet das Ende über [aufgabeFertig]). Geht nicht,
  /// wenn die Uhr nicht läuft, die Aufgabe erledigt ist oder schon an einer
  /// anderen Karte gearbeitet wird – eine Arbeit nach der anderen, die Zeit
  /// läuft währenddessen weiter.
  bool aufgabeStarten(int index) {
    if (_phase != UhrPhase.spielen ||
        index < 0 ||
        index >= werte.aufgaben ||
        _erledigt[index] ||
        _arbeit != null) {
      return false;
    }
    _arbeit = index;
    notifyListeners();
    return true;
  }

  /// Die Arbeit an der laufenden Karte ist fertig: Haken, der Lohn der
  /// Aufgabe wandert in den Topf; war es die letzte, ist der Ort geschafft
  /// (Sterne nach der übrig behaltenen Uhr). Ohne laufende Arbeit `false`.
  bool aufgabeFertig() {
    if (_phase != UhrPhase.spielen || _arbeit == null) return false;
    final index = _arbeit!;
    _erledigt[index] = true;
    _arbeit = null;
    _lohnCent += werte.lohnCentJeAufgabe[index];
    if (alleErledigt) {
      _phase = UhrPhase.geschafft;
      _sterne = UhrRegeln.sterneFuerRest(restAnteil);
    }
    notifyListeners();
    return true;
  }

  /// Eine Sekunde ist vergangen (der Screen ruft das im Sekundentakt auf,
  /// solange die Uhr läuft). Erreicht die Uhr eine Viertel-Marke, tickt sie
  /// ([UhrSchritt.viertel]); ist sie voll, endet die Runde
  /// ([UhrSchritt.abgelaufen]) – eine laufende Arbeit zählt nicht, der Lohn
  /// der fertigen Aufgaben bleibt stehen. Läuft die Uhr nicht, passiert
  /// nichts ([UhrSchritt.normal]).
  UhrSchritt zeitSchritt() {
    if (_phase != UhrPhase.spielen) return UhrSchritt.normal;
    _vergangeneSekunden++;
    if (_vergangeneSekunden >= werte.zeitLimit.inSeconds) {
      _vergangeneSekunden = werte.zeitLimit.inSeconds;
      _arbeit = null;
      _phase = UhrPhase.nochmal;
      notifyListeners();
      return UhrSchritt.abgelaufen;
    }
    final schritt = UhrRegeln.viertelMarken(werte.zeitLimit).contains(
      _vergangeneSekunden,
    )
        ? UhrSchritt.viertel
        : UhrSchritt.normal;
    notifyListeners();
    return schritt;
  }

  /// „Nochmal“ – aus der Nochmal-Phase (Knopf im Spielfeld): eine neue
  /// Runde, zurück ins Intro mit leerem Topf und Uhr auf null; das Kind
  /// startet mit „Los!“. Im laufenden Spiel ändert ein Tipp nichts.
  void nochmal() {
    if (_phase != UhrPhase.nochmal) return;
    _neueRunde();
    notifyListeners();
  }

  /// „Nochmal“ – aus der Feier: eine neue Runde im Intro mit leerem Topf.
  void neu() {
    if (_phase != UhrPhase.geschafft) return;
    _neueRunde();
    notifyListeners();
  }

  void _neueRunde() {
    _phase = UhrPhase.intro;
    _vergangeneSekunden = 0;
    _lohnCent = 0;
    _erledigt.fillRange(0, _erledigt.length, false);
    _arbeit = null;
    _sterne = 0;
  }
}
