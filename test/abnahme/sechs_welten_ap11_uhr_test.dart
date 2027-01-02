import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/companion.dart' show KosmoTexte;
import 'package:muenzrakete/ui/widgets/muenz_reihe.dart';

import 'ui_kit.dart' show LayoutWaechter;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap10_kit.dart' show SechsWeltenAp10Schritte, fleissSternOrte;
import 'sechs_welten_ap11_kit.dart';
import 'welten_ap5_kit.dart';

/// Abnahme AP11 (Issue „Sechs neue Welten mit 18 Minispielen“) – Mehr Arbeit,
/// mehr Lohn, einfache Uhr: die Akzeptanzkriterien des Pakets.
///
/// - AK1: „Mehr Arbeit bringt mehr Lohn, kostet aber Zeit; eine einfache Uhr
///   zeigt die vergangene Zeit; der Ablauf ist ohne Lesen spielbar.“
/// - AK2: „Zeitdruck und Lohn richten sich nach der Altersstufe
///   (Tabelle 1).“
/// - AK3: „Die in diesem Paket neuen Bildschirme haben Touch-Ziele ≥ 48 dp
///   und keine Überlappungen.“
///
/// Gespielt wie von einem Kind auf dem Fire HD 10 quer (1280×800 dp) – ein
/// Ablauf auf dem Lenovo Tab M10 Plus (1920×1200 dp) – mit der echten App und
/// der echten Datei-Persistenz in einem echten Temporärverzeichnis als
/// „Gerätespeicher“. Gelesen wird nur, was auf dem Bildschirm steht: die
/// Fleiß-Uhr-Kachel ohne Schloss, Kosmos Sätze über die Sprachausgabe, die
/// Aufgabenkarten mit ihren Bildern, der Lohn auf den Karten und im Topf als
/// Münz-Reihe, der Ring der laufenden Arbeit, der Haken nach der Arbeit, der
/// Kreisbogen der Uhr und (ab Stufe 3) die Sekunden-Ziffer. Die Werte kommen
/// aus Tabelle 1 der Spezifikation ([uhrWerteJeStufe]): 3 / 4 / 5 Aufgaben in
/// 90 / 80 / 70 s, Lohn 3 / 4 / 6 €.
///
/// Tabelle 1 nennt vier Stufen, die App hat drei Altersstufen (6–7, 8–9,
/// 10 Jahre): Geprüft werden die Spalten 1–3 auf diese Stufen – die vierte
/// Spalte hat in der App keine Entsprechung (wie in AP1 bis AP10).
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium. Namen „ap11-0-1-…“ bis „ap11-0-8-…“ – das
/// „0“ stellt sie in der Sichtprüfung vor Bilder früherer Issues desselben
/// Paket-Kürzels („ap11-…“), damit die neuen Fleiß-Uhr-Screens sichtbar sind.
void main() {
  autoUpdateGoldenFiles = true;

  /// Öffnet die App mit erster Welt, Wunschmond, Brauchwas und
  /// Schnäppchen-Stern geschafft (der Fleißstern ist freigeschaltet) – ein
  /// Kind von [alter] Jahren vor dem Spiel, auf dem Tablet [physisch] bei
  /// [dpr] (Standard Fire HD 10 quer).
  Future<Ap5Lauf> appMitFleissstern(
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
        fertig: const [
          WeltId.welt1,
          WeltId.wunschmond,
          WeltId.brauchwas,
          WeltId.schnaepchenStern,
        ],
        alter: alter,
      ),
    );
    await lauf.bestandskindOeffnen(alter);
    return lauf;
  }

  /// Öffnet die App, betritt den Fleißstern und öffnet die Fleiß-Uhr – ein
  /// Kind von [alter] Jahren vor dem Intro.
  Future<Ap5Lauf> uhrFuerKind(
    WidgetTester tester,
    LayoutWaechter waechter,
    int alter, {
    Size physisch = Ap5Lauf.fireHd10Quer,
    double dpr = 1.5,
  }) async {
    final lauf = await appMitFleissstern(
      tester,
      waechter,
      alter,
      physisch: physisch,
      dpr: dpr,
    );
    await lauf.fleissSternBetreten(wo: 'Fleiß-Uhr öffnen ($alter Jahre)');
    await lauf.uhrOeffnen(wo: 'Fleiß-Uhr öffnen ($alter Jahre)');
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

  // -------------------------------------------------------------------------
  // AK1/AK3: Der ganze Ablauf – mit 7 Jahren (Tabelle 1, Stufe 1) die
  //          Fleiß-Uhr spielen: Kachel offen, Kosmo erklärt, nach „Los!“
  //          drei Aufgaben: jede Arbeit bringt ihren Lohn in den Topf und
  //          kostet Zeit (die Uhr läuft weiter, der Bogen wächst); Belohnung,
  //          „Nochmal“, „Weiter“ zum Fleißstern, Neustart; ohne Lesen;
  //          Touch-Ziele und Layout in jeder Phase.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK1/AK3: Kind (7 Jahre) mit geschafftem Schnäppchen-Stern öffnet die App auf dem Fire HD 10: Auf dem Fleißstern (Kosmo stellt ihn vor) sind alle drei Orte offen (kein Schloss, nicht abgedunkelt – Jobs, Fleiß-Uhr und seit AP12 der Limonadenstand; ein Tipp auf den Limonadenstand öffnet sein Spiel, ohne es zu spielen kehrt das Kind zurück; sein Spiel prüft die Abnahme AP12); ein Tipp auf die Fleiß-Uhr-Kachel öffnet das Spiel: Kosmo erklärt per Sprachausgabe („Mehr Arbeit bringt mehr Lohn! …“), drei Aufgabenkarten mit drei verschiedenen Bildern und je einer 1-€-Münze (noch nicht wählbar), der Topf leer, die Uhr als leerer Kreisbogen auf 90 s, „Los!“; nach „Los!“ ruft Kosmo, die Karten sind wählbar, nach einer Sekunde ist der Bogen um 1/90 gewachsen; die erste Karte: ein Tipp lässt den Ring der Arbeit erscheinen (die Karte hell, die anderen gedämpft und gesperrt), nach zwei Sekunden steht der Haken und 1 € liegt im Topf, Kosmo nennt den Lohn und die weiterlaufende Uhr – die Uhr ist während der Arbeit mindestens 2 s weitergelaufen; zweite und dritte Karte → 2 € → 3 € (Tabelle 1: 3 Aufgaben, Lohn 3 €), drei Haken im Fortschritt; Belohnung „Alle Aufgaben geschafft!“ mit Sternen, die Uhr steht still; „Nochmal“ legt eine neue Runde an (leerer Topf, Uhr auf null, „Los!“); die zweite Runde → Belohnung; „Weiter“ führt zum Fleißstern: Die Fleiß-Uhr-Kachel trägt Häkchen und Sterne, das HUD zählt sie, der Fortschritt steht in der Datei und überlebt einen Neustart (Limonadenstand offen ohne Haken, Zinsinsel gesperrt); keine Tastatur, jeder Knopf trägt ein Bild, der Lohn sind Münzen, die Zeit ein Bogen, nirgends ein Rechenausdruck; in jeder Phase sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; komplett offline',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = uhrWerteJeStufe[0];
      final lauf = await appMitFleissstern(tester, waechter, stufe.alter);
      const wo = 'Fleiß-Uhr, 7 Jahre';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

      // 1. Übersicht: Der Fleißstern ist frei, die Zinsinsel und der
      //    Herzstern gesperrt.
      expect(
        lauf.schlossAn(5),
        findsNothing,
        reason: '$wo: Der Fleißstern trägt kein Schloss – freigeschaltet.',
      );

      // 2. Betreten: Kosmo stellt den Fleißstern vor.
      final satz = await lauf.fleissSternBetreten(wo: wo);
      expect(
        satz,
        KosmoTexte.weltIntroFleissStern,
        reason: '$wo: Kosmo sagt die Vorstellung des Fleißsterns.',
      );
      expect(
        lauf.sprache.hatGesprochen(satz),
        isTrue,
        reason: '$wo: Die Vorstellung ist an die Sprachausgabe gegangen.',
      );

      // 3. Die drei Kacheln: paarweise verschiedene Bilder, jedes ein
      //    Touch-Ziel ≥ 48 dp, vollständig auf dem Bildschirm; alle drei
      //    offen (die Fleiß-Uhr seit AP11, der Limonadenstand seit AP12) –
      //    kein Schloss, nichts abgedunkelt.
      await lauf.bilderAufloesen();
      final bildschirm = Offset.zero & lauf.bildschirm;
      final bilderJeOrt = <String, Set<String>>{};
      for (final ort in fleissSternOrte) {
        final kachel = lauf.ortKachel(ort);
        final rect = tester.getRect(kachel);
        expect(
          rect.width >= 48 && rect.height >= 48,
          isTrue,
          reason: '$wo: Die Kachel „$ort“ ist ein Touch-Ziel ≥ 48 dp ($rect).',
        );
        expect(
          bildschirm.contains(rect.topLeft) && bildschirm.contains(rect.bottomRight),
          isTrue,
          reason: '$wo: Die Kachel „$ort“ liegt vollständig auf dem Bildschirm.',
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
        const istGesperrt = false;
        expect(
          gesperrt(lauf, ort),
          istGesperrt,
          reason: '$wo: „$ort“ trägt ${istGesperrt ? 'das Schloss – noch zu' : 'kein Schloss – offen'}.',
        );
        expect(
          abdunklung(lauf, ort) < 1.0,
          istGesperrt,
          reason:
              '$wo: „$ort“ ist ${istGesperrt ? 'abgedunkelt wie gesperrt' : 'nicht abgedunkelt – offen'}: '
              'Ohne Lesen erkennbar, was spielbar ist.',
        );
      }
      for (final a in fleissSternOrte) {
        for (final b in fleissSternOrte) {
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
      lauf.pruefeUhrLayout('$wo (Fleißstern)');
      await lauf.fotografieren('ap11-0-1-fleissstern-uhr-offen');

      // 4. Der Limonadenstand ist seit AP12 offen: Kein Schloss an der
      //    Kachel, ein Tipp öffnet sein Spiel (nur öffnen, nicht spielen –
      //    das Spiel prüft die Abnahme AP12), der Zurück-Pfeil führt zurück
      //    auf den Fleißstern; kein Haken an der Kachel.
      expect(
        gesperrt(lauf, 'limonadenstand'),
        isFalse,
        reason: '$wo: Der Limonadenstand trägt kein Schloss – seit AP12 ein spielbarer Ort.',
      );
      await tester.tap(lauf.ortKachel('limonadenstand'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('ort_screen_limonadenstand')),
        findsOneWidget,
        reason: '$wo: Ein Tipp auf die Limonadenstand-Kachel öffnet den Limonadenstand.',
      );
      await lauf.tippen('spiel_zurueck_button');
      expect(
        find.byKey(const Key('ort_screen_limonadenstand')),
        findsNothing,
        reason: '$wo: Der Zurück-Pfeil verlässt den Limonadenstand.',
      );
      expect(
        find.text('Fleißstern'),
        findsOneWidget,
        reason: '$wo: Das Kind steht wieder auf dem Fleißstern.',
      );
      expect(
        lauf.hakenDerKachel('limonadenstand'),
        isFalse,
        reason: '$wo: Nur geöffnet, nicht gespielt – die Kachel trägt keinen Haken.',
      );
      lauf.pruefeUhrLayout('$wo (nach dem Öffnen des Limonadenstands)');

      // 5. Die Fleiß-Uhr öffnen; Zurück-Pfeil, erneut öffnen.
      await lauf.uhrOeffnen(wo: wo);
      await lauf.tippen('spiel_zurueck_button');
      expect(
        find.text('Fleißstern'),
        findsOneWidget,
        reason: '$wo: Nach dem Spiel steht das Kind weiter auf dem Fleißstern.',
      );
      expect(spielScreens(), findsNothing, reason: '$wo: Kein Spiel ist mehr offen.');
      await lauf.uhrOeffnen(wo: '$wo (erneut öffnen)');

      // 6. Intro: Kosmo erklärt, drei Karten mit Bild und Lohn, Uhr leer, „Los!“.
      final intro = lauf.pruefeIntro(stufe, wo: wo);
      expect(
        intro,
        KosmoTexte.uhrAnleitung,
        reason: '$wo: Kosmo erklärt die Fleiß-Uhr.',
      );
      lauf.pruefeUhrOhneLesen(stufe: stufe, wo: '$wo (Intro)');
      lauf.pruefeUhrLayout('$wo (Intro)');
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap11-0-2-uhr-intro');

      // Im Intro lässt sich noch keine Karte antippen.
      final zuvorIntro = lauf.gesprochen.length;
      await tester.tap(find.byKey(const Key('uhr_karte_0')), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(lauf.karteRing(0), isFalse, reason: '$wo: Vor „Los!“ startet keine Arbeit – kein Ring.');
      expect(lauf.uhrLohnCent(), 0, reason: '$wo: Vor „Los!“ bleibt der Topf leer.');
      expect(
        lauf.gesprochen.length,
        zuvorIntro,
        reason: '$wo: Kosmo sagt vor „Los!“ nichts Neues.',
      );
      expect(lauf.uhrVergangen(), 0, reason: '$wo: Vor „Los!“ läuft die Uhr nicht.');

      // 7. „Los!“: Kosmo ruft, die Karten sind wählbar; nach einer Sekunde
      //    ist der Bogen bei 1/90 – die Uhr zeigt die vergangene Zeit.
      final satzLos = await lauf.uhrLosTippen(wo: wo);
      expect(satzLos, KosmoTexte.uhrLos, reason: '$wo: Kosmo ruft zur ersten Aufgabe.');
      lauf.pruefeUhrLayout('$wo (nach Los)');
      lauf.pruefeBogen(stufe, wo: '$wo (Los)');
      final vergangenNachLos = lauf.uhrVergangen();
      await lauf.zeitVergehenLassen(1);
      lauf.pruefeBogen(stufe, wo: '$wo (nach 1 s)');
      expect(
        lauf.uhrVergangen(),
        vergangenNachLos + 1,
        reason: '$wo: Nach einer Sekunde zeigt die Uhr genau eine Sekunde mehr vergangen – die Zeit läuft.',
      );
      lauf.pruefeUhrLayout('$wo (laufende Uhr)');

      // 8. Erste Aufgabe: Ring, andere warten; Haken und 1 €; die Arbeit
      //    hat Zeit gekostet. (Das Foto entsteht während der laufenden Arbeit,
      //    ohne auf ihr Ende zu warten.)
      final gestartet = await lauf.aufgabeStarten(stufe, 0, wo: '$wo, Aufgabe 1');
      lauf.pruefeUhrOhneLesen(stufe: stufe, wo: '$wo (Arbeit)');
      lauf.pruefeUhrLayout('$wo (Arbeit an Aufgabe 1)');
      await lauf.fotografierenLaufend('ap11-0-3-uhr-arbeit-ring');
      expect(lauf.karteRing(0), isTrue, reason: '$wo: Nach dem Foto läuft die Arbeit noch – der Ring steht.');
      await lauf.aufgabeAbschliessen(
        stufe,
        0,
        gestartet: gestartet,
        lohnDanach: 100,
        letzter: false,
        wo: '$wo, Aufgabe 1',
      );
      expect(
        lauf.zuletztGesprochen(),
        KosmoTexte.uhrAufgabeFertig(100),
        reason: '$wo: Kosmo nennt den Lohn nach der ersten Aufgabe.',
      );
      expect(lauf.fortschrittHaken(), 1, reason: '$wo: Ein Haken im Fortschritt.');
      lauf.pruefeUhrLayout('$wo (nach Aufgabe 1)');
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap11-0-4-uhr-aufgabe-fertig');

      // 9. Zweite und dritte Aufgabe → 3 €; Belohnung.
      final gestartet2 = await lauf.aufgabeStarten(stufe, 1, wo: '$wo, Aufgabe 2');
      await lauf.aufgabeAbschliessen(
        stufe,
        1,
        gestartet: gestartet2,
        lohnDanach: 200,
        letzter: false,
        wo: '$wo, Aufgabe 2',
      );
      expect(lauf.fortschrittHaken(), 2, reason: '$wo: Zwei Haken im Fortschritt.');
      lauf.pruefeUhrLayout('$wo (nach Aufgabe 2)');
      final gestartet3 = await lauf.aufgabeStarten(stufe, 2, wo: '$wo, Aufgabe 3');
      await lauf.aufgabeAbschliessen(
        stufe,
        2,
        gestartet: gestartet3,
        lohnDanach: 300,
        letzter: true,
        wo: '$wo, Aufgabe 3',
      );
      expect(
        lauf.zuletztGesprochen(),
        KosmoTexte.uhrFertig,
        reason: '$wo: Kosmo jubelt über alle Aufgaben.',
      );
      expect(lauf.fortschrittHaken(), 3, reason: '$wo: Drei Haken im Fortschritt – alle Aufgaben erledigt.');
      expect(
        lauf.uhrLohnStuecke(),
        hasLength(3),
        reason: '$wo: Drei erledigte Aufgaben, drei 1-€-Stücke im Topf – mehr Arbeit, mehr Lohn (Tabelle 1: 3 €).',
      );
      final sterne = lauf.belohnungsSterne();
      lauf.pruefeUhrBelohnung(sterne, wo: wo);
      lauf.pruefeUhrLohn(stufe, 300, wo: '$wo (Belohnung)');
      lauf.pruefeUhrOhneLesen(stufe: stufe, wo: '$wo (Belohnung)');
      lauf.pruefeUhrLayout('$wo (Belohnung)', bereich: find.byKey(const Key('belohnung')));
      // Nach dem Erfolg steht die Uhr still.
      final standFertig = lauf.uhrVergangen();
      await lauf.zeitVergehenLassen(5);
      expect(
        lauf.uhrVergangen(),
        standFertig,
        reason: '$wo: Nach dem Erfolg steht die Uhr – die Runde ist zu Ende.',
      );
      await lauf.warteAufDatei(
        (d) => lauf.dateiUhr()?['geschafft'] == true && lauf.dateiUhr()?['sterne'] == sterne,
        'Der geschaffte Fortschritt der Fleiß-Uhr (erste Runde)',
      );
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap11-0-5-uhr-belohnung');

      // 10. „Nochmal“ in der Belohnung: eine neue Runde – leerer Topf, Uhr
      //     auf null, „Los!“; die zweite Runde → Belohnung.
      const wo2 = '$wo (zweite Runde)';
      await lauf.uhrBelohnungNochmal(wo: wo2);
      lauf.pruefeUhrOhneLesen(stufe: stufe, wo: '$wo2 (Intro)');
      lauf.pruefeUhrLayout('$wo2 (Intro)');
      await lauf.uhrLosTippen(wo: wo2);
      await lauf.aufgabenDurchspielen(stufe, erste: 0, lohnDanach: 300, wo: wo2);
      final sterne2 = lauf.belohnungsSterne();
      lauf.pruefeUhrBelohnung(sterne2, wo: wo2);
      lauf.pruefeUhrLayout('$wo2 (Belohnung)', bereich: find.byKey(const Key('belohnung')));

      // 11. „Weiter“ → Fleißstern: Häkchen und Sterne, HUD, Datei; der
      //     Limonadenstand offen (seit AP12, hier nicht gespielt – kein Haken),
      //     die Zinsinsel gesperrt.
      final bestes = sterne > sterne2 ? sterne : sterne2;
      await lauf.weiterZurKachel(
        stufe,
        sterne: bestes,
        hudSterneDavor: hudSterneDavor,
        weitereSterne: sterne,
        wo: wo2,
      );
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap11-0-8-uhr-fleissstern-haken');

      // 12. Neustart: Der Fortschritt bleibt, die Kachel trägt Haken und
      //     Sterne weiter, Kosmo stellt den Fleißstern wieder vor. Vorher
      //     wartet das Testkind, bis die App beide Erfolge gesichert hat.
      await lauf.warteAufDatei(
        (d) => d['sterne'] == hudSterneDavor + sterne + sterne2,
        'Die Sterne beider Erfolge in der Datei auf dem Gerät',
      );
      await lauf.appOeffnen();
      expect(
        lauf.schlossAn(5),
        findsNothing,
        reason: 'Nach dem Neustart: Der Fleißstern ist frei.',
      );
      expect(
        lauf.schlossAn(6),
        findsOneWidget,
        reason: 'Nach dem Neustart: Die Zinsinsel bleibt gesperrt.',
      );
      expect(
        lauf.hudSterne(),
        hudSterneDavor + sterne + sterne2,
        reason: 'Nach dem Neustart: Das HUD zählt die Sterne beider Erfolge.',
      );
      expect(
        lauf.dateiUhr(),
        {'geschafft': true, 'sterne': bestes},
        reason: 'Nach dem Neustart: Der Fortschritt steht weiter in der Datei.',
      );
      await lauf.planetAntippen(5);
      expect(
        lauf.blasenText(),
        KosmoTexte.weltIntroFleissStern,
        reason: 'Nach dem Neustart: Kosmo stellt den Fleißstern wieder vor.',
      );
      expect(
        lauf.hakenDerKachel('fleissUhr'),
        isTrue,
        reason: 'Nach dem Neustart: Die Fleiß-Uhr-Kachel trägt ihr Häkchen weiter.',
      );
      expect(
        lauf.sterneDerKachel('fleissUhr'),
        bestes,
        reason: 'Nach dem Neustart: Die Fleiß-Uhr-Kachel zeigt weiter $bestes Sterne.',
      );
      expect(gesperrt(lauf, 'fleissUhr'), isFalse, reason: 'Nach dem Neustart: Die Fleiß-Uhr ist weiter offen.');
      expect(gesperrt(lauf, 'limonadenstand'), isFalse, reason: 'Nach dem Neustart: Der Limonadenstand ist weiter offen (seit AP12 spielbar, hier nicht gespielt).');
      expect(
        lauf.hakenDerKachel('limonadenstand'),
        isFalse,
        reason: 'Nach dem Neustart: Der Limonadenstand ist in diesem Ablauf nicht gespielt – kein Haken.',
      );
      lauf.pruefeUhrLayout('Nach dem Neustart (Fleißstern)');
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // -------------------------------------------------------------------------
  // AK2/AK3: Werte je Altersstufe – ein Kind von 7, 9 und 10 Jahren (die
  // drei Altersstufen der App) spielt dieselbe Runde: Zeitlimit nach
  // Tabelle 1 (90 / 80 / 70 s – an der Uhr: nach der halben Zeit ist der
  // Bogen halb voll), Aufgaben (3 / 4 / 5 – als Karten), Lohn (3 / 4 / 6 € –
  // je Karte als Münzen, bis 9 Jahre in 1-€-Stücken ohne Ziffer, mit 10
  // Jahren die letzte Karte 2 € und Ziffern; die Sekunden als Ziffer); in
  // jeder Phase sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt.
  // -------------------------------------------------------------------------

  for (final stufe in uhrWerteJeStufe) {
    final fotoStufe = stufe.alter == 10 ? 'ap11-0-7-uhr-stufe-10-ziffern' : null;
    final lohnGesamt = stufe.lohnCentJeAufgabe.fold(0, (s, c) => s + c);
    testWidgets(
      'AK2/AK3: Kind (${stufe.alter} Jahre) auf dem Fire HD 10 öffnet die Fleiß-Uhr: ${stufe.aufgaben} Aufgabenkarten mit je ${stufe.lohnCentJeAufgabe.map(MuenzReihe.kurz).join(' / ')} Lohn als ${stufe.einEuroStuecke ? 'zählbare 1-€-Stücke ohne Ziffer' : 'Münzen mit Ziffer daneben'}, zusammen ${MuenzReihe.kurz(lohnGesamt)} (Tabelle 1: ${stufe.aufgaben} Aufgaben, Lohn ${MuenzReihe.kurz(lohnGesamt)}); die Uhr misst ${stufe.zeitLimitSekunden} s (Tabelle 1) – nach 1 s ist der Bogen um 1/${stufe.zeitLimitSekunden} gewachsen, nach ${stufe.zeitLimitSekunden ~/ 2} s ist er halb voll${stufe.mitZiffer ? ', die Sekunden-Ziffer zählt die vergangene Zeit' : ', ohne Ziffer'}; nach „Los!“ jede Karte erledigen (Ring 2 s, Haken, Münze im Topf, Kosmo nennt den Lohn) → ${MuenzReihe.kurz(lohnGesamt)} und ${stufe.aufgaben} Haken; Belohnung „Alle Aufgaben geschafft!“ mit Sternen; „Weiter“ → die Fleiß-Uhr-Kachel trägt Häkchen und Sterne, das HUD zählt sie, die Datei hält den Ort; in jeder Phase (Intro, laufende Uhr, jede Arbeit, Belohnung, Fleißstern danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; keine Tastatur, jeder Knopf trägt ein Bild, kein Rechenausdruck; komplett offline',
      (tester) async {
        final waechter = LayoutWaechter();
        final lauf = await uhrFuerKind(tester, waechter, stufe.alter);
        final wo = 'Fleiß-Uhr, ${stufe.alter} Jahre';
        final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

        // 1. Intro mit den Werten der Stufe.
        lauf.pruefeIntro(stufe, wo: wo);
        lauf.pruefeUhrOhneLesen(stufe: stufe, wo: '$wo (Intro)');
        lauf.pruefeUhrLayout('$wo (Intro)');
        if (fotoStufe != null) {
          await lauf.bilderAufloesen();
          await lauf.fotografieren(fotoStufe);
        }

        // 2. „Los!“: Die Uhr läuft – nach 1 s Bogen 1/Limit, nach der halben
        //    Zeit halb voll (Zeitdruck nach Alter: dieselbe halbe Stunde
        //    sieht bei 70 s anders aus als bei 90 s).
        await lauf.uhrLosTippen(wo: wo);
        lauf.pruefeBogen(stufe, wo: '$wo (nach Los)');
        final vergangenNachLos = lauf.uhrVergangen();
        await lauf.zeitVergehenLassen(1);
        expect(
          lauf.uhrVergangen(),
          vergangenNachLos + 1,
          reason: '$wo: Nach einer Sekunde zeigt die Uhr genau eine Sekunde mehr vergangen.',
        );
        lauf.pruefeBogen(stufe, wo: '$wo (nach 1 s)');
        lauf.pruefeUhrLayout('$wo (laufende Uhr)');
        final halbeZeit = stufe.zeitLimitSekunden ~/ 2;
        while (lauf.uhrVergangen() < halbeZeit) {
          await tester.pump(const Duration(seconds: 1));
        }
        await tester.pumpAndSettle();
        lauf.pruefeBogen(stufe, wo: '$wo (halbe Zeit)');
        expect(
          lauf.uhrVergangen(),
          inInclusiveRange(halbeZeit, halbeZeit + 1),
          reason:
              '$wo: Nach etwa ${stufe.zeitLimitSekunden ~/ 2} s (die halbe Zeit von '
              '${stufe.zeitLimitSekunden} s, Tabelle 1) steht der Bogen bei rund der Hälfte – '
              'die Uhr misst das Zeitlimit der Stufe (gelesen: ${lauf.uhrVergangen()} s, Bogen ${lauf.uhrBogen()}).',
        );
        expect(
          lauf.uhrBogen(),
          closeTo(0.5, 1.0 / stufe.zeitLimitSekunden + 0.01),
          reason: '$wo: Nach der halben Zeit ist der Kreisbogen zur Hälfte gefüllt.',
        );

        // 3. Alle Aufgaben der Reihe nach: jede bringt ihren Lohn.
        var lohn = 0;
        for (var i = 0; i < stufe.aufgaben; i++) {
          lohn += stufe.lohnCentJeAufgabe[i];
          await lauf.aufgabeErledigen(
            stufe,
            i,
            lohnDanach: lohn,
            letzter: i == stufe.aufgaben - 1,
            wo: '$wo, Aufgabe ${i + 1}',
          );
          if (i < stufe.aufgaben - 1) lauf.pruefeUhrLayout('$wo (nach Aufgabe ${i + 1})');
        }
        expect(
          lauf.uhrLohnCent(),
          lohnGesamt,
          reason:
              '$wo: Alle ${stufe.aufgaben} Aufgaben erledigt – ${MuenzReihe.kurz(lohnGesamt)} im Topf '
              '(Tabelle 1, ${stufe.alter} Jahre).',
        );
        lauf.pruefeUhrLohn(stufe, lohnGesamt, wo: '$wo (Topf am Ende)');
        expect(lauf.fortschrittHaken(), stufe.aufgaben, reason: '$wo: ${stufe.aufgaben} Haken im Fortschritt.');
        final sterne = lauf.belohnungsSterne();
        lauf.pruefeUhrBelohnung(sterne, wo: wo);
        lauf.pruefeUhrOhneLesen(stufe: stufe, wo: '$wo (Belohnung)');
        lauf.pruefeUhrLayout('$wo (Belohnung)', bereich: find.byKey(const Key('belohnung')));
        await lauf.warteAufDatei(
          (d) => lauf.dateiUhr()?['geschafft'] == true && lauf.dateiUhr()?['sterne'] == sterne,
          'Der geschaffte Fortschritt der Fleiß-Uhr (${stufe.alter} Jahre)',
        );

        // 4. „Weiter“ → Kachel mit Häkchen und Sternen.
        await lauf.weiterZurKachel(stufe, sterne: sterne, hudSterneDavor: hudSterneDavor, wo: wo);
        waechter.pruefen();
        expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      },
    );
  }

  // -------------------------------------------------------------------------
  // AK1/AK3: Zeitdruck mit seiner Folge – die Uhr läuft voll. Ein Kind von
  //          9 Jahren (80 s, Tabelle 1) erledigt eine Aufgabe (1 €), dann
  //          trödelt es: Die Uhr läuft voll, während es an einer anderen
  //          Karte arbeitet – Kosmo sagt ohne Vorwurf, dass die Zeit um ist,
  //          „Nochmal“ trägt ein Symbol, die unterbrochene Arbeit zählt nicht,
  //          der Lohn bleibt; „Nochmal“ → neue Runde; in jeder Phase sind
  //          alle Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK1/AK3: Kind (9 Jahre) auf dem Fire HD 10 in der Fleiß-Uhr (vier Aufgaben, 80 s): nach „Los!“ die dritte Karte erledigt → 1 € im Topf, ein Haken; dann trödelt das Kind bis auf die letzte Sekunde und tippt die erste Karte an – der Ring läuft, die Uhr läuft voll: Kosmo sagt „Die Zeit ist um! …“ ohne Vorwurf (gesprochen wie in der Blase), der „Nochmal“-Knopf steht mit Symbol, der Ring ist weg, die unterbrochene Arbeit zählt nicht (kein Haken, kein Lohn), das 1 € bleibt im Topf, der Bogen ist geschlossen (80 von 80 s), keine Karte lässt sich antippen, keine Belohnung; „Nochmal“ → „Los!“, leerer Topf, Uhr auf null, alle vier Karten ohne Haken, Kosmo sagt den Neustart; die neue Runde → vier Aufgaben → 4 €, Belohnung „Alle Aufgaben geschafft!“; „Weiter“ → die Fleiß-Uhr-Kachel trägt Häkchen und Sterne, das HUD zählt sie, die Datei hält den Ort; in jeder Phase sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; keine Tastatur, jeder Knopf trägt ein Bild, kein Rechenausdruck; komplett offline',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = uhrWerteJeStufe[1];
      final lauf = await uhrFuerKind(tester, waechter, stufe.alter);
      const wo = 'Fleiß-Uhr, 9 Jahre, Uhr läuft voll';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

      // 1. Intro, „Los!“, die dritte Karte → 1 €.
      lauf.pruefeIntro(stufe, wo: wo);
      lauf.pruefeUhrLayout('$wo (Intro)');
      await lauf.uhrLosTippen(wo: wo);
      lauf.pruefeUhrLayout('$wo (nach Los)');
      await lauf.aufgabeErledigen(stufe, 2, lohnDanach: 100, letzter: false, wo: '$wo, Karte 3');
      lauf.pruefeUhrLohn(stufe, 100, wo: '$wo (nach Karte 3)');
      lauf.pruefeUhrLayout('$wo (nach Karte 3)');

      // 2. Trödeln bis zur letzten Sekunde, dann eine Arbeit, die die volle
      //    Uhr unterbricht.
      await lauf.uhrVollLaufenLassen(stufe, 0, wo: wo);
      lauf.pruefeUhrOhneLesen(stufe: stufe, wo: '$wo (Zeit um)');
      lauf.pruefeUhrLohn(stufe, 100, wo: '$wo (Zeit um)');
      lauf.pruefeUhrLayout('$wo (Zeit um)');
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap11-0-6-uhr-zeit-abgelaufen-nochmal');

      // 3. „Nochmal“ → neue Runde.
      await lauf.uhrNochmalTippen(wo: wo);
      lauf.pruefeUhrOhneLesen(stufe: stufe, wo: '$wo (Neustart)');
      lauf.pruefeUhrLayout('$wo (Neustart)');

      // 4. Die neue Runde: vier Aufgaben → 4 €, Belohnung.
      const wo2 = '$wo (neue Runde)';
      await lauf.uhrLosTippen(wo: wo2);
      await lauf.aufgabenDurchspielen(stufe, erste: 0, lohnDanach: 400, wo: wo2);
      expect(
        lauf.uhrLohnStuecke(),
        hasLength(4),
        reason: '$wo2: Vier erledigte Aufgaben, vier 1-€-Stücke im Topf (Tabelle 1: 4 €).',
      );
      final sterne = lauf.belohnungsSterne();
      lauf.pruefeUhrBelohnung(sterne, wo: wo2);
      lauf.pruefeUhrLayout('$wo2 (Belohnung)', bereich: find.byKey(const Key('belohnung')));

      // 5. „Weiter“ → Kachel mit Häkchen und Sternen.
      await lauf.weiterZurKachel(stufe, sterne: sterne, hudSterneDavor: hudSterneDavor, wo: wo2);
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // -------------------------------------------------------------------------
  // AK3: Auf dem Lenovo Tab M10 Plus (1920×1200 dp) derselbe Ablauf – in
  //      jeder Phase sind alle Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK3: Kind (7 Jahre) auf dem Lenovo Tab M10 Plus (1920×1200 dp) in der Fleiß-Uhr: Intro mit drei Aufgabenkarten, leerer Uhr und „Los!“; nach „Los!“ die drei Karten der Reihe nach (Ring, Haken, 1 € je Karte → 3 €) → Belohnung „Alle Aufgaben geschafft!“; „Weiter“ → Fleißstern mit Häkchen und Sternen; in jeder Phase (Intro, laufende Uhr, jede Arbeit, Belohnung, Fleißstern danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; Kosmos Sätze passen vollständig in die Blase; keine Tastatur, jeder Knopf trägt ein Bild, kein Rechenausdruck; komplett offline',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = uhrWerteJeStufe[0];
      final lauf = await uhrFuerKind(
        tester,
        waechter,
        stufe.alter,
        physisch: Ap5Lauf.tabletGrossQuer,
        dpr: 1,
      );
      final wo = 'Fleiß-Uhr, 7 Jahre, Lenovo';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;
      expect(
        lauf.bildschirm,
        Ap5Lauf.tabletGrossQuer,
        reason: '$wo: Der Ablauf läuft auf 1920×1200 dp.',
      );

      lauf.pruefeIntro(stufe, wo: wo);
      lauf.pruefeUhrOhneLesen(stufe: stufe, wo: '$wo (Intro)');
      lauf.pruefeUhrLayout('$wo (Intro)');
      await lauf.uhrLosTippen(wo: wo);
      lauf.pruefeUhrLayout('$wo (nach Los)');
      lauf.pruefeBogen(stufe, wo: '$wo (nach Los)');
      await lauf.zeitVergehenLassen(3);
      lauf.pruefeBogen(stufe, wo: '$wo (nach 3 s)');
      lauf.pruefeUhrLayout('$wo (laufende Uhr)');
      for (var i = 0; i < stufe.aufgaben; i++) {
        final gestartet = await lauf.aufgabeStarten(stufe, i, wo: '$wo, Aufgabe ${i + 1}');
        lauf.pruefeUhrLayout('$wo (Arbeit an Aufgabe ${i + 1})');
        await lauf.aufgabeAbschliessen(
          stufe,
          i,
          gestartet: gestartet,
          lohnDanach: 100 * (i + 1),
          letzter: i == stufe.aufgaben - 1,
          wo: '$wo, Aufgabe ${i + 1}',
        );
        if (i < stufe.aufgaben - 1) lauf.pruefeUhrLayout('$wo (nach Aufgabe ${i + 1})');
      }
      final sterne = lauf.belohnungsSterne();
      lauf.pruefeUhrBelohnung(sterne, wo: wo);
      lauf.pruefeUhrOhneLesen(stufe: stufe, wo: '$wo (Belohnung)');
      lauf.pruefeUhrLayout('$wo (Belohnung)', bereich: find.byKey(const Key('belohnung')));
      await lauf.weiterZurKachel(stufe, sterne: sterne, hudSterneDavor: hudSterneDavor, wo: wo);
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );
}
