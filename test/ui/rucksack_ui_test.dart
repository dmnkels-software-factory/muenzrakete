import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/spiele/rucksack_logik.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/ort_fortschritt.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/ui/screens/places/brauchwas/rucksack_screen.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/pruefgroessen.dart';
import 'helpers/ui_checks.dart';

/// Brauchwas betreten und Rucksack packen (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP4 – Akzeptanzkriterien 1 bis 5): Der Brauchwas ist nach
/// Freischaltung betretbar und zeigt drei Orte ohne Lesen erkennbar; Kosmo
/// stellt ihn per Sprachausgabe vor; beim Rucksack packen wählt das Kind nur,
/// was es wirklich braucht – ohne Lesen; die Anzahl der Auswahlmöglichkeiten
/// richtet sich nach dem Alter; die neuen Bildschirme haben Touch-Ziele
/// ≥ 48 dp und keine Überlappungen.
///
/// Gespielt wie ein Kind auf beiden Tablet-Größen: Wunschmond geschafft →
/// Brauchwas antippen (Kosmos Intro, drei Kacheln, zwei noch zu) → Rucksack
/// öffnen → Intro mit Szene und „Los!“ → der Haken zu früh (Kosmo zeigt auf
/// die Lücke) → eine Versuchung tippen (sie wackelt, bleibt liegen) → die
/// nötigen Sachen einpacken → „Fertig!“ → Belohnung mit Sternen → „Weiter“
/// zum Brauchwas mit Häkchen; mit 10 Jahren acht Kacheln und vier Fächer;
/// „Nochmal“ legt einen neuen Ausflug auf.
void main() {
  final los = find.byKey(const Key('rucksack_los'));
  final fertig = find.byKey(const Key('rucksack_fertig'));
  final belohnung = find.byKey(const Key('belohnung'));
  final zurueck = find.byKey(const Key('spiel_zurueck_button'));

  /// Öffnet den Brauchwas wie ein Kind: Spielstand mit allen Orten der
  /// ersten Welt und des Wunschmonds geschafft → App startet in der
  /// Spielwelt → Brauchwas antippen. Liefert den Fake der Sprachausgabe.
  Future<FakeSpeechService> brauchwasOeffnen(
    WidgetTester tester, {
    int alter = 7,
  }) async {
    final persistenz = InMemoryPersistence();
    final sprache = FakeSpeechService();
    final stand = GameState(
      persistenz: persistenz,
      alter: alter,
      fortschritt: {
        for (final welt in [WeltId.welt1, WeltId.wunschmond])
          welt: {
            for (final ort in WeltKatalog.orte(welt))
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
    expect(
      find.descendant(
        of: find.byKey(const Key('planet_brauchwas')),
        matching: find.byKey(const Key('planet_gesperrt_brauchwas')),
      ),
      findsNothing,
      reason: 'Vorab: Der Brauchwas ist freigeschaltet (Wunschmond geschafft).',
    );
    await tester.tap(find.byKey(const Key('planet_brauchwas')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    return sprache;
  }

  /// Öffnet das Rucksack-Packen wie ein Kind: Kachel (ohne Schloss) antippen.
  Future<FakeSpeechService> rucksackOeffnen(
    WidgetTester tester, {
    int alter = 7,
  }) async {
    final sprache = await brauchwasOeffnen(tester, alter: alter);
    expect(
      find.byKey(const Key('ort_karte_rucksack')),
      findsOneWidget,
      reason: 'Der Brauchwas zeigt die Kachel des Rucksacks.',
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('ort_karte_rucksack')),
        matching: find.byKey(const Key('ort_schloss')),
      ),
      findsNothing,
      reason: 'Die Kachel des Rucksacks trägt kein Schloss – das Spiel ist offen.',
    );
    await tester.tap(find.byKey(const Key('ort_karte_rucksack')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ort_screen_rucksack')),
      findsOneWidget,
      reason: 'Die Kachel öffnet das Rucksack-Packen.',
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

  /// Die IDs der Sachen, die gerade auf dem Tisch liegen (ihre Kacheln).
  List<String> sachenAufDemTisch(WidgetTester tester) => [
    for (final element in find
        .descendant(
          of: find.byKey(const Key('rucksack_tisch')),
          matching: find.byWidgetPredicate(
            (w) => w.key is ValueKey<String> &&
                (w.key as ValueKey<String>).value.startsWith('rucksack_gegenstand_'),
          ),
        )
        .evaluate())
      (element.widget.key as ValueKey<String>).value
          .substring('rucksack_gegenstand_'.length),
  ];

  /// Der Ausflug der Runde, gelesen aus dem Schlüssel der Szene.
  Ausflug ausflugDerRunde(WidgetTester tester) {
    final schluessel = tester
        .widget<SizedBox>(
          find.byWidgetPredicate(
            (w) => w.key is ValueKey<String> &&
                (w.key as ValueKey<String>).value.startsWith('rucksack_szene_'),
          ),
        )
        .key as ValueKey<String>;
    final id = schluessel.value.substring('rucksack_szene_'.length);
    return Ausfluege.alle.firstWhere((a) => a.id == id);
  }

  /// Die Ausflugs-Szene trägt ihr Bild.
  bool szeneTraegtBild(WidgetTester tester) => find
      .descendant(
        of: find.byKey(const Key('rucksack_kopfzeile')),
        matching: find.byWidgetPredicate(
          (w) => w is Image && w.image is AssetImage &&
              (w.image as AssetImage).assetName.startsWith('assets/images/ausflug_'),
        ),
      )
      .evaluate()
      .isNotEmpty;

  /// Vollen Sterne der Belohnung (0–3).
  int belohnungsSterne(WidgetTester tester) {
    var voll = 0;
    for (var i = 0; i < 3; i++) {
      final stern = tester.widget<SymbolBild>(find.byKey(Key('belohnung_stern_$i')));
      if (stern.symbol == Symbol.stern) voll++;
    }
    return voll;
  }

  /// Zahl der Fächer im Rucksack (gefüllt oder leer).
  int faecher(WidgetTester tester) {
    var n = 0;
    while (find.byKey(Key('rucksack_fach_$n')).evaluate().isNotEmpty) {
      pruefeZiel(tester, find.byKey(Key('rucksack_fach_$n')), 'Fach $n');
      n++;
    }
    return n;
  }

  /// Prüft, dass das Spiel ohne Lesen spielbar ist: keine Tastatur, jeder
  /// Knopf trägt ein Bild, jede Kachel ein Bild, die Szene ein Bild.
  void pruefeOhneLesen(WidgetTester tester, String wo) {
    expect(find.byType(TextField), findsNothing, reason: '$wo: Kein Textfeld – das Kind tippt nur.');
    expect(tester.testTextInput.hasAnyClients, isFalse, reason: '$wo: Keine Tastatur.');
    for (final schluessel in const ['rucksack_los', 'rucksack_fertig']) {
      final knopf = find.byKey(Key(schluessel));
      if (knopf.evaluate().isEmpty) continue;
      expect(
        find.descendant(of: knopf, matching: find.byType(Image)),
        findsWidgets,
        reason: '$wo: Der Knopf „$schluessel“ trägt ein Bild – ohne Lesen erkennbar.',
      );
    }
    for (final id in sachenAufDemTisch(tester)) {
      expect(
        find.byKey(Key('rucksack_bild_$id')),
        findsOneWidget,
        reason: '$wo: Die Kachel „$id“ trägt ihr Bild.',
      );
    }
    expect(szeneTraegtBild(tester), isTrue, reason: '$wo: Die Szene des Ausflugs ist ein Bild.');
  }

  testWidgets(
    'Brauchwas betreten: Kind mit geschafftem Wunschmond tippt den Planeten an – Kosmo stellt ihn per Sprachausgabe vor, drei Orte als Kacheln mit verschiedenen Bildern, Rucksack und Einkaufswagen offen (seit AP5), Kosmo hat Hunger mit Schloss; ein Tipp darauf sagt Kosmo „noch zu“ und bleibt auf dem Brauchwas (AK1, AK2)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      final sprache = await brauchwasOeffnen(tester);
      const wo = 'Brauchwas betreten';

      expect(
        sprache.aufrufe.last,
        KosmoTexte.weltIntroBrauchwas,
        reason: '$wo: Kosmo stellt den Brauchwas per Sprachausgabe vor.',
      );
      expect(
        find.text(KosmoTexte.weltIntroBrauchwas),
        findsOneWidget,
        reason: '$wo: Derselbe Satz steht in der Blase.',
      );
      pruefeBlase(tester, wo);
      expect(
        find.text('Brauchwas'),
        findsOneWidget,
        reason: '$wo: Unter der Planeten-Reihe steht der Name „Brauchwas“.',
      );
      final bilderJeOrt = <String, Set<String>>{};
      for (final ort in const ['rucksack', 'einkaufswagen', 'kosmoHunger']) {
        final kachel = find.byKey(Key('ort_karte_$ort'));
        pruefeZiel(tester, kachel, '$wo, Kachel $ort');
        final pfade = <String>{};
        for (final element in find
            .descendant(
              of: find.descendant(
                of: kachel,
                matching: find.byKey(const Key('kachel_grafik')),
              ),
              matching: find.byType(Image),
            )
            .evaluate()) {
          final anbieter = (element.widget as Image).image;
          if (anbieter is AssetImage) pfade.add(anbieter.assetName);
        }
        expect(pfade, isNotEmpty, reason: '$wo: Die Kachel „$ort“ trägt ein Bild.');
        bilderJeOrt[ort] = pfade;
      }
      expect(
        bilderJeOrt['rucksack']!.intersection(bilderJeOrt['einkaufswagen']!),
        isEmpty,
        reason: '$wo: Rucksack und Einkaufswagen zeigen verschiedene Bilder.',
      );
      expect(
        bilderJeOrt['rucksack']!.intersection(bilderJeOrt['kosmoHunger']!),
        isEmpty,
        reason: '$wo: Rucksack und Kosmo hat Hunger zeigen verschiedene Bilder.',
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('ort_karte_rucksack')),
          matching: find.byKey(const Key('ort_schloss')),
        ),
        findsNothing,
        reason: '$wo: Der Rucksack ist offen – kein Schloss.',
      );
      for (final ort in const ['rucksack', 'einkaufswagen']) {
        expect(
          find.descendant(
            of: find.byKey(Key('ort_karte_$ort')),
            matching: find.byKey(const Key('ort_schloss')),
          ),
          findsNothing,
          reason: '$wo: „$ort“ ist offen – kein Schloss.',
        );
      }
      expect(
        find.descendant(
          of: find.byKey(const Key('ort_karte_kosmoHunger')),
          matching: find.byKey(const Key('ort_schloss')),
        ),
        findsOneWidget,
        reason: '$wo: „kosmoHunger“ kommt erst später – Schloss erkennbar.',
      );
      pruefeKeineUeberlappung(tester, interaktiv: {
        'Rucksack': find.byKey(const Key('ort_karte_rucksack')),
        'Einkaufswagen': find.byKey(const Key('ort_karte_einkaufswagen')),
        'Kosmo hat Hunger': find.byKey(const Key('ort_karte_kosmoHunger')),
        'Zurück': find.byKey(const Key('welt_zurueck_button')),
      });

      // Ein Tipp auf einen noch zu gehenden Ort: Kosmo sagt es, die Welt bleibt.
      await tippen(tester, find.byKey(const Key('ort_karte_kosmoHunger')));
      expect(
        sprache.aufrufe.last,
        KosmoTexte.ortNochZu,
        reason: '$wo: Kosmo sagt, dass Kosmo hat Hunger noch zu ist.',
      );
      expect(
        find.text('Brauchwas'),
        findsOneWidget,
        reason: '$wo: Das Kind steht weiter auf dem Brauchwas.',
      );
      expect(
        find.byWidgetPredicate(
          (w) => w.key is ValueKey<String> &&
              (w.key as ValueKey<String>).value.startsWith('ort_screen_'),
        ),
        findsNothing,
        reason: '$wo: Kein Spiel hat sich geöffnet.',
      );
      waechter.pruefen();
    },
  );

  for (final (name: groessenName, groesse: groesse) in zielAufloesungen) {
    final wo = 'Rucksack packen auf $groessenName';
    testWidgets(
      'Rucksack packen auf $groessenName: Mit 7 Jahren liegen vier Sachen auf dem Tisch, zwei Fächer im Rucksack, die Szene zeigt den Ausflug; Kosmo sagt das Ziel; „Los!“ startet, der Haken zu früh zeigt auf die Lücke, eine Versuchung bleibt liegen (Kosmo erklärt), die nötigen Sachen wandern in die Fächer, „Fertig!“ bringt die Belohnung mit Sternen, „Weiter“ führt zum Brauchwas mit Häkchen – ohne Lesen, ohne Layout-Fehler (AK3, AK4, AK5)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, groesse);
        final sprache = await rucksackOeffnen(tester);
        final stand = ZustandScope.of(
          tester.element(find.byKey(const Key('ort_screen_rucksack'))),
        );
        final sterneDavor = stand.sterne;
        final geldDavor = stand.taschengeldCent;

        // Intro: Szene, vier Kacheln, zwei leere Fächer, „Los!“.
        pruefeZiel(tester, los, '$wo, Intro');
        pruefeZiel(tester, zurueck, '$wo, Intro');
        final ausflug = ausflugDerRunde(tester);
        final sachen = sachenAufDemTisch(tester);
        expect(sachen, hasLength(4), reason: '$wo, Intro: Vier Sachen (Stufe 1).');
        expect(faecher(tester), 2, reason: '$wo, Intro: Zwei Fächer (Stufe 1: 2 nötig).');
        for (final id in sachen) {
          pruefeZiel(tester, find.byKey(Key('rucksack_gegenstand_$id')), '$wo, Intro, Kachel $id');
        }
        expect(szeneTraegtBild(tester), isTrue, reason: '$wo, Intro: Die Szene ist ein Bild.');
        expect(
          sprache.aufrufe.last,
          KosmoTexte.rucksackAnleitung(ausflug.ansage),
          reason: '$wo, Intro: Kosmo sagt das Ausflugsziel und die Regel.',
        );
        expect(
          find.text(KosmoTexte.rucksackAnleitung(ausflug.ansage)),
          findsOneWidget,
          reason: '$wo, Intro: Derselbe Satz steht in der Blase.',
        );
        pruefeBlase(tester, '$wo, Intro');
        pruefeOhneLesen(tester, '$wo, Intro');
        expect(fertig, findsNothing, reason: '$wo, Intro: Vor „Los!“ gibt es keinen Haken.');
        pruefeKeineUeberlappung(tester, interaktiv: {
          'Los': los,
          'Zurück': zurueck,
          for (final id in sachen) 'Kachel $id': find.byKey(Key('rucksack_gegenstand_$id')),
        });

        // „Los!“: Der Haken ist da, „Los!“ weg, Kosmo schweigt.
        final zuvorLos = sprache.aufrufe.length;
        await tippen(tester, los);
        expect(los, findsNothing, reason: '$wo: Nach „Los!“ verschwindet der Start-Knopf.');
        pruefeZiel(tester, fertig, '$wo, Spielen');
        expect(sprache.aufrufe.length, zuvorLos, reason: '$wo, Spielen: Kosmo hat keinen neuen Satz gesagt.');
        pruefeOhneLesen(tester, '$wo, Spielen');

        // Der Haken zu früh: Kosmo zeigt auf die Lücke, keine Belohnung.
        var zuvor = sprache.aufrufe.length;
        await tippen(tester, fertig);
        expect(belohnung, findsNothing, reason: '$wo, Haken zu früh: Keine Belohnung.');
        expect(sprache.aufrufe.length, zuvor + 1, reason: '$wo, Haken zu früh: Kosmo sagt einen Satz.');
        expect(sprache.aufrufe.last, KosmoTexte.rucksackFehltNoch,
            reason: '$wo, Haken zu früh: … dass noch etwas fehlt.');
        expect(find.text(KosmoTexte.rucksackFehltNoch), findsOneWidget,
            reason: '$wo, Haken zu früh: Derselbe Satz in der Blase.');
        pruefeBlase(tester, '$wo, Haken zu früh');

        // Eine Versuchung tippen: Sie bleibt liegen, Kosmo erklärt.
        final versuchung = sachen.firstWhere((id) => !ausflug.braucht.contains(id));
        final noetige = sachen.where((id) => ausflug.braucht.contains(id)).toList();
        expect(noetige, hasLength(2), reason: '$wo: Zwei nötige Sachen (Stufe 1).');
        zuvor = sprache.aufrufe.length;
        await tippen(tester, find.byKey(Key('rucksack_gegenstand_$versuchung')));
        expect(
          find.byKey(Key('rucksack_gegenstand_$versuchung')),
          findsOneWidget,
          reason: '$wo, Versuchung: Die Sache bleibt auf dem Tisch.',
        );
        expect(
          find.byKey(Key('rucksack_platz_$versuchung')),
          findsNothing,
          reason: '$wo, Versuchung: Sie ist nicht im Rucksack.',
        );
        expect(sprache.aufrufe.length, zuvor + 1, reason: '$wo, Versuchung: Kosmo sagt einen Satz.');
        expect(sprache.aufrufe.last, KosmoTexte.rucksackFalsch,
            reason: '$wo, Versuchung: Kosmo erklärt ohne Vorwurf.');
        expect(find.text(KosmoTexte.rucksackFalsch), findsOneWidget,
            reason: '$wo, Versuchung: Derselbe Satz in der Blase.');
        pruefeBlase(tester, '$wo, Versuchung');
        expect(belohnung, findsNothing, reason: '$wo, Versuchung: Weiter packen.');

        // Die nötigen Sachen: Sie wandern in die Fächer, Kosmo lobt.
        for (final (i, id) in noetige.indexed) {
          zuvor = sprache.aufrufe.length;
          await tippen(tester, find.byKey(Key('rucksack_gegenstand_$id')));
          expect(
            find.byKey(Key('rucksack_platz_$id')),
            findsOneWidget,
            reason: '$wo, Einpacken: Der Platz von „$id“ ist leer.',
          );
          expect(
            find.descendant(
              of: find.byKey(Key('rucksack_fach_$i')),
              matching: find.byKey(Key('rucksack_eingepackt_$id')),
            ),
            findsOneWidget,
            reason: '$wo, Einpacken: „$id“ liegt im Fach $i.',
          );
          expect(sprache.aufrufe.length, zuvor + 1, reason: '$wo, Einpacken: Kosmo sagt einen Satz.');
          expect(sprache.aufrufe.last, KosmoTexte.rucksackRichtig,
              reason: '$wo, Einpacken: Kosmo lobt.');
          expect(
            tester.widget<SymbolBild>(find.byKey(Key('rucksack_fortschritt_$i'))).symbol,
            Symbol.stern,
            reason: '$wo, Einpacken: Der Fortschritts-Chip zählt $i + 1.',
          );
        }
        expect(belohnung, findsNothing, reason: '$wo, Eingepackt: Erst der Haken beendet.');
        pruefeKeineUeberlappung(tester, interaktiv: {
          'Fertig': fertig,
          'Zurück': zurueck,
          'Versuchung': find.byKey(Key('rucksack_gegenstand_$versuchung')),
        });

        // „Fertig!“: Belohnung mit zwei Sternen (zwei Fehlversuche), Kosmo jubelt.
        zuvor = sprache.aufrufe.length;
        await tippen(tester, fertig);
        expect(belohnung, findsOneWidget, reason: '$wo, Fertig: Die Belohnung steht.');
        expect(belohnungsSterne(tester), 2, reason: '$wo, Fertig: Zwei Fehlversuche → zwei Sterne.');
        expect(sprache.aufrufe.length, zuvor + 1, reason: '$wo, Fertig: Kosmo sagt einen Satz.');
        expect(sprache.aufrufe.last, KosmoTexte.rucksackFertig, reason: '$wo, Fertig: Kosmo jubelt.');
        expect(fertig, findsNothing, reason: '$wo, Fertig: Der Haken ist weg.');
        expect(stand.ortFortschritt(WeltId.brauchwas, 'rucksack').geschafft, isTrue,
            reason: '$wo, Fertig: Der Ort ist im Spielstand geschafft.');
        expect(stand.ortFortschritt(WeltId.brauchwas, 'rucksack').sterne, 2);
        expect(stand.sterne, sterneDavor + 2, reason: '$wo, Fertig: Sterne im Spielstand.');
        expect(stand.taschengeldCent, geldDavor + RucksackScreen.belohnungCent,
            reason: '$wo, Fertig: Taschengeld im Spielstand.');

        // „Weiter“ → Brauchwas mit Häkchen auf der Rucksack-Kachel.
        await tippen(tester, find.byKey(const Key('belohnung_weiter_button')));
        expect(
          find.byKey(const Key('ort_screen_rucksack')),
          findsNothing,
          reason: '$wo, Weiter: Das Spiel ist zu.',
        );
        expect(find.text('Brauchwas'), findsOneWidget, reason: '$wo, Weiter: Das Kind steht auf dem Brauchwas.');
        expect(
          find.descendant(
            of: find.byKey(const Key('ort_karte_rucksack')),
            matching: find.byKey(const Key('ort_haken')),
          ),
          findsOneWidget,
          reason: '$wo, Weiter: Die Rucksack-Kachel trägt ihr Häkchen.',
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('ort_karte_kosmoHunger')),
            matching: find.byKey(const Key('ort_schloss')),
          ),
          findsOneWidget,
          reason: '$wo, Weiter: Kosmo hat Hunger bleibt noch zu.',
        );
        waechter.pruefen();
      },
    );
  }

  testWidgets(
    'Rucksack packen mit 10 Jahren auf dem Fire HD 10: acht Sachen, vier Fächer; ohne Fehler gibt es drei Sterne; „Nochmal“ legt einen neuen Ausflug auf – ohne Layout-Fehler (AK4)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      final sprache = await rucksackOeffnen(tester, alter: 10);
      const wo = 'Rucksack packen mit 10 Jahren';
      final ausflug = ausflugDerRunde(tester);
      final sachen = sachenAufDemTisch(tester);
      expect(sachen, hasLength(8), reason: '$wo: Acht Sachen (Stufe 3).');
      expect(faecher(tester), 4, reason: '$wo: Vier Fächer (Stufe 3: 4 nötig).');
      expect(
        sachen.where((id) => ausflug.braucht.contains(id)),
        hasLength(4),
        reason: '$wo: Vier nötige Sachen – alles, was der Ausflug braucht.',
      );
      for (final id in sachen) {
        pruefeZiel(tester, find.byKey(Key('rucksack_gegenstand_$id')), '$wo, Kachel $id');
      }
      pruefeOhneLesen(tester, wo);
      pruefeBlase(tester, wo);
      pruefeKeineUeberlappung(tester, interaktiv: {
        'Los': los,
        'Zurück': zurueck,
        for (final id in sachen) 'Kachel $id': find.byKey(Key('rucksack_gegenstand_$id')),
      });

      await tippen(tester, los);
      for (final id in sachen.where((id) => ausflug.braucht.contains(id))) {
        await tippen(tester, find.byKey(Key('rucksack_gegenstand_$id')));
        expect(find.byKey(Key('rucksack_platz_$id')), findsOneWidget,
            reason: '$wo: „$id“ ist eingepackt.');
      }
      pruefeKeineUeberlappung(tester, interaktiv: {
        'Fertig': fertig,
        'Zurück': zurueck,
        for (final id in sachen.where((id) => !ausflug.braucht.contains(id)))
          'Kachel $id': find.byKey(Key('rucksack_gegenstand_$id')),
      });
      await tippen(tester, fertig);
      expect(belohnung, findsOneWidget, reason: '$wo: Die Belohnung steht.');
      expect(belohnungsSterne(tester), 3, reason: '$wo: Keine Fehler → drei Sterne.');
      expect(sprache.aufrufe.last, KosmoTexte.rucksackFertig);

      // „Nochmal“: ein neuer Ausflug, gleich im Spiel, die Belohnung weg.
      await tippen(tester, find.byKey(const Key('belohnung_nochmal_button')));
      expect(belohnung, findsNothing, reason: '$wo, Nochmal: Die Belohnung ist weg.');
      expect(los, findsNothing, reason: '$wo, Nochmal: Kein „Los!“ – das Kind kennt die Regel.');
      pruefeZiel(tester, fertig, '$wo, Nochmal');
      expect(sachenAufDemTisch(tester), hasLength(8), reason: '$wo, Nochmal: Neuer Tisch.');
      final neuer = ausflugDerRunde(tester);
      expect(
        sprache.aufrufe.last,
        KosmoTexte.rucksackAnleitung(neuer.ansage),
        reason: '$wo, Nochmal: Kosmo sagt das neue Ziel.',
      );
      expect(
        find.byKey(Key('rucksack_eingepackt_${ausflug.braucht.first}')),
        findsNothing,
        reason: '$wo, Nochmal: Der Rucksack ist leer.',
      );
      pruefeBlase(tester, '$wo, Nochmal');
      pruefeKeineUeberlappung(tester, interaktiv: {
        'Fertig': fertig,
        'Zurück': zurueck,
        for (final id in sachenAufDemTisch(tester))
          'Kachel $id': find.byKey(Key('rucksack_gegenstand_$id')),
      });
      waechter.pruefen();
    },
  );

  testWidgets(
    'Rucksack packen mit 9 Jahren: sechs Sachen und drei Fächer (Tabelle 1, Stufe 2)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querGross.groesse);
      await rucksackOeffnen(tester, alter: 9);
      const wo = 'Rucksack packen mit 9 Jahren';
      final ausflug = ausflugDerRunde(tester);
      final sachen = sachenAufDemTisch(tester);
      expect(sachen, hasLength(6), reason: '$wo: Sechs Sachen (Stufe 2).');
      expect(faecher(tester), 3, reason: '$wo: Drei Fächer (Stufe 2: 3 nötig).');
      expect(sachen.where((id) => ausflug.braucht.contains(id)), hasLength(3),
          reason: '$wo: Drei nötige Sachen.');
      pruefeOhneLesen(tester, wo);
      waechter.pruefen();
    },
  );
}
