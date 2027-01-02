import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/spiele/welt5_schwierigkeit.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/ort_fortschritt.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/ui/screens/places/fleissstern/fleiss_uhr_screen.dart';
import 'package:muenzrakete/ui/screens/places/fleissstern/fleissstern_orte.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';
import 'package:muenzrakete/ui/widgets/uhr_anzeige.dart';

import '../helfer/pruefgroessen.dart';
import 'helpers/ui_checks.dart';

/// Fleiß-Uhr auf dem Fleißstern (Issue „Sechs neue Welten mit 18 Minispielen“,
/// AP11 – Akzeptanzkriterien 1 bis 3; der UI-Test des Screens): Mehr Arbeit
/// bringt mehr Lohn, kostet aber Zeit – die einfache Uhr (Kreisbogen) füllt
/// sich mit der vergangenen Zeit, während das Kind eine Aufgabe nach der
/// anderen erledigt; Zeitlimit, Zahl der Aufgaben und Lohn richten sich nach
/// der Altersstufe (Tabelle 1, Spalten 1–3: 90 / 80 / 70 s, 3 / 4 / 5
/// Aufgaben, 3 / 4 / 6 €); die Touch-Ziele sind ≥ 48 dp, nichts überlappt,
/// Kosmos Sätze passen vollständig in die Blase; schafft das Kind alle
/// Aufgaben vor Ablauf, feiert die Belohnung den Ort.
///
/// Gespielt wie ein Kind auf beiden Tablet-Größen (1280×800 und 1920×1200):
/// Schnäppchen-Stern geschafft → Fleißstern → Fleiß-Uhr-Kachel (ohne Schloss)
/// → Intro mit drei Aufgabenkarten (nicht wählbar), Uhr auf null und „Los!“
/// → die Uhr läuft → Gießkanne antippen (Ring 2 s, dann Haken, 1 € im Topf,
/// Kosmo nennt den Lohn) → Schwamm → Paket → Belohnung „Alle Aufgaben
/// geschafft!“ mit 3 Sternen → „Weiter“ zum Fleißstern mit Häkchen; Zinsinsel
/// bleibt gesperrt. Dazu mit 9 Jahren vier Aufgaben und 80 s, eine Arbeit,
/// die die volle Uhr unterbricht („Nochmal“, Lohn bleibt), eine neue Runde
/// mit 2 Sternen nach der Zeit; mit 10 Jahren fünf Aufgaben, 70 s, Ziffern und
/// die letzte Aufgabe mit 2 €.
void main() {
  final los = find.byKey(const Key('uhr_los'));
  final belohnung = find.byKey(const Key('belohnung'));

  /// Öffnet den Fleißstern wie ein Kind: Spielstand mit allen Orten der
  /// Welten vor dem Fleißstern geschafft → App startet in der Spielwelt →
  /// Fleißstern antippen. Liefert die Fakes von Sprachausgabe und Sound.
  Future<({FakeSpeechService sprache, FakeSoundService sound})> sternOeffnen(
    WidgetTester tester, {
    int alter = 7,
  }) async {
    final persistenz = InMemoryPersistence();
    final sprache = FakeSpeechService();
    final sound = FakeSoundService();
    final stand = GameState(
      persistenz: persistenz,
      alter: alter,
      fortschritt: {
        for (final welt in WeltId.values.take(WeltId.fleissStern.index))
          welt: {
            for (final ort in WeltKatalog.orte(welt))
              ort: const OrtFortschritt(geschafft: true, sterne: 3),
          },
      },
    );
    await stand.charakterErstellen(const Character());
    await tester.pumpWidget(
      MuenzRaketeApp(
        sound: sound,
        sprache: sprache,
        persistenz: persistenz,
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('planet_fleissStern')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    return (sprache: sprache, sound: sound);
  }

  /// Öffnet die Fleiß-Uhr wie ein Kind: Kachel (ohne Schloss) antippen.
  Future<({FakeSpeechService sprache, FakeSoundService sound})> uhrOeffnen(
    WidgetTester tester, {
    int alter = 7,
  }) async {
    final dienste = await sternOeffnen(tester, alter: alter);
    final kachel = find.byKey(const Key('ort_karte_fleissUhr'));
    expect(kachel, findsOneWidget, reason: 'Der Fleißstern zeigt die Kachel der Fleiß-Uhr.');
    expect(
      find.descendant(of: kachel, matching: find.byKey(const Key('ort_schloss'))),
      findsNothing,
      reason: 'Die Kachel der Fleiß-Uhr trägt kein Schloss – das Spiel ist offen.',
    );
    await tester.tap(kachel);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ort_screen_fleissUhr')),
      findsOneWidget,
      reason: 'Die Kachel öffnet die Fleiß-Uhr.',
    );
    return dienste;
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
      reason: '$wo: Kosmos Satz in der Sprechblase ist nicht gekürzt (${zeilenVon(absatz)} Zeilen).',
    );
  }

  /// Kosmo hat genau einen neuen Satz gesagt: [satz] ist an die
  /// Sprachausgabe gegangen und steht vollständig in der Blase.
  void pruefeKosmo(
    WidgetTester tester,
    FakeSpeechService sprache,
    int zuvor,
    String satz,
    String wo,
  ) {
    expect(sprache.aufrufe.length, zuvor + 1, reason: '$wo: Kosmo sagt einen Satz.');
    expect(sprache.aufrufe.last, satz, reason: '$wo: Kosmo sagt: „$satz“');
    expect(find.text(satz), findsOneWidget, reason: '$wo: Derselbe Satz steht in der Blase.');
    pruefeBlase(tester, wo);
  }

  Future<void> tippen(WidgetTester tester, Finder ziel) async {
    await tester.tap(ziel);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Lässt die Uhr [sekunden] Sekunden in Sekundenschritten laufen.
  Future<void> uhrLaufen(WidgetTester tester, int sekunden) async {
    for (var s = 0; s < sekunden; s++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Lohn im Topf als Summe der Münzen der Reihe `uhr_lohn` (Cent).
  int lohnCent(WidgetTester tester) {
    var summe = 0;
    for (var i = 0; ; i++) {
      final muenze = find.descendant(
        of: find.byKey(const Key('uhr_lohn')),
        matching: find.byKey(Key('muenz_$i')),
      );
      if (muenze.evaluate().isEmpty) break;
      summe += tester.widget<GeldStueckWidget>(muenze).cent;
    }
    return summe;
  }

  /// Die Ziffer der Lohn-Reihe (`null`, wenn keine steht).
  String? lohnZiffer(WidgetTester tester) {
    final texte = find
        .descendant(
          of: find.byKey(const Key('uhr_lohn')),
          matching: find.byKey(const Key('muenz_reihe_ziffer')),
        )
        .evaluate();
    return texte.isEmpty ? null : (texte.first.widget as Text).data;
  }

  /// Der Stand der Uhr: vergangene Sekunden, Limit und Füllstand des Bogens.
  UhrAnzeige uhr(WidgetTester tester) => tester.widget<UhrAnzeige>(find.byType(UhrAnzeige));
  double bogen(WidgetTester tester) =>
      tester.widget<CircularProgressIndicator>(find.byKey(UhrAnzeige.bogenSchluessel)).value!;

  /// Das Stück [i] der Lohn-Reihe einer Karte (`uhr_karte_lohn_$i`).
  int? kartenStueck(WidgetTester tester, int karte, int i) {
    final f = find.descendant(
      of: find.byKey(Key('uhr_karte_lohn_$karte')),
      matching: find.byKey(Key('muenz_$i')),
    );
    return f.evaluate().isEmpty ? null : tester.widget<GeldStueckWidget>(f).cent;
  }

  /// Die Tippflächen der aktuellen Phase, die gerade angetippt werden können
  /// (treffbar): Zurück-Kreis, „Los!“ / „Nochmal“, die wählbaren Karten.
  Map<String, Finder> treffbare(WidgetTester tester) {
    final felder = <String, Finder>{};
    if (belohnung.evaluate().isEmpty) {
      felder['Zurück'] = find.byKey(const Key('spiel_zurueck_button'));
    }
    void ergaenze(String name) {
      final f = find.byKey(Key(name));
      if (f.evaluate().isNotEmpty && f.hitTestable().evaluate().isNotEmpty) {
        felder[name] = f;
      }
    }
    ergaenze('uhr_los');
    ergaenze('uhr_nochmal');
    for (var i = 0; i < 5; i++) {
      ergaenze('uhr_karte_fläche_$i');
    }
    return felder;
  }

  /// Alle Flächen der aktuellen Phase, auch die gerade gesperrten (Karten im
  /// Intro, erledigte Karten, Karten während einer Arbeit): für Größe und
  /// Überlappung – dazu Topf und Uhr, die keine Touch-Ziele sind, aber
  /// nichts verdecken dürfen.
  Map<String, Finder> flaechen(WidgetTester tester) {
    final felder = Map<String, Finder>.of(treffbare(tester));
    void ergaenze(String name) {
      final f = find.byKey(Key(name));
      if (f.evaluate().isNotEmpty) felder.putIfAbsent(name, () => f);
    }
    for (var i = 0; i < 5; i++) {
      ergaenze('uhr_karte_fläche_$i');
    }
    ergaenze('uhr_lohntopf');
    return felder;
  }

  /// Prüft die harten Layout-Regeln der aktuellen Phase: alle Flächen
  /// ≥ 48 dp, die treffbaren an der Mitte treffbar, keine Überlappung,
  /// Kosmos Satz passt.
  void pruefeLayout(WidgetTester tester, String wo) {
    final alle = flaechen(tester);
    for (final eintrag in alle.entries) {
      expect(eintrag.value, findsOneWidget, reason: '$wo, ${eintrag.key}: steht einmal da.');
      final rect = tester.getRect(eintrag.value);
      expect(
        rect.width >= AppTouch.min && rect.height >= AppTouch.min,
        isTrue,
        reason: '$wo, ${eintrag.key}: Die Fläche ist ≥ 48 dp ($rect).',
      );
    }
    for (final eintrag in treffbare(tester).entries) {
      expect(eintrag.value.hitTestable(), findsOneWidget, reason: '$wo, ${eintrag.key}: treffbar.');
    }
    pruefeKeineUeberlappung(tester, interaktiv: alle);
    pruefeBlase(tester, wo);
  }

  /// Der Lohn im Topf, gelesen und mit Ziffer (ab Stufe 3) verglichen.
  void pruefeLohn(WidgetTester tester, int cent, {required bool stufe3, required String wo}) {
    expect(lohnCent(tester), cent, reason: '$wo: Im Topf liegen $cent Cent.');
    final ziffer = lohnZiffer(tester);
    if (stufe3) {
      expect(ziffer, isNotNull, reason: '$wo: Ab Stufe 3 steht der Lohn als Ziffer daneben.');
    } else {
      expect(ziffer, isNull, reason: '$wo: Bis Stufe 2 gibt es keine Ziffer.');
    }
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

  /// Asset-Pfade aller Bilder in [bereich] (ohne Doppelte), ohne die
  /// App-Symbole (Schloss, Haken, Sterne …) – nur die Piktogramme.
  Set<String> assetNamenIn(Finder bereich) => {
    for (final e in find.descendant(of: bereich, matching: find.byType(Image)).evaluate())
      ((e.widget as Image).image as AssetImage).assetName,
  }.where((pfad) => !pfad.contains('/symbole/')).toSet();

  // -------------------------------------------------------------------------
  // AK1, AK3: Mit 7 Jahren durch die Runde – auf beiden Tablets.
  // -------------------------------------------------------------------------

  for (final (name: groessenName, groesse: groesse) in zielAufloesungen) {
    final wo = 'Fleiß-Uhr auf $groessenName';
    testWidgets(
      'Fleiß-Uhr auf $groessenName: Mit 7 Jahren erklärt Kosmo den Ort, „Los!“ startet die Uhr (90 s, Kreisbogen füllt sich); jede angetippte Aufgabe zeigt ihren Ring, bringt Haken und 1 € in den Topf (1 € → 2 € → 3 €), Kosmo nennt den Lohn; drei Aufgaben → Belohnung „Alle Aufgaben geschafft!“ mit 3 Sternen; „Weiter“ führt zum Fleißstern mit Häkchen, Zinsinsel gesperrt; ohne Lesen, alle Touch-Ziele ≥ 48 dp, nichts überlappt, Kosmos Sätze passen in die Blase (AK1, AK2, AK3)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, groesse);
        final dienste = await uhrOeffnen(tester);
        final sprache = dienste.sprache;
        final stand = ZustandScope.of(tester.element(find.byKey(const Key('ort_screen_fleissUhr'))));
        final sterneDavor = stand.sterne;
        final geldDavor = stand.taschengeldCent;

        // Intro: drei Karten mit Bildern, nicht wählbar; Uhr auf null; Kosmo erklärt.
        pruefeKosmo(tester, sprache, sprache.aufrufe.length - 1, KosmoTexte.uhrAnleitung, '$wo, Intro');
        expect(los, findsOneWidget);
        expect(find.byKey(UhrAnzeige.schluessel), findsOneWidget, reason: '$wo, Intro: Die einfache Uhr steht im Topf.');
        expect(uhr(tester).limit.inSeconds, 90, reason: '$wo, Intro: Stufe 1 – 90 Sekunden.');
        expect(uhr(tester).vergangene, 0);
        expect(bogen(tester), 0.0, reason: '$wo, Intro: Der Kreisbogen ist leer.');
        expect(find.byKey(UhrAnzeige.zifferSchluessel), findsNothing, reason: '$wo, Intro: Bis Stufe 2 keine Sekunden-Ziffer.');
        for (var i = 0; i < 3; i++) {
          expect(find.byKey(Key('uhr_karte_$i')), findsOneWidget, reason: '$wo, Intro: Karte $i steht da.');
          expect(
            assetNamenIn(find.byKey(Key('uhr_karte_bild_$i'))),
            {FleissUhrScreen.aufgaben[i].bild},
            reason: '$wo, Intro: Karte $i zeigt ihr Aufgaben-Bild (ohne Lesen).',
          );
          expect(
            find.byKey(Key('uhr_karte_fläche_$i')).hitTestable(),
            findsNothing,
            reason: '$wo, Intro: Karte $i ist noch nicht wählbar.',
          );
          expect(kartenStueck(tester, i, 0), 100, reason: '$wo, Intro: Karte $i zeigt ihren Lohn als 1-€-Stück.');
        }
        expect(find.byKey(const Key('uhr_karte_3')), findsNothing, reason: '$wo, Intro: Stufe 1 – drei Aufgaben.');
        expect(find.byKey(const Key('uhr_karte_haken_0')), findsNothing);
        expect(find.byType(TextField), findsNothing, reason: '$wo: Kein Textfeld – das Kind tippt nur.');
        pruefeLohn(tester, 0, stufe3: false, wo: '$wo, Intro');
        pruefeLayout(tester, '$wo, Intro');

        // „Los!“ → die Uhr läuft.
        var zuvor = sprache.aufrufe.length;
        await tippen(tester, los);
        expect(los, findsNothing);
        pruefeKosmo(tester, sprache, zuvor, KosmoTexte.uhrLos, '$wo, Los');
        for (var i = 0; i < 3; i++) {
          expect(
            find.byKey(Key('uhr_karte_fläche_$i')).hitTestable(),
            findsOneWidget,
            reason: '$wo, Los: Karte $i ist wählbar.',
          );
        }
        // Eine Sekunde später: der Bogen ist ein Stück gefüllt.
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(uhr(tester).vergangene, greaterThanOrEqualTo(1), reason: '$wo: Die Uhr läuft.');
        expect(bogen(tester), closeTo(uhr(tester).vergangene / 90, 0.01));
        pruefeLayout(tester, '$wo, Laufend');

        // Erste Aufgabe: Ring, andere Karten warten; nach 2 s Haken und 1 €.
        final davor = uhr(tester).vergangene;
        zuvor = sprache.aufrufe.length;
        await tester.tap(find.byKey(const Key('uhr_karte_fläche_0')));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('uhr_karte_aktion_0')), findsOneWidget, reason: '$wo, Arbeit: Der Ring zeigt die laufende Arbeit.');
        expect(find.byKey(const Key('uhr_karte_haken_0')), findsNothing, reason: '$wo, Arbeit: Noch kein Haken.');
        for (var i = 1; i < 3; i++) {
          expect(
            find.byKey(Key('uhr_karte_fläche_$i')).hitTestable(),
            findsNothing,
            reason: '$wo, Arbeit: Karte $i wartet – eine Arbeit nach der anderen.',
          );
        }
        expect(
          tester.widget<SymbolBild>(find.byKey(const Key('uhr_fortschritt_0'))).symbol,
          Symbol.tippen,
          reason: '$wo, Arbeit: Der Fortschritt zeigt die Tipphand an der laufenden Karte.',
        );
        pruefeLayout(tester, '$wo, Arbeit');
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('uhr_karte_aktion_0')), findsNothing, reason: '$wo, Karte 0: Der Ring ist weg.');
        expect(find.byKey(const Key('uhr_karte_haken_0')), findsOneWidget, reason: '$wo, Karte 0: Der Haken steht.');
        pruefeLohn(tester, 100, stufe3: false, wo: '$wo, Karte 0');
        pruefeKosmo(tester, sprache, zuvor, KosmoTexte.uhrAufgabeFertig(100), '$wo, Karte 0');
        expect(
          uhr(tester).vergangene - davor,
          greaterThanOrEqualTo(FleissUhrScreen.aktionsDauer.inSeconds),
          reason: '$wo, Karte 0: Die Arbeit hat Zeit gekostet – die Uhr ist weitergelaufen.',
        );
        expect(
          tester.widget<SymbolBild>(find.byKey(const Key('uhr_fortschritt_0'))).symbol,
          Symbol.haken,
          reason: '$wo, Karte 0: Der Fortschritt zeigt den Haken.',
        );
        expect(
          find.byKey(const Key('uhr_karte_fläche_0')).hitTestable(),
          findsNothing,
          reason: '$wo, Karte 0: Erledigte Karten sind nicht mehr wählbar.',
        );
        pruefeLayout(tester, '$wo, Karte 0');

        // Zweite und dritte Aufgabe (die letzte mit dem Erfolgssatz).
        for (final i in [1, 2]) {
          zuvor = sprache.aufrufe.length;
          await tippen(tester, find.byKey(Key('uhr_karte_fläche_$i')));
          expect(find.byKey(Key('uhr_karte_haken_$i')), findsOneWidget, reason: '$wo, Karte $i: Der Haken steht.');
          pruefeLohn(tester, 100 * (i + 1), stufe3: false, wo: '$wo, Karte $i');
          pruefeLayout(tester, '$wo, Karte $i');
        }

        // Fertig: Belohnung, die Uhr steht.
        expect(belohnung, findsOneWidget, reason: '$wo, Fertig: Die Belohnung steht.');
        expect(find.text('Alle Aufgaben geschafft!'), findsOneWidget);
        expect(find.byKey(const Key('uhr_abzeichen')), findsOneWidget);
        expect(belohnungsSterne(tester), 3, reason: '$wo, Fertig: Viel Zeit übrig – drei Sterne.');
        pruefeKosmo(tester, sprache, zuvor, KosmoTexte.uhrFertig, '$wo, Fertig');
        pruefeLohn(tester, 300, stufe3: false, wo: '$wo, Fertig');
        final standFertig = uhr(tester).vergangene;
        await uhrLaufen(tester, 5);
        expect(uhr(tester).vergangene, standFertig, reason: '$wo, Fertig: Nach dem Erfolg steht die Uhr.');
        final ort = stand.ortFortschritt(WeltId.fleissStern, FleissUhrOrt.idWert);
        expect(ort.geschafft, isTrue, reason: '$wo, Fertig: Der Ort ist im Spielstand geschafft.');
        expect(ort.sterne, 3);
        expect(stand.sterne, sterneDavor + 3, reason: '$wo, Fertig: Die Sterne des Orts zählen im Spielstand.');
        expect(stand.taschengeldCent, geldDavor + FleissUhrScreen.belohnungCent);
        for (final name in ['belohnung_nochmal_button', 'belohnung_weiter_button']) {
          pruefeZiel(tester, find.byKey(Key(name)), '$wo, Belohnung $name');
        }
        pruefeKeineUeberlappung(tester, interaktiv: {
          'Nochmal': find.byKey(const Key('belohnung_nochmal_button')),
          'Weiter': find.byKey(const Key('belohnung_weiter_button')),
        });

        // „Weiter“ → Fleißstern mit Häkchen.
        await tippen(tester, find.byKey(const Key('belohnung_weiter_button')));
        expect(find.byKey(const Key('ort_screen_fleissUhr')), findsNothing);
        expect(find.text('Fleißstern'), findsOneWidget, reason: '$wo, Weiter: zurück auf dem Fleißstern.');
        expect(
          find.descendant(of: find.byKey(const Key('ort_karte_fleissUhr')), matching: find.byKey(const Key('ort_haken'))),
          findsOneWidget,
          reason: '$wo, Weiter: Die Fleiß-Uhr-Kachel trägt ihr Häkchen.',
        );
        expect(
          find.byKey(const Key('planet_gesperrt_zinsinsel')),
          findsOneWidget,
          reason: '$wo, Weiter: Die Zinsinsel bleibt gesperrt – der Limonadenstand fehlt noch.',
        );
        waechter.pruefen();
      },
    );
  }

  // -------------------------------------------------------------------------
  // AK2, AK3: Mit 9 Jahren – vier Aufgaben, 80 s, volle Uhr während einer
  // Arbeit („Nochmal“, Lohn bleibt), neue Runde mit zwei Sternen.
  // -------------------------------------------------------------------------

  testWidgets(
    'Fleiß-Uhr mit 9 Jahren auf dem Fire HD 10: vier Aufgaben, 80 Sekunden, Lohn 4 € in vier 1-€-Stücken ohne Ziffer; die Uhr tickt bei 20 und 40 Sekunden; läuft sie während einer Arbeit voll, zählt die Arbeit nicht, Kosmo bietet „Nochmal“ an und der Lohn bleibt; „Nochmal“ startet eine neue Runde (leerer Topf, Uhr auf null, „Los!“), mit 41 s vergangen gibt es zwei Sterne; „Nochmal“ in der Belohnung beginnt wieder von vorn (AK1, AK2, AK3)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      final dienste = await uhrOeffnen(tester, alter: 9);
      final sprache = dienste.sprache;
      final sound = dienste.sound;

      expect(uhr(tester).limit.inSeconds, 80, reason: 'Stufe 2 – 80 Sekunden.');
      for (var i = 0; i < 4; i++) {
        expect(find.byKey(Key('uhr_karte_$i')), findsOneWidget, reason: 'Vier Aufgaben.');
      }
      expect(find.byKey(const Key('uhr_karte_4')), findsNothing);
      pruefeLayout(tester, '9 Jahre, Intro');

      await tippen(tester, los);
      // Die Uhr tickt bei 20 s (und 40 s): je ein Klick ohne Tipp.
      var klicks = sound.abgespielt.where((e) => e == SoundEffekt.klick).length;
      await uhrLaufen(tester, 20);
      expect(uhr(tester).vergangene, greaterThanOrEqualTo(20));
      expect(
        sound.abgespielt.where((e) => e == SoundEffekt.klick).length,
        klicks + 1,
        reason: '9 Jahre: Die Uhr tickt bei 20 Sekunden (25 %).',
      );
      klicks = sound.abgespielt.where((e) => e == SoundEffekt.klick).length;
      await uhrLaufen(tester, 20);
      expect(
        sound.abgespielt.where((e) => e == SoundEffekt.klick).length,
        klicks + 1,
        reason: '9 Jahre: Die Uhr tickt bei 40 Sekunden (50 %).',
      );
      expect(bogen(tester), greaterThanOrEqualTo(0.5), reason: '9 Jahre: Der Bogen ist mindestens halb voll.');
      pruefeLayout(tester, '9 Jahre, laufende Uhr');

      // Erste Aufgabe erledigen, dann eine Arbeit starten, die die volle Uhr unterbricht.
      await tippen(tester, find.byKey(const Key('uhr_karte_fläche_2')));
      expect(lohnCent(tester), 100);
      pruefeLohn(tester, 100, stufe3: false, wo: '9 Jahre, Karte 2');
      // Die Uhr bis auf eine Sekunde laufen lassen, dann eine Arbeit starten,
      // die die volle Uhr unterbricht (die Glocke kommt vor dem Ende des Rings).
      while (uhr(tester).vergangene < 79) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(uhr(tester).vergangene, 79);
      var zuvor = sprache.aufrufe.length;
      await tester.tap(find.byKey(const Key('uhr_karte_fläche_0')));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('uhr_karte_aktion_0')), findsOneWidget, reason: '9 Jahre: Die zweite Arbeit läuft.');
      pruefeLayout(tester, '9 Jahre, Arbeit');
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('uhr_nochmal')), findsOneWidget, reason: '9 Jahre: Nach der vollen Uhr steht „Nochmal“.');
      expect(sprache.aufrufe.last, KosmoTexte.uhrZeitUm);
      pruefeBlase(tester, '9 Jahre, Zeit um');
      expect(find.byKey(const Key('uhr_karte_aktion_0')), findsNothing, reason: '9 Jahre: Die unterbrochene Arbeit hat keinen Ring mehr.');
      expect(find.byKey(const Key('uhr_karte_haken_0')), findsNothing, reason: '9 Jahre: Die unterbrochene Arbeit zählt nicht.');
      expect(lohnCent(tester), 100, reason: '9 Jahre: Der Lohn der fertigen Aufgabe bleibt im Topf.');
      expect(uhr(tester).vergangene, 80);
      expect(bogen(tester), 1.0, reason: '9 Jahre: Der Bogen ist voll.');
      expect(
        tester.widget<CircularProgressIndicator>(find.byKey(UhrAnzeige.bogenSchluessel)).color,
        AppColors.fehler,
        reason: '9 Jahre: Die volle Uhr ist rot.',
      );
      for (var i = 0; i < 4; i++) {
        expect(
          find.byKey(Key('uhr_karte_fläche_$i')).hitTestable(),
          findsNothing,
          reason: '9 Jahre: Nach Ablauf ist nichts mehr tippbar.',
        );
      }
      pruefeLayout(tester, '9 Jahre, Zeit um');
      expect(sound.hatGespielt(SoundEffekt.hinweis), isTrue, reason: '9 Jahre: Die Glocke am Ende.');

      // „Nochmal“: neue Runde im Intro.
      zuvor = sprache.aufrufe.length;
      await tippen(tester, find.byKey(const Key('uhr_nochmal')));
      pruefeKosmo(tester, sprache, zuvor, KosmoTexte.uhrNochmal, '9 Jahre, Nochmal');
      expect(los, findsOneWidget, reason: '9 Jahre: „Los!“ startet die neue Runde.');
      expect(find.byKey(const Key('uhr_nochmal')), findsNothing);
      pruefeLohn(tester, 0, stufe3: false, wo: '9 Jahre, Nochmal');
      expect(uhr(tester).vergangene, 0, reason: '9 Jahre: Die Uhr steht auf null.');
      expect(bogen(tester), 0.0);
      expect(find.byKey(const Key('uhr_karte_haken_2')), findsNothing, reason: '9 Jahre: Alle Aufgaben sind wieder offen.');
      pruefeLayout(tester, '9 Jahre, Nochmal');

      // Neue Runde: 41 s vergehen, dann alle vier Aufgaben → zwei Sterne.
      await tippen(tester, los);
      while (uhr(tester).vergangene < 41) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(uhr(tester).vergangene, lessThan(80));
      for (var i = 0; i < 4; i++) {
        await tippen(tester, find.byKey(Key('uhr_karte_fläche_$i')));
        pruefeLayout(tester, '9 Jahre, Runde 2 Karte $i');
      }
      expect(belohnung, findsOneWidget);
      final vergangen = uhr(tester).vergangene;
      expect(vergangen, greaterThanOrEqualTo(41), reason: '9 Jahre, Runde 2: Die Zeit ist vergangen, bevor alle Aufgaben fertig wurden.');
      expect(
        belohnungsSterne(tester),
        UhrRegeln.sterneFuerRest(1 - vergangen / 80),
        reason: '9 Jahre, Runde 2: $vergangen s von 80 s vergangen – die Sterne folgen der übrig behaltenen Zeit.',
      );
      expect(belohnungsSterne(tester), lessThan(3), reason: '9 Jahre, Runde 2: Nach 41 s und vier Arbeiten bleibt nicht mehr als die Hälfte der Zeit übrig.');
      pruefeLohn(tester, 400, stufe3: false, wo: '9 Jahre, Runde 2');
      expect(lohnZiffer(tester), isNull, reason: '9 Jahre: kein Ziffer im Topf.');
      pruefeLayout(tester, '9 Jahre, Belohnung');

      // „Nochmal“ in der Belohnung: neue Runde im Intro.
      zuvor = sprache.aufrufe.length;
      await tippen(tester, find.byKey(const Key('belohnung_nochmal_button')));
      expect(belohnung, findsNothing);
      pruefeKosmo(tester, sprache, zuvor, KosmoTexte.uhrNochmal, '9 Jahre, Nochmal in der Belohnung');
      pruefeLohn(tester, 0, stufe3: false, wo: '9 Jahre, Nochmal in der Belohnung');
      expect(uhr(tester).vergangene, 0);
      expect(los, findsOneWidget);
      pruefeLayout(tester, '9 Jahre, Nochmal in der Belohnung');
      waechter.pruefen();
    },
  );

  // -------------------------------------------------------------------------
  // AK2: Mit 10 Jahren – fünf Aufgaben, 70 s, Ziffern, die letzte Aufgabe 2 €.
  // -------------------------------------------------------------------------

  testWidgets(
    'Fleiß-Uhr mit 10 Jahren auf dem Fire HD 10: fünf Aufgaben, 70 Sekunden, die Sekunden als Ziffer neben der Uhr, die letzte Aufgabe mit einer 2-€-Münze und „2 €“; nach allen fünf Aufgaben stehen 6 € mit Ziffer im Topf (AK2, AK3)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      await uhrOeffnen(tester, alter: 10);

      expect(uhr(tester).limit.inSeconds, 70, reason: 'Stufe 3 – 70 Sekunden.');
      expect(find.byKey(UhrAnzeige.zifferSchluessel), findsOneWidget, reason: '10 Jahre: Die Sekunden stehen als Ziffer neben der Uhr.');
      expect(find.text('0'), findsWidgets);
      for (var i = 0; i < 5; i++) {
        expect(find.byKey(Key('uhr_karte_$i')), findsOneWidget, reason: 'Fünf Aufgaben.');
        expect(
          assetNamenIn(find.byKey(Key('uhr_karte_bild_$i'))),
          {FleissUhrScreen.aufgaben[i].bild},
          reason: '10 Jahre: Karte $i zeigt ihr eigenes Bild.',
        );
        expect(
          find.byKey(Key('uhr_karte_lohn_$i')),
          findsOneWidget,
          reason: '10 Jahre: Karte $i zeigt ihren Lohn.',
        );
      }
      expect(kartenStueck(tester, 0, 0), 100);
      expect(kartenStueck(tester, 4, 0), 200, reason: '10 Jahre: Die letzte Aufgabe bringt eine 2-€-Münze.');
      expect(kartenStueck(tester, 4, 1), isNull);
      expect(
        find.descendant(of: find.byKey(const Key('uhr_karte_lohn_4')), matching: find.text('2 €')),
        findsOneWidget,
        reason: '10 Jahre: Ab Stufe 3 steht der Lohn der Karte als Ziffer.',
      );
      final bilder = {for (var i = 0; i < 5; i++) ...assetNamenIn(find.byKey(Key('uhr_karte_bild_$i')))};
      expect(bilder.length, 5, reason: '10 Jahre: Fünf verschiedene Aufgaben-Bilder – ohne Lesen unterscheidbar.');
      pruefeLayout(tester, '10 Jahre, Intro');

      await tippen(tester, los);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(uhr(tester).vergangene, greaterThanOrEqualTo(1));
      expect(
        tester.widget<Text>(find.byKey(UhrAnzeige.zifferSchluessel)).data,
        '${uhr(tester).vergangene}',
        reason: '10 Jahre: Die Ziffer zählt die vergangenen Sekunden.',
      );
      pruefeLayout(tester, '10 Jahre, Laufend');

      for (var i = 0; i < 5; i++) {
        await tippen(tester, find.byKey(Key('uhr_karte_fläche_$i')));
        pruefeLohn(tester, i < 4 ? 100 * (i + 1) : 600, stufe3: true, wo: '10 Jahre, Karte $i');
        pruefeLayout(tester, '10 Jahre, Karte $i');
      }
      expect(lohnZiffer(tester), '6 €');
      expect(belohnung, findsOneWidget);
      expect(belohnungsSterne(tester), 3);
      pruefeLayout(tester, '10 Jahre, Belohnung');
      waechter.pruefen();
    },
  );
}
