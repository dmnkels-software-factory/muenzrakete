import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/ort_fortschritt.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/ui/screens/places/brauchwas/einkaufswagen_screen.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';
import 'package:muenzrakete/ui/widgets/wackler.dart';

import '../helfer/pruefgroessen.dart';
import 'helpers/ui_checks.dart';

/// Einkaufswagen auf dem Brauchwas (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP5 – Akzeptanzkriterien 1 bis 3; der UI-Test des Screens):
/// Das Kind kauft mit begrenztem Geld erst das Nötige ein und plant um, wenn
/// das Geld nicht reicht – ohne Lesen; Budget und Artikelanzahl richten sich
/// nach der Altersstufe (Tabelle 1, Spalten 1–3); die Touch-Ziele sind
/// ≥ 48 dp und nichts überlappt.
///
/// Nachbericht des Tests zu PR #39: Mit 9 Jahren (8 € Budget) lief die
/// Budget-Münz-Reihe (acht 1-€-Stücke à 32 dp plus Abstände = 284 dp) um
/// 22 dp über ihre Karte hinaus (262 dp hinter dem Geldsack). Jetzt
/// verkleinert sie sich proportional wie die `MuenzReihe` der Summen-Karte;
/// diese Tests lesen in jeder Phase jede Münze der Geld-Zeile aus und
/// verlangen, dass sie vollständig in ihrer Karte liegt – und mit 9 Jahren,
/// dass die acht Stücke groß bleiben (≥ 28 dp).
///
/// Gespielt wie ein Kind auf beiden Tablet-Größen (1280×800 und 1920×1200):
/// Wunschmond geschafft → Brauchwas → Einkaufswagen öffnen → Intro mit Zettel,
/// Regal, Wagen, „Los!“ → Kasse zu früh (die fehlenden Zettel-Bilder hüpfen:
/// Kosmo zeigt auf die Lücke) → ein Wunsch in den Wagen → die Zettel-Waren –
/// mit der letzten ist der Wagen zu teuer (Summen-Karte rot und hüpfend, rote
/// Münzen daneben) → Wunsch zurück (Umplanen: die Summe hört auf zu hüpfen) →
/// „Zur Kasse!“ → Belohnung mit Sternen → „Weiter“ zum Brauchwas mit Häkchen;
/// dazu mit 10 Jahren die Ziffern ab Stufe 3 und „Nochmal“ (AP5, Teil 2: das
/// Hüpfen als Rückmeldung ohne Lesen – Entwurf „Fehler: Wackler“, Konzept
/// „zu Teures hüpft“).
void main() {
  final los = find.byKey(const Key('einkaufswagen_los'));
  final kasse = find.byKey(const Key('einkaufswagen_kasse'));
  final belohnung = find.byKey(const Key('belohnung'));
  final zurueck = find.byKey(const Key('spiel_zurueck_button'));
  final budgetReihe = find.byKey(const Key('einkaufswagen_budget_muenzen'));
  final summeReihe = find.byKey(const Key('einkaufswagen_summe_muenzen'));
  final summeKarte = find.byKey(const Key('einkaufswagen_summe'));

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
    await tester.tap(find.byKey(const Key('planet_brauchwas')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    return sprache;
  }

  /// Öffnet den Einkaufswagen wie ein Kind: die Kachel (ohne Schloss) tippen.
  Future<FakeSpeechService> einkaufswagenOeffnen(
    WidgetTester tester, {
    int alter = 7,
  }) async {
    final sprache = await brauchwasOeffnen(tester, alter: alter);
    final kachel = find.byKey(const Key('ort_karte_einkaufswagen'));
    expect(kachel, findsOneWidget, reason: 'Der Brauchwas zeigt die Kachel des Einkaufswagens.');
    expect(
      find.descendant(of: kachel, matching: find.byKey(const Key('ort_schloss'))),
      findsNothing,
      reason: 'Die Kachel des Einkaufswagens trägt kein Schloss – das Spiel ist offen.',
    );
    await tester.tap(kachel);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ort_screen_einkaufswagen')),
      findsOneWidget,
      reason: 'Die Kachel öffnet den Einkaufswagen.',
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

  /// Kosmo hat genau einen neuen Satz gesagt: [satz] ist an die
  /// Sprachausgabe gegangen und steht vollständig in der Blase.
  void pruefeKosmo(
    WidgetTester tester,
    FakeSpeechService sprache,
    int zuvorDavor,
    String satz,
    String wo,
  ) {
    expect(sprache.aufrufe.length, zuvorDavor + 1, reason: '$wo: Kosmo sagt einen Satz.');
    expect(sprache.aufrufe.last, satz, reason: '$wo: Kosmo sagt: „$satz“');
    expect(find.text(satz), findsOneWidget, reason: '$wo: Derselbe Satz steht in der Blase.');
    pruefeBlase(tester, wo);
  }

  /// Die IDs der Widgets mit dem Schlüssel-Präfix [praefix], die gerade
  /// stehen – von links nach rechts, oben nach unten.
  List<String> idsMitPraefix(WidgetTester tester, String praefix) {
    final elemente = find
        .byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              (w.key as ValueKey<String>).value.startsWith(praefix),
        )
        .evaluate()
        .toList();
    String idVon(Element e) =>
        ((e.widget.key as ValueKey<String>).value).substring(praefix.length);
    Rect rectVon(Element e) =>
        tester.getRect(find.byElementPredicate((x) => identical(x, e)));
    elemente.sort((a, b) {
      final ra = rectVon(a);
      final rb = rectVon(b);
      final zeile = ra.top.round().compareTo(rb.top.round());
      return zeile != 0 ? zeile : ra.left.compareTo(rb.left);
    });
    return [for (final e in elemente) idVon(e)];
  }

  /// Die Regal-Waren (Tippflächen `einkaufswagen_ware_<id>`) in Regal-Reihenfolge.
  List<String> warenImRegal(WidgetTester tester) =>
      idsMitPraefix(tester, 'einkaufswagen_ware_');

  /// Die Zettel-Waren (`einkaufswagen_zettel_<id>`, ohne die Haken darauf).
  List<String> zettelIds(WidgetTester tester) => idsMitPraefix(tester, 'einkaufswagen_zettel_')
      .where((id) => !id.startsWith('haken_'))
      .toList();

  /// Die Waren im Wagen (Tippflächen `einkaufswagen_korb_<id>`, ohne die Bilder).
  List<String> warenImWagen(WidgetTester tester) => idsMitPraefix(tester, 'einkaufswagen_korb_')
      .where((id) => !id.startsWith('bild_'))
      .toList();

  /// Die Münzen in [bereich] in Reihenfolge (`muenz_0`, `muenz_1`, …), in Cent.
  List<int> muenzStuecke(WidgetTester tester, Finder bereich) {
    final stuecke = <int>[];
    for (var i = 0; ; i++) {
      final muenze = find.descendant(of: bereich, matching: find.byKey(Key('muenz_$i')));
      if (muenze.evaluate().isEmpty) break;
      stuecke.add(tester.widget<GeldStueckWidget>(muenze).cent);
    }
    return stuecke;
  }

  /// Liegt [e] (eine Münze der Budget-Reihe) unter einem roten Stück? Der
  /// Aufstieg endet an der Budget-Reihe.
  bool istRot(Element e) {
    final grenze = budgetReihe.evaluate().first;
    var rot = false;
    e.visitAncestorElements((a) {
      if (identical(a, grenze)) return false;
      final schluessel = a.widget.key;
      if (schluessel is ValueKey<String> &&
          schluessel.value.startsWith('einkaufswagen_zu_teuer_')) {
        rot = true;
        return false;
      }
      return true;
    });
    return rot;
  }

  /// Liegt [e] unter einem gedämpften Stück (Opacity < 1)?
  bool istGedaempft(Element e) {
    var opazitaet = 1.0;
    e.visitAncestorElements((a) {
      if (a.widget is Opacity) {
        opazitaet = (a.widget as Opacity).opacity;
        return false;
      }
      return true;
    });
    return opazitaet < 1;
  }

  /// Die Münzen der Budget-Reihe (Elemente), die keine roten Stücke sind
  /// (`einkaufswagen_zu_teuer_`).
  List<Element> budgetMuenzen(WidgetTester tester) => find
      .descendant(of: budgetReihe, matching: find.byType(GeldStueckWidget))
      .evaluate()
      .where((e) => !istRot(e))
      .toList();

  /// Die Stücke des Budgets in Cent (ohne die roten Stücke).
  List<int> budgetStuecke(WidgetTester tester) => [
        for (final e in budgetMuenzen(tester)) (e.widget as GeldStueckWidget).cent,
      ];

  /// Zahl der roten Münzen neben dem Budget.
  int roteMuenzen(WidgetTester tester) {
    var n = 0;
    while (find.byKey(Key('einkaufswagen_zu_teuer_$n')).evaluate().isNotEmpty) {
      n++;
    }
    return n;
  }

  /// Zahl der gedämpften Münzen unter dem Geldsack.
  int gedaempfteMuenzen(WidgetTester tester) =>
      budgetMuenzen(tester).where(istGedaempft).length;

  /// Der Preis der Regal-Ware [id] als Summe der Münzen auf ihrer Kachel.
  int preisCent(WidgetTester tester, String id) => muenzStuecke(
        tester,
        find.byKey(Key('einkaufswagen_preis_$id')),
      ).fold(0, (a, b) => a + b);

  /// Die Summe im Wagen in Cent (Summe der Münzen der Summen-Karte).
  int summeCent(WidgetTester tester) =>
      muenzStuecke(tester, summeReihe).fold(0, (a, b) => a + b);

  /// Die Summen-Karte ist rot umrandet (der Wagen kostet mehr als das Budget).
  bool summeRot(WidgetTester tester) {
    final karte = tester.widget<DecoratedBox>(find.byKey(const Key('einkaufswagen_summe')));
    final rand = (karte.decoration as BoxDecoration).border as Border;
    return rand.top.color == AppColors.fehler;
  }

  /// Hüpft [ziel] (steht ein [Wackler] mit einer Nummer > 0 darüber)? Ohne
  /// Hüpfen gibt es keinen Wackler im Baum (Nummer 0 → das Kind selbst).
  bool huepft(WidgetTester tester, Finder ziel) {
    final wackler = find.ancestor(of: ziel, matching: find.byType(Wackler));
    if (wackler.evaluate().isEmpty) return false;
    return tester.widget<Wackler>(wackler.first).nr > 0;
  }

  /// Der Zettel-Platz der Ware [id].
  Finder zettelPlatz(String id) => find.byKey(Key('einkaufswagen_zettel_$id'));

  /// Hüpfen aller Zettel-Bilder in [ids], in Reihenfolge.
  List<bool> zettelHuepft(WidgetTester tester, Iterable<String> ids) =>
      [for (final id in ids) huepft(tester, zettelPlatz(id))];

  /// Zahl der Sterne im Fortschritts-Chip (einer je Zettel-Artikel).
  int chipSterne(WidgetTester tester) {
    var n = 0;
    while (find.byKey(Key('einkaufswagen_fortschritt_$n')).evaluate().isNotEmpty) {
      n++;
    }
    return n;
  }

  /// Zahl der vollen Sterne im Fortschritts-Chip.
  int chipVoll(WidgetTester tester) {
    var voll = 0;
    for (var i = 0; i < chipSterne(tester); i++) {
      if (tester.widget<SymbolBild>(find.byKey(Key('einkaufswagen_fortschritt_$i'))).symbol ==
          Symbol.stern) {
        voll++;
      }
    }
    return voll;
  }

  /// Zahl der leeren Plätze im Wagen (gedämpfte Fragezeichen).
  int wagenPlaetzeLeer(WidgetTester tester) => find
      .descendant(
        of: find.byKey(const Key('einkaufswagen_korb')),
        matching: find.byWidgetPredicate((w) => w is SymbolBild && w.symbol == Symbol.frage),
      )
      .evaluate()
      .length;

  /// Die Ziffer in [bereich] (`null`, wenn dort keine steht).
  String? zifferIn(WidgetTester tester, Finder bereich) {
    final texte = find.descendant(of: bereich, matching: find.byType(Text)).evaluate();
    return texte.isEmpty ? null : (texte.first.widget as Text).data;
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

  /// Jede Münze der Geld-Zeile (Budget und Wagen-Summe) liegt vollständig in
  /// ihrer Karte – die Reihe ragt nicht über den Rand hinaus (PR #39: acht
  /// 1-€-Stücke bei 9 Jahren liefen 22 dp über die Karte).
  void pruefeMuenzenInKarte(WidgetTester tester, String wo) {
    for (final karte in const ['einkaufswagen_budget', 'einkaufswagen_summe']) {
      final karteRect = tester.getRect(find.byKey(Key(karte)));
      final muenzen = find
          .descendant(
            of: find.byKey(Key('${karte}_muenzen')),
            matching: find.byType(GeldStueckWidget),
          )
          .evaluate()
          .toList();
      for (final e in muenzen) {
        final rect = tester.getRect(find.byElementPredicate((x) => identical(x, e)));
        expect(
          karteRect.contains(rect.topLeft) && karteRect.contains(rect.bottomRight),
          isTrue,
          reason: '$wo: Jede Münze der Karte „$karte“ liegt vollständig in der Karte – '
              'die Reihe ragt nicht über den Rand hinaus ($rect in $karteRect; '
              '${muenzen.length} Stücke).',
        );
      }
    }
  }

  /// Prüft, dass das Spiel ohne Lesen spielbar ist: keine Tastatur, jeder
  /// Knopf trägt ein Bild, jede Regal-Ware ihr Bild.
  void pruefeOhneLesen(WidgetTester tester, String wo) {
    expect(find.byType(TextField), findsNothing, reason: '$wo: Kein Textfeld – das Kind tippt nur.');
    expect(tester.testTextInput.hasAnyClients, isFalse, reason: '$wo: Keine Tastatur.');
    for (final schluessel in const [
      'einkaufswagen_los',
      'einkaufswagen_kasse',
      'spiel_zurueck_button',
      'belohnung_nochmal_button',
      'belohnung_weiter_button',
    ]) {
      final knopf = find.byKey(Key(schluessel));
      if (knopf.evaluate().isEmpty) continue;
      expect(
        find.descendant(
          of: knopf,
          matching: find.byWidgetPredicate((w) => w is Image || w is SymbolBild),
        ),
        findsWidgets,
        reason: '$wo: Der Knopf „$schluessel“ trägt ein Bild – ohne Lesen erkennbar.',
      );
    }
    for (final id in warenImRegal(tester)) {
      expect(
        find.byKey(Key('einkaufswagen_bild_$id')),
        findsOneWidget,
        reason: '$wo: Die Ware „$id“ trägt ihr Bild.',
      );
    }
  }

  /// Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt: die Knöpfe der Phase,
  /// die Regal-Waren und die Waren im Wagen; dazu die Münzen in ihren Karten.
  void pruefeLayout(WidgetTester tester, String wo) {
    final interaktiv = <String, Finder>{
      if (los.evaluate().isNotEmpty) 'Los': los,
      if (kasse.evaluate().isNotEmpty) 'Kasse': kasse,
      'Zurück': zurueck,
      for (final id in warenImRegal(tester)) 'Ware $id': find.byKey(Key('einkaufswagen_ware_$id')),
      for (final id in warenImWagen(tester)) 'Im Wagen $id': find.byKey(Key('einkaufswagen_korb_$id')),
    };
    for (final eintrag in interaktiv.entries) {
      pruefeZiel(tester, eintrag.value, '$wo, ${eintrag.key}');
    }
    pruefeKeineUeberlappung(tester, interaktiv: interaktiv);
    pruefeMuenzenInKarte(tester, wo);
  }

  /// Touch-Ziele der Belohnung („Nochmal“, „Weiter“) ≥ 48 dp, nichts überlappt.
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

  /// Legt die Regal-Ware [id] in den Wagen und prüft: Sie liegt drin, ihr
  /// Regal-Platz ist frei, die Summe steigt um [preis], der Fortschritts-Chip
  /// zählt sie, wenn sie auf dem Zettel steht ([aufZettel]), Kosmo sagt [satz]
  /// – und das Layout stimmt danach.
  Future<void> wareLegen(
    WidgetTester tester,
    FakeSpeechService sprache,
    String id, {
    required int preis,
    required bool aufZettel,
    required String satz,
    required int summeDavor,
    required int vollDavor,
    required String wo,
  }) async {
    final zuvor = sprache.aufrufe.length;
    final kachel = find.byKey(Key('einkaufswagen_ware_$id'));
    expect(kachel.hitTestable(), findsOneWidget, reason: '$wo: „$id“ ist treffbar.');
    await tippen(tester, kachel);
    expect(
      find.byKey(Key('einkaufswagen_korb_$id')),
      findsOneWidget,
      reason: '$wo: „$id“ liegt im Wagen.',
    );
    expect(
      find.byKey(Key('einkaufswagen_ware_$id')),
      findsNothing,
      reason: '$wo: „$id“ liegt nicht mehr im Regal.',
    );
    expect(
      find.byKey(Key('einkaufswagen_platz_$id')),
      findsOneWidget,
      reason: '$wo: Der Regal-Platz von „$id“ ist frei (Fragezeichen).',
    );
    expect(
      summeCent(tester),
      summeDavor + preis,
      reason: '$wo: Die Wagen-Summe steigt um den Preis von „$id“ auf ${(summeDavor + preis) ~/ 100} €.',
    );
    expect(
      find.byKey(Key('einkaufswagen_zettel_haken_$id')).evaluate().isNotEmpty,
      aufZettel,
      reason: '$wo: ${aufZettel ? 'Der Zettel trägt bei „$id“ den Haken.' : 'Kein Haken – „$id“ steht nicht auf dem Zettel.'}',
    );
    expect(
      chipVoll(tester),
      vollDavor + (aufZettel ? 1 : 0),
      reason: '$wo: Der Fortschritts-Chip zählt ${aufZettel ? 'hoch' : 'nicht'}.',
    );
    pruefeKosmo(tester, sprache, zuvor, satz, wo);
    pruefeLayout(tester, '$wo (nach „$id“)');
  }

  for (final (name: groessenName, groesse: groesse) in zielAufloesungen) {
    final wo = 'Einkaufswagen auf $groessenName';
    testWidgets(
      'Einkaufswagen auf $groessenName: Mit 7 Jahren zeigt das Intro drei Zettel-Bilder, vier Regal-Waren mit Münz-Preisen, einen leeren Wagen mit vier Plätzen, fünf goldene Münzen unter dem Geldsack, drei leere Sterne im Chip und „Los!“; Kosmo sagt die Regel; im Intro bleibt eine Ware liegen; nach „Los!“ die Kasse zu früh (Kosmo zeigt auf den Zettel: die fehlenden Zettel-Bilder hüpfen), ein Wunsch in den Wagen (Kosmo erklärt, der Chip zählt nicht, eine Münze gedämpft), die drei Zettel-Waren – jede hört auf zu hüpfen, mit der letzten ist der Wagen zu teuer (Summen-Karte rot und hüpfend, rote Münzen neben dem Budget), die Kasse wackelt (Kosmo: das Geld reicht nicht), der Wunsch zurück (das Umplanen: nichts rot, kein Hüpfen mehr, Kosmo: wieder im Regal), „Zur Kasse!“ → Belohnung mit einem Stern, „Weiter“ → Brauchwas mit Häkchen auf der Einkaufswagen-Kachel; in jeder Phase liegen alle Münzen in ihren Karten, sind alle Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt, keine Tastatur (AK1, AK3)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, groesse);
        final sprache = await einkaufswagenOeffnen(tester);
        final stand = ZustandScope.of(
          tester.element(find.byKey(const Key('ort_screen_einkaufswagen'))),
        );
        final sterneDavor = stand.sterne;
        final geldDavor = stand.taschengeldCent;

        // Intro: Zettel, Regal, Wagen, Geld, „Los!“, Kosmo sagt die Regel.
        pruefeZiel(tester, los, '$wo, Intro');
        pruefeZiel(tester, zurueck, '$wo, Intro');
        expect(kasse, findsNothing, reason: '$wo, Intro: Vor „Los!“ gibt es keine Kasse.');
        final regal = warenImRegal(tester);
        final zettel = zettelIds(tester);
        final preise = {for (final id in regal) id: preisCent(tester, id)};
        expect(regal, hasLength(4), reason: '$wo, Intro: Vier Waren im Regal (Stufe 1).');
        expect(zettel, hasLength(3), reason: '$wo, Intro: Drei Bilder auf dem Zettel (Stufe 1).');
        expect(zettel.every(regal.contains), isTrue, reason: '$wo, Intro: Jede Zettel-Ware liegt im Regal.');
        for (final id in regal) {
          expect(preise[id], greaterThanOrEqualTo(100), reason: '$wo, Intro: „$id“ kostet mindestens 1 €.');
          expect(preise[id], lessThanOrEqualTo(500), reason: '$wo, Intro: „$id“ kostet höchstens das Budget.');
        }
        final wuensche = regal.where((id) => !zettel.contains(id)).toList();
        expect(wuensche, hasLength(1), reason: '$wo, Intro: Ein Wunsch im Regal.');
        final wunsch = wuensche.single;
        final zettelSumme = zettel.fold(0, (s, id) => s + preise[id]!);
        expect(zettelSumme, lessThanOrEqualTo(500), reason: '$wo, Intro: Der Zettel passt ins Budget.');
        expect(
          zettelSumme + preise[wunsch]!,
          greaterThan(500),
          reason: '$wo, Intro: Mit dem Wunsch zusammen reicht das Budget nicht.',
        );
        expect(warenImWagen(tester), isEmpty, reason: '$wo, Intro: Der Wagen ist leer.');
        expect(wagenPlaetzeLeer(tester), 4, reason: '$wo, Intro: Vier leere Plätze im Wagen.');
        expect(
          budgetStuecke(tester),
          List.filled(5, 100),
          reason: '$wo, Intro: Fünf goldene 1-€-Stücke unter dem Geldsack – 5 € Budget.',
        );
        expect(gedaempfteMuenzen(tester), 0, reason: '$wo, Intro: Nichts gedämpft.');
        expect(roteMuenzen(tester), 0, reason: '$wo, Intro: Keine rote Münze.');
        expect(zifferIn(tester, budgetReihe), isNull, reason: '$wo, Intro: Bis Stufe 2 keine Ziffer am Budget.');
        expect(muenzStuecke(tester, summeReihe), isEmpty, reason: '$wo, Intro: Die Wagen-Summe ist leer.');
        expect(summeRot(tester), isFalse, reason: '$wo, Intro: Die Summen-Karte ist nicht rot.');
        expect(huepft(tester, summeKarte), isFalse, reason: '$wo, Intro: Die Summen-Karte hüpft nicht.');
        expect(
          zettelHuepft(tester, zettel),
          [false, false, false],
          reason: '$wo, Intro: Kein Zettel-Bild hüpft.',
        );
        expect(chipSterne(tester), 3, reason: '$wo, Intro: Der Chip zeigt drei Sterne.');
        expect(chipVoll(tester), 0, reason: '$wo, Intro: Alle Sterne leer.');
        expect(
          sprache.aufrufe.last,
          KosmoTexte.einkaufswagenAnleitung,
          reason: '$wo, Intro: Kosmo sagt die Regel.',
        );
        pruefeBlase(tester, '$wo, Intro');
        pruefeOhneLesen(tester, '$wo, Intro');
        pruefeLayout(tester, '$wo, Intro');

        // Im Intro lässt sich noch nichts in den Wagen legen.
        var zuvor = sprache.aufrufe.length;
        await tippen(tester, find.byKey(Key('einkaufswagen_ware_${zettel.first}')));
        expect(warenImWagen(tester), isEmpty, reason: '$wo, Intro: Vor „Los!“ wandert nichts in den Wagen.');
        expect(sprache.aufrufe.length, zuvor, reason: '$wo, Intro: Kosmo sagt vor „Los!“ nichts Neues.');

        // „Los!“: Kasse da, Kosmo schweigt.
        await tippen(tester, los);
        expect(los, findsNothing, reason: '$wo, Spielen: „Los!“ ist weg.');
        expect(kasse, findsOneWidget, reason: '$wo, Spielen: „Zur Kasse!“ ist da.');
        expect(sprache.aufrufe.length, zuvor, reason: '$wo, Spielen: Kosmo hat beim Start keinen neuen Satz gesagt.');
        pruefeLayout(tester, '$wo, Spielen');

        // Die Kasse zu früh: Kosmo zeigt auf den Zettel (die fehlenden Bilder
        // hüpfen), keine Belohnung.
        zuvor = sprache.aufrufe.length;
        await tippen(tester, kasse);
        expect(belohnung, findsNothing, reason: '$wo, Kasse zu früh: Keine Belohnung.');
        pruefeKosmo(tester, sprache, zuvor, KosmoTexte.einkaufswagenFehltNoch, '$wo, Kasse zu früh');
        expect(
          zettelHuepft(tester, zettel),
          [true, true, true],
          reason: '$wo, Kasse zu früh: Alle drei Zettel-Bilder hüpfen – Kosmo zeigt auf die Lücke.',
        );
        expect(
          huepft(tester, summeKarte),
          isFalse,
          reason: '$wo, Kasse zu früh: Die Summen-Karte hüpft nicht – der Wagen ist leer, nicht zu teuer.',
        );
        pruefeLayout(tester, '$wo, Kasse zu früh');

        // Ein Wunsch in den Wagen: Kosmo erklärt, der Chip zählt nicht, eine
        // Münze gedämpft.
        await wareLegen(
          tester,
          sprache,
          wunsch,
          preis: preise[wunsch]!,
          aufZettel: false,
          satz: KosmoTexte.einkaufswagenWunsch,
          summeDavor: 0,
          vollDavor: 0,
          wo: '$wo, Wunsch',
        );
        expect(
          gedaempfteMuenzen(tester),
          preise[wunsch]! ~/ 100,
          reason: '$wo, Wunsch: ${preise[wunsch]! ~/ 100} Münze(n) gedämpft – so viel ist im Wagen.',
        );
        expect(
          budgetStuecke(tester),
          List.filled(5, 100),
          reason: '$wo, Wunsch: Das Budget zeigt weiter fünf Stücke.',
        );
        expect(summeRot(tester), isFalse, reason: '$wo, Wunsch: Der Wunsch allein passt noch ins Budget.');
        expect(
          huepft(tester, summeKarte),
          isFalse,
          reason: '$wo, Wunsch: Die Summen-Karte hüpft nicht – das Geld reicht noch.',
        );
        expect(
          zettelHuepft(tester, zettel),
          [true, true, true],
          reason: '$wo, Wunsch: Die drei Zettel-Bilder hüpfen weiter – sie fehlen noch.',
        );

        // Die drei Zettel-Waren: mit der letzten ist der Wagen zu teuer (die
        // Summen-Karte hüpft); jede gelegte Ware hört auf zu hüpfen.
        var summe = preise[wunsch]!;
        var voll = 0;
        var zuTeuerAb = -1;
        for (final (i, id) in zettel.indexed) {
          final ueber = summe + preise[id]! > 500;
          await wareLegen(
            tester,
            sprache,
            id,
            preis: preise[id]!,
            aufZettel: true,
            satz: ueber ? KosmoTexte.einkaufswagenZuTeuer : KosmoTexte.einkaufswagenRein,
            summeDavor: summe,
            vollDavor: voll,
            wo: '$wo, Zettel-Ware ${i + 1}',
          );
          summe += preise[id]!;
          voll++;
          if (ueber && zuTeuerAb < 0) zuTeuerAb = i;
          expect(
            huepft(tester, zettelPlatz(id)),
            isFalse,
            reason: '$wo, Zettel-Ware ${i + 1}: Ihr Bild hüpft nicht mehr – sie liegt im Wagen.',
          );
          expect(
            zettelHuepft(tester, zettel.skip(i + 1)),
            everyElement(isTrue),
            reason: '$wo, Zettel-Ware ${i + 1}: Die noch fehlenden Zettel-Bilder hüpfen weiter.',
          );
          expect(
            huepft(tester, summeKarte),
            ueber,
            reason: '$wo, Zettel-Ware ${i + 1}: Die Summen-Karte hüpft ${ueber ? '– der Wagen ist zu teuer' : 'nicht – das Geld reicht noch'}.',
          );
        }
        expect(
          zuTeuerAb,
          greaterThanOrEqualTo(0),
          reason: '$wo: Spätestens mit der letzten Zettel-Ware reicht das Geld nicht.',
        );
        expect(warenImWagen(tester), [wunsch, ...zettel], reason: '$wo: Der Wunsch und die drei Zettel-Waren liegen im Wagen.');
        expect(summeRot(tester), isTrue, reason: '$wo, Zu teuer: Die Summen-Karte ist rot umrandet.');
        expect(
          huepft(tester, summeKarte),
          isTrue,
          reason: '$wo, Zu teuer: Die Summen-Karte hüpft – zu Teures hüpft (mit Hinweis-Ton).',
        );
        expect(
          zettelHuepft(tester, zettel),
          [false, false, false],
          reason: '$wo, Zu teuer: Kein Zettel-Bild hüpft – alle drei liegen im Wagen.',
        );
        expect(
          roteMuenzen(tester),
          (summe - 500) ~/ 100,
          reason: '$wo, Zu teuer: ${(summe - 500) ~/ 100} rote Münze(n) – so viel zu viel.',
        );
        expect(
          gedaempfteMuenzen(tester),
          5,
          reason: '$wo, Zu teuer: Alle fünf Budget-Münzen gedämpft – das ganze Geld ist im Wagen.',
        );
        expect(
          budgetStuecke(tester),
          List.filled(5, 100),
          reason: '$wo, Zu teuer: Das Budget zeigt weiter seine fünf Stücke, die roten daneben.',
        );
        pruefeOhneLesen(tester, '$wo, Zu teuer');
        pruefeLayout(tester, '$wo, Zu teuer');

        // Die Kasse mit dem zu teuren Wagen: Kosmo sagt, dass das Geld nicht reicht.
        zuvor = sprache.aufrufe.length;
        await tippen(tester, kasse);
        expect(belohnung, findsNothing, reason: '$wo, Kasse zu teuer: Keine Belohnung.');
        pruefeKosmo(tester, sprache, zuvor, KosmoTexte.einkaufswagenZuTeuer, '$wo, Kasse zu teuer');

        // Das Umplanen: den Wunsch im Wagen antippen.
        zuvor = sprache.aufrufe.length;
        await tippen(tester, find.byKey(Key('einkaufswagen_korb_$wunsch')));
        expect(
          find.byKey(Key('einkaufswagen_ware_$wunsch')),
          findsOneWidget,
          reason: '$wo, Umgeplant: Der Wunsch liegt wieder im Regal.',
        );
        expect(warenImWagen(tester), zettel, reason: '$wo, Umgeplant: Nur die Zettel-Waren liegen im Wagen.');
        expect(summeCent(tester), zettelSumme, reason: '$wo, Umgeplant: Die Summe ist der Zettel.');
        expect(summeRot(tester), isFalse, reason: '$wo, Umgeplant: Die Summen-Karte ist nicht mehr rot.');
        expect(
          huepft(tester, summeKarte),
          isFalse,
          reason: '$wo, Umgeplant: Die Summen-Karte hört auf zu hüpfen – das Geld reicht wieder.',
        );
        expect(roteMuenzen(tester), 0, reason: '$wo, Umgeplant: Keine rote Münze mehr.');
        expect(
          gedaempfteMuenzen(tester),
          zettelSumme ~/ 100,
          reason: '$wo, Umgeplant: ${zettelSumme ~/ 100} Münze(n) gedämpft – so viel kostet der Zettel.',
        );
        expect(chipVoll(tester), 3, reason: '$wo, Umgeplant: Der Chip ist weiter voll.');
        pruefeKosmo(tester, sprache, zuvor, KosmoTexte.einkaufswagenZurueck, '$wo, Umgeplant');
        pruefeOhneLesen(tester, '$wo, Umgeplant');
        pruefeLayout(tester, '$wo, Umgeplant');

        // „Zur Kasse!“: Belohnung mit einem Stern (drei Fehlversuche).
        zuvor = sprache.aufrufe.length;
        await tippen(tester, kasse);
        expect(belohnung, findsOneWidget, reason: '$wo, Kasse: Die Belohnung steht.');
        expect(find.text('Einkauf geschafft!'), findsOneWidget, reason: '$wo, Kasse: „Einkauf geschafft!“.');
        expect(belohnungsSterne(tester), 1, reason: '$wo, Kasse: Drei Fehlversuche → ein Stern.');
        expect(kasse, findsNothing, reason: '$wo, Kasse: Der Kassen-Knopf ist weg.');
        expect(huepft(tester, summeKarte), isFalse, reason: '$wo, Kasse: Die Summen-Karte hüpft nicht – der Einkauf hat geklappt.');
        pruefeKosmo(tester, sprache, zuvor, KosmoTexte.einkaufswagenFertig, '$wo, Kasse');
        final fortschritt = stand.ortFortschritt(WeltId.brauchwas, EinkaufswagenOrt.idWert);
        expect(fortschritt.geschafft, isTrue, reason: '$wo, Kasse: Der Ort ist im Spielstand geschafft.');
        expect(fortschritt.sterne, 1, reason: '$wo, Kasse: Ein Stern im Spielstand.');
        expect(stand.sterne, sterneDavor + 1, reason: '$wo, Kasse: Sterne im Spielstand.');
        expect(
          stand.taschengeldCent,
          geldDavor + EinkaufswagenScreen.belohnungCent,
          reason: '$wo, Kasse: Taschengeld im Spielstand.',
        );
        pruefeBelohnungLayout(tester, '$wo, Belohnung');
        pruefeBlase(tester, '$wo, Belohnung');
        pruefeOhneLesen(tester, '$wo, Belohnung');

        // „Weiter“ → Brauchwas mit Häkchen auf der Einkaufswagen-Kachel.
        await tippen(tester, find.byKey(const Key('belohnung_weiter_button')));
        expect(
          find.byKey(const Key('ort_screen_einkaufswagen')),
          findsNothing,
          reason: '$wo, Weiter: Das Spiel ist zu.',
        );
        expect(find.text('Brauchwas'), findsOneWidget, reason: '$wo, Weiter: Das Kind steht auf dem Brauchwas.');
        expect(
          find.descendant(
            of: find.byKey(const Key('ort_karte_einkaufswagen')),
            matching: find.byKey(const Key('ort_haken')),
          ),
          findsOneWidget,
          reason: '$wo, Weiter: Die Einkaufswagen-Kachel trägt ihr Häkchen.',
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('ort_karte_kosmoHunger')),
            matching: find.byKey(const Key('ort_schloss')),
          ),
          findsNothing,
          reason: '$wo, Weiter: Kosmo hat Hunger ist offen (seit AP6), noch ohne Häkchen.',
        );
        waechter.pruefen();
      },
    );
  }

  testWidgets(
    'Einkaufswagen mit 9 Jahren auf dem Fire HD 10: Das Budget steht als acht zählbare 1-€-Stücke unter dem Geldsack – jede Münze liegt in der Karte und bleibt groß (≥ 28 dp) –, im Regal liegen sechs Waren, der Zettel zeigt vier, der Wagen hat sechs Plätze, der Chip vier Sterne; ein Wunsch und die vier Zettel-Waren: der Wagen ist zu teuer (acht Stücke plus rote Münzen daneben, alle in der Karte; die Summen-Karte hüpft), der Wunsch zurück (kein Hüpfen mehr), „Zur Kasse!“ → Belohnung mit zwei Sternen; „Nochmal“ legt einen neuen Einkauf an, nichts hüpft mehr, die zweite Runde fehlerfrei → drei Sterne, „Weiter“ → Kachel mit Häkchen; in jeder Phase keine Layout-Fehler, alle Touch-Ziele ≥ 48 dp, nichts überlappt (AK2, AK3; Nachbericht zu PR #39)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      final sprache = await einkaufswagenOeffnen(tester, alter: 9);
      const wo = 'Einkaufswagen mit 9 Jahren';

      // Intro: acht Stücke, sechs Waren, vier Zettel-Bilder, sechs Plätze.
      final regal = warenImRegal(tester);
      final zettel = zettelIds(tester);
      final preise = {for (final id in regal) id: preisCent(tester, id)};
      expect(regal, hasLength(6), reason: '$wo, Intro: Sechs Waren im Regal (Stufe 2).');
      expect(zettel, hasLength(4), reason: '$wo, Intro: Vier Bilder auf dem Zettel (Stufe 2).');
      expect(wagenPlaetzeLeer(tester), 6, reason: '$wo, Intro: Sechs leere Plätze im Wagen.');
      expect(chipSterne(tester), 4, reason: '$wo, Intro: Der Chip zeigt vier Sterne.');
      expect(
        budgetStuecke(tester),
        List.filled(8, 100),
        reason: '$wo, Intro: Acht zählbare 1-€-Stücke – 8 € Budget (Tabelle 1).',
      );
      expect(zifferIn(tester, budgetReihe), isNull, reason: '$wo, Intro: Bis Stufe 2 keine Ziffer am Budget.');
      for (final id in regal) {
        expect(
          zifferIn(tester, find.byKey(Key('einkaufswagen_preis_$id'))),
          isNull,
          reason: '$wo, Intro: Der Preis von „$id“ ohne Ziffer.',
        );
      }
      final stuecke = budgetMuenzen(tester);
      expect(stuecke, hasLength(8), reason: '$wo, Intro: Acht Münzen unter dem Geldsack.');
      final karteRect = tester.getRect(find.byKey(const Key('einkaufswagen_budget')));
      for (final e in stuecke) {
        final rect = tester.getRect(find.byElementPredicate((x) => identical(x, e)));
        expect(
          rect.height,
          greaterThanOrEqualTo(28),
          reason: '$wo, Intro: Die Münze bleibt groß und zählbar ($rect) – die Reihe verkleinert sich nur leicht statt überzulaufen.',
        );
        expect(
          karteRect.contains(rect.topLeft) && karteRect.contains(rect.bottomRight),
          isTrue,
          reason: '$wo, Intro: Die Münze liegt vollständig in der Budget-Karte ($rect in $karteRect) – vorher ragte die achte 22 dp hinaus.',
        );
      }
      expect(
        sprache.aufrufe.last,
        KosmoTexte.einkaufswagenAnleitung,
        reason: '$wo, Intro: Kosmo sagt die Regel.',
      );
      pruefeBlase(tester, '$wo, Intro');
      pruefeOhneLesen(tester, '$wo, Intro');
      pruefeLayout(tester, '$wo, Intro');

      // „Los!“, ein Wunsch, die vier Zettel-Waren: spätestens mit der letzten
      // ist der Wagen zu teuer – rote Münzen neben den acht Stücken.
      await tippen(tester, los);
      final wuensche = regal.where((id) => !zettel.contains(id)).toList();
      expect(wuensche, hasLength(2), reason: '$wo: Zwei Wünsche im Regal.');
      final wunsch = wuensche.first;
      await wareLegen(
        tester,
        sprache,
        wunsch,
        preis: preise[wunsch]!,
        aufZettel: false,
        satz: KosmoTexte.einkaufswagenWunsch,
        summeDavor: 0,
        vollDavor: 0,
        wo: wo,
      );
      var summe = preise[wunsch]!;
      var voll = 0;
      var zuTeuerAb = -1;
      for (final (i, id) in zettel.indexed) {
        final ueber = summe + preise[id]! > 800;
        await wareLegen(
          tester,
          sprache,
          id,
          preis: preise[id]!,
          aufZettel: true,
          satz: ueber ? KosmoTexte.einkaufswagenZuTeuer : KosmoTexte.einkaufswagenRein,
          summeDavor: summe,
          vollDavor: voll,
          wo: '$wo, Zettel-Ware ${i + 1}',
        );
        summe += preise[id]!;
        voll++;
        if (ueber && zuTeuerAb < 0) zuTeuerAb = i;
      }
      expect(
        zuTeuerAb,
        greaterThanOrEqualTo(0),
        reason: '$wo: Spätestens mit der letzten Zettel-Ware reicht das Geld nicht.',
      );
      expect(summeRot(tester), isTrue, reason: '$wo: Die Summen-Karte ist rot umrandet.');
      expect(
        huepft(tester, summeKarte),
        isTrue,
        reason: '$wo: Die Summen-Karte hüpft – zu Teures hüpft (mit Hinweis-Ton).',
      );
      expect(
        zettelHuepft(tester, zettel),
        everyElement(isFalse),
        reason: '$wo: Kein Zettel-Bild hüpft – die vier liegen im Wagen.',
      );
      expect(
        roteMuenzen(tester),
        (summe - 800) ~/ 100,
        reason: '$wo: ${(summe - 800) ~/ 100} rote Münze(n) neben den acht Stücken.',
      );
      expect(
        budgetStuecke(tester),
        List.filled(8, 100),
        reason: '$wo: Das Budget zeigt weiter seine acht Stücke, die roten daneben.',
      );
      // Die Kasse mit dem zu teuren Wagen: Kosmo sagt es, die Summen-Karte
      // hüpft neu – und der Hüpfer verschiebt Karte und Münzen gemeinsam:
      // Auch mitten in der Bewegung liegt jedes Stück in der Karte.
      var zuvor = sprache.aufrufe.length;
      await tester.tap(kasse);
      await tester.pump(const Duration(milliseconds: 120));
      expect(
        huepft(tester, summeKarte),
        isTrue,
        reason: '$wo, Kasse zu teuer: Die Summen-Karte hüpft – zu Teures hüpft.',
      );
      pruefeMuenzenInKarte(tester, '$wo, Kasse zu teuer (mitten im Hüpfer)');
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(belohnung, findsNothing, reason: '$wo, Kasse zu teuer: Keine Belohnung.');
      pruefeKosmo(tester, sprache, zuvor, KosmoTexte.einkaufswagenZuTeuer, '$wo, Kasse zu teuer');
      pruefeMuenzenInKarte(tester, '$wo, Kasse zu teuer');
      pruefeLayout(tester, '$wo, Kasse zu teuer');

      // Der Wunsch zurück, „Zur Kasse!“ → zwei Sterne (zwei Fehlversuche).
      zuvor = sprache.aufrufe.length;
      await tippen(tester, find.byKey(Key('einkaufswagen_korb_$wunsch')));
      expect(warenImWagen(tester), zettel, reason: '$wo, Umgeplant: Nur die Zettel-Waren liegen im Wagen.');
      expect(summeRot(tester), isFalse, reason: '$wo, Umgeplant: Die Summen-Karte ist nicht mehr rot.');
      expect(
        huepft(tester, summeKarte),
        isFalse,
        reason: '$wo, Umgeplant: Die Summen-Karte hört auf zu hüpfen – das Geld reicht wieder.',
      );
      expect(roteMuenzen(tester), 0, reason: '$wo, Umgeplant: Keine rote Münze mehr.');
      pruefeKosmo(tester, sprache, zuvor, KosmoTexte.einkaufswagenZurueck, '$wo, Umgeplant');
      pruefeLayout(tester, '$wo, Umgeplant');
      expect(
        wagenPlaetzeLeer(tester),
        2,
        reason: '$wo, Umgeplant: Zwei Plätze bleiben frei – die Wünsche bleiben im Regal.',
      );
      await tippen(tester, kasse);
      expect(belohnung, findsOneWidget, reason: '$wo, Kasse: Die Belohnung steht.');
      expect(belohnungsSterne(tester), 2, reason: '$wo, Kasse: Zwei Fehlversuche (Wunsch, Kasse zu teuer) → zwei Sterne.');
      pruefeBelohnungLayout(tester, '$wo, Belohnung');

      // „Nochmal“: ein neuer Einkauf, gleich im Spiel – nichts hüpft mehr.
      zuvor = sprache.aufrufe.length;
      await tippen(tester, find.byKey(const Key('belohnung_nochmal_button')));
      expect(belohnung, findsNothing, reason: '$wo, Nochmal: Die Belohnung ist weg.');
      expect(kasse, findsOneWidget, reason: '$wo, Nochmal: Das Spiel ist gleich im Spiel (Kasse da).');
      expect(los, findsNothing, reason: '$wo, Nochmal: Kein neues Intro.');
      expect(warenImWagen(tester), isEmpty, reason: '$wo, Nochmal: Der Wagen ist leer.');
      final zettel2 = zettelIds(tester);
      expect(zettel2, hasLength(4), reason: '$wo, Nochmal: Vier Bilder auf dem neuen Zettel.');
      expect(
        zettelHuepft(tester, zettel2),
        everyElement(isFalse),
        reason: '$wo, Nochmal: Kein Zettel-Bild hüpft – alles steht am Anfang.',
      );
      expect(
        huepft(tester, summeKarte),
        isFalse,
        reason: '$wo, Nochmal: Die Summen-Karte hüpft nicht – alles steht am Anfang.',
      );
      expect(summeRot(tester), isFalse, reason: '$wo, Nochmal: Die Summen-Karte ist nicht rot.');
      expect(roteMuenzen(tester), 0, reason: '$wo, Nochmal: Keine rote Münze.');
      pruefeKosmo(tester, sprache, zuvor, KosmoTexte.einkaufswagenAnleitung, '$wo, Nochmal');
      pruefeLayout(tester, '$wo, Nochmal');

      // Zweite Runde fehlerfrei → drei Sterne, „Weiter“ → Häkchen.
      var summe2 = 0;
      var voll2 = 0;
      for (final id in zettel2) {
        final preis = preisCent(tester, id);
        await wareLegen(
          tester,
          sprache,
          id,
          preis: preis,
          aufZettel: true,
          satz: KosmoTexte.einkaufswagenRein,
          summeDavor: summe2,
          vollDavor: voll2,
          wo: '$wo, zweite Runde',
        );
        summe2 += preis;
        voll2++;
      }
      expect(summeRot(tester), isFalse, reason: '$wo, zweite Runde: Der Zettel passt ins Budget.');
      expect(huepft(tester, summeKarte), isFalse, reason: '$wo, zweite Runde: Nichts zu teuer, nichts hüpft.');
      await tippen(tester, kasse);
      expect(belohnung, findsOneWidget, reason: '$wo, zweite Runde: Die Belohnung steht.');
      expect(belohnungsSterne(tester), 3, reason: '$wo, zweite Runde: Kein Fehler → drei Sterne.');
      await tippen(tester, find.byKey(const Key('belohnung_weiter_button')));
      expect(
        find.descendant(
          of: find.byKey(const Key('ort_karte_einkaufswagen')),
          matching: find.byKey(const Key('ort_haken')),
        ),
        findsOneWidget,
        reason: '$wo, Weiter: Die Einkaufswagen-Kachel trägt ihr Häkchen.',
      );
      waechter.pruefen();
    },
  );

  testWidgets(
    'Einkaufswagen mit 10 Jahren auf dem Fire HD 10: Das Budget steht als 10-€-Schein und 2-€-Münze mit Ziffer „12 €“ da, im Regal liegen acht Waren mit Bildern, Münz-Preisen und Ziffern, der Zettel zeigt fünf, der Wagen hat acht Plätze, der Chip fünf Sterne; nach „Los!“ die fünf Zettel-Waren (das Geld reicht, die Summe mit Ziffer), „Zur Kasse!“ → Belohnung mit drei Sternen; „Nochmal“ legt einen neuen Einkauf auf (Wagen leer, Budget voll, gleich im Spiel), die zweite Runde fehlerfrei → drei Sterne, „Weiter“ → Kachel mit Häkchen; keine Layout-Fehler, alle Touch-Ziele ≥ 48 dp, nichts überlappt (AK2, AK3)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      final sprache = await einkaufswagenOeffnen(tester, alter: 10);
      const wo = 'Einkaufswagen mit 10 Jahren';

      final regal = warenImRegal(tester);
      final zettel = zettelIds(tester);
      expect(regal, hasLength(8), reason: '$wo, Intro: Acht Waren im Regal (Stufe 3).');
      expect(zettel, hasLength(5), reason: '$wo, Intro: Fünf Bilder auf dem Zettel (Stufe 3).');
      expect(wagenPlaetzeLeer(tester), 8, reason: '$wo, Intro: Acht leere Plätze im Wagen.');
      expect(chipSterne(tester), 5, reason: '$wo, Intro: Der Chip zeigt fünf Sterne.');
      expect(
        budgetStuecke(tester),
        [1000, 200],
        reason: '$wo, Intro: 12 € als 10-€-Schein und 2-€-Münze (Standard-Stückelung).',
      );
      expect(zifferIn(tester, budgetReihe), '12 €', reason: '$wo, Intro: Die Ziffer „12 €“ steht neben dem Budget.');
      for (final id in regal) {
        expect(
          zifferIn(tester, find.byKey(Key('einkaufswagen_preis_$id'))),
          isNotNull,
          reason: '$wo, Intro: Der Preis von „$id“ trägt eine Ziffer (ab Stufe 3).',
        );
      }
      expect(zifferIn(tester, summeReihe), '0 €', reason: '$wo, Intro: Die Summe zeigt „0 €“.');
      pruefeOhneLesen(tester, '$wo, Intro');
      pruefeLayout(tester, '$wo, Intro');

      await tippen(tester, los);
      final preise = {for (final id in regal) id: preisCent(tester, id)};
      var summe = 0;
      var voll = 0;
      for (final id in zettel) {
        final preis = preise[id]!;
        await wareLegen(
          tester,
          sprache,
          id,
          preis: preis,
          aufZettel: true,
          satz: KosmoTexte.einkaufswagenRein,
          summeDavor: summe,
          vollDavor: voll,
          wo: '$wo, Zettel-Ware ${voll + 1}',
        );
        summe += preis;
        voll++;
        expect(
          zifferIn(tester, summeReihe),
          '${summe ~/ 100} €',
          reason: '$wo, Zettel-Ware $voll: Die Summe zeigt die Ziffer „${summe ~/ 100} €“.',
        );
      }
      expect(summeRot(tester), isFalse, reason: '$wo: Der Zettel passt ins Budget – die Summen-Karte ist nicht rot.');
      expect(roteMuenzen(tester), 0, reason: '$wo: Keine rote Münze.');
      expect(warenImRegal(tester), hasLength(3), reason: '$wo: Die drei Wünsche liegen noch im Regal.');
      await tippen(tester, kasse);
      expect(belohnung, findsOneWidget, reason: '$wo, Kasse: Die Belohnung steht.');
      expect(belohnungsSterne(tester), 3, reason: '$wo, Kasse: Kein Fehler → drei Sterne.');
      pruefeBelohnungLayout(tester, '$wo, Belohnung');

      // „Nochmal“: ein neuer Einkauf, gleich im Spiel.
      final zuvor = sprache.aufrufe.length;
      await tippen(tester, find.byKey(const Key('belohnung_nochmal_button')));
      expect(belohnung, findsNothing, reason: '$wo, Nochmal: Die Belohnung ist weg.');
      expect(kasse, findsOneWidget, reason: '$wo, Nochmal: Das Spiel ist gleich im Spiel (Kasse da).');
      expect(los, findsNothing, reason: '$wo, Nochmal: Kein neues Intro.');
      expect(warenImWagen(tester), isEmpty, reason: '$wo, Nochmal: Der Wagen ist leer.');
      expect(wagenPlaetzeLeer(tester), 8, reason: '$wo, Nochmal: Acht leere Plätze.');
      expect(zettelIds(tester), hasLength(5), reason: '$wo, Nochmal: Fünf Bilder auf dem neuen Zettel.');
      expect(warenImRegal(tester), hasLength(8), reason: '$wo, Nochmal: Acht Waren im neuen Regal.');
      expect(chipVoll(tester), 0, reason: '$wo, Nochmal: Kein Stern voll.');
      expect(budgetStuecke(tester), [1000, 200], reason: '$wo, Nochmal: Das Budget ist wieder voll da.');
      expect(zifferIn(tester, summeReihe), '0 €', reason: '$wo, Nochmal: Die Summe ist leer.');
      pruefeKosmo(tester, sprache, zuvor, KosmoTexte.einkaufswagenAnleitung, '$wo, Nochmal');
      pruefeLayout(tester, '$wo, Nochmal');

      // Zweite Runde fehlerfrei → drei Sterne, „Weiter“ → Häkchen.
      final zettel2 = zettelIds(tester);
      summe = 0;
      voll = 0;
      for (final id in zettel2) {
        final preis = preisCent(tester, id);
        await wareLegen(
          tester,
          sprache,
          id,
          preis: preis,
          aufZettel: true,
          satz: KosmoTexte.einkaufswagenRein,
          summeDavor: summe,
          vollDavor: voll,
          wo: '$wo, zweite Runde',
        );
        summe += preis;
        voll++;
      }
      await tippen(tester, kasse);
      expect(belohnung, findsOneWidget, reason: '$wo, zweite Runde: Die Belohnung steht.');
      expect(belohnungsSterne(tester), 3, reason: '$wo, zweite Runde: Kein Fehler → drei Sterne.');
      await tippen(tester, find.byKey(const Key('belohnung_weiter_button')));
      expect(
        find.descendant(
          of: find.byKey(const Key('ort_karte_einkaufswagen')),
          matching: find.byKey(const Key('ort_haken')),
        ),
        findsOneWidget,
        reason: '$wo, Weiter: Die Einkaufswagen-Kachel trägt ihr Häkchen.',
      );
      waechter.pruefen();
    },
  );
}
