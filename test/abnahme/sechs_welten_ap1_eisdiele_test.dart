import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/sparschwein.dart';

import 'ui_kit.dart'
    show LayoutWaechter, pruefeBedienbarkeit, pruefeKeineUeberlappung;
import 'sechs_welten_ap1_kit.dart';
import 'welten_ap5_kit.dart';

/// Abnahme AP1 (Issue „Sechs neue Welten mit 18 Minispielen“) – Eisdiele
/// spielen: die Akzeptanzkriterien 4 und 5 des Pakets.
///
/// - AK4: „In der Eisdiele gibt es jeden Tag 1 € Taschengeld: Eis kaufen oder
///   sparen; nach einigen Runden wartet der große Wunsch; das Spiel ist ohne
///   Lesen spielbar.“ – Der Wunsch wartet auch am Ende einer nicht bestandenen
///   Runde weiter sichtbar mit seinem Preis (Hinweis des Tests zu PR #33,
///   umgesetzt in PR #34): Das Kind sieht ohne Lesen, was fehlte.
/// - AK5: „Rundenzahl und Preise der Eisdiele richten sich nach der
///   Altersstufe (Tabelle 1); alle neuen Bildschirme dieses Pakets haben
///   Touch-Ziele ≥ 48 dp und keine Überlappungen.“
///
/// Gespielt wie von einem Kind auf dem Fire HD 10 quer (1280×800 dp) – mit
/// der echten App und der echten Datei-Persistenz in einem echten
/// Temporärverzeichnis als „Gerätespeicher“. Gelesen wird nur, was auf dem
/// Bildschirm steht: Tages-Symbole in der Kopfzeile, Münzen auf den Karten
/// (ab der dritten Stufe mit Ziffer), Kosmos Sätze über die Sprachausgabe.
/// Die Maße (Tage, Eis- und Wunschpreis je Altersstufe) kommen aus Tabelle 1
/// der Spezifikation ([eisdieleWerteJeStufe]); der große Wunsch erscheint nach
/// der halben Rundenzahl, aufgerundet (Annahme der Spezifikation).
///
/// Tabelle 1 nennt vier Stufen, die App hat drei Altersstufen (6–7, 8–9,
/// 10 Jahre): Geprüft werden die Spalten 1–3 auf diese Stufen – die vierte
/// Spalte (1–50 €) hat in der App keine Entsprechung.
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium. Namen „ap1-0-4-…“ bis „ap1-0-8-…“ (mit
/// „ap1-0-1-…“ bis „ap1-0-3-…“ in der Wunschmond-Datei): Die Ziffern
/// sortieren in der alphabetischen Bildausgabe der Factory vor den Bildern
/// früherer Pakete („ap1-0-garderobe-…“, „ap1-00a-…“), damit die Fotos
/// dieses Pakets sichtbar sind.
void main() {
  autoUpdateGoldenFiles = true;

  /// Der Eintrag der Eisdiele in der Datei auf dem „Gerät“ (`null`, solange
  /// die Eisdiele keinen Fortschritt hat).
  Map<String, Object?>? dateiEisdiele(Ap5Lauf lauf) {
    final fortschritt = lauf.hauptdateiLesen()!['fortschritt'];
    if (fortschritt is! Map) return null;
    final eintraege = fortschritt[WeltId.wunschmond.name];
    if (eintraege is! Map) return null;
    final eisdiele = eintraege['eisdiele'];
    return eisdiele is Map ? Map<String, Object?>.from(eisdiele) : null;
  }

  /// Öffnet die App mit der ersten Welt geschafft, betritt den Wunschmond
  /// und öffnet die Eisdiele – ein Kind von [alter] Jahren vor dem Spiel.
  Future<Ap5Lauf> eisdieleOeffnen(
    WidgetTester tester,
    LayoutWaechter waechter,
    int alter,
  ) async {
    final lauf = Ap5Lauf.starten(tester);
    addTearDown(waechter.stoppen);
    lauf.hauptdateiSchreiben(
      lauf.standMitWelten(fertig: [WeltId.welt1], alter: alter),
    );
    await lauf.bestandskindOeffnen(alter);
    await lauf.wunschmondBetreten(wo: 'Eisdiele öffnen ($alter Jahre)');
    await lauf.eisdieleOeffnen(wo: 'Eisdiele öffnen ($alter Jahre)');
    return lauf;
  }

  /// Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt – auf dem ganzen
  /// Bildschirm oder (unter der Belohnung) im erreichbaren Bereich [bereich].
  void pruefeLayout(WidgetTester tester, String wo, {Finder? bereich}) {
    pruefeBedienbarkeit(tester, bereich: bereich);
    pruefeKeineUeberlappung(tester, bereich: bereich);
  }

  /// Sparen an den Tagen [vonTag] bis [bisTag] (einschließlich): Das Schwein
  /// wächst jeden Tag um genau 1 € Taschengeld, der laufende Tag rückt weiter,
  /// und Kosmo sagt jeden Tag einen neuen Satz.
  Future<void> sparenBis(
    Ap5Lauf lauf, {
    required int vonTag,
    required int bisTag,
    required String wo,
  }) async {
    for (var tag = vonTag; tag <= bisTag; tag++) {
      final davor = lauf.eisdieleAnzeige();
      expect(davor.laufenderTag, tag, reason: '$wo: Tag $tag ist dran.');
      final zuvor = lauf.gesprochen.length;
      await lauf.eisdieleEntscheiden('eisdiele_sparen', wo: '$wo, Tag $tag');
      lauf.pruefeKosmoSpricht(zuvor, wo: '$wo, Tag $tag (Sparen)');
      final danach = lauf.eisdieleAnzeige();
      expect(
        danach.gespartCent,
        davor.gespartCent + 100,
        reason: '$wo: Nach dem Sparen an Tag $tag liegt im Schwein genau 1 € '
            'mehr – jeden Tag 1 € Taschengeld '
            '(${davor.gespartCent} → ${danach.gespartCent} ct).',
      );
      expect(
        danach.laufenderTag,
        tag + 1,
        reason: '$wo: Nach Tag $tag ist Tag ${tag + 1} dran.',
      );
    }
  }

  /// Die Belohnung der Eisdiele steht: „Wunsch erfüllt!“ mit [sterne] vollen
  /// Sternen, Kosmo hat den Erfolg angesagt (ein neuer Satz), und ihre Knöpfe
  /// sind Touch-Ziele ≥ 48 dp ohne Überlappung.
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
      reason: '$wo: Der große Wunsch ist gekauft – die Belohnung erscheint.',
    );
    expect(
      find.text('Wunsch erfüllt!'),
      findsOneWidget,
      reason: '$wo: Die Belohnung feiert den großen Wunsch.',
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
    expect(
      lauf.zuletztGesprochen().toLowerCase(),
      contains('wunsch'),
      reason: '$wo: Kosmos Satz dreht sich um den Wunsch '
          '(„${lauf.zuletztGesprochen()}“).',
    );
    expect(
      hinweisIstSauber(lauf.zuletztGesprochen()),
      isTrue,
      reason: '$wo: Kosmos Lob ist kindgerecht.',
    );
    pruefeLayout(
      tester,
      '$wo (Belohnung)',
      bereich: find.byKey(const Key('belohnung')),
    );
  }

  /// Schließt die Belohnung mit „Weiter“ und prüft, dass das Kind auf dem
  /// Wunschmond steht, die Eisdiele-Kachel Häkchen und [sterne] Sterne trägt
  /// und der Fortschritt in der Datei auf dem Gerät steht. [weitereSterne]:
  /// Sterne früherer Erfolge derselben Sitzung (z. B. nach „Nochmal“ in der
  /// Belohnung), die das HUD zusätzlich zählt.
  Future<void> weiterZurKachel(
    Ap5Lauf lauf, {
    required int sterne,
    required int hudSterneDavor,
    required String wo,
    int weitereSterne = 0,
  }) async {
    await lauf.tippen('belohnung_weiter_button');
    expect(
      find.byKey(const Key('ort_screen_eisdiele')),
      findsNothing,
      reason: '$wo: „Weiter“ verlässt die Eisdiele.',
    );
    expect(
      find.text('Wunschmond'),
      findsOneWidget,
      reason: '$wo: „Weiter“ führt zurück auf den Wunschmond.',
    );
    expect(
      lauf.hakenDerKachel('eisdiele'),
      isTrue,
      reason: '$wo: Die Eisdiele-Kachel trägt das Häkchen (Ort geschafft).',
    );
    expect(
      lauf.sterneDerKachel('eisdiele'),
      sterne,
      reason: '$wo: Die Eisdiele-Kachel zeigt $sterne Sterne.',
    );
    expect(
      lauf.hudSterne(),
      hudSterneDavor + sterne + weitereSterne,
      reason: '$wo: Das HUD zählt die $sterne neuen Sterne'
          '${weitereSterne > 0 ? ' und die $weitereSterne vom ersten Erfolg' : ''}.',
    );
    await lauf.warteAufDatei(
      (d) =>
          dateiEisdiele(lauf)?['geschafft'] == true &&
          dateiEisdiele(lauf)?['sterne'] == sterne,
      'Der geschaffte Fortschritt der Eisdiele',
    );
    expect(
      dateiEisdiele(lauf),
      {'geschafft': true, 'sterne': sterne},
      reason: '$wo: Die Datei auf dem Gerät hält den Ort mit $sterne Sternen '
          'fest.',
    );
    pruefeLayout(lauf.tester, '$wo (Wunschmond nach dem Spiel)');
  }

  testWidgets(
    'AK4: Kind (7 Jahre) auf dem Wunschmond öffnet die Eisdiele: Kosmo erklärt das Spiel per Sprachausgabe (Eis kaufen oder sparen), neben Kosmo steht die Bild-Demo (Euro → Sparschwein und Eis), das Schwein ist leer, der große Wunsch steht noch nicht da; nach „Los!“ liegt jeden Tag genau 1 € im Sparschwein (fünf Tages-Symbole), das Kind tippt an den Tagen 1 und 2 „Sparen“ und Kosmo lobt jeden Tag per Sprachausgabe; am Tag 3 erscheint der große Wunsch als Geschenk-Bild mit dem Preis 4 € als Münz-Reihe (zwei 2-€-Stücke, Summe 4 €), Kosmo kündigt ihn an; das Kind spart weiter, nach Tag 5 (5 €) erscheint die Belohnung „Wunsch erfüllt!“ mit 3 Sternen, Kosmo spricht den Erfolg; „Nochmal“ in der Belohnung startet eine frische Runde (Tag 1, 1 €, kein Wunsch, Kosmo erklärt erneut), das Kind spart wieder fünf Tage → zweite Belohnung mit 3 Sternen; „Weiter“ führt zurück zum Wunschmond, die Eisdiele-Kachel trägt Häkchen und 3 Sterne, das HUD zählt beide Erfolge, der Fortschritt steht in der Datei auf dem Gerät und überlebt einen Neustart; das Spiel geht komplett ohne Textfeld, jeder Knopf trägt ein Bild',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = eisdieleWerteJeStufe[0];
      final lauf = await eisdieleOeffnen(tester, waechter, stufe.alter);
      const wo = 'Eisdiele, 7 Jahre';

      // 1. Intro: Kosmo erklärt das Spiel per Sprachausgabe.
      expect(
        lauf.gesprochen,
        isNotEmpty,
        reason: '$wo: Kosmo hat beim Öffnen der Eisdiele gesprochen.',
      );
      final anleitung = lauf.blasenText();
      expect(
        lauf.zuletztGesprochen(),
        anleitung,
        reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht '
            '(„$anleitung“).',
      );
      expect(
        lauf.sprache.hatGesprochen(anleitung),
        isTrue,
        reason: '$wo: Die Erklärung ist an die Sprachausgabe gegangen.',
      );
      expect(
        anleitung.toLowerCase(),
        contains('eis'),
        reason: '$wo: Kosmo erklärt, dass es Eis gibt („$anleitung“).',
      );
      expect(
        anleitung.toLowerCase(),
        contains('sparen'),
        reason: '$wo: Kosmo erklärt, dass man sparen kann („$anleitung“).',
      );
      expect(
        anleitung.toLowerCase(),
        anyOf(contains('euro'), contains('taschengeld')),
        reason: '$wo: Kosmo erklärt das tägliche Taschengeld („$anleitung“).',
      );
      lauf.pruefeBlaseVollstaendig(wo);

      // 2. Ohne Lesen: Bild-Demo neben Kosmo (Euro → Schwein/Eis), Preise
      //    als Münzen, kein Textfeld, Knöpfe mit Bild.
      final demo = find.byKey(const Key('eisdiele_demo'));
      expect(demo, findsOneWidget, reason: '$wo: Kosmo hat eine Bild-Demo.');
      expect(
        find.descendant(
          of: demo,
          matching: find.byWidgetPredicate(
            (w) => w is GeldStueckWidget && w.cent == 100,
          ),
        ),
        findsOneWidget,
        reason: '$wo: Die Demo zeigt einen Euro (das tägliche Taschengeld).',
      );
      expect(
        find.descendant(of: demo, matching: find.byType(Sparschwein)),
        findsOneWidget,
        reason: '$wo: Die Demo zeigt das Sparschwein (sparen).',
      );
      expect(
        find.descendant(of: demo, matching: find.byType(Image)),
        findsWidgets,
        reason: '$wo: Die Demo zeigt Bilder (Euro, Schwein, Eis).',
      );
      var anzeige = lauf.eisdieleAnzeige();
      expect(anzeige.tage, stufe.tage, reason: '$wo: Fünf Tages-Symbole.');
      expect(
        anzeige.laufenderTag,
        0,
        reason: '$wo: Vor „Los!“ ist noch kein Tag dran.',
      );
      expect(anzeige.eisCent, stufe.eisCent, reason: '$wo: Eis kostet 1 €.');
      expect(anzeige.eisZiffer, isNull, reason: '$wo: Ohne Ziffer (Stufe 1).');
      expect(
        anzeige.wunschSichtbar,
        isFalse,
        reason: '$wo: Der große Wunsch steht noch nicht da.',
      );
      expect(
        find.byKey(const Key('eisdiele_wunsch_platzhalter')),
        findsOneWidget,
        reason: '$wo: Sein Platz ist als Platzhalter (Fragezeichen) zu sehen.',
      );
      expect(anzeige.gespartCent, 0, reason: '$wo: Das Schwein ist leer.');
      expect(
        anzeige.gespartLeer,
        isTrue,
        reason: '$wo: „Noch nichts“ im Schwein.',
      );
      lauf.pruefeEisdieleOhneLesen(wo: wo);
      expect(
        find.byKey(const Key('eisdiele_los')),
        findsOneWidget,
        reason: '$wo: „Los!“ startet das Spiel.',
      );
      pruefeLayout(tester, '$wo (Intro)');
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;
      await lauf.fotografieren('ap1-0-4-eisdiele-intro');

      // 3. „Los!“: Tag 1 – jeden Tag 1 € Taschengeld, im Schwein sichtbar.
      await lauf.tippen('eisdiele_los');
      anzeige = lauf.eisdieleAnzeige();
      expect(anzeige.laufenderTag, 1, reason: '$wo: Tag 1 ist dran.');
      expect(
        anzeige.gespartCent,
        100,
        reason: '$wo: Am Tag 1 liegt genau 1 € im Schwein – das Taschengeld '
            'des Tages.',
      );
      expect(
        anzeige.gespartLeer,
        isFalse,
        reason: '$wo: Das Schwein ist nicht leer.',
      );
      expect(
        anzeige.wunschSichtbar,
        isFalse,
        reason: '$wo: Am Tag 1 steht der große Wunsch noch nicht da.',
      );
      lauf.pruefeEisdieleOhneLesen(wo: wo);
      pruefeLayout(tester, '$wo (Tag 1)');
      await lauf.fotografieren('ap1-0-5-eisdiele-tag1-euro');

      // 4. Tag 1 sparen: +1 €; Tag 2 – der Wunsch steht noch nicht da.
      await sparenBis(lauf, vonTag: 1, bisTag: stufe.wunschAbTag - 2, wo: wo);
      anzeige = lauf.eisdieleAnzeige();
      expect(
        anzeige.laufenderTag,
        stufe.wunschAbTag - 1,
        reason: '$wo: Tag ${stufe.wunschAbTag - 1} ist dran.',
      );
      expect(
        anzeige.gespartCent,
        100 * (stufe.wunschAbTag - 1),
        reason: '$wo: Nach ${stufe.wunschAbTag - 2} Tagen Sparen liegt der '
            'Taschengeld-Betrag von Tag ${stufe.wunschAbTag - 1} im Schwein.',
      );
      expect(
        anzeige.wunschSichtbar,
        isFalse,
        reason: '$wo: Vor Tag ${stufe.wunschAbTag} steht der große Wunsch '
            'noch nicht da.',
      );
      expect(
        find.byKey(const Key('eisdiele_wunsch_platzhalter')),
        findsOneWidget,
        reason: '$wo: Sein Platz bleibt der Platzhalter.',
      );

      // 5. Tag 2 sparen → Tag 3: Der große Wunsch erscheint – als
      //    Geschenk-Bild mit Preis 4 € als Münzen; Kosmo kündigt ihn an.
      await sparenBis(lauf, vonTag: stufe.wunschAbTag - 1, bisTag: stufe.wunschAbTag - 1, wo: wo);
      anzeige = lauf.eisdieleAnzeige();
      expect(
        anzeige.laufenderTag,
        stufe.wunschAbTag,
        reason: '$wo: Tag ${stufe.wunschAbTag} ist dran.',
      );
      expect(
        anzeige.wunschSichtbar,
        isTrue,
        reason: '$wo: Nach einigen Runden wartet der große Wunsch.',
      );
      expect(anzeige.wunschCent, stufe.wunschCent, reason: '$wo: Er kostet 4 €.');
      expect(
        anzeige.wunschZiffer,
        isNull,
        reason: '$wo: Ohne Ziffer (Stufe 1) – nur Münzen.',
      );
      expect(
        lauf.wunschTraegtBild(),
        isTrue,
        reason: '$wo: Der Wunsch ist als Geschenk-Bild zu erkennen – ohne '
            'Lesen.',
      );
      expect(
        find.byKey(const Key('eisdiele_wunsch_platzhalter')),
        findsNothing,
        reason: '$wo: Der Platzhalter ist dem Wunsch gewichen.',
      );
      final ansage = lauf.zuletztGesprochen();
      expect(
        ansage.toLowerCase(),
        contains('wunsch'),
        reason: '$wo: Kosmo kündigt den großen Wunsch an („$ansage“).',
      );
      expect(
        hinweisIstSauber(ansage),
        isTrue,
        reason: '$wo: Kosmos Ansage ist kindgerecht („$ansage“).',
      );
      lauf.pruefeEisdieleOhneLesen(wo: wo);
      pruefeLayout(tester, '$wo (Wunsch erschienen)');

      // 6. Weiter sparen bis zum letzten Tag: 5 €.
      await sparenBis(lauf, vonTag: stufe.wunschAbTag, bisTag: stufe.tage - 1, wo: wo);
      anzeige = lauf.eisdieleAnzeige();
      expect(anzeige.laufenderTag, stufe.tage, reason: '$wo: Tag 5 ist dran.');
      expect(
        anzeige.gespartCent,
        100 * stufe.tage,
        reason: '$wo: Am letzten Tag liegt das Taschengeld aller fünf Tage '
            'im Schwein.',
      );
      expect(
        anzeige.wunschSichtbar,
        isTrue,
        reason: '$wo: Der Wunsch bleibt da.',
      );
      expect(
        anzeige.wunschCent,
        stufe.wunschCent,
        reason: '$wo: Er kostet weiter 4 €.',
      );

      // 7. Letzter Tag sparen: 5 € reichen für den 4-€-Wunsch → Belohnung.
      final zuvor = lauf.gesprochen.length;
      await lauf.eisdieleEntscheiden('eisdiele_sparen', wo: '$wo, Tag 5');
      expect(
        find.byKey(const Key('eisdiele_sparen')),
        findsNothing,
        reason: '$wo: Nach dem letzten Tag gibt es keine Entscheidung mehr.',
      );
      expect(
        find.byKey(const Key('eisdiele_nochmal')),
        findsNothing,
        reason: '$wo: Im Spielfeld steht kein „Nochmal“ mehr – der Wunsch ist '
            'geschafft, die Belohnung hat ihren eigenen „Nochmal“-Knopf.',
      );
      pruefeBelohnung(tester, lauf, sterne: 3, zuvorGesprochen: zuvor, wo: wo);
      expect(
        find.byKey(const Key('eisdiele_wunsch_gekauft')),
        findsOneWidget,
        reason: '$wo: Die Belohnung zeigt den gekauften Wunsch als Abzeichen.',
      );
      await lauf.fotografieren('ap1-0-7-eisdiele-wunsch-erfuellt');

      // 8. „Nochmal“ in der Belohnung: eine frische Runde – die Belohnung
      //    verschwindet, Tag 1 mit 1 €, kein Wunsch, Kosmo erklärt erneut.
      //    (Review zu PR #33: Der Knopf tat nach dem Erfolg nichts.)
      const wo2 = '$wo (zweite Runde)';
      await lauf.tippen('belohnung_nochmal_button');
      expect(
        find.byKey(const Key('belohnung')),
        findsNothing,
        reason: '$wo2: „Nochmal“ in der Belohnung schließt sie.',
      );
      expect(
        lauf.zuletztGesprochen(),
        anleitung,
        reason: '$wo2: Kosmo erklärt das Spiel wieder („$anleitung“).',
      );
      anzeige = lauf.eisdieleAnzeige();
      expect(anzeige.laufenderTag, 1, reason: '$wo2: Tag 1 ist dran.');
      expect(anzeige.gespartCent, 100, reason: '$wo2: Wieder 1 € im Schwein.');
      expect(
        anzeige.wunschSichtbar,
        isFalse,
        reason: '$wo2: Der große Wunsch wartet wieder bis Tag ${stufe.wunschAbTag}.',
      );
      expect(
        find.byKey(const Key('eisdiele_wunsch_platzhalter')),
        findsOneWidget,
        reason: '$wo2: Sein Platz ist wieder der Platzhalter.',
      );
      expect(
        find.byKey(const Key('eisdiele_sparen')),
        findsOneWidget,
        reason: '$wo2: Das Kind kann wieder sparen.',
      );
      lauf.pruefeEisdieleOhneLesen(wo: wo2);
      pruefeLayout(tester, '$wo2 (Tag 1)');
      await sparenBis(lauf, vonTag: 1, bisTag: stufe.tage - 1, wo: wo2);
      final zuvor2 = lauf.gesprochen.length;
      await lauf.eisdieleEntscheiden('eisdiele_sparen', wo: '$wo2, Tag 5');
      pruefeBelohnung(tester, lauf, sterne: 3, zuvorGesprochen: zuvor2, wo: wo2);
      await lauf.warteAufDatei(
        (d) => dateiEisdiele(lauf)?['geschafft'] == true,
        'Der erste Erfolg der Eisdiele',
      );
      expect(
        dateiEisdiele(lauf),
        {'geschafft': true, 'sterne': 3},
        reason: '$wo2: Nach dem zweiten Erfolg steht der Ort mit 3 Sternen in '
            'der Datei – die beste Sternzahl bleibt.',
      );

      // 9. „Weiter“ → Wunschmond: Häkchen und Sterne an der Kachel, Datei.
      //    Beide Erfolge haben Sterne gebracht (wie „Nochmal“ in Welt 1).
      await weiterZurKachel(
        lauf,
        sterne: 3,
        hudSterneDavor: hudSterneDavor,
        weitereSterne: 3,
        wo: wo2,
      );

      // 10. Neustart: der Fortschritt bleibt.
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
              'gesperrt – zwei Orte des Wunschmonds sind noch zu.',
        );
      }
      await lauf.wunschmondBetreten(wo: 'Nach dem Neustart');
      expect(
        lauf.hakenDerKachel('eisdiele'),
        isTrue,
        reason: 'Nach dem Neustart: Die Eisdiele trägt weiter ihr Häkchen.',
      );
      expect(
        lauf.sterneDerKachel('eisdiele'),
        3,
        reason: 'Nach dem Neustart: Die Eisdiele zeigt weiter 3 Sterne.',
      );
      expect(
        dateiEisdiele(lauf),
        {'geschafft': true, 'sterne': 3},
        reason: 'Nach dem Neustart: Der Fortschritt steht weiter in der Datei.',
      );
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  testWidgets(
    'AK4: Kind (7 Jahre) kauft in der Eisdiele an Tag 1 ein Eis: Das Eis ist weg, das Geld dafür auch – am Tag 2 liegt nur der neue Euro im Schwein (1 € statt 2 €), Kosmo sagt es per Sprachausgabe; es kauft auch an Tag 2 ein Eis und spart sonst, am Ende (3 €) reicht es für den 4-€-Wunsch nicht: Keine Belohnung, Kosmo sagt per Sprachausgabe kindgerecht, dass es noch nicht reicht, der Knopf „Nochmal“ steht da, und der große Wunsch bleibt als Geschenk-Bild mit seinem Preis (4 € als Münzen) neben dem Schwein (3 €) stehen – vollständig sichtbar, ohne Überlappung mit dem Knopf –, damit das Kind ohne Lesen sieht, was fehlte; die Datei auf dem Gerät hat keinen Fortschritt für die Eisdiele; „Nochmal“ startet neu (Tag 1, 1 € im Schwein, kein Wunsch, der Platzhalter ist wieder da), das Kind spart alle fünf Tage → Belohnung mit 3 Sternen; auch in der Nochmal-Phase sind alle Knöpfe Touch-Ziele ≥ 48 dp ohne Überlappung und tragen Bilder',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = eisdieleWerteJeStufe[0];
      final lauf = await eisdieleOeffnen(tester, waechter, stufe.alter);
      const wo = 'Eisdiele, 7 Jahre, Eis gekauft';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;
      await lauf.tippen('eisdiele_los');

      // 1. Tag 1: Eis kaufen – das Geld ist weg; Tag 2 bringt den neuen Euro.
      var davor = lauf.eisdieleAnzeige();
      var zuvor = lauf.gesprochen.length;
      await lauf.eisdieleEntscheiden('eisdiele_eis_kaufen', wo: '$wo, Tag 1');
      lauf.pruefeKosmoSpricht(zuvor, wo: '$wo, Tag 1 (Eis kaufen)');
      var anzeige = lauf.eisdieleAnzeige();
      expect(
        anzeige.gespartCent,
        davor.gespartCent - stufe.eisCent + 100,
        reason: '$wo: Der Eis-Preis ist weg, der Euro von Tag 2 ist da – '
            'statt 2 € liegt nur 1 € im Schwein.',
      );
      expect(anzeige.gespartLeer, isFalse, reason: '$wo: Der neue Euro liegt da.');
      expect(anzeige.laufenderTag, 2, reason: '$wo: Tag 2 ist dran.');
      expect(
        anzeige.eisCent,
        stufe.eisCent,
        reason: '$wo: Das Eis kostet weiter 1 €.',
      );
      lauf.pruefeEisdieleOhneLesen(wo: wo);

      // 2. Tag 2: noch ein Eis – danach ist Tag 3, der Wunsch erscheint.
      davor = anzeige;
      zuvor = lauf.gesprochen.length;
      await lauf.eisdieleEntscheiden('eisdiele_eis_kaufen', wo: '$wo, Tag 2');
      lauf.pruefeKosmoSpricht(zuvor, wo: '$wo, Tag 2 (Eis kaufen)');
      anzeige = lauf.eisdieleAnzeige();
      expect(
        anzeige.gespartCent,
        davor.gespartCent - stufe.eisCent + 100,
        reason: '$wo: Tag 3 – wieder nur der neue Euro: Das zweite Eis hat '
            'den Euro von Tag 2 gekostet.',
      );
      expect(anzeige.laufenderTag, 3, reason: '$wo: Tag 3 ist dran.');
      expect(anzeige.wunschSichtbar, isTrue, reason: '$wo: Der Wunsch ist da.');
      expect(anzeige.wunschCent, stufe.wunschCent, reason: '$wo: Er kostet 4 €.');

      // 3. Tage 3 und 4 sparen → Tag 5 mit 3 €.
      await sparenBis(lauf, vonTag: stufe.wunschAbTag, bisTag: stufe.tage - 1, wo: wo);
      anzeige = lauf.eisdieleAnzeige();
      expect(anzeige.laufenderTag, stufe.tage, reason: '$wo: Tag 5 ist dran.');
      expect(anzeige.gespartCent, 300, reason: '$wo: Am Tag 5 liegen 3 € im Schwein.');
      zuvor = lauf.gesprochen.length;
      await lauf.eisdieleEntscheiden('eisdiele_sparen', wo: '$wo, Tag 5');
      anzeige = lauf.eisdieleAnzeige();
      expect(anzeige.gespartCent, 300, reason: '$wo: Am Ende liegen 3 € im Schwein.');
      expect(
        find.byKey(const Key('belohnung')),
        findsNothing,
        reason: '$wo: 3 € reichen nicht für den 4-€-Wunsch – keine Belohnung.',
      );
      expect(
        find.byKey(const Key('eisdiele_nochmal')),
        findsOneWidget,
        reason: '$wo: Kosmo bietet „Nochmal“ an.',
      );
      expect(
        find.byKey(const Key('eisdiele_sparen')),
        findsNothing,
        reason: '$wo: Die Runde ist zu Ende.',
      );
      lauf.pruefeKosmoSpricht(zuvor, wo: '$wo (nicht genug)');
      final satz = lauf.zuletztGesprochen();
      expect(
        satz.toLowerCase(),
        contains('noch'),
        reason: '$wo: Kosmo sagt kindgerecht, dass es noch nicht reicht '
            '(„$satz“).',
      );
      expect(
        hinweisIstSauber(satz),
        isTrue,
        reason: '$wo: Kosmos Satz ist ohne Vorwurf („$satz“).',
      );
      lauf.pruefeEisdieleOhneLesen(wo: wo);
      pruefeLayout(tester, '$wo (Nochmal)');

      // 3b. Hinweis des Tests zu PR #33 (umgesetzt in PR #34): Während Kosmo
      //     sagt, dass es nicht gereicht hat, bleibt der große Wunsch mit
      //     seinem Preis auf der Theke stehen – Wunsch (4 €) und Schwein
      //     (3 €) sind nebeneinander zu sehen, das Kind erkennt ohne Lesen,
      //     was fehlte. Erst „Nochmal“ bringt den Platzhalter zurück.
      anzeige = lauf.eisdieleAnzeige();
      expect(
        anzeige.wunschSichtbar,
        isTrue,
        reason: '$wo: In der Nochmal-Phase bleibt der große Wunsch stehen – '
            'das Kind sieht, worauf es gespart hat.',
      );
      expect(
        find.byKey(const Key('eisdiele_wunsch_platzhalter')),
        findsNothing,
        reason: '$wo: Kein Platzhalter – der Wunsch ist weiter zu sehen.',
      );
      expect(
        anzeige.wunschCent,
        stufe.wunschCent,
        reason: '$wo: Der Wunsch kostet weiter ${stufe.wunschCent ~/ 100} € '
            '(als Münzen) – neben dem Schwein mit 3 € ist der Unterschied '
            'ohne Lesen zu sehen.',
      );
      expect(
        anzeige.wunschZiffer,
        isNull,
        reason: '$wo: Ohne Ziffer (Stufe 1) – nur Münzen.',
      );
      expect(
        anzeige.gespartCent,
        300,
        reason: '$wo: Das Schwein zeigt weiter die 3 € – Wunsch '
            '(${stufe.wunschCent ~/ 100} €) und Gespartes (3 €) stehen '
            'nebeneinander.',
      );
      expect(
        lauf.wunschTraegtBild(),
        isTrue,
        reason: '$wo: Der Wunsch ist weiter als Geschenk-Bild zu erkennen – '
            'ohne Lesen.',
      );
      final wunschKarte = tester.getRect(
        find.byKey(const Key('eisdiele_wunsch')),
      );
      final nochmalKnopf = tester.getRect(
        find.byKey(const Key('eisdiele_nochmal')),
      );
      expect(
        wunschKarte.overlaps(nochmalKnopf),
        isFalse,
        reason: '$wo: Die Wunsch-Karte und der „Nochmal“-Knopf überlappen '
            'nicht ($wunschKarte vs. $nochmalKnopf).',
      );
      final bildschirm = Offset.zero & lauf.bildschirm;
      expect(
        bildschirm.contains(wunschKarte.topLeft) &&
            bildschirm.contains(wunschKarte.bottomRight),
        isTrue,
        reason: '$wo: Die Wunsch-Karte liegt vollständig auf dem Bildschirm '
            '($wunschKarte).',
      );
      expect(
        dateiEisdiele(lauf),
        isNull,
        reason: '$wo: Nichts ist in den Spielstand geschrieben worden.',
      );
      expect(
        lauf.hauptdateiLesen()!['sterne'],
        hudSterneDavor,
        reason: '$wo: Keine neuen Sterne in der Datei.',
      );
      await lauf.fotografieren('ap1-0-8-eisdiele-noch-nicht-genug');

      // 4. „Nochmal“: frische Runde – Tag 1, 1 €, kein Wunsch.
      zuvor = lauf.gesprochen.length;
      await lauf.tippen('eisdiele_nochmal');
      lauf.pruefeKosmoSpricht(zuvor, wo: '$wo (Nochmal)');
      anzeige = lauf.eisdieleAnzeige();
      expect(anzeige.laufenderTag, 1, reason: '$wo: Die neue Runde beginnt an Tag 1.');
      expect(anzeige.gespartCent, 100, reason: '$wo: Wieder 1 € im Schwein.');
      expect(
        anzeige.wunschSichtbar,
        isFalse,
        reason: '$wo: Der Wunsch wartet wieder bis Tag ${stufe.wunschAbTag}.',
      );
      expect(
        find.byKey(const Key('eisdiele_wunsch_platzhalter')),
        findsOneWidget,
        reason: '$wo: Sein Platz ist wieder der Platzhalter.',
      );
      expect(
        find.byKey(const Key('eisdiele_nochmal')),
        findsNothing,
        reason: '$wo: „Nochmal“ ist weg – gespielt wird wieder.',
      );
      lauf.pruefeEisdieleOhneLesen(wo: wo);
      pruefeLayout(tester, '$wo (neue Runde)');

      // 5. Alle fünf Tage sparen → 5 € → Belohnung mit 3 Sternen.
      await sparenBis(lauf, vonTag: 1, bisTag: stufe.tage - 1, wo: wo);
      anzeige = lauf.eisdieleAnzeige();
      expect(anzeige.laufenderTag, stufe.tage, reason: '$wo: Tag 5 ist dran.');
      zuvor = lauf.gesprochen.length;
      await lauf.eisdieleEntscheiden('eisdiele_sparen', wo: '$wo, Tag 5');
      pruefeBelohnung(tester, lauf, sterne: 3, zuvorGesprochen: zuvor, wo: wo);
      await weiterZurKachel(lauf, sterne: 3, hudSterneDavor: hudSterneDavor, wo: wo);
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // AK5: Rundenzahl und Preise je Altersstufe – ein Kind von 6, 8 und 10
  // Jahren (die drei Altersstufen der App, jeweils an ihrer Untergrenze)
  // spielt dieselbe Runde: ein Eis kaufen, sonst sparen. In jeder Stufe
  // reicht das Taschengeld aller Tage dann genau für den Wunsch (Tabelle 1:
  // 5·1−1 = 4, 6·1−1 = 5, 8·1−2 = 6). Ab der dritten Stufe stehen die Preise
  // zusätzlich als Ziffer da, und das Eis (2 €) ist am ersten Tag (1 €) nicht
  // bezahlbar.
  const alterJeStufe = [6, 8, 10];
  for (final (i, stufe) in eisdieleWerteJeStufe.indexed) {
    final alter = alterJeStufe[i];
    final eisErreichbarAmErstenTag = stufe.eisCent <= 100;
    testWidgets(
      'AK5: Kind ($alter Jahre) öffnet die Eisdiele: Die Kopfzeile zeigt ${stufe.tage} Tages-Symbole, das Eis kostet ${stufe.eisCent ~/ 100} € und der große Wunsch ${stufe.wunschCent ~/ 100} € – als Münzen${stufe.mitZiffer ? ' mit Ziffer daneben' : ', ohne Ziffer'}; das Kind kauft ein Eis (der Preis wird vom Schwein abgezogen${eisErreichbarAmErstenTag ? '' : ' – am Tag 1 hat es dafür zu wenig, Kosmo sagt es, der Tag bleibt'}) und spart sonst jeden Tag 1 €; nach ${stufe.tage} Tagen reicht das Geld genau für den Wunsch → Belohnung „Wunsch erfüllt!“ mit 2 Sternen, „Weiter“ führt zur Kachel mit Häkchen; in jeder Phase (Intro, Spielen, Belohnung) sind alle Touch-Ziele ≥ 48 dp und nichts überlappt',
      (tester) async {
        final waechter = LayoutWaechter();
        final lauf = await eisdieleOeffnen(tester, waechter, alter);
        final wo = 'Eisdiele, $alter Jahre';
        final eisText = '${stufe.eisCent ~/ 100} €';
        final wunschText = '${stufe.wunschCent ~/ 100} €';

        // 1. Intro: Rundenzahl und Eis-Preis der Stufe, Ziffer je Stufe.
        var anzeige = lauf.eisdieleAnzeige();
        expect(
          anzeige.tage,
          stufe.tage,
          reason: '$wo: Die Kopfzeile zeigt ${stufe.tage} Tages-Symbole '
              '(Rundenzahl der Altersstufe).',
        );
        expect(
          find.byKey(Key('eisdiele_tag_${stufe.tage}')),
          findsOneWidget,
          reason: '$wo: Das ${stufe.tage}. Tages-Symbol steht da.',
        );
        expect(
          find.byKey(Key('eisdiele_tag_${stufe.tage + 1}')),
          findsNothing,
          reason: '$wo: Kein Tages-Symbol zu viel.',
        );
        expect(
          anzeige.eisCent,
          stufe.eisCent,
          reason: '$wo: Das Eis kostet $eisText.',
        );
        expect(
          anzeige.eisZiffer,
          stufe.mitZiffer ? eisText : null,
          reason: '$wo: Die Ziffer neben dem Eis-Preis '
              '${stufe.mitZiffer ? 'steht da ($eisText)' : 'fehlt (Stufe ohne Ziffer)'}.',
        );
        expect(anzeige.gespartCent, 0, reason: '$wo: Das Schwein ist leer.');
        pruefeLayout(tester, '$wo (Intro)');
        final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

        // 2. Tag 1: 1 € Taschengeld.
        await lauf.tippen('eisdiele_los');
        anzeige = lauf.eisdieleAnzeige();
        expect(anzeige.gespartCent, 100, reason: '$wo: Tag 1 – 1 € im Schwein.');
        expect(anzeige.laufenderTag, 1, reason: '$wo: Tag 1 ist dran.');
        pruefeLayout(tester, '$wo (Tag 1)');

        // 3. Eis kaufen: Der Preis wirkt – nach dem Kauf beginnt der nächste
        //    Tag mit seinem Euro, das Schwein zeigt den Unterschied.
        var davor = anzeige;
        var zuvor = lauf.gesprochen.length;
        await lauf.eisdieleEntscheiden('eisdiele_eis_kaufen', wo: '$wo, Tag 1');
        lauf.pruefeKosmoSpricht(zuvor, wo: '$wo, Tag 1 (Eis kaufen)');
        anzeige = lauf.eisdieleAnzeige();
        if (eisErreichbarAmErstenTag) {
          expect(
            anzeige.gespartCent,
            davor.gespartCent - stufe.eisCent + 100,
            reason: '$wo: Der Eis-Preis ($eisText) ist vom Taschengeld des '
                'Tages abgezogen; Tag 2 bringt den neuen Euro.',
          );
          expect(anzeige.laufenderTag, 2, reason: '$wo: Tag 2 ist dran.');
        } else {
          expect(
            anzeige.gespartCent,
            100,
            reason: '$wo: Mit 1 € ist das $eisText-Eis nicht bezahlbar – das '
                'Geld bleibt im Schwein.',
          );
          expect(
            anzeige.laufenderTag,
            1,
            reason: '$wo: Der Tag läuft weiter – das Kind entscheidet noch.',
          );
          // Tag 1 sparen, Tag 2: 2 € → jetzt reicht es für das Eis.
          await lauf.eisdieleEntscheiden('eisdiele_sparen', wo: '$wo, Tag 1 (Sparen)');
          anzeige = lauf.eisdieleAnzeige();
          expect(anzeige.gespartCent, 200, reason: '$wo: Tag 2 – 2 € im Schwein.');
          davor = anzeige;
          zuvor = lauf.gesprochen.length;
          await lauf.eisdieleEntscheiden('eisdiele_eis_kaufen', wo: '$wo, Tag 2');
          lauf.pruefeKosmoSpricht(zuvor, wo: '$wo, Tag 2 (Eis kaufen)');
          anzeige = lauf.eisdieleAnzeige();
          expect(
            anzeige.gespartCent,
            davor.gespartCent - stufe.eisCent + 100,
            reason: '$wo: Der Eis-Preis ($eisText) ist vom Schwein abgezogen; '
                'Tag 3 bringt den neuen Euro.',
          );
          expect(anzeige.laufenderTag, 3, reason: '$wo: Tag 3 ist dran.');
        }

        // 4. Sparen, bis der Wunsch erscheint (Tag ⌈Tage/2⌉): Preis prüfen.
        await sparenBis(
          lauf,
          vonTag: anzeige.laufenderTag,
          bisTag: stufe.wunschAbTag - 1,
          wo: wo,
        );
        anzeige = lauf.eisdieleAnzeige();
        expect(
          anzeige.laufenderTag,
          stufe.wunschAbTag,
          reason: '$wo: Tag ${stufe.wunschAbTag} ist dran.',
        );
        expect(
          anzeige.wunschSichtbar,
          isTrue,
          reason: '$wo: Nach der halben Rundenzahl erscheint der große Wunsch.',
        );
        expect(
          anzeige.wunschCent,
          stufe.wunschCent,
          reason: '$wo: Der Wunsch kostet $wunschText.',
        );
        expect(
          anzeige.wunschZiffer,
          stufe.mitZiffer ? wunschText : null,
          reason: '$wo: Die Ziffer neben dem Wunsch-Preis '
              '${stufe.mitZiffer ? 'steht da ($wunschText)' : 'fehlt (Stufe ohne Ziffer)'}.',
        );
        expect(
          lauf.wunschTraegtBild(),
          isTrue,
          reason: '$wo: Der Wunsch ist ein Geschenk-Bild.',
        );
        expect(
          anzeige.eisZiffer,
          stufe.mitZiffer ? eisText : null,
          reason: '$wo: Auch im Spiel bleibt die Eis-Ziffer '
              '${stufe.mitZiffer ? 'da' : 'weg'}.',
        );
        pruefeLayout(tester, '$wo (Wunsch erschienen)');
        if (stufe.mitZiffer) {
          await lauf.fotografieren('ap1-0-6-eisdiele-stufe3-wunsch-mit-ziffern');
        }

        // 5. Weiter sparen bis zum letzten Tag, dann bewerten: Das Geld
        //    reicht genau für den Wunsch.
        await sparenBis(lauf, vonTag: stufe.wunschAbTag, bisTag: stufe.tage - 1, wo: wo);
        anzeige = lauf.eisdieleAnzeige();
        expect(anzeige.laufenderTag, stufe.tage, reason: '$wo: Letzter Tag.');
        expect(
          anzeige.gespartCent,
          stufe.wunschCent,
          reason: '$wo: Am letzten Tag liegt genau der Wunsch-Preis '
              '($wunschText) im Schwein – das Eis ist abgezogen.',
        );
        zuvor = lauf.gesprochen.length;
        await lauf.eisdieleEntscheiden('eisdiele_sparen', wo: '$wo, letzter Tag');
        pruefeBelohnung(tester, lauf, sterne: 2, zuvorGesprochen: zuvor, wo: wo);
        await weiterZurKachel(lauf, sterne: 2, hudSterneDavor: hudSterneDavor, wo: wo);
        waechter.pruefen();
        expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      },
    );
  }
}
