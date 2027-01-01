import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/muenz_reihe.dart';

import 'ui_kit.dart' show LayoutWaechter;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap6_kit.dart' show sterneFuerFehler;
import 'sechs_welten_ap7_kit.dart';
import 'welten_ap5_kit.dart';

/// Abnahme AP7 (Issue „Sechs neue Welten mit 18 Minispielen“) – Schnäppchen-
/// Stern betreten und zwei Läden vergleichen: die Akzeptanzkriterien des
/// Pakets.
///
/// - AK1: „Der Schnäppchen-Stern ist nach Freischaltung betretbar und zeigt
///   drei Orte ohne Lesen erkennbar.“
/// - AK2: „Kosmo stellt den Schnäppchen-Stern per Sprachausgabe vor.“
/// - AK3: „Das Kind vergleicht zwei Läden mit gleicher Ware und findet per
///   Bildern heraus, wo es günstiger ist; das Spiel ist ohne Lesen spielbar.“
/// - AK4: „Preise und Preisunterschiede richten sich nach der Altersstufe
///   (Tabelle 1).“
/// - AK5: „Die in diesem Paket neuen Bildschirme haben Touch-Ziele ≥ 48 dp und
///   keine Überlappungen.“
///
/// Gespielt wie von einem Kind auf dem Fire HD 10 quer (1280×800 dp) – ein
/// Ablauf auf dem Lenovo Tab M10 Plus (1920×1200 dp) – mit der echten App und
/// der echten Datei-Persistenz in einem echten Temporärverzeichnis als
/// „Gerätespeicher“. Gelesen wird nur, was auf dem Bildschirm steht: die
/// Preise als Münz-Reihen der beiden Läden (wo weniger Münzen liegen, ist es
/// günstiger – so findet das Kind den Laden, zählend), die Ware als Bild in
/// beiden Läden, der Stern auf dem Laden und im Fortschritts-Chip, der
/// goldene Rand der Preiskarten nach einem Fehlversuch, das Wackeln des
/// getippten Ladens, Kosmos Sätze über die Sprachausgabe. Die Maße (Zahl der
/// Vergleiche, Preisbereich, Mindest-Unterschied) kommen aus Tabelle 1 der
/// Spezifikation ([zweiLaedenWerteJeStufe]).
///
/// Tabelle 1 nennt vier Stufen, die App hat drei Altersstufen (6–7, 8–9,
/// 10 Jahre): Geprüft werden die Spalten 1–3 auf diese Stufen – die vierte
/// Spalte hat in der App keine Entsprechung (wie in AP1 bis AP6).
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium. Namen „ap7-0-1-…“ bis „ap7-0-8-…“ – das
/// „0“ stellt sie in der Sichtprüfung vor Bilder früherer Issues desselben
/// Paket-Kürzels („ap7-…“), damit die neuen Schnäppchen-Stern-Screens sichtbar
/// sind.
void main() {
  autoUpdateGoldenFiles = true;

  /// Öffnet die App mit erster Welt, Wunschmond und Brauchwas geschafft (der
  /// Schnäppchen-Stern ist freigeschaltet), betritt den Schnäppchen-Stern und
  /// öffnet „Zwei Läden“ – ein Kind von [alter] Jahren vor dem Spiel, auf dem
  /// Tablet [physisch] bei [dpr] (Standard Fire HD 10 quer).
  Future<Ap5Lauf> zweiLaedenOeffnen(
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
    await lauf.schnaepchenSternBetreten(
      wo: 'Zwei Läden öffnen ($alter Jahre)',
    );
    await lauf.zweiLaedenOeffnen(wo: 'Zwei Läden öffnen ($alter Jahre)');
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

  /// Prüft die Preise des laufenden Vergleichs – gelesen als Münz-Reihen der
  /// beiden Läden – gegen Tabelle 1: beide Preise im Preisbereich der Stufe,
  /// verschieden, mit mindestens dem Mindest-Unterschied; bis Stufe 2 lauter
  /// 1-€-Stücke ohne Ziffer (gezählt, nicht gerechnet) und der Unterschied
  /// ein ganzer Euro; ab Stufe 3 die Standard-Stückelung in 50-ct-Schritten
  /// mit der Ziffer des Betrags daneben. Liefert die Seiten des günstigeren
  /// und des teureren Ladens.
  ({String guenstig, String teuer}) pruefePreise(
    Ap5Lauf lauf,
    ZweiLaedenStufeWerte stufe, {
    required String wo,
  }) {
    final preise = {for (final s in ladenSeiten) s: lauf.preisAn(s)};
    for (final s in ladenSeiten) {
      final p = preise[s]!;
      expect(
        p.cent,
        greaterThanOrEqualTo(stufe.minCent),
        reason:
            '$wo: Der Preis im $s Laden ist mindestens 1 € (Tabelle 1, '
            '${stufe.alter} Jahre; gelesen: ${p.stuecke}).',
      );
      expect(
        p.cent,
        lessThanOrEqualTo(stufe.maxCent),
        reason:
            '$wo: Der Preis im $s Laden ist höchstens ${stufe.maxCent ~/ 100} € '
            '(Tabelle 1, ${stufe.alter} Jahre; gelesen: ${p.stuecke}).',
      );
      if (stufe.einEuroStuecke) {
        expect(
          p.stuecke,
          everyElement(100),
          reason:
              '$wo: Der Preis im $s Laden besteht aus 1-€-Stücken – das Kind '
              'zählt sie (Tabelle 1: bis Stufe 2 ganze Euro; gelesen: '
              '${p.stuecke}).',
        );
        expect(
          p.ziffer,
          isNull,
          reason:
              '$wo: Neben den Münzen im $s Laden steht keine Ziffer – bis '
              'Stufe 2 wird gezählt, nicht gelesen (gelesen: ${p.ziffer}).',
        );
      } else {
        expect(
          p.cent % 50,
          0,
          reason:
              '$wo: Der Preis im $s Laden liegt in 50-ct-Schritten (Tabelle 1 '
              'ab Stufe 3; gelesen: ${p.cent} Cent).',
        );
        expect(
          p.ziffer,
          MuenzReihe.kurz(p.cent),
          reason:
              '$wo: Ab Stufe 3 steht die Ziffer „${MuenzReihe.kurz(p.cent)}“ '
              'neben den Münzen im $s Laden (gelesen: ${p.ziffer}).',
        );
      }
    }
    final rot = preise['rot']!.cent;
    final blau = preise['blau']!.cent;
    expect(
      rot,
      isNot(blau),
      reason: '$wo: Die beiden Läden verlangen verschiedene Preise ($rot / $blau).',
    );
    final unterschied = (rot - blau).abs();
    expect(
      unterschied,
      greaterThanOrEqualTo(stufe.minUnterschiedCent),
      reason:
          '$wo: Der Preisunterschied beträgt mindestens '
          '${stufe.minUnterschiedCent} Cent (Tabelle 1, ${stufe.alter} Jahre; '
          'gelesen: $unterschied Cent).',
    );
    if (stufe.einEuroStuecke) {
      expect(
        unterschied % 100,
        0,
        reason:
            '$wo: Der Preisunterschied ist ein ganzer Euro (Tabelle 1: bis '
            'Stufe 2 Unterschied ≥ 1 € in ganzen Euro; gelesen: $unterschied Cent).',
      );
    }
    return (guenstig: rot < blau ? 'rot' : 'blau', teuer: rot < blau ? 'blau' : 'rot');
  }

  /// Das Intro von „Zwei Läden“ mit den Werten der Stufe: Kosmo sagt die
  /// Regel per Sprachausgabe (gesprochen wie in der Blase, mit „Läden“,
  /// „billig“ und „Münzen“, kindgerecht), die Waren-Reihe hat so viele Fächer
  /// wie Vergleiche mit paarweise verschiedenen Waren als Bildern und keinem
  /// Stern, der Fortschritts-Chip so viele leere Sterne, in beiden Läden steht
  /// dieselbe Ware wie im ersten Fach als Bild, die Preise folgen Tabelle 1,
  /// die Läden lassen sich noch nicht antippen, „Los!“ steht da, kein Weiter,
  /// keine Belohnung. Liefert Kosmos Satz.
  String pruefeIntro(
    Ap5Lauf lauf,
    ZweiLaedenStufeWerte stufe, {
    required String wo,
  }) {
    expect(
      lauf.sichtbar('ort_screen_zweiLaeden'),
      isTrue,
      reason: '$wo: „Zwei Läden“ steht auf dem Bildschirm.',
    );
    expect(
      lauf.sichtbar('zweiLaeden_los'),
      isTrue,
      reason: '$wo: „Los!“ steht da.',
    );
    expect(
      lauf.sichtbar('zweiLaeden_weiter'),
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
      contains('läden'),
      reason: '$wo: Kosmo sagt, dass beide Läden dasselbe verkaufen („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      contains('billig'),
      reason: '$wo: Kosmo sagt, wo es billiger ist („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      contains('münz'),
      reason: '$wo: Kosmo sagt die Regel – den Laden mit weniger Münzen '
          'antippen („$satz“).',
    );
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Erklärung ist kindgerecht.',
    );
    lauf.pruefeBlaseVollstaendig(wo);
    expect(
      lauf.warenFaecher(),
      stufe.vergleiche,
      reason:
          '$wo: Die Waren-Reihe hat ${stufe.vergleiche} Fächer – so viele '
          'Vergleiche (Tabelle 1, ${stufe.alter} Jahre).',
    );
    final waren = [for (var i = 0; i < stufe.vergleiche; i++) lauf.wareImFach(i)];
    expect(
      waren.toSet(),
      hasLength(stufe.vergleiche),
      reason: '$wo: Jeder Vergleich bringt eine andere Ware (gelesen: $waren).',
    );
    for (var i = 0; i < stufe.vergleiche; i++) {
      expect(
        lauf.fachMitStern(i),
        isFalse,
        reason: '$wo: Das Fach $i hat noch keinen Stern.',
      );
    }
    expect(
      lauf.fortschrittSterne(),
      stufe.vergleiche,
      reason: '$wo: Der Fortschritts-Chip zeigt ${stufe.vergleiche} Sterne.',
    );
    expect(
      lauf.fortschrittVoll(),
      0,
      reason: '$wo: Noch ist nichts gelöst – alle Sterne leer.',
    );
    for (final s in ladenSeiten) {
      expect(
        lauf.wareImLaden(s),
        {waren[0]},
        reason:
            '$wo: Im $s Laden steht die Ware des ersten Vergleichs als Bild – '
            'in beiden Läden dieselbe.',
      );
      expect(
        lauf.ladenWaehlbar(s),
        isFalse,
        reason: '$wo: Im Intro lässt sich der $s Laden nicht antippen.',
      );
      expect(
        lauf.sternAufLaden(s),
        isFalse,
        reason: '$wo: Kein Stern auf dem $s Laden.',
      );
    }
    pruefePreise(lauf, stufe, wo: wo);
    return satz;
  }

  /// Schließt die Belohnung mit „Weiter“ und prüft, dass das Kind auf dem
  /// Schnäppchen-Stern steht, die Zwei-Läden-Kachel Häkchen und [sterne]
  /// Sterne trägt, das HUD die Sterne zählt und der Fortschritt in der Datei
  /// auf dem Gerät steht; „Große oder kleine Packung“ ist seit AP8 offen
  /// (kein Schloss), aber hier noch nicht geschafft, der „Angebots-Detektiv“
  /// bleibt noch zu, der Fleißstern gesperrt. [weitereSterne]: Sterne früherer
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
      find.byKey(const Key('ort_screen_zweiLaeden')),
      findsNothing,
      reason: '$wo: „Weiter“ verlässt „Zwei Läden“.',
    );
    expect(
      find.text('Schnäppchen-Stern'),
      findsOneWidget,
      reason: '$wo: „Weiter“ führt zurück auf den Schnäppchen-Stern.',
    );
    await lauf.levelFeierWegWennDa();
    expect(
      lauf.hakenDerKachel('zweiLaeden'),
      isTrue,
      reason:
          '$wo: Die Kachel „Zwei Läden“ trägt das Häkchen (Ort geschafft).',
    );
    expect(
      lauf.sterneDerKachel('zweiLaeden'),
      sterne,
      reason: '$wo: Die Kachel „Zwei Läden“ zeigt $sterne Sterne.',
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
          lauf.dateiZweiLaeden()?['geschafft'] == true &&
          lauf.dateiZweiLaeden()?['sterne'] == sterne,
      'Der geschaffte Fortschritt von Zwei Läden',
    );
    expect(
      lauf.dateiZweiLaeden(),
      {'geschafft': true, 'sterne': sterne},
      reason:
          '$wo: Die Datei auf dem Gerät hält den Ort mit $sterne Sternen fest.',
    );
    for (final ort in const ['packung', 'angebotsDetektiv']) {
      expect(
        lauf.hakenDerKachel(ort),
        isFalse,
        reason: '$wo: „$ort“ ist noch nicht geschafft.',
      );
    }
    // „Große oder kleine Packung“ ist seit AP8 spielbar: offen, kein Schloss
    // (die Abnahme von AP8 spielt es); der Angebots-Detektiv bleibt noch zu.
    expect(
      gesperrt(lauf, 'packung'),
      isFalse,
      reason:
          '$wo: „Große oder kleine Packung“ ist seit AP8 offen – kein Schloss.',
    );
    expect(
      gesperrt(lauf, 'angebotsDetektiv'),
      isTrue,
      reason: '$wo: „Angebots-Detektiv“ ist noch zu – mit Schloss erkennbar.',
    );
    expect(
      lauf.schlossAn(5),
      findsOneWidget,
      reason: '$wo: Der Fleißstern bleibt gesperrt – der Schnäppchen-Stern ist '
          'noch nicht abgeschlossen.',
    );
    lauf.pruefeZweiLaedenLayout('$wo (Schnäppchen-Stern nach dem Spiel)');
  }

  // -------------------------------------------------------------------------
  // AK1/AK2: Schnäppchen-Stern betreten, drei Orte ohne Lesen erkennbar,
  //          Kosmo stellt ihn per Sprachausgabe vor.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK1/AK2: Kind (7 Jahre) mit geschafftem Brauchwas öffnet die App auf dem Fire HD 10: Der Schnäppchen-Stern trägt kein Schloss (die drei Planeten dahinter bleiben gesperrt); das Kind tippt ihn an – Kosmo stellt ihn per Sprachausgabe vor (ein Satz, gesprochen wie in der Blase, beginnt mit „Willkommen“, nennt den Schnäppchen-Stern, kein Sperr-Hinweis, kindgerecht), unter der Planeten-Reihe steht „Schnäppchen-Stern“; drei Orts-Kacheln (Zwei Läden, Große oder kleine Packung, Angebots-Detektiv) mit paarweise verschiedenen Bildern, jede vollständig sichtbar, treffbar, ≥ 48 dp, nichts überlappt; „Zwei Läden“ ist offen (kein Schloss, nicht abgedunkelt) und öffnet sich auf einen Tipp, der Zurück-Pfeil führt zurück; ein Tipp auf die Sprechblase liest die Vorstellung erneut vor; „Große oder kleine Packung“ ist seit AP8 offen (kein Schloss, nicht abgedunkelt, noch kein Häkchen); der Angebots-Detektiv ist ohne Lesen als „noch zu“ erkennbar (Schloss, abgedunkelt) – ein Tipp sagt Kosmo kindgerecht, dass hier noch zu ist, und öffnet kein Spiel; ein Tipp auf den gesperrten Fleißstern sagt kindgerecht, dass auf dem Schnäppchen-Stern noch drei Orte fehlen, und die drei Kacheln bleiben stehen; nach einem Neustart stellt Kosmo den Schnäppchen-Stern wieder vor',
    (tester) async {
      final waechter = LayoutWaechter();
      final lauf = Ap5Lauf.starten(tester);
      addTearDown(waechter.stoppen);
      lauf.hauptdateiSchreiben(
        lauf.standMitWelten(
          fertig: const [WeltId.welt1, WeltId.wunschmond, WeltId.brauchwas],
          alter: 7,
        ),
      );
      await lauf.bestandskindOeffnen(7);
      const wo = 'Schnäppchen-Stern betreten, 7 Jahre';

      // 1. Betreten: Kosmo stellt den Schnäppchen-Stern vor – gesprochen und
      //    in der Blase.
      final satz = await lauf.schnaepchenSternBetreten(wo: wo);
      expect(
        satz.startsWith('Willkommen'),
        isTrue,
        reason: '$wo: Kosmo begrüßt zur neuen Welt (Satz: „$satz“).',
      );
      expect(
        satz,
        contains('Schnäppchen-Stern'),
        reason:
            '$wo: Kosmo nennt den Schnäppchen-Stern beim Namen (Satz: „$satz“).',
      );
      expect(
        satz.contains('noch geschlossen') || genannteFehlendeOrte(satz) > 0,
        isFalse,
        reason:
            '$wo: Kein Sperr-Hinweis – der Schnäppchen-Stern ist frei (Satz: „$satz“).',
      );
      expect(
        hinweisIstSauber(satz),
        isTrue,
        reason: '$wo: Der Satz ist kindgerecht (Satz: „$satz“).',
      );
      expect(
        lauf.sprache.hatGesprochen(satz),
        isTrue,
        reason: '$wo: Der Satz ist an die Sprachausgabe gegangen.',
      );
      lauf.pruefeBlaseVollstaendig(wo);

      // 2. Drei Orte als Kacheln mit Bildern – ohne Lesen unterscheidbar.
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
              '$wo: Die Kachel „$ort“ trägt ein Bild – der Ort ist ohne '
              'Lesen zu erkennen.',
        );
        bilderJeOrt[ort] = pfade;
      }
      for (final a in schnaepchenSternOrte) {
        for (final b in schnaepchenSternOrte) {
          if (a == b) continue;
          expect(
            bilderJeOrt[a]!.intersection(bilderJeOrt[b]!),
            isEmpty,
            reason:
                '$wo: „$a“ und „$b“ zeigen verschiedene Bilder – die drei '
                'Orte sind ohne Lesen unterscheidbar.',
          );
        }
      }
      lauf.pruefeZweiLaedenLayout(wo);
      await lauf.fotografieren('ap7-0-1-schnaepchenstern-betreten-drei-orte');

      // 3. Ein Tipp auf die Blase liest die Vorstellung erneut vor.
      final zuvor = lauf.gesprochen.length;
      await lauf.tippen('companion_vorlesen');
      expect(
        lauf.gesprochen.length,
        zuvor + 1,
        reason: '$wo: Der Tipp auf die Blase lässt Kosmo noch einmal sprechen.',
      );
      expect(
        lauf.zuletztGesprochen(),
        satz,
        reason: '$wo: Erneut wird die Vorstellung vorgelesen.',
      );

      // 4. „Zwei Läden“ ist offen und öffnet sich; der Pfeil führt zurück.
      expect(
        gesperrt(lauf, 'zweiLaeden'),
        isFalse,
        reason: '$wo: „Zwei Läden“ ist offen – kein Schloss.',
      );
      expect(
        abdunklung(lauf, 'zweiLaeden'),
        1.0,
        reason: '$wo: „Zwei Läden“ ist nicht abgedunkelt.',
      );
      expect(
        lauf.hakenDerKachel('zweiLaeden'),
        isFalse,
        reason: '$wo: Der Ort ist noch nicht geschafft.',
      );
      await lauf.zweiLaedenOeffnen(wo: wo);
      await lauf.tippen('spiel_zurueck_button');
      expect(
        find.text('Schnäppchen-Stern'),
        findsOneWidget,
        reason: '$wo: Nach dem Spiel steht das Kind weiter auf dem Schnäppchen-Stern.',
      );
      expect(
        spielScreens(),
        findsNothing,
        reason: '$wo: Kein Spiel ist mehr offen.',
      );

      // 5. „Große oder kleine Packung“ ist seit AP8 offen (kein Schloss, nicht
      //    abgedunkelt, noch kein Häkchen – die Abnahme von AP8 spielt es);
      //    der Angebots-Detektiv ist ohne Lesen als „noch zu“ erkennbar –
      //    Schloss, abgedunkelt; ein Tipp sagt Kosmo kindgerecht und öffnet
      //    kein Spiel.
      expect(
        gesperrt(lauf, 'packung'),
        isFalse,
        reason: '$wo: „Große oder kleine Packung“ trägt kein Schloss – seit AP8 offen.',
      );
      expect(
        abdunklung(lauf, 'packung'),
        1.0,
        reason: '$wo: „Große oder kleine Packung“ ist nicht abgedunkelt.',
      );
      expect(
        lauf.hakenDerKachel('packung'),
        isFalse,
        reason: '$wo: „Große oder kleine Packung“ ist noch nicht geschafft.',
      );
      for (final ort in const ['angebotsDetektiv']) {
        expect(
          gesperrt(lauf, ort),
          isTrue,
          reason: '$wo: „$ort“ trägt das Schloss – ohne Lesen als noch zu erkennbar.',
        );
        expect(
          abdunklung(lauf, ort) < 1.0,
          isTrue,
          reason: '$wo: „$ort“ ist abgedunkelt wie gesperrt.',
        );
        final zuvorOrt = lauf.gesprochen.length;
        await tester.tap(lauf.ortKachel(ort));
        await tester.pumpAndSettle();
        expect(
          lauf.gesprochen.length,
          zuvorOrt + 1,
          reason: '$wo: Kosmo reagiert auf den Tipp auf „$ort“ mit einem Satz.',
        );
        expect(
          lauf.zuletztGesprochen(),
          lauf.blasenText(),
          reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht.',
        );
        final hinweis = lauf.zuletztGesprochen();
        expect(
          hinweisIstSauber(hinweis),
          isTrue,
          reason: '$wo: Kosmos Satz ist kindgerecht („$hinweis“).',
        );
        expect(
          hinweis.toLowerCase(),
          contains('noch'),
          reason:
              '$wo: Kosmo sagt, dass „$ort“ noch nicht fertig ist („$hinweis“).',
        );
        expect(
          spielScreens(),
          findsNothing,
          reason: '$wo: Der Tipp auf den noch-zu-Ort öffnet kein Spiel.',
        );
        expect(
          find.text('Schnäppchen-Stern'),
          findsOneWidget,
          reason: '$wo: Das Kind steht weiter auf dem Schnäppchen-Stern.',
        );
        lauf.pruefeZweiLaedenLayout('$wo (nach dem Tipp auf „$ort“)');
        await lauf.fotografieren('ap7-0-8-schnaepchenstern-ort-noch-zu-hinweis');
      }

      // 6. Der gesperrte Fleißstern: Kosmo sagt kindgerecht, was noch fehlt
      //    – auf dem Schnäppchen-Stern noch drei Orte; die Kacheln bleiben.
      final zuvorSperre = lauf.gesprochen.length;
      await lauf.planetAntippen(5);
      final sperrHinweis = lauf.blasenText();
      expect(
        lauf.gesprochen.length,
        zuvorSperre + 1,
        reason: '$wo: Kosmo reagiert auf den Tipp auf den Fleißstern mit einem Satz.',
      );
      expect(
        lauf.zuletztGesprochen(),
        sperrHinweis,
        reason: '$wo: Kosmo sagt den Hinweis per Sprachausgabe („$sperrHinweis“).',
      );
      expect(
        satzNenntPlanet(sperrHinweis, 5),
        isTrue,
        reason: '$wo: Kosmo nennt den Fleißstern beim Namen („$sperrHinweis“).',
      );
      expect(
        hinweisNenntFehlendeOrte(sperrHinweis, 3),
        isTrue,
        reason:
            '$wo: Kosmo sagt, dass noch drei Orte fehlen („$sperrHinweis“).',
      );
      expect(
        hinweisNenntAktuelleWelt(sperrHinweis, aktuelleWelt: 4),
        isTrue,
        reason:
            '$wo: Der Hinweis nennt den Schnäppchen-Stern – die Welt, an der '
            'noch etwas fehlt („$sperrHinweis“).',
      );
      expect(
        hinweisIstSauber(sperrHinweis),
        isTrue,
        reason: '$wo: Der Hinweis ist kindgerecht („$sperrHinweis“).',
      );
      lauf.pruefeBlaseVollstaendig('$wo (Fleißstern)');
      for (final ort in schnaepchenSternOrte) {
        expect(
          lauf.ortKachel(ort),
          findsOneWidget,
          reason: '$wo: Nach dem Tipp auf den gesperrten Fleißstern bleibt der '
              'Schnäppchen-Stern mit dem Ort „$ort“ stehen.',
        );
      }
      expect(
        lauf.schlossAn(5),
        findsOneWidget,
        reason: '$wo: Der Fleißstern trägt weiter das Schloss.',
      );
      lauf.pruefeZweiLaedenLayout('$wo (nach dem Tipp auf den Fleißstern)');

      // 7. Neustart: Kosmo stellt den Schnäppchen-Stern wieder vor.
      await lauf.appOeffnen();
      expect(
        lauf.schlossAn(4),
        findsNothing,
        reason: 'Nach dem Neustart: Der Schnäppchen-Stern ist weiter frei.',
      );
      final satzNachNeustart = await lauf.schnaepchenSternBetreten(
        wo: 'Nach dem Neustart',
      );
      expect(
        satzNachNeustart,
        satz,
        reason:
            'Nach dem Neustart stellt Kosmo den Schnäppchen-Stern wieder vor '
            '(derselbe Satz).',
      );
      for (final ort in schnaepchenSternOrte) {
        expect(
          lauf.ortKachel(ort),
          findsOneWidget,
          reason: 'Nach dem Neustart: Der Schnäppchen-Stern zeigt den Ort „$ort“.',
        );
      }
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // -------------------------------------------------------------------------
  // AK3: Der ganze Ablauf von „Zwei Läden“ – zwei Läden, gleiche Ware, per
  //      Bildern (Münzen zählen) den günstigeren finden; ohne Lesen.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK3: Kind (7 Jahre) auf dem Fire HD 10 betritt den Schnäppchen-Stern und tippt „Zwei Läden“ an: Kosmo sagt per Sprachausgabe die Regel („Beide Läden verkaufen dasselbe. Wo ist es billiger? …“), ein roter und ein blauer Laden als Bilder mit derselben Ware als Bild, die Preise als Münz-Reihen ohne Ziffer, drei Fächer mit drei verschiedenen Waren, drei leere Sterne im Fortschritt, „Los!“; im Intro lässt sich kein Laden antippen; nach „Los!“ sind die Läden wählbar (Kosmo schweigt); das Kind tippt den teureren Laden: er wackelt, beide Preise bekommen den goldenen Rand, kein Stern, kein Weiter, derselbe Vergleich bleibt, Kosmo ruft ohne Vorwurf zum Zählen der Münzen auf; dann der günstigere Laden (weniger Münzen): ein Stern springt auf, der Fortschritt zählt, Kosmo lobt, „Weiter!“ (Pfeil); „Weiter!“ → neuer Vergleich mit anderer Ware in beiden Läden, Kosmo schweigt; der günstigere Laden, „Weiter!“; der dritte Vergleich, der günstigere Laden → „Fertig!“ (Haken statt Pfeil) → Belohnung „Schnäppchen gefunden!“ mit dem Laden-Bild und 2 Sternen (ein Fehlversuch), Kosmo jubelt; „Nochmal“ legt ein neues Spiel auf (gleich im Spiel, alle Sterne leer, Kosmo sagt die Regel); die zweite Runde ohne Fehlversuch → 3 Sterne; „Weiter“ führt zum Schnäppchen-Stern: Die Kachel „Zwei Läden“ trägt Häkchen und 3 Sterne, das HUD zählt 5 Sterne, der Fortschritt steht in der Datei und überlebt einen Neustart (Angebots-Detektiv noch zu, der Fleißstern gesperrt); keine Tastatur, jeder Knopf trägt ein Bild, die Preise ohne Text; in jeder Phase sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = zweiLaedenWerteJeStufe[0];
      final lauf = await zweiLaedenOeffnen(tester, waechter, stufe.alter);
      const wo = 'Zwei Läden, 7 Jahre';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

      // 1. Intro: Kosmo erklärt, Läden mit Ware und Münzen, „Los!“.
      final satzIntro = pruefeIntro(lauf, stufe, wo: wo);
      lauf.pruefeZweiLaedenOhneLesen(stufe: stufe, wo: '$wo (Intro)');
      lauf.pruefeZweiLaedenLayout('$wo (Intro)');
      await lauf.fotografieren('ap7-0-2-zwei-laeden-intro');

      // Im Intro lässt sich noch nichts wählen.
      final guenstigIntro = lauf.guenstigeSeite();
      final zuvorIntro = lauf.gesprochen.length;
      await tester.tap(lauf.laden(guenstigIntro));
      await tester.pumpAndSettle();
      expect(
        lauf.sternAufLaden(guenstigIntro),
        isFalse,
        reason: '$wo: Vor „Los!“ passiert nichts – kein Stern.',
      );
      expect(
        lauf.gesprochen.length,
        zuvorIntro,
        reason: '$wo: Kosmo sagt vor „Los!“ nichts Neues.',
      );
      expect(
        lauf.sichtbar('zweiLaeden_weiter'),
        isFalse,
        reason: '$wo: Vor „Los!“ gibt es kein Weiter.',
      );

      // 2. „Los!“: Die Läden sind wählbar, Kosmo schweigt, kein Weiter.
      final zuvorLos = lauf.gesprochen.length;
      await lauf.tippen('zweiLaeden_los');
      expect(
        lauf.sichtbar('zweiLaeden_los'),
        isFalse,
        reason: '$wo: „Los!“ ist weg.',
      );
      expect(
        lauf.sichtbar('zweiLaeden_weiter'),
        isFalse,
        reason: '$wo: Vor der Wahl gibt es kein Weiter.',
      );
      expect(
        lauf.gesprochen.length,
        zuvorLos,
        reason: '$wo: Kosmo hat beim Start keinen neuen Satz gesagt.',
      );
      for (final s in ladenSeiten) {
        expect(
          lauf.ladenWaehlbar(s),
          isTrue,
          reason: '$wo: Der $s Laden ist jetzt wählbar.',
        );
      }
      lauf.pruefeZweiLaedenOhneLesen(stufe: stufe, wo: '$wo (Spielen)');
      lauf.pruefeZweiLaedenLayout('$wo (Spielen)');

      // 3. Vergleich 1 – der teure Laden: wackelt, Preise hervorgehoben,
      //    Kosmo ruft zum Zählen auf; derselbe Vergleich bleibt.
      await lauf.falschTippen(wo: '$wo, Vergleich 1');
      lauf.pruefeZweiLaedenOhneLesen(stufe: stufe, wo: '$wo (Fehlversuch)');
      lauf.pruefeZweiLaedenLayout('$wo (Fehlversuch)');
      await lauf.fotografieren('ap7-0-3-zwei-laeden-falsch-hervorgehoben');

      // 4. Vergleich 1 – der günstige Laden: Stern, Fortschritt, Kosmo lobt.
      await lauf.richtigTippen(vergleich: 1, wo: '$wo, Vergleich 1');
      lauf.pruefeZweiLaedenOhneLesen(stufe: stufe, wo: '$wo (richtig)');
      lauf.pruefeZweiLaedenLayout('$wo (richtig)');
      await lauf.fotografieren('ap7-0-4-zwei-laeden-richtig-stern');

      // 5. „Weiter!“ → Vergleich 2: andere Ware, Kosmo schweigt.
      await lauf.weiterTippen(
        vergleich: 1,
        vergleiche: stufe.vergleiche,
        wo: '$wo, Vergleich 1',
      );
      pruefePreise(lauf, stufe, wo: '$wo, Vergleich 2');
      lauf.pruefeZweiLaedenLayout('$wo, Vergleich 2');

      // 6. Vergleich 2 – der günstige Laden, „Weiter!“ → Vergleich 3.
      await lauf.richtigTippen(vergleich: 2, wo: '$wo, Vergleich 2');
      lauf.pruefeZweiLaedenLayout('$wo, Vergleich 2 (richtig)');
      await lauf.weiterTippen(
        vergleich: 2,
        vergleiche: stufe.vergleiche,
        wo: '$wo, Vergleich 2',
      );
      pruefePreise(lauf, stufe, wo: '$wo, Vergleich 3');
      lauf.pruefeZweiLaedenLayout('$wo, Vergleich 3');

      // 7. Vergleich 3 (der letzte) – der günstige Laden → „Fertig!“ →
      //    Belohnung mit 2 Sternen (ein Fehlversuch).
      await lauf.richtigTippen(vergleich: 3, wo: '$wo, Vergleich 3');
      lauf.pruefeZweiLaedenLayout('$wo, Vergleich 3 (richtig)');
      await lauf.weiterTippen(
        vergleich: 3,
        vergleiche: stufe.vergleiche,
        sterne: sterneFuerFehler(1),
        wo: '$wo, Vergleich 3',
      );
      await lauf.warteAufDatei(
        (d) =>
            lauf.dateiZweiLaeden()?['geschafft'] == true &&
            lauf.dateiZweiLaeden()?['sterne'] == 2,
        'Der geschaffte Fortschritt von Zwei Läden (erste Runde, 2 Sterne)',
      );
      lauf.pruefeZweiLaedenLayout(
        '$wo (Belohnung)',
        bereich: find.byKey(const Key('belohnung')),
      );
      await lauf.fotografieren('ap7-0-5-zwei-laeden-belohnung');

      // 8. „Nochmal“: ein neues Spiel – gleich im Spiel, alle Sterne leer,
      //    Kosmo sagt die Regel.
      const wo2 = '$wo (zweite Runde)';
      await lauf.nochmalTippen(
        vergleiche: stufe.vergleiche,
        satzIntro: satzIntro,
        wo: wo2,
      );
      lauf.pruefeZweiLaedenOhneLesen(stufe: stufe, wo: wo2);
      lauf.pruefeZweiLaedenLayout('$wo2 (Nochmal)');

      // 9. Die zweite Runde ohne Fehlversuch → 3 Sterne.
      for (var vergleich = 1; vergleich <= stufe.vergleiche; vergleich++) {
        pruefePreise(lauf, stufe, wo: '$wo2, Vergleich $vergleich');
        lauf.pruefeZweiLaedenLayout('$wo2, Vergleich $vergleich');
        await lauf.richtigTippen(vergleich: vergleich, wo: '$wo2, Vergleich $vergleich');
        lauf.pruefeZweiLaedenLayout('$wo2, Vergleich $vergleich (richtig)');
        await lauf.weiterTippen(
          vergleich: vergleich,
          vergleiche: stufe.vergleiche,
          sterne: sterneFuerFehler(0),
          wo: '$wo2, Vergleich $vergleich',
        );
      }
      await lauf.warteAufDatei(
        (d) =>
            lauf.dateiZweiLaeden()?['geschafft'] == true &&
            lauf.dateiZweiLaeden()?['sterne'] == 3,
        'Der geschaffte Fortschritt von Zwei Läden (zweite Runde, 3 Sterne)',
      );
      lauf.pruefeZweiLaedenLayout(
        '$wo2 (Belohnung)',
        bereich: find.byKey(const Key('belohnung')),
      );

      // 10. „Weiter“ → Schnäppchen-Stern: Häkchen und 3 Sterne, HUD, Datei;
      //     Angebots-Detektiv noch zu, der Fleißstern gesperrt.
      await weiterZurKachel(
        lauf,
        sterne: 3,
        hudSterneDavor: hudSterneDavor,
        weitereSterne: 2,
        wo: wo2,
      );
      await lauf.fotografieren('ap7-0-6-schnaepchenstern-zwei-laeden-haken');

      // 11. Neustart: Der Fortschritt bleibt.
      await lauf.appOeffnen();
      expect(
        lauf.schlossAn(4),
        findsNothing,
        reason: 'Nach dem Neustart: Der Schnäppchen-Stern ist frei.',
      );
      await lauf.schnaepchenSternBetreten(wo: 'Nach dem Neustart');
      expect(
        lauf.hakenDerKachel('zweiLaeden'),
        isTrue,
        reason:
            'Nach dem Neustart: Die Kachel „Zwei Läden“ trägt ihr Häkchen weiter.',
      );
      expect(
        lauf.sterneDerKachel('zweiLaeden'),
        3,
        reason: 'Nach dem Neustart: Die Kachel „Zwei Läden“ zeigt weiter 3 Sterne.',
      );
      expect(
        lauf.dateiZweiLaeden(),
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
      lauf.pruefeZweiLaedenLayout('Nach dem Neustart (Schnäppchen-Stern)');
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // -------------------------------------------------------------------------
  // AK4/AK5: Werte je Altersstufe – ein Kind von 7, 9 und 10 Jahren (die
  // drei Altersstufen der App) spielt dieselbe Runde: Zahl der Vergleiche,
  // Preisbereich und Mindest-Unterschied nach Tabelle 1 – bis Stufe 2
  // 1-€-Stücke ohne Ziffer, ab Stufe 3 Ziffern daneben; in jeder Phase sind
  // alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt.
  // -------------------------------------------------------------------------

  for (final stufe in zweiLaedenWerteJeStufe) {
    testWidgets(
      'AK4/AK5: Kind (${stufe.alter} Jahre) auf dem Fire HD 10 öffnet „Zwei Läden“: ${stufe.vergleiche} Fächer mit Waren als Bildern, ${stufe.vergleiche} leere Sterne im Fortschritt, in beiden Läden dieselbe Ware als Bild, die Preise als ${stufe.einEuroStuecke ? '1-€-Stücke ohne Ziffer (1–${stufe.maxCent ~/ 100} €, Unterschied mindestens 1 €)' : 'Münzen in 50-ct-Schritten mit Ziffer daneben (1–${stufe.maxCent ~/ 100} €, Unterschied mindestens 50 ct)'}; nach „Los!“ im ersten Vergleich der teure Laden (wackelt, beide Preise hervorgehoben, Kosmo ruft zum Zählen auf), dann der günstige Laden (Stern, Kosmo lobt, „Weiter!“); die Vergleiche 2 bis ${stufe.vergleiche} mit dem günstigen Laden – jeder Vergleich mit Preisen nach Tabelle 1; „Fertig!“ → Belohnung „Schnäppchen gefunden!“ mit 2 Sternen (ein Fehlversuch), Kosmo jubelt; „Weiter“ → die Kachel „Zwei Läden“ trägt Häkchen und 2 Sterne, das HUD zählt sie, die Datei hält den Ort; in jeder Phase (Intro, Spielen, Fehlversuch, richtig, jeder Vergleich, Belohnung, Schnäppchen-Stern danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; keine Tastatur, jeder Knopf trägt ein Bild',
      (tester) async {
        final waechter = LayoutWaechter();
        final lauf = await zweiLaedenOeffnen(tester, waechter, stufe.alter);
        final wo = 'Zwei Läden, ${stufe.alter} Jahre';
        final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

        // 1. Intro mit den Werten der Stufe.
        pruefeIntro(lauf, stufe, wo: wo);
        lauf.pruefeZweiLaedenOhneLesen(stufe: stufe, wo: '$wo (Intro)');
        lauf.pruefeZweiLaedenLayout('$wo (Intro)');
        if (stufe.mitZiffer) {
          await lauf.fotografieren('ap7-0-7-zwei-laeden-stufe-10-ziffern');
        }

        // 2. „Los!“ – Vergleich 1 mit dem teuren Laden (ein Fehlversuch).
        await lauf.tippen('zweiLaeden_los');
        lauf.pruefeZweiLaedenLayout('$wo (Spielen)');
        await lauf.falschTippen(wo: '$wo, Vergleich 1');
        lauf.pruefeZweiLaedenLayout('$wo (Fehlversuch)');
        await lauf.richtigTippen(vergleich: 1, wo: '$wo, Vergleich 1');
        lauf.pruefeZweiLaedenLayout('$wo, Vergleich 1 (richtig)');
        await lauf.weiterTippen(
          vergleich: 1,
          vergleiche: stufe.vergleiche,
          wo: '$wo, Vergleich 1',
        );

        // 3. Die Vergleiche 2 bis Ende mit dem günstigen Laden.
        for (var vergleich = 2; vergleich <= stufe.vergleiche; vergleich++) {
          pruefePreise(lauf, stufe, wo: '$wo, Vergleich $vergleich');
          lauf.pruefeZweiLaedenLayout('$wo, Vergleich $vergleich');
          await lauf.richtigTippen(vergleich: vergleich, wo: '$wo, Vergleich $vergleich');
          lauf.pruefeZweiLaedenLayout('$wo, Vergleich $vergleich (richtig)');
          await lauf.weiterTippen(
            vergleich: vergleich,
            vergleiche: stufe.vergleiche,
            sterne: sterneFuerFehler(1),
            wo: '$wo, Vergleich $vergleich',
          );
        }
        await lauf.warteAufDatei(
          (d) =>
              lauf.dateiZweiLaeden()?['geschafft'] == true &&
              lauf.dateiZweiLaeden()?['sterne'] == 2,
          'Der geschaffte Fortschritt von Zwei Läden',
        );
        lauf.pruefeZweiLaedenLayout(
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
  // AK5: Auf dem Lenovo Tab M10 Plus (1920×1200 dp) derselbe Ablauf mit
  // Fehlversuch und Stern – in jeder Phase sind alle Touch-Ziele ≥ 48 dp,
  // treffbar, nichts überlappt.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK5: Kind (7 Jahre) auf dem Lenovo Tab M10 Plus (1920×1200 dp) in „Zwei Läden“: Intro mit drei Fächern, zwei Läden mit derselben Ware und Münzen; nach „Los!“ der teure Laden (wackelt, beide Preise hervorgehoben, Kosmo ruft zum Zählen auf), der günstige Laden (Stern, „Weiter!“), Vergleich 2 und 3 mit dem günstigen Laden, „Fertig!“ → Belohnung „Schnäppchen gefunden!“ mit 2 Sternen; „Weiter“ → Schnäppchen-Stern mit Häkchen und 2 Sternen; in jeder Phase (Intro, Spielen, Fehlversuch, richtig, jeder Vergleich, Belohnung, Schnäppchen-Stern danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; keine Tastatur, jeder Knopf trägt ein Bild',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = zweiLaedenWerteJeStufe[0];
      final lauf = await zweiLaedenOeffnen(
        tester,
        waechter,
        stufe.alter,
        physisch: Ap5Lauf.tabletGrossQuer,
        dpr: 1,
      );
      final wo = 'Zwei Läden, 7 Jahre, Lenovo';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;
      expect(
        lauf.bildschirm,
        Ap5Lauf.tabletGrossQuer,
        reason: '$wo: Der Ablauf läuft auf 1920×1200 dp.',
      );

      pruefeIntro(lauf, stufe, wo: wo);
      lauf.pruefeZweiLaedenOhneLesen(stufe: stufe, wo: '$wo (Intro)');
      lauf.pruefeZweiLaedenLayout('$wo (Intro)');

      await lauf.tippen('zweiLaeden_los');
      lauf.pruefeZweiLaedenLayout('$wo (Spielen)');
      await lauf.falschTippen(wo: '$wo, Vergleich 1');
      lauf.pruefeZweiLaedenLayout('$wo (Fehlversuch)');
      await lauf.richtigTippen(vergleich: 1, wo: '$wo, Vergleich 1');
      lauf.pruefeZweiLaedenLayout('$wo, Vergleich 1 (richtig)');
      await lauf.weiterTippen(
        vergleich: 1,
        vergleiche: stufe.vergleiche,
        wo: '$wo, Vergleich 1',
      );
      for (var vergleich = 2; vergleich <= stufe.vergleiche; vergleich++) {
        pruefePreise(lauf, stufe, wo: '$wo, Vergleich $vergleich');
        lauf.pruefeZweiLaedenLayout('$wo, Vergleich $vergleich');
        await lauf.richtigTippen(vergleich: vergleich, wo: '$wo, Vergleich $vergleich');
        lauf.pruefeZweiLaedenLayout('$wo, Vergleich $vergleich (richtig)');
        await lauf.weiterTippen(
          vergleich: vergleich,
          vergleiche: stufe.vergleiche,
          sterne: sterneFuerFehler(1),
          wo: '$wo, Vergleich $vergleich',
        );
      }
      lauf.pruefeZweiLaedenLayout(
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
