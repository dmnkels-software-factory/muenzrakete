import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/rakete/raketen_regeln.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/ort_fortschritt.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/fortschritt/freischaltung_regeln.dart';
import 'package:muenzrakete/core/money/money.dart';
import 'package:muenzrakete/ui/screens/places/wunschmond/wunschliste_screen.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/primary_cta_button.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/pruefgroessen.dart';
import 'helpers/ui_checks.dart';

/// Wunschliste auf dem Wunschmond (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP3 – Akzeptanzkriterien 1 bis 3): Das Kind sortiert Wünsche
/// nach Preis, wählt ein Sparziel und sieht die Tage bis zum Ziel – ohne
/// Lesen; Anzahl und Preisbereich richten sich nach dem Alter; die neuen
/// Bildschirme haben Touch-Ziele ≥ 48 dp und keine Überlappungen.
///
/// Gespielt wie ein Kind auf beiden Tablet-Größen: Intro („Los!“) → ein
/// teurerer Wunsch springt zurück → der billigste rastet ein (Tipp), die
/// nächsten per Ziehen → Sparziel antippen → Sonnen erscheinen → Belohnung →
/// „Nochmal“ → zweite Runde → „Weiter“ zurück zum Wunschmond mit Häkchen.
/// Dazu mit 10 Jahren (fünf Wünsche, Ziffern) der Ablauf nur über Tips, und
/// der Abschluss des Wunschmonds (AK4): Sterne, Fortschrittsring, Raketenteil,
/// Feier und der freigeschaltete Brauchwas.
void main() {
  final los = find.byKey(const Key('wunschliste_los'));
  final belohnung = find.byKey(const Key('belohnung'));
  final herz = find.byKey(const Key('wunschliste_herz'));

  /// Öffnet den Wunschmond wie ein Kind: Spielstand mit drei geschafften Orten
  /// der ersten Welt (und optional [wunschmond] geschafften Orten dort) → App
  /// startet in der Spielwelt → Wunschmond antippen. Liefert den Fake der
  /// Sprachausgabe (die Aufrufe stehen in `aufrufe`).
  Future<FakeSpeechService> wunschmondOeffnen(
    WidgetTester tester, {
    int alter = 7,
    List<String> wunschmond = const [],
  }) async {
    final persistenz = InMemoryPersistence();
    final sprache = FakeSpeechService();
    final stand = GameState(
      persistenz: persistenz,
      alter: alter,
      fortschritt: {
        WeltId.welt1: {
          for (final ort in Welt1Orte.alle)
            ort: const OrtFortschritt(geschafft: true, sterne: 3),
        },
        if (wunschmond.isNotEmpty)
          WeltId.wunschmond: {
            for (final ort in wunschmond)
              ort: const OrtFortschritt(geschafft: true, sterne: 3),
          },
      },
    );
    await stand.charakterErstellen(const Character());
    await tester.pumpWidget(
      MuenzRaketeApp(
        sound: FakeSoundService(),
        sprache: sprache,
        persistenz: persistenz,
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('planet_wunschmond')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    return sprache;
  }

  /// Öffnet die Wunschliste wie ein Kind: Kachel (ohne Schloss) antippen.
  Future<FakeSpeechService> wunschlisteOeffnen(
    WidgetTester tester, {
    int alter = 7,
    List<String> wunschmond = const [],
  }) async {
    final sprache = await wunschmondOeffnen(
      tester,
      alter: alter,
      wunschmond: wunschmond,
    );
    expect(
      find.byKey(const Key('ort_karte_wunschliste')),
      findsOneWidget,
      reason: 'Der Wunschmond zeigt die Kachel der Wunschliste.',
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('ort_karte_wunschliste')),
        matching: find.byKey(const Key('ort_schloss')),
      ),
      findsNothing,
      reason: 'Die Kachel der Wunschliste trägt kein Schloss – das Spiel ist offen.',
    );
    await tester.tap(find.byKey(const Key('ort_karte_wunschliste')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ort_screen_wunschliste')),
      findsOneWidget,
      reason: 'Die Kachel der Wunschliste öffnet das Spiel.',
    );
    return sprache;
  }

  /// Prüft, dass [ziel] gelayoutet ist: vorhanden, mindestens 48 × 48 dp und
  /// an der Mitte treffbar.
  void pruefeZiel(WidgetTester tester, Finder ziel, String wo) {
    expect(ziel, findsOneWidget, reason: '$wo: Das Element steht da.');
    final rect = tester.getRect(ziel);
    expect(
      rect.width >= AppTouch.min && rect.height >= AppTouch.min,
      isTrue,
      reason: '$wo: Das Element ist ein Touch-Ziel ≥ 48 dp ($rect).',
    );
    expect(ziel.hitTestable(), findsOneWidget, reason: '$wo: Das Element ist treffbar.');
  }

  /// Kosmos Satz steht vollständig in der Sprechblase (nicht gekürzt).
  void pruefeBlase(WidgetTester tester, String wo) {
    final absatz = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byKey(const Key('companion_text')),
        matching: find.byType(RichText),
      ),
    );
    expect(
      absatz.didExceedMaxLines,
      isFalse,
      reason: '$wo: Kosmos Satz in der Sprechblase ist nicht gekürzt '
          '(${zeilenVon(absatz)} Zeilen).',
    );
  }

  Future<void> tippen(WidgetTester tester, Finder ziel) async {
    await tester.tap(ziel);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Zieht die Karte [von] (Tisch) auf [zu] (Fach) und wartet, bis der
  /// Bildschirm ruhig steht.
  Future<void> ziehen(WidgetTester tester, Finder von, Finder zu) async {
    final start = tester.getCenter(von);
    final ziel = tester.getCenter(zu);
    await tester.dragFrom(start, ziel - start);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Die Stücke der Münz-Reihe in [bereich] in Reihenfolge (Cent je Stück).
  List<int> muenzenCentListe(WidgetTester tester, Finder bereich) {
    final stuecke = <int>[];
    for (var i = 0; ; i++) {
      final muenze = find.descendant(
        of: bereich,
        matching: find.byKey(Key('muenz_$i')),
      );
      if (muenze.evaluate().isEmpty) break;
      stuecke.add(tester.widget<GeldStueckWidget>(muenze).cent);
    }
    return stuecke;
  }

  /// Summe der Münzen (Cent) in [bereich] – der Preis, wie das Kind ihn zählt.
  int muenzenCentIn(WidgetTester tester, Finder bereich) =>
      muenzenCentListe(tester, bereich).fold(0, (a, b) => a + b);

  /// Die Bilder der Wünsche, die gerade auf dem Tisch liegen.
  List<String> bilderAufDemTisch(WidgetTester tester) => [
    for (final element in find
        .descendant(
          of: find.byKey(const Key('wunschliste_tisch')),
          matching: find.byWidgetPredicate(
            (w) => w.key is ValueKey<String> &&
                (w.key as ValueKey<String>).value.startsWith('wunschliste_karte_'),
          ),
        )
        .evaluate())
      (element.widget.key as ValueKey<String>).value
          .substring('wunschliste_karte_'.length),
  ];

  /// Die Bilder der Wünsche auf dem Tisch, nach Preis aufsteigend (gelesen
  /// von den Münz-Reihen der Karten) – die richtige Reihenfolge.
  List<String> reihenfolgeAufDemTisch(WidgetTester tester) {
    final preise = <String, int>{};
    for (final bild in bilderAufDemTisch(tester)) {
      preise[bild] = muenzenCentIn(
        tester,
        find.byKey(Key('wunschliste_karte_$bild')),
      );
    }
    final bilder = preise.keys.toList()
      ..sort((a, b) => preise[a]!.compareTo(preise[b]!));
    return bilder;
  }

  /// Zahl der Sonnen in der Tages-Zeile.
  int sonnen(WidgetTester tester) {
    var n = 0;
    while (find.byKey(Key('wunschliste_tag_$n')).evaluate().isNotEmpty) {
      n++;
    }
    return n;
  }

  /// Vollen Sterne der Belohnung (0–3).
  int belohnungsSterne(WidgetTester tester) {
    var voll = 0;
    for (var i = 0; i < 3; i++) {
      final stern = tester.widget<SymbolBild>(find.byKey(Key('belohnung_stern_$i')));
      if (stern.symbol == Symbol.stern) voll++;
    }
    return voll;
  }

  /// Legt die Reihenfolge [bilder] (aufsteigend) komplett: die erste Karte per
  /// Tipp, die übrigen per Ziehen auf die Rangleiste.
  Future<void> allesLegen(WidgetTester tester, List<String> bilder) async {
    for (final (i, bild) in bilder.indexed) {
      final karte = find.byKey(Key('wunschliste_karte_$bild'));
      final fach = find.byKey(Key('wunschliste_fach_$i'));
      if (i == 0) {
        await tippen(tester, karte);
      } else {
        await ziehen(tester, karte, fach);
      }
      expect(
        find.byKey(Key('wunschliste_platz_$bild')),
        findsOneWidget,
        reason: '„$bild“ ist vom Tisch in die Reihe gewechselt (Fach $i).',
      );
      if (i < bilder.length - 1) {
        expect(
          find.byKey(Key('wunschliste_ziel_$bild')),
          findsNothing,
          reason: 'Fach $i: Vor dem letzten Wunsch wird noch nicht gewählt.',
        );
      }
    }
  }

  /// Liest die Opazität eines Schritts (0,35 = noch nicht dran).
  double schrittOpazitaet(WidgetTester tester, int nr) => tester
      .widget<Opacity>(find.byKey(Key('wunschliste_schritt_$nr')))
      .opacity;

  for (final (name: groessenName, groesse: groesse) in zielAufloesungen) {
    final wo = 'Wunschliste auf $groessenName';
    testWidgets(
      'Wunschliste auf $groessenName: Drei Wünsche mit 1–5 € als zählbare Münzen liegen '
      'auf dem Tisch, „Los!“ öffnet das Sortieren, ein teurerer Wunsch springt vom '
      'Fach zurück (Kosmo erklärt), der billigste rastet per Tipp ein, die nächsten per '
      'Ziehen; dann tippt das Kind ein Sparziel an – das Herz markiert es, so viele '
      'Sonnen erscheinen wie der Preis Euro hat, Kosmo nennt die Tage, die Belohnung '
      'kommt erst danach; „Nochmal“ legt eine neue Liste, die zweite Runde mit '
      '„Weiter“ führt zum Wunschmond mit Häkchen – ohne Layout-Fehler (AK1, AK3)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, groesse);
        final sprache = await wunschlisteOeffnen(tester);
        final stand = ZustandScope.of(
          tester.element(find.byKey(const Key('ort_screen_wunschliste'))),
        );
        final sterneDavor = stand.sterne;
        final geldDavor = stand.taschengeldCent;

        // Intro: „Los!“ ist gelayoutet und treffbar, Kosmo erklärt vollständig
        // und per Sprachausgabe; drei Karten auf dem Tisch, drei leere Fächer.
        pruefeZiel(tester, los, '$wo, Intro');
        pruefeZiel(tester, find.byKey(const Key('spiel_zurueck_button')), '$wo, Intro');
        pruefeBlase(tester, '$wo, Intro');
        expect(find.text(KosmoTexte.wunschlisteAnleitung), findsOneWidget,
            reason: '$wo, Intro: Kosmo erklärt das Spiel in der Blase.');
        expect(sprache.aufrufe.last, KosmoTexte.wunschlisteAnleitung,
            reason: '$wo, Intro: Kosmo liest die Erklärung vor.');
        final reihenfolge = reihenfolgeAufDemTisch(tester);
        expect(reihenfolge, hasLength(3), reason: '$wo, Intro: Drei Wünsche (Stufe 1).');
        final preise = <String, int>{};
        for (final bild in reihenfolge) {
          final karte = find.byKey(Key('wunschliste_karte_$bild'));
          pruefeZiel(tester, karte, '$wo, Intro, Karte $bild');
          preise[bild] = muenzenCentIn(tester, karte);
          final stuecke = muenzenCentListe(tester, karte);
          expect(stuecke, [for (var i = 0; i < preise[bild]! ~/ 100; i++) 100],
              reason: '$wo, Intro: Der Preis von „$bild“ ist in zählbaren 1-€-Stücken.');
          expect(preise[bild]!, inInclusiveRange(100, 500),
              reason: '$wo, Intro: Preisbereich 1–5 € (Tabelle 1, Stufe 1).');
          expect(
            find.descendant(
              of: karte,
              matching: find.byKey(const Key('muenz_reihe_ziffer')),
            ),
            findsNothing,
            reason: '$wo, Intro: In Stufe 1 steht keine Ziffer am Preis.',
          );
          expect(
            find.descendant(
              of: karte,
              matching: find.byKey(Key('wunschliste_bild_$bild')),
            ),
            findsOneWidget,
            reason: '$wo, Intro: Die Karte trägt ihr Bild – ohne Lesen erkennbar.',
          );
        }
        expect(preise.values.toSet(), hasLength(3), reason: '$wo, Intro: Alle Preise verschieden.');
        expect(preise[reihenfolge[0]]!, lessThan(preise[reihenfolge[1]]!));
        expect(preise[reihenfolge[1]]!, lessThan(preise[reihenfolge[2]]!));
        for (var i = 0; i < 3; i++) {
          pruefeZiel(tester, find.byKey(Key('wunschliste_fach_$i')), '$wo, Intro, Fach $i');
          expect(
            find.descendant(
              of: find.byKey(Key('wunschliste_fach_$i')),
              matching: find.byType(GeldStueckWidget),
            ),
            findsNothing,
            reason: '$wo, Intro: Fach $i ist leer.',
          );
        }
        expect(find.byKey(const Key('wunschliste_fach_3')), findsNothing,
            reason: '$wo, Intro: Stufe 1 hat drei Fächer.');
        expect(find.byKey(const Key('wunschliste_fach_dran')), findsNothing,
            reason: '$wo, Intro: Vor „Los!“ ist kein Fach dran.');
        expect(find.byType(TextField), findsNothing, reason: '$wo: Kein Textfeld – das Kind tippt nur.');
        expect(tester.testTextInput.hasAnyClients, isFalse, reason: '$wo: Keine Tastatur.');
        expect(schrittOpazitaet(tester, 1), 0.35, reason: '$wo, Intro: Vor „Los!“ ist kein Schritt dran.');
        expect(schrittOpazitaet(tester, 2), 0.35, reason: '$wo, Intro: Schritt 2 kommt noch.');
        expect(find.byKey(const Key('wunschliste_tag_0')), findsNothing,
            reason: '$wo, Intro: Noch kein Tag – kein Sparziel gewählt.');
        pruefeKeineUeberlappung(tester, interaktiv: {
          'Los': los,
          'Zurück': find.byKey(const Key('spiel_zurueck_button')),
          for (final bild in reihenfolge) 'Karte $bild': find.byKey(Key('wunschliste_karte_$bild')),
        });

        // „Los!“: Fach 0 ist dran (Tipphand), kein „Los!“ mehr.
        final zuvorLos = sprache.aufrufe.length;
        await tippen(tester, los);
        expect(los, findsNothing, reason: '$wo: Nach „Los!“ verschwindet der Start-Knopf.');
        expect(find.byKey(const Key('wunschliste_fach_dran')), findsOneWidget,
            reason: '$wo, Sortieren: Das erste Fach ist dran.');
        expect(schrittOpazitaet(tester, 1), 1.0, reason: '$wo, Sortieren: Schritt 1 ist dran.');
        expect(schrittOpazitaet(tester, 2), 0.35, reason: '$wo, Sortieren: Schritt 2 kommt noch.');
        expect(sprache.aufrufe.length, zuvorLos,
            reason: '$wo, Sortieren: Kosmo hat beim Start keinen weiteren Satz gesagt.');

        // Der teuerste Wunsch auf die Reihe: Er springt zurück – die Karte
        // bleibt auf dem Tisch, nichts liegt im Fach, Kosmo erklärt.
        final teuer = reihenfolge[2];
        final zuvor = sprache.aufrufe.length;
        await ziehen(tester, find.byKey(Key('wunschliste_karte_$teuer')), find.byKey(const Key('wunschliste_fach_2')));
        expect(find.byKey(Key('wunschliste_karte_$teuer')), findsOneWidget,
            reason: '$wo, Falsch: Die Karte ist zurück auf dem Tisch gesprungen.');
        expect(find.byKey(Key('wunschliste_platz_$teuer')), findsNothing,
            reason: '$wo, Falsch: Sie liegt nicht in der Reihe.');
        for (var i = 0; i < 3; i++) {
          expect(
            find.descendant(
              of: find.byKey(Key('wunschliste_fach_$i')),
              matching: find.byType(GeldStueckWidget),
            ),
            findsNothing,
            reason: '$wo, Falsch: Fach $i bleibt leer.',
          );
        }
        expect(sprache.aufrufe.length, zuvor + 1, reason: '$wo, Falsch: Kosmo sagt genau einen Satz.');
        expect(sprache.aufrufe.last, KosmoTexte.wunschlisteFalsch,
            reason: '$wo, Falsch: … dass ein anderer Wunsch der billigste ist.');
        expect(find.text(KosmoTexte.wunschlisteFalsch), findsOneWidget,
            reason: '$wo, Falsch: Derselbe Satz steht in der Blase.');
        pruefeBlase(tester, '$wo, Falsch');
        expect(find.byKey(const Key('wunschliste_fach_dran')), findsOneWidget,
            reason: '$wo, Falsch: Das erste Fach ist weiter dran.');

        // Der billigste Wunsch per Tipp: Er rastet in Fach 0 ein.
        final billig = reihenfolge[0];
        await tippen(tester, find.byKey(Key('wunschliste_karte_$billig')));
        expect(find.byKey(Key('wunschliste_platz_$billig')), findsOneWidget,
            reason: '$wo, Tipp: Der billigste Wunsch ist vom Tisch.');
        expect(muenzenCentIn(tester, find.byKey(Key('wunschliste_karte_$billig'))), preise[billig],
            reason: '$wo, Tipp: Seine Karte liegt mit ihrem Preis in Fach 0.');
        expect(tester.getRect(find.byKey(Key('wunschliste_karte_$billig'))).center.dx,
            closeTo(tester.getRect(find.byKey(const Key('wunschliste_fach_0'))).center.dx, 1),
            reason: '$wo, Tipp: … in Fach 0.');
        expect(sprache.aufrufe.last, KosmoTexte.wunschlisteRichtig,
            reason: '$wo, Tipp: Kosmo lobt.');
        expect(find.byKey(const Key('wunschliste_fach_dran')), findsOneWidget,
            reason: '$wo, Tipp: Jetzt ist Fach 1 dran.');
        expect(
          tester.getRect(find.byKey(const Key('wunschliste_fach_dran'))).center.dx,
          closeTo(tester.getRect(find.byKey(const Key('wunschliste_fach_1'))).center.dx, 1),
          reason: '$wo, Tipp: … nämlich Fach 1.',
        );

        // Die nächsten beiden per Ziehen auf ihr Fach.
        await ziehen(tester, find.byKey(Key('wunschliste_karte_${reihenfolge[1]}')), find.byKey(const Key('wunschliste_fach_1')));
        expect(find.byKey(Key('wunschliste_platz_${reihenfolge[1]}')), findsOneWidget,
            reason: '$wo, Ziehen: Der zweite Wunsch liegt in Fach 1.');
        expect(find.byKey(const Key('wunschliste_fach_dran')), findsOneWidget,
            reason: '$wo, Ziehen: Fach 2 ist dran.');
        final zuletzt = sprache.aufrufe.length;
        await ziehen(tester, find.byKey(Key('wunschliste_karte_$teuer')), find.byKey(const Key('wunschliste_fach_2')));
        expect(find.byKey(Key('wunschliste_platz_$teuer')), findsOneWidget,
            reason: '$wo, Ziehen: Der teuerste Wunsch liegt in Fach 2.');
        expect(sprache.aufrufe.length, zuletzt + 1, reason: '$wo, Sortiert: Kosmo sagt genau einen Satz.');
        expect(sprache.aufrufe.last, KosmoTexte.wunschlisteSortiert,
            reason: '$wo, Sortiert: … dass die Reihe steht und jetzt gewählt wird.');
        expect(find.text(KosmoTexte.wunschlisteSortiert), findsOneWidget,
            reason: '$wo, Sortiert: Derselbe Satz steht in der Blase.');
        pruefeBlase(tester, '$wo, Sortiert');
        expect(find.byKey(const Key('wunschliste_fach_dran')), findsNothing,
            reason: '$wo, Sortiert: Kein Fach mehr dran.');
        expect(bilderAufDemTisch(tester), isEmpty, reason: '$wo, Sortiert: Der Tisch ist leer.');
        for (var i = 0; i < 3; i++) {
          pruefeZiel(tester, find.byKey(Key('wunschliste_fach_$i')), '$wo, Sortiert, Fach $i');
        }
        pruefeKeineUeberlappung(tester, interaktiv: {
          'Zurück': find.byKey(const Key('spiel_zurueck_button')),
          for (final bild in reihenfolge) 'Ziel $bild': find.byKey(Key('wunschliste_ziel_$bild')),
        });
        expect(schrittOpazitaet(tester, 1), 1.0, reason: '$wo, Sortiert: Schritt 1 geschafft.');
        expect(schrittOpazitaet(tester, 2), 1.0, reason: '$wo, Sortiert: Schritt 2 ist dran.');
        expect(herz, findsNothing, reason: '$wo, Sortiert: Noch kein Sparziel.');

        // Sparziel: der mittlere Wunsch. Das Herz markiert ihn, so viele
        // Sonnen erscheinen, wie der Preis Euro kostet (1 € je Tag), Kosmo
        // nennt die Tage; die Belohnung kommt erst, wenn alle leuchten.
        final ziel = reihenfolge[1];
        final tage = preise[ziel]! ~/ 100;
        final zuvorWahl = sprache.aufrufe.length;
        await tester.tap(find.byKey(Key('wunschliste_ziel_$ziel')));
        await tester.pump(const Duration(milliseconds: 100));
        expect(herz, findsOneWidget, reason: '$wo, Wahl: Das Herz markiert das Sparziel.');
        expect(belohnung, findsNothing, reason: '$wo, Wahl: Während die Sonnen erscheinen, ist die Belohnung noch nicht da.');
        expect(sprache.aufrufe.length, zuvorWahl + 1, reason: '$wo, Wahl: Kosmo sagt genau einen Satz.');
        expect(sprache.aufrufe.last, KosmoTexte.wunschlisteGespart(tage),
            reason: '$wo, Wahl: … mit den Tagen bis zum Wunsch.');
        expect(find.byKey(const Key('wunschliste_tage_ziffer')), findsNothing,
            reason: '$wo, Wahl: In Stufe 1 stehen die Tage nur als Sonnen.');
        expect(stand.ortFortschritt(WeltId.wunschmond, WunschlisteOrt.idWert).sterne, 2,
            reason: '$wo, Wahl: Der Erfolg (ein Fehlversuch → 2 Sterne) steht sofort im Spielstand.');
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(belohnung, findsOneWidget, reason: '$wo, Wahl: Nach den Sonnen kommt die Belohnung.');
        expect(belohnungsSterne(tester), 2, reason: '$wo, Wahl: Ein Fehlversuch → 2 Sterne.');
        expect(sonnen(tester), tage, reason: '$wo, Wahl: $tage Sonne(n) für ${preise[ziel]} ct.');
        expect(herz, findsOneWidget, reason: '$wo, Wahl: Das Herz bleibt am Sparziel.');
        expect(sprache.aufrufe.length, zuvorWahl + 1,
            reason: '$wo, Wahl: Zum Erfolg spricht Kosmo genau einen Satz.');
        expect(find.text(KosmoTexte.wunschlisteGespart(tage)), findsOneWidget,
            reason: '$wo, Wahl: Derselbe Satz steht in der Blase.');
        pruefeBlase(tester, '$wo, Belohnung');
        expect(stand.sterne, sterneDavor + 2, reason: '$wo: Die zwei Sterne sind gebucht.');
        expect(stand.taschengeldCent, geldDavor + WunschlisteScreen.belohnungCent,
            reason: '$wo: Der Lohn ist gebucht.');
        expect(schrittOpazitaet(tester, 2), 1.0, reason: '$wo: Schritt 2 geschafft.');

        // „Nochmal“ in der Belohnung: frische Liste im Intro.
        pruefeZiel(tester, find.byKey(const Key('belohnung_nochmal_button')), '$wo, Belohnung');
        pruefeZiel(tester, find.byKey(const Key('belohnung_weiter_button')), '$wo, Belohnung');
        await tippen(tester, find.byKey(const Key('belohnung_nochmal_button')));
        expect(belohnung, findsNothing, reason: '$wo: „Nochmal“ schließt die Belohnung.');
        expect(herz, findsNothing, reason: '$wo, zweite Runde: Kein Herz mehr.');
        expect(sonnen(tester), 0, reason: '$wo, zweite Runde: Keine Sonne mehr.');
        expect(bilderAufDemTisch(tester), hasLength(3), reason: '$wo, zweite Runde: Drei Karten auf dem Tisch.');
        expect(find.text(KosmoTexte.wunschlisteAnleitung), findsOneWidget,
            reason: '$wo, zweite Runde: Kosmo erklärt erneut.');
        expect(sprache.aufrufe.last, KosmoTexte.wunschlisteAnleitung,
            reason: '$wo, zweite Runde: … und liest die Erklärung wieder vor.');
        pruefeBlase(tester, '$wo, zweite Runde');
        pruefeZiel(tester, los, '$wo, zweite Runde');

        // Zweite Runde ohne Fehler → 3 Sterne; „Weiter“ führt zum
        // Wunschmond mit Häkchen.
        await tippen(tester, los);
        final zweite = reihenfolgeAufDemTisch(tester);
        await allesLegen(tester, zweite);
        expect(find.text(KosmoTexte.wunschlisteSortiert), findsOneWidget,
            reason: '$wo, zweite Runde: Die Reihe steht.');
        await tippen(tester, find.byKey(Key('wunschliste_ziel_${zweite.last}')));
        expect(belohnung, findsOneWidget, reason: '$wo, zweite Runde: Belohnung.');
        expect(belohnungsSterne(tester), 3, reason: '$wo, zweite Runde: Ohne Fehler → 3 Sterne.');
        expect(stand.ortFortschritt(WeltId.wunschmond, WunschlisteOrt.idWert).sterne, 3,
            reason: '$wo, zweite Runde: Am Ort bleibt die bessere Sternzahl (3).');
        expect(stand.sterne, sterneDavor + 5, reason: '$wo: Die Sterne beider Runden sind gebucht.');
        await tippen(tester, find.byKey(const Key('belohnung_weiter_button')));
        expect(find.byKey(const Key('ort_screen_wunschliste')), findsNothing,
            reason: '$wo: „Weiter“ verlässt die Wunschliste.');
        expect(find.byKey(const Key('ort_karte_wunschliste')), findsOneWidget,
            reason: '$wo: Das Kind steht wieder auf dem Wunschmond.');
        expect(
          find.descendant(
            of: find.byKey(const Key('ort_karte_wunschliste')),
            matching: find.byKey(const Key('ort_haken')),
          ),
          findsOneWidget,
          reason: '$wo: Die Wunschliste trägt das Häkchen – der Ort ist geschafft.',
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('ort_karte_wunschliste')),
            matching: find.byKey(const Key('ort_stern_voll_2')),
          ),
          findsOneWidget,
          reason: '$wo: Die Kachel zeigt drei Sterne.',
        );
        waechter.pruefen();
      },
    );
  }

  testWidgets(
    'Wunschliste mit 10 Jahren auf dem Fire HD 10: fünf Wünsche à 1–20 € mit Ziffer neben '
    'den Münzen, 2 € je Tag – die Tages-Zeile zeigt die aufgerundeten Tage als Sonnen '
    'mit der Ziffer „N Tage“; alles lässt sich nur durch Tippen sortieren (AK2)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      final sprache = await wunschlisteOeffnen(tester, alter: 10);
      const wo = 'Wunschliste mit 10 Jahren';

      final reihenfolge = reihenfolgeAufDemTisch(tester);
      expect(reihenfolge, hasLength(5), reason: '$wo: Fünf Wünsche (Stufe 3).');
      expect(find.byKey(const Key('wunschliste_fach_5')), findsNothing,
          reason: '$wo: … und fünf Fächer, kein sechstes.');
      final preise = <String, int>{};
      for (final bild in reihenfolge) {
        final karte = find.byKey(Key('wunschliste_karte_$bild'));
        preise[bild] = muenzenCentIn(tester, karte);
        expect(preise[bild], inInclusiveRange(100, 2000),
            reason: '$wo: Preisbereich 1–20 € (Tabelle 1, Stufe 3).');
        final ziffer = find.descendant(
          of: karte,
          matching: find.byKey(const Key('muenz_reihe_ziffer')),
        );
        expect(ziffer, findsOneWidget, reason: '$wo: Ab Stufe 3 steht die Ziffer neben den Münzen.');
        expect(tester.widget<Text>(ziffer).data, '${preise[bild]! ~/ 100} €',
            reason: '$wo: Die Ziffer nennt den Preis.');
        // Entwurf Abschnitt 5: Zahlen ab Stufe 3 in 40–56 sp, damit ältere
        // Kinder den Preis auf einen Blick lesen (Sichtprüfung zu PR #37: Die
        // 20 sp der Karte waren zu klein).
        expect(tester.widget<Text>(ziffer).style?.fontSize, AppText.zahl.fontSize,
            reason: '$wo: Die Preis-Ziffer steht in 40 sp (AppText.zahl).');
        expect(tester.widget<Text>(ziffer).style?.fontSize, inInclusiveRange(40, 56),
            reason: '$wo: Die Preis-Ziffer liegt im Entwurfsbereich 40–56 sp.');
        // Ab Stufe 3 die größte Münze zuerst ([Geld.stueckeln]), nicht in
        // 1-€-Stücken gestückelt (Review PR #35).
        expect(muenzenCentListe(tester, karte), Geld.stueckeln(preise[bild]!),
            reason: '$wo: Standard-Stückelung, große Werte zuerst.');
        if (preise[bild]! >= 200) {
          expect(muenzenCentListe(tester, karte).first, greaterThan(100),
              reason: '$wo: Ein Preis ab 2 € beginnt nicht mit einem 1-€-Stück.');
        }
      }
      expect(preise.values.toSet(), hasLength(5), reason: '$wo: Alle Preise verschieden.');

      await tippen(tester, los);
      await allesLegen(tester, reihenfolge);
      expect(find.text(KosmoTexte.wunschlisteSortiert), findsOneWidget,
          reason: '$wo: Die Reihe steht.');

      // Das Sparziel: der teuerste Wunsch – Tage = Preis / 2, aufgerundet.
      final ziel = reihenfolge.last;
      final tage = (preise[ziel]! + 199) ~/ 200;
      await tippen(tester, find.byKey(Key('wunschliste_ziel_$ziel')));
      expect(belohnung, findsOneWidget, reason: '$wo: Belohnung nach den Sonnen.');
      expect(sonnen(tester), tage, reason: '$wo: $tage Sonne(n) für ${preise[ziel]} ct zu 2 € je Tag.');
      expect(
        tester.widget<Text>(find.byKey(const Key('wunschliste_tage_ziffer'))).data,
        '$tage Tage',
        reason: '$wo: Ab Stufe 3 steht die Ziffer „$tage Tage“ neben den Sonnen.',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('wunschliste_tage_ziffer'))).style?.fontSize,
        AppText.zahl.fontSize,
        reason: '$wo: Die Tages-Ziffer steht in 40 sp (Entwurf: Zahlen ab Stufe 3 40–56 sp).',
      );
      expect(sprache.aufrufe.last, KosmoTexte.wunschlisteGespart(tage),
          reason: '$wo: Kosmo nennt die Tage.');
      expect(belohnungsSterne(tester), 3, reason: '$wo: Ohne Fehler → 3 Sterne.');
      waechter.pruefen();
    },
  );

  testWidgets(
    'Wunschliste mit 9 Jahren auf dem Fire HD 10: vier Wünsche à 1–10 € als zählbare 1-€-Stücke '
    '(höchstens fünf je Zeile, ohne Ziffer), 1 € je Tag – auch zehn Stück in einer Karte ohne '
    'Überlauf; der Ablauf lässt sich nur durch Tippen spielen (AK2)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      await wunschlisteOeffnen(tester, alter: 9);
      const wo = 'Wunschliste mit 9 Jahren';

      final reihenfolge = reihenfolgeAufDemTisch(tester);
      expect(reihenfolge, hasLength(4), reason: '$wo: Vier Wünsche (Stufe 2).');
      expect(find.byKey(const Key('wunschliste_fach_4')), findsNothing,
          reason: '$wo: … und vier Fächer, kein fünftes.');
      final preise = <String, int>{};
      for (final bild in reihenfolge) {
        final karte = find.byKey(Key('wunschliste_karte_$bild'));
        pruefeZiel(tester, karte, '$wo, Karte $bild');
        preise[bild] = muenzenCentIn(tester, karte);
        expect(preise[bild], inInclusiveRange(100, 1000),
            reason: '$wo: Preisbereich 1–10 € (Tabelle 1, Stufe 2).');
        expect(muenzenCentListe(tester, karte),
            [for (var i = 0; i < preise[bild]! ~/ 100; i++) 100],
            reason: '$wo: Der Preis ist in zählbaren 1-€-Stücken.');
        expect(
          find.descendant(of: karte, matching: find.byKey(const Key('muenz_reihe_ziffer'))),
          findsNothing,
          reason: '$wo: In Stufe 2 steht keine Ziffer am Preis.',
        );
        // Höchstens fünf Stücke je Zeile: die Münzen stehen in höchstens zwei
        // verschiedenen Zeilen der Karte.
        final zeilen = <double>{};
        for (var i = 0; i < preise[bild]! ~/ 100; i++) {
          zeilen.add(tester.getCenter(find.descendant(
            of: karte,
            matching: find.byKey(Key('muenz_$i')),
          )).dy);
        }
        expect(zeilen.length, lessThanOrEqualTo(2),
            reason: '$wo: ${preise[bild]! ~/ 100} Stücke in höchstens zwei Reihen.');
      }
      expect(preise.values.toSet(), hasLength(4), reason: '$wo: Alle Preise verschieden.');

      await tippen(tester, los);
      await allesLegen(tester, reihenfolge);
      final ziel = reihenfolge.last;
      final tage = preise[ziel]! ~/ 100;
      await tippen(tester, find.byKey(Key('wunschliste_ziel_$ziel')));
      expect(belohnung, findsOneWidget, reason: '$wo: Belohnung nach den Sonnen.');
      expect(sonnen(tester), tage, reason: '$wo: $tage Sonne(n) für ${preise[ziel]} ct zu 1 € je Tag.');
      expect(find.byKey(const Key('wunschliste_tage_ziffer')), findsNothing,
          reason: '$wo: In Stufe 2 stehen die Tage nur als Sonnen.');
      expect(belohnungsSterne(tester), 3, reason: '$wo: Ohne Fehler → 3 Sterne.');
      waechter.pruefen();
    },
  );

  testWidgets(
    'Sind alle drei Orte des Wunschmonds mindestens einmal geschafft (Eisdiele und '
    'Rennen schon, jetzt die Wunschliste), zählt das für Sterne, Fortschrittsring, '
    'Raketenteil und Feier: Die Feier des Wunschmonds erscheint in der Übersicht, danach '
    'ist der Brauchwas freigeschaltet (AK4)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      final sprache = await wunschlisteOeffnen(
        tester,
        wunschmond: const ['eisdiele', 'sparschweinRennen'],
      );
      final stand = ZustandScope.of(
        tester.element(find.byKey(const Key('ort_screen_wunschliste'))),
      );
      const wo = 'Abschluss des Wunschmonds';
      expect(FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.brauchwas), isFalse,
          reason: '$wo: Vorher ist der Brauchwas noch gesperrt.');
      expect(RaketenRegeln.teile(stand), isNot(contains(RaketenRegeln.teilFuer(WeltId.wunschmond))),
          reason: '$wo: Vorher fehlt das Raketenteil des Wunschmonds.');
      final sterneDavor = stand.sterne;

      await tippen(tester, los);
      final reihenfolge = reihenfolgeAufDemTisch(tester);
      final zielCent = muenzenCentIn(
        tester,
        find.byKey(Key('wunschliste_karte_${reihenfolge.first}')),
      );
      await allesLegen(tester, reihenfolge);
      await tippen(tester, find.byKey(Key('wunschliste_ziel_${reihenfolge.first}')));
      expect(belohnung, findsOneWidget, reason: '$wo: Belohnung.');
      expect(stand.sterne, sterneDavor + 3, reason: '$wo: Die Sterne des Orts zählen.');
      expect(stand.weltenUngefeiert, contains(WeltId.wunschmond),
          reason: '$wo: Der Abschluss des Wunschmonds ist zur Feier vorgemerkt.');
      expect(FreischaltungsRegeln.weltAbgeschlossen(stand, WeltId.wunschmond), isTrue,
          reason: '$wo: Alle drei Orte geschafft – Fortschrittsring voll.');
      expect(FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.brauchwas), isTrue,
          reason: '$wo: Der Brauchwas ist freigeschaltet.');
      expect(RaketenRegeln.teile(stand), contains(RaketenRegeln.teilFuer(WeltId.wunschmond)),
          reason: '$wo: Das Raketenteil des Wunschmonds gehört zur Rakete.');

      // Die Feier des Wunschmonds wartet, solange das Spiel vorn liegt
      // (Review zu PR #37): kein Feier-Overlay unter der Belohnung und kein
      // Feier-Lob – auf dem Gerät schnitte es dem Minispiel das Wort ab, und
      // die Feier wäre nach „Weiter“ schon vorbei. Kosmo sagt hier nur den
      // Satz des Spiels.
      final feier = find.byKey(const Key('welt_feier'));
      final gesperrt = find.byKey(const Key('planet_gesperrt_brauchwas'));
      final spielSatz = KosmoTexte.wunschlisteGespart(zielCent ~/ 100);
      final feierLob = KosmoTexte.weltGefeiert(
        WeltId.wunschmond,
        RaketenRegeln.teilFuer(WeltId.wunschmond),
      );
      expect(feier, findsNothing,
          reason: '$wo: Unter dem Spiel steht keine Feier.');
      expect(sprache.hatGesprochen(feierLob), isFalse,
          reason: '$wo: Unter dem Spiel spricht Kosmo kein Feier-Lob.');
      expect(sprache.aufrufe.last, spielSatz,
          reason: '$wo: Kosmo sagt den Satz des Spiels – ungestört.');

      // „Weiter“ → zurück in der Übersicht: Erst jetzt erscheint die Feier
      // und Kosmo lobt – nach dem Satz des Spiels. Nur so weit pumpen, bis
      // der Ort vom Bildschirm gewichen ist: Ein `pumpAndSettle` liefe
      // durch die Feier hindurch (4 s) und beendete sie.
      await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('ort_screen_wunschliste')), findsNothing,
          reason: '$wo: „Weiter“ hat das Spiel verlassen.');
      expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget,
          reason: '$wo: Das Kind steht in der Übersicht.');
      expect(feier, findsOneWidget,
          reason: '$wo: Die Feier des Wunschmonds erscheint in der vorderen Übersicht.');
      expect(find.text(KosmoTexte.weltLob(WeltId.wunschmond)), findsOneWidget,
          reason: '$wo: Sie feiert den Wunschmond.');
      expect(sprache.hatGesprochen(feierLob), isTrue,
          reason: '$wo: Kosmo feiert den Wunschmond per Sprachausgabe.');
      expect(sprache.aufrufe.indexOf(feierLob), greaterThan(sprache.aufrufe.indexOf(spielSatz)),
          reason: '$wo: Das Feier-Lob kommt nach dem Satz des Spiels.');

      // Ein Tipp auf die Feier beendet sie; der Abschluss ist gefeiert, der
      // Brauchwas trägt kein Schloss mehr, der Schnäppchen-Stern bleibt zu.
      await tester.tap(feier);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(feier, findsNothing, reason: '$wo: Die Feier ist beendet.');
      expect(stand.weltenUngefeiert, isNot(contains(WeltId.wunschmond)),
          reason: '$wo: Die Feier ist als gefeiert vermerkt.');
      expect(FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.brauchwas), isTrue,
          reason: '$wo: Der Brauchwas bleibt freigeschaltet.');
      expect(FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.schnaepchenStern), isFalse,
          reason: '$wo: Der Schnäppchen-Stern dahinter bleibt gesperrt.');
      expect(gesperrt, findsNothing, reason: '$wo: Der Brauchwas trägt kein Schloss mehr.');
      waechter.pruefen();
    },
  );

  testWidgets(
    'Der „Los!“-Knopf der Wunschliste trägt den Koralle-Pfeil für den weißen '
    'CTA-Knopf – nicht das weiße Play-Symbol, das auf ihm unsichtbar wäre '
    '(Sichtprüfung zu PR #37, Entwurf: Symbole mit Kontrast ≥ 3:1)',
    (tester) async {
      alsAufloesung(tester, querKlein.groesse);
      await wunschlisteOeffnen(tester);
      final knopf = tester.widget<PrimaryCtaButton>(los);
      expect(knopf.symbol, Symbol.pfeilRechtsAktion,
          reason: 'Der Pfeil neben „Los!“ ist der Koralle-Pfeil (wie „Juhu!“ in der Bank) – '
              'das weiße Play-Symbol gehört auf die dunkle Minispiel-Karte.');
      expect(knopf.symbol, isNot(Symbol.play),
          reason: 'Weiß auf Weiß wäre für Kinder ohne Lesen unsichtbar.');
    },
  );
}
