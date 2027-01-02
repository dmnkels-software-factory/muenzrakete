import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/core/spiele/baeumchen_bank_logik.dart';
import 'package:muenzrakete/core/spiele/welt6_schwierigkeit.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';

/// Bäumchen-Bank auf der Zinsinsel (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP13 – Akzeptanzkriterium 3 und Entwurf Abschnitt 7
/// „Zinswachstum“): Das Kind legt das Geld Stück für Stück an, Tage vergehen
/// lassen, und erst nach der Spardauer wachsen die Früchte als Zinsen; ein
/// zu frühes Ernten zählt als Fehler; „Nochmal“ startet eine frische Sitzung.
void main() {
  /// Das Alter steht für seine Altersstufe; die Stückelung folgt der Stufe.
  BaeumchenBankZustand spiel(int alter) {
    final stufe = schwierigkeitsProfil(alter).stufe;
    return BaeumchenBankZustand(
      werte: BankRegeln.fuer(stufe),
      einEuroStuecke: stufe != Altersstufe.jahr10,
    );
  }

  /// Legt das ganze Geld an (alle Stücke tippen).
  void allesAnlegen(BaeumchenBankZustand s) {
    while (!s.beutelLeer) {
      expect(s.muenzeAnlegen(), BankErgebnis.ok);
    }
  }

  group('Bäumchen-Bank: Anlegen', () {
    test('Vor „Los!“ gibt es keine Handlung; „Los!“ öffnet den vollen '
        'Beutel', () {
      final s = spiel(7);
      expect(s.phase, BankPhase.intro);
      expect(s.beutel, [
        100,
        100,
        100,
        100,
        100,
      ], reason: '5 € als fünf 1-€-Stücke.');
      expect(s.muenzeAnlegen(), BankErgebnis.geschlossen);
      expect(s.tagVergehen(), BankErgebnis.geschlossen);
      expect(s.ernten(), BankErgebnis.geschlossen);
      s.start();
      expect(s.phase, BankPhase.anlegen);
      s.start();
      expect(
        s.phase,
        BankPhase.anlegen,
        reason: 'Ein zweiter Start ist harmlos.',
      );
    });

    test('Jeder Tipp legt ein Stück in die Erde; mit dem letzten beginnt '
        'die Spardauer', () {
      final s = spiel(7);
      s.start();
      expect(
        s.tagVergehen(),
        BankErgebnis.geschlossen,
        reason: 'Ohne Geld kein Tag.',
      );
      expect(s.ernten(), BankErgebnis.geschlossen);
      expect(s.muenzeAnlegen(), BankErgebnis.ok);
      expect(s.angelegtCent, 100);
      expect(s.beutel.length, 4);
      expect(s.phase, BankPhase.anlegen);
      expect(
        s.tagVergehen(),
        BankErgebnis.geschlossen,
        reason: 'Noch nicht alles angelegt.',
      );
      allesAnlegen(s);
      expect(s.angelegtCent, 500);
      expect(s.beutelLeer, isTrue);
      expect(s.allesAngelegt, isTrue);
      expect(s.phase, BankPhase.sparen);
      expect(
        s.muenzeAnlegen(),
        BankErgebnis.geschlossen,
        reason: 'In der Sparrunde gibt es nichts mehr anzulegen.',
      );
    });

    test('Mit 10 Jahren liegt der Betrag als ein Stück im Beutel', () {
      final s = spiel(10);
      expect(s.beutel, [2000], reason: '20 € als ein 20-€-Schein.');
      s.start();
      expect(s.muenzeAnlegen(), BankErgebnis.ok);
      expect(s.phase, BankPhase.sparen);
      expect(s.angelegtCent, 2000);
    });
  });

  group('Bäumchen-Bank: Tage, Früchte, Ernte', () {
    test('Tage vergehen nur mit angelegtem Geld; das Bäumchen wächst; die '
        'Früchte kommen nach der Spardauer', () {
      final s = spiel(7);
      s.start();
      allesAnlegen(s);
      expect(s.tag, 0);
      expect(s.wachstumsStufe, 0, reason: 'Setzling vor dem ersten Tag.');
      expect(s.fruechteReif, isFalse);
      expect(
        s.zinsenCent,
        0,
        reason: 'Vor der Spardauer gibt es keine Zinsen.',
      );
      expect(s.tagVergehen(), BankErgebnis.ok);
      expect(s.tag, 1);
      expect(s.wachstumsStufe, 1);
      expect(s.phase, BankPhase.sparen);
      expect(s.tagVergehen(), BankErgebnis.ok);
      expect(s.wachstumsStufe, 2);
      expect(
        s.fruechteReif,
        isFalse,
        reason: 'Tag 2 von 3: noch keine Früchte.',
      );
      expect(s.tagVergehen(), BankErgebnis.ok);
      expect(s.tag, 3);
      expect(s.phase, BankPhase.ernte);
      expect(s.fruechteReif, isTrue);
      expect(s.wachstumsStufe, 3, reason: 'Früchte hängen.');
      expect(s.zinsenCent, 100, reason: 'Nach 3 Tagen: 1 € Zinsen.');
      expect(s.gesamtCent, 600, reason: 'Aus 5 € sind 6 € geworden.');
      expect(
        s.tagVergehen(),
        BankErgebnis.geschlossen,
        reason: 'Nach der Spardauer kommt kein Tag mehr.',
      );
      expect(s.tagMoeglich, isFalse);
    });

    test('Ernten vor der Spardauer zählt als Fehler und kostet Sterne; die '
        'Zeit läuft weiter', () {
      final s = spiel(7);
      s.start();
      allesAnlegen(s);
      expect(s.ernten(), BankErgebnis.zuFrueh);
      expect(s.fehler, 1);
      expect(s.phase, BankPhase.sparen, reason: 'Das Spiel geht weiter.');
      expect(s.tag, 0, reason: 'Der Fehlversuch kostet keinen Tag.');
      s.tagVergehen();
      s.tagVergehen();
      s.tagVergehen();
      expect(s.ernten(), BankErgebnis.ok);
      expect(s.phase, BankPhase.geschafft);
      expect(s.sterne, 2, reason: 'Ein Fehler → 2 Sterne.');
      expect(
        s.ernten(),
        BankErgebnis.geschlossen,
        reason: 'Nach der Ernte ist Schluss.',
      );
    });

    test('Geduldiges Warten bringt drei Sterne – in jeder Altersstufe', () {
      for (final stufe in Altersstufe.values) {
        final w = BankRegeln.fuer(stufe);
        final s = BaeumchenBankZustand(
          werte: w,
          einEuroStuecke: stufe != Altersstufe.jahr10,
        )..start();
        allesAnlegen(s);
        for (var tag = 0; tag < w.spardauer; tag++) {
          expect(
            s.tagVergehen(),
            BankErgebnis.ok,
            reason: '${stufe.name}: Tag ${tag + 1}.',
          );
        }
        expect(
          s.phase,
          BankPhase.ernte,
          reason: '${stufe.name}: Früchte nach ${w.spardauer} Tagen.',
        );
        expect(s.zinsenCent, w.zinsenCent);
        expect(s.ernten(), BankErgebnis.ok);
        expect(s.phase, BankPhase.geschafft);
        expect(s.sterne, 3, reason: '${stufe.name}: Kein Fehler → 3 Sterne.');
        expect(s.gesamtCent, w.gewachsenCent);
      }
    });

    test('Drei zu frühe Ernten bringen noch einen Stern', () {
      final s = spiel(7)..start();
      allesAnlegen(s);
      for (var i = 0; i < 3; i++) {
        expect(s.ernten(), BankErgebnis.zuFrueh);
      }
      for (var i = 0; i < 3; i++) {
        s.tagVergehen();
      }
      s.ernten();
      expect(s.sterne, 1);
    });
  });

  group('Bäumchen-Bank: Nochmal', () {
    test('„Nochmal“ startet aus der Feier eine frische Sitzung mit vollem '
        'Beutel; vorher tut es nichts', () {
      final s = spiel(7);
      s.nochmal();
      expect(
        s.phase,
        BankPhase.intro,
        reason: 'Im Intro ändert Nochmal nichts.',
      );
      s.start();
      allesAnlegen(s);
      s.tagVergehen();
      s.nochmal();
      expect(s.tag, 1, reason: 'Im laufenden Spiel ändert Nochmal nichts.');
      s.tagVergehen();
      s.tagVergehen();
      s.ernten();
      expect(s.phase, BankPhase.geschafft);
      s.nochmal();
      expect(s.phase, BankPhase.anlegen);
      expect(s.tag, 0);
      expect(s.fehler, 0);
      expect(s.sterne, 0);
      expect(s.angelegtCent, 0);
      expect(s.fruechteReif, isFalse);
      expect(s.wachstumsStufe, 0);
      expect(s.beutel, [
        100,
        100,
        100,
        100,
        100,
      ], reason: 'Der Beutel ist wieder voll.');
      allesAnlegen(s);
      expect(s.phase, BankPhase.sparen);
      for (var i = 0; i < 3; i++) {
        s.tagVergehen();
      }
      expect(s.ernten(), BankErgebnis.ok);
      expect(
        s.phase,
        BankPhase.geschafft,
        reason: 'Die zweite Runde endet wieder in der Feier.',
      );
      expect(s.sterne, 3);
    });

    test('Mit 10 Jahren füllt Nochmal den Beutel mit dem 20-€-Schein', () {
      final s = spiel(10)..start();
      s.muenzeAnlegen();
      for (var i = 0; i < 5; i++) {
        s.tagVergehen();
      }
      s.ernten();
      s.nochmal();
      expect(s.beutel, [2000]);
      expect(s.phase, BankPhase.anlegen);
    });
  });

  test('Benachrichtigt die Zuhörer bei jeder Änderung', () {
    final s = spiel(7);
    var aufrufe = 0;
    s.addListener(() => aufrufe++);
    s.start();
    expect(aufrufe, 1);
    allesAnlegen(s);
    expect(aufrufe, 6, reason: 'Fünf Münzen.');
    s.tagVergehen();
    expect(aufrufe, 7);
    s.ernten();
    expect(aufrufe, 8, reason: 'Ein Fehlversuch benachrichtigt (Wackler).');
  });
}
