import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/core/money/money.dart';
import 'package:muenzrakete/core/spiele/welt1_schwierigkeit.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';

/// Schwierigkeit der drei bisherigen Minispiele nach Alter (Issue „Sechs
/// neue Welten …“, AP7 – AK1 und AK2): Die Regeln leiten aus dem
/// Schwierigkeitsprofil Beträge, Münzen, Auswahlmöglichkeiten, Runden und
/// Zeitdruck der Altersstufe ab; für Alter 6 und Alter 10 gelten die Werte
/// der Annahme A2.
void main() {
  /// Alle Teilmengen einer Liste (für „jede denkbare Zahlung“).
  Iterable<List<int>> teilmengen(List<int> werte) sync* {
    for (var maske = 1; maske < 1 << werte.length; maske++) {
      yield [
        for (var i = 0; i < werte.length; i++)
          if (maske >> i & 1 == 1) werte[i],
      ];
    }
  }

  /// Stufe für ein Alter – wirft bei ungültigem Alter.
  SchwierigkeitsProfil profil(int alter) => schwierigkeitsProfil(alter);

  group('Zeitdruck nach Altersstufe (A2, AK1)', () {
    test('Mit 6 und 7 Jahren gibt es keine Uhr', () {
      expect(zeitLimitFuer(profil(6).zeitdruck), isNull,
          reason: 'AK2: Alter 6 – kein Zeitdruck.');
      expect(zeitLimitFuer(profil(7).zeitdruck), isNull,
          reason: 'AK1: Auch mit 7 kein Zeitdruck (jüngste Stufe).');
    });

    test('Mit 8 und 9 Jahren ist der Zeitdruck leicht (40 s je Zug)', () {
      expect(zeitLimitFuer(profil(8).zeitdruck), const Duration(seconds: 40),
          reason: 'AK1: Alter 8 – leichter Zeitdruck.');
      expect(zeitLimitFuer(profil(9).zeitdruck), const Duration(seconds: 40),
          reason: 'AK1: Alter 9 – leichter Zeitdruck.');
    });

    test('Mit 10 Jahren ist der Zeitdruck spürbar (20 s je Zug)', () {
      final limit = zeitLimitFuer(profil(10).zeitdruck);
      expect(limit, const Duration(seconds: 20),
          reason: 'AK2: Alter 10 – spürbarer Zeitdruck, kürzer als leicht.');
      expect(
        limit!,
        lessThan(zeitLimitFuer(profil(8).zeitdruck)!),
        reason: 'AK1: Spürbarer Zeitdruck ist knapper als leichter.',
      );
    });
  });

  group('Einkaufsladen: Waren, Preise und Beutel nach Alter (AK1, AK2)', () {
    test('So viele Waren wie Auswahlmöglichkeiten: 2, 3 und 4', () {
      expect(EinkaufsladenRegeln.angebot(profil(6)).length, 2,
          reason: 'AK2: Alter 6 – zwei Auswahlmöglichkeiten.');
      expect(EinkaufsladenRegeln.angebot(profil(8)).length, 3,
          reason: 'AK1: Alter 8 – drei Auswahlmöglichkeiten.');
      expect(EinkaufsladenRegeln.angebot(profil(10)).length, 4,
          reason: 'AK2: Alter 10 – vier Auswahlmöglichkeiten.');
    });

    test('Alter 6: ganze Euro von 1 bis 5 – Preise und Beutel', () {
      for (final ware in EinkaufsladenRegeln.angebot(profil(6))) {
        expect(ware.preisCent % 100, 0,
            reason: 'AK2: Alter 6 – Preis ${ware.name} in ganzen Euro.');
        expect(ware.preisCent, inInclusiveRange(100, 500),
            reason: 'AK2: Alter 6 – Preis ${ware.name} zwischen 1 und 5 €.');
        for (final cent in ware.beutelCent) {
          expect(cent % 100, 0,
              reason: 'AK2: Alter 6 – Spielgeld in ganzen Euro.');
          expect(cent, lessThanOrEqualTo(500),
              reason: 'AK2: Alter 6 – kein Stück über 5 € im Beutel.');
        }
      }
    });

    test('Alter 10: Preise von 1 bis 20 € und größer als mit 6', () {
      final zehnjaehrige = EinkaufsladenRegeln.angebot(profil(10));
      for (final ware in zehnjaehrige) {
        expect(ware.preisCent, inInclusiveRange(100, 2000),
            reason: 'AK2: Alter 10 – Preis ${ware.name} zwischen 1 und 20 €.');
      }
      final teuersteSechs = EinkaufsladenRegeln.angebot(profil(6))
          .map((w) => w.preisCent)
          .reduce((a, b) => a > b ? a : b);
      final teuersteZehn =
          zehnjaehrige.map((w) => w.preisCent).reduce((a, b) => a > b ? a : b);
      expect(teuersteZehn, greaterThan(teuersteSechs),
          reason: 'AK1: Alter 10 – die größte Beträge liegen über denen mit 6.');
    });

    test('Jeder Beutel zahlt den Preis genau oder mit lösbarem Wechselgeld',
        () {
      for (final alter in wahlbareAlter) {
        for (final ware in EinkaufsladenRegeln.angebot(profil(alter))) {
          expect(ware.beutelCent.toSet().length, ware.beutelCent.length,
              reason: 'Alter $alter ${ware.name}: jeder Wert nur einmal.');
          for (final cent in ware.beutelCent) {
            expect(Geld.istBekannt(cent), isTrue,
                reason: 'Alter $alter ${ware.name}: $cent ist ein Geldstück.');
          }
          var bezahlbar = false;
          for (final zahlung in teilmengen(ware.beutelCent)) {
            final summe = zahlung.fold(0, (a, b) => a + b);
            if (summe < ware.preisCent) continue;
            bezahlbar = true;
            final wechselgeld = Geld.stueckeln(summe - ware.preisCent);
            expect(wechselgeld.toSet().length, wechselgeld.length,
                reason: 'Alter $alter ${ware.name}: Wechselgeld für $zahlung '
                    'ohne doppelte Stücke (sonst doppelte Schlüssel).');
          }
          expect(bezahlbar, isTrue,
              reason: 'Alter $alter ${ware.name}: der Beutel reicht für den Preis.');
        }
      }
    });

    test('Mit 6 lässt sich jede Ware auch genau bezahlen', () {
      for (final ware in EinkaufsladenRegeln.angebot(profil(6))) {
        final genau = teilmengen(ware.beutelCent).any(
          (zahlung) => zahlung.fold(0, (a, b) => a + b) == ware.preisCent,
        );
        expect(genau, isTrue,
            reason: 'AK2: Alter 6 – ${ware.name} ohne Rechnen mit Rest lösbar.');
      }
    });
  });

  group('Geldstadt: Geldstücke nach Alter (AK1, AK2)', () {
    test('So viele Stücke wie Runden: 3, 4 und 5', () {
      for (final alter in wahlbareAlter) {
        final p = profil(alter);
        for (final set in GeldstadtRegeln.aufgaben(p)) {
          expect(set.length, inInclusiveRange(p.rundenMin, p.rundenMax),
              reason: 'AK1: Alter $alter – Anzahl der Stücke im Rundenbereich.');
        }
      }
    });

    test('Alter 6: ganze Euro von 1 bis 5, Münzen und Scheine, ein Set', () {
      final saetze = GeldstadtRegeln.aufgaben(profil(6));
      expect(saetze.length, greaterThan(0), reason: 'AK2: Alter 6 – Aufgaben vorhanden.');
      for (final set in saetze) {
        for (final cent in set) {
          expect(cent % 100, 0, reason: 'AK2: Alter 6 – nur ganze Euro.');
          expect(cent, inInclusiveRange(100, 500),
              reason: 'AK2: Alter 6 – Werte zwischen 1 und 5 €.');
        }
        expect(set.any(Geld.istSchein), isTrue,
            reason: 'AK13: Jedes Set enthält einen Schein.');
        expect(set.any((c) => !Geld.istSchein(c)), isTrue,
            reason: 'AK13: Jedes Set enthält eine Münze.');
      }
    });

    test('Alter 10: Werte von 1 bis 20 € mit dem 20-€-Schein', () {
      for (final set in GeldstadtRegeln.aufgaben(profil(10))) {
        for (final cent in set) {
          expect(cent, inInclusiveRange(1, 2000),
              reason: 'AK2: Alter 10 – Werte zwischen 1 ct und 20 €.');
        }
        expect(set.contains(2000), isTrue,
            reason: 'AK2: Alter 10 – der 20-€-Schein kommt vor.');
      }
    });

    test('Jedes Set: bekannte Stücke, jeder Wert einmal, Münzen und Scheine',
        () {
      for (final alter in wahlbareAlter) {
        for (final set in GeldstadtRegeln.aufgaben(profil(alter))) {
          expect(set.toSet().length, set.length,
              reason: 'Alter $alter: jeder Wert nur einmal (einzelne Schlüssel).');
          for (final cent in set) {
            expect(Geld.istBekannt(cent), isTrue,
                reason: 'Alter $alter: $cent ist ein Geldstück des Spiels.');
          }
          expect(set.any(Geld.istSchein), isTrue,
              reason: 'Alter $alter: Set mit Schein.');
          expect(set.any((c) => !Geld.istSchein(c)), isTrue,
              reason: 'Alter $alter: Set mit Münze.');
        }
      }
    });
  });

  group('Sparabenteuer: Ziel und Münzen nach Alter (AK1, AK2)', () {
    test('Das Ziel liegt im Betragbereich der Stufe', () {
      for (final alter in wahlbareAlter) {
        final p = profil(alter);
        final runde = SparabenteuerRegeln.runde(p);
        expect(runde.zielCent, inInclusiveRange(p.minBetrag * 100, p.maxBetrag * 100),
            reason: 'AK1: Alter $alter – Runden-Ziel im Betragbereich.');
      }
      expect(SparabenteuerRegeln.runde(profil(6)).zielCent, 300,
          reason: 'AK2: Alter 6 – Ziel 3 €.');
      expect(SparabenteuerRegeln.runde(profil(10)).zielCent, 380,
          reason: 'AK2: Alter 10 – Ziel 3,80 € (unter dem Start-Sparziel '
              '5 € des Sparschweins, damit eine Runde es nicht allein erreicht).');
    });

    test('Alter 6: ganze Euro', () {
      final runde = SparabenteuerRegeln.runde(profil(6));
      expect(runde.zielCent % 100, 0, reason: 'AK2: Alter 6 – Ziel in ganzen Euro.');
      for (final cent in runde.muenzenCent) {
        expect(cent % 100, 0, reason: 'AK2: Alter 6 – Münzen in ganzen Euro.');
      }
    });

    test('Die zahlbaren Stücke füllen das Ziel genau, die Ablenk-Münze nie',
        () {
      for (final alter in wahlbareAlter) {
        final runde = SparabenteuerRegeln.runde(profil(alter));
        expect(runde.muenzenCent.toSet().length, runde.muenzenCent.length,
            reason: 'Alter $alter: jeder Münzwert nur einmal.');
        expect(runde.zahlbareCent.fold(0, (a, b) => a + b), runde.zielCent,
            reason: 'Alter $alter: die Stücke summieren sich aufs Ziel.');
        for (final cent in runde.muenzenCent) {
          expect(Geld.istBekannt(cent), isTrue,
              reason: 'Alter $alter: $cent ist ein Geldstück des Spiels.');
        }
        expect(runde.ablenkCent, greaterThan(runde.zielCent),
            reason: 'Alter $alter: die Ablenk-Münze ist größer als das Ziel.');
        expect(runde.muenzenCent, isNotEmpty,
            reason: 'Alter $alter: es gibt etwas zu werfen.');
        // Absteigend gereiht: die Ablenk-Münze steht zuerst.
        for (var i = 1; i < runde.muenzenCent.length; i++) {
          expect(runde.muenzenCent[i - 1], greaterThan(runde.muenzenCent[i]),
              reason: 'Alter $alter: große Werte zuerst.');
        }
      }
    });

    test('Mehr Würfe mit jedem Alter: 2, 4 und 5', () {
      expect(SparabenteuerRegeln.runde(profil(6)).zahlbareCent.length, 2,
          reason: 'AK2: Alter 6 – zwei Würfe bis das Ziel voll ist.');
      expect(SparabenteuerRegeln.runde(profil(8)).zahlbareCent.length, 4,
          reason: 'AK1: Alter 8 – vier Würfe.');
      expect(SparabenteuerRegeln.runde(profil(10)).zahlbareCent.length, 5,
          reason: 'AK2: Alter 10 – fünf Würfe.');
    });
  });
}
