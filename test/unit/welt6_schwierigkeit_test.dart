import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/core/spiele/tabelle_stufe.dart';
import 'package:muenzrakete/core/spiele/welt6_schwierigkeit.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';

/// Zinsinsel (Welt 6; Issue „Sechs neue Welten mit 18 Minispielen“, AP13
/// bis AP15 – Akzeptanzkriterium „Betrag und Spardauer richten sich nach der
/// Altersstufe (Tabelle 1)“): Die Werte der drei Minispiele entsprechen
/// Tabelle 1 (Spalten 1–3 auf 6–7 / 8–9 / 10 Jahre), und die Stückelung
/// sowie das Wachstum des Bäumchens folgen den Regeln der Bäumchen-Bank.
void main() {
  /// Das Alter steht für seine Altersstufe (wie `welt1_schwierigkeit_test`).
  BankWerte bank(int alter) =>
      BankRegeln.fuer(schwierigkeitsProfil(alter).stufe);
  LeihWerte leihen(int alter) =>
      LeihRegeln.fuer(schwierigkeitsProfil(alter).stufe);
  SparLeihWerte sparenLeihen(int alter) =>
      SparLeihRegeln.fuer(schwierigkeitsProfil(alter).stufe);

  group('Zinsinsel: Werte je Altersstufe (Tabelle 1)', () {
    test('Die Spalte der Tabelle 1 folgt der Altersstufe (1, 2, 3)', () {
      expect(tabellenStufe(Altersstufe.jahr6bis7), 1);
      expect(tabellenStufe(Altersstufe.jahr8bis9), 2);
      expect(tabellenStufe(Altersstufe.jahr10), 3);
    });

    test('Bäumchen-Bank: 6–7 Jahre legen 5 € an, 3 Tage, +1 € Zinsen', () {
      final w = bank(6);
      expect(w, bank(7), reason: 'Alter 6 und 7 sind dieselbe Stufe.');
      expect(w.angelegtCent, 500, reason: 'Tabelle 1, Stufe 1: 5 € anlegen.');
      expect(w.spardauer, 3, reason: 'Tabelle 1, Stufe 1: 3 Tage.');
      expect(w.zinsenCent, 100, reason: 'Tabelle 1, Stufe 1: +1 € Zinsen.');
      expect(w.gewachsenCent, 600, reason: 'Aus 5 € werden 6 €.');
    });

    test('Bäumchen-Bank: 8–9 Jahre legen 10 € an, 4 Tage, +2 € Zinsen', () {
      final w = bank(8);
      expect(w, bank(9), reason: 'Alter 8 und 9 sind dieselbe Stufe.');
      expect(w.angelegtCent, 1000, reason: 'Tabelle 1, Stufe 2: 10 € anlegen.');
      expect(w.spardauer, 4, reason: 'Tabelle 1, Stufe 2: 4 Tage.');
      expect(w.zinsenCent, 200, reason: 'Tabelle 1, Stufe 2: +2 € Zinsen.');
    });

    test('Bäumchen-Bank: 10 Jahre legen 20 € an, 5 Tage, +4 € Zinsen', () {
      final w = bank(10);
      expect(w.angelegtCent, 2000, reason: 'Tabelle 1, Stufe 3: 20 € anlegen.');
      expect(w.spardauer, 5, reason: 'Tabelle 1, Stufe 3: 5 Tage.');
      expect(w.zinsenCent, 400, reason: 'Tabelle 1, Stufe 3: +4 € Zinsen.');
    });

    test('Leihen kostet etwas: 5 €/6 €, 5 €/6 €, 10 €/12 €', () {
      expect(leihen(7).geliehenCent, 500);
      expect(leihen(7).zurueckCent, 600);
      expect(leihen(7).kostenCent, 100, reason: 'Leihen kostet 1 €.');
      expect(leihen(9), leihen(7), reason: 'Stufe 2 wie Stufe 1.');
      expect(leihen(10).geliehenCent, 1000);
      expect(leihen(10).zurueckCent, 1200);
      expect(leihen(10).kostenCent, 200, reason: 'Leihen kostet 2 €.');
    });

    test('Erst sparen oder gleich leihen: 3/1, 4/1, 5/2', () {
      expect(sparenLeihen(7).wartezeitTage, 3);
      expect(sparenLeihen(7).mehrpreisCent, 100);
      expect(sparenLeihen(9).wartezeitTage, 4);
      expect(sparenLeihen(9).mehrpreisCent, 100);
      expect(sparenLeihen(10).wartezeitTage, 5);
      expect(sparenLeihen(10).mehrpreisCent, 200);
    });
  });

  group('Bäumchen-Bank: Stückelung und Wachstum', () {
    test('Bis Stufe 2 legt das Kind zählbare 1-€-Stücke, ab Stufe 3 die '
        'Standard-Stückelung', () {
      expect(BankRegeln.anlegeStuecke(500, einEuroStuecke: true), [
        100,
        100,
        100,
        100,
        100,
      ], reason: '5 € in Stufe 1: fünf 1-€-Stücke.');
      expect(
        BankRegeln.anlegeStuecke(1000, einEuroStuecke: true).length,
        10,
        reason: '10 € in Stufe 2: zehn 1-€-Stücke.',
      );
      expect(
        BankRegeln.anlegeStuecke(2000, einEuroStuecke: false),
        [2000],
        reason: '20 € in Stufe 3: ein 20-€-Schein wie auf den Preis-Schildern.',
      );
    });

    test('Das Bäumchen wächst mit den Tagen; Früchte erst nach der '
        'Spardauer', () {
      expect(
        BankRegeln.wachstumsStufe(0, 3),
        0,
        reason: 'Vor Tag 1: Setzling.',
      );
      expect(BankRegeln.wachstumsStufe(1, 3), 1);
      expect(BankRegeln.wachstumsStufe(2, 3), 2);
      expect(
        BankRegeln.wachstumsStufe(3, 3),
        3,
        reason: 'Nach 3 Tagen: Früchte.',
      );
      expect(
        BankRegeln.wachstumsStufe(3, 4),
        2,
        reason: 'Tag 3 von 4: noch keine Früchte.',
      );
      expect(BankRegeln.wachstumsStufe(4, 4), 3);
      expect(BankRegeln.wachstumsStufe(2, 5), 1);
      expect(
        BankRegeln.wachstumsStufe(4, 5),
        2,
        reason: 'Tag 4 von 5: noch keine Früchte.',
      );
      expect(BankRegeln.wachstumsStufe(5, 5), 3);
      expect(
        BankRegeln.wachstumsStufe(9, 5),
        3,
        reason: 'Nie mehr als die letzte Stufe.',
      );
      for (final stufe in Altersstufe.values) {
        final w = BankRegeln.fuer(stufe);
        for (var tag = 0; tag < w.spardauer; tag++) {
          expect(
            BankRegeln.wachstumsStufe(tag, w.spardauer),
            lessThan(3),
            reason: '${stufe.name}: Vor dem letzten Tag hängen keine Früchte.',
          );
        }
        expect(
          BankRegeln.wachstumsStufe(w.spardauer, w.spardauer),
          3,
          reason: '${stufe.name}: Nach der Spardauer hängen Früchte.',
        );
      }
    });

    test('Sterne nach Fehlern wie im Spielstand; Geld in Worten', () {
      expect(BankRegeln.sterneFuerFehler(0), 3);
      expect(BankRegeln.sterneFuerFehler(1), 2);
      expect(BankRegeln.sterneFuerFehler(3), 1);
      expect(BankRegeln.geldWorte(500), '5 Euro');
      expect(BankRegeln.geldWorte(50), '50 Cent');
      expect(BankRegeln.geldWorte(150), '1 Euro 50 Cent');
    });
  });
}
