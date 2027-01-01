import 'dart:math';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/service_scope.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/spiele/welt4_schwierigkeit.dart';
import 'package:muenzrakete/core/spiele/zwei_laeden_logik.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/ort_fortschritt.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/ui/screens/places/schnaepchenstern/zwei_laeden_screen.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/muenz_reihe.dart';
import 'package:muenzrakete/ui/widgets/primary_cta_button.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';
import 'package:muenzrakete/ui/widgets/wackler.dart';

import '../helfer/pruefgroessen.dart';
import 'helpers/ui_checks.dart';

/// Zwei Läden auf dem Schnäppchen-Stern (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP7 – Akzeptanzkriterien 3, 4 und 5; der UI-Test des
/// Screens, AP7b): Das Kind vergleicht zwei Läden mit gleicher Ware und findet
/// per Bildern (Münz-Reihen, ab Stufe 3 mit Ziffer) den günstigeren – ohne
/// Lesen; Preise und Preisunterschiede richten sich nach der Altersstufe
/// (Tabelle 1, Spalten 1–3); die Touch-Ziele sind ≥ 48 dp, nichts überlappt
/// und Kosmos Sätze passen vollständig in die Blase.
///
/// Gespielt wie ein Kind auf beiden Tablet-Größen (1280×800 und 1920×1200):
/// Brauchwas geschafft → Schnäppchen-Stern antippen → Kachel „Zwei Läden“
/// (ohne Schloss) → Intro mit Waren-Reihe, zwei Läden und „Los!“ → im Intro
/// lässt sich kein Laden wählen → nach „Los!“ der teure Laden (wackelt, beide
/// Preise mit goldener Kante, Kosmo ruft zum Zählen auf), der günstige Laden
/// (Stern, Kosmo lobt, „Weiter!“) → zwei weitere Vergleiche → „Fertig!“ →
/// Belohnung „Schnäppchen gefunden!“ mit Sternen → „Weiter“ zum
/// Schnäppchen-Stern mit Häkchen. Dazu mit 9 Jahren die zählbaren 1-€-Stücke
/// (bis zehn Stück in zwei Zeilen) und „Nochmal“, mit 10 Jahren die Ziffern ab
/// Stufe 3 – und der größte Inhalt jeder Stufe (10 € als zehn Stücke, 20 €
/// mit Ziffer) mit Systemleisten auf dem Fire HD 10.
void main() {
  final los = find.byKey(const Key('zweiLaeden_los'));
  final weiter = find.byKey(const Key('zweiLaeden_weiter'));
  final belohnung = find.byKey(const Key('belohnung'));
  final zurueck = find.byKey(const Key('spiel_zurueck_button'));

  /// Die beiden Läden (Schlüssel-Suffixe der Laden-Widgets).
  const seiten = ['rot', 'blau'];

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

  /// Öffnet Zwei Läden wie ein Kind: Kachel (ohne Schloss) antippen.
  Future<FakeSpeechService> zweiLaedenOeffnen(
    WidgetTester tester, {
    int alter = 7,
  }) async {
    final sprache = await sternOeffnen(tester, alter: alter);
    final kachel = find.byKey(const Key('ort_karte_zweiLaeden'));
    expect(
      kachel,
      findsOneWidget,
      reason: 'Der Schnäppchen-Stern zeigt die Kachel von Zwei Läden.',
    );
    expect(
      find.descendant(
        of: kachel,
        matching: find.byKey(const Key('ort_schloss')),
      ),
      findsNothing,
      reason:
          'Die Kachel von Zwei Läden trägt kein Schloss – das Spiel ist offen.',
    );
    await tester.tap(kachel);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ort_screen_zweiLaeden')),
      findsOneWidget,
      reason: 'Die Kachel öffnet Zwei Läden.',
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

  /// Die Tippfläche des Läden [seite] (`zweiLaeden_laden_<seite>`) – im
  /// Spiel der [InkWell], im Intro und nach der Wahl eine KeyedSubtree.
  Finder ladenZiel(String seite) => find.byKey(Key('zweiLaeden_laden_$seite'));

  /// Die Preiskarte des Läden [seite].
  Finder preisKarte(String seite) => find.byKey(Key('zweiLaeden_preis_$seite'));

  /// Lässt sich der Laden [seite] gerade antippen (im Spiel, vor der Wahl)?
  bool ladenWaehlbar(WidgetTester tester, String seite) =>
      tester.widget(ladenZiel(seite)) is InkWell;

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

  /// Der Preis des Läden [seite] als Summe seiner Münzen (Cent).
  int preisCent(WidgetTester tester, String seite) =>
      muenzStuecke(tester, preisKarte(seite)).fold(0, (a, b) => a + b);

  /// Die Preise der beiden Läden: Cent je Seite, der günstigere und der
  /// teurere Laden und der Unterschied (Cent, positiv).
  ({Map<String, int> cent, String guenstig, String teuer, int unterschied})
  ladenPreise(WidgetTester tester) {
    final cent = {for (final s in seiten) s: preisCent(tester, s)};
    return (
      cent: cent,
      guenstig: cent['rot']! < cent['blau']! ? 'rot' : 'blau',
      teuer: cent['rot']! < cent['blau']! ? 'blau' : 'rot',
      unterschied: (cent['rot']! - cent['blau']!).abs(),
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

  /// Der Dateiname des einzigen Bilds in [bereich] (Asset-Pfad).
  String assetIn(WidgetTester tester, Finder bereich) {
    final bild = find.descendant(of: bereich, matching: find.byType(Image));
    expect(bild, findsOneWidget, reason: 'Genau ein Bild im Bereich $bereich.');
    return ((tester.widget<Image>(bild.first)).image as AssetImage).assetName;
  }

  /// Die Ware im Fach [i] der Waren-Reihe (Asset-Pfad).
  String wareImFach(WidgetTester tester, int i) =>
      assetIn(tester, find.byKey(Key('zweiLaeden_ware_bild_$i')));

  /// Die Ware im Laden [seite] (Asset-Pfad).
  String wareImLaden(WidgetTester tester, String seite) =>
      assetIn(tester, find.byKey(Key('zweiLaeden_ware_$seite')));

  /// Zahl der Fächer der Waren-Reihe (einer je Vergleich).
  int warenFaecher(WidgetTester tester) {
    var n = 0;
    while (find.byKey(Key('zweiLaeden_ware_$n')).evaluate().isNotEmpty) {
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
      find.byKey(Key('zweiLaeden_ware_stern_$i')).evaluate().isNotEmpty;

  /// Steht der Stern auf dem Laden [seite] (die richtige Wahl)?
  bool sternAufLaden(WidgetTester tester, String seite) =>
      find.byKey(Key('zweiLaeden_stern_$seite')).evaluate().isNotEmpty;

  /// Zahl der Sterne im Fortschritts-Chip (einer je Vergleich).
  int chipSterne(WidgetTester tester) {
    var n = 0;
    while (find.byKey(Key('zweiLaeden_fortschritt_$n')).evaluate().isNotEmpty) {
      n++;
    }
    return n;
  }

  /// Zahl der vollen Sterne im Fortschritts-Chip.
  int chipVoll(WidgetTester tester) {
    var voll = 0;
    for (var i = 0; i < chipSterne(tester); i++) {
      if (tester
              .widget<SymbolBild>(find.byKey(Key('zweiLaeden_fortschritt_$i')))
              .symbol ==
          Symbol.stern) {
        voll++;
      }
    }
    return voll;
  }

  /// Wackelt der Laden [seite] (steht ein [Wackler] mit einer Nummer > 0
  /// darüber)? Ohne Wackeln gibt es keinen Wackler im Baum.
  bool wackelt(WidgetTester tester, String seite) {
    final wackler = find.ancestor(
      of: ladenZiel(seite),
      matching: find.byType(Wackler),
    );
    if (wackler.evaluate().isEmpty) return false;
    return tester.widget<Wackler>(wackler.first).nr > 0;
  }

  /// Ist die Preiskarte des Läden [seite] hervorgehoben (goldener Rand nach
  /// einem Fehlversuch)?
  bool preisHervorgehoben(WidgetTester tester, String seite) {
    final dekor = find
        .descendant(of: preisKarte(seite), matching: find.byType(DecoratedBox))
        .evaluate();
    for (final e in dekor) {
      final d = (e.widget as DecoratedBox).decoration;
      if (d is BoxDecoration && d.border is Border) {
        final rand = d.border as Border;
        return rand.top.color == AppColors.gold && rand.top.width > 1;
      }
    }
    fail('$seite: Die Preiskarte hat keinen Rand.');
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

  /// Prüft, dass das Spiel ohne Lesen spielbar ist: keine Tastatur, jeder
  /// Knopf trägt ein Bild, jeder Laden seine Front und seine Ware als Bild,
  /// die Bild-Demo neben Kosmo kommt ohne Text aus.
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
    for (final schluessel in const [
      'zweiLaeden_los',
      'zweiLaeden_weiter',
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
            '$wo: Der Knopf „$schluessel“ trägt ein Bild – ohne Lesen erkennbar.',
      );
    }
    for (final s in seiten) {
      expect(
        find.descendant(
          of: find.byKey(Key('zweiLaeden_laden_bild_$s')),
          matching: find.byType(Image),
        ),
        findsOneWidget,
        reason: '$wo: Der $s Laden steht als Bild da.',
      );
      expect(
        find.descendant(
          of: find.byKey(Key('zweiLaeden_ware_$s')),
          matching: find.byType(Image),
        ),
        findsOneWidget,
        reason: '$wo: Die Ware im $s Laden steht als Bild da.',
      );
    }
    final demo = find.byKey(const Key('zweiLaeden_demo'));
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

  /// Jede Münze (und ab Stufe 3 die Ziffer) jedes Laden-Preises liegt
  /// vollständig in ihrer Preiskarte – die Reihe ragt nicht über den Rand
  /// hinaus (Erkenntnis „Layout-Overflow bei Maximalinhalt“), und die
  /// Preiskarte liegt in der Laden-Karte.
  void pruefeMuenzenInKarte(WidgetTester tester, String wo) {
    for (final s in seiten) {
      final karte = tester.getRect(preisKarte(s));
      final stuecke = find
          .descendant(
            of: preisKarte(s),
            matching: find.byType(GeldStueckWidget),
          )
          .evaluate()
          .toList();
      expect(stuecke, isNotEmpty, reason: '$wo: Der $s Laden zeigt Münzen.');
      for (final e in stuecke) {
        final rect = tester.getRect(
          find.byElementPredicate((x) => identical(x, e)),
        );
        expect(
          karte.contains(rect.topLeft) && karte.contains(rect.bottomRight),
          isTrue,
          reason:
              '$wo: Jede Münze des $s Preises liegt vollständig in der '
              'Preiskarte – die Reihe ragt nicht hinaus ($rect in $karte; '
              '${stuecke.length} Stücke).',
        );
      }
      final ziffer = find
          .descendant(
            of: preisKarte(s),
            matching: find.byKey(const Key('muenz_reihe_ziffer')),
          )
          .evaluate();
      for (final e in ziffer) {
        final rect = tester.getRect(
          find.byElementPredicate((x) => identical(x, e)),
        );
        expect(
          karte.contains(rect.topLeft) && karte.contains(rect.bottomRight),
          isTrue,
          reason: '$wo: Die Ziffer des $s Preises liegt in der Preiskarte.',
        );
      }
      final ladenKarte = tester.getRect(
        find.byKey(Key('zweiLaeden_laden_karte_$s')),
      );
      expect(
        ladenKarte.contains(karte.topLeft) &&
            ladenKarte.contains(karte.bottomRight),
        isTrue,
        reason: '$wo: Die Preiskarte liegt vollständig im $s Laden.',
      );
      expect(
        tester.getRect(find.byKey(Key('zweiLaeden_ware_$s'))).top -
            tester.getRect(find.byKey(Key('zweiLaeden_laden_bild_$s'))).bottom,
        greaterThanOrEqualTo(0),
        reason:
            '$wo: Im $s Laden stehen Front, Ware und Preis untereinander '
            '– nichts überlappt.',
      );
    }
  }

  /// Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt: die Knöpfe der Phase
  /// und die beiden Läden, sobald sie wählbar sind; dazu die Münzen in ihren
  /// Karten.
  void pruefeLayout(WidgetTester tester, String wo) {
    final interaktiv = <String, Finder>{
      if (los.evaluate().isNotEmpty) 'Los': los,
      if (weiter.evaluate().isNotEmpty) 'Weiter': weiter,
      'Zurück': zurueck,
      for (final s in seiten)
        if (ladenWaehlbar(tester, s)) 'Laden $s': ladenZiel(s),
    };
    for (final eintrag in interaktiv.entries) {
      pruefeZiel(tester, eintrag.value, '$wo, ${eintrag.key}');
    }
    pruefeKeineUeberlappung(tester, interaktiv: interaktiv);
    pruefeMuenzenInKarte(tester, wo);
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

  /// Die Preise der beiden Läden folgen Tabelle 1 für [werte]: beide im
  /// Preisbereich der Stufe, verschieden, der Unterschied mindestens
  /// [ZweiLaedenWerte.minUnterschiedCent] und ein Vielfaches des Schritts;
  /// in den Stufen 1–2 zählbare 1-€-Stücke ohne Ziffer (höchstens fünf je
  /// Zeile), ab Stufe 3 die Standard-Stückelung mit Ziffer in 40 sp daneben.
  void pruefePreise(
    WidgetTester tester,
    ZweiLaedenWerte werte, {
    required String wo,
  }) {
    final preise = ladenPreise(tester);
    for (final s in seiten) {
      final cent = preise.cent[s]!;
      expect(
        cent,
        greaterThanOrEqualTo(werte.minCent),
        reason: '$wo: Der $s Preis liegt nicht unter dem Minimum der Stufe.',
      );
      expect(
        cent,
        lessThanOrEqualTo(werte.maxCent),
        reason: '$wo: Der $s Preis liegt nicht über dem Maximum der Stufe.',
      );
      final stuecke = muenzStuecke(tester, preisKarte(s));
      expect(
        stuecke.fold(0, (a, b) => a + b),
        cent,
        reason: '$wo: Die Münzen des $s Preises ergeben seinen Preis.',
      );
      if (werte.minUnterschiedCent >= 100) {
        expect(
          stuecke,
          everyElement(100),
          reason:
              '$wo: Der $s Preis steht in zählbaren 1-€-Stücken '
              '(Tabelle 1: bis Stufe 2 ganze Euro, gezählt).',
        );
        expect(
          zifferIn(tester, preisKarte(s)),
          isNull,
          reason: '$wo: Bis Stufe 2 steht keine Ziffer am $s Preis.',
        );
        // Mehr als fünf Stücke: die Reihe bricht um (zwei Zeilen).
        final zeilen = <double>[];
        for (var i = 0; i < stuecke.length; i++) {
          final top = tester
              .getRect(
                find.descendant(
                  of: preisKarte(s),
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
          stuecke.length > 5 ? 2 : 1,
          reason:
              '$wo: ${stuecke.length} Stücke des $s Preises stehen in '
              '${stuecke.length > 5 ? 'zwei Zeilen (höchstens fünf je Zeile)' : 'einer Zeile'}.',
        );
        for (var i = 5; i < stuecke.length; i++) {
          expect(
            tester
                .getRect(
                  find.descendant(
                    of: preisKarte(s),
                    matching: find.byKey(Key('muenz_$i')),
                  ),
                )
                .top,
            greaterThan(
              tester
                  .getRect(
                    find.descendant(
                      of: preisKarte(s),
                      matching: find.byKey(const Key('muenz_4')),
                    ),
                  )
                  .bottom,
            ),
            reason:
                '$wo: Das ${i + 1}. Stück des $s Preises steht in der zweiten Zeile.',
          );
        }
      } else {
        expect(
          stuecke,
          MuenzReihe(cent: cent).stuecke,
          reason:
              '$wo: Der $s Preis steht in der Standard-Stückelung (ab Stufe 3).',
        );
        expect(
          zifferIn(tester, preisKarte(s)),
          MuenzReihe.kurz(cent),
          reason:
              '$wo: Am $s Preis steht die Ziffer „${MuenzReihe.kurz(cent)}“.',
        );
        final text = tester.widget<Text>(
          find.descendant(
            of: preisKarte(s),
            matching: find.byKey(const Key('muenz_reihe_ziffer')),
          ),
        );
        expect(
          text.style?.fontSize,
          AppText.zahl.fontSize,
          reason:
              '$wo: Die Ziffer am $s Preis steht in der Zahlengröße ab Stufe 3.',
        );
      }
    }
    expect(
      preise.unterschied,
      greaterThanOrEqualTo(werte.minUnterschiedCent),
      reason:
          '$wo: Der Preisunterschied beträgt mindestens '
          '${werte.minUnterschiedCent} Cent (Tabelle 1).',
    );
    expect(
      preise.unterschied % werte.schrittCent,
      0,
      reason:
          '$wo: Der Preisunterschied ist ein Vielfaches des Schritts der Stufe.',
    );
  }

  /// Das Intro von „Zwei Läden“ mit den Werten [werte] der Stufe: Kosmo sagt
  /// die Regel per Sprachausgabe (gesprochen wie in der Blase), die
  /// Waren-Reihe hat so viele Fächer wie Vergleiche mit paarweise
  /// verschiedenen Waren als Bildern und ohne Stern, der Fortschritts-Chip
  /// so viele leere Sterne, in beiden Läden steht dieselbe Ware wie im ersten
  /// Fach als Bild, die Preise folgen Tabelle 1, die Läden lassen sich noch
  /// nicht antippen (ein Tipp passiert nichts), „Los!“ steht da, kein
  /// Weiter, keine Belohnung. Liefert die Waren der Fächer in Reihenfolge.
  Future<List<String>> pruefeIntro(
    WidgetTester tester,
    FakeSpeechService sprache,
    ZweiLaedenWerte werte, {
    required String wo,
  }) async {
    expect(
      find.byKey(const Key('ort_screen_zweiLaeden')),
      findsOneWidget,
      reason: '$wo, Intro: „Zwei Läden“ steht auf dem Bildschirm.',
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
      KosmoTexte.zweiLaedenAnleitung,
      reason: '$wo, Intro: Kosmo sagt die Regel per Sprachausgabe.',
    );
    expect(
      find.text(KosmoTexte.zweiLaedenAnleitung),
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
    for (final s in seiten) {
      expect(
        wareImLaden(tester, s),
        waren.first,
        reason:
            '$wo, Intro: Im $s Laden steht die Ware des ersten Vergleichs als '
            'Bild – in beiden Läden dieselbe.',
      );
      expect(
        ladenWaehlbar(tester, s),
        isFalse,
        reason: '$wo, Intro: Im Intro lässt sich der $s Laden nicht antippen.',
      );
      expect(
        sternAufLaden(tester, s),
        isFalse,
        reason: '$wo, Intro: Kein Stern auf dem $s Laden.',
      );
      expect(
        preisHervorgehoben(tester, s),
        isFalse,
        reason: '$wo, Intro: Der $s Preis ist nicht hervorgehoben.',
      );
    }
    pruefePreise(tester, werte, wo: '$wo, Intro');
    pruefeOhneLesen(tester, '$wo, Intro');
    pruefeLayout(tester, '$wo, Intro');

    // Ein Tipp auf einen Laden tut im Intro nichts.
    final zuvor = sprache.aufrufe.length;
    await tippen(tester, ladenZiel('rot'));
    expect(
      los,
      findsOneWidget,
      reason:
          '$wo, Intro: Ein Tipp auf einen Laden startet nichts – „Los!“ steht da.',
    );
    expect(
      sternAufLaden(tester, 'rot'),
      isFalse,
      reason: '$wo, Intro: Ein Tipp auf einen Laden wählt nichts.',
    );
    expect(
      sprache.aufrufe.length,
      zuvor,
      reason: '$wo, Intro: Kosmo sagt auf den Tipp nichts Neues.',
    );
    return waren;
  }

  /// Spielt den laufenden Vergleich: erst den teuren Laden ([mitFehler]),
  /// dann den günstigen – und prüft jeden Schritt (Rückmeldung, Kosmo,
  /// Fortschritt, Layout). [letzter]: der Knopf danach heißt „Fertig!“.
  Future<void> vergleichSpielen(
    WidgetTester tester,
    FakeSpeechService sprache, {
    required bool letzter,
    required bool mitFehler,
    required String wo,
  }) async {
    final preise = ladenPreise(tester);
    expect(
      preise.guenstig,
      isNot(preise.teuer),
      reason: '$wo: Die Läden verlangen verschiedene Preise.',
    );
    for (final s in seiten) {
      expect(
        ladenWaehlbar(tester, s),
        isTrue,
        reason: '$wo: Der $s Laden ist antippbar.',
      );
      expect(
        sternAufLaden(tester, s),
        isFalse,
        reason: '$wo: Noch kein Stern auf dem $s Laden.',
      );
    }
    expect(weiter, findsNothing, reason: '$wo: Vor der Wahl kein Weiter.');
    pruefeLayout(tester, wo);

    if (mitFehler) {
      final zuvor = sprache.aufrufe.length;
      await tippen(tester, ladenZiel(preise.teuer));
      expect(
        wackelt(tester, preise.teuer),
        isTrue,
        reason: '$wo, Fehlversuch: Der teure Laden wackelt.',
      );
      expect(
        wackelt(tester, preise.guenstig),
        isFalse,
        reason: '$wo, Fehlversuch: Der günstige Laden wackelt nicht.',
      );
      for (final s in seiten) {
        expect(
          preisHervorgehoben(tester, s),
          isTrue,
          reason:
              '$wo, Fehlversuch: Der $s Preis ist hervorgehoben (goldene Kante).',
        );
        expect(
          sternAufLaden(tester, s),
          isFalse,
          reason: '$wo, Fehlversuch: Kein Stern auf dem $s Laden.',
        );
        expect(
          ladenWaehlbar(tester, s),
          isTrue,
          reason:
              '$wo, Fehlversuch: Der $s Laden bleibt wählbar – noch einmal.',
        );
      }
      pruefeKosmo(
        tester,
        sprache,
        zuvor,
        KosmoTexte.zweiLaedenFalsch,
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
      pruefeOhneLesen(tester, '$wo, Fehlversuch');
      pruefeLayout(tester, '$wo, Fehlversuch');
    }

    final zuvor = sprache.aufrufe.length;
    await tippen(tester, ladenZiel(preise.guenstig));
    expect(
      sternAufLaden(tester, preise.guenstig),
      isTrue,
      reason: '$wo, richtig: Der Stern steht auf dem günstigen Laden.',
    );
    expect(
      sternAufLaden(tester, preise.teuer),
      isFalse,
      reason: '$wo, richtig: Kein Stern auf dem teuren Laden.',
    );
    expect(
      wackelt(tester, preise.teuer),
      isFalse,
      reason: '$wo, richtig: Nichts wackelt mehr.',
    );
    for (final s in seiten) {
      expect(
        preisHervorgehoben(tester, s),
        isFalse,
        reason: '$wo, richtig: Der $s Preis ist nicht mehr hervorgehoben.',
      );
      expect(
        ladenWaehlbar(tester, s),
        isFalse,
        reason: '$wo, richtig: Der $s Laden lässt sich nicht mehr wählen.',
      );
    }
    pruefeKosmo(
      tester,
      sprache,
      zuvor,
      KosmoTexte.zweiLaedenRichtig,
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
    for (final s in seiten) {
      expect(
        ladenWaehlbar(tester, s),
        isTrue,
        reason: '$wo: Der $s Laden ist wieder antippbar.',
      );
      expect(
        sternAufLaden(tester, s),
        isFalse,
        reason: '$wo: Kein Stern mehr auf dem $s Laden.',
      );
    }
  }

  /// „Fertig!“ des letzten Vergleichs: Belohnung „Schnäppchen gefunden!“
  /// mit [sterne] Sternen, Kosmo jubelt, der Ort steht im Spielstand (mit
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
      find.text('Schnäppchen gefunden!'),
      findsOneWidget,
      reason: '$wo, Fertig: Die Belohnung feiert das Schnäppchen.',
    );
    expect(
      find.byKey(const Key('zweiLaeden_abzeichen')),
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
      KosmoTexte.zweiLaedenFertig,
      '$wo, Fertig',
    );
    expect(
      weiter,
      findsNothing,
      reason: '$wo, Fertig: Der Weiter-Knopf ist weg.',
    );
    final ort = stand.ortFortschritt(
      WeltId.schnaepchenStern,
      ZweiLaedenOrt.idWert,
    );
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
      geldDavor + ZweiLaedenScreen.belohnungCent,
      reason: '$wo, Fertig: Das Taschengeld steigt um die Belohnung des Orts.',
    );
    pruefeBelohnungLayout(tester, '$wo, Belohnung');
    pruefeOhneLesen(tester, '$wo, Belohnung');
  }

  /// „Weiter“ in der Belohnung → Schnäppchen-Stern mit Häkchen auf der
  /// Zwei-Läden-Kachel; „Große oder kleine Packung“ ist seit AP8 offen (kein
  /// Schloss), der „Angebots-Detektiv“ seit AP9 (kein Schloss), der
  /// Fleißstern bleibt gesperrt, weil die beiden anderen Orte noch fehlen.
  Future<void> weiterZurKachel(
    WidgetTester tester, {
    required String wo,
  }) async {
    await tippen(tester, find.byKey(const Key('belohnung_weiter_button')));
    expect(
      find.byKey(const Key('ort_screen_zweiLaeden')),
      findsNothing,
      reason: '$wo, Weiter: „Weiter“ verlässt Zwei Läden.',
    );
    expect(
      find.text('Schnäppchen-Stern'),
      findsOneWidget,
      reason: '$wo, Weiter: „Weiter“ führt zurück auf den Schnäppchen-Stern.',
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('ort_karte_zweiLaeden')),
        matching: find.byKey(const Key('ort_haken')),
      ),
      findsOneWidget,
      reason: '$wo, Weiter: Die Zwei-Läden-Kachel trägt ihr Häkchen.',
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('ort_karte_packung')),
        matching: find.byKey(const Key('ort_schloss')),
      ),
      findsNothing,
      reason: '$wo, Weiter: „Große oder kleine Packung“ ist seit AP8 offen – kein Schloss.',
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
  // AK3, AK4, AK5: Ablauf mit 7 Jahren auf beiden Tablet-Größen.
  // -------------------------------------------------------------------------

  for (final (name: groessenName, groesse: groesse) in zielAufloesungen) {
    final wo = 'Zwei Läden auf $groessenName';
    testWidgets(
      'Zwei Läden auf $groessenName: Mit 7 Jahren zeigt das Intro drei Waren-Fächer mit verschiedenen Waren, drei leere Sterne im Chip, in beiden Läden dieselbe Ware als Bild und ihre Preise als zählbare 1-€-Stücke (1–5 €, Unterschied mindestens 1 €, keine Ziffer), Kosmo sagt die Regel per Sprachausgabe, „Los!“ startet (Kosmo schweigt); im Intro lässt sich kein Laden wählen; der teure Laden wackelt, beide Preise mit goldener Kante, Kosmo ruft zum Zählen auf (kein Weiter, kein Stern); der günstige Laden: Stern, Kosmo lobt, „Weiter!“, der Chip zählt; zwei weitere Vergleiche mit anderen Waren → „Fertig!“ → Belohnung „Schnäppchen gefunden!“ mit 2 Sternen, Kosmo jubelt; „Weiter“ führt zum Schnäppchen-Stern mit Häkchen, „Große oder kleine Packung“ ist offen (AP8), der Angebots-Detektiv seit AP9 offen, der Fleißstern gesperrt – ohne Lesen, ohne Layout-Fehler, alle Touch-Ziele ≥ 48 dp, nichts überlappt, Kosmos Sätze passen in die Blase (AK3, AK4, AK5)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, groesse);
        final sprache = await zweiLaedenOeffnen(tester);
        final stand = ZustandScope.of(
          tester.element(find.byKey(const Key('ort_screen_zweiLaeden'))),
        );
        final sterneDavor = stand.sterne;
        final geldDavor = stand.taschengeldCent;

        final waren = await pruefeIntro(
          tester,
          sprache,
          ZweiLaedenRegeln.fuer(Altersstufe.jahr6bis7),
          wo: wo,
        );

        // „Los!“: Kosmo schweigt, die Läden sind wählbar.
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
        pruefeOhneLesen(tester, '$wo, Spielen');

        // Vergleich 1 mit Fehlversuch.
        expect(
          wareImLaden(tester, 'rot'),
          waren[0],
          reason:
              '$wo, Vergleich 1: Im roten Laden steht die Ware des ersten Fachs.',
        );
        expect(
          wareImLaden(tester, 'blau'),
          waren[0],
          reason: '$wo, Vergleich 1: Im blauen Laden dieselbe Ware.',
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
          wareImLaden(tester, 'rot'),
          waren[1],
          reason:
              '$wo, Vergleich 2: Im roten Laden steht die Ware des zweiten Fachs.',
        );
        expect(
          wareImLaden(tester, 'blau'),
          waren[1],
          reason: '$wo, Vergleich 2: Im blauen Laden dieselbe Ware.',
        );
        expect(
          chipVoll(tester),
          1,
          reason: '$wo, Vergleich 2: Der Chip zählt weiter einen vollen Stern.',
        );
        pruefePreise(
          tester,
          ZweiLaedenRegeln.fuer(Altersstufe.jahr6bis7),
          wo: '$wo, Vergleich 2',
        );
        pruefeOhneLesen(tester, '$wo, Vergleich 2');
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
          wareImLaden(tester, 'rot'),
          waren[2],
          reason:
              '$wo, Vergleich 3: Im roten Laden steht die Ware des dritten Fachs.',
        );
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
        );

        // „Weiter“ → Schnäppchen-Stern mit Häkchen.
        await weiterZurKachel(tester, wo: wo);
        waechter.pruefen();
      },
    );
  }

  // -------------------------------------------------------------------------
  // AK2, AK4: 9 Jahre – vier Vergleiche, 1-€-Stücke bis zehn in zwei Zeilen,
  // „Nochmal“.
  // -------------------------------------------------------------------------

  testWidgets(
    'Zwei Läden mit 9 Jahren auf dem Fire HD 10: vier Vergleiche mit paarweise verschiedenen Waren, die Preise als zählbare 1-€-Stücke (1–10 €, Unterschied mindestens 1 €, mehr als fünf Stücke in zwei Zeilen, keine Ziffer), jede Münze liegt in ihrer Karte; nach „Los!“ vier richtige Wahlen → Belohnung mit drei Sternen; „Nochmal“ legt ein neues Spiel an (gleich im Spiel, kein „Los!“, Chip leer, keine Sterne, neue Waren, Kosmo sagt die Regel), ein Fehlversuch im ersten Vergleich → Belohnung mit zwei Sternen (der Ort behält seine drei), „Weiter“ → Schnäppchen-Stern mit Häkchen; keine Layout-Fehler, alle Touch-Ziele ≥ 48 dp, nichts überlappt (AK3, AK4, AK5)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      final sprache = await zweiLaedenOeffnen(tester, alter: 9);
      final stand = ZustandScope.of(
        tester.element(find.byKey(const Key('ort_screen_zweiLaeden'))),
      );
      final sterneDavor = stand.sterne;
      final geldDavor = stand.taschengeldCent;
      const wo = 'Zwei Läden mit 9 Jahren';
      final werte = ZweiLaedenRegeln.fuer(Altersstufe.jahr8bis9);
      expect(
        werte,
        const ZweiLaedenWerte(
          vergleiche: 4,
          minCent: 100,
          maxCent: 1000,
          minUnterschiedCent: 100,
        ),
        reason:
            '$wo: Die Werte der Stufe folgen Tabelle 1 (4 Vergleiche, 1–10 €, ≥ 1 €).',
      );

      final waren = await pruefeIntro(tester, sprache, werte, wo: wo);

      // „Los!“: vier richtige Wahlen.
      await tippen(tester, los);
      for (var i = 0; i < 4; i++) {
        expect(
          wareImLaden(tester, 'rot'),
          waren[i],
          reason:
              '$wo, Vergleich ${i + 1}: Im roten Laden steht die Ware des Fachs $i.',
        );
        pruefePreise(tester, werte, wo: '$wo, Vergleich ${i + 1}');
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
        KosmoTexte.zweiLaedenAnleitung,
        '$wo (Nochmal)',
      );
      for (final s in seiten) {
        expect(
          ladenWaehlbar(tester, s),
          isTrue,
          reason: '$wo (Nochmal): Der $s Laden ist antippbar.',
        );
        expect(
          sternAufLaden(tester, s),
          isFalse,
          reason: '$wo (Nochmal): Kein Stern auf dem $s Laden.',
        );
        expect(
          preisHervorgehoben(tester, s),
          isFalse,
          reason: '$wo (Nochmal): Der $s Preis ist nicht hervorgehoben.',
        );
      }
      pruefePreise(tester, werte, wo: '$wo (Nochmal)');
      pruefeOhneLesen(tester, '$wo (Nochmal)');
      pruefeLayout(tester, '$wo (Nochmal)');

      // Zweite Runde: ein Fehlversuch im ersten Vergleich → zwei Sterne.
      for (var i = 0; i < 4; i++) {
        pruefePreise(tester, werte, wo: '$wo (Nochmal), Vergleich ${i + 1}');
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
        geldDavor: geldDavor + ZweiLaedenScreen.belohnungCent,
        wo: '$wo (Nochmal)',
      );
      await weiterZurKachel(tester, wo: '$wo (Nochmal)');
      waechter.pruefen();
    },
  );

  // -------------------------------------------------------------------------
  // AK4: 10 Jahre – vier Vergleiche, Standard-Stückelung mit Ziffer ab Stufe 3.
  // -------------------------------------------------------------------------

  testWidgets(
    'Zwei Läden mit 10 Jahren auf dem Fire HD 10: vier Vergleiche mit paarweise verschiedenen Waren, die Preise 1–20 € mit Unterschied ab 50 ct in der Standard-Stückelung (2-€-Stücke, halbe Münzen) mit Ziffer in 40 sp daneben, jede Münze und jede Ziffer liegt in ihrer Karte; nach „Los!“ vier richtige Wahlen → Belohnung mit drei Sternen, „Weiter“ → Schnäppchen-Stern mit Häkchen; ohne Lesen, keine Layout-Fehler, alle Touch-Ziele ≥ 48 dp, nichts überlappt (AK3, AK4, AK5)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      final sprache = await zweiLaedenOeffnen(tester, alter: 10);
      final stand = ZustandScope.of(
        tester.element(find.byKey(const Key('ort_screen_zweiLaeden'))),
      );
      final sterneDavor = stand.sterne;
      const wo = 'Zwei Läden mit 10 Jahren';
      final geldDavor = stand.taschengeldCent;
      final werte = ZweiLaedenRegeln.fuer(Altersstufe.jahr10);
      expect(
        werte,
        const ZweiLaedenWerte(
          vergleiche: 4,
          minCent: 100,
          maxCent: 2000,
          minUnterschiedCent: 50,
        ),
        reason:
            '$wo: Die Werte der Stufe folgen Tabelle 1 (4 Vergleiche, 1–20 €, ≥ 50 ct).',
      );

      final waren = await pruefeIntro(tester, sprache, werte, wo: wo);

      await tippen(tester, los);
      for (var i = 0; i < 4; i++) {
        expect(
          wareImLaden(tester, 'rot'),
          waren[i],
          reason:
              '$wo, Vergleich ${i + 1}: Im roten Laden steht die Ware des Fachs $i.',
        );
        pruefePreise(tester, werte, wo: '$wo, Vergleich ${i + 1}');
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
      await fertigmachen(
        tester,
        sprache,
        stand,
        sterne: 3,
        sterneDavor: sterneDavor,
        geldDavor: geldDavor,
        wo: wo,
      );
      await weiterZurKachel(tester, wo: wo);
      waechter.pruefen();
    },
  );

  // -------------------------------------------------------------------------
  // AK5: Größter Inhalt jeder Stufe (Erkenntnis „Layout-Overflow bei
  // Maximalinhalt“) – mit Systemleisten auf dem Fire HD 10, deterministisch
  // über einen Seed (10 € als zehn 1-€-Stücke; 20 € mit Ziffer).
  // -------------------------------------------------------------------------

  /// Sucht einen Seed, dessen erster Vergleich im teureren Laden den
  /// höchsten Preis [ziel] der Stufe zeigt.
  int seedFuerMaximalpreis(Altersstufe stufe, int ziel) {
    for (var seed = 0; seed < 5000; seed++) {
      final v = ZweiLaedenZustand(
        werte: ZweiLaedenRegeln.fuer(stufe),
        random: Random(seed),
      ).vergleiche.first;
      if (max(v.rot, v.blau) == ziel) return seed;
    }
    fail('Kein Seed mit dem Preis $ziel Cent im ersten Vergleich gefunden.');
  }

  /// Baut den Screen mit [seed] direkt auf (wie die App ihn über die
  /// Ort-Kachel baut, nur mit festem Zufall): 1280×800 mit den
  /// Systemleisten der Tablet-Prüfgrößen (oben 32, unten 48 dp). Liefert den
  /// Wächter für Layout-Fehler (am Ende `pruefen`).
  Future<LayoutWaechter> screenMitSeedBauen(
    WidgetTester tester, {
    required int alter,
    required int seed,
    required FakeSpeechService sprache,
  }) async {
    final waechter = LayoutWaechter();
    addTearDown(waechter.stoppen);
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
            child: ZweiLaedenScreen(key: UniqueKey(), random: Random(seed)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ort_screen_zweiLaeden')),
      findsOneWidget,
      reason: 'Der Screen steht mit dem Seed $seed.',
    );
    return waechter;
  }

  for (final (stufeName, stufe, alter, ziel, mitZiffer) in const [
    ('Mit 9 Jahren', Altersstufe.jahr8bis9, 9, 1000, false),
    ('Mit 10 Jahren', Altersstufe.jahr10, 10, 2000, true),
  ]) {
    final wo = 'Zwei Läden mit größtem Inhalt ($stufeName)';
    testWidgets(
      'Zwei Läden mit größtem Inhalt auf dem Fire HD 10 (Systemleisten oben 32 und unten 48 dp), $stufeName: Der teure Laden zeigt ${ziel ~/ 100} € ${mitZiffer ? 'in der Standard-Stückelung mit Ziffer' : 'als zehn zählbare 1-€-Stücke in zwei Zeilen'} – jede Münze${mitZiffer ? ' und die Ziffer' : ''} liegt vollständig in der Preiskarte, die Karte im Laden, kein Overflow; nach „Los!“ ein Fehlversuch (beide Preise mit goldener Kante, Laden wackelt) und die richtige Wahl (Stern) ohne Layout-Fehler, alle Touch-Ziele ≥ 48 dp, nichts überlappt, Kosmos Sätze passen in die Blase (AK4, AK5)',
      (tester) async {
        final seed = seedFuerMaximalpreis(stufe, ziel);
        final sprache = FakeSpeechService();
        final waechter = await screenMitSeedBauen(
          tester,
          alter: alter,
          seed: seed,
          sprache: sprache,
        );
        final werte = ZweiLaedenRegeln.fuer(stufe);

        // Intro: der teure Laden zeigt den größten Preis der Stufe.
        final preise = ladenPreise(tester);
        expect(
          preise.cent[preise.teuer],
          ziel,
          reason: '$wo: Der teure Laden zeigt ${ziel ~/ 100} € (Seed $seed).',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.zweiLaedenAnleitung,
          reason: '$wo: Kosmo sagt die Regel per Sprachausgabe.',
        );
        pruefeBlase(tester, wo);
        if (!mitZiffer) {
          expect(
            muenzStuecke(tester, preisKarte(preise.teuer)),
            List.filled(10, 100),
            reason: '$wo: 10 € als zehn zählbare 1-€-Stücke.',
          );
          final zeilen = <int>{};
          for (var i = 0; i < 10; i++) {
            zeilen.add(
              tester
                  .getRect(
                    find.descendant(
                      of: preisKarte(preise.teuer),
                      matching: find.byKey(Key('muenz_$i')),
                    ),
                  )
                  .top
                  .round(),
            );
          }
          expect(
            zeilen,
            hasLength(2),
            reason: '$wo: Die zehn Stücke stehen in zwei Zeilen (je fünf).',
          );
        } else {
          expect(
            zifferIn(tester, preisKarte(preise.teuer)),
            MuenzReihe.kurz(ziel),
            reason:
                '$wo: Die Ziffer „${MuenzReihe.kurz(ziel)}“ steht neben den Stücken.',
          );
        }
        pruefePreise(tester, werte, wo: wo);
        pruefeOhneLesen(tester, wo);
        pruefeLayout(tester, wo);

        // „Los!“ → Fehlversuch (Hervorheben) → richtige Wahl (Stern).
        await tippen(tester, los);
        final zuvor = sprache.aufrufe.length;
        await tippen(tester, ladenZiel(preise.teuer));
        expect(
          wackelt(tester, preise.teuer),
          isTrue,
          reason: '$wo, Fehlversuch: Der teure Laden wackelt.',
        );
        for (final s in seiten) {
          expect(
            preisHervorgehoben(tester, s),
            isTrue,
            reason: '$wo, Fehlversuch: Der $s Preis ist hervorgehoben.',
          );
        }
        expect(
          sprache.aufrufe.length,
          zuvor + 1,
          reason: '$wo, Fehlversuch: Kosmo sagt einen Satz.',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.zweiLaedenFalsch,
          reason: '$wo, Fehlversuch: …und ruft zum Zählen auf.',
        );
        pruefeBlase(tester, '$wo, Fehlversuch');
        pruefeLayout(tester, '$wo, Fehlversuch');
        await tippen(tester, ladenZiel(preise.guenstig));
        expect(
          sternAufLaden(tester, preise.guenstig),
          isTrue,
          reason: '$wo, richtig: Der Stern steht auf dem günstigen Laden.',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.zweiLaedenRichtig,
          reason: '$wo, richtig: Kosmo lobt.',
        );
        pruefeBlase(tester, '$wo, richtig');
        pruefeLayout(tester, '$wo, richtig');
        waechter.pruefen();
      },
    );
  }
}
