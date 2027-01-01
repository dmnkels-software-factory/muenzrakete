import 'dart:math';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/fortschritt/freischaltung_regeln.dart';
import 'package:muenzrakete/core/money/money.dart';
import 'package:muenzrakete/core/rakete/raketen_regeln.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/service_scope.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/spiele/angebots_detektiv_logik.dart';
import 'package:muenzrakete/core/spiele/welt4_schwierigkeit.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/ort_fortschritt.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/ui/screens/places/schnaepchenstern/angebots_detektiv_screen.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/muenz_reihe.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';
import 'package:muenzrakete/ui/widgets/wackler.dart';

import '../helfer/companion_pruefung.dart' show liegtIn;
import '../helfer/pruefgroessen.dart';
import 'helpers/ui_checks.dart';

/// Angebots-Detektiv auf dem Schnäppchen-Stern (Issue „Sechs neue Welten mit
/// 18 Minispielen“, AP9 – Akzeptanzkriterien 1, 2, 3 und 4; der UI-Test des
/// Screens): Das Kind erkennt per Bildern – zwei Münz-Reihen, das Angebot
/// hinter dem roten Prozent-Schild, der normale Preis am Laden-Symbol –, ob
/// das Sonderangebot wirklich billiger ist, und urteilt mit Lupe oder X, ohne
/// Lesen; die Zahl der Fälle richtet sich nach der Altersstufe (Tabelle 1,
/// Spalten 1–3: 3 / 4 / 5); die Touch-Ziele sind ≥ 48 dp, nichts überlappt
/// und Kosmos Sätze passen vollständig in die Blase; die Worte an den
/// Urteils-Knöpfen („Billiger!“, „Schwindel!“) stehen in jeder Phase und auf
/// beiden Tablets vollständig in einer Zeile (Review zu PR #47); schafft das
/// Kind damit den dritten Ort des Schnäppchen-Sterns, feiert die Übersicht
/// die Welt und der Fleißstern wird frei.
///
/// Gespielt wie ein Kind auf beiden Tablet-Größen (1280×800 und 1920×1200):
/// Brauchwas geschafft → Schnäppchen-Stern antippen → Kachel „Angebots-
/// Detektiv“ (ohne Schloss) → Intro mit Fälle-Reihe, Normalpreis-Karte,
/// Prozent-Schild und „Los!“ → im Intro lässt sich nicht urteilen → nach
/// „Los!“ das falsche Urteil (Knopf wackelt, beide Preis-Karten mit goldener
/// Kante, Kosmo ruft zum Zählen auf), das richtige (Stempel, Kosmo lobt,
/// „Weiter!“) → zwei weitere Fälle → „Fertig!“ → Belohnung „Detektiv-Ehre!“
/// mit Sternen → „Weiter“ zum Schnäppchen-Stern mit Häkchen. Dazu mit 9 Jahren
/// die zählbaren 1-€-Stücke (bis zehn in zwei Zeilen) und „Nochmal“, mit
/// 10 Jahren fünf Fälle mit Ziffern und der halben Münze, der größte Inhalt
/// jeder Stufe (5 / 10 / 20 € als Normalpreis) mit Systemleisten auf dem
/// Fire HD 10 über einen Seed – und der Abschluss des Schnäppchen-Sterns mit
/// Welt-Feier und freiem Fleißstern (AK4).
void main() {
  final los = find.byKey(const Key('detektiv_los'));
  final weiter = find.byKey(const Key('detektiv_weiter'));
  final belohnung = find.byKey(const Key('belohnung'));
  final zurueck = find.byKey(const Key('spiel_zurueck_button'));
  final fallBereich = find.byKey(const Key('detektiv_fall'));

  /// Die beiden Urteils-Knöpfe (Schlüssel-Suffixe): Lupe und X.
  const wahlen = ['billig', 'schwindel'];

  /// Die Beschriftung der Urteils-Knöpfe: kurz genug für eine Zeile neben
  /// dem Bild im [EntscheidKnopf] – auf dem Fire HD 10 wurde „Wirklich
  /// billiger!“ mit Ellipse abgeschnitten (Sichtprüfung zu PR #47); den
  /// ganzen Satz sagt Kosmo ([KosmoTexte.detektivAnleitung]).
  const wahlLabels = {'billig': 'Billiger!', 'schwindel': 'Schwindel!'};

  /// Rechenausdruck, der auf dem Bildschirm nichts zu suchen hat: Das Kind
  /// vergleicht nur Bilder (Münz-Reihen), es rechnet nicht.
  final rechenAusdruck = RegExp(
    r'[×÷=]|\bmal\b|geteilt|plus|minus',
    caseSensitive: false,
  );

  /// Öffnet den Schnäppchen-Stern wie ein Kind: Spielstand mit allen Orten
  /// der ersten Welt, des Wunschmonds und des Brauchwas geschafft – und
  /// optional mit „Zwei Läden“ und „Große oder kleine Packung“ geschafft
  /// ([andereOrteGeschafft], für den Abschluss der Welt) → App startet in der
  /// Spielwelt → Schnäppchen-Stern antippen. Liefert den Fake der
  /// Sprachausgabe (Aufrufe in `aufrufe`).
  Future<FakeSpeechService> sternOeffnen(
    WidgetTester tester, {
    int alter = 7,
    bool andereOrteGeschafft = false,
  }) async {
    final persistenz = InMemoryPersistence();
    final sprache = FakeSpeechService();
    final stand = GameState(
      persistenz: persistenz,
      alter: alter,
      fortschritt: {
        for (final welt in [WeltId.welt1, WeltId.wunschmond, WeltId.brauchwas])
          welt: {
            for (final ort in WeltKatalog.orte(welt))
              ort: const OrtFortschritt(geschafft: true, sterne: 3),
          },
        if (andereOrteGeschafft)
          WeltId.schnaepchenStern: {
            'zweiLaeden': const OrtFortschritt(geschafft: true, sterne: 3),
            'packung': const OrtFortschritt(geschafft: true, sterne: 3),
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
    await tester.tap(find.byKey(const Key('planet_schnaepchenStern')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    return sprache;
  }

  /// Öffnet „Angebots-Detektiv“ wie ein Kind: Kachel (ohne Schloss) antippen.
  Future<FakeSpeechService> detektivOeffnen(
    WidgetTester tester, {
    int alter = 7,
    bool andereOrteGeschafft = false,
  }) async {
    final sprache = await sternOeffnen(
      tester,
      alter: alter,
      andereOrteGeschafft: andereOrteGeschafft,
    );
    final kachel = find.byKey(const Key('ort_karte_angebotsDetektiv'));
    expect(
      kachel,
      findsOneWidget,
      reason: 'Der Schnäppchen-Stern zeigt die Kachel von „Angebots-Detektiv“.',
    );
    expect(
      find.descendant(
        of: kachel,
        matching: find.byKey(const Key('ort_schloss')),
      ),
      findsNothing,
      reason:
          'Die Kachel von „Angebots-Detektiv“ trägt kein Schloss – das Spiel '
          'ist offen.',
    );
    await tester.tap(kachel);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ort_screen_angebotsDetektiv')),
      findsOneWidget,
      reason: 'Die Kachel öffnet „Angebots-Detektiv“.',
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

  /// Kosmo hat genau einen neuen Satz gesagt: [satz] ist an die
  /// Sprachausgabe gegangen und steht vollständig in der Blase.
  void pruefeKosmo(
    WidgetTester tester,
    FakeSpeechService sprache,
    int zuvorDavor,
    String satz,
    String wo,
  ) {
    expect(
      sprache.aufrufe.length,
      zuvorDavor + 1,
      reason: '$wo: Kosmo sagt einen Satz.',
    );
    expect(sprache.aufrufe.last, satz, reason: '$wo: Kosmo sagt: „$satz“');
    expect(
      find.text(satz),
      findsOneWidget,
      reason: '$wo: Derselbe Satz steht in der Blase.',
    );
    pruefeBlase(tester, wo);
  }

  Future<void> tippen(WidgetTester tester, Finder ziel) async {
    await tester.tap(ziel);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  // -------------------------------------------------------------------------
  // Lesungen vom Bildschirm: Fächer, Ware, Preise, Fortschritt
  // -------------------------------------------------------------------------

  /// Die Tippfläche des Urteils [name] (`detektiv_wahl_<name>`) – im Spiel
  /// der [Wackler] um den [EntscheidKnopf], im Intro und nach dem Urteil eine
  /// KeyedSubtree (nicht treffbar).
  Finder wahlZiel(String name) => find.byKey(Key('detektiv_wahl_$name'));

  /// Lässt sich der Urteils-Knopf [name] gerade antippen (im Spiel, vor dem
  /// Urteil)?
  bool waehlbar(WidgetTester tester, String name) =>
      tester.widget(wahlZiel(name)) is Wackler;

  Finder normalpreisKarte() => find.byKey(const Key('detektiv_normalpreis'));
  Finder schildKarte() => find.byKey(const Key('detektiv_schild'));
  Finder normalpreisInnen() =>
      find.byKey(const Key('detektiv_normalpreis_karte'));
  Finder angebotspreisInnen() =>
      find.byKey(const Key('detektiv_angebotspreis_karte'));

  /// Die Münzen in [bereich] in Reihenfolge (`muenz_0`, `muenz_1`, …), in Cent.
  List<int> muenzStuecke(WidgetTester tester, Finder bereich) {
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

  /// Der normale Preis des laufenden Falls als Summe seiner Münzen (Cent).
  int normalpreisCent(WidgetTester tester) =>
      muenzStuecke(tester, normalpreisKarte()).fold(0, (a, b) => a + b);

  /// Der Angebotspreis hinter dem Prozent-Schild als Summe seiner Münzen.
  int angebotspreisCent(WidgetTester tester) =>
      muenzStuecke(tester, schildKarte()).fold(0, (a, b) => a + b);

  /// Das richtige Urteil, so wie das Kind es findet: Weniger Münzen hinter dem
  /// Schild → wirklich billiger, sonst Schwindel.
  DetektivWahl richtigeWahl(WidgetTester tester) =>
      angebotspreisCent(tester) < normalpreisCent(tester)
      ? DetektivWahl.billiger
      : DetektivWahl.schwindel;

  /// Die Ziffer in [bereich] (`null`, wenn dort keine steht).
  String? zifferIn(WidgetTester tester, Finder bereich) {
    final texte = find
        .descendant(
          of: bereich,
          matching: find.byKey(const Key('muenz_reihe_ziffer')),
        )
        .evaluate();
    return texte.isEmpty ? null : (texte.first.widget as Text).data;
  }

  /// Die Asset-Pfade aller Bilder in [bereich] (ohne Doppelte).
  Set<String> assetNamenIn(Finder bereich) => {
    for (final e in find
        .descendant(of: bereich, matching: find.byType(Image))
        .evaluate())
      ((e.widget as Image).image as AssetImage).assetName,
  };

  /// Die Ware auf der Normalpreis-Karte (Asset-Pfad des Bilds `detektiv_ware`).
  String wareAufKarte(WidgetTester tester) =>
      assetNamenIn(find.byKey(const Key('detektiv_ware'))).single;

  /// Die Ware im Fach [i] der Fälle-Reihe (Asset-Pfad).
  String wareImFach(WidgetTester tester, int i) => assetNamenIn(
    find.byKey(Key('detektiv_fall_bild_$i')),
  ).single;

  /// Zahl der Fächer der Fälle-Reihe (eines je Fall).
  int faecher(WidgetTester tester) {
    var n = 0;
    while (find.byKey(Key('detektiv_fall_$n')).evaluate().isNotEmpty) {
      n++;
    }
    return n;
  }

  /// Die Waren aller Fächer in Reihenfolge.
  List<String> faelleReihe(WidgetTester tester) => [
    for (var i = 0; i < faecher(tester); i++) wareImFach(tester, i),
  ];

  /// Trägt das Fach [i] seinen Stern (Fall gelöst)?
  bool fachMitStern(WidgetTester tester, int i) =>
      find.byKey(Key('detektiv_fall_stern_$i')).evaluate().isNotEmpty;

  /// Zahl der Sterne im Fortschritts-Chip (einer je Fall).
  int chipSterne(WidgetTester tester) {
    var n = 0;
    while (find.byKey(Key('detektiv_fortschritt_$n')).evaluate().isNotEmpty) {
      n++;
    }
    return n;
  }

  /// Zahl der vollen Sterne im Fortschritts-Chip.
  int chipVoll(WidgetTester tester) {
    var voll = 0;
    for (var i = 0; i < chipSterne(tester); i++) {
      if (tester
              .widget<SymbolBild>(find.byKey(Key('detektiv_fortschritt_$i')))
              .symbol ==
          Symbol.stern) {
        voll++;
      }
    }
    return voll;
  }

  /// Wackelt der Urteils-Knopf [name] (steht ein [Wackler] mit einer Nummer
  /// > 0 an seiner Stelle)?
  bool wackelt(WidgetTester tester, String name) {
    final w = tester.widget(wahlZiel(name));
    return w is Wackler && w.nr > 0;
  }

  /// Ist die Preis-Karte [karte] hervorgehoben (goldener Rand nach einem
  /// Fehlversuch)?
  bool hervorgehoben(WidgetTester tester, Finder karte) {
    final dekor = find
        .descendant(of: karte, matching: find.byType(DecoratedBox))
        .evaluate();
    for (final e in dekor) {
      final d = (e.widget as DecoratedBox).decoration;
      if (d is BoxDecoration && d.border is Border) {
        final rand = d.border as Border;
        return rand.top.color == AppColors.gold && rand.top.width > 1;
      }
    }
    fail('Die Preis-Karte hat keinen Rand.');
  }

  /// Steht der Stempel in der Urteils-Spalte (Fall gelöst)?
  bool stempelDa() =>
      find.byKey(const Key('detektiv_stempel')).evaluate().isNotEmpty;

  /// Steht die Lupe in der Urteils-Spalte (Fall noch offen)?
  bool lupeDa() =>
      find.byKey(const Key('detektiv_lupe')).evaluate().isNotEmpty;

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

  /// Alle Texte auf dem Bildschirm (Text- und RichText-Widgets), zeilenweise
  /// – für den Rechenausdruck-Check.
  String alleTexte(WidgetTester tester) {
    final texte = <String>[];
    for (final e in find.byType(Text).evaluate()) {
      final t = e.widget as Text;
      texte.add(t.data ?? t.textSpan?.toPlainText() ?? '');
    }
    for (final e in find.byType(RichText).evaluate()) {
      texte.add((e.widget as RichText).text.toPlainText());
    }
    return texte.join('\n');
  }

  // -------------------------------------------------------------------------
  // Prüfungen: ohne Lesen, Preise in Karten, Layout, Fall nach Tabelle 1
  // -------------------------------------------------------------------------

  /// Prüft, dass das Spiel ohne Lesen und ohne Rechnen spielbar ist: keine
  /// Tastatur, jeder Knopf trägt ein Bild, die Normalpreis-Karte das Laden-
  /// Symbol, die Ware und Münzen, das Schild das Prozent-Symbol und Münzen,
  /// die Urteils-Knöpfe Lupe und X, die Bild-Demo neben Kosmo kommt ohne Text
  /// aus; in den Stufen 1–2 steht im Fall kein Text, ab Stufe 3 nur die
  /// Ziffern; nirgends auf dem Bildschirm steht ein Rechenausdruck.
  void pruefeOhneLesen(WidgetTester tester, String wo, {required bool stufe3}) {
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
    for (final schluessel in const [
      'detektiv_los',
      'detektiv_weiter',
      'spiel_zurueck_button',
      'belohnung_nochmal_button',
      'belohnung_weiter_button',
    ]) {
      final knopf = find.byKey(Key(schluessel));
      if (knopf.evaluate().isEmpty) continue;
      expect(
        find.descendant(
          of: knopf,
          matching: find.byWidgetPredicate(
            (w) => w is Image || w is SymbolBild,
          ),
        ),
        findsWidgets,
        reason:
            '$wo: Der Knopf „$schluessel“ trägt ein Bild – ohne Lesen '
            'erkennbar.',
      );
    }
    for (final name in wahlen) {
      expect(
        assetNamenIn(wahlZiel(name)),
        {'assets/images/detektiv_$name.png'},
        reason: '$wo: Der Urteils-Knopf „$name“ trägt sein Bild.',
      );
    }
    // Normalpreis-Karte: Laden-Symbol, Ware, Münzen – sonst nichts.
    final normalNamen = assetNamenIn(normalpreisKarte());
    expect(
      normalNamen,
      contains(wareAufKarte(tester)),
      reason: '$wo: Die Ware steht auf der Normalpreis-Karte.',
    );
    expect(
      normalNamen.where((n) => n != wareAufKarte(tester)),
      everyElement(
        predicate<String>(
          (n) =>
              n.startsWith('assets/images/muenze_') ||
              n.startsWith('assets/images/schein_') ||
              n.startsWith('assets/images/symbole/laden'),
        ),
      ),
      reason: '$wo: Sonst zeigt die Normalpreis-Karte nur das Laden-Symbol und Münzen als Bilder.',
    );
    expect(
      find.descendant(
        of: normalpreisKarte(),
        matching: find.byWidgetPredicate(
          (w) => w is SymbolBild && w.symbol == Symbol.laden,
        ),
      ),
      findsOneWidget,
      reason: '$wo: Über der Ware steht das Laden-Symbol („der normale Preis“).',
    );
    // Schild: Prozent-Symbol und Münzen – sonst nichts.
    final schildNamen = assetNamenIn(schildKarte());
    expect(
      schildNamen,
      contains(AngebotsDetektivOrt.prozentBild),
      reason: '$wo: Das Prozent-Symbol kennzeichnet das Sonderangebot.',
    );
    expect(
      schildNamen.where((n) => n != AngebotsDetektivOrt.prozentBild),
      everyElement(
        predicate<String>(
          (n) =>
              n.startsWith('assets/images/muenze_') ||
              n.startsWith('assets/images/schein_'),
        ),
      ),
      reason: '$wo: Sonst zeigt das Schild nur Münzen als Bilder.',
    );
    final demo = find.byKey(const Key('detektiv_demo'));
    expect(
      find.descendant(of: demo, matching: find.byType(Text)),
      findsNothing,
      reason: '$wo: Die Bild-Demo neben Kosmo kommt ohne Text aus.',
    );
    expect(
      find.descendant(
        of: demo,
        matching: find.byWidgetPredicate(
          (w) => w is Image || w is SymbolBild || w is GeldStueckWidget,
        ),
      ),
      findsWidgets,
      reason: '$wo: Die Bild-Demo zeigt Bilder und Münzen.',
    );
    // Im Fall steht bis Stufe 2 gar kein Text (nur Bilder und Münzen), ab
    // Stufe 3 ausschließlich die Ziffern neben den Münz-Reihen.
    final texteImFall = find
        .descendant(of: fallBereich, matching: find.byType(Text))
        .evaluate();
    if (!stufe3) {
      expect(
        texteImFall,
        isEmpty,
        reason:
            '$wo: Im Fall steht kein Text – das Kind vergleicht nur Bilder '
            '(gezählt, nicht gerechnet).',
      );
    } else {
      for (final e in texteImFall) {
        expect(
          e.widget.key,
          const Key('muenz_reihe_ziffer'),
          reason:
              '$wo: Ab Stufe 3 steht im Fall nur die Ziffer neben den Münzen '
              '(gelesen: ${(e.widget as Text).data}).',
        );
      }
    }
    expect(
      rechenAusdruck.allMatches(alleTexte(tester)).map((m) => m.group(0)),
      isEmpty,
      reason: '$wo: Auf dem Bildschirm steht kein Rechenausdruck.',
    );
  }

  /// Jede Münze (und ab Stufe 3 die Ziffer) jedes Preises liegt vollständig
  /// in ihrer inneren Karte – die Reihe ragt nicht über den Rand hinaus
  /// (Erkenntnis „Layout-Overflow bei Maximalinhalt“); die inneren Karten
  /// liegen in ihren Karten; Ware und Preis stehen untereinander ohne
  /// Überlappung; die Urteils-Knöpfe und die Karten überlappen sich nicht.
  void pruefePreiseInKarte(WidgetTester tester, String wo) {
    for (final (name, karte, innen) in [
      ('Normalpreis', normalpreisKarte(), normalpreisInnen()),
      ('Angebotspreis', schildKarte(), angebotspreisInnen()),
    ]) {
      final kartenRect = tester.getRect(karte);
      final innenRect = tester.getRect(innen);
      expect(
        liegtIn(innenRect, kartenRect),
        isTrue,
        reason: '$wo: Die $name-Karte liegt vollständig in ihrer Karte '
            '($innenRect in $kartenRect).',
      );
      final muenzen = find.descendant(
        of: innen,
        matching: find.byType(GeldStueckWidget),
      );
      for (final e in muenzen.evaluate()) {
        final m = tester.getRect(find.byWidget(e.widget));
        expect(
          liegtIn(m, innenRect),
          isTrue,
          reason: '$wo: Jede Münze des $name-Preises liegt in ihrer Karte ($m).',
        );
      }
      final ziffer = zifferIn(tester, innen);
      if (ziffer != null) {
        final z = tester.getRect(
          find.descendant(
            of: innen,
            matching: find.byKey(const Key('muenz_reihe_ziffer')),
          ),
        );
        expect(
          liegtIn(z, innenRect),
          isTrue,
          reason: '$wo: Die Ziffer des $name-Preises liegt in ihrer Karte ($z).',
        );
      }
      if (name == 'Normalpreis') {
        final ware = tester.getRect(find.byKey(const Key('detektiv_ware')));
        expect(
          ware.bottom <= innenRect.top,
          isTrue,
          reason: '$wo: Die Ware steht über dem Preis, ohne Überlappung.',
        );
      } else {
        final prozent = tester.getRect(
          find.byKey(const Key('detektiv_schild_prozent')),
        );
        expect(
          prozent.bottom <= innenRect.top,
          isTrue,
          reason: '$wo: Das Prozent-Symbol steht über dem Preis, ohne Überlappung.',
        );
      }
    }
    final normal = tester.getRect(normalpreisKarte());
    final schild = tester.getRect(schildKarte());
    expect(
      normal.right <= schild.left,
      isTrue,
      reason: '$wo: Die Normalpreis-Karte (links) und das Schild (rechts) überlappen sich nicht.',
    );
    for (final name in wahlen) {
      final wahl = tester.getRect(wahlZiel(name));
      expect(
        wahl.top >= normal.bottom,
        isTrue,
        reason: '$wo: Der Urteils-Knopf „$name“ steht unter dem Fall, ohne Überlappung.',
      );
    }
  }

  /// Die Beschriftung jedes Urteils-Knopfs steht in einer Zeile vollständig
  /// da – nicht mit Ellipse abgekürzt, vollständig in der Knopf-Fläche
  /// (Review zu PR #47: Auf dem Fire HD 10 wurde „Wirklich billig…“
  /// abgeschnitten; das Wort ist ohne das Bild nicht die einzige Information,
  /// aber es muss lesbar sein).
  void pruefeUrteilsLabels(WidgetTester tester, String wo) {
    for (final eintrag in wahlLabels.entries) {
      final knopf = wahlZiel(eintrag.key);
      final text = find.descendant(of: knopf, matching: find.byType(RichText));
      expect(
        text,
        findsOneWidget,
        reason: '$wo: Der Urteils-Knopf „${eintrag.key}“ trägt genau ein Wort.',
      );
      final absatz = tester.renderObject<RenderParagraph>(text);
      final gelesen = absatz.text.toPlainText(includeSemanticsLabels: false);
      expect(
        gelesen,
        eintrag.value,
        reason: '$wo: Der Urteils-Knopf „${eintrag.key}“ heißt „${eintrag.value}“.',
      );
      expect(
        absatz.didExceedMaxLines,
        isFalse,
        reason: '$wo: Das Wort „$gelesen“ am Urteils-Knopf „${eintrag.key}“ ist '
            'nicht mit Ellipse abgekürzt.',
      );
      expect(
        gelesen.endsWith('…'),
        isFalse,
        reason: '$wo: Am Urteils-Knopf „${eintrag.key}“ steht kein „…“.',
      );
      // Der Text braucht weniger als die Hälfte der Knopfbreite: Auch eine
      // breitere Schrift als die Test-Schrift (ein Zeichen = 18 dp) lässt
      // dem Wort Platz bis zum Knopfrand (Erkenntnis aus PR #47).
      expect(
        absatz.getMaxIntrinsicWidth(double.infinity) * 2,
        lessThan(tester.getSize(knopf).width),
        reason: '$wo: Das Wort „$gelesen“ lässt reichlich Raum im Urteils-Knopf '
            '„${eintrag.key}“ (${tester.getSize(knopf).width} dp breit).',
      );
      expect(
        liegtIn(tester.getRect(text), tester.getRect(knopf)),
        isTrue,
        reason: '$wo: Das Wort „$gelesen“ liegt vollständig im Urteils-Knopf '
            '„${eintrag.key}“.',
      );
    }
  }

  /// Touch-Ziele der Spielphase ≥ 48 dp, treffbar, nichts überlappt; die
  /// Preise liegen in ihren Karten; die Worte an den Urteils-Knöpfen sind
  /// vollständig lesbar.
  void pruefeLayout(WidgetTester tester, String wo) {
    final interaktiv = <String, Finder>{
      if (los.evaluate().isNotEmpty) 'Los': los,
      if (weiter.evaluate().isNotEmpty) 'Weiter': weiter,
      'Zurück': zurueck,
      for (final name in wahlen)
        if (waehlbar(tester, name)) 'Urteil $name': wahlZiel(name),
    };
    for (final eintrag in interaktiv.entries) {
      pruefeZiel(tester, eintrag.value, '$wo, ${eintrag.key}');
    }
    pruefeKeineUeberlappung(tester, interaktiv: interaktiv);
    pruefePreiseInKarte(tester, wo);
    pruefeUrteilsLabels(tester, wo);
  }

  /// Touch-Ziele der Belohnung („Nochmal“, „Weiter“) ≥ 48 dp, nichts
  /// überlappt.
  void pruefeBelohnungLayout(WidgetTester tester, String wo) {
    final interaktiv = <String, Finder>{
      'Nochmal': find.byKey(const Key('belohnung_nochmal_button')),
      'Weiter': find.byKey(const Key('belohnung_weiter_button')),
    };
    for (final eintrag in interaktiv.entries) {
      pruefeZiel(tester, eintrag.value, '$wo, ${eintrag.key}');
    }
    pruefeKeineUeberlappung(tester, interaktiv: interaktiv);
  }

  /// Was das Kind im laufenden Fall sieht, folgt Tabelle 1 für [werte]: Auf
  /// der Normalpreis-Karte liegt die Ware des laufenden Fachs; beide Preise
  /// liegen im Bereich der Stufe im Schritt der Stufe; in den Stufen 1–2
  /// zählbare 1-€-Stücke ohne Ziffer (höchstens fünf je Zeile), ab Stufe 3
  /// die Standard-Stückelung mit Ziffer in 40 sp daneben.
  void pruefeFall(
    WidgetTester tester,
    AngebotsDetektivWerte werte,
    String ware, {
    required String wo,
    required bool stufe3,
  }) {
    expect(
      wareAufKarte(tester),
      ware,
      reason: '$wo: Auf der Normalpreis-Karte liegt die Ware des laufenden Fachs.',
    );
    final normal = normalpreisCent(tester);
    final angebot = angebotspreisCent(tester);
    expect(normal, inInclusiveRange(werte.minCent, werte.maxCent), reason: '$wo: Der Normalpreis liegt im Bereich der Stufe.');
    expect(angebot, inInclusiveRange(werte.minCent, werte.maxCent), reason: '$wo: Der Angebotspreis liegt im Bereich der Stufe.');
    expect(normal % werte.schrittCent, 0, reason: '$wo: Der Normalpreis liegt im Schritt der Stufe.');
    expect(angebot % werte.schrittCent, 0, reason: '$wo: Der Angebotspreis liegt im Schritt der Stufe.');
    for (final (name, bereich) in [
      ('Normalpreis', normalpreisKarte()),
      ('Angebotspreis', schildKarte()),
    ]) {
      final stuecke = muenzStuecke(tester, bereich);
      final ziffer = zifferIn(tester, bereich);
      if (stufe3) {
        expect(ziffer, isNotNull, reason: '$wo: Ab Stufe 3 steht die Ziffer neben dem $name (gelesen).');
        expect(ziffer, MuenzReihe.kurz(stuecke.fold(0, (a, b) => a + b)), reason: '$wo: Die Ziffer nennt denselben Betrag wie die Münzen.');
      } else {
        expect(ziffer, isNull, reason: '$wo: Bis Stufe 2 keine Ziffer – gezählt, nicht gerechnet.');
        expect(
          stuecke.where((c) => c != 100),
          isEmpty,
          reason: '$wo: Bis Stufe 2 besteht der $name aus 1-€-Stücken.',
        );
        expect(stuecke.length, lessThanOrEqualTo(10), reason: '$wo: Höchstens zehn Stücke (bis 10 €).');
      }
    }
  }

  /// Das Intro: [n] Fächer mit paarweise verschiedenen Waren, [n] leere Sterne
  /// im Chip, auf der Normalpreis-Karte die Ware des ersten Fachs, auf dem
  /// Schild das Prozent-Symbol, Kosmo sagt die Regel, „Los!“ steht, die
  /// Urteils-Knöpfe sind nicht treffbar; ein Tipp auf sie ändert nichts.
  /// Liefert die Waren der Fächer.
  Future<List<String>> pruefeIntro(
    WidgetTester tester,
    FakeSpeechService sprache,
    int n, {
    required String wo,
    required bool stufe3,
  }) async {
    expect(faecher(tester), n, reason: '$wo, Intro: $n Fächer – eines je Fall.');
    final waren = faelleReihe(tester);
    expect(waren.toSet().length, n, reason: '$wo, Intro: Paarweise verschiedene Waren.');
    expect(chipSterne(tester), n, reason: '$wo, Intro: $n Sterne im Chip.');
    expect(chipVoll(tester), 0, reason: '$wo, Intro: Alle Sterne leer.');
    expect(
      wareAufKarte(tester),
      waren.first,
      reason: '$wo, Intro: Auf der Normalpreis-Karte liegt die Ware des ersten Fachs.',
    );
    expect(
      assetNamenIn(schildKarte()),
      contains(AngebotsDetektivOrt.prozentBild),
      reason: '$wo, Intro: Das Prozent-Symbol kennzeichnet das Sonderangebot.',
    );
    expect(lupeDa(), isTrue, reason: '$wo, Intro: Die Lupe schaut auf den Fall – noch kein Stempel.');
    // Kosmo hat die Regel gesagt (sein letzter Satz; vorher kam die Vorstellung
    // des Schnäppchen-Sterns), und der Satz steht vollständig in der Blase.
    expect(
      sprache.aufrufe.last,
      KosmoTexte.detektivAnleitung,
      reason: '$wo, Intro: Kosmo sagt die Regel per Sprachausgabe.',
    );
    expect(find.text(KosmoTexte.detektivAnleitung), findsOneWidget, reason: '$wo, Intro: Derselbe Satz steht in der Blase.');
    pruefeBlase(tester, '$wo, Intro');
    expect(los, findsOneWidget, reason: '$wo, Intro: „Los!“ steht da.');
    for (final name in wahlen) {
      expect(wahlZiel(name), findsOneWidget, reason: '$wo, Intro: Der Urteils-Knopf „$name“ steht da.');
      expect(wahlZiel(name).hitTestable(), findsNothing, reason: '$wo, Intro: Der Urteils-Knopf „$name“ ist nicht treffbar.');
    }
    pruefeLayout(tester, '$wo, Intro');
    pruefeOhneLesen(tester, '$wo, Intro', stufe3: stufe3);

    // Ein Tipp auf einen Urteils-Knopf im Intro ändert nichts.
    final zuvor = sprache.aufrufe.length;
    await tester.tap(wahlZiel('billig'), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 100));
    expect(sprache.aufrufe.length, zuvor, reason: '$wo, Intro: Kosmo sagt nichts Neues.');
    expect(stempelDa(), isFalse, reason: '$wo, Intro: Kein Stempel.');
    expect(los, findsOneWidget, reason: '$wo, Intro: Noch im Intro.');
    return waren;
  }

  /// Spielt den laufenden Fall: Mit [mitFehler] zuerst das falsche Urteil
  /// (Knopf wackelt, beide Preis-Karten mit goldener Kante, Kosmo ruft zum
  /// Zählen auf, kein Weiter, kein Stempel), dann das richtige (Stempel
  /// statt Lupe, Kosmo lobt passend zur Art des Angebots, „Weiter“ /
  /// „Fertig!“).
  Future<void> fallSpielen(
    WidgetTester tester,
    FakeSpeechService sprache, {
    required bool letzter,
    required bool mitFehler,
    required String wo,
    bool stufe3 = false,
  }) async {
    final richtig = richtigeWahl(tester);
    final name = richtig == DetektivWahl.billiger ? 'billig' : 'schwindel';
    final falschName = richtig == DetektivWahl.billiger ? 'schwindel' : 'billig';
    expect(wackelt(tester, name), isFalse, reason: '$wo: Vor dem Urteil wackelt nichts.');
    expect(hervorgehoben(tester, normalpreisInnen()), isFalse, reason: '$wo: Vor dem Urteil ist nichts hervorgehoben.');
    pruefeLayout(tester, '$wo, Vor dem Urteil');
    pruefeOhneLesen(tester, '$wo, Spielen', stufe3: stufe3);

    if (mitFehler) {
      final zuvor = sprache.aufrufe.length;
      await tippen(tester, wahlZiel(falschName));
      expect(wackelt(tester, falschName), isTrue, reason: '$wo, Fehlversuch: Der getippte Knopf wackelt.');
      expect(wackelt(tester, name), isFalse, reason: '$wo, Fehlversuch: Der andere Knopf wackelt nicht.');
      expect(hervorgehoben(tester, normalpreisInnen()), isTrue, reason: '$wo, Fehlversuch: Die Normalpreis-Karte trägt die goldene Kante.');
      expect(hervorgehoben(tester, angebotspreisInnen()), isTrue, reason: '$wo, Fehlversuch: Das Angebots-Schild trägt die goldene Kante.');
      pruefeKosmo(tester, sprache, zuvor, KosmoTexte.detektivFalsch, '$wo, Fehlversuch');
      expect(weiter, findsNothing, reason: '$wo, Fehlversuch: Kein Weiter.');
      expect(stempelDa(), isFalse, reason: '$wo, Fehlversuch: Kein Stempel.');
      expect(lupeDa(), isTrue, reason: '$wo, Fehlversuch: Die Lupe bleibt.');
      pruefeLayout(tester, '$wo, Fehlversuch');
    }

    final zuvor = sprache.aufrufe.length;
    await tippen(tester, wahlZiel(name));
    expect(stempelDa(), isTrue, reason: '$wo, Richtig: Der Stempel ist aufgesprungen.');
    expect(lupeDa(), isFalse, reason: '$wo, Richtig: Die Lupe ist weg.');
    expect(wackelt(tester, falschName), isFalse, reason: '$wo, Richtig: Nichts wackelt mehr.');
    expect(hervorgehoben(tester, normalpreisInnen()), isFalse, reason: '$wo, Richtig: Die goldene Kante ist weg.');
    final echt = richtig == DetektivWahl.billiger;
    pruefeKosmo(
      tester,
      sprache,
      zuvor,
      echt ? KosmoTexte.detektivRichtigBillig : KosmoTexte.detektivRichtigSchwindel,
      '$wo, Richtig',
    );
    expect(
      weiter,
      findsOneWidget,
      reason: '$wo, Richtig: ${letzter ? '„Fertig!“' : '„Weiter!“'} steht da.',
    );
    for (final n in wahlen) {
      expect(wahlZiel(n).hitTestable(), findsNothing, reason: '$wo, Richtig: Der Urteils-Knopf „$n“ ist nicht mehr treffbar.');
    }
    pruefeLayout(tester, '$wo, Richtig');
  }

  /// „Weiter“ nach einem richtigen Urteil: Kosmo schweigt, der nächste Fall
  /// steht.
  Future<void> weiterTippen(
    WidgetTester tester,
    FakeSpeechService sprache, {
    required String wo,
  }) async {
    final zuvor = sprache.aufrufe.length;
    await tippen(tester, weiter);
    expect(sprache.aufrufe.length, zuvor, reason: '$wo: Kosmo hat beim Weiter keinen neuen Satz gesagt.');
    expect(stempelDa(), isFalse, reason: '$wo: Der nächste Fall – noch kein Stempel.');
    expect(lupeDa(), isTrue, reason: '$wo: Die Lupe schaut auf den neuen Fall.');
  }

  /// „Fertig!“ → Belohnung „Detektiv-Ehre!“ mit [sterne] Sternen, Kosmo
  /// jubelt, der Ort ist im Spielstand geschafft, Sterne und Taschengeld
  /// zählen; die Belohnung ist ohne Lesen bedienbar.
  Future<void> fertigmachen(
    WidgetTester tester,
    FakeSpeechService sprache,
    GameState stand, {
    required int sterne,
    required int sterneDavor,
    required int geldDavor,
    required String wo,
    required bool stufe3,
    int? ortSterne,
  }) async {
    final zuvor = sprache.aufrufe.length;
    await tippen(tester, weiter);
    expect(belohnung, findsOneWidget, reason: '$wo, Fertig: Die Belohnung steht.');
    expect(find.text('Detektiv-Ehre!'), findsOneWidget, reason: '$wo, Fertig: Die Belohnung feiert den Detektiv.');
    expect(find.byKey(const Key('detektiv_abzeichen')), findsOneWidget, reason: '$wo, Fertig: Die Belohnung trägt ihr Bild.');
    expect(belohnungsSterne(tester), sterne, reason: '$wo, Fertig: Die Belohnung zeigt $sterne Sterne.');
    pruefeKosmo(tester, sprache, zuvor, KosmoTexte.detektivFertig, '$wo, Fertig');
    expect(weiter, findsNothing, reason: '$wo, Fertig: Der Weiter-Knopf ist weg.');
    final ort = stand.ortFortschritt(WeltId.schnaepchenStern, AngebotsDetektivOrt.idWert);
    expect(ort.geschafft, isTrue, reason: '$wo, Fertig: Der Ort ist im Spielstand geschafft.');
    expect(ort.sterne, ortSterne ?? sterne, reason: '$wo, Fertig: Der Ort trägt ${ortSterne ?? sterne} Sterne im Spielstand.');
    expect(stand.sterne, sterneDavor + sterne, reason: '$wo, Fertig: Die Sterne des Orts zählen im Spielstand.');
    expect(stand.taschengeldCent, geldDavor + AngebotsDetektivScreen.belohnungCent, reason: '$wo, Fertig: Das Taschengeld steigt um die Belohnung des Orts.');
    pruefeBelohnungLayout(tester, '$wo, Belohnung');
    pruefeOhneLesen(tester, '$wo, Belohnung', stufe3: stufe3);
  }

  /// „Weiter“ in der Belohnung → Schnäppchen-Stern mit Häkchen auf der
  /// Detektiv-Kachel; „Zwei Läden“ und „Packung“ sind offen, der Fleißstern
  /// bleibt gesperrt (die beiden anderen Orte fehlen noch).
  Future<void> weiterZurKachel(WidgetTester tester, {required String wo}) async {
    await tippen(tester, find.byKey(const Key('belohnung_weiter_button')));
    expect(find.byKey(const Key('ort_screen_angebotsDetektiv')), findsNothing, reason: '$wo, Weiter: „Weiter“ verlässt „Angebots-Detektiv“.');
    expect(find.text('Schnäppchen-Stern'), findsOneWidget, reason: '$wo, Weiter: „Weiter“ führt zurück auf den Schnäppchen-Stern.');
    expect(
      find.descendant(of: find.byKey(const Key('ort_karte_angebotsDetektiv')), matching: find.byKey(const Key('ort_haken'))),
      findsOneWidget,
      reason: '$wo, Weiter: Die Detektiv-Kachel trägt ihr Häkchen.',
    );
    for (final offen in const ['zweiLaeden', 'packung']) {
      expect(
        find.descendant(of: find.byKey(Key('ort_karte_$offen')), matching: find.byKey(const Key('ort_schloss'))),
        findsNothing,
        reason: '$wo, Weiter: „$offen“ ist offen – kein Schloss.',
      );
    }
    expect(
      find.byKey(const Key('planet_gesperrt_fleissStern')),
      findsOneWidget,
      reason: '$wo, Weiter: Der Fleißstern bleibt gesperrt – Zwei Läden und Packung fehlen noch.',
    );
  }

  // -------------------------------------------------------------------------
  // AK1, AK2, AK3: Ablauf mit 7 Jahren auf beiden Tablet-Größen.
  // -------------------------------------------------------------------------

  for (final (name: groessenName, groesse: groesse) in zielAufloesungen) {
    final wo = 'Angebots-Detektiv auf $groessenName';
    testWidgets(
      'Angebots-Detektiv auf $groessenName: Mit 7 Jahren zeigt das Intro drei Fächer mit verschiedenen Waren, drei leere Sterne im Chip, auf der Normalpreis-Karte die Ware mit Laden-Symbol und Münzen, daneben das rote Prozent-Schild mit Münzen (Preise 1–5 € in ganzen Euro, keine Ziffer), Kosmo sagt die Regel per Sprachausgabe, „Los!“ startet (Kosmo schweigt); im Intro lässt sich nicht urteilen; das falsche Urteil wackelt, beide Preis-Karten mit goldener Kante, Kosmo ruft zum Zählen auf (kein Weiter, kein Stempel); das richtige: Stempel, Kosmo lobt, „Weiter!“, der Chip zählt; zwei weitere Fälle mit anderen Waren → „Fertig!“ → Belohnung „Detektiv-Ehre!“ mit 2 Sternen, Kosmo jubelt; „Weiter“ führt zum Schnäppchen-Stern mit Häkchen, „Zwei Läden“ und „Packung“ offen, der Fleißstern gesperrt – ohne Lesen, ohne Layout-Fehler, alle Touch-Ziele ≥ 48 dp, nichts überlappt, Kosmos Sätze passen in die Blase (AK1, AK2, AK3)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, groesse);
        final sprache = await detektivOeffnen(tester);
        final stand = ZustandScope.of(
          tester.element(find.byKey(const Key('ort_screen_angebotsDetektiv'))),
        );
        final sterneDavor = stand.sterne;
        final geldDavor = stand.taschengeldCent;
        final werte = AngebotsDetektivRegeln.fuer(Altersstufe.jahr6bis7);
        expect(werte.faelle, 3, reason: '$wo: Tabelle 1, Stufe 1 – drei Fälle.');

        final waren = await pruefeIntro(tester, sprache, 3, wo: wo, stufe3: false);

        // „Los!“: Kosmo schweigt, die Urteils-Knöpfe sind wählbar.
        final zuvorLos = sprache.aufrufe.length;
        await tippen(tester, los);
        expect(los, findsNothing, reason: '$wo: Nach „Los!“ ist der Start-Knopf weg.');
        expect(sprache.aufrufe.length, zuvorLos, reason: '$wo: Kosmo hat beim Start keinen neuen Satz gesagt.');
        for (final n in wahlen) {
          expect(waehlbar(tester, n), isTrue, reason: '$wo: Der Urteils-Knopf „$n“ ist wählbar.');
        }

        // Fall 1 mit Fehlversuch.
        pruefeFall(tester, werte, waren[0], wo: '$wo, Fall 1', stufe3: false);
        await fallSpielen(tester, sprache, letzter: false, mitFehler: true, wo: '$wo, Fall 1');
        expect(chipVoll(tester), 1, reason: '$wo, Fall 1: Der Chip zählt einen vollen Stern.');
        expect(fachMitStern(tester, 0), isTrue, reason: '$wo, Fall 1: Das Fach 0 trägt seinen Stern.');
        expect(fachMitStern(tester, 1), isFalse, reason: '$wo, Fall 1: Das Fach 1 noch nicht.');

        // „Weiter!“ → Fall 2: neue Ware, Kosmo schweigt.
        await weiterTippen(tester, sprache, wo: '$wo, Weiter 1');
        pruefeFall(tester, werte, waren[1], wo: '$wo, Fall 2', stufe3: false);
        expect(chipVoll(tester), 1, reason: '$wo, Fall 2: Der Chip zählt weiter einen vollen Stern.');
        pruefeOhneLesen(tester, '$wo, Fall 2', stufe3: false);
        await fallSpielen(tester, sprache, letzter: false, mitFehler: false, wo: '$wo, Fall 2');
        expect(chipVoll(tester), 2, reason: '$wo, Fall 2: Der Chip zählt zwei volle Sterne.');

        // „Weiter!“ → Fall 3 (letzter) → „Fertig!“ → Belohnung.
        await weiterTippen(tester, sprache, wo: '$wo, Weiter 2');
        pruefeFall(tester, werte, waren[2], wo: '$wo, Fall 3', stufe3: false);
        await fallSpielen(tester, sprache, letzter: true, mitFehler: false, wo: '$wo, Fall 3');
        expect(chipVoll(tester), 3, reason: '$wo, Fall 3: Der Chip zählt drei volle Sterne.');
        await fertigmachen(tester, sprache, stand, sterne: 2, sterneDavor: sterneDavor, geldDavor: geldDavor, wo: wo, stufe3: false);

        // „Weiter“ → Schnäppchen-Stern mit Häkchen.
        await weiterZurKachel(tester, wo: wo);
        waechter.pruefen();
      },
    );
  }

  // -------------------------------------------------------------------------
  // AK2, AK3: 9 Jahre – vier Fälle, 1-€-Stücke bis zehn in zwei Zeilen,
  // „Nochmal“.
  // -------------------------------------------------------------------------

  testWidgets(
    'Angebots-Detektiv mit 9 Jahren auf dem Fire HD 10: vier Fälle mit paarweise verschiedenen Waren, Preise bis 10 € als zählbare 1-€-Stücke (mehr als fünf Stücke in zwei Zeilen), keine Ziffer, jede Münze liegt in ihrer Karte; nach „Los!“ vier richtige Urteile → Belohnung mit drei Sternen; „Nochmal“ legt ein neues Spiel an (gleich im Spiel, kein „Los!“, Chip leer, keine Sterne, Stempel weg, Kosmo sagt die Regel), ein Fehlversuch im ersten Fall → Belohnung mit zwei Sternen (der Ort behält seine drei), „Weiter“ → Schnäppchen-Stern mit Häkchen; keine Layout-Fehler, alle Touch-Ziele ≥ 48 dp, nichts überlappt (AK1, AK2, AK3)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      const wo = 'Angebots-Detektiv mit 9 Jahren auf dem Fire HD 10';
      final sprache = await detektivOeffnen(tester, alter: 9);
      final stand = ZustandScope.of(
        tester.element(find.byKey(const Key('ort_screen_angebotsDetektiv'))),
      );
      final sterneDavor = stand.sterne;
      final geldDavor = stand.taschengeldCent;
      final werte = AngebotsDetektivRegeln.fuer(Altersstufe.jahr8bis9);
      expect(werte.faelle, 4, reason: '$wo: Tabelle 1, Stufe 2 – vier Fälle.');

      final waren = await pruefeIntro(tester, sprache, 4, wo: wo, stufe3: false);
      await tippen(tester, los);
      for (var i = 0; i < 4; i++) {
        pruefeFall(tester, werte, waren[i], wo: '$wo, Fall ${i + 1}', stufe3: false);
        pruefeOhneLesen(tester, '$wo, Fall ${i + 1}', stufe3: false);
        await fallSpielen(tester, sprache, letzter: i == 3, mitFehler: false, wo: '$wo, Fall ${i + 1}');
        if (i < 3) await weiterTippen(tester, sprache, wo: '$wo, Weiter $i');
      }
      await fertigmachen(tester, sprache, stand, sterne: 3, sterneDavor: sterneDavor, geldDavor: geldDavor, wo: wo, stufe3: false);

      // „Nochmal“: ein neues Spiel, gleich im Spiel.
      final zuvorNochmal = sprache.aufrufe.length;
      await tippen(tester, find.byKey(const Key('belohnung_nochmal_button')));
      expect(belohnung, findsNothing, reason: '$wo, Nochmal: Die Belohnung ist weg.');
      expect(los, findsNothing, reason: '$wo, Nochmal: Gleich im Spiel – kein „Los!“.');
      expect(chipVoll(tester), 0, reason: '$wo, Nochmal: Der Chip ist leer.');
      expect(stempelDa(), isFalse, reason: '$wo, Nochmal: Kein Stempel.');
      expect(faecher(tester), 4, reason: '$wo, Nochmal: Wieder vier Fächer.');
      pruefeKosmo(tester, sprache, zuvorNochmal, KosmoTexte.detektivAnleitung, '$wo, Nochmal');
      final warenNeu = faelleReihe(tester);
      expect(warenNeu.toSet().length, 4, reason: '$wo, Nochmal: Paarweise verschiedene Waren.');
      pruefeLayout(tester, '$wo, Nochmal');
      for (var i = 0; i < 4; i++) {
        pruefeFall(tester, werte, warenNeu[i], wo: '$wo, Nochmal Fall ${i + 1}', stufe3: false);
        await fallSpielen(tester, sprache, letzter: i == 3, mitFehler: i == 0, wo: '$wo, Nochmal Fall ${i + 1}');
        if (i < 3) await weiterTippen(tester, sprache, wo: '$wo, Nochmal Weiter $i');
      }
      final geldNachErster = stand.taschengeldCent;
      await fertigmachen(
        tester,
        sprache,
        stand,
        sterne: 2,
        sterneDavor: sterneDavor + 3,
        geldDavor: geldNachErster,
        wo: '$wo, Nochmal',
        stufe3: false,
        ortSterne: 3,
      );
      await weiterZurKachel(tester, wo: '$wo, Nochmal');
      waechter.pruefen();
    },
  );

  // -------------------------------------------------------------------------
  // AK2: 10 Jahre – fünf Fälle mit Ziffern (Stufe 3) und der halben Münze.
  // -------------------------------------------------------------------------

  testWidgets(
    'Angebots-Detektiv mit 10 Jahren auf dem Lenovo Tab M10 Plus: fünf Fälle mit paarweise verschiedenen Waren, Preise 1–20 € in 50-ct-Schritten als Standard-Stückelung mit Ziffer daneben (50 ct als halbe Münze), im Fall steht nur die Ziffer; nach „Los!“ fünf richtige Urteile → Belohnung „Detektiv-Ehre!“ mit drei Sternen; „Weiter“ → Schnäppchen-Stern mit Häkchen; keine Layout-Fehler, alle Touch-Ziele ≥ 48 dp, nichts überlappt (AK1, AK2, AK3)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querGross.groesse);
      const wo = 'Angebots-Detektiv mit 10 Jahren auf dem Lenovo Tab M10 Plus';
      final sprache = await detektivOeffnen(tester, alter: 10);
      final stand = ZustandScope.of(
        tester.element(find.byKey(const Key('ort_screen_angebotsDetektiv'))),
      );
      final sterneDavor = stand.sterne;
      final geldDavor = stand.taschengeldCent;
      final werte = AngebotsDetektivRegeln.fuer(Altersstufe.jahr10);
      expect(werte.faelle, 5, reason: '$wo: Tabelle 1, Stufe 3 – fünf Fälle.');

      final waren = await pruefeIntro(tester, sprache, 5, wo: wo, stufe3: true);
      for (final bereich in [normalpreisKarte(), schildKarte()]) {
        expect(zifferIn(tester, bereich), isNotNull, reason: '$wo, Intro: Ab Stufe 3 steht die Ziffer neben den Münzen.');
      }
      await tippen(tester, los);
      for (var i = 0; i < 5; i++) {
        pruefeFall(tester, werte, waren[i], wo: '$wo, Fall ${i + 1}', stufe3: true);
        pruefeOhneLesen(tester, '$wo, Fall ${i + 1}', stufe3: true);
        for (final bereich in [normalpreisKarte(), schildKarte()]) {
          for (final e in find
              .descendant(of: bereich, matching: find.byType(GeldStueckWidget))
              .evaluate()) {
            final stueck = e.widget as GeldStueckWidget;
            if (stueck.cent == 50) {
              final r = tester.getRect(find.byWidget(stueck));
              final ganze = find
                  .descendant(
                    of: bereich,
                    matching: find.byWidgetPredicate(
                      (w) => w is GeldStueckWidget && w.cent != 50,
                    ),
                  )
                  .evaluate();
              for (final g in ganze) {
                final gr = tester.getRect(find.byWidget(g.widget));
                // Die Höhe ist nur grob verglichen (± 2 dp): Die Karten
                // verkleinern ihre Reihen einzeln (FittedBox), und der Review
                // zu PR #45 hat eine exakte Höhengleichheit als Flake erkannt.
                expect(r.height, moreOrLessEquals(gr.height, epsilon: 2), reason: '$wo, Fall ${i + 1}: Die halbe Münze ist etwa so hoch wie ein ganzes Stück.');
                expect(r.width, lessThan(gr.width * 0.75), reason: '$wo, Fall ${i + 1}: Die halbe Münze ist etwa halb so breit.');
              }
            }
          }
        }
        await fallSpielen(tester, sprache, letzter: i == 4, mitFehler: false, wo: '$wo, Fall ${i + 1}', stufe3: true);
        if (i < 4) await weiterTippen(tester, sprache, wo: '$wo, Weiter $i');
      }
      await fertigmachen(tester, sprache, stand, sterne: 3, sterneDavor: sterneDavor, geldDavor: geldDavor, wo: wo, stufe3: true);
      await weiterZurKachel(tester, wo: wo);
      waechter.pruefen();
    },
  );

  // -------------------------------------------------------------------------
  // AK3: Größter Inhalt jeder Stufe (Erkenntnis „Layout-Overflow bei
  // Maximalinhalt“) – mit Systemleisten auf dem Fire HD 10, deterministisch
  // über einen Seed: Der erste Fall zeigt den Höchstpreis der Stufe als
  // Normalpreis (5 € als fünf 1-€-Stücke in einer Zeile; 10 € als zehn
  // Stücke in zwei Zeilen; 20 € in der Standard-Stückelung mit Ziffer).
  // Das Spielfeld verkleinert sich zwischen den Leisten maßstäblich – trotz-
  // dessen bleiben alle Touch-Ziele ≥ 48 dp und jede Münze in ihrer Karte.
  // -------------------------------------------------------------------------

  /// Sucht einen Seed, dessen erster Fall den Höchstpreis [ziel] der Stufe
  /// als Normalpreis zeigt.
  int seedFuerMaximalpreis(Altersstufe stufe, int ziel) {
    for (var seed = 0; seed < 50000; seed++) {
      final fall = AngebotsDetektivZustand(
        werte: AngebotsDetektivRegeln.fuer(stufe),
        random: Random(seed),
      ).fall;
      if (fall.normalpreis == ziel) return seed;
    }
    fail('Kein Seed mit dem Normalpreis $ziel Cent im ersten Fall gefunden.');
  }

  /// Baut den Screen mit [seed] direkt auf (wie die App ihn über die
  /// Ort-Kachel baut, nur mit festem Zufall): 1280×800 mit den Systemleisten
  /// der Tablet-Prüfgrößen (oben 32, unten 48 dp).
  Future<void> screenMitSeedBauen(
    WidgetTester tester, {
    required int alter,
    required int seed,
    required FakeSpeechService sprache,
  }) async {
    alsAufloesung(tester, querKlein.groesse);
    tester.view.padding = const FakeViewPadding(top: 32, bottom: 48);
    addTearDown(tester.view.resetPadding);
    final stand = GameState(alter: alter);
    await tester.pumpWidget(
      MaterialApp(
        home: ServiceScope(
          sprache: sprache,
          sound: FakeSoundService(),
          child: ZustandScope(
            spielstand: stand,
            child: AngebotsDetektivScreen(
              key: UniqueKey(),
              random: Random(seed),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ort_screen_angebotsDetektiv')),
      findsOneWidget,
      reason: 'Der Screen steht mit dem Seed $seed.',
    );
  }

  /// Die Oberkanten der Münzen in [bereich] (gerundet) – eine je Zeile.
  Set<int> muenzZeilen(WidgetTester tester, Finder bereich) {
    final zeilen = <int>{};
    for (var i = 0; ; i++) {
      final muenze = find.descendant(
        of: bereich,
        matching: find.byKey(Key('muenz_$i')),
      );
      if (muenze.evaluate().isEmpty) break;
      zeilen.add(tester.getRect(muenze).top.round());
    }
    return zeilen;
  }

  for (final (stufeName, stufe, alter, ziel, mitZiffer) in const [
    ('Mit 7 Jahren', Altersstufe.jahr6bis7, 7, 500, false),
    ('Mit 9 Jahren', Altersstufe.jahr8bis9, 9, 1000, false),
    ('Mit 10 Jahren', Altersstufe.jahr10, 10, 2000, true),
  ]) {
    final wo = 'Angebots-Detektiv mit größtem Inhalt ($stufeName)';
    testWidgets(
      'Angebots-Detektiv mit größtem Inhalt auf dem Fire HD 10 (Systemleisten oben 32 und unten 48 dp), $stufeName: Der erste Fall zeigt den Höchstpreis der Stufe als Normalpreis – ${mitZiffer ? 'in der Standard-Stückelung mit Ziffer daneben' : ziel > 500 ? 'als zehn zählbare 1-€-Stücke in zwei Zeilen' : 'als fünf zählbare 1-€-Stücke in einer Zeile'} –, jede Münze${mitZiffer ? ' und die Ziffer' : ''} liegt vollständig in ihrer Karte, das Prozent-Schild daneben, kein Overflow; nach „Los!“ ein Fehlversuch (beide Preis-Karten mit goldener Kante, Knopf wackelt, Kosmo ruft zum Zählen auf) und das richtige Urteil (Stempel, Kosmo lobt) ohne Layout-Fehler, alle Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt, Kosmos Sätze passen in die Blase (AK3)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        final werte = AngebotsDetektivRegeln.fuer(stufe);
        expect(werte.maxCent, ziel, reason: '$wo: Der Höchstpreis der Stufe ist ${ziel ~/ 100} € (Tabelle 1).');
        final seed = seedFuerMaximalpreis(stufe, ziel);
        final sprache = FakeSpeechService();
        await screenMitSeedBauen(tester, alter: alter, seed: seed, sprache: sprache);

        // Intro: Der erste Fall zeigt den Höchstpreis der Stufe.
        final waren = await pruefeIntro(tester, sprache, werte.faelle, wo: wo, stufe3: mitZiffer);
        expect(normalpreisCent(tester), ziel, reason: '$wo: Der Normalpreis zeigt ${ziel ~/ 100} € (Seed $seed).');
        final stuecke = muenzStuecke(tester, normalpreisKarte());
        if (!mitZiffer) {
          expect(stuecke, List.filled(ziel ~/ 100, 100), reason: '$wo: ${ziel ~/ 100} € als ${ziel ~/ 100} zählbare 1-€-Stücke.');
          expect(
            muenzZeilen(tester, normalpreisKarte()),
            hasLength(ziel ~/ 100 > 5 ? 2 : 1),
            reason: '$wo: Die ${stuecke.length} Stücke stehen in ${ziel ~/ 100 > 5 ? 'zwei Zeilen (je fünf)' : 'einer Zeile'}.',
          );
          expect(zifferIn(tester, normalpreisKarte()), isNull, reason: '$wo: Bis Stufe 2 steht keine Ziffer am Normalpreis.');
        } else {
          expect(stuecke, Geld.stueckeln(ziel), reason: '$wo: Ab Stufe 3 die Standard-Stückelung (größtes Stück zuerst).');
          expect(
            zifferIn(tester, normalpreisKarte()),
            MuenzReihe.kurz(ziel),
            reason: '$wo: Die Ziffer „${MuenzReihe.kurz(ziel)}“ steht neben den Stücken.',
          );
        }
        pruefeFall(tester, werte, waren.first, wo: '$wo, Intro', stufe3: mitZiffer);
        pruefeOhneLesen(tester, '$wo, Intro', stufe3: mitZiffer);
        pruefeLayout(tester, '$wo, Intro');

        // „Los!“ → Fehlversuch (Hervorheben) → richtiges Urteil (Stempel).
        await tippen(tester, los);
        pruefeFall(tester, werte, waren.first, wo: '$wo, Fall 1', stufe3: mitZiffer);
        await fallSpielen(tester, sprache, letzter: false, mitFehler: true, wo: '$wo, Fall 1', stufe3: mitZiffer);
        pruefeOhneLesen(tester, '$wo, Fall 1', stufe3: mitZiffer);
        waechter.pruefen();
      },
    );
  }

  // -------------------------------------------------------------------------
  // AK4: Der dritte Ort des Schnäppchen-Sterns – Feier und Fleißstern.
  // -------------------------------------------------------------------------

  testWidgets(
    'Sind „Zwei Läden“ und „Packung“ geschafft und das Kind besteht den Angebots-Detektiv (7 Jahre, drei Fälle), steht unter dem Spiel keine Welt-Feier; nach „Weiter“ erscheint sie in der Übersicht und Kosmo feiert den Schnäppchen-Stern per Sprachausgabe; ein Tipp beendet sie, der Fleißstern trägt kein Schloss mehr, die Zinsinsel bleibt gesperrt, das Raketenteil des Schnäppchen-Sterns gehört zur Rakete (AK4)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      const wo = 'Abschluss des Schnäppchen-Sterns';
      final sprache = await detektivOeffnen(tester, andereOrteGeschafft: true);
      final stand = ZustandScope.of(
        tester.element(find.byKey(const Key('ort_screen_angebotsDetektiv'))),
      );
      expect(FreischaltungsRegeln.geschaffteOrte(stand, WeltId.schnaepchenStern), 2, reason: '$wo: Zwei Läden und Packung sind geschafft.');
      expect(FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.fleissStern), isFalse, reason: '$wo: Vor dem Spiel ist der Fleißstern noch gesperrt.');

      final waren = await pruefeIntro(tester, sprache, 3, wo: wo, stufe3: false);
      await tippen(tester, los);
      final werte = AngebotsDetektivRegeln.fuer(Altersstufe.jahr6bis7);
      final feierLob = KosmoTexte.weltGefeiert(
        WeltId.schnaepchenStern,
        RaketenRegeln.teilFuer(WeltId.schnaepchenStern),
      );
      for (var i = 0; i < 3; i++) {
        pruefeFall(tester, werte, waren[i], wo: '$wo, Fall ${i + 1}', stufe3: false);
        await fallSpielen(tester, sprache, letzter: i == 2, mitFehler: false, wo: '$wo, Fall ${i + 1}');
        if (i < 2) await weiterTippen(tester, sprache, wo: '$wo, Weiter $i');
      }
      await tippen(tester, weiter);
      expect(belohnung, findsOneWidget, reason: '$wo: Die Belohnung des Orts steht.');
      expect(find.byKey(const Key('welt_feier')), findsNothing, reason: '$wo: Unter dem Spiel steht keine Feier (Review zu PR #37).');
      expect(sprache.hatGesprochen(feierLob), isFalse, reason: '$wo: Unter dem Spiel spricht Kosmo kein Feier-Lob.');
      expect(sprache.aufrufe.last, KosmoTexte.detektivFertig, reason: '$wo: Kosmo sagt den Satz des Spiels.');
      expect(FreischaltungsRegeln.weltAbgeschlossen(stand, WeltId.schnaepchenStern), isTrue, reason: '$wo: Alle drei Orte geschafft.');
      expect(FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.fleissStern), isTrue, reason: '$wo: Der Fleißstern ist freigeschaltet.');
      expect(RaketenRegeln.teile(stand), contains(RaketenRegeln.teilFuer(WeltId.schnaepchenStern)), reason: '$wo: Das Raketenteil des Schnäppchen-Sterns gehört zur Rakete.');

      // „Weiter“ → Übersicht: Erst jetzt erscheint die Feier und Kosmo lobt.
      await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('ort_screen_angebotsDetektiv')), findsNothing, reason: '$wo: „Weiter“ hat das Spiel verlassen.');
      final feier = find.byKey(const Key('welt_feier'));
      expect(feier, findsOneWidget, reason: '$wo: Die Feier des Schnäppchen-Sterns erscheint in der vorderen Übersicht.');
      expect(find.text(KosmoTexte.weltLob(WeltId.schnaepchenStern)), findsOneWidget, reason: '$wo: Sie feiert den Schnäppchen-Stern.');
      expect(sprache.hatGesprochen(feierLob), isTrue, reason: '$wo: Kosmo feiert den Schnäppchen-Stern per Sprachausgabe.');
      expect(sprache.aufrufe.indexOf(feierLob), greaterThan(sprache.aufrufe.indexOf(KosmoTexte.detektivFertig)), reason: '$wo: Das Feier-Lob kommt nach dem Satz des Spiels.');

      // Ein Tipp auf die Feier beendet sie; der Fleißstern trägt kein Schloss.
      await tester.tap(feier);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(feier, findsNothing, reason: '$wo: Die Feier ist beendet.');
      expect(stand.weltenUngefeiert, isNot(contains(WeltId.schnaepchenStern)), reason: '$wo: Die Feier ist als gefeiert vermerkt.');
      expect(find.byKey(const Key('planet_gesperrt_fleissStern')), findsNothing, reason: '$wo: Der Fleißstern trägt kein Schloss mehr.');
      expect(find.byKey(const Key('planet_gesperrt_zinsinsel')), findsOneWidget, reason: '$wo: Die Zinsinsel dahinter bleibt gesperrt.');
      expect(
        find.descendant(of: find.byKey(const Key('ort_karte_angebotsDetektiv')), matching: find.byKey(const Key('ort_haken'))),
        findsOneWidget,
        reason: '$wo: Die Detektiv-Kachel trägt ihr Häkchen.',
      );
      waechter.pruefen();
    },
  );
}
