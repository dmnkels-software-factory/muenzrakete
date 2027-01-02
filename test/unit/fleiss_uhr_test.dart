import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/registry/place_registry.dart';
import 'package:muenzrakete/core/spiele/fleiss_uhr_logik.dart';
import 'package:muenzrakete/core/spiele/tabelle_stufe.dart';
import 'package:muenzrakete/core/spiele/welt5_schwierigkeit.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/ui/screens/places/fleissstern/fleiss_uhr_screen.dart';
import 'package:muenzrakete/ui/screens/places/fleissstern/fleissstern_orte.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/uhr_anzeige.dart';

/// Fleiß-Uhr auf dem Fleißstern (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP11 „Mehr Arbeit, mehr Lohn, einfache Uhr“): Die Werte je
/// Altersstufe folgen Tabelle 1 (Spalten 1–3, denn die App hat drei
/// Altersstufen), die Logik führt durch eine Runde – Aufgaben erledigen,
/// Lohn wächst, die Uhr läuft mit Viertel-Marken und endet, Sterne nach der
/// übrig behaltenen Zeit, „Nochmal“ –, der Baustein `UhrAnzeige` zeigt die
/// vergangene Zeit als Kreisbogen, und der Ort ist in der Registry offen.
void main() {
  group('Fleiß-Uhr: Werte je Altersstufe (Tabelle 1, Zeile „Mehr Arbeit, einfache Uhr“)', () {
    /// Tabelle 1 nennt vier Stufen; die App hat drei Altersstufen. Spalte 1
    /// = 6–7 Jahre, 2 = 8–9 Jahre, 3 = 10 Jahre (`tabellenStufe`).
    const tabelle = <int, ({int sekunden, int aufgaben, int lohnCent})>{
      1: (sekunden: 90, aufgaben: 3, lohnCent: 300),
      2: (sekunden: 80, aufgaben: 4, lohnCent: 400),
      3: (sekunden: 70, aufgaben: 5, lohnCent: 600),
    };

    for (final stufe in Altersstufe.values) {
      final spalte = tabellenStufe(stufe);
      final erwartet = tabelle[spalte]!;

      test('$stufe (Tabelle 1, Spalte $spalte): ${erwartet.sekunden} s, '
          '${erwartet.aufgaben} Aufgaben, Lohn ${erwartet.lohnCent} Cent',
          () {
        final werte = UhrRegeln.fuer(stufe);
        expect(werte.zeitLimit.inSeconds, erwartet.sekunden,
            reason: 'Zeitlimit der Runde nach Tabelle 1.');
        expect(werte.aufgaben, erwartet.aufgaben,
            reason: 'Zahl der Aufgaben nach Tabelle 1.');
        expect(werte.maxLohnCent, erwartet.lohnCent,
            reason: 'Lohn der Runde (alle Aufgaben) nach Tabelle 1.');
        expect(werte.lohnCentJeAufgabe, hasLength(erwartet.aufgaben),
            reason: 'Jede Aufgabe hat ihren Lohn.');
      });
    }

    test('mehr Stufe heißt weniger Zeit, mehr Aufgaben, mehr Lohn', () {
      final werte = [for (final s in Altersstufe.values) UhrRegeln.fuer(s)];
      for (var i = 1; i < werte.length; i++) {
        expect(werte[i].zeitLimit.inSeconds, lessThan(werte[i - 1].zeitLimit.inSeconds),
            reason: 'Die Uhr kürzer mit jeder Stufe (mehr Zeitdruck).');
        expect(werte[i].aufgaben, greaterThan(werte[i - 1].aufgaben),
            reason: 'Mehr Aufgaben mit jeder Stufe.');
        expect(werte[i].maxLohnCent, greaterThan(werte[i - 1].maxLohnCent),
            reason: 'Mehr Lohn mit jeder Stufe.');
      }
    });

    test('der Lohn der Aufgaben ist der Lohn der Tabelle: ganze Euro, ab Stufe 3 bringt die letzte Aufgabe 2 €', () {
      expect(UhrRegeln.fuer(Altersstufe.jahr6bis7).lohnCentJeAufgabe, [100, 100, 100]);
      expect(UhrRegeln.fuer(Altersstufe.jahr8bis9).lohnCentJeAufgabe, [100, 100, 100, 100]);
      expect(UhrRegeln.fuer(Altersstufe.jahr10).lohnCentJeAufgabe, [100, 100, 100, 100, 200]);
      for (final stufe in Altersstufe.values) {
        for (final cent in UhrRegeln.fuer(stufe).lohnCentJeAufgabe) {
          expect(cent % 100, 0, reason: 'Ganze Euro (Tabelle 1: gezählt, nicht gerechnet).');
        }
      }
    });

    test('Werte sind gleich, wenn Limit und Löhne gleich sind', () {
      const a = UhrWerte(zeitLimit: Duration(seconds: 90), lohnCentJeAufgabe: [100, 100, 100]);
      const b = UhrWerte(zeitLimit: Duration(seconds: 90), lohnCentJeAufgabe: [100, 100, 100]);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(UhrRegeln.fuer(Altersstufe.jahr6bis7), a);
      expect(a.toString(), contains('UhrWerte'));
    });
  });

  group('Fleiß-Uhr: Marken der Uhr und Sterne', () {
    test('die Viertel-Marken liegen bei 25, 50 und 75 % des Limits (aufgerundet)', () {
      expect(UhrRegeln.viertelMarken(const Duration(seconds: 90)), [23, 45, 68]);
      expect(UhrRegeln.viertelMarken(const Duration(seconds: 80)), [20, 40, 60]);
      expect(UhrRegeln.viertelMarken(const Duration(seconds: 70)), [18, 35, 53]);
    });

    test('Sterne nach der übrig behaltenen Zeit: Hälfte → 3, Viertel → 2, sonst 1', () {
      expect(UhrRegeln.sterneFuerRest(1.0), 3);
      expect(UhrRegeln.sterneFuerRest(0.5), 3);
      expect(UhrRegeln.sterneFuerRest(0.49), 2);
      expect(UhrRegeln.sterneFuerRest(0.25), 2);
      expect(UhrRegeln.sterneFuerRest(0.24), 1);
      expect(UhrRegeln.sterneFuerRest(0.0), 1);
    });
  });

  group('Fleiß-Uhr: Logik', () {
    UhrZustand stufe1() => UhrZustand(werte: UhrRegeln.fuer(Altersstufe.jahr6bis7));

    test('vor dem Start ist das Intro; nichts läuft, nichts ist wählbar', () {
      final spiel = stufe1();
      expect(spiel.phase, UhrPhase.intro);
      expect(spiel.uhrLaeuft, isFalse);
      expect(spiel.vergangeneSekunden, 0);
      expect(spiel.uhrAnteil, 0.0);
      expect(spiel.restAnteil, 1.0);
      expect(spiel.lohnCent, 0);
      expect(spiel.aufgabeStarten(0), isFalse);
      expect(spiel.aufgabeFertig(), isFalse);
      expect(spiel.zeitSchritt(), UhrSchritt.normal, reason: 'Ohne laufende Uhr vergeht keine Zeit.');
      expect(spiel.alleErledigt, isFalse);
    });

    test('start lässt die Uhr laufen; ein zweiter Start ändert nichts', () {
      final spiel = stufe1();
      var meldungen = 0;
      spiel.addListener(() => meldungen++);
      spiel.start();
      expect(spiel.phase, UhrPhase.spielen);
      expect(spiel.uhrLaeuft, isTrue);
      spiel.start();
      expect(spiel.phase, UhrPhase.spielen);
      expect(meldungen, 1);
    });

    test('eine Aufgabe: starten → fertig bringt ihren Lohn; erst eine, dann die nächste', () {
      final spiel = stufe1();
      spiel.start();
      expect(spiel.aufgabeStarten(0), isTrue);
      expect(spiel.arbeit, 0);
      expect(spiel.istErledigt(0), isFalse, reason: 'Während der Arbeit ist nichts erledigt.');
      expect(spiel.aufgabeStarten(1), isFalse, reason: 'Eine Arbeit nach der anderen.');
      expect(spiel.aufgabeStarten(0), isFalse, reason: 'Dieselbe Karte nicht doppelt.');
      expect(spiel.aufgabeFertig(), isTrue);
      expect(spiel.arbeit, isNull);
      expect(spiel.istErledigt(0), isTrue);
      expect(spiel.erledigtAnzahl, 1);
      expect(spiel.lohnCent, 100);
      expect(spiel.phase, UhrPhase.spielen, reason: 'Noch zwei Aufgaben offen.');
      expect(spiel.aufgabeFertig(), isFalse, reason: 'Ohne laufende Arbeit gibt es nichts Fertiges.');
      expect(spiel.aufgabeStarten(0), isFalse, reason: 'Erledigte Karten sind nicht mehr wählbar.');

      expect(spiel.aufgabeStarten(2), isTrue, reason: 'Die Reihenfolge ist frei.');
      expect(spiel.aufgabeFertig(), isTrue);
      expect(spiel.lohnCent, 200);
      expect(spiel.aufgabeStarten(5), isFalse, reason: 'Eine Karte außerhalb der Reihe zählt nicht.');
      expect(spiel.aufgabeStarten(-1), isFalse);
    });

    test('alle Aufgaben erledigt: geschafft mit drei Sternen, Lohn 3 €', () {
      final spiel = stufe1();
      spiel.start();
      // Drei Sekunden vergangen (z. B. eine Arbeit), dann alles erledigt.
      for (var s = 0; s < 3; s++) {
        spiel.zeitSchritt();
      }
      for (var i = 0; i < 3; i++) {
        expect(spiel.aufgabeStarten(i), isTrue);
        expect(spiel.aufgabeFertig(), isTrue);
      }
      expect(spiel.phase, UhrPhase.geschafft);
      expect(spiel.alleErledigt, isTrue);
      expect(spiel.lohnCent, 300);
      expect(spiel.sterne, 3, reason: 'Mehr als die Hälfte der Uhr übrig.');
      expect(spiel.uhrLaeuft, isFalse);
      expect(spiel.zeitSchritt(), UhrSchritt.normal, reason: 'Nach dem Erfolg steht die Uhr.');
      expect(spiel.vergangeneSekunden, 3);
    });

    test('Sterne nach der übrig behaltenen Zeit: 45 s von 90 s vergehen → zwei Sterne', () {
      final spiel = stufe1();
      spiel.start();
      for (var s = 0; s < 46; s++) {
        spiel.zeitSchritt();
      }
      expect(spiel.restAnteil, closeTo(44 / 90, 0.001));
      for (var i = 0; i < 3; i++) {
        spiel.aufgabeStarten(i);
        spiel.aufgabeFertig();
      }
      expect(spiel.phase, UhrPhase.geschafft);
      expect(spiel.sterne, 2, reason: 'Weniger als die Hälfte, mehr als ein Viertel übrig.');
    });

    test('wenig Zeit übrig → ein Stern', () {
      final spiel = stufe1();
      spiel.start();
      for (var s = 0; s < 70; s++) {
        spiel.zeitSchritt();
      }
      for (var i = 0; i < 3; i++) {
        spiel.aufgabeStarten(i);
        spiel.aufgabeFertig();
      }
      expect(spiel.phase, UhrPhase.geschafft);
      expect(spiel.sterne, 1, reason: 'Weniger als ein Viertel übrig.');
    });

    test('die Uhr tickt: normale Sekunden, Viertel bei 23 / 45 / 68 s, Glocke bei 90 s', () {
      final spiel = stufe1();
      spiel.start();
      final schritte = <UhrSchritt>[];
      for (var s = 1; s <= 90; s++) {
        final schritt = spiel.zeitSchritt();
        schritte.add(schritt);
        expect(spiel.vergangeneSekunden, s);
        if (s < 90) expect(spiel.phase, UhrPhase.spielen);
      }
      expect(schritte.where((s) => s == UhrSchritt.viertel).length, 3);
      expect(schritte[22], UhrSchritt.viertel);
      expect(schritte[44], UhrSchritt.viertel);
      expect(schritte[67], UhrSchritt.viertel);
      expect(schritte[89], UhrSchritt.abgelaufen);
      expect(schritte.where((s) => s == UhrSchritt.normal).length, 90 - 3 - 1);
      expect(spiel.phase, UhrPhase.nochmal);
      expect(spiel.uhrLaeuft, isFalse);
      expect(spiel.uhrAnteil, 1.0);
      expect(spiel.restAnteil, 0.0);
      expect(spiel.zeitSchritt(), UhrSchritt.normal, reason: 'Nach Ablauf vergeht keine Zeit mehr.');
      expect(spiel.vergangeneSekunden, 90);
      expect(spiel.sterne, 0);
    });

    test('läuft die Uhr während einer Arbeit voll, zählt die Arbeit nicht; der fertige Lohn bleibt', () {
      final spiel = stufe1();
      spiel.start();
      expect(spiel.aufgabeStarten(0), isTrue);
      expect(spiel.aufgabeFertig(), isTrue);
      expect(spiel.aufgabeStarten(1), isTrue);
      for (var s = 0; s < 90; s++) {
        spiel.zeitSchritt();
      }
      expect(spiel.phase, UhrPhase.nochmal);
      expect(spiel.arbeit, isNull, reason: 'Die laufende Arbeit ist unterbrochen.');
      expect(spiel.aufgabeFertig(), isFalse, reason: 'Nach Ablauf wird nichts mehr fertig.');
      expect(spiel.istErledigt(1), isFalse);
      expect(spiel.lohnCent, 100, reason: 'Der Lohn der fertigen Aufgabe bleibt im Topf.');
    });

    test('nochmal: neue Runde im Intro – leerer Topf, Uhr auf null, alle Aufgaben offen', () {
      final spiel = stufe1();
      spiel.start();
      spiel.aufgabeStarten(0);
      spiel.aufgabeFertig();
      for (var s = 0; s < 90; s++) {
        spiel.zeitSchritt();
      }
      expect(spiel.phase, UhrPhase.nochmal);
      spiel.nochmal();
      expect(spiel.phase, UhrPhase.intro);
      expect(spiel.lohnCent, 0);
      expect(spiel.vergangeneSekunden, 0);
      expect(spiel.istErledigt(0), isFalse);
      expect(spiel.erledigtAnzahl, 0);
      expect(spiel.arbeit, isNull);
      spiel.nochmal();
      expect(spiel.phase, UhrPhase.intro, reason: 'Im Intro ändert nochmal nichts.');
      spiel.start();
      expect(spiel.phase, UhrPhase.spielen, reason: '„Los!“ startet die neue Runde.');
    });

    test('neu (Nochmal in der Feier): neue Runde im Intro mit leerem Topf', () {
      final spiel = stufe1();
      spiel.start();
      for (var i = 0; i < 3; i++) {
        spiel.aufgabeStarten(i);
        spiel.aufgabeFertig();
      }
      expect(spiel.phase, UhrPhase.geschafft);
      spiel.neu();
      expect(spiel.phase, UhrPhase.intro);
      expect(spiel.lohnCent, 0);
      expect(spiel.vergangeneSekunden, 0);
      expect(spiel.alleErledigt, isFalse);
      expect(spiel.sterne, 0);
      spiel.neu();
      expect(spiel.phase, UhrPhase.intro, reason: 'Im Intro ändert neu nichts.');
    });

    test('Stufe 3 (10 Jahre): fünf Aufgaben, die letzte bringt 2 €, 70 s, Marken 18 / 35 / 53', () {
      final spiel = UhrZustand(werte: UhrRegeln.fuer(Altersstufe.jahr10));
      spiel.start();
      for (var i = 0; i < 5; i++) {
        expect(spiel.aufgabeStarten(i), isTrue);
        expect(spiel.aufgabeFertig(), isTrue);
      }
      expect(spiel.lohnCent, 600);
      expect(spiel.phase, UhrPhase.geschafft);
      final marken = UhrRegeln.viertelMarken(const Duration(seconds: 70));
      expect(marken, [18, 35, 53]);
    });

    test('jede Änderung meldet den Zustand genau einmal', () {
      final spiel = stufe1();
      var meldungen = 0;
      spiel.addListener(() => meldungen++);
      spiel.start();
      expect(meldungen, 1);
      spiel.aufgabeStarten(0);
      expect(meldungen, 2);
      spiel.zeitSchritt();
      expect(meldungen, 3);
      spiel.aufgabeFertig();
      expect(meldungen, 4);
      spiel.aufgabeStarten(1);
      spiel.aufgabeStarten(1);
      expect(meldungen, 5, reason: 'Ein abgelehnter Tipp meldet nichts.');
    });
  });

  group('Fleiß-Uhr: Ort und Baustein', () {
    test('der Katalog kennt den Ort; die Registry meldet ihn offen, kein Ort des Fleißsterns ist mehr zu', () {
      expect(WeltKatalog.orte(WeltId.fleissStern), ['jobs', 'fleissUhr', 'limonadenstand']);
      placeRegistry.zuruecksetzen();
      final ort = placeRegistry.finde('fleissUhr');
      expect(ort, isA<FleissUhrOrt>());
      expect(ort!.nochZu, isFalse, reason: 'Die Fleiß-Uhr ist seit AP11 spielbar.');
      expect(ort.name, 'Fleiß-Uhr');
      expect(ort.unterzeile, isNotEmpty);
      expect(ort.pictogram, isA<Widget>());
      expect(fleissSternOrte.where((o) => o.nochZu), isEmpty,
          reason: 'Seit AP12 ist auch der Limonadenstand offen: Kein Ort des Fleißsterns ist mehr zu.');
      expect(placeRegistry.weltenOrte.where((o) => o.nochZu).map((o) => o.id),
          unorderedEquals(['sparenOderLeihen']),
          reason: 'Nur der noch nicht gebaute Ort der Zinsinsel (AP15) ist noch zu – Leihen kostet etwas ist seit AP14 offen.');
      expect(fleissSternOrte.map((o) => o.id), ['jobs', 'fleissUhr', 'limonadenstand']);
    });

    testWidgets('das Piktogramm zeigt die Uhr und eine Münze (ohne Lesen: Zeit und Lohn)', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: Center(child: FleissUhrPiktogramm()))),
      );
      await tester.pumpAndSettle();
      final bilder = tester
          .widgetList<Image>(find.byType(Image))
          .map((b) => (b.image as AssetImage).assetName)
          .toSet();
      expect(bilder, contains(FleissUhrOrt.uhrBild), reason: 'Das Piktogramm zeigt die Uhr.');
      expect(
        bilder.any((b) => b.startsWith('assets/images/muenze_')),
        isTrue,
        reason: 'Das Piktogramm zeigt eine Münze (Lohn).',
      );
      expect(find.byKey(const Key('fleissUhr_uhr')), findsOneWidget);
    });

    test('die Aufgaben sind Bilder mit Namen, mindestens so viele wie die größte Stufe braucht', () {
      expect(FleissUhrScreen.aufgaben.length, greaterThanOrEqualTo(UhrRegeln.fuer(Altersstufe.jahr10).aufgaben));
      expect(FleissUhrScreen.aufgaben.map((a) => a.bild).toSet().length, FleissUhrScreen.aufgaben.length,
          reason: 'Jede Aufgabe hat ihr eigenes Bild – ohne Lesen unterscheidbar.');
      for (final aufgabe in FleissUhrScreen.aufgaben) {
        expect(aufgabe.name, isNotEmpty);
        expect(aufgabe.bild, startsWith('assets/images/'));
      }
    });
  });

  group('UhrAnzeige (Baustein: Kreisbogen für vergangene Zeit)', () {
    const limit = Duration(seconds: 90);

    testWidgets('zeigt den Anteil der vergangenen Zeit als Kreisbogen um das Bild, ohne Ziffer', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: UhrAnzeige(
                limit: limit,
                vergangene: 45,
                kind: SizedBox(key: Key('mitte'), width: 40, height: 40),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(UhrAnzeige.schluessel), findsOneWidget);
      expect(find.byKey(const Key('mitte')), findsOneWidget, reason: 'Das Uhr-Bild steht in der Mitte.');
      final bogen = tester.widget<CircularProgressIndicator>(find.byKey(UhrAnzeige.bogenSchluessel));
      expect(bogen.value, closeTo(0.5, 0.001), reason: '45 von 90 Sekunden: halber Ring.');
      expect(find.byKey(UhrAnzeige.zifferSchluessel), findsNothing, reason: 'Ohne Schalter keine Ziffer.');
      expect(tester.getSize(find.byKey(UhrAnzeige.schluessel)), const Size(96, 96));
    });

    testWidgets('mit Ziffer zeigt sie die vergangenen Sekunden; der Ring weicht auf neue Werte aus', (tester) async {
      Widget feld(int vergangene) => MaterialApp(
        home: Scaffold(
          body: Center(
            child: UhrAnzeige(
              limit: limit,
              vergangene: vergangene,
              mitZiffer: true,
              kind: const SizedBox(key: Key('mitte'), width: 40, height: 40),
            ),
          ),
        ),
      );
      await tester.pumpWidget(feld(0));
      await tester.pumpAndSettle();
      var bogen = tester.widget<CircularProgressIndicator>(find.byKey(UhrAnzeige.bogenSchluessel));
      expect(bogen.value, 0.0);
      expect(bogen.color, AppColors.anzeigeText, reason: 'Mehr als die Hälfte übrig: mint.');
      expect(find.text('0'), findsOneWidget);

      await tester.pumpWidget(feld(23));
      await tester.pumpAndSettle();
      bogen = tester.widget<CircularProgressIndicator>(find.byKey(UhrAnzeige.bogenSchluessel));
      expect(bogen.value, closeTo(23 / 90, 0.001));
      expect(find.text('23'), findsOneWidget, reason: 'Die Ziffer zeigt die vergangenen Sekunden.');
      expect(find.byKey(UhrAnzeige.zifferSchluessel), findsOneWidget);

      await tester.pumpWidget(feld(60));
      await tester.pumpAndSettle();
      bogen = tester.widget<CircularProgressIndicator>(find.byKey(UhrAnzeige.bogenSchluessel));
      expect(bogen.value, closeTo(60 / 90, 0.001));
      expect(bogen.color, AppColors.gold, reason: 'Ein Drittel übrig: gold.');

      await tester.pumpWidget(feld(90));
      await tester.pumpAndSettle();
      bogen = tester.widget<CircularProgressIndicator>(find.byKey(UhrAnzeige.bogenSchluessel));
      expect(bogen.value, 1.0, reason: 'Die Uhr ist voll.');
      expect(bogen.color, AppColors.fehler, reason: 'Keine Zeit mehr: rot.');
      expect(find.text('90'), findsOneWidget);
    });

    test('Anteil und Farbe folgen der vergehenden Zeit, begrenzt auf 0 bis 1', () {
      const anzeige = UhrAnzeige(limit: limit, vergangene: 200, kind: SizedBox());
      expect(anzeige.anteil, 1.0);
      expect(anzeige.farbe, AppColors.fehler);
      const leer = UhrAnzeige(limit: limit, vergangene: -5, kind: SizedBox());
      expect(leer.anteil, 0.0);
      expect(leer.farbe, AppColors.anzeigeText);
    });
  });
}

/// Das Piktogramm der Fleiß-Uhr-Kachel.
class FleissUhrPiktogramm extends StatelessWidget {
  const FleissUhrPiktogramm({super.key});

  @override
  Widget build(BuildContext context) => const FleissUhrOrt().pictogram;
}
