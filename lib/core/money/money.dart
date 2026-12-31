/// Euro-Geld des Spiels (Anforderung 16).
///
/// Münzen und Scheine als Aufzählung mit Cent-Wert: Geldbeträge sind im
/// gesamten Spiel **Cent als `int`** (Entwurf Abschnitt 3) – nie Komma-Werte.
/// Die Wertzahlen der Stückelung erscheinen auf den Stücken selbst
/// (`GeldStueckWidget`); [Geld.anzeigen] formatiert Beträge für HUD und
/// Belohnung.
enum Muenze {
  /// 1 Cent – Kupfer.
  cent1(1),

  /// 2 Cent – Kupfer.
  cent2(2),

  /// 5 Cent – Kupfer.
  cent5(5),

  /// 10 Cent – Gold.
  cent10(10),

  /// 20 Cent – Gold.
  cent20(20),

  /// 50 Cent – Gold.
  cent50(50),

  /// 1 Euro – zweifarbig.
  euro1(100),

  /// 2 Euro – zweifarbig.
  euro2(200);

  const Muenze(this.cent);

  /// Wert in Cent.
  final int cent;

  /// Münze zu einem Cent-Wert – `null`, wenn es keine passende gibt.
  static Muenze? fuer(int cent) {
    for (final m in values) {
      if (m.cent == cent) return m;
    }
    return null;
  }
}

/// Die drei Scheine des Prototyps (Anforderung 16: 5, 10 und 20 Euro).
enum Schein {
  /// 5 Euro – grau.
  euro5(500),

  /// 10 Euro – rot.
  euro10(1000),

  /// 20 Euro – blau.
  euro20(2000);

  const Schein(this.cent);

  /// Wert in Cent.
  final int cent;

  /// Schein zu einem Cent-Wert – `null`, wenn es keinen passenden gibt.
  static Schein? fuer(int cent) {
    for (final s in values) {
      if (s.cent == cent) return s;
    }
    return null;
  }
}

/// Hilfen rund um Cent-Beträge: Stückelung, Anzeige und Wertzahl.
class Geld {
  Geld._();

  /// Alle Münzwerte aufsteigend (Cent).
  static const List<int> muenzwerte = [1, 2, 5, 10, 20, 50, 100, 200];

  /// Alle Scheinwerte aufsteigend (Cent).
  static const List<int> scheinwerte = [500, 1000, 2000];

  /// Ist [cent] ein bekanntes Geldstück des Spiels (Münze oder Schein)?
  static bool istBekannt(int cent) =>
      muenzwerte.contains(cent) || scheinwerte.contains(cent);

  /// Ist [cent] ein Schein?
  static bool istSchein(int cent) => scheinwerte.contains(cent);

  /// Zerlegt einen Betrag in Geldstücke, große Werte zuerst (Euro-Stückelung
  /// ist kanonisch, Greedy liefert die körnigste Zerlegung): `120` →
  /// `[100, 20]`, `250` → `[200, 50]`. Damit entstehen die Münz-Reihe eines
  /// Preises und das Wechselgeld der Kasse (AP6).
  static List<int> stueckeln(int cent) {
    assert(cent >= 0, 'Negative Beträge lassen sich nicht stückeln: $cent');
    final stuecke = <int>[];
    var rest = cent;
    for (final wert in [...scheinwerte.reversed, ...muenzwerte.reversed]) {
      while (rest >= wert) {
        stuecke.add(wert);
        rest -= wert;
      }
    }
    return stuecke;
  }

  /// Zerlegt einen Betrag in **zählbare** Stücke für die jüngsten Stufen
  /// (Tabelle 1 der sechs Welten, Stufen 1–2: Beträge „gezählt, nicht
  /// gerechnet“): Jeder ganze Euro ist ein eigenes 1-€-Stück – `200` →
  /// `[100, 100]`, `300` → `[100, 100, 100]` –, damit Ziel, Preis und
  /// Gespartes aus gleich großen Stücken bestehen und das Kind sie zählen
  /// kann, statt die Wertzahl zu lesen (Review zu PR #35: Ein 2-€-Stück sah
  /// am Ziel aus wie die 1 € an der Station). Der Rest unter einem Euro
  /// zerfällt wie in [stueckeln] – 50 ct bleibt die halbe Münze, dann 20, 10,
  /// 5, 2, 1 ct. Scheine entstehen so nicht; ab Stufe 3 gilt weiter
  /// [stueckeln] (größte Münze zuerst) mit Ziffer daneben.
  static List<int> stueckelnZaehlbar(int cent) {
    assert(cent >= 0, 'Negative Beträge lassen sich nicht stückeln: $cent');
    return [
      for (var i = 0; i < cent ~/ 100; i++) 100,
      ...stueckeln(cent % 100),
    ];
  }

  /// Formatiert einen Cent-Betrag kindgerecht mit Komma: `50` → „0,50 €“,
  /// `250` → „2,50 €“, `2000` → „20,00 €“. Negative Beträge tragen das
  /// Minuszeichen vor dem Betrag: `-1250` → „-12,50 €“, `-50` → „-0,50 €“.
  ///
  /// Das Vorzeichen wird vom Betrag getrennt: Der Zahlenwert entsteht aus
  /// dem Absolutwert, sonst rechnet Darts `%` (nie negativ) aus `-1` ein
  /// „0,99 €“ und aus `-123456` ein „-1234,44 €“.
  static String anzeigen(int cent) {
    final betrag = cent.abs();
    final euro = betrag ~/ 100;
    final rest = (betrag % 100).toString().padLeft(2, '0');
    final vorzeichen = cent < 0 ? '-' : '';
    return '$vorzeichen$euro,$rest €';
  }

  /// Große Wertzahl auf dem Geldstück: `50` → „50“, `200` → „2“.
  static String wertzahl(int cent) {
    if (istSchein(cent) || cent >= 100) {
      return (cent ~/ 100).toString();
    }
    return cent.toString();
  }

  /// Einheit zur Wertzahl: „ct“ für Münzen unter 1 Euro, sonst „€“.
  static String einheit(int cent) =>
      istSchein(cent) || cent >= 100 ? '€' : 'ct';
}
