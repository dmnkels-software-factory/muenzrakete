import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/core/spiele/eisdiele_logik.dart';
import 'package:muenzrakete/core/spiele/tabelle_stufe.dart';
import 'package:muenzrakete/core/spiele/welt2_schwierigkeit.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';

/// Eisdiele auf dem Wunschmond (Issue „Sechs neue Welten mit 18 Minispielen“,
/// AP1 – Akzeptanzkriterium 5 und Entwurf Abschnitt 7): Die Werte je
/// Altersstufe entsprechen Tabelle 1 (Spalten 1–3 auf 6–7 / 8–9 / 10 Jahre),
/// und die Tagesschleife folgt den Regeln: Jeden Tag 1 €, Eis kaufen oder
/// sparen, der große Wunsch erscheint nach der halben Rundenzahl (aufgerundet),
/// am letzten Tag wird bewertet. Reicht das Geld nicht, bleibt der Wunsch in
/// der Nochmal-Phase sichtbar (Hinweis des Tests zu PR #33), damit das Kind
/// Wunschpreis und Sparschwein vergleichen kann.
void main() {
  /// Das Alter steht für seine Altersstufe (wie `welt1_schwierigkeit_test`).
  EisdieleWerte werte(int alter) =>
      EisdieleRegeln.fuer(schwierigkeitsProfil(alter).stufe);

  group('Eisdiele: Werte je Altersstufe (Tabelle 1)', () {
    test('6–7 Jahre: 5 Tage, Eis 1 €, Wunsch 4 €', () {
      final w = werte(6);
      expect(w, werte(7), reason: 'Alter 6 und 7 sind dieselbe Stufe.');
      expect(w.tage, 5, reason: 'Tabelle 1, Stufe 1: 5 Tage.');
      expect(w.eisCent, 100, reason: 'Tabelle 1, Stufe 1: Eis 1 €.');
      expect(w.wunschCent, 400, reason: 'Tabelle 1, Stufe 1: Wunsch 4 €.');
      expect(
        EisdieleWerte.taschengeldCent,
        100,
        reason: 'Jeden Tag 1 € Taschengeld.',
      );
    });

    test('8–9 Jahre: 6 Tage, Eis 1 €, Wunsch 5 €', () {
      final w = werte(8);
      expect(w, werte(9), reason: 'Alter 8 und 9 sind dieselbe Stufe.');
      expect(w.tage, 6, reason: 'Tabelle 1, Stufe 2: 6 Tage.');
      expect(w.eisCent, 100, reason: 'Tabelle 1, Stufe 2: Eis 1 €.');
      expect(w.wunschCent, 500, reason: 'Tabelle 1, Stufe 2: Wunsch 5 €.');
    });

    test('10 Jahre: 8 Tage, Eis 2 €, Wunsch 6 €', () {
      final w = werte(10);
      expect(w.tage, 8, reason: 'Tabelle 1, Stufe 3: 8 Tage.');
      expect(w.eisCent, 200, reason: 'Tabelle 1, Stufe 3: Eis 2 €.');
      expect(w.wunschCent, 600, reason: 'Tabelle 1, Stufe 3: Wunsch 6 €.');
    });

    test('Die Spalte der Tabelle 1 folgt der Altersstufe (1, 2, 3)', () {
      expect(tabellenStufe(Altersstufe.jahr6bis7), 1);
      expect(tabellenStufe(Altersstufe.jahr8bis9), 2);
      expect(tabellenStufe(Altersstufe.jahr10), 3);
    });

    test('Der Wunsch erscheint nach der halben Rundenzahl, aufgerundet', () {
      expect(werte(7).wunschAbTag, 3, reason: '5 Tage → Tag 3.');
      expect(werte(9).wunschAbTag, 3, reason: '6 Tage → Tag 3.');
      expect(werte(10).wunschAbTag, 4, reason: '8 Tage → Tag 4.');
      for (final stufe in Altersstufe.values) {
        final w = EisdieleRegeln.fuer(stufe);
        expect(
          w.wunschAbTag >= 3,
          isTrue,
          reason:
              '${stufe.name}: Vor dem Wunsch bleibt Zeit für mindestens '
              'zwei Entscheidungen (Annahme der Spezifikation).',
        );
      }
    });

    test('Das Taschengeld aller Tage reicht für den Wunsch plus ein Eis', () {
      for (final stufe in Altersstufe.values) {
        final w = EisdieleRegeln.fuer(stufe);
        final einkommen = w.tage * EisdieleWerte.taschengeldCent;
        expect(
          einkommen - w.eisCent,
          greaterThanOrEqualTo(w.wunschCent),
          reason:
              '${stufe.name}: Ein Eis ist erlaubt, ohne den Wunsch zu '
              'gefährden („Sparen heißt verzichten“ – zweimal Eis verhindert ihn).',
        );
        expect(
          einkommen - 2 * w.eisCent,
          lessThan(w.wunschCent),
          reason: '${stufe.name}: Zweimal Eis verhindert den Wunsch.',
        );
      }
    });
  });

  group('Eisdiele: Tagesschleife', () {
    test(
      'Vor „Los!“ gibt es keine Entscheidung; „Los!“ startet Tag 1 mit 1 €',
      () {
        final spiel = EisdieleZustand(werte: werte(7));
        expect(spiel.phase, EisdielePhase.intro);
        expect(spiel.tag, 0, reason: 'Vor dem Start läuft kein Tag.');
        expect(spiel.wunschSichtbar, isFalse);
        expect(spiel.eisKaufen(), EisdieleErgebnis.geschlossen);
        expect(spiel.sparen(), EisdieleErgebnis.geschlossen);
        expect(spiel.tag, 0, reason: 'Auch nach dem Versuch läuft kein Tag.');

        spiel.start();
        expect(spiel.phase, EisdielePhase.spielen);
        expect(spiel.tag, 1);
        expect(spiel.gespartCent, 100, reason: 'Am ersten Tag kommt 1 € dazu.');
        expect(spiel.wunschSichtbar, isFalse, reason: 'Vor Tag 3 kein Wunsch.');
        expect(
          spiel.eisBezahlbar,
          isTrue,
          reason: '1 € reicht für das 1-€-Eis.',
        );

        spiel.start();
        expect(spiel.tag, 1, reason: 'Ein zweiter Start ändert nichts.');
      },
    );

    test(
      'Jeden Tag sparen erfüllt den Wunsch am letzten Tag mit 3 Sternen',
      () {
        final spiel = EisdieleZustand(werte: werte(7));
        var meldungen = 0;
        spiel.addListener(() => meldungen++);

        spiel.start();
        for (var tag = 1; tag <= 5; tag++) {
          expect(spiel.tag, tag, reason: 'Tag $tag läuft.');
          expect(
            spiel.letzterTag,
            tag == 5,
            reason: 'Nur Tag 5 ist der letzte.',
          );
          expect(
            spiel.wunschSichtbar,
            tag >= 3,
            reason: 'Der Wunsch ab Tag 3.',
          );
          expect(spiel.sparen(), EisdieleErgebnis.ok);
        }
        expect(spiel.phase, EisdielePhase.geschafft);
        expect(spiel.gespartCent, 500, reason: 'Fünf Tage je 1 €.');
        expect(spiel.wunschBezahlbar, isTrue);
        expect(spiel.sterne, 3, reason: 'Kein Eis → 3 Sterne.');
        expect(spiel.eisGegessen, 0);
        expect(
          spiel.wunschSichtbar,
          isFalse,
          reason:
              'Nach dem Erfolg deckt die Belohnung das Spielfeld ab – '
              'kein Wunsch mehr.',
        );
        expect(
          spiel.sparen(),
          EisdieleErgebnis.geschlossen,
          reason: 'Nach dem Ende ist Schluss.',
        );
        expect(meldungen, 6, reason: 'Start plus fünf Tage melden je einmal.');
      },
    );

    test('Ein Eis gekauft: Der Wunsch klappt trotzdem mit 2 Sternen', () {
      final spiel = EisdieleZustand(werte: werte(7));
      spiel.start();
      expect(spiel.eisKaufen(), EisdieleErgebnis.ok);
      expect(spiel.eisGegessen, 1);
      expect(spiel.tag, 2, reason: 'Der nächste Tag beginnt.');
      expect(
        spiel.gespartCent,
        100,
        reason:
            'Das 1 € von Tag 1 ist ausgegeben – im Schwein liegt nur das '
            'neue Taschengeld von Tag 2.',
      );
      for (var tag = 2; tag <= 5; tag++) {
        expect(spiel.sparen(), EisdieleErgebnis.ok);
      }
      expect(spiel.phase, EisdielePhase.geschafft);
      expect(spiel.gespartCent, 400);
      expect(
        spiel.sterne,
        2,
        reason: 'Ein Eis → 2 Sterne (Regel des Spielstands).',
      );
    });

    test('Zweimal Eis: Das Geld reicht nicht – Kosmo bietet „Nochmal“ an, das '
        'den Tag 1 mit leerem Schwein neu startet', () {
      final spiel = EisdieleZustand(werte: werte(7));
      spiel.nochmal();
      expect(
        spiel.phase,
        EisdielePhase.intro,
        reason: '„Nochmal“ vor dem Ende ändert nichts.',
      );

      spiel.start();
      expect(spiel.eisKaufen(), EisdieleErgebnis.ok);
      expect(spiel.sparen(), EisdieleErgebnis.ok);
      expect(spiel.eisKaufen(), EisdieleErgebnis.ok);
      expect(spiel.sparen(), EisdieleErgebnis.ok);
      expect(spiel.sparen(), EisdieleErgebnis.ok);
      expect(spiel.phase, EisdielePhase.nochmal);
      expect(spiel.gespartCent, 300, reason: '5 € minus zweimal Eis.');
      expect(spiel.sterne, 0, reason: 'Kein Erfolg → keine Sterne.');
      expect(
        spiel.wunschSichtbar,
        isTrue,
        reason:
            'In der Nochmal-Phase bleibt der Wunsch stehen (Hinweis des '
            'Tests zu PR #33): Das Kind soll Wunschpreis und Schwein '
            'vergleichen können, während Kosmo sagt, dass es nicht reichte.',
      );
      expect(spiel.eisKaufen(), EisdieleErgebnis.geschlossen);
      expect(spiel.sparen(), EisdieleErgebnis.geschlossen);

      spiel.nochmal();
      expect(spiel.phase, EisdielePhase.spielen);
      expect(spiel.tag, 1);
      expect(
        spiel.gespartCent,
        100,
        reason: 'Neuer Versuch: nur das Taschengeld von Tag 1.',
      );
      expect(spiel.eisGegessen, 0);
      expect(
        spiel.wunschSichtbar,
        isFalse,
        reason: 'Die neue Runde beginnt vor dem Wunsch-Tag.',
      );
    });

    test(
      'In der Nochmal-Phase bleibt der große Wunsch mit seinem Preis sichtbar, '
      'bis „Nochmal“ die neue Runde startet (Hinweis des Tests zu PR #33)',
      () {
        final spiel = EisdieleZustand(werte: werte(7));
        spiel.start();
        // Zweimal Eis, sonst sparen: 3 € reichen nicht für den 4-€-Wunsch.
        expect(spiel.eisKaufen(), EisdieleErgebnis.ok);
        expect(spiel.sparen(), EisdieleErgebnis.ok);
        expect(spiel.eisKaufen(), EisdieleErgebnis.ok);
        expect(spiel.sparen(), EisdieleErgebnis.ok);
        expect(spiel.sparen(), EisdieleErgebnis.ok);
        expect(spiel.phase, EisdielePhase.nochmal);

        // Der Wunsch steht weiter da – mit unverändertem Preis; das Schwein
        // zeigt, dass es nicht reicht.
        expect(spiel.wunschSichtbar, isTrue);
        expect(spiel.werte.wunschCent, 400);
        expect(spiel.wunschBezahlbar, isFalse);
        expect(spiel.gespartCent, 300);
        expect(
          spiel.tag,
          5,
          reason: 'Der letzte Tag bleibt stehen, bis das Kind neu startet.',
        );

        // Erst „Nochmal“ beendet die Runde: Tag 1, der Wunsch wartet wieder.
        spiel.nochmal();
        expect(spiel.phase, EisdielePhase.spielen);
        expect(spiel.tag, 1);
        expect(
          spiel.wunschSichtbar,
          isFalse,
          reason: 'Am Tag 1 der neuen Runde ist der Wunsch noch nicht da.',
        );
      },
    );

    test(
      '„Nochmal“ nach der Feier startet eine frische Sitzung: Tag 1, 1 €, '
      'keine Sterne – ein zweiter Durchlauf zählt wieder (Review PR #33)',
      () {
        final spiel = EisdieleZustand(werte: werte(7));
        spiel.start();
        for (var tag = 1; tag <= 5; tag++) {
          expect(spiel.sparen(), EisdieleErgebnis.ok);
        }
        expect(spiel.phase, EisdielePhase.geschafft);
        expect(spiel.sterne, 3);

        // „Nochmal“ in der Belohnung: Feier vorbei, Tag 1 mit leerem Schwein.
        spiel.nochmal();
        expect(
          spiel.phase,
          EisdielePhase.spielen,
          reason: 'Nach der Feier wird wieder gespielt.',
        );
        expect(spiel.tag, 1, reason: 'Die neue Sitzung beginnt an Tag 1.');
        expect(
          spiel.gespartCent,
          100,
          reason: 'Wieder nur das Taschengeld von Tag 1.',
        );
        expect(
          spiel.eisGegessen,
          0,
          reason: 'Die Eis des ersten Durchlaufs zählen nicht mehr.',
        );
        expect(
          spiel.sterne,
          0,
          reason: 'Die Sterne des ersten Durchlaufs gehören dessen Feier.',
        );
        expect(spiel.wunschSichtbar, isFalse);
        expect(
          spiel.wunschBezahlbar,
          isFalse,
          reason: 'Der zweite Durchlauf beginnt ohne Geld für den Wunsch.',
        );

        // Zweiter Durchlauf mit einem Eis → wieder geschafft, 2 Sterne.
        expect(spiel.eisKaufen(), EisdieleErgebnis.ok);
        for (var tag = 2; tag <= 5; tag++) {
          expect(spiel.sparen(), EisdieleErgebnis.ok);
        }
        expect(spiel.phase, EisdielePhase.geschafft);
        expect(spiel.gespartCent, 400);
        expect(
          spiel.sterne,
          2,
          reason: 'Ein Eis → 2 Sterne wie im ersten Durchlauf.',
        );
      },
    );

    test('„Nochmal“ im Intro und im laufenden Spiel ändert nichts', () {
      final spiel = EisdieleZustand(werte: werte(7));
      spiel.nochmal();
      expect(
        spiel.phase,
        EisdielePhase.intro,
        reason: 'Vor „Los!“ gibt es nichts neu zu starten.',
      );
      expect(spiel.tag, 0);

      spiel.start();
      expect(spiel.sparen(), EisdieleErgebnis.ok);
      spiel.nochmal();
      expect(
        spiel.phase,
        EisdielePhase.spielen,
        reason: 'Ein laufendes Spiel wird nicht abgebrochen.',
      );
      expect(spiel.tag, 2, reason: 'Tag 2 bleibt der laufende Tag.');
      expect(spiel.gespartCent, 200, reason: 'Das Gesparte bleibt.');
    });

    test('Eis ohne genug Geld: freundlicher Hinweis, der Tag läuft weiter', () {
      // Mit 10 Jahren kostet das Eis 2 € – am ersten Tag ist nur 1 € da.
      final spiel = EisdieleZustand(werte: werte(10));
      spiel.start();
      expect(spiel.eisBezahlbar, isFalse);
      expect(spiel.eisKaufen(), EisdieleErgebnis.keinGeld);
      expect(spiel.tag, 1, reason: 'Der Tag bleibt.');
      expect(spiel.phase, EisdielePhase.spielen);
      expect(spiel.gespartCent, 100, reason: 'Das Geld bleibt.');
      expect(spiel.eisGegessen, 0);
    });

    test('Mit 10 Jahren: acht Tage sparen erfüllt den 6-€-Wunsch', () {
      final spiel = EisdieleZustand(werte: werte(10));
      spiel.start();
      for (var tag = 1; tag <= 8; tag++) {
        expect(spiel.tag, tag);
        expect(spiel.wunschSichtbar, tag >= 4, reason: 'Der Wunsch ab Tag 4.');
        expect(spiel.sparen(), EisdieleErgebnis.ok);
      }
      expect(spiel.phase, EisdielePhase.geschafft);
      expect(spiel.gespartCent, 800);
      expect(spiel.sterne, 3);
    });
  });
}
