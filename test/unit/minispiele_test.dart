// Sammel-Testdatei – entstanden aus diesen Dateien (je eine
// Funktion `gruppe*`, aufgerufen aus `main()`):
//  - auto_scale_text_test.dart
//  - dialog_karte_test.dart
//  - einkaufsladen_bezahlen_test.dart
//  - geldstadt_sortieren_test.dart
//  - sparabenteuer_test.dart
//  - area_tile_test.dart
//
// Grund: `flutter test` kompiliert jede Testdatei einzeln (rund 10 s je
// Datei auf einem 2-Kern-Runner, seriell); wenige Dateien halten die
// Suite unter der Zeitgrenze der Werks-Prüfung. Testnamen und -inhalt
// sind unverändert. Dazu direkt hier entstanden (Issue „Spielstand sicher
// speichern, Fehlerberichte schlanker, Tests schneller“, AP10 – AK21): in
// jeder Gruppe „Freundliche Fehler“ ein Fall „derselbe Fehler zweimal –
// Kosmo spricht den Tipp beide Mal“.

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/auto_scale_text.dart';
import '../ui/helpers/ui_checks.dart';
import 'package:muenzrakete/ui/widgets/dialog_karte.dart';
import '../helfer/bild_pixels.dart';
import '../helfer/alters_abfrage.dart';
import '../helfer/pruefgroessen.dart';
import '../helfer/symbol_finder.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/money/money.dart';
import 'package:muenzrakete/core/spiele/welt1_schwierigkeit.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/ui/screens/minigames/einkaufsladen/einkaufsladen_bezahlen.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/ui/screens/minigames/sparabenteuer/sparabenteuer_werfen.dart';
import 'package:muenzrakete/ui/widgets/sparschwein.dart';
import 'package:muenzrakete/ui/widgets/area_tile.dart';

/// Zieht das Stück [von] mit zwei Fingern zugleich auf [zu] (Issue „Spielstand
/// sicher speichern, Fehlerberichte schlanker, Tests schneller“, AP5 – Eine
/// Münze nur mit einem Finger ziehen, AK10): Beide Finger setzen in der Mitte
/// des Stücks auf und wandern gemeinsam (erst ein kleiner Schritt über die
/// Erkennungsschwelle, dann bis zum Ziel); mit [zweiterWaehrendDesZugs]
/// setzt der zweite Finger erst an, während der erste schon zieht. Der erste
/// Finger lässt über dem Ziel los, einen Bild später der zweite.
Future<void> zieheMitZweiFingern(
  WidgetTester tester,
  Finder von,
  Finder zu, {
  bool zweiterWaehrendDesZugs = false,
}) async {
  final start = tester.getCenter(von);
  final ziel = tester.getCenter(zu);
  Future<void> wandern(TestGesture finger) async {
    await finger.moveBy(const Offset(24, 24));
    await finger.moveTo(ziel);
  }

  final finger1 = await tester.startGesture(start, pointer: 1);
  if (zweiterWaehrendDesZugs) await wandern(finger1);
  final finger2 = await tester.startGesture(start, pointer: 2);
  await wandern(finger1);
  await wandern(finger2);
  await finger1.up();
  await tester.pump();
  await finger2.up();
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

/// `AutoScaleText` (UI-Überholung 2, Teil 2 – AP2, Kriterium 8): Der Name
/// einer Ortskachel steht in einer Zeile, bricht nie mitten im Wort um und
/// wird nie abgeschnitten – reicht die Breite nicht, wird die Schrift bis zur
/// Mindestgröße verkleinert. Erst danach bricht der Text an Wortgrenzen um.

void gruppeAutoScaleText() {
  Widget seite(String text, double breite, double mindest) => MaterialApp(
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: breite,
          child: AutoScaleText(
            text,
            style: AppText.kachelName,
            mindestGroesse: mindest,
          ),
        ),
      ),
    ),
  );

  /// Baut [text] in einer Box der Breite [breite] und liefert den gelegten
  /// Absatz (nach Ende aller Animationen).
  Future<RenderParagraph> lege(
    WidgetTester tester, {
    required String text,
    required double breite,
    double mindest = AppText.kachelNameMin,
  }) async {
    await tester.pumpWidget(seite(text, breite, mindest));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    return tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byType(AutoScaleText),
        matching: find.byType(RichText),
      ),
    );
  }

  /// Offsets, an denen ein neuer Zeilenumbruch beginnt (wie im Screen-Prüfer:
  /// über die Cursor-Y-Position je Zeichen).
  List<int> umbrueche(RenderParagraph ro, String text) {
    final stellen = <int>[];
    double? letzteY;
    for (var i = 0; i < text.length; i++) {
      final y = ro.getOffsetForCaret(TextPosition(offset: i), Rect.zero).dy;
      if (letzteY != null && (y - letzteY).abs() > 0.5) stellen.add(i);
      letzteY = y;
    }
    return stellen;
  }

  testWidgets(
    'AutoScaleText lässt die Schrift unverändert, wenn der Text in eine Zeile passt (AK8)',
    (tester) async {
      const text = 'Einkaufsladen';
      final ro = await lege(tester, text: text, breite: 400);

      expect(
        ro.text.style?.fontSize,
        AppText.kachelName.fontSize,
        reason: '400 dp reichen für den Namen – keine Verkleinerung nötig.',
      );
      expect(zeilenVon(ro), 1, reason: 'Der Name steht in einer Zeile.');
      expect(ro.didExceedMaxLines, isFalse, reason: 'Nichts abgeschnitten.');
    },
  );

  testWidgets(
    'AutoScaleText verkleinert die Schrift, bis der Text in eine Zeile passt – nie Umbrechen im Wort (AK8)',
    (tester) async {
      const text = 'Einkaufsladen';
      // 150 dp: Bei 22 dp ist der Name etwa 165 dp breit, bei 18 dp etwa
      // 135 dp – die Verkleinerung muss also irgendwo dazwischen landen.
      final ro = await lege(tester, text: text, breite: 150);
      final groesse = ro.text.style!.fontSize!;

      expect(
        groesse,
        lessThan(AppText.kachelName.fontSize!),
        reason: '150 dp reichen bei 22 dp nicht – die Schrift wird kleiner.',
      );
      expect(
        groesse,
        greaterThanOrEqualTo(AppText.kachelNameMin),
        reason: 'Nie kleiner als die Mindestgröße (für Kinder lesbar).',
      );
      expect(
        zeilenVon(ro),
        1,
        reason: 'Der Name steht in einer Zeile statt „Einkaufsl / aden“.',
      );
      expect(
        umbrueche(ro, text),
        isEmpty,
        reason: 'Kein Zeilenumbruch, also keiner mitten im Wort.',
      );
      expect(
        ro.didExceedMaxLines,
        isFalse,
        reason: 'Keine Ellipse, kein Abschneiden.',
      );
      expect(
        ro.size.width,
        lessThanOrEqualTo(150.5),
        reason: 'Die Zeile passt in die Box.',
      );
    },
  );

  testWidgets(
    'AutoScaleText verkleinert nur bis zur Mindestgröße und bricht dann an Wortgrenzen um (AK8)',
    (tester) async {
      // Zwei Wörter, die zusammen auch bei 18 dp nicht in 120 dp passen –
      // jedes für sich aber schon.
      const text = 'Geldstadt Bank';
      final ro = await lege(tester, text: text, breite: 120);

      expect(
        ro.text.style?.fontSize,
        AppText.kachelNameMin,
        reason: 'Die Mindestgröße ist die Untergrenze der Verkleinerung.',
      );
      expect(
        ro.didExceedMaxLines,
        isFalse,
        reason: 'Auch der Notfall schneidet nichts ab.',
      );
      final stellen = umbrueche(ro, text);
      expect(stellen, isNotEmpty, reason: 'Der Text muss umbrechen.');
      for (final stelle in stellen) {
        expect(
          text[stelle - 1],
          ' ',
          reason:
              'Umbruch nur an der Wortgrenze (Stelle $stelle), nie '
              'zwischen zwei Buchstaben.',
        );
      }
    },
  );

  testWidgets(
    'AutoScaleText misst nur neu, wenn sich Text, Stil oder Breite ändern',
    (tester) async {
      AutoScaleText.messungen = 0;
      await tester.pumpWidget(
        seite('Einkaufsladen', 300, AppText.kachelNameMin),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      final nachErstem = AutoScaleText.messungen;
      expect(nachErstem, greaterThanOrEqualTo(1), reason: 'Einmal messen.');

      for (var i = 0; i < 3; i++) {
        await tester.pumpWidget(
          seite('Einkaufsladen', 300, AppText.kachelNameMin),
        );
        await tester.pump();
      }
      expect(
        AutoScaleText.messungen,
        nachErstem,
        reason: 'Gleicher Text, gleiche Breite: kein neues Messen beim Build.',
      );

      await tester.pumpWidget(
        seite('Einkaufsladen', 120, AppText.kachelNameMin),
      );
      await tester.pump();
      expect(
        AutoScaleText.messungen,
        greaterThan(nachErstem),
        reason: 'Neue Breite: neu messen.',
      );
    },
  );
}


/// Deckende Dialog-Karte (UI-Überholung 2, Teil 2 – AP4, Akzeptanzkriterium 7):
/// Die Karten der Feiern (Level-Feier, Belohnung) lassen keinen Inhalt des
/// Screens dahinter durchscheinen.
///
/// Zwei Nachweise:
///
/// 1. **Struktur:** Die Karte besteht aus einer Unterlage in
///    `AppColors.hintergrund` mit Alpha 255 (Deckfarbe, kein Verlauf – ein
///    Verlauf in derselben `BoxDecoration` würde die Farbe verdrängen) und
///    dem Glas-Verlauf als *Kind* darüber. Rand und Schatten wie bisher.
/// 2. **Pixel:** Derselbe Bildschirm wird zweimal gerendert – einmal mit
///    grünem, einmal mit rotem Hintergrund hinter dem Abdunkler. Innerhalb
///    der Karte müssen alle Pixel gleich bleiben (die Karte deckt ab);
///    außerhalb der Karte müssen sie sich unterscheiden (die Probe ist
///    empfindlich). Als Gegenprobe dient eine Karte im alten Aufbau (Farbe
///    und Verlauf in einer `BoxDecoration`): Sie *muss* den Hintergrund
///    durchlassen – sonst wäre das Issue („Schublade“ und Münze hinter
///    „Geschafft!“) nicht reproduziert.

void gruppeDialogKarte() {
  testWidgets(
    'DialogKarte: Unterlage ist AppColors.hintergrund mit Alpha 255, Glas-Verlauf darüber (AK7)',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(child: DialogKarte(child: const Text('Level 2!'))),
          ),
        ),
      );

      final schichten = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(DialogKarte),
              matching: find.byType(DecoratedBox),
            ),
          )
          .toList();
      expect(schichten, hasLength(2), reason: 'Unterlage und Verlauf.');

      final unterlage = schichten[0].decoration as BoxDecoration;
      final glas = schichten[1].decoration as BoxDecoration;
      expect(
        unterlage.color,
        AppColors.hintergrund,
        reason:
            'Die Unterlage ist der dunkle Bildschirm-Hintergrund '
            '(Entwurf: deckende Unterlage statt Unschärfe).',
      );
      expect(
        unterlage.color!.a,
        1.0,
        reason: 'Alpha 255: Die Unterlage ist vollständig deckend.',
      );
      expect(
        unterlage.gradient,
        isNull,
        reason:
            'Die Unterlage ist eine Deckfarbe. Mit Verlauf in derselben '
            'Decoration würde Flutter nur den Verlauf malen.',
      );
      expect(
        unterlage.boxShadow,
        AppShadows.dialog,
        reason: 'Dialog-Schatten E2 unverändert.',
      );
      expect(
        unterlage.borderRadius,
        DialogKarte.ecken,
        reason: 'Karten-Ecken unverändert.',
      );

      expect(glas.gradient?.colors, [
        AppColors.weltraumLicht.withValues(alpha: 0.55),
        AppColors.hintergrund,
      ], reason: 'Der bisherige Glas-Verlauf liegt über der Unterlage.');
      expect(
        glas.color,
        isNull,
        reason: 'Der Verlauf trägt keine eigene Deckfarbe.',
      );
      expect(
        glas.border,
        Border.all(color: AppColors.glassRand),
        reason: 'Der helle Glas-Rand liegt auf dem Verlauf (bleibt sichtbar).',
      );

      // Reihenfolge: Die Unterlage ist der Vorfahre des Verlaufs – sie wird
      // zuerst gemalt, der Verlauf darüber.
      expect(
        find.descendant(
          of: find.byWidget(schichten[0]),
          matching: find.byWidget(schichten[1]),
        ),
        findsOneWidget,
        reason: 'Der Glas-Verlauf ist das Kind der Unterlage.',
      );
      expect(find.text('Level 2!'), findsOneWidget);
    },
  );

  testWidgets(
    'DialogKarte lässt nichts durchscheinen: Die Pixel in der Karte hängen nicht vom Hintergrund ab (AK7)',
    (tester) async {
      alsAufloesung(tester, pruefgroessen.first.groesse);

      Future<({Bild bild, Rect karte, Rect alt})> aufnehmen(
        Color hintergrund,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              backgroundColor: Colors.transparent,
              body: Stack(
                children: [
                  // Screen-Inhalt dahinter: eine grelle Fläche mit Text –
                  // würde sie durch die Karte scheinen, färbt sie die Pixel.
                  Positioned.fill(
                    child: ColoredBox(
                      color: hintergrund,
                      child: const Center(
                        child: Text(
                          'SCHUBLADE 5 €',
                          style: TextStyle(
                            fontSize: 80,
                            color: Color(0xFFFFFFFF),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Abdunkler wie in der Feier …
                  Positioned.fill(
                    child: ColoredBox(
                      color: AppColors.scrim,
                      child: Column(
                        children: [
                          const Spacer(),
                          // … die Karte im neuen Aufbau (Mitte) …
                          Center(
                            child: SizedBox(
                              width: 600,
                              height: 300,
                              child: DialogKarte(
                                key: const Key('neu'),
                                child: const Center(child: Text('Geschafft!')),
                              ),
                            ),
                          ),
                          const Spacer(),
                          // … und eine Karte im alten Aufbau (Gegenprobe).
                          Center(
                            child: SizedBox(
                              key: const Key('alt'),
                              width: 600,
                              height: 160,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: AppColors.hintergrund,
                                  gradient: DialogKarte.glasVerlauf,
                                ),
                              ),
                            ),
                          ),
                          const Spacer(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        return (
          bild: await bilddaten(tester, find.byKey(const Key('neu'))),
          karte: tester.getRect(find.byKey(const Key('neu'))),
          alt: tester.getRect(find.byKey(const Key('alt'))),
        );
      }

      final gruen = await aufnehmen(const Color(0xFF00FF00));
      final rot = await aufnehmen(const Color(0xFFFF0000));

      // Die Probe ist empfindlich: Im Abdunkler außerhalb der Karten schimmert
      // der Hintergrund durch (20 % der Fläche scheinen durch den Scrim).
      final groesse = pruefgroessen.first.groesse;
      final punkteAusserhalb = <Offset>[
        const Offset(20, 20),
        Offset(groesse.width - 20, 20),
        Offset(20, groesse.height - 20),
      ];
      for (final p in punkteAusserhalb) {
        expect(
          gruen.bild.an(p),
          isNot(rot.bild.an(p)),
          reason:
              'Außerhalb der Karte muss der Hintergrund sichtbar sein – '
              'sonst misst die Probe nichts ($p).',
        );
      }

      // Gegenprobe: Der alte Aufbau (Farbe und Verlauf in einer Decoration)
      // lässt den Hintergrund durch – so entstand das Issue.
      var altVerschieden = 0;
      for (final p in raster(gruen.alt, rand: 6, schritt: 6)) {
        if (gruen.bild.an(p) != rot.bild.an(p)) altVerschieden++;
      }
      expect(
        altVerschieden,
        greaterThan(0),
        reason:
            'Der alte Aufbau ist durchscheinend (Issue-Punkt 4) – die '
            'Probe muss das sehen.',
      );

      // Die Karte im neuen Aufbau: kein Pixel hängt vom Hintergrund ab.
      // Gemessen wird im Inneren (um den Ecken-Radius eingezogen): In den
      // gerundeten Ecken liegt außerhalb der Kartenform von Natur aus der
      // Abdunkler – das ist Geometrie, kein Durchscheinen.
      final punkte = raster(
        gruen.karte,
        rand: AppRadius.karte + 2,
        schritt: 4,
      ).toList();
      expect(punkte, isNotEmpty);
      final durchscheinend = punkte
          .where((p) => gruen.bild.an(p) != rot.bild.an(p))
          .toList();
      expect(
        durchscheinend,
        isEmpty,
        reason:
            '${durchscheinend.length} von ${punkte.length} Pixeln in '
            'der Karte ändern sich mit dem Hintergrund – die Karte deckt '
            'nicht ab (erste Stelle: '
            '${durchscheinend.isEmpty ? '-' : durchscheinend.first}).',
      );
    },
  );
}


/// Minispiel „Einkaufsladen: Einkaufen und bezahlen“ (AP6, AK17–AK21).
///
/// Gespielt wie von einem Kind: App öffnen → Charakter erstellen → in der
/// Spielwelt den Einkaufsladen antippen → Startkarte des Minispiels → Ware
/// wählen → Münzen auf die Kasse ziehen → bei zu viel gezahltem Geld das
/// Wechselgeld aus der Schublade zurückziehen → Belohnung erhalten.
///
/// Die Fake-Services weisen Sprachausgabe (AK19/20) und Soundeffekte (AK21)
/// nach; die In-Memory-Persistenz den sofort gesicherten Fortschritt.

void gruppeEinkaufsladenBezahlen() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Tablet-Format der Zielgeräte (Landscape, ~10 Zoll).
  void alsTablet(WidgetTester tester) {
    tester.view.physicalSize = const Size(2560, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> appStarten(
    WidgetTester tester, {
    required InMemoryPersistence persistenz,
    required FakeSoundService sound,
    required FakeSpeechService sprache,
  }) async {
    await tester.pumpWidget(MuenzRaketeApp(
      sound: sound,
      sprache: sprache,
      persistenz: persistenz,
    ));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Erster Start: Charakter kurz gestalten und in die Spielwelt starten.
  Future<void> weltOeffnen(WidgetTester tester,
      {required InMemoryPersistence persistenz,
      required FakeSoundService sound,
      required FakeSpeechService sprache}) async {
    await appStarten(tester,
        persistenz: persistenz, sound: sound, sprache: sprache);
    await tester.tap(find.byKey(const Key('start_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    // Altersabfrage (AP2) – Alter 8: die mittlere Stufe (Annahme A2), mit
    // deren Werten die Abläufe dieser Datei spielen (AP7): Einkaufsladen mit
    // Apfel 1,50 €, Malbuch 2,20 €, Ball 5,50 €; Geldstadt-Set 1 mit
    // 50 ct, 1 €, 5 €, 10 €; Sparabenteuer 2,80 € aus 2 €, 50, 20, 10 ct.
    await alterBeantworten(tester, 8);
    expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
  }

  /// Zieht per Drag-and-drop das gefundene Stück [von] auf das Ziel [zu].
  Future<void> ziehe(WidgetTester tester, Finder von, Finder zu) async {
    final start = tester.getCenter(von);
    final ziel = tester.getCenter(zu);
    await tester.dragFrom(start, ziel - start);
  }

  /// Öffnet den Einkaufsladen und startet das Bezahl-Minispiel.
  Future<void> minigameStarten(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('ort_karte_einkaufsladen')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('ort_screen_einkaufsladen')), findsOneWidget);
    expect(find.byKey(Key('spiel_karte_${EinkaufsladenBezahlen.idWert}')),
        findsOneWidget,
        reason: 'Im Ort Einkaufsladen liegt die Startkarte des Minispiels.');

    await tester.tap(
        find.byKey(Key('spiel_karte_${EinkaufsladenBezahlen.idWert}')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byKey(Key('spiel_screen_${EinkaufsladenBezahlen.idWert}')),
        findsOneWidget);
  }

  group('AP6 – LadenKasse (reine Logik)', () {
    test('Schublade: Zerlegung plus eine Ablenk-Münze darüber', () {
      expect(LadenKasse.schubladeFuer(150), [200, 100, 50]);
      expect(LadenKasse.schubladeFuer(100), [200, 100]);
      expect(LadenKasse.schubladeFuer(50), [100, 50]);
      expect(LadenKasse.schubladeFuer(30), [50, 20, 10]);
    });

    test('Ablenk-Münze ist immer größer als das ganze Wechselgeld', () {
      for (final cent in [1, 5, 30, 50, 80, 100, 150]) {
        expect(LadenKasse.ablenkStueck(cent), greaterThan(cent));
        expect(Geld.istBekannt(LadenKasse.ablenkStueck(cent)), isTrue);
      }
    });

    test('Wechselgeld ohne Ablenk-Münze geht immer exakt auf', () {
      for (final cent in [10, 30, 50, 80, 100, 150, 230]) {
        final schublade = LadenKasse.schubladeFuer(cent);
        final ablenk = LadenKasse.ablenkStueck(cent);
        expect(
          schublade.where((s) => s != ablenk).fold(0, (a, b) => a + b),
          cent,
          reason: 'Zerlegung von $cent Cent muss ohne Ablenk-Münze aufgehen.',
        );
      }
    });

    test('jeder Beutel jedes Katalog-Eintrags reicht für den Preis (AP7)', () {
      for (final ware in EinkaufsladenRegeln.katalog.values.expand((w) => w)) {
        expect(
          ware.beutelCent.fold(0, (a, b) => a + b),
          greaterThanOrEqualTo(ware.preisCent),
          reason: 'Beutel von ${ware.name} muss den Preis decken.',
        );
      }
      expect(
        EinkaufsladenRegeln.katalog[Altersstufe.jahr8bis9]!
            .map((w) => w.preisCent),
        [150, 220, 550],
        reason: 'Preise der mittleren Stufe: Apfel 1,50 €, Malbuch 2,20 €, '
            'Ball 5,50 € (Annahme A2: 1–10 €).',
      );
    });
  });

  group('AP6 – Ware wählen und bezahlen (AK17)', () {
    testWidgets('Ware antippen und mit passenden Münzen genau bezahlen',
        (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await weltOeffnen(tester,
          persistenz: persistenz, sound: sound, sprache: sprache);
      await minigameStarten(tester);

      // Phase 1: drei Waren mit Preisschild (Münz-Reihe + Preis).
      expect(find.byKey(const Key('phase_ware')), findsOneWidget);
      for (final id in const ['apfel', 'malbuch', 'ball']) {
        expect(find.byKey(Key('ware_$id')), findsOneWidget);
        expect(find.byKey(Key('preis_$id')), findsOneWidget);
      }

      // Malbuch wählen: Beutel [2 €, 50 ct, 20 ct], Preis 2,20 € (AP7,
      // mittlere Stufe).
      await tester.tap(find.byKey(const Key('ware_malbuch')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('phase_bezahlen')), findsOneWidget);
      expect(find.byKey(const Key('ware_gewaehlt')), findsOneWidget);
      expect(find.text('Malbuch'), findsWidgets,
          reason: 'Die gewählte Ware bleibt sichtbar.');

      // 2 € auf die Kasse: Rest-Zähler zählt auf 0,20 € runter.
      await ziehe(tester, find.byKey(const Key('geldstueck_200')),
          find.byKey(const Key('kasse')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.text('noch 0,20 €'), findsOneWidget,
          reason: 'Der Rest-Zähler zeigt den offenen Betrag.');
      expect(sound.hatGespielt(SoundEffekt.muenze), isTrue);

      // 20 ct hinterher: genau bezahlt – Belohnung ohne Wechselgeld-Phase.
      await ziehe(tester, find.byKey(const Key('geldstueck_20')),
          find.byKey(const Key('kasse')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('phase_wechselgeld')), findsNothing);
      expect(find.byKey(const Key('belohnung')), findsOneWidget,
          reason: 'Genau bezahlt: Der Einkauf ist sofort geschafft.');
    });
  });

  group('AP6 – Zu viel gezahlt: Wechselgeld (AK18)', () {
    testWidgets('Wechselgeld aus der Schublade zurückholen', (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await weltOeffnen(tester,
          persistenz: persistenz, sound: sound, sprache: sprache);
      await minigameStarten(tester);

      // Ball (5,50 €) mit 5 € und 2 € bezahlen: Beutel [5 €, 2 €, 1 €] (AP7,
      // mittlere Stufe) – 7,00 € sind zu viel.
      await tester.tap(find.byKey(const Key('ware_ball')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(tester, find.byKey(const Key('geldstueck_500')),
          find.byKey(const Key('kasse')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(tester, find.byKey(const Key('geldstueck_200')),
          find.byKey(const Key('kasse')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(find.byKey(const Key('phase_wechselgeld')), findsOneWidget,
          reason: 'Zu viel gezahlt führt zur Wechselgeld-Phase.');
      // Schublade: 1,50 € Wechselgeld (1 € + 50 ct) + Ablenk-Münze 2 €.
      expect(find.byKey(const Key('schublade_200')), findsOneWidget);
      expect(find.byKey(const Key('schublade_100')), findsOneWidget);
      expect(find.byKey(const Key('schublade_50')), findsOneWidget);
      expect(find.text('noch 1,50 €'), findsOneWidget,
          reason: 'Der Rest-Zähler zeigt das offene Wechselgeld.');

      await ziehe(tester, find.byKey(const Key('schublade_100')),
          find.byKey(const Key('wechselgeld_fach')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.text('noch 0,50 €'), findsOneWidget,
          reason: 'Jede zurückgenommene Münze zählt den Rest herunter.');

      await ziehe(tester, find.byKey(const Key('schublade_50')),
          find.byKey(const Key('wechselgeld_fach')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('belohnung')), findsOneWidget,
          reason: 'Vollständiges Wechselgeld schließt den Einkauf ab.');
    });
  });

  group('AP6 – Anleitung ohne Lesekenntnisse (AK19)', () {
    testWidgets('Kosmo liest jede Phase vor, daneben steht die Demo als Bild',
        (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      final sprache = FakeSpeechService();
      await weltOeffnen(tester,
          persistenz: persistenz,
          sound: FakeSoundService(),
          sprache: sprache);
      await minigameStarten(tester);

      expect(sprache.hatGesprochen(KosmoTexte.einkaufsladenWaehlen), isTrue,
          reason: 'Die Warenwahl-Anleitung muss vorgelesen werden.');
      expect(find.byKey(const Key('anleitung_demo')), findsOneWidget);
      expect(find.byKey(const Key('companion_vorlesen')), findsOneWidget);

      await tester.tap(find.byKey(const Key('ware_apfel')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(sprache.hatGesprochen(KosmoTexte.einkaufsladenBezahlen), isTrue,
          reason: 'Die Bezahl-Anleitung muss vorgelesen werden.');

      await ziehe(tester, find.byKey(const Key('geldstueck_200')),
          find.byKey(const Key('kasse')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
          sprache.hatGesprochen(KosmoTexte.einkaufsladenWechselgeld), isTrue,
          reason: 'Die Wechselgeld-Anleitung muss vorgelesen werden.');
      expect(find.byKey(const Key('anleitung_demo')), findsOneWidget,
          reason: 'Auch die Wechselgeld-Phase zeigt die Demo als Bild.');
    });
  });

  group('AP6 – Freundliche Fehler (AK20)', () {
    testWidgets('Zu viel Wechselgeld wird erklärt, nichts wird abgezogen',
        (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await weltOeffnen(tester,
          persistenz: persistenz, sound: sound, sprache: sprache);
      await minigameStarten(tester);

      // Ball (5,50 €) mit 5 € und 2 € bezahlen (AP7, mittlere Stufe): 7,00 €
      // sind zu viel – Schublade mit 1,50 € Wechselgeld + Ablenk-Münze 2 €.
      await tester.tap(find.byKey(const Key('ware_ball')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(tester, find.byKey(const Key('geldstueck_500')),
          find.byKey(const Key('kasse')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(tester, find.byKey(const Key('geldstueck_200')),
          find.byKey(const Key('kasse')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      // Falsch: die 2-€-Münze ist mehr Wechselgeld als die 1,50 €.
      await ziehe(tester, find.byKey(const Key('schublade_200')),
          find.byKey(const Key('wechselgeld_fach')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(sprache.hatGesprochen(KosmoTexte.einkaufsladenTippZuViel), isTrue,
          reason: 'Kosmo erklärt den Fehler freundlich per Sprachausgabe.');
      expect(sound.hatGespielt(SoundEffekt.hinweis), isTrue);
      expect(find.byKey(const Key('schublade_200')), findsOneWidget,
          reason: 'Die zu große Münze bleibt liegen und ist wieder ziehbar.');
      expect(find.text('noch 1,50 €'), findsOneWidget,
          reason: 'Am Rest-Zähler ändert der Fehlversuch nichts.');

      // Der Spielstand hat sich nicht verändert (kein Abzug).
      var stand = await GameState.laden(persistenz);
      expect(stand.sterne, 0);
      expect(stand.xp, 0);
      expect(stand.taschengeldCent, 200);

      // Sofort richtig weiter: 1 € + 50 ct – mit einem Fehler gibt es 2 Sterne.
      await ziehe(tester, find.byKey(const Key('schublade_100')),
          find.byKey(const Key('wechselgeld_fach')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(tester, find.byKey(const Key('schublade_50')),
          find.byKey(const Key('wechselgeld_fach')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(symbol(Symbol.stern), findsNWidgets(2));
    });

    testWidgets(
        'Nimmt das Kind zweimal zu viel Wechselgeld, spricht Kosmo den Tipp beide Mal (AK21)',
        (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await weltOeffnen(tester,
          persistenz: persistenz, sound: sound, sprache: sprache);
      await minigameStarten(tester);

      // Ball (5,50 €) mit 5 € und 2 € bezahlen (AP7, mittlere Stufe): 7,00 €
      // sind zu viel – Schublade mit 1,50 € Wechselgeld + Ablenk-Münze 2 €.
      await tester.tap(find.byKey(const Key('ware_ball')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(tester, find.byKey(const Key('geldstueck_500')),
          find.byKey(const Key('kasse')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(tester, find.byKey(const Key('geldstueck_200')),
          find.byKey(const Key('kasse')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      // Nur die Tipps zählen – Anleitungen und Begrüßung nicht.
      int tipps() => sprache.aufrufe
          .where((t) => t == KosmoTexte.einkaufsladenTippZuViel)
          .length;
      expect(tipps(), 0, reason: 'Noch wurde kein Wechselgeld genommen.');

      // Falsch: die 2-€-Münze ist mehr Wechselgeld als die 1,50 €.
      await ziehe(tester, find.byKey(const Key('schublade_200')),
          find.byKey(const Key('wechselgeld_fach')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(tipps(), 1, reason: 'Der erste Fehler wird einmal vorgelesen.');

      // Derselbe Fehler gleich noch einmal.
      await ziehe(tester, find.byKey(const Key('schublade_200')),
          find.byKey(const Key('wechselgeld_fach')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        tipps(),
        2,
        reason: 'Macht das Kind denselben Fehler zweimal hintereinander, '
            'spricht Kosmo den Tipp beide Mal.',
      );
      expect(sound.abgespielt.where((s) => s == SoundEffekt.hinweis).length, 2,
          reason: 'Auch der Hinweis-Sound kommt bei jedem Fehlversuch.');
      expect(find.byKey(const Key('schublade_200')), findsOneWidget,
          reason: 'Die zu große Münze bleibt weiter ziehbar.');
      expect(find.text('noch 1,50 €'), findsOneWidget,
          reason: 'Am Rest-Zähler ändert die Wiederholung nichts.');

      // Richtig weiter: Der Tipp weicht der Anleitung, die Münze kommt zurück.
      await ziehe(tester, find.byKey(const Key('schublade_100')),
          find.byKey(const Key('wechselgeld_fach')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        sprache.aufrufe.last,
        KosmoTexte.einkaufsladenWechselgeld,
        reason: 'Nach dem richtigen Zug liest Kosmo wieder die Anleitung vor.',
      );
      expect(find.text('noch 0,50 €'), findsOneWidget);

      // Kein Abzug durch die Wiederholung: Es war und bleibt ein Fehler
      // weniger als zwei – zwei Fehlversuche geben weiterhin zwei Sterne.
      await ziehe(tester, find.byKey(const Key('schublade_50')),
          find.byKey(const Key('wechselgeld_fach')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(symbol(Symbol.stern), findsNWidgets(2),
          reason: 'Zwei Fehlversuche geben wie bisher zwei Sterne.');
    });
  });

  group('AP6 – Belohnung sofort (AK21)', () {
    testWidgets('Sterne, XP und Geld mit Animation, Sound und Sicherung',
        (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await weltOeffnen(tester,
          persistenz: persistenz, sound: sound, sprache: sprache);
      await minigameStarten(tester);

      // Ball (5,50 €) mit 5 € und 2 € bezahlen (AP7, mittlere Stufe): 7,00 €
      // sind zu viel – Schublade mit 1,50 € Wechselgeld + Ablenk-Münze 2 €.
      await tester.tap(find.byKey(const Key('ware_ball')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(tester, find.byKey(const Key('geldstueck_500')),
          find.byKey(const Key('kasse')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(tester, find.byKey(const Key('geldstueck_200')),
          find.byKey(const Key('kasse')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(tester, find.byKey(const Key('schublade_100')),
          find.byKey(const Key('wechselgeld_fach')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(tester, find.byKey(const Key('schublade_50')),
          find.byKey(const Key('wechselgeld_fach')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(find.byKey(const Key('belohnung')), findsOneWidget);
      expect(sound.hatGespielt(SoundEffekt.erfolg), isTrue,
          reason: 'Der Erfolgs-Jingle muss spielen (AK21).');
      expect(sprache.hatGesprochen(KosmoTexte.belohnung), isTrue);
      expect(find.byKey(const Key('belohnung_xp')), findsOneWidget);
      expect(find.byKey(const Key('belohnung_geld')), findsOneWidget);
      expect(symbol(Symbol.stern), findsNWidgets(3),
          reason: 'Ohne Fehlversuch gibt es drei Sterne.');

      // Der Spielstand steht sofort – auch gesichert (Anforderung 13).
      final stand = await GameState.laden(persistenz);
      expect(stand.xp, EinkaufsladenBezahlen.belohnungXp);
      expect(stand.taschengeldCent, 200 + EinkaufsladenBezahlen.belohnungCent);
      expect(stand.sterne, 3);

      // Weiter führt zurück in den Ort Einkaufsladen.
      await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('ort_screen_einkaufsladen')), findsOneWidget);
      expect(
          find.byKey(Key('spiel_screen_${EinkaufsladenBezahlen.idWert}')),
          findsNothing);
    });
  });

  group('AP6 – Zurück aus dem Minispiel (AK9)', () {
    testWidgets('Der Haus-Button führt vor dem Ende zurück in den Ort',
        (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      await weltOeffnen(tester,
          persistenz: persistenz,
          sound: FakeSoundService(),
          sprache: FakeSpeechService());
      await minigameStarten(tester);

      await tester.tap(find.byKey(const Key('spiel_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('ort_screen_einkaufsladen')), findsOneWidget);

      // Ohne Abschluss bleibt der Spielstand unverändert.
      final stand = await GameState.laden(persistenz);
      expect(stand.xp, 0);
      expect(stand.sterne, 0);
      expect(stand.taschengeldCent, 200);
    });
  });

  // Issue „Spielstand sicher speichern, Fehlerberichte schlanker, Tests
  // schneller“, AP5 – Eine Münze nur mit einem Finger ziehen (AK10): Ein
  // Geldstück reagiert nur auf einen Finger gleichzeitig. Mit zwei Fingern
  // auf derselben Münze starteten früher zwei Zieh-Avatare, und beide zählten
  // beim Loslassen über der Kasse – die 2-€-Münze bezahlte 4 €.
  group('AP5 – Eine Münze nur mit einem Finger ziehen (AK10)', () {
    for (final zweiterWaehrendDesZugs in [false, true]) {
      testWidgets(
          'Dieselbe Münze mit zwei Fingern gleichzeitig auf die Kasse gezogen zählt genau eine Zahlung – 2 € bleiben 2 €'
          '${zweiterWaehrendDesZugs ? ', auch wenn der zweite Finger erst während des Zugs aufsetzt' : ''} (AK10)',
          (tester) async {
        alsTablet(tester);
        final persistenz = InMemoryPersistence();
        final sound = FakeSoundService();
        await weltOeffnen(tester,
            persistenz: persistenz,
            sound: sound,
            sprache: FakeSpeechService());
        await minigameStarten(tester);

        // Ball (5,50 €), Beutel [5 €, 2 €, 1 €] (AP7, mittlere Stufe): die
        // 2-€-Münze mit zwei Fingern gleichzeitig auf die Kasse ziehen.
        await tester.tap(find.byKey(const Key('ware_ball')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('phase_bezahlen')), findsOneWidget);

        await zieheMitZweiFingern(
          tester,
          find.byKey(const Key('geldstueck_200')),
          find.byKey(const Key('kasse')),
          zweiterWaehrendDesZugs: zweiterWaehrendDesZugs,
        );

        expect(
          find.descendant(
            of: find.byKey(const Key('kasse_bezahlt')),
            matching: find.text('2,00 €'),
          ),
          findsOneWidget,
          reason: 'AK10: Die Kasse zählt die Münze genau einmal – 2 € bleiben '
              '2 €, nicht 4 €.',
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('kasse_rest')),
            matching: find.text('noch 3,50 €'),
          ),
          findsOneWidget,
          reason: 'Rest-Zähler: 5,50 € Preis minus 2,00 € gezahlt.',
        );
        expect(
          find.byKey(const Key('phase_bezahlen')),
          findsOneWidget,
          reason: '2,00 € sind noch nicht zu viel – keine Wechselgeld-Phase.',
        );
        expect(
          find.byKey(const Key('phase_wechselgeld')),
          findsNothing,
          reason: 'Keine Wechselgeld-Phase – die doppelte Zahlung stünde im '
              'Rest-Zähler (1,50 € statt 3,50 €) und in der Kasse (4,00 €).',
        );
        expect(
          find.byKey(const Key('geldstueck_200')),
          findsNothing,
          reason: 'Die Münze liegt einmal in der Kasse, nicht mehr im Beutel.',
        );
        expect(
          find.byKey(const Key('geldstueck_500')),
          findsOneWidget,
          reason: 'Die 5-€-Münze bleibt im Beutel.',
        );
        expect(
          sound.abgespielt.where((e) => e == SoundEffekt.muenze),
          hasLength(1),
          reason: 'AK10: Ein Münz-Klang für genau eine Zahlung.',
        );

        // Auch die zweite Münze mit zwei Fingern: 2,00 € + 5,00 € = 7,00 €,
        // die Schublade öffnet mit genau 1,50 € Wechselgeld.
        await zieheMitZweiFingern(tester, find.byKey(const Key('geldstueck_500')),
            find.byKey(const Key('kasse')));
        expect(
          find.byKey(const Key('phase_wechselgeld')),
          findsOneWidget,
          reason: '7,00 € für 5,50 €: Die Wechselgeld-Phase öffnet sich.',
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('wechselgeld_rest')),
            matching: find.text('noch 1,50 €'),
          ),
          findsOneWidget,
          reason: 'AK10: Wechselgeld genau 1,50 € – mit einer doppelten '
              '5-€-Zahlung (12,00 €) wären es 6,50 €.',
        );

        // Die Runde lässt sich normal abschließen: 1 € und 50 ct zurückholen.
        await ziehe(tester, find.byKey(const Key('schublade_100')),
            find.byKey(const Key('wechselgeld_fach')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await ziehe(tester, find.byKey(const Key('schublade_50')),
            find.byKey(const Key('wechselgeld_fach')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('belohnung')),
          findsOneWidget,
          reason: 'Der Einkauf endet nach den Zwei-Finger-Zahlungen in der '
              'Belohnung.',
        );
        final stand = await GameState.laden(persistenz);
        expect(
          stand.xp,
          EinkaufsladenBezahlen.belohnungXp,
          reason: 'Die Belohnung landet genau einmal im Spielstand.',
        );
        expect(stand.taschengeldCent, 200 + EinkaufsladenBezahlen.belohnungCent);
        expect(stand.sterne, 3, reason: 'Kein Fehlversuch: drei Sterne.');
      });
    }
  });
}


/// Minispiel „Geldstadt: Münzen und Scheine“ (AP5, AK13–AK16).
///
/// Gespielt wie von einem Kind: App öffnen → Charakter erstellen → in der
/// Spielwelt die Geldstadt antippen → Startkarte des Minispiels antippen →
/// Geldstücke in die Kisten ziehen (Phase 1) → ins Regal sortieren (Phase 2) →
/// Belohnung erhalten → zurück in den Ort.
///
/// Die Fake-Services weisen Sprachausgabe (AK14/15) und Soundeffekte (AK16)
/// nach; die In-Memory-Persistenz den sofort gesicherten Fortschritt.

void gruppeGeldstadtSortieren() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Jeder Test beginnt mit Aufgaben-Set 1 (deterministisch).
  setUp(GeldstadtSortieren.rundeZuruecksetzen);

  /// Tablet-Format der Zielgeräte (Landscape, ~10 Zoll).
  void alsTablet(WidgetTester tester) {
    tester.view.physicalSize = const Size(2560, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> appStarten(
    WidgetTester tester, {
    required InMemoryPersistence persistenz,
    required FakeSoundService sound,
    required FakeSpeechService sprache,
  }) async {
    await tester.pumpWidget(MuenzRaketeApp(
      sound: sound,
      sprache: sprache,
      persistenz: persistenz,
    ));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Erster Start: Charakter kurz gestalten und in die Spielwelt starten.
  Future<void> weltOeffnen(WidgetTester tester,
      {required InMemoryPersistence persistenz,
      required FakeSoundService sound,
      required FakeSpeechService sprache}) async {
    await appStarten(tester,
        persistenz: persistenz, sound: sound, sprache: sprache);
    await tester.tap(find.byKey(const Key('start_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    // Altersabfrage (AP2) – Alter 8: die mittlere Stufe (Annahme A2), mit
    // deren Werten die Abläufe dieser Datei spielen (AP7): Einkaufsladen mit
    // Apfel 1,50 €, Malbuch 2,20 €, Ball 5,50 €; Geldstadt-Set 1 mit
    // 50 ct, 1 €, 5 €, 10 €; Sparabenteuer 2,80 € aus 2 €, 50, 20, 10 ct.
    await alterBeantworten(tester, 8);
    expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
  }

  /// Zieht per Drag-and-drop das gefundene Stück [von] auf das Ziel [zu].
  Future<void> ziehe(WidgetTester tester, Finder von, Finder zu) async {
    final start = tester.getCenter(von);
    final ziel = tester.getCenter(zu);
    await tester.dragFrom(start, ziel - start);
  }

  /// Öffnet die Geldstadt und startet das Sortier-Minispiel (Set 1 der
  /// mittleren Stufe, AP7: 50 Cent, 1 Euro, 5-Euro-Schein, 10-Euro-Schein).
  Future<void> minigameStarten(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('ort_screen_geldstadt')), findsOneWidget);
    expect(find.byKey(Key('spiel_karte_${GeldstadtSortieren.idWert}')),
        findsOneWidget,
        reason: 'Im Ort Geldstadt liegt die Startkarte des Minispiels.');

    await tester.tap(find.byKey(Key('spiel_karte_${GeldstadtSortieren.idWert}')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byKey(Key('spiel_screen_${GeldstadtSortieren.idWert}')),
        findsOneWidget);
  }

  group('AP5 – Minispiel Geldstadt: Zuordnen und Sortieren (AK13)', () {
    testWidgets('Münzen und Scheine per Drag-and-drop zuordnen und sortieren',
        (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await weltOeffnen(tester,
          persistenz: persistenz, sound: sound, sprache: sprache);
      await minigameStarten(tester);

      // Phase 1: Kisten zeigen Beispiel-Stück und Wertzahl (AK13) – Set 1 der
      // mittleren Stufe (AP7): 50 ct, 1 €, 5 €, 10 €.
      expect(find.byKey(const Key('phase_zuordnen')), findsOneWidget);
      for (final cent in [50, 100, 500, 1000]) {
        expect(find.byKey(Key('kiste_$cent')), findsOneWidget,
            reason: 'Kiste für $cent Cent muss sichtbar sein.');
        expect(find.byKey(Key('geldstueck_$cent')), findsOneWidget,
            reason: 'Spielstück $cent Cent muss ziehbar sein.');
      }

      // Richtig zugeordnet: 50 ct → Kiste 50, 1 € → Kiste 100, 5 € → Kiste 500.
      await ziehe(tester, find.byKey(const Key('geldstueck_50')),
          find.byKey(const Key('kiste_50')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byType(Draggable<int>), findsNWidgets(3),
          reason: 'Richtig zugeordnetes Stück verschwindet aus der Reihe.');

      await ziehe(tester, find.byKey(const Key('geldstueck_100')),
          find.byKey(const Key('kiste_100')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byType(Draggable<int>), findsNWidgets(2));
      expect(sound.hatGespielt(SoundEffekt.muenze), isTrue,
          reason: 'Jede richtige Zuordnung klingt (Münz-Klirren).');

      await ziehe(tester, find.byKey(const Key('geldstueck_500')),
          find.byKey(const Key('kiste_500')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      // Das letzte Stück wechselt in Phase 2 – dieselben Stücke kommen zum
      // Sortieren wieder (neue Reihe im Regal).
      await ziehe(tester, find.byKey(const Key('geldstueck_1000')),
          find.byKey(const Key('kiste_1000')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('phase_sortieren')), findsOneWidget,
          reason: 'Nach der Zuordnung folgt das Sortieren.');

      // Phase 2: Regal mit aufsteigenden Fächern – Sortieren nach Wert.
      for (var i = 0; i < 4; i++) {
        expect(find.byKey(Key('fach_$i')), findsOneWidget);
      }

      // Fach 0 nimmt den kleinsten Wert (50), dann 100, 500 und 1000.
      await ziehe(tester, find.byKey(const Key('geldstueck_50')),
          find.byKey(const Key('fach_0')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(tester, find.byKey(const Key('geldstueck_100')),
          find.byKey(const Key('fach_1')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byType(Draggable<int>), findsNWidgets(2),
          reason: 'Gelegte Stücke liegen dauerhaft im Regal.');

      await ziehe(tester, find.byKey(const Key('geldstueck_500')),
          find.byKey(const Key('fach_2')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(tester, find.byKey(const Key('geldstueck_1000')),
          find.byKey(const Key('fach_3')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byType(Draggable<int>), findsNothing,
          reason: 'Alle Stücke liegen im Regal.');
      expect(find.byKey(const Key('belohnung')), findsOneWidget,
          reason: 'Nach dem Sortieren feiert das Belohnungs-Overlay.');
    });
  });

  group('AP5 – Anleitung ohne Lesekenntnisse (AK14)', () {
    testWidgets('Kosmo liest die Anleitung vor, daneben steht die Demo als Bild',
        (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      final sprache = FakeSpeechService();
      await weltOeffnen(tester,
          persistenz: persistenz,
          sound: FakeSoundService(),
          sprache: sprache);
      await minigameStarten(tester);

      expect(sprache.hatGesprochen(KosmoTexte.geldstadtZuordnen), isTrue,
          reason: 'Die Zuordnen-Anleitung muss vorgelesen werden.');
      expect(find.text(KosmoTexte.geldstadtZuordnen), findsOneWidget);
      expect(find.byKey(const Key('anleitung_demo')), findsOneWidget,
          reason: 'Neben dem Text steht die Anleitung als Piktogramm-Demo.');
      expect(find.byKey(const Key('companion_vorlesen')), findsOneWidget,
          reason: 'Das Lautsprecher-Symbol zeigt die Vorlesefunktion an.');
    });
  });

  group('AP5 – Freundliche Fehler (AK15)', () {
    testWidgets('Falsche Zuordnung wird erklärt, nichts wird abgezogen',
        (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await weltOeffnen(tester,
          persistenz: persistenz, sound: sound, sprache: sprache);
      await minigameStarten(tester);

      // Falsch: 10 Cent in die 2-Euro-Kiste.
      await ziehe(tester, find.byKey(const Key('geldstueck_50')),
          find.byKey(const Key('kiste_100')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(sprache.hatGesprochen(KosmoTexte.geldstadtTippKiste), isTrue,
          reason: 'Kosmo erklärt den Fehler freundlich per Sprachausgabe.');
      expect(find.byKey(const Key('geldstueck_50')), findsOneWidget,
          reason: 'Das Stück kommt zurück und kann sofort wieder gezogen '
              'werden (keine Bestrafung).');
      expect(sound.hatGespielt(SoundEffekt.hinweis), isTrue);

      // Der Spielstand hat sich nicht verändert (kein Abzug).
      var stand = await GameState.laden(persistenz);
      expect(stand.sterne, 0);
      expect(stand.xp, 0);
      expect(stand.taschengeldCent, 200);
    });

    testWidgets(
        'Legt das Kind dieselbe falsche Zuordnung zweimal, spricht Kosmo den Tipp beide Mal (AK21)',
        (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await weltOeffnen(tester,
          persistenz: persistenz, sound: sound, sprache: sprache);
      await minigameStarten(tester);

      // Nur die Tipps zählen – Anleitungen und Begrüßung nicht.
      int tipps() => sprache.aufrufe
          .where((t) => t == KosmoTexte.geldstadtTippKiste)
          .length;
      expect(tipps(), 0, reason: 'Noch wurde falsch zugeordnet.');

      // Falsch: 10 Cent in die 2-Euro-Kiste.
      await ziehe(tester, find.byKey(const Key('geldstueck_50')),
          find.byKey(const Key('kiste_100')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(tipps(), 1, reason: 'Der erste Fehler wird einmal vorgelesen.');

      // Derselbe Fehler gleich noch einmal.
      await ziehe(tester, find.byKey(const Key('geldstueck_50')),
          find.byKey(const Key('kiste_100')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        tipps(),
        2,
        reason: 'Macht das Kind denselben Fehler zweimal hintereinander, '
            'spricht Kosmo den Tipp beide Mal.',
      );
      expect(
        find.text(KosmoTexte.geldstadtTippKiste),
        findsOneWidget,
        reason: 'Der Tipp steht weiter in der Blase.',
      );
      expect(sound.abgespielt.where((s) => s == SoundEffekt.hinweis).length, 2,
          reason: 'Auch der Hinweis-Sound kommt bei jedem Fehlversuch.');
      expect(find.byKey(const Key('geldstueck_50')), findsOneWidget,
          reason: 'Das Stück kommt zurück und kann sofort wieder gezogen '
              'werden (keine Bestrafung).');

      // Richtig weiter: Der Tipp weicht der Anleitung, die Kiste nimmt an.
      await ziehe(tester, find.byKey(const Key('geldstueck_50')),
          find.byKey(const Key('kiste_50')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        sprache.aufrufe.last,
        KosmoTexte.geldstadtZuordnen,
        reason: 'Nach dem richtigen Zug liest Kosmo wieder die Anleitung vor.',
      );
      expect(find.byKey(const Key('geldstueck_50')), findsNothing,
          reason: 'Das richtig zugeordnete Stück liegt in seiner Kiste.');

      // Kein Abzug durch die Wiederholung: der Spielstand ist unverändert.
      final stand = await GameState.laden(persistenz);
      expect(stand.sterne, 0);
      expect(stand.xp, 0);
      expect(stand.taschengeldCent, 200);
    });
  });

  group('AP5 – Belohnung sofort (AK16)', () {
    testWidgets('Sterne, XP und Geld mit Animation, Sound und sofortiger Sicherung',
        (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await weltOeffnen(tester,
          persistenz: persistenz, sound: sound, sprache: sprache);
      await minigameStarten(tester);

      // Ein Fehlversuch → danach alles richtig: 2 Sterne (Entwurf: Balancing).
      await ziehe(tester, find.byKey(const Key('geldstueck_50')),
          find.byKey(const Key('kiste_100')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      for (final cent in [50, 100, 500, 1000]) {
        await ziehe(tester, find.byKey(Key('geldstueck_$cent')),
            find.byKey(Key('kiste_$cent')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
      }
      for (final (i, cent) in [50, 100, 500, 1000].indexed) {
        await ziehe(
            tester, find.byKey(Key('geldstueck_$cent')), find.byKey(Key('fach_$i')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
      }

      // Overlay feiert: Jingle, Stimme, Sterne, Zähler, Weiter-Button.
      expect(find.byKey(const Key('belohnung')), findsOneWidget);
      expect(sound.hatGespielt(SoundEffekt.erfolg), isTrue,
          reason: 'Der Erfolgs-Jingle muss spielen (AK16).');
      expect(sprache.hatGesprochen(KosmoTexte.belohnung), isTrue);
      expect(symbol(Symbol.stern), findsNWidgets(2),
          reason: 'Ein Fehlversuch ergibt zwei Sterne.');
      expect(symbol(Symbol.sternLeer), findsOneWidget);
      expect(find.byKey(const Key('belohnung_xp')), findsOneWidget);
      expect(find.byKey(const Key('belohnung_geld')), findsOneWidget);
      expect(find.byKey(const Key('belohnung_weiter_button')), findsOneWidget);

      // Der Spielstand steht sofort – auch gesichert (Anforderung 13).
      final stand = await GameState.laden(persistenz);
      expect(stand.xp, GeldstadtSortieren.belohnungXp);
      expect(stand.taschengeldCent, 200 + GeldstadtSortieren.belohnungCent);
      expect(stand.sterne, 2);

      // Weiter führt zurück in den Ort Geldstadt.
      await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('ort_screen_geldstadt')), findsOneWidget);
      expect(
          find.byKey(Key('spiel_screen_${GeldstadtSortieren.idWert}')),
          findsNothing);
    });

    testWidgets('Ohne jeden Fehler gibt es drei Sterne', (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      await weltOeffnen(tester,
          persistenz: persistenz,
          sound: FakeSoundService(),
          sprache: FakeSpeechService());
      await minigameStarten(tester);

      for (final cent in [50, 100, 500, 1000]) {
        await ziehe(tester, find.byKey(Key('geldstueck_$cent')),
            find.byKey(Key('kiste_$cent')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
      }
      for (final (i, cent) in [50, 100, 500, 1000].indexed) {
        await ziehe(
            tester, find.byKey(Key('geldstueck_$cent')), find.byKey(Key('fach_$i')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
      }

      expect(symbol(Symbol.stern), findsNWidgets(3));
      final stand = await GameState.laden(persistenz);
      expect(stand.sterne, 3);
    });
  });

  group('AP5 – Zurück aus dem Minispiel (AK9)', () {
    testWidgets('Der Haus-Button führt vor dem Ende zurück in den Ort',
        (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      await weltOeffnen(tester,
          persistenz: persistenz,
          sound: FakeSoundService(),
          sprache: FakeSpeechService());
      await minigameStarten(tester);

      await tester.tap(find.byKey(const Key('spiel_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('ort_screen_geldstadt')), findsOneWidget);

      // Ohne Abschluss bleibt der Spielstand unverändert.
      final stand = await GameState.laden(persistenz);
      expect(stand.xp, 0);
      expect(stand.sterne, 0);
    });
  });
}


/// Minispiel „Sparabenteuer“ und Bank-Einzahlung (AP7, AK22–AK26).
///
/// Gespielt wie von einem Kind: App öffnen → Charakter erstellen → in der
/// Spielwelt die Bank antippen → Taschengeld aus dem Geldsack ins Sparschwein
/// ziehen (AK24) → Startkarte des Minispiels → Runden-Münzen in das
/// Sparschwein werfen, bis das Sparziel voll ist (AK22) → Belohnung und Feier
/// (AK23, AK26). Zu große Münzen werden freundlich abgelehnt (AK25).

void gruppeSparabenteuer() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Tablet-Format der Zielgeräte (Landscape, ~10 Zoll).
  void alsTablet(WidgetTester tester) {
    tester.view.physicalSize = const Size(2560, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> appStarten(
    WidgetTester tester, {
    required InMemoryPersistence persistenz,
    required FakeSoundService sound,
    required FakeSpeechService sprache,
  }) async {
    await tester.pumpWidget(MuenzRaketeApp(
      sound: sound,
      sprache: sprache,
      persistenz: persistenz,
    ));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Erster Start: Charakter kurz gestalten und in die Spielwelt starten.
  Future<void> weltOeffnen(
    WidgetTester tester, {
    required InMemoryPersistence persistenz,
    required FakeSoundService sound,
    required FakeSpeechService sprache,
  }) async {
    await appStarten(tester,
        persistenz: persistenz, sound: sound, sprache: sprache);
    await tester.tap(find.byKey(const Key('start_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    // Altersabfrage (AP2) – Alter 8: die mittlere Stufe (Annahme A2), mit
    // deren Werten die Abläufe dieser Datei spielen (AP7): Einkaufsladen mit
    // Apfel 1,50 €, Malbuch 2,20 €, Ball 5,50 €; Geldstadt-Set 1 mit
    // 50 ct, 1 €, 5 €, 10 €; Sparabenteuer 2,80 € aus 2 €, 50, 20, 10 ct.
    await alterBeantworten(tester, 8);
    expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
  }

  /// Zieht per Drag-and-drop das gefundene Stück [von] auf das Ziel [zu].
  Future<void> ziehe(WidgetTester tester, Finder von, Finder zu) async {
    final start = tester.getCenter(von);
    final ziel = tester.getCenter(zu);
    await tester.dragFrom(start, ziel - start);
  }

  /// Öffnet die Bank (Ort mit dem großen Sparschwein).
  Future<void> bankOeffnen(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('ort_karte_bank')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('ort_screen_bank')), findsOneWidget);
  }

  /// Startet in der Bank das Sparabenteuer-Minispiel.
  Future<void> minigameStarten(WidgetTester tester) async {
    await tester.tap(
        find.byKey(Key('spiel_karte_${SparAbenteuerWerfen.idWert}')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byKey(Key('spiel_screen_${SparAbenteuerWerfen.idWert}')),
        findsOneWidget);
  }

  group('AP7 – Runden-Logik (reine Werte)', () {
    test('Die nutzbaren Runden-Münzen summieren genau auf das Runden-Ziel',
        () {
      final nutzbar = SparAbenteuerWerfen.rundenMuenzen
          .where((c) => c <= SparAbenteuerWerfen.rundenZielCent)
          .toList();
      expect(nutzbar, isNotEmpty,
          reason: 'Es muss Münzen geben, die ins Schwein passen.');
      expect(nutzbar.fold(0, (a, b) => a + b),
          SparAbenteuerWerfen.rundenZielCent,
          reason:
              'Ohne die Ablenk-Münze müssen die Runden-Münzen das Ziel exakt '
              'füllen – egal in welcher Reihenfolge.');
      for (final cent in nutzbar) {
        expect(Geld.istBekannt(cent), isTrue);
      }
    });

    test('Die Ablenk-Münze ist größer als das ganze Runden-Ziel', () {
      final ablenk = SparAbenteuerWerfen.rundenMuenzen
          .where((c) => c > SparAbenteuerWerfen.rundenZielCent)
          .toList();
      expect(ablenk, isNotEmpty,
          reason: 'Es braucht eine Münze als freundliche Fehlerquelle (AK25).');
      expect(ablenk.length, 1, reason: 'Genau eine Ablenk-Münze pro Runde.');
    });
  });

  group('AP7 – GameState: Einzahlen und Sparen (AK22/AK24)', () {
    test('zahleEin verschiebt Taschengeld ins Schwein und sichert sofort',
        () async {
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz);
      await stand.zahleEin(150);

      expect(stand.taschengeldCent, 50,
          reason: 'Eingezahltes Geld verlässt das Taschengeld.');
      expect(stand.sparschweinCent, 150,
          reason: 'Eingezahltes Geld liegt im Sparschwein.');
      expect(persistenz.saveCalls, greaterThanOrEqualTo(1),
          reason: 'Jede Änderung wird sofort gesichert (Anforderung 13).');

      final geladen = await GameState.laden(persistenz);
      expect(geladen.sparschweinCent, 150);
      expect(geladen.taschengeldCent, 50);
    });

    test('zahleEin lehnt zu große und nicht-positive Beträge ab', () async {
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz);
      await stand.zahleEin(201);
      await stand.zahleEin(0);
      await stand.zahleEin(-50);

      expect(stand.taschengeldCent, 200);
      expect(stand.sparschweinCent, 0);
    });

    test('insSparschweinLegen erhöht das Sparguthaben ohne Taschengeld',
        () async {
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz);
      await stand.insSparschweinLegen(80);

      expect(stand.sparschweinCent, 80,
          reason: 'Runden-Spielgeld bleibt im Schwein (AK22).');
      expect(stand.taschengeldCent, 200,
          reason: 'Das Spielgeld der Runde kostet kein Taschengeld.');
      expect((await GameState.laden(persistenz)).sparschweinCent, 80);
    });

    test('sparzielErreicht ist erst mit vollem Schwein wahr', () async {
      final stand = GameState(persistenz: InMemoryPersistence());
      expect(stand.sparzielErreicht, isFalse);

      await stand.insSparschweinLegen(499);
      expect(stand.sparzielErreicht, isFalse,
          reason: 'Ein Cent vor dem Ziel ist das Ziel noch nicht erreicht.');

      await stand.insSparschweinLegen(1);
      expect(stand.sparzielErreicht, isTrue);
    });
  });

  group('AP7 – Bank: Einzahlen am Sparschwein (AK24)', () {
    testWidgets(
        'Münze aus dem Geldsack: Kontostand und Füllstand wachsen sofort',
        (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await weltOeffnen(tester,
          persistenz: persistenz, sound: sound, sprache: sprache);
      await bankOeffnen(tester);

      // Startgeld 2,00 € liegt als Münze im Geldsack.
      expect(find.byKey(const Key('geldsack_200')), findsOneWidget);
      expect(find.text('0,00 € / 5,00 €'), findsOneWidget,
          reason: 'Der Kontostand startet bei 0,00 €.');
      expect(find.byKey(const Key('sparschwein')), findsOneWidget);

      await ziehe(tester, find.byKey(const Key('geldsack_200')),
          find.byKey(const Key('sparschwein_einzahlen')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      // Der Kontostand aktualisiert sich sofort (AK24) …
      expect(find.text('2,00 € / 5,00 €'), findsOneWidget);
      expect(find.byKey(const Key('geldsack_leer')), findsOneWidget,
          reason: 'Das ganze Taschengeld ist eingezahlt.');
      // … der Füllstand wächst sichtbar (AK22): 2,00 € von 5,00 €.
      final schwein =
          tester.widget<Sparschwein>(find.byKey(const Key('sparschwein')));
      expect(schwein.fuellstand, closeTo(0.4, 0.001));
      expect(sound.hatGespielt(SoundEffekt.muenze), isTrue,
          reason: 'Jede Einzahlung klirrt.');

      // Und alles ist sofort gesichert (Anforderung 13).
      final stand = await GameState.laden(persistenz);
      expect(stand.sparschweinCent, 200);
      expect(stand.taschengeldCent, 0);
    });

    testWidgets('Das echte Sparziel wird gefeiert (AK23)', (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      // Spielstand mit 5,00 € Taschengeld: Eine Einzahlung reicht ans Ziel.
      await persistenz.save({
        'version': 1,
        'character': const Character().toJson(),
        'taschengeldCent': 500,
        'sparschweinCent': 0,
        'sparzielCent': 500,
        'sterne': 0,
        'xp': 0,
        'outfitFrei': const <String>[],
        'outfitAngelegt': const <String>[],
        'alter': 7, // mit Alter startet die App direkt (AP2)
      });
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await appStarten(tester,
          persistenz: persistenz, sound: sound, sprache: sprache);
      await bankOeffnen(tester);

      expect(find.byKey(const Key('geldsack_500')), findsOneWidget);
      await ziehe(tester, find.byKey(const Key('geldsack_500')),
          find.byKey(const Key('sparschwein_einzahlen')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(find.byKey(const Key('sparziel_feier')), findsOneWidget,
          reason: 'Das Erreichen des Sparziels wird gefeiert (AK23).');
      expect(sound.hatGespielt(SoundEffekt.erfolg), isTrue);
      expect(sprache.hatGesprochen(KosmoTexte.sparzielErreicht), isTrue);

      await tester.tap(find.byKey(const Key('sparziel_feier_weiter')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('sparziel_feier')), findsNothing,
          reason: 'Der Weiter-Button schließt die Feier.');
      expect(find.byKey(const Key('ort_screen_bank')), findsOneWidget,
          reason: 'Die Bank bleibt offen.');
    });

    // Issue „Spielstand sicher speichern …“, AP5 (AK10): Das echte Taschengeld
    // wird durch einen zweiten Finger auf derselben Münze nicht doppelt
    // eingezahlt.
    testWidgets(
        'Dieselbe Münze aus dem Geldsack mit zwei Fingern ins Sparschwein gezahlt: Der Betrag landet genau einmal (AK10)',
        (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      // Spielstand mit 4,00 € Taschengeld (2 €, 2 €): Die zweite Einzahlung
      // derselben Münze würde durchgehen und echtes Geld verschieben.
      await persistenz.save({
        'version': 1,
        'character': const Character().toJson(),
        'taschengeldCent': 400,
        'sparschweinCent': 0,
        'sparzielCent': 500,
        'sterne': 0,
        'xp': 0,
        'outfitFrei': const <String>[],
        'outfitAngelegt': const <String>[],
        'alter': 7, // mit Alter startet die App direkt (AP2)
      });
      final sound = FakeSoundService();
      await appStarten(tester,
          persistenz: persistenz,
          sound: sound,
          sprache: FakeSpeechService());
      await bankOeffnen(tester);
      expect(find.byKey(const Key('geldsack_200')), findsNWidgets(2),
          reason: 'Zwei 2-€-Münzen liegen im Geldsack.');
      expect(find.text('0,00 € / 5,00 €'), findsOneWidget);

      await zieheMitZweiFingern(
        tester,
        find.byKey(const Key('geldsack_200')).first,
        find.byKey(const Key('sparschwein_einzahlen')),
      );

      expect(
        find.text('2,00 € / 5,00 €'),
        findsOneWidget,
        reason: 'AK10: Die 2-€-Münze ist genau einmal im Schwein – 2 € '
            'bleiben 2 €, nicht 4 €.',
      );
      expect(
        find.text('4,00 € / 5,00 €'),
        findsNothing,
        reason: 'AK10: Keine doppelte Einzahlung.',
      );
      expect(
        find.byKey(const Key('geldsack_200')),
        findsOneWidget,
        reason: 'Nur die gezogene Münze ist weg; die zweite 2-€-Münze bleibt.',
      );
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: '2,00 € von 5,00 €: Das Sparziel ist noch nicht erreicht.',
      );

      // Gesichert ist genau das: einmal 2,00 € verschoben.
      final stand = await GameState.laden(persistenz);
      expect(stand.taschengeldCent, 200,
          reason: 'AK10: Das Taschengeld gibt die Münze genau einmal her.');
      expect(stand.sparschweinCent, 200,
          reason: 'AK10: Das Sparschwein bekommt die Münze genau einmal.');
    });
  });

  group('AP7 – Minispiel Sparabenteuer (AK22/AK25/AK26)', () {
    testWidgets(
        'Münzen werfen: Füllstand wächst, Feier und Belohnung kommen sofort',
        (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await weltOeffnen(tester,
          persistenz: persistenz, sound: sound, sprache: sprache);
      await bankOeffnen(tester);

      // Vor dem Start liegt noch nichts im Schwein.
      expect(find.text('0,00 € / 5,00 €'), findsOneWidget);

      await minigameStarten(tester);
      expect(find.byKey(const Key('phase_werfen')), findsOneWidget);
      expect(find.text('noch 2,80 €'), findsOneWidget,
          reason: 'Sparziel der mittleren Stufe (AP7, Annahme A2).');
      expect(find.text('im Schwein: 0,00 €'), findsOneWidget);

      // 10 ct einwerfen: Rest zählt herunter, Füllstand wächst (AK22).
      await ziehe(tester, find.byKey(const Key('geldstueck_10')),
          find.byKey(const Key('sparschwein_einzahlen')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.text('noch 2,70 €'), findsOneWidget);
      expect(find.text('im Schwein: 0,10 €'), findsOneWidget);
      var schwein =
          tester.widget<Sparschwein>(find.byKey(const Key('sparschwein')));
      expect(schwein.fuellstand, closeTo(10 / 280, 0.001),
          reason: 'Der Füllstand wächst mit jedem Wurf sichtbar.');
      expect(sound.hatGespielt(SoundEffekt.muenze), isTrue);

      // 20 ct, 50 ct und 2 € hinterher: Das Runden-Ziel ist voll.
      await ziehe(tester, find.byKey(const Key('geldstueck_20')),
          find.byKey(const Key('sparschwein_einzahlen')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.text('noch 2,50 €'), findsOneWidget);

      await ziehe(tester, find.byKey(const Key('geldstueck_50')),
          find.byKey(const Key('sparschwein_einzahlen')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.text('noch 2,00 €'), findsOneWidget);

      await ziehe(tester, find.byKey(const Key('geldstueck_200')),
          find.byKey(const Key('sparschwein_einzahlen')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      // Feier (AK23) und Belohnung (AK26) erscheinen sofort.
      expect(find.byKey(const Key('belohnung')), findsOneWidget);
      expect(find.byKey(const Key('ziel_erreicht')), findsOneWidget);
      expect(find.byKey(const Key('belohnung_titel')), findsOneWidget);
      expect(sprache.hatGesprochen(KosmoTexte.sparzielErreicht), isTrue,
          reason: 'Das erreichte Sparziel wird mit eigenem Lob gefeiert.');
      expect(symbol(Symbol.stern), findsNWidgets(3),
          reason: 'Ohne Fehlversuch gibt es drei Sterne.');

      // Das gesparte Spielgeld bleibt im echten Schwein (AK22, Entwurf) und
      // die Belohnung (+40 XP, +0,30 €) ist sofort gesichert (AK26).
      final stand = await GameState.laden(persistenz);
      expect(stand.sparschweinCent, SparAbenteuerWerfen.rundenZielCent);
      expect(stand.xp, SparAbenteuerWerfen.belohnungXp);
      expect(stand.taschengeldCent, 200 + SparAbenteuerWerfen.belohnungCent);
      expect(stand.sterne, 3);

      // Weiter führt zurück in die Bank – mit gewachsenem Kontostand.
      await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('ort_screen_bank')), findsOneWidget);
      expect(find.text('2,80 € / 5,00 €'), findsOneWidget,
          reason: 'Das Sparabenteuer-Geld liegt jetzt im echten Schwein.');
    });

    testWidgets('Anleitung ohne Lesekenntnisse: Demo als Bild und vorgelesen',
        (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      final sprache = FakeSpeechService();
      await weltOeffnen(tester,
          persistenz: persistenz,
          sound: FakeSoundService(),
          sprache: sprache);
      await bankOeffnen(tester);
      await minigameStarten(tester);

      expect(sprache.hatGesprochen(KosmoTexte.sparabenteuerAnleitung), isTrue,
          reason: 'Die Anleitung muss vorgelesen werden.');
      expect(find.byKey(const Key('anleitung_demo')), findsOneWidget,
          reason: 'Die Anleitung steht zusätzlich als Bild-Demo.');
      expect(find.byKey(const Key('companion_vorlesen')), findsOneWidget);
      expect(find.byKey(const Key('sparziel_piktogramm')), findsOneWidget,
          reason: 'Das Sparziel ist als Geschenk-Piktogramm erkennbar.');
    });

    testWidgets(
        'Zu große Münze wird freundlich abgelehnt – kein Abzug, sofort weiter',
        (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await weltOeffnen(tester,
          persistenz: persistenz, sound: sound, sprache: sprache);
      await bankOeffnen(tester);
      await minigameStarten(tester);

      // Die 5-€-Münze passt nie in das 2,80-€-Runden-Ziel (AK25).
      await ziehe(tester, find.byKey(const Key('geldstueck_500')),
          find.byKey(const Key('sparschwein_einzahlen')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(sprache.hatGesprochen(KosmoTexte.sparabenteuerTippZuGross), isTrue,
          reason: 'Kosmo erklärt den Fehler freundlich per Sprachausgabe.');
      expect(sound.hatGespielt(SoundEffekt.hinweis), isTrue);
      expect(find.byKey(const Key('geldstueck_500')), findsOneWidget,
          reason: 'Die abgelehnte Münze bleibt liegen und ist wieder ziehbar.');
      expect(find.text('noch 2,80 €'), findsOneWidget,
          reason: 'Am Rest-Zähler ändert der Fehlversuch nichts.');

      // Kein Abzug: Der Spielstand ist unverändert.
      var stand = await GameState.laden(persistenz);
      expect(stand.xp, 0);
      expect(stand.sterne, 0);
      expect(stand.taschengeldCent, 200);
      expect(stand.sparschweinCent, 0);

      // Sofort richtig weiter: 10 + 20 + 50 ct + 2 € – mit einem Fehler
      // 2 Sterne.
      await ziehe(tester, find.byKey(const Key('geldstueck_10')),
          find.byKey(const Key('sparschwein_einzahlen')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(tester, find.byKey(const Key('geldstueck_20')),
          find.byKey(const Key('sparschwein_einzahlen')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(tester, find.byKey(const Key('geldstueck_50')),
          find.byKey(const Key('sparschwein_einzahlen')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await ziehe(tester, find.byKey(const Key('geldstueck_200')),
          find.byKey(const Key('sparschwein_einzahlen')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(find.byKey(const Key('belohnung')), findsOneWidget);
      expect(symbol(Symbol.stern), findsNWidgets(2),
          reason: 'Ein Fehlversuch gibt trotzdem zwei Sterne (Anforderung 14).');
      stand = await GameState.laden(persistenz);
      expect(stand.sparschweinCent, SparAbenteuerWerfen.rundenZielCent);
    });

    testWidgets(
        'Wirft das Kind dieselbe zu große Münze zweimal, spricht Kosmo den Tipp beide Mal (AK21)',
        (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      final sound = FakeSoundService();
      final sprache = FakeSpeechService();
      await weltOeffnen(tester,
          persistenz: persistenz, sound: sound, sprache: sprache);
      await bankOeffnen(tester);
      await minigameStarten(tester);

      // Nur die Tipps zählen – Anleitungen und Begrüßungen nicht.
      int tipps() => sprache.aufrufe
          .where((t) => t == KosmoTexte.sparabenteuerTippZuGross)
          .length;
      expect(tipps(), 0, reason: 'Noch wurde geworfen.');

      // Die 5-€-Münze passt nie in das 2,80-€-Runden-Ziel (AK25) – zum
      // ersten Mal.
      await ziehe(tester, find.byKey(const Key('geldstueck_500')),
          find.byKey(const Key('sparschwein_einzahlen')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(tipps(), 1, reason: 'Der erste Fehler wird einmal vorgelesen.');

      // Derselbe Fehler gleich noch einmal.
      await ziehe(tester, find.byKey(const Key('geldstueck_500')),
          find.byKey(const Key('sparschwein_einzahlen')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        tipps(),
        2,
        reason: 'Macht das Kind denselben Fehler zweimal hintereinander, '
            'spricht Kosmo den Tipp beide Mal.',
      );
      expect(
        find.text(KosmoTexte.sparabenteuerTippZuGross),
        findsOneWidget,
        reason: 'Der Tipp steht weiter in der Blase.',
      );
      expect(sound.abgespielt.where((s) => s == SoundEffekt.hinweis).length, 2,
          reason: 'Auch der Hinweis-Sound kommt bei jedem Fehlversuch.');
      expect(find.byKey(const Key('geldstueck_500')), findsOneWidget,
          reason: 'Die abgelehnte Münze bleibt liegen und ist wieder ziehbar.');
      expect(find.text('noch 2,80 €'), findsOneWidget,
          reason: 'Am Rest-Zähler ändert die Wiederholung nichts.');

      // Richtig weiter: Der Tipp weicht der Anleitung, die Münze bleibt drin.
      await ziehe(tester, find.byKey(const Key('geldstueck_10')),
          find.byKey(const Key('sparschwein_einzahlen')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        sprache.aufrufe.last,
        KosmoTexte.sparabenteuerAnleitung,
        reason: 'Nach dem richtigen Wurf liest Kosmo wieder die Anleitung vor.',
      );
      expect(find.byKey(const Key('geldstueck_10')), findsNothing,
          reason: 'Die 10-ct-Münze liegt im Schwein.');
      expect(find.text('noch 2,70 €'), findsOneWidget);

      // Kein Abzug durch die Wiederholung: Der Spielstand ist unverändert
      // (gesichert wird erst am Ende der Runde).
      final stand = await GameState.laden(persistenz);
      expect(stand.xp, 0);
      expect(stand.sterne, 0);
      expect(stand.taschengeldCent, 200);
      expect(stand.sparschweinCent, 0);
    });

    testWidgets('Haus-Button: vor dem Ende zurück ohne Belohnung (AK9)',
        (tester) async {
      alsTablet(tester);
      final persistenz = InMemoryPersistence();
      await weltOeffnen(tester,
          persistenz: persistenz,
          sound: FakeSoundService(),
          sprache: FakeSpeechService());
      await bankOeffnen(tester);
      await minigameStarten(tester);

      await ziehe(tester, find.byKey(const Key('geldstueck_10')),
          find.byKey(const Key('sparschwein_einzahlen')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(const Key('spiel_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(find.byKey(const Key('ort_screen_bank')), findsOneWidget);
      final stand = await GameState.laden(persistenz);
      expect(stand.sparschweinCent, 0,
          reason: 'Ohne Abschluss bleibt das Runden-Geld draußen.');
      expect(stand.xp, 0);
      expect(stand.sterne, 0);
    });
  });
}


/// Orts-Kachel im Aufbau des Entwurfs `02_welt_*` (UI-Überholung 2, Teil 2 –
/// AP2, Kriterium 8): Name in einer Zeile oben links über die volle
/// Kachelbreite, darunter die Unterzeile, die Grafik unten rechts. Der Name
/// bricht nie mitten im Wort um und wird nie abgeschnitten.

void gruppeAreaTile() {
  /// Kachel einer kleinen Spielwelt (zwei Spalten, zwei Reihen).
  const kachelGroesse = Size(378, 528);

  /// Baut die Kachel mit [name] und [unterzeile] in [groesse]; die Grafik ist
  /// eine 100×50-Box mit Key `grafik`, damit sich ihre Lage messen lässt.
  Future<void> baue(
    WidgetTester tester, {
    required String name,
    String unterzeile = 'Bezahlen lernen',
    Size groesse = kachelGroesse,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: groesse.width,
              height: groesse.height,
              child: AreaTile(
                key: const Key('kachel'),
                name: name,
                unterzeile: unterzeile,
                piktogramm: const SizedBox(
                  key: Key('grafik'),
                  width: 100,
                  height: 50,
                ),
                akzentfarbe: AppColors.blau,
                onTap: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Der gelegte Absatz des Kachelnamens.
  RenderParagraph nameAbsatz(WidgetTester tester) =>
      tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.byKey(const Key('kachel_name')),
          matching: find.byType(RichText),
        ),
      );

  testWidgets(
    'AreaTile zeigt den Namen in einer Zeile oben links über die volle Breite, darunter die Unterzeile, die Grafik unten rechts (AK8)',
    (tester) async {
      await baue(tester, name: 'Einkaufsladen');
      final kachel = tester.getRect(find.byKey(const Key('kachel')));
      final name = tester.getRect(find.byKey(const Key('kachel_name')));
      final unterzeile = tester.getRect(
        find.byKey(const Key('kachel_unterzeile')),
      );
      final grafik = tester.getRect(find.byKey(const Key('grafik')));
      final absatz = nameAbsatz(tester);

      // Name: eine Zeile, Nenngröße, oben links.
      expect(zeilenVon(absatz), 1, reason: 'Der Name steht in einer Zeile.');
      expect(
        absatz.text.style?.fontSize,
        AppText.kachelName.fontSize,
        reason: 'Die Kachel ist breit genug – keine Verkleinerung nötig.',
      );
      expect(
        name.left,
        closeTo(kachel.left + AppSpacing.s16, 0.5),
        reason: 'Der Name beginnt am linken Innenrand.',
      );
      expect(
        name.top,
        closeTo(kachel.top + AppSpacing.s16, 0.5),
        reason: 'Der Name beginnt oben.',
      );
      expect(
        tester
            .renderObject<RenderBox>(find.byKey(const Key('kachel_name')))
            .constraints
            .maxWidth,
        closeTo(kachel.width - AppSpacing.s16 * 2, 0.5),
        reason:
            'Der Name bekommt die volle Kachelbreite – keine Restbreite '
            'neben der Grafik.',
      );

      // Unterzeile: unter dem Namen, links bündig, vollständig.
      expect(find.text('Bezahlen lernen'), findsOneWidget);
      expect(
        unterzeile.top,
        greaterThanOrEqualTo(name.bottom),
        reason: 'Die Unterzeile steht unter dem Namen.',
      );
      expect(
        unterzeile.left,
        closeTo(name.left, 0.5),
        reason: 'Die Unterzeile ist links bündig zum Namen.',
      );

      // Grafik: rechts unten, unter den Texten, mit der Kachel skaliert.
      expect(
        grafik.right,
        closeTo(kachel.right - AppSpacing.s16, 0.5),
        reason: 'Die Grafik endet am rechten Innenrand.',
      );
      expect(
        grafik.bottom,
        closeTo(kachel.bottom - AppSpacing.s16, 0.5),
        reason: 'Die Grafik endet am unteren Innenrand.',
      );
      expect(
        grafik.top,
        greaterThanOrEqualTo(unterzeile.bottom),
        reason: 'Die Grafik beginnt unter der Unterzeile.',
      );
      expect(
        grafik.width,
        greaterThan(100),
        reason:
            'Die Grafik wächst mit der Kachel, statt klein in der Ecke '
            'zu stehen (Nenngröße 100×50).',
      );

      expect(name.overlaps(unterzeile), isFalse);
      expect(name.overlaps(grafik), isFalse);
      expect(unterzeile.overlaps(grafik), isFalse);
    },
  );

  testWidgets('AreaTile ohne Unterzeile zeigt nur Namen und Grafik (AK8)', (
    tester,
  ) async {
    await baue(tester, name: 'Bank', unterzeile: '');
    final name = tester.getRect(find.byKey(const Key('kachel_name')));
    final grafik = tester.getRect(find.byKey(const Key('grafik')));

    expect(
      find.byKey(const Key('kachel_unterzeile')),
      findsNothing,
      reason: 'Leere Unterzeile → keine Zeile.',
    );
    expect(
      grafik.top,
      greaterThanOrEqualTo(name.bottom),
      reason: 'Die Grafik bleibt unter dem Namen.',
    );
    expect(
      grafik.bottom,
      closeTo(
        tester.getRect(find.byKey(const Key('kachel'))).bottom - AppSpacing.s16,
        0.5,
      ),
    );
  });

  testWidgets(
    'AreaTile verkleinert einen langen Namen, statt ihn umzubrechen oder abzuschneiden (AK8)',
    (tester) async {
      // 180 dp breit → 148 dp Innenbreite: Bei 22 dp ist der Name etwa
      // 165 dp breit, bei 18 dp etwa 135 dp – die Verkleinerung landet
      // dazwischen.
      await baue(tester, name: 'Einkaufsladen', groesse: const Size(180, 300));
      final absatz = nameAbsatz(tester);
      final name = tester.getRect(find.byKey(const Key('kachel_name')));

      expect(
        absatz.text.style!.fontSize!,
        lessThan(AppText.kachelName.fontSize!),
        reason: '148 dp Innenbreite reichen bei 22 dp nicht.',
      );
      expect(
        absatz.text.style!.fontSize!,
        greaterThanOrEqualTo(AppText.kachelNameMin),
        reason: 'Nie unter die Mindestgröße.',
      );
      expect(
        zeilenVon(absatz),
        1,
        reason: 'Eine Zeile statt „Einkaufsl / aden“.',
      );
      expect(absatz.didExceedMaxLines, isFalse, reason: 'Keine Ellipse.');
      expect(
        name.right,
        lessThanOrEqualTo(
          tester.getRect(find.byKey(const Key('kachel'))).right -
              AppSpacing.s16 +
              0.5,
        ),
        reason: 'Der Name bleibt in der Kachel.',
      );
    },
  );
}


void main() {
  gruppeAutoScaleText();
  gruppeDialogKarte();
  gruppeEinkaufsladenBezahlen();
  gruppeGeldstadtSortieren();
  gruppeSparabenteuer();
  gruppeAreaTile();
}
