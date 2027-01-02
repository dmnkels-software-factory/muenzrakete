import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderBox, RenderParagraph;
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/fortschritt/freischaltung_regeln.dart';
import 'package:muenzrakete/core/registry/modules.dart';
import 'package:muenzrakete/core/registry/place_registry.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/schaltbar.dart';
import 'package:muenzrakete/core/services/service_scope.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/planeten_karte.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/layout_check.dart';
import '../helfer/pruefgroessen.dart';
import '../helfer/symbol_finder.dart' show bildOhneSymbol;
import '../helfer/alters_abfrage.dart';
import 'helpers/ui_checks.dart';

/// UI-Qualität der Spielwelt-Übersicht (UI-Überholung AP1).
///
/// Geprüft werden die harten Layout-Regeln auf der kleinsten und größten
/// Zielauflösung (1280×800 / 1920×1200), beide im Querformat – so läuft die
/// App auf den Tablets (Issue „Spielstand sicher speichern, …“, AP7):
///
/// - jedes interaktive Element sichtbar, an der Mitte treffbar, ≥ 48×48 dp
/// - keine zwei interaktiven Elemente überlappen sich (paarweiser Rect-Check)
/// - kein `RenderFlex overflowed` / Layout-Fehler
/// - Golden in der Auflösung der Zielgeräte, 1920×1200 (Aktualisieren:
///   `flutter test --update-goldens`); die weitere Prüfgröße vergleicht
///   `test/langsam/goldens_langsam_test.dart` (Issue „Testsuite
///   verschlanken“, AP1)
/// - Ortskacheln im Entwurfsaufbau (AP2), Kosmo-Blase auf voller Breite (AP3)
/// - Fortschritts-Chip im HUD lesbar, 12 dp zwischen getrennten Blöcken
///   (UI-Überholung 2, Teil 2 – AP8, Kriterien 5 und 14)
///
/// Interaktive Elemente der Spielwelt: Zurück-Button, Garderoben-Knopf,
/// Eltern-Knopf „Für Eltern“ (öffnet die Erwachsenen-Sperre vor dem
/// Eltern-Bereich, Issue „Eltern-Bereich mit Erwachsenen-Sperre …“, AP1; er
/// ersetzte den früheren Alters-Knopf `kosmo_knopf`), die Ortskacheln aus
/// der Registry und Kosmos Sprechblase.
/// Das HUD und das Charakter-Mini sind rein lesbar (nicht interaktiv): Die
/// eigene Figur oben rechts ist eine Anzeige, nur der Kleidungs-Knopf daneben
/// öffnet die Garderobe (Issue „Garderobe oben rechts“, Variante A – AK1 bis
/// AK3, eigene Gruppe unten).
/// Dokumentierte Ausnahmen von den 48 dp: keine.
void main() {
  final interaktiv = <String, Finder>{
    'Zurück zum Start': find.byKey(const Key('welt_zurueck_button')),
    'Garderoben-Knopf': find.byKey(const Key('charakter_ankleiden_button')),
    'Eltern-Knopf': find.byKey(const Key('eltern_knopf')),
    'Planet Welt 1': find.byKey(const Key('planet_welt1')),
    'Planet Wunschmond': find.byKey(const Key('planet_wunschmond')),
    'Planet Brauchwas': find.byKey(const Key('planet_brauchwas')),
    'Planet Schnäppchen-Stern': find.byKey(
      const Key('planet_schnaepchenStern'),
    ),
    'Planet Fleißstern': find.byKey(const Key('planet_fleissStern')),
    'Planet Zinsinsel': find.byKey(const Key('planet_zinsinsel')),
    'Planet Herzstern': find.byKey(const Key('planet_herzstern')),
    'Karte Geldstadt': find.byKey(const Key('ort_karte_geldstadt')),
    'Karte Einkaufsladen': find.byKey(const Key('ort_karte_einkaufsladen')),
    'Karte Bank': find.byKey(const Key('ort_karte_bank')),
    'Kosmos Sprechblase': find.byKey(const Key('companion_sprechblase')),
  };

  /// Reine Anzeigen der Kopfzeile: nicht bedienbar, aber weiterhin 48×48 dp
  /// groß an gewohnter Stelle und von keinem interaktiven Element verdeckt.
  final anzeige = <String, Finder>{
    'Charakter-Mini': find.byKey(const Key('charakter_anzeige')),
  };

  /// Startet die App ohne Spielstand und legt mit dem Start-Button direkt
  /// einen Spielstand an – das Kind steht danach in der Spielwelt. Liefert den
  /// Sound-Dienst mit, damit Tests prüfen können, ob ein Tipp etwas ausgelöst
  /// hat.
  Future<FakeSoundService> weltOeffnen(WidgetTester tester) async {
    final sound = FakeSoundService();
    await tester.pumpWidget(
      MuenzRaketeApp(
        sound: sound,
        sprache: FakeSpeechService(),
        persistenz: InMemoryPersistence(),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('start_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await alterBeantworten(tester, 7); // Altersabfrage (AP2)
    expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
    return sound;
  }

  /// Startet die App mit vorhandenem Spielstand ([xp] XP, wie nach einem
  /// Neustart) – das Kind steht direkt in der Spielwelt. Zurück kommt der
  /// Spielstand, mit dem die App läuft (aus dem `ZustandScope`), damit
  /// Belohnungen den echten Screen erreichen.
  Future<GameState> weltMitStand(
    WidgetTester tester, {
    int xp = 0,
    int sterne = 0,
    int taschengeldCent = 200, // Startgeld der App (2,00 €)
  }) async {
    final persistenz = InMemoryPersistence();
    final vorlage = GameState(
      persistenz: persistenz,
      xp: xp,
      sterne: sterne,
      taschengeldCent: taschengeldCent,
    );
    await vorlage.charakterErstellen(const Character());
    await vorlage.alterSetzen(7); // mit Alter: direkter Start (AP2)
    await tester.pumpWidget(
      MuenzRaketeApp(
        sound: FakeSoundService(),
        sprache: FakeSpeechService(),
        persistenz: persistenz,
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
    return tester
        .widget<ZustandScope>(find.byType(ZustandScope).first)
        .notifier!;
  }

  for (final variant in zielAufloesungen) {
    testWidgets('Spielwelt: Bedienbarkeit & Layout — ${variant.name}', (
      tester,
    ) async {
      final waechter = LayoutWaechter();
      alsAufloesung(tester, variant.groesse);
      await weltOeffnen(tester);

      for (final eintrag in interaktiv.entries) {
        pruefeInteraktiv(tester, finder: eintrag.value, name: eintrag.key);
      }
      // Die eigene Figur ist keine Schaltfläche mehr, behält aber Maße und
      // Platz des früheren Knopfs (Issue „Garderobe oben rechts“, Variante A).
      for (final eintrag in anzeige.entries) {
        expect(eintrag.value, findsOneWidget, reason: '${eintrag.key} steht da.');
        final box = tester.renderObject<RenderBox>(eintrag.value);
        expect(
          box.size,
          const Size(AppTouch.min, AppTouch.min),
          reason:
              '${eintrag.key} ist ${box.size.width}×${box.size.height} dp '
              'groß – unverändert 48×48 dp wie bisher.',
        );
      }
      pruefeKeineUeberlappung(tester, interaktiv: {...interaktiv, ...anzeige});
      waechter.pruefen();
    });
  }

  // Die eigene Figur oben rechts ist eine reine Anzeige (Issue „Garderobe
  // oben rechts: nur ein Knopf führt in die Garderobe“, Variante A): Ein Tipp
  // auf die Figur öffnet die Garderobe nicht und löst sonst nichts aus (AK1),
  // der Kleidungs-Knopf daneben ist der einzige Weg hinein (AK2), Eltern-Knopf
  // und Garderobe laufen unverändert weiter (AK3).
  group('Figur oben rechts als Anzeige (Issue „Garderobe oben rechts“, AK1–AK3)', () {
    final figur = find.byKey(const Key('charakter_anzeige'));
    final garderobeKnopf = find.byKey(const Key('charakter_ankleiden_button'));

    for (final variant in zielAufloesungen) {
      testWidgets(
        'Spielwelt: Ein Tipp auf die eigene Figur öffnet die Garderobe nicht, der Tipp auf den Kleidungs-Knopf schon — ${variant.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          alsAufloesung(tester, variant.groesse);
          final sound = await weltOeffnen(tester);

          // AK1: Der Tipp auf die Figur trifft sie auch (nicht vorbei), löst
          // aber nichts aus – keine Garderobe, kein Klick.
          expect(figur.hitTestable(), findsOneWidget,
              reason: 'Die Figur steht sichtbar oben rechts.');
          final soundsVorher = sound.abgespielt.length;
          await tester.tap(figur);
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.byKey(const Key('ankleide_screen')),
            findsNothing,
            reason:
                'AK1: Ein Tipp auf die Figur oben rechts öffnet die Garderobe '
                'nicht (${variant.name}).',
          );
          expect(
            find.byKey(const Key('welt_zurueck_button')),
            findsOneWidget,
            reason: 'Das Kind steht weiter in der Spielwelt.',
          );
          expect(
            sound.abgespielt.length,
            soundsVorher,
            reason: 'AK1: Der Tipp auf die Figur spielt keinen Klick.',
          );

          // AK2: Der Kleidungs-Knopf daneben ist der einzige Einstieg.
          expect(
            garderobeKnopf.hitTestable(),
            findsOneWidget,
            reason: 'AK2: Der Kleidungs-Knopf steht antippbar neben der Figur.',
          );
          await tester.tap(garderobeKnopf);
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.byKey(const Key('ankleide_screen')),
            findsOneWidget,
            reason:
                'AK2: Ein Tipp auf den Kleidungs-Knopf öffnet die Garderobe '
                '(${variant.name}).',
          );
          expect(
            sound.hatGespielt(SoundEffekt.klick),
            isTrue,
            reason: 'AK2: Der Kleidungs-Knopf klickt wie jeder Knopf.',
          );
          waechter.pruefen();
        },
      );

      testWidgets(
        'Spielwelt: Die eigene Figur ist keine Schaltfläche – Semantik „Deine Figur“ ohne Tipp-Aktion und ohne Knopf-Rolle — ${variant.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          // Der Semantik-Baum steht nur mit aktivem Handle zur Verfügung; das
          // Framework verlangt sein Freigeben noch im Testkörper.
          final semantik = tester.ensureSemantics();
          alsAufloesung(tester, variant.groesse);
          await weltOeffnen(tester);

          expect(figur, findsOneWidget,
              reason: 'Die Figur steht oben rechts in der Kopfzeile.');
          final knoten = tester.getSemantics(figur);
          final daten = knoten.getSemanticsData();
          expect(
            daten.label,
            'Deine Figur',
            reason:
                'AK1: Die Figur trägt die beschreibende Beschriftung '
                '„Deine Figur“ (${variant.name}).',
          );
          expect(
            daten.hasAction(SemanticsAction.tap),
            isFalse,
            reason: 'AK1: Die Figur hat keine Tipp-Aktion.',
          );
          expect(
            daten.flagsCollection.isButton,
            isFalse,
            reason: 'AK1: Die Figur ist kein Knopf.',
          );
          expect(
            find.bySemanticsLabel('Deine Figur'),
            findsOneWidget,
            reason: 'AK1: Genau ein Semantik-Knoten heißt „Deine Figur“.',
          );
          expect(
            find.descendant(of: figur, matching: find.byType(InkWell)),
            findsNothing,
            reason: 'AK1: Die Figur hat kein Ripple (kein InkWell darunter).',
          );
          expect(
            find.descendant(
              of: figur,
              matching: find.byType(GestureDetector),
            ),
            findsNothing,
            reason: 'AK1: Unter der Figur liegt kein GestureDetector.',
          );
          // Der Figur fehlt der frühere Knopf-Schlüssel; der Kleidungs-Knopf
          // ist der einzige Träger des Labels „Charakter ankleiden“.
          expect(
            find.byKey(const Key('charakter_ankleiden')),
            findsNothing,
            reason: 'AK2: Es gibt keinen zweiten Garderoben-Knopf mehr.',
          );
          expect(
            find.bySemanticsLabel('Charakter ankleiden'),
            findsOneWidget,
            reason:
                'AK2: Nur der Kleidungs-Knopf trägt das Label '
                '„Charakter ankleiden“.',
          );
          waechter.pruefen();
          semantik.dispose();
        },
      );
    }

    testWidgets(
      'Spielwelt: Eltern-Knopf und Garderobe laufen nach dem Umbau unverändert weiter (AK3)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, aufloesungNormal.groesse);
        await weltOeffnen(tester);

        // Eltern-Knopf rechts außen führt in den Eltern-Bereich (AP1): Der
        // Helfer tippt den Knopf, löst die Sperre, wählt das Alter und kehrt
        // mit „Zurück“ zurück.
        await alterAendern(tester, 8);

        // Garderobe: Zurück-Knopf führt in die Spielwelt zurück, die Figur
        // trägt weiter, was angezogen wurde (AK30).
        await tester.tap(garderobeKnopf);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ankleide_screen')),
          findsOneWidget,
          reason: 'AK3: Der Kleidungs-Knopf öffnet die Garderobe.',
        );
        await tester.tap(find.byKey(const Key('ankleide_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'AK3: Der Zurück-Knopf der Garderobe führt in die Spielwelt.',
        );
        expect(figur, findsOneWidget,
            reason: 'AK3: Die Figur steht nach der Rückkehr an ihrem Platz.');
        waechter.pruefen();
      },
    );
  });

  // Golden der Spielwelt: genau eines, in der Auflösung der Zielgeräte
  // (Issue „Testsuite verschlanken“, AP1). Die weitere Prüfgröße (1280×800)
  // vergleicht `test/langsam/goldens_langsam_test.dart` – nur im langsamen
  // Lauf (`flutter test --tags langsam`).
  testWidgets('Spielwelt: Golden — quer_1920x1200', (tester) async {
    final waechter = LayoutWaechter();
    addTearDown(waechter.stoppen);
    alsAufloesung(tester, aufloesungNormal.groesse);
    await weltOeffnen(tester);
    await pumpeFuerGolden(tester);
    waechter.pruefen();
    erwarteErweiterteLayoutRegeln(
      tester,
      wo: 'Golden Spielwelt — quer_1920x1200',
    );

    await expectLater(
      find.byKey(const Key('welt_zurueck_button')),
      matchesGoldenFile('goldens/welt_quer_1920x1200.png'),
    );
  });

  // Ortskacheln im Aufbau des Entwurfs 02_welt_* (UI-Überholung 2, Teil 2 –
  // AP2, Kriterium 8): Name in einer Zeile über die volle Breite, Unterzeile,
  // Grafik unten rechts; das Raster füllt die Fläche bis zur Kosmo-Leiste.
  group('Ortskacheln im Entwurfsaufbau (AP2, AK8)', () {
    const orte = [
      ('geldstadt', 'Geldstadt', 'Münzen sortieren'),
      ('einkaufsladen', 'Einkaufsladen', 'Bezahlen lernen'),
      ('bank', 'Bank', 'Sparen & Zinsen'),
    ];

    for (final variant in zielAufloesungen) {
      testWidgets(
        'Spielwelt: Die Kacheln füllen die Fläche von der Kopfzeile bis zur Kosmo-Leiste — ${variant.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          alsAufloesung(tester, variant.groesse);
          await weltOeffnen(tester);

          final kosmo = tester.getRect(find.byKey(const Key('companion')));
          final kacheln = [
            for (final (id, _, _) in orte)
              tester.getRect(find.byKey(Key('ort_karte_$id'))),
          ];
          final oben = kacheln.map((r) => r.top).reduce(math.min);
          final unten = kacheln.map((r) => r.bottom).reduce(math.max);
          final breite = variant.groesse.width;

          // Bis zur Kosmo-Leiste: mindestens 12 dp Luft (Kriterium 5), aber
          // nicht mehr als der feste Abstand – sonst bliebe die Fläche leer.
          expect(
            kosmo.top - unten,
            greaterThanOrEqualTo(AppSpacing.s12),
            reason: 'Mindestens 12 dp zwischen Kacheln und Kosmo-Leiste.',
          );
          expect(
            kosmo.top - unten,
            lessThanOrEqualTo(AppSpacing.s16 + 0.5),
            reason:
                'Die untere Kachelreihe füllt die Fläche bis zur '
                'Kosmo-Leiste (16 dp Abstand), statt sie leer zu lassen.',
          );
          // Unter dem Namen des gewählten Planeten (seit dem Issue „Planeten
          // ohne sichtbare Namen …“ steht er einmal zwischen Planeten-Leiste
          // und Raster): 8 dp Raster-Innenabstand.
          final planeten = tester.getRect(
            find.byKey(const Key('planeten_leiste')),
          );
          final planetName = tester.getRect(
            find.byKey(const Key('planet_name')),
          );
          expect(
            planetName.top,
            greaterThanOrEqualTo(planeten.bottom - 0.5),
            reason: 'Der Name steht unter der Planeten-Leiste.',
          );
          expect(
            oben - planetName.bottom,
            closeTo(AppSpacing.s8, 0.5),
            reason:
                'Die obere Kachelreihe schließt direkt an den Namen des '
                'gewählten Planeten (8 dp Innenabstand des Rasters).',
          );
          // Randabstände links und rechts.
          expect(
            kacheln.map((r) => r.left).reduce(math.min),
            closeTo(AppSpacing.s16, 0.5),
          );
          expect(
            kacheln.map((r) => r.right).reduce(math.max),
            closeTo(breite - AppSpacing.s16, 0.5),
          );
          // Alle Kacheln gleich groß (ein Raster), zwei Reihen gleich hoch.
          final hoehen = kacheln.map((r) => r.height).toSet();
          expect(hoehen, hasLength(1), reason: 'Alle Kacheln gleich hoch.');
          expect(
            kacheln[0].top,
            closeTo(kacheln[1].top, 0.5),
            reason: 'Geldstadt und Einkaufsladen bilden die erste Reihe.',
          );
          expect(
            kacheln[2].top - kacheln[0].bottom,
            closeTo(AppSpacing.s12, 0.5),
            reason: '12 dp zwischen den Reihen.',
          );
          // Die Höhe kommt aus der Fläche, nicht aus einem festen Format:
          // jede Kachel ist deutlich höher als das Mindestmaß.
          expect(
            kacheln[0].height,
            greaterThan(AppKachel.minHoehe),
            reason: 'Die Kachelhöhe folgt der verfügbaren Fläche.',
          );
          waechter.pruefen();
        },
      );

      testWidgets(
        'Spielwelt: Name in einer Zeile, Unterzeile darunter, Grafik unten rechts — ${variant.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          alsAufloesung(tester, variant.groesse);
          await weltOeffnen(tester);

          for (final (id, name, unterzeile) in orte) {
            final kachel = find.byKey(Key('ort_karte_$id'));
            final kachelRect = tester.getRect(kachel);
            final nameFinder = find.descendant(
              of: kachel,
              matching: find.byKey(const Key('kachel_name')),
            );
            final nameRect = tester.getRect(nameFinder);
            final absatz = tester.renderObject<RenderParagraph>(
              find.descendant(of: nameFinder, matching: find.byType(RichText)),
            );
            final unterzeileRect = tester.getRect(
              find.descendant(
                of: kachel,
                matching: find.byKey(const Key('kachel_unterzeile')),
              ),
            );
            final grafikRect = tester.getRect(
              find.descendant(
                of: kachel,
                matching: find.byKey(const Key('kachel_grafik')),
              ),
            );
            // Die Grafik des Ortes selbst (Bild der Szene bzw. des Schweins).
            final bildRect = tester.getRect(
              find.descendant(of: kachel, matching: bildOhneSymbol()).first,
            );

            // Name: eine Zeile, nicht abgeschnitten, oben links.
            expect(
              zeilenVon(absatz),
              1,
              reason: '„$name“ steht in einer Zeile (kein „Einkaufsl / aden“).',
            );
            expect(
              absatz.didExceedMaxLines,
              isFalse,
              reason: '„$name“ ist nicht abgeschnitten.',
            );
            expect(
              absatz.text.style?.fontSize,
              greaterThanOrEqualTo(AppText.kachelNameMin),
              reason: '„$name“ bleibt in lesbarer Größe.',
            );
            expect(
              nameRect.left,
              closeTo(kachelRect.left + AppSpacing.s16, 0.5),
              reason: '„$name“ beginnt am linken Innenrand.',
            );
            expect(
              nameRect.top,
              closeTo(kachelRect.top + AppSpacing.s16, 0.5),
              reason: '„$name“ beginnt oben.',
            );
            expect(
              tester.renderObject<RenderBox>(nameFinder).constraints.maxWidth,
              closeTo(kachelRect.width - AppSpacing.s16 * 2, 0.5),
              reason: '„$name“ hat die volle Kachelbreite zur Verfügung.',
            );

            // Unterzeile: Text da, unter dem Namen, links bündig.
            expect(find.text(unterzeile), findsOneWidget);
            expect(
              unterzeileRect.top,
              greaterThanOrEqualTo(nameRect.bottom),
              reason: 'Die Unterzeile von „$name“ steht unter dem Namen.',
            );
            expect(
              unterzeileRect.left,
              closeTo(nameRect.left, 0.5),
              reason: 'Die Unterzeile von „$name“ ist links bündig.',
            );

            // Grafik: rechts unten, unter den Texten.
            expect(
              bildRect.right,
              closeTo(kachelRect.right - AppSpacing.s16, 0.5),
              reason: 'Die Grafik von „$name“ endet rechts am Innenrand.',
            );
            expect(
              bildRect.bottom,
              closeTo(kachelRect.bottom - AppSpacing.s16, 0.5),
              reason: 'Die Grafik von „$name“ endet unten am Innenrand.',
            );
            expect(
              grafikRect.top,
              greaterThanOrEqualTo(unterzeileRect.bottom),
              reason:
                  'Die Grafikfläche von „$name“ beginnt unter der '
                  'Unterzeile – nichts verdeckt einen Text.',
            );
            expect(bildRect.overlaps(nameRect), isFalse);
            expect(bildRect.overlaps(unterzeileRect), isFalse);
          }
          waechter.pruefen();
        },
      );
    }
  });

  // Kosmo-Sprechblase auf voller Breite (UI-Überholung 2, Teil 2 – AP3,
  // Kriterium 13): Die Blase reicht von Kosmo bis zum rechten Rand; der Satz
  // steht in einer Zeile, wenn er passt, und bricht sonst an Wortgrenzen um.
  group('Kosmo-Sprechblase auf voller Breite (AP3, AK13)', () {
    for (final variant in zielAufloesungen) {
      testWidgets(
        'Spielwelt: Die Blase füllt die Breite von Kosmo bis zum Rand, der Hinweis steht in einer Zeile, wenn er passt — ${variant.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          alsAufloesung(tester, variant.groesse);
          await weltOeffnen(tester);

          pruefeKosmoLeiste(
            tester,
            text: KosmoTexte.welt,
            randRechts: variant.groesse.width - AppSpacing.s16,
          );
          // Die Leiste behält ihre Höhe (Kosmo 104 dp): Der Abstand zum
          // Kachelraster bleibt, wie AP2 ihn prüft.
          expect(
            tester.getRect(find.byKey(const Key('companion'))).height,
            closeTo(104, 0.5),
            reason: 'Die Leiste ist so hoch wie Kosmo – egal wie lang der Text ist.',
          );
          waechter.pruefen();
        },
      );
    }
  });

  // 12 dp zwischen getrennten Blöcken (UI-Überholung 2, Teil 2 – AP8,
  // Kriterium 5): Kopfzeile (Zurück-Kreis, HUD-Karte und ihre drei Chips,
  // Charakter-Mini, Garderoben-Knopf, Eltern-Knopf), Ortskacheln und
  // Kosmo-Leiste der echten Spielwelt. Die drei HUD-Chips (Sterne,
  // Fortschritt, Geld) sind
  // eigene Blöcke – mit dem HUD als einem Block blieb die Messung grün,
  // obwohl die Chips mit breiten Werten nur 8 dp auseinanderlagen
  // (Review-Befund zu PR #40).
  group('12 dp zwischen getrennten Blöcken (AP8, AK5)', () {
    const chipSchluessel = ['hud_sterne', 'hud_xp', 'hud_geld'];

    /// Die Blöcke der Spielwelt in zwei Messungen: (1) die HUD-Karte als
    /// ganzer Block neben den übrigen Blöcken, (2) ihre drei Chips als
    /// eigene Blöcke. Karte und Chips liegen ineinander (gestapelter
    /// Inhalt einer Karte) und werden deshalb nicht gegeneinander gemessen.
    Map<String, Rect> bloecke(WidgetTester tester, {required bool chips}) {
      final r = <String, Rect>{
        'Zurück-Kreis': tester.getRect(
          find.byKey(const Key('welt_zurueck_button')),
        ),
        if (!chips) 'HUD': tester.getRect(find.byKey(const Key('hud'))),
        if (chips)
          for (final k in chipSchluessel) k: tester.getRect(find.byKey(Key(k))),
        'Charakter-Mini': tester.getRect(
          find.byKey(const Key('charakter_anzeige')),
        ),
        'Garderoben-Knopf': tester.getRect(
          find.byKey(const Key('charakter_ankleiden_button')),
        ),
        'Eltern-Knopf': tester.getRect(find.byKey(const Key('eltern_knopf'))),
        'Kosmo-Leiste': tester.getRect(find.byKey(const Key('companion'))),
        for (final ort in placeRegistry.places)
          'Kachel „${ort.name}“': tester.getRect(
            find.byKey(Key('ort_karte_${ort.id}')),
          ),
      };
      return r;
    }

    /// Der feste Zwischenraum zwischen den drei Chips ist genau 12 dp.
    void pruefeChipZwischenraum(WidgetTester tester, {required String wo}) {
      final sterne = tester.getRect(find.byKey(const Key('hud_sterne')));
      final xp = tester.getRect(find.byKey(const Key('hud_xp')));
      final geld = tester.getRect(find.byKey(const Key('hud_geld')));
      expect(
        xp.left - sterne.right,
        closeTo(AppSpacing.s12, 0.5),
        reason: 'Fester Zwischenraum Sterne ↔ Fortschritt ($wo).',
      );
      expect(
        geld.left - xp.right,
        closeTo(AppSpacing.s12, 0.5),
        reason: 'Fester Zwischenraum Fortschritt ↔ Geld ($wo).',
      );
    }

    for (final variant in zielAufloesungen) {
      testWidgets(
        'Spielwelt: Kopfzeile, Ortskacheln und Kosmo-Leiste liegen mindestens 12 dp auseinander — ${variant.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          alsAufloesung(tester, variant.groesse);
          await weltOeffnen(tester);

          final aussen = bloecke(tester, chips: false);
          pruefeMindestAbstand(aussen, wo: 'Spielwelt (${variant.name})');
          pruefeMindestAbstand(
            bloecke(tester, chips: true),
            wo: 'Spielwelt, HUD-Chips (${variant.name})',
          );
          pruefeChipZwischenraum(tester, wo: variant.name);

          // Charakter-Mini und Garderoben-Knopf sind getrennte Blöcke mit
          // genau 12 dp (vorher 8) – der Mindestabstand ist nicht nur
          // irgendein zufälliger Abstand.
          expect(
            aussen['Garderoben-Knopf']!.left - aussen['Charakter-Mini']!.right,
            closeTo(AppSpacing.s12, 0.5),
            reason:
                'Charakter-Mini und Garderoben-Knopf liegen 12 dp auseinander '
                '(vorher 8).',
          );
          // Der Eltern-Knopf (AP3) schließt sich rechts mit ebenfalls 12 dp an.
          expect(
            aussen['Eltern-Knopf']!.left - aussen['Garderoben-Knopf']!.right,
            closeTo(AppSpacing.s12, 0.5),
            reason: 'Garderoben-Knopf und Eltern-Knopf liegen 12 dp auseinander.',
          );
          expect(
            aussen['Eltern-Knopf']!.right,
            closeTo(variant.groesse.width - AppSpacing.s16, 0.5),
            reason: 'Der Eltern-Knopf steht ganz rechts oben (16 dp zum Rand).',
          );
          waechter.pruefen();
        },
      );

      // Review-Befund zu PR #40 (Sichtprüfung ap8-spielwelt-level13-hoch): Mit
      // Level 13 · 95/100 XP, 456 Sternen und 123,45 € stieß der
      // Fortschritts-Chip an den Geld-Chip. Die breiten Werte prüft jetzt
      // die 12-dp-Regel mit den Chips als eigene Blöcke in allen vier
      // Prüfgrößen – und die Schrift bleibt unverkleinert.
      testWidgets(
        'Spielwelt: Mit breiten Werten (Level 13 · 95/100 XP, 456 Sterne, 123,45 €) bleiben die HUD-Chips in allen Prüfgrößen 12 dp auseinander und die Schrift unverkleinert — ${variant.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          alsAufloesung(tester, variant.groesse);
          await weltMitStand(
            tester,
            xp: 1295,
            sterne: 456,
            taschengeldCent: 12345,
          );

          expect(find.text('Level 13'), findsOneWidget);
          expect(find.text('95/100 XP'), findsOneWidget);
          expect(find.text('456'), findsOneWidget);
          expect(find.text('123,45 €'), findsOneWidget);

          pruefeMindestAbstand(
            bloecke(tester, chips: false),
            wo: 'Spielwelt mit breiten Werten (${variant.name})',
          );
          pruefeMindestAbstand(
            bloecke(tester, chips: true),
            wo: 'Spielwelt mit breiten Werten, HUD-Chips (${variant.name})',
          );
          pruefeChipZwischenraum(tester, wo: 'breite Werte, ${variant.name}');

          // Schrift unverkleinert: 18 dp im Layout und so hoch auf dem
          // Screen wie im Layout (keine FittedBox-Skalierung).
          const texte = [
            'hud_sterne_zahl',
            'hud_level_zahl',
            'hud_xp_text',
            'hud_geld_text',
          ];
          for (final k in texte) {
            final ro = tester.renderObject<RenderParagraph>(
              find.descendant(
                of: find.byKey(Key(k)),
                matching: find.byType(RichText),
              ),
            );
            expect(
              ro.text.style?.fontSize,
              AppText.fliessFett.fontSize,
              reason: '„$k“ bleibt in der 18-dp-Schrift (${variant.name}).',
            );
            expect(
              tester.getRect(find.byKey(Key(k))).height,
              closeTo(
                tester.renderObject<RenderBox>(find.byKey(Key(k))).size.height,
                0.5,
              ),
              reason:
                  '„$k“ ist auf dem Screen so hoch wie im Layout '
                  '(nicht skaliert, ${variant.name}).',
            );
            expect(
              zeilenVon(ro),
              1,
              reason: '„$k“ steht in einer Zeile (${variant.name}).',
            );
            expect(
              ro.didExceedMaxLines,
              isFalse,
              reason: '„$k“ ist nicht abgeschnitten (${variant.name}).',
            );
          }
          waechter.pruefen();
        },
      );
    }

    testWidgets(
      'Gegenprobe: Die Messung meldet 8 dp zwischen Mini und Knopf, zwei HUD-Chips mit 0 dp und eine Kosmo-Leiste, die die Kacheln überdeckt',
      (tester) async {
        Rect r(double l, double t, double w, double h) =>
            Rect.fromLTWH(l, t, w, h);
        // Alte Kopfzeile (Mini und Knopf 8 dp auseinander) und eine
        // Kosmo-Leiste, die 5 dp in die untere Kachel ragt.
        final alt = abstandBefunde({
          'Zurück-Kreis': r(16, 12, 56, 56),
          'HUD': r(84, 12, 430, 56),
          'Charakter-Mini': r(632, 16, 48, 48),
          'Garderoben-Knopf': r(688, 16, 48, 48),
          'Kachel „Geldstadt“': r(16, 96, 372, 560),
          'Kachel „Einkaufsladen“': r(400, 96, 372, 560),
          'Kachel „Bank“': r(16, 668, 372, 560),
          'Kosmo-Leiste': r(16, 1223, 768, 104),
        });
        expect(
          alt.any(
            (b) =>
                b.contains('Charakter-Mini') &&
                b.contains('Garderoben-Knopf') &&
                b.contains('8.0 dp'),
          ),
          isTrue,
          reason: 'Die Messung muss die alten 8 dp melden: ${alt.join(' ')}',
        );
        expect(
          alt.any(
            (b) =>
                b.contains('Kachel „Bank“') &&
                b.contains('Kosmo-Leiste') &&
                b.contains('überlappen'),
          ),
          isTrue,
          reason:
              'Die Messung muss die überdeckte Kachel melden: ${alt.join(' ')}',
        );
        expect(
          abstandBefunde({
            'Charakter-Mini': r(632, 16, 48, 48),
            'Garderoben-Knopf': r(692, 16, 48, 48),
            'Kachel „Bank“': r(16, 656, 372, 560),
            'Kosmo-Leiste': r(16, 1228, 768, 104),
          }),
          isEmpty,
          reason: 'Mit 12 dp überall ist die Messung still.',
        );
      },
    );

    testWidgets(
      'Gegenprobe: Die Messung meldet zwei HUD-Chips, die sich mit 0 dp berühren, und bleibt bei 12 dp still',
      (tester) async {
        Rect r(double l, double t, double w, double h) =>
            Rect.fromLTWH(l, t, w, h);
        // Der Befund der Sichtprüfung zu PR #40: Der Fortschritts-Chip stößt
        // ohne Abstand an den Geld-Chip („20/100 X“ statt „20/100 XP“).
        final beruehrt = abstandBefunde({
          'Zurück-Kreis': r(16, 16, 56, 56),
          'hud_sterne': r(96, 25, 86, 38),
          'hud_xp': r(182, 20, 240, 48),
          'hud_geld': r(422, 27, 127, 34),
          'Charakter-Mini': r(676, 20, 48, 48),
          'Garderoben-Knopf': r(736, 20, 48, 48),
        });
        expect(
          beruehrt.any(
            (b) =>
                b.contains('hud_xp') &&
                b.contains('hud_geld') &&
                b.contains('0.0 dp'),
          ),
          isTrue,
          reason:
              'Die Messung muss den 0-dp-Kontakt melden: ${beruehrt.join(' ')}',
        );
        // Der alte Stand (8 dp zwischen den Chips) ist ebenfalls ein Befund.
        final alt = abstandBefunde({
          'hud_sterne': r(96, 25, 86, 38),
          'hud_xp': r(190.1, 20, 239.8, 48),
          'hud_geld': r(437.9, 27, 127.1, 34),
        });
        expect(
          alt,
          hasLength(2),
          reason: '8 dp zwischen den Chips sind zwei Befunde: ${alt.join(' ')}',
        );
        // Der neue Stand (12 dp): still.
        expect(
          abstandBefunde({
            'hud_sterne': r(96, 25, 86.1, 38),
            'hud_xp': r(194.1, 20, 239.8, 48),
            'hud_geld': r(445.9, 27, 127.1, 34),
          }),
          isEmpty,
          reason: 'Mit 12 dp zwischen den Chips ist die Messung still.',
        );
      },
    );
  });

  // Fortschritts-Chip im HUD auf der echten Spielwelt (UI-Überholung 2,
  // Teil 2 – AP8, Kriterium 14): Level-Kreis, Textzeile „Level N · X/100 XP“
  // und Balken lesbar nebeneinander, alle HUD-Texte in derselben Schrift –
  // nach dem Start, nach einer Belohnung und nach einem Level-Aufstieg.
  group('Fortschritts-Chip im HUD auf der Spielwelt (AP8, AK14)', () {
    const fortschrittsTexte = [
      'hud_level_kreis_zahl',
      'hud_level_zahl',
      'hud_xp_trenner',
      'hud_xp_text',
    ];
    const uebrigeTexte = ['hud_sterne_zahl', 'hud_geld_text'];

    Rect rect(WidgetTester tester, String schluessel) =>
        tester.getRect(find.byKey(Key(schluessel)));

    String text(WidgetTester tester, String schluessel) =>
        tester.widget<Text>(find.byKey(Key(schluessel))).data!;

    RenderParagraph absatz(WidgetTester tester, String schluessel) =>
        tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.byKey(Key(schluessel)),
            matching: find.byType(RichText),
          ),
        );

    /// Anteil der Balken-Füllung (0–1) aus der sichtbaren Breite der Füllung.
    double fuellstand(WidgetTester tester) {
      final fuellung = find.descendant(
        of: find.byKey(const Key('hud_xp_balken')),
        matching: find.byType(FractionallySizedBox),
      );
      return tester.getRect(fuellung).width /
          rect(tester, 'hud_xp_balken').width;
    }

    /// Kriterium 14 an einem Zustand des HUD (Werte, Aufbau, Schrift).
    void pruefeChip(
      WidgetTester tester, {
      required int level,
      required int xpImLevel,
      required String wo,
    }) {
      // Werte.
      expect(
        text(tester, 'hud_level_kreis_zahl'),
        '$level',
        reason: 'Im Kreis steht die Level-Zahl ($wo).',
      );
      expect(
        text(tester, 'hud_level_zahl'),
        'Level $level',
        reason: 'Die Textzeile nennt das Level ($wo).',
      );
      expect(
        text(tester, 'hud_xp_text'),
        '$xpImLevel/100 XP',
        reason: 'Die Textzeile nennt die XP im Level ($wo).',
      );
      expect(
        fuellstand(tester),
        closeTo(xpImLevel / 100, 0.02),
        reason:
            'Der Balken steht auf $xpImLevel % ($wo) – $xpImLevel von 100 XP.',
      );

      final kreis = rect(tester, 'hud_level_kreis');
      final kreisZahl = rect(tester, 'hud_level_kreis_zahl');
      final levelText = rect(tester, 'hud_level_zahl');
      final trenner = rect(tester, 'hud_xp_trenner');
      final xpText = rect(tester, 'hud_xp_text');
      final balken = rect(tester, 'hud_xp_balken');
      final chip = rect(tester, 'hud_xp');
      final bild =
          Offset.zero &
          (tester.view.physicalSize / tester.view.devicePixelRatio);

      // Level-Kreis: rund, mit der Zahl darin, links neben der Textzeile.
      expect(
        kreis.width,
        closeTo(kreis.height, 0.5),
        reason: 'Der Kreis ist rund ($wo).',
      );
      expect(
        kreis.contains(kreisZahl.center),
        isTrue,
        reason: 'Die Level-Zahl sitzt im Kreis ($wo).',
      );
      expect(
        levelText.left - kreis.right,
        greaterThanOrEqualTo(AppSpacing.s4 - 0.5),
        reason: 'Der Kreis steht mit Luft links neben der Textzeile ($wo).',
      );
      expect(kreis.overlaps(levelText), isFalse);

      // Textzeile in einem Stück: „Level N“ · „X/100 XP“ auf einer Zeile.
      expect(
        levelText.top,
        closeTo(xpText.top, 0.5),
        reason: 'Level und XP stehen in einer Zeile ($wo).',
      );
      expect(
        levelText.bottom,
        closeTo(xpText.bottom, 0.5),
        reason: 'Level und XP haben dieselbe Schrifthöhe ($wo).',
      );
      expect(
        levelText.right,
        lessThanOrEqualTo(trenner.left + 0.5),
        reason: 'Der Trenner folgt auf „Level“ ($wo).',
      );
      expect(
        trenner.right,
        lessThanOrEqualTo(xpText.left + 0.5),
        reason: 'Die XP folgen auf den Trenner ($wo).',
      );
      for (final schluessel in fortschrittsTexte) {
        final ro = absatz(tester, schluessel);
        expect(
          zeilenVon(ro),
          1,
          reason: '„${text(tester, schluessel)}“ steht in einer Zeile ($wo).',
        );
        expect(
          ro.didExceedMaxLines,
          isFalse,
          reason:
              '„${text(tester, schluessel)}“ ist nicht abgeschnitten ($wo).',
        );
      }

      // Balken: unter der Textzeile mit Luft, so breit wie sie, überdeckt
      // nichts, alles im Chip und im Bild.
      expect(
        balken.top - levelText.bottom,
        greaterThanOrEqualTo(AppSpacing.s4 - 0.5),
        reason:
            'Der Balken liegt mit 4 dp Luft unter der Textzeile, nicht gequetscht ($wo).',
      );
      expect(
        balken.left,
        closeTo(levelText.left, 0.5),
        reason: 'Der Balken beginnt am Anfang der Textzeile ($wo).',
      );
      expect(
        balken.right,
        closeTo(xpText.right, 0.5),
        reason: 'Der Balken ist so breit wie die Textzeile ($wo).',
      );
      expect(
        balken.height,
        greaterThanOrEqualTo(6),
        reason: 'Der Balken ist sichtbar hoch ($wo).',
      );
      for (final schluessel in fortschrittsTexte) {
        expect(
          balken.overlaps(rect(tester, schluessel)),
          isFalse,
          reason: 'Der Balken überdeckt „$schluessel“ nicht ($wo).',
        );
      }
      expect(
        balken.overlaps(kreis),
        isFalse,
        reason: 'Der Balken überdeckt den Kreis nicht ($wo).',
      );
      expect(
        chip.contains(balken.bottomLeft),
        isTrue,
        reason: 'Der Balken liegt im Chip ($wo).',
      );
      expect(
        chip.contains(levelText.topLeft),
        isTrue,
        reason: 'Die Textzeile liegt im Chip ($wo).',
      );
      expect(
        chip.contains(kreis.topRight),
        isTrue,
        reason: 'Der Kreis liegt im Chip ($wo).',
      );
      expect(
        bild.contains(chip.topLeft),
        isTrue,
        reason: 'Der Chip liegt im Bild ($wo).',
      );
      expect(
        bild.contains(chip.bottomRight),
        isTrue,
        reason: 'Der Chip liegt im Bild ($wo).',
      );

      // Schrift: alle HUD-Texte in derselben Größe (AppText.fliessFett) –
      // vorher XP-Text 16 dp statt 18 dp.
      for (final schluessel in [...fortschrittsTexte, ...uebrigeTexte]) {
        expect(
          absatz(tester, schluessel).text.style?.fontSize,
          AppText.fliessFett.fontSize,
          reason:
              '„${text(tester, schluessel)}“ steht in der HUD-Schrift ($wo).',
        );
        // Auch auf dem Bildschirm gleich hoch: Das HUD ist nicht verkleinert
        // (FittedBox-Skalierung 1) – lesbar auf dem Tablet.
        expect(
          rect(tester, schluessel).height,
          closeTo(rect(tester, 'hud_sterne_zahl').height, 0.5),
          reason:
              '„${text(tester, schluessel)}“ ist auf dem Bildschirm so hoch wie die Stern-Zahl ($wo).',
        );
      }

      // Die Chips des HUD sind getrennte Blöcke: mindestens 12 dp zwischen
      // ihnen (nicht nur „keine Überlappung“ – bei 0 dp Abstand blieb die
      // alte Prüfung grün, Review-Befund zu PR #40).
      pruefeMindestAbstand({
        'hud_sterne': rect(tester, 'hud_sterne'),
        'hud_xp': rect(tester, 'hud_xp'),
        'hud_geld': rect(tester, 'hud_geld'),
      }, wo: 'HUD-Chips ($wo)');
    }

    for (final variant in zielAufloesungen) {
      testWidgets(
        'Spielwelt: Der Fortschritts-Chip zeigt Kreis, Textzeile und Balken lesbar nebeneinander – nach dem Start, nach einer Belohnung und nach der Level-Feier — ${variant.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          alsAufloesung(tester, variant.groesse);

          // 1) Start: Level 1, 0/100 XP, leerer Balken.
          final stand = await weltMitStand(tester);
          pruefeChip(tester, level: 1, xpImLevel: 0, wo: 'nach dem Start');
          expect(find.text('0'), findsOneWidget, reason: 'Noch keine Sterne.');
          expect(find.text('2,00 €'), findsOneWidget, reason: 'Startgeld.');

          // 2) Belohnung (wie nach einer Runde): 40/100 XP, Balken 40 %,
          //    drei Sterne, 2,50 € – das HUD baut mit jedem Fortschritt neu.
          await stand.gibBelohnung(
            xpGewinn: 40,
            centGewinn: 50,
            sterneGewinn: 3,
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          pruefeChip(
            tester,
            level: 1,
            xpImLevel: 40,
            wo: 'nach einer Belohnung',
          );
          expect(find.text('3'), findsOneWidget, reason: 'Drei Sterne.');
          expect(
            find.text('2,50 €'),
            findsOneWidget,
            reason: 'Startgeld plus 0,50 €.',
          );
          expect(
            find.byKey(const Key('levelup_feier')),
            findsNothing,
            reason: '40 XP steigen noch nicht auf.',
          );

          // 3) Level-Aufstieg (120 XP): Die Feier erscheint, „Weiter“ schließt
          //    sie – das HUD zeigt Kreis „2“, „Level 2 · 20/100 XP“, Balken 20 %.
          await stand.gibBelohnung(
            xpGewinn: 80,
            centGewinn: 0,
            sterneGewinn: 0,
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.byKey(const Key('levelup_feier')),
            findsOneWidget,
            reason: '120 XP: Der Aufstieg wird gefeiert.',
          );
          expect(
            find.byKey(const Key('levelup_weiter')).hitTestable(),
            findsOneWidget,
          );
          await tester.tap(find.byKey(const Key('levelup_weiter')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.byKey(const Key('levelup_feier')),
            findsNothing,
            reason: '„Weiter“ schließt die Feier.',
          );
          pruefeChip(
            tester,
            level: 2,
            xpImLevel: 20,
            wo: 'nach der Level-Feier',
          );
          waechter.pruefen();
        },
      );
    }
  });

  testWidgets(
    'Spielwelt: auch ein zusätzlich registrierter Ort bleibt bedienbar (Registry, AK10)',
    (tester) async {
      final waechter = LayoutWaechter();
      alsAufloesung(tester, const Size(1280, 800));

      // Vierten Ort nur in der Registry anmelden – die Übersicht bleibt
      // unverändert, die Kachel erscheint trotzdem und stört nichts.
      placeRegistry.registrieren(const _VierterOrt());
      addTearDown(placeRegistry.zuruecksetzen);

      await weltOeffnen(tester);

      pruefeInteraktiv(
        tester,
        finder: find.byKey(const Key('ort_karte_vierter_ort')),
        name: 'Karte vierter Ort',
      );
      pruefeKeineUeberlappung(
        tester,
        interaktiv: {
          ...interaktiv,
          'Karte vierter Ort': find.byKey(const Key('ort_karte_vierter_ort')),
        },
      );
      waechter.pruefen();
    },
  );

  // Planeten-Leiste mit allen sieben Welten (Issue „Sechs neue Welten …“,
  // AP5, R2): feste Reihenfolge, gesperrte Planeten mit Schloss, Kosmo sagt
  // beim Antippen, was noch fehlt, und nach drei geschafften Orten schaltet
  // die nächste Welt frei.
  group('Planeten-Leiste: Reihenfolge, Sperre und Kosmo-Hinweis (AP5)', () {
    Finder planet(WeltId welt) => find.byKey(Key('planet_${welt.name}'));

    Finder schlossAn(WeltId welt) => find.descendant(
      of: planet(welt),
      matching: find.byWidgetPredicate(
        (w) => w is SymbolBild && w.symbol == Symbol.schloss,
      ),
    );

    Finder abgedunkelt(WeltId welt) =>
        find.descendant(of: planet(welt), matching: find.byType(Opacity));

    /// Der Sprach-Dienst, über den Kosmo in dieser App spricht: Seit AP2
    /// (Issue „Eltern-Bereich …“) liegt im ServiceScope der Schalter-Wrapper
    /// um den Fake („Sprachausgabe aus“); `inner` ist weiterhin der Fake,
    /// der die Aufrufe aufzeichnet.
    FakeSpeechService spracheVon(WidgetTester tester) =>
        (ServiceScope.maybeOf(
                  tester.element(find.byKey(const Key('welt_zurueck_button'))),
                )!
                .sprache
            as SchaltbarerSpeechService)
        .inner
        as FakeSpeechService;

    testWidgets(
      'sieben Planeten stehen in fester Reihenfolge, die gesperrten mit Schloss (AK1, AK3)',
      (tester) async {
        alsAufloesung(tester, const Size(800, 1280));
        await weltMitStand(tester);

        var links = -1.0;
        for (final welt in WeltId.values) {
          expect(
            planet(welt),
            findsOneWidget,
            reason: 'R2: ${welt.name} ist sichtbar – auch gesperrt.',
          );
          final rect = tester.getRect(planet(welt));
          expect(
            rect.left,
            greaterThan(links),
            reason: 'AK1: ${welt.name} steht in fester Reihenfolge rechts vom '
                'Planet davor.',
          );
          links = rect.left;
          expect(
            rect.width,
            greaterThanOrEqualTo(AppTouch.min),
            reason: '${welt.name} ist ein Touch-Ziel ≥ 48 dp.',
          );
          if (welt == WeltId.welt1) {
            expect(
              schlossAn(welt),
              findsNothing,
              reason: 'AK3: Die bisherige Welt ist nie gesperrt.',
            );
            expect(abgedunkelt(welt), findsNothing);
          } else {
            expect(
              schlossAn(welt),
              findsOneWidget,
              reason: 'AK3: ${welt.name} ist ohne geschaffte Orte gesperrt '
                  '(Schloss).',
            );
            expect(
              tester
                  .widget<Opacity>(abgedunkelt(welt).first)
                  .opacity,
              PlanetenKarte.gesperrtOpazitaet,
              reason: 'AK3: ${welt.name} ist abgedunkelt – klar gesperrt.',
            );
          }
          // Ohne Lesen: Auf keinem Planeten steht Text.
          expect(
            find.descendant(of: planet(welt), matching: find.byType(Text)),
            findsNothing,
            reason: '${welt.name}: kein Text auf dem Planeten.',
          );
        }
      },
    );

    testWidgets(
      'Antippt das Kind einen gesperrten Planeten, sagt Kosmo, was noch fehlt (AK4)',
      (tester) async {
        alsAufloesung(tester, const Size(800, 1280));
        final stand = await weltMitStand(tester);
        final sprache = spracheVon(tester);
        // Zwei von drei Orten geschafft: Es fehlt genau ein Ort.
        await stand.ortGeschafft(WeltId.welt1, Welt1Orte.geldstadt, sterne: 2);
        await stand.ortGeschafft(WeltId.welt1, Welt1Orte.bank, sterne: 2);
        await tester.pumpAndSettle();

        await tester.tap(planet(WeltId.wunschmond));
        await tester.pumpAndSettle();

        final hinweis = KosmoTexte.weltGesperrt(
          FreischaltungsRegeln.gesperrtGrund(stand, WeltId.wunschmond)!,
        );
        expect(
          hinweis,
          'Wunschmond ist noch geschlossen. Hier musst du noch einen Ort '
          'schaffen.',
          reason: 'AK3: Der Hinweis sagt kindgerecht, was fehlt (A5).',
        );
        expect(
          sprache.hatGesprochen(hinweis),
          isTrue,
          reason: 'AK4: Kosmo sagt den Hinweis per Sprachausgabe.',
        );
        expect(
          find.text(hinweis),
          findsOneWidget,
          reason: 'AK3: Der Hinweis steht auch in Kosmos Sprechblase.',
        );
        expect(
          schlossAn(WeltId.wunschmond),
          findsOneWidget,
          reason: 'Der Planet bleibt gesperrt.',
        );
        expect(
          find.byKey(const Key('ort_karte_geldstadt')),
          findsOneWidget,
          reason: 'Die Übersicht bleibt bedienbar: Welt 1 ist weiter da.',
        );

        // Erneutes Antippen desselben Planeten: Kosmo sagt es noch einmal.
        final zuvor = sprache.aufrufe.length;
        await tester.tap(planet(WeltId.wunschmond));
        await tester.pumpAndSettle();
        expect(
          sprache.aufrufe.length,
          zuvor + 1,
          reason: 'AK4: Auch der zweite Tipp lässt Kosmo sprechen.',
        );

        // Ein Planet weiter hinten: derselbe fehlende Ort, anderer Name.
        await tester.tap(planet(WeltId.herzstern));
        await tester.pumpAndSettle();
        expect(
          sprache.hatGesprochen(
            'Herzstern ist noch geschlossen. Hier musst du noch einen Ort '
            'schaffen.',
          ),
          isTrue,
          reason: 'AK4: Kosmo nennt den angetippten Planeten beim Namen.',
        );
        expect(
          sprache.aufrufe.length,
          zuvor + 2,
          reason: 'Der Tipp auf den Herzstern hat Kosmo erneut sprechen lassen.',
        );
      },
    );

    testWidgets(
      'nach drei geschafften Orten ist der Wunschmond frei und Kosmo stellt ihn vor (AK2)',
      (tester) async {
        alsAufloesung(tester, const Size(800, 1280));
        final stand = await weltMitStand(tester);
        final sprache = spracheVon(tester);
        expect(
          schlossAn(WeltId.wunschmond),
          findsOneWidget,
          reason: 'Vorher ist der Wunschmond gesperrt.',
        );

        for (final ort in Welt1Orte.alle) {
          await stand.gibBelohnung(
            xpGewinn: 10,
            centGewinn: 10,
            sterneGewinn: 1,
            welt: WeltId.welt1,
            ort: ort,
          );
        }
        await tester.pumpAndSettle();

        expect(
          schlossAn(WeltId.wunschmond),
          findsNothing,
          reason: 'AK2: Drei geschaffte Orte schalten den Wunschmond frei.',
        );
        expect(
          abgedunkelt(WeltId.wunschmond),
          findsNothing,
          reason: 'Der freie Wunschmond ist nicht mehr abgedunkelt.',
        );
        expect(
          schlossAn(WeltId.brauchwas),
          findsOneWidget,
          reason: 'AK2: Nur die nächste Welt wird frei – Brauchwas bleibt zu.',
        );
        expect(
          find.descendant(
            of: planet(WeltId.welt1),
            matching: find.byWidgetPredicate(
              (w) => w is SymbolBild && w.symbol == Symbol.stern,
            ),
          ),
          findsOneWidget,
          reason: 'Die vollständig geschaffte Welt 1 zeigt den Stern.',
        );

        // Freier Planet: Antippen wählt ihn aus, Kosmo stellt ihn vor.
        final zuvor = sprache.aufrufe.length;
        await tester.tap(planet(WeltId.wunschmond));
        await tester.pumpAndSettle();
        expect(
          sprache.hatGesprochen(KosmoTexte.weltIntroWunschmond),
          isTrue,
          reason: 'Kosmo stellt den Wunschmond mit seinem Intro vor.',
        );
        expect(
          find.text(KosmoTexte.weltIntroWunschmond),
          findsOneWidget,
          reason: 'Das Intro steht in der Sprechblase.',
        );
        expect(
          FreischaltungsRegeln.gesperrtGrund(stand, WeltId.wunschmond),
          isNull,
          reason: 'Ein freier Planet hat keinen Gesperrt-Hinweis mehr.',
        );
        expect(
          sprache.aufrufe.skip(zuvor).any((t) => t.contains('noch geschlossen')),
          isFalse,
          reason: 'Kosmo spricht vom freien Wunschmond keinen Sperr-Hinweis.',
        );
        expect(
          find.byKey(const Key('ort_karte_geldstadt')),
          findsNothing,
          reason: 'Die Ortskarten der bisherigen Welt sind abgewählt.',
        );

        // Zurück zur bisherigen Welt: ihre Orte stehen wieder im Raster.
        await tester.tap(planet(WeltId.welt1));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('ort_karte_geldstadt')),
          findsOneWidget,
          reason: 'Welt 1 ist wieder ausgewählt.',
        );
        expect(
          schlossAn(WeltId.brauchwas),
          findsOneWidget,
          reason: 'Ohne Fortschritt auf dem Wunschmond bleibt Brauchwas zu.',
        );
      },
    );

    // Review zu Pull Request #71: Kosmos Sperr-Hinweis veraltete nach jedem
    // geschafften Ort (falsche Zahl, nach dem dritten Ort der Sperr-Satz
    // neben dem freien Planeten). Er wird aus dem Spielstand neu abgeleitet.
    testWidgets(
      'Kosmos Sperr-Hinweis zählt nach jedem geschafften Ort neu und weicht einem freien Planeten (R2)',
      (tester) async {
        alsAufloesung(tester, const Size(800, 1280));
        final stand = await weltMitStand(tester);
        final sprache = spracheVon(tester);
        const drei =
            'Wunschmond ist noch geschlossen. Hier musst du noch 3 Orte '
            'schaffen.';
        const zwei =
            'Wunschmond ist noch geschlossen. Hier musst du noch 2 Orte '
            'schaffen.';

        // Kind (0/3) tippt den gesperrten Wunschmond an.
        await tester.tap(planet(WeltId.wunschmond));
        await tester.pumpAndSettle();
        expect(
          find.text(drei),
          findsOneWidget,
          reason: 'Vorher steht der Sperr-Hinweis mit drei offenen Orten.',
        );

        // Ein Ort der bisherigen Welt geschafft (wie nach der Rückkehr aus
        // einem Minispiel): Blase und Sprachausgabe nennen zwei Orte.
        await stand.ortGeschafft(WeltId.welt1, Welt1Orte.bank, sterne: 2);
        await tester.pumpAndSettle();
        expect(
          find.text(zwei),
          findsOneWidget,
          reason: 'R2: Der Hinweis sagt kindgerecht, was jetzt noch fehlt.',
        );
        expect(
          find.text(drei),
          findsNothing,
          reason: 'Der veraltete Hinweis steht nicht mehr in der Blase.',
        );
        expect(
          sprache.aufrufe.last,
          zwei,
          reason: 'Kosmo hat den neuen Satz vorgelesen.',
        );

        // Dritter Ort: Der Wunschmond ist frei – neben dem freien Planeten
        // steht kein Sperr-Satz mehr, sondern die Begrüßung der ausgewählten
        // Welt (Welt 1).
        await stand.ortGeschafft(WeltId.welt1, Welt1Orte.geldstadt, sterne: 2);
        await stand.ortGeschafft(
          WeltId.welt1,
          Welt1Orte.einkaufsladen,
          sterne: 2,
        );
        await tester.pumpAndSettle();
        expect(
          schlossAn(WeltId.wunschmond),
          findsNothing,
          reason: 'Drei Orte geschafft: Der Wunschmond ist frei.',
        );
        expect(
          find.textContaining('noch geschlossen'),
          findsNothing,
          reason: 'R2: Kein Sperr-Satz neben dem freien Planeten.',
        );
        expect(
          find.text(KosmoTexte.welt),
          findsOneWidget,
          reason: 'Kosmo sagt die Begrüßung der ausgewählten Welt.',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.welt,
          reason: 'Kosmo hat die Begrüßung neu vorgelesen.',
        );

        // Ohne vorherigen Sperr-Hinweis löst eine Fortschritts-Änderung
        // keine zusätzliche Ansage aus.
        final zuvor = sprache.aufrufe.length;
        await stand.ortGeschafft(WeltId.welt1, Welt1Orte.bank, sterne: 3);
        await tester.pumpAndSettle();
        expect(
          sprache.aufrufe.length,
          zuvor,
          reason: 'Rückkehr ohne Sperr-Hinweis: keine zusätzliche Ansage.',
        );
      },
    );

    testWidgets(
      'Kosmos Sperr-Hinweis wartet auf die Rückkehr in die Spielwelt und auf das Ende der Level-Feier (R2)',
      (tester) async {
        alsAufloesung(tester, const Size(800, 1280));
        final stand = await weltMitStand(tester);
        final sprache = spracheVon(tester);
        const drei =
            'Wunschmond ist noch geschlossen. Hier musst du noch 3 Orte '
            'schaffen.';
        const zwei =
            'Wunschmond ist noch geschlossen. Hier musst du noch 2 Orte '
            'schaffen.';

        await tester.tap(planet(WeltId.wunschmond));
        await tester.pumpAndSettle();
        expect(find.text(drei), findsOneWidget);

        // Das Kind geht in die Bank und schafft den Ort dort (mit
        // Level-Aufstieg) – die Spielwelt liegt unter dem Ort.
        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('ort_screen_bank')), findsOneWidget);
        await stand.gibBelohnung(
          xpGewinn: 120,
          centGewinn: 10,
          sterneGewinn: 1,
          welt: WeltId.welt1,
          ort: Welt1Orte.bank,
        );
        await tester.pumpAndSettle();
        expect(
          stand.levelAufstiegAusstehend,
          isTrue,
          reason: 'Voraussetzung: Der Aufstieg wartet auf die Feier.',
        );
        expect(
          sprache.hatGesprochen(zwei),
          isFalse,
          reason: 'Kosmo redet dem Ort nicht dazwischen: Der Satz wartet.',
        );
        // (Die Spielwelt liegt unter dem Ort abseits der Bühne.)
        expect(
          find.text(drei, skipOffstage: false),
          findsOneWidget,
          reason: 'Unter dem Ort steht noch der Satz von vor dem Spiel.',
        );
        expect(
          find.text(zwei, skipOffstage: false),
          findsNothing,
          reason: 'Der neue Satz wartet auf die Rückkehr.',
        );

        // Rückkehr: Die Level-Feier steht vorne und hat das Wort.
        await tester.tap(find.byKey(const Key('ort_zurueck_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('levelup_feier')),
          findsOneWidget,
          reason: 'Der Level-Aufstieg wird in der Spielwelt gefeiert.',
        );
        expect(
          find.text(drei),
          findsOneWidget,
          reason: 'Hinter der Feier wartet der neue Satz noch.',
        );
        expect(sprache.hatGesprochen(zwei), isFalse);
        expect(
          sprache.aufrufe.last,
          KosmoTexte.levelAufstieg(stand.level),
          reason: 'Kosmo lobt den Aufstieg, sonst nichts.',
        );

        // Nach der Feier: Blase und Sprachausgabe nennen zwei Orte.
        await tester.tap(find.byKey(const Key('levelup_weiter')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('levelup_feier')), findsNothing);
        expect(
          find.text(zwei),
          findsOneWidget,
          reason: 'Nach der Feier steht der aktuelle Hinweis in der Blase.',
        );
        expect(find.text(drei), findsNothing);
        expect(
          sprache.aufrufe.last,
          zwei,
          reason: 'Kosmo liest den neuen Satz nach der Feier vor.',
        );

        // Ohne Level-Aufstieg (Herzstern, noch zwei Orte): Der Satz folgt
        // sofort mit der Rückkehr aus dem Ort.
        await tester.tap(planet(WeltId.herzstern));
        await tester.pumpAndSettle();
        const herzsternZwei =
            'Herzstern ist noch geschlossen. Hier musst du noch 2 Orte '
            'schaffen.';
        const herzsternEinen =
            'Herzstern ist noch geschlossen. Hier musst du noch einen Ort '
            'schaffen.';
        expect(find.text(herzsternZwei), findsOneWidget);
        await tester.tap(find.byKey(const Key('ort_karte_einkaufsladen')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('ort_screen_einkaufsladen')),
          findsOneWidget,
        );
        await stand.ortGeschafft(
          WeltId.welt1,
          Welt1Orte.einkaufsladen,
          sterne: 2,
        );
        await tester.pumpAndSettle();
        expect(
          sprache.hatGesprochen(herzsternEinen),
          isFalse,
          reason: 'Im Ort spricht Kosmo den Hinweis nicht.',
        );
        await tester.tap(find.byKey(const Key('ort_zurueck_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('levelup_feier')), findsNothing);
        expect(
          find.text(herzsternEinen),
          findsOneWidget,
          reason: 'Mit der Rückkehr steht der aktuelle Hinweis in der Blase.',
        );
        expect(
          sprache.aufrufe.last,
          herzsternEinen,
          reason: 'Kosmo liest ihn bei der Rückkehr vor.',
        );
      },
    );

    // Test-Befund zu PR #48 („Große oder kleine Packung“, Runde 4): Die
    // Belohnung im Minispiel löste einen Level-Aufstieg aus, und die
    // Level-Feier stand sofort unter dem Minispiel – unsichtbar, aber mit
    // Fanfare und Kosmos Lob, das dem Minispiel das Wort abschnitt (zwei
    // Sätze auf einmal). Wie die Welt-Feier (Review zu PR #37) wartet sie
    // jetzt im Spielstand und feiert erst mit der Rückkehr.
    testWidgets(
      'Level-Feier wartet auf die Rückkehr in die Spielwelt: Unter dem Ort weder Fanfare noch Lob, mit der Rückkehr Feier und genau ein Satz (Test-Befund zu PR #48)',
      (tester) async {
        alsAufloesung(tester, const Size(800, 1280));
        final stand = await weltMitStand(tester);
        final sprache = spracheVon(tester);
        final sound =
            (ServiceScope.maybeOf(
                      tester.element(find.byKey(const Key('welt_zurueck_button'))),
                    )!
                    .sound
                as SchaltbarerSoundService)
                .inner as FakeSoundService;
        final lob = KosmoTexte.levelAufstieg(2);

        // Das Kind geht in die Bank; die Belohnung dort bringt 120 XP → Level 2.
        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('ort_screen_bank')), findsOneWidget);
        final zuvor = sprache.aufrufe.length;
        await stand.gibBelohnung(
          xpGewinn: 120,
          centGewinn: 10,
          sterneGewinn: 1,
          welt: WeltId.welt1,
          ort: Welt1Orte.bank,
        );
        await tester.pumpAndSettle();
        expect(
          stand.levelAufstiegAusstehend,
          isTrue,
          reason: 'Voraussetzung: Der Aufstieg wartet auf die Feier.',
        );
        expect(
          find.byKey(const Key('levelup_feier'), skipOffstage: false),
          findsNothing,
          reason: 'Unter dem Ort wird die Feier nicht einmal gebaut.',
        );
        expect(
          sound.hatGespielt(SoundEffekt.levelUp),
          isFalse,
          reason: 'Unter dem Ort spielt keine Fanfare.',
        );
        expect(
          sprache.hatGesprochen(lob),
          isFalse,
          reason: 'Unter dem Ort spricht Kosmo das Lob nicht – es würde dem '
              'Minispiel das Wort abschneiden.',
        );
        expect(sprache.aufrufe.length, zuvor, reason: 'Unter dem Ort sagt Kosmo nichts neues.');

        // Rückkehr: Die Feier steht vorne, mit Fanfare und genau einem Lob.
        await tester.tap(find.byKey(const Key('ort_zurueck_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('levelup_feier')),
          findsOneWidget,
          reason: 'Mit der Rückkehr wird der Aufstieg in der Spielwelt gefeiert.',
        );
        expect(sound.hatGespielt(SoundEffekt.levelUp), isTrue, reason: 'Die Fanfare kommt mit der Feier.');
        expect(
          sprache.aufrufe.where((s) => s == lob).length,
          1,
          reason: 'Kosmo lobt den Aufstieg genau einmal – nicht schon unter dem Ort.',
        );
        expect(sprache.aufrufe.last, lob, reason: 'Kosmo lobt den Aufstieg, sonst nichts.');

        // „Weiter!“ beendet die Feier; der Spielstand meldet sie als gefeiert.
        await tester.tap(find.byKey(const Key('levelup_weiter')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('levelup_feier')), findsNothing);
        expect(stand.levelAufstiegAusstehend, isFalse, reason: 'Die Feier ist als gefeiert vermerkt.');
        expect(
          sprache.aufrufe.where((s) => s == lob).length,
          1,
          reason: 'Nach „Weiter!“ kommt kein zweites Lob.',
        );
      },
    );
  });

  // Issue „Planeten ohne sichtbare Namen, Auswahl kaum erkennbar“, AP1: Der
  // gewählte Planet ist größer mit hellem Rahmen (AK1), sein Name steht genau
  // einmal unter der Reihe und zieht mit der Wahl mit (AK2), und bei
  // 891×411 dp (Pixel 7 Pro, Querformat, mit Systemleisten) und 1280×800 dp
  // (Tablet, mit Systemleisten) überlappt nichts und nichts läuft über (AK3).
  group(
    'Gewählter Planet deutlich markiert, sein Name unter der Reihe '
    '(Issue „Planeten ohne sichtbare Namen …“, AK1–AK3)',
    () {
      Finder planet(WeltId welt) => find.byKey(Key('planet_${welt.name}'));
      Finder ring(WeltId welt) =>
          find.byKey(Key('fortschritts_ring_${welt.name}'));
      final name = find.byKey(const Key('planet_name'));

      /// Die Rahmen-Fläche der Karte [welt]: trägt nur beim gewählten
      /// Planeten einen Rand.
      Finder flaeche(WeltId welt) => find.descendant(
        of: planet(welt),
        matching: find.byType(DecoratedBox),
      ).first;

      /// Die Prüfgrößen des Issues: das Tablet (kleinste Zielauflösung) und
      /// das Pixel 7 Pro im Querformat, beide mit Systemleisten.
      const grossen = [
        ('quer_1280x800', Size(1280, 800), tabletSystemleistenInsets),
        ('quer_891x411', Size(891, 411), phoneQuerSafeAreaInsets),
      ];

      /// Die interaktiven Elemente der Spielwelt samt dem Namen: nichts davon
      /// darf sich überlappen.
      Map<String, Finder> elemente() => {
        for (final welt in WeltId.values) 'Planet ${welt.name}': planet(welt),
        for (final ort in placeRegistry.places) 'Karte ${ort.id}': find.byKey(Key('ort_karte_${ort.id}')),
        'Zurück zum Start': find.byKey(const Key('welt_zurueck_button')),
        'Garderoben-Knopf': find.byKey(const Key('charakter_ankleiden_button')),
        'Eltern-Knopf': find.byKey(const Key('eltern_knopf')),
        'Kosmos Sprechblase': find.byKey(const Key('companion_sprechblase')),
        'Name des Planeten': name,
      };

      for (final (bezeichnung, groesse, insets) in grossen) {
        testWidgets(
          'Unter der Planeten-Reihe steht genau einmal der Name des gewählten '
          'Planeten – zu Beginn „MünzRakete“ ($bezeichnung, AK2)',
          (tester) async {
            setzePruefViewport(
              tester,
              Pruefgroesse(name: bezeichnung, groesse: groesse, insets: insets),
            );
            await weltMitStand(tester);

            expect(
              name,
              findsOneWidget,
              reason: 'AK2: Es gibt genau einen Text mit Key planet_name.',
            );
            final text = tester.widget<Text>(name);
            expect(
              text.data,
              WeltKatalog.welt(WeltId.welt1).name,
              reason: 'AK2: Zu Beginn steht der Name der gewählten Welt '
                  '(WeltKatalog.welt(welt1).name) da.',
            );
            expect(text.data, 'MünzRakete', reason: 'AK2: wörtlich „MünzRakete“.');
            expect(
              text.style,
              AppText.hinweis,
              reason: 'AK2: Der Name steht im Stil AppText.hinweis.',
            );
            expect(
              text.maxLines,
              1,
              reason: 'AK2: Der Name bleibt in einer Zeile (kein Umbruch, der '
                  'das Layout drückt).',
            );
            expect(
              text.textAlign,
              TextAlign.center,
              reason: 'AK2: Der Name steht zentriert unter der Reihe.',
            );

            // Der Name liegt unter der Reihe und über den Orten – auf ganzer
            // Breite, damit er zentriert ist.
            final leiste = tester.getRect(find.byKey(const Key('planeten_leiste')));
            final nameRect = globaleBox(tester, name);
            expect(
              nameRect.top,
              greaterThanOrEqualTo(leiste.bottom - kantenToleranz),
              reason: 'AK2: Der Name beginnt unterhalb der Planeten-Reihe '
                  '(${nameRect.top - leiste.bottom} dp darunter).',
            );
            expect(
              nameRect.center.dx,
              closeTo(groesse.width / 2, kantenToleranz),
              reason: 'AK2: Der Name ist über die volle Breite zentriert.',
            );
            for (final ort in placeRegistry.places) {
              final kachel = tester.getRect(find.byKey(Key('ort_karte_${ort.id}')));
              expect(
                kachel.top,
                greaterThanOrEqualTo(nameRect.bottom - kantenToleranz),
                reason: 'AK3: Die Kachel „${ort.name}“ beginnt unter dem Namen.',
              );
            }

            // Der gewählte Planet ist der größere mit Rahmen (AK1) – auch im
            // kompakten Layout von 891×411.
            expect(
              tester.getSize(ring(WeltId.welt1)),
              const Size(
                AppPlanet.ringGroesseGewaehlt,
                AppPlanet.ringGroesseGewaehlt,
              ),
              reason: 'AK1: Der Ring des gewählten Planeten ist 72 dp groß.',
            );
            final rahmen =
                tester.widget<DecoratedBox>(flaeche(WeltId.welt1)).decoration
                    as BoxDecoration;
            expect(rahmen.border?.top.color, AppColors.primaerHell);
            expect(rahmen.border?.top.width, AppPlanet.rahmenBreiteGewaehlt);
          },
        );

        testWidgets(
          'Karten, Name und Orte überlappen bei $bezeichnung nicht, jedes '
          'Element ist treffbar und nichts läuft über (AK3)',
          (tester) async {
            setzePruefViewport(
              tester,
              Pruefgroesse(name: bezeichnung, groesse: groesse, insets: insets),
            );
            final waechter = LayoutWaechter();
            addTearDown(waechter.stoppen);
            await weltMitStand(tester);

            for (final eintrag in elemente().entries) {
              pruefeInteraktiv(
                tester,
                finder: eintrag.value,
                name: eintrag.key,
                minBreite: eintrag.key == 'Name des Planeten' ? 0 : AppTouch.min,
                minHoehe: eintrag.key == 'Name des Planeten' ? 0 : AppTouch.min,
              );
            }
            pruefeKeineUeberlappung(tester, interaktiv: elemente());
            waechter.pruefen();
          },
        );
      }

      testWidgets(
        'Nach Wahl eines anderen freien Planeten zeigt planet_name dessen '
        'Namen und die Markierung wechselt mit (AK1, AK2)',
        (tester) async {
          setzePruefViewport(
            tester,
            const Pruefgroesse(
              name: 'quer_1280x800',
              groesse: Size(1280, 800),
              insets: tabletSystemleistenInsets,
            ),
          );
          final stand = await weltMitStand(tester);
          expect(tester.widget<Text>(name).data, 'MünzRakete');

          // Wunschmond freischalten: drei geschaffte Orte in Welt 1.
          for (final ort in Welt1Orte.alle) {
            await stand.gibBelohnung(
              xpGewinn: 10,
              centGewinn: 10,
              sterneGewinn: 1,
              welt: WeltId.welt1,
              ort: ort,
            );
          }
          await tester.pumpAndSettle();
          await tester.tap(planet(WeltId.wunschmond));
          await tester.pumpAndSettle();

          expect(name, findsOneWidget, reason: 'AK2: weiterhin genau ein Name.');
          expect(
            tester.widget<Text>(name).data,
            WeltKatalog.welt(WeltId.wunschmond).name,
            reason: 'AK2: Nach der Wahl steht der Name des freien Planeten da '
                '(WeltKatalog.welt(wunschmond).name).',
          );
          expect(
            tester.widget<Text>(name).style,
            AppText.hinweis,
            reason: 'AK2: Der Stil bleibt AppText.hinweis.',
          );

          // Die Markierung ist mitgewechselt.
          expect(
            tester.getSize(ring(WeltId.wunschmond)).width,
            AppPlanet.ringGroesseGewaehlt,
            reason: 'AK1: Der neu gewählte Planet hat den 72-dp-Ring.',
          );
          expect(
            tester.getSize(ring(WeltId.welt1)).width,
            AppPlanet.ringGroesse,
            reason: 'AK1: Der abgewählte Planet ist wieder beim 64-dp-Ring.',
          );
          final gewaehlt =
              tester.widget<DecoratedBox>(flaeche(WeltId.wunschmond)).decoration
                  as BoxDecoration;
          expect(gewaehlt.border?.top.color, AppColors.primaerHell);
          expect(gewaehlt.border?.top.width, AppPlanet.rahmenBreiteGewaehlt);
          expect(
            (tester.widget<DecoratedBox>(flaeche(WeltId.welt1)).decoration
                    as BoxDecoration)
                .border,
            isNull,
            reason: 'AK1: Der abgewählte Planet trägt keinen Rahmen mehr.',
          );

          // Die Karten bleiben in einer Linie, der Name steht weiter unter
          // der Reihe und über dem Raster.
          final reiheMitte = tester.getRect(planet(WeltId.welt1)).center.dy;
          expect(
            tester.getRect(planet(WeltId.wunschmond)).center.dy,
            closeTo(reiheMitte, kantenToleranz),
            reason: 'AK1: Die größere Karte bleibt mittig in der Reihe.',
          );
          final nameRect = globaleBox(tester, name);
          final leiste = tester.getRect(find.byKey(const Key('planeten_leiste')));
          expect(
            nameRect.top,
            greaterThanOrEqualTo(leiste.bottom - kantenToleranz),
          );
          // Wunschmond hat noch keine Orte in der Registry – das Raster ist
          // leer; der Name steht trotzdem an seiner Stelle.
          expect(nameRect.center.dx, closeTo(640, kantenToleranz));
        },
      );
    },
  );
}

/// Minimaler vierter Ort nur für den Registry-Test.
class _VierterOrt extends Place {
  const _VierterOrt();

  @override
  String get id => 'vierter_ort';

  @override
  String get name => 'Spielplatz';

  @override
  Widget get pictogram => const Icon(Icons.sports_soccer, size: 120);

  @override
  Widget buildScreen(BuildContext context) => const SizedBox.shrink();
}
