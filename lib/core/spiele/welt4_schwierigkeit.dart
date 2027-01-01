/// Schwierigkeit der Minispiele des Schnäppchen-Sterns (Welt 4) nach Alter
/// (Issue „Sechs neue Welten mit 18 Minispielen“, AP7 bis AP9; Werte aus
/// Tabelle 1 der Spezifikation, Spalte 1–3 über `tabelle_stufe.dart`).
///
/// Reine Daten ohne UI: Die Spiele lesen beim Start die Werte ihrer Stufe aus
/// dem [SchwierigkeitsProfil] des Kindes und kennen selbst keine Zahlen.
library;

import '../state/alter_stufe.dart';

/// Werte von „Zwei Läden“ für eine Altersstufe (Tabelle 1, Zeile „Zwei
/// Läden“; AP7).
///
/// Das Kind vergleicht [vergleiche] Mal dieselbe Ware in zwei Läden. Der
/// günstigere Preis liegt zwischen [minCent] und [maxCent] minus
/// [minUnterschiedCent]; der andere Laden verlangt mindestens
/// [minUnterschiedCent] mehr. Mehr Stufe heißt mehr Vergleiche, größere
/// Beträge und (ab Stufe 3) feinere Unterschiede – die Regel (der Laden mit
/// den wenigsten Münzen ist der günstigere) bleibt dieselbe.
class ZweiLaedenWerte {
  const ZweiLaedenWerte({
    required this.vergleiche,
    required this.minCent,
    required this.maxCent,
    required this.minUnterschiedCent,
  });

  /// Zahl der Vergleiche (Warewechsel) je Spiel: 3 / 4 / 4.
  final int vergleiche;

  /// Kleinster vorkommender Preis in Cent: 1 €.
  final int minCent;

  /// Größter vorkommender Preis in Cent (im teureren Laden): 5 / 10 / 20 €.
  final int maxCent;

  /// Kleinster Preisunterschied der beiden Läden in Cent: 1 / 1 / 0,50 €.
  final int minUnterschiedCent;

  /// Schritt, in dem die Preise liegen (Cent): ganze Euro in den Stufen 1–2
  /// (gezählt, nicht gerechnet), 50 ct ab Stufe 3.
  int get schrittCent => minUnterschiedCent >= 100 ? 100 : minUnterschiedCent;

  /// Größter vorkommender Preisunterschied (Cent): Der teure Laden höchstens
  /// bei [maxCent].
  int get maxUnterschiedCent => maxCent - minCent - minUnterschiedCent;

  @override
  bool operator ==(Object other) =>
      other is ZweiLaedenWerte &&
      other.vergleiche == vergleiche &&
      other.minCent == minCent &&
      other.maxCent == maxCent &&
      other.minUnterschiedCent == minUnterschiedCent;

  @override
  int get hashCode =>
      Object.hash(vergleiche, minCent, maxCent, minUnterschiedCent);

  @override
  String toString() =>
      'ZweiLaedenWerte($vergleiche Vergleiche, $minCent–$maxCent Cent, '
      'Unterschied ab $minUnterschiedCent Cent)';
}

/// Zwei-Läden-Regeln: die Werte je Altersstufe.
abstract final class ZweiLaedenRegeln {
  ZweiLaedenRegeln._();

  /// Tabelle 1, Zeile „Zwei Läden“: Stufe 1 „3 Vergleiche, 1–5 €,
  /// Unterschied ≥ 1 €“, Stufe 2 „4 Vergleiche, 1–10 €, ≥ 1 €“, Stufe 3
  /// „4 Vergleiche, 1–20 €, ≥ 50 ct“. In jeder Stufe ist der Preisbereich
  /// breit genug für mindestens zwei Unterschieds-Stufen – das Kind muss
  /// zählen (bzw. ab Stufe 3 die Ziffern lesen), nicht nur raten.
  static const Map<Altersstufe, ZweiLaedenWerte> werte = {
    Altersstufe.jahr6bis7: ZweiLaedenWerte(
      vergleiche: 3,
      minCent: 100,
      maxCent: 500,
      minUnterschiedCent: 100,
    ),
    Altersstufe.jahr8bis9: ZweiLaedenWerte(
      vergleiche: 4,
      minCent: 100,
      maxCent: 1000,
      minUnterschiedCent: 100,
    ),
    Altersstufe.jahr10: ZweiLaedenWerte(
      vergleiche: 4,
      minCent: 100,
      maxCent: 2000,
      minUnterschiedCent: 50,
    ),
  };

  /// Die Zwei-Läden-Werte der Stufe von [stufe].
  static ZweiLaedenWerte fuer(Altersstufe stufe) => werte[stufe]!;
}

/// Werte von „Große oder kleine Packung“ für eine Altersstufe (Tabelle 1,
/// Zeile „Große oder kleine Packung“: 3 / 4 / 5 Vergleiche; AP8). Die
/// Beträge füllt die Spezifikation nach ihrer Begründung („bis Stufe 2 alle
/// Beträge unter 10 € in ganzen Euro, gezählt, nicht gerechnet; ab Stufe 3
/// größere Beträge und feinere Unterschiede“) – hier als Annahme festgelegt.
///
/// Das Kind vergleicht [vergleiche] Mal zwei Packungen derselben Ware (eine
/// große mit mehr Stücken, eine kleine mit weniger) über den Preis **je
/// Stück**: Er liegt zwischen [minStueckCent] und [maxStueckCent] in
/// Schritten von 50 ct (die halbe Münze ist erlaubt, Entwurf Abschnitt 4),
/// die beiden Packungen eines Vergleichs unterscheiden sich um mindestens
/// [minUnterschiedCent], und kein Gesamtpreis (Stückzahl × Stückpreis)
/// übersteigt [maxCent]. Die Stückzahl-Paare [stueckePaare] (große, kleine
/// Packung) wachsen mit der Stufe; bis Stufe 2 haben beide Packungen eine
/// gerade Stückzahl, sodass jeder Gesamtpreis in ganzen Euro liegt.
class PackungWerte {
  const PackungWerte({
    required this.vergleiche,
    required this.maxCent,
    required this.minStueckCent,
    required this.maxStueckCent,
    required this.minUnterschiedCent,
    required this.stueckePaare,
  });

  /// Zahl der Vergleiche (Warewechsel) je Spiel: 3 / 4 / 5.
  final int vergleiche;

  /// Größter Gesamtpreis einer Packung (Cent): 5 / 10 / 20 €.
  final int maxCent;

  /// Kleinster Preis je Stück (Cent): 50 ct.
  final int minStueckCent;

  /// Größter Preis je Stück (Cent): 2 / 2 / 3 €.
  final int maxStueckCent;

  /// Kleinster Unterschied der Stückpreise zweier Packungen (Cent): 50 ct.
  final int minUnterschiedCent;

  /// Schritt, in dem die Stückpreise liegen (Cent): 50 ct – die halbe Münze.
  static const int schrittCent = 50;

  /// Stückzahl-Paare (große Packung, kleine Packung), aus denen der Zufall
  /// je Vergleich zieht.
  final List<(int gross, int klein)> stueckePaare;

  @override
  bool operator ==(Object other) =>
      other is PackungWerte &&
      other.vergleiche == vergleiche &&
      other.maxCent == maxCent &&
      other.minStueckCent == minStueckCent &&
      other.maxStueckCent == maxStueckCent &&
      other.minUnterschiedCent == minUnterschiedCent &&
      other.stueckePaare.length == stueckePaare.length;

  @override
  int get hashCode => Object.hash(
    vergleiche,
    maxCent,
    minStueckCent,
    maxStueckCent,
    minUnterschiedCent,
    stueckePaare.length,
  );

  @override
  String toString() =>
      'PackungWerte($vergleiche Vergleiche, Stückpreis $minStueckCent–'
      '$maxStueckCent Cent, Unterschied ab $minUnterschiedCent Cent, '
      'Gesamtpreis bis $maxCent Cent)';
}

/// Packungs-Regeln: die Werte je Altersstufe.
abstract final class PackungRegeln {
  PackungRegeln._();

  /// Tabelle 1, Zeile „Große oder kleine Packung“: Stufe 1 „3 Vergleiche“,
  /// Stufe 2 „4 Vergleiche“, Stufe 3 „5 Vergleiche“ – dazu die Beträge der
  /// Begründung (ganze Euro bis 10 € bis Stufe 2, bis 20 € ab Stufe 3) und
  /// wachsende Stückzahlen.
  static const Map<Altersstufe, PackungWerte> werte = {
    Altersstufe.jahr6bis7: PackungWerte(
      vergleiche: 3,
      maxCent: 500,
      minStueckCent: 50,
      maxStueckCent: 200,
      minUnterschiedCent: 50,
      stueckePaare: [(4, 2)],
    ),
    Altersstufe.jahr8bis9: PackungWerte(
      vergleiche: 4,
      maxCent: 1000,
      minStueckCent: 50,
      maxStueckCent: 200,
      minUnterschiedCent: 50,
      stueckePaare: [(4, 2), (6, 2), (6, 4), (8, 4)],
    ),
    Altersstufe.jahr10: PackungWerte(
      vergleiche: 5,
      maxCent: 2000,
      minStueckCent: 50,
      maxStueckCent: 300,
      minUnterschiedCent: 50,
      stueckePaare: [(4, 2), (6, 3), (6, 4), (8, 4), (8, 5), (10, 5)],
    ),
  };

  /// Die Packungs-Werte der Stufe von [stufe].
  static PackungWerte fuer(Altersstufe stufe) => werte[stufe]!;
}

/// Werte von „Angebots-Detektiv“ für eine Altersstufe (Tabelle 1, Zeile
/// „Angebots-Detektiv“: 3 / 4 / 5 Fälle; AP9). Die Beträge füllt die
/// Spezifikation nach ihrer Begründung („bis Stufe 2 alle Beträge unter 10 €
/// in ganzen Euro, gezählt, nicht gerechnet; ab Stufe 3 größere Beträge und
/// feinere Unterschiede“) – wie bei Zwei Läden, deren Preisbereich der
/// Detektiv teilt.
///
/// Das Kind untersucht [faelle] Mal ein Sonderangebot: Hinter dem roten
/// Prozent-Schild steht ein Angebotspreis, daneben der normale Preis derselben
/// Ware. Der Normalpreis liegt zwischen [minCent] und [maxCent]; ein **echtes**
/// Angebot ist um mindestens [minUnterschiedCent] billiger, ein **Schwindel**
/// kostet dasselbe oder bis zu [maxAufschlagCent] mehr. Mehr Stufe heißt mehr
/// Fälle, größere Beträge und (ab Stufe 3) feinere Unterschiede – die Regel
/// (nur weniger Münzen hinter dem Schild sind wirklich billiger) bleibt
/// dieselbe.
class AngebotsDetektivWerte {
  const AngebotsDetektivWerte({
    required this.faelle,
    required this.minCent,
    required this.maxCent,
    required this.minUnterschiedCent,
    required this.maxAufschlagCent,
  });

  /// Zahl der Fälle je Spiel: 3 / 4 / 5.
  final int faelle;

  /// Kleinster Normalpreis (Cent): 1 €.
  final int minCent;

  /// Größter vorkommender Preis (Cent): 5 / 10 / 20 €.
  final int maxCent;

  /// Kleinster Preisvorteil eines echten Angebots (Cent): 1 / 1 / 0,50 €.
  final int minUnterschiedCent;

  /// Größter Aufschlag eines Schwindels über dem Normalpreis (Cent):
  /// 1 / 2 / 5 €.
  final int maxAufschlagCent;

  /// Schritt, in dem die Preise liegen (Cent): ganze Euro in den Stufen 1–2
  /// (gezählt, nicht gerechnet), 50 ct ab Stufe 3.
  int get schrittCent => minUnterschiedCent >= 100 ? 100 : minUnterschiedCent;

  /// Größter Preisvorteil eines echten Angebots (Cent): Der Normalpreis
  /// höchstens bei [maxCent].
  int get maxUnterschiedCent => maxCent - minCent - minUnterschiedCent;

  @override
  bool operator ==(Object other) =>
      other is AngebotsDetektivWerte &&
      other.faelle == faelle &&
      other.minCent == minCent &&
      other.maxCent == maxCent &&
      other.minUnterschiedCent == minUnterschiedCent &&
      other.maxAufschlagCent == maxAufschlagCent;

  @override
  int get hashCode => Object.hash(
    faelle,
    minCent,
    maxCent,
    minUnterschiedCent,
    maxAufschlagCent,
  );

  @override
  String toString() =>
      'AngebotsDetektivWerte($faelle Fälle, Preis $minCent–$maxCent Cent, '
      'Vorteil ab $minUnterschiedCent Cent, Aufschlag bis $maxAufschlagCent '
      'Cent)';
}

/// Angebots-Detektiv-Regeln: die Werte je Altersstufe.
abstract final class AngebotsDetektivRegeln {
  AngebotsDetektivRegeln._();

  /// Tabelle 1, Zeile „Angebots-Detektiv“: Stufe 1 „3 Fälle“, Stufe 2
  /// „4 Fälle“, Stufe 3 „5 Fälle“ – dazu die Beträge der Begründung wie bei
  /// Zwei Läden (Preise 1–5 / 1–10 / 1–20 €, Unterschied ab 1 / 1 / 0,50 €)
  /// und ein wachsender Aufschlag der Schwindel.
  static const Map<Altersstufe, AngebotsDetektivWerte> werte = {
    Altersstufe.jahr6bis7: AngebotsDetektivWerte(
      faelle: 3,
      minCent: 100,
      maxCent: 500,
      minUnterschiedCent: 100,
      maxAufschlagCent: 100,
    ),
    Altersstufe.jahr8bis9: AngebotsDetektivWerte(
      faelle: 4,
      minCent: 100,
      maxCent: 1000,
      minUnterschiedCent: 100,
      maxAufschlagCent: 200,
    ),
    Altersstufe.jahr10: AngebotsDetektivWerte(
      faelle: 5,
      minCent: 100,
      maxCent: 2000,
      minUnterschiedCent: 50,
      maxAufschlagCent: 500,
    ),
  };

  /// Die Detektiv-Werte der Stufe von [stufe].
  static AngebotsDetektivWerte fuer(Altersstufe stufe) => werte[stufe]!;
}
