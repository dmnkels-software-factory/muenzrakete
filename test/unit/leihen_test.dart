import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/core/registry/place_registry.dart';
import 'package:muenzrakete/core/spiele/leihen_logik.dart';
import 'package:muenzrakete/core/spiele/welt6_schwierigkeit.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/ui/screens/places/zinsinsel/leihen_screen.dart';
import 'package:muenzrakete/ui/screens/places/zinsinsel/zinsinsel_orte.dart';

/// „Leihen kostet etwas“ auf der Zinsinsel (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP14 – Akzeptanzkriterium 1 und 2): Das Kind leiht von
/// Kosmo 5 € (bzw. 10 €), muss 6 € (12 €) zurückgeben – die rote Münze aus
/// dem eigenen Beutel ist der Preis des Leihens –, und die Beträge richten
/// sich nach der Altersstufe (Tabelle 1).
void main() {
  /// Das Alter steht für seine Altersstufe (wie `welt1_schwierigkeit_test`).
  LeihWerte werte(int alter) =>
      LeihRegeln.fuer(schwierigkeitsProfil(alter).stufe);

  /// Ein frischer Zustand für [alter], das Geld schon beim Kind.
  LeihZustand gestartet(int alter) =>
      LeihZustand(werte: werte(alter))..start()..geldNehmen();

  group('Leihen kostet etwas: Werte je Altersstufe (Tabelle 1, AK2)', () {
    test('6–7 Jahre leihen 5 € in fünf 1-€-Stücken und geben 6 € zurück', () {
      final w = werte(6);
      expect(w, werte(7), reason: 'Alter 6 und 7 sind dieselbe Stufe.');
      final z = LeihZustand(werte: w);
      expect(z.gelieheneStuecke, [100, 100, 100, 100, 100],
          reason: 'Stufe 1: fünf zählbare 1-€-Stücke („gezählt, nicht gerechnet“).');
      expect(z.kostenStuecke, [100], reason: 'Die rote Münze ist 1 €.');
      expect(z.stueckCent, 100);
    });

    test('8–9 Jahre leihen 5 € in fünf 1-€-Stücken und geben 6 € zurück', () {
      final z = LeihZustand(werte: werte(9));
      expect(z.gelieheneStuecke, [100, 100, 100, 100, 100],
          reason: 'Stufe 2 wie Stufe 1 (Tabelle 1: 5 €, 6 €).');
      expect(z.kostenStuecke, [100]);
    });

    test('10 Jahre leihen 10 € in fünf 2-€-Stücken und geben 12 € zurück', () {
      final w = werte(10);
      final z = LeihZustand(werte: w);
      expect(w.geliehenCent, 1000, reason: 'Tabelle 1, Stufe 3: 10 € leihen.');
      expect(w.zurueckCent, 1200, reason: 'Tabelle 1, Stufe 3: 12 € zurück.');
      expect(w.kostenCent, 200, reason: 'Leihen kostet 2 €.');
      expect(z.gelieheneStuecke, [200, 200, 200, 200, 200],
          reason: 'Ab Stufe 3 Stücke zu 2 € – die rote Münze ist genauso groß.');
      expect(z.kostenStuecke, [200], reason: 'Die rote Münze ist 2 €.');
    });
  });

  group('Leihen kostet etwas: Ablauf (AK1)', () {
    test('Das Spiel beginnt im Intro; „Los!“ lässt Kosmo das Geld hinhalten', () {
      final z = LeihZustand(werte: werte(7));
      expect(z.phase, LeihPhase.intro);
      expect(z.geldNehmen(), LeihErgebnis.geschlossen,
          reason: 'Vor „Los!“ gibt es kein Geld.');
      expect(z.fertigTippen(), LeihErgebnis.geschlossen);
      z.start();
      expect(z.phase, LeihPhase.leihen);
      z.start();
      expect(z.phase, LeihPhase.leihen, reason: 'Ein zweiter Start ändert nichts.');
    });

    test('Geld nehmen: Die fünf Stücke liegen beim Kind, die rote Münze im Beutel', () {
      final z = LeihZustand(werte: werte(7))..start();
      expect(z.roteBeimKind, isFalse, reason: 'Vor dem Nehmen liegt nichts beim Kind.');
      expect(z.geldNehmen(), LeihErgebnis.ok);
      expect(z.phase, LeihPhase.zurueckgeben);
      expect(z.gelieheneBeimKind, 5);
      expect(z.roteBeimKind, isTrue, reason: 'Die rote Münze kommt aus dem eigenen Beutel.');
      expect(z.geldNehmen(), LeihErgebnis.geschlossen,
          reason: 'Das Geld lässt sich nur einmal nehmen.');
    });

    test('Stück für Stück zurück: Jeder Tipp zählt; ohne Lesen bleibt die rote Münze übrig', () {
      final z = gestartet(7);
      for (var i = 1; i <= 5; i++) {
        expect(z.muenzeZurueck(rote: false), LeihErgebnis.ok);
        expect(z.gelieheneZurueck, i);
        expect(z.gelieheneBeimKind, 5 - i);
        expect(z.phase, LeihPhase.zurueckgeben, reason: 'Ohne die rote Münze ist nicht Schluss.');
      }
      expect(z.gelieheneKomplett, isTrue);
      expect(z.muenzeZurueck(rote: false), LeihErgebnis.muenzeWeg,
          reason: 'Kein sechstes gelbes Stück.');
      expect(z.roteZurueck, isFalse, reason: 'Die rote Münze fehlt noch – das kostet das Leihen.');
    });

    test('Die rote Münze darf auch früher zurück; mit der letzten Münze ist der Ort geschafft', () {
      final z = gestartet(7);
      expect(z.muenzeZurueck(rote: true), LeihErgebnis.ok);
      expect(z.roteZurueck, isTrue);
      expect(z.muenzeZurueck(rote: true), LeihErgebnis.muenzeWeg,
          reason: 'Die rote Münze gibt es nur einmal.');
      expect(z.phase, LeihPhase.zurueckgeben);
      for (var i = 0; i < 4; i++) {
        z.muenzeZurueck(rote: false);
      }
      expect(z.phase, LeihPhase.zurueckgeben, reason: 'Noch liegt ein Stück beim Kind.');
      expect(z.muenzeZurueck(rote: false), LeihErgebnis.ok);
      expect(z.phase, LeihPhase.geschafft);
      expect(z.sterne, 3, reason: 'Ohne Fehlversuch gibt es drei Sterne.');
      expect(z.muenzeZurueck(rote: false), LeihErgebnis.geschlossen,
          reason: 'Nach dem Erfolg gibt es keine Handlung mehr.');
    });

    test('„Fertig“ ohne die rote Münze: Kosmo erklärt es, der Versuch kostet Sterne', () {
      final z = gestartet(7);
      expect(z.fertigTippen(), LeihErgebnis.geschlossen,
          reason: 'Solange Stücke beim Kind liegen, tut „Fertig“ nichts.');
      for (var i = 0; i < 5; i++) {
        z.muenzeZurueck(rote: false);
      }
      expect(z.fertigTippen(), LeihErgebnis.roteFehlt);
      expect(z.fehler, 1);
      expect(z.phase, LeihPhase.zurueckgeben, reason: 'Das Spiel läuft weiter.');
      expect(z.fertigTippen(), LeihErgebnis.roteFehlt);
      expect(z.fehler, 2, reason: 'Jeder Versuch zählt.');
      expect(z.muenzeZurueck(rote: true), LeihErgebnis.ok);
      expect(z.phase, LeihPhase.geschafft);
      expect(z.sterne, GameState.sterneFuerFehler(2),
          reason: 'Sterne nach der Regel des Spielstands.');
    });

    test('„Nochmal“ startet aus der Feier eine frische Runde mit Kosmos Angebot', () {
      final z = gestartet(7);
      for (var i = 0; i < 5; i++) {
        z.muenzeZurueck(rote: false);
      }
      z.fertigTippen();
      z.muenzeZurueck(rote: true);
      z.nochmal();
      expect(z.phase, LeihPhase.leihen, reason: 'Kosmo hält das Geld wieder hin.');
      expect(z.gelieheneBeimKind, 5);
      expect(z.gelieheneZurueck, 0);
      expect(z.roteZurueck, isFalse);
      expect(z.fehler, 0);
      expect(z.sterne, 0);
      z.nochmal();
      expect(z.phase, LeihPhase.leihen, reason: 'Im laufenden Spiel ändert „Nochmal“ nichts.');
    });

    test('Der Zustand meldet jede Änderung an Zuhörer', () {
      final z = LeihZustand(werte: werte(10));
      var meldungen = 0;
      z.addListener(() => meldungen++);
      z.start();
      z.geldNehmen();
      for (var i = 0; i < 5; i++) {
        z.muenzeZurueck(rote: false);
      }
      z.muenzeZurueck(rote: true);
      z.nochmal();
      expect(meldungen, 9, reason: 'Start, Nehmen, fünf Stücke, rote Münze, Nochmal.');
    });
  });

  group('Leihen kostet etwas: Ort und Kachel der Zinsinsel', () {
    test('Der Ort hat die ID des Welt-Katalogs und ist offen', () {
      const ort = LeihenOrt();
      expect(ort.id, LeihenOrt.idWert);
      expect(ort.id, 'leihen');
      expect(WeltKatalog.orte(WeltId.zinsinsel), contains(ort.id));
      expect(ort.name, 'Leihen kostet etwas');
      expect(ort.unterzeile, isNotEmpty, reason: 'Die Kachel hat eine Unterzeile.');
      expect(ort.unterzeile, contains('teurer'));
      expect(ort.nochZu, isFalse, reason: 'Seit AP14 ist das Spiel spielbar.');
      for (final bild in [
        LeihenOrt.leihenBild,
        LeihenScreen.handBild,
        LeihenScreen.roteMuenzeBild,
        LeihenScreen.kosmoBild,
        LeihenScreen.geldsackBild,
      ]) {
        expect(File(bild).existsSync(), isTrue, reason: 'Bild fehlt: $bild');
      }
      expect(LeihenScreen.belohnungXp, 30);
      expect(LeihenScreen.belohnungCent, 20);
    });

    test('Die drei Orte der Zinsinsel stehen in Katalog-Reihenfolge; nur Sparen-oder-Leihen ist noch zu', () {
      expect(
        zinsinselOrte.map((o) => o.id).toList(),
        WeltKatalog.orte(WeltId.zinsinsel),
      );
      expect(zinsinselOrte.where((o) => o.nochZu).map((o) => o.id), ['sparenOderLeihen'],
          reason: 'AP15 baut „Erst sparen oder gleich leihen“.');
      expect(placeRegistry.finde('leihen'), isA<LeihenOrt>(),
          reason: 'Der Router öffnet den Ort unter seiner ID.');
    });

    test('Das Kachel-Bild des Leihens ist ein eigenes Bild (nicht das der Spar-oder-Leih-Kachel)', () {
      expect(LeihenOrt.leihenBild, isNot(SparenOderLeihenOrt.leihenBild),
          reason: 'Zwei Kacheln mit demselben Bild sind ohne Lesen nicht unterscheidbar.');
    });
  });
}
