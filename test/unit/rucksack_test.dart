import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/spiele/rucksack_logik.dart';
import 'package:muenzrakete/core/spiele/tabelle_stufe.dart';
import 'package:muenzrakete/core/spiele/welt3_schwierigkeit.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/ui/screens/places/brauchwas/brauchwas_orte.dart';
import 'package:muenzrakete/ui/screens/places/brauchwas/einkaufswagen_screen.dart';
import 'package:muenzrakete/ui/screens/places/brauchwas/rucksack_screen.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';

/// Rucksack packen auf Brauchwas (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP4 – Akzeptanzkriterien 3 und 4; Entwurf Abschnitt 7): Die
/// Werte je Altersstufe entsprechen Tabelle 1 (Spalten 1–3 auf 6–7 / 8–9 /
/// 10 Jahre: 4/6/8 Gegenstände, davon 2/3/4 nötig), und die Logik folgt den
/// Regeln: nötige Sachen wandern in den Rucksack, andere bleiben liegen und
/// zählen als Fehlversuch, der Haken beendet das Packen (alles drin →
/// geschafft mit Sternen, sonst fehlt noch etwas), „Nochmal“ legt einen
/// neuen Ausflug auf.
void main() {
  /// Das Alter steht für seine Altersstufe (wie `welt1_schwierigkeit_test`).
  RucksackWerte werte(int alter) =>
      RucksackRegeln.fuer(schwierigkeitsProfil(alter).stufe);

  /// Ein Spiel mit festem Seed und den Werten von [alter].
  RucksackZustand spiel(int alter, {int seed = 1}) =>
      RucksackZustand(werte: werte(alter), random: Random(seed));

  /// Die nötigen Sachen auf dem Tisch von [s] in Tisch-Reihenfolge.
  List<Gegenstand> noetige(RucksackZustand s) => [
    for (final g in s.tisch)
      if (s.istNoetig(g)) g,
  ];

  /// Die überflüssigen Sachen auf dem Tisch von [s].
  List<Gegenstand> ueberfluessige(RucksackZustand s) => [
    for (final g in s.tisch)
      if (!s.istNoetig(g)) g,
  ];

  /// Packt alle nötigen Sachen ein (ohne Fehler) und liefert das Spiel –
  /// noch ohne Haken.
  RucksackZustand eingepackt(RucksackZustand s) {
    for (final g in noetige(s)) {
      expect(s.tippen(g), RucksackErgebnis.ok);
    }
    return s;
  }

  group('Rucksack packen: Werte je Altersstufe (Tabelle 1)', () {
    test('6–7 Jahre: 4 Gegenstände, 2 nötig', () {
      final w = werte(6);
      expect(w, werte(7), reason: 'Alter 6 und 7 sind dieselbe Stufe.');
      expect(w.gegenstaende, 4, reason: 'Tabelle 1, Stufe 1: 4 Gegenstände.');
      expect(w.benoetigt, 2, reason: 'Tabelle 1, Stufe 1: 2 nötig.');
      expect(w.ueberfluessig, 2, reason: 'Stufe 1: zwei Versuchungen.');
    });

    test('8–9 Jahre: 6 Gegenstände, davon 3', () {
      final w = werte(8);
      expect(w, werte(9), reason: 'Alter 8 und 9 sind dieselbe Stufe.');
      expect(w.gegenstaende, 6, reason: 'Tabelle 1, Stufe 2: 6 Gegenstände.');
      expect(w.benoetigt, 3, reason: 'Tabelle 1, Stufe 2: 3 nötig.');
      expect(w.ueberfluessig, 3, reason: 'Stufe 2: drei Versuchungen.');
    });

    test('10 Jahre: 8 Gegenstände, davon 4', () {
      final w = werte(10);
      expect(w.gegenstaende, 8, reason: 'Tabelle 1, Stufe 3: 8 Gegenstände.');
      expect(w.benoetigt, 4, reason: 'Tabelle 1, Stufe 3: 4 nötig.');
      expect(w.ueberfluessig, 4, reason: 'Stufe 3: vier Versuchungen.');
    });

    test('Die Spalte der Tabelle 1 folgt der Altersstufe (1, 2, 3)', () {
      expect(tabellenStufe(Altersstufe.jahr6bis7), 1);
      expect(tabellenStufe(Altersstufe.jahr8bis9), 2);
      expect(tabellenStufe(Altersstufe.jahr10), 3);
    });

    test('Auswahl und Nötiges wachsen mit der Stufe', () {
      final stufen = Altersstufe.values.map(RucksackRegeln.fuer).toList();
      for (var i = 1; i < stufen.length; i++) {
        expect(stufen[i].gegenstaende, greaterThan(stufen[i - 1].gegenstaende),
            reason: 'Mehr Auswahl je Stufe.');
        expect(stufen[i].benoetigt, greaterThan(stufen[i - 1].benoetigt),
            reason: 'Mehr nötige Sachen je Stufe.');
      }
      expect(stufen.map((w) => w.toString()), [
        'RucksackWerte(4 Gegenstände, 2 nötig)',
        'RucksackWerte(6 Gegenstände, 3 nötig)',
        'RucksackWerte(8 Gegenstände, 4 nötig)',
      ], reason: 'toString nennt die Werte.');
    });
  });

  group('Rucksack packen: Vorrat und Ausflüge', () {
    test('Jede Sache hat eine eigene ID und ein eigenes Bild', () {
      final ids = RucksackVorrat.alle.map((g) => g.id).toSet();
      final bilder = RucksackVorrat.alle.map((g) => g.asset).toSet();
      expect(ids, hasLength(RucksackVorrat.alle.length), reason: 'Eindeutige IDs.');
      expect(bilder, hasLength(RucksackVorrat.alle.length), reason: 'Eindeutige Bilder.');
      expect(RucksackVorrat.alle.length, greaterThanOrEqualTo(8),
          reason: 'Die älteste Stufe zeigt acht Sachen.');
      for (final g in RucksackVorrat.alle) {
        expect(File(g.asset).existsSync(), isTrue, reason: 'Bild fehlt: ${g.asset}');
        expect(RucksackVorrat.finde(g.id), g, reason: 'finde findet ${g.id}.');
      }
      expect(RucksackVorrat.finde('gibt-es-nicht'), isNull);
    });

    test('Jeder Ausflug braucht genau vier bekannte Sachen und hat eine Szene',
        () {
      expect(Ausfluege.alle, hasLength(3), reason: 'Drei Ausflüge.');
      expect(Ausfluege.maxBraucht, 4);
      final szenen = <String>{};
      final ansagen = <String>{};
      for (final ausflug in Ausfluege.alle) {
        expect(ausflug.braucht, hasLength(4), reason: '${ausflug.id}: vier Sachen.');
        for (final id in ausflug.braucht) {
          expect(RucksackVorrat.finde(id), isNotNull,
              reason: '${ausflug.id} braucht die unbekannte Sache $id.');
        }
        expect(File(ausflug.asset).existsSync(), isTrue,
            reason: 'Szene fehlt: ${ausflug.asset}');
        szenen.add(ausflug.asset);
        ansagen.add(ausflug.ansage);
        expect(ausflug.ansage, endsWith('!'), reason: '${ausflug.id}: ganzer Satz.');
      }
      expect(szenen, hasLength(3), reason: 'Verschiedene Szenen.');
      expect(ansagen, hasLength(3), reason: 'Verschiedene Ansagen.');
    });

    test('Kosmo sagt das Ziel des Ausflugs mit der Regel', () {
      final text = KosmoTexte.rucksackAnleitung(Ausfluege.see.ansage);
      expect(text, startsWith(Ausfluege.see.ansage), reason: 'Die Ansage zuerst.');
      expect(text, contains(KosmoTexte.rucksackAnleitungSuffix), reason: 'Dann die Regel.');
      for (final ausflug in Ausfluege.alle) {
        expect(KosmoTexte.rucksackAnleitung(ausflug.ansage).length,
            lessThanOrEqualTo(84),
            reason: 'Kurz genug für vier Zeilen der Seitenpalte.');
      }
    });
  });

  group('Rucksack packen: Logik', () {
    for (final alter in [7, 9, 10]) {
      final w = werte(alter);
      test('$alter Jahre: Der Tisch hat ${w.gegenstaende} Sachen, davon ${w.benoetigt} nötige – alle nötigen gehören zum Ausflug, keine andere',
          () {
        for (var seed = 0; seed < 20; seed++) {
          final s = spiel(alter, seed: seed);
          expect(s.phase, RucksackPhase.intro, reason: 'Seed $seed: Start im Intro.');
          expect(s.tisch, hasLength(w.gegenstaende), reason: 'Seed $seed: Tischgröße.');
          expect(s.benoetigt, hasLength(w.benoetigt), reason: 'Seed $seed: nötige.');
          expect(noetige(s), hasLength(w.benoetigt), reason: 'Seed $seed: nötige auf dem Tisch.');
          expect(ueberfluessige(s), hasLength(w.ueberfluessig), reason: 'Seed $seed: Versuchungen.');
          expect(s.tisch.map((g) => g.id).toSet(), hasLength(w.gegenstaende),
              reason: 'Seed $seed: keine Sache doppelt.');
          for (final g in noetige(s)) {
            expect(s.ausflug.braucht, contains(g.id),
                reason: 'Seed $seed: Die nötige Sache ${g.id} gehört zum Ausflug.');
          }
          for (final g in ueberfluessige(s)) {
            expect(s.ausflug.braucht, isNot(contains(g.id)),
                reason: 'Seed $seed: Die Sache ${g.id} gehört nicht zum Ausflug '
                    '– sonst wäre sie nötig.');
          }
          expect(s.eingepackt, isEmpty, reason: 'Seed $seed: Rucksack leer.');
          expect(s.fehler, 0, reason: 'Seed $seed: keine Fehler.');
          expect(s.sterne, 0, reason: 'Seed $seed: noch keine Sterne.');
          expect(s.allesDrin, isFalse, reason: 'Seed $seed: noch nicht fertig.');
        }
      });
    }

    test('Gleicher Seed – gleicher Ausflug und gleicher Tisch', () {
      for (var seed = 0; seed < 10; seed++) {
        final a = spiel(9, seed: seed), b = spiel(9, seed: seed);
        expect(a.ausflug, same(b.ausflug));
        expect(a.tisch.map((g) => g.id).toList(), b.tisch.map((g) => g.id).toList());
        expect(a.benoetigt, b.benoetigt);
      }
    });

    test('Über viele Seeds kommen alle Ausflüge und alle Sachen vor', () {
      final ausfluege = <String>{};
      final sachen = <String>{};
      for (var seed = 0; seed < 300; seed++) {
        final s = spiel(10, seed: seed);
        ausfluege.add(s.ausflug.id);
        sachen.addAll(s.tisch.map((g) => g.id));
      }
      expect(ausfluege, {for (final a in Ausfluege.alle) a.id},
          reason: 'Jeder Ausflug kommt vor.');
      expect(sachen, {for (final g in RucksackVorrat.alle) g.id},
          reason: 'Jede Sache kommt auf einen Tisch.');
    });

    test('Vor dem Start lässt sich nichts einpacken; dann schon', () {
      final s = spiel(7);
      final noetig = noetige(s).first;
      expect(s.tippen(noetig), RucksackErgebnis.geschlossen, reason: 'Intro: zu.');
      expect(s.fertig(), RucksackFertigErgebnis.geschlossen, reason: 'Intro: kein Haken.');
      s.start();
      expect(s.phase, RucksackPhase.spielen);
      expect(s.tippen(noetig), RucksackErgebnis.ok, reason: 'Nach „Los!“: einpacken.');
      s.start();
      expect(s.phase, RucksackPhase.spielen, reason: 'Erneutes Starten ändert nichts.');
    });

    test('Eine nötige Sache wandert in den Rucksack, der Tisch bleibt stehen', () {
      final s = spiel(7)..start();
      final noetigeListe = noetige(s);
      final tischDavor = s.tisch.toList();
      expect(s.tippen(noetigeListe[0]), RucksackErgebnis.ok);
      expect(s.eingepackt, [noetigeListe[0]], reason: 'Sie liegt im Rucksack.');
      expect(s.istEingepackt(noetigeListe[0]), isTrue);
      expect(s.tisch, tischDavor, reason: 'Der Platz bleibt als leerer Platz stehen.');
      expect(s.fehler, 0, reason: 'Richtig ist kein Fehler.');
      expect(s.allesDrin, isFalse, reason: 'Es fehlt noch eine Sache (Stufe 1: 2).');
      expect(s.tippen(noetigeListe[0]), RucksackErgebnis.geschlossen, reason: 'Zweimal geht nicht.');
      expect(s.eingepackt, hasLength(1));
    });

    test('Eine überflüssige Sache bleibt liegen und zählt als Fehlversuch', () {
      final s = spiel(7)..start();
      final versuchung = ueberfluessige(s).first;
      expect(s.tippen(versuchung), RucksackErgebnis.falsch);
      expect(s.istEingepackt(versuchung), isFalse, reason: 'Sie bleibt auf dem Tisch.');
      expect(s.eingepackt, isEmpty);
      expect(s.fehler, 1, reason: 'Ein Fehlversuch.');
      expect(s.phase, RucksackPhase.spielen, reason: 'Das Spiel läuft weiter.');
    });

    test('Der Haken zu früh: Es fehlt noch etwas, ein Fehlversuch', () {
      final s = spiel(7)..start();
      expect(s.fertig(), RucksackFertigErgebnis.fehltNoch);
      expect(s.phase, RucksackPhase.spielen, reason: 'Weiter packen.');
      expect(s.fehler, 1, reason: 'Der zu frühe Haken zählt.');
      for (final g in noetige(s)) {
        expect(s.tippen(g), RucksackErgebnis.ok);
      }
      expect(s.allesDrin, isTrue);
    });

    test('Alles drin, dann der Haken: geschafft – Sterne nach Fehlversuchen', () {
      for (final fehler in [0, 1, 2, 3, 5]) {
        final s = spiel(10)..start();
        final versuchungen = ueberfluessige(s);
        for (var i = 0; i < fehler; i++) {
          // Abwechselnd eine Versuchung tippen (bleibt liegen) und den Haken
          // zu früh drücken – beides zählt.
          if (i.isEven) {
            expect(s.tippen(versuchungen[i % versuchungen.length]), RucksackErgebnis.falsch);
          } else {
            expect(s.fertig(), RucksackFertigErgebnis.fehltNoch);
          }
        }
        expect(s.fehler, fehler);
        eingepackt(s);
        expect(s.tippen(ueberfluessige(s).first), RucksackErgebnis.falsch,
            reason: 'Auch mit vollem Rucksack bleibt eine Versuchung liegen.');
        expect(s.fehler, fehler + 1);
        expect(s.fertig(), RucksackFertigErgebnis.geschafft);
        expect(s.phase, RucksackPhase.geschafft);
        expect(s.sterne, GameState.sterneFuerFehler(fehler + 1),
            reason: 'Sterne nach der Regel des Spielstands.');
        expect(s.fertig(), RucksackFertigErgebnis.geschlossen, reason: 'Danach kein Haken mehr.');
        expect(s.tippen(noetige(s).first), RucksackErgebnis.geschlossen,
            reason: 'Danach kein Einpacken mehr.');
      }
    });

    test('Ohne Fehler: drei Sterne', () {
      final s = eingepackt(spiel(9)..start());
      expect(s.fertig(), RucksackFertigErgebnis.geschafft);
      expect(s.sterne, 3);
      expect(s.eingepackt, hasLength(werte(9).benoetigt));
    });

    test('Ein Fehler (zwei Sterne) ist der häufigste Fall für ein Kind', () {
      final s = spiel(9)..start();
      expect(s.tippen(ueberfluessige(s).first), RucksackErgebnis.falsch);
      eingepackt(s);
      expect(s.fertig(), RucksackFertigErgebnis.geschafft);
      expect(s.sterne, 2);
    });

    test('„Nochmal“ startet nur aus der Feier einen neuen Ausflug', () {
      final s = spiel(7);
      final tisch0 = s.tisch.map((g) => g.id).toList();
      s.nochmal();
      expect(s.phase, RucksackPhase.intro, reason: 'Im Intro passiert nichts.');
      expect(s.tisch.map((g) => g.id).toList(), tisch0);
      s.start();
      s.nochmal();
      expect(s.phase, RucksackPhase.spielen, reason: 'Im Spiel passiert nichts.');
      expect(s.tisch.map((g) => g.id).toList(), tisch0);
      eingepackt(s);
      expect(s.fertig(), RucksackFertigErgebnis.geschafft);
      s.nochmal();
      expect(s.phase, RucksackPhase.spielen, reason: 'Nach der Feier: gleich im Spiel.');
      expect(s.fehler, 0, reason: 'Fehler zurückgesetzt.');
      expect(s.sterne, 0, reason: 'Sterne zurückgesetzt.');
      expect(s.eingepackt, isEmpty, reason: 'Rucksack leer.');
      expect(s.tisch, hasLength(4), reason: 'Neuer Tisch.');
      expect(s.benoetigt, hasLength(2));
      for (final g in noetige(s)) {
        expect(s.ausflug.braucht, contains(g.id), reason: 'Auch der neue Tisch ist stimmig.');
      }
    });

    test('Die Werte werden geprüft', () {
      expect(
        () => RucksackZustand(
          werte: const RucksackWerte(gegenstaende: 4, benoetigt: 5),
          random: Random(1),
        ),
        throwsA(isA<AssertionError>()),
        reason: 'Mehr Nötiges als jeder Ausflug braucht.',
      );
      expect(
        () => RucksackZustand(
          werte: const RucksackWerte(gegenstaende: 4, benoetigt: 4),
          random: Random(1),
        ),
        throwsA(isA<AssertionError>()),
        reason: 'Ohne Versuchung kein Auswählen.',
      );
    });
  });

  group('Rucksack packen: Ort und Kacheln des Brauchwas', () {
    test('Der Ort hat die ID des Welt-Katalogs und ist offen', () {
      const ort = RucksackOrt();
      expect(ort.id, RucksackOrt.idWert);
      expect(ort.id, 'rucksack');
      expect(WeltKatalog.orte(WeltId.brauchwas), contains(ort.id));
      expect(ort.name, 'Rucksack packen');
      expect(ort.unterzeile, isNotEmpty, reason: 'Die Kachel hat eine Unterzeile.');
      expect(ort.nochZu, isFalse, reason: 'Das Spiel ist spielbar.');
      expect(File(RucksackOrt.rucksackBild).existsSync(), isTrue);
    });

    test('Die drei Orte des Brauchwas stehen in Katalog-Reihenfolge; seit AP6 sind alle drei offen (Einkaufswagen seit AP5, Kosmo hat Hunger seit AP6)',
        () {
      expect(brauchwasOrte.map((o) => o.id).toList(),
          WeltKatalog.orte(WeltId.brauchwas));
      expect(brauchwasOrte.where((o) => o.nochZu), isEmpty,
          reason: 'Kein Ort des Brauchwas ist mehr „noch zu“.');
      expect(const EinkaufswagenOrt().nochZu, isFalse);
      expect(brauchwasOrte[2].id, 'kosmoHunger');
      expect(brauchwasOrte[2].name, 'Kosmo hat Hunger');
    });

    testWidgets('Die Kacheln tragen Bilder – ohne Lesen erkennbar', (tester) async {
      for (final ort in brauchwasOrte) {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(child: SizedBox(width: 300, height: 200, child: ort.pictogram)),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(Image), findsWidgets, reason: '${ort.id}: Piktogramm mit Bild.');
      }
    });
  });
}
