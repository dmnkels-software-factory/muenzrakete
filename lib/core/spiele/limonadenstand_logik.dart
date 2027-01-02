/// Zustand und Regeln des Limonadenstands auf dem Fleißstern (Issue „Sechs
/// neue Welten mit 18 Minispielen“, AP12 „Limonadenstand“; Entwurf Abschnitt
/// 3 „LimonadenZustand“ und Abschnitt 4 „Limonadenstand“).
///
/// Reine Logik ohne UI: Das Kind führt einen Limonadenstand in drei Schritten
/// – **einkaufen** (Krüge zum Krugpreis kaufen, jeder füllt eine feste Zahl
/// Becher), **Preis festlegen** (Becherpreis in der Spanne der Altersstufe,
/// Plus/Minus) und **verkaufen** (die Kunden der Schlange werden einer nach
/// dem anderen bedient: Wer genug Geld dabei hat, kauft einen Becher – die
/// Münzen wandern in die Kasse; wem der Becher zu teuer ist oder wer vor
/// einem leeren Krug steht, geht ohne Kauf). Am Ende steht der Gewinn: die
/// Einnahmen der Kasse minus das für die Krüge ausgegebene Geld – als
/// Betrag ([gewinnCent]), positiv (Gewinn), null (Gleichstand) oder negativ
/// (Verlust). Gewinn und Gleichstand schaffen den Ort (Sterne nach
/// [LimonadenRegeln.sterneFuerGewinn]); ein Verlust bietet „Nochmal“ an –
/// mit derselben Schlange, damit das Kind den Plan ändern kann.
///
/// Die Kunden (Geldbündel und Bild) zieht der injizierte [Random] (im Test
/// mit festem Seed, in der App ohne); die Logik hat keinen Timer.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'welt5_schwierigkeit.dart';

/// Abschnitt des Spiels.
enum LimonadenPhase {
  /// Kosmo erklärt; das Kind startet mit „Los!“.
  intro,

  /// Krüge kaufen (Plus/Minus).
  einkaufen,

  /// Becherpreis festlegen (Plus/Minus).
  preis,

  /// Kunden bedienen – einer nach dem anderen.
  verkaufen,

  /// Alle Kunden bedient, Gewinn oder Gleichstand – Feier.
  geschafft,

  /// Alle Kunden bedient, Verlust – Kosmo bietet „Nochmal“ an.
  nochmal,
}

/// Wie ein Kunde gegangen ist.
enum KundenAusgang {
  /// Er hatte genug Geld und bekam einen Becher – die Münzen sind in der
  /// Kasse.
  kauft,

  /// Sein Geld reichte für den Becherpreis nicht – er ging ohne Kauf.
  zuTeuer,

  /// Die Krüge waren leer – er ging ohne Kauf.
  ausverkauft,
}

/// Ein Kunde der Schlange: das Geld, das er dabei hat ([geldCent]), und sein
/// Bild ([bild], Index in die Kunden-Bilder des Screens).
class Kunde {
  const Kunde({required this.geldCent, required this.bild});

  /// Zahlungsbereitschaft (Cent): kauft, wenn der Becherpreis höchstens so
  /// viel ist.
  final int geldCent;

  /// Nummer des Kunden-Bildes (0 … 3) – benachbarte Kunden sind ohne Lesen
  /// unterscheidbar.
  final int bild;

  @override
  bool operator ==(Object other) =>
      other is Kunde && other.geldCent == geldCent && other.bild == bild;

  @override
  int get hashCode => Object.hash(geldCent, bild);

  @override
  String toString() => 'Kunde($geldCent Cent, Bild $bild)';
}

/// Zustand des Limonadenstands einer Runde (flüchtig, nichts davon wird
/// gespeichert – nur das Ergebnis geht über den Spielstand).
class LimonadenZustand extends ChangeNotifier {
  LimonadenZustand({required this.werte, Random? random})
    : _random = random ?? Random() {
    _kundenZiehen();
    _preisCent = werte.preisMinCent;
  }

  /// Die Werte der Altersstufe.
  final LimonadenWerte werte;

  final Random _random;

  /// Zahl der verschiedenen Kunden-Bilder (kunde_1 … kunde_4).
  static const int kundenBilder = 4;

  LimonadenPhase _phase = LimonadenPhase.intro;

  /// Die Schlange in Bedien-Reihenfolge (der erste ist der vorderste).
  List<Kunde> _kunden = const [];

  /// Gekaufte Krüge – mindestens einer, sonst gibt es nichts zu verkaufen.
  int _kruege = 1;

  /// Der gewählte Becherpreis (Cent).
  late int _preisCent;

  /// Zahl der schon bedienten Kunden (der Index des nächsten).
  int _bedient = 0;

  /// Zahl der verkauften Becher.
  int _verkauft = 0;

  /// Einnahmen der Kasse (Cent).
  int _einnahmenCent = 0;

  /// Wie jeder bediente Kunde gegangen ist (in Bedien-Reihenfolge).
  final List<KundenAusgang> _ausgaenge = [];

  /// Der Ausgang des zuletzt bedienten Kunden (für die Rückmeldung); `null`,
  /// solange niemand bedient wurde.
  KundenAusgang? _letzterAusgang;

  int _sterne = 0;

  LimonadenPhase get phase => _phase;

  /// Die Schlange in Bedien-Reihenfolge.
  List<Kunde> get kunden => List.unmodifiable(_kunden);

  /// Die gekauften Krüge.
  int get kruege => _kruege;

  /// Das für die Krüge ausgegebene Geld (Cent).
  int get ausgabenCent => _kruege * werte.krugCent;

  /// Zahl der verkauften Becher.
  int get verkauft => _verkauft;

  /// Alle Becher, die die Krüge füllen.
  int get becherGesamt => werte.becherFuer(_kruege);

  /// Die noch vollen Becher.
  int get becherUebrig => becherGesamt - _verkauft;

  /// Der gewählte Becherpreis (Cent).
  int get preisCent => _preisCent;

  /// Zahl der bedienten Kunden.
  int get bedient => _bedient;

  /// Der nächste Kunde an der Reihe; `null`, wenn alle bedient sind.
  Kunde? get naechsterKunde => _bedient < _kunden.length ? _kunden[_bedient] : null;

  /// Wie der Kunde an der Stelle [index] gegangen ist; `null`, wenn er noch
  /// nicht bedient wurde.
  KundenAusgang? ausgang(int index) => index < _ausgaenge.length ? _ausgaenge[index] : null;

  /// Der Ausgang des zuletzt bedienten Kunden.
  KundenAusgang? get letzterAusgang => _letzterAusgang;

  /// Einnahmen der Kasse (Cent): verkauft Becher × Becherpreis.
  int get einnahmenCent => _einnahmenCent;

  /// Gewinn der Runde (Cent): Einnahmen minus Ausgaben – positiv, null oder
  /// negativ.
  int get gewinnCent => _einnahmenCent - ausgabenCent;

  /// Ist die Runde mit einem Verlust geendet?
  bool get verlust => gewinnCent < 0;

  /// Sterne der Runde (2–3 nach `geschafft`, sonst 0).
  int get sterne => _sterne;

  /// Kann der Kunde [kunde] einen Becher zum aktuellen Preis bezahlen?
  bool kannBezahlen(Kunde kunde) => kunde.geldCent >= _preisCent;

  /// Wie viele Kunden die Becher zum aktuellen Preis bezahlen könnten –
  /// unabhängig davon, ob genug Becher da sind.
  int get zahlendeKunden => _kunden.where(kannBezahlen).length;

  /// Läuft das Einkaufen (Plus/Minus möglich)?
  bool get amEinkaufen => _phase == LimonadenPhase.einkaufen;

  /// Läuft das Preis festlegen (Plus/Minus möglich)?
  bool get amPreisFestlegen => _phase == LimonadenPhase.preis;

  /// Darf ein weiterer Krug gekauft werden (Geld reicht, Max nicht erreicht)?
  bool get kannKrugPlus =>
      _phase == LimonadenPhase.einkaufen && _kruege < werte.maxKruege;

  /// Darf ein Krug zurückgegeben werden (mindestens einer bleibt)?
  bool get kannKrugMinus => _phase == LimonadenPhase.einkaufen && _kruege > 1;

  /// Darf der Preis erhöht bzw. gesenkt werden (innerhalb der Spanne)?
  bool get kannPreisPlus =>
      _phase == LimonadenPhase.preis && _preisCent + werte.preisSchrittCent <= werte.preisMaxCent;
  bool get kannPreisMinus =>
      _phase == LimonadenPhase.preis && _preisCent - werte.preisSchrittCent >= werte.preisMinCent;

  /// „Los!“: Das Einkaufen beginnt. Nur aus dem Intro.
  void start() {
    if (_phase != LimonadenPhase.intro) return;
    _phase = LimonadenPhase.einkaufen;
    notifyListeners();
  }

  /// Ein Krug mehr – im Einkauf, solange das Startkapital reicht.
  void krugPlus() {
    if (!kannKrugPlus) return;
    _kruege++;
    notifyListeners();
  }

  /// Ein Krug weniger – im Einkauf, mindestens einer bleibt.
  void krugMinus() {
    if (!kannKrugMinus) return;
    _kruege--;
    notifyListeners();
  }

  /// „Weiter“: vom Einkauf zur Preiswahl, von der Preiswahl zum Verkauf.
  void weiter() {
    if (_phase == LimonadenPhase.einkaufen) {
      _phase = LimonadenPhase.preis;
    } else if (_phase == LimonadenPhase.preis) {
      _phase = LimonadenPhase.verkaufen;
      _letzterAusgang = null;
    } else {
      return;
    }
    notifyListeners();
  }

  /// Der Becherpreis um einen Schritt höher (in der Spanne der Stufe).
  void preisPlus() {
    if (!kannPreisPlus) return;
    _preisCent += werte.preisSchrittCent;
    notifyListeners();
  }

  /// Der Becherpreis um einen Schritt niedriger (in der Spanne der Stufe).
  void preisMinus() {
    if (!kannPreisMinus) return;
    _preisCent -= werte.preisSchrittCent;
    notifyListeners();
  }

  /// Das Kind bedient den nächsten Kunden: Hat er genug Geld und ist ein
  /// Becher voll, kauft er ([KundenAusgang.kauft]) – der Becherpreis wandert
  /// in die Kasse, ein Becher weniger. Reicht sein Geld nicht, geht er
  /// ([KundenAusgang.zuTeuer]); sind die Krüge leer, geht er ebenfalls
  /// ([KundenAusgang.ausverkauft]). War er der letzte, steht das Ergebnis:
  /// Gewinn oder Gleichstand → `geschafft` (Sterne nach dem Gewinn), Verlust
  /// → `nochmal`. Ohne nächsten Kunden `null`.
  KundenAusgang? kundeBedienen() {
    if (_phase != LimonadenPhase.verkaufen) return null;
    final kunde = naechsterKunde;
    if (kunde == null) return null;
    final KundenAusgang ausgang;
    if (becherUebrig == 0) {
      ausgang = KundenAusgang.ausverkauft;
    } else if (!kannBezahlen(kunde)) {
      ausgang = KundenAusgang.zuTeuer;
    } else {
      ausgang = KundenAusgang.kauft;
      _verkauft++;
      _einnahmenCent += _preisCent;
    }
    _ausgaenge.add(ausgang);
    _letzterAusgang = ausgang;
    _bedient++;
    if (_bedient == _kunden.length) {
      _sterne = LimonadenRegeln.sterneFuerGewinn(gewinnCent);
      _phase = _sterne == 0 ? LimonadenPhase.nochmal : LimonadenPhase.geschafft;
    }
    notifyListeners();
    return ausgang;
  }

  /// „Nochmal“ nach einem Verlust: eine neue Runde im Intro – Krüge, Preis
  /// und Kasse am Anfang, **dieselbe Schlange** (das Kind kann seinen Plan
  /// ändern). Nur aus der Nochmal-Phase; im laufenden Spiel ändert ein Tipp
  /// nichts.
  void nochmal() {
    if (_phase != LimonadenPhase.nochmal) return;
    _neueRunde(kundenNeu: false);
    notifyListeners();
  }

  /// „Nochmal“ in der Feier: eine neue Runde im Intro mit neuer Schlange.
  void neu() {
    if (_phase != LimonadenPhase.geschafft) return;
    _neueRunde(kundenNeu: true);
    notifyListeners();
  }

  void _neueRunde({required bool kundenNeu}) {
    _phase = LimonadenPhase.intro;
    _kruege = 1;
    _preisCent = werte.preisMinCent;
    _bedient = 0;
    _verkauft = 0;
    _einnahmenCent = 0;
    _ausgaenge.clear();
    _letzterAusgang = null;
    _sterne = 0;
    if (kundenNeu) _kundenZiehen();
  }

  /// Zieht die Schlange: je Kunde eines der Geldbündel der Stufe aus dem
  /// Zufall, die Bilder wechseln durch (benachbarte Kunden sind
  /// unterscheidbar).
  void _kundenZiehen() {
    final buendel = werte.zahlungsbereitschaftCent;
    _kunden = List<Kunde>.generate(
      werte.kunden,
      (i) => Kunde(geldCent: buendel[_random.nextInt(buendel.length)], bild: i % kundenBilder),
      growable: false,
    );
  }
}
