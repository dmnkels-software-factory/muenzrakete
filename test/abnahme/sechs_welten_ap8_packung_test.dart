import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/companion.dart' show KosmoTexte;

import 'ui_kit.dart' show LayoutWaechter;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap6_kit.dart' show sterneFuerFehler;
import 'sechs_welten_ap7_kit.dart'
    show SechsWeltenAp7Schritte, schnaepchenSternOrte;
import 'sechs_welten_ap8_kit.dart';
import 'welten_ap5_kit.dart';

/// Abnahme AP8 (Issue „Sechs neue Welten mit 18 Minispielen“) – Große oder
/// kleine Packung: die Akzeptanzkriterien des Pakets.
///
/// - AK1: „Das Kind vergleicht große und kleine Packung nur mit Bildern (ohne
///   Rechnen) und wählt die günstigere; das Spiel ist ohne Lesen spielbar.“
/// - AK2: „Die Anzahl der Vergleiche richtet sich nach der Altersstufe
///   (Tabelle 1).“
/// - AK3: „Die in diesem Paket neuen Bildschirme haben Touch-Ziele ≥ 48 dp und
///   keine Überlappungen.“
///
/// Gespielt wie von einem Kind auf dem Fire HD 10 quer (1280×800 dp) – ein
/// Ablauf auf dem Lenovo Tab M10 Plus (1920×1200 dp) – mit der echten App und
/// der echten Datei-Persistenz in einem echten Temporärverzeichnis als
/// „Gerätespeicher“. Gelesen wird nur, was auf dem Bildschirm steht: die
/// Packungen als Bilder (groß links, klein rechts), ihr Inhalt als Stück-
/// Symbole, die Gesamtpreise und die Preise je Stück als Münz-Reihen (wo je
/// Stück weniger Münzen liegen, ist es günstiger – so findet das Kind die
/// Packung, ohne zu rechnen), der Stern auf der Packung und im Fortschritts-
/// Chip, der goldene Rand der Stückpreis-Karten nach einem Fehlversuch, das
/// Wackeln der getippten Packung, Kosmos Sätze über die Sprachausgabe. Die
/// Zahl der Vergleiche kommt aus Tabelle 1 der Spezifikation
/// ([packungWerteJeStufe]).
///
/// Tabelle 1 nennt vier Stufen, die App hat drei Altersstufen (6–7, 8–9,
/// 10 Jahre): Geprüft werden die Spalten 1–3 auf diese Stufen – die vierte
/// Spalte hat in der App keine Entsprechung (wie in AP1 bis AP7).
///
/// Die halbe Münze (Review zu PR #45, Entwurf Abschnitt 2 „50 ct als halbe
/// Münze“): In jedem Vergleich der Abläufe ist jedes 50-ct-Stück der
/// Preis-Karten die halbe Münze (halber so breit wie ein ganzes Stück, gleiche
/// Höhe, beschnittenes Bild der 50-ct-Münze), jedes andere Stück ganz; die
/// Bild-Demo neben Kosmo zeigt 1,50 € als 1-€-Stück und halbe Münze. Der
/// feinste Fall – ein Stück kostet 50 ct gegen 1 € – hat in der echten App
/// keinen setzbaren Zufall: Ein eigener Ablauf je Altersstufe spielt mit der
/// günstigen Packung weiter, bis er auf dem Bildschirm steht (7 und 9 Jahre
/// genau eine halbe Münze gegen ein ganzes 1-€-Stück, 10 Jahre die halbe
/// Münze mit Ziffer neben einem ganzen 1-€-Stück), prüft die Darstellung,
/// tippt die teure Packung (Kosmos „Hier sind es mehr Münzen. Such die mit
/// weniger!“ passt nun zum Bild) und dann die günstige (Stern auf der Packung
/// mit der halben Münze) und spielt die Runde zu Ende.
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium. Namen „ap8-0-1-…“ bis „ap8-0-8-…“ – das
/// „0“ stellt sie in der Sichtprüfung vor Bilder früherer Issues desselben
/// Paket-Kürzels („ap8-…“), damit die neuen Packungs-Screens sichtbar sind;
/// „ap8-0-3“ (feinster Fall), „ap8-0-4“ (Fehlversuch im feinsten Fall),
/// „ap8-0-7“ und „ap8-0-8“ (Stufe 9 / 10 mit halber Münze) kommen aus den
/// Abläufen zur halben Münze.
void main() {
  autoUpdateGoldenFiles = true;

  /// Öffnet die App mit erster Welt, Wunschmond und Brauchwas geschafft (der
  /// Schnäppchen-Stern ist freigeschaltet), betritt den Schnäppchen-Stern und
  /// öffnet „Große oder kleine Packung“ – ein Kind von [alter] Jahren vor dem
  /// Spiel, auf dem Tablet [physisch] bei [dpr] (Standard Fire HD 10 quer).
  Future<Ap5Lauf> packungOeffnen(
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
        fertig: const [WeltId.welt1, WeltId.wunschmond, WeltId.brauchwas],
        alter: alter,
      ),
    );
    await lauf.bestandskindOeffnen(alter);
    await lauf.schnaepchenSternBetreten(wo: 'Packung öffnen ($alter Jahre)');
    await lauf.packungOeffnen(wo: 'Packung öffnen ($alter Jahre)');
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

  /// Das Intro von „Große oder kleine Packung“ mit den Werten der Stufe:
  /// Kosmo sagt die Regel per Sprachausgabe (gesprochen wie in der Blase, mit
  /// „Stück“ und „Münzen“, kindgerecht), die Waren-Reihe hat so viele Fächer
  /// wie Vergleiche mit paarweise verschiedenen Waren als Bildern und keinem
  /// Stern, der Fortschritts-Chip so viele leere Sterne, in beiden Packungen
  /// liegt die Ware des ersten Faches als Stück-Symbole (die große Packung
  /// mehr als die kleine), die große Packung steht links mit ihrem Bild, die
  /// kleine rechts mit ihrem, die Preise folgen den Werten der Stufe, die
  /// Packungen lassen sich noch nicht antippen, „Los!“ steht da, kein Weiter,
  /// keine Belohnung. Liefert Kosmos Satz.
  String pruefeIntro(
    Ap5Lauf lauf,
    PackungStufeWerte stufe, {
    required String wo,
  }) {
    expect(
      lauf.sichtbar('ort_screen_packung'),
      isTrue,
      reason: '$wo: „Große oder kleine Packung“ steht auf dem Bildschirm.',
    );
    expect(
      lauf.sichtbar('packung_los'),
      isTrue,
      reason: '$wo: „Los!“ steht da.',
    );
    expect(
      lauf.sichtbar('packung_weiter'),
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
      contains('stück'),
      reason:
          '$wo: Kosmo sagt, dass es auf den Preis je Stück ankommt („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      contains('münz'),
      reason:
          '$wo: Kosmo sagt die Regel – die Packung mit weniger Münzen je Stück '
          'antippen („$satz“).',
    );
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Erklärung ist kindgerecht.',
    );
    lauf.pruefeBlaseVollstaendig(wo);
    expect(
      lauf.packungWarenFaecher(),
      stufe.vergleiche,
      reason:
          '$wo: Die Waren-Reihe hat ${stufe.vergleiche} Fächer – so viele '
          'Vergleiche (Tabelle 1, ${stufe.alter} Jahre).',
    );
    final waren = [
      for (var i = 0; i < stufe.vergleiche; i++) lauf.packungWareImFach(i),
    ];
    expect(
      waren.toSet(),
      hasLength(stufe.vergleiche),
      reason: '$wo: Jeder Vergleich bringt eine andere Ware (gelesen: $waren).',
    );
    for (var i = 0; i < stufe.vergleiche; i++) {
      expect(
        lauf.packungFachMitStern(i),
        isFalse,
        reason: '$wo: Das Fach $i hat noch keinen Stern.',
      );
    }
    expect(
      lauf.packungFortschrittSterne(),
      stufe.vergleiche,
      reason: '$wo: Der Fortschritts-Chip zeigt ${stufe.vergleiche} Sterne.',
    );
    expect(
      lauf.packungFortschrittVoll(),
      0,
      reason: '$wo: Noch ist nichts gelöst – alle Sterne leer.',
    );
    expect(
      lauf.tester.getRect(lauf.packung('gross')).left,
      lessThan(lauf.tester.getRect(lauf.packung('klein')).left),
      reason: '$wo: Die große Packung steht links, die kleine rechts.',
    );
    expect(lauf.packungsBild('gross'), {
      'packung_gross',
    }, reason: '$wo: Die große Packung zeigt ihre Packungs-Grafik.');
    expect(lauf.packungsBild('klein'), {
      'packung_klein',
    }, reason: '$wo: Die kleine Packung zeigt ihre Packungs-Grafik.');
    for (final n in packungsNamen) {
      expect(
        lauf.packungWare(n),
        {waren[0]},
        reason:
            '$wo: In der $n Packung liegt die Ware des ersten Vergleichs als '
            'Stück-Symbole – in beiden Packungen dieselbe.',
      );
      expect(
        lauf.packungStueckBild(n),
        waren[0],
        reason:
            '$wo: Vor dem Stückpreis der $n Packung steht dieselbe Ware als Bild.',
      );
      expect(
        lauf.packungsWaehlbar(n),
        isFalse,
        reason: '$wo: Im Intro lässt sich die $n Packung nicht antippen.',
      );
      expect(
        lauf.sternAufPackung(n),
        isFalse,
        reason: '$wo: Kein Stern auf der $n Packung.',
      );
      expect(
        lauf.stueckpreisHervorgehoben(n),
        isFalse,
        reason:
            '$wo: Die Stückpreis-Karte der $n Packung ist nicht hervorgehoben.',
      );
    }
    expect(
      lauf.stueckeIn('gross'),
      greaterThan(lauf.stueckeIn('klein')),
      reason: '$wo: Die große Packung zeigt mehr Stück-Symbole als die kleine.',
    );
    lauf.pruefePackungVergleich(stufe, wo: wo);
    return satz;
  }

  /// Schließt die Belohnung mit „Weiter“ und prüft, dass das Kind auf dem
  /// Schnäppchen-Stern steht, die Packungs-Kachel Häkchen und [sterne]
  /// Sterne trägt, das HUD die Sterne zählt und der Fortschritt in der Datei
  /// auf dem Gerät steht; der Angebots-Detektiv ist seit AP9 offen (kein
  /// Schloss), aber hier noch nicht geschafft, der Fleißstern gesperrt.
  /// [weitereSterne]: Sterne früherer Erfolge derselben Sitzung.
  Future<void> weiterZurKachel(
    Ap5Lauf lauf, {
    required int sterne,
    required int hudSterneDavor,
    required String wo,
    int weitereSterne = 0,
  }) async {
    await lauf.tippen('belohnung_weiter_button');
    expect(
      find.byKey(const Key('ort_screen_packung')),
      findsNothing,
      reason: '$wo: „Weiter“ verlässt „Große oder kleine Packung“.',
    );
    expect(
      find.text('Schnäppchen-Stern'),
      findsOneWidget,
      reason: '$wo: „Weiter“ führt zurück auf den Schnäppchen-Stern.',
    );
    await lauf.levelFeierWegWennDa();
    expect(
      lauf.hakenDerKachel('packung'),
      isTrue,
      reason:
          '$wo: Die Kachel „Große oder kleine Packung“ trägt das Häkchen (Ort '
          'geschafft).',
    );
    expect(
      lauf.sterneDerKachel('packung'),
      sterne,
      reason: '$wo: Die Packungs-Kachel zeigt $sterne Sterne.',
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
          lauf.dateiPackung()?['geschafft'] == true &&
          lauf.dateiPackung()?['sterne'] == sterne,
      'Der geschaffte Fortschritt von Große oder kleine Packung',
    );
    expect(
      lauf.dateiPackung(),
      {'geschafft': true, 'sterne': sterne},
      reason:
          '$wo: Die Datei auf dem Gerät hält den Ort mit $sterne Sternen fest.',
    );
    expect(
      lauf.hakenDerKachel('angebotsDetektiv'),
      isFalse,
      reason: '$wo: „Angebots-Detektiv“ ist noch nicht geschafft.',
    );
    // Der Angebots-Detektiv ist seit AP9 spielbar: offen, kein Schloss (die
    // Abnahme von AP9 spielt es).
    expect(
      gesperrt(lauf, 'angebotsDetektiv'),
      isFalse,
      reason: '$wo: „Angebots-Detektiv“ ist seit AP9 offen – kein Schloss.',
    );
    expect(
      lauf.schlossAn(5),
      findsOneWidget,
      reason:
          '$wo: Der Fleißstern bleibt gesperrt – der Schnäppchen-Stern ist noch '
          'nicht abgeschlossen.',
    );
    lauf.pruefePackungLayout('$wo (Schnäppchen-Stern nach dem Spiel)');
  }

  // -------------------------------------------------------------------------
  // AK1/AK3: Der ganze Ablauf von „Große oder kleine Packung“ – zwei
  //          Packungen nur mit Bildern vergleichen, die günstigere wählen;
  //          ohne Lesen, ohne Rechnen; Touch-Ziele und Layout in jeder Phase.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK1/AK3: Kind (7 Jahre) mit geschafftem Brauchwas öffnet die App auf dem Fire HD 10, betritt den Schnäppchen-Stern und tippt „Große oder kleine Packung“ an: Die Kachel ist offen (kein Schloss, nicht abgedunkelt) und trägt als Bild die große und die kleine Packung – verschieden von den Bildern der beiden anderen Orte; ein Tipp öffnet das Spiel: Kosmo sagt per Sprachausgabe die Regel („Große oder kleine Packung? Schau, was ein Stück kostet …“), links die große Packung als Bild mit mehr Stück-Symbolen, rechts die kleine mit weniger, beide mit derselben Ware wie im ersten Fach, darunter je der Gesamtpreis als Münz-Reihe ohne Ziffer und die Zeile „ein Stück kostet“ nur als Bild (Stück → Pfeil → Münzen), drei Fächer mit drei verschiedenen Waren, drei leere Sterne im Fortschritt, „Los!“, kein Weiter; im Intro lässt sich keine Packung antippen; nach „Los!“ sind die Packungen wählbar (Kosmo schweigt); das Kind tippt die Packung, bei der ein Stück mehr Münzen kostet: sie wackelt, beide Stückpreis-Karten bekommen den goldenen Rand, kein Stern, kein Weiter, derselbe Vergleich bleibt, Kosmo verweist ohne Vorwurf auf den Preis je Stück; dann die Packung, bei der ein Stück weniger Münzen kostet: ein Stern springt auf, der Fortschritt zählt, Kosmo lobt, „Weiter!“ (Pfeil); „Weiter!“ → neuer Vergleich mit anderer Ware in beiden Packungen, Kosmo schweigt; die günstige Packung, „Weiter!“; der dritte Vergleich, die günstige Packung → „Fertig!“ (Haken statt Pfeil) → Belohnung „Günstig gekauft!“ mit dem Packungs-Bild und 2 Sternen (ein Fehlversuch), Kosmo jubelt; „Nochmal“ legt ein neues Spiel auf (gleich im Spiel, alle Sterne leer, Kosmo sagt die Regel); die zweite Runde ohne Fehlversuch → 3 Sterne; „Weiter“ führt zum Schnäppchen-Stern: Die Packungs-Kachel trägt Häkchen und 3 Sterne, das HUD zählt 5 Sterne, der Fortschritt steht in der Datei und überlebt einen Neustart (Angebots-Detektiv offen, noch nicht geschafft, der Fleißstern gesperrt); keine Tastatur, jeder Knopf trägt ein Bild, nirgends ein Rechenausdruck; in jeder Phase sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = packungWerteJeStufe[0];
      final lauf = Ap5Lauf.starten(tester);
      addTearDown(waechter.stoppen);
      lauf.hauptdateiSchreiben(
        lauf.standMitWelten(
          fertig: const [WeltId.welt1, WeltId.wunschmond, WeltId.brauchwas],
          alter: stufe.alter,
        ),
      );
      await lauf.bestandskindOeffnen(stufe.alter);
      await lauf.schnaepchenSternBetreten(wo: 'Packung, 7 Jahre');
      const wo = 'Packung, 7 Jahre';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

      // 0. Die Kachel auf dem Schnäppchen-Stern: offen (kein Schloss, nicht
      //    abgedunkelt, noch kein Häkchen), mit ihrem eigenen Bild – der
      //    großen und der kleinen Packung, verschieden von den Bildern der
      //    beiden anderen Orte; ein Tipp öffnet das Spiel, der Zurück-Pfeil
      //    führt zurück.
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
              '$wo: Die Kachel „$ort“ trägt ein Bild – der Ort ist ohne Lesen zu erkennen.',
        );
        bilderJeOrt[ort] = pfade;
      }
      expect(
        bilderJeOrt['packung'],
        containsAll([
          'assets/images/packung_gross.png',
          'assets/images/packung_klein.png',
        ]),
        reason:
            '$wo: Die Kachel „Große oder kleine Packung“ zeigt die große und '
            'die kleine Packung als Bild – ohne Lesen als dieser Ort zu '
            'erkennen (gelesen: ${bilderJeOrt['packung']}).',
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
      final kachel = lauf.ortKachel('packung');
      expect(
        gesperrt(lauf, 'packung'),
        isFalse,
        reason: '$wo: „Große oder kleine Packung“ ist offen – kein Schloss.',
      );
      expect(
        abdunklung(lauf, 'packung'),
        1.0,
        reason: '$wo: „Große oder kleine Packung“ ist nicht abgedunkelt.',
      );
      expect(
        lauf.hakenDerKachel('packung'),
        isFalse,
        reason: '$wo: Der Ort ist noch nicht geschafft – kein Häkchen.',
      );
      expect(
        tester.getSize(kachel).shortestSide,
        greaterThanOrEqualTo(48),
        reason: '$wo: Die Packungs-Kachel ist ein Touch-Ziel ≥ 48 dp.',
      );
      lauf.pruefePackungLayout('$wo (Schnäppchen-Stern)');
      await lauf.fotografieren('ap8-0-1-schnaepchenstern-packung-offen');
      await lauf.packungOeffnen(wo: wo);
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
      await lauf.packungOeffnen(wo: '$wo (erneut öffnen)');

      // 1. Intro: Kosmo erklärt, Packungen mit Stücken und Münzen, „Los!“.
      final satzIntro = pruefeIntro(lauf, stufe, wo: wo);
      lauf.pruefePackungOhneLesen(stufe: stufe, wo: '$wo (Intro)');
      lauf.pruefePackungLayout('$wo (Intro)');
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap8-0-2-packung-intro');

      // Im Intro lässt sich noch nichts wählen.
      final guenstigIntro = lauf.guenstigePackung();
      final zuvorIntro = lauf.gesprochen.length;
      await tester.tap(lauf.packung(guenstigIntro));
      await tester.pumpAndSettle();
      expect(
        lauf.sternAufPackung(guenstigIntro),
        isFalse,
        reason: '$wo: Vor „Los!“ passiert nichts – kein Stern.',
      );
      expect(
        lauf.gesprochen.length,
        zuvorIntro,
        reason: '$wo: Kosmo sagt vor „Los!“ nichts Neues.',
      );
      expect(
        lauf.sichtbar('packung_weiter'),
        isFalse,
        reason: '$wo: Vor „Los!“ gibt es kein Weiter.',
      );

      // 2. „Los!“: Die Packungen sind wählbar, Kosmo schweigt, kein Weiter.
      final zuvorLos = lauf.gesprochen.length;
      await lauf.tippen('packung_los');
      expect(
        lauf.sichtbar('packung_los'),
        isFalse,
        reason: '$wo: „Los!“ ist weg.',
      );
      expect(
        lauf.sichtbar('packung_weiter'),
        isFalse,
        reason: '$wo: Vor der Wahl gibt es kein Weiter.',
      );
      expect(
        lauf.gesprochen.length,
        zuvorLos,
        reason: '$wo: Kosmo hat beim Start keinen neuen Satz gesagt.',
      );
      for (final n in packungsNamen) {
        expect(
          lauf.packungsWaehlbar(n),
          isTrue,
          reason: '$wo: Die $n Packung ist jetzt wählbar.',
        );
      }
      lauf.pruefePackungOhneLesen(stufe: stufe, wo: '$wo (Spielen)');
      lauf.pruefePackungLayout('$wo (Spielen)');

      // 3. Vergleich 1 – die teure Packung: wackelt, Stückpreise
      //    hervorgehoben, Kosmo verweist auf den Preis je Stück; derselbe
      //    Vergleich bleibt. (Das Foto des Fehlversuchs kommt aus dem Ablauf
      //    zur halben Münze – dort im feinsten Fall 50 ct gegen 1 €.)
      await lauf.packungFalschTippen(wo: '$wo, Vergleich 1');
      lauf.pruefePackungOhneLesen(stufe: stufe, wo: '$wo (Fehlversuch)');
      lauf.pruefePackungLayout('$wo (Fehlversuch)');

      // 4. Vergleich 1 – die günstige Packung: Stern, Fortschritt, Kosmo lobt.
      await lauf.packungRichtigTippen(vergleich: 1, wo: '$wo, Vergleich 1');
      lauf.pruefePackungOhneLesen(stufe: stufe, wo: '$wo (richtig)');
      lauf.pruefePackungLayout('$wo (richtig)');
      await lauf.fotografieren('ap8-0-5-packung-richtig-stern');

      // 5. „Weiter!“ → Vergleich 2: andere Ware, Kosmo schweigt.
      await lauf.packungWeiterTippen(
        vergleich: 1,
        vergleiche: stufe.vergleiche,
        wo: '$wo, Vergleich 1',
      );
      lauf.pruefePackungVergleich(stufe, wo: '$wo, Vergleich 2');
      lauf.pruefePackungLayout('$wo, Vergleich 2');

      // 6. Vergleich 2 – die günstige Packung, „Weiter!“ → Vergleich 3.
      await lauf.packungRichtigTippen(vergleich: 2, wo: '$wo, Vergleich 2');
      lauf.pruefePackungLayout('$wo, Vergleich 2 (richtig)');
      await lauf.packungWeiterTippen(
        vergleich: 2,
        vergleiche: stufe.vergleiche,
        wo: '$wo, Vergleich 2',
      );
      lauf.pruefePackungVergleich(stufe, wo: '$wo, Vergleich 3');
      lauf.pruefePackungLayout('$wo, Vergleich 3');

      // 7. Vergleich 3 (der letzte) – die günstige Packung → „Fertig!“ →
      //    Belohnung mit 2 Sternen (ein Fehlversuch).
      await lauf.packungRichtigTippen(vergleich: 3, wo: '$wo, Vergleich 3');
      lauf.pruefePackungLayout('$wo, Vergleich 3 (richtig)');
      await lauf.packungWeiterTippen(
        vergleich: 3,
        vergleiche: stufe.vergleiche,
        sterne: sterneFuerFehler(1),
        wo: '$wo, Vergleich 3',
      );
      await lauf.warteAufDatei(
        (d) =>
            lauf.dateiPackung()?['geschafft'] == true &&
            lauf.dateiPackung()?['sterne'] == 2,
        'Der geschaffte Fortschritt von Große oder kleine Packung (erste Runde, 2 Sterne)',
      );
      lauf.pruefePackungOhneLesen(stufe: stufe, wo: '$wo (Belohnung)');
      lauf.pruefePackungLayout(
        '$wo (Belohnung)',
        bereich: find.byKey(const Key('belohnung')),
      );
      await lauf.fotografieren('ap8-0-6-packung-belohnung');

      // 8. „Nochmal“: ein neues Spiel – gleich im Spiel, alle Sterne leer,
      //    Kosmo sagt die Regel.
      const wo2 = '$wo (zweite Runde)';
      await lauf.packungNochmalTippen(
        vergleiche: stufe.vergleiche,
        satzIntro: satzIntro,
        wo: wo2,
      );
      lauf.pruefePackungOhneLesen(stufe: stufe, wo: wo2);
      lauf.pruefePackungLayout('$wo2 (Nochmal)');

      // 9. Die zweite Runde ohne Fehlversuch → 3 Sterne.
      for (var vergleich = 1; vergleich <= stufe.vergleiche; vergleich++) {
        lauf.pruefePackungVergleich(stufe, wo: '$wo2, Vergleich $vergleich');
        lauf.pruefePackungLayout('$wo2, Vergleich $vergleich');
        await lauf.packungRichtigTippen(
          vergleich: vergleich,
          wo: '$wo2, Vergleich $vergleich',
        );
        lauf.pruefePackungLayout('$wo2, Vergleich $vergleich (richtig)');
        await lauf.packungWeiterTippen(
          vergleich: vergleich,
          vergleiche: stufe.vergleiche,
          sterne: sterneFuerFehler(0),
          wo: '$wo2, Vergleich $vergleich',
        );
      }
      await lauf.warteAufDatei(
        (d) =>
            lauf.dateiPackung()?['geschafft'] == true &&
            lauf.dateiPackung()?['sterne'] == 3,
        'Der geschaffte Fortschritt von Große oder kleine Packung (zweite Runde, 3 Sterne)',
      );
      lauf.pruefePackungLayout(
        '$wo2 (Belohnung)',
        bereich: find.byKey(const Key('belohnung')),
      );

      // 10. „Weiter“ → Schnäppchen-Stern: Häkchen und 3 Sterne, HUD, Datei;
      //     Angebots-Detektiv offen (noch nicht geschafft), der Fleißstern
      //     gesperrt.
      await weiterZurKachel(
        lauf,
        sterne: 3,
        hudSterneDavor: hudSterneDavor,
        weitereSterne: 2,
        wo: wo2,
      );
      // (Kein Foto der Kachel mit Häkchen: Die acht Fotos des Pakets zeigt der
      // Ablauf zur halben Münze – die Kachel prüfen die Erwartungen.)

      // 11. Neustart: Der Fortschritt bleibt.
      await lauf.appOeffnen();
      expect(
        lauf.schlossAn(4),
        findsNothing,
        reason: 'Nach dem Neustart: Der Schnäppchen-Stern ist frei.',
      );
      await lauf.schnaepchenSternBetreten(wo: 'Nach dem Neustart');
      expect(
        lauf.hakenDerKachel('packung'),
        isTrue,
        reason:
            'Nach dem Neustart: Die Packungs-Kachel trägt ihr Häkchen weiter.',
      );
      expect(
        lauf.sterneDerKachel('packung'),
        3,
        reason: 'Nach dem Neustart: Die Packungs-Kachel zeigt weiter 3 Sterne.',
      );
      expect(
        lauf.dateiPackung(),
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
      lauf.pruefePackungLayout('Nach dem Neustart (Schnäppchen-Stern)');
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // -------------------------------------------------------------------------
  // AK2/AK3: Werte je Altersstufe – ein Kind von 7, 9 und 10 Jahren (die
  // drei Altersstufen der App) spielt dieselbe Runde: Zahl der Vergleiche
  // nach Tabelle 1 (3 / 4 / 5) – so viele Fächer, so viele Sterne im
  // Fortschritt, so viele richtige Wahlen bis „Fertig!“; bis Stufe 2
  // 1-€-Stücke ohne Ziffer, ab Stufe 3 Ziffern daneben; in jeder Phase sind
  // alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt.
  // -------------------------------------------------------------------------

  for (final stufe in packungWerteJeStufe) {
    testWidgets(
      'AK2/AK3: Kind (${stufe.alter} Jahre) auf dem Fire HD 10 öffnet „Große oder kleine Packung“: ${stufe.vergleiche} Fächer mit Waren als Bildern, ${stufe.vergleiche} leere Sterne im Fortschritt, in beiden Packungen dieselbe Ware als Stück-Symbole (die große mehr als die kleine), die Preise als ${stufe.einEuroStuecke ? '1-€-Stücke ohne Ziffer (Gesamtpreis ganze Euro bis ${stufe.maxGesamtCent ~/ 100} €, Stückpreis je Stück verschiedenes, Unterschied mindestens 50 ct)' : 'Münzen in 50-ct-Schritten mit Ziffer daneben (Gesamtpreis bis ${stufe.maxGesamtCent ~/ 100} €, Stückpreis-Unterschied mindestens 50 ct)'}; nach „Los!“ im ersten Vergleich die teure Packung (wackelt, beide Stückpreise hervorgehoben, Kosmo verweist ohne Vorwurf auf den Preis je Stück), dann die günstige Packung (Stern, Kosmo lobt, „Weiter!“); die Vergleiche 2 bis ${stufe.vergleiche} mit der günstigen Packung – jeder Vergleich mit Preisen nach den Werten der Stufe, „Weiter!“ bis zum letzten, dann „Fertig!“ → Belohnung „Günstig gekauft!“ mit 2 Sternen (ein Fehlversuch), Kosmo jubelt; „Weiter“ → die Packungs-Kachel trägt Häkchen und 2 Sterne, das HUD zählt sie, die Datei hält den Ort; in jeder Phase (Intro, Spielen, Fehlversuch, richtig, jeder Vergleich, Belohnung, Schnäppchen-Stern danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; keine Tastatur, jeder Knopf trägt ein Bild, kein Rechenausdruck',
      (tester) async {
        final waechter = LayoutWaechter();
        final lauf = await packungOeffnen(tester, waechter, stufe.alter);
        final wo = 'Packung, ${stufe.alter} Jahre';
        final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

        // 1. Intro mit den Werten der Stufe.
        pruefeIntro(lauf, stufe, wo: wo);
        lauf.pruefePackungOhneLesen(stufe: stufe, wo: '$wo (Intro)');
        lauf.pruefePackungLayout('$wo (Intro)');
        // (Die Fotos der Stufen 9 und 10 kommen aus dem Ablauf zur halben
        // Münze – dort mit einem 50-ct-Stück auf dem Bildschirm.)

        // 2. „Los!“ – Vergleich 1 mit der teuren Packung (ein Fehlversuch).
        await lauf.tippen('packung_los');
        lauf.pruefePackungLayout('$wo (Spielen)');
        await lauf.packungFalschTippen(wo: '$wo, Vergleich 1');
        lauf.pruefePackungOhneLesen(stufe: stufe, wo: '$wo (Fehlversuch)');
        lauf.pruefePackungLayout('$wo (Fehlversuch)');
        await lauf.packungRichtigTippen(vergleich: 1, wo: '$wo, Vergleich 1');
        lauf.pruefePackungLayout('$wo, Vergleich 1 (richtig)');
        await lauf.packungWeiterTippen(
          vergleich: 1,
          vergleiche: stufe.vergleiche,
          wo: '$wo, Vergleich 1',
        );

        // 3. Die Vergleiche 2 bis Ende mit der günstigen Packung.
        for (var vergleich = 2; vergleich <= stufe.vergleiche; vergleich++) {
          lauf.pruefePackungVergleich(stufe, wo: '$wo, Vergleich $vergleich');
          lauf.pruefePackungLayout('$wo, Vergleich $vergleich');
          await lauf.packungRichtigTippen(
            vergleich: vergleich,
            wo: '$wo, Vergleich $vergleich',
          );
          lauf.pruefePackungLayout('$wo, Vergleich $vergleich (richtig)');
          await lauf.packungWeiterTippen(
            vergleich: vergleich,
            vergleiche: stufe.vergleiche,
            sterne: sterneFuerFehler(1),
            wo: '$wo, Vergleich $vergleich',
          );
        }
        await lauf.warteAufDatei(
          (d) =>
              lauf.dateiPackung()?['geschafft'] == true &&
              lauf.dateiPackung()?['sterne'] == 2,
          'Der geschaffte Fortschritt von Große oder kleine Packung',
        );
        lauf.pruefePackungLayout(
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
  // AK1/AK3: Die halbe Münze (Review zu PR #45) – ein Ablauf je Altersstufe:
  // Das Kind spielt mit der günstigen Packung weiter, bis der feinste Fall
  // auf dem Bildschirm steht (7 und 9 Jahre: ein Stück kostet 50 ct gegen
  // 1 € – genau eine halbe Münze gegen ein ganzes 1-€-Stück; 10 Jahre: ein
  // 50-ct-Stück neben einem 1-€-Stück, mit Ziffern), und erlebt ihn: halbe
  // Münze schmaler als das ganze Stück, gleich hoch; Fehlversuch (Kosmos
  // Satz passt zum Bild), richtige Wahl (Stern auf der Packung mit der halben
  // Münze), Runde zu Ende, „Weiter“ → Schnäppchen-Stern mit Häkchen; ohne
  // Lesen, in jeder Phase Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt.
  // -------------------------------------------------------------------------

  for (final stufe in packungWerteJeStufe) {
    // 7 und 9 Jahre (1-€-Stücke ohne Ziffer): der feinste Fall genau; 10 Jahre
    // (Standard-Stückelung mit Ziffer): die halbe Münze neben einem ganzen
    // 1-€-Stück – der feinste Fall ist hier unter allen Kombinationen selten.
    final genau = stufe.einEuroStuecke;
    final foto = stufe.alter == 7
        ? 'ap8-0-3-packung-halbe-muenze'
        : stufe.alter == 9
        ? 'ap8-0-7-packung-stufe-9-halbe-muenze'
        : 'ap8-0-8-packung-stufe-10-ziffern-halbe-muenze';
    testWidgets(
      'AK1/AK3: Kind (${stufe.alter} Jahre) auf dem Fire HD 10 öffnet „Große oder kleine Packung“ (Kosmo erklärt, die Bild-Demo zeigt 1,50 € als 1-€-Stück und halbe Münze), tippt „Los!“ und spielt mit der günstigen Packung weiter, bis ${genau ? 'ein Stück in der einen Packung genau 50 ct und in der anderen genau 1 € kostet' : 'in den Stückpreis-Zeilen ein 50-ct-Stück neben einem 1-€-Stück steht'}: Die 50 ct sind die halbe Münze – die rechte Hälfte der 50-ct-Münze als Halbkreis, halb so breit wie das ganze 1-€-Stück und gleich hoch –, das 1-€-Stück ganz; ${stufe.mitZiffer ? 'die Ziffern „0,50 €“ und „1 €“ stehen daneben; ' : ''}das Kind tippt die teure Packung: sie wackelt, beide Stückpreis-Karten sind hervorgehoben, Kosmo sagt „Fast! Schau, was ein Stück kostet: Hier sind es mehr Münzen. Such die mit weniger!“ – das passt zum Bild (ganze Münze gegen halbe), die halbe Münze bleibt die halbe; dann die günstige Packung: der Stern springt auf die Packung mit der halben Münze, Kosmo lobt, „Weiter!“/„Fertig!“; die Runde wird zu Ende gespielt → Belohnung „Günstig gekauft!“ → „Weiter“ → Schnäppchen-Stern mit Häkchen auf der Packungs-Kachel; in jedem Vergleich der Runden war jedes 50-ct-Stück die halbe Münze und jedes andere ganz; keine Tastatur, kein Rechenausdruck; in jeder Phase Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt; komplett offline',
      (tester) async {
        final waechter = LayoutWaechter();
        final lauf = await packungOeffnen(tester, waechter, stufe.alter);
        final wo = 'Packung halbe Münze, ${stufe.alter} Jahre';

        bool bedingung() =>
            genau ? lauf.feinsterFall() : lauf.halbeMuenzeFall();

        // 1. Intro: Kosmo erklärt, die Demo zeigt die halbe Münze.
        final satzIntro = pruefeIntro(lauf, stufe, wo: wo);
        lauf.pruefePackungVergleich(stufe, wo: '$wo (Intro)');
        lauf.pruefePackungOhneLesen(stufe: stufe, wo: '$wo (Intro)');
        lauf.pruefePackungLayout('$wo (Intro)');
        final imIntro = bedingung();

        // 2. „Los!“ – und weitergespielt, bis der Fall steht.
        await lauf.tippen('packung_los');
        lauf.pruefePackungLayout('$wo (Spielen)');
        var vergleich = 1;
        if (!imIntro) {
          vergleich = await lauf.spielenBis(
            bedingung,
            stufe: stufe,
            satzIntro: satzIntro,
            was: genau
                ? 'den feinsten Fall (50 ct gegen 1 €)'
                : 'die halbe Münze neben einem 1-€-Stück',
            wo: wo,
          );
        }
        final woFall = '$wo, Fall (Vergleich $vergleich)';
        if (genau) {
          lauf.pruefeFeinsterFall(wo: woFall);
        } else {
          lauf.pruefeHalbeMuenzeFall(wo: woFall);
        }
        lauf.pruefePackungVergleich(stufe, wo: woFall);
        lauf.pruefePackungOhneLesen(stufe: stufe, wo: woFall);
        lauf.pruefePackungLayout(woFall);
        await lauf.bilderAufloesen();
        await lauf.fotografieren(foto);

        // 3. Die teure Packung: Kosmos Satz passt zum Bild.
        final fall = genau
            ? lauf.pruefeFeinsterFall(wo: woFall)
            : (halbe: lauf.guenstigePackung(), ganze: lauf.teurePackung());
        await lauf.packungFalschTippen(wo: woFall);
        expect(
          lauf.zuletztGesprochen(),
          KosmoTexte.packungFalsch,
          reason:
              '$woFall: Kosmo sagt „${KosmoTexte.packungFalsch}“ – und das Bild '
              'zeigt genau das: in der ${fall.ganze} Packung ganze Münzen, in '
              'der ${fall.halbe} die halbe.',
        );
        expect(
          lauf.blasenText(),
          KosmoTexte.packungFalsch,
          reason: '$woFall: Derselbe Satz steht in der Blase.',
        );
        if (genau) {
          lauf.pruefeFeinsterFall(wo: '$woFall (Fehlversuch)');
        } else {
          lauf.pruefeHalbeMuenzeFall(wo: '$woFall (Fehlversuch)');
        }
        lauf.pruefePackungLayout('$woFall (Fehlversuch)');
        if (stufe.alter == 7) {
          await lauf.fotografieren('ap8-0-4-packung-falsch-hervorgehoben');
        }

        // 4. Die günstige Packung: Stern auf der Packung mit der halben Münze.
        await lauf.packungRichtigTippen(vergleich: vergleich, wo: woFall);
        expect(
          lauf.sternAufPackung(fall.halbe),
          isTrue,
          reason:
              '$woFall: Der Stern steht auf der ${fall.halbe} Packung – der mit '
              'der halben Münze (weniger Münze je Stück).',
        );
        lauf.pruefePackungLayout('$woFall (richtig)');
        await lauf.packungWeiterTippen(
          vergleich: vergleich,
          vergleiche: stufe.vergleiche,
          sterne: sterneFuerFehler(1),
          wo: woFall,
        );

        // 5. Die Runde zu Ende → Belohnung → „Weiter“ → Schnäppchen-Stern.
        for (var v = vergleich + 1; v <= stufe.vergleiche; v++) {
          lauf.pruefePackungVergleich(stufe, wo: '$wo, Vergleich $v');
          lauf.pruefePackungLayout('$wo, Vergleich $v');
          await lauf.packungRichtigTippen(
            vergleich: v,
            wo: '$wo, Vergleich $v',
          );
          lauf.pruefePackungLayout('$wo, Vergleich $v (richtig)');
          await lauf.packungWeiterTippen(
            vergleich: v,
            vergleiche: stufe.vergleiche,
            sterne: sterneFuerFehler(1),
            wo: '$wo, Vergleich $v',
          );
        }
        lauf.pruefePackungLayout(
          '$wo (Belohnung)',
          bereich: find.byKey(const Key('belohnung')),
        );
        await lauf.warteAufDatei(
          (d) => lauf.dateiPackung()?['geschafft'] == true,
          'Der geschaffte Fortschritt von Große oder kleine Packung',
        );
        await lauf.tippen('belohnung_weiter_button');
        await lauf.levelFeierWegWennDa();
        expect(
          find.text('Schnäppchen-Stern'),
          findsOneWidget,
          reason: '$wo: „Weiter“ führt zurück auf den Schnäppchen-Stern.',
        );
        expect(
          lauf.hakenDerKachel('packung'),
          isTrue,
          reason: '$wo: Die Packungs-Kachel trägt das Häkchen (Ort geschafft).',
        );
        lauf.pruefePackungLayout('$wo (Schnäppchen-Stern nach dem Spiel)');
        waechter.pruefen();
        expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      },
    );
  }

  // -------------------------------------------------------------------------
  // AK3: Auf dem Lenovo Tab M10 Plus (1920×1200 dp) derselbe Ablauf mit
  // Fehlversuch und Stern – in jeder Phase sind alle Touch-Ziele ≥ 48 dp,
  // treffbar, nichts überlappt.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK3: Kind (7 Jahre) auf dem Lenovo Tab M10 Plus (1920×1200 dp) in „Große oder kleine Packung“: Intro mit drei Fächern, große und kleine Packung mit derselben Ware als Stück-Symbolen und Münzen; nach „Los!“ die teure Packung (wackelt, beide Stückpreise hervorgehoben, Kosmo verweist ohne Vorwurf auf den Preis je Stück), die günstige Packung (Stern, „Weiter!“), Vergleich 2 und 3 mit der günstigen Packung, „Fertig!“ → Belohnung „Günstig gekauft!“ mit 2 Sternen; „Weiter“ → Schnäppchen-Stern mit Häkchen und 2 Sternen; in jeder Phase (Intro, Spielen, Fehlversuch, richtig, jeder Vergleich, Belohnung, Schnäppchen-Stern danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; keine Tastatur, jeder Knopf trägt ein Bild, kein Rechenausdruck',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = packungWerteJeStufe[0];
      final lauf = await packungOeffnen(
        tester,
        waechter,
        stufe.alter,
        physisch: Ap5Lauf.tabletGrossQuer,
        dpr: 1,
      );
      final wo = 'Packung, 7 Jahre, Lenovo';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;
      expect(
        lauf.bildschirm,
        Ap5Lauf.tabletGrossQuer,
        reason: '$wo: Der Ablauf läuft auf 1920×1200 dp.',
      );

      pruefeIntro(lauf, stufe, wo: wo);
      lauf.pruefePackungOhneLesen(stufe: stufe, wo: '$wo (Intro)');
      lauf.pruefePackungLayout('$wo (Intro)');

      await lauf.tippen('packung_los');
      lauf.pruefePackungLayout('$wo (Spielen)');
      await lauf.packungFalschTippen(wo: '$wo, Vergleich 1');
      lauf.pruefePackungLayout('$wo (Fehlversuch)');
      await lauf.packungRichtigTippen(vergleich: 1, wo: '$wo, Vergleich 1');
      lauf.pruefePackungLayout('$wo, Vergleich 1 (richtig)');
      await lauf.packungWeiterTippen(
        vergleich: 1,
        vergleiche: stufe.vergleiche,
        wo: '$wo, Vergleich 1',
      );
      for (var vergleich = 2; vergleich <= stufe.vergleiche; vergleich++) {
        lauf.pruefePackungVergleich(stufe, wo: '$wo, Vergleich $vergleich');
        lauf.pruefePackungLayout('$wo, Vergleich $vergleich');
        await lauf.packungRichtigTippen(
          vergleich: vergleich,
          wo: '$wo, Vergleich $vergleich',
        );
        lauf.pruefePackungLayout('$wo, Vergleich $vergleich (richtig)');
        await lauf.packungWeiterTippen(
          vergleich: vergleich,
          vergleiche: stufe.vergleiche,
          sterne: sterneFuerFehler(1),
          wo: '$wo, Vergleich $vergleich',
        );
      }
      lauf.pruefePackungLayout(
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
}
