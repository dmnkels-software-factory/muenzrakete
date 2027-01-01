import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Key;
import 'package:muenzrakete/core/fortschritt/freischaltung_regeln.dart';
import 'package:muenzrakete/core/rakete/raketen_regeln.dart';
import 'package:muenzrakete/core/registry/place_registry.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/spiele/angebots_detektiv_logik.dart';
import 'package:muenzrakete/core/spiele/tabelle_stufe.dart';
import 'package:muenzrakete/core/spiele/welt4_schwierigkeit.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/ort_fortschritt.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/ui/screens/places/schnaepchenstern/angebots_detektiv_screen.dart';
import 'package:muenzrakete/ui/screens/places/schnaepchenstern/schnaepchenstern_orte.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';

/// Angebots-Detektiv auf dem Schnäppchen-Stern (Issue „Sechs neue Welten mit
/// 18 Minispielen“, AP9 – Akzeptanzkriterien 1, 2 und 4; Entwurf Abschnitt
/// 7): Die Zahl der Fälle je Altersstufe entspricht Tabelle 1 (Spalten 1–3
/// auf 6–7 / 8–9 / 10 Jahre: 3 / 4 / 5 Fälle), die Beträge der Begründung
/// (ganze Euro bis 5 / 10 €, 50 ct und bis 20 € ab Stufe 3) wie bei Zwei
/// Läden; und die Logik folgt den Regeln: Ein Angebot ist wirklich billiger,
/// wenn hinter dem Prozent-Schild **weniger Münzen** stehen als beim
/// normalen Preis – sonst Schwindel (gleich teuer oder teurer). Das richtige
/// Urteil löst den Fall (Stern, „Weiter“), das falsche ist ein Fehlversuch
/// mit neuem Versuch; nach dem letzten Fall ist der Ort geschafft (Sterne
/// nach Fehlversuchen); „Nochmal“ legt ein neues Spiel auf. Jedes Spiel hat
/// mindestens ein echtes Angebot und einen Schwindel. Mit allen drei Orten
/// des Schnäppchen-Sterns schaltet der bestehende Mechanismus den Fleißstern
/// frei (Sterne, Fortschrittsring, Raketenteil).
void main() {
  /// Das Alter steht für seine Altersstufe (wie `zwei_laeden_test`).
  AngebotsDetektivWerte werte(int alter) =>
      AngebotsDetektivRegeln.fuer(schwierigkeitsProfil(alter).stufe);

  /// Ein Spiel mit festem Seed und den Werten von [alter], schon gestartet.
  AngebotsDetektivZustand spiel(int alter, {int seed = 1, bool starten = true}) {
    final s = AngebotsDetektivZustand(
      werte: werte(alter),
      random: Random(seed),
    );
    if (starten) s.start();
    return s;
  }

  /// Das falsche Urteil für den laufenden Fall.
  DetektivWahl falsch(AngebotsDetektivZustand s) =>
      s.richtigeWahl == DetektivWahl.billiger
      ? DetektivWahl.schwindel
      : DetektivWahl.billiger;

  /// Löst den laufenden Fall richtig und geht mit „Weiter“ weiter
  /// ([fehler] Fehlversuche davor); liefert das Ergebnis von `weiter`.
  AngebotsDetektivWeiterErgebnis loesen(
    AngebotsDetektivZustand s, {
    int fehler = 0,
  }) {
    for (var i = 0; i < fehler; i++) {
      expect(s.urteilen(falsch(s)), AngebotsDetektivErgebnis.falsch);
    }
    expect(s.urteilen(s.richtigeWahl), AngebotsDetektivErgebnis.richtig);
    return s.weiter();
  }

  group('Angebots-Detektiv: Werte je Altersstufe (Tabelle 1)', () {
    test('6–7 Jahre: 3 Fälle, Preise 1–5 €, Vorteil ab 1 €, Aufschlag bis 1 €', () {
      final w = werte(6);
      expect(w, werte(7), reason: 'Alter 6 und 7 sind dieselbe Stufe.');
      expect(w.faelle, 3, reason: 'Tabelle 1, Stufe 1: 3 Fälle.');
      expect(w.minCent, 100);
      expect(w.maxCent, 500, reason: 'Begründung: bis 5 € wie die bisherigen Spiele.');
      expect(w.minUnterschiedCent, 100, reason: 'Ganze Euro, gezählt.');
      expect(w.maxAufschlagCent, 100);
      expect(w.schrittCent, 100, reason: 'Ganze Euro – kein Rechnen mit Cent.');
    });

    test('8–9 Jahre: 4 Fälle, Preise 1–10 €, Vorteil ab 1 €, Aufschlag bis 2 €', () {
      final w = werte(8);
      expect(w, werte(9), reason: 'Alter 8 und 9 sind dieselbe Stufe.');
      expect(w.faelle, 4, reason: 'Tabelle 1, Stufe 2: 4 Fälle.');
      expect(w.maxCent, 1000, reason: 'Begründung: bis 10 € bis Stufe 2.');
      expect(w.minUnterschiedCent, 100);
      expect(w.maxAufschlagCent, 200);
      expect(w.schrittCent, 100);
    });

    test('10 Jahre: 5 Fälle, Preise 1–20 €, Vorteil ab 50 ct, Aufschlag bis 5 €', () {
      final w = werte(10);
      expect(w.faelle, 5, reason: 'Tabelle 1, Stufe 3: 5 Fälle.');
      expect(w.maxCent, 2000, reason: 'Begründung: bis 20 € ab Stufe 3.');
      expect(w.minUnterschiedCent, 50, reason: 'Feinere Unterschiede ab Stufe 3.');
      expect(w.maxAufschlagCent, 500);
      expect(w.schrittCent, 50, reason: 'Die halbe Münze ist erlaubt.');
    });

    test('Die Spalte der Tabelle 1 folgt der Altersstufe (1, 2, 3)', () {
      expect(tabellenStufe(Altersstufe.jahr6bis7), 1);
      expect(tabellenStufe(Altersstufe.jahr8bis9), 2);
      expect(tabellenStufe(Altersstufe.jahr10), 3);
    });

    test('Fälle, Beträge und Feinheit wachsen mit der Stufe', () {
      final stufen = Altersstufe.values.map(AngebotsDetektivRegeln.fuer).toList();
      for (var i = 1; i < stufen.length; i++) {
        expect(stufen[i].faelle, greaterThan(stufen[i - 1].faelle), reason: 'Tabelle 1: 3 / 4 / 5.');
        expect(stufen[i].maxCent, greaterThan(stufen[i - 1].maxCent));
        expect(stufen[i].maxAufschlagCent, greaterThanOrEqualTo(stufen[i - 1].maxAufschlagCent));
        expect(stufen[i].minUnterschiedCent, lessThanOrEqualTo(stufen[i - 1].minUnterschiedCent), reason: 'Nie gröber als die Stufe davor.');
      }
      expect(stufen.map((w) => w.toString()), [
        'AngebotsDetektivWerte(3 Fälle, Preis 100–500 Cent, Vorteil ab 100 Cent, Aufschlag bis 100 Cent)',
        'AngebotsDetektivWerte(4 Fälle, Preis 100–1000 Cent, Vorteil ab 100 Cent, Aufschlag bis 200 Cent)',
        'AngebotsDetektivWerte(5 Fälle, Preis 100–2000 Cent, Vorteil ab 50 Cent, Aufschlag bis 500 Cent)',
      ], reason: 'toString nennt die Werte.');
    });

    test('Jede Stufe hat Kandidaten für jede Art – echt, gleich teuer, teurer', () {
      for (final stufe in Altersstufe.values) {
        final w = AngebotsDetektivRegeln.fuer(stufe);
        for (final art in AngebotArt.values) {
          final k = AngebotsDetektivZustand.kandidaten(w, art: art);
          expect(k, isNotEmpty, reason: '$stufe, ${art.name}: Der Zufall findet immer ein Preis-Paar.');
          expect(k.toSet().length, k.length, reason: 'Kein Paar doppelt.');
          for (final c in k) {
            expect(c.normalpreis, inInclusiveRange(w.minCent, w.maxCent));
            expect(c.angebotspreis, inInclusiveRange(w.minCent, w.maxCent), reason: 'Auch der Schwindel bleibt im Preisbereich.');
            expect(c.normalpreis % w.schrittCent, 0);
            expect(c.angebotspreis % w.schrittCent, 0);
            switch (art) {
              case AngebotArt.billiger:
                expect(c.angebotspreis, lessThan(c.normalpreis));
                expect(c.normalpreis - c.angebotspreis, greaterThanOrEqualTo(w.minUnterschiedCent));
              case AngebotArt.gleich:
                expect(c.angebotspreis, c.normalpreis);
              case AngebotArt.teurer:
                expect(c.angebotspreis, greaterThan(c.normalpreis));
                expect(c.angebotspreis - c.normalpreis, lessThanOrEqualTo(w.maxAufschlagCent));
            }
          }
        }
      }
    });
  });

  group('Angebots-Detektiv: Kosmo', () {
    test('Kosmo erklärt kurz, ohne Vorwurf und unterscheidet echt und Schwindel', () {
      const saetze = [
        KosmoTexte.detektivAnleitung,
        KosmoTexte.detektivRichtigBillig,
        KosmoTexte.detektivRichtigSchwindel,
        KosmoTexte.detektivFalsch,
        KosmoTexte.detektivFertig,
      ];
      expect(saetze.toSet().length, saetze.length, reason: 'Jeder Satz ist ein eigener.');
      for (final satz in saetze) {
        expect(satz.length, lessThanOrEqualTo(87), reason: '„$satz“ passt in die vier Zeilen der Blase (wie die längsten Sätze der bisherigen Spiele).');
        expect(satz, isNot(contains('falsch gemacht')), reason: 'Kein Vorwurf.');
        expect(satz, isNot(contains('blöd')), reason: 'Kein Vorwurf.');
      }
      expect(KosmoTexte.detektivRichtigBillig, contains('billiger'));
      expect(KosmoTexte.detektivRichtigSchwindel, contains('Schwindel'));
    });
  });

  group('Angebots-Detektiv: Logik', () {
    test('Gleicher Seed – dieselben Fälle; jede Ware kommt nur einmal vor', () {
      final a = spiel(7, seed: 3);
      final b = spiel(7, seed: 3);
      expect(
        a.faelle.map((f) => f.toString()).toList(),
        b.faelle.map((f) => f.toString()).toList(),
      );
      expect(a.faelle.map((f) => f.ware.id).toSet().length, a.faelle.length, reason: 'Paarweise verschiedene Waren – die Fächer sind ohne Lesen unterscheidbar.');
    });

    test('Über viele Seeds: jedes Spiel hat ein echtes Angebot und einen Schwindel; alle drei Arten kommen vor', () {
      final arten = <AngebotArt>{};
      for (var seed = 0; seed < 400; seed++) {
        for (final alter in [6, 9, 10]) {
          final s = spiel(alter, seed: seed, starten: false);
          final faelle = s.faelle;
          expect(faelle.length, werte(alter).faelle, reason: 'Alter $alter, Seed $seed: Zahl der Fälle wie Tabelle 1.');
          expect(faelle.map((f) => f.ware.id).toSet().length, faelle.length, reason: 'Alter $alter, Seed $seed: verschiedene Waren.');
          expect(faelle.any((f) => f.wirklichBilliger), isTrue, reason: 'Alter $alter, Seed $seed: mindestens ein echtes Angebot.');
          expect(faelle.any((f) => f.schwindel), isTrue, reason: 'Alter $alter, Seed $seed: mindestens ein Schwindel.');
          for (final f in faelle) {
            arten.add(f.art);
            final w = werte(alter);
            expect(f.normalpreis, inInclusiveRange(w.minCent, w.maxCent));
            expect(f.angebotspreis, inInclusiveRange(w.minCent, w.maxCent));
            expect(f.normalpreis % w.schrittCent, 0);
            expect(f.angebotspreis % w.schrittCent, 0);
            switch (f.art) {
              case AngebotArt.billiger:
                expect(f.angebotspreis, lessThan(f.normalpreis));
                expect(f.unterschied, greaterThanOrEqualTo(w.minUnterschiedCent));
              case AngebotArt.gleich:
                expect(f.angebotspreis, f.normalpreis);
              case AngebotArt.teurer:
                expect(f.angebotspreis - f.normalpreis, inInclusiveRange(w.schrittCent, w.maxAufschlagCent));
            }
          }
        }
      }
      expect(arten, AngebotArt.values.toSet(), reason: 'Über viele Seeds kommen wirklich billige, gleich teure und teurere Angebote vor.');
    });

    test('Vor dem Start lässt sich nichts urteilen; ein falsches Urteil zählt, das richtige löst den Fall', () {
      final s = spiel(7, starten: false);
      expect(s.phase, AngebotsDetektivPhase.intro);
      expect(s.urteilen(DetektivWahl.billiger), AngebotsDetektivErgebnis.geschlossen);
      expect(s.weiter(), AngebotsDetektivWeiterErgebnis.geschlossen);
      s.start();
      expect(s.phase, AngebotsDetektivPhase.spielen);
      expect(s.urteilen(falsch(s)), AngebotsDetektivErgebnis.falsch);
      expect(s.fehler, 1);
      expect(s.fehlerImFall, 1);
      expect(s.geloest, isFalse);
      expect(s.letzteWahl, falsch(s), reason: 'Die Oberfläche weiß, welcher Knopf wackelt.');
      expect(s.weiter(), AngebotsDetektivWeiterErgebnis.geschlossen, reason: 'Ohne richtiges Urteil gibt es kein Weiter.');
      expect(s.urteilen(s.richtigeWahl), AngebotsDetektivErgebnis.richtig);
      expect(s.geloest, isTrue);
      expect(s.geloeste, 1);
      expect(s.urteilen(s.richtigeWahl), AngebotsDetektivErgebnis.geschlossen, reason: 'Nach der Lösung ändert ein Tipp nichts.');
      expect(s.fehler, 1, reason: 'Der Fehlversuch bleibt gezählt.');
    });

    test('Drei Fälle richtig: geschafft mit 3 Sternen; ein Fehlversuch: 2 Sterne; die Fächer zählen', () {
      final s = spiel(7, seed: 5);
      expect(s.faelle.length, 3);
      expect(loesen(s), AngebotsDetektivWeiterErgebnis.naechster);
      expect(s.index, 1);
      expect(s.geloest, isFalse, reason: 'Der nächste Fall ist offen.');
      expect(s.istGeloest(0), isTrue);
      expect(s.istGeloest(1), isFalse);
      expect(loesen(s), AngebotsDetektivWeiterErgebnis.naechster);
      expect(s.letzter, isTrue);
      expect(loesen(s), AngebotsDetektivWeiterErgebnis.geschafft);
      expect(s.phase, AngebotsDetektivPhase.geschafft);
      expect(s.sterne, 3);

      final t = spiel(7, seed: 5);
      loesen(t, fehler: 1);
      loesen(t);
      loesen(t);
      expect(t.phase, AngebotsDetektivPhase.geschafft);
      expect(t.fehler, 1);
      expect(t.sterne, GameState.sterneFuerFehler(1));
    });

    test('Mit 9 Jahren: vier Fälle; mit 10 Jahren: fünf Fälle (AK2)', () {
      final s = spiel(9, seed: 2);
      var weiter = loesen(s);
      expect(weiter, AngebotsDetektivWeiterErgebnis.naechster);
      weiter = loesen(s);
      expect(weiter, AngebotsDetektivWeiterErgebnis.naechster);
      weiter = loesen(s);
      expect(weiter, AngebotsDetektivWeiterErgebnis.naechster, reason: 'Der vierte Fall steht erst nach drei Weiter.');
      expect(loesen(s), AngebotsDetektivWeiterErgebnis.geschafft);
      expect(s.faelle.length, 4);

      final t = spiel(10, seed: 2);
      for (var i = 0; i < 4; i++) {
        expect(loesen(t), AngebotsDetektivWeiterErgebnis.naechster, reason: 'Fall $i von fünf.');
      }
      expect(loesen(t), AngebotsDetektivWeiterErgebnis.geschafft);
      expect(t.faelle.length, 5);
    });

    test('„Nochmal“ legt ein neues Spiel an – nur aus der Feier', () {
      final s = spiel(7, seed: 7, starten: false);
      s.nochmal();
      expect(s.phase, AngebotsDetektivPhase.intro, reason: 'Im Intro ändert Nochmal nichts.');
      s.start();
      loesen(s);
      s.nochmal();
      expect(s.phase, AngebotsDetektivPhase.spielen);
      expect(s.index, 1, reason: 'Im laufenden Spiel ändert Nochmal nichts.');
      loesen(s);
      loesen(s);
      expect(s.phase, AngebotsDetektivPhase.geschafft);
      final davor = s.faelle.map((f) => f.toString()).toList();
      s.nochmal();
      expect(s.phase, AngebotsDetektivPhase.spielen, reason: 'Gleich im Spiel – das Kind kennt die Regel.');
      expect(s.index, 0);
      expect(s.fehler, 0);
      expect(s.sterne, 0);
      expect(s.faelle.map((f) => f.toString()).toList(), isNot(davor), reason: 'Neue Fälle (andere Waren oder Preise).');
      expect(s.faelle.any((f) => f.wirklichBilliger), isTrue);
      expect(s.faelle.any((f) => f.schwindel), isTrue);
    });

    test('Die Werte werden geprüft', () {
      expect(
        () => AngebotsDetektivZustand(
          werte: const AngebotsDetektivWerte(faelle: 1, minCent: 100, maxCent: 500, minUnterschiedCent: 100, maxAufschlagCent: 100),
          random: Random(1),
        ),
        throwsA(isA<AssertionError>()),
        reason: 'Ein Fall reicht nicht für ein echtes Angebot und einen Schwindel.',
      );
      expect(
        () => AngebotsDetektivZustand(
          werte: const AngebotsDetektivWerte(faelle: 3, minCent: 400, maxCent: 500, minUnterschiedCent: 100, maxAufschlagCent: 100),
          random: Random(1),
        ),
        throwsA(isA<AssertionError>()),
        reason: 'Kein Platz für einen Unterschied.',
      );
      expect(
        () => AngebotsDetektivZustand(
          werte: const AngebotsDetektivWerte(faelle: 99, minCent: 100, maxCent: 500, minUnterschiedCent: 100, maxAufschlagCent: 100),
          random: Random(1),
        ),
        throwsA(isA<AssertionError>()),
        reason: 'Mehr Fälle als Waren im Vorrat.',
      );
    });
  });

  group('Angebots-Detektiv: Ort, Kacheln des Schnäppchen-Sterns und Freischaltung', () {
    test('Der Ort hat die ID des Welt-Katalogs, ist offen und trägt seine Bilder', () {
      const ort = AngebotsDetektivOrt();
      expect(ort.id, AngebotsDetektivOrt.idWert);
      expect(ort.id, 'angebotsDetektiv');
      expect(WeltKatalog.orte(WeltId.schnaepchenStern), contains(ort.id));
      expect(ort.name, 'Angebots-Detektiv');
      expect(ort.unterzeile, isNotEmpty);
      expect(ort.nochZu, isFalse, reason: 'Das Spiel ist spielbar.');
      expect(ort.pictogram.key, const Key('angebotsDetektiv_piktogramm'));
      for (final bild in [
        AngebotsDetektivOrt.lupeBild,
        AngebotsDetektivOrt.prozentBild,
        AngebotsDetektivOrt.billigBild,
        AngebotsDetektivOrt.schwindelBild,
        AngebotsDetektivOrt.stempelBild,
      ]) {
        expect(File(bild).existsSync(), isTrue, reason: 'Bild fehlt: $bild');
      }
      expect(AngebotsDetektivScreen.belohnungXp, 30);
      expect(AngebotsDetektivScreen.belohnungCent, 20);
    });

    test('Die drei Orte des Schnäppchen-Sterns stehen in Katalog-Reihenfolge und sind alle offen', () {
      expect(
        schnaepchenSternOrte.map((o) => o.id).toList(),
        WeltKatalog.orte(WeltId.schnaepchenStern),
      );
      expect(schnaepchenSternOrte.map((o) => o.nochZu), everyElement(isFalse));
      expect(placeRegistry.finde('angebotsDetektiv'), isA<AngebotsDetektivOrt>());
      expect(placeRegistry.finde('angebotsDetektiv')?.nochZu, isFalse);
    });

    test('Sind alle drei Orte des Schnäppchen-Sterns geschafft, zählt das für Sterne, Ring, Raketenteil und Feier – und der Fleißstern wird frei (AK4)', () async {
      final stand = GameState(
        persistenz: InMemoryPersistence(),
        fortschritt: {
          for (final welt in [WeltId.welt1, WeltId.wunschmond, WeltId.brauchwas])
            welt: {
              for (final ort in WeltKatalog.orte(welt))
                ort: const OrtFortschritt(geschafft: true, sterne: 3),
            },
          WeltId.schnaepchenStern: {
            'zweiLaeden': const OrtFortschritt(geschafft: true, sterne: 3),
            'packung': const OrtFortschritt(geschafft: true, sterne: 3),
          },
        },
      );
      expect(FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.fleissStern), isFalse, reason: 'Ohne den Detektiv bleibt der Fleißstern zu.');
      expect(FreischaltungsRegeln.weltAbgeschlossen(stand, WeltId.schnaepchenStern), isFalse);

      // Der dritte Ort – wie ihn der Screen nach dem letzten Fall meldet.
      await stand.gibBelohnung(
        xpGewinn: AngebotsDetektivScreen.belohnungXp,
        centGewinn: AngebotsDetektivScreen.belohnungCent,
        sterneGewinn: 3,
        welt: WeltId.schnaepchenStern,
        ort: AngebotsDetektivOrt.idWert,
      );
      final ort = stand.ortFortschritt(WeltId.schnaepchenStern, 'angebotsDetektiv');
      expect(ort.geschafft, isTrue);
      expect(ort.sterne, 3);
      expect(FreischaltungsRegeln.geschaffteOrte(stand, WeltId.schnaepchenStern), 3, reason: 'Der Fortschrittsring steht auf 3/3.');
      expect(FreischaltungsRegeln.weltAbgeschlossen(stand, WeltId.schnaepchenStern), isTrue);
      expect(RaketenRegeln.teile(stand), contains(RaketenRegeln.teilFuer(WeltId.schnaepchenStern)), reason: 'Das Raketenteil des Schnäppchen-Sterns gehört zur Rakete.');
      expect(stand.weltenUngefeiert, contains(WeltId.schnaepchenStern), reason: 'Die Feier des Schnäppchen-Sterns steht aus.');
      expect(FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.fleissStern), isTrue, reason: 'Der Fleißstern wird freigeschaltet.');
      expect(FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.zinsinsel), isFalse, reason: 'Die Zinsinsel dahinter bleibt gesperrt.');
    });

    test('Ein bestehender Spielstand bleibt erhalten: Der Fortschritt vor AP9 bleibt', () {
      final stand = GameState(
        persistenz: InMemoryPersistence(),
        fortschritt: {
          WeltId.schnaepchenStern: {
            'zweiLaeden': const OrtFortschritt(geschafft: true, sterne: 1),
            'packung': const OrtFortschritt(geschafft: true, sterne: 2),
          },
        },
      );
      expect(stand.ortFortschritt(WeltId.schnaepchenStern, 'zweiLaeden').sterne, 1);
      expect(stand.ortFortschritt(WeltId.schnaepchenStern, 'packung').sterne, 2);
      expect(stand.ortFortschritt(WeltId.schnaepchenStern, 'angebotsDetektiv').geschafft, isFalse, reason: 'Der Detektiv ist noch nicht gespielt.');
    });
  });
}
