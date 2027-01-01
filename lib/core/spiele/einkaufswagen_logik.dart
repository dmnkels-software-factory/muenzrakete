/// Zustand und Regeln des Einkaufswagens (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP5; Entwurf Abschnitt 3 „EinkaufswagenZustand“ und
/// Abschnitt 4 „Einkaufswagen“).
///
/// Reine Logik ohne UI: Das Kind kauft mit begrenztem Geld
/// ([EinkaufswagenWerte.budgetCent]) im Laden ein. Im Regal liegen
/// [EinkaufswagenWerte.artikel] Waren – Lebensmittel für den Einkaufszettel
/// und Wünsche (Bonbon, Ball …) –, [EinkaufswagenWerte.benoetigt] davon
/// stehen auf dem Zettel. Ein Tipp auf eine Regal-Ware legt sie in den Wagen
/// ([EinkaufswagenErgebnis.rein]), ein Tipp auf eine Ware im Wagen legt sie
/// zurück ins Regal ([EinkaufswagenErgebnis.raus] – das Umplanen). Die Summe
/// im Wagen ([summeCent]) darf das Budget nicht übersteigen
/// ([ueberBudget]); die Preise sind so gestellt, dass der ganze Zettel immer
/// ins Budget passt, aber kein Wunsch zusätzlich dazu – wer einen Wunsch in
/// den Wagen legt, kommt über das Budget und muss umplanen. Ein Wunsch im
/// Wagen zählt als Fehlversuch (Kosmo erklärt ohne Vorwurf), ebenso jeder
/// Kassen-Besuch, der zu früh kommt ([EinkaufswagenKassenErgebnis.zuTeuer]
/// oder [EinkaufswagenKassenErgebnis.fehltNoch]). Die Kasse beendet den
/// Einkauf, wenn alles vom Zettel im Wagen liegt und das Geld reicht – Sterne
/// nach der Regel des Spielstands (`GameState.sterneFuerFehler`).
///
/// Welche Waren im Regal stehen und was sie kosten, kommt ausschließlich aus
/// dem injizierten [Random] (im Test mit festem Seed, in der App ohne).
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../state/game_state.dart';
import 'welt3_schwierigkeit.dart';

/// Abschnitt des Einkaufswagens.
enum EinkaufswagenPhase {
  /// Kosmo erklärt den Einkauf, das Kind startet mit „Los!“.
  intro,

  /// Das Kind legt Waren in den Wagen und zurück; der Kassen-Knopf ist da.
  spielen,

  /// Alles vom Zettel ist im Wagen und das Geld reicht – Feier.
  geschafft,
}

/// Ergebnis eines Tippens auf eine Ware.
enum EinkaufswagenErgebnis {
  /// Die Ware lag im Regal und liegt jetzt im Wagen.
  rein,

  /// Die Ware lag im Wagen und liegt jetzt wieder im Regal.
  raus,

  /// In dieser Phase oder mit dieser Ware passiert nichts.
  geschlossen,
}

/// Ergebnis des Kassen-Knopfs.
enum EinkaufswagenKassenErgebnis {
  /// Alles vom Zettel im Wagen, das Geld reicht – der Ort ist geschafft.
  geschafft,

  /// Die Summe im Wagen übersteigt das Budget – das Kind muss umplanen.
  zuTeuer,

  /// Es fehlt noch etwas vom Zettel – Kosmo zeigt auf die Lücke.
  fehltNoch,

  /// In dieser Phase gibt es keine Kasse.
  geschlossen,
}

/// Eine Ware des Ladens: ein Bild und ihr Name.
class Ware {
  const Ware({required this.id, required this.name, this.bild});

  /// Stabile ID (Schlüssel der Kachel, `einkaufswagen_ware_<id>`) –
  /// zugleich der Name der Bild-Datei, wenn [bild] nicht gesetzt ist.
  final String id;

  /// Kindgerechter Name (Semantik der Kachel, Kosmo-Sätze).
  final String name;

  /// Name der Bild-Datei unter `assets/images/` ohne Endung; `null` → [id].
  final String? bild;

  /// Pfad der Bild-Datei im Asset-Bündel.
  String get asset => 'assets/images/${bild ?? id}.png';

  @override
  bool operator ==(Object other) =>
      other is Ware && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);

  @override
  String toString() => 'Ware($id)';
}

/// Der Vorrat des Ladens: Lebensmittel, die auf den Einkaufszettel kommen
/// können, und Wünsche, die nie auf dem Zettel stehen. Die Bilder entstehen
/// mit tools/gen_welt3_bilder.dart (AP5) bzw. nutzen vorhandene Dateien
/// (Apfel, Ball, Eis).
abstract final class EinkaufswagenVorrat {
  EinkaufswagenVorrat._();

  static const Ware brot = Ware(id: 'brot', name: 'Brot');
  static const Ware milch = Ware(id: 'milch', name: 'Milch');
  static const Ware kaese = Ware(id: 'kaese', name: 'Käse');
  static const Ware banane = Ware(id: 'banane', name: 'Banane');
  static const Ware tomate = Ware(id: 'tomate', name: 'Tomate');
  static const Ware eier = Ware(id: 'eier', name: 'Eier');
  static const Ware saft = Ware(id: 'saft', name: 'Saft');
  static const Ware apfel = Ware(id: 'apfel', name: 'Apfel');
  static const Ware bonbon = Ware(id: 'bonbon', name: 'Bonbon');
  static const Ware schokolade = Ware(id: 'schokolade', name: 'Schokolade');
  static const Ware keks = Ware(id: 'keks', name: 'Keks');
  static const Ware ball = Ware(id: 'ball', name: 'Ball');
  static const Ware eis = Ware(id: 'eis', name: 'Eis');

  /// Lebensmittel: der Vorrat, aus dem der Zufall den Zettel zieht.
  static const List<Ware> lebensmittel = [
    brot,
    milch,
    kaese,
    banane,
    tomate,
    eier,
    saft,
    apfel,
  ];

  /// Wünsche: der Vorrat der Waren, die nicht auf dem Zettel stehen.
  static const List<Ware> wuensche = [bonbon, schokolade, keks, ball, eis];

  /// Alles, was im Regal liegen kann.
  static const List<Ware> alle = [...lebensmittel, ...wuensche];

  /// Die Ware mit der [id] – `null`, wenn es sie nicht gibt.
  static Ware? finde(String id) {
    for (final ware in alle) {
      if (ware.id == id) return ware;
    }
    return null;
  }
}

/// Höchstpreis eines Wunsches je Budget (ganze Euro): klein genug, dass
/// jedes Budget einen Wunschträger findet, groß genug, dass ein Wunsch
/// ins Auge fällt.
int _maxWunschPreis(int budgetCent) => switch (budgetCent) {
  >= 1200 => 800,
  >= 800 => 500,
  _ => 300,
};

/// Zustand des Einkaufswagens einer Sitzung (flüchtig, nichts davon wird
/// gespeichert – nur das Ergebnis geht über den Spielstand).
class EinkaufswagenZustand extends ChangeNotifier {
  EinkaufswagenZustand({required this.werte, Random? random})
  : assert(
        werte.benoetigt >= 1 &&
            werte.benoetigt <= EinkaufswagenVorrat.lebensmittel.length,
        'So viele Lebensmittel gibt es nicht: $werte',
      ),
      assert(
        werte.wuensche >= 1 &&
            werte.wuensche <= EinkaufswagenVorrat.wuensche.length,
        'Mindestens ein und höchstens so viele Wünsche wie der Vorrat hat: '
        '$werte',
      ),
      assert(
        werte.budgetCent > werte.benoetigt * 100,
        'Das Budget muss mehr als einen Euro je Zettel-Artikel hergeben: $werte',
      ),
      _random = random ?? Random() {
    _neueRunde();
  }

  /// Die Werte der Altersstufe (Budget, Zahl der Waren, Zahl der
  /// Zettel-Artikel).
  final EinkaufswagenWerte werte;

  /// Quelle von Zettel, Regal-Auswahl, Reihenfolge und Preisen.
  final Random _random;

  EinkaufswagenPhase _phase = EinkaufswagenPhase.intro;

  /// Die Waren im Regal in Regal-Reihenfolge.
  List<Ware> _regal = const [];

  /// Die Waren auf dem Einkaufszettel in Zettel-Reihenfolge.
  List<Ware> _zettel = const [];

  /// Preise je Waren-ID in Cent.
  Map<String, int> _preise = const {};

  /// Die Waren im Wagen in der Reihenfolge des Einlegens.
  List<Ware> _korb = [];

  int _fehler = 0;
  int _sterne = 0;

  EinkaufswagenPhase get phase => _phase;

  /// Die Waren im Regal in Regal-Reihenfolge.
  List<Ware> get regal => _regal;

  /// Die Waren auf dem Einkaufszettel in Zettel-Reihenfolge.
  List<Ware> get zettel => _zettel;

  /// Die Waren im Wagen in der Reihenfolge des Einlegens.
  List<Ware> get korb => List.unmodifiable(_korb);

  /// Fehlversuche dieser Runde (Wünsche im Wagen, Kasse zu früh).
  int get fehler => _fehler;

  /// Sterne des Durchlaufs (1–3 nach `geschafft`, sonst 0).
  int get sterne => _sterne;

  /// Der Preis der Ware in Cent (0 für eine unbekannte Ware).
  int preis(Ware ware) => _preise[ware.id] ?? 0;

  /// Steht die Ware auf dem Einkaufszettel?
  bool istNoetig(Ware ware) => _zettel.any((w) => w.id == ware.id);

  /// Liegt die Ware schon im Wagen?
  bool istImKorb(Ware ware) => _korb.any((w) => w.id == ware.id);

  /// Summe der Waren im Wagen in Cent.
  int get summeCent => _korb.fold(0, (summe, w) => summe + preis(w));

  /// Was vom Budget übrig bleibt (budgetCent − [summeCent]); negativ, wenn
  /// der Wagen mehr kostet als das Budget.
  int get restCent => werte.budgetCent - summeCent;

  /// Kostet der Wagen mehr als das Budget?
  bool get ueberBudget => restCent < 0;

  /// Liegt alles vom Zettel im Wagen?
  bool get allesNoetigeDrin => _zettel.every(istImKorb);

  /// Summe der Zettel-Waren in Cent (passt immer ins Budget).
  int get zettelSummeCent =>
      _zettel.fold(0, (summe, w) => summe + preis(w));

  /// Startet den Einkauf: Die Waren lassen sich in den Wagen legen.
  void start() {
    if (_phase != EinkaufswagenPhase.intro) return;
    _phase = EinkaufswagenPhase.spielen;
    notifyListeners();
  }

  /// Das Kind tippt eine Regal-Ware an: Sie wandert in den Wagen. Ein
  /// Wunsch (nicht auf dem Zettel) zählt als Fehlversuch, bleibt aber im
  /// Wagen – so erlebt das Kind, dass das Geld dann nicht reicht.
  EinkaufswagenErgebnis legen(Ware ware) {
    if (_phase != EinkaufswagenPhase.spielen) {
      return EinkaufswagenErgebnis.geschlossen;
    }
    if (!_regal.contains(ware) || istImKorb(ware)) {
      return EinkaufswagenErgebnis.geschlossen;
    }
    _korb.add(ware);
    if (!istNoetig(ware)) _fehler++;
    notifyListeners();
    return EinkaufswagenErgebnis.rein;
  }

  /// Das Kind tippt eine Ware im Wagen an: Sie liegt wieder im Regal –
  /// das Umplanen, wenn das Geld nicht reicht.
  EinkaufswagenErgebnis zuruecklegen(Ware ware) {
    if (_phase != EinkaufswagenPhase.spielen) {
      return EinkaufswagenErgebnis.geschlossen;
    }
    if (!istImKorb(ware)) return EinkaufswagenErgebnis.geschlossen;
    _korb.removeWhere((w) => w.id == ware.id);
    notifyListeners();
    return EinkaufswagenErgebnis.raus;
  }

  /// Der Kassen-Knopf: Kostet der Wagen mehr als das Budget, muss das Kind
  /// umplanen ([EinkaufswagenKassenErgebnis.zuTeuer]); fehlt etwas vom
  /// Zettel, zeigt Kosmo auf die Lücke – beides zählt als Fehlversuch.
  /// Liegt alles vom Zettel im Wagen und das Geld reicht, ist der Ort
  /// geschafft (Sterne über die Fehlversuche).
  EinkaufswagenKassenErgebnis kasse() {
    if (_phase != EinkaufswagenPhase.spielen) {
      return EinkaufswagenKassenErgebnis.geschlossen;
    }
    if (ueberBudget) {
      _fehler++;
      notifyListeners();
      return EinkaufswagenKassenErgebnis.zuTeuer;
    }
    if (!allesNoetigeDrin) {
      _fehler++;
      notifyListeners();
      return EinkaufswagenKassenErgebnis.fehltNoch;
    }
    _phase = EinkaufswagenPhase.geschafft;
    _sterne = GameState.sterneFuerFehler(_fehler);
    notifyListeners();
    return EinkaufswagenKassenErgebnis.geschafft;
  }

  /// „Nochmal“ – aus der Feier: ein neuer Einkauf mit frischem Regal und
  /// Preisen, gleich im Spiel (das Kind kennt die Regel); Fehlversuche und
  /// Sterne stehen wieder am Anfang. Im Intro und im laufenden Spiel ändert
  /// ein Tipp nichts.
  void nochmal() {
    if (_phase != EinkaufswagenPhase.geschafft) return;
    _neueRunde();
    _phase = EinkaufswagenPhase.spielen;
    notifyListeners();
  }

  /// Legt einen neuen Einkauf an: zufällige Lebensmittel auf dem Zettel,
  /// zufällige Wünsche dazu, das Regal gemischt. Die Preise: Der Zettel
  /// kostet zwischen einem Euro je Artikel und einem Euro unter dem Budget,
  /// verteilt per Zufall; jeder Wunsch kostet mindestens so viel, dass er
  /// mit dem ganzen Zettel das Budget sprengt – und höchstens
  /// [_maxWunschPreis].
  void _neueRunde() {
    final lebensmittel = [...EinkaufswagenVorrat.lebensmittel]..shuffle(_random);
    final wuensche = [...EinkaufswagenVorrat.wuensche]..shuffle(_random);
    final noetige = lebensmittel.take(werte.benoetigt).toList();
    final rest = wuensche.take(werte.wuensche).toList();

    final budget = werte.budgetCent;
    final zettelSumme =
        100 *
        (werte.benoetigt +
            _random.nextInt(budget ~/ 100 - werte.benoetigt));
    final preise = <String, int>{
      for (final ware in noetige) ware.id: 100,
    };
    var uebrig = zettelSumme - 100 * werte.benoetigt;
    while (uebrig > 0) {
      final ware = noetige[_random.nextInt(noetige.length)];
      preise[ware.id] = preise[ware.id]! + 100;
      uebrig -= 100;
    }
    final minWunsch = budget - zettelSumme + 100;
    final maxWunsch = _maxWunschPreis(budget);
    assert(
      minWunsch <= maxWunsch,
      'Kein Wunsch-Preis zwischen $minWunsch und $maxWunsch möglich '
      '(Zettel $zettelSumme, Budget $budget): $werte',
    );
    for (final ware in rest) {
      preise[ware.id] =
          100 * (minWunsch ~/ 100 + _random.nextInt(maxWunsch ~/ 100 - minWunsch ~/ 100 + 1));
    }

    _zettel = noetige;
    _preise = preise;
    _regal = [...noetige, ...rest]..shuffle(_random);
    _korb = [];
    _fehler = 0;
    _sterne = 0;
  }
}
