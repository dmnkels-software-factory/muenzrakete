import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/core/fortschritt/freischaltung_regeln.dart';
import 'package:muenzrakete/core/registry/place_registry.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/spiele/tabelle_stufe.dart';
import 'package:muenzrakete/core/spiele/welt4_schwierigkeit.dart';
import 'package:muenzrakete/core/spiele/zwei_laeden_logik.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/ort_fortschritt.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/ui/screens/places/schnaepchenstern/angebots_detektiv_screen.dart';
import 'package:muenzrakete/ui/screens/places/schnaepchenstern/packung_screen.dart';
import 'package:muenzrakete/ui/screens/places/schnaepchenstern/schnaepchenstern_orte.dart';
import 'package:muenzrakete/ui/screens/places/schnaepchenstern/zwei_laeden_screen.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';

/// Zwei Läden auf dem Schnäppchen-Stern (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP7 – Akzeptanzkriterien 1, 3 und 4; Entwurf Abschnitt 7):
/// Die Werte je Altersstufe entsprechen Tabelle 1 (Spalten 1–3 auf 6–7 /
/// 8–9 / 10 Jahre: 3 / 4 / 4 Vergleiche, 1–5 / 1–10 / 1–20 €, Unterschied
/// ab 1 / 1 / 0,50 €), und die Logik folgt den Regeln: Der günstigere Laden
/// ist richtig (Stern, „Weiter“), der teurere ein Fehlversuch mit neuem
/// Versuch; nach dem letzten Vergleich ist der Ort geschafft (Sterne nach
/// Fehlversuchen); „Nochmal“ legt ein neues Spiel auf. Die drei Orte des
/// Schnäppchen-Sterns stehen in Katalog-Reihenfolge, Zwei Läden und (seit
/// AP8) Große oder kleine Packung sind offen, der Angebots-Detektiv noch zu.
void main() {
  /// Das Alter steht für seine Altersstufe (wie `kosmo_hunger_test`).
  ZweiLaedenWerte werte(int alter) =>
      ZweiLaedenRegeln.fuer(schwierigkeitsProfil(alter).stufe);

  /// Ein Spiel mit festem Seed und den Werten von [alter], schon gestartet.
  ZweiLaedenZustand spiel(int alter, {int seed = 1, bool starten = true}) {
    final s = ZweiLaedenZustand(werte: werte(alter), random: Random(seed));
    if (starten) s.start();
    return s;
  }

  /// Löst den laufenden Vergleich richtig und geht mit „Weiter“ weiter
  /// ([falsch] Fehlversuche davor); liefert das Ergebnis von `weiter`.
  ZweiLaedenWeiterErgebnis loesen(ZweiLaedenZustand s, {int falsch = 0}) {
    for (var i = 0; i < falsch; i++) {
      final teuer = s.vergleich.guenstig == Laden.rot ? Laden.blau : Laden.rot;
      expect(s.waehlen(teuer), ZweiLaedenErgebnis.falsch);
    }
    expect(s.waehlen(s.vergleich.guenstig), ZweiLaedenErgebnis.richtig);
    return s.weiter();
  }

  group('Zwei Läden: Werte je Altersstufe (Tabelle 1)', () {
    test('6–7 Jahre: 3 Vergleiche, 1–5 €, Unterschied ab 1 €', () {
      final w = werte(6);
      expect(w, werte(7), reason: 'Alter 6 und 7 sind dieselbe Stufe.');
      expect(w.vergleiche, 3, reason: 'Tabelle 1, Stufe 1: 3 Vergleiche.');
      expect(w.minCent, 100);
      expect(w.maxCent, 500, reason: 'Tabelle 1, Stufe 1: 1–5 €.');
      expect(w.minUnterschiedCent, 100, reason: 'Tabelle 1, Stufe 1: ≥ 1 €.');
      expect(w.schrittCent, 100, reason: 'Ganze Euro – gezählt, nicht gerechnet.');
    });

    test('8–9 Jahre: 4 Vergleiche, 1–10 €, Unterschied ab 1 €', () {
      final w = werte(8);
      expect(w, werte(9), reason: 'Alter 8 und 9 sind dieselbe Stufe.');
      expect(w.vergleiche, 4, reason: 'Tabelle 1, Stufe 2: 4 Vergleiche.');
      expect(w.maxCent, 1000, reason: 'Tabelle 1, Stufe 2: 1–10 €.');
      expect(w.minUnterschiedCent, 100, reason: 'Tabelle 1, Stufe 2: ≥ 1 €.');
    });

    test('10 Jahre: 4 Vergleiche, 1–20 €, Unterschied ab 50 ct', () {
      final w = werte(10);
      expect(w.vergleiche, 4, reason: 'Tabelle 1, Stufe 3: 4 Vergleiche.');
      expect(w.maxCent, 2000, reason: 'Tabelle 1, Stufe 3: 1–20 €.');
      expect(w.minUnterschiedCent, 50, reason: 'Tabelle 1, Stufe 3: ≥ 50 ct.');
      expect(w.schrittCent, 50);
    });

    test('Die Spalte der Tabelle 1 folgt der Altersstufe (1, 2, 3)', () {
      expect(tabellenStufe(Altersstufe.jahr6bis7), 1);
      expect(tabellenStufe(Altersstufe.jahr8bis9), 2);
      expect(tabellenStufe(Altersstufe.jahr10), 3);
    });

    test('Preisbereich und Unterschiede wachsen mit der Stufe', () {
      final stufen = Altersstufe.values.map(ZweiLaedenRegeln.fuer).toList();
      for (var i = 1; i < stufen.length; i++) {
        expect(stufen[i].vergleiche, greaterThanOrEqualTo(stufen[i - 1].vergleiche));
        expect(stufen[i].maxCent, greaterThan(stufen[i - 1].maxCent));
        expect(
          stufen[i].minUnterschiedCent,
          lessThanOrEqualTo(stufen[i - 1].minUnterschiedCent),
          reason: 'Feinere Unterschiede ab Stufe 3.',
        );
      }
      expect(stufen.map((w) => w.toString()), [
        'ZweiLaedenWerte(3 Vergleiche, 100–500 Cent, Unterschied ab 100 Cent)',
        'ZweiLaedenWerte(4 Vergleiche, 100–1000 Cent, Unterschied ab 100 Cent)',
        'ZweiLaedenWerte(4 Vergleiche, 100–2000 Cent, Unterschied ab 50 Cent)',
      ], reason: 'toString nennt die Werte.');
    });
  });

  group('Zwei Läden: Vorrat und Kosmo', () {
    test('Jede Ware hat eine eigene ID, ein eigenes Bild', () {
      final ids = ZweiLaedenVorrat.alle.map((w) => w.id).toSet();
      final bilder = ZweiLaedenVorrat.alle.map((w) => w.asset).toSet();
      expect(ids, hasLength(ZweiLaedenVorrat.alle.length));
      expect(bilder, hasLength(ZweiLaedenVorrat.alle.length));
      for (final w in ZweiLaedenVorrat.alle) {
        expect(File(w.asset).existsSync(), isTrue, reason: 'Bild fehlt: ${w.asset}');
      }
      for (final laden in Laden.values) {
        expect(File(laden.asset).existsSync(), isTrue, reason: 'Bild fehlt: ${laden.asset}');
      }
    });

    test('Kosmo erklärt kurz und ohne Vorwurf', () {
      for (final satz in [
        KosmoTexte.zweiLaedenAnleitung,
        KosmoTexte.zweiLaedenRichtig,
        KosmoTexte.zweiLaedenFalsch,
        KosmoTexte.zweiLaedenFertig,
      ]) {
        expect(satz.length, lessThanOrEqualTo(95), reason: 'Kurz genug für die Blase: $satz');
        expect(satz, isNot(contains('Schade')));
        expect(satz.toLowerCase(), isNot(contains('falsch')), reason: 'Kein Vorwurf: $satz');
      }
      expect(KosmoTexte.zweiLaedenAnleitung, contains('Wo ist es billiger?'));
    });
  });

  group('Zwei Läden: Logik', () {
    test('Gleicher Seed – dieselben Vergleiche; nie dieselbe Ware zweimal nacheinander', () {
      final a = spiel(7, seed: 3);
      final b = spiel(7, seed: 3);
      expect(
        a.vergleiche.map((v) => v.toString()).toList(),
        b.vergleiche.map((v) => v.toString()).toList(),
      );
      for (final s in [spiel(7, seed: 5), spiel(9, seed: 5), spiel(10, seed: 5)]) {
        for (var i = 1; i < s.vergleiche.length; i++) {
          expect(
            s.vergleiche[i].ware,
            isNot(s.vergleiche[i - 1].ware),
            reason: 'Die Ware wechselt von Vergleich zu Vergleich.',
          );
        }
      }
    });

    test('Über viele Seeds: Jeder Vergleich bringt eine andere Ware – auch nach „Nochmal“ (AK3)', () {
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
          // Nach dem Durchlauf legt „Nochmal“ ein neues Spiel an – ebenfalls
          // mit paarweise verschiedenen Waren.
          while (s.phase != ZweiLaedenPhase.geschafft) {
            loesen(s);
          }
          s.nochmal();
          final erneut = s.vergleiche.map((v) => v.ware.id).toList();
          expect(
            erneut.toSet(),
            hasLength(n),
            reason: '$alter Jahre, Seed $seed (Nochmal): verschiedene Waren '
                '(gelesen: $erneut).',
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

    test('Über viele Seeds: Preise im Bereich, Unterschied ≥ Minimum, beide Seiten günstiger', () {
      for (final alter in [6, 8, 10]) {
        final w = werte(alter);
        var guenstigMin = 1 << 30, guenstigMax = 0, teuerMax = 0, unterschiedMin = 1 << 30;
        var unterschiedMax = 0, rotGuenstig = 0, gesamt = 0;
        for (var seed = 0; seed < 2000; seed++) {
          final s = spiel(alter, seed: seed);
          for (final v in s.vergleiche) {
            final g = v.preis(v.guenstig), t = v.preis(v.guenstig == Laden.rot ? Laden.blau : Laden.rot);
            expect(g, greaterThanOrEqualTo(w.minCent), reason: '$alter Jahre: Preis ≥ min.');
            expect(t, lessThanOrEqualTo(w.maxCent), reason: '$alter Jahre: Preis ≤ max.');
            expect(g % w.schrittCent, 0);
            expect(v.unterschied, greaterThanOrEqualTo(w.minUnterschiedCent));
            guenstigMin = min(guenstigMin, g);
            guenstigMax = max(guenstigMax, g);
            teuerMax = max(teuerMax, t);
            unterschiedMin = min(unterschiedMin, v.unterschied);
            unterschiedMax = max(unterschiedMax, v.unterschied);
            if (v.guenstig == Laden.rot) rotGuenstig++;
            gesamt++;
          }
        }
        expect(guenstigMin, w.minCent, reason: '$alter Jahre: Der kleinste Preis kommt vor.');
        expect(teuerMax, w.maxCent, reason: '$alter Jahre: Der größte Preis kommt vor.');
        expect(unterschiedMin, w.minUnterschiedCent);
        expect(
          rotGuenstig / gesamt,
          closeTo(0.5, 0.05),
          reason: '$alter Jahre: Der günstigere Laden steht zufällig links oder rechts.',
        );
      }
    });

    test('Vor dem Start lässt sich nichts wählen; ein Tipp auf den teuren Laden zählt, auf den günstigen löst er', () {
      final s = spiel(7, starten: false);
      expect(s.waehlen(Laden.rot), ZweiLaedenErgebnis.geschlossen);
      expect(s.weiter(), ZweiLaedenWeiterErgebnis.geschlossen);
      s.start();
      final teuer = s.vergleich.guenstig == Laden.rot ? Laden.blau : Laden.rot;
      expect(s.waehlen(teuer), ZweiLaedenErgebnis.falsch);
      expect(s.fehler, 1);
      expect(s.fehlerImVergleich, 1);
      expect(s.geloest, isFalse);
      expect(s.weiter(), ZweiLaedenWeiterErgebnis.geschlossen, reason: 'Ohne richtige Wahl kein Weiter.');
      expect(s.waehlen(s.vergleich.guenstig), ZweiLaedenErgebnis.richtig);
      expect(s.geloest, isTrue);
      expect(s.waehlen(Laden.rot), ZweiLaedenErgebnis.geschlossen, reason: 'Nach der Lösung ändert ein Tipp nichts.');
    });

    test('Drei Vergleiche richtig: geschafft mit 3 Sternen; ein Fehlversuch: 2 Sterne', () {
      final s = spiel(7, seed: 2);
      expect(s.vergleiche, hasLength(3));
      expect(s.weiter(), ZweiLaedenWeiterErgebnis.geschlossen, reason: 'Ohne richtige Wahl kein Weiter.');
      expect(loesen(s), ZweiLaedenWeiterErgebnis.naechster);
      expect(s.index, 1);
      expect(s.fehlerImVergleich, 0, reason: 'Neuer Vergleich, Fehlversuche stehen beim vorigen.');
      expect(loesen(s), ZweiLaedenWeiterErgebnis.naechster);
      expect(loesen(s), ZweiLaedenWeiterErgebnis.geschafft);
      expect(s.phase, ZweiLaedenPhase.geschafft);
      expect(s.sterne, 3);

      final f = spiel(7, seed: 2);
      expect(loesen(f, falsch: 1), ZweiLaedenWeiterErgebnis.naechster);
      loesen(f);
      loesen(f);
      expect(f.phase, ZweiLaedenPhase.geschafft);
      expect(f.fehler, 1);
      expect(f.sterne, 2);
    });

    test('Mit 10 Jahren: vier Vergleiche, Preise in 50-ct-Schritten bis 20 €', () {
      final s = spiel(10, seed: 4);
      expect(s.vergleiche, hasLength(4));
      for (final v in s.vergleiche) {
        expect(v.rot % 50, 0);
        expect(v.blau % 50, 0);
      }
    });

    test('„Nochmal“ legt ein neues Spiel an – nur aus der Feier', () {
      final s = spiel(7, seed: 2, starten: false);
      s.nochmal();
      expect(s.phase, ZweiLaedenPhase.intro, reason: 'Im Intro ändert Nochmal nichts.');
      s.start();
      s.nochmal();
      expect(s.phase, ZweiLaedenPhase.spielen, reason: 'Im laufenden Spiel ändert Nochmal nichts.');
      expect(s.index, 0);
      loesen(s);
      loesen(s);
      loesen(s);
      expect(s.phase, ZweiLaedenPhase.geschafft);
      s.nochmal();
      expect(s.phase, ZweiLaedenPhase.spielen);
      expect(s.fehler, 0);
      expect(s.sterne, 0);
      expect(s.index, 0);
      expect(s.geloest, isFalse);
    });

    test('Die Werte werden geprüft', () {
      expect(
        () => ZweiLaedenZustand(
          werte: const ZweiLaedenWerte(vergleiche: 3, minCent: 100, maxCent: 200, minUnterschiedCent: 100),
          random: Random(1),
        ),
        throwsA(isA<AssertionError>()),
        reason: 'Kein Platz für zwei Unterschiede.',
      );
    });
  });

  group('Zwei Läden: Ort und Kacheln des Schnäppchen-Sterns', () {
    test('Der Ort hat die ID des Welt-Katalogs und ist offen', () {
      const ort = ZweiLaedenOrt();
      expect(ort.id, ZweiLaedenOrt.idWert);
      expect(ort.id, 'zweiLaeden');
      expect(WeltKatalog.orte(WeltId.schnaepchenStern), contains(ort.id));
      expect(ort.name, 'Zwei Läden');
      expect(ort.unterzeile, isNotEmpty);
      expect(ort.nochZu, isFalse, reason: 'Das Spiel ist spielbar.');
      for (final bild in [ZweiLaedenOrt.ladenRotBild, ZweiLaedenOrt.ladenBlauBild]) {
        expect(File(bild).existsSync(), isTrue, reason: 'Bild fehlt: $bild');
      }
      expect(ZweiLaedenScreen.belohnungXp, 30);
      expect(ZweiLaedenScreen.belohnungCent, 20);
    });

    test('Die drei Orte des Schnäppchen-Sterns stehen in Katalog-Reihenfolge und sind seit AP7–AP9 alle spielbar', () {
      expect(
        schnaepchenSternOrte.map((o) => o.id).toList(),
        WeltKatalog.orte(WeltId.schnaepchenStern),
      );
      expect(
        schnaepchenSternOrte.where((o) => o.nochZu).map((o) => o.id).toList(),
        isEmpty,
        reason:
            'Seit AP9 ist auch der Angebots-Detektiv spielbar – keine „noch zu“-Kachel mehr.',
      );
      expect(placeRegistry.finde('zweiLaeden'), isA<ZweiLaedenOrt>());
      expect(placeRegistry.finde('packung'), isA<PackungOrt>());
      expect(placeRegistry.finde('angebotsDetektiv'), isA<AngebotsDetektivOrt>());
      for (final bild in [
        PackungOrt.packungGrossBild,
        PackungOrt.packungKleinBild,
        AngebotsDetektivOrt.lupeBild,
        AngebotsDetektivOrt.prozentBild,
      ]) {
        expect(File(bild).existsSync(), isTrue, reason: 'Bild fehlt: $bild');
      }
    });

    test('Der Schnäppchen-Stern ist nach dem Brauchwas freigeschaltet; nach Zwei Läden zählt der Fortschritt, der Fleißstern bleibt zu', () {
      final stand = GameState(
        persistenz: InMemoryPersistence(),
        fortschritt: {
          for (final welt in [WeltId.welt1, WeltId.wunschmond, WeltId.brauchwas])
            welt: {
              for (final ort in WeltKatalog.orte(welt))
                ort: const OrtFortschritt(geschafft: true, sterne: 3),
            },
        },
      );
      expect(FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.schnaepchenStern), isTrue);
      expect(
        FreischaltungsRegeln.geschaffteOrte(stand, WeltId.schnaepchenStern),
        0,
      );
      expect(stand.ortFortschritt(WeltId.schnaepchenStern, 'zweiLaeden').geschafft, isFalse);
      expect(FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.fleissStern), isFalse);
    });

    test('Ein bestehender Spielstand bleibt erhalten: Der Fortschritt vor AP7 bleibt', () {
      final stand = GameState(
        persistenz: InMemoryPersistence(),
        fortschritt: {
          WeltId.welt1: {
            for (final ort in WeltKatalog.orte(WeltId.welt1))
              ort: const OrtFortschritt(geschafft: true, sterne: 2),
          },
          WeltId.brauchwas: {
            'rucksack': const OrtFortschritt(geschafft: true, sterne: 1),
          },
        },
      );
      expect(stand.ortFortschritt(WeltId.brauchwas, 'rucksack').sterne, 1);
      expect(stand.ortFortschritt(WeltId.schnaepchenStern, 'zweiLaeden').geschafft, isFalse);
      expect(FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.schnaepchenStern), isFalse);
    });
  });
}
