import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Row;
import 'package:muenzrakete/core/spiele/tabelle_stufe.dart';
import 'package:muenzrakete/core/spiele/welt2_schwierigkeit.dart';
import 'package:muenzrakete/core/spiele/wunschliste_logik.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/ui/screens/places/wunschmond/wunschliste_screen.dart'
    show WunschlisteOrt;

/// Wunschliste auf dem Wunschmond (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP3 – Akzeptanzkriterien 1 und 2; Entwurf Abschnitt 7): Die
/// Werte je Altersstufe entsprechen Tabelle 1 (Spalten 1–3 auf 6–7 / 8–9 /
/// 10 Jahre: Anzahl, Preisbereich, Taschengeld je Tag), und die Logik folgt
/// den Regeln: Wünsche nach Preis sortieren (nur der billigste der übrigen
/// rastet ein, andere springen zurück und zählen als Fehlversuch), ein
/// Sparziel wählen, die Tage bis zum Ziel sehen; „Nochmal“ legt eine neue
/// Liste auf.
void main() {
  /// Das Alter steht für seine Altersstufe (wie `welt1_schwierigkeit_test`).
  WunschlisteWerte werte(int alter) =>
      WunschlisteRegeln.fuer(schwierigkeitsProfil(alter).stufe);

  /// Ein Spiel mit festem Seed und den Werten von [alter].
  WunschlisteZustand spiel(int alter, {int seed = 1}) =>
      WunschlisteZustand(werte: werte(alter), random: Random(seed));

  /// Spielt eine frische Liste in richtiger Reihenfolge zu Ende (ohne
  /// Fehler) und liefert das Spiel in der Wahl-Phase.
  WunschlisteZustand sortiert(int alter, {int seed = 1}) {
    final s = spiel(alter, seed: seed)..start();
    while (s.naechsterErwartet != null) {
      expect(s.legen(s.naechsterErwartet!), WunschErgebnis.ok);
    }
    return s;
  }

  group('Wunschliste: Werte je Altersstufe (Tabelle 1)', () {
    test('6–7 Jahre: 3 Wünsche à 1–5 €, 1 € je Tag', () {
      final w = werte(6);
      expect(w, werte(7), reason: 'Alter 6 und 7 sind dieselbe Stufe.');
      expect(w.anzahl, 3, reason: 'Tabelle 1, Stufe 1: 3 Wünsche.');
      expect(w.minCent, 100, reason: 'Tabelle 1, Stufe 1: Preise ab 1 €.');
      expect(w.maxCent, 500, reason: 'Tabelle 1, Stufe 1: Preise bis 5 €.');
      expect(w.taschengeldCent, 100, reason: 'Tabelle 1, Stufe 1: 1 € je Tag.');
    });

    test('8–9 Jahre: 4 Wünsche à 1–10 €, 1 € je Tag', () {
      final w = werte(8);
      expect(w, werte(9), reason: 'Alter 8 und 9 sind dieselbe Stufe.');
      expect(w.anzahl, 4, reason: 'Tabelle 1, Stufe 2: 4 Wünsche.');
      expect(w.minCent, 100, reason: 'Tabelle 1, Stufe 2: Preise ab 1 €.');
      expect(w.maxCent, 1000, reason: 'Tabelle 1, Stufe 2: Preise bis 10 €.');
      expect(w.taschengeldCent, 100, reason: 'Tabelle 1, Stufe 2: 1 € je Tag.');
    });

    test('10 Jahre: 5 Wünsche à 1–20 €, 2 € je Tag', () {
      final w = werte(10);
      expect(w.anzahl, 5, reason: 'Tabelle 1, Stufe 3: 5 Wünsche.');
      expect(w.minCent, 100, reason: 'Tabelle 1, Stufe 3: Preise ab 1 €.');
      expect(w.maxCent, 2000, reason: 'Tabelle 1, Stufe 3: Preise bis 20 €.');
      expect(w.taschengeldCent, 200, reason: 'Tabelle 1, Stufe 3: 2 € je Tag.');
    });

    test('Die Spalte der Tabelle 1 folgt der Altersstufe (1, 2, 3)', () {
      expect(tabellenStufe(Altersstufe.jahr6bis7), 1);
      expect(tabellenStufe(Altersstufe.jahr8bis9), 2);
      expect(tabellenStufe(Altersstufe.jahr10), 3);
    });

    test('Anzahl und Preisbereich wachsen mit der Stufe; die Preise sind ganze Euro',
        () {
      final stufen = Altersstufe.values.map(WunschlisteRegeln.fuer).toList();
      for (var i = 1; i < stufen.length; i++) {
        expect(stufen[i].anzahl, greaterThan(stufen[i - 1].anzahl),
            reason: 'Mehr Wünsche je Stufe.');
        expect(stufen[i].maxCent, greaterThan(stufen[i - 1].maxCent),
            reason: 'Größerer Preisbereich je Stufe.');
      }
      for (final w in stufen) {
        for (final cent in w.preisSchritte) {
          expect(cent % 100, 0, reason: 'Ganze Euro – ein Euro ist ein Stück.');
        }
        expect(w.preisSchritte.first, w.minCent);
        expect(w.preisSchritte.last, w.maxCent);
      }
    });

    test('Tage bis zum Wunsch: jeden Tag das Taschengeld, aufgerundet', () {
      expect(WunschlisteWerte.tageFuer(100, 100), 1, reason: '1 € zu 1 €/Tag: 1 Tag.');
      expect(WunschlisteWerte.tageFuer(500, 100), 5, reason: '5 € zu 1 €/Tag: 5 Tage.');
      expect(WunschlisteWerte.tageFuer(1000, 100), 10, reason: '10 € zu 1 €/Tag: 10 Tage.');
      expect(WunschlisteWerte.tageFuer(500, 200), 3, reason: '5 € zu 2 €/Tag: 3 Tage (2+2+1).');
      expect(WunschlisteWerte.tageFuer(400, 200), 2, reason: '4 € zu 2 €/Tag: 2 Tage.');
      expect(WunschlisteWerte.tageFuer(100, 200), 1, reason: '1 € zu 2 €/Tag: 1 Tag.');
      expect(WunschlisteWerte.tageFuer(2000, 200), 10, reason: '20 € zu 2 €/Tag: 10 Tage.');
      expect(WunschlisteWerte.tageFuer(0, 100), 0, reason: 'Nichts kostet keine Tage.');
      expect(werte(10).tageBis(700), 4, reason: 'Stufe 3: 7 € zu 2 €/Tag sind 4 Tage.');
      expect(werte(10).maxTage, 10, reason: 'Höchstens 10 Tage (20 €) in Stufe 3.');
      expect(werte(7).maxTage, 5, reason: 'Höchstens 5 Tage (5 €) in Stufe 1.');
    });
  });

  group('Wunschliste: Liste', () {
    test('Die Liste hat so viele Wünsche wie die Stufe, alle mit verschiedenem Preis '
        'im Preisbereich und verschiedenem Bild', () {
      for (final alter in [6, 9, 10]) {
        final s = spiel(alter, seed: 7);
        final w = s.werte;
        expect(s.tisch.length, w.anzahl, reason: 'Alter $alter: ${w.anzahl} Wünsche.');
        final preise = s.tisch.map((wunsch) => wunsch.cent).toSet();
        expect(preise.length, w.anzahl, reason: 'Alter $alter: alle Preise verschieden.');
        for (final wunsch in s.tisch) {
          expect(wunsch.cent >= w.minCent && wunsch.cent <= w.maxCent, isTrue,
              reason: 'Alter $alter: Preis im Bereich (${wunsch.cent} ct).');
          expect(wunsch.cent % 100, 0, reason: 'Ganze Euro.');
        }
        expect(s.tisch.map((wunsch) => wunsch.bild).toSet().length, w.anzahl,
            reason: 'Alter $alter: lauter verschiedene Bilder.');
        for (final wunsch in s.tisch) {
          expect(wunschBilder, contains(wunsch.bild));
          expect(wunsch.asset, 'assets/images/${wunsch.bild}.png');
        }
      }
    });

    test('Gleicher Seed, gleiche Liste (Preise, Bilder, Reihenfolge) – über viele Seeds '
        'kommt jede Preishöhe vor', () {
      for (var seed = 0; seed < 50; seed++) {
        final a = spiel(7, seed: seed).tisch;
        final b = spiel(7, seed: seed).tisch;
        expect(a, b, reason: 'Seed $seed: bestimmt dieselbe Liste.');
        expect(a.length, 3);
      }
      final preise = <int>{};
      for (var seed = 0; seed < 200; seed++) {
        preise.addAll(spiel(7, seed: seed).tisch.map((wunsch) => wunsch.cent));
      }
      expect(preise, {100, 200, 300, 400, 500},
          reason: 'Über 200 Listen kommt jeder Preis der Stufe 1 vor.');
    });

    test('Die Lösung ist aufsteigend: billigster zuerst', () {
      final s = spiel(10, seed: 3);
      final loesung = s.loesung;
      expect(loesung.length, 5);
      for (var i = 1; i < loesung.length; i++) {
        expect(loesung[i].cent, greaterThan(loesung[i - 1].cent));
      }
    });
  });

  group('Wunschliste: Logik', () {
    test('Vor „Los!“ wird nichts gelegt oder gewählt; „Los!“ öffnet das Sortieren', () {
      final s = spiel(7);
      expect(s.phase, WunschlistePhase.intro);
      final wunsch = s.naechsterErwartet!;
      expect(s.legen(wunsch), WunschErgebnis.geschlossen);
      expect(s.waehlen(wunsch), WahlErgebnis.geschlossen);
      expect(s.fehler, 0, reason: 'Ein Tipp vor dem Start ist kein Fehler.');
      s.nochmal();
      expect(s.phase, WunschlistePhase.intro, reason: '„Nochmal“ im Intro ändert nichts.');

      s.start();
      expect(s.phase, WunschlistePhase.sortieren);
      s.start();
      expect(s.phase, WunschlistePhase.sortieren, reason: 'Ein zweiter Start ändert nichts.');
    });

    test('Der billigste Wunsch rastet ein, die Reihe wächst aufsteigend; nach dem letzten '
        'ist Wahl-Phase', () {
      final s = spiel(7)..start();
      var meldungen = 0;
      s.addListener(() => meldungen++);
      final reihenfolge = s.loesung;

      expect(s.reihe, isEmpty);
      expect(s.istErwartet(reihenfolge[0]), isTrue);
      expect(s.istErwartet(reihenfolge[1]), isFalse, reason: 'Nicht der billigste.');

      for (var i = 0; i < reihenfolge.length; i++) {
        expect(s.naechsterErwartet, reihenfolge[i], reason: 'Stelle $i erwartet diesen Wunsch.');
        final davor = meldungen;
        expect(s.legen(reihenfolge[i]), WunschErgebnis.ok);
        expect(meldungen, davor + 1, reason: 'Ein Legen meldet genau einmal.');
        expect(s.gelegt(reihenfolge[i]), isTrue);
        expect(s.reihe.last, reihenfolge[i]);
        if (i < reihenfolge.length - 1) {
          expect(s.phase, WunschlistePhase.sortieren);
        }
      }
      expect(s.phase, WunschlistePhase.waehlen);
      expect(s.naechsterErwartet, isNull, reason: 'Alles liegt.');
      expect(s.offene, isEmpty);
      expect(s.reihe.map((w) => w.cent).toList(), [for (final w in reihenfolge) w.cent]);
      expect(s.fehler, 0);
      expect(s.sterne, 0, reason: 'Vor der Wahl gibt es keine Sterne.');
    });

    test('Ein teurerer Wunsch springt zurück: Er zählt als Fehlversuch, bleibt auf dem '
        'Tisch, die Reihe ändert sich nicht', () {
      final s = spiel(7)..start();
      final reihenfolge = s.loesung;
      final falsch = reihenfolge[2];

      expect(s.legen(falsch), WunschErgebnis.falsch);
      expect(s.fehler, 1);
      expect(s.abgelehnt, falsch);
      expect(s.gelegt(falsch), isFalse);
      expect(s.reihe, isEmpty);
      expect(s.phase, WunschlistePhase.sortieren);
      expect(s.offene.length, 3, reason: 'Alle drei liegen noch auf dem Tisch.');

      // Derselbe Wunsch noch einmal: noch ein Fehlversuch.
      expect(s.legen(falsch), WunschErgebnis.falsch);
      expect(s.fehler, 2);

      // Der richtige Wunsch rastet ein – der abgelehnte ist nicht mehr markiert.
      expect(s.legen(reihenfolge[0]), WunschErgebnis.ok);
      expect(s.abgelehnt, isNull);
      expect(s.fehler, 2, reason: 'Der Fehlversuch bleibt gezählt.');

      // Nun ist der zweite der billigste der übrigen – der dritte immer noch nicht.
      expect(s.naechsterErwartet, reihenfolge[1]);
      expect(s.legen(reihenfolge[2]), WunschErgebnis.falsch);
      expect(s.fehler, 3);
      expect(s.legen(reihenfolge[1]), WunschErgebnis.ok);
      expect(s.legen(reihenfolge[0]), WunschErgebnis.geschlossen,
          reason: 'Ein schon gelegter Wunsch lässt sich nicht noch einmal legen.');
    });

    test('Ein Fremder (nicht auf der Liste) wird abgewiesen – ohne Fehler', () {
      final s = spiel(7)..start();
      const fremd = Wunsch(bild: 'teddy', cent: 999);
      expect(s.legen(fremd), WunschErgebnis.geschlossen);
      expect(s.fehler, 0);
      expect(s.waehlen(fremd), WahlErgebnis.geschlossen);
    });

    test('Sparziel wählen: Jeder Wunsch der Reihe darf es sein; die Tage folgen dem Preis '
        '(Stufe 1: 1 € je Tag)', () {
      for (final ziel in sortiert(7, seed: 2).reihe) {
        final frisch = sortiert(7, seed: 2);
        expect(frisch.waehlen(ziel), WahlErgebnis.ok);
        expect(frisch.phase, WunschlistePhase.geschafft);
        expect(frisch.sparziel, ziel);
        expect(frisch.tageBisZiel, ziel.cent ~/ 100);
        expect(frisch.sterne, 3, reason: 'Ohne Fehlversuche → 3 Sterne.');
      }
    });

    test('Sterne nach Fehlversuchen: 0 → 3, 1–2 → 2, ab 3 → 1', () {
      for (final (fehler, sterne) in [(0, 3), (1, 2), (2, 2), (3, 1)]) {
        final s = spiel(7, seed: 2)..start();
        for (var i = 0; i < fehler; i++) {
          expect(s.legen(s.loesung[2]), WunschErgebnis.falsch);
        }
        while (s.naechsterErwartet != null) {
          expect(s.legen(s.naechsterErwartet!), WunschErgebnis.ok);
        }
        expect(s.phase, WunschlistePhase.waehlen);
        expect(s.sterne, 0, reason: 'Vor der Wahl gibt es keine Sterne.');
        expect(s.waehlen(s.reihe[1]), WahlErgebnis.ok);
        expect(s.sterne, sterne, reason: '$fehler Fehlversuche → $sterne Sterne.');
      }
    });

    test('Mit 10 Jahren: 2 € je Tag – die Tage sind der Preis geteilt durch 2, aufgerundet',
        () {
      final s = sortiert(10, seed: 5);
      expect(s.reihe.length, 5);
      for (final ziel in s.reihe) {
        expect(s.werte.tageBis(ziel.cent), (ziel.cent + 199) ~/ 200);
      }
      final teuer = s.reihe.last;
      expect(s.waehlen(teuer), WahlErgebnis.ok);
      expect(s.tageBisZiel, (teuer.cent + 199) ~/ 200);
      expect(s.tageBisZiel, lessThanOrEqualTo(10), reason: 'Höchstens 10 Tage (20 €).');
    });

    test('In der Geschafft-Phase wird nichts mehr gelegt oder gewählt', () {
      final s = sortiert(7);
      final ziel = s.reihe.first;
      expect(s.waehlen(ziel), WahlErgebnis.ok);
      expect(s.legen(ziel), WunschErgebnis.geschlossen);
      expect(s.waehlen(s.reihe[1]), WahlErgebnis.geschlossen,
          reason: 'Das Sparziel steht – keine zweite Wahl.');
      expect(s.sparziel, ziel);
    });

    test('„Nochmal“ nach der Feier legt eine neue Liste auf: Intro, alles zurückgesetzt, '
        'eine zweite Runde zählt wieder', () {
      final s = sortiert(7, seed: 4);
      final ersteTisch = s.tisch;
      expect(s.waehlen(s.reihe.last), WahlErgebnis.ok);
      expect(s.sterne, 3);

      s.nochmal();
      expect(s.phase, WunschlistePhase.intro);
      expect(s.reihe, isEmpty);
      expect(s.sparziel, isNull);
      expect(s.tageBisZiel, 0);
      expect(s.sterne, 0);
      expect(s.fehler, 0);
      expect(s.tisch.length, 3);
      expect(s.offene.length, 3);
      expect(s.tisch.map((w) => w.cent).toSet().length, 3,
          reason: 'Eine neue Liste: drei verschiedene Preise.');
      expect(s.tisch.map((w) => w.bild).toSet().length, 3,
          reason: 'Eine neue Liste: drei verschiedene Bilder.');
      // Eine neue Liste ist auch mit demselben Seed eine andere (der Zufall
      // läuft weiter) – mindestens Preise oder Reihenfolge wechseln.
      final gleicheListe = s.tisch.first == ersteTisch.first &&
          s.tisch.last == ersteTisch.last &&
          s.tisch[1].cent == ersteTisch[1].cent;
      expect(gleicheListe, isFalse, reason: 'Neu gemischt, nicht dieselbe Liste.');
      // Ein Tipp auf die alte Wahl-Fläche (falls noch eine käme) tut nichts.
      expect(s.waehlen(ersteTisch.first), WahlErgebnis.geschlossen);

      // Zweite Runde mit einem Fehlversuch → 2 Sterne.
      s.start();
      expect(s.legen(s.loesung[1]), WunschErgebnis.falsch);
      while (s.naechsterErwartet != null) {
        expect(s.legen(s.naechsterErwartet!), WunschErgebnis.ok);
      }
      expect(s.waehlen(s.reihe.first), WahlErgebnis.ok);
      expect(s.sterne, 2);
      expect(s.tageBisZiel, s.reihe.first.cent ~/ 100);
    });

    test('Die Werte müssen zur Liste passen (assert)', () {
      expect(
        () => WunschlisteZustand(
          werte: const WunschlisteWerte(
            anzahl: 7,
            minCent: 100,
            maxCent: 500,
            taschengeldCent: 100,
          ),
          random: Random(1),
        ),
        throwsA(isA<AssertionError>()),
        reason: 'Sechs Preise reichen nicht für sieben verschiedene Wünsche.',
      );
    });
  });

  group('Wunschliste: Kachel auf dem Wunschmond', () {
    const ort = WunschlisteOrt();

    test('Key, Name, Unterzeile und Piktogramm sind unverändert; die Kachel ist offen',
        () {
      expect(ort.id, 'wunschliste', reason: 'Stabile Orts-ID (Key ort_karte_wunschliste).');
      expect(ort.name, 'Wunschliste', reason: 'Der Name bleibt.');
      expect(ort.unterzeile, 'Wünsche sortieren');
      expect(ort.nochZu, isFalse, reason: 'Seit AP3 ist die Wunschliste spielbar.');
      expect(ort.pictogram, isA<Row>(), reason: 'Geschenk und Sortier-Pfeil bleiben.');
    });
  });
}
