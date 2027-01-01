import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/rakete/raketenteil.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/companion.dart' show KosmoTexte;
import 'package:muenzrakete/ui/widgets/konfetti_regen.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/bild_pixels.dart' show Bild;
import 'ui_kit.dart' show LayoutWaechter;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap6_kit.dart' show sterneFuerFehler;
import 'sechs_welten_ap7_kit.dart'
    show SechsWeltenAp7Schritte, schnaepchenSternOrte;
import 'sechs_welten_ap9_kit.dart';
import 'welten_ap5_kit.dart';
import 'welten_ap6_kit.dart';

/// Abnahme AP9 (Issue „Sechs neue Welten mit 18 Minispielen“) – Angebots-
/// Detektiv: die Akzeptanzkriterien des Pakets.
///
/// - AK1: „Der Angebots-Detektiv zeigt ein Sonderangebot; das Kind erkennt per
///   Bildern, ob es wirklich billiger ist; das Spiel ist ohne Lesen spielbar.“
/// - AK2: „Die Anzahl der Fälle richtet sich nach der Altersstufe (Tabelle 1).“
/// - AK3: „Die in diesem Paket neuen Bildschirme haben Touch-Ziele ≥ 48 dp und
///   keine Überlappungen.“
/// - AK4: „Sind alle drei Orte des Schnäppchen-Sterns mindestens einmal
///   geschafft, zählt das für Sterne, Fortschrittsring, Raketenteil und Feier,
///   und der Fleißstern wird freigeschaltet.“ – Ein Kind mit „Zwei Läden“ und
///   „Große oder kleine Packung“ geschafft spielt den Detektiv als dritten Ort
///   und schließt damit die Welt ab: die Feier erscheint erst nach „Weiter“ in
///   der vorderen Übersicht (Review zu PR #37), der Ring des Schnäppchen-Sterns
///   schließt sich, die Rakete trägt das Fenster, der Fleißstern wird frei.
///
/// Gespielt wie von einem Kind auf dem Fire HD 10 quer (1280×800 dp) – ein
/// Ablauf auf dem Lenovo Tab M10 Plus (1920×1200 dp) – mit der echten App und
/// der echten Datei-Persistenz in einem echten Temporärverzeichnis als
/// „Gerätespeicher“. Gelesen wird nur, was auf dem Bildschirm steht: das
/// Sonderangebot als rotes Prozent-Schild mit Münz-Reihe neben dem normalen
/// Preis als Münz-Reihe auf der Glas-Karte mit Laden-Symbol – hinter dem Schild
/// weniger Münzen: wirklich billiger; gleich viele oder mehr: Schwindel –,
/// die Urteils-Knöpfe mit ihrem Bild (Lupe mit Haken, rotes X) und ihrem Wort
/// („Billiger!“, „Schwindel!“ – in jeder Phase vollständig in einer Zeile im
/// Knopf; „Wirklich billiger!“ wurde auf dem Fire HD 10 abgeschnitten, Review
/// zu PR #47), der Detektiv-Stempel, die goldene Kante der Preis-Karten nach
/// einem Fehlversuch, das
/// Wackeln des getippten Knopfs, Kosmos Sätze über die Sprachausgabe. Die
/// Zahl der Fälle kommt aus Tabelle 1 der Spezifikation
/// ([detektivWerteJeStufe]).
///
/// Tabelle 1 nennt vier Stufen, die App hat drei Altersstufen (6–7, 8–9,
/// 10 Jahre): Geprüft werden die Spalten 1–3 auf diese Stufen – die vierte
/// Spalte hat in der App keine Entsprechung (wie in AP1 bis AP8).
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium. Namen „ap9-0-1-…“ bis „ap9-0-8-…“ – das
/// „0“ stellt sie in der Sichtprüfung vor Bilder früherer Issues desselben
/// Paket-Kürzels („ap9-…“), damit die neuen Detektiv-Screens sichtbar sind.
void main() {
  autoUpdateGoldenFiles = true;

  /// Öffnet die App mit erster Welt, Wunschmond und Brauchwas geschafft (der
  /// Schnäppchen-Stern ist freigeschaltet; mit [teilweise] sind seine ersten
  /// Orte geschafft), betritt den Schnäppchen-Stern und öffnet „Angebots-
  /// Detektiv“ – ein Kind von [alter] Jahren vor dem Spiel, auf dem Tablet
  /// [physisch] bei [dpr] (Standard Fire HD 10 quer).
  Future<Ap5Lauf> detektivOeffnen(
    WidgetTester tester,
    LayoutWaechter waechter,
    int alter, {
    Size physisch = Ap5Lauf.fireHd10Quer,
    double dpr = 1.5,
    int teilweise = 0,
  }) async {
    final lauf = Ap5Lauf.starten(tester, physisch: physisch, dpr: dpr);
    addTearDown(waechter.stoppen);
    lauf.hauptdateiSchreiben(
      lauf.standMitWelten(
        fertig: const [WeltId.welt1, WeltId.wunschmond, WeltId.brauchwas],
        teilweise: {
          if (teilweise > 0) WeltId.schnaepchenStern: teilweise,
        },
        alter: alter,
      ),
    );
    await lauf.bestandskindOeffnen(alter);
    await lauf.schnaepchenSternBetreten(wo: 'Detektiv öffnen ($alter Jahre)');
    await lauf.detektivOeffnen(wo: 'Detektiv öffnen ($alter Jahre)');
    return lauf;
  }

  /// Die Bilder (Asset-Pfade) auf der Grafik-Fläche der Orts-Kachel [ort].
  Set<String> kachelBilder(Ap5Lauf lauf, String ort) => {
    for (final e
        in find
            .descendant(
              of: find.descendant(
                of: lauf.ortKachel(ort),
                matching: find.byKey(const Key('kachel_grafik')),
              ),
              matching: find.byType(Image),
            )
            .evaluate())
      ((e.widget as Image).image as AssetImage?)?.assetName ?? '',
  }..remove('');

  /// Deckkraft der Kachel [ort]: unter 1 heißt abgedunkelt (gesperrt).
  double abdunklung(Ap5Lauf lauf, String ort) => lauf.tester
      .widget<Opacity>(
        find
            .descendant(of: lauf.ortKachel(ort), matching: find.byType(Opacity))
            .first,
      )
      .opacity;

  /// Trägt die Kachel [ort] das Schloss (noch zu)?
  bool gesperrt(Ap5Lauf lauf, String ort) => find
      .descendant(
        of: lauf.ortKachel(ort),
        matching: find.byKey(const Key('ort_schloss')),
      )
      .evaluate()
      .isNotEmpty;

  /// Die Spiel-Screens der Orte (`ort_screen_<ort>`), die gerade stehen.
  Finder spielScreens() => find.byWidgetPredicate(
    (w) =>
        w.key is ValueKey<String> &&
        (w.key as ValueKey<String>).value.startsWith('ort_screen_'),
  );

  /// Das Intro von „Angebots-Detektiv“ mit den Werten der Stufe: Kosmo sagt die
  /// Regel per Sprachausgabe (gesprochen wie in der Blase – vom Angebot, ob es
  /// wirklich billiger ist, und von den Münzen; kindgerecht), die Fälle-Reihe
  /// hat so viele Fächer wie Fälle mit paarweise verschiedenen Waren als
  /// Bildern und keinem Stern, der Fortschritts-Chip so viele leere Sterne,
  /// der Fall steht mit der Ware des ersten Faches auf der Normalpreis-Karte
  /// (Laden-Symbol) links und dem roten Prozent-Schild rechts, zwischen beiden
  /// die Lupe (kein Stempel), die Preise folgen den Werten der Stufe, die
  /// Urteils-Knöpfe lassen sich noch nicht antippen, „Los!“ steht da, kein
  /// Weiter, keine Belohnung. Liefert Kosmos Satz.
  String pruefeIntro(Ap5Lauf lauf, DetektivStufeWerte stufe, {required String wo}) {
    expect(
      lauf.sichtbar('ort_screen_angebotsDetektiv'),
      isTrue,
      reason: '$wo: „Angebots-Detektiv“ steht auf dem Bildschirm.',
    );
    expect(lauf.sichtbar('detektiv_los'), isTrue, reason: '$wo: „Los!“ steht da.');
    expect(
      lauf.sichtbar('detektiv_weiter'),
      isFalse,
      reason: '$wo: Vor „Los!“ gibt es kein Weiter.',
    );
    expect(lauf.sichtbar('belohnung'), isFalse, reason: '$wo: Keine Belohnung.');
    final satz = lauf.blasenText();
    expect(
      lauf.zuletztGesprochen(),
      satz,
      reason:
          '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht („$satz“).',
    );
    expect(
      lauf.sprache.hatGesprochen(satz),
      isTrue,
      reason: '$wo: Die Erklärung ist an die Sprachausgabe gegangen.',
    );
    expect(
      satz.toLowerCase(),
      contains('billiger'),
      reason:
          '$wo: Kosmo sagt, dass es die Frage ist, ob das Angebot wirklich '
          'billiger ist („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      contains('münz'),
      reason: '$wo: Kosmo sagt die Regel – die Münzen vergleichen („$satz“).',
    );
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Erklärung ist kindgerecht.',
    );
    lauf.pruefeBlaseVollstaendig(wo);
    expect(
      lauf.detektivFaecher(),
      stufe.faelle,
      reason:
          '$wo: Die Fälle-Reihe hat ${stufe.faelle} Fächer – so viele Fälle '
          '(Tabelle 1, ${stufe.alter} Jahre).',
    );
    final waren = [
      for (var i = 0; i < stufe.faelle; i++) lauf.detektivWareImFach(i),
    ];
    expect(
      waren.toSet(),
      hasLength(stufe.faelle),
      reason: '$wo: Jeder Fall bringt eine andere Ware (gelesen: $waren).',
    );
    for (var i = 0; i < stufe.faelle; i++) {
      expect(
        lauf.detektivFachMitStern(i),
        isFalse,
        reason: '$wo: Das Fach $i hat noch keinen Stern.',
      );
    }
    expect(
      lauf.detektivFortschrittSterne(),
      stufe.faelle,
      reason: '$wo: Der Fortschritts-Chip zeigt ${stufe.faelle} Sterne.',
    );
    expect(
      lauf.detektivFortschrittVoll(),
      0,
      reason: '$wo: Noch ist nichts gelöst – alle Sterne leer.',
    );
    expect(
      lauf.detektivWare(),
      waren[0],
      reason: '$wo: Auf der Normalpreis-Karte steht die Ware des ersten Falls.',
    );
    expect(
      lauf.tester.getRect(lauf.detektivKarte('normal')).left,
      lessThan(lauf.tester.getRect(lauf.detektivKarte('angebot')).left),
      reason: '$wo: Der normale Preis steht links, das Angebot rechts.',
    );
    expect(lauf.detektivLupeDa(), isTrue, reason: '$wo: Die Lupe steht da.');
    expect(
      lauf.detektivStempelDa(),
      isFalse,
      reason: '$wo: Noch kein Stempel.',
    );
    for (final w in detektivWahlen) {
      expect(
        lauf.detektivWahlWaehlbar(w),
        isFalse,
        reason: '$wo: Im Intro lässt sich der Knopf „$w“ nicht antippen.',
      );
    }
    lauf.pruefeDetektivFall(stufe, wo: wo);
    return satz;
  }

  /// Schließt die Belohnung mit „Weiter“ und prüft, dass das Kind auf dem
  /// Schnäppchen-Stern steht, die Detektiv-Kachel Häkchen und [sterne] Sterne
  /// trägt, das HUD die Sterne zählt und der Fortschritt in der Datei auf dem
  /// Gerät steht; „Zwei Läden“ und „Große oder kleine Packung“ sind noch nicht
  /// geschafft, der Fleißstern gesperrt. [weitereSterne]: Sterne früherer
  /// Erfolge derselben Sitzung.
  Future<void> weiterZurKachel(
    Ap5Lauf lauf, {
    required int sterne,
    required int hudSterneDavor,
    required String wo,
    int weitereSterne = 0,
  }) async {
    await lauf.tippen('belohnung_weiter_button');
    expect(
      find.byKey(const Key('ort_screen_angebotsDetektiv')),
      findsNothing,
      reason: '$wo: „Weiter“ verlässt „Angebots-Detektiv“.',
    );
    expect(
      find.text('Schnäppchen-Stern'),
      findsOneWidget,
      reason: '$wo: „Weiter“ führt zurück auf den Schnäppchen-Stern.',
    );
    await lauf.levelFeierWegWennDa();
    expect(
      lauf.hakenDerKachel('angebotsDetektiv'),
      isTrue,
      reason:
          '$wo: Die Kachel „Angebots-Detektiv“ trägt das Häkchen (Ort geschafft).',
    );
    expect(
      lauf.sterneDerKachel('angebotsDetektiv'),
      sterne,
      reason: '$wo: Die Detektiv-Kachel zeigt $sterne Sterne.',
    );
    expect(
      lauf.hudSterne(),
      hudSterneDavor + sterne + weitereSterne,
      reason:
          '$wo: Das HUD zählt die $sterne neuen Sterne'
          '${weitereSterne > 0 ? ' und die $weitereSterne vom ersten Erfolg' : ''}.',
    );
    await lauf.warteAufDatei(
      (d) =>
          lauf.dateiDetektiv()?['geschafft'] == true &&
          lauf.dateiDetektiv()?['sterne'] == sterne,
      'Der geschaffte Fortschritt von Angebots-Detektiv',
    );
    expect(
      lauf.dateiDetektiv(),
      {'geschafft': true, 'sterne': sterne},
      reason:
          '$wo: Die Datei auf dem Gerät hält den Ort mit $sterne Sternen fest.',
    );
    for (final anderer in const ['zweiLaeden', 'packung']) {
      expect(
        lauf.hakenDerKachel(anderer),
        isFalse,
        reason: '$wo: „$anderer“ ist noch nicht geschafft.',
      );
    }
    expect(
      lauf.schlossAn(5),
      findsOneWidget,
      reason:
          '$wo: Der Fleißstern bleibt gesperrt – der Schnäppchen-Stern ist noch '
          'nicht abgeschlossen.',
    );
    lauf.pruefeDetektivLayout('$wo (Schnäppchen-Stern nach dem Spiel)');
  }

  // -------------------------------------------------------------------------
  // AK1/AK3: Der ganze Ablauf von „Angebots-Detektiv“ – das Sonderangebot
  //          per Bilder beurteilen, richtig und falsch; ohne Lesen; Touch-
  //          Ziele und Layout in jeder Phase.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK1/AK3: Kind (7 Jahre) mit geschafftem Brauchwas öffnet die App auf dem Fire HD 10, betritt den Schnäppchen-Stern und tippt „Angebots-Detektiv“ an: Die Kachel ist offen (kein Schloss, nicht abgedunkelt) und trägt ein Bild – verschieden von den Bildern der beiden anderen Orte; ein Tipp öffnet das Spiel: Kosmo sagt per Sprachausgabe die Regel („Ist das Angebot wirklich billiger? Vergleich die Münzen! …“), drei Fächer mit drei verschiedenen Waren, drei leere Sterne im Fortschritt, der erste Fall mit der Ware auf der Normalpreis-Karte (Laden-Symbol) links und dem roten Prozent-Schild mit dem Angebotspreis rechts, beide Preise als Münz-Reihen ohne Ziffer, dazwischen die Lupe, darunter die Knöpfe „Billiger!“ (Lupe mit Haken) und „Schwindel!“ (X) – die Worte in jeder Phase vollständig in einer Zeile im Knopf, nicht abgekürzt –, „Los!“, kein Weiter; im Intro lässt sich nicht urteilen; nach „Los!“ sind die Knöpfe wählbar (Kosmo schweigt); das Kind urteilt falsch: Der getippte Knopf wackelt, beide Preis-Karten bekommen die goldene Kante, die Lupe bleibt, kein Stern, kein Weiter, derselbe Fall bleibt, Kosmo ruft ohne Vorwurf zum Zählen der Münzen auf; dann richtig: Der Detektiv-Stempel springt auf, der Fortschritt zählt, Kosmo lobt passend zur Art des Angebots, „Weiter!“ (Pfeil); „Weiter!“ → nächster Fall mit anderer Ware, Kosmo schweigt; die Fälle 2 und 3 richtig, beim letzten „Fertig!“ (Haken statt Pfeil) → Belohnung „Detektiv-Ehre!“ mit dem Stempel-Bild und 2 Sternen (ein Fehlversuch), Kosmo jubelt; das Spiel zeigte mindestens ein echtes Angebot und einen Schwindel – das Kind hat beide Urteile gefällt; „Nochmal“ legt ein neues Spiel auf (gleich im Spiel, alle Sterne leer, Kosmo sagt die Regel); die zweite Runde ohne Fehlversuch → 3 Sterne; „Weiter“ führt zum Schnäppchen-Stern: Die Detektiv-Kachel trägt Häkchen und 3 Sterne, das HUD zählt 5 Sterne, der Fortschritt steht in der Datei und überlebt einen Neustart (Zwei Läden und Packung noch nicht geschafft, der Fleißstern gesperrt); keine Tastatur, jeder Knopf trägt ein Bild, nirgends ein Rechenausdruck; in jeder Phase sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; komplett offline',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = detektivWerteJeStufe[0];
      final lauf = Ap5Lauf.starten(tester);
      addTearDown(waechter.stoppen);
      lauf.hauptdateiSchreiben(
        lauf.standMitWelten(
          fertig: const [WeltId.welt1, WeltId.wunschmond, WeltId.brauchwas],
          alter: stufe.alter,
        ),
      );
      await lauf.bestandskindOeffnen(stufe.alter);
      await lauf.schnaepchenSternBetreten(wo: 'Detektiv, 7 Jahre');
      const wo = 'Detektiv, 7 Jahre';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

      // 0. Die Kachel auf dem Schnäppchen-Stern: offen (kein Schloss, nicht
      //    abgedunkelt, noch kein Häkchen), mit ihrem eigenen Bild – verschieden
      //    von den Bildern der beiden anderen Orte; ein Tipp öffnet das Spiel,
      //    der Zurück-Pfeil führt zurück.
      await lauf.bilderAufloesen();
      final bildschirm = Offset.zero & lauf.bildschirm;
      final bilderJeOrt = <String, Set<String>>{};
      for (final ort in schnaepchenSternOrte) {
        final kachel = lauf.ortKachel(ort);
        final rect = tester.getRect(kachel);
        expect(
          rect.width >= 48 && rect.height >= 48,
          isTrue,
          reason: '$wo: Die Kachel „$ort“ ist ein Touch-Ziel ≥ 48 dp ($rect).',
        );
        expect(
          bildschirm.contains(rect.topLeft) &&
              bildschirm.contains(rect.bottomRight),
          isTrue,
          reason:
              '$wo: Die Kachel „$ort“ liegt vollständig auf dem Bildschirm.',
        );
        expect(
          kachel.hitTestable(),
          findsOneWidget,
          reason: '$wo: Die Kachel „$ort“ ist treffbar.',
        );
        final pfade = kachelBilder(lauf, ort);
        expect(
          pfade,
          isNotEmpty,
          reason:
              '$wo: Die Kachel „$ort“ trägt ein Bild – der Ort ist ohne Lesen zu '
              'erkennen.',
        );
        bilderJeOrt[ort] = pfade;
      }
      expect(
        bilderJeOrt['angebotsDetektiv'],
        isNotEmpty,
        reason:
            '$wo: Die Kachel „Angebots-Detektiv“ zeigt ein Bild – ohne Lesen als '
            'dieser Ort zu erkennen (gelesen: ${bilderJeOrt['angebotsDetektiv']}).',
      );
      for (final a in schnaepchenSternOrte) {
        for (final b in schnaepchenSternOrte) {
          if (a == b) continue;
          expect(
            bilderJeOrt[a]!.intersection(bilderJeOrt[b]!),
            isEmpty,
            reason:
                '$wo: „$a“ und „$b“ zeigen verschiedene Bilder – die drei Orte '
                'sind ohne Lesen unterscheidbar.',
          );
        }
      }
      final kachel = lauf.ortKachel('angebotsDetektiv');
      expect(
        gesperrt(lauf, 'angebotsDetektiv'),
        isFalse,
        reason: '$wo: „Angebots-Detektiv“ ist offen – kein Schloss.',
      );
      expect(
        abdunklung(lauf, 'angebotsDetektiv'),
        1.0,
        reason: '$wo: „Angebots-Detektiv“ ist nicht abgedunkelt.',
      );
      expect(
        lauf.hakenDerKachel('angebotsDetektiv'),
        isFalse,
        reason: '$wo: Der Ort ist noch nicht geschafft – kein Häkchen.',
      );
      expect(
        tester.getSize(kachel).shortestSide,
        greaterThanOrEqualTo(48),
        reason: '$wo: Die Detektiv-Kachel ist ein Touch-Ziel ≥ 48 dp.',
      );
      lauf.pruefeDetektivLayout('$wo (Schnäppchen-Stern)');
      await lauf.fotografieren('ap9-0-1-schnaepchenstern-detektiv-offen');
      await lauf.detektivOeffnen(wo: wo);
      await lauf.tippen('spiel_zurueck_button');
      expect(
        find.text('Schnäppchen-Stern'),
        findsOneWidget,
        reason:
            '$wo: Nach dem Spiel steht das Kind weiter auf dem Schnäppchen-Stern.',
      );
      expect(
        spielScreens(),
        findsNothing,
        reason: '$wo: Kein Spiel ist mehr offen.',
      );
      await lauf.detektivOeffnen(wo: '$wo (erneut öffnen)');

      // 1. Intro: Kosmo erklärt, Fall mit zwei Münz-Reihen, „Los!“.
      final satzIntro = pruefeIntro(lauf, stufe, wo: wo);
      lauf.pruefeDetektivOhneLesen(stufe: stufe, wo: '$wo (Intro)');
      lauf.pruefeDetektivLayout('$wo (Intro)');
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap9-0-2-detektiv-intro');

      // Im Intro lässt sich noch nichts urteilen (der Tipp geht ins Leere –
      // die Knöpfe stehen abgeschaltet da).
      final zuvorIntro = lauf.gesprochen.length;
      await tester.tap(
        find.byKey(const Key('detektiv_wahl_billig')),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(
        lauf.detektivStempelDa(),
        isFalse,
        reason: '$wo: Vor „Los!“ passiert nichts – kein Stempel.',
      );
      expect(
        lauf.gesprochen.length,
        zuvorIntro,
        reason: '$wo: Kosmo sagt vor „Los!“ nichts Neues.',
      );
      expect(
        lauf.sichtbar('detektiv_weiter'),
        isFalse,
        reason: '$wo: Vor „Los!“ gibt es kein Weiter.',
      );
      expect(
        lauf.sichtbar('belohnung'),
        isFalse,
        reason: '$wo: Vor „Los!“ gibt es keine Belohnung.',
      );

      // 2. „Los!“: Die Knöpfe sind wählbar, Kosmo schweigt, kein Weiter.
      final zuvorLos = lauf.gesprochen.length;
      await lauf.tippen('detektiv_los');
      expect(
        lauf.sichtbar('detektiv_los'),
        isFalse,
        reason: '$wo: „Los!“ ist weg.',
      );
      expect(
        lauf.sichtbar('detektiv_weiter'),
        isFalse,
        reason: '$wo: Vor dem Urteil gibt es kein Weiter.',
      );
      expect(
        lauf.gesprochen.length,
        zuvorLos,
        reason: '$wo: Kosmo hat beim Start keinen neuen Satz gesagt.',
      );
      for (final w in detektivWahlen) {
        expect(
          lauf.detektivWahlWaehlbar(w),
          isTrue,
          reason: '$wo: Der Knopf „$w“ ist jetzt wählbar.',
        );
      }
      lauf.pruefeDetektivOhneLesen(stufe: stufe, wo: '$wo (Spielen)');
      lauf.pruefeDetektivLayout('$wo (Spielen)');

      // 3. Fall 1 – das falsche Urteil: Der Knopf wackelt, beide Preis-Karten
      //    bekommen die goldene Kante, Kosmo ruft zum Zählen auf; derselbe
      //    Fall bleibt.
      lauf.pruefeDetektivFall(stufe, wo: '$wo, Fall 1');
      await lauf.detektivFalschTippen(wo: '$wo, Fall 1');
      expect(
        lauf.zuletztGesprochen(),
        KosmoTexte.detektivFalsch,
        reason: '$wo: Kosmo sagt „${KosmoTexte.detektivFalsch}“.',
      );
      expect(
        lauf.blasenText(),
        KosmoTexte.detektivFalsch,
        reason: '$wo: Derselbe Satz steht in der Blase.',
      );
      lauf.pruefeDetektivOhneLesen(stufe: stufe, wo: '$wo (Fehlversuch)');
      lauf.pruefeDetektivLayout('$wo (Fehlversuch)');
      await lauf.fotografieren('ap9-0-3-detektiv-falsches-urteil');

      // 4. Fall 1 – das richtige Urteil: Stempel, Fortschritt, Kosmo lobt.
      final arten = <String>[];
      arten.add(await lauf.detektivRichtigTippen(fall: 1, wo: '$wo, Fall 1'));
      lauf.pruefeDetektivOhneLesen(stufe: stufe, wo: '$wo (richtig)');
      lauf.pruefeDetektivLayout('$wo, Fall 1 (richtig)');
      await lauf.fotografieren('ap9-0-4-detektiv-richtig-stempel');

      // 5. „Weiter!“ → Fall 2: andere Ware, Kosmo schweigt.
      await lauf.detektivWeiterTippen(fall: 1, faelle: stufe.faelle, wo: '$wo, Fall 1');
      arten.add(lauf.pruefeDetektivFall(stufe, wo: '$wo, Fall 2'));
      lauf.pruefeDetektivLayout('$wo, Fall 2');

      // 6. Fall 2 richtig, „Weiter!“ → Fall 3.
      arten.add(await lauf.detektivRichtigTippen(fall: 2, wo: '$wo, Fall 2'));
      lauf.pruefeDetektivLayout('$wo, Fall 2 (richtig)');
      await lauf.detektivWeiterTippen(fall: 2, faelle: stufe.faelle, wo: '$wo, Fall 2');
      lauf.pruefeDetektivFall(stufe, wo: '$wo, Fall 3');
      lauf.pruefeDetektivLayout('$wo, Fall 3');

      // 7. Fall 3 (der letzte) – richtig → „Fertig!“ → Belohnung mit
      //    2 Sternen (ein Fehlversuch).
      arten.add(await lauf.detektivRichtigTippen(fall: 3, wo: '$wo, Fall 3'));
      lauf.pruefeDetektivLayout('$wo, Fall 3 (richtig)');
      expect(
        arten.toSet(),
        containsAll(const [detektivArtBilliger, detektivArtSchwindel]),
        reason:
            '$wo: Das Spiel zeigte mindestens ein echtes Angebot und mindestens '
            'einen Schwindel (gelesen: $arten) – das Kind hat beide Urteile '
            'gefällt: „wirklich billiger“ und „Schwindel“.',
      );
      await lauf.detektivWeiterTippen(
        fall: 3,
        faelle: stufe.faelle,
        sterne: sterneFuerFehler(1),
        wo: '$wo, Fall 3',
      );
      await lauf.warteAufDatei(
        (d) =>
            lauf.dateiDetektiv()?['geschafft'] == true &&
            lauf.dateiDetektiv()?['sterne'] == 2,
        'Der geschaffte Fortschritt von Angebots-Detektiv (erste Runde, 2 Sterne)',
      );
      lauf.pruefeDetektivOhneLesen(stufe: stufe, wo: '$wo (Belohnung)');
      lauf.pruefeDetektivLayout(
        '$wo (Belohnung)',
        bereich: find.byKey(const Key('belohnung')),
      );
      await lauf.fotografieren('ap9-0-5-detektiv-belohnung');

      // 8. „Nochmal“: ein neues Spiel – gleich im Spiel, alle Sterne leer,
      //    Kosmo sagt die Regel.
      const wo2 = '$wo (zweite Runde)';
      await lauf.detektivNochmalTippen(
        faelle: stufe.faelle,
        satzIntro: satzIntro,
        wo: wo2,
      );
      lauf.pruefeDetektivOhneLesen(stufe: stufe, wo: wo2);
      lauf.pruefeDetektivLayout('$wo2 (Nochmal)');

      // 9. Die zweite Runde ohne Fehlversuch → 3 Sterne.
      for (var fall = 1; fall <= stufe.faelle; fall++) {
        lauf.pruefeDetektivFall(stufe, wo: '$wo2, Fall $fall');
        lauf.pruefeDetektivLayout('$wo2, Fall $fall');
        await lauf.detektivRichtigTippen(fall: fall, wo: '$wo2, Fall $fall');
        lauf.pruefeDetektivLayout('$wo2, Fall $fall (richtig)');
        await lauf.detektivWeiterTippen(
          fall: fall,
          faelle: stufe.faelle,
          sterne: sterneFuerFehler(0),
          wo: '$wo2, Fall $fall',
        );
      }
      await lauf.warteAufDatei(
        (d) =>
            lauf.dateiDetektiv()?['geschafft'] == true &&
            lauf.dateiDetektiv()?['sterne'] == 3,
        'Der geschaffte Fortschritt von Angebots-Detektiv (zweite Runde, 3 Sterne)',
      );
      lauf.pruefeDetektivLayout(
        '$wo2 (Belohnung)',
        bereich: find.byKey(const Key('belohnung')),
      );

      // 10. „Weiter“ → Schnäppchen-Stern: Häkchen und 3 Sterne, HUD, Datei;
      //     die anderen zwei Orte noch nicht geschafft, der Fleißstern
      //     gesperrt.
      await weiterZurKachel(
        lauf,
        sterne: 3,
        hudSterneDavor: hudSterneDavor,
        weitereSterne: 2,
        wo: wo2,
      );

      // 11. Neustart: Der Fortschritt bleibt.
      await lauf.appOeffnen();
      expect(
        lauf.schlossAn(4),
        findsNothing,
        reason: 'Nach dem Neustart: Der Schnäppchen-Stern ist frei.',
      );
      await lauf.schnaepchenSternBetreten(wo: 'Nach dem Neustart');
      expect(
        lauf.hakenDerKachel('angebotsDetektiv'),
        isTrue,
        reason:
            'Nach dem Neustart: Die Detektiv-Kachel trägt ihr Häkchen weiter.',
      );
      expect(
        lauf.sterneDerKachel('angebotsDetektiv'),
        3,
        reason: 'Nach dem Neustart: Die Detektiv-Kachel zeigt weiter 3 Sterne.',
      );
      expect(
        lauf.dateiDetektiv(),
        {'geschafft': true, 'sterne': 3},
        reason: 'Nach dem Neustart: Der Fortschritt steht weiter in der Datei.',
      );
      expect(
        lauf.hauptdateiLesen()!['sterne'],
        hudSterneDavor + 5,
        reason: 'Nach dem Neustart: Die Datei zählt die Sterne beider Erfolge.',
      );
      expect(
        lauf.schlossAn(5),
        findsOneWidget,
        reason: 'Nach dem Neustart: Fleißstern gesperrt.',
      );
      lauf.pruefeDetektivLayout('Nach dem Neustart (Schnäppchen-Stern)');
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // -------------------------------------------------------------------------
  // AK2/AK3: Werte je Altersstufe – ein Kind von 7, 9 und 10 Jahren (die
  // drei Altersstufen der App) urteilt dieselbe Runde: Zahl der Fälle nach
  // Tabelle 1 (3 / 4 / 5) – so viele Fächer, so viele Sterne im Fortschritt,
  // so viele richtige Urteile bis „Fertig!“; bis Stufe 2 1-€-Stücke ohne
  // Ziffer (bei 9 Jahren bis 10 € in zwei Zeilen), ab Stufe 3 Ziffern daneben;
  // in jeder Phase sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts
  // überlappt.
  // -------------------------------------------------------------------------

  for (final stufe in detektivWerteJeStufe) {
    final foto = stufe.alter == 9
        ? 'ap9-0-6-detektiv-stufe-9-zwei-zeilen'
        : stufe.alter == 10
        ? 'ap9-0-7-detektiv-stufe-10-ziffern'
        : null;
    testWidgets(
      'AK2/AK3: Kind (${stufe.alter} Jahre) auf dem Fire HD 10 öffnet „Angebots-Detektiv“: ${stufe.faelle} Fächer mit Waren als Bildern, ${stufe.faelle} leere Sterne im Fortschritt, der erste Fall mit Normalpreis (Laden-Symbol) und Angebot (Prozent-Schild) als ${stufe.einEuroStuecke ? '1-€-Stücke ohne Ziffer (Preise 1 bis ${stufe.maxCent ~/ 100} €, ein echtes Angebot mindestens 1 € billiger)' : 'Münzen in 50-ct-Schritten mit Ziffer daneben (Preise 1 bis ${stufe.maxCent ~/ 100} €, ein echtes Angebot mindestens 50 ct billiger)'}; nach „Los!“ im ersten Fall das falsche Urteil (Knopf wackelt, beide Preis-Karten mit goldener Kante, Kosmo ruft ohne Vorwurf zum Zählen auf), dann das richtige (Stempel, Kosmo lobt passend zur Art des Angebots, „Weiter!“); die Fälle 2 bis ${stufe.faelle} richtig – jeder Fall mit Preisen nach den Werten der Stufe, „Weiter!“ bis zum letzten, dann „Fertig!“ → Belohnung „Detektiv-Ehre!“ mit 2 Sternen (ein Fehlversuch), Kosmo jubelt; „Weiter“ → die Detektiv-Kachel trägt Häkchen und 2 Sterne, das HUD zählt sie, die Datei hält den Ort; in jeder Phase (Intro, Spielen, Fehlversuch, richtig, jeder Fall, Belohnung, Schnäppchen-Stern danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; keine Tastatur, jeder Knopf trägt ein Bild, kein Rechenausdruck; komplett offline',
      (tester) async {
        final waechter = LayoutWaechter();
        final lauf = await detektivOeffnen(tester, waechter, stufe.alter);
        final wo = 'Detektiv, ${stufe.alter} Jahre';
        final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

        // 1. Intro mit den Werten der Stufe.
        pruefeIntro(lauf, stufe, wo: wo);
        lauf.pruefeDetektivOhneLesen(stufe: stufe, wo: '$wo (Intro)');
        lauf.pruefeDetektivLayout('$wo (Intro)');

        // 2. „Los!“ – Fall 1 mit dem falschen Urteil (ein Fehlversuch).
        await lauf.tippen('detektiv_los');
        lauf.pruefeDetektivLayout('$wo (Spielen)');
        lauf.pruefeDetektivFall(stufe, wo: '$wo, Fall 1');
        if (foto != null) {
          await lauf.bilderAufloesen();
          await lauf.fotografieren(foto);
        }
        await lauf.detektivFalschTippen(wo: '$wo, Fall 1');
        lauf.pruefeDetektivOhneLesen(stufe: stufe, wo: '$wo (Fehlversuch)');
        lauf.pruefeDetektivLayout('$wo (Fehlversuch)');
        await lauf.detektivRichtigTippen(fall: 1, wo: '$wo, Fall 1');
        lauf.pruefeDetektivLayout('$wo, Fall 1 (richtig)');
        await lauf.detektivWeiterTippen(fall: 1, faelle: stufe.faelle, wo: '$wo, Fall 1');

        // 3. Die Fälle 2 bis Ende mit dem richtigen Urteil.
        for (var fall = 2; fall <= stufe.faelle; fall++) {
          lauf.pruefeDetektivFall(stufe, wo: '$wo, Fall $fall');
          lauf.pruefeDetektivLayout('$wo, Fall $fall');
          await lauf.detektivRichtigTippen(fall: fall, wo: '$wo, Fall $fall');
          lauf.pruefeDetektivLayout('$wo, Fall $fall (richtig)');
          await lauf.detektivWeiterTippen(
            fall: fall,
            faelle: stufe.faelle,
            sterne: sterneFuerFehler(1),
            wo: '$wo, Fall $fall',
          );
        }
        await lauf.warteAufDatei(
          (d) =>
              lauf.dateiDetektiv()?['geschafft'] == true &&
              lauf.dateiDetektiv()?['sterne'] == 2,
          'Der geschaffte Fortschritt von Angebots-Detektiv',
        );
        lauf.pruefeDetektivLayout(
          '$wo (Belohnung)',
          bereich: find.byKey(const Key('belohnung')),
        );

        // 4. „Weiter“ → Kachel mit Häkchen und 2 Sternen.
        await weiterZurKachel(lauf, sterne: 2, hudSterneDavor: hudSterneDavor, wo: wo);
        waechter.pruefen();
        expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      },
    );
  }

  // -------------------------------------------------------------------------
  // AK3: Auf dem Lenovo Tab M10 Plus (1920×1200 dp) derselbe Ablauf mit
  // Fehlversuch und Stempel – in jeder Phase sind alle Touch-Ziele ≥ 48 dp,
  // treffbar, nichts überlappt.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK3: Kind (7 Jahre) auf dem Lenovo Tab M10 Plus (1920×1200 dp) in „Angebots-Detektiv“: Intro mit drei Fächern, Normalpreis-Karte und Prozent-Schild mit Münzen; nach „Los!“ das falsche Urteil (Knopf wackelt, beide Preis-Karten mit goldener Kante, Kosmo ruft ohne Vorwurf zum Zählen auf), das richtige (Stempel, Kosmo lobt, „Weiter!“), die Fälle 2 und 3 richtig, „Fertig!“ → Belohnung „Detektiv-Ehre!“ mit 2 Sternen; „Weiter“ → Schnäppchen-Stern mit Häkchen und 2 Sternen; in jeder Phase (Intro, Spielen, Fehlversuch, richtig, jeder Fall, Belohnung, Schnäppchen-Stern danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; keine Tastatur, jeder Knopf trägt ein Bild, kein Rechenausdruck; komplett offline',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = detektivWerteJeStufe[0];
      final lauf = await detektivOeffnen(
        tester,
        waechter,
        stufe.alter,
        physisch: Ap5Lauf.tabletGrossQuer,
        dpr: 1,
      );
      final wo = 'Detektiv, 7 Jahre, Lenovo';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;
      expect(
        lauf.bildschirm,
        Ap5Lauf.tabletGrossQuer,
        reason: '$wo: Der Ablauf läuft auf 1920×1200 dp.',
      );

      pruefeIntro(lauf, stufe, wo: wo);
      lauf.pruefeDetektivOhneLesen(stufe: stufe, wo: '$wo (Intro)');
      lauf.pruefeDetektivLayout('$wo (Intro)');

      await lauf.tippen('detektiv_los');
      lauf.pruefeDetektivLayout('$wo (Spielen)');
      await lauf.detektivFalschTippen(wo: '$wo, Fall 1');
      lauf.pruefeDetektivLayout('$wo (Fehlversuch)');
      await lauf.detektivRichtigTippen(fall: 1, wo: '$wo, Fall 1');
      lauf.pruefeDetektivLayout('$wo, Fall 1 (richtig)');
      await lauf.detektivWeiterTippen(fall: 1, faelle: stufe.faelle, wo: '$wo, Fall 1');
      for (var fall = 2; fall <= stufe.faelle; fall++) {
        lauf.pruefeDetektivFall(stufe, wo: '$wo, Fall $fall');
        lauf.pruefeDetektivLayout('$wo, Fall $fall');
        await lauf.detektivRichtigTippen(fall: fall, wo: '$wo, Fall $fall');
        lauf.pruefeDetektivLayout('$wo, Fall $fall (richtig)');
        await lauf.detektivWeiterTippen(
          fall: fall,
          faelle: stufe.faelle,
          sterne: sterneFuerFehler(1),
          wo: '$wo, Fall $fall',
        );
      }
      lauf.pruefeDetektivLayout(
        '$wo (Belohnung)',
        bereich: find.byKey(const Key('belohnung')),
      );
      await weiterZurKachel(lauf, sterne: 2, hudSterneDavor: hudSterneDavor, wo: wo);
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // -------------------------------------------------------------------------
  // AK4: Der dritte Ort des Schnäppchen-Sterns – Sterne, Fortschrittsring,
  //      Raketenteil und Feier; der Fleißstern wird freigeschaltet.
  // -------------------------------------------------------------------------

  /// Die Farbe des Fortschrittsrings [ring] an 24 Stellen rund um den Ring –
  /// auf der Mittellinie des 8 dp breiten Rings, wie das Kind sie sieht (wie
  /// in [Ap6Schritte.ringFarbe]).
  List<Rgba> ringStellen(Ap5Lauf lauf, Finder ring, Bild bild) {
    final rechteck = lauf.tester.getRect(ring);
    final mitte = rechteck.center;
    final radius = rechteck.longestSide / 2;
    final werte = <Rgba>[];
    for (var winkel = 0; winkel < 360; winkel += 15) {
      final bogen = winkel * math.pi / 180;
      final stelle = mitte + Offset(math.cos(bogen), math.sin(bogen)) * radius;
      final wert = bild.an(stelle);
      if (wert.a >= 0) werte.add(wert);
    }
    expect(
      werte,
      hasLength(24),
      reason: 'Der Ring liegt vollständig im Bild ($rechteck).',
    );
    return werte;
  }

  /// Der Text des Text-Widgets mit dem Schlüssel [schluessel].
  String text(WidgetTester tester, String schluessel) =>
      tester.widget<Text>(find.byKey(Key(schluessel))).data!;

  testWidgets(
    'AK4: Kind (7 Jahre) auf dem Fire HD 10, erste Welt, Wunschmond und Brauchwas geschafft, auf dem Schnäppchen-Stern „Zwei Läden“ und „Große oder kleine Packung“ geschafft: In der Übersicht trägt die Rakete Flügel, Lackierung und Antrieb, der Fleißstern das Schloss, der Ring des Schnäppchen-Sterns ist zu zwei Dritteln gefüllt; auf dem Schnäppchen-Stern trägt die Detektiv-Kachel kein Häkchen; das Kind spielt „Angebots-Detektiv“ (drei Fälle richtig → „Fertig!“: 3 Sterne); unter der Belohnung steht keine Feier und Kosmo sagt nur den Satz des Spiels; nach „Weiter“ erscheint die Feier des Schnäppchen-Sterns in der Übersicht – Kosmo lobt per Sprachausgabe den Schnäppchen-Stern und das „Fenster“ (nach dem Satz des Spiels), das Fenster fliegt ein –, sie endet von selbst; danach trägt der Schnäppchen-Stern den Stern im geschlossenen Ring, die Rakete Flügel, Lackierung, Antrieb und Fenster in Farbe, das HUD zählt 3 Sterne, der Fleißstern ist ohne Schloss (die Zinsinsel weiter gesperrt) und Kosmo stellt ihn vor; alles steht in der Datei und überlebt einen Neustart ohne erneute Feier; in jeder Phase sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; komplett offline',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = detektivWerteJeStufe[0];
      final lauf = Ap5Lauf.starten(tester);
      addTearDown(waechter.stoppen);
      lauf.hauptdateiSchreiben(
        lauf.standMitWelten(
          fertig: const [WeltId.welt1, WeltId.wunschmond, WeltId.brauchwas],
          teilweise: const {WeltId.schnaepchenStern: 2},
          alter: stufe.alter,
        ),
      );
      await lauf.bestandskindOeffnen(stufe.alter);
      const wo = 'Abschluss des Schnäppchen-Sterns';
      final planetFarbe = bildpunkt(planetenDerSpezifikation[3].farbe!);
      final ringStern = find.byKey(const Key('fortschritts_ring_schnaepchenStern'));
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;
      expect(hudSterneDavor, 0, reason: '$wo: Das Kind hat noch keine Sterne.');
      final feierLob = KosmoTexte.weltGefeiert(
        WeltId.schnaepchenStern,
        Raketenteil.fenster,
      );

      // 1. Übersicht vorher: Flügel, Lackierung und Antrieb (Teile 1–3) an
      //    der Rakete, der Fleißstern gesperrt, keine Feier, der Ring des
      //    Schnäppchen-Sterns zu zwei Dritteln gefüllt.
      lauf.pruefeTeile({1, 2, 3}, wo: '$wo, Übersicht vorher');
      expect(
        lauf.schlossAn(5),
        findsOneWidget,
        reason: '$wo: Vorher ist der Fleißstern gesperrt.',
      );
      expect(
        find.byKey(const Key('welt_feier')),
        findsNothing,
        reason: '$wo: Vorher steht keine Feier.',
      );
      var bild = await lauf.bildaufnahme();
      var stellen = ringStellen(lauf, ringStern, bild);
      expect(
        stellen.where((c) => farbAbstand(c, planetFarbe) <= 16).length,
        greaterThanOrEqualTo(12),
        reason:
            '$wo: Vorher ist der Ring zu zwei Dritteln in Planetenfarbe gefüllt '
            '(gelesen: $stellen).',
      );
      expect(
        stellen.where((c) => farbAbstand(c, ringOffen) <= 16),
        isNotEmpty,
        reason:
            '$wo: Vorher ist ein Drittel des Rings noch offen – der Fortschrittsring '
            'zeigt den fehlenden Ort (gelesen: $stellen).',
      );
      expect(
        lauf.symbolAn(4, Symbol.stern),
        findsNothing,
        reason: '$wo: Vorher trägt der Planet keinen Stern.',
      );

      // 2. Schnäppchen-Stern: zwei Kacheln mit Häkchen, die Detektiv-Kachel
      //    offen ohne Häkchen.
      await lauf.schnaepchenSternBetreten(wo: wo);
      for (final ort in const ['zweiLaeden', 'packung']) {
        expect(
          lauf.hakenDerKachel(ort),
          isTrue,
          reason: '$wo: Der Ort „$ort“ ist schon geschafft.',
        );
      }
      expect(
        lauf.hakenDerKachel('angebotsDetektiv'),
        isFalse,
        reason: '$wo: Der Angebots-Detektiv ist noch nicht geschafft.',
      );
      expect(
        gesperrt(lauf, 'angebotsDetektiv'),
        isFalse,
        reason: '$wo: Der Angebots-Detektiv ist offen – kein Schloss.',
      );

      // 3. Dritter Ort – Angebots-Detektiv: drei Fälle richtig → Belohnung
      //    mit 3 Sternen. Unter der Belohnung steht keine Feier, Kosmo hat nur
      //    den Satz des Spiels gesagt (Review zu PR #37).
      await lauf.detektivOeffnen(wo: wo);
      pruefeIntro(lauf, stufe, wo: wo);
      lauf.pruefeDetektivLayout('$wo (Intro)');
      await lauf.tippen('detektiv_los');
      for (var fall = 1; fall <= stufe.faelle; fall++) {
        lauf.pruefeDetektivFall(stufe, wo: '$wo, Fall $fall');
        await lauf.detektivRichtigTippen(fall: fall, wo: '$wo, Fall $fall');
        lauf.pruefeDetektivLayout('$wo, Fall $fall (richtig)');
        await lauf.detektivWeiterTippen(
          fall: fall,
          faelle: stufe.faelle,
          sterne: sterneFuerFehler(0),
          wo: '$wo, Fall $fall',
        );
      }
      final spielSatz = lauf.zuletztGesprochen();
      final indexSpielSatz = lauf.gesprochen.indexOf(spielSatz);
      expect(
        find.byKey(const Key('welt_feier')),
        findsNothing,
        reason: '$wo: Unter der Belohnung des dritten Orts steht keine Feier.',
      );
      expect(
        lauf.sprache.hatGesprochen(feierLob),
        isFalse,
        reason:
            '$wo: Unter dem Spiel spricht Kosmo kein Feier-Lob '
            '(gesprochen: ${lauf.gesprochen.skip(indexSpielSatz).toList()}).',
      );
      expect(
        lauf.zuletztGesprochen(),
        spielSatz,
        reason: '$wo: Kosmo sagt den Satz des Spiels – ungestört.',
      );
      await lauf.warteAufDatei(
        (d) => lauf.dateiGeschaffteOrte(WeltId.schnaepchenStern).length == 3,
        'Alle drei Orte des Schnäppchen-Sterns',
      );
      expect(lauf.dateiGeschaffteOrte(WeltId.schnaepchenStern), {
        'zweiLaeden',
        'packung',
        'angebotsDetektiv',
      }, reason: '$wo: Die Datei auf dem Gerät hält alle drei Orte geschafft.');
      expect(
        lauf.hauptdateiLesen()!['sterne'],
        3,
        reason: '$wo: Die Datei zählt die 3 Sterne des Detektivs.',
      );
      lauf.pruefeDetektivLayout(
        '$wo (Belohnung)',
        bereich: find.byKey(const Key('belohnung')),
      );

      // 4. „Weiter“ → zurück in der Übersicht: Erst jetzt erscheint die
      //    Feier des Schnäppchen-Sterns. Nur so weit pumpen, bis das Spiel vom
      //    Bildschirm gewichen ist – ein pumpAndSettle liefe durch die Feier
      //    hindurch und beendete sie, bevor das Kind sie sieht.
      await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('ort_screen_angebotsDetektiv')),
        findsNothing,
        reason: '$wo: „Weiter“ hat das Spiel verlassen.',
      );
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: '$wo: Das Kind steht in der Übersicht.',
      );
      // Kommt die Level-Feier dazu, tippt das Kind erst „Weiter!“.
      if (lauf.sichtbar('levelup_feier')) {
        await tester.tap(find.byKey(const Key('levelup_weiter')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }
      for (final schluessel in const [
        'welt_feier',
        'welt_feier_karte',
        'welt_feier_kosmo',
        'welt_feier_planet',
        'welt_feier_rakete',
        'welt_feier_teil',
      ]) {
        expect(
          find.byKey(Key(schluessel)),
          findsOneWidget,
          reason: '$wo: Die Feier zeigt „$schluessel“.',
        );
      }
      expect(
        find.byType(KonfettiRegen),
        findsOneWidget,
        reason: '$wo: Sternregen – die Feier ist eine Animation.',
      );
      expect(
        text(tester, 'welt_feier_titel'),
        KosmoTexte.weltLob(WeltId.schnaepchenStern),
        reason: '$wo: Die Feier feiert den Schnäppchen-Stern.',
      );
      expect(
        text(tester, 'welt_feier_teil_text'),
        KosmoTexte.raketenteilLob(Raketenteil.fenster),
        reason:
            '$wo: Der Schnäppchen-Stern bringt das vierte Teil, das Fenster '
            '(A1: Teil n für Welt n).',
      );
      expect(
        lauf.sprache.hatGesprochen(feierLob),
        isTrue,
        reason:
            '$wo: Kosmo feiert den Schnäppchen-Stern per Sprachausgabe '
            '(gesprochen: ${lauf.gesprochen.skip(indexSpielSatz).toList()}).',
      );
      expect(
        lauf.gesprochen.indexOf(feierLob),
        greaterThan(indexSpielSatz),
        reason: '$wo: Das Feier-Lob kommt nach dem Satz des Spiels.',
      );
      expect(
        lauf.zuletztGesprochen(),
        feierLob,
        reason: '$wo: Kosmos letzter Satz ist das Feier-Lob.',
      );
      expect(
        find.byKey(const Key('welt_feier_rakete_teil_fenster_fehlt')),
        findsOneWidget,
        reason:
            '$wo: Noch ist das Teil unterwegs – die Rakete der Feier zeigt '
            'die Silhouette.',
      );
      expect(
        lauf.schlossAn(5),
        findsNothing,
        reason:
            '$wo: Der Fleißstern trägt kein Schloss mehr – freigeschaltet.',
      );
      expect(
        find.byKey(const Key('planet_gesperrt_fleissStern')),
        findsNothing,
        reason: '$wo: Der Fleißstern ist nicht mehr als gesperrt markiert.',
      );
      expect(
        find.byKey(const Key('planet_gesperrt_zinsinsel')),
        findsOneWidget,
        reason: '$wo: Die Zinsinsel dahinter bleibt gesperrt.',
      );
      await lauf.fotografierenJetzt('ap9-0-8-schnaepchenstern-feier-fleissstern-frei');

      // 5. Das Fenster fliegt zur Rakete und sitzt; die Feier endet von selbst.
      await tester.pump(const Duration(milliseconds: 1000));
      final flug1 = tester.getRect(find.byKey(const Key('welt_feier_teil')));
      await tester.pump(const Duration(milliseconds: 600));
      final flug2 = tester.getRect(find.byKey(const Key('welt_feier_teil')));
      expect(
        flug2.top,
        greaterThan(flug1.top + 1),
        reason:
            '$wo: Das Teil fliegt – es wandert im Bild zur Rakete '
            '($flug1 → $flug2).',
      );
      await tester.pump(const Duration(milliseconds: 700));
      expect(
        find.byKey(const Key('welt_feier_teil')),
        findsNothing,
        reason: '$wo: Der Flug ist vorbei.',
      );
      expect(
        find.byKey(const Key('welt_feier_rakete_teil_fenster')),
        findsOneWidget,
        reason: '$wo: Das Fenster sitzt in Farbe an der Rakete der Feier.',
      );
      expect(
        find.byKey(const Key('welt_feier_rakete_teil_fenster_fehlt')),
        findsNothing,
        reason: '$wo: Die Silhouette ist weg.',
      );
      expect(
        find.byKey(const Key('welt_feier')),
        findsOneWidget,
        reason: '$wo: Nach gut 2 s feiert die Übersicht noch.',
      );
      final vonSelbstWeg = await lauf.pumpenBis(
        () => !lauf.sichtbar('welt_feier'),
        maximal: const Duration(seconds: 3),
      );
      expect(
        vonSelbstWeg,
        isTrue,
        reason: '$wo: Die Feier endet nach kurzer Zeit von selbst.',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('welt_feier')),
        findsNothing,
        reason: '$wo: Die Feier ist weg.',
      );
      await lauf.warteAufDatei(
        (d) => (d['weltenUngefeiert'] as List?)?.isEmpty ?? true,
        'Das Ende der Feier',
      );

      // 6. Übersicht nach der Feier: Stern im geschlossenen Ring, Rakete mit
      //    Flügel, Lackierung, Antrieb und Fenster, HUD 3 Sterne, Fleißstern
      //    frei, Zinsinsel gesperrt.
      expect(
        lauf.symbolAn(4, Symbol.stern),
        findsOneWidget,
        reason: '$wo: Nach dem Abschluss trägt der Planet den Stern.',
      );
      expect(
        lauf.symbolAn(4, Symbol.rakete),
        findsNothing,
        reason: '$wo: Die Rakete im Planeten ist dem Stern gewichen.',
      );
      bild = await lauf.bildaufnahme();
      stellen = ringStellen(lauf, ringStern, bild);
      expect(
        stellen.where((c) => farbAbstand(c, planetFarbe) > 16),
        isEmpty,
        reason:
            '$wo: Der Ring des Schnäppchen-Sterns ist überall in der Planetenfarbe '
            'geschlossen (gelesen: $stellen).',
      );
      expect(
        stellen.where((c) => farbAbstand(c, ringOffen) <= 16),
        isEmpty,
        reason:
            '$wo: Keine Stelle des Rings zeigt mehr die Farbe des offenen '
            'Rings #2A3A5C (gelesen: $stellen).',
      );
      lauf.pruefeTeile({1, 2, 3, 4}, wo: '$wo, Übersicht nach der Feier');
      expect(lauf.hudSterne(), 3, reason: '$wo: Das HUD zählt 3 Sterne.');
      expect(
        lauf.schlossAn(5),
        findsNothing,
        reason: '$wo: Der Fleißstern ist freigeschaltet.',
      );
      expect(
        lauf.schlossAn(6),
        findsOneWidget,
        reason: '$wo: Die Zinsinsel bleibt gesperrt.',
      );
      lauf.pruefeDetektivLayout('$wo (Übersicht nach der Feier)');

      // 7. Der Schnäppchen-Stern: alle drei Kacheln mit Häkchen und 3 Sternen.
      await lauf.planetAntippen(4);
      expect(
        find.text('Schnäppchen-Stern'),
        findsOneWidget,
        reason: '$wo: Der Schnäppchen-Stern ist betreten.',
      );
      for (final ort in schnaepchenSternOrte) {
        expect(
          lauf.hakenDerKachel(ort),
          isTrue,
          reason: '$wo: Ort „$ort“ geschafft.',
        );
        expect(
          lauf.sterneDerKachel(ort),
          3,
          reason: '$wo: Kachel „$ort“ mit 3 Sternen.',
        );
      }
      lauf.pruefeDetektivLayout('$wo (Schnäppchen-Stern nach der Feier)');

      // 8. Der Fleißstern: Kosmo stellt ihn per Sprachausgabe vor.
      final zuvor = lauf.gesprochen.length;
      await lauf.planetAntippen(5);
      expect(
        lauf.gesprochen.length,
        zuvor + 1,
        reason: '$wo: Kosmo antwortet auf das Antippen mit einem Satz.',
      );
      expect(
        lauf.blasenText(),
        KosmoTexte.weltIntro(WeltId.fleissStern),
        reason: '$wo: Kosmo stellt den Fleißstern vor.',
      );
      expect(
        lauf.zuletztGesprochen(),
        lauf.blasenText(),
        reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht.',
      );
      expect(
        find.text('Fleißstern'),
        findsOneWidget,
        reason:
            '$wo: Unter der Planeten-Reihe steht „Fleißstern“ – der Planet ist '
            'betreten.',
      );

      // 9. Neustart: Alles bleibt – keine erneute Feier, Rakete mit vier
      //    Teilen, Fleißstern frei, drei Häkchen, Datei.
      await lauf.appOeffnen();
      expect(
        find.byKey(const Key('welt_feier')),
        findsNothing,
        reason: '$wo: Nach dem Neustart feiert die App nicht noch einmal.',
      );
      lauf.pruefeTeile({1, 2, 3, 4}, wo: '$wo, nach dem Neustart');
      expect(
        lauf.schlossAn(5),
        findsNothing,
        reason: '$wo: Fleißstern nach Neustart frei.',
      );
      expect(
        lauf.schlossAn(6),
        findsOneWidget,
        reason: '$wo: Zinsinsel nach Neustart gesperrt.',
      );
      expect(
        lauf.hudSterne(),
        3,
        reason: '$wo: Das HUD zählt nach dem Neustart 3 Sterne.',
      );
      expect(lauf.dateiGeschaffteOrte(WeltId.schnaepchenStern), {
        'zweiLaeden',
        'packung',
        'angebotsDetektiv',
      }, reason: '$wo: Die Datei hält nach dem Neustart alle drei Orte.');
      expect(
        lauf.hauptdateiLesen()!['weltenUngefeiert'],
        isEmpty,
        reason: '$wo: Die Feier ist in der Datei als gefeiert vermerkt.',
      );
      expect(
        lauf.symbolAn(4, Symbol.stern),
        findsOneWidget,
        reason: '$wo: Der Planet trägt nach dem Neustart weiter den Stern.',
      );
      await lauf.planetAntippen(4);
      for (final ort in schnaepchenSternOrte) {
        expect(
          lauf.hakenDerKachel(ort),
          isTrue,
          reason: '$wo: Häkchen „$ort“ nach Neustart.',
        );
        expect(
          lauf.sterneDerKachel(ort),
          3,
          reason: '$wo: Sterne „$ort“ nach Neustart.',
        );
      }
      lauf.pruefeDetektivLayout('$wo (Schnäppchen-Stern nach dem Neustart)');
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );
}
