import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/fortschritt/freischaltung_regeln.dart';
import 'package:muenzrakete/core/rakete/raketen_regeln.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/spiele/kosmo_hunger_logik.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/ort_fortschritt.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/ui/screens/places/brauchwas/kosmo_hunger_screen.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/primary_cta_button.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/pruefgroessen.dart';
import 'helpers/ui_checks.dart';

/// Kosmo hat Hunger auf Brauchwas (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP6 – Akzeptanzkriterien 1, 2 und 4): Das Kind entscheidet
/// zwischen Brot und Bonbon und erlebt die Folge für Kosmo – ohne Lesen;
/// Auswahl und Folgen richten sich nach der Altersstufe; als dritter Ort
/// schließt es den Brauchwas ab (Sterne, Fortschrittsring, Raketenteil,
/// Feier) und schaltet den Schnäppchen-Stern frei.
///
/// Gespielt wie ein Kind auf beiden Tablet-Größen: Wunschmond geschafft →
/// Brauchwas antippen → Kachel „Kosmo hat Hunger“ (ohne Schloss) → Intro mit
/// hungrigem Kosmo, zwei Tellern und „Los!“ → ein Bonbon: Kosmo lacht erst,
/// dann Zahnweh (Zahn-Symbol, Kosmo erklärt), „Weiter“ → nächste Runde mit
/// frischen Tellern → Brot: Kosmo froh (Herz) → … → „Fertig!“ → Belohnung
/// „Kosmo ist satt!“ mit Sternen → „Weiter“ zum Brauchwas mit Häkchen; mit
/// 10 Jahren drei Teller und vier Fächer; „Nochmal“ legt ein neues Spiel
/// auf; mit Rucksack und Einkaufswagen schon geschafft erscheint nach dem
/// Spiel die Feier des Brauchwas und der Schnäppchen-Stern ist frei.
void main() {
  final los = find.byKey(const Key('kosmoHunger_los'));
  final weiter = find.byKey(const Key('kosmoHunger_weiter'));
  final belohnung = find.byKey(const Key('belohnung'));
  final zurueck = find.byKey(const Key('spiel_zurueck_button'));

  /// Öffnet den Brauchwas wie ein Kind: Spielstand mit allen Orten der
  /// ersten Welt und des Wunschmonds geschafft (und optional [brauchwas]
  /// geschafften Orten dort) → App startet in der Spielwelt → Brauchwas
  /// antippen. Liefert den Fake der Sprachausgabe (Aufrufe in `aufrufe`).
  Future<FakeSpeechService> brauchwasOeffnen(
    WidgetTester tester, {
    int alter = 7,
    List<String> brauchwas = const [],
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
        if (brauchwas.isNotEmpty)
          WeltId.brauchwas: {
            for (final ort in brauchwas)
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
    await tester.tap(find.byKey(const Key('planet_brauchwas')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    return sprache;
  }

  /// Öffnet Kosmo hat Hunger wie ein Kind: Kachel (ohne Schloss) antippen.
  Future<FakeSpeechService> kosmoHungerOeffnen(
    WidgetTester tester, {
    int alter = 7,
    List<String> brauchwas = const [],
  }) async {
    final sprache = await brauchwasOeffnen(
      tester,
      alter: alter,
      brauchwas: brauchwas,
    );
    expect(
      find.byKey(const Key('ort_karte_kosmoHunger')),
      findsOneWidget,
      reason: 'Der Brauchwas zeigt die Kachel von Kosmo hat Hunger.',
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('ort_karte_kosmoHunger')),
        matching: find.byKey(const Key('ort_schloss')),
      ),
      findsNothing,
      reason: 'Die Kachel trägt kein Schloss – das Spiel ist offen.',
    );
    await tester.tap(find.byKey(const Key('ort_karte_kosmoHunger')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ort_screen_kosmoHunger')),
      findsOneWidget,
      reason: 'Die Kachel öffnet Kosmo hat Hunger.',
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
    expect(
      ziel.hitTestable(),
      findsOneWidget,
      reason: '$wo: Das Element ist treffbar.',
    );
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
      reason:
          '$wo: Kosmos Satz in der Sprechblase ist nicht gekürzt '
          '(${zeilenVon(absatz)} Zeilen).',
    );
  }

  Future<void> tippen(WidgetTester tester, Finder ziel) async {
    await tester.tap(ziel);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Die IDs der Snacks, deren Teller gerade auf dem Tisch stehen (die
  /// Kacheln `kosmoHunger_teller_<id>`), von links nach rechts.
  List<String> tellerAufDemTisch(WidgetTester tester) {
    final elemente =
        find
            .byWidgetPredicate(
              (w) =>
                  w.key is ValueKey<String> &&
                  (w.key as ValueKey<String>).value.startsWith(
                    'kosmoHunger_teller_',
                  ),
            )
            .evaluate()
            .toList()
          ..removeWhere(
            (e) =>
                (e.widget.key as ValueKey<String>).value ==
                'kosmoHunger_teller_teller',
          );
    String idVon(Element e) => ((e.widget.key as ValueKey<String>).value)
        .substring('kosmoHunger_teller_'.length);
    elemente.sort(
      (a, b) => tester
          .getRect(find.byElementPredicate((x) => identical(x, a)))
          .left
          .compareTo(
            tester
                .getRect(find.byElementPredicate((x) => identical(x, b)))
                .left,
          ),
    );
    return [for (final e in elemente) idVon(e)];
  }

  List<String> gesundeTeller(WidgetTester tester) => [
    for (final id in tellerAufDemTisch(tester))
      if (KosmoHungerVorrat.istGesund(id)) id,
  ];

  List<String> suesseTeller(WidgetTester tester) => [
    for (final id in tellerAufDemTisch(tester))
      if (!KosmoHungerVorrat.istGesund(id)) id,
  ];

  /// Der Teller mit dem Snack [id].
  Finder teller(String id) => find.byKey(Key('kosmoHunger_teller_$id'));

  /// Kosmos Gesicht, wie es gerade dasteht – der Schlüssel des Bilds
  /// (`kosmoHunger_kosmo_bild_<stimmung>`).
  String kosmoStimmung(WidgetTester tester) {
    final bild = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key as ValueKey<String>).value.startsWith(
            'kosmoHunger_kosmo_bild_',
          ),
    );
    expect(bild, findsOneWidget, reason: 'Genau ein Kosmo-Gesicht steht da.');
    final key = tester.widget(bild).key as ValueKey<String>;
    return key.value.substring('kosmoHunger_kosmo_bild_'.length);
  }

  /// Das Symbol im Fach [i] der Stimmungs-Reihe im Feld: `frage`, `herz`
  /// oder `zahnweh`.
  String reihenFach(WidgetTester tester, int i) {
    final fach = find.byKey(Key('kosmoHunger_reihe_$i'));
    expect(
      fach,
      findsOneWidget,
      reason: 'Fach $i der Stimmungs-Reihe steht da.',
    );
    final symbole = find.descendant(
      of: fach,
      matching: find.byType(SymbolBild),
    );
    if (symbole.evaluate().isNotEmpty) {
      return (tester.widget<SymbolBild>(symbole.first)).symbol.name;
    }
    final bilder = find.descendant(
      of: fach,
      matching: find.byWidgetPredicate(
        (w) => w is Image && w.image is AssetImage,
      ),
    );
    expect(bilder, findsOneWidget, reason: 'Fach $i zeigt sein Symbol.');
    final name =
        ((tester.widget<Image>(bilder.first)).image as AssetImage).assetName;
    return name.substring(name.lastIndexOf('/') + 1, name.length - 4);
  }

  /// Zahl der Fächer der Stimmungs-Reihe (im Feld).
  int faecher(WidgetTester tester) {
    var n = 0;
    while (find.byKey(Key('kosmoHunger_reihe_$n')).evaluate().isNotEmpty) {
      n++;
    }
    return n;
  }

  /// Das Symbol der Folge neben Kosmo (`herz`, `zahnweh`) oder `nichts`.
  String folgeSymbol(WidgetTester tester) {
    if (find.byKey(const Key('kosmoHunger_folge_herz')).evaluate().isNotEmpty) {
      return 'herz';
    }
    if (find
        .byKey(const Key('kosmoHunger_folge_zahnweh'))
        .evaluate()
        .isNotEmpty) {
      return 'zahnweh';
    }
    return 'nichts';
  }

  /// Der Snack [id] liegt noch mit seinem Bild auf dem Teller?
  bool snackDa(String id) =>
      find.byKey(Key('kosmoHunger_bild_$id')).evaluate().isNotEmpty;

  /// Vollen Sterne der Belohnung (0–3).
  int belohnungsSterne(WidgetTester tester) {
    var voll = 0;
    for (var i = 0; i < 3; i++) {
      final stern = tester.widget<SymbolBild>(
        find.byKey(Key('belohnung_stern_$i')),
      );
      if (stern.symbol == Symbol.stern) voll++;
    }
    return voll;
  }

  /// Prüft, dass das Spiel ohne Lesen spielbar ist: keine Tastatur, jeder
  /// Knopf trägt ein Bild, jeder Teller seinen Snack als Bild, Kosmo ist ein
  /// Bild, die Demo kommt ohne Text aus.
  void pruefeOhneLesen(WidgetTester tester, String wo) {
    expect(
      find.byType(TextField),
      findsNothing,
      reason: '$wo: Kein Textfeld – das Kind tippt nur.',
    );
    expect(
      tester.testTextInput.hasAnyClients,
      isFalse,
      reason: '$wo: Keine Tastatur.',
    );
    for (final schluessel in const ['kosmoHunger_los', 'kosmoHunger_weiter']) {
      final knopf = find.byKey(Key(schluessel));
      if (knopf.evaluate().isEmpty) continue;
      expect(
        find.descendant(of: knopf, matching: find.byType(Image)),
        findsWidgets,
        reason:
            '$wo: Der Knopf „$schluessel“ trägt ein Bild – ohne Lesen erkennbar.',
      );
    }
    for (final id in tellerAufDemTisch(tester)) {
      if (!snackDa(id)) continue;
      expect(
        find.descendant(
          of: teller(id),
          matching: find.byKey(Key('kosmoHunger_bild_$id')),
        ),
        findsOneWidget,
        reason: '$wo: Der Teller „$id“ trägt seinen Snack als Bild.',
      );
    }
    expect(
      find.descendant(
        of: find.byKey(const Key('kosmoHunger_kosmo')),
        matching: find.byType(Image),
      ),
      findsWidgets,
      reason: '$wo: Kosmo ist ein Bild (sein Gesicht zeigt die Stimmung).',
    );
    final demo = find.byKey(const Key('kosmoHunger_demo'));
    expect(
      find.descendant(of: demo, matching: find.byType(Text)),
      findsNothing,
      reason: '$wo: Die Bild-Demo neben Kosmo kommt ohne Text aus.',
    );
    expect(
      find.descendant(
        of: demo,
        matching: find.byWidgetPredicate((w) => w is Image || w is SymbolBild),
      ),
      findsWidgets,
      reason: '$wo: Die Bild-Demo zeigt Bilder.',
    );
  }

  for (final (name: groessenName, groesse: groesse) in zielAufloesungen) {
    final wo = 'Kosmo hat Hunger auf $groessenName';
    testWidgets(
      'Kosmo hat Hunger auf $groessenName: Mit 7 Jahren steht Kosmo hungrig da (offener Mund, Knurr-Linien), zwei Teller (ein gesunder Snack – Brot oder Apfel – und eine Süßigkeit als Bilder auf Tellern), die Stimmungs-Reihe drei Fächer mit Fragezeichen; Kosmo sagt die Regel per Sprachausgabe; „Los!“ startet (Kosmo schweigt); im Intro lässt sich kein Teller wählen; die Süßigkeit: Kosmo lacht erst („Mmh, süß!“), kein Weiter – dann Zahnweh (Zahn-Symbol, Kosmo erklärt ohne Vorwurf), das Fach zeigt den Zahn; „Weiter!“ → nächste Runde, Kosmo hat wieder Hunger, frische Teller, Kosmo sagt es; der gesunde Teller: Kosmo froh, Herz, Kosmo lobt ihn beim Namen; „Weiter!“ → dritte Runde, gesund → „Fertig!“ → Belohnung „Kosmo ist satt!“ mit Kosmo-Bild und 2 Sternen (eine Süßigkeit), Kosmo jubelt; „Weiter“ führt zum Brauchwas mit Häkchen und 2 Sternen auf der Kachel, der Schnäppchen-Stern bleibt gesperrt – ohne Lesen, ohne Layout-Fehler (AK1, AK2, AK3)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, groesse);
        final sprache = await kosmoHungerOeffnen(tester);
        final stand = ZustandScope.of(
          tester.element(find.byKey(const Key('ort_screen_kosmoHunger'))),
        );
        final sterneDavor = stand.sterne;
        final geldDavor = stand.taschengeldCent;

        // Intro: Kosmo hungrig, zwei Teller, drei Fächer, „Los!“.
        pruefeZiel(tester, los, '$wo, Intro');
        pruefeZiel(tester, zurueck, '$wo, Intro');
        expect(
          kosmoStimmung(tester),
          'hunger',
          reason: '$wo, Intro: Kosmo hat Hunger.',
        );
        final tellerIds = tellerAufDemTisch(tester);
        expect(
          tellerIds,
          hasLength(2),
          reason: '$wo, Intro: Zwei Teller (Stufe 1).',
        );
        expect(
          gesundeTeller(tester),
          hasLength(1),
          reason: '$wo, Intro: Ein gesunder Teller.',
        );
        expect(
          suesseTeller(tester),
          hasLength(1),
          reason: '$wo, Intro: Eine Süßigkeit.',
        );
        for (final id in tellerIds) {
          pruefeZiel(tester, teller(id), '$wo, Intro, Teller $id');
          expect(
            snackDa(id),
            isTrue,
            reason: '$wo, Intro: Der Snack „$id“ liegt auf dem Teller.',
          );
        }
        expect(
          faecher(tester),
          3,
          reason: '$wo, Intro: Drei Fächer (Stufe 1: 3 Runden).',
        );
        for (var i = 0; i < 3; i++) {
          expect(
            reihenFach(tester, i),
            'frage',
            reason: '$wo, Intro: Fach $i ist offen.',
          );
        }
        expect(
          folgeSymbol(tester),
          'nichts',
          reason: '$wo, Intro: Noch keine Folge.',
        );
        expect(
          weiter,
          findsNothing,
          reason: '$wo, Intro: Vor „Los!“ kein Weiter.',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.kosmoHungerAnleitung,
          reason: '$wo, Intro: Kosmo sagt die Regel per Sprachausgabe.',
        );
        expect(
          find.text(KosmoTexte.kosmoHungerAnleitung),
          findsOneWidget,
          reason: '$wo, Intro: Derselbe Satz steht in der Blase.',
        );
        pruefeBlase(tester, '$wo, Intro');
        pruefeOhneLesen(tester, '$wo, Intro');
        pruefeKeineUeberlappung(
          tester,
          interaktiv: {
            'Los': los,
            'Zurück': zurueck,
            for (final id in tellerIds) 'Teller $id': teller(id),
          },
        );

        // Im Intro lässt sich noch nichts wählen.
        final zuvorIntro = sprache.aufrufe.length;
        await tippen(tester, teller(suesseTeller(tester).first));
        expect(
          kosmoStimmung(tester),
          'hunger',
          reason: '$wo: Vor „Los!“ passiert nichts.',
        );
        expect(
          sprache.aufrufe.length,
          zuvorIntro,
          reason: '$wo: Vor „Los!“ sagt Kosmo nichts Neues.',
        );

        // „Los!“: Kosmo schweigt, die Teller sind wählbar.
        final zuvorLos = sprache.aufrufe.length;
        await tippen(tester, los);
        expect(
          los,
          findsNothing,
          reason: '$wo: Nach „Los!“ ist der Start-Knopf weg.',
        );
        expect(
          sprache.aufrufe.length,
          zuvorLos,
          reason: '$wo: Kosmo hat beim Start keinen neuen Satz gesagt.',
        );
        expect(
          weiter,
          findsNothing,
          reason: '$wo, Spielen: Vor der Wahl kein Weiter.',
        );
        pruefeOhneLesen(tester, '$wo, Spielen');

        // Runde 1 – das Bonbon: Kosmo lacht erst, dann Zahnweh.
        final bonbon = suesseTeller(tester).first;
        var zuvor = sprache.aufrufe.length;
        await tester.tap(teller(bonbon));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          kosmoStimmung(tester),
          'froh',
          reason: '$wo, Bonbon (Teil 1): Kosmo lacht erst.',
        );
        expect(
          snackDa(bonbon),
          isFalse,
          reason: '$wo, Bonbon: Der Teller ist leer gegessen.',
        );
        expect(
          folgeSymbol(tester),
          'nichts',
          reason: '$wo, Bonbon (Teil 1): Noch kein Zahnweh-Symbol.',
        );
        expect(
          weiter,
          findsNothing,
          reason: '$wo, Bonbon (Teil 1): Die Folge läuft – kein Weiter.',
        );
        expect(
          sprache.aufrufe.length,
          zuvor + 1,
          reason: '$wo, Bonbon (Teil 1): Kosmo sagt einen Satz.',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.kosmoHungerSuess,
          reason: '$wo, Bonbon (Teil 1): …dass es ihm schmeckt.',
        );
        await tester.pumpAndSettle();
        expect(
          kosmoStimmung(tester),
          'zahnweh',
          reason: '$wo, Bonbon (Teil 2): Kosmo hat Zahnweh.',
        );
        expect(
          folgeSymbol(tester),
          'zahnweh',
          reason: '$wo, Bonbon (Teil 2): Das Zahnweh-Symbol steht neben Kosmo.',
        );
        expect(
          reihenFach(tester, 0),
          'zahnweh',
          reason: '$wo, Bonbon: Fach 0 zeigt den Zahn.',
        );
        expect(
          reihenFach(tester, 1),
          'frage',
          reason: '$wo, Bonbon: Fach 1 bleibt offen.',
        );
        expect(
          sprache.aufrufe.length,
          zuvor + 2,
          reason: '$wo, Bonbon (Teil 2): Kosmo sagt den zweiten Satz.',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.kosmoHungerZahnweh,
          reason:
              '$wo, Bonbon (Teil 2): Kosmo erklärt die Zahnweh ohne Vorwurf.',
        );
        expect(
          find.text(KosmoTexte.kosmoHungerZahnweh),
          findsOneWidget,
          reason: '$wo, Bonbon (Teil 2): Derselbe Satz in der Blase.',
        );
        pruefeBlase(tester, '$wo, Bonbon (Teil 2)');
        expect(
          belohnung,
          findsNothing,
          reason: '$wo, Bonbon: Noch zwei Runden.',
        );
        pruefeZiel(tester, weiter, '$wo, Bonbon (Teil 2)');
        pruefeKeineUeberlappung(
          tester,
          interaktiv: {'Weiter': weiter, 'Zurück': zurueck},
        );
        pruefeOhneLesen(tester, '$wo, Bonbon (Teil 2)');

        // „Weiter!“ → Runde 2: Kosmo hat wieder Hunger, frische Teller.
        var zuvorWeiter = sprache.aufrufe.length;
        await tippen(tester, weiter);
        expect(
          kosmoStimmung(tester),
          'hunger',
          reason: '$wo, Runde 2: Kosmo hat wieder Hunger.',
        );
        expect(
          folgeSymbol(tester),
          'nichts',
          reason: '$wo, Runde 2: Die Folge ist weg.',
        );
        expect(
          tellerAufDemTisch(tester),
          hasLength(2),
          reason: '$wo, Runde 2: Zwei frische Teller.',
        );
        for (final id in tellerAufDemTisch(tester)) {
          expect(
            snackDa(id),
            isTrue,
            reason: '$wo, Runde 2: Snack „$id“ liegt auf dem Teller.',
          );
        }
        expect(
          weiter,
          findsNothing,
          reason: '$wo, Runde 2: Vor der Wahl kein Weiter.',
        );
        expect(
          sprache.aufrufe.length,
          zuvorWeiter + 1,
          reason: '$wo, Runde 2: Kosmo sagt einen Satz.',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.kosmoHungerNaechsteRunde,
          reason: '$wo, Runde 2: …dass Kosmo schon wieder Hunger hat.',
        );
        pruefeBlase(tester, '$wo, Runde 2');

        // Runde 2 – der gesunde Teller (Brot oder Apfel, per Zufall):
        // Kosmo froh, Herz, Lob beim Namen.
        final gesund = gesundeTeller(tester).first;
        final gesundName = KosmoHungerVorrat.finde(gesund)!.name;
        final woGesund = '$wo, $gesundName';
        zuvor = sprache.aufrufe.length;
        await tippen(tester, teller(gesund));
        expect(
          kosmoStimmung(tester),
          'froh',
          reason: '$woGesund: Kosmo ist froh.',
        );
        expect(
          folgeSymbol(tester),
          'herz',
          reason: '$woGesund: Das Herz steht neben Kosmo.',
        );
        expect(
          snackDa(gesund),
          isFalse,
          reason: '$woGesund: Der Teller ist leer gegessen.',
        );
        expect(
          reihenFach(tester, 1),
          'herz',
          reason: '$woGesund: Fach 1 zeigt das Herz.',
        );
        expect(
          sprache.aufrufe.length,
          zuvor + 1,
          reason: '$woGesund: Kosmo sagt einen Satz.',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.kosmoHungerGesund(gesundName),
          reason: '$woGesund: Kosmo lobt den Teller beim Namen.',
        );
        pruefeZiel(tester, weiter, woGesund);
        pruefeKeineUeberlappung(
          tester,
          interaktiv: {'Weiter': weiter, 'Zurück': zurueck},
        );
        pruefeOhneLesen(tester, woGesund);

        // „Weiter!“ → Runde 3 (die letzte): gesund → „Fertig!“ → Belohnung.
        await tippen(tester, weiter);
        expect(
          find.text('Fertig!'),
          findsNothing,
          reason: '$wo, Runde 3: Vor der Wahl gibt es keinen Fertig-Knopf.',
        );
        final gesund3 = gesundeTeller(tester).first;
        await tippen(tester, teller(gesund3));
        expect(
          reihenFach(tester, 2),
          'herz',
          reason: '$wo, Runde 3: Fach 2 zeigt das Herz.',
        );
        expect(
          weiter,
          findsOneWidget,
          reason: '$wo, Runde 3: Der Weiter-Knopf steht da.',
        );
        expect(
          tester.widget<PrimaryCtaButton>(weiter).label,
          'Fertig!',
          reason:
              '$wo, Runde 3: In der letzten Runde heißt der Knopf „Fertig!“.',
        );
        pruefeKeineUeberlappung(
          tester,
          interaktiv: {'Fertig': weiter, 'Zurück': zurueck},
        );
        zuvor = sprache.aufrufe.length;
        await tippen(tester, weiter);
        expect(
          belohnung,
          findsOneWidget,
          reason: '$wo, Fertig: Die Belohnung steht.',
        );
        expect(
          find.text('Kosmo ist satt!'),
          findsOneWidget,
          reason: '$wo, Fertig: Die Belohnung feiert den satten Kosmo.',
        );
        expect(
          find.byKey(const Key('kosmoHunger_abzeichen')),
          findsOneWidget,
          reason: '$wo, Fertig: Die Belohnung trägt Kosmos Bild.',
        );
        expect(
          belohnungsSterne(tester),
          2,
          reason: '$wo, Fertig: Eine Süßigkeit → zwei Sterne.',
        );
        expect(
          sprache.aufrufe.length,
          zuvor + 1,
          reason: '$wo, Fertig: Kosmo sagt einen Satz.',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.kosmoHungerFertig,
          reason: '$wo, Fertig: Kosmo jubelt.',
        );
        expect(
          weiter,
          findsNothing,
          reason: '$wo, Fertig: Der Weiter-Knopf ist weg.',
        );
        expect(
          stand.ortFortschritt(WeltId.brauchwas, 'kosmoHunger').geschafft,
          isTrue,
          reason: '$wo, Fertig: Der Ort ist im Spielstand geschafft.',
        );
        expect(stand.ortFortschritt(WeltId.brauchwas, 'kosmoHunger').sterne, 2);
        expect(
          stand.sterne,
          sterneDavor + 2,
          reason: '$wo, Fertig: Sterne im Spielstand.',
        );
        expect(
          stand.taschengeldCent,
          geldDavor + KosmoHungerScreen.belohnungCent,
          reason: '$wo, Fertig: Taschengeld im Spielstand.',
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('belohnung')),
            matching: find.byType(TextField),
          ),
          findsNothing,
          reason: '$wo, Fertig: Kein Textfeld.',
        );

        // „Weiter“ → Brauchwas mit Häkchen und Sternen; Schnäppchen-Stern bleibt zu.
        await tippen(tester, find.byKey(const Key('belohnung_weiter_button')));
        expect(
          find.byKey(const Key('ort_screen_kosmoHunger')),
          findsNothing,
          reason: '$wo, Weiter: Das Spiel ist zu.',
        );
        expect(
          find.text('Brauchwas'),
          findsOneWidget,
          reason: '$wo, Weiter: Das Kind steht auf dem Brauchwas.',
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('ort_karte_kosmoHunger')),
            matching: find.byKey(const Key('ort_haken')),
          ),
          findsOneWidget,
          reason: '$wo, Weiter: Die Kachel trägt ihr Häkchen.',
        );
        expect(
          find.byKey(const Key('planet_gesperrt_schnaepchenStern')),
          findsOneWidget,
          reason:
              '$wo, Weiter: Der Schnäppchen-Stern bleibt gesperrt (Rucksack und Einkaufswagen offen).',
        );
        waechter.pruefen();
      },
    );
  }

  testWidgets(
    'Kosmo hat Hunger mit 10 Jahren auf dem Fire HD 10: drei Teller (Brot, Apfel und eine Süßigkeit) je Runde, vier Fächer; vier gesunde Runden → drei Sterne; „Nochmal“ legt ein neues Spiel an (Runde 1, leere Fächer, frische Teller, Kosmo sagt die Regel, gleich im Spiel), eine Süßigkeit in jeder der vier Runden → ein Stern, die Belohnung zeigt Kosmo mit Zahnweh und Kosmo bleibt freundlich – ohne Layout-Fehler (AK1, AK2)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      final sprache = await kosmoHungerOeffnen(tester, alter: 10);
      const wo = 'Kosmo hat Hunger mit 10 Jahren';

      expect(
        tellerAufDemTisch(tester),
        hasLength(3),
        reason: '$wo: Drei Teller (Stufe 3).',
      );
      expect(
        gesundeTeller(tester),
        hasLength(2),
        reason: '$wo: Zwei gesunde Teller.',
      );
      expect(
        suesseTeller(tester),
        hasLength(1),
        reason: '$wo: Eine Süßigkeit.',
      );
      expect(
        faecher(tester),
        4,
        reason: '$wo: Vier Fächer (Stufe 3: 4 Runden).',
      );
      for (final id in tellerAufDemTisch(tester)) {
        pruefeZiel(tester, teller(id), '$wo, Teller $id');
      }
      pruefeKeineUeberlappung(
        tester,
        interaktiv: {
          'Los': los,
          for (final id in tellerAufDemTisch(tester)) 'Teller $id': teller(id),
        },
      );
      pruefeOhneLesen(tester, wo);

      await tippen(tester, los);
      for (var r = 0; r < 4; r++) {
        expect(
          tellerAufDemTisch(tester),
          hasLength(3),
          reason: '$wo, Runde ${r + 1}: Drei Teller.',
        );
        expect(
          gesundeTeller(tester),
          hasLength(2),
          reason: '$wo, Runde ${r + 1}: Zwei gesunde.',
        );
        await tippen(tester, teller(gesundeTeller(tester).first));
        expect(
          kosmoStimmung(tester),
          'froh',
          reason: '$wo, Runde ${r + 1}: Kosmo froh.',
        );
        expect(
          reihenFach(tester, r),
          'herz',
          reason: '$wo, Runde ${r + 1}: Fach $r zeigt das Herz.',
        );
        pruefeKeineUeberlappung(
          tester,
          interaktiv: {'Weiter': weiter, 'Zurück': zurueck},
        );
        await tippen(tester, weiter);
      }
      expect(
        belohnung,
        findsOneWidget,
        reason: '$wo: Belohnung nach vier Runden.',
      );
      expect(
        belohnungsSterne(tester),
        3,
        reason: '$wo: Ohne Süßigkeit → drei Sterne.',
      );
      expect(
        sprache.aufrufe.last,
        KosmoTexte.kosmoHungerFertig,
        reason: '$wo: Kosmo jubelt.',
      );

      // „Nochmal“: ein neues Spiel, gleich im Spiel.
      final zuvorNochmal = sprache.aufrufe.length;
      await tippen(tester, find.byKey(const Key('belohnung_nochmal_button')));
      expect(
        belohnung,
        findsNothing,
        reason: '$wo (Nochmal): Die Belohnung ist weg.',
      );
      expect(los, findsNothing, reason: '$wo (Nochmal): Kein neues Intro.');
      expect(
        kosmoStimmung(tester),
        'hunger',
        reason: '$wo (Nochmal): Kosmo hat Hunger.',
      );
      expect(
        tellerAufDemTisch(tester),
        hasLength(3),
        reason: '$wo (Nochmal): Drei frische Teller.',
      );
      for (final id in tellerAufDemTisch(tester)) {
        expect(
          snackDa(id),
          isTrue,
          reason: '$wo (Nochmal): Snack „$id“ liegt auf dem Teller.',
        );
      }
      for (var i = 0; i < 4; i++) {
        expect(
          reihenFach(tester, i),
          'frage',
          reason: '$wo (Nochmal): Fach $i ist offen.',
        );
      }
      expect(
        sprache.aufrufe.length,
        zuvorNochmal + 1,
        reason: '$wo (Nochmal): Kosmo sagt einen Satz.',
      );
      expect(
        sprache.aufrufe.last,
        KosmoTexte.kosmoHungerAnleitung,
        reason: '$wo (Nochmal): Kosmo sagt die Regel.',
      );
      pruefeBlase(tester, '$wo (Nochmal)');
      pruefeKeineUeberlappung(
        tester,
        interaktiv: {
          'Zurück': zurueck,
          for (final id in tellerAufDemTisch(tester)) 'Teller $id': teller(id),
        },
      );

      // Nur Süßigkeiten: ein Stern, Kosmo mit Zahnweh auf der Belohnung, freundlicher Satz.
      for (var r = 0; r < 4; r++) {
        await tippen(tester, teller(suesseTeller(tester).first));
        expect(
          kosmoStimmung(tester),
          'zahnweh',
          reason: '$wo (Nochmal), Runde ${r + 1}: Kosmo hat Zahnweh.',
        );
        expect(
          reihenFach(tester, r),
          'zahnweh',
          reason: '$wo (Nochmal), Runde ${r + 1}: Fach $r zeigt den Zahn.',
        );
        await tippen(tester, weiter);
      }
      expect(
        belohnung,
        findsOneWidget,
        reason: '$wo (Nochmal): Belohnung nach vier Runden.',
      );
      expect(
        belohnungsSterne(tester),
        1,
        reason: '$wo (Nochmal): Vier Süßigkeiten → ein Stern.',
      );
      final abzeichen = tester.widget<Image>(
        find.descendant(
          of: find.byKey(const Key('kosmoHunger_abzeichen')),
          matching: find.byType(Image),
        ),
      );
      expect(
        (abzeichen.image as AssetImage).assetName,
        KosmoHungerOrt.kosmoZahnwehBild,
        reason: '$wo (Nochmal): Die Belohnung zeigt Kosmo mit Zahnweh.',
      );
      expect(
        sprache.aufrufe.last,
        KosmoTexte.kosmoHungerFertigZahnweh,
        reason: '$wo (Nochmal): Kosmo bleibt freundlich.',
      );
      pruefeBlase(tester, '$wo (Nochmal, Belohnung)');
      waechter.pruefen();
    },
  );

  testWidgets(
    'Sind alle drei Orte des Brauchwas mindestens einmal geschafft (Rucksack und Einkaufswagen schon, jetzt Kosmo hat Hunger), zählt das für Sterne, Fortschrittsring, Raketenteil und Feier: Die Feier des Brauchwas erscheint in der Übersicht, danach ist der Schnäppchen-Stern freigeschaltet (AK4)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      final sprache = await kosmoHungerOeffnen(
        tester,
        brauchwas: const ['rucksack', 'einkaufswagen'],
      );
      final stand = ZustandScope.of(
        tester.element(find.byKey(const Key('ort_screen_kosmoHunger'))),
      );
      const wo = 'Abschluss des Brauchwas';
      expect(
        FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.schnaepchenStern),
        isFalse,
        reason: '$wo: Vorher ist der Schnäppchen-Stern noch gesperrt.',
      );
      expect(
        RaketenRegeln.teile(stand),
        isNot(contains(RaketenRegeln.teilFuer(WeltId.brauchwas))),
        reason: '$wo: Vorher fehlt das Raketenteil des Brauchwas.',
      );
      final sterneDavor = stand.sterne;

      await tippen(tester, los);
      for (var r = 0; r < 3; r++) {
        await tippen(tester, teller(gesundeTeller(tester).first));
        await tippen(tester, weiter);
      }
      expect(belohnung, findsOneWidget, reason: '$wo: Belohnung.');
      expect(
        stand.sterne,
        sterneDavor + 3,
        reason: '$wo: Die Sterne des Orts zählen.',
      );
      expect(
        stand.weltenUngefeiert,
        contains(WeltId.brauchwas),
        reason: '$wo: Der Abschluss des Brauchwas ist zur Feier vorgemerkt.',
      );
      expect(
        FreischaltungsRegeln.weltAbgeschlossen(stand, WeltId.brauchwas),
        isTrue,
        reason: '$wo: Alle drei Orte geschafft – Fortschrittsring voll.',
      );
      expect(
        FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.schnaepchenStern),
        isTrue,
        reason: '$wo: Der Schnäppchen-Stern ist freigeschaltet.',
      );
      expect(
        RaketenRegeln.teile(stand),
        contains(RaketenRegeln.teilFuer(WeltId.brauchwas)),
        reason: '$wo: Das Raketenteil des Brauchwas gehört zur Rakete.',
      );

      // Die Feier wartet, solange das Spiel vorn liegt: kein Feier-Overlay
      // unter der Belohnung, Kosmo sagt nur den Satz des Spiels.
      final feier = find.byKey(const Key('welt_feier'));
      final spielSatz = KosmoTexte.kosmoHungerFertig;
      final feierLob = KosmoTexte.weltGefeiert(
        WeltId.brauchwas,
        RaketenRegeln.teilFuer(WeltId.brauchwas),
      );
      expect(
        feier,
        findsNothing,
        reason: '$wo: Unter dem Spiel steht keine Feier.',
      );
      expect(
        sprache.hatGesprochen(feierLob),
        isFalse,
        reason: '$wo: Unter dem Spiel spricht Kosmo kein Feier-Lob.',
      );
      expect(
        sprache.aufrufe.last,
        spielSatz,
        reason: '$wo: Kosmo sagt den Satz des Spiels.',
      );

      // „Weiter“ → zurück in der Übersicht: Erst jetzt erscheint die Feier.
      await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('ort_screen_kosmoHunger')),
        findsNothing,
        reason: '$wo: „Weiter“ hat das Spiel verlassen.',
      );
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: '$wo: Das Kind steht in der Übersicht.',
      );
      expect(
        feier,
        findsOneWidget,
        reason:
            '$wo: Die Feier des Brauchwas erscheint in der vorderen Übersicht.',
      );
      expect(
        find.text(KosmoTexte.weltLob(WeltId.brauchwas)),
        findsOneWidget,
        reason: '$wo: Sie feiert den Brauchwas.',
      );
      expect(
        sprache.hatGesprochen(feierLob),
        isTrue,
        reason: '$wo: Kosmo feiert den Brauchwas per Sprachausgabe.',
      );

      // Ein Tipp auf die Feier beendet sie; der Schnäppchen-Stern ist offen.
      await tester.tap(feier);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(feier, findsNothing, reason: '$wo: Die Feier ist beendet.');
      expect(
        stand.weltenUngefeiert,
        isNot(contains(WeltId.brauchwas)),
        reason: '$wo: Die Feier ist als gefeiert vermerkt.',
      );
      expect(
        find.byKey(const Key('planet_gesperrt_schnaepchenStern')),
        findsNothing,
        reason: '$wo: Der Schnäppchen-Stern trägt kein Schloss mehr.',
      );
      expect(
        find.byKey(const Key('planet_gesperrt_fleissStern')),
        findsOneWidget,
        reason: '$wo: Der Fleißstern dahinter bleibt gesperrt.',
      );
      waechter.pruefen();
    },
  );
}
