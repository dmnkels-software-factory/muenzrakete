import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';

import 'ui_kit.dart'
    show LayoutWaechter, pruefeBedienbarkeit, pruefeKeineUeberlappung;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap2_kit.dart';
import 'welten_ap5_kit.dart';

/// Abnahme AP2 (Issue „Sechs neue Welten mit 18 Minispielen“) – das
/// Sparschwein-Rennen auf dem Wunschmond: die Akzeptanzkriterien des Pakets.
///
/// - AK1: „Im Sparschwein-Rennen wächst die Rakete des Kindes mit jedem
///   gesparten Euro; das Rennen ist ohne Lesen spielbar.“
/// - AK2: „Sparbetrag und Renndauer richten sich nach der Altersstufe
///   (Tabelle 1).“
/// - AK3: „Die in diesem Paket neuen Bildschirme haben Touch-Ziele ≥ 48 dp
///   und keine Überlappungen.“
///
/// Gespielt wie von einem Kind auf dem Fire HD 10 quer (1280×800 dp) – ein
/// Ablauf auf dem Lenovo Tab M10 Plus (1920×1200 dp) – mit der echten App und
/// der echten Datei-Persistenz in einem echten Temporärverzeichnis als
/// „Gerätespeicher“. Gelesen wird nur, was auf dem Bildschirm steht: die
/// Münze an der Station, das Gesparte im Schwein und der Zielbetrag als
/// Münzen – Stück für Stück (bis Stufe 2 zählbare 1-€-Stücke ohne Ziffer, ab
/// Stufe 3 die Stücke mit Ziffer; Tabelle 1: „gezählt, nicht gerechnet“) –,
/// die Größe der Rakete, die Restsekunden der Uhr, die wirklich vergehende
/// Renndauer, Kosmos Sätze über die Sprachausgabe. Die Maße (Renndauer,
/// Stationen, Münze und Ziel je Altersstufe) kommen aus Tabelle 1 der
/// Spezifikation ([rennenWerteJeStufe]).
///
/// Tabelle 1 nennt vier Stufen, die App hat drei Altersstufen (6–7, 8–9,
/// 10 Jahre): Geprüft werden die Spalten 1–3 auf diese Stufen – die vierte
/// Spalte hat in der App keine Entsprechung (wie in AP1).
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium. Namen „ap2-0-…“ bis „ap2-6-…“ sowie
/// „ap2-4a-…“ (die Rakete hebt ab, Belohnung noch nicht da).
void main() {
  autoUpdateGoldenFiles = true;

  /// Öffnet die App mit der ersten Welt geschafft, betritt den Wunschmond
  /// und öffnet das Sparschwein-Rennen – ein Kind von [alter] Jahren vor dem
  /// Spiel, auf dem Tablet [physisch] bei [dpr] (Standard Fire HD 10 quer).
  /// [fotoKachel]: Bildschirmfoto des Wunschmonds mit der Rennen-Kachel
  /// vorher.
  Future<Ap5Lauf> rennenOeffnen(
    WidgetTester tester,
    LayoutWaechter waechter,
    int alter, {
    Size physisch = Ap5Lauf.fireHd10Quer,
    double dpr = 1.5,
    bool fotoKachel = false,
  }) async {
    final lauf = Ap5Lauf.starten(tester, physisch: physisch, dpr: dpr);
    addTearDown(waechter.stoppen);
    lauf.hauptdateiSchreiben(
      lauf.standMitWelten(fertig: [WeltId.welt1], alter: alter),
    );
    await lauf.bestandskindOeffnen(alter);
    await lauf.wunschmondBetreten(wo: 'Rennen öffnen ($alter Jahre)');
    if (fotoKachel) {
      await lauf.fotografieren('ap2-0-wunschmond-rennen-kachel');
    }
    await lauf.rennenOeffnen(wo: 'Rennen öffnen ($alter Jahre)');
    return lauf;
  }

  /// Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt – auf dem ganzen
  /// Bildschirm oder (unter der Belohnung) im erreichbaren Bereich [bereich].
  void pruefeLayout(WidgetTester tester, String wo, {Finder? bereich}) {
    pruefeBedienbarkeit(tester, bereich: bereich);
    pruefeKeineUeberlappung(tester, bereich: bereich);
  }

  /// Die Rakete ist um mindestens 5 % gewachsen (im Entwurf: 15 % je Euro) –
  /// für das Kind sichtbar größer.
  void pruefeRaketeGewachsen(
    Size? davor,
    Size? danach, {
    required String wo,
  }) {
    expect(davor, isNotNull, reason: '$wo: Vorher ist eine Rakete zu sehen.');
    expect(danach, isNotNull, reason: '$wo: Nachher ist eine Rakete zu sehen.');
    expect(
      danach!.width,
      greaterThan(davor!.width * 1.05),
      reason: '$wo: Die Rakete ist mit dem gesparten Euro gewachsen – '
          'sichtbar größer als davor (${davor.width} → ${danach.width} dp breit).',
    );
    expect(
      danach.height,
      greaterThan(davor.height * 1.05),
      reason: '$wo: Die Rakete ist auch höher (${davor.height} → '
          '${danach.height} dp).',
    );
  }

  /// Die Belohnung des Rennens steht mit [sterne] vollen Sternen, Kosmo hat
  /// den Erfolg angesagt (genau ein neuer Satz, kindgerecht, von der Rakete
  /// oder dem Abheben), und ihre Knöpfe sind Touch-Ziele ≥ 48 dp ohne
  /// Überlappung.
  void pruefeBelohnung(
    WidgetTester tester,
    Ap5Lauf lauf, {
    required int sterne,
    required int zuvorGesprochen,
    required String wo,
  }) {
    expect(
      find.byKey(const Key('belohnung')),
      findsOneWidget,
      reason: '$wo: Das Ziel ist erreicht – die Belohnung erscheint.',
    );
    expect(
      lauf.belohnungsSterne(),
      sterne,
      reason: '$wo: Die Belohnung zeigt $sterne volle Sterne.',
    );
    expect(
      lauf.gesprochen.length,
      zuvorGesprochen + 1,
      reason: '$wo: Kosmo spricht den Erfolg.',
    );
    final satz = lauf.zuletztGesprochen().toLowerCase();
    expect(
      satz,
      anyOf(contains('rakete'), contains('hebt ab'), contains('geschafft')),
      reason: '$wo: Kosmos Satz feiert den Erfolg mit der Rakete '
          '(„${lauf.zuletztGesprochen()}“).',
    );
    expect(
      hinweisIstSauber(lauf.zuletztGesprochen()),
      isTrue,
      reason: '$wo: Kosmos Lob ist kindgerecht.',
    );
    pruefeLayout(tester, '$wo (Belohnung)', bereich: find.byKey(const Key('belohnung')));
  }

  /// Schließt die Belohnung mit „Weiter“ und prüft, dass das Kind auf dem
  /// Wunschmond steht, die Rennen-Kachel Häkchen und [sterne] Sterne trägt,
  /// das HUD die Sterne zählt und der Fortschritt in der Datei auf dem Gerät
  /// steht. [weitereSterne]: Sterne früherer Erfolge derselben Sitzung.
  Future<void> weiterZurKachel(
    Ap5Lauf lauf, {
    required int sterne,
    required int hudSterneDavor,
    required String wo,
    int weitereSterne = 0,
  }) async {
    await lauf.tippen('belohnung_weiter_button');
    expect(
      find.byKey(const Key('ort_screen_sparschweinRennen')),
      findsNothing,
      reason: '$wo: „Weiter“ verlässt das Rennen.',
    );
    expect(
      find.text('Wunschmond'),
      findsOneWidget,
      reason: '$wo: „Weiter“ führt zurück auf den Wunschmond.',
    );
    expect(
      lauf.hakenDerKachel('sparschweinRennen'),
      isTrue,
      reason: '$wo: Die Rennen-Kachel trägt das Häkchen (Ort geschafft).',
    );
    expect(
      lauf.sterneDerKachel('sparschweinRennen'),
      sterne,
      reason: '$wo: Die Rennen-Kachel zeigt $sterne Sterne.',
    );
    expect(
      lauf.hudSterne(),
      hudSterneDavor + sterne + weitereSterne,
      reason: '$wo: Das HUD zählt die $sterne neuen Sterne'
          '${weitereSterne > 0 ? ' und die $weitereSterne vom ersten Erfolg' : ''}.',
    );
    await lauf.warteAufDatei(
      (d) =>
          lauf.dateiRennen()?['geschafft'] == true &&
          lauf.dateiRennen()?['sterne'] == sterne,
      'Der geschaffte Fortschritt des Sparschwein-Rennens',
    );
    expect(
      lauf.dateiRennen(),
      {'geschafft': true, 'sterne': sterne},
      reason: '$wo: Die Datei auf dem Gerät hält den Ort mit $sterne Sternen '
          'fest.',
    );
    pruefeLayout(lauf.tester, '$wo (Wunschmond nach dem Spiel)');
  }

  /// Sparen an der Station: Kosmo sagt einen neuen Satz (kindgerecht, von der
  /// gewachsenen Rakete), im Schwein liegt [muenzeCent] mehr, und die Rakete
  /// ist gewachsen. Liefert die Anzeige danach.
  Future<RennenAnzeige> sparen(
    Ap5Lauf lauf, {
    required RennenAnzeige davor,
    required int muenzeCent,
    required String wo,
  }) async {
    final zuvor = lauf.gesprochen.length;
    await lauf.rennenEntscheiden('rennen_sparen', wo: wo);
    lauf.pruefeKosmoSpricht(zuvor, wo: '$wo (Sparen)');
    final satz = lauf.zuletztGesprochen().toLowerCase();
    expect(
      satz,
      anyOf(contains('gewachsen'), contains('rakete')),
      reason: '$wo: Kosmo sagt, dass die Rakete gewachsen ist '
          '(„${lauf.zuletztGesprochen()}“).',
    );
    final danach = lauf.rennenAnzeige();
    expect(
      danach.gespartCent,
      davor.gespartCent + muenzeCent,
      reason: '$wo: Nach dem Sparen liegt die Münze ($muenzeCent ct) im '
          'Schwein (${davor.gespartCent} → ${danach.gespartCent} ct).',
    );
    pruefeRaketeGewachsen(davor.rakete, danach.rakete, wo: wo);
    return danach;
  }

  // -------------------------------------------------------------------------
  // AK1: Die Rakete wächst mit jedem gesparten Euro; ohne Lesen spielbar.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK1: Kind (7 Jahre) auf dem Wunschmond: Die Kachel des Sparschwein-Rennens ist offen (kein Schloss), ein Tipp öffnet das Rennen; Kosmo erklärt es per Sprachausgabe (Sparen, Rakete wächst), „Los!“ startet bei Station 1 mit einer 1-€-Münze, leerem Schwein, Ziel 2 € als zwei zählbare 1-€-Stücke (ohne Ziffer) und der Uhr auf 30; nach „Sparen“ liegt eine Münze im Schwein (zählbar gegen die zwei am Stern) und die Rakete ist sichtbar gewachsen, nach dem zweiten „Sparen“ zwei Münzen im Schwein – so viele wie am Stern – und nochmals gewachsen → die Rakete hebt ab (steigt sichtbar auf dem Bildschirm nach oben), Kosmo spricht den Erfolg, die Belohnung kommt erst danach mit 3 Sternen; „Nochmal“ in der Belohnung startet eine frische Fahrt (leeres Schwein, kleine Rakete wieder an ihrem Platz über dem Schwein, Uhr wieder voll), zweimal „Sparen“ → zweite Belohnung; „Weiter“ führt zurück zum Wunschmond, die Kachel trägt Häkchen und 3 Sterne, das HUD zählt beide Erfolge, der Fortschritt steht in der Datei und überlebt einen Neustart (Brauchwas bleibt gesperrt); keine Tastatur, jeder Knopf trägt ein Bild, Sparen und Ausgeben sehen verschieden aus',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = rennenWerteJeStufe[0];
      final lauf = await rennenOeffnen(
        tester,
        waechter,
        stufe.alter,
        fotoKachel: true,
      );
      const wo = 'Rennen, 7 Jahre';

      // 1. Intro: Kosmo erklärt das Rennen per Sprachausgabe; „Los!“ startet.
      expect(
        lauf.gesprochen,
        isNotEmpty,
        reason: '$wo: Kosmo hat beim Öffnen des Rennens gesprochen.',
      );
      final anleitung = lauf.blasenText();
      expect(
        lauf.zuletztGesprochen(),
        anleitung,
        reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht '
            '(„$anleitung“).',
      );
      final klein = anleitung.toLowerCase();
      expect(
        klein,
        contains('spar'),
        reason: '$wo: Kosmo erklärt, dass gespart wird („$anleitung“).',
      );
      expect(
        klein,
        contains('rakete'),
        reason: '$wo: Kosmo erklärt, dass die Rakete wächst („$anleitung“).',
      );
      expect(
        hinweisIstSauber(anleitung),
        isTrue,
        reason: '$wo: Kosmos Erklärung ist kindgerecht.',
      );
      lauf.pruefeBlaseVollstaendig(wo);
      var anzeige = lauf.rennenAnzeige();
      expect(anzeige.los, isTrue, reason: '$wo: Vor dem Start steht „Los!“.');
      expect(
        anzeige.entscheidung,
        isFalse,
        reason: '$wo: Vor „Los!“ gibt es keine Entscheidung.',
      );
      lauf.pruefeRennenOhneLesen(wo: '$wo (Intro)');
      pruefeLayout(tester, '$wo (Intro)');
      await lauf.fotografieren('ap2-1-rennen-intro');

      // 2. „Los!“: Station 1 – Münze 1 €, Schwein leer, Ziel 2 €, Uhr 30.
      await lauf.tippen('rennen_los');
      anzeige = lauf.rennenAnzeige();
      expect(anzeige.los, isFalse, reason: '$wo: „Los!“ ist weg.');
      expect(
        anzeige.entscheidung,
        isTrue,
        reason: '$wo: Das Rennen läuft – das Kind kann sparen oder ausgeben.',
      );
      expect(anzeige.muenzeCent, stufe.stationCent, reason: '$wo: Die Münze an der Station ist 1 €.');
      expect(anzeige.gespartCent, 0, reason: '$wo: Das Schwein ist leer.');
      expect(anzeige.zielCent, stufe.zielCent, reason: '$wo: Das Ziel ist 2 €.');
      expect(
        anzeige.uhrSekunden,
        anyOf(greaterThanOrEqualTo(stufe.zeitLimitSek - 2), equals(stufe.zeitLimitSek)),
        reason: '$wo: Die Uhr zeigt die Renndauer von ${stufe.zeitLimitSek} s '
            '(Stand ${anzeige.uhrSekunden}).',
      );
      expect(
        anzeige.rakete,
        isNotNull,
        reason: '$wo: Die Rakete des Kindes ist zu sehen.',
      );
      // Wo die kleine Rakete steht: über dem Schwein, in ihrem Slot. Nach
      // „Nochmal“ (Schritt 5) muss sie wieder genau hier stehen.
      final startKasten = lauf.kastenAufDemBildschirm(
        find.byKey(const Key('rennen_rakete')),
      );
      expect(
        startKasten,
        isNotNull,
        reason: '$wo: Die Rakete hat einen Platz auf dem Bildschirm.',
      );
      // Was das Kind an Münzen sieht: an der Station ein 1-€-Stück, am Stern
      // zwei, im Schwein nichts – ohne Ziffer, nur zum Zählen.
      lauf.pruefeRennenMuenzen(stufe, gespartStationen: 0, wo: '$wo (Station 1)');
      lauf.pruefeRennenOhneLesen(wo: '$wo (Station 1)');
      pruefeLayout(tester, '$wo (Station 1)');
      await lauf.fotografieren('ap2-2-rennen-los-station1');

      // 3. Station 1 sparen: 1 € im Schwein, Rakete gewachsen.
      anzeige = await sparen(lauf, davor: anzeige, muenzeCent: stufe.stationCent, wo: '$wo, Station 1');
      expect(
        anzeige.entscheidung,
        isTrue,
        reason: '$wo: Das Ziel (2 €) ist noch nicht erreicht – Station 2 ist dran.',
      );
      expect(anzeige.belohnung, isFalse, reason: '$wo: Noch keine Belohnung.');
      lauf.pruefeRennenMuenzen(stufe, gespartStationen: 1, wo: '$wo (Station 2)');
      lauf.pruefeRennenOhneLesen(wo: '$wo (Station 2)');
      pruefeLayout(tester, '$wo (Station 2)');
      await lauf.fotografieren('ap2-3-rennen-rakete-gewachsen');

      // 4. Station 2 sparen: 2 € → Ziel erreicht. Die Rakete hebt ab (Entwurf:
      //    „Ziel erreicht → Rakete hebt ab“): Sie steigt auf dem Bildschirm
      //    nach oben, Kosmo sagt den Erfolg, und erst danach kommt die
      //    Belohnung – das Kind sieht die Folge seines Sparens, bevor die
      //    Feier es verdeckt.
      final zuvor = lauf.gesprochen.length;
      final davor = anzeige;
      final davorKasten = lauf.kastenAufDemBildschirm(
        find.byKey(const Key('rennen_rakete')),
      );
      expect(
        davorKasten,
        isNotNull,
        reason: '$wo, Station 2: Vor dem Ziel steht die Rakete über dem Schwein.',
      );
      await tester.tap(find.byKey(const Key('rennen_sparen')));
      // Der Tipp wirkt: Ziel im Schwein, Kosmo spricht, das Abheben beginnt
      // (der erste Frame setzt die Startzeit der Animation).
      await tester.pump();
      // Mitten im Abheben (200 ms von 400 ms) – bewusst kein pumpAndSettle: Es
      // würde die Animation beenden und die Belohnung erscheinen lassen.
      await tester.pump(const Duration(milliseconds: 200));
      const woAbheben = '$wo, Ziel erreicht – Rakete hebt ab';
      expect(
        find.byKey(const Key('belohnung')),
        findsNothing,
        reason: '$woAbheben: Die Belohnung kommt erst, wenn die Rakete '
            'abgehoben ist.',
      );
      expect(
        find.byKey(const Key('rennen_sparen')),
        findsNothing,
        reason: '$woAbheben: Die Entscheidung ist vorbei – kein „Sparen“ mehr.',
      );
      expect(
        find.byKey(const Key('rennen_ausgeben')),
        findsNothing,
        reason: '$woAbheben: Kein „Ausgeben“ mehr.',
      );
      expect(
        find.byKey(const Key('rennen_nochmal')),
        findsNothing,
        reason: '$woAbheben: Kein „Nochmal“ im Spielfeld – das Rennen ist geschafft.',
      );
      lauf.pruefeKosmoSpricht(zuvor, wo: woAbheben);
      final erfolg = lauf.zuletztGesprochen();
      expect(
        erfolg.toLowerCase(),
        anyOf(contains('rakete'), contains('hebt ab'), contains('geschafft')),
        reason: '$woAbheben: Kosmo sagt den Erfolg – von der Rakete '
            '(„$erfolg“).',
      );
      expect(
        hinweisIstSauber(erfolg),
        isTrue,
        reason: '$woAbheben: Kosmos Satz ist kindgerecht („$erfolg“).',
      );
      // Die Blase steht noch (keine Belohnung, die sie verdeckt) – vollständig.
      lauf.pruefeBlaseVollstaendig(woAbheben);
      final imAbheben = lauf.kastenAufDemBildschirm(
        find.byKey(const Key('rennen_rakete')),
      );
      expect(
        imAbheben,
        isNotNull,
        reason: '$woAbheben: Die Rakete ist weiter auf dem Bildschirm.',
      );
      expect(
        davorKasten!.top - imAbheben!.top,
        greaterThanOrEqualTo(30),
        reason: '$woAbheben: Die Rakete ist nach oben gestiegen – um '
            '${davorKasten.top - imAbheben.top} dp (von ${davorKasten.top} nach '
            '${imAbheben.top}); sie hebt ab.',
      );
      expect(
        imAbheben.center.dx,
        closeTo(davorKasten.center.dx, 1),
        reason: '$woAbheben: Die Rakete steigt geradeaus nach oben – ihr '
            'Mittelpunkt bleibt über dem Schwein, nichts wandert seitlich '
            '(das Wachsen um die Mitte ist eingerechnet).',
      );
      pruefeRaketeGewachsen(davor.rakete, imAbheben.size, wo: woAbheben);
      pruefeLayout(tester, woAbheben);
      await lauf.fotografierenSofort('ap2-4a-rennen-rakete-hebt-ab');

      // Das Abheben ist vorbei → die Belohnung erscheint.
      await tester.pumpAndSettle();
      anzeige = lauf.rennenAnzeige();
      expect(
        anzeige.gespartCent,
        davor.gespartCent + stufe.stationCent,
        reason: '$wo: Mit dem zweiten Euro liegt das Ziel (2 €) im Schwein.',
      );
      // Das Schwein zeigt so viele Münzen wie der Stern – ohne Zählenkönnen
      // von Zahlen erkennt das Kind: geschafft.
      lauf.pruefeGespartImSchwein(stufe, gespartStationen: 2, wo: '$wo, Station 2');
      expect(
        lauf.muenzStueckeIn(find.byKey(const Key('rennen_gespart'))).length,
        lauf.muenzStueckeIn(find.byKey(const Key('rennen_ziel'))).length,
        reason: '$wo: Im Schwein liegen so viele Münzen wie am Stern – das Ziel '
            'ist erreicht, für das Kind zählbar.',
      );
      pruefeRaketeGewachsen(davor.rakete, anzeige.rakete, wo: '$wo, Station 2');
      pruefeBelohnung(tester, lauf, sterne: 3, zuvorGesprochen: zuvor, wo: wo);
      await lauf.fotografieren('ap2-4-rennen-geschafft');

      // 5. „Nochmal“ in der Belohnung: frische Fahrt – leeres Schwein, kleine
      //    Rakete, Uhr wieder voll.
      const wo2 = '$wo (zweite Fahrt)';
      await lauf.tippen('belohnung_nochmal_button');
      expect(
        find.byKey(const Key('belohnung')),
        findsNothing,
        reason: '$wo2: „Nochmal“ in der Belohnung schließt sie.',
      );
      anzeige = lauf.rennenAnzeige();
      expect(
        anzeige.entscheidung,
        isTrue,
        reason: '$wo2: Die neue Fahrt läuft – das Kind entscheidet wieder.',
      );
      expect(anzeige.gespartCent, 0, reason: '$wo2: Das Schwein ist leer.');
      expect(anzeige.muenzeCent, stufe.stationCent, reason: '$wo2: Wieder 1 € an der Station.');
      expect(
        anzeige.uhrSekunden,
        anyOf(greaterThanOrEqualTo(stufe.zeitLimitSek - 2), equals(stufe.zeitLimitSek)),
        reason: '$wo2: Die Uhr steht wieder auf die Renndauer '
            '(Stand ${anzeige.uhrSekunden}).',
      );
      expect(
        anzeige.rakete!.width,
        lessThan(davor.rakete!.width),
        reason: '$wo2: Die Rakete ist wieder klein – nichts gespart.',
      );
      // Und sie steht wieder an ihrem Platz über dem Schwein – nicht mehr
      // abgehoben (die frische Fahrt beginnt, wie die erste begonnen hat).
      final wiederKasten = lauf.kastenAufDemBildschirm(
        find.byKey(const Key('rennen_rakete')),
      );
      expect(
        wiederKasten,
        isNotNull,
        reason: '$wo2: Die Rakete ist auf dem Bildschirm.',
      );
      expect(
        (wiederKasten!.top - startKasten!.top).abs(),
        lessThan(1),
        reason: '$wo2: Die Rakete steht wieder über dem Schwein, wie zum '
            'Start der ersten Fahrt (${startKasten.top} → ${wiederKasten.top}); '
            'das Abheben ist zurückgesetzt.',
      );
      expect(
        wiederKasten.top,
        greaterThan(imAbheben.top),
        reason: '$wo2: Die Rakete ist tiefer als im Abheben – sie ist wieder da.',
      );
      lauf.pruefeRennenMuenzen(stufe, gespartStationen: 0, wo: wo2);
      lauf.pruefeRennenOhneLesen(wo: wo2);
      pruefeLayout(tester, '$wo2 (Station 1)');

      // 6. Zweimal sparen → zweite Belohnung mit 3 Sternen.
      anzeige = await sparen(lauf, davor: anzeige, muenzeCent: stufe.stationCent, wo: '$wo2, Station 1');
      final zuvor2 = lauf.gesprochen.length;
      await lauf.rennenEntscheiden('rennen_sparen', wo: '$wo2, Station 2');
      pruefeBelohnung(tester, lauf, sterne: 3, zuvorGesprochen: zuvor2, wo: wo2);

      // 7. „Weiter“ → Wunschmond: Häkchen und Sterne an der Kachel, Datei.
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;
      await lauf.warteAufDatei(
        (d) => lauf.dateiRennen()?['geschafft'] == true,
        'Der erste Erfolg des Rennens',
      );
      await weiterZurKachel(
        lauf,
        sterne: 3,
        hudSterneDavor: hudSterneDavor,
        weitereSterne: 3,
        wo: wo2,
      );

      // 8. Neustart: der Fortschritt bleibt; Brauchwas bleibt gesperrt.
      await lauf.appOeffnen();
      expect(
        lauf.schlossAn(2),
        findsNothing,
        reason: 'Nach dem Neustart: Der Wunschmond ist weiter frei.',
      );
      for (var stelle = 3; stelle <= 7; stelle++) {
        expect(
          lauf.schlossAn(stelle),
          findsOneWidget,
          reason: 'Nach dem Neustart: Der Planet an Stelle $stelle bleibt '
              'gesperrt – die Wunschliste ist noch zu.',
        );
      }
      await lauf.wunschmondBetreten(wo: 'Nach dem Neustart');
      expect(
        lauf.hakenDerKachel('sparschweinRennen'),
        isTrue,
        reason: 'Nach dem Neustart: Das Rennen trägt sein Häkchen weiter.',
      );
      expect(
        lauf.sterneDerKachel('sparschweinRennen'),
        3,
        reason: 'Nach dem Neustart: Das Rennen zeigt weiter 3 Sterne.',
      );
      expect(
        lauf.dateiRennen(),
        {'geschafft': true, 'sterne': 3},
        reason: 'Nach dem Neustart: Der Fortschritt steht weiter in der Datei.',
      );
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  testWidgets(
    'AK1/AK3: Kind (7 Jahre) auf dem Lenovo Tab M10 Plus (1920×1200 dp) im Rennen: „Ausgeben“ an Station 1 – Kosmo sagt per Sprachausgabe, dass die Münze weg ist und die Rakete bleibt, das Schwein bleibt leer und die Rakete ändert ihre Größe nicht; „Ausgeben“ an Station 2, „Sparen“ an Station 3: 1 € im Schwein, Rakete gewachsen – die letzte Station ist vorbei ohne Ziel: keine Belohnung, Kosmo sagt kindgerecht, dass es nicht reicht, der Knopf „Nochmal“ steht da, nichts ist in den Spielstand geschrieben; „Nochmal“ startet eine frische Fahrt (Uhr wieder voll, Schwein leer); „Ausgeben“, „Sparen“, „Sparen“ → 2 € → die Rakete hebt ab, Belohnung mit 2 Sternen; „Weiter“ führt zur Kachel mit Häkchen und 2 Sternen; in jeder Phase (Intro, Fahren, Abheben, Nochmal, Belohnung) sind alle Touch-Ziele ≥ 48 dp und nichts überlappt',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = rennenWerteJeStufe[0];
      final lauf = await rennenOeffnen(
        tester,
        waechter,
        stufe.alter,
        physisch: Ap5Lauf.tabletGrossQuer,
        dpr: 1,
      );
      const wo = 'Rennen, 7 Jahre, Lenovo';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;
      expect(
        lauf.bildschirm,
        Ap5Lauf.tabletGrossQuer,
        reason: '$wo: Der Ablauf läuft auf 1920×1200 dp.',
      );
      pruefeLayout(tester, '$wo (Intro)');
      await lauf.tippen('rennen_los');
      var anzeige = lauf.rennenAnzeige();
      pruefeLayout(tester, '$wo (Station 1)');

      // 1. Station 1 „Ausgeben“: Münze weg, Rakete bleibt, Kosmo sagt es.
      final zuvor = lauf.gesprochen.length;
      await lauf.rennenEntscheiden('rennen_ausgeben', wo: '$wo, Station 1');
      lauf.pruefeKosmoSpricht(zuvor, wo: '$wo, Station 1 (Ausgeben)');
      final satz = lauf.zuletztGesprochen().toLowerCase();
      expect(
        satz,
        anyOf(contains('bleibt'), contains('ausgegeben'), contains('weg')),
        reason: '$wo: Kosmo sagt kindgerecht, dass die Münze ausgegeben ist und '
            'die Rakete bleibt („${lauf.zuletztGesprochen()}“).',
      );
      var davor = anzeige;
      anzeige = lauf.rennenAnzeige();
      expect(
        anzeige.gespartCent,
        davor.gespartCent,
        reason: '$wo: Die ausgegebene Münze ist nicht im Schwein '
            '(${anzeige.gespartCent} ct).',
      );
      expect(
        anzeige.rakete!.width,
        closeTo(davor.rakete!.width, davor.rakete!.width * 0.01),
        reason: '$wo: Ohne Sparen bleibt die Rakete, wie sie war '
            '(${davor.rakete!.width} → ${anzeige.rakete!.width} dp).',
      );
      expect(
        anzeige.entscheidung,
        isTrue,
        reason: '$wo: Station 2 ist dran.',
      );
      pruefeLayout(tester, '$wo (Station 2)');

      // 2. Station 2 „Ausgeben“, Station 3 „Sparen“: 1 €, Rakete gewachsen –
      //    letzte Station vorbei ohne Ziel → „Nochmal“.
      await lauf.rennenEntscheiden('rennen_ausgeben', wo: '$wo, Station 2');
      anzeige = lauf.rennenAnzeige();
      expect(anzeige.gespartCent, 0, reason: '$wo: Auch die zweite Münze ist ausgegeben.');
      expect(anzeige.entscheidung, isTrue, reason: '$wo: Station 3 ist dran.');
      davor = anzeige;
      final zuvor3 = lauf.gesprochen.length;
      await lauf.rennenEntscheiden('rennen_sparen', wo: '$wo, Station 3');
      anzeige = lauf.rennenAnzeige();
      expect(
        anzeige.gespartCent,
        davor.gespartCent + stufe.stationCent,
        reason: '$wo: Der dritte Euro liegt im Schwein – 1 € von 2 €.',
      );
      pruefeRaketeGewachsen(davor.rakete, anzeige.rakete, wo: '$wo, Station 3');
      lauf.pruefeKosmoSpricht(zuvor3, wo: '$wo (letzte Station)');
      expect(
        anzeige.belohnung,
        isFalse,
        reason: '$wo: 1 € reichen nicht für 2 € – keine Belohnung.',
      );
      expect(
        anzeige.entscheidung,
        isFalse,
        reason: '$wo: Alle drei Stationen sind vorbei – keine Entscheidung mehr.',
      );
      expect(
        anzeige.nochmal,
        isTrue,
        reason: '$wo: Kosmo bietet „Nochmal“ an.',
      );
      final hinweis = lauf.zuletztGesprochen();
      expect(
        hinweis.toLowerCase(),
        anyOf(contains('schwein'), contains('noch'), contains('gib')),
        reason: '$wo: Kosmo sagt kindgerecht, dass es nicht gereicht hat '
            '(„$hinweis“).',
      );
      expect(
        hinweisIstSauber(hinweis),
        isTrue,
        reason: '$wo: Kosmos Satz ist ohne Vorwurf („$hinweis“).',
      );
      expect(
        lauf.dateiRennen(),
        isNull,
        reason: '$wo: Nichts ist in den Spielstand geschrieben worden.',
      );
      // Das Kind sieht es auch ohne Kosmo: eine Münze im Schwein, zwei am Stern.
      lauf.pruefeGespartImSchwein(stufe, gespartStationen: 1, wo: '$wo (Nochmal)');
      lauf.pruefeRennenOhneLesen(wo: '$wo (Nochmal)');
      pruefeLayout(tester, '$wo (Nochmal)');

      // 3. „Nochmal“: frische Fahrt – Uhr wieder voll, Schwein leer.
      const wo2 = '$wo (zweite Fahrt)';
      final zuvorN = lauf.gesprochen.length;
      await lauf.tippen('rennen_nochmal');
      lauf.pruefeKosmoSpricht(zuvorN, wo: '$wo2 (Nochmal)');
      anzeige = lauf.rennenAnzeige();
      expect(anzeige.nochmal, isFalse, reason: '$wo2: „Nochmal“ ist weg – gefahren wird.');
      expect(anzeige.entscheidung, isTrue, reason: '$wo2: Station 1 ist dran.');
      expect(anzeige.gespartCent, 0, reason: '$wo2: Das Schwein ist leer.');
      expect(
        anzeige.uhrSekunden,
        anyOf(greaterThanOrEqualTo(stufe.zeitLimitSek - 2), equals(stufe.zeitLimitSek)),
        reason: '$wo2: Die Uhr steht wieder auf die Renndauer '
            '(Stand ${anzeige.uhrSekunden}).',
      );
      pruefeLayout(tester, '$wo2 (Station 1)');

      // 4. Ausgeben, Sparen, Sparen → 2 € → die Rakete hebt ab (auch hier
      //    Touch-Ziele ≥ 48 dp, nichts überlappt), dann Belohnung mit 2 Sternen.
      await lauf.rennenEntscheiden('rennen_ausgeben', wo: '$wo2, Station 1');
      anzeige = lauf.rennenAnzeige();
      anzeige = await sparen(lauf, davor: anzeige, muenzeCent: stufe.stationCent, wo: '$wo2, Station 2');
      final zuvorE = lauf.gesprochen.length;
      final davorKasten = lauf.kastenAufDemBildschirm(
        find.byKey(const Key('rennen_rakete')),
      );
      await tester.tap(find.byKey(const Key('rennen_sparen')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      const woAbheben = '$wo2, Ziel erreicht – Rakete hebt ab';
      expect(
        find.byKey(const Key('belohnung')),
        findsNothing,
        reason: '$woAbheben: Die Belohnung kommt erst nach dem Abheben.',
      );
      final imAbheben = lauf.kastenAufDemBildschirm(
        find.byKey(const Key('rennen_rakete')),
      );
      expect(
        davorKasten!.top - imAbheben!.top,
        greaterThanOrEqualTo(30),
        reason: '$woAbheben: Die Rakete ist nach oben gestiegen – um '
            '${davorKasten.top - imAbheben.top} dp.',
      );
      pruefeLayout(tester, woAbheben);
      await tester.pumpAndSettle();
      pruefeBelohnung(tester, lauf, sterne: 2, zuvorGesprochen: zuvorE, wo: wo2);

      // 5. „Weiter“ → Kachel mit Häkchen und 2 Sternen.
      await weiterZurKachel(lauf, sterne: 2, hudSterneDavor: hudSterneDavor, wo: wo2);
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // -------------------------------------------------------------------------
  // AK2: Renndauer und Sparbetrag je Altersstufe.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK2: Kind (7 Jahre) tippt nach „Los!“ nichts: Die Uhr zählt die Renndauer von 30 s herunter (bei 29 s läuft das Rennen noch, Sparen und Ausgeben stehen da), nach 30 s ist die Zeit um – Kosmo sagt es kindgerecht per Sprachausgabe, „Nochmal“ steht da, keine Belohnung, nichts im Spielstand; „Nochmal“ startet mit wieder voller Uhr (30)',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = rennenWerteJeStufe[0];
      final lauf = await rennenOeffnen(tester, waechter, stufe.alter);
      const wo = 'Rennen, Zeit läuft ab';
      await lauf.tippen('rennen_los');
      var anzeige = lauf.rennenAnzeige();
      expect(
        anzeige.uhrSekunden,
        isNotNull,
        reason: '$wo: Nach „Los!“ zeigt die Uhr die Restsekunden.',
      );
      final start = anzeige.uhrSekunden!;
      expect(
        start,
        anyOf(greaterThanOrEqualTo(stufe.zeitLimitSek - 2), equals(stufe.zeitLimitSek)),
        reason: '$wo: Die Uhr beginnt bei der Renndauer ${stufe.zeitLimitSek} s '
            '(Stand $start).',
      );

      // 1. Bis eine Sekunde vor Schluss warten: Das Rennen läuft noch.
      await tester.pump(Duration(seconds: start - 1));
      await tester.pumpAndSettle();
      anzeige = lauf.rennenAnzeige();
      expect(
        anzeige.entscheidung,
        isTrue,
        reason: '$wo: Eine Sekunde vor Ablauf der Renndauer läuft das Rennen noch.',
      );
      expect(anzeige.nochmal, isFalse, reason: '$wo: Noch kein „Nochmal“.');
      if (anzeige.uhrSekunden != null) {
        expect(
          anzeige.uhrSekunden,
          lessThanOrEqualTo(1),
          reason: '$wo: Die Uhr steht auf höchstens 1 s (Stand ${anzeige.uhrSekunden}).',
        );
      }

      // 2. Die letzte Sekunde: Zeit um → „Nochmal“, Kosmo sagt es.
      final zuvor = lauf.gesprochen.length;
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      anzeige = lauf.rennenAnzeige();
      expect(
        anzeige.nochmal,
        isTrue,
        reason: '$wo: Nach ${stufe.zeitLimitSek} s ist die Zeit um – „Nochmal“ steht da.',
      );
      expect(
        anzeige.entscheidung,
        isFalse,
        reason: '$wo: Nach Ablauf der Zeit gibt es keine Entscheidung mehr.',
      );
      expect(anzeige.belohnung, isFalse, reason: '$wo: Keine Belohnung.');
      lauf.pruefeKosmoSpricht(zuvor, wo: '$wo (Zeit um)');
      final satz = lauf.zuletztGesprochen();
      expect(
        satz.toLowerCase(),
        contains('zeit'),
        reason: '$wo: Kosmo sagt, dass die Zeit um ist („$satz“).',
      );
      expect(
        hinweisIstSauber(satz),
        isTrue,
        reason: '$wo: Kosmos Satz ist ohne Vorwurf („$satz“).',
      );
      expect(
        lauf.dateiRennen(),
        isNull,
        reason: '$wo: Nichts ist in den Spielstand geschrieben worden.',
      );
      lauf.pruefeRennenOhneLesen(wo: '$wo (Zeit um)');
      pruefeLayout(tester, '$wo (Zeit um)');
      await lauf.fotografieren('ap2-5-rennen-zeit-um');

      // 3. „Nochmal“: die Uhr steht wieder voll.
      await lauf.tippen('rennen_nochmal');
      anzeige = lauf.rennenAnzeige();
      expect(anzeige.entscheidung, isTrue, reason: '$wo: Die neue Fahrt läuft.');
      expect(
        anzeige.uhrSekunden,
        anyOf(greaterThanOrEqualTo(stufe.zeitLimitSek - 2), equals(stufe.zeitLimitSek)),
        reason: '$wo: Nach „Nochmal“ steht die Uhr wieder auf die Renndauer '
            '(Stand ${anzeige.uhrSekunden}).',
      );
      pruefeLayout(tester, '$wo (neue Fahrt)');
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // AK2/AK3: Werte je Altersstufe – ein Kind von 7, 9 und 10 Jahren (die
  // drei Altersstufen der App) fährt dieselbe Runde: Die Uhr beginnt bei der
  // Renndauer der Stufe, die Münze an der Station und das Ziel tragen den
  // Betrag der Stufe; überall „Ausgeben“ zählt die Stationen (nach der
  // letzten Station ohne Ziel „Nochmal“, nicht eher); „Nochmal“, dann
  // „Sparen“ bis zum Ziel (⌈Ziel / Münze⌉ Stationen) → Belohnung mit
  // 3 Sternen → „Weiter“ zur Kachel mit Häkchen.
  const alterJeStufe = [7, 9, 10];

  // AK2: Die Renndauer richtet sich nach dem Alter – nicht nur die Zahl auf
  // der Uhr, sondern die wirklich vergehende Zeit: Für 9 und 10 Jahre läuft
  // das Rennen nach 30 s (dem Limit der 7-Jährigen) noch und endet erst nach
  // 40 bzw. 50 s.
  for (final (i, stufe) in rennenWerteJeStufe.indexed.skip(1)) {
    final alter = alterJeStufe[i];
    testWidgets(
      'AK2: Kind ($alter Jahre) tippt nach „Los!“ nichts: Nach 30 s (dem Limit der 7-Jährigen) läuft das Rennen noch – die Uhr zeigt ${stufe.zeitLimitSek - 30}, Sparen und Ausgeben stehen da; erst nach ${stufe.zeitLimitSek} s ist die Zeit um – Kosmo sagt es kindgerecht per Sprachausgabe, „Nochmal“ steht da, keine Belohnung, nichts im Spielstand; in jeder Phase sind alle Touch-Ziele ≥ 48 dp und nichts überlappt',
      (tester) async {
        final waechter = LayoutWaechter();
        final lauf = await rennenOeffnen(tester, waechter, alter);
        final wo = 'Rennen, $alter Jahre, Zeit läuft ab';
        await lauf.tippen('rennen_los');
        var anzeige = lauf.rennenAnzeige();
        expect(
          anzeige.uhrSekunden,
          isNotNull,
          reason: '$wo: Nach „Los!“ zeigt die Uhr die Restsekunden.',
        );
        final start = anzeige.uhrSekunden!;
        expect(
          start,
          anyOf(greaterThanOrEqualTo(stufe.zeitLimitSek - 2), equals(stufe.zeitLimitSek)),
          reason: '$wo: Die Uhr beginnt bei der Renndauer ${stufe.zeitLimitSek} s '
              '(Stand $start).',
        );

        // 1. 30 s sind um (das Limit der 7-Jährigen): das Rennen läuft weiter.
        final bis30 = Duration(seconds: start - stufe.zeitLimitSek + 30);
        await tester.pump(bis30);
        await tester.pumpAndSettle();
        anzeige = lauf.rennenAnzeige();
        expect(
          anzeige.entscheidung,
          isTrue,
          reason: '$wo: Nach 30 s läuft das Rennen noch – die Renndauer ist '
              'länger als bei den 7-Jährigen.',
        );
        expect(anzeige.nochmal, isFalse, reason: '$wo: Nach 30 s gibt es kein „Nochmal“.');
        expect(anzeige.belohnung, isFalse, reason: '$wo: Keine Belohnung.');
        expect(
          anzeige.uhrSekunden,
          anyOf(
            stufe.zeitLimitSek - 31,
            stufe.zeitLimitSek - 30,
            stufe.zeitLimitSek - 29,
          ),
          reason: '$wo: Nach 30 s zeigt die Uhr noch ${stufe.zeitLimitSek - 30} s '
              '(Stand ${anzeige.uhrSekunden}).',
        );
        lauf.pruefeRennenOhneLesen(wo: '$wo (nach 30 s)');
        pruefeLayout(tester, '$wo (nach 30 s)');

        // 2. Bis eine Sekunde vor Schluss: immer noch da.
        await tester.pump(Duration(seconds: stufe.zeitLimitSek - 31));
        await tester.pumpAndSettle();
        anzeige = lauf.rennenAnzeige();
        expect(
          anzeige.entscheidung,
          isTrue,
          reason: '$wo: Eine Sekunde vor Ablauf der Renndauer läuft das Rennen noch.',
        );
        expect(anzeige.nochmal, isFalse, reason: '$wo: Noch kein „Nochmal“.');

        // 3. Die letzte Sekunde: Zeit um → „Nochmal“, Kosmo sagt es.
        final zuvor = lauf.gesprochen.length;
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        anzeige = lauf.rennenAnzeige();
        expect(
          anzeige.nochmal,
          isTrue,
          reason: '$wo: Nach ${stufe.zeitLimitSek} s ist die Zeit um – „Nochmal“ steht da.',
        );
        expect(
          anzeige.entscheidung,
          isFalse,
          reason: '$wo: Nach Ablauf der Zeit gibt es keine Entscheidung mehr.',
        );
        expect(anzeige.belohnung, isFalse, reason: '$wo: Keine Belohnung.');
        lauf.pruefeKosmoSpricht(zuvor, wo: '$wo (Zeit um)');
        final satz = lauf.zuletztGesprochen();
        expect(
          satz.toLowerCase(),
          contains('zeit'),
          reason: '$wo: Kosmo sagt, dass die Zeit um ist („$satz“).',
        );
        expect(
          hinweisIstSauber(satz),
          isTrue,
          reason: '$wo: Kosmos Satz ist ohne Vorwurf („$satz“).',
        );
        expect(
          lauf.dateiRennen(),
          isNull,
          reason: '$wo: Nichts ist in den Spielstand geschrieben worden.',
        );
        lauf.pruefeRennenOhneLesen(wo: '$wo (Zeit um)');
        pruefeLayout(tester, '$wo (Zeit um)');
        waechter.pruefen();
        expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      },
    );
  }

  for (final (i, stufe) in rennenWerteJeStufe.indexed) {
    final alter = alterJeStufe[i];
    final sparStationen = (stufe.zielCent / stufe.stationCent).ceil();
    testWidgets(
      'AK2/AK3: Kind ($alter Jahre) im Rennen: Die Uhr beginnt bei ${stufe.zeitLimitSek} s, die Münze an der Station ist ${stufe.stationCent ~/ 100} € als Stücke ${stufe.stationStuecke}, das Ziel ${stufe.zielCent ~/ 100} € als Stücke ${stufe.zielStuecke} (${stufe.mitZiffer ? 'mit' : 'ohne'} Ziffer); das Kind tippt überall „Ausgeben“ – nach ${stufe.stationen} Stationen (nicht eher) bietet Kosmo „Nochmal“ an; nach „Nochmal“ spart es $sparStationen-mal (je ${stufe.stationCent ~/ 100} €, die Rakete wächst mit jedem Euro, das Schwein zählt die Stücke mit) → ${stufe.zielCent ~/ 100} € → Belohnung mit 3 Sternen; „Weiter“ führt zur Kachel mit Häkchen und 3 Sternen; in jeder Phase sind alle Touch-Ziele ≥ 48 dp und nichts überlappt',
      (tester) async {
        final waechter = LayoutWaechter();
        final lauf = await rennenOeffnen(tester, waechter, alter);
        final wo = 'Rennen, $alter Jahre';
        final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;
        pruefeLayout(tester, '$wo (Intro)');
        await lauf.tippen('rennen_los');
        var anzeige = lauf.rennenAnzeige();
        expect(
          anzeige.uhrSekunden,
          anyOf(greaterThanOrEqualTo(stufe.zeitLimitSek - 2), equals(stufe.zeitLimitSek)),
          reason: '$wo: Die Renndauer ist ${stufe.zeitLimitSek} s '
              '(Uhr: ${anzeige.uhrSekunden}).',
        );
        expect(
          anzeige.muenzeCent,
          stufe.stationCent,
          reason: '$wo: Die Münze je Station ist ${stufe.stationCent ~/ 100} €.',
        );
        expect(
          anzeige.zielCent,
          stufe.zielCent,
          reason: '$wo: Das Ziel ist ${stufe.zielCent ~/ 100} €.',
        );
        expect(anzeige.gespartCent, 0, reason: '$wo: Das Schwein ist leer.');
        // Die Stücke der Stufe, wie das Kind sie sieht: bis Stufe 2 zählbare
        // 1-€-Stücke ohne Ziffer, ab Stufe 3 die 2-€-Stücke mit Ziffer daneben.
        lauf.pruefeRennenMuenzen(stufe, gespartStationen: 0, wo: '$wo (Station 1)');
        lauf.pruefeRennenOhneLesen(wo: '$wo (Station 1)');
        pruefeLayout(tester, '$wo (Station 1)');
        if (i == 2) {
          await lauf.fotografieren('ap2-6-rennen-stufe3-zwei-euro');
        }

        // 1. Überall „Ausgeben“: zählt die Stationen der Stufe.
        for (var station = 1; station <= stufe.stationen; station++) {
          expect(
            find.byKey(const Key('rennen_ausgeben')),
            findsOneWidget,
            reason: '$wo: An Station $station steht „Ausgeben“.',
          );
          await lauf.rennenEntscheiden('rennen_ausgeben', wo: '$wo, Station $station');
          anzeige = lauf.rennenAnzeige();
          expect(anzeige.gespartCent, 0, reason: '$wo: Nach Station $station ist nichts im Schwein.');
          if (station < stufe.stationen) {
            expect(
              find.byKey(const Key('rennen_ausgeben')),
              findsOneWidget,
              reason: '$wo: Nach Station $station geht es weiter – die Stufe hat '
                  '${stufe.stationen} Stationen.',
            );
            expect(anzeige.nochmal, isFalse, reason: '$wo: Noch kein „Nochmal“.');
            pruefeLayout(tester, '$wo (Station ${station + 1})');
          }
        }
        expect(
          anzeige.nochmal,
          isTrue,
          reason: '$wo: Nach ${stufe.stationen} Stationen ohne Ziel bietet Kosmo '
              '„Nochmal“ an – die Stufe hat ${stufe.stationen} Stationen.',
        );
        expect(anzeige.belohnung, isFalse, reason: '$wo: 0 € erreichen das Ziel nicht.');
        expect(
          anzeige.entscheidung,
          isFalse,
          reason: '$wo: Es gibt keine ${stufe.stationen + 1}. Station.',
        );
        if (anzeige.uhrSekunden != null) {
          expect(
            anzeige.uhrSekunden,
            greaterThan(0),
            reason: '$wo: Die Zeit war noch nicht um – es war die letzte Station '
                '(Uhr: ${anzeige.uhrSekunden}).',
          );
        }
        lauf.pruefeRennenOhneLesen(wo: '$wo (Nochmal)');
        pruefeLayout(tester, '$wo (Nochmal)');

        // 2. „Nochmal“, dann sparen bis zum Ziel.
        await lauf.tippen('rennen_nochmal');
        anzeige = lauf.rennenAnzeige();
        expect(anzeige.gespartCent, 0, reason: '$wo: Frische Fahrt – Schwein leer.');
        expect(anzeige.entscheidung, isTrue, reason: '$wo: Station 1 ist dran.');
        var zuvorErfolg = lauf.gesprochen.length;
        for (var station = 1; station <= sparStationen; station++) {
          final zuvorSparen = lauf.gesprochen.length;
          anzeige = await sparen(
            lauf,
            davor: anzeige,
            muenzeCent: stufe.stationCent,
            wo: '$wo, Sparen-Station $station',
          );
          if (station < sparStationen) {
            expect(
              anzeige.belohnung,
              isFalse,
              reason: '$wo: Nach $station × ${stufe.stationCent ~/ 100} € ist das Ziel '
                  '(${stufe.zielCent ~/ 100} €) noch nicht erreicht.',
            );
            expect(anzeige.entscheidung, isTrue, reason: '$wo: Die nächste Station ist dran.');
            lauf.pruefeRennenMuenzen(
              stufe,
              gespartStationen: station,
              wo: '$wo (Sparen, Station ${station + 1})',
            );
            pruefeLayout(tester, '$wo (Sparen, Station ${station + 1})');
          } else {
            zuvorErfolg = zuvorSparen;
          }
        }
        expect(
          anzeige.gespartCent,
          stufe.zielCent,
          reason: '$wo: Mit $sparStationen × ${stufe.stationCent ~/ 100} € liegt das Ziel '
              'im Schwein.',
        );
        // So viele Münzen im Schwein wie am Stern: zählbar erreicht.
        lauf.pruefeGespartImSchwein(stufe, gespartStationen: sparStationen, wo: wo);
        expect(
          lauf.muenzStueckeIn(find.byKey(const Key('rennen_gespart'))).length,
          lauf.muenzStueckeIn(find.byKey(const Key('rennen_ziel'))).length,
          reason: '$wo: Im Schwein liegen so viele Münzen wie am Stern – das Ziel '
              'ist erreicht, für das Kind zählbar.',
        );
        pruefeBelohnung(tester, lauf, sterne: 3, zuvorGesprochen: zuvorErfolg, wo: wo);
        await weiterZurKachel(lauf, sterne: 3, hudSterneDavor: hudSterneDavor, wo: wo);
        waechter.pruefen();
        expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      },
    );
  }
}
