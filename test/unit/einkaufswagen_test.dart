import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/spiele/einkaufswagen_logik.dart';
import 'package:muenzrakete/core/spiele/tabelle_stufe.dart';
import 'package:muenzrakete/core/spiele/welt3_schwierigkeit.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/ui/screens/places/brauchwas/brauchwas_orte.dart';
import 'package:muenzrakete/ui/screens/places/brauchwas/einkaufswagen_screen.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';

/// Einkaufswagen auf Brauchwas (Issue „Sechs neue Welten mit 18 Minispielen“,
/// AP5 – Akzeptanzkriterien 1 und 2; Entwurf Abschnitt 7): Die Werte je
/// Altersstufe entsprechen Tabelle 1 (Spalten 1–3 auf 6–7 / 8–9 / 10 Jahre:
/// 5 / 8 / 12 € Budget, 4 / 6 / 8 Artikel, davon 3 / 4 / 5 auf dem Zettel),
/// und die Logik folgt den Regeln: Waren wandern in den Wagen und zurück
/// (Umplanen), ein Wunsch im Wagen zählt als Fehlversuch, der Zettel passt
/// immer ins Budget, aber kein Wunsch zusätzlich dazu, die Kasse beendet den
/// Einkauf (alles vom Zettel drin und Geld reicht → geschafft mit Sternen,
/// sonst zu teuer oder es fehlt etwas), „Nochmal“ legt einen neuen Einkauf
/// auf.
void main() {
  /// Das Alter steht für seine Altersstufe (wie `welt1_schwierigkeit_test`).
  EinkaufswagenWerte werte(int alter) =>
      EinkaufswagenRegeln.fuer(schwierigkeitsProfil(alter).stufe);

  /// Ein Spiel mit festem Seed und den Werten von [alter], schon gestartet.
  EinkaufswagenZustand spiel(int alter, {int seed = 1, bool starten = true}) {
    final s = EinkaufswagenZustand(
      werte: werte(alter),
      random: Random(seed),
    );
    if (starten) s.start();
    return s;
  }

  /// Die Wünsche im Regal von [s] in Regal-Reihenfolge.
  List<Ware> wuensche(EinkaufswagenZustand s) => [
    for (final w in s.regal)
      if (!s.istNoetig(w)) w,
  ];

  /// Legt alles vom Zettel in den Wagen (ohne Fehler) und liefert das Spiel –
  /// noch ohne Kasse.
  EinkaufswagenZustand eingekauft(EinkaufswagenZustand s) {
    for (final w in s.zettel) {
      expect(s.legen(w), EinkaufswagenErgebnis.rein);
    }
    return s;
  }

  group('Einkaufswagen: Werte je Altersstufe (Tabelle 1)', () {
    test('6–7 Jahre: 5 € Budget, 4 Artikel, 3 nötig', () {
      final w = werte(6);
      expect(w, werte(7), reason: 'Alter 6 und 7 sind dieselbe Stufe.');
      expect(w.budgetCent, 500, reason: 'Tabelle 1, Stufe 1: 5 € Budget.');
      expect(w.artikel, 4, reason: 'Tabelle 1, Stufe 1: 4 Artikel.');
      expect(w.benoetigt, 3, reason: 'Tabelle 1, Stufe 1: 3 nötig.');
      expect(w.wuensche, 1, reason: 'Stufe 1: ein Wunsch im Regal.');
    });

    test('8–9 Jahre: 8 € Budget, 6 Artikel, 4 nötig', () {
      final w = werte(8);
      expect(w, werte(9), reason: 'Alter 8 und 9 sind dieselbe Stufe.');
      expect(w.budgetCent, 800, reason: 'Tabelle 1, Stufe 2: 8 € Budget.');
      expect(w.artikel, 6, reason: 'Tabelle 1, Stufe 2: 6 Artikel.');
      expect(w.benoetigt, 4, reason: 'Tabelle 1, Stufe 2: 4 nötig.');
      expect(w.wuensche, 2, reason: 'Stufe 2: zwei Wünsche im Regal.');
    });

    test('10 Jahre: 12 € Budget, 8 Artikel, 5 nötig', () {
      final w = werte(10);
      expect(w.budgetCent, 1200, reason: 'Tabelle 1, Stufe 3: 12 € Budget.');
      expect(w.artikel, 8, reason: 'Tabelle 1, Stufe 3: 8 Artikel.');
      expect(w.benoetigt, 5, reason: 'Tabelle 1, Stufe 3: 5 nötig.');
      expect(w.wuensche, 3, reason: 'Stufe 3: drei Wünsche im Regal.');
    });

    test('Die Spalte der Tabelle 1 folgt der Altersstufe (1, 2, 3)', () {
      expect(tabellenStufe(Altersstufe.jahr6bis7), 1);
      expect(tabellenStufe(Altersstufe.jahr8bis9), 2);
      expect(tabellenStufe(Altersstufe.jahr10), 3);
    });

    test('Budget, Auswahl und Zettel wachsen mit der Stufe', () {
      final stufen = Altersstufe.values.map(EinkaufswagenRegeln.fuer).toList();
      for (var i = 1; i < stufen.length; i++) {
        expect(stufen[i].budgetCent, greaterThan(stufen[i - 1].budgetCent),
            reason: 'Mehr Geld je Stufe.');
        expect(stufen[i].artikel, greaterThan(stufen[i - 1].artikel),
            reason: 'Mehr Auswahl je Stufe.');
        expect(stufen[i].benoetigt, greaterThan(stufen[i - 1].benoetigt),
            reason: 'Mehr auf dem Zettel je Stufe.');
      }
      expect(stufen.map((w) => w.toString()), [
        'EinkaufswagenWerte(500 Cent, 4 Artikel, 3 nötig)',
        'EinkaufswagenWerte(800 Cent, 6 Artikel, 4 nötig)',
        'EinkaufswagenWerte(1200 Cent, 8 Artikel, 5 nötig)',
      ], reason: 'toString nennt die Werte.');
    });
  });

  group('Einkaufswagen: Vorrat und Kosmo', () {
    test('Jede Ware hat eine eigene ID und ein eigenes Bild', () {
      final ids = EinkaufswagenVorrat.alle.map((w) => w.id).toSet();
      final bilder = EinkaufswagenVorrat.alle.map((w) => w.asset).toSet();
      expect(ids, hasLength(EinkaufswagenVorrat.alle.length),
          reason: 'Eindeutige IDs.');
      expect(bilder, hasLength(EinkaufswagenVorrat.alle.length),
          reason: 'Eindeutige Bilder.');
      expect(EinkaufswagenVorrat.lebensmittel.length,
          greaterThanOrEqualTo(5),
          reason: 'Die älteste Stufe legt fünf Lebensmittel auf den Zettel.');
      expect(EinkaufswagenVorrat.wuensche.length, greaterThanOrEqualTo(3),
          reason: 'Die älteste Stufe legt drei Wünsche ins Regal.');
      for (final w in EinkaufswagenVorrat.alle) {
        expect(File(w.asset).existsSync(), isTrue,
            reason: 'Bild fehlt: ${w.asset}');
        expect(EinkaufswagenVorrat.finde(w.id), w,
            reason: 'finde findet ${w.id}.');
      }
      expect(
        EinkaufswagenVorrat.lebensmittel.map((w) => w.id).toSet()
            .intersection(EinkaufswagenVorrat.wuensche.map((w) => w.id).toSet()),
        isEmpty,
        reason: 'Keine Ware ist zugleich Lebensmittel und Wunsch.',
      );
      expect(EinkaufswagenVorrat.finde('gibt-es-nicht'), isNull);
    });

    test('Kosmo erklärt den Einkauf kurz und ohne Vorwurf', () {
      const saetze = [
        KosmoTexte.einkaufswagenAnleitung,
        KosmoTexte.einkaufswagenRein,
        KosmoTexte.einkaufswagenWunsch,
        KosmoTexte.einkaufswagenZuTeuer,
        KosmoTexte.einkaufswagenZurueck,
        KosmoTexte.einkaufswagenFehltNoch,
        KosmoTexte.einkaufswagenFertig,
      ];
      for (final satz in saetze) {
        expect(satz, matches(RegExp(r'[!.]$')), reason: 'Ganzer Satz: „$satz“.');
        expect(satz.length, lessThanOrEqualTo(84),
            reason: 'Kurz genug für vier Zeilen der Seitenpalte: „$satz“.');
        expect(satz.toLowerCase(), isNot(contains('fehler')),
            reason: 'Kein Vorwurf: „$satz“.');
      }
      expect(KosmoTexte.einkaufswagenAnleitung,
          startsWith('Willkommen im Laden!'));
      expect(KosmoTexte.einkaufswagenZuTeuer.toLowerCase(), contains('geld'));
      expect(KosmoTexte.einkaufswagenFehltNoch.toLowerCase(), contains('fehlt'));
      expect(KosmoTexte.einkaufswagenWunsch.toLowerCase(), contains('zettel'));
    });
  });

  group('Einkaufswagen: Logik', () {
    for (final alter in [7, 9, 10]) {
      final w = werte(alter);
      test('$alter Jahre: Das Regal hat ${w.artikel} Waren, ${w.benoetigt} darauf auf dem Zettel; der Zettel passt ins Budget, kein Wunsch zusätzlich – alles per Seed bestimmt',
          () {
        for (var seed = 0; seed < 40; seed++) {
          final s = spiel(alter, seed: seed, starten: false);
          expect(s.phase, EinkaufswagenPhase.intro, reason: 'Seed $seed: Start im Intro.');
          expect(s.regal, hasLength(w.artikel), reason: 'Seed $seed: Regalgröße.');
          expect(s.zettel, hasLength(w.benoetigt), reason: 'Seed $seed: Zettelgröße.');
          expect(wuensche(s), hasLength(w.wuensche), reason: 'Seed $seed: Wünsche.');
          expect(s.regal.map((x) => x.id).toSet(), hasLength(w.artikel),
              reason: 'Seed $seed: keine Ware doppelt.');
          for (final x in s.zettel) {
            expect(s.regal, contains(x), reason: 'Seed $seed: ${x.id} steht im Regal.');
            expect(EinkaufswagenVorrat.lebensmittel.map((l) => l.id), contains(x.id),
                reason: 'Seed $seed: ${x.id} ist ein Lebensmittel.');
          }
          for (final x in wuensche(s)) {
            expect(EinkaufswagenVorrat.wuensche.map((l) => l.id), contains(x.id),
                reason: 'Seed $seed: ${x.id} ist ein Wunsch.');
          }
          for (final x in s.regal) {
            expect(s.preis(x) % 100, 0, reason: 'Seed $seed: ${x.id} ganze Euro.');
            expect(s.preis(x), greaterThanOrEqualTo(100), reason: 'Seed $seed: ${x.id} mindestens 1 €.');
            expect(s.preis(x), lessThanOrEqualTo(w.budgetCent),
                reason: 'Seed $seed: ${x.id} höchstens das Budget.');
          }
          expect(s.zettelSummeCent, lessThanOrEqualTo(w.budgetCent),
              reason: 'Seed $seed: Der Zettel passt ins Budget.');
          expect(s.zettelSummeCent, greaterThanOrEqualTo(100 * w.benoetigt),
              reason: 'Seed $seed: mindestens ein Euro je Zettel-Artikel.');
          final wunschPreise = wuensche(s).map(s.preis).toList();
          expect(wunschPreise, isNotEmpty);
          expect(s.zettelSummeCent + wunschPreise.reduce(min),
              greaterThan(w.budgetCent),
              reason: 'Seed $seed: Kein Wunsch passt zusammen mit dem Zettel ins Budget.');
          expect(s.korb, isEmpty, reason: 'Seed $seed: Wagen leer.');
          expect(s.summeCent, 0);
          expect(s.restCent, w.budgetCent);
          expect(s.ueberBudget, isFalse);
          expect(s.allesNoetigeDrin, isFalse);
          expect(s.fehler, 0, reason: 'Seed $seed: keine Fehler.');
          expect(s.sterne, 0, reason: 'Seed $seed: noch keine Sterne.');
        }
      });
    }

    test('Gleicher Seed – gleiches Regal, gleicher Zettel, gleiche Preise', () {
      for (var seed = 0; seed < 10; seed++) {
        final a = spiel(9, seed: seed), b = spiel(9, seed: seed);
        expect(a.regal.map((w) => w.id).toList(), b.regal.map((w) => w.id).toList());
        expect(a.zettel.map((w) => w.id).toList(), b.zettel.map((w) => w.id).toList());
        for (final w in a.regal) {
          expect(a.preis(w), b.preis(w));
        }
      }
    });

    test('Über viele Seeds kommen alle Lebensmittel und alle Wünsche vor', () {
      final lebensmittel = <String>{};
      final wuenscheGesehen = <String>{};
      for (var seed = 0; seed < 300; seed++) {
        final s = spiel(10, seed: seed);
        lebensmittel.addAll(s.zettel.map((w) => w.id));
        wuenscheGesehen.addAll(wuensche(s).map((w) => w.id));
      }
      expect(lebensmittel, {for (final w in EinkaufswagenVorrat.lebensmittel) w.id},
          reason: 'Jedes Lebensmittel kommt auf einen Zettel.');
      expect(wuenscheGesehen, {for (final w in EinkaufswagenVorrat.wuensche) w.id},
          reason: 'Jeder Wunsch kommt ins Regal.');
    });

    test('Vor dem Start lässt sich nichts legen; dann schon', () {
      final s = spiel(7, starten: false);
      final ware = s.regal.first;
      expect(s.legen(ware), EinkaufswagenErgebnis.geschlossen, reason: 'Intro: zu.');
      expect(s.zuruecklegen(ware), EinkaufswagenErgebnis.geschlossen);
      expect(s.kasse(), EinkaufswagenKassenErgebnis.geschlossen, reason: 'Intro: keine Kasse.');
      s.start();
      expect(s.phase, EinkaufswagenPhase.spielen);
      expect(s.legen(ware), EinkaufswagenErgebnis.rein, reason: 'Nach „Los!“: legen.');
      s.start();
      expect(s.phase, EinkaufswagenPhase.spielen, reason: 'Erneutes Starten ändert nichts.');
    });

    test('Eine Ware wandert in den Wagen und zurück – die Summe folgt, das Regal bleibt stehen', () {
      final s = spiel(7);
      final regalDavor = s.regal.toList();
      final zettelWare = s.zettel.first;
      expect(s.legen(zettelWare), EinkaufswagenErgebnis.rein);
      expect(s.korb, [zettelWare], reason: 'Sie liegt im Wagen.');
      expect(s.istImKorb(zettelWare), isTrue);
      expect(s.regal, regalDavor, reason: 'Das Regal bleibt stehen.');
      expect(s.summeCent, s.preis(zettelWare));
      expect(s.restCent, s.werte.budgetCent - s.preis(zettelWare));
      expect(s.fehler, 0, reason: 'Ein Zettel-Artikel ist kein Fehler.');
      expect(s.legen(zettelWare), EinkaufswagenErgebnis.geschlossen, reason: 'Zweimal geht nicht.');
      expect(s.korb, hasLength(1));
      expect(s.zuruecklegen(zettelWare), EinkaufswagenErgebnis.raus);
      expect(s.korb, isEmpty, reason: 'Sie liegt wieder im Regal.');
      expect(s.summeCent, 0);
      expect(s.zuruecklegen(zettelWare), EinkaufswagenErgebnis.geschlossen, reason: 'Nichts mehr zurückzulegen.');
      expect(s.fehler, 0, reason: 'Zurücklegen ist kein Fehler.');
    });

    test('Ein Wunsch im Wagen zählt als Fehlversuch und bleibt drin; mit dem Zettel zusammen übersteigt er das Budget', () {
      final s = eingekauft(spiel(7));
      expect(s.ueberBudget, isFalse, reason: 'Der Zettel passt ins Budget.');
      expect(s.fehler, 0);
      final wunsch = wuensche(s).first;
      expect(s.legen(wunsch), EinkaufswagenErgebnis.rein);
      expect(s.istImKorb(wunsch), isTrue, reason: 'Der Wunsch bleibt im Wagen – so erlebt das Kind das Budget.');
      expect(s.fehler, 1, reason: 'Ein Fehlversuch.');
      expect(s.ueberBudget, isTrue, reason: 'Zettel plus Wunsch: das Geld reicht nicht.');
      expect(s.restCent, lessThan(0));
      expect(s.phase, EinkaufswagenPhase.spielen, reason: 'Das Spiel läuft weiter.');
      expect(s.zuruecklegen(wunsch), EinkaufswagenErgebnis.raus);
      expect(s.ueberBudget, isFalse, reason: 'Umgeplant: Das Geld reicht wieder.');
      expect(s.fehler, 1, reason: 'Das Umplanen ist kein zweiter Fehler.');
    });

    test('Die Kasse zu früh: Zu teuer oder es fehlt etwas – beides ein Fehlversuch, kein Abschluss', () {
      final s = spiel(7);
      expect(s.kasse(), EinkaufswagenKassenErgebnis.fehltNoch, reason: 'Nichts im Wagen: es fehlt alles.');
      expect(s.phase, EinkaufswagenPhase.spielen, reason: 'Weiter einkaufen.');
      expect(s.fehler, 1);
      expect(s.sterne, 0);
      final erste = s.zettel.first;
      expect(s.legen(erste), EinkaufswagenErgebnis.rein);
      expect(s.kasse(), EinkaufswagenKassenErgebnis.fehltNoch, reason: 'Noch fehlt etwas vom Zettel.');
      expect(s.fehler, 2);
      for (final w in s.zettel.skip(1)) {
        expect(s.legen(w), EinkaufswagenErgebnis.rein);
      }
      expect(s.allesNoetigeDrin, isTrue);
      final wunsch = wuensche(s).first;
      expect(s.legen(wunsch), EinkaufswagenErgebnis.rein);
      expect(s.kasse(), EinkaufswagenKassenErgebnis.zuTeuer, reason: 'Alles vom Zettel drin, aber zu teuer.');
      expect(s.phase, EinkaufswagenPhase.spielen);
      expect(s.fehler, 4, reason: 'Zwei zu frühe Kassen, der Wunsch und die zu teure Kasse.');
      expect(s.zuruecklegen(wunsch), EinkaufswagenErgebnis.raus);
      expect(s.kasse(), EinkaufswagenKassenErgebnis.geschafft);
      expect(s.phase, EinkaufswagenPhase.geschafft);
      expect(s.sterne, GameState.sterneFuerFehler(4), reason: 'Sterne nach der Regel des Spielstands.');
      expect(s.kasse(), EinkaufswagenKassenErgebnis.geschlossen, reason: 'Danach keine Kasse mehr.');
      expect(s.legen(wunsch), EinkaufswagenErgebnis.geschlossen, reason: 'Danach nichts mehr legen.');
      expect(s.zuruecklegen(erste), EinkaufswagenErgebnis.geschlossen, reason: 'Danach nichts zurücklegen.');
    });

    test('Ohne Fehler: drei Sterne', () {
      for (final alter in [7, 9, 10]) {
        final s = eingekauft(spiel(alter));
        expect(s.allesNoetigeDrin, isTrue);
        expect(s.ueberBudget, isFalse);
        expect(s.kasse(), EinkaufswagenKassenErgebnis.geschafft);
        expect(s.sterne, 3);
        expect(s.korb, hasLength(werte(alter).benoetigt));
      }
    });

    test('Ein Fehler (zwei Sterne) ist der häufigste Fall für ein Kind', () {
      final s = spiel(9);
      expect(s.legen(wuensche(s).first), EinkaufswagenErgebnis.rein);
      final wunsch = s.korb.first;
      expect(s.zuruecklegen(wunsch), EinkaufswagenErgebnis.raus);
      eingekauft(s);
      expect(s.fehler, 1);
      expect(s.kasse(), EinkaufswagenKassenErgebnis.geschafft);
      expect(s.sterne, 2);
    });

    test('„Nochmal“ startet nur aus der Feier einen neuen Einkauf', () {
      final s = spiel(7, starten: false);
      final regal0 = s.regal.map((w) => w.id).toList();
      s.nochmal();
      expect(s.phase, EinkaufswagenPhase.intro, reason: 'Im Intro passiert nichts.');
      expect(s.regal.map((w) => w.id).toList(), regal0);
      s.start();
      s.nochmal();
      expect(s.phase, EinkaufswagenPhase.spielen, reason: 'Im Spiel passiert nichts.');
      expect(s.regal.map((w) => w.id).toList(), regal0);
      final wunsch = wuensche(s).first;
      s.legen(wunsch);
      eingekauft(s);
      expect(s.fehler, 1);
      expect(s.kasse(), EinkaufswagenKassenErgebnis.zuTeuer);
      s.zuruecklegen(wunsch);
      expect(s.kasse(), EinkaufswagenKassenErgebnis.geschafft);
      s.nochmal();
      expect(s.phase, EinkaufswagenPhase.spielen, reason: 'Nach der Feier: gleich im Spiel.');
      expect(s.fehler, 0, reason: 'Fehler zurückgesetzt.');
      expect(s.sterne, 0, reason: 'Sterne zurückgesetzt.');
      expect(s.korb, isEmpty, reason: 'Wagen leer.');
      expect(s.regal, hasLength(4), reason: 'Neues Regal.');
      expect(s.zettel, hasLength(3));
      expect(s.summeCent, 0);
      for (final x in s.zettel) {
        expect(s.regal, contains(x), reason: 'Auch das neue Regal ist stimmig.');
      }
    });

    test('Die Werte werden geprüft', () {
      expect(
        () => EinkaufswagenZustand(
          werte: const EinkaufswagenWerte(budgetCent: 2000, artikel: 9, benoetigt: 9),
          random: Random(1),
        ),
        throwsA(isA<AssertionError>()),
        reason: 'Mehr Zettel-Artikel als Lebensmittel.',
      );
      expect(
        () => EinkaufswagenZustand(
          werte: const EinkaufswagenWerte(budgetCent: 2000, artikel: 6, benoetigt: 6),
          random: Random(1),
        ),
        throwsA(isA<AssertionError>()),
        reason: 'Ohne Wunsch kein Auswählen.',
      );
      expect(
        () => EinkaufswagenZustand(
          werte: const EinkaufswagenWerte(budgetCent: 300, artikel: 4, benoetigt: 3),
          random: Random(1),
        ),
        throwsA(isA<AssertionError>()),
        reason: 'Budget ohne Spielraum für den Zettel.',
      );
    });
  });

  group('Einkaufswagen: Ort und Kacheln des Brauchwas', () {
    test('Der Ort hat die ID des Welt-Katalogs und ist offen', () {
      const ort = EinkaufswagenOrt();
      expect(ort.id, EinkaufswagenOrt.idWert);
      expect(ort.id, 'einkaufswagen');
      expect(WeltKatalog.orte(WeltId.brauchwas), contains(ort.id));
      expect(ort.name, 'Einkaufswagen');
      expect(ort.unterzeile, isNotEmpty, reason: 'Die Kachel hat eine Unterzeile.');
      expect(ort.nochZu, isFalse, reason: 'Das Spiel ist spielbar.');
      expect(File(EinkaufswagenOrt.wagenBild).existsSync(), isTrue);
    });

    test('Die drei Orte des Brauchwas stehen in Katalog-Reihenfolge; nur Kosmo hat Hunger ist noch zu',
        () {
      expect(brauchwasOrte.map((o) => o.id).toList(),
          WeltKatalog.orte(WeltId.brauchwas));
      expect(brauchwasOrte.where((o) => o.nochZu).map((o) => o.id), ['kosmoHunger']);
    });

    testWidgets('Die Kachel trägt ein Bild – ohne Lesen erkennbar', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(width: 300, height: 200, child: const EinkaufswagenOrt().pictogram),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsOneWidget, reason: 'Piktogramm mit Bild.');
      expect(find.byKey(const Key('einkaufswagen_piktogramm')), findsOneWidget);
    });
  });
}
