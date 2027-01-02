import 'package:flutter/rendering.dart' show RenderAnimatedOpacity, RenderParagraph;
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
import 'package:muenzrakete/ui/screens/places/fleissstern/fleissstern_orte.dart';
import 'package:muenzrakete/ui/screens/places/fleissstern/jobs_screen.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/spiel_uhr.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';
import 'package:muenzrakete/ui/widgets/wackler.dart';

import '../helfer/pruefgroessen.dart';
import 'helpers/ui_checks.dart';

/// Jobs auf dem Fleißstern (Issue „Sechs neue Welten mit 18 Minispielen“,
/// AP10 – Akzeptanzkriterien 1 bis 5; der UI-Test des Screens): Der
/// Fleißstern ist nach dem Schnäppchen-Stern betretbar, Kosmo stellt ihn per
/// Sprachausgabe vor, drei Orte sind ohne Lesen erkennbar (Jobs offen, die
/// Fleiß-Uhr seit AP11 offen, der Limonadenstand mit Schloss); Blumen gießen, Roboter putzen und
/// Pakete sortieren sind ohne Lesen spielbar und bringen Lohn in den Topf;
/// Zeitlimit, Einheiten und Lohn richten sich nach der Altersstufe (Tabelle
/// 1, Spalten 1–3: 60/50/45 s, 3/4/5 Einheiten, 1/1/2 €); die Touch-Ziele
/// sind ≥ 48 dp, nichts überlappt, Kosmos Sätze passen vollständig in die
/// Blase; schafft das Kind alle drei Jobs, feiert die Belohnung den Ort.
///
/// Gespielt wie ein Kind auf beiden Tablet-Größen (1280×800 und 1920×1200):
/// Schnäppchen-Stern geschafft → Fleißstern antippen (Kosmo-Intro) → drei
/// Kacheln, nur „Jobs“ ohne Schloss → Intro mit drei Job-Kacheln (nicht
/// wählbar) und „Los!“ → Wahl → Blumen gießen (drei Knospen, jede angetippte
/// blüht, Lohn 3 €) → Roboter putzen (drei Flecken, jeder weggeputzte
/// verschwindet aus der Szene, Lohn 6 €) → Pakete
/// sortieren (falsche Kiste wackelt, Kosmo erklärt; richtige Kiste nimmt das
/// Paket; Lohn 9 €) → Belohnung „Alle Jobs geschafft!“ mit 2 Sternen →
/// „Weiter“ zum Fleißstern mit Häkchen, Zinsinsel bleibt gesperrt. Dazu mit
/// 9 Jahren vier Einheiten und 4 € je Job, mit 10 Jahren fünf Einheiten, 2 €
/// je Einheit mit Ziffer und drei Kisten; „Nochmal“ in der Belohnung startet
/// ein neues Spiel mit leerem Topf.
void main() {
  final los = find.byKey(const Key('jobs_los'));
  final belohnung = find.byKey(const Key('belohnung'));

  /// Öffnet den Fleißstern wie ein Kind: Spielstand mit allen Orten der
  /// Welten vor dem Fleißstern geschafft → App startet in der Spielwelt →
  /// Fleißstern antippen. Liefert den Fake der Sprachausgabe.
  Future<FakeSpeechService> sternOeffnen(WidgetTester tester, {int alter = 7}) async {
    final persistenz = InMemoryPersistence();
    final sprache = FakeSpeechService();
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
        sound: FakeSoundService(),
        sprache: sprache,
        persistenz: persistenz,
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('planet_fleissStern')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    return sprache;
  }

  /// Öffnet „Jobs“ wie ein Kind: Kachel (ohne Schloss) antippen.
  Future<FakeSpeechService> jobsOeffnen(WidgetTester tester, {int alter = 7}) async {
    final sprache = await sternOeffnen(tester, alter: alter);
    final kachel = find.byKey(const Key('ort_karte_jobs'));
    expect(kachel, findsOneWidget, reason: 'Der Fleißstern zeigt die Kachel von „Jobs“.');
    expect(
      find.descendant(of: kachel, matching: find.byKey(const Key('ort_schloss'))),
      findsNothing,
      reason: 'Die Kachel von „Jobs“ trägt kein Schloss – das Spiel ist offen.',
    );
    await tester.tap(kachel);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ort_screen_jobs')),
      findsOneWidget,
      reason: 'Die Kachel öffnet „Jobs“.',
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

  /// Wie sichtbar das Bild in der Einheit [i] gerade gerendert wird (1 =
  /// voll sichtbar, 0 = unsichtbar): der aktuelle Stand der Einblend-Animation.
  double sichtbarkeit(WidgetTester tester, int i) => tester
      .renderObject<RenderAnimatedOpacity>(
        find.descendant(
          of: find.byKey(Key('jobs_einheit_$i')),
          matching: find.byType(AnimatedOpacity),
        ),
      )
      .opacity
      .value;

  /// Prüft, welche Einheiten (Blumen bzw. Flecken) voll sichtbar sind und
  /// welche nicht: [voll] und [weg] sind die Indizes.
  void pruefeSichtbarkeit(WidgetTester tester, {required List<int> voll, required List<int> weg, required String wo}) {
    for (final i in voll) {
      expect(sichtbarkeit(tester, i), closeTo(1, 0.001), reason: '$wo: Einheit $i ist voll sichtbar.');
    }
    for (final i in weg) {
      expect(sichtbarkeit(tester, i), closeTo(0, 0.001), reason: '$wo: Einheit $i ist nicht mehr zu sehen.');
    }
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

  /// Lohn im Topf als Summe der Münzen der Reihe `jobs_lohn` (Cent).
  int lohnCent(WidgetTester tester) {
    var summe = 0;
    for (var i = 0; ; i++) {
      final muenze = find.descendant(
        of: find.byKey(const Key('jobs_lohn')),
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
          of: find.byKey(const Key('jobs_lohn')),
          matching: find.byKey(const Key('muenz_reihe_ziffer')),
        )
        .evaluate();
    return texte.isEmpty ? null : (texte.first.widget as Text).data;
  }

  /// Die Kisten-Index des Farbpunkts am Paket bzw. an der Kiste [i]: die
  /// Farbe des Punkts ist eine Bereichsfarbe.
  int farbIndex(WidgetTester tester, Key punkt) {
    final container = tester.widget<Container>(find.byKey(punkt));
    final farbe = (container.decoration as BoxDecoration).color!;
    for (var i = 0; i < AppColors.bereiche.length; i++) {
      if (AppColors.bereich(i) == farbe) return i;
    }
    fail('Farbpunkt $punkt hat keine Bereichsfarbe: $farbe');
  }

  /// Die Tippflächen der aktuellen Phase des Jobs-Screens, die gerade
  /// angetippt werden können (treffbar): Zurück-Kreis, „Los!“ / „Nochmal“,
  /// wählbare Job-Kacheln, die nächste Einheit, die Kisten im Spiel.
  Map<String, Finder> treffbare(WidgetTester tester) {
    final felder = <String, Finder>{};
    // In der Feier deckt die Belohnung den Zurück-Kreis ab – dann zählt er
    // nicht als Ziel.
    if (find.byKey(const Key('belohnung')).evaluate().isEmpty) {
      felder['Zurück'] = find.byKey(const Key('spiel_zurueck_button'));
    }
    void ergaenze(String name) {
      final f = find.byKey(Key(name));
      if (f.evaluate().isNotEmpty && f.hitTestable().evaluate().isNotEmpty) {
        felder[name] = f;
      }
    }
    ergaenze('jobs_los');
    ergaenze('jobs_nochmal');
    for (final job in ['blumen', 'roboter', 'pakete']) {
      ergaenze('jobs_kachel_fläche_$job');
    }
    for (var i = 0; i < 6; i++) {
      ergaenze('jobs_einheit_$i');
      ergaenze('jobs_kiste_fläche_$i');
    }
    return felder;
  }

  /// Alle Flächen der aktuellen Phase, auch die gerade gesperrten (Kacheln
  /// im Intro, erledigte Einheiten): für Größe und Überlappung.
  Map<String, Finder> flaechen(WidgetTester tester) {
    final felder = Map<String, Finder>.of(treffbare(tester));
    void ergaenze(String name) {
      final f = find.byKey(Key(name));
      if (f.evaluate().isNotEmpty) felder.putIfAbsent(name, () => f);
    }
    for (final job in ['blumen', 'roboter', 'pakete']) {
      ergaenze('jobs_kachel_fläche_$job');
    }
    for (var i = 0; i < 6; i++) {
      ergaenze('jobs_einheit_$i');
      ergaenze('jobs_kiste_fläche_$i');
    }
    return felder;
  }

  /// Prüft die harten Layout-Regeln der aktuellen Phase: alle Tippflächen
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

  /// Das Zeitlimit der Uhr im Kopf (Sekunden), wie das Widget es trägt.
  int uhrLimit(WidgetTester tester) =>
      tester.widget<SpielUhr>(find.byType(SpielUhr)).limit.inSeconds;

  /// Lässt die Uhr des laufenden Jobs in Sekundenschritten ablaufen.
  Future<void> uhrAblaufen(WidgetTester tester, int sekunden) async {
    for (var s = 0; s < sekunden + 1; s++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Das Stück [i] der Lohn-Reihe `jobs_lohn` (nicht das der Kosmo-Demo).
  Finder stueck(int i) => find.descendant(
    of: find.byKey(const Key('jobs_lohn')),
    matching: find.byKey(Key('muenz_$i')),
  );

  /// Prüft den Lohntopf mit dem aktuellen Lohn: Jedes Stück der Reihe
  /// `jobs_lohn` liegt vollständig in der Topf-Karte, ist höchstens
  /// [JobsScreen.muenzGroesse] groß (die Reihe verkleinert sich, statt
  /// überzulaufen) und mindestens [mindestens] groß (zählbar); die
  /// Fortschritts-Spalte (Balken `jobs_einheiten`) steht in voller Breite
  /// ([JobsScreen.einheitenBreite]) am rechten Rand der Karte.
  void pruefeLohntopf(WidgetTester tester, {required double mindestens, required String wo}) {
    final topf = tester.getRect(find.byKey(const Key('jobs_lohntopf')));
    for (var i = 0; ; i++) {
      final muenze = stueck(i);
      if (muenze.evaluate().isEmpty) break;
      final rect = tester.getRect(muenze);
      expect(
        rect.left >= topf.left - 0.5 &&
            rect.right <= topf.right + 0.5 &&
            rect.top >= topf.top - 0.5 &&
            rect.bottom <= topf.bottom + 0.5,
        isTrue,
        reason: '$wo: Das Stück $i liegt vollständig im Topf ($rect in $topf).',
      );
      expect(rect.width, lessThanOrEqualTo(JobsScreen.muenzGroesse + 0.5),
          reason: '$wo: Das Stück $i ist höchstens ${JobsScreen.muenzGroesse} dp breit ($rect).');
      expect(rect.width, greaterThanOrEqualTo(mindestens),
          reason: '$wo: Das Stück $i ist noch zählbar (≥ $mindestens dp, $rect).');
      expect(rect.height, closeTo(rect.width, 0.5), reason: '$wo: Das Stück $i bleibt rund ($rect).');
    }
    final balken = tester.getRect(find.byKey(const Key('jobs_einheiten')));
    expect(balken.width, closeTo(JobsScreen.einheitenBreite, 0.5),
        reason: '$wo: Der Balken behält seine Breite ($balken).');
    expect(balken.right, lessThanOrEqualTo(topf.right), reason: '$wo: Der Balken liegt im Topf ($balken in $topf).');
    expect(balken.right, greaterThanOrEqualTo(topf.right - AppSpacing.s16 - 2),
        reason: '$wo: Der Balken steht am rechten Rand der Karte ($balken in $topf).');
  }

  // -------------------------------------------------------------------------
  // AK1, AK2, AK5: Fleißstern betreten, Kosmo-Intro, drei Orte.
  // -------------------------------------------------------------------------

  for (final (name: groessenName, groesse: groesse) in zielAufloesungen) {
    final wo = 'Fleißstern auf $groessenName';
    testWidgets(
      'Fleißstern auf $groessenName: Nach dem Schnäppchen-Stern zeigt die Übersicht den freien Planeten, Kosmo stellt ihn per Sprachausgabe vor, die drei Orts-Kacheln tragen verschiedene Bilder ohne Lesen – Jobs, Fleiß-Uhr (seit AP11) und Limonadenstand (seit AP12) ohne Schloss; Tippen auf den Limonadenstand öffnet sein Spiel (AK1, AK2, AK5)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, groesse);
        final sprache = await sternOeffnen(tester);

        expect(
          find.byKey(const Key('planet_gesperrt_fleissStern')),
          findsNothing,
          reason: '$wo: Der Fleißstern ist frei (vier Welten geschafft).',
        );
        pruefeKosmo(tester, sprache, sprache.aufrufe.length - 1, KosmoTexte.weltIntroFleissStern, wo);

        final kacheln = <String, Set<String>>{};
        for (final ort in ['jobs', 'fleissUhr', 'limonadenstand']) {
          final kachel = find.byKey(Key('ort_karte_$ort'));
          expect(kachel, findsOneWidget, reason: '$wo: Die Kachel „$ort“ steht da.');
          kacheln[ort] = assetNamenIn(kachel);
          expect(kacheln[ort], isNotEmpty, reason: '$wo: Die Kachel „$ort“ trägt ein Bild (ohne Lesen erkennbar).');
          pruefeZiel(tester, kachel, '$wo, Kachel $ort');
          final schloss = find.descendant(of: kachel, matching: find.byKey(const Key('ort_schloss')));
          expect(schloss, findsNothing, reason: '$wo: „$ort“ ist offen.');
          if (ort == 'jobs') {
            expect(
              kacheln[ort],
              containsAll([JobsOrt.giesskanneBild, JobsOrt.roboterBild, JobsOrt.paketBild]),
              reason: '$wo: Die Jobs-Kachel zeigt Gießkanne, Roboter und Paket.',
            );
          }
          if (ort == 'fleissUhr') {
            expect(
              kacheln[ort],
              contains(FleissUhrOrt.uhrBild),
              reason: '$wo: Die Fleiß-Uhr-Kachel zeigt die Uhr.',
            );
          }
          if (ort == 'limonadenstand') {
            expect(
              kacheln[ort],
              containsAll([LimonadenstandOrt.krugBild, LimonadenstandOrt.becherBild]),
              reason: '$wo: Die Limonadenstand-Kachel zeigt Krug und Becher.',
            );
          }
        }
        expect(
          kacheln['jobs']!.intersection(kacheln['fleissUhr']!),
          isEmpty,
          reason: '$wo: Jobs und Fleiß-Uhr sind ohne Lesen unterscheidbar.',
        );
        expect(
          kacheln['jobs']!.intersection(kacheln['limonadenstand']!),
          isEmpty,
          reason: '$wo: Jobs und Limonadenstand sind ohne Lesen unterscheidbar.',
        );
        expect(
          kacheln['fleissUhr']!.intersection(kacheln['limonadenstand']!),
          isEmpty,
          reason: '$wo: Fleiß-Uhr und Limonadenstand sind ohne Lesen unterscheidbar.',
        );
        pruefeKeineUeberlappung(tester, interaktiv: {
          for (final ort in ['jobs', 'fleissUhr', 'limonadenstand'])
            ort: find.byKey(Key('ort_karte_$ort')),
        });

        // Der Limonadenstand öffnet sein Spiel; Kosmo erklärt es, der
        // Zurück-Pfeil führt zurück auf den Fleißstern.
        final zuvor = sprache.aufrufe.length;
        await tippen(tester, find.byKey(const Key('ort_karte_limonadenstand')));
        expect(find.byKey(const Key('ort_screen_limonadenstand')), findsOneWidget,
            reason: '$wo: Die Kachel öffnet den Limonadenstand.');
        pruefeKosmo(tester, sprache, zuvor, KosmoTexte.limonadeAnleitung, '$wo, Limonadenstand geöffnet');
        await tippen(tester, find.byKey(const Key('spiel_zurueck_button')));
        expect(find.byKey(const Key('ort_screen_limonadenstand')), findsNothing,
            reason: '$wo: Der Zurück-Pfeil führt zurück.');
        expect(find.text('Fleißstern'), findsOneWidget, reason: '$wo: zurück auf dem Fleißstern.');
        waechter.pruefen();
      },
    );
  }

  // -------------------------------------------------------------------------
  // AK3, AK5: Mit 7 Jahren durch alle drei Jobs.
  // -------------------------------------------------------------------------

  for (final (name: groessenName, groesse: groesse) in zielAufloesungen) {
    final wo = 'Jobs auf $groessenName';
    testWidgets(
      'Jobs auf $groessenName: Mit 7 Jahren erklärt Kosmo den Ort, „Los!“ öffnet die Wahl (drei Kacheln mit Bildern, im Intro nicht wählbar); Blumen gießen (drei Knospen, jede angetippte blüht, Lohn 3 €, Kosmo nennt den Lohn), Roboter putzen (drei Flecken weg, Lohn 6 €), Pakete sortieren (die falsche der zwei Kisten wackelt, Kosmo erklärt den Farbpunkt; die richtige nimmt das Paket; Lohn 9 €) → Belohnung „Alle Jobs geschafft!“ mit 2 Sternen, Kosmo jubelt; „Weiter“ führt zum Fleißstern mit Häkchen, Zinsinsel gesperrt; die Uhr steht bei jedem Job mit 60 Sekunden; ohne Lesen, alle Touch-Ziele ≥ 48 dp, nichts überlappt, Kosmos Sätze passen in die Blase (AK3, AK4, AK5)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, groesse);
        final sprache = await jobsOeffnen(tester);
        final stand = ZustandScope.of(tester.element(find.byKey(const Key('ort_screen_jobs'))));
        final sterneDavor = stand.sterne;
        final geldDavor = stand.taschengeldCent;

        // Intro: drei Kacheln, nicht wählbar; Kosmo erklärt.
        pruefeKosmo(tester, sprache, sprache.aufrufe.length - 1, KosmoTexte.jobsAnleitung, '$wo, Intro');
        expect(los, findsOneWidget);
        expect(find.byKey(const Key('jobs_kachel_fläche_blumen')), findsOneWidget);
        for (final job in ['blumen', 'roboter', 'pakete']) {
          expect(
            find.byKey(Key('jobs_kachel_fläche_$job')).hitTestable(),
            findsNothing,
            reason: '$wo, Intro: Die Kachel „$job“ ist noch nicht wählbar.',
          );
        }
        expect(find.byKey(SpielUhr.schluessel), findsNothing, reason: '$wo, Intro: Noch läuft keine Uhr.');
        expect(find.byType(TextField), findsNothing, reason: '$wo: Kein Textfeld – das Kind tippt nur.');
        pruefeLohn(tester, 0, stufe3: false, wo: '$wo, Intro');
        pruefeLayout(tester, '$wo, Intro');

        // „Los!“ → Wahl.
        var zuvor = sprache.aufrufe.length;
        await tippen(tester, los);
        expect(los, findsNothing);
        pruefeKosmo(tester, sprache, zuvor, KosmoTexte.jobsWaehlen, '$wo, Los');
        for (final job in ['blumen', 'roboter', 'pakete']) {
          expect(
            find.byKey(Key('jobs_kachel_fläche_$job')).hitTestable(),
            findsOneWidget,
            reason: '$wo, Wahl: Die Kachel „$job“ ist wählbar.',
          );
        }
        pruefeLayout(tester, '$wo, Wahl');

        // Blumen gießen.
        zuvor = sprache.aufrufe.length;
        await tippen(tester, find.byKey(const Key('jobs_kachel_fläche_blumen')));
        pruefeKosmo(tester, sprache, zuvor, KosmoTexte.jobsBlumenAnleitung, '$wo, Blumen Start');
        expect(find.byKey(const Key('jobs_szene_blumen')), findsOneWidget);
        expect(find.byKey(SpielUhr.schluessel), findsOneWidget, reason: '$wo: Die Uhr läuft während des Jobs.');
        expect(uhrLimit(tester), 60, reason: '$wo, Blumen: Stufe 1 – 60 Sekunden.');
        for (var i = 0; i < 3; i++) {
          expect(find.byKey(Key('jobs_einheit_$i')), findsOneWidget, reason: '$wo, Blumen: Drei Blumen.');
        }
        expect(find.byKey(const Key('jobs_einheit_3')), findsNothing);
        for (var i = 1; i < 3; i++) {
          expect(
            find.byKey(Key('jobs_einheit_$i')).hitTestable(),
            findsNothing,
            reason: '$wo, Blumen: Nur die nächste Blume ist tippbar (Reihenfolge von links).',
          );
        }
        // Knospen stehen gedämpft da (Blumen-Logik: Knospe gedämpft → Blüte hell).
        for (var i = 0; i < 3; i++) {
          expect(
            sichtbarkeit(tester, i),
            closeTo(JobsScreen.offenOpazitaet, 0.001),
            reason: '$wo, Blumen Start: Knospe $i ist gedämpft.',
          );
        }
        pruefeLayout(tester, '$wo, Blumen Start');
        for (var i = 0; i < 3; i++) {
          zuvor = sprache.aufrufe.length;
          await tippen(tester, find.byKey(Key('jobs_einheit_$i')));
          pruefeLohn(tester, 100 * (i + 1), stufe3: false, wo: '$wo, Blume $i');
          expect(
            tester.widget<SymbolBild>(find.byKey(Key('jobs_einheit_stern_$i'))).symbol,
            Symbol.haken,
            reason: '$wo, Blume $i: Der Fortschritt zeigt den Haken.',
          );
          if (i < 2) {
            // Die gegossene Blume blüht hell, die Knospen dahinter bleiben gedämpft
            // (Blumen-Logik: Knospe gedämpft → Blüte hell).
            pruefeSichtbarkeit(tester, voll: List.generate(i + 1, (j) => j), weg: const [], wo: '$wo, Blume $i');
            for (var j = i + 1; j < 3; j++) {
              expect(
                sichtbarkeit(tester, j),
                closeTo(JobsScreen.offenOpazitaet, 0.001),
                reason: '$wo, Blume $i: Knospe $j bleibt gedämpft.',
              );
            }
            expect(sprache.aufrufe.length, zuvor, reason: '$wo, Blume $i: Kosmo schweigt während der Arbeit.');
            pruefeLayout(tester, '$wo, Blume $i');
          }
        }
        // Job fertig: zurück in der Wahl, Haken auf der Kachel, Kosmo nennt den Lohn.
        pruefeKosmo(tester, sprache, zuvor, KosmoTexte.jobsJobGeschafft(300), '$wo, Blumen fertig');
        expect(find.byKey(const Key('jobs_kachel_haken_blumen')), findsOneWidget);
        expect(
          find.byKey(const Key('jobs_kachel_fläche_blumen')).hitTestable(),
          findsNothing,
          reason: '$wo: Der erledigte Job ist nicht mehr wählbar.',
        );
        expect(find.byKey(SpielUhr.schluessel), findsNothing, reason: '$wo: Zwischen den Jobs steht keine Uhr.');
        expect(
          tester.widget<SymbolBild>(find.byKey(const Key('jobs_fortschritt_0'))).symbol,
          Symbol.stern,
          reason: '$wo: Der Chip zeigt den ersten Stern.',
        );
        pruefeLayout(tester, '$wo, Blumen fertig');

        // Roboter putzen.
        zuvor = sprache.aufrufe.length;
        await tippen(tester, find.byKey(const Key('jobs_kachel_fläche_roboter')));
        pruefeKosmo(tester, sprache, zuvor, KosmoTexte.jobsRoboterAnleitung, '$wo, Roboter Start');
        expect(find.byKey(const Key('jobs_szene_roboter')), findsOneWidget);
        expect(
          assetNamenIn(find.byKey(const Key('jobs_roboter_bild'))),
          {JobsScreen.roboterBild},
          reason: '$wo: Der Roboter steht da.',
        );
        expect(
          assetNamenIn(find.byKey(const Key('jobs_einheit_0'))),
          {JobsScreen.fleckBild},
          reason: '$wo: Der Fleck ist ohne Lesen erkennbar.',
        );
        // Alle drei Flecken stehen voll sichtbar da (nicht gedämpft wie Knospen).
        pruefeSichtbarkeit(tester, voll: [0, 1, 2], weg: const [], wo: '$wo, Roboter Start');
        pruefeLayout(tester, '$wo, Roboter Start');
        for (var i = 0; i < 3; i++) {
          zuvor = sprache.aufrufe.length;
          await tippen(tester, find.byKey(Key('jobs_einheit_$i')));
          pruefeLohn(tester, 300 + 100 * (i + 1), stufe3: false, wo: '$wo, Fleck $i');
          expect(
            tester.widget<SymbolBild>(find.byKey(Key('jobs_einheit_stern_$i'))).symbol,
            Symbol.haken,
            reason: '$wo, Fleck $i: Der Fortschritt zeigt den Haken.',
          );
          if (i < 2) {
            // Der weggeputzte Fleck ist aus der Szene verschwunden, die offenen
            // stehen weiter voll da – der Fortschritt ist ohne Lesen zu sehen.
            pruefeSichtbarkeit(
              tester,
              voll: [for (var j = i + 1; j < 3; j++) j],
              weg: [for (var j = 0; j <= i; j++) j],
              wo: '$wo, Fleck $i',
            );
            expect(
              find.byKey(Key('jobs_einheit_$i')).hitTestable(),
              findsNothing,
              reason: '$wo, Fleck $i: Der weggeputzte Fleck ist nicht mehr tippbar.',
            );
            expect(sprache.aufrufe.length, zuvor, reason: '$wo, Fleck $i: Kosmo schweigt während der Arbeit.');
            pruefeLayout(tester, '$wo, Fleck $i');
          }
        }
        pruefeKosmo(tester, sprache, zuvor, KosmoTexte.jobsJobGeschafft(600), '$wo, Roboter fertig');
        expect(find.byKey(const Key('jobs_kachel_haken_roboter')), findsOneWidget);
        pruefeLayout(tester, '$wo, Roboter fertig');

        // Pakete sortieren: erst die falsche Kiste.
        zuvor = sprache.aufrufe.length;
        await tippen(tester, find.byKey(const Key('jobs_kachel_fläche_pakete')));
        pruefeKosmo(tester, sprache, zuvor, KosmoTexte.jobsPaketeAnleitung, '$wo, Pakete Start');
        expect(find.byKey(const Key('jobs_szene_pakete')), findsOneWidget);
        expect(find.byKey(const Key('jobs_paket')), findsOneWidget);
        expect(find.byKey(const Key('jobs_kiste_0')), findsOneWidget);
        expect(find.byKey(const Key('jobs_kiste_1')), findsOneWidget);
        expect(find.byKey(const Key('jobs_kiste_2')), findsNothing, reason: '$wo: Stufe 1 – zwei Kisten.');
        final paket = farbIndex(tester, const Key('jobs_paket_farbe'));
        final kistenFarben = [for (var i = 0; i < 2; i++) farbIndex(tester, Key('jobs_kiste_farbe_$i'))];
        expect(kistenFarben, isNotNull);
        expect(kistenFarben.toSet().length, 2, reason: '$wo: Die Kisten tragen verschiedene Farbpunkte.');
        expect(kistenFarben, contains(paket), reason: '$wo: Eine Kiste hat den Farbpunkt des Pakets.');
        pruefeLayout(tester, '$wo, Pakete Start');

        final falsche = kistenFarben.indexWhere((f) => f != paket);
        zuvor = sprache.aufrufe.length;
        await tippen(tester, find.byKey(Key('jobs_kiste_fläche_$falsche')));
        pruefeKosmo(tester, sprache, zuvor, KosmoTexte.jobsPaketFalsch, '$wo, falsche Kiste');
        expect(
          tester.widget<Wackler>(find.byKey(Key('jobs_kiste_wackler_$falsche'))).nr,
          1,
          reason: '$wo: Die falsche Kiste wackelt.',
        );
        expect(lohnCent(tester), 600, reason: '$wo: Der Fehlversuch bringt keinen Lohn.');
        expect(farbIndex(tester, const Key('jobs_paket_farbe')), paket, reason: '$wo: Dasselbe Paket, noch einmal.');
        pruefeLayout(tester, '$wo, falsche Kiste');

        // Die drei Pakete richtig.
        for (var i = 0; i < 3; i++) {
          zuvor = sprache.aufrufe.length;
          final farbe = farbIndex(tester, const Key('jobs_paket_farbe'));
          await tippen(tester, find.byKey(Key('jobs_kiste_fläche_$farbe')));
          pruefeLohn(tester, 700 + 100 * i, stufe3: false, wo: '$wo, Paket $i');
          if (i < 2) {
            expect(sprache.aufrufe.length, zuvor, reason: '$wo, Paket $i: Kosmo schweigt während der Arbeit.');
            expect(
              tester.widget<Wackler>(find.byKey(Key('jobs_kiste_wackler_$falsche'))).nr,
              0,
              reason: '$wo, Paket $i: Nach dem richtigen Paket wackelt nichts mehr.',
            );
            pruefeLayout(tester, '$wo, Paket $i');
          }
        }

        // Fertig: Belohnung.
        expect(belohnung, findsOneWidget, reason: '$wo, Fertig: Die Belohnung steht.');
        expect(find.text('Alle Jobs geschafft!'), findsOneWidget);
        expect(find.byKey(const Key('jobs_abzeichen')), findsOneWidget);
        expect(belohnungsSterne(tester), 2, reason: '$wo, Fertig: Ein Fehlversuch – zwei Sterne.');
        pruefeKosmo(tester, sprache, zuvor, KosmoTexte.jobsFertig, '$wo, Fertig');
        pruefeLohn(tester, 900, stufe3: false, wo: '$wo, Fertig');
        final ort = stand.ortFortschritt(WeltId.fleissStern, JobsOrt.idWert);
        expect(ort.geschafft, isTrue, reason: '$wo, Fertig: Der Ort ist im Spielstand geschafft.');
        expect(ort.sterne, 2);
        expect(stand.sterne, sterneDavor + 2, reason: '$wo, Fertig: Die Sterne des Orts zählen im Spielstand.');
        expect(stand.taschengeldCent, geldDavor + JobsScreen.belohnungCent);
        pruefeLayout(tester, '$wo, Belohnung');
        for (final name in ['belohnung_nochmal_button', 'belohnung_weiter_button']) {
          pruefeZiel(tester, find.byKey(Key(name)), '$wo, Belohnung $name');
        }
        pruefeKeineUeberlappung(tester, interaktiv: {
          'Nochmal': find.byKey(const Key('belohnung_nochmal_button')),
          'Weiter': find.byKey(const Key('belohnung_weiter_button')),
        });

        // „Weiter“ → Fleißstern mit Häkchen.
        await tippen(tester, find.byKey(const Key('belohnung_weiter_button')));
        expect(find.byKey(const Key('ort_screen_jobs')), findsNothing);
        expect(find.text('Fleißstern'), findsOneWidget, reason: '$wo, Weiter: zurück auf dem Fleißstern.');
        expect(
          find.descendant(of: find.byKey(const Key('ort_karte_jobs')), matching: find.byKey(const Key('ort_haken'))),
          findsOneWidget,
          reason: '$wo, Weiter: Die Jobs-Kachel trägt ihr Häkchen.',
        );
        expect(
          find.byKey(const Key('planet_gesperrt_zinsinsel')),
          findsOneWidget,
          reason: '$wo, Weiter: Die Zinsinsel bleibt gesperrt – Fleiß-Uhr und Limonadenstand fehlen noch.',
        );
        waechter.pruefen();
      },
    );
  }

  // -------------------------------------------------------------------------
  // AK4: Altersstufen – 9 Jahre (4 Einheiten, 4 € je Job) und 10 Jahre
  // (5 Einheiten, 2 € je Einheit mit Ziffer, drei Kisten); Nochmal.
  // -------------------------------------------------------------------------

  testWidgets(
      'Jobs mit 9 Jahren auf dem Fire HD 10: 50 Sekunden je Job, vier Blumen, Lohn 4 € in vier 1-€-Stücken ohne Ziffer; „Nochmal“ in der Belohnung startet ein neues Spiel mit leerem Topf (AK4)',
      (tester) async {
    final waechter = LayoutWaechter();
    addTearDown(waechter.stoppen);
    alsAufloesung(tester, querKlein.groesse);
    final sprache = await jobsOeffnen(tester, alter: 9);
    await tippen(tester, los);
    await tippen(tester, find.byKey(const Key('jobs_kachel_fläche_blumen')));
    expect(uhrLimit(tester), 50, reason: 'Stufe 2 – 50 Sekunden.');
    for (var i = 0; i < 4; i++) {
      expect(find.byKey(Key('jobs_einheit_$i')), findsOneWidget, reason: 'Vier Blumen.');
    }
    expect(find.byKey(const Key('jobs_einheit_4')), findsNothing);
    pruefeLayout(tester, '9 Jahre, Blumen');
    for (var i = 0; i < 4; i++) {
      await tippen(tester, find.byKey(Key('jobs_einheit_$i')));
    }
    pruefeLohn(tester, 400, stufe3: false, wo: '9 Jahre, Blumen fertig');
    pruefeLayout(tester, '9 Jahre, Blumen fertig');

    // Roboter.
    await tippen(tester, find.byKey(const Key('jobs_kachel_fläche_roboter')));
    pruefeLayout(tester, '9 Jahre, Roboter');
    for (var i = 0; i < 4; i++) {
      await tippen(tester, find.byKey(Key('jobs_einheit_$i')));
    }
    // Pakete mit drei Kisten.
    await tippen(tester, find.byKey(const Key('jobs_kachel_fläche_pakete')));
    expect(find.byKey(const Key('jobs_kiste_2')), findsOneWidget, reason: 'Stufe 2 – drei Kisten.');
    pruefeLayout(tester, '9 Jahre, Pakete');
    for (var i = 0; i < 4; i++) {
      final farbe = farbIndex(tester, const Key('jobs_paket_farbe'));
      await tippen(tester, find.byKey(Key('jobs_kiste_fläche_$farbe')));
    }
    expect(belohnung, findsOneWidget);
    expect(belohnungsSterne(tester), 3, reason: 'Ohne Fehler – drei Sterne.');
    pruefeLohn(tester, 1200, stufe3: false, wo: '9 Jahre, Fertig');
    pruefeLayout(tester, '9 Jahre, Belohnung');

    // „Nochmal“: neues Spiel, leerer Topf.
    final zuvor = sprache.aufrufe.length;
    await tippen(tester, find.byKey(const Key('belohnung_nochmal_button')));
    expect(belohnung, findsNothing);
    pruefeKosmo(tester, sprache, zuvor, KosmoTexte.jobsWaehlen, '9 Jahre, Nochmal');
    pruefeLohn(tester, 0, stufe3: false, wo: '9 Jahre, Nochmal');
    expect(find.byKey(const Key('jobs_kachel_haken_blumen')), findsNothing, reason: 'Alle Jobs sind wieder offen.');
    for (final job in ['blumen', 'roboter', 'pakete']) {
      expect(find.byKey(Key('jobs_kachel_fläche_$job')).hitTestable(), findsOneWidget);
    }
    pruefeLayout(tester, '9 Jahre, Nochmal');
    waechter.pruefen();
  });

  testWidgets(
      'Jobs mit 10 Jahren auf dem Fire HD 10: 45 Sekunden je Job, fünf Flecken, 2 € je Einheit mit Ziffer im Topf (2 € → 4 € → … → 10 €), drei Kisten (AK4)',
      (tester) async {
    final waechter = LayoutWaechter();
    addTearDown(waechter.stoppen);
    alsAufloesung(tester, querKlein.groesse);
    await jobsOeffnen(tester, alter: 10);
    await tippen(tester, los);
    await tippen(tester, find.byKey(const Key('jobs_kachel_fläche_roboter')));
    expect(uhrLimit(tester), 45, reason: 'Stufe 3 – 45 Sekunden.');
    for (var i = 0; i < 5; i++) {
      expect(find.byKey(Key('jobs_einheit_$i')), findsOneWidget, reason: 'Fünf Flecken.');
    }
    pruefeLayout(tester, '10 Jahre, Roboter');
    for (var i = 0; i < 5; i++) {
      await tippen(tester, find.byKey(Key('jobs_einheit_$i')));
      pruefeLohn(tester, 200 * (i + 1), stufe3: true, wo: '10 Jahre, Fleck $i');
      if (i == 0) {
        expect(lohnZiffer(tester), '2 €', reason: '10 Jahre: Die Ziffer zeigt den ganzen Lohn in Euro.');
      }
    }
    expect(lohnZiffer(tester), '10 €');
    pruefeLayout(tester, '10 Jahre, Roboter fertig');
    await tippen(tester, find.byKey(const Key('jobs_kachel_fläche_pakete')));
    expect(find.byKey(const Key('jobs_kiste_2')), findsOneWidget, reason: 'Stufe 3 – drei Kisten.');
    pruefeLayout(tester, '10 Jahre, Pakete');
    waechter.pruefen();
  });

  // „Nochmal“ nach einer abgelaufenen Uhr: Der Knopf führt zurück zur Wahl.
  testWidgets(
      'Jobs: Läuft die Uhr ab, sagt Kosmo es, „Nochmal“ führt zur Job-Wahl; der Lohn bleibt (AK3)',
      (tester) async {
    final waechter = LayoutWaechter();
    addTearDown(waechter.stoppen);
    alsAufloesung(tester, querKlein.groesse);
    final sprache = await jobsOeffnen(tester);
    await tippen(tester, los);
    await tippen(tester, find.byKey(const Key('jobs_kachel_fläche_blumen')));
    await tippen(tester, find.byKey(const Key('jobs_einheit_0')));
    expect(lohnCent(tester), 100);

    // Die Uhr läuft ab: 60 Sekunden in Sekundenschritten pumpen.
    for (var s = 0; s < 61; s++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('jobs_nochmal')), findsOneWidget, reason: 'Nach Ablauf der Uhr steht „Nochmal“.');
    expect(sprache.aufrufe.last, KosmoTexte.jobsZeitUm);
    pruefeBlase(tester, 'Zeit um');
    expect(lohnCent(tester), 100, reason: 'Der verdiente Lohn bleibt im Topf.');
    expect(
      find.byKey(const Key('jobs_einheit_1')).hitTestable(),
      findsNothing,
      reason: 'Nach Ablauf ist nichts mehr tippbar.',
    );
    pruefeLayout(tester, 'Zeit um');

    final zuvor = sprache.aufrufe.length;
    await tippen(tester, find.byKey(const Key('jobs_nochmal')));
    pruefeKosmo(tester, sprache, zuvor, KosmoTexte.jobsWaehlen, 'Nochmal');
    expect(find.byKey(const Key('jobs_nochmal')), findsNothing);
    expect(find.byKey(const Key('jobs_szene_blumen')), findsNothing, reason: 'Zurück in der Wahl.');
    expect(
      find.byKey(const Key('jobs_kachel_fläche_blumen')).hitTestable(),
      findsOneWidget,
      reason: 'Der abgebrochene Job steht wieder zur Wahl.',
    );
    expect(lohnCent(tester), 100);
    pruefeLayout(tester, 'Nochmal');
    waechter.pruefen();
  });

  // -------------------------------------------------------------------------
  // Nachbesserung zu PR #48 (Test-Befund): Der Lohntopf läuft bei vielen
  // 1-€-Stücken über. Jeder abgebrochene Job lässt seinen Lohn stehen, die
  // Stufen 1–2 zählen jeden Euro als Stück – die Münz-Reihe verkleinert sich
  // jetzt, die Fortschritts-Spalte bleibt in voller Breite am rechten Rand.
  // -------------------------------------------------------------------------

  testWidgets(
    'Jobs mit 9 Jahren auf dem Fire HD 10: Nach einer abgelaufenen Uhr liegen 13 € als dreizehn 1-€-Stücke im Topf – jedes Stück liegt im Topf und bleibt zählbar, der Balken behält seine Breite am rechten Rand, kein Layout-Fehler (AK5)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      await jobsOeffnen(tester, alter: 9);
      await tippen(tester, los);

      // Blumen: 4 €.
      await tippen(tester, find.byKey(const Key('jobs_kachel_fläche_blumen')));
      for (var i = 0; i < 4; i++) {
        await tippen(tester, find.byKey(Key('jobs_einheit_$i')));
      }
      pruefeLohn(tester, 400, stufe3: false, wo: '13 €, nach Blumen');
      pruefeLohntopf(tester, mindestens: JobsScreen.muenzGroesse - 1, wo: '13 €, nach Blumen');

      // Roboter: ein Fleck, dann läuft die Uhr ab – der Lohn bleibt.
      await tippen(tester, find.byKey(const Key('jobs_kachel_fläche_roboter')));
      await tippen(tester, find.byKey(const Key('jobs_einheit_0')));
      await uhrAblaufen(tester, 50);
      expect(find.byKey(const Key('jobs_nochmal')), findsOneWidget);
      pruefeLohn(tester, 500, stufe3: false, wo: '13 €, Zeit um');
      pruefeLayout(tester, '13 €, Zeit um');
      await tippen(tester, find.byKey(const Key('jobs_nochmal')));

      // Roboter nochmal (4 €), Pakete (4 €) → 13 €.
      await tippen(tester, find.byKey(const Key('jobs_kachel_fläche_roboter')));
      for (var i = 0; i < 4; i++) {
        await tippen(tester, find.byKey(Key('jobs_einheit_$i')));
        pruefeLayout(tester, '13 €, Roboter Fleck $i');
      }
      pruefeLohn(tester, 900, stufe3: false, wo: '13 €, nach Roboter');
      pruefeLohntopf(tester, mindestens: JobsScreen.muenzGroesse - 1, wo: '13 €, nach Roboter');
      await tippen(tester, find.byKey(const Key('jobs_kachel_fläche_pakete')));
      for (var i = 0; i < 4; i++) {
        final farbe = farbIndex(tester, const Key('jobs_paket_farbe'));
        await tippen(tester, find.byKey(Key('jobs_kiste_fläche_$farbe')));
        pruefeLayout(tester, '13 €, Paket $i');
      }
      pruefeLohn(tester, 1300, stufe3: false, wo: '13 €, nach Paketen');
      expect(belohnung, findsOneWidget);
      pruefeLayout(tester, '13 €, Belohnung');

      // Dreizehn zählbare Stücke in voller Sichtbarkeit im Topf.
      for (var i = 0; i < 13; i++) {
        expect(stueck(i), findsOneWidget, reason: '13 €: Stück $i steht da.');
      }
      expect(stueck(13), findsNothing, reason: '13 €: genau dreizehn Stücke.');
      pruefeLohntopf(tester, mindestens: 30, wo: '13 € im Topf');
      for (var i = 0; i < 4; i++) {
        final stern = tester.getRect(find.byKey(Key('jobs_einheit_stern_$i')));
        final topf = tester.getRect(find.byKey(const Key('jobs_lohntopf')));
        expect(topf.contains(stern.center), isTrue, reason: '13 €: Das Sternchen $i liegt im Topf ($stern).');
        expect(stern.width, closeTo(JobsScreen.sternchenGroesse, 0.5), reason: '13 €: Das Sternchen $i ist nicht zusammengequetscht ($stern).');
      }
      waechter.pruefen();
    },
  );

  testWidgets(
    'Jobs mit 9 Jahren auf dem Fire HD 10: Dreimal die Uhr ablaufen lassen (9 €) und alle drei Jobs geschafft (12 €) – 21 € im Topf bleiben in Ordnung: die Stücke verkleinert, aber zählbar und im Topf, der Balken in voller Breite, kein Layout-Fehler (AK5)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      await jobsOeffnen(tester, alter: 9);
      await tippen(tester, los);

      // Drei Jobs je drei Einheiten, dann die Uhr ab – 9 € bleiben.
      for (final job in ['blumen', 'roboter', 'pakete']) {
        await tippen(tester, find.byKey(Key('jobs_kachel_fläche_$job')));
        for (var i = 0; i < 3; i++) {
          if (job == 'pakete') {
            final farbe = farbIndex(tester, const Key('jobs_paket_farbe'));
            await tippen(tester, find.byKey(Key('jobs_kiste_fläche_$farbe')));
          } else {
            await tippen(tester, find.byKey(Key('jobs_einheit_$i')));
          }
        }
        await uhrAblaufen(tester, 50);
        expect(find.byKey(const Key('jobs_nochmal')), findsOneWidget, reason: '21 €, $job: Die Uhr ist abgelaufen.');
        pruefeLayout(tester, '21 €, $job Zeit um');
        await tippen(tester, find.byKey(const Key('jobs_nochmal')));
      }
      pruefeLohn(tester, 900, stufe3: false, wo: '21 €, nach drei Uhren');

      // Alle drei Jobs geschafft → 21 €.
      for (final job in ['blumen', 'roboter', 'pakete']) {
        await tippen(tester, find.byKey(Key('jobs_kachel_fläche_$job')));
        for (var i = 0; i < 4; i++) {
          if (job == 'pakete') {
            final farbe = farbIndex(tester, const Key('jobs_paket_farbe'));
            await tippen(tester, find.byKey(Key('jobs_kiste_fläche_$farbe')));
          } else {
            await tippen(tester, find.byKey(Key('jobs_einheit_$i')));
          }
          pruefeLayout(tester, '21 €, $job Schritt $i');
        }
      }
      pruefeLohn(tester, 2100, stufe3: false, wo: '21 €, fertig');
      expect(belohnung, findsOneWidget);
      for (var i = 0; i < 21; i++) {
        expect(stueck(i), findsOneWidget, reason: '21 €: Stück $i steht da.');
      }
      expect(stueck(21), findsNothing, reason: '21 €: genau einundzwanzig Stücke.');
      pruefeLohntopf(tester, mindestens: 16, wo: '21 € im Topf');
      pruefeLayout(tester, '21 €, Belohnung');
      waechter.pruefen();
    },
  );

  // -------------------------------------------------------------------------
  // Sichtprüfung zu PR #48: Die Füllung des Fortschrittsbalkens beginnt links
  // und wächst nach rechts (sie stand mittig im Balken).
  // -------------------------------------------------------------------------

  testWidgets(
    'Jobs: Der Fortschrittsbalken im Lohntopf füllt sich von links nach rechts – nach einem Drittel links ein Drittel gold, nach zwei Dritteln zwei (AK3)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      await jobsOeffnen(tester);
      await tippen(tester, los);
      await tippen(tester, find.byKey(const Key('jobs_kachel_fläche_blumen')));

      double fuellung() => tester.getRect(find.byKey(const Key('jobs_einheiten_fuellung'))).width;
      double balken() => tester.getRect(find.byKey(const Key('jobs_einheiten'))).width;
      double abstandLinks() =>
          tester.getRect(find.byKey(const Key('jobs_einheiten_fuellung'))).left -
          tester.getRect(find.byKey(const Key('jobs_einheiten'))).left;

      expect(abstandLinks(), closeTo(0, 0.5), reason: 'Noch nichts erledigt: Die Füllung beginnt links.');
      expect(fuellung(), closeTo(0, 0.5), reason: 'Noch nichts erledigt: kein goldener Bereich.');
      await tippen(tester, find.byKey(const Key('jobs_einheit_0')));
      expect(abstandLinks(), closeTo(0, 0.5), reason: 'Nach einem Drittel: Die Füllung beginnt links.');
      expect(fuellung(), closeTo(balken() / 3, 1), reason: 'Nach einem Drittel: links ein Drittel gold.');
      await tippen(tester, find.byKey(const Key('jobs_einheit_1')));
      expect(abstandLinks(), closeTo(0, 0.5), reason: 'Nach zwei Dritteln: Die Füllung beginnt links.');
      expect(fuellung(), closeTo(2 * balken() / 3, 1), reason: 'Nach zwei Dritteln: links zwei Drittel gold.');
      await tippen(tester, find.byKey(const Key('jobs_einheit_2')));
      expect(fuellung(), closeTo(balken(), 0.5), reason: 'Alles erledigt: der ganze Balken gold.');
      waechter.pruefen();
    },
  );

  // -------------------------------------------------------------------------
  // Sichtprüfung zu PR #48: Unter der Blumenreihe fehlte die Gießkanne
  // (Entwurf: „Gießkanne unter Blumenreihe“, wie der Schwamm beim Roboter).
  // -------------------------------------------------------------------------

  for (final (name: groessenName, groesse: groesse) in zielAufloesungen) {
    final wo = 'Blumen gießen auf $groessenName';
    testWidgets(
      'Blumen gießen auf $groessenName: Unter der Blumenreihe steht die Gießkanne als Bild (64 dp, mittig, ohne die Blumen zu verdecken); beim Roboter der Schwamm unter dem Roboter (AK3, AK5)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, groesse);
        await jobsOeffnen(tester);
        await tippen(tester, los);
        await tippen(tester, find.byKey(const Key('jobs_kachel_fläche_blumen')));

        final kanne = find.byKey(const Key('jobs_giesskanne'));
        expect(kanne, findsOneWidget, reason: '$wo: Die Gießkanne steht in der Szene.');
        expect(
          assetNamenIn(kanne),
          {JobsScreen.giesskanneBild},
          reason: '$wo: Es ist das Gießkanne-Bild.',
        );
        final kanneRect = tester.getRect(kanne);
        expect(kanneRect.width, closeTo(JobsScreen.werkzeugGroesse, 0.5), reason: '$wo: 64 dp breit ($kanneRect).');
        expect(kanneRect.height, closeTo(JobsScreen.werkzeugGroesse, 0.5), reason: '$wo: 64 dp hoch ($kanneRect).');
        final szene = tester.getRect(find.byKey(const Key('jobs_szene_blumen')));
        expect(szene.contains(kanneRect.center), isTrue, reason: '$wo: Die Kanne liegt in der Szene ($kanneRect in $szene).');
        expect(kanneRect.center.dx, closeTo(szene.center.dx, 1), reason: '$wo: Die Kanne steht mittig unter der Reihe.');
        for (var i = 0; i < 3; i++) {
          final blume = tester.getRect(find.byKey(Key('jobs_einheit_$i')));
          expect(kanneRect.top, greaterThanOrEqualTo(blume.bottom), reason: '$wo: Die Kanne liegt unter Blume $i ($kanneRect / $blume).');
          expect(kanneRect.overlaps(blume), isFalse, reason: '$wo: Die Kanne verdeckt Blume $i nicht.');
          expect(
            find.byKey(Key('jobs_einheit_$i')).hitTestable(),
            i == 0 ? findsOneWidget : findsNothing,
            reason: '$wo: Nur die nächste Blume ist tippbar, die Kanne stört nicht.',
          );
        }
        // Die Blumen stehen mit der Kanne zusammen in der Szene, nicht abgeschnitten.
        for (var i = 0; i < 3; i++) {
          final blume = tester.getRect(find.byKey(Key('jobs_einheit_$i')));
          expect(blume.height, closeTo(JobsScreen.einheitGroesse, 0.5), reason: '$wo: Blume $i ist 120 dp hoch ($blume).');
          expect(szene.contains(blume.center), isTrue, reason: '$wo: Blume $i liegt in der Szene.');
        }
        pruefeLayout(tester, wo);

        // Der Schwamm unter dem Roboter: dasselbe Muster.
        await tippen(tester, find.byKey(const Key('jobs_einheit_0')));
        await tippen(tester, find.byKey(const Key('jobs_einheit_1')));
        await tippen(tester, find.byKey(const Key('jobs_einheit_2')));
        await tippen(tester, find.byKey(const Key('jobs_kachel_fläche_roboter')));
        final schwamm = tester.getRect(find.byKey(const Key('jobs_schwamm')));
        final roboter = tester.getRect(find.byKey(const Key('jobs_roboter_bild')));
        expect(schwamm.top, greaterThanOrEqualTo(roboter.bottom), reason: '$wo: Der Schwamm liegt unter dem Roboter.');
        expect(kanne, findsNothing, reason: '$wo: In der Roboter-Szene steht keine Gießkanne.');
        waechter.pruefen();
      },
    );
  }

  // -------------------------------------------------------------------------
  // Sichtprüfung zu PR #48: Das Symbol des weißen „Nochmal“-Knopfs (weißer
  // Kreispfeil) war auf der weißen Pille unsichtbar – jetzt in Koralle.
  // -------------------------------------------------------------------------

  testWidgets(
    'Jobs: „Nochmal“ nach der abgelaufenen Uhr trägt den Kreispfeil in Koralle auf der weißen Pille (mindestens 3:1), „Los!“ den Koralle-Pfeil; in der Belohnung bleibt „Nochmal“ weiß auf Lila (AK3, AK5)',
    (tester) async {
      final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, querKlein.groesse);
        await jobsOeffnen(tester);
        expect(
          find.descendant(of: los, matching: find.byType(SymbolBild)).hitTestable(),
          findsOneWidget,
          reason: '„Los!“ trägt sein Symbol.',
        );
        expect(
          tester.widget<SymbolBild>(find.descendant(of: los, matching: find.byType(SymbolBild))).symbol,
          Symbol.pfeilRechtsAktion,
          reason: '„Los!“ zeigt den Koralle-Pfeil (farbig fertig, ohne Filter).',
        );
        expect(
          find.descendant(of: los, matching: find.byType(ColorFiltered)),
          findsNothing,
          reason: '„Los!“ braucht keinen Farbfilter.',
        );

        await tippen(tester, los);
        await tippen(tester, find.byKey(const Key('jobs_kachel_fläche_blumen')));
        await uhrAblaufen(tester, 60);
        final nochmal = find.byKey(const Key('jobs_nochmal'));
        expect(nochmal, findsOneWidget, reason: 'Nach Ablauf der Uhr steht „Nochmal“.');
        final filter = find.descendant(of: nochmal, matching: find.byKey(const Key('cta_symbol_farbe')));
        expect(filter, findsOneWidget, reason: '„Nochmal“ färbt sein Symbol.');
        expect(
          tester.widget<ColorFiltered>(filter).colorFilter,
          const ColorFilter.mode(AppColors.aktionText, BlendMode.modulate),
          reason: 'Multiplikativ in Koralle (die Schriftfarbe des Knopfs): aus Weiß wird Koralle.',
        );
        expect(
          tester.widget<SymbolBild>(find.descendant(of: filter, matching: find.byType(SymbolBild))).symbol,
          Symbol.nochmal,
          reason: 'Dasselbe Symbol (Kreispfeil) wie in der Belohnung.',
        );
        expect(
          find.descendant(of: nochmal, matching: find.byType(Image)),
          findsOneWidget,
          reason: 'Der Knopf trägt weiterhin sein Bild (ohne Lesen erkennbar).',
        );

        // In der Belohnung bleibt „Nochmal“ weiß auf der lila Fläche – kein Filter.
        await tippen(tester, nochmal);
        await tippen(tester, find.byKey(const Key('jobs_kachel_fläche_blumen')));
        for (var i = 0; i < 3; i++) {
          await tippen(tester, find.byKey(Key('jobs_einheit_$i')));
        }
        await tippen(tester, find.byKey(const Key('jobs_kachel_fläche_roboter')));
        for (var i = 0; i < 3; i++) {
          await tippen(tester, find.byKey(Key('jobs_einheit_$i')));
        }
        await tippen(tester, find.byKey(const Key('jobs_kachel_fläche_pakete')));
        for (var i = 0; i < 3; i++) {
          final farbe = farbIndex(tester, const Key('jobs_paket_farbe'));
          await tippen(tester, find.byKey(Key('jobs_kiste_fläche_$farbe')));
        }
        expect(belohnung, findsOneWidget);
        final belohnungNochmal = find.byKey(const Key('belohnung_nochmal_button'));
        expect(
          tester.widget<SymbolBild>(find.descendant(of: belohnungNochmal, matching: find.byType(SymbolBild))).symbol,
          Symbol.nochmal,
          reason: 'Die Belohnung zeigt denselben Kreispfeil.',
        );
        expect(
          find.descendant(of: belohnungNochmal, matching: find.byType(ColorFiltered)),
          findsNothing,
          reason: 'Auf Lila bleibt der Kreispfeil weiß – kein Filter.',
        );
        waechter.pruefen();
      },
  );

  // -------------------------------------------------------------------------
  // Fortschritt in der Szene ohne Lesen: Flecken verschwinden, Blumen bleiben.
  // -------------------------------------------------------------------------

  testWidgets(
    'Roboter putzen: Ein weggeputzter Fleck verschwindet aus der Szene und ist nicht mehr tippbar; die offenen Flecken stehen voll sichtbar da (AK3)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      await jobsOeffnen(tester);
      await tippen(tester, los);

      // Roboter auswählen: drei Flecken, alle voll sichtbar (kein gedämpfter
      // „Fleck“ wie eine Knospe).
      await tippen(tester, find.byKey(const Key('jobs_kachel_fläche_roboter')));
      expect(find.byKey(const Key('jobs_szene_roboter')), findsOneWidget, reason: 'Der Roboter-Job läuft.');
      for (var i = 0; i < 3; i++) {
        expect(find.byKey(Key('jobs_einheit_$i')), findsOneWidget, reason: 'Fleck $i steht in der Szene.');
      }
      pruefeSichtbarkeit(tester, voll: [0, 1, 2], weg: const [], wo: 'Roboter Start');
      pruefeLayout(tester, 'Roboter Start');

      // Erster Fleck weggeputzt: nicht mehr zu sehen, nicht mehr tippbar;
      // die zwei offenen stehen unberührt voll da.
      await tippen(tester, find.byKey(const Key('jobs_einheit_0')));
      pruefeSichtbarkeit(tester, voll: [1, 2], weg: [0], wo: 'Fleck 0 weg');
      expect(
        find.byKey(const Key('jobs_einheit_0')).hitTestable(),
        findsNothing,
        reason: 'Fleck 0 weg: Der weggeputzte Fleck ist nicht mehr tippbar.',
      );
      expect(
        find.byKey(const Key('jobs_einheit_1')).hitTestable(),
        findsOneWidget,
        reason: 'Fleck 0 weg: Der nächste offene Fleck ist tippbar.',
      );
      expect(
        tester.widget<SymbolBild>(find.byKey(const Key('jobs_einheit_stern_0'))).symbol,
        Symbol.haken,
        reason: 'Fleck 0 weg: Der Topf zeigt den Haken.',
      );
      pruefeLayout(tester, 'Fleck 0 weg');

      // Zweiter Fleck weggeputzt: nur der dritte steht noch da.
      await tippen(tester, find.byKey(const Key('jobs_einheit_1')));
      pruefeSichtbarkeit(tester, voll: [2], weg: [0, 1], wo: 'Fleck 1 weg');
      expect(
        find.byKey(const Key('jobs_einheit_2')).hitTestable(),
        findsOneWidget,
        reason: 'Fleck 1 weg: Der letzte offene Fleck ist tippbar.',
      );
      pruefeLayout(tester, 'Fleck 1 weg');

      // Dritter Fleck: Job fertig, zurück in der Wahl.
      await tippen(tester, find.byKey(const Key('jobs_einheit_2')));
      expect(find.byKey(const Key('jobs_kachel_haken_roboter')), findsOneWidget, reason: 'Alle Flecken weg – Job geschafft.');
      waechter.pruefen();
    },
  );

  testWidgets(
    'Blumen gießen bleibt unverändert: Knospen stehen gedämpft da, jede gegossene Blume blüht hell auf und bleibt sichtbar (AK3)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      await jobsOeffnen(tester);
      await tippen(tester, los);

      await tippen(tester, find.byKey(const Key('jobs_kachel_fläche_blumen')));
      expect(find.byKey(const Key('jobs_szene_blumen')), findsOneWidget, reason: 'Der Blumen-Job läuft.');
      for (var i = 0; i < 3; i++) {
        expect(
          sichtbarkeit(tester, i),
          closeTo(JobsScreen.offenOpazitaet, 0.001),
          reason: 'Blumen Start: Knospe $i ist gedämpft.',
        );
      }

      // Erste Blume gegossen: blüht hell; die zwei Knospen bleiben gedämpft.
      await tippen(tester, find.byKey(const Key('jobs_einheit_0')));
      expect(sichtbarkeit(tester, 0), closeTo(1, 0.001), reason: 'Blume 0: Die gegossene Blume ist hell.');
      for (var i = 1; i < 3; i++) {
        expect(
          sichtbarkeit(tester, i),
          closeTo(JobsScreen.offenOpazitaet, 0.001),
          reason: 'Blume 0: Knospe $i bleibt gedämpft.',
        );
      }
      expect(
        find.byKey(const Key('jobs_einheit_0')).hitTestable(),
        findsNothing,
        reason: 'Blume 0: Die gegossene Blume ist nicht mehr tippbar.',
      );

      // Zweite Blume gegossen: zwei helle Blüten, eine Knospe.
      await tippen(tester, find.byKey(const Key('jobs_einheit_1')));
      pruefeSichtbarkeit(tester, voll: [0, 1], weg: const [], wo: 'Blume 1');
      expect(
        sichtbarkeit(tester, 2),
        closeTo(JobsScreen.offenOpazitaet, 0.001),
        reason: 'Blume 1: Knospe 2 bleibt gedämpft.',
      );
      pruefeLayout(tester, 'Blume 1');
      waechter.pruefen();
    },
  );
}
