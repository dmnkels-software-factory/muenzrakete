import 'dart:math';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/money/money.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/service_scope.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/spiele/packung_logik.dart';
import 'package:muenzrakete/core/spiele/welt4_schwierigkeit.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/ort_fortschritt.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/ui/screens/places/schnaepchenstern/packung_screen.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/muenz_reihe.dart';
import 'package:muenzrakete/ui/widgets/primary_cta_button.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';
import 'package:muenzrakete/ui/widgets/wackler.dart';

import '../helfer/companion_pruefung.dart' show liegtIn;
import '../helfer/pruefgroessen.dart';
import 'helpers/ui_checks.dart';

/// Große oder kleine Packung auf dem Schnäppchen-Stern (Issue „Sechs neue
/// Welten mit 18 Minispielen“, AP8 – Akzeptanzkriterien 1, 2 und 3; der
/// UI-Test des Screens, AP8b): Das Kind vergleicht zwei Packungen derselben
/// Ware nur mit Bildern – Inhalt als Stück-Symbole, Gesamtpreis und Preis je
/// Stück als Münz-Reihen, kein Rechenausdruck – und wählt die günstigere,
/// ohne Lesen; die Zahl der Vergleiche richtet sich nach der Altersstufe
/// (Tabelle 1, Spalten 1–3: 3 / 4 / 5); die Touch-Ziele sind ≥ 48 dp, nichts
/// überlappt und Kosmos Sätze passen vollständig in die Blase.
///
/// Gespielt wie ein Kind auf beiden Tablet-Größen (1280×800 und 1920×1200):
/// Brauchwas geschafft → Schnäppchen-Stern antippen → Kachel „Große oder
/// kleine Packung“ (ohne Schloss) → Intro mit Waren-Reihe, beiden Packungen
/// und „Los!“ → im Intro lässt sich keine Packung wählen → nach „Los!“ die
/// teure Packung (wackelt, beide Stückpreis-Karten mit goldener Kante, Kosmo
/// verweist auf den Preis je Stück), die günstige Packung (Stern, Kosmo lobt,
/// „Weiter!“) → zwei weitere Vergleiche → „Fertig!“ → Belohnung „Günstig
/// gekauft!“ mit Sternen → „Weiter“ zum Schnäppchen-Stern mit Häkchen. Dazu
/// mit 9 Jahren die zählbaren 1-€-Stücke (Gesamtpreise bis zehn Stück in zwei
/// Zeilen) und „Nochmal“, mit 10 Jahren die Ziffern ab Stufe 3 – und der
/// größte Inhalt jeder Stufe (4 € als vier Stücke, 9 € als neun Stücke in
/// zwei Zeilen, 20 € mit Ziffer und zehn Stück-Symbolen) mit Systemleisten auf
/// dem Fire HD 10.
void main() {
  final los = find.byKey(const Key('packung_los'));
  final weiter = find.byKey(const Key('packung_weiter'));
  final belohnung = find.byKey(const Key('belohnung'));
  final zurueck = find.byKey(const Key('spiel_zurueck_button'));

  /// Die beiden Packungen (Schlüssel-Suffixe der Packungs-Widgets): die
  /// große links, die kleine rechts.
  const packungen = ['gross', 'klein'];

  /// Rechenausdruck, der auf dem Bildschirm nichts zu suchen hat: Das Kind
  /// vergleicht nur Bilder (Münz-Reihen, Stück-Symbole), es rechnet nicht.
  final rechenAusdruck = RegExp(
    r'[×÷=]|\bmal\b|geteilt|plus|minus',
    caseSensitive: false,
  );

  /// Öffnet den Schnäppchen-Stern wie ein Kind: Spielstand mit allen Orten
  /// der ersten Welt, des Wunschmonds und des Brauchwas geschafft → App
  /// startet in der Spielwelt → Schnäppchen-Stern antippen. Liefert den Fake
  /// der Sprachausgabe (Aufrufe in `aufrufe`).
  Future<FakeSpeechService> sternOeffnen(
    WidgetTester tester, {
    int alter = 7,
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

  /// Öffnet „Große oder kleine Packung“ wie ein Kind: Kachel (ohne Schloss)
  /// antippen.
  Future<FakeSpeechService> packungOeffnen(
    WidgetTester tester, {
    int alter = 7,
  }) async {
    final sprache = await sternOeffnen(tester, alter: alter);
    final kachel = find.byKey(const Key('ort_karte_packung'));
    expect(
      kachel,
      findsOneWidget,
      reason:
          'Der Schnäppchen-Stern zeigt die Kachel von „Große oder kleine '
          'Packung“.',
    );
    expect(
      find.descendant(
        of: kachel,
        matching: find.byKey(const Key('ort_schloss')),
      ),
      findsNothing,
      reason:
          'Die Kachel von „Große oder kleine Packung“ trägt kein Schloss – '
          'das Spiel ist offen.',
    );
    await tester.tap(kachel);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ort_screen_packung')),
      findsOneWidget,
      reason: 'Die Kachel öffnet „Große oder kleine Packung“.',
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
  // Lesungen vom Bildschirm: Packungen, Inhalt, Preise, Ware, Fortschritt
  // -------------------------------------------------------------------------

  /// Die Tippfläche der Packung [name] (`packung_wahl_<name>`) – im Spiel der
  /// [InkWell], im Intro und nach der Wahl eine KeyedSubtree.
  Finder packungZiel(String name) => find.byKey(Key('packung_wahl_$name'));

  /// Die Karte der Packung [name].
  Finder packungsKarte(String name) => find.byKey(Key('packung_karte_$name'));

  /// Die Gesamtpreis-Karte der Packung [name].
  Finder preisKarte(String name) => find.byKey(Key('packung_preis_$name'));

  /// Die Stückpreis-Karte der Packung [name] („ein Stück kostet“).
  Finder stueckpreisKarte(String name) =>
      find.byKey(Key('packung_stueckpreis_$name'));

  /// Lässt sich die Packung [name] gerade antippen (im Spiel, vor der Wahl)?
  bool waehlbar(WidgetTester tester, String name) =>
      tester.widget(packungZiel(name)) is InkWell;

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

  /// Der Preis je Stück der Packung [name] als Summe seiner Münzen (Cent).
  int stueckpreisCent(WidgetTester tester, String name) =>
      muenzStuecke(tester, stueckpreisKarte(name)).fold(0, (a, b) => a + b);

  /// Der Gesamtpreis der Packung [name] als Summe seiner Münzen (Cent).
  int gesamtpreisCent(WidgetTester tester, String name) =>
      muenzStuecke(tester, preisKarte(name)).fold(0, (a, b) => a + b);

  /// Die Stückpreise der beiden Packungen: Cent je Packung, die günstigere
  /// und die teurere Packung und der Unterschied (Cent, positiv) – so, wie
  /// das Kind sie findet (Münz-Reihen vergleichen, nicht rechnen).
  ({Map<String, int> cent, String guenstig, String teuer, int unterschied})
  stueckpreise(WidgetTester tester) {
    final cent = {for (final p in packungen) p: stueckpreisCent(tester, p)};
    return (
      cent: cent,
      guenstig: cent['gross']! < cent['klein']! ? 'gross' : 'klein',
      teuer: cent['gross']! < cent['klein']! ? 'klein' : 'gross',
      unterschied: (cent['gross']! - cent['klein']!).abs(),
    );
  }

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

  /// Der Dateiname des einzigen Bilds in [bereich] (Asset-Pfad).
  String assetIn(WidgetTester tester, Finder bereich) {
    final namen = assetNamenIn(bereich);
    expect(namen, hasLength(1), reason: 'Genau ein Bild im Bereich $bereich.');
    return namen.single;
  }

  /// Zahl der Stück-Symbole im Inhalt der Packung [name].
  int stueckeIn(WidgetTester tester, String name) {
    var n = 0;
    while (find
        .descendant(
          of: find.byKey(Key('packung_inhalt_$name')),
          matching: find.byKey(Key('packung_stueck_${name}_$n')),
        )
        .evaluate()
        .isNotEmpty) {
      n++;
    }
    return n;
  }

  /// Die Ware in [bereich] (Asset-Pfad des einzigen Bilds).
  String wareIn(WidgetTester tester, Finder bereich) =>
      assetIn(tester, bereich);

  /// Die Ware im Fach [i] der Waren-Reihe (Asset-Pfad).
  String wareImFach(WidgetTester tester, int i) =>
      wareIn(tester, find.byKey(Key('packung_ware_bild_$i')));

  /// Zahl der Fächer der Waren-Reihe (eines je Vergleich).
  int warenFaecher(WidgetTester tester) {
    var n = 0;
    while (find.byKey(Key('packung_ware_$n')).evaluate().isNotEmpty) {
      n++;
    }
    return n;
  }

  /// Die Waren aller Fächer in Reihenfolge.
  List<String> warenReihe(WidgetTester tester) => [
    for (var i = 0; i < warenFaecher(tester); i++) wareImFach(tester, i),
  ];

  /// Trägt das Fach [i] seinen Stern (Vergleich gelöst)?
  bool fachMitStern(WidgetTester tester, int i) =>
      find.byKey(Key('packung_ware_stern_$i')).evaluate().isNotEmpty;

  /// Steht der Stern auf der Packung [name] (die richtige Wahl)?
  bool sternAufPackung(WidgetTester tester, String name) =>
      find.byKey(Key('packung_stern_$name')).evaluate().isNotEmpty;

  /// Zahl der Sterne im Fortschritts-Chip (einer je Vergleich).
  int chipSterne(WidgetTester tester) {
    var n = 0;
    while (find.byKey(Key('packung_fortschritt_$n')).evaluate().isNotEmpty) {
      n++;
    }
    return n;
  }

  /// Zahl der vollen Sterne im Fortschritts-Chip.
  int chipVoll(WidgetTester tester) {
    var voll = 0;
    for (var i = 0; i < chipSterne(tester); i++) {
      if (tester
              .widget<SymbolBild>(find.byKey(Key('packung_fortschritt_$i')))
              .symbol ==
          Symbol.stern) {
        voll++;
      }
    }
    return voll;
  }

  /// Wackelt die Packung [name] (steht ein [Wackler] mit einer Nummer > 0
  /// darüber)? Ohne Wackeln gibt es keinen Wackler im Baum.
  bool wackelt(WidgetTester tester, String name) {
    final wackler = find.ancestor(
      of: packungZiel(name),
      matching: find.byType(Wackler),
    );
    if (wackler.evaluate().isEmpty) return false;
    return tester.widget<Wackler>(wackler.first).nr > 0;
  }

  /// Ist die Stückpreis-Karte der Packung [name] hervorgehoben (goldener Rand
  /// nach einem Fehlversuch)?
  bool stueckpreisHervorgehoben(WidgetTester tester, String name) {
    final dekor = find
        .descendant(
          of: stueckpreisKarte(name),
          matching: find.byType(DecoratedBox),
        )
        .evaluate();
    for (final e in dekor) {
      final d = (e.widget as DecoratedBox).decoration;
      if (d is BoxDecoration && d.border is Border) {
        final rand = d.border as Border;
        return rand.top.color == AppColors.gold && rand.top.width > 1;
      }
    }
    fail('$name: Die Stückpreis-Karte hat keinen Rand.');
  }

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
  // Prüfungen: ohne Lesen, Preise in Karten, Layout
  // -------------------------------------------------------------------------

  /// Prüft, dass das Spiel ohne Lesen und ohne Rechnen spielbar ist: keine
  /// Tastatur, jeder Knopf trägt ein Bild, jede Packung ihr Bild und ihren
  /// Inhalt als Stück-Symbole, der Stückpreis hinter einem einzelnen Stück,
  /// die Bild-Demo neben Kosmo kommt ohne Text aus; in den Stufen 1–2 steht
  /// in den Packungs-Karten kein Text, ab Stufe 3 nur die Ziffern; nirgends
  /// auf dem Bildschirm steht ein Rechenausdruck.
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
      'packung_los',
      'packung_weiter',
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
    for (final p in packungen) {
      expect(
        assetNamenIn(find.byKey(Key('packung_bild_$p'))),
        {'assets/images/packung_$p.png'},
        reason: '$wo: Die $p Packung steht als eigenes Bild da.',
      );
      final inhalt = find.byKey(Key('packung_inhalt_$p'));
      expect(
        find.descendant(of: inhalt, matching: find.byType(Image)),
        findsWidgets,
        reason: '$wo: Der Inhalt der $p Packung steht als Stück-Symbole da.',
      );
      final stueckpreisNamen = assetNamenIn(stueckpreisKarte(p));
      expect(
        stueckpreisNamen,
        contains(wareIn(tester, inhalt)),
        reason:
            '$wo: Vor dem Stückpreis der $p Packung steht ein Stück '
            'derselben Ware wie im Inhalt – „ein Stück kostet“ nur als Bild.',
      );
      expect(
        stueckpreisNamen.where(
          (n) => n != wareIn(tester, find.byKey(Key('packung_inhalt_$p'))),
        ),
        everyElement(
          predicate<String>(
            (n) =>
                n.startsWith('assets/images/muenze_') ||
                n.startsWith('assets/images/schein_') ||
                n == 'assets/images/symbole/pfeil_rechts.png',
          ),
        ),
        reason:
            '$wo: Sonst zeigt die Stückpreis-Zeile der $p Packung nur den '
            'Pfeil und Münzen als Bilder – das Bild „ein Stück → Münzen“ '
            'ohne Text.',
      );
    }
    final demo = find.byKey(const Key('packung_demo'));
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
    // In den Packungs-Karten steht bis Stufe 2 gar kein Text (nur Bilder und
    // Münzen), ab Stufe 3 ausschließlich die Ziffern neben den Münz-Reihen.
    final texteInKarten = find
        .descendant(
          of: find.byKey(const Key('packung_packungen')),
          matching: find.byType(Text),
        )
        .evaluate();
    if (!stufe3) {
      expect(
        texteInKarten,
        isEmpty,
        reason:
            '$wo: In den Packungs-Karten steht kein Text – das Kind vergleicht '
            'nur Bilder (gezählt, nicht gerechnet).',
      );
    } else {
      for (final e in texteInKarten) {
        expect(
          e.widget.key,
          const Key('muenz_reihe_ziffer'),
          reason:
              '$wo: Ab Stufe 3 steht in den Packungs-Karten nur die Ziffer '
              'neben den Münzen (gelesen: ${(e.widget as Text).data}).',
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
  /// in ihrer Karte – die Reihe ragt nicht über den Rand hinaus (Erkenntnis
  /// „Layout-Overflow bei Maximalinhalt“); Bild, Inhalt, Gesamtpreis und
  /// Stückpreis stehen in jeder Packung untereinander ohne Überlappung, die
  /// Karte liegt in der Packung; die große Packung steht links mit einem
  /// größeren Bild als die kleine rechts; die Packungs-Karten überlappen sich
  /// nicht.
  void pruefePackungenInKarte(WidgetTester tester, String wo) {
    for (final p in packungen) {
      final karte = tester.getRect(packungsKarte(p));
      for (final (name, bereich) in [
        ('Gesamtpreis', preisKarte(p)),
        ('Stückpreis', stueckpreisKarte(p)),
      ]) {
        final rechteck = tester.getRect(bereich);
        expect(
          liegtIn(rechteck, karte),
          isTrue,
          reason: '$wo: Die $name-Karte liegt vollständig in der $p Packung '
              '($rechteck in $karte).',
        );
        final stuecke = find
            .descendant(
              of: bereich,
              matching: find.byWidgetPredicate(
                (w) => w is GeldStueckWidget || w.key == const Key('muenz_reihe_ziffer'),
              ),
            )
            .evaluate()
            .toList();
        expect(stuecke, isNotEmpty, reason: '$wo: Der $p Preis zeigt Münzen.');
        for (final e in stuecke) {
          final rect = tester.getRect(
            find.byElementPredicate((x) => identical(x, e)),
          );
          expect(
            liegtIn(rect, rechteck),
            isTrue,
            reason:
                '$wo: Jedes Stück des $p $name-Preises liegt vollständig in '
                'seiner Karte – die Reihe ragt nicht hinaus ($rect in '
                '$rechteck; ${stuecke.length} Stücke).',
          );
        }
      }
      // Bild → Inhalt → Gesamtpreis → Stückpreis: untereinander, geordnet.
      final bild = tester.getRect(find.byKey(Key('packung_bild_$p')));
      final inhalt = tester.getRect(find.byKey(Key('packung_inhalt_$p')));
      final preis = tester.getRect(preisKarte(p));
      final stueckpreis = tester.getRect(stueckpreisKarte(p));
      expect(
        inhalt.top,
        greaterThanOrEqualTo(bild.bottom - 0.5),
        reason: '$wo: In der $p Packung steht der Inhalt unter dem Bild.',
      );
      expect(
        preis.top,
        greaterThanOrEqualTo(inhalt.bottom - 0.5),
        reason: '$wo: In der $p Packung steht der Gesamtpreis unter dem Inhalt.',
      );
      expect(
        stueckpreis.top,
        greaterThanOrEqualTo(preis.bottom - 0.5),
        reason: '$wo: In der $p Packung steht der Stückpreis unter dem Gesamtpreis.',
      );
      expect(
        stueckpreis.bottom,
        lessThanOrEqualTo(karte.bottom + 0.5),
        reason: '$wo: Der Stückpreis der $p Packung bleibt in der Karte.',
      );
      // Die Stück-Symbole im Inhalt liegen im Inhalt.
      final symbole = find
          .descendant(
            of: find.byKey(Key('packung_inhalt_$p')),
            matching: find.byType(Image),
          )
          .evaluate()
          .toList();
      expect(symbole, isNotEmpty, reason: '$wo: Die $p Packung zeigt Stück-Symbole.');
      for (final e in symbole) {
        final rect = tester.getRect(
          find.byElementPredicate((x) => identical(x, e)),
        );
        expect(
          liegtIn(rect, inhalt),
          isTrue,
          reason:
              '$wo: Jedes Stück-Symbol der $p Packung liegt im Inhalt '
              '($rect in $inhalt).',
        );
      }
    }
    final gross = tester.getRect(packungsKarte('gross'));
    final klein = tester.getRect(packungsKarte('klein'));
    expect(
      gross.right,
      lessThanOrEqualTo(klein.left + 0.5),
      reason: '$wo: Die große Packung steht links, die kleine rechts – nebeneinander.',
    );
    expect(
      tester.getSize(find.byKey(const Key('packung_bild_gross'))).width,
      greaterThan(
        tester.getSize(find.byKey(const Key('packung_bild_klein'))).width,
      ),
      reason: '$wo: Das Bild der großen Packung ist größer als das der kleinen.',
    );
  }

  /// Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt: die Knöpfe der Phase
  /// und die beiden Packungen, sobald sie wählbar sind; dazu die Münzen in
  /// ihren Karten.
  void pruefeLayout(WidgetTester tester, String wo) {
    final interaktiv = <String, Finder>{
      if (los.evaluate().isNotEmpty) 'Los': los,
      if (weiter.evaluate().isNotEmpty) 'Weiter': weiter,
      'Zurück': zurueck,
      for (final p in packungen)
        if (waehlbar(tester, p)) 'Packung $p': packungZiel(p),
    };
    for (final eintrag in interaktiv.entries) {
      pruefeZiel(tester, eintrag.value, '$wo, ${eintrag.key}');
    }
    pruefeKeineUeberlappung(tester, interaktiv: interaktiv);
    pruefePackungenInKarte(tester, wo);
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

  // -------------------------------------------------------------------------
  // Prüfungen: ein Vergleich folgt Tabelle 1
  // -------------------------------------------------------------------------

  /// Was das Kind im laufenden Vergleich sieht, folgt Tabelle 1 für [werte]:
  /// beide Packungen zeigen dieselbe Ware [ware] als Stück-Symbole (die
  /// große Packung mehr als die kleine, ein Paar der Stufe) und vor dem
  /// Stückpreis; die Stückpreise liegen im Bereich der Stufe in 50-ct-
  /// Schritten, verschieden mit mindestens [PackungWerte.minUnterschiedCent]
  /// Unterschied; die Gesamtpreise (= Stückzahl × Stückpreis) liegen unter
  /// [PackungWerte.maxCent]; in den Stufen 1–2 zählbare 1-€-Stücke ohne
  /// Ziffer (Gesamtpreise: ganze Euro, höchstens fünf je Zeile), ab Stufe 3
  /// die Standard-Stückelung mit Ziffer in 40 sp daneben.
  void pruefeVergleich(
    WidgetTester tester,
    PackungWerte werte,
    String ware, {
    required String wo,
  }) {
    final stufe3 = werte.maxStueckCent >= 300;
    final stueckzahlen = <String, int>{};
    for (final p in packungen) {
      expect(
        assetNamenIn(find.byKey(Key('packung_inhalt_$p'))),
        {ware},
        reason: '$wo: In der $p Packung liegt die Ware des Fachs als Stück-Symbole.',
      );
      expect(
        wareIn(tester, find.byKey(Key('packung_stueckpreis_bild_$p'))),
        ware,
        reason: '$wo: Vor dem Stückpreis der $p Packung steht dieselbe Ware.',
      );
      stueckzahlen[p] = stueckeIn(tester, p);

      final stueckpreis = muenzStuecke(tester, stueckpreisKarte(p));
      final stueckCent = stueckpreis.fold(0, (a, b) => a + b);
      expect(
        stueckCent,
        inInclusiveRange(werte.minStueckCent, werte.maxStueckCent),
        reason: '$wo: Der Stückpreis der $p Packung liegt im Bereich der Stufe.',
      );
      expect(
        stueckCent % PackungWerte.schrittCent,
        0,
        reason: '$wo: Der Stückpreis der $p Packung liegt im 50-ct-Schritt.',
      );
      expect(
        stueckpreis,
        stufe3
            ? MuenzReihe(cent: stueckCent).stuecke
            : Geld.stueckelnZaehlbar(stueckCent),
        reason:
            '$wo: Der Stückpreis der $p Packung steht in der Stückelung der '
            'Stufe (${stufe3 ? 'Standard ab Stufe 3' : 'zählbare 1-€-Stücke, die halbe Münze am Ende'}).',
      );

      final preis = muenzStuecke(tester, preisKarte(p));
      final gesamt = preis.fold(0, (a, b) => a + b);
      expect(
        gesamt,
        stueckzahlen[p]! * stueckCent,
        reason:
            '$wo: Der Gesamtpreis der $p Packung ist Stückzahl × Stückpreis '
            '(${stueckzahlen[p]} × $stueckCent).',
      );
      expect(
        gesamt,
        lessThanOrEqualTo(werte.maxCent),
        reason: '$wo: Der Gesamtpreis der $p Packung liegt unter dem Maximum der Stufe.',
      );
      if (!stufe3) {
        expect(
          gesamt % 100,
          0,
          reason:
              '$wo: Der Gesamtpreis der $p Packung ist in ganzen Euro '
              '(Tabelle 1: bis Stufe 2 ganze Euro, gezählt).',
        );
        for (final (reihe, bereich) in [
          ('Gesamtpreis', preisKarte(p)),
          ('Stückpreis', stueckpreisKarte(p)),
        ]) {
          expect(
            muenzStuecke(tester, bereich).take(muenzStuecke(tester, bereich).length - 1),
            everyElement(100),
            reason:
                '$wo: Der $reihe der $p Packung steht in zählbaren 1-€-Stücken '
                '(höchstens eine halbe Münze am Ende).',
          );
          expect(
            muenzStuecke(tester, bereich).last,
            anyOf(100, 50),
            reason: '$wo: Das letzte Stück des $reihe der $p Packung ist 1 € oder 50 ct.',
          );
          expect(
            zifferIn(tester, bereich),
            isNull,
            reason: '$wo: Bis Stufe 2 steht keine Ziffer am $reihe der $p Packung.',
          );
        }
        // Mehr als fünf Stücke: die Gesamtpreis-Reihe bricht um (zwei Zeilen).
        final zeilen = <double>[];
        for (var i = 0; i < preis.length; i++) {
          final top = tester
              .getRect(
                find.descendant(
                  of: preisKarte(p),
                  matching: find.byKey(Key('muenz_$i')),
                ),
              )
              .top;
          if (zeilen.isEmpty || (top - zeilen.last).abs() > 0.5) {
            zeilen.add(top);
          }
        }
        expect(
          zeilen.length,
          preis.length > 5 ? 2 : 1,
          reason:
              '$wo: ${preis.length} Stücke des $p Gesamtpreises stehen in '
              '${preis.length > 5 ? 'zwei Zeilen (höchstens fünf je Zeile)' : 'einer Zeile'}.',
        );
        for (var i = 5; i < preis.length; i++) {
          expect(
            tester
                .getRect(
                  find.descendant(
                    of: preisKarte(p),
                    matching: find.byKey(Key('muenz_$i')),
                  ),
                )
                .top,
            greaterThan(
              tester
                  .getRect(
                    find.descendant(
                      of: preisKarte(p),
                      matching: find.byKey(const Key('muenz_4')),
                    ),
                  )
                  .bottom,
            ),
            reason:
                '$wo: Das ${i + 1}. Stück des $p Gesamtpreises steht in der zweiten Zeile.',
          );
        }
      } else {
        expect(
          zifferIn(tester, preisKarte(p)),
          MuenzReihe.kurz(gesamt),
          reason:
              '$wo: Am Gesamtpreis der $p Packung steht die Ziffer „${MuenzReihe.kurz(gesamt)}“.',
        );
        expect(
          zifferIn(tester, stueckpreisKarte(p)),
          MuenzReihe.kurz(stueckCent),
          reason:
              '$wo: Am Stückpreis der $p Packung steht die Ziffer „${MuenzReihe.kurz(stueckCent)}“.',
        );
        for (final bereich in [preisKarte(p), stueckpreisKarte(p)]) {
          final text = tester.widget<Text>(
            find.descendant(
              of: bereich,
              matching: find.byKey(const Key('muenz_reihe_ziffer')),
            ),
          );
          expect(
            text.style?.fontSize,
            AppText.zahl.fontSize,
            reason:
                '$wo: Die Ziffer am Preis der $p Packung steht in der Zahlengröße ab Stufe 3.',
          );
        }
      }
    }
    expect(
      stueckzahlen['gross'],
      greaterThan(stueckzahlen['klein']!),
      reason: '$wo: Die große Packung hat mehr Stücke als die kleine.',
    );
    expect(
      werte.stueckePaare,
      contains((stueckzahlen['gross']!, stueckzahlen['klein']!)),
      reason: '$wo: Das Stückzahl-Paar (${stueckzahlen['gross']}:${stueckzahlen['klein']}) gehört zur Stufe.',
    );
    final preise = stueckpreise(tester);
    expect(
      preise.guenstig,
      isNot(preise.teuer),
      reason: '$wo: Die Packungen verlangen verschiedene Stückpreise.',
    );
    expect(
      preise.unterschied,
      greaterThanOrEqualTo(werte.minUnterschiedCent),
      reason:
          '$wo: Der Unterschied der Stückpreise beträgt mindestens '
          '${werte.minUnterschiedCent} Cent (Tabelle 1).',
    );
    expect(
      preise.unterschied % PackungWerte.schrittCent,
      0,
      reason: '$wo: Der Unterschied der Stückpreise ist ein Vielfaches des Schritts.',
    );
  }

  /// Das Intro von „Große oder kleine Packung“ mit den Werten [werte] der
  /// Stufe: Kosmo sagt die Regel per Sprachausgabe (gesprochen wie in der
  /// Blase), die Waren-Reihe hat so viele Fächer wie Vergleiche mit
  /// paarweise verschiedenen Waren als Bildern und ohne Stern, der
  /// Fortschritts-Chip so viele leere Sterne, in beiden Packungen liegt die
  /// Ware des ersten Fachs, der Vergleich folgt Tabelle 1, die Packungen
  /// lassen sich noch nicht antippen (ein Tipp passiert nichts), „Los!“ steht
  /// da, kein Weiter, keine Belohnung. Liefert die Waren der Fächer in
  /// Reihenfolge.
  Future<List<String>> pruefeIntro(
    WidgetTester tester,
    FakeSpeechService sprache,
    PackungWerte werte, {
    required String wo,
  }) async {
    expect(
      find.byKey(const Key('ort_screen_packung')),
      findsOneWidget,
      reason: '$wo, Intro: „Große oder kleine Packung“ steht auf dem Bildschirm.',
    );
    pruefeZiel(tester, los, '$wo, Intro');
    pruefeZiel(tester, zurueck, '$wo, Intro');
    expect(
      weiter,
      findsNothing,
      reason: '$wo, Intro: Vor „Los!“ gibt es kein Weiter.',
    );
    expect(belohnung, findsNothing, reason: '$wo, Intro: Keine Belohnung.');
    expect(
      sprache.aufrufe.last,
      KosmoTexte.packungAnleitung,
      reason: '$wo, Intro: Kosmo sagt die Regel per Sprachausgabe.',
    );
    expect(
      find.text(KosmoTexte.packungAnleitung),
      findsOneWidget,
      reason: '$wo, Intro: Derselbe Satz steht in der Blase.',
    );
    pruefeBlase(tester, '$wo, Intro');

    final waren = warenReihe(tester);
    expect(
      waren,
      hasLength(werte.vergleiche),
      reason:
          '$wo, Intro: Die Waren-Reihe hat ${werte.vergleiche} Fächer – so '
          'viele Vergleiche (Tabelle 1).',
    );
    expect(
      waren.toSet(),
      hasLength(werte.vergleiche),
      reason:
          '$wo, Intro: Jeder Vergleich bringt eine andere Ware (gelesen: $waren).',
    );
    for (var i = 0; i < waren.length; i++) {
      expect(
        fachMitStern(tester, i),
        isFalse,
        reason: '$wo, Intro: Das Fach $i hat noch keinen Stern.',
      );
    }
    expect(
      chipSterne(tester),
      werte.vergleiche,
      reason:
          '$wo, Intro: Der Fortschritts-Chip zeigt ${werte.vergleiche} Sterne.',
    );
    expect(
      chipVoll(tester),
      0,
      reason: '$wo, Intro: Noch ist nichts gelöst – alle Sterne leer.',
    );
    for (final p in packungen) {
      expect(
        waehlbar(tester, p),
        isFalse,
        reason: '$wo, Intro: Im Intro lässt sich die $p Packung nicht antippen.',
      );
      expect(
        sternAufPackung(tester, p),
        isFalse,
        reason: '$wo, Intro: Kein Stern auf der $p Packung.',
      );
      expect(
        stueckpreisHervorgehoben(tester, p),
        isFalse,
        reason: '$wo, Intro: Der Stückpreis der $p Packung ist nicht hervorgehoben.',
      );
    }
    pruefeVergleich(tester, werte, waren.first, wo: '$wo, Intro');
    pruefeOhneLesen(tester, '$wo, Intro', stufe3: werte.maxStueckCent >= 300);
    pruefeLayout(tester, '$wo, Intro');

    // Ein Tipp auf eine Packung tut im Intro nichts.
    final zuvor = sprache.aufrufe.length;
    await tippen(tester, packungZiel('gross'));
    expect(
      los,
      findsOneWidget,
      reason:
          '$wo, Intro: Ein Tipp auf eine Packung startet nichts – „Los!“ steht da.',
    );
    expect(
      sternAufPackung(tester, 'gross'),
      isFalse,
      reason: '$wo, Intro: Ein Tipp auf eine Packung wählt nichts.',
    );
    expect(
      sprache.aufrufe.length,
      zuvor,
      reason: '$wo, Intro: Kosmo sagt auf den Tipp nichts Neues.',
    );
    return waren;
  }

  /// Spielt den laufenden Vergleich: erst die teure Packung ([mitFehler]),
  /// dann die günstige – und prüft jeden Schritt (Rückmeldung, Kosmo,
  /// Fortschritt, Layout). [letzter]: der Knopf danach heißt „Fertig!“.
  Future<void> vergleichSpielen(
    WidgetTester tester,
    FakeSpeechService sprache, {
    required bool letzter,
    required bool mitFehler,
    required String wo,
  }) async {
    final preise = stueckpreise(tester);
    expect(
      preise.guenstig,
      isNot(preise.teuer),
      reason: '$wo: Die Packungen verlangen verschiedene Stückpreise.',
    );
    for (final p in packungen) {
      expect(
        waehlbar(tester, p),
        isTrue,
        reason: '$wo: Die $p Packung ist antippbar.',
      );
      expect(
        sternAufPackung(tester, p),
        isFalse,
        reason: '$wo: Noch kein Stern auf der $p Packung.',
      );
    }
    expect(weiter, findsNothing, reason: '$wo: Vor der Wahl kein Weiter.');
    pruefeLayout(tester, wo);

    if (mitFehler) {
      final zuvor = sprache.aufrufe.length;
      await tippen(tester, packungZiel(preise.teuer));
      expect(
        wackelt(tester, preise.teuer),
        isTrue,
        reason: '$wo, Fehlversuch: Die teure Packung wackelt.',
      );
      expect(
        wackelt(tester, preise.guenstig),
        isFalse,
        reason: '$wo, Fehlversuch: Die günstige Packung wackelt nicht.',
      );
      for (final p in packungen) {
        expect(
          stueckpreisHervorgehoben(tester, p),
          isTrue,
          reason:
              '$wo, Fehlversuch: Der Stückpreis der $p Packung ist '
              'hervorgehoben (goldene Kante).',
        );
        expect(
          sternAufPackung(tester, p),
          isFalse,
          reason: '$wo, Fehlversuch: Kein Stern auf der $p Packung.',
        );
        expect(
          waehlbar(tester, p),
          isTrue,
          reason: '$wo, Fehlversuch: Die $p Packung bleibt wählbar – noch einmal.',
        );
      }
      pruefeKosmo(
        tester,
        sprache,
        zuvor,
        KosmoTexte.packungFalsch,
        '$wo, Fehlversuch',
      );
      expect(
        weiter,
        findsNothing,
        reason: '$wo, Fehlversuch: Kein Weiter – noch einmal.',
      );
      expect(
        belohnung,
        findsNothing,
        reason: '$wo, Fehlversuch: Keine Belohnung.',
      );
      pruefeLayout(tester, '$wo, Fehlversuch');
    }

    final zuvor = sprache.aufrufe.length;
    await tippen(tester, packungZiel(preise.guenstig));
    expect(
      sternAufPackung(tester, preise.guenstig),
      isTrue,
      reason: '$wo, richtig: Der Stern steht auf der günstigen Packung.',
    );
    expect(
      sternAufPackung(tester, preise.teuer),
      isFalse,
      reason: '$wo, richtig: Kein Stern auf der teuren Packung.',
    );
    expect(
      wackelt(tester, preise.teuer),
      isFalse,
      reason: '$wo, richtig: Nichts wackelt mehr.',
    );
    for (final p in packungen) {
      expect(
        stueckpreisHervorgehoben(tester, p),
        isFalse,
        reason: '$wo, richtig: Der Stückpreis der $p Packung ist nicht mehr hervorgehoben.',
      );
      expect(
        waehlbar(tester, p),
        isFalse,
        reason: '$wo, richtig: Die $p Packung lässt sich nicht mehr wählen.',
      );
    }
    pruefeKosmo(
      tester,
      sprache,
      zuvor,
      KosmoTexte.packungRichtig,
      '$wo, richtig',
    );
    expect(
      weiter,
      findsOneWidget,
      reason: '$wo, richtig: Der Weiter-Knopf steht da.',
    );
    expect(
      tester.widget<PrimaryCtaButton>(weiter).label,
      letzter ? 'Fertig!' : 'Weiter!',
      reason:
          '$wo, richtig: ${letzter ? 'Im letzten Vergleich heißt der Knopf „Fertig!“.' : 'Der Knopf heißt „Weiter!“.'}',
    );
    expect(
      belohnung,
      findsNothing,
      reason: '$wo, richtig: Erst „Weiter“ bringt den nächsten Schritt.',
    );
    pruefeLayout(tester, '$wo, richtig');
  }

  /// „Weiter!“ nach einem richtigen Vergleich: der nächste Vergleich steht,
  /// Kosmo schweigt dazu, kein Weiter, keine Belohnung.
  Future<void> weiterTippen(
    WidgetTester tester,
    FakeSpeechService sprache, {
    required String wo,
  }) async {
    final zuvor = sprache.aufrufe.length;
    await tippen(tester, weiter);
    expect(
      sprache.aufrufe.length,
      zuvor,
      reason:
          '$wo: Der nächste Vergleich hat keinen eigenen Satz – Kosmo schweigt.',
    );
    expect(weiter, findsNothing, reason: '$wo: Vor der Wahl kein Weiter.');
    expect(belohnung, findsNothing, reason: '$wo: Noch keine Belohnung.');
    for (final p in packungen) {
      expect(
        waehlbar(tester, p),
        isTrue,
        reason: '$wo: Die $p Packung ist wieder antippbar.',
      );
      expect(
        sternAufPackung(tester, p),
        isFalse,
        reason: '$wo: Kein Stern mehr auf der $p Packung.',
      );
    }
  }

  /// „Fertig!“ des letzten Vergleichs: Belohnung „Günstig gekauft!“ mit
  /// [sterne] Sternen, Kosmo jubelt, der Ort steht im Spielstand (mit
  /// [ortSterne] Sternen – die bessere Sternzahl bleibt stehen, Standard
  /// [sterne]), die Sterne der Runde und das Taschengeld zählen; Belohnung
  /// ohne Lesen.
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
    expect(
      belohnung,
      findsOneWidget,
      reason: '$wo, Fertig: Die Belohnung steht.',
    );
    expect(
      find.text('Günstig gekauft!'),
      findsOneWidget,
      reason: '$wo, Fertig: Die Belohnung feiert die günstige Packung.',
    );
    expect(
      find.byKey(const Key('packung_abzeichen')),
      findsOneWidget,
      reason: '$wo, Fertig: Die Belohnung trägt ihr Bild.',
    );
    expect(
      belohnungsSterne(tester),
      sterne,
      reason: '$wo, Fertig: Die Belohnung zeigt $sterne Sterne.',
    );
    pruefeKosmo(
      tester,
      sprache,
      zuvor,
      KosmoTexte.packungFertig,
      '$wo, Fertig',
    );
    expect(
      weiter,
      findsNothing,
      reason: '$wo, Fertig: Der Weiter-Knopf ist weg.',
    );
    final ort = stand.ortFortschritt(WeltId.schnaepchenStern, PackungOrt.idWert);
    expect(
      ort.geschafft,
      isTrue,
      reason: '$wo, Fertig: Der Ort ist im Spielstand geschafft.',
    );
    expect(
      ort.sterne,
      ortSterne ?? sterne,
      reason:
          '$wo, Fertig: Der Ort trägt ${ortSterne ?? sterne} Sterne im '
          'Spielstand${ortSterne == null ? '' : ' – die bessere Sternzahl der ersten Runde bleibt'}.',
    );
    expect(
      stand.sterne,
      sterneDavor + sterne,
      reason: '$wo, Fertig: Die Sterne des Orts zählen im Spielstand.',
    );
    expect(
      stand.taschengeldCent,
      geldDavor + PackungScreen.belohnungCent,
      reason: '$wo, Fertig: Das Taschengeld steigt um die Belohnung des Orts.',
    );
    pruefeBelohnungLayout(tester, '$wo, Belohnung');
    pruefeOhneLesen(tester, '$wo, Belohnung', stufe3: stufe3);
  }

  /// „Weiter“ in der Belohnung → Schnäppchen-Stern mit Häkchen auf der
  /// Packungs-Kachel; „Zwei Läden“ ist offen (AP7), der „Angebots-Detektiv“
  /// ist seit AP9 offen (kein Schloss), der Fleißstern bleibt gesperrt, weil
  /// „Zwei Läden“ und der Detektiv noch fehlen.
  Future<void> weiterZurKachel(
    WidgetTester tester, {
    required String wo,
  }) async {
    await tippen(tester, find.byKey(const Key('belohnung_weiter_button')));
    expect(
      find.byKey(const Key('ort_screen_packung')),
      findsNothing,
      reason: '$wo, Weiter: „Weiter“ verlässt „Große oder kleine Packung“.',
    );
    expect(
      find.text('Schnäppchen-Stern'),
      findsOneWidget,
      reason: '$wo, Weiter: „Weiter“ führt zurück auf den Schnäppchen-Stern.',
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('ort_karte_packung')),
        matching: find.byKey(const Key('ort_haken')),
      ),
      findsOneWidget,
      reason: '$wo, Weiter: Die Packungs-Kachel trägt ihr Häkchen.',
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('ort_karte_zweiLaeden')),
        matching: find.byKey(const Key('ort_schloss')),
      ),
      findsNothing,
      reason: '$wo, Weiter: „Zwei Läden“ ist offen – kein Schloss.',
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('ort_karte_angebotsDetektiv')),
        matching: find.byKey(const Key('ort_schloss')),
      ),
      findsNothing,
      reason: '$wo, Weiter: „Angebots-Detektiv“ ist seit AP9 offen – kein Schloss.',
    );
    expect(
      find.byKey(const Key('planet_gesperrt_fleissStern')),
      findsOneWidget,
      reason:
          '$wo, Weiter: Der Fleißstern bleibt gesperrt – der '
          'Schnäppchen-Stern ist noch nicht abgeschlossen.',
    );
  }

  // -------------------------------------------------------------------------
  // AK1, AK2, AK3: Ablauf mit 7 Jahren auf beiden Tablet-Größen.
  // -------------------------------------------------------------------------

  for (final (name: groessenName, groesse: groesse) in zielAufloesungen) {
    final wo = 'Große oder kleine Packung auf $groessenName';
    testWidgets(
      'Große oder kleine Packung auf $groessenName: Mit 7 Jahren zeigt das Intro drei Waren-Fächer mit verschiedenen Waren, drei leere Sterne im Chip, in beiden Packungen dieselbe Ware als Stück-Symbole (groß vier, klein zwei), Gesamtpreise und Stückpreise als zählbare 1-€-Stücke ohne Ziffer (Stückpreis 0,50–2 €, Unterschied ab 50 ct, Gesamtpreis bis 5 €), keinen Text in den Karten, keinen Rechenausdruck, Kosmo sagt die Regel per Sprachausgabe, „Los!“ startet (Kosmo schweigt); im Intro lässt sich keine Packung wählen; die teure Packung wackelt, beide Stückpreis-Karten mit goldener Kante, Kosmo verweist auf den Preis je Stück (kein Weiter, kein Stern); die günstige Packung: Stern, Kosmo lobt, „Weiter!“, der Chip zählt; zwei weitere Vergleiche mit anderen Waren → „Fertig!“ → Belohnung „Günstig gekauft!“ mit 2 Sternen, Kosmo jubelt; „Weiter“ führt zum Schnäppchen-Stern mit Häkchen, „Zwei Läden“ und der Angebots-Detektiv offen (AP9), der Fleißstern gesperrt – ohne Lesen, ohne Layout-Fehler, alle Touch-Ziele ≥ 48 dp, nichts überlappt, Kosmos Sätze passen in die Blase (AK1, AK2, AK3)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, groesse);
        final sprache = await packungOeffnen(tester);
        final stand = ZustandScope.of(
          tester.element(find.byKey(const Key('ort_screen_packung'))),
        );
        final sterneDavor = stand.sterne;
        final geldDavor = stand.taschengeldCent;
        final werte = PackungRegeln.fuer(Altersstufe.jahr6bis7);
        expect(
          werte.vergleiche,
          3,
          reason: '$wo: Tabelle 1, Stufe 1 – drei Vergleiche.',
        );

        final waren = await pruefeIntro(tester, sprache, werte, wo: wo);
        expect(
          stueckeIn(tester, 'gross'),
          4,
          reason: '$wo, Intro: Die große Packung zeigt vier Stücke.',
        );
        expect(
          stueckeIn(tester, 'klein'),
          2,
          reason: '$wo, Intro: Die kleine Packung zeigt zwei Stücke.',
        );

        // „Los!“: Kosmo schweigt, die Packungen sind wählbar.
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
        pruefeOhneLesen(tester, '$wo, Spielen', stufe3: false);

        // Vergleich 1 mit Fehlversuch.
        expect(
          assetNamenIn(find.byKey(const Key('packung_inhalt_gross'))).single,
          waren[0],
          reason: '$wo, Vergleich 1: In der großen Packung liegt die Ware des ersten Fachs.',
        );
        expect(
          assetNamenIn(find.byKey(const Key('packung_inhalt_klein'))).single,
          waren[0],
          reason: '$wo, Vergleich 1: In der kleinen Packung dieselbe Ware.',
        );
        await vergleichSpielen(
          tester,
          sprache,
          letzter: false,
          mitFehler: true,
          wo: '$wo, Vergleich 1',
        );
        expect(
          chipVoll(tester),
          1,
          reason: '$wo, Vergleich 1: Der Chip zählt einen vollen Stern.',
        );
        expect(
          fachMitStern(tester, 0),
          isTrue,
          reason: '$wo, Vergleich 1: Das Fach 0 trägt seinen Stern.',
        );
        expect(
          fachMitStern(tester, 1),
          isFalse,
          reason: '$wo, Vergleich 1: Das Fach 1 noch nicht.',
        );

        // „Weiter!“ → Vergleich 2: neue Ware, Kosmo schweigt.
        await weiterTippen(tester, sprache, wo: '$wo, Weiter 1');
        expect(
          assetNamenIn(find.byKey(const Key('packung_inhalt_gross'))).single,
          waren[1],
          reason: '$wo, Vergleich 2: In der großen Packung liegt die Ware des zweiten Fachs.',
        );
        expect(
          chipVoll(tester),
          1,
          reason: '$wo, Vergleich 2: Der Chip zählt weiter einen vollen Stern.',
        );
        pruefeVergleich(tester, werte, waren[1], wo: '$wo, Vergleich 2');
        pruefeOhneLesen(tester, '$wo, Vergleich 2', stufe3: false);
        await vergleichSpielen(
          tester,
          sprache,
          letzter: false,
          mitFehler: false,
          wo: '$wo, Vergleich 2',
        );
        expect(
          chipVoll(tester),
          2,
          reason: '$wo, Vergleich 2: Der Chip zählt zwei volle Sterne.',
        );

        // „Weiter!“ → Vergleich 3 (letzter) → „Fertig!“ → Belohnung.
        await weiterTippen(tester, sprache, wo: '$wo, Weiter 2');
        expect(
          assetNamenIn(find.byKey(const Key('packung_inhalt_gross'))).single,
          waren[2],
          reason: '$wo, Vergleich 3: In der großen Packung liegt die Ware des dritten Fachs.',
        );
        pruefeVergleich(tester, werte, waren[2], wo: '$wo, Vergleich 3');
        await vergleichSpielen(
          tester,
          sprache,
          letzter: true,
          mitFehler: false,
          wo: '$wo, Vergleich 3',
        );
        expect(
          chipVoll(tester),
          3,
          reason: '$wo, Vergleich 3: Der Chip zählt drei volle Sterne.',
        );
        await fertigmachen(
          tester,
          sprache,
          stand,
          sterne: 2,
          sterneDavor: sterneDavor,
          geldDavor: geldDavor,
          wo: wo,
          stufe3: false,
        );

        // „Weiter“ → Schnäppchen-Stern mit Häkchen.
        await weiterZurKachel(tester, wo: wo);
        waechter.pruefen();
      },
    );
  }

  // -------------------------------------------------------------------------
  // AK2, AK3: 9 Jahre – vier Vergleiche, 1-€-Stücke bis zehn in zwei Zeilen,
  // „Nochmal“.
  // -------------------------------------------------------------------------

  testWidgets(
    'Große oder kleine Packung mit 9 Jahren auf dem Fire HD 10: vier Vergleiche mit paarweise verschiedenen Waren, Gesamtpreise bis 10 € als zählbare 1-€-Stücke (mehr als fünf Stücke in zwei Zeilen), Stückpreise 0,50–2 € als 1-€-Stücke mit höchstens einer halben Münze am Ende, keine Ziffer, keinen Text in den Karten, jede Münze liegt in ihrer Karte; nach „Los!“ vier richtige Wahlen → Belohnung mit drei Sternen; „Nochmal“ legt ein neues Spiel an (gleich im Spiel, kein „Los!“, Chip leer, keine Sterne, neue Waren, Kosmo sagt die Regel), ein Fehlversuch im ersten Vergleich → Belohnung mit zwei Sternen (der Ort behält seine drei), „Weiter“ → Schnäppchen-Stern mit Häkchen; keine Layout-Fehler, alle Touch-Ziele ≥ 48 dp, nichts überlappt (AK1, AK2, AK3)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      final sprache = await packungOeffnen(tester, alter: 9);
      final stand = ZustandScope.of(
        tester.element(find.byKey(const Key('ort_screen_packung'))),
      );
      final sterneDavor = stand.sterne;
      final geldDavor = stand.taschengeldCent;
      const wo = 'Große oder kleine Packung mit 9 Jahren';
      final werte = PackungRegeln.fuer(Altersstufe.jahr8bis9);
      expect(
        werte,
        const PackungWerte(
          vergleiche: 4,
          maxCent: 1000,
          minStueckCent: 50,
          maxStueckCent: 200,
          minUnterschiedCent: 50,
          stueckePaare: [(4, 2), (6, 2), (6, 4), (8, 4)],
        ),
        reason:
            '$wo: Die Werte der Stufe folgen Tabelle 1 (4 Vergleiche, bis 10 €, Stückzahl-Paare).',
      );

      final waren = await pruefeIntro(tester, sprache, werte, wo: wo);

      // „Los!“: vier richtige Wahlen.
      await tippen(tester, los);
      for (var i = 0; i < 4; i++) {
        expect(
          assetNamenIn(find.byKey(const Key('packung_inhalt_gross'))).single,
          waren[i],
          reason:
              '$wo, Vergleich ${i + 1}: In der großen Packung liegt die Ware des Fachs $i.',
        );
        pruefeVergleich(tester, werte, waren[i], wo: '$wo, Vergleich ${i + 1}');
        pruefeOhneLesen(tester, '$wo, Vergleich ${i + 1}', stufe3: false);
        await vergleichSpielen(
          tester,
          sprache,
          letzter: i == 3,
          mitFehler: false,
          wo: '$wo, Vergleich ${i + 1}',
        );
        if (i < 3) {
          await weiterTippen(tester, sprache, wo: '$wo, Weiter ${i + 1}');
        }
      }
      expect(chipVoll(tester), 4, reason: '$wo: Vier volle Sterne im Chip.');
      await fertigmachen(
        tester,
        sprache,
        stand,
        sterne: 3,
        sterneDavor: sterneDavor,
        geldDavor: geldDavor,
        wo: wo,
        stufe3: false,
      );

      // „Nochmal“: ein neues Spiel, gleich im Spiel.
      final zuvorNochmal = sprache.aufrufe.length;
      await tippen(tester, find.byKey(const Key('belohnung_nochmal_button')));
      expect(
        belohnung,
        findsNothing,
        reason: '$wo (Nochmal): Die Belohnung ist weg.',
      );
      expect(
        los,
        findsNothing,
        reason:
            '$wo (Nochmal): Kein neues Intro – das Spiel ist gleich im Spiel.',
      );
      expect(chipVoll(tester), 0, reason: '$wo (Nochmal): Der Chip ist leer.');
      final waren2 = warenReihe(tester);
      expect(
        waren2,
        hasLength(4),
        reason: '$wo (Nochmal): Vier Fächer im neuen Spiel.',
      );
      expect(
        waren2.toSet(),
        hasLength(4),
        reason:
            '$wo (Nochmal): Auch das neue Spiel bringt paarweise verschiedene Waren.',
      );
      for (var i = 0; i < 4; i++) {
        expect(
          fachMitStern(tester, i),
          isFalse,
          reason: '$wo (Nochmal): Das Fach $i hat keinen Stern.',
        );
      }
      pruefeKosmo(
        tester,
        sprache,
        zuvorNochmal,
        KosmoTexte.packungAnleitung,
        '$wo (Nochmal)',
      );
      for (final p in packungen) {
        expect(
          waehlbar(tester, p),
          isTrue,
          reason: '$wo (Nochmal): Die $p Packung ist antippbar.',
        );
        expect(
          sternAufPackung(tester, p),
          isFalse,
          reason: '$wo (Nochmal): Kein Stern auf der $p Packung.',
        );
        expect(
          stueckpreisHervorgehoben(tester, p),
          isFalse,
          reason: '$wo (Nochmal): Der Stückpreis der $p Packung ist nicht hervorgehoben.',
        );
      }
      pruefeVergleich(tester, werte, waren2.first, wo: '$wo (Nochmal)');
      pruefeOhneLesen(tester, '$wo (Nochmal)', stufe3: false);
      pruefeLayout(tester, '$wo (Nochmal)');

      // Zweite Runde: ein Fehlversuch im ersten Vergleich → zwei Sterne.
      for (var i = 0; i < 4; i++) {
        expect(
          assetNamenIn(find.byKey(const Key('packung_inhalt_gross'))).single,
          waren2[i],
          reason:
              '$wo (Nochmal), Vergleich ${i + 1}: In der großen Packung liegt die Ware des Fachs $i.',
        );
        pruefeVergleich(
          tester,
          werte,
          waren2[i],
          wo: '$wo (Nochmal), Vergleich ${i + 1}',
        );
        await vergleichSpielen(
          tester,
          sprache,
          letzter: i == 3,
          mitFehler: i == 0,
          wo: '$wo (Nochmal), Vergleich ${i + 1}',
        );
        if (i < 3) {
          await weiterTippen(
            tester,
            sprache,
            wo: '$wo (Nochmal), Weiter ${i + 1}',
          );
        }
      }
      await fertigmachen(
        tester,
        sprache,
        stand,
        sterne: 2,
        ortSterne: 3,
        sterneDavor: sterneDavor + 3,
        geldDavor: geldDavor + PackungScreen.belohnungCent,
        wo: '$wo (Nochmal)',
        stufe3: false,
      );
      await weiterZurKachel(tester, wo: '$wo (Nochmal)');
      waechter.pruefen();
    },
  );

  // -------------------------------------------------------------------------
  // AK2, AK3: 10 Jahre – fünf Vergleiche, Standard-Stückelung mit Ziffer ab
  // Stufe 3.
  // -------------------------------------------------------------------------

  testWidgets(
    'Große oder kleine Packung mit 10 Jahren auf dem Fire HD 10: fünf Vergleiche mit paarweise verschiedenen Waren, Gesamtpreise bis 20 € und Stückpreise 0,50–3 € in der Standard-Stückelung (2-€-Stücke, halbe Münzen) mit Ziffer in 40 sp daneben – nur die Ziffern als Text in den Karten, jede Münze und jede Ziffer liegt in ihrer Karte; nach „Los!“ fünf richtige Wahlen → Belohnung mit drei Sternen, „Weiter“ → Schnäppchen-Stern mit Häkchen; ohne Rechnen, keine Layout-Fehler, alle Touch-Ziele ≥ 48 dp, nichts überlappt (AK1, AK2, AK3)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      final sprache = await packungOeffnen(tester, alter: 10);
      final stand = ZustandScope.of(
        tester.element(find.byKey(const Key('ort_screen_packung'))),
      );
      final sterneDavor = stand.sterne;
      final geldDavor = stand.taschengeldCent;
      const wo = 'Große oder kleine Packung mit 10 Jahren';
      final werte = PackungRegeln.fuer(Altersstufe.jahr10);
      expect(
        werte,
        const PackungWerte(
          vergleiche: 5,
          maxCent: 2000,
          minStueckCent: 50,
          maxStueckCent: 300,
          minUnterschiedCent: 50,
          stueckePaare: [(4, 2), (6, 3), (6, 4), (8, 4), (8, 5), (10, 5)],
        ),
        reason:
            '$wo: Die Werte der Stufe folgen Tabelle 1 (5 Vergleiche, bis 20 €, Stückpreis bis 3 €).',
      );

      final waren = await pruefeIntro(tester, sprache, werte, wo: wo);

      await tippen(tester, los);
      for (var i = 0; i < 5; i++) {
        expect(
          assetNamenIn(find.byKey(const Key('packung_inhalt_gross'))).single,
          waren[i],
          reason:
              '$wo, Vergleich ${i + 1}: In der großen Packung liegt die Ware des Fachs $i.',
        );
        pruefeVergleich(tester, werte, waren[i], wo: '$wo, Vergleich ${i + 1}');
        pruefeOhneLesen(tester, '$wo, Vergleich ${i + 1}', stufe3: true);
        await vergleichSpielen(
          tester,
          sprache,
          letzter: i == 4,
          mitFehler: false,
          wo: '$wo, Vergleich ${i + 1}',
        );
        if (i < 4) {
          await weiterTippen(tester, sprache, wo: '$wo, Weiter ${i + 1}');
        }
      }
      await fertigmachen(
        tester,
        sprache,
        stand,
        sterne: 3,
        sterneDavor: sterneDavor,
        geldDavor: geldDavor,
        wo: wo,
        stufe3: true,
      );
      await weiterZurKachel(tester, wo: wo);
      waechter.pruefen();
    },
  );

  // -------------------------------------------------------------------------
  // AK3: Größter Inhalt jeder Stufe (Erkenntnis „Layout-Overflow bei
  // Maximalinhalt“) – mit Systemleisten auf dem Fire HD 10, deterministisch
  // über einen Seed (4 € als vier 1-€-Stücke; 9 € als neun Stücke in zwei
  // Zeilen; 20 € mit Ziffer und zehn Stück-Symbolen in zwei Zeilen).
  // -------------------------------------------------------------------------

  /// Sucht einen Seed, dessen erster Vergleich in einer Packung den
  /// höchsten Gesamtpreis [ziel] der Stufe zeigt – und (ab Stufe 3) mit der
  /// größten Stückzahl [maxStuecke] der Stufe in der großen Packung.
  int seedFuerMaximalpreis(
    Altersstufe stufe,
    int ziel, {
    int? maxStuecke,
  }) {
    for (var seed = 0; seed < 50000; seed++) {
      final v = PackungZustand(
        werte: PackungRegeln.fuer(stufe),
        random: Random(seed),
      ).vergleiche.first;
      if (max(v.preis(Packung.gross), v.preis(Packung.klein)) != ziel) {
        continue;
      }
      if (maxStuecke != null && v.stueckeGross != maxStuecke) continue;
      return seed;
    }
    fail(
      'Kein Seed mit dem Gesamtpreis $ziel Cent'
      '${maxStuecke == null ? '' : ' und $maxStuecke Stücken'} im ersten '
      'Vergleich gefunden.',
    );
  }

  /// Baut den Screen mit [seed] direkt auf (wie die App ihn über die
  /// Ort-Kachel baut, nur mit festem Zufall): 1280×800 mit den
  /// Systemleisten der Tablet-Prüfgrößen (oben 32, unten 48 dp).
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
            child: PackungScreen(key: UniqueKey(), random: Random(seed)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ort_screen_packung')),
      findsOneWidget,
      reason: 'Der Screen steht mit dem Seed $seed.',
    );
  }

  /// Der höchste Gesamtpreis, den eine Packung der Stufe zeigen kann (aus
  /// den Kombinationen der Stufe).
  int maximalerGesamtpreis(PackungWerte werte) {
    var hoechster = 0;
    for (final grosseGuenstig in [true, false]) {
      for (final k in PackungZustand.kandidaten(
        werte,
        grosseGuenstig: grosseGuenstig,
      )) {
        hoechster = max(
          hoechster,
          max(k.stueckeGross * k.preisGross, k.stueckeKlein * k.preisKlein),
        );
      }
    }
    return hoechster;
  }

  for (final (stufeName, stufe, alter, ziel, mitZiffer, maxStuecke) in const [
    ('Mit 7 Jahren', Altersstufe.jahr6bis7, 7, 400, false, null),
    ('Mit 9 Jahren', Altersstufe.jahr8bis9, 9, 900, false, null),
    ('Mit 10 Jahren', Altersstufe.jahr10, 10, 2000, true, 10),
  ]) {
    final wo = 'Große oder kleine Packung mit größtem Inhalt ($stufeName)';
    testWidgets(
      'Große oder kleine Packung mit größtem Inhalt auf dem Fire HD 10 (Systemleisten oben 32 und unten 48 dp), $stufeName: Eine Packung zeigt den Höchstpreis der Stufe ${mitZiffer ? 'in der Standard-Stückelung mit Ziffer' : ziel > 500 ? 'als neun zählbare 1-€-Stücke in zwei Zeilen' : 'als vier zählbare 1-€-Stücke'} – jede Münze${mitZiffer ? ' und die Ziffer' : ''} und jedes Stück-Symbol liegt vollständig in seiner Karte, die Karten in der Packung, kein Overflow; nach „Los!“ ein Fehlversuch (beide Stückpreis-Karten mit goldener Kante, Packung wackelt) und die richtige Wahl (Stern) ohne Layout-Fehler, alle Touch-Ziele ≥ 48 dp, nichts überlappt, Kosmos Sätze passen in die Blase (AK3)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        final werte = PackungRegeln.fuer(stufe);
        expect(
          maximalerGesamtpreis(werte),
          ziel,
          reason:
              '$wo: Der höchste Gesamtpreis der Stufe ist ${ziel ~/ 100} € '
              '(Tabelle 1: Stückzahlen × Stückpreise unter der Grenze).',
        );
        final seed = seedFuerMaximalpreis(stufe, ziel, maxStuecke: maxStuecke);
        final sprache = FakeSpeechService();
        await screenMitSeedBauen(
          tester,
          alter: alter,
          seed: seed,
          sprache: sprache,
        );

        // Intro: eine Packung zeigt den größten Gesamtpreis der Stufe.
        final grossePackung = gesamtpreisCent(tester, 'gross') == ziel
            ? 'gross'
            : 'klein';
        expect(
          max(gesamtpreisCent(tester, 'gross'), gesamtpreisCent(tester, 'klein')),
          ziel,
          reason: '$wo: Die $grossePackung Packung zeigt ${ziel ~/ 100} € (Seed $seed).',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.packungAnleitung,
          reason: '$wo: Kosmo sagt die Regel per Sprachausgabe.',
        );
        pruefeBlase(tester, wo);
        final stuecke = muenzStuecke(tester, preisKarte(grossePackung));
        if (!mitZiffer) {
          expect(
            stuecke,
            List.filled(ziel ~/ 100, 100),
            reason: '$wo: ${ziel ~/ 100} € als ${ziel ~/ 100} zählbare 1-€-Stücke.',
          );
          final zeilen = <int>{};
          for (var i = 0; i < stuecke.length; i++) {
            zeilen.add(
              tester
                  .getRect(
                    find.descendant(
                      of: preisKarte(grossePackung),
                      matching: find.byKey(Key('muenz_$i')),
                    ),
                  )
                  .top
                  .round(),
            );
          }
          expect(
            zeilen,
            hasLength(stuecke.length > 5 ? 2 : 1),
            reason:
                '$wo: Die ${stuecke.length} Stücke stehen in '
                '${stuecke.length > 5 ? 'zwei Zeilen (je fünf)' : 'einer Zeile'}.',
          );
          expect(
            zifferIn(tester, preisKarte(grossePackung)),
            isNull,
            reason: '$wo: Bis Stufe 2 steht keine Ziffer am Gesamtpreis.',
          );
        } else {
          expect(
            zifferIn(tester, preisKarte(grossePackung)),
            MuenzReihe.kurz(ziel),
            reason:
                '$wo: Die Ziffer „${MuenzReihe.kurz(ziel)}“ steht neben den Stücken.',
          );
          // Größte Stückzahl der Stufe: zehn Stück-Symbole, zwei Zeilen.
          expect(
            grossePackung,
            'gross',
            reason: '$wo: Bei 20 € trägt die große Packung den Höchstpreis.',
          );
          expect(
            stueckeIn(tester, 'gross'),
            maxStuecke,
            reason: '$wo: Die große Packung hat $maxStuecke Stück-Symbole.',
          );
          final zeilen = <int>{};
          for (var j = 0; j < maxStuecke!; j++) {
            zeilen.add(
              tester
                  .getRect(find.byKey(Key('packung_stueck_gross_$j')))
                  .top
                  .round(),
            );
          }
          expect(
            zeilen,
            hasLength(2),
            reason:
                '$wo: Die $maxStuecke Stück-Symbole stehen in zwei Zeilen '
                '(höchstens fünf je Zeile).',
          );
        }
        pruefeVergleich(
          tester,
          werte,
          wareImFach(tester, 0),
          wo: wo,
        );
        pruefeOhneLesen(tester, wo, stufe3: mitZiffer);
        pruefeLayout(tester, wo);

        // „Los!“ → Fehlversuch (Hervorheben) → richtige Wahl (Stern).
        await tippen(tester, los);
        final preise = stueckpreise(tester);
        final zuvor = sprache.aufrufe.length;
        await tippen(tester, packungZiel(preise.teuer));
        expect(
          wackelt(tester, preise.teuer),
          isTrue,
          reason: '$wo, Fehlversuch: Die teure Packung wackelt.',
        );
        for (final p in packungen) {
          expect(
            stueckpreisHervorgehoben(tester, p),
            isTrue,
            reason: '$wo, Fehlversuch: Der Stückpreis der $p Packung ist hervorgehoben.',
          );
        }
        expect(
          sprache.aufrufe.length,
          zuvor + 1,
          reason: '$wo, Fehlversuch: Kosmo sagt einen Satz.',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.packungFalsch,
          reason: '$wo, Fehlversuch: …und verweist auf den Preis je Stück.',
        );
        pruefeBlase(tester, '$wo, Fehlversuch');
        pruefeLayout(tester, '$wo, Fehlversuch');
        await tippen(tester, packungZiel(preise.guenstig));
        expect(
          sternAufPackung(tester, preise.guenstig),
          isTrue,
          reason: '$wo, richtig: Der Stern steht auf der günstigen Packung.',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.packungRichtig,
          reason: '$wo, richtig: Kosmo lobt.',
        );
        pruefeBlase(tester, '$wo, richtig');
        pruefeLayout(tester, '$wo, richtig');
        waechter.pruefen();
      },
    );
  }

  // -------------------------------------------------------------------------
  // Review zu PR #45: 50 ct als halbe Münze. Im feinsten Stückpreis-Vergleich
  // jeder Stufe (50 ct gegen 1 €) zeigt die günstige Packung das 50-ct-Stück
  // als Halbkreis – halb so breit wie das 1-€-Stück der teuren Packung –,
  // damit das Kind „weniger Münze“ ohne Lesen sieht (vorher: eine ganze
  // goldene 50-ct-Münze, größer als die 1-€-Münze, nur über die Farbe
  // unterscheidbar). Deterministisch über einen Seed.
  // -------------------------------------------------------------------------

  /// Sucht einen Seed, dessen erster Vergleich die Stückpreise 50 ct und 1 €
  /// hat – der feinste Fall der Stufe (Unterschied 50 ct).
  int seedFuerFuenfzigGegenEuro(Altersstufe stufe) {
    for (var seed = 0; seed < 50000; seed++) {
      final v = PackungZustand(
        werte: PackungRegeln.fuer(stufe),
        random: Random(seed),
      ).vergleiche.first;
      final stueckpreise = {v.stueckpreisGross, v.stueckpreisKlein};
      if (stueckpreise.length == 2 &&
          stueckpreise.contains(50) &&
          stueckpreise.contains(100)) {
        return seed;
      }
    }
    fail('Kein Seed mit den Stückpreisen 50 ct und 1 € im ersten Vergleich gefunden.');
  }

  /// Das einzige Stück der Münz-Reihe in [bereich] (sein `muenz_0`) als
  /// Widget und Rechteck.
  ({GeldStueckWidget stueck, Rect rect, Finder finder}) einzigesStueck(
    WidgetTester tester,
    Finder bereich,
  ) {
    final finder = find.descendant(
      of: bereich,
      matching: find.byKey(const Key('muenz_0')),
    );
    expect(
      finder,
      findsOneWidget,
      reason: 'In $bereich liegt genau ein Stück (muenz_0).',
    );
    expect(
      find.descendant(of: bereich, matching: find.byKey(const Key('muenz_1'))),
      findsNothing,
      reason: 'In $bereich liegt kein zweites Stück – der Preis ist ein Stück.',
    );
    return (
      stueck: tester.widget<GeldStueckWidget>(finder),
      rect: tester.getRect(finder),
      finder: finder,
    );
  }

  for (final (stufeName, stufe, alter, mitZiffer) in const [
    ('mit 7 Jahren', Altersstufe.jahr6bis7, 7, false),
    ('mit 9 Jahren', Altersstufe.jahr8bis9, 9, false),
    ('mit 10 Jahren', Altersstufe.jahr10, 10, true),
  ]) {
    final wo = 'Große oder kleine Packung, halbe Münze ($stufeName)';
    testWidgets(
      'Große oder kleine Packung $stufeName zeigt den feinsten Stückpreis-Vergleich 50 ct gegen 1 € als halbe Münze gegen ganze Münze: In der günstigen Packung ist das 50-ct-Stück die rechte Hälfte der 50-ct-Münze (halb so breit wie das 1-€-Stück der teuren Packung, gleiche Höhe, ClipRect `muenz_haelfte`, das Bild in voller Größe beschnitten)${mitZiffer ? ' mit der Ziffer „0,50 €“ daneben' : ', ohne Ziffer – die Stückpreis-Reihe der günstigen Packung ist schmaler als die der teuren'}; das 1-€-Stück ist die ganze Münze; beide Stücke liegen vollständig in ihren Karten, kein Layout-Fehler; nach „Los!“ hebt ein Fehlversuch beide Stückpreis-Karten hervor (Kosmo: „Hier sind es mehr Münzen. Such die mit weniger!“ – jetzt passt das Bild), die halbe Münze bleibt halb, die günstige Packung bringt den Stern (AK1, Review zu PR #45)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        final werte = PackungRegeln.fuer(stufe);
        final seed = seedFuerFuenfzigGegenEuro(stufe);
        final sprache = FakeSpeechService();
        await screenMitSeedBauen(
          tester,
          alter: alter,
          seed: seed,
          sprache: sprache,
        );

        // Der feinste Fall: 50 ct gegen 1 €.
        final preise = stueckpreise(tester);
        expect(
          {preise.cent['gross'], preise.cent['klein']},
          {50, 100},
          reason: '$wo: Die Stückpreise sind 50 ct und 1 € (Seed $seed).',
        );
        expect(
          preise.unterschied,
          werte.minUnterschiedCent,
          reason: '$wo: Der Unterschied ist der kleinste der Stufe (50 ct).',
        );
        final halbe = einzigesStueck(tester, stueckpreisKarte(preise.guenstig));
        final ganze = einzigesStueck(tester, stueckpreisKarte(preise.teuer));

        // Darstellung: halbe Münze gegen ganze Münze.
        expect(
          halbe.stueck.cent,
          50,
          reason: '$wo: Die günstige Packung kostet je Stück 50 ct.',
        );
        expect(
          halbe.stueck.halb,
          isTrue,
          reason: '$wo: Das 50-ct-Stück der günstigen Packung ist die halbe '
              'Münze (Darstellung, nicht nur der Cent-Wert).',
        );
        expect(
          ganze.stueck.cent,
          100,
          reason: '$wo: Die teure Packung kostet je Stück 1 €.',
        );
        expect(
          ganze.stueck.halb,
          isFalse,
          reason: '$wo: Das 1-€-Stück der teuren Packung ist die ganze Münze.',
        );
        expect(
          tester.widget(
            find.descendant(
              of: halbe.finder,
              matching: find.byKey(const Key('muenz_haelfte')),
            ),
          ),
          isA<ClipRect>(),
          reason: '$wo: Die halbe Münze ist die beschnittene Hälfte der '
              '50-ct-Münze (ClipRect `muenz_haelfte`).',
        );
        expect(
          find.descendant(
            of: ganze.finder,
            matching: find.byKey(const Key('muenz_haelfte')),
          ),
          findsNothing,
          reason: '$wo: Das 1-€-Stück ist nicht beschnitten.',
        );
        expect(
          assetNamenIn(halbe.finder),
          {'assets/images/muenze_c50.png'},
          reason: '$wo: Die halbe Münze zeigt das Bild der 50-ct-Münze.',
        );
        expect(
          assetNamenIn(ganze.finder),
          {'assets/images/muenze_e1.png'},
          reason: '$wo: Die ganze Münze ist die 1-€-Münze.',
        );

        expect(
          halbe.rect.height,
          ganze.rect.height,
          reason: '$wo: Die halbe Münze ist so hoch wie die ganze – die Stückpreis-'
              'Zeile steht in einer Höhe (${halbe.rect} vs. ${ganze.rect}).',
        );
        expect(
          halbe.rect.width,
          lessThan(ganze.rect.width * 0.6),
          reason: '$wo: Die halbe Münze (${halbe.rect.width} dp) ist deutlich '
              'schmaler als das 1-€-Stück (${ganze.rect.width} dp) – „weniger '
              'Münze“ ohne Lesen, nicht nur eine andere Münzfarbe.',
        );
        expect(
          halbe.rect.width,
          greaterThan(ganze.rect.width * 0.35),
          reason: '$wo: Die halbe Münze ist etwa die Hälfte (${halbe.rect.width} '
              'dp von ${ganze.rect.width} dp) – kein schmaler Splitter.',
        );
        final bildHalbe = tester.getSize(
          find.descendant(of: halbe.finder, matching: find.byType(Image)),
        );
        expect(
          bildHalbe.width,
          greaterThan(halbe.rect.width * 1.8),
          reason: '$wo: Das Bild der halben Münze (${bildHalbe.width} dp) ist das '
              'ganze Münzen-Bild in voller Größe und wird beschnitten – nicht '
              'eine verkleinerte ganze Münze (${halbe.rect.width} dp breit).',
        );
        expect(
          liegtIn(halbe.rect, tester.getRect(stueckpreisKarte(preise.guenstig))),
          isTrue,
          reason: '$wo: Die halbe Münze liegt vollständig in ihrer Karte.',
        );
        expect(
          liegtIn(ganze.rect, tester.getRect(stueckpreisKarte(preise.teuer))),
          isTrue,
          reason: '$wo: Das 1-€-Stück liegt vollständig in seiner Karte.',
        );
        if (!mitZiffer) {
          expect(
            tester.getRect(
              find.descendant(
                of: stueckpreisKarte(preise.guenstig),
                matching: find.byType(MuenzReihe),
              ),
            ).width,
            lessThan(
              tester.getRect(
                find.descendant(
                  of: stueckpreisKarte(preise.teuer),
                  matching: find.byType(MuenzReihe),
                ),
              ).width,
            ),
            reason: '$wo: Die Stückpreis-Reihe der günstigen Packung ist schmaler '
                'als die der teuren – das Kind sieht „weniger“ auf einen Blick.',
          );
        }
        expect(
          zifferIn(tester, stueckpreisKarte(preise.guenstig)),
          mitZiffer ? '0,50 €' : null,
          reason: '$wo: ${mitZiffer ? 'Ab Stufe 3 steht die Ziffer „0,50 €“ neben der halben Münze.' : 'Bis Stufe 2 steht keine Ziffer – nur die halbe Münze.'}',
        );
        expect(
          zifferIn(tester, stueckpreisKarte(preise.teuer)),
          mitZiffer ? '1 €' : null,
          reason: '$wo: ${mitZiffer ? 'Die Ziffer der teuren Packung lautet „1 €“.' : 'Auch an der teuren Packung steht keine Ziffer.'}',
        );
        pruefeVergleich(
          tester,
          werte,
          wareImFach(tester, 0),
          wo: wo,
        );
        pruefeOhneLesen(tester, wo, stufe3: mitZiffer);
        pruefeLayout(tester, wo);

        // „Los!“ → Fehlversuch: Kosmos Satz passt jetzt zum Bild (mehr Münzen
        // gegen die halbe Münze).
        await tippen(tester, los);
        final zuvor = sprache.aufrufe.length;
        await tippen(tester, packungZiel(preise.teuer));
        expect(
          wackelt(tester, preise.teuer),
          isTrue,
          reason: '$wo, Fehlversuch: Die teure Packung wackelt.',
        );
        for (final p in packungen) {
          expect(
            stueckpreisHervorgehoben(tester, p),
            isTrue,
            reason: '$wo, Fehlversuch: Der Stückpreis der $p Packung ist hervorgehoben.',
          );
        }
        expect(
          sprache.aufrufe.length,
          zuvor + 1,
          reason: '$wo, Fehlversuch: Kosmo sagt einen Satz.',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.packungFalsch,
          reason: '$wo, Fehlversuch: „Hier sind es mehr Münzen. Such die mit '
              'weniger!“ – die hervorgehobenen Reihen zeigen die ganze Münze '
              'gegen die halbe.',
        );
        pruefeBlase(tester, '$wo, Fehlversuch');
        final halbeNachFehler = einzigesStueck(
          tester,
          stueckpreisKarte(preise.guenstig),
        );
        expect(
          halbeNachFehler.stueck.halb,
          isTrue,
          reason: '$wo, Fehlversuch: Die halbe Münze bleibt die halbe Münze.',
        );
        expect(
          halbeNachFehler.rect.width,
          lessThan(
            einzigesStueck(tester, stueckpreisKarte(preise.teuer)).rect.width *
                0.6,
          ),
          reason: '$wo, Fehlversuch: Noch immer „weniger Münze“ gegen „ganze Münze“.',
        );
        pruefeLayout(tester, '$wo, Fehlversuch');

        // Richtige Wahl: die günstige Packung mit der halben Münze → Stern.
        await tippen(tester, packungZiel(preise.guenstig));
        expect(
          sternAufPackung(tester, preise.guenstig),
          isTrue,
          reason: '$wo, richtig: Der Stern steht auf der günstigen Packung.',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.packungRichtig,
          reason: '$wo, richtig: Kosmo lobt.',
        );
        pruefeBlase(tester, '$wo, richtig');
        pruefeLayout(tester, '$wo, richtig');
        waechter.pruefen();
      },
    );
  }
}
