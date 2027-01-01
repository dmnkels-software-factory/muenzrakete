/// Schwierigkeit der Minispiele des Schnäppchen-Sterns (Welt 4) nach Alter
/// (Issue „Sechs neue Welten mit 18 Minispielen“, AP7; Werte aus Tabelle 1
/// der Spezifikation, Spalte 1–3 über `tabelle_stufe.dart`).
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
