import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/registry/place_registry.dart';
import 'package:muenzrakete/core/spiele/limonadenstand_logik.dart';
import 'package:muenzrakete/core/spiele/tabelle_stufe.dart';
import 'package:muenzrakete/core/spiele/welt5_schwierigkeit.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/ui/screens/places/fleissstern/fleissstern_orte.dart';

/// Limonadenstand auf dem Fleißstern (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP12 „Limonadenstand“): Die Werte je Altersstufe folgen
/// Tabelle 1 (Spalten 1–3, denn die App hat drei Altersstufen), die Logik
/// führt durch eine Runde – Krüge kaufen, Preis festlegen, Kunden bedienen,
/// Gewinn, Gleichstand oder Verlust, „Nochmal“ mit derselben Schlange –,
/// und der Ort ist in der Registry offen.
void main() {
  group('Limonadenstand: Werte je Altersstufe (Tabelle 1, Zeile „Limonadenstand“)', () {
    /// Tabelle 1 nennt vier Stufen; die App hat drei Altersstufen. Spalte 1
    /// = 6–7 Jahre, 2 = 8–9 Jahre, 3 = 10 Jahre (`tabellenStufe`).
    const tabelle = <int, ({int start, int krug, int preisMin, int preisMax, int kunden})>{
      1: (start: 500, krug: 100, preisMin: 100, preisMax: 200, kunden: 4),
      2: (start: 800, krug: 200, preisMin: 100, preisMax: 300, kunden: 5),
      3: (start: 1000, krug: 200, preisMin: 50, preisMax: 300, kunden: 6),
    };

    for (final stufe in Altersstufe.values) {
      final spalte = tabellenStufe(stufe);
      final erwartet = tabelle[spalte]!;

      test('$stufe (Tabelle 1, Spalte $spalte): ${erwartet.start ~/ 100} € Start, Krug ${erwartet.krug ~/ 100} €, '
          'Becher ${erwartet.preisMin}–${erwartet.preisMax} Cent, ${erwartet.kunden} Kunden', () {
        final werte = LimonadenRegeln.fuer(stufe);
        expect(werte.startCent, erwartet.start, reason: 'Startkapital nach Tabelle 1.');
        expect(werte.krugCent, erwartet.krug, reason: 'Krugpreis nach Tabelle 1.');
        expect(werte.preisMinCent, erwartet.preisMin, reason: 'Niedrigster Becherpreis nach Tabelle 1.');
        expect(werte.preisMaxCent, erwartet.preisMax, reason: 'Höchster Becherpreis nach Tabelle 1.');
        expect(werte.kunden, erwartet.kunden, reason: 'Zahl der Kunden nach Tabelle 1.');
        expect(werte.zahlungsbereitschaftCent.first, erwartet.preisMin);
        expect(werte.zahlungsbereitschaftCent.last, erwartet.preisMax);
      });
    }

    test('mehr Stufe heißt mehr Startkapital, mehr Kunden und eine weitere Preisspanne', () {
      final werte = [for (final s in Altersstufe.values) LimonadenRegeln.fuer(s)];
      for (var i = 1; i < werte.length; i++) {
        expect(werte[i].startCent, greaterThan(werte[i - 1].startCent), reason: 'Mehr Startkapital mit jeder Stufe.');
        expect(werte[i].kunden, greaterThan(werte[i - 1].kunden), reason: 'Mehr Kunden mit jeder Stufe.');
        expect(werte[i].preise.length, greaterThan(werte[i - 1].preise.length), reason: 'Mehr Preisstufen mit jeder Stufe.');
      }
    });

    test('bis Stufe 2 ganze Euro und 1-€-Schritte, ab Stufe 3 50-ct-Schritte', () {
      for (final stufe in [Altersstufe.jahr6bis7, Altersstufe.jahr8bis9]) {
        final werte = LimonadenRegeln.fuer(stufe);
        expect(werte.preisSchrittCent, 100);
        expect(LimonadenRegeln.fuer(stufe).preise,
            [for (var c = werte.preisMinCent; c <= werte.preisMaxCent; c += 100) c]);
        for (final cent in [...werte.zahlungsbereitschaftCent, werte.startCent, werte.krugCent]) {
          expect(cent % 100, 0, reason: 'Ganze Euro (Tabelle 1: gezählt, nicht gerechnet).');
        }
      }
      final stufe3 = LimonadenRegeln.fuer(Altersstufe.jahr10);
      expect(stufe3.preisSchrittCent, 50);
      expect(stufe3.preise, [50, 100, 150, 200, 250, 300]);
      expect(stufe3.zahlungsbereitschaftCent, [50, 100, 150, 200, 250, 300]);
    });

    test('ein Krug füllt vier Becher; die Krüge passen zum Startkapital', () {
      for (final stufe in Altersstufe.values) {
        final werte = LimonadenRegeln.fuer(stufe);
        expect(werte.becherJeKrug, 4);
        expect(werte.maxKruege * werte.krugCent, lessThanOrEqualTo(werte.startCent));
        expect((werte.maxKruege + 1) * werte.krugCent, greaterThan(werte.startCent));
        expect(werte.becherFuer(2), 8);
      }
      expect(LimonadenRegeln.fuer(Altersstufe.jahr6bis7).maxKruege, 5);
      expect(LimonadenRegeln.fuer(Altersstufe.jahr8bis9).maxKruege, 4);
      expect(LimonadenRegeln.fuer(Altersstufe.jahr10).maxKruege, 5);
    });

    test('Sterne nach dem Ergebnis und Beträge in Worten', () {
      expect(LimonadenRegeln.sterneFuerGewinn(300), 3);
      expect(LimonadenRegeln.sterneFuerGewinn(0), 2);
      expect(LimonadenRegeln.sterneFuerGewinn(-100), 0);
      expect(LimonadenRegeln.geldWorte(200), '2 Euro');
      expect(LimonadenRegeln.geldWorte(150), '1 Euro 50 Cent');
      expect(LimonadenRegeln.geldWorte(50), '50 Cent');
      expect(LimonadenRegeln.geldWorte(100), '1 Euro');
    });

    test('Werte sind gleich, wenn alle Beträge gleich sind', () {
      const a = LimonadenWerte(
        startCent: 500,
        krugCent: 100,
        becherJeKrug: 4,
        preisMinCent: 100,
        preisMaxCent: 200,
        preisSchrittCent: 100,
        kunden: 4,
        zahlungsbereitschaftCent: [100, 200],
      );
      expect(LimonadenRegeln.fuer(Altersstufe.jahr6bis7), a);
      expect(a.hashCode, LimonadenRegeln.fuer(Altersstufe.jahr6bis7).hashCode);
      expect(a.toString(), contains('LimonadenWerte'));
    });
  });

  group('Limonadenstand: Logik', () {
    /// Ein Zufall mit fester Folge: die Geldbündel der Schlange folgen der
    /// Liste [folge] (Index in die Zahlungsbereitschaft der Stufe).
    LimonadenZustand runde(List<int> folge, {Altersstufe stufe = Altersstufe.jahr6bis7}) =>
        LimonadenZustand(werte: LimonadenRegeln.fuer(stufe), random: _FolgeRandom(folge));

    test('vor dem Start ist das Intro; nichts lässt sich ändern', () {
      final spiel = runde([0, 1, 0, 1]);
      expect(spiel.phase, LimonadenPhase.intro);
      expect(spiel.kruege, 1, reason: 'Ein Krug steht am Anfang – ohne Krug gibt es nichts zu verkaufen.');
      expect(spiel.becherGesamt, 4);
      expect(spiel.ausgabenCent, 100);
      expect(spiel.preisCent, 100, reason: 'Der Preis startet am unteren Ende der Spanne.');
      spiel.krugPlus();
      spiel.krugMinus();
      spiel.weiter();
      expect(spiel.kundeBedienen(), isNull);
      expect(spiel.kruege, 1);
      expect(spiel.phase, LimonadenPhase.intro);
      expect(spiel.kunden, hasLength(4));
      expect(spiel.kunden.map((k) => k.geldCent), [100, 200, 100, 200]);
      expect(spiel.kunden.map((k) => k.bild), [0, 1, 2, 3], reason: 'Benachbarte Kunden sind unterscheidbar.');
    });

    test('start: einkaufen; Krüge plus/minus in den Grenzen des Startkapitals', () {
      final spiel = runde([0, 1, 0, 1]);
      var meldungen = 0;
      spiel.addListener(() => meldungen++);
      spiel.start();
      expect(spiel.phase, LimonadenPhase.einkaufen);
      expect(spiel.amEinkaufen, isTrue);
      expect(meldungen, 1);
      spiel.start();
      expect(meldungen, 1, reason: 'Ein zweiter Start ändert nichts.');
      expect(spiel.kannKrugMinus, isFalse, reason: 'Ein Krug bleibt mindestens.');

      for (var i = 2; i <= 5; i++) {
        expect(spiel.kannKrugPlus, isTrue);
        spiel.krugPlus();
        expect(spiel.kruege, i);
        expect(spiel.ausgabenCent, i * 100);
        expect(spiel.becherGesamt, i * 4);
      }
      expect(spiel.kannKrugPlus, isFalse, reason: 'Fünf Krüge kosten das ganze Startkapital (5 €).');
      spiel.krugPlus();
      expect(spiel.kruege, 5);
      expect(meldungen, 5);

      spiel.krugMinus();
      expect(spiel.kruege, 4);
      expect(spiel.ausgabenCent, 400);
      expect(meldungen, 6);
      for (var i = 0; i < 10; i++) {
        spiel.krugMinus();
      }
      expect(spiel.kruege, 1, reason: 'Bei einem Krug ist Schluss.');
    });

    test('weiter: vom Einkauf zur Preiswahl, Preis in der Spanne, dann zum Verkauf', () {
      final spiel = runde([0, 1, 0, 1]);
      spiel.weiter();
      expect(spiel.phase, LimonadenPhase.intro, reason: 'Ohne Start geht es nicht weiter.');
      spiel.start();
      spiel.weiter();
      expect(spiel.phase, LimonadenPhase.preis);
      expect(spiel.amPreisFestlegen, isTrue);
      expect(spiel.kannKrugPlus, isFalse, reason: 'Nach dem Einkauf sind die Krüge fix.');
      expect(spiel.kannPreisMinus, isFalse, reason: 'Der Preis steht schon am Minimum.');
      expect(spiel.kannPreisPlus, isTrue);
      expect(spiel.zahlendeKunden, 4, reason: 'Bei 1 € können alle vier Kunden bezahlen.');
      spiel.preisPlus();
      expect(spiel.preisCent, 200);
      expect(spiel.kannPreisPlus, isFalse, reason: '2 € ist das Maximum der Stufe 1.');
      expect(spiel.zahlendeKunden, 2, reason: 'Bei 2 € nur die Kunden mit 2 €.');
      expect(spiel.kannBezahlen(spiel.kunden[0]), isFalse);
      expect(spiel.kannBezahlen(spiel.kunden[1]), isTrue);
      spiel.preisPlus();
      expect(spiel.preisCent, 200);
      spiel.preisMinus();
      expect(spiel.preisCent, 100);
      spiel.weiter();
      expect(spiel.phase, LimonadenPhase.verkaufen);
      expect(spiel.naechsterKunde, spiel.kunden[0]);
      spiel.weiter();
      expect(spiel.phase, LimonadenPhase.verkaufen, reason: 'Im Verkauf führt Weiter nirgendwohin.');
    });

    test('alle Kunden kaufen zum niedrigen Preis: Einnahmen 4 €, Ausgaben 1 €, Gewinn 3 €, geschafft', () {
      final spiel = runde([0, 1, 0, 1]);
      spiel.bis(LimonadenPhase.verkaufen);
      for (var i = 0; i < 4; i++) {
        expect(spiel.bedient, i);
        expect(spiel.naechsterKunde, spiel.kunden[i]);
        expect(spiel.ausgang(i), isNull);
        expect(spiel.kundeBedienen(), KundenAusgang.kauft);
        expect(spiel.ausgang(i), KundenAusgang.kauft);
        expect(spiel.einnahmenCent, (i + 1) * 100);
        expect(spiel.verkauft, i + 1);
        expect(spiel.becherUebrig, 3 - i);
        expect(spiel.letzterAusgang, KundenAusgang.kauft);
        if (i < 3) expect(spiel.phase, LimonadenPhase.verkaufen);
      }
      expect(spiel.phase, LimonadenPhase.geschafft);
      expect(spiel.naechsterKunde, isNull);
      expect(spiel.einnahmenCent, 400);
      expect(spiel.ausgabenCent, 100);
      expect(spiel.gewinnCent, 300);
      expect(spiel.verlust, isFalse);
      expect(spiel.sterne, 3);
      expect(spiel.kundeBedienen(), isNull, reason: 'Alle Kunden bedient.');
    });

    test('zu teuer: Kunden mit zu wenig Geld gehen ohne Kauf; der hohe Preis bringt weniger Einnahmen', () {
      final spiel = runde([0, 1, 0, 1]);
      spiel.bis(LimonadenPhase.preis);
      spiel.preisPlus(); // 2 €
      spiel.weiter();
      expect(spiel.kundeBedienen(), KundenAusgang.zuTeuer);
      expect(spiel.einnahmenCent, 0);
      expect(spiel.verkauft, 0);
      expect(spiel.letzterAusgang, KundenAusgang.zuTeuer);
      expect(spiel.kundeBedienen(), KundenAusgang.kauft);
      expect(spiel.einnahmenCent, 200);
      expect(spiel.kundeBedienen(), KundenAusgang.zuTeuer);
      expect(spiel.kundeBedienen(), KundenAusgang.kauft);
      expect(spiel.phase, LimonadenPhase.geschafft);
      expect(spiel.einnahmenCent, 400);
      expect(spiel.gewinnCent, 300);
      expect(spiel.ausgang(0), KundenAusgang.zuTeuer);
      expect(spiel.ausgang(1), KundenAusgang.kauft);
    });

    test('ausverkauft: sind die Krüge leer, gehen die übrigen Kunden ohne Becher', () {
      // Stufe 1 mit sechs Kunden und zwei Bechern je Krug: Nach zwei Käufen
      // ist der Krug leer.
      const werte = LimonadenWerte(
        startCent: 500,
        krugCent: 100,
        becherJeKrug: 2,
        preisMinCent: 100,
        preisMaxCent: 200,
        preisSchrittCent: 100,
        kunden: 6,
        zahlungsbereitschaftCent: [100, 200],
      );
      final spiel = LimonadenZustand(werte: werte, random: _FolgeRandom([0, 0, 0, 0, 0, 0]));
      expect(spiel.becherGesamt, 2);
      spiel.bis(LimonadenPhase.verkaufen);
      expect(spiel.kundeBedienen(), KundenAusgang.kauft);
      expect(spiel.kundeBedienen(), KundenAusgang.kauft);
      expect(spiel.becherUebrig, 0);
      expect(spiel.kundeBedienen(), KundenAusgang.ausverkauft);
      expect(spiel.kundeBedienen(), KundenAusgang.ausverkauft);
      expect(spiel.kundeBedienen(), KundenAusgang.ausverkauft);
      expect(spiel.kundeBedienen(), KundenAusgang.ausverkauft, reason: 'Der sechste Kunde geht ebenfalls ohne Becher.');
      expect(spiel.phase, LimonadenPhase.geschafft, reason: '2 € Einnahmen, 1 € Ausgaben: Gewinn 1 €.');
      expect(spiel.gewinnCent, 100);
      expect(spiel.ausgang(2), KundenAusgang.ausverkauft);
      expect(spiel.letzterAusgang, KundenAusgang.ausverkauft);
    });

    test('Verlust: zu viele Krüge gekauft – nochmal mit derselben Schlange, alles am Anfang', () {
      final spiel = runde([0, 1, 0, 1]);
      spiel.start();
      for (var i = 0; i < 4; i++) {
        spiel.krugPlus();
      }
      expect(spiel.kruege, 5);
      expect(spiel.ausgabenCent, 500);
      spiel.bis(LimonadenPhase.verkaufen);
      for (var i = 0; i < 4; i++) {
        spiel.kundeBedienen();
      }
      expect(spiel.einnahmenCent, 400);
      expect(spiel.gewinnCent, -100);
      expect(spiel.verlust, isTrue);
      expect(spiel.phase, LimonadenPhase.nochmal);
      expect(spiel.sterne, 0);

      final schlange = spiel.kunden;
      spiel.nochmal();
      expect(spiel.phase, LimonadenPhase.intro);
      expect(spiel.kruege, 1);
      expect(spiel.preisCent, 100);
      expect(spiel.einnahmenCent, 0);
      expect(spiel.verkauft, 0);
      expect(spiel.bedient, 0);
      expect(spiel.letzterAusgang, isNull);
      expect(spiel.kunden, schlange, reason: 'Diesmal dieselbe Schlange – das Kind ändert seinen Plan.');
      spiel.nochmal();
      expect(spiel.phase, LimonadenPhase.intro, reason: 'Im Intro ändert nochmal nichts.');
    });

    test('Gleichstand: Einnahmen gleich Ausgaben → geschafft mit zwei Sternen', () {
      final spiel = runde([0, 1, 0, 1]);
      spiel.start();
      for (var i = 0; i < 3; i++) {
        spiel.krugPlus();
      }
      expect(spiel.ausgabenCent, 400, reason: 'Vier Kruge für 4 €.');
      spiel.bis(LimonadenPhase.verkaufen);
      for (var i = 0; i < 4; i++) {
        spiel.kundeBedienen();
      }
      expect(spiel.einnahmenCent, 400);
      expect(spiel.gewinnCent, 0);
      expect(spiel.phase, LimonadenPhase.geschafft);
      expect(spiel.sterne, 2);
    });

    test('neu (Nochmal in der Feier): neue Runde im Intro mit neuer Schlange', () {
      final random = _FolgeRandom([0, 1, 0, 1, 1, 0, 1, 0]);
      final spiel = LimonadenZustand(werte: LimonadenRegeln.fuer(Altersstufe.jahr6bis7), random: random);
      spiel.bis(LimonadenPhase.verkaufen);
      for (var i = 0; i < 4; i++) {
        spiel.kundeBedienen();
      }
      expect(spiel.phase, LimonadenPhase.geschafft);
      final schlange = spiel.kunden;
      spiel.neu();
      expect(spiel.phase, LimonadenPhase.intro);
      expect(spiel.einnahmenCent, 0);
      expect(spiel.sterne, 0);
      expect(spiel.kunden.map((k) => k.geldCent), isNot(schlange.map((k) => k.geldCent)),
          reason: 'Die zweite Runde zieht eine neue Schlange aus dem Zufall.');
      spiel.neu();
      expect(spiel.phase, LimonadenPhase.intro, reason: 'Im Intro ändert neu nichts.');
    });

    test('Stufe 3 (10 Jahre): 50-ct-Schritte, 6 Kunden, Krug 2 €, fünf Krüge möglich', () {
      final spiel = LimonadenZustand(
        werte: LimonadenRegeln.fuer(Altersstufe.jahr10),
        random: _FolgeRandom([0, 2, 4, 5, 1, 3]),
      );
      expect(spiel.kunden.map((k) => k.geldCent), [50, 150, 250, 300, 100, 200]);
      spiel.start();
      expect(spiel.kannKrugPlus, isTrue);
      for (var i = 0; i < 4; i++) {
        spiel.krugPlus();
      }
      expect(spiel.kruege, 5);
      expect(spiel.kannKrugPlus, isFalse);
      expect(spiel.becherGesamt, 20);
      spiel.krugMinus();
      expect(spiel.ausgabenCent, 800);
      spiel.weiter();
      for (var i = 0; i < 5; i++) {
        spiel.preisPlus();
      }
      expect(spiel.preisCent, 300);
      expect(spiel.zahlendeKunden, 1);
      for (var i = 0; i < 5; i++) {
        spiel.preisMinus();
      }
      expect(spiel.preisCent, 50);
      expect(spiel.kannPreisMinus, isFalse);
      expect(spiel.zahlendeKunden, 6);
      spiel.preisPlus();
      spiel.preisPlus();
      expect(spiel.preisCent, 150, reason: 'Zwei 50-ct-Schritte: 0,50 → 1,50 €.');
      expect(spiel.zahlendeKunden, 4);
      spiel.weiter();
      expect(spiel.kundeBedienen(), KundenAusgang.zuTeuer);
      expect(spiel.kundeBedienen(), KundenAusgang.kauft);
      expect(spiel.einnahmenCent, 150);
    });

    test('jede Änderung meldet den Zustand genau einmal; abgelehnte Tipps melden nichts', () {
      final spiel = runde([0, 1, 0, 1]);
      var meldungen = 0;
      spiel.addListener(() => meldungen++);
      spiel.krugPlus();
      expect(meldungen, 0, reason: 'Im Intro ist kein Einkauf möglich.');
      spiel.start();
      expect(meldungen, 1);
      spiel.krugPlus();
      expect(meldungen, 2);
      spiel.krugMinus();
      spiel.krugMinus();
      expect(meldungen, 3, reason: 'Der zweite Minus-Tipp wird abgelehnt.');
      spiel.weiter();
      expect(meldungen, 4);
      spiel.preisPlus();
      expect(meldungen, 5);
      spiel.weiter();
      expect(meldungen, 6);
      spiel.kundeBedienen();
      expect(meldungen, 7);
      expect(spiel.bedient, 1);
      spiel.preisPlus();
      spiel.krugPlus();
      expect(meldungen, 7, reason: 'Im Verkauf sind Preis und Krüge fix – abgelehnte Tipps melden nichts.');
    });

    test('Kunde: Gleichheit nach Geld und Bild', () {
      const a = Kunde(geldCent: 100, bild: 0);
      const b = Kunde(geldCent: 100, bild: 0);
      const c = Kunde(geldCent: 200, bild: 0);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
      expect(a.toString(), contains('Kunde'));
    });
  });

  group('Limonadenstand: Ort', () {
    test('der Katalog kennt den Ort; die Registry meldet alle drei Orte des Fleißsterns offen', () {
      expect(WeltKatalog.orte(WeltId.fleissStern), ['jobs', 'fleissUhr', 'limonadenstand']);
      placeRegistry.zuruecksetzen();
      final ort = placeRegistry.finde('limonadenstand');
      expect(ort, isA<LimonadenstandOrt>());
      expect(ort!.nochZu, isFalse, reason: 'Der Limonadenstand ist seit AP12 spielbar.');
      expect(ort.name, 'Limonadenstand');
      expect(ort.unterzeile, isNotEmpty);
      expect(ort.pictogram, isA<Widget>());
      expect(fleissSternOrte.where((o) => o.nochZu), isEmpty,
          reason: 'Alle drei Orte des Fleißsterns sind offen.');
      expect(placeRegistry.weltenOrte.where((o) => o.nochZu).map((o) => o.id),
          unorderedEquals(['sparenOderLeihen']),
          reason: 'Nur der noch nicht gebaute Ort der Zinsinsel (AP15) ist noch zu – Leihen kostet etwas ist seit AP14 offen.');
      expect(fleissSternOrte.map((o) => o.id), ['jobs', 'fleissUhr', 'limonadenstand']);
    });

    testWidgets('das Piktogramm zeigt Krug und Becher (ohne Lesen: Limonade verkaufen)', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: Center(child: LimonadenstandPiktogramm()))),
      );
      await tester.pumpAndSettle();
      final bilder = tester
          .widgetList<Image>(find.byType(Image))
          .map((b) => (b.image as AssetImage).assetName)
          .toSet();
      expect(bilder, {LimonadenstandOrt.krugBild, LimonadenstandOrt.becherBild}, reason: 'Krug und Becher – keine Münze, die die Fleiß-Uhr-Kachel schon trägt.');
      expect(find.byKey(const Key('limonadenstand_krug')), findsOneWidget);
      expect(find.byKey(const Key('limonadenstand_becher')), findsOneWidget);
    });
  });
}

extension on LimonadenZustand {
  /// Startet die Runde (aus dem Intro) und geht mit „Weiter“ bis zur Phase
  /// [ziel] (einkaufen, preis oder verkaufen).
  void bis(LimonadenPhase ziel) {
    if (phase == LimonadenPhase.intro) start();
    while (phase != ziel &&
        (phase == LimonadenPhase.einkaufen || phase == LimonadenPhase.preis)) {
      weiter();
    }
  }
}

/// Ein Zufall mit fester Folge von Indizes (in die Geldbündel der Stufe).
class _FolgeRandom implements Random {
  _FolgeRandom(this.folge);
  final List<int> folge;
  int _i = 0;

  @override
  int nextInt(int max) => folge[_i++ % folge.length] % max;
  @override
  bool nextBool() => throw UnsupportedError('nur nextInt');
  @override
  double nextDouble() => throw UnsupportedError('nur nextInt');
}

/// Das Piktogramm der Limonadenstand-Kachel.
class LimonadenstandPiktogramm extends StatelessWidget {
  const LimonadenstandPiktogramm({super.key});

  @override
  Widget build(BuildContext context) => const LimonadenstandOrt().pictogram;
}
