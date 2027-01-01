import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/fortschritt/freischaltung_regeln.dart';
import 'package:muenzrakete/core/rakete/raketen_regeln.dart';
import 'package:muenzrakete/core/registry/place_registry.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/spiele/kosmo_hunger_logik.dart';
import 'package:muenzrakete/core/spiele/tabelle_stufe.dart';
import 'package:muenzrakete/core/spiele/welt3_schwierigkeit.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/ort_fortschritt.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/ui/screens/places/brauchwas/brauchwas_orte.dart';
import 'package:muenzrakete/ui/screens/places/brauchwas/kosmo_hunger_screen.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';

/// Kosmo hat Hunger auf Brauchwas (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP6 – Akzeptanzkriterien 1, 2 und 4; Entwurf Abschnitt 7):
/// Die Werte je Altersstufe entsprechen Tabelle 1 (Spalten 1–3 auf 6–7 / 8–9 /
/// 10 Jahre: 3 / 4 / 4 Runden, 2 / 2 / 3 Snacks), und die Logik folgt den
/// Regeln: Ein gesunder Teller macht Kosmo froh, eine Süßigkeit erst froh,
/// dann Zahnweh (Fehlversuch); „Weiter“ trägt in die nächste Runde, nach der
/// letzten ist der Ort geschafft (Sterne nach Fehlversuchen), „Nochmal“ legt
/// ein neues Spiel auf. Der dritte Ort des Brauchwas schaltet den
/// Schnäppchen-Stern frei (Sterne, Fortschrittsring, Raketenteil, Feier).
void main() {
  /// Das Alter steht für seine Altersstufe (wie `welt1_schwierigkeit_test`).
  KosmoHungerWerte werte(int alter) =>
      KosmoHungerRegeln.fuer(schwierigkeitsProfil(alter).stufe);

  /// Ein Spiel mit festem Seed und den Werten von [alter], schon gestartet.
  KosmoHungerZustand spiel(int alter, {int seed = 1, bool starten = true}) {
    final s = KosmoHungerZustand(werte: werte(alter), random: Random(seed));
    if (starten) s.start();
    return s;
  }

  /// Der gesunde Teller der laufenden Runde von [s].
  Snack gesund(KosmoHungerZustand s) => s.teller.firstWhere((x) => x.gesund);

  /// Ein süßer Teller der laufenden Runde von [s].
  Snack suess(KosmoHungerZustand s) => s.teller.firstWhere((x) => !x.gesund);

  /// Spielt die laufende Runde mit [snack] zu Ende (wahl, Folge, weiter) und
  /// liefert das Ergebnis von `weiter`.
  KosmoHungerWeiterErgebnis runde(KosmoHungerZustand s, Snack snack) {
    expect(s.waehlen(snack), isNot(KosmoHungerErgebnis.geschlossen));
    if (!snack.gesund) s.folgeTeil2();
    return s.weiter();
  }

  group('Kosmo hat Hunger: Werte je Altersstufe (Tabelle 1)', () {
    test('6–7 Jahre: 3 Runden, 2 Snacks (1 gesund, 1 süß)', () {
      final w = werte(6);
      expect(w, werte(7), reason: 'Alter 6 und 7 sind dieselbe Stufe.');
      expect(w.runden, 3, reason: 'Tabelle 1, Stufe 1: 3 Runden.');
      expect(w.snacks, 2, reason: 'Tabelle 1, Stufe 1: 2 Snacks.');
      expect(w.gesund, 1);
      expect(w.suess, 1);
    });

    test('8–9 Jahre: 4 Runden, 2 Snacks', () {
      final w = werte(8);
      expect(w, werte(9), reason: 'Alter 8 und 9 sind dieselbe Stufe.');
      expect(w.runden, 4, reason: 'Tabelle 1, Stufe 2: 4 Runden.');
      expect(w.snacks, 2, reason: 'Tabelle 1, Stufe 2: 2 Snacks.');
    });

    test('10 Jahre: 4 Runden, 3 Snacks (2 gesund, 1 süß)', () {
      final w = werte(10);
      expect(w.runden, 4, reason: 'Tabelle 1, Stufe 3: 4 Runden.');
      expect(w.snacks, 3, reason: 'Tabelle 1, Stufe 3: 3 Snacks.');
      expect(w.gesund, 2);
      expect(w.suess, 1);
    });

    test('Die Spalte der Tabelle 1 folgt der Altersstufe (1, 2, 3)', () {
      expect(tabellenStufe(Altersstufe.jahr6bis7), 1);
      expect(tabellenStufe(Altersstufe.jahr8bis9), 2);
      expect(tabellenStufe(Altersstufe.jahr10), 3);
    });

    test('Runden und Auswahl wachsen mit der Stufe, die Regel bleibt', () {
      final stufen = Altersstufe.values.map(KosmoHungerRegeln.fuer).toList();
      for (var i = 1; i < stufen.length; i++) {
        expect(
          stufen[i].runden,
          greaterThanOrEqualTo(stufen[i - 1].runden),
          reason: 'Mehr Runden je Stufe.',
        );
        expect(
          stufen[i].snacks,
          greaterThanOrEqualTo(stufen[i - 1].snacks),
          reason: 'Mehr Auswahl je Stufe.',
        );
        expect(
          stufen[i].suess,
          1,
          reason: 'In jeder Stufe genau eine Süßigkeit.',
        );
        expect(
          stufen[i].gesund,
          greaterThanOrEqualTo(1),
          reason: 'In jeder Stufe mindestens ein gesunder Teller.',
        );
      }
      expect(stufen.map((w) => w.toString()), [
        'KosmoHungerWerte(3 Runden, 2 Teller, 1 gesund)',
        'KosmoHungerWerte(4 Runden, 2 Teller, 1 gesund)',
        'KosmoHungerWerte(4 Runden, 3 Teller, 2 gesund)',
      ], reason: 'toString nennt die Werte.');
    });
  });

  group('Kosmo hat Hunger: Vorrat und Kosmo', () {
    test('Jeder Snack hat eine eigene ID, ein eigenes Bild und eine Regel', () {
      final ids = KosmoHungerVorrat.alle.map((s) => s.id).toSet();
      final bilder = KosmoHungerVorrat.alle.map((s) => s.asset).toSet();
      expect(
        ids,
        hasLength(KosmoHungerVorrat.alle.length),
        reason: 'Eindeutige IDs.',
      );
      expect(
        bilder,
        hasLength(KosmoHungerVorrat.alle.length),
        reason: 'Eindeutige Bilder.',
      );
      for (final s in KosmoHungerVorrat.alle) {
        expect(
          File(s.asset).existsSync(),
          isTrue,
          reason: 'Bild fehlt: ${s.asset}',
        );
        expect(
          KosmoHungerVorrat.finde(s.id),
          s,
          reason: 'finde findet ${s.id}.',
        );
        expect(KosmoHungerVorrat.istGesund(s.id), s.gesund);
      }
      expect(KosmoHungerVorrat.finde('gibt-es-nicht'), isNull);
      expect(KosmoHungerVorrat.istGesund('gibt-es-nicht'), isFalse);
      expect(
        KosmoHungerVorrat.gesunde.map((s) => s.id),
        containsAll(['brot', 'apfel']),
        reason: 'Brot und Apfel tun Kosmo gut.',
      );
      expect(
        KosmoHungerVorrat.suesses.map((s) => s.id),
        containsAll(['bonbon', 'schokolade']),
        reason: 'Bonbon und Schokolade bringen Zahnweh.',
      );
      expect(
        KosmoHungerVorrat.gesunde
            .map((s) => s.id)
            .toSet()
            .intersection(KosmoHungerVorrat.suesses.map((s) => s.id).toSet()),
        isEmpty,
        reason: 'Kein Snack ist zugleich gesund und süß.',
      );
    });

    test('Kosmo erklärt das Spiel kurz und ohne Vorwurf', () {
      final saetze = [
        KosmoTexte.kosmoHungerAnleitung,
        KosmoTexte.kosmoHungerGesund('Brot'),
        KosmoTexte.kosmoHungerGesund('Apfel'),
        KosmoTexte.kosmoHungerSuess,
        KosmoTexte.kosmoHungerZahnweh,
        KosmoTexte.kosmoHungerNaechsteRunde,
        KosmoTexte.kosmoHungerFertig,
        KosmoTexte.kosmoHungerFertigZahnweh,
      ];
      for (final satz in saetze) {
        expect(
          satz,
          matches(RegExp(r'[!?.]$')),
          reason: 'Ganzer Satz: „$satz“.',
        );
        expect(
          satz.length,
          lessThanOrEqualTo(84),
          reason: 'Kurz genug für vier Zeilen der Seitenpalte: „$satz“.',
        );
        expect(
          satz.toLowerCase(),
          isNot(contains('fehler')),
          reason: 'Kein Vorwurf: „$satz“.',
        );
        expect(
          satz.toLowerCase(),
          isNot(contains('falsch')),
          reason: 'Kein Vorwurf: „$satz“.',
        );
      }
      expect(
        KosmoTexte.kosmoHungerAnleitung,
        startsWith('Kosmo hat Hunger!'),
        reason: 'Vorlage des Konzept-Entwurfs.',
      );
      expect(
        KosmoTexte.kosmoHungerAnleitung.toLowerCase(),
        contains('tipp'),
        reason: 'Die Regel ohne Lesen: tippen.',
      );
      expect(KosmoTexte.kosmoHungerGesund('Brot'), contains('Brot'));
      expect(KosmoTexte.kosmoHungerZahnweh.toLowerCase(), contains('zahnweh'));
      expect(
        KosmoTexte.kosmoHungerSuess.toLowerCase(),
        isNot(contains('zahnweh')),
        reason: 'Erst das Lachen – die Zahnweh kommen im zweiten Teil.',
      );
    });
  });

  group('Kosmo hat Hunger: Logik', () {
    for (final alter in [7, 9, 10]) {
      final w = werte(alter);
      test(
        '$alter Jahre: Je Runde ${w.snacks} Teller, ${w.gesund} gesund und ${w.suess} süß, keine Doppelten – alles per Seed bestimmt',
        () {
          for (var seed = 0; seed < 40; seed++) {
            final s = spiel(alter, seed: seed, starten: false);
            expect(
              s.phase,
              KosmoHungerPhase.intro,
              reason: 'Seed $seed: Start im Intro.',
            );
            expect(s.runde, 1);
            expect(s.runden, w.runden, reason: 'Seed $seed: Rundenzahl.');
            expect(
              s.teller,
              hasLength(w.snacks),
              reason: 'Seed $seed: Teller je Runde.',
            );
            expect(
              s.teller.map((x) => x.id).toSet(),
              hasLength(w.snacks),
              reason: 'Seed $seed: kein Teller doppelt.',
            );
            expect(
              s.teller.where((x) => x.gesund),
              hasLength(w.gesund),
              reason: 'Seed $seed: gesunde Teller.',
            );
            expect(
              s.teller.where((x) => !x.gesund),
              hasLength(w.suess),
              reason: 'Seed $seed: Süßigkeiten.',
            );
            expect(
              s.stimmung,
              KosmoStimmung.hunger,
              reason: 'Seed $seed: Kosmo hat Hunger.',
            );
            expect(s.gewaehlt, isNull);
            expect(s.stimmungen, isEmpty);
            expect(s.fehler, 0);
            expect(s.sterne, 0);
          }
        },
      );
    }

    test('Gleicher Seed – dieselben Teller in derselben Reihenfolge', () {
      for (var seed = 0; seed < 10; seed++) {
        final a = spiel(10, seed: seed), b = spiel(10, seed: seed);
        expect(
          a.teller.map((s) => s.id).toList(),
          b.teller.map((s) => s.id).toList(),
        );
      }
    });

    test('Über viele Seeds kommen alle gesunden und alle süßen Snacks vor', () {
      final gesehen = <String>{};
      for (var seed = 0; seed < 300; seed++) {
        final s = spiel(7, seed: seed);
        gesehen.addAll(s.teller.map((x) => x.id));
      }
      expect(gesehen, {
        for (final s in KosmoHungerVorrat.alle) s.id,
      }, reason: 'Jeder Snack kommt auf einen Teller.');
    });

    test('Vor dem Start lässt sich nichts wählen; dann schon', () {
      final s = spiel(7, starten: false);
      final snack = s.teller.first;
      expect(
        s.waehlen(snack),
        KosmoHungerErgebnis.geschlossen,
        reason: 'Intro: zu.',
      );
      expect(s.weiter(), KosmoHungerWeiterErgebnis.geschlossen);
      s.folgeTeil2();
      expect(s.stimmung, KosmoStimmung.hunger, reason: 'Intro: keine Folge.');
      s.start();
      expect(s.phase, KosmoHungerPhase.spielen);
      expect(
        s.waehlen(snack),
        isNot(KosmoHungerErgebnis.geschlossen),
        reason: 'Nach „Los!“: wählen.',
      );
      s.start();
      expect(
        s.phase,
        KosmoHungerPhase.spielen,
        reason: 'Erneutes Starten ändert nichts.',
      );
    });

    test('Ein gesunder Teller: Kosmo froh, Herz in der Reihe, kein Fehlversuch; „Weiter“ bringt die nächste Runde', () {
      final s = spiel(7);
      final brot = gesund(s);
      expect(s.waehlen(brot), KosmoHungerErgebnis.gesund);
      expect(s.gewaehlt, brot);
      expect(s.stimmung, KosmoStimmung.froh);
      expect(s.folgeSchritt, 0, reason: 'Kein zweiter Teil nötig.');
      expect(s.folgeLaueft, isFalse, reason: 'Sofort weiter möglich.');
      expect(s.stimmungen, [KosmoStimmung.froh]);
      expect(s.fehler, 0);
      expect(s.weiter(), KosmoHungerWeiterErgebnis.naechsteRunde);
      expect(s.runde, 2);
      expect(
        s.stimmung,
        KosmoStimmung.hunger,
        reason: 'Kosmo hat wieder Hunger.',
      );
      expect(s.gewaehlt, isNull);
      expect(s.teller, hasLength(2));
      expect(s.stimmungen, [KosmoStimmung.froh], reason: 'Die Reihe bleibt.');
    });

    test('Eine Süßigkeit: erst froh (Teil 1, kein Weiter), dann Zahnweh (Teil 2) – ein Fehlversuch', () {
      final s = spiel(7);
      final bonbon = suess(s);
      expect(s.waehlen(bonbon), KosmoHungerErgebnis.suess);
      expect(s.stimmung, KosmoStimmung.froh, reason: 'Kosmo lacht erst.');
      expect(s.folgeSchritt, 1);
      expect(s.folgeLaueft, isTrue, reason: 'Die Folge läuft.');
      expect(
        s.weiter(),
        KosmoHungerWeiterErgebnis.geschlossen,
        reason: 'Während Kosmo lacht, gibt es kein Weiter.',
      );
      expect(
        s.waehlen(gesund(s)),
        KosmoHungerErgebnis.geschlossen,
        reason: 'Nur eine Wahl je Runde.',
      );
      expect(s.fehler, 1, reason: 'Die Süßigkeit zählt.');
      s.folgeTeil2();
      expect(s.folgeSchritt, 2);
      expect(s.stimmung, KosmoStimmung.zahnweh);
      expect(s.folgeLaueft, isFalse);
      s.folgeTeil2();
      expect(s.folgeSchritt, 2, reason: 'Ein dritter Teil gibt es nicht.');
      expect(s.stimmungen, [KosmoStimmung.zahnweh]);
      expect(s.weiter(), KosmoHungerWeiterErgebnis.naechsteRunde);
    });

    test('Nach der letzten Runde ist der Ort geschafft – Sterne nach den Fehlversuchen', () {
      // Ohne Süßigkeit: 3 Sterne.
      var s = spiel(7);
      for (var r = 1; r < 3; r++) {
        expect(
          runde(s, gesund(s)),
          KosmoHungerWeiterErgebnis.naechsteRunde,
          reason: 'Runde $r: weiter.',
        );
      }
      expect(s.letzteRunde, isTrue);
      expect(runde(s, gesund(s)), KosmoHungerWeiterErgebnis.geschafft);
      expect(s.phase, KosmoHungerPhase.geschafft);
      expect(s.fehler, 0);
      expect(s.sterne, 3);
      expect(s.endStimmung, KosmoStimmung.froh);
      expect(
        s.weiter(),
        KosmoHungerWeiterErgebnis.geschlossen,
        reason: 'Nach dem Ende kein Weiter.',
      );
      expect(s.waehlen(s.teller.first), KosmoHungerErgebnis.geschlossen);

      // Eine Süßigkeit: 2 Sterne; mehr Zahnweh als Froh: Ende mit Zahnweh.
      s = spiel(7);
      runde(s, suess(s));
      runde(s, gesund(s));
      expect(runde(s, gesund(s)), KosmoHungerWeiterErgebnis.geschafft);
      expect(s.fehler, 1);
      expect(s.sterne, 2);
      expect(
        s.endStimmung,
        KosmoStimmung.froh,
        reason: 'Zwei froh, eine Zahnweh.',
      );
      expect(s.stimmungen, [
        KosmoStimmung.zahnweh,
        KosmoStimmung.froh,
        KosmoStimmung.froh,
      ]);

      // Alles Süß: 1 Stern, Ende mit Zahnweh.
      s = spiel(7);
      for (var r = 0; r < 3; r++) {
        runde(s, suess(s));
      }
      expect(s.phase, KosmoHungerPhase.geschafft);
      expect(s.fehler, 3);
      expect(s.sterne, 1);
      expect(s.zahnwehRunden, 3);
      expect(s.frohRunden, 0);
      expect(s.endStimmung, KosmoStimmung.zahnweh);
    });

    test('Mit 10 Jahren: vier Runden, je drei Teller (zwei gesund)', () {
      final s = spiel(10);
      expect(s.runden, 4);
      for (var r = 0; r < 4; r++) {
        expect(s.teller, hasLength(3));
        expect(s.teller.where((x) => x.gesund), hasLength(2));
        final ergebnis = runde(s, r < 2 ? suess(s) : gesund(s));
        if (r < 3) {
          expect(ergebnis, KosmoHungerWeiterErgebnis.naechsteRunde);
        } else {
          expect(ergebnis, KosmoHungerWeiterErgebnis.geschafft);
        }
      }
      expect(s.sterne, 2, reason: 'Zwei Süßigkeiten → zwei Sterne.');
      expect(
        s.endStimmung,
        KosmoStimmung.froh,
        reason: 'Gleichstand 2:2 – Kosmo sieht nach dem letzten (guten) Teller aus.',
      );
    });

    test('„Nochmal“ legt ein neues Spiel an – nur aus der Feier', () {
      var s = spiel(7, starten: false);
      s.nochmal();
      expect(
        s.phase,
        KosmoHungerPhase.intro,
        reason: 'Im Intro ändert Nochmal nichts.',
      );
      s.start();
      s.nochmal();
      expect(
        s.phase,
        KosmoHungerPhase.spielen,
        reason: 'Im Spiel ändert Nochmal nichts.',
      );
      for (var r = 0; r < 3; r++) {
        runde(s, suess(s));
      }
      expect(s.phase, KosmoHungerPhase.geschafft);
      s.nochmal();
      expect(s.phase, KosmoHungerPhase.spielen, reason: 'Gleich im Spiel.');
      expect(s.runde, 1);
      expect(s.stimmungen, isEmpty);
      expect(s.fehler, 0);
      expect(s.sterne, 0);
      expect(s.stimmung, KosmoStimmung.hunger);
      expect(s.teller, hasLength(2));
      expect(
        s.endStimmung,
        KosmoStimmung.hunger,
        reason: 'Vor dem Ende die aktuelle Stimmung.',
      );
      expect(
        runde(s, gesund(s)),
        KosmoHungerWeiterErgebnis.naechsteRunde,
        reason: 'Das neue Spiel läuft.',
      );
    });

    test('Die Werte werden geprüft', () {
      expect(
        () => KosmoHungerZustand(
          werte: const KosmoHungerWerte(runden: 0, snacks: 2, gesund: 1),
          random: Random(1),
        ),
        throwsA(isA<AssertionError>()),
        reason: 'Ohne Runden kein Spiel.',
      );
      expect(
        () => KosmoHungerZustand(
          werte: const KosmoHungerWerte(runden: 3, snacks: 2, gesund: 2),
          random: Random(1),
        ),
        throwsA(isA<AssertionError>()),
        reason: 'Ohne Süßigkeit keine Entscheidung.',
      );
      expect(
        () => KosmoHungerZustand(
          werte: const KosmoHungerWerte(runden: 3, snacks: 3, gesund: 3),
          random: Random(1),
        ),
        throwsA(isA<AssertionError>()),
        reason: 'Mehr gesunde Teller als der Vorrat hat.',
      );
    });
  });

  group('Kosmo hat Hunger: Ort und Kacheln des Brauchwas', () {
    test('Der Ort hat die ID des Welt-Katalogs und ist offen', () {
      const ort = KosmoHungerOrt();
      expect(ort.id, KosmoHungerOrt.idWert);
      expect(ort.id, 'kosmoHunger');
      expect(WeltKatalog.orte(WeltId.brauchwas), contains(ort.id));
      expect(ort.name, 'Kosmo hat Hunger');
      expect(
        ort.unterzeile,
        isNotEmpty,
        reason: 'Die Kachel hat eine Unterzeile.',
      );
      expect(ort.unterzeile, contains('Brot'));
      expect(ort.nochZu, isFalse, reason: 'Das Spiel ist spielbar.');
      for (final bild in [
        KosmoHungerOrt.kosmoHungerBild,
        KosmoHungerOrt.kosmoSattBild,
        KosmoHungerOrt.kosmoZahnwehBild,
        KosmoHungerOrt.tellerBild,
        KosmoHungerOrt.zahnwehSymbol,
        KosmoHungerOrt.herzSymbol,
      ]) {
        expect(File(bild).existsSync(), isTrue, reason: 'Bild fehlt: $bild');
      }
      expect(KosmoHungerScreen.belohnungXp, 30);
      expect(KosmoHungerScreen.belohnungCent, 20);
    });

    test('Die drei Orte des Brauchwas stehen in Katalog-Reihenfolge und sind alle offen', () {
      expect(
        brauchwasOrte.map((o) => o.id).toList(),
        WeltKatalog.orte(WeltId.brauchwas),
      );
      expect(
        brauchwasOrte.where((o) => o.nochZu),
        isEmpty,
        reason: 'Seit AP6 ist kein Ort des Brauchwas mehr „noch zu“.',
      );
      expect(
        placeRegistry.finde('kosmoHunger'),
        isA<KosmoHungerOrt>(),
        reason: 'Der Router öffnet den Ort unter seiner ID.',
      );
    });

    testWidgets('Die Kachel trägt Bilder – ohne Lesen erkennbar', (
      tester,
    ) async {
      const ort = KosmoHungerOrt();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(width: 300, height: 200, child: ort.pictogram),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final pfade = <String>{
        for (final element in find.byType(Image).evaluate())
          ((element.widget as Image).image as AssetImage).assetName,
      };
      expect(
        pfade,
        contains(KosmoHungerOrt.kosmoHungerBild),
        reason: 'Kosmo mit knurrendem Bauch auf der Kachel.',
      );
      expect(
        pfade,
        contains('assets/images/brot.png'),
        reason: 'Ein Brot als Snack auf der Kachel.',
      );
    });
  });

  group('Kosmo hat Hunger: Abschluss des Brauchwas (AK4)', () {
    test('Sind alle drei Orte des Brauchwas mindestens einmal geschafft (Rucksack und Einkaufswagen schon, jetzt Kosmo hat Hunger), zählt das für Sterne, Fortschrittsring, Raketenteil und Feier, und der Schnäppchen-Stern wird freigeschaltet', () {
      final stand = GameState(
        persistenz: InMemoryPersistence(),
        fortschritt: {
          for (final welt in [WeltId.welt1, WeltId.wunschmond])
            welt: {
              for (final ort in WeltKatalog.orte(welt))
                ort: const OrtFortschritt(geschafft: true, sterne: 3),
            },
          WeltId.brauchwas: {
            for (final ort in const ['rucksack', 'einkaufswagen'])
              ort: const OrtFortschritt(geschafft: true, sterne: 3),
          },
        },
      );
      const wo = 'Abschluss des Brauchwas';
      expect(
        FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.brauchwas),
        isTrue,
        reason: '$wo: Der Brauchwas ist frei.',
      );
      expect(
        FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.schnaepchenStern),
        isFalse,
        reason: '$wo: Vorher ist der Schnäppchen-Stern noch gesperrt.',
      );
      expect(
        FreischaltungsRegeln.geschaffteOrte(stand, WeltId.brauchwas),
        2,
        reason: '$wo: Der Fortschrittsring steht auf 2 von 3.',
      );
      expect(
        RaketenRegeln.teile(stand),
        isNot(contains(RaketenRegeln.teilFuer(WeltId.brauchwas))),
        reason: '$wo: Vorher fehlt das Raketenteil des Brauchwas.',
      );
      final sterneDavor = stand.sterne;
      final geldDavor = stand.taschengeldCent;
      final xpDavor = stand.xp;

      // Das Spiel meldet seinen Ort über die Belohnung – wie der Screen.
      final s = spiel(7);
      for (var r = 0; r < 3; r++) {
        runde(s, r == 0 ? suess(s) : gesund(s));
      }
      expect(s.phase, KosmoHungerPhase.geschafft);
      return stand
          .gibBelohnung(
            xpGewinn: KosmoHungerScreen.belohnungXp,
            centGewinn: KosmoHungerScreen.belohnungCent,
            sterneGewinn: s.sterne,
            welt: WeltId.brauchwas,
            ort: KosmoHungerOrt.idWert,
          )
          .then((_) {
            expect(
              stand.ortFortschritt(WeltId.brauchwas, 'kosmoHunger').geschafft,
              isTrue,
              reason: '$wo: Der Ort ist geschafft.',
            );
            expect(
              stand.ortFortschritt(WeltId.brauchwas, 'kosmoHunger').sterne,
              2,
            );
            expect(
              stand.sterne,
              sterneDavor + 2,
              reason: '$wo: Die Sterne des Orts zählen.',
            );
            expect(
              stand.taschengeldCent,
              geldDavor + KosmoHungerScreen.belohnungCent,
            );
            expect(stand.xp, xpDavor + KosmoHungerScreen.belohnungXp);
            expect(
              FreischaltungsRegeln.geschaffteOrte(stand, WeltId.brauchwas),
              3,
              reason: '$wo: Der Fortschrittsring ist voll.',
            );
            expect(
              FreischaltungsRegeln.weltAbgeschlossen(stand, WeltId.brauchwas),
              isTrue,
            );
            expect(
              stand.weltenUngefeiert,
              contains(WeltId.brauchwas),
              reason: '$wo: Die Feier des Brauchwas ist vorgemerkt.',
            );
            expect(
              RaketenRegeln.teile(stand),
              contains(RaketenRegeln.teilFuer(WeltId.brauchwas)),
              reason: '$wo: Das Raketenteil des Brauchwas gehört zur Rakete.',
            );
            expect(
              FreischaltungsRegeln.istFreigeschaltet(
                stand,
                WeltId.schnaepchenStern,
              ),
              isTrue,
              reason: '$wo: Der Schnäppchen-Stern ist freigeschaltet.',
            );
            expect(
              FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.fleissStern),
              isFalse,
              reason: '$wo: Der Fleißstern dahinter bleibt gesperrt.',
            );
          });
    });

    test('Ein bestehender Spielstand bleibt erhalten: Der Brauchwas-Fortschritt vor AP6 bleibt, der Ort ist offen', () {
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
      expect(
        stand.ortFortschritt(WeltId.brauchwas, 'rucksack').sterne,
        1,
        reason: 'Der alte Eintrag bleibt.',
      );
      expect(
        stand.ortFortschritt(WeltId.brauchwas, 'kosmoHunger').geschafft,
        isFalse,
        reason:
            'Der neue Ort ist noch offen – nicht geschafft, nicht verloren.',
      );
      expect(
        FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.schnaepchenStern),
        isFalse,
      );
    });
  });
}
