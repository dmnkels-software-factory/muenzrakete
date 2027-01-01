import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/rakete/raketenteil.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/konfetti_regen.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/bild_pixels.dart' show Bild;
import 'ui_kit.dart' show LayoutWaechter;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap4_kit.dart';
import 'sechs_welten_ap5_kit.dart';
import 'sechs_welten_ap6_kit.dart';
import 'welten_ap5_kit.dart';
import 'welten_ap6_kit.dart';

/// Abnahme AP6 (Issue „Sechs neue Welten mit 18 Minispielen“) – Kosmo hat
/// Hunger: die Akzeptanzkriterien des Pakets.
///
/// - AK1: „Bei Kosmo hat Hunger entscheidet das Kind zwischen Brot und Bonbon
///   und erlebt die Folge für Kosmo, ohne Lesen.“
/// - AK2: „Auswahl und Folgen richten sich nach der Altersstufe (Tabelle 1).“
/// - AK3: „Die in diesem Paket neuen Bildschirme haben Touch-Ziele ≥ 48 dp und
///   keine Überlappungen.“
/// - AK4: „Sind alle drei Orte von Brauchwas mindestens einmal geschafft,
///   zählt das für Sterne, Fortschrittsring, Raketenteil und Feier, und der
///   Schnäppchen-Stern wird freigeschaltet.“ – Ein Kind spielt die drei Orte
///   des Brauchwas nacheinander (Rucksack, Einkaufswagen, Kosmo hat Hunger) und
///   schließt damit die Welt ab: die Feier erscheint erst nach „Weiter“ in der
///   vorderen Übersicht (Review zu PR #37), der Ring des Brauchwas schließt
///   sich, die Rakete trägt den Antrieb, der Schnäppchen-Stern wird frei.
///
/// Gespielt wie von einem Kind auf dem Fire HD 10 quer (1280×800 dp) – ein
/// Ablauf auf dem Lenovo Tab M10 Plus (1920×1200 dp) – mit der echten App und
/// der echten Datei-Persistenz in einem echten Temporärverzeichnis als
/// „Gerätespeicher“. Gelesen wird nur, was auf dem Bildschirm steht: die
/// Teller über die Bilder der Snacks (Brot, Apfel, Bonbon, Schokolade – was
/// gesund ist, ist Allgemeinwissen, kein UI-Wissen: [snackIstGesund]), Kosmos
/// Stimmung als Gesicht (Bild-Datei), die Folge als Herz- oder Zahnweh-Symbol
/// (Bild), die Stimmungs-Reihe als Fragezeichen, Herz oder Zahn, Kosmos Sätze
/// über die Sprachausgabe. Die Maße (Runden, Teller je Runde) kommen aus
/// Tabelle 1 der Spezifikation ([kosmoHungerWerteJeStufe]).
///
/// Tabelle 1 nennt vier Stufen, die App hat drei Altersstufen (6–7, 8–9,
/// 10 Jahre): Geprüft werden die Spalten 1–3 auf diese Stufen – die vierte
/// Spalte hat in der App keine Entsprechung (wie in AP1 bis AP5).
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium. Namen „ap6-0-1-…“ bis „ap6-0-8-…“ – das
/// „0“ stellt sie in der Sichtprüfung vor Bilder früherer Issues desselben
/// Paket-Kürzels („ap6-…“), damit die neuen Kosmo-hat-Hunger-Screens sichtbar
/// sind.
void main() {
  autoUpdateGoldenFiles = true;

  /// Öffnet die App mit erster Welt und Wunschmond geschafft (der Brauchwas
  /// ist freigeschaltet), betritt den Brauchwas und öffnet „Kosmo hat Hunger“
  /// – ein Kind von [alter] Jahren vor dem Spiel, auf dem Tablet [physisch]
  /// bei [dpr] (Standard Fire HD 10 quer).
  Future<Ap5Lauf> kosmoHungerOeffnen(
    WidgetTester tester,
    LayoutWaechter waechter,
    int alter, {
    Size physisch = Ap5Lauf.fireHd10Quer,
    double dpr = 1.5,
  }) async {
    final lauf = Ap5Lauf.starten(tester, physisch: physisch, dpr: dpr);
    addTearDown(waechter.stoppen);
    lauf.hauptdateiSchreiben(
      lauf.standMitWelten(
        fertig: const [WeltId.welt1, WeltId.wunschmond],
        alter: alter,
      ),
    );
    await lauf.bestandskindOeffnen(alter);
    await lauf.brauchwasBetreten(wo: 'Kosmo hat Hunger öffnen ($alter Jahre)');
    await lauf.kosmoHungerOeffnen(wo: 'Kosmo hat Hunger öffnen ($alter Jahre)');
    return lauf;
  }

  /// Der Tisch der Runde [runde] (1-basiert) mit den Werten der Stufe: so
  /// viele Teller wie die Stufe verlangt, alle mit ihrem Snack als Bild und
  /// paarweise verschieden, mindestens ein gesunder (Brot, Apfel) und ein
  /// süßer (Bonbon, Schokolade) – das Kind muss sich entscheiden; die
  /// Stimmungs-Reihe hat so viele Fächer wie Runden, im Feld wie im Chip der
  /// Kopfzeile, das laufende und die folgenden offen; Kosmo hat Hunger, keine
  /// Folge, kein Weiter.
  void pruefeRunde(
    Ap5Lauf lauf,
    KosmoHungerStufeWerte stufe, {
    required int runde,
    required String wo,
  }) {
    final teller = lauf.tellerAufDemTisch();
    expect(
      teller,
      hasLength(stufe.snacks),
      reason:
          '$wo: ${stufe.snacks} Teller stehen auf dem Tisch (Tabelle 1, '
          '${stufe.alter} Jahre; gelesen: $teller).',
    );
    expect(
      teller.toSet(),
      hasLength(stufe.snacks),
      reason: '$wo: Alle Teller sind verschieden (gelesen: $teller).',
    );
    for (final id in teller) {
      expect(
        lauf.snackAuf(id),
        id,
        reason: '$wo: Auf dem Teller „$id“ liegt der Snack als Bild.',
      );
    }
    expect(
      lauf.gesundeTeller(),
      isNotEmpty,
      reason: '$wo: Mindestens ein Teller ist gesund – Brot oder Apfel.',
    );
    expect(
      lauf.suesseTeller(),
      isNotEmpty,
      reason:
          '$wo: Mindestens ein Teller ist eine Süßigkeit – Bonbon oder '
          'Schokolade: Das Kind entscheidet zwischen Brot und Bonbon.',
    );
    expect(
      lauf.faecher(),
      stufe.runden,
      reason:
          '$wo: Die Stimmungs-Reihe hat ${stufe.runden} Fächer – so viele '
          'Runden (Tabelle 1).',
    );
    expect(
      lauf.fortschrittFelder(),
      stufe.runden,
      reason: '$wo: Der Fortschritts-Chip zeigt ${stufe.runden} Fächer.',
    );
    for (var i = runde - 1; i < stufe.runden; i++) {
      expect(
        lauf.reihenFach(i),
        'frage',
        reason: '$wo: Das Fach $i (Runde ${i + 1}) ist noch offen.',
      );
    }
    for (var i = 0; i < stufe.runden; i++) {
      expect(
        lauf.fortschrittFeld(i),
        lauf.reihenFach(i),
        reason:
            '$wo: Der Fortschritts-Chip zeigt in Fach $i dasselbe wie die '
            'Reihe im Feld.',
      );
    }
    expect(
      lauf.kosmoGesicht(),
      'kosmo_hunger',
      reason: '$wo: Kosmo hat Hunger – sein Gesicht zeigt es ohne Lesen.',
    );
    expect(
      lauf.folgeSymbol(),
      isNull,
      reason: '$wo: Keine Folge – noch nichts gewählt.',
    );
    expect(
      lauf.sichtbar('kosmoHunger_weiter'),
      isFalse,
      reason: '$wo: Vor der Wahl gibt es kein Weiter.',
    );
  }

  /// Das Intro von „Kosmo hat Hunger“ mit den Werten der Stufe: Kosmo steht
  /// mit hungrigem Gesicht da, die Teller und Fächer in der Zahl der Stufe,
  /// Kosmo sagt die Regel per Sprachausgabe (gesprochen wie in der Blase, mit
  /// „Hunger“, kindgerecht), „Los!“ steht da, kein Weiter, keine Belohnung.
  /// Liefert Kosmos Satz.
  String pruefeIntro(
    Ap5Lauf lauf,
    KosmoHungerStufeWerte stufe, {
    required String wo,
  }) {
    expect(
      lauf.sichtbar('ort_screen_kosmoHunger'),
      isTrue,
      reason: '$wo: „Kosmo hat Hunger“ steht auf dem Bildschirm.',
    );
    expect(
      lauf.sichtbar('kosmoHunger_los'),
      isTrue,
      reason: '$wo: „Los!“ steht da.',
    );
    expect(
      lauf.sichtbar('kosmoHunger_weiter'),
      isFalse,
      reason: '$wo: Vor „Los!“ gibt es kein Weiter.',
    );
    expect(
      lauf.sichtbar('belohnung'),
      isFalse,
      reason: '$wo: Keine Belohnung.',
    );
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
      contains('hunger'),
      reason: '$wo: Kosmo sagt, dass er Hunger hat („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      anyOf(contains('teller'), contains('gut'), contains('tipp')),
      reason: '$wo: Kosmo sagt die Regel – einen Teller antippen („$satz“).',
    );
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Erklärung ist kindgerecht.',
    );
    lauf.pruefeBlaseVollstaendig(wo);
    pruefeRunde(lauf, stufe, runde: 1, wo: wo);
    return satz;
  }

  /// Schließt die Belohnung mit „Weiter“ und prüft, dass das Kind auf dem
  /// Brauchwas steht, die Kachel „Kosmo hat Hunger“ Häkchen und [sterne] Sterne
  /// trägt, das HUD die Sterne zählt und der Fortschritt in der Datei auf dem
  /// Gerät steht. [weitereSterne]: Sterne früherer Erfolge derselben Sitzung.
  Future<void> weiterZurKachel(
    Ap5Lauf lauf, {
    required int sterne,
    required int hudSterneDavor,
    required String wo,
    int weitereSterne = 0,
  }) async {
    await lauf.tippen('belohnung_weiter_button');
    expect(
      find.byKey(const Key('ort_screen_kosmoHunger')),
      findsNothing,
      reason: '$wo: „Weiter“ verlässt „Kosmo hat Hunger“.',
    );
    expect(
      find.text('Brauchwas'),
      findsOneWidget,
      reason: '$wo: „Weiter“ führt zurück auf den Brauchwas.',
    );
    await lauf.levelFeierWegWennDa();
    expect(
      lauf.hakenDerKachel('kosmoHunger'),
      isTrue,
      reason:
          '$wo: Die Kachel „Kosmo hat Hunger“ trägt das Häkchen (Ort geschafft).',
    );
    expect(
      lauf.sterneDerKachel('kosmoHunger'),
      sterne,
      reason: '$wo: Die Kachel „Kosmo hat Hunger“ zeigt $sterne Sterne.',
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
          lauf.dateiKosmoHunger()?['geschafft'] == true &&
          lauf.dateiKosmoHunger()?['sterne'] == sterne,
      'Der geschaffte Fortschritt von Kosmo hat Hunger',
    );
    expect(
      lauf.dateiKosmoHunger(),
      {'geschafft': true, 'sterne': sterne},
      reason:
          '$wo: Die Datei auf dem Gerät hält den Ort mit $sterne Sternen fest.',
    );
    lauf.pruefeKosmoHungerLayout('$wo (Brauchwas nach dem Spiel)');
  }

  // -------------------------------------------------------------------------
  // AK1: Der ganze Ablauf von „Kosmo hat Hunger“ – Brot oder Bonbon, die
  //      Folge für Kosmo; ohne Lesen spielbar.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK1: Kind (7 Jahre) auf dem Fire HD 10 betritt den Brauchwas und tippt „Kosmo hat Hunger“ an: Kosmo steht mit hungrigem Gesicht da (Bild), zwei Teller mit Bildern – ein Brot oder Apfel und ein Bonbon oder Schokolade –, die Stimmungs-Reihe drei Fächer mit Fragezeichen, „Los!“; Kosmo sagt per Sprachausgabe die Regel („Kosmo hat Hunger! Was ist gut für ihn?“); im Intro lässt sich kein Teller wählen; nach „Los!“ sind die Teller wählbar (Kosmo schweigt); das Kind tippt die Süßigkeit an: Kosmo lacht erst („Mmh, süß!“), kein Weiter – dann Zahnweh: trauriges Gesicht, Zahn-Symbol neben Kosmo, das Fach zeigt den Zahn, Kosmo erklärt ohne Vorwurf, „Weiter!“ erscheint; „Weiter!“ → Kosmo hat wieder Hunger, frische Teller, Kosmo sagt es; der gesunde Teller: Kosmo froh, Herz, Kosmo lobt ihn beim Namen, das Fach zeigt das Herz; „Weiter!“ → dritte Runde, der gesunde Teller → „Fertig!“ (Haken statt Pfeil) → Belohnung „Kosmo ist satt!“ mit Kosmo-Bild und 2 Sternen (eine Süßigkeit), Kosmo jubelt; „Nochmal“ legt ein neues Spiel auf (Kosmo hungrig, frische Teller, alle Fächer offen, gleich im Spiel, Kosmo sagt die Regel); die zweite Runde ohne Süßigkeit → 3 Sterne; „Weiter“ führt zum Brauchwas: Die Kachel trägt Häkchen und 3 Sterne, das HUD zählt 5 Sterne, der Fortschritt steht in der Datei und überlebt einen Neustart (der Schnäppchen-Stern bleibt gesperrt); keine Tastatur, jeder Knopf trägt ein Bild, jeder Teller seinen Snack als Bild, Kosmo ist ein Bild, die Folge und die Reihe kommen ohne Text aus; in jeder Phase sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = kosmoHungerWerteJeStufe[0];
      final lauf = await kosmoHungerOeffnen(tester, waechter, stufe.alter);
      const wo = 'Kosmo hat Hunger, 7 Jahre';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

      // 1. Intro: Kosmo hungrig, zwei Teller, drei Fächer, „Los!“.
      final satzIntro = pruefeIntro(lauf, stufe, wo: wo);
      lauf.pruefeKosmoHungerOhneLesen(wo: '$wo (Intro)');
      lauf.pruefeKosmoHungerLayout('$wo (Intro)');
      await lauf.fotografieren('ap6-0-1-kosmo-hunger-intro');
      final suess = lauf.suesseTeller().first;
      expect(
        lauf.istGesund(suess),
        isFalse,
        reason: '$wo: „$suess“ ist die Süßigkeit.',
      );

      // Im Intro lässt sich noch nichts wählen.
      final zuvorIntro = lauf.gesprochen.length;
      await tester.tap(lauf.teller(suess));
      await tester.pumpAndSettle();
      expect(
        lauf.kosmoGesicht(),
        'kosmo_hunger',
        reason: '$wo: Vor „Los!“ passiert nichts – Kosmo hat weiter Hunger.',
      );
      expect(
        lauf.snackAuf(suess),
        suess,
        reason: '$wo: Vor „Los!“ bleibt der Teller voll.',
      );
      expect(
        lauf.gesprochen.length,
        zuvorIntro,
        reason: '$wo: Kosmo sagt vor „Los!“ nichts Neues.',
      );

      // 2. „Los!“: Die Teller sind wählbar, Kosmo schweigt, kein Weiter.
      final zuvorLos = lauf.gesprochen.length;
      await lauf.tippen('kosmoHunger_los');
      expect(
        lauf.sichtbar('kosmoHunger_los'),
        isFalse,
        reason: '$wo: „Los!“ ist weg.',
      );
      expect(
        lauf.sichtbar('kosmoHunger_weiter'),
        isFalse,
        reason: '$wo: Vor der Wahl gibt es kein Weiter.',
      );
      expect(
        lauf.gesprochen.length,
        zuvorLos,
        reason: '$wo: Kosmo hat beim Start keinen neuen Satz gesagt.',
      );
      for (final id in lauf.tellerAufDemTisch()) {
        expect(
          lauf.teller(id).hitTestable(),
          findsOneWidget,
          reason: '$wo: Der Teller „$id“ ist jetzt wählbar (treffbar).',
        );
      }
      lauf.pruefeKosmoHungerOhneLesen(wo: '$wo (Spielen)');
      lauf.pruefeKosmoHungerLayout('$wo (Spielen)');

      // 3. Runde 1 – die Süßigkeit: Kosmo lacht erst, dann Zahnweh.
      await lauf.suessigkeitWaehlen(suess, runde: 1, wo: '$wo, Runde 1');
      lauf.pruefeKosmoHungerOhneLesen(wo: '$wo (Zahnweh)');
      lauf.pruefeKosmoHungerLayout('$wo (Zahnweh)');
      await lauf.fotografieren('ap6-0-2-kosmo-hunger-zahnweh');

      // 4. „Weiter!“ → Runde 2: Kosmo hat wieder Hunger, frische Teller.
      await lauf.weiterTippen(
        runde: 1,
        runden: stufe.runden,
        wo: '$wo, Runde 1',
      );
      pruefeRunde(lauf, stufe, runde: 2, wo: '$wo, Runde 2');
      expect(
        lauf.reihenFach(0),
        'zahnweh',
        reason:
            '$wo, Runde 2: Das Fach der ersten Runde zeigt weiter den Zahn.',
      );
      lauf.pruefeKosmoHungerLayout('$wo, Runde 2');

      // 5. Runde 2 – der gesunde Teller: Kosmo froh, Herz, Lob beim Namen.
      final gesund2 = lauf.gesundeTeller().first;
      await lauf.gesundWaehlen(gesund2, runde: 2, wo: '$wo, Runde 2');
      lauf.pruefeKosmoHungerOhneLesen(wo: '$wo, Runde 2 (Herz)');
      lauf.pruefeKosmoHungerLayout('$wo, Runde 2 (Herz)');
      await lauf.fotografieren('ap6-0-3-kosmo-hunger-brot-herz');

      // 6. „Weiter!“ → Runde 3 (die letzte).
      await lauf.weiterTippen(
        runde: 2,
        runden: stufe.runden,
        wo: '$wo, Runde 2',
      );
      pruefeRunde(lauf, stufe, runde: 3, wo: '$wo, Runde 3');
      expect(
        lauf.stimmungsReihe(),
        ['zahnweh', 'herz', 'frage'],
        reason:
            '$wo, Runde 3: Die Stimmungs-Reihe zeigt Zahn, Herz und ein offenes Fach.',
      );
      lauf.pruefeKosmoHungerLayout('$wo, Runde 3');

      // 7. Runde 3 – der gesunde Teller → „Fertig!“ → Belohnung mit 2 Sternen.
      final gesund3 = lauf.gesundeTeller().first;
      await lauf.gesundWaehlen(gesund3, runde: 3, wo: '$wo, Runde 3');
      lauf.pruefeKosmoHungerLayout('$wo, Runde 3 (Herz)');
      await lauf.weiterTippen(
        runde: 3,
        runden: stufe.runden,
        wo: '$wo, Runde 3',
      );
      expect(lauf.stimmungsReihe(), [
        'zahnweh',
        'herz',
        'herz',
      ], reason: '$wo: Alle drei Fächer sind gefüllt – Zahn, Herz, Herz.');
      await lauf.warteAufDatei(
        (d) =>
            lauf.dateiKosmoHunger()?['geschafft'] == true &&
            lauf.dateiKosmoHunger()?['sterne'] == 2,
        'Der geschaffte Fortschritt von Kosmo hat Hunger (erste Runde, 2 Sterne)',
      );
      lauf.pruefeKosmoHungerLayout(
        '$wo (Belohnung)',
        bereich: find.byKey(const Key('belohnung')),
      );
      await lauf.fotografieren('ap6-0-4-kosmo-hunger-belohnung');

      // 8. „Nochmal“: ein neues Spiel – Kosmo hungrig, frische Teller, alle
      //    Fächer offen, gleich im Spiel, Kosmo sagt die Regel.
      const wo2 = '$wo (zweite Runde)';
      final zuvorNochmal = lauf.gesprochen.length;
      await lauf.tippen('belohnung_nochmal_button');
      expect(
        lauf.sichtbar('belohnung'),
        isFalse,
        reason: '$wo2: „Nochmal“ schließt die Belohnung.',
      );
      expect(
        lauf.sichtbar('kosmoHunger_los'),
        isFalse,
        reason: '$wo2: Kein neues Intro – das Spiel ist gleich im Spiel.',
      );
      pruefeRunde(lauf, stufe, runde: 1, wo: wo2);
      for (final id in lauf.tellerAufDemTisch()) {
        expect(
          lauf.teller(id).hitTestable(),
          findsOneWidget,
          reason: '$wo2: Der Teller „$id“ ist gleich wählbar.',
        );
      }
      lauf.pruefeKosmoSpricht(zuvorNochmal, wo: '$wo2 (Nochmal)');
      expect(
        lauf.zuletztGesprochen(),
        satzIntro,
        reason: '$wo2: Kosmo sagt die Regel („$satzIntro“).',
      );
      lauf.pruefeKosmoHungerOhneLesen(wo: wo2);
      lauf.pruefeKosmoHungerLayout('$wo2 (Nochmal)');

      // 9. Die zweite Runde ohne Süßigkeit → 3 Sterne.
      for (var runde = 1; runde <= stufe.runden; runde++) {
        pruefeRunde(lauf, stufe, runde: runde, wo: '$wo2, Runde $runde');
        lauf.pruefeKosmoHungerLayout('$wo2, Runde $runde');
        await lauf.gesundWaehlen(
          lauf.gesundeTeller().first,
          runde: runde,
          wo: '$wo2, Runde $runde',
        );
        lauf.pruefeKosmoHungerLayout('$wo2, Runde $runde (Herz)');
        await lauf.weiterTippen(
          runde: runde,
          runden: stufe.runden,
          wo: '$wo2, Runde $runde',
        );
      }
      expect(
        lauf.stimmungsReihe(),
        everyElement('herz'),
        reason: '$wo2: Drei Herzen – keine Süßigkeit.',
      );
      await lauf.warteAufDatei(
        (d) =>
            lauf.dateiKosmoHunger()?['geschafft'] == true &&
            lauf.dateiKosmoHunger()?['sterne'] == 3,
        'Der geschaffte Fortschritt von Kosmo hat Hunger (zweite Runde, 3 Sterne)',
      );
      lauf.pruefeKosmoHungerLayout(
        '$wo2 (Belohnung)',
        bereich: find.byKey(const Key('belohnung')),
      );

      // 10. „Weiter“ → Brauchwas: Häkchen und 3 Sterne, HUD, Datei; Rucksack
      //     und Einkaufswagen offen, der Schnäppchen-Stern gesperrt.
      await weiterZurKachel(
        lauf,
        sterne: 3,
        hudSterneDavor: hudSterneDavor,
        weitereSterne: 2,
        wo: wo2,
      );
      expect(
        lauf.hakenDerKachel('rucksack'),
        isFalse,
        reason: '$wo2: Der Rucksack ist noch offen.',
      );
      expect(
        lauf.hakenDerKachel('einkaufswagen'),
        isFalse,
        reason: '$wo2: Der Einkaufswagen ist noch offen.',
      );
      expect(
        lauf.schlossAn(4),
        findsOneWidget,
        reason:
            '$wo2: Der Schnäppchen-Stern bleibt gesperrt – der Brauchwas ist '
            'noch nicht abgeschlossen.',
      );
      await lauf.fotografieren('ap6-0-5-brauchwas-kosmo-hunger-haken');

      // 11. Neustart: Der Fortschritt bleibt.
      await lauf.appOeffnen();
      expect(
        lauf.schlossAn(3),
        findsNothing,
        reason: 'Nach dem Neustart: Der Brauchwas ist frei.',
      );
      await lauf.brauchwasBetreten(wo: 'Nach dem Neustart');
      expect(
        lauf.hakenDerKachel('kosmoHunger'),
        isTrue,
        reason: 'Nach dem Neustart: Die Kachel trägt ihr Häkchen weiter.',
      );
      expect(
        lauf.sterneDerKachel('kosmoHunger'),
        3,
        reason: 'Nach dem Neustart: Die Kachel zeigt weiter 3 Sterne.',
      );
      expect(
        lauf.dateiKosmoHunger(),
        {'geschafft': true, 'sterne': 3},
        reason: 'Nach dem Neustart: Der Fortschritt steht weiter in der Datei.',
      );
      expect(
        lauf.hauptdateiLesen()!['sterne'],
        hudSterneDavor + 5,
        reason: 'Nach dem Neustart: Die Datei zählt die Sterne beider Erfolge.',
      );
      expect(
        lauf.schlossAn(4),
        findsOneWidget,
        reason: 'Nach dem Neustart: Schnäppchen-Stern gesperrt.',
      );
      lauf.pruefeKosmoHungerLayout('Nach dem Neustart (Brauchwas)');
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // -------------------------------------------------------------------------
  // AK2/AK3: Werte je Altersstufe – ein Kind von 7, 9 und 10 Jahren (die
  // drei Altersstufen der App) spielt dieselbe Runde: Teller je Runde und
  // Runden nach Tabelle 1; in jeder Phase sind alle Touch-Ziele ≥ 48 dp,
  // treffbar und nichts überlappt.
  // -------------------------------------------------------------------------

  for (final stufe in kosmoHungerWerteJeStufe) {
    testWidgets(
      'AK2/AK3: Kind (${stufe.alter} Jahre) auf dem Fire HD 10 öffnet „Kosmo hat Hunger“: ${stufe.snacks} Teller je Runde mit Bildern (mindestens ein gesunder und eine Süßigkeit), die Stimmungs-Reihe ${stufe.runden} Fächer; nach „Los!“ in Runde 1 die Süßigkeit (Kosmo lacht, dann Zahnweh, das Fach zeigt den Zahn), „Weiter!“; die Runden 2 bis ${stufe.runden} mit dem gesunden Teller (Herz, Kosmo lobt beim Namen, „Weiter!“ bzw. „Fertig!“) – in jeder Runde ${stufe.snacks} Teller mit mindestens einem gesunden und einem süßen; „Fertig!“ → Belohnung „Kosmo ist satt!“ mit 2 Sternen (eine Süßigkeit), Kosmo jubelt; „Weiter“ → die Kachel trägt Häkchen und 2 Sterne, das HUD zählt sie, die Datei hält den Ort; in jeder Phase (Intro, Spielen, Zahnweh, jede Runde, Belohnung, Brauchwas danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; keine Tastatur, jeder Knopf trägt ein Bild',
      (tester) async {
        final waechter = LayoutWaechter();
        final lauf = await kosmoHungerOeffnen(tester, waechter, stufe.alter);
        final wo = 'Kosmo hat Hunger, ${stufe.alter} Jahre';
        final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

        // 1. Intro mit den Werten der Stufe.
        pruefeIntro(lauf, stufe, wo: wo);
        lauf.pruefeKosmoHungerOhneLesen(wo: '$wo (Intro)');
        lauf.pruefeKosmoHungerLayout('$wo (Intro)');
        if (stufe.snacks > 2) {
          await lauf.fotografieren('ap6-0-6-kosmo-hunger-stufe-10-drei-teller');
        }

        // 2. „Los!“ – Runde 1 mit der Süßigkeit (ein Fehlversuch).
        await lauf.tippen('kosmoHunger_los');
        lauf.pruefeKosmoHungerLayout('$wo (Spielen)');
        await lauf.suessigkeitWaehlen(
          lauf.suesseTeller().first,
          runde: 1,
          wo: '$wo, Runde 1',
        );
        lauf.pruefeKosmoHungerLayout('$wo (Zahnweh)');
        await lauf.weiterTippen(
          runde: 1,
          runden: stufe.runden,
          wo: '$wo, Runde 1',
        );

        // 3. Die Runden 2 bis Ende mit dem gesunden Teller.
        for (var runde = 2; runde <= stufe.runden; runde++) {
          pruefeRunde(lauf, stufe, runde: runde, wo: '$wo, Runde $runde');
          lauf.pruefeKosmoHungerLayout('$wo, Runde $runde');
          await lauf.gesundWaehlen(
            lauf.gesundeTeller().first,
            runde: runde,
            wo: '$wo, Runde $runde',
          );
          lauf.pruefeKosmoHungerLayout('$wo, Runde $runde (Herz)');
          await lauf.weiterTippen(
            runde: runde,
            runden: stufe.runden,
            wo: '$wo, Runde $runde',
          );
        }
        expect(
          lauf.stimmungsReihe(),
          ['zahnweh', for (var i = 1; i < stufe.runden; i++) 'herz'],
          reason:
              '$wo: Die Stimmungs-Reihe zeigt ${stufe.runden} Folgen – einen Zahn '
              'und ${stufe.runden - 1} Herz(en).',
        );
        await lauf.warteAufDatei(
          (d) =>
              lauf.dateiKosmoHunger()?['geschafft'] == true &&
              lauf.dateiKosmoHunger()?['sterne'] == 2,
          'Der geschaffte Fortschritt von Kosmo hat Hunger',
        );
        lauf.pruefeKosmoHungerLayout(
          '$wo (Belohnung)',
          bereich: find.byKey(const Key('belohnung')),
        );

        // 4. „Weiter“ → Kachel mit Häkchen und 2 Sternen.
        await weiterZurKachel(
          lauf,
          sterne: 2,
          hudSterneDavor: hudSterneDavor,
          wo: wo,
        );
        waechter.pruefen();
        expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      },
    );
  }

  // -------------------------------------------------------------------------
  // AK3: Auf dem Lenovo Tab M10 Plus (1920×1200 dp) derselbe Ablauf mit
  // Süßigkeit und Folgen – in jeder Phase sind alle Touch-Ziele ≥ 48 dp,
  // treffbar, nichts überlappt.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK3: Kind (7 Jahre) auf dem Lenovo Tab M10 Plus (1920×1200 dp) in „Kosmo hat Hunger“: Intro mit zwei Tellern und drei Fächern; nach „Los!“ die Süßigkeit (Kosmo lacht, dann Zahnweh mit Zahn-Symbol), „Weiter!“ → Runde 2, der gesunde Teller (Herz), „Weiter!“ → Runde 3, der gesunde Teller (Herz), „Fertig!“ → Belohnung „Kosmo ist satt!“ mit 2 Sternen; „Weiter“ → Brauchwas mit Häkchen und 2 Sternen; in jeder Phase (Intro, Spielen, Zahnweh, Runden, Belohnung, Brauchwas danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; keine Tastatur, jeder Knopf trägt ein Bild',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = kosmoHungerWerteJeStufe[0];
      final lauf = await kosmoHungerOeffnen(
        tester,
        waechter,
        stufe.alter,
        physisch: Ap5Lauf.tabletGrossQuer,
        dpr: 1,
      );
      final wo = 'Kosmo hat Hunger, 7 Jahre, Lenovo';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;
      expect(
        lauf.bildschirm,
        Ap5Lauf.tabletGrossQuer,
        reason: '$wo: Der Ablauf läuft auf 1920×1200 dp.',
      );

      pruefeIntro(lauf, stufe, wo: wo);
      lauf.pruefeKosmoHungerOhneLesen(wo: '$wo (Intro)');
      lauf.pruefeKosmoHungerLayout('$wo (Intro)');

      await lauf.tippen('kosmoHunger_los');
      lauf.pruefeKosmoHungerLayout('$wo (Spielen)');
      await lauf.suessigkeitWaehlen(
        lauf.suesseTeller().first,
        runde: 1,
        wo: '$wo, Runde 1',
      );
      lauf.pruefeKosmoHungerLayout('$wo (Zahnweh)');
      await lauf.weiterTippen(
        runde: 1,
        runden: stufe.runden,
        wo: '$wo, Runde 1',
      );
      for (var runde = 2; runde <= stufe.runden; runde++) {
        pruefeRunde(lauf, stufe, runde: runde, wo: '$wo, Runde $runde');
        lauf.pruefeKosmoHungerLayout('$wo, Runde $runde');
        await lauf.gesundWaehlen(
          lauf.gesundeTeller().first,
          runde: runde,
          wo: '$wo, Runde $runde',
        );
        lauf.pruefeKosmoHungerLayout('$wo, Runde $runde (Herz)');
        await lauf.weiterTippen(
          runde: runde,
          runden: stufe.runden,
          wo: '$wo, Runde $runde',
        );
      }
      lauf.pruefeKosmoHungerLayout(
        '$wo (Belohnung)',
        bereich: find.byKey(const Key('belohnung')),
      );
      await weiterZurKachel(
        lauf,
        sterne: 2,
        hudSterneDavor: hudSterneDavor,
        wo: wo,
      );
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // -------------------------------------------------------------------------
  // AK4: Der dritte Ort des Brauchwas – Sterne, Fortschrittsring,
  //      Raketenteil und Feier; der Schnäppchen-Stern wird freigeschaltet.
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
    'AK4: Kind (7 Jahre) auf dem Fire HD 10, erste Welt und Wunschmond geschafft: In der Übersicht trägt die Rakete Flügel und Lackierung, der Schnäppchen-Stern und der Fleißstern das Schloss; auf dem Brauchwas (Rakete im Planeten, drei offene Kacheln ohne Häkchen) spielt das Kind die drei Orte nacheinander – Rucksack packen (die zwei nötigen Sachen, Haken: 3 Sterne), Einkaufswagen (die drei Zettel-Waren, Kasse: 3 Sterne), Kosmo hat Hunger (drei Runden gesund, „Fertig!“: 3 Sterne) –; nach zwei Orten ist der Ring zu zwei Dritteln gefüllt (ein Drittel offen), der Schnäppchen-Stern noch gesperrt; unter der letzten Belohnung steht keine Feier und Kosmo sagt nur den Satz des Spiels; nach „Weiter“ erscheint die Feier des Brauchwas in der Übersicht – Kosmo lobt per Sprachausgabe den Brauchwas und den „Antrieb“ (nach dem Satz des Spiels), der Antrieb fliegt ein –, sie endet von selbst; danach trägt der Brauchwas den Stern im geschlossenen Ring, die Rakete Flügel, Lackierung und Antrieb in Farbe, das HUD zählt 9 Sterne, der Schnäppchen-Stern ist ohne Schloss (der Fleißstern weiter gesperrt) und Kosmo stellt ihn vor; alles steht in der Datei und überlebt einen Neustart ohne erneute Feier',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = kosmoHungerWerteJeStufe[0];
      final rucksack = rucksackWerteJeStufe.firstWhere(
        (s) => s.alter == stufe.alter,
      );
      final wagen = einkaufswagenWerteJeStufe.firstWhere(
        (s) => s.alter == stufe.alter,
      );
      final lauf = Ap5Lauf.starten(tester);
      addTearDown(waechter.stoppen);
      lauf.hauptdateiSchreiben(
        lauf.standMitWelten(
          fertig: const [WeltId.welt1, WeltId.wunschmond],
          alter: stufe.alter,
        ),
      );
      await lauf.bestandskindOeffnen(stufe.alter);
      const wo = 'Abschluss des Brauchwas';
      final planetFarbe = bildpunkt(planetenDerSpezifikation[2].farbe!);
      final ringBrauchwas = find.byKey(
        const Key('fortschritts_ring_brauchwas'),
      );
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;
      expect(hudSterneDavor, 0, reason: '$wo: Das Kind hat noch keine Sterne.');
      final feierLob = KosmoTexte.weltGefeiert(
        WeltId.brauchwas,
        Raketenteil.antrieb,
      );

      // 1. Übersicht vorher: Flügel und Lackierung (Teile 1 und 2) an der
      //    Rakete, der Schnäppchen-Stern und der Fleißstern gesperrt, keine
      //    Feier.
      lauf.pruefeTeile({1, 2}, wo: '$wo, Übersicht vorher');
      expect(
        lauf.schlossAn(4),
        findsOneWidget,
        reason: '$wo: Vorher ist der Schnäppchen-Stern gesperrt.',
      );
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

      // 2. Brauchwas: drei offene Kacheln ohne Häkchen, die Rakete (kein
      //    Stern) im Planeten.
      await lauf.brauchwasBetreten(wo: wo);
      for (final ort in brauchwasOrte) {
        expect(
          find.descendant(
            of: lauf.ortKachel(ort),
            matching: find.byKey(const Key('ort_schloss')),
          ),
          findsNothing,
          reason: '$wo: Der Ort „$ort“ ist offen.',
        );
        expect(
          lauf.hakenDerKachel(ort),
          isFalse,
          reason: '$wo: Der Ort „$ort“ ist noch nicht geschafft.',
        );
      }
      expect(
        lauf.symbolAn(3, Symbol.rakete),
        findsOneWidget,
        reason: '$wo: Vorher zeigt der Planet des Brauchwas die Rakete.',
      );
      expect(
        lauf.symbolAn(3, Symbol.stern),
        findsNothing,
        reason: '$wo: Vorher trägt der Planet keinen Stern.',
      );

      // 3. Erster Ort – Rucksack packen: die nötigen Sachen einpacken, Haken
      //    → Belohnung mit 3 Sternen.
      await lauf.rucksackOeffnen(wo: wo);
      await lauf.tippen('rucksack_los');
      final noetige = lauf.rucksackNoetigeAufDemTisch();
      expect(
        noetige,
        hasLength(rucksack.benoetigt),
        reason: '$wo: Der Ausflug braucht ${rucksack.benoetigt} Sachen.',
      );
      for (final id in noetige) {
        await lauf.rucksackEinpacken(id, wo: '$wo, Rucksack');
      }
      await lauf.rucksackFertig(wo: wo, sterne: 3);
      await lauf.warteAufDatei(
        (d) => lauf.dateiGeschaffteOrte(WeltId.brauchwas).contains('rucksack'),
        'Der Fortschritt des Rucksack-Packens',
      );
      await lauf.tippen('belohnung_weiter_button');
      await lauf.levelFeierWegWennDa();
      expect(
        lauf.hakenDerKachel('rucksack'),
        isTrue,
        reason: '$wo: Rucksack geschafft.',
      );
      expect(
        lauf.sterneDerKachel('rucksack'),
        3,
        reason: '$wo: Rucksack-Kachel mit 3 Sternen.',
      );
      expect(
        lauf.hudSterne(),
        3,
        reason: '$wo: Das HUD zählt die 3 Sterne des Rucksacks.',
      );
      expect(
        find.byKey(const Key('welt_feier')),
        findsNothing,
        reason: '$wo: Nach einem Ort gibt es nichts zu feiern.',
      );

      // 4. Zweiter Ort – Einkaufswagen: die Zettel-Waren einlegen, Kasse
      //    → Belohnung mit 3 Sternen. Danach ist der Ring zu zwei Dritteln
      //    gefüllt.
      await lauf.einkaufswagenOeffnen(wo: wo);
      await lauf.tippen('einkaufswagen_los');
      final zettel = lauf.zettelIds();
      expect(
        zettel,
        hasLength(wagen.benoetigt),
        reason: '$wo: Auf dem Zettel stehen ${wagen.benoetigt} Waren.',
      );
      for (final id in zettel) {
        await lauf.wareLegen(id, wo: '$wo, Einkaufswagen', erwartet: 'rein');
      }
      await lauf.kasse(wo: wo, erwartet: 'geschafft', sterne: 3);
      await lauf.warteAufDatei(
        (d) => lauf
            .dateiGeschaffteOrte(WeltId.brauchwas)
            .contains('einkaufswagen'),
        'Der Fortschritt des Einkaufswagens',
      );
      await lauf.tippen('belohnung_weiter_button');
      await lauf.levelFeierWegWennDa();
      expect(
        lauf.hakenDerKachel('einkaufswagen'),
        isTrue,
        reason: '$wo: Einkaufswagen geschafft.',
      );
      expect(lauf.hudSterne(), 6, reason: '$wo: Das HUD zählt 6 Sterne.');
      expect(
        lauf.symbolAn(3, Symbol.stern),
        findsNothing,
        reason: '$wo: Nach zwei Orten trägt der Planet noch keinen Stern.',
      );
      var bild = await lauf.bildaufnahme();
      var stellen = ringStellen(lauf, ringBrauchwas, bild);
      expect(
        stellen.where((c) => farbAbstand(c, planetFarbe) <= 16).length,
        greaterThanOrEqualTo(12),
        reason:
            '$wo: Nach zwei Orten ist der Ring zu zwei Dritteln in '
            'Planetenfarbe gefüllt (gelesen: $stellen).',
      );
      expect(
        stellen.where((c) => farbAbstand(c, ringOffen) <= 16),
        isNotEmpty,
        reason:
            '$wo: Nach zwei Orten ist ein Drittel des Rings noch offen – der '
            'Fortschrittsring zeigt den fehlenden Ort (gelesen: $stellen).',
      );
      expect(
        lauf.schlossAn(4),
        findsOneWidget,
        reason: '$wo: Nach zwei Orten ist der Schnäppchen-Stern noch gesperrt.',
      );
      expect(
        find.byKey(const Key('welt_feier')),
        findsNothing,
        reason: '$wo: Nach zwei Orten gibt es nichts zu feiern.',
      );

      // 5. Dritter Ort – Kosmo hat Hunger: drei Runden gesund → Belohnung mit
      //    3 Sternen. Unter der Belohnung steht keine Feier, Kosmo hat nur
      //    den Satz des Spiels gesagt (Review zu PR #37).
      await lauf.kosmoHungerOeffnen(wo: wo);
      pruefeIntro(lauf, stufe, wo: wo);
      await lauf.tippen('kosmoHunger_los');
      for (var runde = 1; runde <= stufe.runden; runde++) {
        pruefeRunde(lauf, stufe, runde: runde, wo: '$wo, Runde $runde');
        await lauf.gesundWaehlen(
          lauf.gesundeTeller().first,
          runde: runde,
          wo: '$wo, Runde $runde',
        );
        await lauf.weiterTippen(
          runde: runde,
          runden: stufe.runden,
          wo: '$wo, Runde $runde',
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
        (d) => lauf.dateiGeschaffteOrte(WeltId.brauchwas).length == 3,
        'Alle drei Orte des Brauchwas',
      );
      expect(lauf.dateiGeschaffteOrte(WeltId.brauchwas), {
        'rucksack',
        'einkaufswagen',
        'kosmoHunger',
      }, reason: '$wo: Die Datei auf dem Gerät hält alle drei Orte geschafft.');
      expect(
        lauf.hauptdateiLesen()!['sterne'],
        9,
        reason: '$wo: Die Datei zählt die 9 Sterne der drei Orte.',
      );

      // 6. „Weiter“ → zurück in der Übersicht: Erst jetzt erscheint die
      //    Feier des Brauchwas. Nur so weit pumpen, bis der Ort vom
      //    Bildschirm gewichen ist – ein pumpAndSettle liefe durch die Feier
      //    hindurch und beendete sie, bevor das Kind sie sieht.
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
        KosmoTexte.weltLob(WeltId.brauchwas),
        reason: '$wo: Die Feier feiert den Brauchwas.',
      );
      expect(
        text(tester, 'welt_feier_teil_text'),
        'Deine Rakete bekommt Antrieb!',
        reason:
            '$wo: Der Brauchwas bringt das dritte Teil, den Antrieb '
            '(A1: Teil n für Welt n).',
      );
      expect(
        lauf.sprache.hatGesprochen(feierLob),
        isTrue,
        reason:
            '$wo: Kosmo feiert den Brauchwas per Sprachausgabe '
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
        find.byKey(const Key('welt_feier_rakete_teil_antrieb_fehlt')),
        findsOneWidget,
        reason:
            '$wo: Noch ist das Teil unterwegs – die Rakete der Feier zeigt '
            'die Silhouette.',
      );
      expect(
        lauf.schlossAn(4),
        findsNothing,
        reason:
            '$wo: Der Schnäppchen-Stern trägt kein Schloss mehr – freigeschaltet.',
      );
      expect(
        find.byKey(const Key('planet_gesperrt_schnaepchenStern')),
        findsNothing,
        reason:
            '$wo: Der Schnäppchen-Stern ist nicht mehr als gesperrt markiert.',
      );
      expect(
        find.byKey(const Key('planet_gesperrt_fleissStern')),
        findsOneWidget,
        reason: '$wo: Der Fleißstern dahinter bleibt gesperrt.',
      );
      await lauf.fotografierenJetzt('ap6-0-7-brauchwas-feier');

      // 7. Der Antrieb fliegt zur Rakete und sitzt; die Feier endet von selbst.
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
        find.byKey(const Key('welt_feier_rakete_teil_antrieb')),
        findsOneWidget,
        reason: '$wo: Der Antrieb sitzt in Farbe an der Rakete der Feier.',
      );
      expect(
        find.byKey(const Key('welt_feier_rakete_teil_antrieb_fehlt')),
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

      // 8. Übersicht nach der Feier: Stern im geschlossenen Ring, Rakete mit
      //    Flügel, Lackierung und Antrieb, HUD 9 Sterne, Schnäppchen-Stern
      //    frei, Fleißstern gesperrt.
      expect(
        lauf.symbolAn(3, Symbol.stern),
        findsOneWidget,
        reason: '$wo: Nach dem Abschluss trägt der Planet den Stern.',
      );
      expect(
        lauf.symbolAn(3, Symbol.rakete),
        findsNothing,
        reason: '$wo: Die Rakete im Planeten ist dem Stern gewichen.',
      );
      bild = await lauf.bildaufnahme();
      stellen = ringStellen(lauf, ringBrauchwas, bild);
      expect(
        stellen.where((c) => farbAbstand(c, planetFarbe) > 16),
        isEmpty,
        reason:
            '$wo: Der Ring des Brauchwas ist überall in der Planetenfarbe '
            '#FF9F45 geschlossen (gelesen: $stellen).',
      );
      expect(
        stellen.where((c) => farbAbstand(c, ringOffen) <= 16),
        isEmpty,
        reason:
            '$wo: Keine Stelle des Rings zeigt mehr die Farbe des offenen '
            'Rings #2A3A5C (gelesen: $stellen).',
      );
      lauf.pruefeTeile({1, 2, 3}, wo: '$wo, Übersicht nach der Feier');
      expect(lauf.hudSterne(), 9, reason: '$wo: Das HUD zählt 9 Sterne.');
      expect(
        lauf.schlossAn(4),
        findsNothing,
        reason: '$wo: Der Schnäppchen-Stern ist freigeschaltet.',
      );
      expect(
        lauf.schlossAn(5),
        findsOneWidget,
        reason: '$wo: Der Fleißstern bleibt gesperrt.',
      );
      lauf.pruefeKosmoHungerLayout('$wo (Übersicht nach der Feier)');

      // 9. Der Brauchwas: alle drei Kacheln mit Häkchen und 3 Sternen.
      await lauf.planetAntippen(3);
      expect(
        find.text('Brauchwas'),
        findsOneWidget,
        reason: '$wo: Der Brauchwas ist betreten.',
      );
      for (final ort in brauchwasOrte) {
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
      lauf.pruefeKosmoHungerLayout('$wo (Brauchwas nach der Feier)');
      await lauf.fotografieren(
        'ap6-0-8-brauchwas-abgeschlossen-schnaeppchen-stern-frei',
      );

      // 10. Der Schnäppchen-Stern: Kosmo stellt ihn per Sprachausgabe vor.
      final zuvor = lauf.gesprochen.length;
      await lauf.planetAntippen(4);
      expect(
        lauf.gesprochen.length,
        zuvor + 1,
        reason: '$wo: Kosmo antwortet auf das Antippen mit einem Satz.',
      );
      expect(
        lauf.blasenText(),
        KosmoTexte.weltIntro(WeltId.schnaepchenStern),
        reason: '$wo: Kosmo stellt den Schnäppchen-Stern vor.',
      );
      expect(
        lauf.zuletztGesprochen(),
        lauf.blasenText(),
        reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht.',
      );
      expect(
        find.text('Schnäppchen-Stern'),
        findsOneWidget,
        reason:
            '$wo: Unter der Planeten-Reihe steht „Schnäppchen-Stern“ – '
            'der Planet ist betreten.',
      );

      // 11. Neustart: Alles bleibt – keine erneute Feier, Rakete mit drei
      //     Teilen, Schnäppchen-Stern frei, drei Häkchen, Datei.
      await lauf.appOeffnen();
      expect(
        find.byKey(const Key('welt_feier')),
        findsNothing,
        reason: '$wo: Nach dem Neustart feiert die App nicht noch einmal.',
      );
      lauf.pruefeTeile({1, 2, 3}, wo: '$wo, nach dem Neustart');
      expect(
        lauf.schlossAn(4),
        findsNothing,
        reason: '$wo: Schnäppchen-Stern nach Neustart frei.',
      );
      expect(
        lauf.schlossAn(5),
        findsOneWidget,
        reason: '$wo: Fleißstern nach Neustart gesperrt.',
      );
      expect(
        lauf.hudSterne(),
        9,
        reason: '$wo: Das HUD zählt nach dem Neustart 9 Sterne.',
      );
      expect(lauf.dateiGeschaffteOrte(WeltId.brauchwas), {
        'rucksack',
        'einkaufswagen',
        'kosmoHunger',
      }, reason: '$wo: Die Datei hält nach dem Neustart alle drei Orte.');
      expect(
        lauf.hauptdateiLesen()!['weltenUngefeiert'],
        isEmpty,
        reason: '$wo: Die Feier ist in der Datei als gefeiert vermerkt.',
      );
      expect(
        lauf.symbolAn(3, Symbol.stern),
        findsOneWidget,
        reason: '$wo: Der Planet trägt nach dem Neustart weiter den Stern.',
      );
      await lauf.planetAntippen(3);
      for (final ort in brauchwasOrte) {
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
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );
}
