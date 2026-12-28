/// Schwierigkeit der drei bisherigen Minispiele nach Alter (Issue „Sechs
/// neue Welten …“, R7, AP7; Werte aus Annahme A2).
///
/// Reine Logik ohne UI: Aus dem [SchwierigkeitsProfil] des Kindes (Alter →
/// Altersstufe, siehe `alter_stufe.dart`) ergibt sich für jedes Minispiel der
/// ersten Welt, **was** es dem Kind vorlegt – die Spiele lesen diese Tabellen
/// beim Start und kennen selbst keine Beträge:
///
/// - [zeitLimitFuer]: Zeitdruck – keine Uhr bei 6–7 Jahren, leichter
///   Zeitdruck bei 8–9, spürbarer bei 10 (Zeitlimit je Zug).
/// - [EinkaufsladenRegeln.angebot]: so viele Waren wie Auswahlmöglichkeiten
///   (2 / 3 / 4), Preise im Betragbereich der Stufe, bei 6–7 ganze Euro.
/// - [GeldstadtRegeln.aufgaben]: so viele Geldstücke wie Runden (3 / 4 / 5),
///   im Wertbereich der Stufe, bei 6–7 ganze Euro (Münzen **und** Scheine).
/// - [SparabenteuerRegeln.runde]: Runden-Ziel im Betragbereich der Stufe
///   (bei 6–7 ganze Euro), zahlbar mit kleinen Stücken, plus eine Ablenk-
///   Münze darüber.
///
/// Alle Tabellen sind so gewählt, dass jede Runde lösbar ist: Jeder Beutel
/// kann den Preis bezahlen (genau oder mit Wechselgeld), jedes Wechselgeld
/// zerfällt ohne doppelte Stücke (die Zieh-Objekte tragen ihren Wert als
/// Schlüssel), die Ablenk-Münze ist größer als das ganze Ziel. Die Tests
/// (`test/unit/welt1_schwierigkeit_test.dart`) prüfen diese Zusagen für jede
/// Stufe einzeln – Änderungen an den Tabellen fallen dort auf.
library;

import '../money/money.dart';
import '../state/alter_stufe.dart';

/// Zeitlimit je Zug nach [Zeitdruck] (A2: keiner / leicht / spürbar). Ein
/// „Zug“ ist eine richtige Handlung des Kindes (Münze gezogen, Stück
/// gelegt); nach jedem Zug beginnt die Uhr von vorn. `null` = keine Uhr.
Duration? zeitLimitFuer(Zeitdruck zeitdruck) => switch (zeitdruck) {
  Zeitdruck.keiner => null,
  Zeitdruck.leicht => const Duration(seconds: 40),
  Zeitdruck.spuerbar => const Duration(seconds: 20),
};

/// Eine Ware des Einkaufsladens: Preis und das Spielgeld der Runde.
class LadenWare {
  const LadenWare({
    required this.id,
    required this.name,
    required this.preisCent,
    required this.beutelCent,
  });

  /// Waren-ID – Teil der Test-Keys (`ware_<id>`); siehe `WarenIds`.
  final String id;

  /// Kurzer Name auf der Warenkarte.
  final String name;

  /// Preis in Cent.
  final int preisCent;

  /// Spielgeld-Beutel der Runde (Cent, jeder Wert höchstens einmal). Er
  /// reicht immer für den Preis – meist passt es nicht genau, sodass das
  /// Kind zu viel zahlt und Wechselgeld nimmt.
  final List<int> beutelCent;
}

/// Angebot des Einkaufsladens nach Altersstufe: [angebot] liefert so viele
/// Waren wie das Profil Auswahlmöglichkeiten nennt.
class EinkaufsladenRegeln {
  EinkaufsladenRegeln._();

  /// Der Warenkatalog je Stufe – die ersten `auswahl` Waren kommen ins
  /// Regal. Jeder Beutel lässt den Preis genau oder mit Wechselgeld bezahlen
  /// und ist ohne doppelte Wechselgeld-Stücke lösbar.
  static const Map<Altersstufe, List<LadenWare>> katalog = {
    // Ganze Euro (1–5 €): 1 € mit 1 € genau oder mit 2 € (Wechselgeld 1 €);
    // 5 € mit dem Schein genau oder mit Schein + Münzen (Wechselgeld 1–3 €).
    Altersstufe.jahr6bis7: [
      LadenWare(
        id: 'apfel',
        name: 'Apfel',
        preisCent: 100,
        beutelCent: [200, 100],
      ),
      LadenWare(
        id: 'ball',
        name: 'Ball',
        preisCent: 500,
        beutelCent: [500, 200, 100],
      ),
    ],
    // 1–10 € mit Cent: Apfel mit 2 € (Wechselgeld 50 ct), Malbuch genau oder
    // mit 50 ct Rückgeld, Ball erst mit dem Schein bezahlbar (Wechselgeld
    // 0,50–2,50 €).
    Altersstufe.jahr8bis9: [
      LadenWare(id: 'apfel', name: 'Apfel', preisCent: 150, beutelCent: [200]),
      LadenWare(
        id: 'malbuch',
        name: 'Malbuch',
        preisCent: 220,
        beutelCent: [200, 50, 20],
      ),
      LadenWare(
        id: 'ball',
        name: 'Ball',
        preisCent: 550,
        beutelCent: [500, 200, 100],
      ),
    ],
    // 1–20 €: Preise mit vielen verschiedenen Ziffern, Wechselgeld bis 7 €.
    Altersstufe.jahr10: [
      LadenWare(
        id: 'apfel',
        name: 'Apfel',
        preisCent: 450,
        beutelCent: [500, 200, 100],
      ),
      LadenWare(
        id: 'malbuch',
        name: 'Malbuch',
        preisCent: 990,
        beutelCent: [1000, 100],
      ),
      LadenWare(
        id: 'ball',
        name: 'Ball',
        preisCent: 1550,
        beutelCent: [1000, 500, 200, 100],
      ),
      LadenWare(
        id: 'pokal',
        name: 'Pokal',
        preisCent: 1800,
        beutelCent: [2000, 500],
      ),
    ],
  };

  /// Die Waren des Regals für [profil]: die ersten `auswahl` Waren der
  /// Stufe (A2: 2 / 3 / 4 Auswahlmöglichkeiten), in fester Reihenfolge.
  static List<LadenWare> angebot(SchwierigkeitsProfil profil) =>
      katalog[profil.stufe]!.take(profil.auswahl).toList(growable: false);
}

/// Aufgaben-Sets der Geldstadt („Münzen sortieren“) nach Stufe: [aufgaben]
/// liefert Sets mit so vielen Geldstücken wie die Stufe Runden nennt.
class GeldstadtRegeln {
  GeldstadtRegeln._();

  /// Die Aufgaben-Sets je Stufe: jede Liste ist ein Set (jeder Wert genau
  /// einmal, Münzen **und** Scheine), die Runde nimmt das erste Set, danach
  /// reihum weiter. Werte nur aus den bekannten Geldstücken ([Geld]).
  static const Map<Altersstufe, List<List<int>>> aufgabenSaetze = {
    // Ganze Euro (1–5 €): 1 €, 2 €, 5 € – mehr ganze Euro gibt es bis 5 €
    // nicht, deshalb ein Set mit drei Stücken.
    Altersstufe.jahr6bis7: [
      [100, 200, 500],
    ],
    // 1–10 €: vier Stücke, mit Cent-Münzen und dem 10-€-Schein.
    Altersstufe.jahr8bis9: [
      [50, 100, 500, 1000],
      [10, 200, 500, 1000],
      [20, 100, 200, 1000],
    ],
    // 1–20 €: fünf Stücke, bis zum 20-€-Schein.
    Altersstufe.jahr10: [
      [5, 50, 200, 1000, 2000],
      [10, 100, 500, 1000, 2000],
      [20, 50, 100, 500, 2000],
    ],
  };

  /// Alle Aufgaben-Sets der Stufe von [profil], in fester Reihenfolge.
  static List<List<int>> aufgaben(SchwierigkeitsProfil profil) =>
      aufgabenSaetze[profil.stufe]!;
}

/// Eine Runde des Sparabenteuers: Ziel und Spielgeld.
class SparabenteuerRunde {
  const SparabenteuerRunde({required this.zielCent, required this.muenzenCent});

  /// So viel Geld gehört in dieser Runde ins Sparschwein.
  final int zielCent;

  /// Spielgeld der Runde, große Werte zuerst: die Stücke bis zum Ziel
  /// summieren sich genau darauf; das Stück darüber ist die **Ablenk-Münze**
  /// – sie passt nie hinein und wird freundlich abgelehnt.
  final List<int> muenzenCent;

  /// Die Ablenk-Münze (das einzige Stück über dem Ziel).
  int get ablenkCent => muenzenCent.first;

  /// Die Stücke, die ins Sparschwein gehören (ohne Ablenk-Münze).
  List<int> get zahlbareCent => muenzenCent.skip(1).toList(growable: false);
}

/// Runden des Sparabenteuers („Münzen sparen“) nach Stufe.
class SparabenteuerRegeln {
  SparabenteuerRegeln._();

  /// Die Runde je Stufe: Ziel im Betragbereich, zahlbar mit kleinen Stücken
  /// plus Ablenk-Münze darüber.
  static const Map<Altersstufe, SparabenteuerRunde> runden = {
    // Ganze Euro (1–5 €): Ziel 3 € aus 1 € und 2 €, die 5 € passt nie.
    Altersstufe.jahr6bis7: SparabenteuerRunde(
      zielCent: 300,
      muenzenCent: [500, 200, 100],
    ),
    // 1–10 €: Ziel 2,80 € aus vier Stücken.
    Altersstufe.jahr8bis9: SparabenteuerRunde(
      zielCent: 280,
      muenzenCent: [500, 200, 50, 20, 10],
    ),
    // 1–20 €: Ziel 3,80 € aus fünf Stücken, der 20-€-Schein passt nie. Das
    // Ziel bleibt unter dem Start-Sparziel des Sparschweins (5 €), damit
    // nicht schon eine einzige Runde das echte Sparziel erreicht.
    Altersstufe.jahr10: SparabenteuerRunde(
      zielCent: 380,
      muenzenCent: [2000, 200, 100, 50, 20, 10],
    ),
  };

  /// Die Runde für [profil].
  static SparabenteuerRunde runde(SchwierigkeitsProfil profil) =>
      runden[profil.stufe]!;
}
