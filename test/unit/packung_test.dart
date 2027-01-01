import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/core/fortschritt/freischaltung_regeln.dart';
import 'package:muenzrakete/core/registry/place_registry.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/spiele/packung_logik.dart';
import 'package:muenzrakete/core/spiele/tabelle_stufe.dart';
import 'package:muenzrakete/core/spiele/welt4_schwierigkeit.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/ort_fortschritt.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/ui/screens/places/schnaepchenstern/packung_screen.dart';
import 'package:muenzrakete/ui/screens/places/schnaepchenstern/schnaepchenstern_orte.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';

/// Große oder kleine Packung auf dem Schnäppchen-Stern (Issue „Sechs neue
/// Welten mit 18 Minispielen“, AP8 – Akzeptanzkriterien 1 und 2; Entwurf
/// Abschnitt 7): Die Zahl der Vergleiche je Altersstufe entspricht Tabelle 1
/// (Spalten 1–3 auf 6–7 / 8–9 / 10 Jahre: 3 / 4 / 5 Vergleiche), die Beträge
/// der Begründung (ganze Euro bis 10 € bis Stufe 2, bis 20 € ab Stufe 3,
/// Stückpreis in Schritten von 50 ct); und die Logik folgt den Regeln: Die
/// Packung mit dem günstigeren Preis je Stück ist richtig (Stern, „Weiter“),
/// die andere ein Fehlversuch mit neuem Versuch; nach dem letzten Vergleich
/// ist der Ort geschafft (Sterne nach Fehlversuchen); „Nochmal“ legt ein
/// neues Spiel auf. Der Ort ist offen und in der Registry angemeldet; seit
/// AP9 ist auch der Angebots-Detektiv spielbar.
void main() {
  /// Das Alter steht für seine Altersstufe (wie `zwei_laeden_test`).
  PackungWerte werte(int alter) =>
      PackungRegeln.fuer(schwierigkeitsProfil(alter).stufe);

  /// Ein Spiel mit festem Seed und den Werten von [alter], schon gestartet.
  PackungZustand spiel(int alter, {int seed = 1, bool starten = true}) {
    final s = PackungZustand(werte: werte(alter), random: Random(seed));
    if (starten) s.start();
    return s;
  }

  /// Löst den laufenden Vergleich richtig und geht mit „Weiter“ weiter
  /// ([falsch] Fehlversuche davor); liefert das Ergebnis von `weiter`.
  PackungWeiterErgebnis loesen(PackungZustand s, {int falsch = 0}) {
    for (var i = 0; i < falsch; i++) {
      final teuer = s.vergleich.guenstig == Packung.gross
          ? Packung.klein
          : Packung.gross;
      expect(s.waehlen(teuer), PackungErgebnis.falsch);
    }
    expect(s.waehlen(s.vergleich.guenstig), PackungErgebnis.richtig);
    return s.weiter();
  }

  group('Große oder kleine Packung: Werte je Altersstufe (Tabelle 1)', () {
    test('6–7 Jahre: 3 Vergleiche, Gesamtpreis bis 5 €, Stückpreis 0,50–2 €', () {
      final w = werte(6);
      expect(w, werte(7), reason: 'Alter 6 und 7 sind dieselbe Stufe.');
      expect(w.vergleiche, 3, reason: 'Tabelle 1, Stufe 1: 3 Vergleiche.');
      expect(w.maxCent, 500, reason: 'Begründung: bis 5 € wie die bisherigen Spiele.');
      expect(w.minStueckCent, 50, reason: 'Die halbe Münze ist erlaubt.');
      expect(w.maxStueckCent, 200);
      expect(w.minUnterschiedCent, 50);
      expect(w.stueckePaare, [(4, 2)], reason: 'Vier gegen zwei Stücke.');
    });

    test('8–9 Jahre: 4 Vergleiche, Gesamtpreis bis 10 €, Stückpreis 0,50–2 €', () {
      final w = werte(8);
      expect(w, werte(9), reason: 'Alter 8 und 9 sind dieselbe Stufe.');
      expect(w.vergleiche, 4, reason: 'Tabelle 1, Stufe 2: 4 Vergleiche.');
      expect(w.maxCent, 1000, reason: 'Begründung: bis 10 € bis Stufe 2.');
      expect(w.maxStueckCent, 200);
      expect(w.stueckePaare.length, greaterThan(1), reason: 'Mehr Abwechslung in den Stückzahlen.');
      for (final (gross, klein) in w.stueckePaare) {
        expect(gross % 2, 0, reason: 'Gerade Stückzahl → Gesamtpreis in ganzen Euro.');
        expect(klein % 2, 0);
        expect(gross, greaterThan(klein));
      }
    });

    test('10 Jahre: 5 Vergleiche, Gesamtpreis bis 20 €, Stückpreis 0,50–3 €', () {
      final w = werte(10);
      expect(w.vergleiche, 5, reason: 'Tabelle 1, Stufe 3: 5 Vergleiche.');
      expect(w.maxCent, 2000, reason: 'Begründung: bis 20 € ab Stufe 3.');
      expect(w.maxStueckCent, 300, reason: 'Größere Beträge ab Stufe 3.');
      expect(w.minUnterschiedCent, 50);
      expect(w.stueckePaare.map((p) => p.$1), contains(10), reason: 'Bis zu zehn Stücke.');
    });

    test('Die Spalte der Tabelle 1 folgt der Altersstufe (1, 2, 3)', () {
      expect(tabellenStufe(Altersstufe.jahr6bis7), 1);
      expect(tabellenStufe(Altersstufe.jahr8bis9), 2);
      expect(tabellenStufe(Altersstufe.jahr10), 3);
    });

    test('Vergleiche, Beträge und Stückzahlen wachsen mit der Stufe', () {
      final stufen = Altersstufe.values.map(PackungRegeln.fuer).toList();
      for (var i = 1; i < stufen.length; i++) {
        expect(stufen[i].vergleiche, greaterThan(stufen[i - 1].vergleiche), reason: 'Tabelle 1: 3 / 4 / 5.');
        expect(stufen[i].maxCent, greaterThan(stufen[i - 1].maxCent));
        expect(stufen[i].maxStueckCent, greaterThanOrEqualTo(stufen[i - 1].maxStueckCent));
        expect(
          stufen[i].stueckePaare.map((p) => p.$1).reduce(max),
          greaterThan(stufen[i - 1].stueckePaare.map((p) => p.$1).reduce(max)),
          reason: 'Mehr Stücke in der großen Packung.',
        );
      }
      expect(stufen.map((w) => w.toString()), [
        'PackungWerte(3 Vergleiche, Stückpreis 50–200 Cent, Unterschied ab 50 Cent, Gesamtpreis bis 500 Cent)',
        'PackungWerte(4 Vergleiche, Stückpreis 50–200 Cent, Unterschied ab 50 Cent, Gesamtpreis bis 1000 Cent)',
        'PackungWerte(5 Vergleiche, Stückpreis 50–300 Cent, Unterschied ab 50 Cent, Gesamtpreis bis 2000 Cent)',
      ], reason: 'toString nennt die Werte.');
    });

    test('Jede Stufe hat Kandidaten für beide Seiten – die große und die kleine Packung können günstiger sein', () {
      for (final stufe in Altersstufe.values) {
        final w = PackungRegeln.fuer(stufe);
        for (final grosseGuenstig in [true, false]) {
          final k = PackungZustand.kandidaten(w, grosseGuenstig: grosseGuenstig);
          expect(
            k,
            isNotEmpty,
            reason: '$stufe, große Packung ${grosseGuenstig ? 'günstig' : 'teuer'}: '
                'Der Zufall findet immer eine Kombination.',
          );
          for (final c in k) {
            expect(c.stueckeGross * c.preisGross, lessThanOrEqualTo(w.maxCent));
            expect(c.stueckeKlein * c.preisKlein, lessThanOrEqualTo(w.maxCent));
            expect(c.preisGross, inInclusiveRange(w.minStueckCent, w.maxStueckCent));
            expect(c.preisKlein, inInclusiveRange(w.minStueckCent, w.maxStueckCent));
            expect((c.preisGross - c.preisKlein).abs(), greaterThanOrEqualTo(w.minUnterschiedCent));
            expect(c.preisGross % 50, 0);
            expect(c.preisKlein % 50, 0);
            if (grosseGuenstig) {
              expect(c.preisGross, lessThan(c.preisKlein));
            } else {
              expect(c.preisKlein, lessThan(c.preisGross));
            }
          }
        }
      }
    });
  });

  group('Große oder kleine Packung: Vorrat und Kosmo', () {
    test('Jede Ware hat eine eigene ID, ein eigenes Bild; die Packungen haben Bilder', () {
      final ids = PackungVorrat.alle.map((w) => w.id).toSet();
      final bilder = PackungVorrat.alle.map((w) => w.asset).toSet();
      expect(ids, hasLength(PackungVorrat.alle.length));
      expect(bilder, hasLength(PackungVorrat.alle.length));
      expect(PackungVorrat.alle.length, greaterThanOrEqualTo(5), reason: 'Mindestens so viele Waren wie Vergleiche in Stufe 3.');
      for (final w in PackungVorrat.alle) {
        expect(File(w.asset).existsSync(), isTrue, reason: 'Bild fehlt: ${w.asset}');
      }
      for (final p in Packung.values) {
        expect(File(p.asset).existsSync(), isTrue, reason: 'Bild fehlt: ${p.asset}');
      }
      expect(Packung.gross.asset, PackungOrt.packungGrossBild);
      expect(Packung.klein.asset, PackungOrt.packungKleinBild);
    });

    test('Kosmo erklärt kurz und ohne Vorwurf', () {
      for (final satz in [
        KosmoTexte.packungAnleitung,
        KosmoTexte.packungRichtig,
        KosmoTexte.packungFalsch,
        KosmoTexte.packungFertig,
      ]) {
        expect(satz.length, lessThanOrEqualTo(95), reason: 'Kurz genug für die Blase: $satz');
        expect(satz, isNot(contains('Schade')));
        expect(satz.toLowerCase(), isNot(contains('falsch')), reason: 'Kein Vorwurf: $satz');
      }
      expect(KosmoTexte.packungAnleitung, contains('Große oder kleine Packung?'));
      expect(KosmoTexte.packungAnleitung, contains('Stück'), reason: 'Kosmo sagt, worauf zu schauen ist: der Preis je Stück.');
      expect(KosmoTexte.packungAnleitung, contains('Münzen'));
      expect(KosmoTexte.packungFalsch, contains('Stück'));
      expect(KosmoTexte.packungFertig, contains('günstigere Packung'));
    });
  });

  group('Große oder kleine Packung: Logik', () {
    test('Gleicher Seed – dieselben Vergleiche; die große Packung hat mehr Stücke, derselbe Stückpreis kommt nie zweimal', () {
      final a = spiel(7, seed: 3);
      final b = spiel(7, seed: 3);
      expect(
        a.vergleiche.map((v) => v.toString()).toList(),
        b.vergleiche.map((v) => v.toString()).toList(),
      );
      for (final s in [spiel(7, seed: 5), spiel(9, seed: 5), spiel(10, seed: 5)]) {
        for (final v in s.vergleiche) {
          expect(v.stueckeGross, greaterThan(v.stueckeKlein));
          expect(v.stueckpreisGross, isNot(v.stueckpreisKlein));
          expect(v.preis(Packung.gross), v.stueckeGross * v.stueckpreisGross);
          expect(v.preis(Packung.klein), v.stueckeKlein * v.stueckpreisKlein);
          expect(v.guenstig, v.stueckpreisGross < v.stueckpreisKlein ? Packung.gross : Packung.klein);
        }
      }
    });

    test('Über viele Seeds: Jeder Vergleich bringt eine andere Ware – auch nach „Nochmal“ (AK1)', () {
      for (final alter in [6, 8, 10]) {
        final n = werte(alter).vergleiche;
        var verschiedeneSpiele = <String>{};
        for (var seed = 0; seed < 500; seed++) {
          final s = spiel(alter, seed: seed);
          final waren = s.vergleiche.map((v) => v.ware.id).toList();
          expect(
            waren.toSet(),
            hasLength(n),
            reason:
                '$alter Jahre, Seed $seed: Die $n Vergleiche zeigen paarweise '
                'verschiedene Waren – die Fächer der Waren-Reihe sind ohne Lesen '
                'zu unterscheiden (gelesen: $waren).',
          );
          verschiedeneSpiele.add(waren.join(','));
          while (s.phase != PackungPhase.geschafft) {
            loesen(s);
          }
          s.nochmal();
          final erneut = s.vergleiche.map((v) => v.ware.id).toList();
          expect(
            erneut.toSet(),
            hasLength(n),
            reason: '$alter Jahre, Seed $seed (Nochmal): verschiedene Waren (gelesen: $erneut).',
          );
        }
        expect(
          verschiedeneSpiele.length,
          greaterThan(100),
          reason: '$alter Jahre: Der Zufall trägt die Waren vielfältig durch '
              '(${verschiedeneSpiele.length} verschiedene Reihungen über 500 Seeds).',
        );
      }
    });

    test('Über viele Seeds: Stückpreise im Bereich, Unterschied ≥ Minimum, Gesamtpreise ≤ Maximum, beide Seiten günstiger', () {
      for (final alter in [6, 8, 10]) {
        final w = werte(alter);
        var stueckMin = 1 << 30, stueckMax = 0, gesamtMax = 0, unterschiedMin = 1 << 30;
        var grossGuenstig = 0, gesamt = 0;
        var stueckeGrossMax = 0;
        for (var seed = 0; seed < 2000; seed++) {
          final s = spiel(alter, seed: seed);
          for (final v in s.vergleiche) {
            for (final p in Packung.values) {
              expect(v.stueckpreis(p), inInclusiveRange(w.minStueckCent, w.maxStueckCent), reason: '$alter Jahre: Stückpreis im Bereich.');
              expect(v.stueckpreis(p) % PackungWerte.schrittCent, 0, reason: '$alter Jahre: Stückpreis im 50-ct-Schritt.');
              expect(v.preis(p), lessThanOrEqualTo(w.maxCent), reason: '$alter Jahre: Gesamtpreis ≤ max.');
              expect(v.stuecke(p), inInclusiveRange(w.stueckePaare.map((e) => e.$2).reduce(min), w.stueckePaare.map((e) => e.$1).reduce(max)));
              if (tabellenStufe(schwierigkeitsProfil(alter).stufe) < 3) {
                expect(v.preis(p) % 100, 0, reason: '$alter Jahre: Gesamtpreise in ganzen Euro (gezählt, nicht gerechnet).');
              }
            }
            expect(v.unterschied, greaterThanOrEqualTo(w.minUnterschiedCent));
            stueckMin = min(stueckMin, min(v.stueckpreisGross, v.stueckpreisKlein));
            stueckMax = max(stueckMax, max(v.stueckpreisGross, v.stueckpreisKlein));
            gesamtMax = max(gesamtMax, max(v.preis(Packung.gross), v.preis(Packung.klein)));
            unterschiedMin = min(unterschiedMin, v.unterschied);
            stueckeGrossMax = max(stueckeGrossMax, v.stueckeGross);
            if (v.guenstig == Packung.gross) grossGuenstig++;
            gesamt++;
          }
        }
        expect(stueckMin, w.minStueckCent, reason: '$alter Jahre: Der kleinste Stückpreis kommt vor.');
        expect(stueckMax, w.maxStueckCent, reason: '$alter Jahre: Der größte Stückpreis kommt vor.');
        expect(
          gesamtMax,
          closeTo(w.maxCent, 100),
          reason: '$alter Jahre: Der größte Gesamtpreis kommt bis auf einen Euro an die '
              'Obergrenze der Stufe heran (ganze Stückzahlen × 50-ct-Schritte).',
        );
        expect(unterschiedMin, w.minUnterschiedCent);
        expect(
          stueckeGrossMax,
          w.stueckePaare.map((e) => e.$1).reduce(max),
          reason: '$alter Jahre: Die größte Stückzahl kommt vor.',
        );
        expect(
          grossGuenstig / gesamt,
          closeTo(0.5, 0.05),
          reason: '$alter Jahre: Mal ist die große, mal die kleine Packung günstiger – das Kind muss vergleichen.',
        );
      }
    });

    test('Vor dem Start lässt sich nichts wählen; ein Tipp auf die teure Packung zählt, auf die günstige löst er', () {
      final s = spiel(7, starten: false);
      expect(s.waehlen(Packung.gross), PackungErgebnis.geschlossen);
      expect(s.weiter(), PackungWeiterErgebnis.geschlossen);
      s.start();
      final teuer = s.vergleich.guenstig == Packung.gross ? Packung.klein : Packung.gross;
      expect(s.waehlen(teuer), PackungErgebnis.falsch);
      expect(s.fehler, 1);
      expect(s.fehlerImVergleich, 1);
      expect(s.geloest, isFalse);
      expect(s.letzteWahl, teuer);
      expect(s.weiter(), PackungWeiterErgebnis.geschlossen, reason: 'Ohne richtige Wahl kein Weiter.');
      expect(s.waehlen(s.vergleich.guenstig), PackungErgebnis.richtig);
      expect(s.geloest, isTrue);
      expect(s.waehlen(Packung.gross), PackungErgebnis.geschlossen, reason: 'Nach der Lösung ändert ein Tipp nichts.');
    });

    test('Drei Vergleiche richtig: geschafft mit 3 Sternen; ein Fehlversuch: 2 Sterne', () {
      final s = spiel(7, seed: 2);
      expect(s.vergleiche, hasLength(3));
      expect(s.weiter(), PackungWeiterErgebnis.geschlossen, reason: 'Ohne richtige Wahl kein Weiter.');
      expect(loesen(s), PackungWeiterErgebnis.naechster);
      expect(s.index, 1);
      expect(s.fehlerImVergleich, 0, reason: 'Neuer Vergleich, Fehlversuche stehen beim vorigen.');
      expect(loesen(s), PackungWeiterErgebnis.naechster);
      expect(loesen(s), PackungWeiterErgebnis.geschafft);
      expect(s.phase, PackungPhase.geschafft);
      expect(s.sterne, 3);

      final f = spiel(7, seed: 2);
      expect(loesen(f, falsch: 1), PackungWeiterErgebnis.naechster);
      loesen(f);
      loesen(f);
      expect(f.phase, PackungPhase.geschafft);
      expect(f.fehler, 1);
      expect(f.sterne, 2);
    });

    test('Mit 9 Jahren: vier Vergleiche; mit 10 Jahren: fünf Vergleiche (AK2)', () {
      expect(spiel(9, seed: 4).vergleiche, hasLength(4));
      expect(spiel(10, seed: 4).vergleiche, hasLength(5));
      for (final alter in [6, 7, 8, 9, 10]) {
        expect(spiel(alter, seed: 7).vergleiche, hasLength(werte(alter).vergleiche), reason: '$alter Jahre: Zahl der Vergleiche nach Tabelle 1.');
      }
    });

    test('„Nochmal“ legt ein neues Spiel an – nur aus der Feier', () {
      final s = spiel(7, seed: 2, starten: false);
      s.nochmal();
      expect(s.phase, PackungPhase.intro, reason: 'Im Intro ändert Nochmal nichts.');
      s.start();
      s.nochmal();
      expect(s.phase, PackungPhase.spielen, reason: 'Im laufenden Spiel ändert Nochmal nichts.');
      expect(s.index, 0);
      loesen(s);
      loesen(s);
      loesen(s);
      expect(s.phase, PackungPhase.geschafft);
      s.nochmal();
      expect(s.phase, PackungPhase.spielen);
      expect(s.fehler, 0);
      expect(s.sterne, 0);
      expect(s.index, 0);
      expect(s.geloest, isFalse);
      expect(s.istGeloest(0), isFalse);
    });

    test('Die Werte werden geprüft', () {
      expect(
        () => PackungZustand(
          werte: const PackungWerte(
            vergleiche: 3,
            maxCent: 500,
            minStueckCent: 200,
            maxStueckCent: 200,
            minUnterschiedCent: 50,
            stueckePaare: [(4, 2)],
          ),
          random: Random(1),
        ),
        throwsA(isA<AssertionError>()),
        reason: 'Kein Platz für einen Unterschied im Stückpreis.',
      );
      expect(
        () => PackungVergleich(
          ware: PackungVorrat.keks,
          stueckeGross: 2,
          stueckeKlein: 4,
          stueckpreisGross: 100,
          stueckpreisKlein: 200,
        ),
        throwsA(isA<AssertionError>()),
        reason: 'Die große Packung muss mehr Stücke haben.',
      );
      expect(
        () => PackungVergleich(
          ware: PackungVorrat.keks,
          stueckeGross: 4,
          stueckeKlein: 2,
          stueckpreisGross: 100,
          stueckpreisKlein: 100,
        ),
        throwsA(isA<AssertionError>()),
        reason: 'Gleiche Stückpreise sind kein Vergleich.',
      );
    });
  });

  group('Große oder kleine Packung: Ort und Kacheln des Schnäppchen-Sterns', () {
    test('Der Ort hat die ID des Welt-Katalogs und ist offen', () {
      const ort = PackungOrt();
      expect(ort.id, PackungOrt.idWert);
      expect(ort.id, 'packung');
      expect(WeltKatalog.orte(WeltId.schnaepchenStern), contains(ort.id));
      expect(ort.name, 'Große oder kleine Packung');
      expect(ort.unterzeile, isNotEmpty);
      expect(ort.nochZu, isFalse, reason: 'Das Spiel ist spielbar.');
      for (final bild in [PackungOrt.packungGrossBild, PackungOrt.packungKleinBild]) {
        expect(File(bild).existsSync(), isTrue, reason: 'Bild fehlt: $bild');
      }
      expect(PackungScreen.belohnungXp, 30);
      expect(PackungScreen.belohnungCent, 20);
    });

    test('Die drei Orte des Schnäppchen-Sterns stehen in Katalog-Reihenfolge; Packung ist offen, kein Ort mehr zu', () {
      expect(
        schnaepchenSternOrte.map((o) => o.id).toList(),
        WeltKatalog.orte(WeltId.schnaepchenStern),
      );
      expect(
        schnaepchenSternOrte.where((o) => o.nochZu),
        isEmpty,
        reason: 'Seit AP9 ist auch der Angebots-Detektiv spielbar.',
      );
      expect(placeRegistry.finde('packung'), isA<PackungOrt>());
      expect(placeRegistry.finde('packung')?.nochZu, isFalse);
    });

    test('Ohne den Angebots-Detektiv bleibt der Fleißstern zu; mit allen drei Orten wird er frei', () {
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
            'packung': const OrtFortschritt(geschafft: true, sterne: 2),
          },
        },
      );
      expect(stand.ortFortschritt(WeltId.schnaepchenStern, 'packung').sterne, 2);
      expect(FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.fleissStern), isFalse, reason: 'Der Angebots-Detektiv fehlt noch.');
      expect(
        stand.ortFortschritt(WeltId.schnaepchenStern, 'packung').geschafft,
        isTrue,
        reason: 'Der Fortschritt in „Große oder kleine Packung“ bleibt erhalten.',
      );
    });

    test('Ein bestehender Spielstand bleibt erhalten: Der Fortschritt vor AP8 bleibt', () {
      final stand = GameState(
        persistenz: InMemoryPersistence(),
        fortschritt: {
          WeltId.schnaepchenStern: {
            'zweiLaeden': const OrtFortschritt(geschafft: true, sterne: 1),
          },
        },
      );
      expect(stand.ortFortschritt(WeltId.schnaepchenStern, 'zweiLaeden').sterne, 1);
      expect(stand.ortFortschritt(WeltId.schnaepchenStern, 'packung').geschafft, isFalse);
    });
  });
}
