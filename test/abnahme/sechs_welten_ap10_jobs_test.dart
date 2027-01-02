import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/companion.dart' show KosmoTexte;
import 'package:muenzrakete/ui/widgets/muenz_reihe.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import 'ui_kit.dart' show LayoutWaechter;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap6_kit.dart' show SechsWeltenAp6Schritte, sterneFuerFehler;
import 'sechs_welten_ap10_kit.dart';
import 'welten_ap5_kit.dart';

/// Abnahme AP10 (Issue „Sechs neue Welten mit 18 Minispielen“) – Fleißstern
/// betreten und Jobs spielen: die Akzeptanzkriterien des Pakets.
///
/// - AK1: „Der Fleißstern ist nach Freischaltung betretbar und zeigt drei
///   Orte ohne Lesen erkennbar.“
/// - AK2: „Kosmo stellt den Fleißstern per Sprachausgabe vor.“
/// - AK3: „Blumen gießen, Roboter putzen und Pakete sortieren sind
///   Geschicklichkeitsspiele ohne Lesen und bringen Lohn.“
/// - AK4: „Tempo und Lohn richten sich nach der Altersstufe (Tabelle 1).“
/// - AK5: „Die in diesem Paket neuen Bildschirme haben Touch-Ziele ≥ 48 dp
///   und keine Überlappungen.“
///
/// Gespielt wie von einem Kind auf dem Fire HD 10 quer (1280×800 dp) – ein
/// Ablauf auf dem Lenovo Tab M10 Plus (1920×1200 dp) – mit der echten App und
/// der echten Datei-Persistenz in einem echten Temporärverzeichnis als
/// „Gerätespeicher“. Gelesen wird nur, was auf dem Bildschirm steht: die drei
/// Orts-Kacheln mit ihren Bildern, Schloss und Abdunkelung an den noch
/// geschlossenen; die Job-Kacheln mit Bildern, der Lohntopf als Münz-Reihe,
/// die Uhr im Kopf als Zahl, die Blumen und Flecken als Bilder und ihre
/// Sichtbarkeit in der Szene (Knospe gedämpft, Blüte hell; weggeputzter Fleck
/// verschwunden, offener Fleck voll da), der Farbpunkt
/// am Paket und an den Kisten als Farbe (das Kind vergleicht Farben), das
/// Wackeln der falschen Kiste, Kosmos Sätze über die Sprachausgabe. Die Werte
/// kommen aus Tabelle 1 der Spezifikation ([jobsWerteJeStufe]).
///
/// Tabelle 1 nennt vier Stufen, die App hat drei Altersstufen (6–7, 8–9,
/// 10 Jahre): Geprüft werden die Spalten 1–3 auf diese Stufen – die vierte
/// Spalte hat in der App keine Entsprechung (wie in AP1 bis AP9).
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium. Namen „ap10-0-1-…“ bis „ap10-0-8-…“ – das
/// „0“ stellt sie in der Sichtprüfung vor Bilder früherer Issues desselben
/// Paket-Kürzels („ap10-…“), damit die neuen Fleißstern-Screens sichtbar sind.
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

  /// Öffnet die App, betritt den Fleißstern und öffnet „Jobs“ – ein Kind von
  /// [alter] Jahren vor dem Intro.
  Future<Ap5Lauf> jobsFuerKind(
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
    await lauf.fleissSternBetreten(wo: 'Jobs öffnen ($alter Jahre)');
    await lauf.jobsOeffnen(wo: 'Jobs öffnen ($alter Jahre)');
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

  /// Das Intro von „Jobs“ mit den Werten der Stufe: Kosmo sagt die Regel per
  /// Sprachausgabe (gesprochen wie in der Blase – von den Jobs und dem Lohn;
  /// kindgerecht), drei Job-Kacheln mit drei verschiedenen Bildern (noch nicht
  /// wählbar), drei leere Sterne im Fortschritt, der Topf leer mit Platzhalter,
  /// so viele Einheiten-Sternchen im Topf wie die Stufe Einheiten verlangt,
  /// keine Uhr, „Los!“ mit Symbol, kein „Nochmal“, keine Belohnung. Liefert
  /// Kosmos Satz.
  String pruefeIntro(Ap5Lauf lauf, JobsStufeWerte stufe, {required String wo}) {
    expect(
      lauf.sichtbar('ort_screen_jobs'),
      isTrue,
      reason: '$wo: „Jobs“ steht auf dem Bildschirm.',
    );
    expect(lauf.knopfLabel('jobs_los'), 'Los!', reason: '$wo: „Los!“ steht da.');
    expect(
      lauf.symboleAuf('jobs_los'),
      {'pfeilRechtsAktion'},
      reason: '$wo: „Los!“ trägt den Pfeil – ohne Lesen als Start-Knopf erkennbar.',
    );
    expect(lauf.sichtbar('jobs_nochmal'), isFalse, reason: '$wo: Kein „Nochmal“.');
    expect(lauf.sichtbar('belohnung'), isFalse, reason: '$wo: Keine Belohnung.');
    expect(lauf.uhrDa(), isFalse, reason: '$wo: Vor „Los!“ läuft keine Uhr.');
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
      contains('job'),
      reason: '$wo: Kosmo sagt, dass das Kind einen Job wählt („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      contains('lohn'),
      reason: '$wo: Kosmo sagt, dass Arbeit Lohn bringt („$satz“).',
    );
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Erklärung ist kindgerecht.',
    );
    lauf.pruefeBlaseVollstaendig(wo);
    final bilder = {for (final job in jobsNamen) job: lauf.kachelBild(job)};
    for (final job in jobsNamen) {
      expect(
        lauf.sichtbar('jobs_kachel_fläche_$job'),
        isTrue,
        reason: '$wo: Die Kachel „$job“ steht da.',
      );
      expect(
        lauf.kachelWaehlbar(job),
        isFalse,
        reason: '$wo: Im Intro lässt sich die Kachel „$job“ nicht antippen.',
      );
      expect(
        bilder[job],
        isNotEmpty,
        reason: '$wo: Die Kachel „$job“ trägt ein Bild – ohne Lesen erkennbar.',
      );
      expect(
        lauf.kachelHaken(job),
        isFalse,
        reason: '$wo: Die Kachel „$job“ trägt noch keinen Haken.',
      );
      expect(lauf.jobSymbol(jobsNamen.indexOf(job)), Symbol.sternLeer,
          reason: '$wo: Der Stern des Jobs „$job“ ist leer.');
    }
    for (final a in jobsNamen) {
      for (final b in jobsNamen) {
        if (a == b) continue;
        expect(
          bilder[a]!.intersection(bilder[b]!),
          isEmpty,
          reason:
              '$wo: „$a“ und „$b“ zeigen verschiedene Bilder – die drei Jobs '
              'sind ohne Lesen unterscheidbar (gelesen: $bilder).',
        );
      }
    }
    expect(lauf.jobsFortschrittVoll(), 0, reason: '$wo: Noch ist kein Job erledigt.');
    lauf.pruefeLohn(stufe, 0, wo: wo);
    expect(
      lauf.einheitenSternchen(),
      stufe.einheiten,
      reason:
          '$wo: Der Topf zählt ${stufe.einheiten} Einheiten – Tabelle 1, '
          '${stufe.alter} Jahre.',
    );
    return satz;
  }

  /// Prüft den Zustand der beiden anderen Orte des Fleißsterns nach dem
  /// Jobs-Spiel: Die Fleiß-Uhr ist seit AP11 und der Limonadenstand seit AP12
  /// spielbare Orte – beide offen (kein Schloss), aber in diesem Test nicht
  /// gespielt (kein Haken); kein Ort des Fleißsterns ist mehr gesperrt.
  void pruefeAndereOrte(Ap5Lauf lauf, {required String wo}) {
    expect(
      gesperrt(lauf, 'limonadenstand'),
      isFalse,
      reason: '$wo: „Limonadenstand“ trägt kein Schloss – seit AP12 ein spielbarer Ort.',
    );
    expect(
      lauf.hakenDerKachel('limonadenstand'),
      isFalse,
      reason: '$wo: „Limonadenstand“ ist in diesem Ablauf nicht gespielt – kein Haken.',
    );
    expect(
      gesperrt(lauf, 'fleissUhr'),
      isFalse,
      reason: '$wo: „Fleiß-Uhr“ trägt kein Schloss – seit AP11 ein spielbarer Ort.',
    );
    expect(
      lauf.hakenDerKachel('fleissUhr'),
      isFalse,
      reason: '$wo: „Fleiß-Uhr“ ist in diesem Ablauf nicht gespielt – kein Haken.',
    );
  }

  /// Schließt die Belohnung mit „Weiter“ und prüft, dass das Kind auf dem
  /// Fleißstern steht, die Jobs-Kachel Häkchen und [sterne] Sterne trägt, das
  /// HUD die Sterne zählt und der Fortschritt in der Datei auf dem Gerät
  /// steht; Limonadenstand und Fleiß-Uhr sind offen (seit AP11/AP12 spielbar,
  /// hier nicht gespielt – kein Haken), die Zinsinsel gesperrt. [weitereSterne]:
  /// Sterne früherer Erfolge derselben Sitzung.
  Future<void> weiterZurKachel(
    Ap5Lauf lauf, {
    required int sterne,
    required int hudSterneDavor,
    required String wo,
    int weitereSterne = 0,
  }) async {
    await lauf.tippen('belohnung_weiter_button');
    expect(
      find.byKey(const Key('ort_screen_jobs')),
      findsNothing,
      reason: '$wo: „Weiter“ verlässt „Jobs“.',
    );
    expect(
      find.text('Fleißstern'),
      findsOneWidget,
      reason: '$wo: „Weiter“ führt zurück auf den Fleißstern.',
    );
    await lauf.levelFeierWegWennDa();
    expect(
      lauf.hakenDerKachel('jobs'),
      isTrue,
      reason: '$wo: Die Kachel „Jobs“ trägt das Häkchen (Ort geschafft).',
    );
    expect(
      lauf.sterneDerKachel('jobs'),
      sterne,
      reason: '$wo: Die Jobs-Kachel zeigt $sterne Sterne.',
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
          lauf.dateiJobs()?['geschafft'] == true &&
          lauf.dateiJobs()?['sterne'] == sterne,
      'Der geschaffte Fortschritt von Jobs',
    );
    expect(
      lauf.dateiJobs(),
      {'geschafft': true, 'sterne': sterne},
      reason:
          '$wo: Die Datei auf dem Gerät hält den Ort mit $sterne Sternen fest.',
    );
    pruefeAndereOrte(lauf, wo: wo);
    expect(
      lauf.schlossAn(6),
      findsOneWidget,
      reason:
          '$wo: Die Zinsinsel bleibt gesperrt – der Fleißstern ist noch nicht '
          'abgeschlossen.',
    );
    lauf.pruefeJobsLayout('$wo (Fleißstern nach dem Spiel)');
  }

  // -------------------------------------------------------------------------
  // AK1/AK2/AK3/AK5: Der ganze Ablauf – den Fleißstern betreten, Kosmo
  //          stellt ihn vor, drei Orte; die drei Jobs spielen, mit
  //          Fehlversuch, Nochmal, Neustart; ohne Lesen; Touch-Ziele und
  //          Layout in jeder Phase.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK1/AK2/AK3/AK5: Kind (7 Jahre) mit geschafftem Schnäppchen-Stern öffnet die App auf dem Fire HD 10: Der Fleißstern trägt kein Schloss (die Zinsinsel dahinter bleibt gesperrt); das Kind tippt ihn an – Kosmo stellt ihn per Sprachausgabe vor (ein Satz, gesprochen wie in der Blase, beginnt mit „Willkommen“, nennt den Fleißstern, kindgerecht), unter der Planeten-Reihe steht „Fleißstern“; drei Orts-Kacheln (Jobs, Fleiß-Uhr, Limonadenstand) mit paarweise verschiedenen Bildern, jede vollständig sichtbar, treffbar, ≥ 48 dp, nichts überlappt; „Jobs“ ist offen (kein Schloss, nicht abgedunkelt), ebenso die Fleiß-Uhr (seit AP11) und der Limonadenstand (seit AP12) – kein Ort des Fleißsterns gesperrt; ein Tipp auf den Limonadenstand öffnet sein Spiel (ohne es zu spielen, kehrt das Kind mit dem Zurück-Pfeil zurück; die Spiele prüfen die Abnahmen AP11 und AP12); ein Tipp auf die Sprechblase liest die Vorstellung erneut vor; „Jobs“ öffnet sich auf einen Tipp, der Zurück-Pfeil führt zurück; im Intro sagt Kosmo die Regel („… jede Arbeit bringt Lohn!“), drei Job-Kacheln mit drei verschiedenen Bildern (noch nicht wählbar), drei leere Sterne, der Topf leer, „Los!“; nach „Los!“ ruft Kosmo zur Wahl; Blumen gießen: die Uhr im Kopf zeigt 60 und tickt, drei gedämpfte Knospen, jede angetippte Blume blüht hell auf (die Knospen daneben bleiben gedämpft) und bringt 1 € in den Topf (zählbare 1-€-Stücke ohne Ziffer), Kosmo schweigt bei der Arbeit und meldet danach den Lohn (3 Euro), der Stern wird voll; Roboter putzen: drei voll sichtbare Flecken, jeder Tipp putzt einen Fleck weg (aus der Szene verschwunden, die offenen stehen voll sichtbar da) und bringt 1 € → 6 Euro; Pakete sortieren: das Paket mit Farbpunkt, zwei Kisten mit verschiedenen Farbpunkten – die falsche Kiste wackelt, Kosmo erklärt ohne Vorwurf, das Paket bleibt, der Lohn auch; die richtige Kiste nimmt das Paket, drei Pakete → 9 Euro, Kosmo jubelt; Belohnung „Alle Jobs geschafft!“ mit 2 Sternen (ein Fehlversuch) und der Gießkanne; „Nochmal“ legt ein neues Spiel auf (leerer Topf, alle Sterne leer, Kosmo ruft zur Wahl), die zweite Runde ohne Fehler → 3 Sterne; „Weiter“ führt zum Fleißstern: Die Jobs-Kachel trägt Häkchen und 3 Sterne, das HUD zählt 5 Sterne, der Fortschritt steht in der Datei und überlebt einen Neustart (Limonadenstand und Fleiß-Uhr offen ohne Haken, die Zinsinsel gesperrt), Kosmo stellt den Fleißstern nach dem Neustart wieder vor; keine Tastatur, jeder Knopf trägt ein Bild, der Lohn sind Münzen, nirgends ein Rechenausdruck; in jeder Phase sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; komplett offline',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = jobsWerteJeStufe[0];
      final lauf = await appMitFleissstern(tester, waechter, stufe.alter);
      const wo = 'Fleißstern, 7 Jahre';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

      // 1. Übersicht: Der Fleißstern ist frei, die Zinsinsel und der
      //    Herzstern gesperrt.
      expect(
        lauf.schlossAn(5),
        findsNothing,
        reason: '$wo: Der Fleißstern trägt kein Schloss – freigeschaltet.',
      );
      expect(
        find.byKey(const Key('planet_gesperrt_fleissStern')),
        findsNothing,
        reason: '$wo: Der Fleißstern ist nicht als gesperrt markiert.',
      );

      // 2. Betreten: Kosmo stellt den Fleißstern vor.
      final satz = await lauf.fleissSternBetreten(wo: wo);
      expect(
        satz,
        KosmoTexte.weltIntroFleissStern,
        reason: '$wo: Kosmo sagt die Vorstellung des Fleißsterns.',
      );
      expect(
        satz.startsWith('Willkommen'),
        isTrue,
        reason: '$wo: Kosmo begrüßt zur neuen Welt (Satz: „$satz“).',
      );
      expect(
        satz.toLowerCase(),
        contains('fleißstern'),
        reason: '$wo: Kosmo nennt den Fleißstern beim Namen („$satz“).',
      );
      expect(
        hinweisIstSauber(satz),
        isTrue,
        reason: '$wo: Kosmos Vorstellung ist kindgerecht, kein Sperr-Hinweis.',
      );
      expect(
        lauf.sprache.hatGesprochen(satz),
        isTrue,
        reason: '$wo: Die Vorstellung ist an die Sprachausgabe gegangen.',
      );
      lauf.pruefeBlaseVollstaendig(wo);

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
      lauf.pruefeJobsLayout('$wo (Fleißstern)');
      await lauf.fotografieren('ap10-0-1-fleissstern-jobs-offen');

      // 4. Ein Tipp auf die Blase lässt Kosmo die Vorstellung noch einmal sagen.
      final zuvorBlase = lauf.gesprochen.length;
      await lauf.tippen('companion_vorlesen');
      expect(
        lauf.gesprochen.length,
        zuvorBlase + 1,
        reason: '$wo: Der Tipp auf die Blase lässt Kosmo noch einmal sprechen.',
      );
      expect(
        lauf.zuletztGesprochen(),
        KosmoTexte.weltIntroFleissStern,
        reason: '$wo: Kosmo wiederholt die Vorstellung des Fleißsterns.',
      );
      expect(
        lauf.blasenText(),
        lauf.zuletztGesprochen(),
        reason: '$wo: In der Blase steht derselbe Satz.',
      );

      // 5. Der Limonadenstand ist seit AP12 offen: Kein Schloss an der
      //    Kachel, ein Tipp öffnet sein Spiel (nur öffnen, nicht spielen –
      //    das Spiel prüft die Abnahme AP12), der Zurück-Pfeil führt zurück
      //    auf den Fleißstern. (Die Fleiß-Uhr ist seit AP11 offen – ihr Spiel
      //    prüft die Abnahme AP11.)
      const ort = 'limonadenstand';
      expect(
        gesperrt(lauf, ort),
        isFalse,
        reason: '$wo: „$ort“ trägt kein Schloss – seit AP12 ein spielbarer Ort.',
      );
      expect(
        lauf.ortKachel(ort).hitTestable(),
        findsOneWidget,
        reason: '$wo: Die Kachel „$ort“ ist treffbar.',
      );
      await tester.tap(lauf.ortKachel(ort));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('ort_screen_limonadenstand')),
        findsOneWidget,
        reason: '$wo: Ein Tipp auf die Kachel „$ort“ öffnet den Limonadenstand.',
      );
      expect(
        find.byKey(const Key('ort_screen_jobs')),
        findsNothing,
        reason: '$wo: Nur ein Spiel ist offen.',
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
        lauf.hakenDerKachel(ort),
        isFalse,
        reason: '$wo: Nur geöffnet, nicht gespielt – die Kachel trägt keinen Haken.',
      );
      lauf.pruefeJobsLayout('$wo (nach dem Öffnen des Limonadenstands)');

      // 6. „Jobs“ öffnen, Zurück-Pfeil, erneut öffnen.
      await lauf.jobsOeffnen(wo: wo);
      await lauf.tippen('spiel_zurueck_button');
      expect(
        find.text('Fleißstern'),
        findsOneWidget,
        reason: '$wo: Nach dem Spiel steht das Kind weiter auf dem Fleißstern.',
      );
      expect(
        spielScreens(),
        findsNothing,
        reason: '$wo: Kein Spiel ist mehr offen.',
      );
      await lauf.jobsOeffnen(wo: '$wo (erneut öffnen)');

      // 7. Intro: Kosmo erklärt, drei Kacheln, „Los!“.
      pruefeIntro(lauf, stufe, wo: wo);
      lauf.pruefeJobsOhneLesen(stufe: stufe, wo: '$wo (Intro)');
      lauf.pruefeJobsLayout('$wo (Intro)');
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap10-0-2-jobs-intro');

      // Im Intro lässt sich noch kein Job antippen (der Tipp geht ins Leere).
      final zuvorIntro = lauf.gesprochen.length;
      await tester.tap(
        find.byKey(const Key('jobs_kachel_fläche_blumen')),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(
        lauf.uhrDa(),
        isFalse,
        reason: '$wo: Vor „Los!“ startet kein Job – keine Uhr.',
      );
      expect(
        lauf.szeneDa('blumen'),
        isFalse,
        reason: '$wo: Vor „Los!“ startet kein Job – keine Szene.',
      );
      expect(
        lauf.gesprochen.length,
        zuvorIntro,
        reason: '$wo: Kosmo sagt vor „Los!“ nichts Neues.',
      );
      expect(lauf.knopfLabel('jobs_los'), 'Los!', reason: '$wo: „Los!“ steht weiter da.');

      // 8. „Los!“: Kosmo ruft zur Wahl, die Kacheln sind wählbar.
      await lauf.losTippen(wo: wo);
      lauf.pruefeJobsOhneLesen(stufe: stufe, wo: '$wo (Wahl)');
      lauf.pruefeJobsLayout('$wo (Wahl)');

      // 9. Blumen gießen: Uhr 60 s, tickt; drei Knospen; jeder Tipp 1 €.
      final satzBlumen = await lauf.jobWaehlen(stufe, 'blumen', wo: wo);
      expect(
        satzBlumen,
        KosmoTexte.jobsBlumenAnleitung,
        reason: '$wo: Kosmo erklärt das Blumen gießen.',
      );
      lauf.pruefeJobSzene(stufe, 'blumen', wo: wo);
      lauf.pruefeLohn(stufe, 0, wo: '$wo (Blumen)');
      await lauf.pruefeUhrTickt(wo: '$wo (Blumen)');
      lauf.pruefeJobsLayout('$wo (Blumen)');
      await lauf.einheitTippen(stufe, 0, lohnDanach: 100, jobFertig: false, wo: '$wo, Blume 1');
      lauf.pruefeJobSzene(stufe, 'blumen', wo: '$wo (nach Blume 1)');
      lauf.pruefeJobsLayout('$wo (Blumen, eine erledigt)');
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap10-0-3-jobs-blumen-giessen');
      for (var i = 1; i < stufe.einheiten; i++) {
        await lauf.einheitTippen(
          stufe,
          i,
          lohnDanach: 100 * (i + 1),
          jobFertig: i == stufe.einheiten - 1,
          wo: '$wo, Blume ${i + 1}',
        );
      }
      await lauf.pruefeJobGeschafft(0, lohnCent: 300, letzter: false, wo: '$wo (Blumen)');
      expect(
        lauf.zuletztGesprochen(),
        KosmoTexte.jobsJobGeschafft(300),
        reason: '$wo: Kosmo meldet den Lohn nach dem ersten Job.',
      );
      lauf.pruefeLohn(stufe, 300, wo: '$wo (nach Blumen)');
      lauf.pruefeJobsLayout('$wo (Wahl nach Blumen)');

      // 10. Roboter putzen: drei Flecken; jeder Tipp 1 €.
      await lauf.jobWaehlen(stufe, 'roboter', wo: wo);
      lauf.pruefeJobSzene(stufe, 'roboter', wo: wo);
      lauf.pruefeJobsLayout('$wo (Roboter)');
      await lauf.einheitTippen(stufe, 0, lohnDanach: 400, jobFertig: false, wo: '$wo, Fleck 1');
      lauf.pruefeJobsLayout('$wo (Roboter, ein Fleck weg)');
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap10-0-4-jobs-roboter-putzen');
      for (var i = 1; i < stufe.einheiten; i++) {
        await lauf.einheitTippen(
          stufe,
          i,
          lohnDanach: 300 + 100 * (i + 1),
          jobFertig: i == stufe.einheiten - 1,
          wo: '$wo, Fleck ${i + 1}',
        );
      }
      await lauf.pruefeJobGeschafft(1, lohnCent: 600, letzter: false, wo: '$wo (Roboter)');
      lauf.pruefeLohn(stufe, 600, wo: '$wo (nach Roboter)');

      // 11. Pakete sortieren: Fehlversuch, dann die richtige Kiste.
      await lauf.jobWaehlen(stufe, 'pakete', wo: wo);
      expect(
        lauf.kisten(),
        2,
        reason: '$wo: Mit 7 Jahren wählt das Kind zwischen zwei Kisten.',
      );
      lauf.pruefeJobSzene(stufe, 'pakete', wo: wo);
      lauf.pruefeJobsLayout('$wo (Pakete)');
      await lauf.falscheKisteTippen(wo: '$wo, Paket 1');
      expect(
        lauf.zuletztGesprochen(),
        KosmoTexte.jobsPaketFalsch,
        reason: '$wo: Kosmo erklärt den Farbpunkt nach dem Fehlversuch.',
      );
      lauf.pruefeJobsLayout('$wo (Fehlversuch)');
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap10-0-5-jobs-pakete-falsche-kiste');
      await lauf.paketeDurchspielen(stufe, lohnDanach: 900, wo: '$wo (Pakete)');
      await lauf.pruefeJobGeschafft(2, lohnCent: 900, letzter: true, wo: '$wo (Pakete)');
      lauf.pruefeLohn(stufe, 900, wo: '$wo (nach Paketen)');

      // 12. Belohnung: 2 Sterne (ein Fehlversuch), Kosmo jubelt, Datei.
      lauf.pruefeBelohnung(sterneFuerFehler(1), wo: wo);
      expect(
        lauf.zuletztGesprochen(),
        KosmoTexte.jobsFertig,
        reason: '$wo: Kosmo jubelt über die drei Jobs.',
      );
      await lauf.warteAufDatei(
        (d) =>
            lauf.dateiJobs()?['geschafft'] == true &&
            lauf.dateiJobs()?['sterne'] == sterneFuerFehler(1),
        'Der geschaffte Fortschritt von Jobs (erste Runde)',
      );
      expect(
        lauf.hauptdateiLesen()!['sterne'],
        hudSterneDavor + sterneFuerFehler(1),
        reason: '$wo: Die Datei zählt die Sterne des ersten Erfolgs.',
      );
      lauf.pruefeJobsOhneLesen(stufe: stufe, wo: '$wo (Belohnung)');
      lauf.pruefeJobsLayout('$wo (Belohnung)', bereich: find.byKey(const Key('belohnung')));
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap10-0-6-jobs-belohnung');

      // 13. „Nochmal“: ein neues Spiel – leerer Topf, alle Sterne leer.
      const wo2 = '$wo (zweite Runde)';
      await lauf.belohnungNochmal(stufe, wo: wo2);
      lauf.pruefeJobsOhneLesen(stufe: stufe, wo: '$wo2 (Wahl)');
      lauf.pruefeJobsLayout('$wo2 (Wahl)');
      await lauf.jobWaehlen(stufe, 'blumen', wo: wo2);
      await lauf.einheitenDurchspielen(stufe, lohnDanach: 300, wo: '$wo2 (Blumen)');
      await lauf.pruefeJobGeschafft(0, lohnCent: 300, letzter: false, wo: wo2);
      await lauf.jobWaehlen(stufe, 'roboter', wo: wo2);
      await lauf.einheitenDurchspielen(stufe, lohnDanach: 600, wo: '$wo2 (Roboter)');
      await lauf.pruefeJobGeschafft(1, lohnCent: 600, letzter: false, wo: wo2);
      await lauf.jobWaehlen(stufe, 'pakete', wo: wo2);
      lauf.pruefeJobSzene(stufe, 'pakete', wo: wo2);
      await lauf.paketeDurchspielen(stufe, lohnDanach: 900, wo: '$wo2 (Pakete)');
      lauf.pruefeBelohnung(sterneFuerFehler(0), wo: wo2);
      await lauf.warteAufDatei(
        (d) =>
            lauf.dateiJobs()?['geschafft'] == true &&
            lauf.dateiJobs()?['sterne'] == 3,
        'Der geschaffte Fortschritt von Jobs (zweite Runde, 3 Sterne)',
      );
      lauf.pruefeJobsLayout('$wo2 (Belohnung)', bereich: find.byKey(const Key('belohnung')));

      // 14. „Weiter“ → Fleißstern: Häkchen und 3 Sterne, HUD, Datei; der
      //     Limonadenstand und Fleiß-Uhr offen ohne Haken, die Zinsinsel gesperrt.
      await weiterZurKachel(
        lauf,
        sterne: 3,
        hudSterneDavor: hudSterneDavor,
        weitereSterne: sterneFuerFehler(1),
        wo: wo2,
      );

      // 15. Neustart: Der Fortschritt bleibt, Kosmo stellt den Fleißstern
      //     wieder vor.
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
        hudSterneDavor + 5,
        reason: 'Nach dem Neustart: Das HUD zählt die Sterne beider Erfolge.',
      );
      expect(
        lauf.dateiJobs(),
        {'geschafft': true, 'sterne': 3},
        reason: 'Nach dem Neustart: Der Fortschritt steht weiter in der Datei.',
      );
      final zuvorNeustart = lauf.gesprochen.length;
      await lauf.planetAntippen(5);
      expect(
        lauf.gesprochen.length,
        zuvorNeustart + 1,
        reason: 'Nach dem Neustart: Kosmo antwortet auf das Antippen mit einem Satz.',
      );
      expect(
        lauf.blasenText(),
        KosmoTexte.weltIntroFleissStern,
        reason: 'Nach dem Neustart: Kosmo stellt den Fleißstern wieder vor.',
      );
      expect(
        lauf.zuletztGesprochen(),
        lauf.blasenText(),
        reason: 'Nach dem Neustart: Kosmo sagt per Sprachausgabe, was in der Blase steht.',
      );
      expect(
        lauf.hakenDerKachel('jobs'),
        isTrue,
        reason: 'Nach dem Neustart: Die Jobs-Kachel trägt ihr Häkchen weiter.',
      );
      expect(
        lauf.sterneDerKachel('jobs'),
        3,
        reason: 'Nach dem Neustart: Die Jobs-Kachel zeigt weiter 3 Sterne.',
      );
      pruefeAndereOrte(lauf, wo: 'Nach dem Neustart');
      lauf.pruefeJobsLayout('Nach dem Neustart (Fleißstern)');
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // -------------------------------------------------------------------------
  // AK4/AK5: Werte je Altersstufe – ein Kind von 7, 9 und 10 Jahren (die
  // drei Altersstufen der App) spielt dieselben drei Jobs: Zeitlimit nach
  // Tabelle 1 (60 / 50 / 45 s – auf der Uhr im Kopf), Einheiten (3 / 4 / 5),
  // Lohn je Einheit (1 / 1 / 2 € – im Topf als Münzen, bis 9 Jahre in
  // 1-€-Stücken ohne Ziffer, mit 10 Jahren mit Ziffer); mit 9 Jahren läuft
  // die Uhr einmal ab (Kosmo bietet „Nochmal“ an, der Lohn bleibt); in jeder
  // Phase sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt.
  // -------------------------------------------------------------------------

  for (final stufe in jobsWerteJeStufe) {
    final fotoStufe = stufe.alter == 10 ? 'ap10-0-8-jobs-stufe-10-ziffern' : null;
    final lohnBlumen = stufe.einheiten * stufe.lohnCentJeEinheit;
    final lohnRoboter = 2 * lohnBlumen;
    final lohnPakete = lohnRoboter + lohnBlumen;
    testWidgets(
      'AK4/AK5: Kind (${stufe.alter} Jahre) auf dem Fire HD 10 öffnet „Jobs“: ${stufe.einheiten} Einheiten im Topf, drei leere Sterne; nach „Los!“ Blumen gießen – die Uhr zeigt ${stufe.zeitLimitSekunden} s (Tabelle 1: ${stufe.zeitLimitSekunden} s, ${stufe.einheiten} Einheiten, ${MuenzReihe.kurz(stufe.lohnCentJeEinheit)} je Einheit) und tickt, ${stufe.einheiten} Knospen, jeder Tipp bringt ${MuenzReihe.kurz(stufe.lohnCentJeEinheit)} – der Lohn als ${stufe.einEuroStuecke ? 'zählbare 1-€-Stücke ohne Ziffer' : 'Münzen mit Ziffer daneben'} → ${MuenzReihe.kurz(lohnBlumen)}; Roboter putzen mit ${stufe.einheiten} Flecken → ${MuenzReihe.kurz(lohnRoboter)}; Pakete sortieren mit ${stufe.einheiten} Paketen → ${MuenzReihe.kurz(lohnPakete)} und 3 Sternen; „Weiter“ → die Jobs-Kachel trägt Häkchen und Sterne, das HUD zählt sie, die Datei hält den Ort; in jeder Phase (Intro, Wahl, jeder Job, Belohnung, Fleißstern danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; keine Tastatur, jeder Knopf trägt ein Bild, kein Rechenausdruck; komplett offline',
      (tester) async {
        final waechter = LayoutWaechter();
        final lauf = await jobsFuerKind(tester, waechter, stufe.alter);
        final wo = 'Jobs, ${stufe.alter} Jahre';
        final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;
        const sterne = 3;

        // 1. Intro mit den Werten der Stufe.
        pruefeIntro(lauf, stufe, wo: wo);
        lauf.pruefeJobsOhneLesen(stufe: stufe, wo: '$wo (Intro)');
        lauf.pruefeJobsLayout('$wo (Intro)');
        await lauf.losTippen(wo: wo);
        lauf.pruefeJobsLayout('$wo (Wahl)');

        // 2. Blumen gießen: Zeitlimit auf der Uhr, Einheiten, Lohn je Tipp.
        await lauf.jobWaehlen(stufe, 'blumen', wo: wo);
        lauf.pruefeJobSzene(stufe, 'blumen', wo: wo);
        lauf.pruefeJobsLayout('$wo (Blumen)');
        await lauf.einheitenDurchspielen(
          stufe,
          lohnDanach: stufe.einheiten * stufe.lohnCentJeEinheit,
          wo: '$wo (Blumen)',
        );
        await lauf.pruefeJobGeschafft(
          0,
          lohnCent: stufe.einheiten * stufe.lohnCentJeEinheit,
          letzter: false,
          wo: '$wo (Blumen)',
        );
        lauf.pruefeLohn(stufe, stufe.einheiten * stufe.lohnCentJeEinheit, wo: '$wo (nach Blumen)');
        lauf.pruefeJobsLayout('$wo (Wahl nach Blumen)');

        // 3. Roboter putzen.
        await lauf.jobWaehlen(stufe, 'roboter', wo: wo);
        lauf.pruefeJobSzene(stufe, 'roboter', wo: wo);
        lauf.pruefeJobsLayout('$wo (Roboter)');
        await lauf.einheitenDurchspielen(stufe, lohnDanach: lohnRoboter, wo: '$wo (Roboter)');
        await lauf.pruefeJobGeschafft(1, lohnCent: lohnRoboter, letzter: false, wo: '$wo (Roboter)');
        lauf.pruefeLohn(stufe, lohnRoboter, wo: '$wo (nach Roboter)');

        // 4. Pakete sortieren: Kisten mit Farbpunkten.
        await lauf.jobWaehlen(stufe, 'pakete', wo: wo);
        lauf.pruefeJobSzene(stufe, 'pakete', wo: wo);
        lauf.pruefeJobsLayout('$wo (Pakete)');
        if (fotoStufe != null) {
          await lauf.bilderAufloesen();
          await lauf.fotografieren(fotoStufe);
        }
        await lauf.paketeDurchspielen(stufe, lohnDanach: lohnPakete, wo: '$wo (Pakete)');
        await lauf.pruefeJobGeschafft(2, lohnCent: lohnPakete, letzter: true, wo: '$wo (Pakete)');
        lauf.pruefeLohn(stufe, lohnPakete, wo: '$wo (nach Paketen)');
        lauf.pruefeBelohnung(sterne, wo: wo);
        lauf.pruefeJobsOhneLesen(stufe: stufe, wo: '$wo (Belohnung)');
        lauf.pruefeJobsLayout('$wo (Belohnung)', bereich: find.byKey(const Key('belohnung')));

        // 5. „Weiter“ → Kachel mit Häkchen und Sternen.
        await weiterZurKachel(lauf, sterne: sterne, hudSterneDavor: hudSterneDavor, wo: wo);
        waechter.pruefen();
        expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      },
    );
  }

  // -------------------------------------------------------------------------
  // AK3/AK4/AK5: Zeitdruck nach Alter mit seiner Folge – die Uhr läuft ab.
  //          Ein Kind von 9 Jahren (50 s je Job, Tabelle 1) putzt im
  //          Roboter-Job einen Fleck und trödelt: Kosmo sagt ohne Vorwurf, dass
  //          die Zeit um ist, „Nochmal“ trägt ein Symbol, der Lohn bleibt, der
  //          Job steht wieder zur Wahl; das Kind spielt die Runde zu Ende –
  //          13 € als dreizehn 1-€-Stücke im Topf, bei jedem Schritt vollständig
  //          im Topf und zählbar; ein Fehler (die Uhr) → 2 Sterne. In jeder
  //          Phase sind alle Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK3/AK4/AK5: Kind (9 Jahre) auf dem Fire HD 10 in „Jobs“: nach „Los!“ Blumen gießen (vier Knospen, Uhr 50) → 4 €; Roboter putzen: ein Fleck → 5 €, dann trödelt das Kind – die Uhr läuft ab: Kosmo sagt „Die Zeit ist um! …“ ohne Vorwurf (gesprochen wie in der Blase), der „Nochmal“-Knopf steht mit Symbol, die Uhr ist weg, die Szene bleibt stehen (der geputzte Fleck weiter weg, die drei offenen Flecken voll sichtbar – ohne Lesen zu sehen, wie weit das Kind kam), kein Fleck lässt sich antippen, der Lohn bleibt 5 €, keine Belohnung; „Nochmal“ → die Job-Wahl (Blumen mit Haken, nicht mehr wählbar; Roboter und Pakete wählbar), der Lohn bleibt, keine Uhr, Kosmo ruft zur Wahl; der Roboter-Job neu (Uhr 50, vier Flecke → 9 €, Kosmo nennt den Lohn), Pakete sortieren (vier Pakete → 13 €) → Belohnung „Alle Jobs geschafft!“ mit 2 Sternen (ein Fehler: die Uhr); die 13 1-€-Stücke liegen bei jedem Schritt vollständig im Topf und bleiben zählbar, der Fortschritts-Balken bleibt am rechten Rand; „Weiter“ → die Jobs-Kachel trägt Häkchen und 2 Sterne, das HUD zählt sie, die Datei hält den Ort; in jeder Phase sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; keine Tastatur, jeder Knopf trägt ein Bild, kein Rechenausdruck; komplett offline',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = jobsWerteJeStufe[1];
      final lauf = await jobsFuerKind(tester, waechter, stufe.alter);
      final wo = 'Jobs, 9 Jahre, Uhr läuft ab';
      const stueckMindestens = 24.0;
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

      // 1. Intro, „Los!“, Blumen gießen → 4 €.
      pruefeIntro(lauf, stufe, wo: wo);
      lauf.pruefeJobsLayout('$wo (Intro)');
      await lauf.losTippen(wo: wo);
      lauf.pruefeJobsLayout('$wo (Wahl)');
      await lauf.jobWaehlen(stufe, 'blumen', wo: wo);
      await lauf.einheitenDurchspielen(stufe, lohnDanach: 400, wo: '$wo (Blumen)');
      await lauf.pruefeJobGeschafft(0, lohnCent: 400, letzter: false, wo: '$wo (Blumen)');
      lauf.pruefeJobsLayout('$wo (Wahl nach Blumen)');

      // 2. Roboter putzen: ein Fleck → 5 €, dann trödelt das Kind.
      await lauf.jobWaehlen(stufe, 'roboter', wo: wo);
      lauf.pruefeJobSzene(stufe, 'roboter', wo: wo);
      await lauf.einheitTippen(stufe, 0, lohnDanach: 500, jobFertig: false, wo: '$wo, Fleck 1');
      lauf.pruefeLohnImTopf(mindestens: stueckMindestens, wo: '$wo (5 € im Topf)');

      // 3. Die Uhr läuft ab: Kosmo sagt es, „Nochmal“ steht da, der Lohn
      //    bleibt, nichts lässt sich mehr antippen.
      final zuvorZeitUm = lauf.gesprochen.length;
      await lauf.uhrAblaufenLassen(stufe, wo: wo);
      expect(
        lauf.gesprochen.length,
        zuvorZeitUm + 1,
        reason: '$wo: Kosmo sagt genau einen Satz zur abgelaufenen Uhr.',
      );
      expect(
        lauf.zuletztGesprochen(),
        KosmoTexte.jobsZeitUm,
        reason: '$wo: Kosmo sagt den Satz zur abgelaufenen Uhr.',
      );
      expect(
        lauf.sprache.hatGesprochen(KosmoTexte.jobsZeitUm),
        isTrue,
        reason: '$wo: Der Satz ist an die Sprachausgabe gegangen.',
      );
      expect(
        lauf.symboleAuf('jobs_nochmal'),
        {'nochmal'},
        reason: '$wo: „Nochmal“ trägt das Kreispfeil-Symbol – ohne Lesen erkennbar.',
      );
      expect(
        lauf.einheitenErledigt(),
        1,
        reason: '$wo: Die unterbrochene Szene steht unverändert – das Kind sieht, '
            'wie weit es kam (ein Haken von ${stufe.einheiten}).',
      );
      expect(
        lauf.sichtbarkeitEinheit(0),
        closeTo(0, 0.01),
        reason: '$wo: Der geputzte Fleck bleibt in der stehengebliebenen Szene '
            'unsichtbar – ohne Lesen zu sehen, was schon geschafft ist.',
      );
      for (var i = 1; i < stufe.einheiten; i++) {
        expect(
          lauf.sichtbarkeitEinheit(i),
          closeTo(1, 0.01),
          reason: '$wo: Der offene Fleck $i steht voll sichtbar da – das Kind sieht, '
              'was noch zu putzen ist.',
        );
      }
      expect(
        lauf.lohnCent(),
        500,
        reason: '$wo: Der Lohn für den geputzten Fleck bleibt im Topf.',
      );
      lauf.pruefeJobsOhneLesen(stufe: stufe, wo: '$wo (Zeit um)');
      lauf.pruefeLohnImTopf(mindestens: stueckMindestens, wo: '$wo (Zeit um, 5 € im Topf)');
      lauf.pruefeJobsLayout('$wo (Zeit um)');
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap10-0-7-jobs-zeit-abgelaufen-nochmal');

      // 4. „Nochmal“ → die Job-Wahl mit dem Lohn.
      await lauf.nochmalTippen(wo: wo);
      expect(lauf.lohnCent(), 500, reason: '$wo: Die 5 € bleiben im Topf.');
      lauf.pruefeJobsOhneLesen(stufe: stufe, wo: '$wo (Nochmal: Wahl)');
      lauf.pruefeLohnImTopf(mindestens: stueckMindestens, wo: '$wo (Nochmal: Wahl)');
      lauf.pruefeJobsLayout('$wo (Nochmal: Wahl)');

      // 5. Der Roboter-Job neu: Uhr 50, vier Flecke → 9 €.
      final woRoboter = '$wo (Roboter nochmal)';
      await lauf.jobWaehlen(stufe, 'roboter', wo: woRoboter);
      lauf.pruefeJobSzene(stufe, 'roboter', wo: woRoboter);
      expect(
        lauf.einheitenErledigt(),
        0,
        reason: '$woRoboter: Der Job startet neu – alle ${stufe.einheiten} Flecke sind wieder da, '
            'kein Haken im Topf.',
      );
      expect(
        lauf.lohnCent(),
        500,
        reason: '$woRoboter: Der Lohn vom ersten Versuch bleibt im Topf.',
      );
      lauf.pruefeJobsLayout(woRoboter);
      for (var i = 0; i < stufe.einheiten; i++) {
        await lauf.einheitTippen(
          stufe,
          i,
          lohnDanach: 500 + 100 * (i + 1),
          jobFertig: i == stufe.einheiten - 1,
          wo: '$woRoboter, Fleck ${i + 1}',
        );
        lauf.pruefeLohnImTopf(
          mindestens: stueckMindestens,
          wo: '$woRoboter, Fleck ${i + 1}',
        );
        lauf.pruefeJobsLayout('$woRoboter, Fleck ${i + 1}');
      }
      await lauf.pruefeJobGeschafft(1, lohnCent: 900, letzter: false, wo: woRoboter);
      lauf.pruefeLohn(stufe, 900, wo: '$wo (nach dem Roboter nochmal)');
      lauf.pruefeJobsLayout('$wo (Wahl nach dem Roboter nochmal)');

      // 6. Pakete sortieren: vier Pakete → 13 €.
      final woPakete = '$wo (Pakete)';
      await lauf.jobWaehlen(stufe, 'pakete', wo: wo);
      lauf.pruefeJobSzene(stufe, 'pakete', wo: woPakete);
      lauf.pruefeJobsLayout(woPakete);
      for (var i = 0; i < stufe.einheiten; i++) {
        await lauf.richtigeKisteTippen(
          stufe,
          lohnDanach: 900 + 100 * (i + 1),
          jobFertig: i == stufe.einheiten - 1,
          wo: '$woPakete, Paket ${i + 1}',
        );
        lauf.pruefeLohnImTopf(
          mindestens: stueckMindestens,
          wo: '$woPakete, Paket ${i + 1}',
        );
        if (i < stufe.einheiten - 1) {
          lauf.pruefeJobSzene(stufe, 'pakete', wo: '$woPakete, Paket ${i + 2}');
          lauf.pruefeJobsLayout('$woPakete, Paket ${i + 2}');
        }
      }
      expect(
        lauf.lohnStuecke(),
        hasLength(13),
        reason: '$wo: Mit 9 Jahren liegen 13 € als dreizehn 1-€-Stücke im Topf (gelesen: '
            '${lauf.lohnStuecke()}).',
      );
      await lauf.pruefeJobGeschafft(2, lohnCent: 1300, letzter: true, wo: woPakete);
      lauf.pruefeLohn(stufe, 1300, wo: '$wo (nach Paketen)');
      lauf.pruefeBelohnung(sterneFuerFehler(1), wo: wo);
      expect(
        lauf.zuletztGesprochen(),
        KosmoTexte.jobsFertig,
        reason: '$wo: Kosmo jubelt über die drei Jobs.',
      );
      lauf.pruefeJobsOhneLesen(stufe: stufe, wo: '$wo (Belohnung)');
      lauf.pruefeLohnImTopf(mindestens: stueckMindestens, wo: '$wo (Belohnung, 13 € im Topf)');
      lauf.pruefeJobsLayout('$wo (Belohnung)', bereich: find.byKey(const Key('belohnung')));
      await lauf.warteAufDatei(
        (d) =>
            lauf.dateiJobs()?['geschafft'] == true &&
            lauf.dateiJobs()?['sterne'] == sterneFuerFehler(1),
        'Der geschaffte Fortschritt von Jobs (Uhr einmal abgelaufen → 2 Sterne)',
      );

      // 7. „Weiter“ → Kachel mit Häkchen und 2 Sternen.
      await weiterZurKachel(
        lauf,
        sterne: sterneFuerFehler(1),
        hudSterneDavor: hudSterneDavor,
        wo: wo,
      );
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // -------------------------------------------------------------------------
  // AK5: Auf dem Lenovo Tab M10 Plus (1920×1200 dp) derselbe Ablauf mit
  // Fehlversuch – in jeder Phase sind alle Touch-Ziele ≥ 48 dp, treffbar,
  // nichts überlappt.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK5: Kind (7 Jahre) auf dem Lenovo Tab M10 Plus (1920×1200 dp) in „Jobs“: Intro mit drei Job-Kacheln und „Los!“; nach „Los!“ Blumen gießen (drei Knospen, Uhr 60), Roboter putzen (drei Flecken), Pakete sortieren (falsche Kiste wackelt, Kosmo erklärt ohne Vorwurf; richtige Kiste) → Belohnung „Alle Jobs geschafft!“ mit 2 Sternen; „Weiter“ → Fleißstern mit Häkchen und 2 Sternen; in jeder Phase (Intro, Wahl, jeder Job, Fehlversuch, Belohnung, Fleißstern danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; keine Tastatur, jeder Knopf trägt ein Bild, kein Rechenausdruck; komplett offline',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = jobsWerteJeStufe[0];
      final lauf = await jobsFuerKind(
        tester,
        waechter,
        stufe.alter,
        physisch: Ap5Lauf.tabletGrossQuer,
        dpr: 1,
      );
      final wo = 'Jobs, 7 Jahre, Lenovo';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;
      expect(
        lauf.bildschirm,
        Ap5Lauf.tabletGrossQuer,
        reason: '$wo: Der Ablauf läuft auf 1920×1200 dp.',
      );

      pruefeIntro(lauf, stufe, wo: wo);
      lauf.pruefeJobsOhneLesen(stufe: stufe, wo: '$wo (Intro)');
      lauf.pruefeJobsLayout('$wo (Intro)');
      await lauf.losTippen(wo: wo);
      lauf.pruefeJobsLayout('$wo (Wahl)');
      await lauf.jobWaehlen(stufe, 'blumen', wo: wo);
      lauf.pruefeJobSzene(stufe, 'blumen', wo: wo);
      lauf.pruefeJobsLayout('$wo (Blumen)');
      await lauf.einheitenDurchspielen(stufe, lohnDanach: 300, wo: '$wo (Blumen)');
      await lauf.pruefeJobGeschafft(0, lohnCent: 300, letzter: false, wo: wo);
      lauf.pruefeJobsLayout('$wo (Wahl nach Blumen)');
      await lauf.jobWaehlen(stufe, 'roboter', wo: wo);
      lauf.pruefeJobSzene(stufe, 'roboter', wo: wo);
      lauf.pruefeJobsLayout('$wo (Roboter)');
      await lauf.einheitenDurchspielen(stufe, lohnDanach: 600, wo: '$wo (Roboter)');
      await lauf.pruefeJobGeschafft(1, lohnCent: 600, letzter: false, wo: wo);
      await lauf.jobWaehlen(stufe, 'pakete', wo: wo);
      lauf.pruefeJobSzene(stufe, 'pakete', wo: wo);
      lauf.pruefeJobsLayout('$wo (Pakete)');
      await lauf.falscheKisteTippen(wo: '$wo, Paket 1');
      lauf.pruefeJobsLayout('$wo (Fehlversuch)');
      await lauf.paketeDurchspielen(stufe, lohnDanach: 900, wo: '$wo (Pakete)');
      await lauf.pruefeJobGeschafft(2, lohnCent: 900, letzter: true, wo: wo);
      lauf.pruefeBelohnung(sterneFuerFehler(1), wo: wo);
      lauf.pruefeJobsLayout('$wo (Belohnung)', bereich: find.byKey(const Key('belohnung')));
      await weiterZurKachel(lauf, sterne: sterneFuerFehler(1), hudSterneDavor: hudSterneDavor, wo: wo);
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );
}
