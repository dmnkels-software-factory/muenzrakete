/// Zustand und Regeln der Bäumchen-Bank auf der Zinsinsel (Issue „Sechs neue
/// Welten mit 18 Minispielen“, AP13; Entwurf Abschnitt 3 „BankZustand“).
///
/// Reine Logik ohne UI: Das Kind legt sein Geld Stück für Stück in die Erde
/// ([muenzeAnlegen]), lässt mit dem Tag-Schalter Spieltage vergehen
/// ([tagVergehen]) – das Bäumchen wächst – und erntet, nachdem die Spardauer
/// um ist, die Früchte als Zinsen ([ernten]). Erntet es vorher, wackelt das
/// Bäumchen und Kosmo erklärt, dass Geld Zeit zum Wachsen braucht; jedes zu
/// frühe Ernten zählt als Fehler. Nach der Ernte ist der Ort geschafft –
/// Sterne nach der Regel des Spielstands (`GameState.sterneFuerFehler`).
/// „Nochmal“ startet aus der Belohnung eine frische Sitzung mit vollem
/// Beutel (wie „Nochmal“ in der Eisdiele).
library;

import 'package:material_ui/material_ui.dart';

import 'welt6_schwierigkeit.dart';

/// Abschnitt der Bäumchen-Bank.
enum BankPhase {
  /// Kosmo erklärt, das Kind startet mit „Los!“.
  intro,

  /// Das Kind tippt die Münzen aus dem Beutel in die Erde.
  anlegen,

  /// Das Geld liegt in der Erde; Tage vergehen, das Bäumchen wächst.
  sparen,

  /// Die Spardauer ist um, die Früchte hängen – ernten!
  ernte,

  /// Die Früchte sind geerntet – Feier.
  geschafft,
}

/// Ergebnis einer Handlung des Kindes.
enum BankErgebnis {
  /// Die Aktion war erlaubt.
  ok,

  /// In dieser Phase gibt es diese Aktion nicht.
  geschlossen,

  /// Ernten vor der Spardauer: freundlicher Hinweis, die Zeit läuft weiter.
  zuFrueh,

  /// Der Beutel ist schon leer.
  beutelLeer,
}

/// Zustand der Bäumchen-Bank einer Sitzung (flüchtig, nichts davon wird
/// gespeichert – nur das Ergebnis geht über den Spielstand).
class BaeumchenBankZustand extends ChangeNotifier {
  BaeumchenBankZustand({required this.werte, required bool einEuroStuecke})
    : _einEuroStuecke = einEuroStuecke,
      _beutel = BankRegeln.anlegeStuecke(
        werte.angelegtCent,
        einEuroStuecke: einEuroStuecke,
      ) {
    assert(
      _beutel.fold(0, (summe, cent) => summe + cent) == werte.angelegtCent,
      'Die Stücke des Beutels ergeben den angelegten Betrag: $werte',
    );
    assert(werte.spardauer >= 1, 'Mindestens ein Spieltag: $werte');
    assert(werte.zinsenCent > 0, 'Zinsen wachsen: $werte');
  }

  /// Die Werte der Altersstufe (Betrag, Spardauer, Zinsen).
  final BankWerte werte;

  /// Stückelung des Beutels: `true` → zählbare 1-€-Stücke (Stufen 1–2).
  final bool _einEuroStuecke;

  /// Die Stücke, die noch im Beutel liegen (in Tipp-Reihenfolge).
  final List<int> _beutel;

  BankPhase _phase = BankPhase.intro;

  /// Bereits vergangene Spieltage (0 bis [BankWerte.spardauer]).
  int _tag = 0;

  /// Bereits in die Erde gelegte Stücke in Reihenfolge des Legens.
  final List<int> _angelegt = [];

  /// Zu frühes Ernten in dieser Sitzung.
  int _fehler = 0;

  /// Sterne des erfolgreichen Durchlaufs (0, solange nicht geschafft).
  int _sterne = 0;

  BankPhase get phase => _phase;

  /// Vergangene Spieltage (0 bis [BankWerte.spardauer]).
  int get tag => _tag;

  /// Die Stücke im Beutel (unveränderlich, in Tipp-Reihenfolge).
  List<int> get beutel => List.unmodifiable(_beutel);

  /// Ist der Beutel leer?
  bool get beutelLeer => _beutel.isEmpty;

  /// Bereits angelegtes Geld (Cent).
  int get angelegtCent => _angelegt.fold(0, (summe, cent) => summe + cent);

  /// Ist das ganze Geld in der Erde?
  bool get allesAngelegt => _beutel.isEmpty && _angelegt.isNotEmpty;

  /// Zu frühes Ernten dieser Sitzung.
  int get fehler => _fehler;

  /// Sterne des Durchlaufs (1–3 nach `geschafft`, sonst 0).
  int get sterne => _sterne;

  /// Sind die Früchte reif (Spardauer um)? Erst dann gibt es Zinsen.
  bool get fruechteReif => _tag >= werte.spardauer;

  /// Die Zinsen (Cent) – erst mit reifen Früchten, sonst 0.
  int get zinsenCent => fruechteReif ? werte.zinsenCent : 0;

  /// Das Geld in der Erde samt Zinsen (Cent).
  int get gesamtCent => angelegtCent + zinsenCent;

  /// Wachstumsstufe des Bäumchens (0 Setzling … 3 mit Früchten).
  int get wachstumsStufe => BankRegeln.wachstumsStufe(_tag, werte.spardauer);

  /// Ist der Tag-Schalter aktiv? Nur wenn das Geld angelegt ist und die
  /// Spardauer noch nicht um ist.
  bool get tagMoeglich => _phase == BankPhase.sparen && !fruechteReif;

  /// Startet das Spiel: Der Beutel ist voll, das Kind legt an.
  void start() {
    if (_phase != BankPhase.intro) return;
    _phase = BankPhase.anlegen;
    notifyListeners();
  }

  /// Eine Münze aus dem Beutel in die Erde: Das Stück verschwindet aus dem
  /// Beutel und liegt unten am Bäumchen. Mit dem letzten Stück beginnt die
  /// Spardauer.
  BankErgebnis muenzeAnlegen() {
    if (_phase != BankPhase.anlegen) return BankErgebnis.geschlossen;
    if (_beutel.isEmpty) return BankErgebnis.beutelLeer;
    _angelegt.add(_beutel.removeAt(0));
    if (_beutel.isEmpty) _phase = BankPhase.sparen;
    notifyListeners();
    return BankErgebnis.ok;
  }

  /// Ein Spieltag vergeht (Tag-Schalter): Das Bäumchen wächst. Mit dem
  /// letzten Tag werden die Früchte reif.
  BankErgebnis tagVergehen() {
    if (_phase != BankPhase.sparen) return BankErgebnis.geschlossen;
    if (fruechteReif) return BankErgebnis.geschlossen;
    _tag++;
    if (fruechteReif) _phase = BankPhase.ernte;
    notifyListeners();
    return BankErgebnis.ok;
  }

  /// Ernten: Mit reifen Früchten ist der Ort geschafft; vorher wackelt das
  /// Bäumchen, Kosmo erklärt, und der Fehlversuch zählt.
  BankErgebnis ernten() {
    if (_phase == BankPhase.ernte) {
      _phase = BankPhase.geschafft;
      _sterne = BankRegeln.sterneFuerFehler(_fehler);
      notifyListeners();
      return BankErgebnis.ok;
    }
    if (_phase == BankPhase.sparen) {
      _fehler++;
      notifyListeners();
      return BankErgebnis.zuFrueh;
    }
    return BankErgebnis.geschlossen;
  }

  /// „Nochmal“ – aus der Feier: frische Sitzung mit vollem Beutel, ohne
  /// Tage, Fehler und Sterne. Im Intro und im laufenden Spiel ändert ein
  /// Tipp nichts.
  void nochmal() {
    if (_phase != BankPhase.geschafft) return;
    _phase = BankPhase.anlegen;
    _tag = 0;
    _fehler = 0;
    _sterne = 0;
    _angelegt.clear();
    _beutel.addAll(
      BankRegeln.anlegeStuecke(
        werte.angelegtCent,
        einEuroStuecke: _einEuroStuecke,
      ),
    );
    notifyListeners();
  }
}
