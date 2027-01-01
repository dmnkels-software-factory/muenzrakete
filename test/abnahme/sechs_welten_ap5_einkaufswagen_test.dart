import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';

import 'ui_kit.dart' show LayoutWaechter;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap4_kit.dart';
import 'sechs_welten_ap5_kit.dart';
import 'welten_ap5_kit.dart';

/// Abnahme AP5 (Issue „Sechs neue Welten mit 18 Minispielen“) – Einkaufswagen
/// mit begrenztem Geld: die Akzeptanzkriterien des Pakets.
///
/// - AK1: „Im Einkaufswagen kauft das Kind mit begrenztem Geld erst das Nötige
///   ein; reicht das Geld nicht, plant es um; das Spiel ist ohne Lesen
///   spielbar.“
/// - AK2: „Budget und Artikelanzahl richten sich nach der Altersstufe
///   (Tabelle 1).“
/// - AK3: „Die in diesem Paket neuen Bildschirme haben Touch-Ziele ≥ 48 dp und
///   keine Überlappungen.“
///
/// Gespielt wie von einem Kind auf dem Fire HD 10 quer (1280×800 dp) – ein
/// Ablauf auf dem Lenovo Tab M10 Plus (1920×1200 dp) – mit der echten App und
/// der echten Datei-Persistenz in einem echten Temporärverzeichnis als
/// „Gerätespeicher“. Gelesen wird nur, was auf dem Bildschirm steht: der
/// Einkaufszettel, das Regal und der Wagen über die Bilder und Schlüssel der
/// Waren, Preise als gezählte Münzen, das Budget als Münz-Reihe (gedämpft =
/// ausgegeben, rot = zu viel), die Summe im Wagen als Münzen und als rote Karte,
/// der Fortschritts-Chip, Kosmos Sätze über die Sprachausgabe. Welche Ware
/// „nötig“ ist, erschließt der Test über den Zettel (das Bild auf dem Zettel
/// ist dasselbe wie im Regal – so ordnet das Kind zu). Die Maße (Budget, Zahl
/// der Waren, Zahl der Zettel-Artikel) kommen aus Tabelle 1 der Spezifikation
/// ([einkaufswagenWerteJeStufe]).
///
/// Tabelle 1 nennt vier Stufen, die App hat drei Altersstufen (6–7, 8–9,
/// 10 Jahre): Geprüft werden die Spalten 1–3 auf diese Stufen – die vierte
/// Spalte hat in der App keine Entsprechung (wie in AP1 bis AP4).
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium. Namen „ap5-0-1-…“ bis „ap5-0-8-…“ – das
/// „0“ stellt sie in der Sichtprüfung vor Bilder früherer Issues desselben
/// Paket-Kürzels („ap5-…“), damit die neuen Einkaufswagen-Screens sichtbar sind.
void main() {
  autoUpdateGoldenFiles = true;

  /// Öffnet die App mit erster Welt und Wunschmond geschafft (der Brauchwas
  /// ist freigeschaltet), betritt den Brauchwas und öffnet den Einkaufswagen
  /// – ein Kind von [alter] Jahren vor dem Spiel, auf dem Tablet [physisch]
  /// bei [dpr] (Standard Fire HD 10 quer).
  Future<Ap5Lauf> einkaufswagenOeffnen(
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
    await lauf.brauchwasBetreten(wo: 'Einkaufswagen öffnen ($alter Jahre)');
    await lauf.einkaufswagenOeffnen(wo: 'Einkaufswagen öffnen ($alter Jahre)');
    return lauf;
  }

  /// Das Intro des Einkaufswagens mit den Werten der Stufe: Kosmo sagt die
  /// Regel per Sprachausgabe (Zettel kaufen, auf das Geld achten), der Zettel
  /// zeigt so viele Bilder wie die Stufe verlangt, das Regal so viele Waren
  /// mit Bildern und Münz-Preisen, der Wagen ist leer mit so vielen Plätzen
  /// wie Waren, das Budget steht in den Stücken der Stufe da (ab Stufe 3 mit
  /// Ziffer), die Wagen-Summe ist leer, der Fortschritts-Chip hat so viele
  /// leere Sterne wie Zettel-Artikel, „Los!“ steht da. Das Geld ist begrenzt:
  /// Der Zettel passt ins Budget, aber keine der übrigen Waren zusätzlich
  /// dazu. Liefert die Preise im Regal (ID → Cent).
  Map<String, int> pruefeIntro(
    Ap5Lauf lauf,
    EinkaufswagenStufeWerte stufe, {
    required String wo,
  }) {
    expect(
      lauf.sichtbar('ort_screen_einkaufswagen'),
      isTrue,
      reason: '$wo: Der Einkaufswagen steht auf dem Bildschirm.',
    );
    expect(
      lauf.sichtbar('einkaufswagen_los'),
      isTrue,
      reason: '$wo: „Los!“ steht da.',
    );
    expect(
      lauf.sichtbar('einkaufswagen_kasse'),
      isFalse,
      reason: '$wo: Vor „Los!“ gibt es keine Kasse.',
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
      contains('zettel'),
      reason:
          '$wo: Kosmo sagt, dass das Kind den Zettel kaufen soll („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      contains('geld'),
      reason:
          '$wo: Kosmo sagt, dass das Kind auf das Geld achten soll („$satz“).',
    );
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Erklärung ist kindgerecht.',
    );
    lauf.pruefeBlaseVollstaendig(wo);

    // Regal und Zettel.
    final regal = lauf.warenImRegal();
    expect(
      regal,
      hasLength(stufe.artikel),
      reason:
          '$wo: Im Regal liegen ${stufe.artikel} Waren (Tabelle 1, '
          '${stufe.alter} Jahre).',
    );
    expect(
      regal.toSet(),
      hasLength(stufe.artikel),
      reason: '$wo: Alle Waren sind verschieden (gelesen: $regal).',
    );
    final preise = lauf.preiseImRegal();
    final zettel = lauf.zettelIds();
    expect(
      zettel,
      hasLength(stufe.benoetigt),
      reason:
          '$wo: Auf dem Zettel stehen ${stufe.benoetigt} Waren – das Nötige '
          '(Tabelle 1).',
    );
    expect(
      zettel.toSet(),
      hasLength(stufe.benoetigt),
      reason: '$wo: Alle Zettel-Waren sind verschieden (gelesen: $zettel).',
    );
    for (final id in zettel) {
      expect(
        regal,
        contains(id),
        reason: '$wo: Die Zettel-Ware „$id“ liegt im Regal.',
      );
    }
    for (final id in regal) {
      expect(
        lauf.bilderIn(find.byKey(Key('einkaufswagen_bild_$id'))),
        isNotEmpty,
        reason: '$wo: Die Ware „$id“ trägt ihr Bild.',
      );
      expect(
        preise[id],
        greaterThanOrEqualTo(100),
        reason:
            '$wo: Die Ware „$id“ kostet mindestens 1 € (gelesen: ${preise[id]} Cent).',
      );
      expect(
        preise[id],
        lessThanOrEqualTo(stufe.budgetCent),
        reason: '$wo: Die Ware „$id“ kostet höchstens das Budget.',
      );
      expect(
        lauf.zifferIn(find.byKey(Key('einkaufswagen_preis_$id'))),
        stufe.mitZiffer ? zifferVon(preise[id]!) : null,
        reason:
            '$wo: ${stufe.mitZiffer ? 'Ab Stufe 3 steht die Ziffer neben dem Preis von „$id“.' : 'Bis Stufe 2 steht keine Ziffer neben dem Preis von „$id“ – gezählt, nicht gelesen.'}',
      );
    }

    // Wagen, Geld, Fortschritt.
    expect(lauf.warenImWagen(), isEmpty, reason: '$wo: Der Wagen ist leer.');
    expect(
      lauf.wagenPlaetzeLeer(),
      stufe.artikel,
      reason: '$wo: Der Wagen hat ${stufe.artikel} leere Plätze.',
    );
    final budget = lauf.budgetAnzeige();
    expect(
      budget.stuecke,
      stufe.budgetStuecke,
      reason:
          '$wo: Das Budget steht als ${stufe.budgetStuecke.length} Stück(e) da – '
          '${stufe.budgetCent ~/ 100} € (Tabelle 1; gelesen: ${budget.stuecke}).',
    );
    expect(
      budget.gedaempft,
      0,
      reason: '$wo: Noch ist nichts ausgegeben – keine Münze gedämpft.',
    );
    expect(budget.rot, 0, reason: '$wo: Keine rote Münze – nichts zu viel.');
    expect(
      budget.ziffer,
      stufe.mitZiffer ? zifferVon(stufe.budgetCent) : null,
      reason:
          '$wo: Die Ziffer des Budgets (${stufe.mitZiffer ? 'ab Stufe 3' : 'bis Stufe 2 keine'}).',
    );
    final summe = lauf.summeAnzeige();
    expect(summe.stuecke, isEmpty, reason: '$wo: Die Wagen-Summe ist leer.');
    expect(summe.rot, isFalse, reason: '$wo: Die Summen-Karte ist nicht rot.');
    expect(
      summe.ziffer,
      stufe.mitZiffer ? '0 €' : null,
      reason:
          '$wo: Die Ziffer der Wagen-Summe (${stufe.mitZiffer ? 'ab Stufe 3 „0 €“' : 'bis Stufe 2 keine'}).',
    );
    expect(
      lauf.fortschrittSterne(),
      stufe.benoetigt,
      reason: '$wo: Der Fortschritts-Chip zeigt ${stufe.benoetigt} Sterne.',
    );
    expect(
      lauf.fortschrittVoll(),
      0,
      reason: '$wo: Noch ist nichts im Wagen – alle Sterne leer.',
    );
    lauf.pruefeGeldreiheInKarte(wo: wo);

    // Das Geld ist begrenzt: Der Zettel passt ins Budget, keine der übrigen
    // Waren (Wünsche) zusammen mit dem ganzen Zettel.
    final zettelSumme = zettel.fold(0, (summe, id) => summe + preise[id]!);
    expect(
      zettelSumme,
      lessThanOrEqualTo(stufe.budgetCent),
      reason:
          '$wo: Der ganze Zettel (${zettelSumme ~/ 100} €) passt ins Budget '
          '(${stufe.budgetCent ~/ 100} €).',
    );
    final wuensche = regal.where((id) => !zettel.contains(id)).toList();
    expect(
      wuensche,
      hasLength(stufe.artikel - stufe.benoetigt),
      reason:
          '$wo: ${stufe.artikel - stufe.benoetigt} Ware(n) im Regal stehen nicht '
          'auf dem Zettel – das Kind muss „erst das Nötige“ wählen.',
    );
    for (final id in wuensche) {
      expect(
        zettelSumme + preise[id]!,
        greaterThan(stufe.budgetCent),
        reason:
            '$wo: Mit „$id“ (${preise[id]! ~/ 100} €) zusammen reicht das Budget '
            'nicht – das Geld ist begrenzt.',
      );
    }
    return preise;
  }

  /// Schließt die Belohnung mit „Weiter“ und prüft, dass das Kind auf dem
  /// Brauchwas steht, die Einkaufswagen-Kachel Häkchen und [sterne] Sterne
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
      find.byKey(const Key('ort_screen_einkaufswagen')),
      findsNothing,
      reason: '$wo: „Weiter“ verlässt den Einkaufswagen.',
    );
    expect(
      find.text('Brauchwas'),
      findsOneWidget,
      reason: '$wo: „Weiter“ führt zurück auf den Brauchwas.',
    );
    await lauf.levelFeierWegWennDa();
    expect(
      lauf.hakenDerKachel('einkaufswagen'),
      isTrue,
      reason:
          '$wo: Die Einkaufswagen-Kachel trägt das Häkchen (Ort geschafft).',
    );
    expect(
      lauf.sterneDerKachel('einkaufswagen'),
      sterne,
      reason: '$wo: Die Einkaufswagen-Kachel zeigt $sterne Sterne.',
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
          lauf.dateiEinkaufswagen()?['geschafft'] == true &&
          lauf.dateiEinkaufswagen()?['sterne'] == sterne,
      'Der geschaffte Fortschritt des Einkaufswagens',
    );
    expect(
      lauf.dateiEinkaufswagen(),
      {'geschafft': true, 'sterne': sterne},
      reason:
          '$wo: Die Datei auf dem Gerät hält den Ort mit $sterne Sternen fest.',
    );
    lauf.pruefeEinkaufswagenLayout('$wo (Brauchwas nach dem Spiel)');
  }

  // -------------------------------------------------------------------------
  // AK1: Der ganze Ablauf des Einkaufswagens – begrenztes Geld, erst das
  //      Nötige, Umplanen, wenn das Geld nicht reicht; ohne Lesen spielbar.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK1: Kind (7 Jahre) auf dem Fire HD 10 betritt den Brauchwas und tippt „Einkaufswagen“ an: Kosmo sagt per Sprachausgabe die Regel (erst den Zettel kaufen, auf das Geld achten), der Zettel zeigt drei Bilder, das Regal vier Waren mit Bildern und Münz-Preisen, der Wagen ist leer (vier Plätze), unter dem Geldsack liegen fünf goldene Münzen, die Wagen-Summe ist leer, der Fortschritts-Chip drei leere Sterne, „Los!“; im Intro bleibt eine Ware beim Antippen im Regal; nach „Los!“ ist „Zur Kasse!“ da (Kosmo schweigt); die Kasse zu früh: der Knopf wackelt, die Bilder der fehlenden Zettel-Waren hüpfen, keine Belohnung, Kosmo zeigt ohne Vorwurf auf den Zettel; das Kind legt eine Ware hinein, die nicht auf dem Zettel steht (Kosmo: „Das ist ein Wunsch“, der Fortschritts-Chip zählt nicht, die ausgegebenen Münzen sind gedämpft), dann die drei Zettel-Waren nacheinander (Haken auf dem Zettel, der Chip zählt, Kosmo lobt) – spätestens mit der letzten kostet der Wagen mehr als das Budget: die Summen-Karte ist rot umrandet und hüpft, rote Münzen stehen neben dem Budget, Kosmo: „Das Geld reicht nicht! Lege etwas zurück.“; die Kasse: der Knopf wackelt, die Summen-Karte hüpft, keine Belohnung, Kosmo sagt, dass das Geld nicht reicht; das Kind legt den Wunsch im Wagen zurück (Umplanen): er liegt wieder im Regal, die Summe passt, nichts ist rot, Kosmo: „Wieder im Regal! Jetzt passt es wieder.“; die Kasse: Belohnung „Einkauf geschafft!“ mit dem Wagen-Bild und 1 Stern (drei Fehlversuche), Kosmo jubelt; „Nochmal“ legt einen neuen Einkauf auf (Wagen leer, Zettel und Regal neu, fünf goldene Münzen, Kosmo sagt die Regel, gleich im Spiel); die zweite Runde fehlerfrei → 3 Sterne; „Weiter“ führt zum Brauchwas: Die Einkaufswagen-Kachel trägt Häkchen und 3 Sterne, das HUD zählt 4 Sterne, der Fortschritt steht in der Datei und überlebt einen Neustart (der Schnäppchen-Stern bleibt gesperrt, „Kosmo hat Hunger“ bleibt offen); keine Tastatur, jeder Knopf trägt ein Bild, jede Ware ihr Bild, der Zettel zeigt dieselben Bilder wie das Regal',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = einkaufswagenWerteJeStufe[0];
      final lauf = await einkaufswagenOeffnen(tester, waechter, stufe.alter);
      const wo = 'Einkaufswagen, 7 Jahre';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

      // 1. Intro: Kosmo erklärt, Zettel, Regal, Wagen, Geld, „Los!“.
      final preise = pruefeIntro(lauf, stufe, wo: wo);
      lauf.pruefeEinkaufswagenOhneLesen(wo: '$wo (Intro)');
      lauf.pruefeEinkaufswagenLayout('$wo (Intro)');
      await lauf.fotografieren('ap5-0-1-einkaufswagen-intro');
      final zettel = lauf.zettelIds();
      final wuensche = lauf
          .warenImRegal()
          .where((id) => !zettel.contains(id))
          .toList();
      expect(
        wuensche,
        isNotEmpty,
        reason: '$wo: Es gibt einen Wunsch im Regal.',
      );
      final wunsch = wuensche.first;

      // Im Intro lässt sich noch nichts in den Wagen legen.
      final zuvorIntro = lauf.gesprochen.length;
      await tester.tap(find.byKey(Key('einkaufswagen_ware_${zettel.first}')));
      await tester.pumpAndSettle();
      expect(
        lauf.warenImWagen(),
        isEmpty,
        reason: '$wo: Vor „Los!“ wandert nichts in den Wagen.',
      );
      expect(
        lauf.warenImRegal(),
        hasLength(stufe.artikel),
        reason: '$wo: Alle Waren liegen weiter im Regal.',
      );
      expect(
        lauf.gesprochen.length,
        zuvorIntro,
        reason: '$wo: Kosmo sagt vor „Los!“ nichts Neues.',
      );

      // 2. „Los!“: Die Kasse ist da, „Los!“ weg, Kosmo schweigt.
      final zuvorLos = lauf.gesprochen.length;
      await lauf.tippen('einkaufswagen_los');
      expect(
        lauf.sichtbar('einkaufswagen_los'),
        isFalse,
        reason: '$wo: „Los!“ ist weg.',
      );
      expect(
        lauf.sichtbar('einkaufswagen_kasse'),
        isTrue,
        reason: '$wo: „Zur Kasse!“ ist da.',
      );
      expect(
        lauf.gesprochen.length,
        zuvorLos,
        reason: '$wo: Kosmo hat beim Start keinen neuen Satz gesagt.',
      );
      lauf.pruefeEinkaufswagenOhneLesen(wo: '$wo (Spielen)');
      lauf.pruefeEinkaufswagenLayout('$wo (Spielen)');

      // 3. Die Kasse zu früh: wackelt, keine Belohnung, Kosmo zeigt auf den
      //    Zettel.
      await lauf.kasse(wo: '$wo (Kasse zu früh)', erwartet: 'fehltNoch');
      lauf.pruefeEinkaufswagenLayout('$wo (Kasse zu früh)');
      await lauf.fotografieren('ap5-0-2-einkaufswagen-kasse-zu-frueh');

      // 4. Eine Ware, die nicht auf dem Zettel steht: Sie liegt im Wagen,
      //    Kosmo erklärt ohne Vorwurf, der Fortschritts-Chip zählt nicht.
      await lauf.wareLegen(wunsch, wo: wo, erwartet: 'wunsch');
      expect(
        lauf.fortschrittVoll(),
        0,
        reason: '$wo: Der Fortschritts-Chip zählt den Wunsch nicht.',
      );
      expect(
        lauf.budgetAnzeige().gedaempft,
        preise[wunsch]! ~/ 100,
        reason:
            '$wo: Unter dem Geldsack sind ${preise[wunsch]! ~/ 100} Münze(n) '
            'gedämpft – so viel ist im Wagen.',
      );
      lauf.pruefeEinkaufswagenLayout('$wo (Wunsch im Wagen)');

      // 5. Die drei Zettel-Waren nacheinander: Haken, Chip zählt, Kosmo lobt –
      //    spätestens mit der letzten reicht das Geld nicht mehr (der Zettel
      //    passt ins Budget, kein Wunsch dazu – oben geprüft); wann genau, hängt
      //    von den gezogenen Preisen ab: gelesen an der Summe nach jeder Ware.
      var summeBisher = preise[wunsch]!;
      var zuTeuerAb = -1;
      for (final (i, id) in zettel.indexed) {
        final ueber = summeBisher + preise[id]! > stufe.budgetCent;
        await lauf.wareLegen(
          id,
          wo: '$wo, Zettel-Ware ${i + 1} („$id“)',
          erwartet: ueber ? 'zuTeuer' : 'rein',
        );
        summeBisher += preise[id]!;
        if (ueber && zuTeuerAb < 0) zuTeuerAb = i;
        expect(
          lauf.fortschrittVoll(),
          i + 1,
          reason: '$wo: Der Fortschritts-Chip zählt ${i + 1} Zettel-Ware(n).',
        );
        lauf.pruefeEinkaufswagenLayout('$wo (nach „$id“)');
      }
      expect(
        zuTeuerAb,
        greaterThanOrEqualTo(0),
        reason:
            '$wo: Spätestens mit der letzten Zettel-Ware kostet der Wagen mehr '
            'als das Budget – das Kind erlebt, dass das Geld nicht reicht.',
      );
      expect(lauf.warenImWagen(), [wunsch, ...zettel]);
      final zettelSumme = zettel.fold(0, (summe, id) => summe + preise[id]!);
      final summe = lauf.summeAnzeige();
      final summeCent = summe.stuecke.fold(0, (a, b) => a + b);
      expect(
        summeCent,
        zettelSumme + preise[wunsch]!,
        reason:
            '$wo: Im Wagen liegt der Zettel plus der Wunsch '
            '(${(zettelSumme + preise[wunsch]!) ~/ 100} €) – mehr als das Budget '
            '(${stufe.budgetCent ~/ 100} €).',
      );
      expect(
        lauf.summeAnzeige().stuecke,
        List.filled(summeCent ~/ 100, 100),
        reason: '$wo: Die Summe steht als zählbare 1-€-Stücke da.',
      );
      final budget = lauf.budgetAnzeige();
      expect(
        budget.stuecke,
        stufe.budgetStuecke,
        reason: '$wo: Das Budget zeigt weiter seine fünf Münzen.',
      );
      expect(
        budget.gedaempft,
        stufe.budgetStuecke.length,
        reason:
            '$wo: Alle Budget-Münzen sind gedämpft – das ganze Geld ist im Wagen.',
      );
      expect(
        budget.rot,
        (summeCent - stufe.budgetCent) ~/ 100,
        reason:
            '$wo: Neben dem Budget stehen ${(summeCent - stufe.budgetCent) ~/ 100} '
            'rote Münze(n) – so viel zu viel (ohne Lesen zu sehen).',
      );
      lauf.pruefeEinkaufswagenOhneLesen(wo: '$wo (zu teuer)');
      lauf.pruefeEinkaufswagenLayout('$wo (zu teuer)');
      lauf.pruefeGeldreiheInKarte(wo: '$wo (zu teuer, rote Münzen daneben)');
      await lauf.fotografieren('ap5-0-3-einkaufswagen-zu-teuer-rot');

      // 6. Die Kasse mit dem zu teuren Wagen: wackelt, keine Belohnung, Kosmo
      //    sagt, dass das Geld nicht reicht.
      await lauf.kasse(wo: '$wo (Kasse zu teuer)', erwartet: 'zuTeuer');
      lauf.pruefeEinkaufswagenLayout('$wo (Kasse zu teuer)');

      // 7. Das Umplanen: den Wunsch im Wagen antippen – er liegt wieder im
      //    Regal, die Summe passt, nichts ist rot.
      await lauf.wareZuruecklegen(
        wunsch,
        preis: preise[wunsch]!,
        passtWieder: true,
        wo: wo,
      );
      expect(
        lauf.warenImWagen(),
        zettel,
        reason: '$wo: Nur die Zettel-Waren liegen im Wagen.',
      );
      expect(
        lauf.fortschrittVoll(),
        stufe.benoetigt,
        reason: '$wo: Der Fortschritts-Chip ist weiter voll.',
      );
      expect(
        lauf.budgetAnzeige().gedaempft,
        zettelSumme ~/ 100,
        reason:
            '$wo: Unter dem Geldsack sind ${zettelSumme ~/ 100} Münze(n) '
            'gedämpft – so viel kostet der Zettel.',
      );
      lauf.pruefeEinkaufswagenOhneLesen(wo: '$wo (umgeplant)');
      lauf.pruefeEinkaufswagenLayout('$wo (umgeplant)');
      await lauf.fotografieren('ap5-0-4-einkaufswagen-umgeplant');

      // 8. Die Kasse: Belohnung mit 1 Stern (Kasse zu früh, Wunsch, Kasse zu
      //    teuer – drei Fehlversuche).
      await lauf.kasse(wo: wo, erwartet: 'geschafft', sterne: 1);
      await lauf.warteAufDatei(
        (d) =>
            lauf.dateiEinkaufswagen()?['geschafft'] == true &&
            lauf.dateiEinkaufswagen()?['sterne'] == 1,
        'Der geschaffte Fortschritt des Einkaufswagens',
      );
      lauf.pruefeEinkaufswagenLayout(
        '$wo (Belohnung)',
        bereich: find.byKey(const Key('belohnung')),
      );
      await lauf.fotografieren('ap5-0-5-einkaufswagen-belohnung');

      // 9. „Nochmal“: ein neuer Einkauf – Wagen leer, Zettel und Regal neu,
      //    Budget voll, Kosmo sagt die Regel, gleich im Spiel.
      const wo2 = '$wo (zweite Runde)';
      final zuvorNochmal = lauf.gesprochen.length;
      await lauf.tippen('belohnung_nochmal_button');
      expect(
        lauf.sichtbar('belohnung'),
        isFalse,
        reason: '$wo2: „Nochmal“ schließt die Belohnung.',
      );
      expect(lauf.warenImWagen(), isEmpty, reason: '$wo2: Der Wagen ist leer.');
      expect(
        lauf.wagenPlaetzeLeer(),
        stufe.artikel,
        reason: '$wo2: Vier leere Plätze im Wagen.',
      );
      expect(
        lauf.warenImRegal(),
        hasLength(stufe.artikel),
        reason: '$wo2: Vier Waren liegen im Regal.',
      );
      expect(
        lauf.zettelIds(),
        hasLength(stufe.benoetigt),
        reason: '$wo2: Drei Waren auf dem neuen Zettel.',
      );
      expect(
        lauf.zettelIds().toSet(),
        hasLength(stufe.benoetigt),
        reason: '$wo2: Der neue Zettel ist stimmig.',
      );
      for (final id in lauf.zettelIds()) {
        expect(
          lauf.warenImRegal(),
          contains(id),
          reason: '$wo2: Die Zettel-Ware „$id“ liegt im neuen Regal.',
        );
      }
      expect(lauf.fortschrittVoll(), 0, reason: '$wo2: Kein Stern voll.');
      final budget2 = lauf.budgetAnzeige();
      expect(
        budget2.stuecke,
        stufe.budgetStuecke,
        reason: '$wo2: Fünf goldene Münzen.',
      );
      expect(budget2.gedaempft, 0, reason: '$wo2: Nichts gedämpft.');
      expect(budget2.rot, 0, reason: '$wo2: Nichts rot.');
      expect(
        lauf.summeAnzeige().stuecke,
        isEmpty,
        reason: '$wo2: Die Wagen-Summe ist leer.',
      );
      expect(
        lauf.summeAnzeige().rot,
        isFalse,
        reason: '$wo2: Die Summen-Karte ist nicht rot.',
      );
      expect(
        lauf.sichtbar('einkaufswagen_kasse'),
        isTrue,
        reason:
            '$wo2: Das Spiel ist nach „Nochmal“ gleich im Spiel (Kasse da).',
      );
      expect(
        lauf.sichtbar('einkaufswagen_los'),
        isFalse,
        reason: '$wo2: Kein neues Intro.',
      );
      lauf.pruefeKosmoSpricht(zuvorNochmal, wo: '$wo2 (Nochmal)');
      expect(
        lauf.zuletztGesprochen().toLowerCase(),
        contains('zettel'),
        reason: '$wo2: Kosmo sagt die Regel („${lauf.zuletztGesprochen()}“).',
      );
      expect(
        hinweisIstSauber(lauf.zuletztGesprochen()),
        isTrue,
        reason: '$wo2: Kosmos Satz ist kindgerecht.',
      );
      lauf.pruefeEinkaufswagenOhneLesen(wo: wo2);
      lauf.pruefeEinkaufswagenLayout('$wo2 (Nochmal)');

      // 10. Zweite Runde fehlerfrei → 3 Sterne.
      final zettel2 = lauf.zettelIds();
      for (final (i, id) in zettel2.indexed) {
        await lauf.wareLegen(
          id,
          wo: '$wo2, Zettel-Ware ${i + 1} („$id“)',
          erwartet: 'rein',
        );
        lauf.pruefeEinkaufswagenLayout('$wo2 (nach „$id“)');
      }
      expect(
        lauf.warenImWagen(),
        zettel2,
        reason: '$wo2: Alle Zettel-Waren liegen im Wagen.',
      );
      expect(
        lauf.summeAnzeige().rot,
        isFalse,
        reason: '$wo2: Das Geld reicht.',
      );
      lauf.pruefeEinkaufswagenOhneLesen(wo: '$wo2 (eingekauft)');
      await lauf.kasse(wo: wo2, erwartet: 'geschafft', sterne: 3);
      lauf.pruefeEinkaufswagenLayout(
        '$wo2 (Belohnung)',
        bereich: find.byKey(const Key('belohnung')),
      );

      // 11. „Weiter“ → Brauchwas: Häkchen und 3 Sterne, HUD, Datei; der
      //     Schnäppchen-Stern bleibt gesperrt („Kosmo hat Hunger“ noch offen).
      await weiterZurKachel(
        lauf,
        sterne: 3,
        hudSterneDavor: hudSterneDavor,
        weitereSterne: 1,
        wo: wo2,
      );
      expect(
        lauf.hakenDerKachel('kosmoHunger'),
        isFalse,
        reason: '$wo2: „Kosmo hat Hunger“ ist noch offen.',
      );
      expect(
        lauf.schlossAn(4),
        findsOneWidget,
        reason:
            '$wo2: Der Schnäppchen-Stern bleibt gesperrt – der Brauchwas ist '
            'noch nicht abgeschlossen.',
      );
      await lauf.fotografieren('ap5-0-6-brauchwas-einkaufswagen-haken');

      // 12. Neustart: Der Fortschritt bleibt.
      await lauf.appOeffnen();
      expect(
        lauf.schlossAn(3),
        findsNothing,
        reason: 'Nach dem Neustart: Der Brauchwas ist frei.',
      );
      await lauf.brauchwasBetreten(wo: 'Nach dem Neustart');
      expect(
        lauf.hakenDerKachel('einkaufswagen'),
        isTrue,
        reason: 'Nach dem Neustart: Die Einkaufswagen-Kachel trägt ihr Häkchen weiter.',
      );
      expect(
        lauf.sterneDerKachel('einkaufswagen'),
        3,
        reason: 'Nach dem Neustart: Die Einkaufswagen-Kachel zeigt weiter 3 Sterne.',
      );
      expect(
        lauf.dateiEinkaufswagen(),
        {'geschafft': true, 'sterne': 3},
        reason: 'Nach dem Neustart: Der Fortschritt steht weiter in der Datei.',
      );
      expect(
        lauf.hauptdateiLesen()!['sterne'],
        hudSterneDavor + 4,
        reason: 'Nach dem Neustart: Die Datei zählt die Sterne beider Erfolge.',
      );
      expect(
        lauf.schlossAn(4),
        findsOneWidget,
        reason: 'Nach dem Neustart: Schnäppchen-Stern gesperrt.',
      );
      lauf.pruefeEinkaufswagenLayout('Nach dem Neustart (Brauchwas)');
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // -------------------------------------------------------------------------
  // AK2/AK3: Werte je Altersstufe – ein Kind von 7, 9 und 10 Jahren (die
  // drei Altersstufen der App) spielt dieselbe Runde: Budget (in den Stücken
  // der Stufe), Zahl der Regal-Waren und der Zettel-Artikel nach Tabelle 1;
  // in jeder Phase sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts
  // überlappt.
  // -------------------------------------------------------------------------

  for (final stufe in einkaufswagenWerteJeStufe) {
    final stueckeText = stufe.mitZiffer
        ? '${stufe.budgetStuecke.map((c) => '${c ~/ 100} €').join(' + ')} mit Ziffer „${stufe.budgetCent ~/ 100} €“'
        : '${stufe.budgetStuecke.length} zählbare 1-€-Stücke ohne Ziffer';
    testWidgets(
      'AK2/AK3: Kind (${stufe.alter} Jahre) auf dem Fire HD 10 öffnet „Einkaufswagen“: Das Budget steht als $stueckeText da, im Regal liegen ${stufe.artikel} Waren mit Bildern und Münz-Preisen${stufe.mitZiffer ? ' mit Ziffer' : ' ohne Ziffer'}, der Zettel zeigt ${stufe.benoetigt} davon, der Wagen hat ${stufe.artikel} Plätze, der Fortschritts-Chip ${stufe.benoetigt} Sterne; der Zettel passt ins Budget, mit keiner der ${stufe.artikel - stufe.benoetigt} übrigen Waren zusammen; nach „Los!“ die Kasse zu früh (der Knopf wackelt, die Bilder der fehlenden Zettel-Waren hüpfen, Kosmo zeigt auf den Zettel), dann legt das Kind die ${stufe.benoetigt} Zettel-Waren ein (Haken, Chip zählt, Kosmo lobt, das Geld reicht) – „Zur Kasse!“ → Belohnung „Einkauf geschafft!“ mit 2 Sternen; „Weiter“ → die Einkaufswagen-Kachel trägt Häkchen und 2 Sterne, das HUD zählt sie, die Datei hält den Ort; in jeder Phase (Intro, Spielen, Kasse zu früh, nach jeder Ware, Belohnung, Brauchwas danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; keine Tastatur, jeder Knopf trägt ein Bild',
      (tester) async {
        final waechter = LayoutWaechter();
        final lauf = await einkaufswagenOeffnen(tester, waechter, stufe.alter);
        final wo = 'Einkaufswagen, ${stufe.alter} Jahre';
        final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

        // 1. Intro: Werte der Stufe (das Foto vorher – es zeigt auch einen
        //    etwaigen Überlauf der Budget-Reihe).
        if (stufe.mitZiffer) {
          await lauf.fotografieren('ap5-0-8-einkaufswagen-stufe-10-ziffern');
        } else if (stufe.budgetStuecke.length > 5) {
          await lauf.fotografieren(
            'ap5-0-7-einkaufswagen-stufe-9-budget-acht-muenzen',
          );
        }
        pruefeIntro(lauf, stufe, wo: wo);
        lauf.pruefeEinkaufswagenOhneLesen(wo: '$wo (Intro)');
        lauf.pruefeEinkaufswagenLayout('$wo (Intro)');
        final zettel = lauf.zettelIds();

        // 2. „Los!“ – die Kasse zu früh (ein Fehlversuch).
        await lauf.tippen('einkaufswagen_los');
        lauf.pruefeEinkaufswagenLayout('$wo (Spielen)');
        await lauf.kasse(wo: wo, erwartet: 'fehltNoch');
        lauf.pruefeEinkaufswagenLayout('$wo (Kasse zu früh)');

        // 3. Die Zettel-Waren einlegen – nach jedem Tipp layout OK, das Geld
        //    reicht (der Zettel passt ins Budget).
        for (final (i, id) in zettel.indexed) {
          await lauf.wareLegen(
            id,
            wo: '$wo, Zettel-Ware ${i + 1} („$id“)',
            erwartet: 'rein',
            mitZiffer: stufe.mitZiffer,
          );
          lauf.pruefeEinkaufswagenLayout('$wo (nach „$id“)');
        }
        expect(
          lauf.warenImWagen(),
          zettel,
          reason: '$wo: Alle Zettel-Waren liegen im Wagen.',
        );
        expect(
          lauf.wagenPlaetzeLeer(),
          stufe.artikel - stufe.benoetigt,
          reason:
              '$wo: ${stufe.artikel - stufe.benoetigt} Plätze bleiben frei – die Wünsche bleiben im Regal.',
        );
        expect(
          lauf.warenImRegal(),
          hasLength(stufe.artikel - stufe.benoetigt),
          reason: '$wo: Nur die Wünsche liegen noch im Regal.',
        );
        expect(
          lauf.fortschrittVoll(),
          stufe.benoetigt,
          reason: '$wo: Der Fortschritts-Chip ist voll.',
        );
        expect(
          lauf.summeAnzeige().rot,
          isFalse,
          reason: '$wo: Das Geld reicht – der Zettel passt ins Budget.',
        );
        expect(
          lauf.budgetAnzeige().rot,
          0,
          reason: '$wo: Keine rote Münze neben dem Budget.',
        );
        lauf.pruefeEinkaufswagenOhneLesen(wo: '$wo (eingekauft)');

        // 4. „Zur Kasse!“ → 2 Sterne (ein Fehlversuch).
        await lauf.kasse(wo: wo, erwartet: 'geschafft', sterne: 2);
        lauf.pruefeEinkaufswagenLayout(
          '$wo (Belohnung)',
          bereich: find.byKey(const Key('belohnung')),
        );

        // 5. „Weiter“ → Kachel mit Häkchen und 2 Sternen.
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
  // Wunsch, zu teurem Wagen und Umplanen – in jeder Phase sind alle
  // Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK3: Kind (7 Jahre) auf dem Lenovo Tab M10 Plus (1920×1200 dp) im Einkaufswagen: Intro mit Zettel, vier Waren, leerem Wagen und „Los!“; nach „Los!“ die Kasse zu früh (wackelt, die Zettel-Bilder hüpfen, Kosmo zeigt auf den Zettel), ein Wunsch wandert in den Wagen, dann die drei Zettel-Waren – mit der letzten ist die Summen-Karte rot und hüpft, rote Münzen neben dem Budget, die Kasse wackelt und die Summen-Karte hüpft erneut; das Kind legt den Wunsch zurück (das Geld reicht wieder), „Zur Kasse!“ → Belohnung „Einkauf geschafft!“ mit 1 Stern; „Weiter“ → Brauchwas mit Häkchen und 1 Stern; in jeder Phase (Intro, Spielen, Kasse zu früh, Wunsch im Wagen, zu teuer, Kasse zu teuer, umgeplant, Belohnung, Brauchwas danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; keine Tastatur, jeder Knopf trägt ein Bild',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = einkaufswagenWerteJeStufe[0];
      final lauf = await einkaufswagenOeffnen(
        tester,
        waechter,
        stufe.alter,
        physisch: Ap5Lauf.tabletGrossQuer,
        dpr: 1,
      );
      final wo = 'Einkaufswagen, 7 Jahre, Lenovo';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;
      expect(
        lauf.bildschirm,
        Ap5Lauf.tabletGrossQuer,
        reason: '$wo: Der Ablauf läuft auf 1920×1200 dp.',
      );

      final preise = pruefeIntro(lauf, stufe, wo: wo);
      lauf.pruefeEinkaufswagenOhneLesen(wo: '$wo (Intro)');
      lauf.pruefeEinkaufswagenLayout('$wo (Intro)');
      final zettel = lauf.zettelIds();
      final wunsch = lauf.warenImRegal().firstWhere(
        (id) => !zettel.contains(id),
      );

      await lauf.tippen('einkaufswagen_los');
      lauf.pruefeEinkaufswagenLayout('$wo (Spielen)');
      await lauf.kasse(wo: wo, erwartet: 'fehltNoch');
      lauf.pruefeEinkaufswagenLayout('$wo (Kasse zu früh)');
      await lauf.wareLegen(wunsch, wo: wo, erwartet: 'wunsch');
      lauf.pruefeEinkaufswagenLayout('$wo (Wunsch im Wagen)');
      var summeBisher = preise[wunsch]!;
      var zuTeuerAb = -1;
      for (final (i, id) in zettel.indexed) {
        final ueber = summeBisher + preise[id]! > stufe.budgetCent;
        await lauf.wareLegen(
          id,
          wo: '$wo, Zettel-Ware ${i + 1} („$id“)',
          erwartet: ueber ? 'zuTeuer' : 'rein',
        );
        summeBisher += preise[id]!;
        if (ueber && zuTeuerAb < 0) zuTeuerAb = i;
        lauf.pruefeEinkaufswagenLayout('$wo (nach „$id“)');
      }
      expect(
        zuTeuerAb,
        greaterThanOrEqualTo(0),
        reason:
            '$wo: Spätestens mit der letzten Zettel-Ware reicht das Geld nicht.',
      );
      lauf.pruefeEinkaufswagenLayout('$wo (zu teuer)');
      await lauf.kasse(wo: wo, erwartet: 'zuTeuer');
      lauf.pruefeEinkaufswagenLayout('$wo (Kasse zu teuer)');
      await lauf.wareZuruecklegen(
        wunsch,
        preis: preise[wunsch]!,
        passtWieder: true,
        wo: wo,
      );
      lauf.pruefeEinkaufswagenLayout('$wo (umgeplant)');
      lauf.pruefeEinkaufswagenOhneLesen(wo: '$wo (umgeplant)');
      await lauf.kasse(wo: wo, erwartet: 'geschafft', sterne: 1);
      lauf.pruefeEinkaufswagenLayout(
        '$wo (Belohnung)',
        bereich: find.byKey(const Key('belohnung')),
      );
      await weiterZurKachel(
        lauf,
        sterne: 1,
        hudSterneDavor: hudSterneDavor,
        wo: wo,
      );
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );
}
