/// Zustand und Regeln von „Kosmo hat Hunger“ (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP6; Entwurf Abschnitt 3 „HungerZustand“ und Abschnitt 4
/// „Kosmo hat Hunger“).
///
/// Reine Logik ohne UI: Kosmo hat in [KosmoHungerWerte.runden] Runden Hunger.
/// In jeder Runde stehen [KosmoHungerWerte.snacks] Teller da –
/// [KosmoHungerWerte.gesund] gesunde (Brot, Apfel) und eine Süßigkeit
/// (Bonbon, Schokolade). Das Kind tippt einen Teller an ([waehlen]): Ein
/// gesunder macht Kosmo satt und froh ([KosmoHungerErgebnis.gesund]); ein
/// süßer schmeckt ihm zuerst ([KosmoStimmung.froh], Teil 1 der Folge), dann
/// bekommt er Zahnweh ([folgeTeil2], [KosmoStimmung.zahnweh]) – die Runde
/// zählt als Fehlversuch. Die Folge bleibt stehen, bis das Kind „Weiter“
/// tippt ([weiter]): nächste Runde (Kosmo hat wieder Hunger) oder, nach der
/// letzten Runde, geschafft – Sterne nach der Regel des Spielstands
/// (`GameState.sterneFuerFehler`). Die Stimmung jeder Runde steht in der
/// Stimmungs-Reihe ([stimmungen]).
///
/// Welche Teller je Runde stehen und in welcher Reihenfolge, kommt
/// ausschließlich aus dem injizierten [Random] (im Test mit festem Seed, in
/// der App ohne).
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../state/game_state.dart';
import 'welt3_schwierigkeit.dart';

/// Abschnitt von Kosmo hat Hunger.
enum KosmoHungerPhase {
  /// Kosmo erklärt das Spiel, das Kind startet mit „Los!“.
  intro,

  /// Das Kind wählt Teller und sieht die Folgen; „Weiter“ trägt weiter.
  spielen,

  /// Alle Runden gespielt – Feier.
  geschafft,
}

/// Kosmos Stimmung – zugleich, was das Kind an ihm ohne Lesen sieht.
enum KosmoStimmung {
  /// Kosmo hat Hunger und wartet auf die Wahl (knurrender Bauch).
  hunger,

  /// Kosmo hat gegessen und ist froh: satt, lachend, ein Herz.
  froh,

  /// Kosmo hat Zahnweh vom Süßen: traurig, Zahnweh-Symbol.
  zahnweh,
}

/// Ergebnis eines Tippens auf einen Teller.
enum KosmoHungerErgebnis {
  /// Ein gesunder Teller: Kosmo ist satt und froh.
  gesund,

  /// Eine Süßigkeit: Kosmo lacht kurz, dann bekommt er Zahnweh – ein
  /// Fehlversuch.
  suess,

  /// In dieser Phase wird nichts mehr gewählt.
  geschlossen,
}

/// Ergebnis des „Weiter“-Knopfs.
enum KosmoHungerWeiterErgebnis {
  /// Die nächste Runde beginnt – Kosmo hat wieder Hunger.
  naechsteRunde,

  /// Die letzte Runde ist vorbei – der Ort ist geschafft.
  geschafft,

  /// Noch keine Folge da (oder die Folge noch nicht zu Ende): kein Weiter.
  geschlossen,
}

/// Ein Snack auf einem Teller: ein Bild, sein Name und ob er Kosmo guttut.
class Snack {
  const Snack({
    required this.id,
    required this.name,
    required this.gesund,
    this.bild,
  });

  /// Stabile ID (Schlüssel des Tellers, `kosmoHunger_teller_<id>`) –
  /// zugleich der Name der Bild-Datei, wenn [bild] nicht gesetzt ist.
  final String id;

  /// Kindgerechter Name (Semantik des Tellers, Kosmo-Sätze).
  final String name;

  /// Tut Kosmo gut? `true` → satt und froh; `false` → Zahnweh.
  final bool gesund;

  /// Name der Bild-Datei unter `assets/images/` ohne Endung; `null` → [id].
  final String? bild;

  /// Pfad der Bild-Datei im Asset-Bündel.
  String get asset => 'assets/images/${bild ?? id}.png';

  @override
  bool operator ==(Object other) =>
      other is Snack && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);

  @override
  String toString() => 'Snack($id)';
}

/// Der Vorrat an Tellern: gesunde Sachen und Süßigkeiten. Die Bilder sind
/// die vorhandenen Dateien `brot.png`, `apfel.png`, `bonbon.png` und
/// `schokolade.png` (Einkaufswagen und Einkaufsladen).
abstract final class KosmoHungerVorrat {
  KosmoHungerVorrat._();

  static const Snack brot = Snack(id: 'brot', name: 'Brot', gesund: true);
  static const Snack apfel = Snack(id: 'apfel', name: 'Apfel', gesund: true);
  static const Snack bonbon = Snack(
    id: 'bonbon',
    name: 'Bonbon',
    gesund: false,
  );
  static const Snack schokolade = Snack(
    id: 'schokolade',
    name: 'Schokolade',
    gesund: false,
  );

  /// Was Kosmo satt und stark macht.
  static const List<Snack> gesunde = [brot, apfel];

  /// Was Kosmo Zahnweh bringt.
  static const List<Snack> suesses = [bonbon, schokolade];

  /// Alles, was auf einen Teller kommen kann.
  static const List<Snack> alle = [...gesunde, ...suesses];

  /// Der Snack mit der [id] – `null`, wenn es ihn nicht gibt.
  static Snack? finde(String id) {
    for (final snack in alle) {
      if (snack.id == id) return snack;
    }
    return null;
  }

  /// Tut der Snack mit der [id] Kosmo gut? (`false` für Unbekanntes.)
  static bool istGesund(String id) => finde(id)?.gesund ?? false;
}

/// Zustand von Kosmo hat Hunger einer Sitzung (flüchtig, nichts davon wird
/// gespeichert – nur das Ergebnis geht über den Spielstand).
class KosmoHungerZustand extends ChangeNotifier {
  KosmoHungerZustand({required this.werte, Random? random})
    : assert(werte.runden >= 1, 'Mindestens eine Runde: $werte'),
      assert(
        werte.gesund >= 1 && werte.suess >= 1,
        'Mindestens ein gesunder und ein süßer Teller: $werte',
      ),
      assert(
        werte.gesund <= KosmoHungerVorrat.gesunde.length &&
            werte.suess <= KosmoHungerVorrat.suesses.length,
        'So viele Teller gibt es nicht im Vorrat: $werte',
      ),
      _random = random ?? Random() {
    _neueRunde(1);
  }

  /// Die Werte der Altersstufe (Zahl der Runden, Teller je Runde, gesunde
  /// Teller je Runde).
  final KosmoHungerWerte werte;

  /// Quelle der Teller-Auswahl und Reihenfolge.
  final Random _random;

  KosmoHungerPhase _phase = KosmoHungerPhase.intro;

  /// Die laufende Runde, 1-basiert (1, solange das Intro steht).
  int _runde = 1;

  /// Die Teller der laufenden Runde in Teller-Reihenfolge.
  List<Snack> _teller = const [];

  /// Der in dieser Runde gewählte Teller (`null`, solange nicht gewählt).
  Snack? _gewaehlt;

  KosmoStimmung _stimmung = KosmoStimmung.hunger;

  /// Teil der Folge einer Süßigkeit: 1 = Kosmo lacht, 2 = Zahnweh.
  int _folgeSchritt = 0;

  /// Die Stimmung jeder Runde (`null` = noch offen) – die Stimmungs-Reihe.
  final List<KosmoStimmung?> _stimmungen = [];

  int _fehler = 0;
  int _sterne = 0;

  KosmoHungerPhase get phase => _phase;

  /// Die laufende Runde (1-basiert).
  int get runde => _runde;

  /// Zahl der Runden dieser Sitzung.
  int get runden => werte.runden;

  /// Ist die laufende Runde die letzte?
  bool get letzteRunde => _runde >= werte.runden;

  /// Die Teller der laufenden Runde in Teller-Reihenfolge.
  List<Snack> get teller => _teller;

  /// Der in dieser Runde gewählte Teller (`null`, solange nicht gewählt).
  Snack? get gewaehlt => _gewaehlt;

  /// Kosmos aktuelle Stimmung – was das Kind an ihm sieht.
  KosmoStimmung get stimmung => _stimmung;

  /// Teil der Folge einer Süßigkeit (1 = lachen, 2 = Zahnweh); 0, solange
  /// nichts gewählt ist oder der Teller gesund war.
  int get folgeSchritt => _folgeSchritt;

  /// Steht die Folge noch nicht ganz (Süßigkeit, Teil 1 – Kosmo lacht erst)?
  /// Dann gibt es noch kein „Weiter“.
  bool get folgeLaueft =>
      _gewaehlt != null && !_gewaehlt!.gesund && _folgeSchritt < 2;

  /// Die Stimmung jeder Runde in Runden-Reihenfolge (`null` = offen).
  List<KosmoStimmung?> get stimmungen => List.unmodifiable(_stimmungen);

  /// Fehlversuche dieser Sitzung (Süßigkeiten).
  int get fehler => _fehler;

  /// Zahl der Runden mit Zahnweh (Süßigkeit gewählt).
  int get zahnwehRunden =>
      _stimmungen.where((s) => s == KosmoStimmung.zahnweh).length;

  /// Zahl der Runden, in denen Kosmo froh wurde (gesund gewählt).
  int get frohRunden =>
      _stimmungen.where((s) => s == KosmoStimmung.froh).length;

  /// Kosmos Stimmung am Ende (für die Feier): Mehr Zahnweh-Runden als frohe
  /// → [KosmoStimmung.zahnweh], sonst [KosmoStimmung.froh] – bei Gleichstand
  /// sieht Kosmo nach dem letzten Teller aus. Vor dem Ende: [stimmung].
  KosmoStimmung get endStimmung {
    if (_phase != KosmoHungerPhase.geschafft) return _stimmung;
    if (zahnwehRunden > frohRunden) return KosmoStimmung.zahnweh;
    if (frohRunden > zahnwehRunden) return KosmoStimmung.froh;
    return _stimmung;
  }

  /// Sterne des Durchlaufs (1–3 nach `geschafft`, sonst 0).
  int get sterne => _sterne;

  /// Startet das Spiel: Die Teller lassen sich wählen.
  void start() {
    if (_phase != KosmoHungerPhase.intro) return;
    _phase = KosmoHungerPhase.spielen;
    notifyListeners();
  }

  /// Das Kind tippt einen Teller an. Ein gesunder macht Kosmo froh; ein
  /// süßer lässt ihn erst lachen (Teil 1) und zählt als Fehlversuch – die
  /// Zahnweh kommen mit [folgeTeil2]. Ein zweiter Tipp in derselben Runde
  /// ändert nichts.
  KosmoHungerErgebnis waehlen(Snack snack) {
    if (_phase != KosmoHungerPhase.spielen || _gewaehlt != null) {
      return KosmoHungerErgebnis.geschlossen;
    }
    if (!_teller.contains(snack)) return KosmoHungerErgebnis.geschlossen;
    _gewaehlt = snack;
    _stimmung = KosmoStimmung.froh;
    _folgeSchritt = 0;
    if (snack.gesund) {
      _stimmungen.add(KosmoStimmung.froh);
      notifyListeners();
      return KosmoHungerErgebnis.gesund;
    }
    _fehler++;
    _folgeSchritt = 1;
    _stimmungen.add(KosmoStimmung.zahnweh);
    notifyListeners();
    return KosmoHungerErgebnis.suess;
  }

  /// Der zweite Teil der Folge einer Süßigkeit: Kosmo bekommt Zahnweh.
  /// Aufruf nur, nachdem eine Süßigkeit gewählt wurde und noch kein zweiter
  /// Teil steht; sonst ändert der Aufruf nichts.
  void folgeTeil2() {
    if (_phase != KosmoHungerPhase.spielen) return;
    if (_gewaehlt == null || _gewaehlt!.gesund || _folgeSchritt != 1) return;
    _folgeSchritt = 2;
    _stimmung = KosmoStimmung.zahnweh;
    notifyListeners();
  }

  /// „Weiter“ nach einer Folge: Die nächste Runde beginnt (Kosmo hat wieder
  /// Hunger, frische Teller), nach der letzten Runde ist der Ort geschafft.
  /// Solange die Folge einer Süßigkeit noch läuft, gibt es kein Weiter.
  KosmoHungerWeiterErgebnis weiter() {
    if (_phase != KosmoHungerPhase.spielen || _gewaehlt == null) {
      return KosmoHungerWeiterErgebnis.geschlossen;
    }
    if (folgeLaueft) return KosmoHungerWeiterErgebnis.geschlossen;
    if (!letzteRunde) {
      _neueRunde(_runde + 1);
      notifyListeners();
      return KosmoHungerWeiterErgebnis.naechsteRunde;
    }
    _phase = KosmoHungerPhase.geschafft;
    _sterne = GameState.sterneFuerFehler(_fehler);
    notifyListeners();
    return KosmoHungerWeiterErgebnis.geschafft;
  }

  /// „Nochmal“ – aus der Feier: ein neues Spiel mit frischen Tellern, gleich
  /// im Spiel (das Kind kennt die Regel); Fehlversuche und Sterne stehen
  /// wieder am Anfang. Im Intro und im laufenden Spiel ändert ein Tipp
  /// nichts.
  void nochmal() {
    if (_phase != KosmoHungerPhase.geschafft) return;
    _neueRunde(1);
    _phase = KosmoHungerPhase.spielen;
    notifyListeners();
  }

  /// Beginnt die Runde [runde] (1-basiert): zufällig so viele gesunde Teller
  /// und Süßigkeiten, wie die Stufe verlangt, gemischt; Kosmo hat Hunger,
  /// nichts ist gewählt.
  void _neueRunde(int runde) {
    _runde = runde;
    final gesunde = [...KosmoHungerVorrat.gesunde]..shuffle(_random);
    final suesses = [...KosmoHungerVorrat.suesses]..shuffle(_random);
    _teller = [...gesunde.take(werte.gesund), ...suesses.take(werte.suess)]
      ..shuffle(_random);
    _gewaehlt = null;
    _stimmung = KosmoStimmung.hunger;
    _folgeSchritt = 0;
    if (runde == 1) {
      _stimmungen.clear();
      _fehler = 0;
      _sterne = 0;
    }
  }
}
