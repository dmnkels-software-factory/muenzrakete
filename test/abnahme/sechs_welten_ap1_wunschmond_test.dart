import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';

import 'ui_kit.dart'
    show LayoutWaechter, pruefeBedienbarkeit, pruefeKeineUeberlappung;
import 'sechs_welten_ap1_kit.dart';
import 'welten_ap5_kit.dart';

/// Abnahme AP1 (Issue „Sechs neue Welten mit 18 Minispielen“) – Wunschmond
/// betreten: die ersten drei Akzeptanzkriterien des Pakets.
///
/// - AK1: „Mit einem bestehenden Spielstand, der nur Fortschritt in der
///   ersten Welt enthält, zeigt die Übersicht die sieben Planeten in fester
///   Reihenfolge (bestehende Welt, Wunschmond, Brauchwas, Schnäppchen-Stern,
///   Fleißstern, Zinsinsel, Herzstern); gesperrte Planeten sind sichtbar,
///   erkennbar gesperrt und nennen kindgerecht, was noch fehlt; Sterne und
///   Fortschritt der ersten Welt bleiben unverändert erhalten.“
/// - AK2: „Sind alle Orte der ersten Welt mindestens einmal geschafft, wird
///   der Wunschmond freigeschaltet und ist betretbar; er zeigt drei Orte
///   ohne Lesen erkennbar.“
/// - AK3: „Kosmo stellt den Wunschmond per Sprachausgabe vor.“
///
/// Wer auf einem Platz der Planeten-Leiste steht, erschließen die Tests
/// allein aus dem, was ein Kind sieht und hört – nicht aus dem Schlüssel der
/// Karte: die bisherige Welt zeigt ihre drei Orte, Kosmo nennt jeden
/// gesperrten Planeten beim Namen und den freien Wunschmond mit „Willkommen“
/// (Entwurf Abschnitt 4).
///
/// Gespielt wie von einem Kind auf dem Fire HD 10 quer (1280×800 dp) – mit
/// der echten App und der echten Datei-Persistenz in einem echten
/// Temporärverzeichnis als „Gerätespeicher“.
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium. Namen „ap1-0-1-…“ bis „ap1-0-3-…“ (mit
/// „ap1-0-4-…“ bis „ap1-0-8-…“ in der Eisdiele-Datei): Die Ziffern sortieren
/// in der alphabetischen Bildausgabe der Factory vor den Bildern früherer
/// Pakete („ap1-0-garderobe-…“, „ap1-00a-…“), damit die Fotos dieses
/// Pakets sichtbar sind.
void main() {
  autoUpdateGoldenFiles = true;

  /// Prüft die Planeten-Karten der Leiste: genau sieben, in einer Reihe von
  /// links nach rechts, jede vollständig auf dem Bildschirm, mindestens
  /// 48 dp groß und ohne Text.
  void pruefeSiebenPlaneten(Ap5Lauf lauf, {required String wo}) {
    final karten = lauf.planeten();
    final bild = Offset.zero & lauf.bildschirm;
    expect(
      karten,
      hasLength(7),
      reason: '$wo: Die Planeten-Leiste zeigt sieben Planeten nebeneinander.',
    );
    final reihe = lauf.rechteck(karten.first).top;
    var rechts = -1.0;
    for (final (i, karte) in karten.indexed) {
      final stelle = i + 1;
      final rect = lauf.rechteck(karte);
      expect(
        rect.left,
        greaterThanOrEqualTo(rechts),
        reason: '$wo: Der Planet an Stelle $stelle steht rechts vom Planeten '
            'davor (Leiste von links nach rechts).',
      );
      rechts = rect.right;
      expect(
        rect.top,
        closeTo(reihe, 0.5),
        reason: '$wo: Alle Planeten stehen in einer Reihe ($stelle).',
      );
      expect(
        rect.width,
        greaterThanOrEqualTo(48),
        reason: '$wo: Der Planet an Stelle $stelle ist mindestens 48 dp breit.',
      );
      expect(
        rect.height,
        greaterThanOrEqualTo(48),
        reason: '$wo: Der Planet an Stelle $stelle ist mindestens 48 dp hoch.',
      );
      expect(
        bild.contains(rect.topLeft) && bild.contains(rect.bottomRight),
        isTrue,
        reason: '$wo: Der Planet an Stelle $stelle ist vollständig zu sehen '
            '– auch gesperrte Planeten bleiben sichtbar.',
      );
      expect(
        lauf.textAn(stelle),
        findsNothing,
        reason: '$wo: Auf dem Planeten an Stelle $stelle steht kein Text.',
      );
    }
  }

  /// Die geschafften Orte der ersten Welt in der Datei auf dem „Gerät“ mit
  /// ihrer besten Sternzahl.
  Map<String, int> dateiErsteWelt(Ap5Lauf lauf) {
    final fortschritt = lauf.hauptdateiLesen()!['fortschritt'];
    if (fortschritt is! Map) return const {};
    final eintraege = fortschritt[WeltId.welt1.name];
    if (eintraege is! Map) return const {};
    return {
      for (final MapEntry(:key, :value) in eintraege.entries)
        if (value is Map && value['geschafft'] == true)
          key.toString(): value['sterne'] as int,
    };
  }

  /// Welten, die in der Datei einen Fortschritts-Eintrag haben.
  Set<String> dateiWelten(Ap5Lauf lauf) {
    final fortschritt = lauf.hauptdateiLesen()!['fortschritt'];
    if (fortschritt is! Map) return const {};
    return fortschritt.keys.map((k) => k.toString()).toSet();
  }

  /// Die Spiel-Screens der Orte (`ort_screen_<ort>`), die gerade stehen –
  /// einer, wenn ein Minispiel offen ist, keiner auf dem Welt-Screen.
  Finder spielScreens() => find.byWidgetPredicate(
    (w) =>
        w.key is ValueKey<String> &&
        (w.key as ValueKey<String>).value.startsWith('ort_screen_'),
  );

  testWidgets(
    'AK1: Bestandskind mit einem Spielstand, der nur Fortschritt in der ersten Welt enthält (Geldstadt mit 3 und Einkaufsladen mit 2 Sternen geschafft, Bank offen, 7 Sterne, 130 XP, 3,40 €), öffnet die aktualisierte App auf dem Fire HD 10: Die Übersicht zeigt sieben Planeten nebeneinander in fester Reihenfolge – ganz links die bisherige Welt mit Geldstadt, Einkaufsladen und Bank, dann Wunschmond, Brauchwas, Schnäppchen-Stern, Fleißstern, Zinsinsel, Herzstern; die sechs neuen sind sichtbar und gesperrt (Schloss), und Kosmo sagt beim Antippen kindgerecht jeden beim Namen und was noch fehlt (hier noch einen Ort); die 7 Sterne im HUD und die Häkchen an Geldstadt und Einkaufsladen sind unverändert – auch in der Datei auf dem Gerät und nach einem Neustart',
    (tester) async {
      final lauf = Ap5Lauf.starten(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      lauf.hauptdateiSchreiben(
        standNurErsteWelt(
          alter: 9,
          ersteWelt: const {Welt1Orte.geldstadt: 3, Welt1Orte.einkaufsladen: 2},
          sterne: 7,
          xp: 130,
          taschengeldCent: 340,
        ),
      );
      expect(
        lauf.hauptdateiLesen()!['fortschritt'],
        {WeltId.welt1.name: anything},
        reason: 'Vorab: Der Spielstand enthält nur Fortschritt in der '
            'ersten Welt.',
      );
      await lauf.bestandskindOeffnen(9);
      const wo = 'Bestandskind mit erster Welt in der Übersicht';

      // 1. Sieben Planeten in fester Reihenfolge, alle zu sehen.
      pruefeSiebenPlaneten(lauf, wo: wo);
      final ankunft = lauf.zuletztGesprochen();
      await lauf.fotografieren('ap1-0-1-uebersicht-sieben-planeten-bestandskind');

      // 2. Sterne und Fortschritt der ersten Welt: unverändert.
      expect(lauf.hudSterne(), 7, reason: '$wo: Das HUD zeigt die 7 Sterne.');
      expect(
        lauf.hakenDerKachel(Welt1Orte.geldstadt),
        isTrue,
        reason: '$wo: Die Geldstadt trägt weiter ihr Häkchen.',
      );
      expect(
        lauf.sterneDerKachel(Welt1Orte.geldstadt),
        3,
        reason: '$wo: Die Geldstadt zeigt weiter 3 Sterne.',
      );
      expect(
        lauf.hakenDerKachel(Welt1Orte.einkaufsladen),
        isTrue,
        reason: '$wo: Der Einkaufsladen trägt weiter sein Häkchen.',
      );
      expect(
        lauf.sterneDerKachel(Welt1Orte.einkaufsladen),
        2,
        reason: '$wo: Der Einkaufsladen zeigt weiter 2 Sterne.',
      );
      expect(
        lauf.hakenDerKachel(Welt1Orte.bank),
        isFalse,
        reason: '$wo: Die Bank ist weiter offen (kein Häkchen).',
      );

      // 3. Reihenfolge, Sperrung und kindgerechter Hinweis: Das Kind tippt
      //    die Planeten der Reihe nach an.
      for (var stelle = 1; stelle <= 7; stelle++) {
        final zuvor = lauf.gesprochen.length;
        await lauf.planetAntippen(stelle);
        final satz = lauf.blasenText();
        expect(
          lauf.gesprochen.length,
          zuvor + 1,
          reason: '$wo: Kosmo reagiert auf Stelle $stelle mit einem Satz.',
        );
        expect(
          lauf.zuletztGesprochen(),
          satz,
          reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht.',
        );
        lauf.pruefeBlaseVollstaendig('$wo, Stelle $stelle');
        if (stelle == 1) {
          // Ganz links: die bisherige Welt – ihre drei Orte, ihre Begrüßung.
          for (final ort in Welt1Orte.alle) {
            expect(
              find.byKey(Key('ort_karte_$ort')),
              findsOneWidget,
              reason: '$wo (Stelle 1): Die bisherige Welt zeigt den Ort '
                  '„$ort“.',
            );
          }
          expect(
            satz,
            ankunft,
            reason: '$wo (Stelle 1): Die bisherige Welt begrüßt wie bei der '
                'Ankunft – Name und Optik bleiben.',
          );
          expect(
            lauf.schlossAn(1),
            findsNothing,
            reason: '$wo (Stelle 1): Die bisherige Welt steht offen da.',
          );
          continue;
        }
        final name = planetenDerSpezifikation[stelle - 1].name;
        expect(
          satzNenntPlanet(satz, stelle),
          isTrue,
          reason: '$wo: An Stelle $stelle steht „$name“ – Kosmo nennt den '
              'angetippten Planeten beim Namen (Satz: „$satz“).',
        );
        expect(
          lauf.schlossAn(stelle),
          findsOneWidget,
          reason: '$wo: „$name“ ist erkennbar gesperrt (Schloss).',
        );
        expect(
          hinweisNenntNurDieseZahl(satz, 1),
          isTrue,
          reason: '$wo: „$name“ ist noch zu – Kosmo sagt, dass in der '
              'bisherigen Welt noch genau ein Ort fehlt (Satz: „$satz“).',
        );
        expect(
          hinweisNenntAktuelleWelt(satz, aktuelleWelt: 1),
          isTrue,
          reason: '$wo: Der Hinweis nennt die Welt, an der noch etwas fehlt '
              '(Satz: „$satz“).',
        );
        expect(
          hinweisIstSauber(satz),
          isTrue,
          reason: '$wo: Der Hinweis ist kindgerecht (Satz: „$satz“).',
        );
        if (stelle == 2) {
          await lauf.fotografieren('ap1-0-2-wunschmond-gesperrt-hinweis');
        }
      }
      for (final ort in Welt1Orte.alle) {
        expect(
          find.byKey(Key('ort_karte_$ort')),
          findsOneWidget,
          reason: '$wo: Ein Tipp auf einen gesperrten Planeten lässt die '
              'bisherige Welt mit dem Ort „$ort“ stehen.',
        );
      }
      expect(
        lauf.hudSterne(),
        7,
        reason: '$wo: Nach den Tipps zeigt das HUD weiter die 7 Sterne.',
      );
      expect(
        lauf.hakenDerKachel(Welt1Orte.geldstadt),
        isTrue,
        reason: '$wo: Nach den Tipps trägt die Geldstadt weiter ihr Häkchen.',
      );

      // 4. Die Datei auf dem Gerät: Sterne und Fortschritt unverändert,
      //    kein Eintrag für eine neue Welt.
      final datei = lauf.hauptdateiLesen()!;
      expect(datei['sterne'], 7, reason: '$wo: Die Datei zählt weiter 7 Sterne.');
      expect(datei['xp'], 130, reason: '$wo: Die Datei zählt weiter 130 XP.');
      expect(
        datei['taschengeldCent'],
        340,
        reason: '$wo: Die Datei führt weiter 3,40 € Taschengeld.',
      );
      expect(
        dateiErsteWelt(lauf),
        const {Welt1Orte.geldstadt: 3, Welt1Orte.einkaufsladen: 2},
        reason: '$wo: Der Fortschritt der ersten Welt steht unverändert in '
            'der Datei.',
      );
      expect(
        dateiWelten(lauf),
        {WeltId.welt1.name},
        reason: '$wo: Keine neue Welt hat einen Fortschritts-Eintrag '
            'bekommen.',
      );

      // 5. Neustart: alles so geblieben.
      await lauf.appOeffnen();
      expect(
        find.byKey(const Key('alters_abfrage_screen')),
        findsNothing,
        reason: '$wo: Mit Alter im Spielstand startet die App direkt.',
      );
      pruefeSiebenPlaneten(lauf, wo: 'Nach dem Neustart');
      expect(lauf.hudSterne(), 7, reason: 'Nach dem Neustart: 7 Sterne.');
      expect(
        lauf.hakenDerKachel(Welt1Orte.geldstadt) &&
            lauf.hakenDerKachel(Welt1Orte.einkaufsladen) &&
            !lauf.hakenDerKachel(Welt1Orte.bank),
        isTrue,
        reason: 'Nach dem Neustart: Geldstadt und Einkaufsladen mit Häkchen, '
            'Bank offen.',
      );
      for (var stelle = 2; stelle <= 7; stelle++) {
        expect(
          lauf.schlossAn(stelle),
          findsOneWidget,
          reason: 'Nach dem Neustart: Der Planet an Stelle $stelle ist '
              'weiter gesperrt.',
        );
      }
      expect(
        dateiErsteWelt(lauf),
        const {Welt1Orte.geldstadt: 3, Welt1Orte.einkaufsladen: 2},
        reason: 'Nach dem Neustart: Der Fortschritt der ersten Welt steht '
            'unverändert in der Datei.',
      );
      expect(
        lauf.hauptdateiLesen()!['sterne'],
        7,
        reason: 'Nach dem Neustart: Die Datei zählt weiter 7 Sterne.',
      );
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  testWidgets(
    'AK2: Kind, das alle drei Orte der ersten Welt mindestens einmal geschafft hat (Spielstand auf dem Gerät), öffnet die Übersicht auf dem Fire HD 10: Der Wunschmond ist freigeschaltet (kein Schloss) und betretbar – tippt das Kind ihn an, zeigt er drei Orte als große Kacheln mit Bildern (Eisdiele, Sparschwein-Rennen, Wunschliste), jede vollständig sichtbar, treffbar, ≥ 48 dp, nichts überlappt; die Eisdiele und das Sparschwein-Rennen sind offen (kein Schloss, nicht abgedunkelt) und öffnen sich auf einen Tipp, die Wunschliste ist ohne Lesen als noch zu erkennbar (abgedunkelt mit Schloss), und ihr Tipp führt nicht hinein, sondern Kosmo sagt kindgerecht, dass hier noch zu ist; die fünf Planeten hinter dem Wunschmond bleiben gesperrt',
    (tester) async {
      final lauf = Ap5Lauf.starten(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      lauf.hauptdateiSchreiben(
        lauf.standMitWelten(fertig: [WeltId.welt1], alter: 8),
      );
      await lauf.bestandskindOeffnen(8);
      const wo = 'Erste Welt geschafft';

      // 1. Freigeschaltet: nur der Wunschmond, die fünf dahinter nicht.
      expect(
        lauf.schlossAn(2),
        findsNothing,
        reason: '$wo: Der Wunschmond trägt kein Schloss.',
      );
      for (var stelle = 3; stelle <= 7; stelle++) {
        expect(
          lauf.schlossAn(stelle),
          findsOneWidget,
          reason: '$wo: Der Planet an Stelle $stelle bleibt gesperrt.',
        );
      }

      // 2. Betreten: Kosmo antwortet, der Name steht da, drei Orte.
      final satz = await lauf.wunschmondBetreten(wo: wo);
      expect(
        satz,
        contains('Wunschmond'),
        reason: '$wo: Kosmo spricht über den Wunschmond (Satz: „$satz“).',
      );
      await lauf.bilderAufloesen();
      final bildschirm = Offset.zero & lauf.bildschirm;
      final bilderJeOrt = <String, Set<String>>{};
      for (final ort in wunschmondOrte) {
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
        var assetPfade = <String>{};
        for (final element in find
            .descendant(
              of: find.descendant(
                of: kachel,
                matching: find.byKey(const Key('kachel_grafik')),
              ),
              matching: find.byType(Image),
            )
            .evaluate()) {
          final image = element.widget as Image;
          final anbieter = image.image;
          if (anbieter is AssetImage) assetPfade.add(anbieter.assetName);
        }
        bilderJeOrt[ort] = assetPfade;
        expect(
          assetPfade,
          isNotEmpty,
          reason: '$wo: Die Kachel „$ort“ trägt ein Bild – der Ort ist ohne '
              'Lesen zu erkennen.',
        );
      }
      for (final a in wunschmondOrte) {
        for (final b in wunschmondOrte) {
          if (a == b) continue;
          expect(
            bilderJeOrt[a]!.intersection(bilderJeOrt[b]!).isEmpty,
            isTrue,
            reason: '$wo: „$a“ und „$b“ zeigen verschiedene Bilder – die drei '
                'Orte sind ohne Lesen unterscheidbar.',
          );
        }
      }
      // Bedienbarkeit der Übersicht mit den drei neuen Kacheln.
      pruefeBedienbarkeit(tester);
      pruefeKeineUeberlappung(tester);
      // Name mit „ap1-0-1-…“ bis „ap1-0-8-…“: Die Ziffern sortieren in der
      // alphabetischen Bildausgabe der Factory vor den „ap1-0-garderobe-…“-
      // und „ap1-00a-…“-Bildern früherer Pakete, damit die Fotos dieses
      // Pakets (höchstens 12 werden gezeigt) sichtbar sind.
      await lauf.fotografieren('ap1-0-3-wunschmond-betreten-drei-orte');

      // 3. Ohne Lesen erkennbar, was offen und was noch zu ist.
      double abdunklung(String ort) => tester
          .widget<Opacity>(
            find.descendant(
              of: lauf.ortKachel(ort),
              matching: find.byType(Opacity),
            ).first,
          )
          .opacity;
      // Offen sind die Eisdiele und – seit AP2 – das Sparschwein-Rennen; nur
      // die Wunschliste (AP3) ist noch zu.
      for (final ort in const ['eisdiele', 'sparschweinRennen']) {
        expect(
          find.descendant(
            of: lauf.ortKachel(ort),
            matching: find.byKey(const Key('ort_schloss')),
          ),
          findsNothing,
          reason: '$wo: „$ort“ ist offen – kein Schloss.',
        );
        expect(abdunklung(ort), 1.0, reason: '$wo: „$ort“ ist nicht abgedunkelt.');
      }
      for (final ort in const ['wunschliste']) {
        expect(
          find.descendant(
            of: lauf.ortKachel(ort),
            matching: find.byKey(const Key('ort_schloss')),
          ),
          findsOneWidget,
          reason: '$wo: „$ort“ trägt ein Schloss – ohne Lesen als noch zu '
              'erkennbar.',
        );
        expect(
          abdunklung(ort),
          lessThan(0.8),
          reason: '$wo: „$ort“ ist abgedunkelt (erkennbar gesperrt).',
        );
      }

      // 4. Ein Tipp auf einen noch zugeordneten Ort führt nicht hinein;
      //    Kosmo sagt kindgerecht, dass hier noch zu ist.
      final zuvor = lauf.gesprochen.length;
      await lauf.tippen('ort_karte_wunschliste');
      final hinweis = lauf.blasenText();
      expect(
        lauf.gesprochen.length,
        zuvor + 1,
        reason: '$wo: Kosmo antwortet auf den Tipp mit einem Satz.',
      );
      expect(
        lauf.zuletztGesprochen(),
        hinweis,
        reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht.',
      );
      expect(
        hinweis.toLowerCase(),
        contains('noch'),
        reason: '$wo: Kosmo sagt kindgerecht, dass dieser Ort noch nicht '
            'spielbar ist (Satz: „$hinweis“).',
      );
      expect(
        hinweisIstSauber(hinweis),
        isTrue,
        reason: '$wo: Der Hinweis ist ohne Vorwurf (Satz: „$hinweis“).',
      );
      lauf.pruefeBlaseVollstaendig(wo);
      expect(
        spielScreens(),
        findsNothing,
        reason: '$wo: Der Tipp hat kein Spiel geöffnet.',
      );
      for (final ort in wunschmondOrte) {
        expect(
          lauf.ortKachel(ort),
          findsOneWidget,
          reason: '$wo: Nach dem Tipp stehen die drei Orte weiter da ($ort).',
        );
      }

      // 5. Die Eisdiele und das Sparschwein-Rennen öffnen sich; der
      //    Zurück-Pfeil führt jeweils zurück zu den drei Orten.
      await lauf.eisdieleOeffnen(wo: wo);
      await lauf.tippen('spiel_zurueck_button');
      expect(
        find.text('Wunschmond'),
        findsOneWidget,
        reason: '$wo: Nach der Eisdiele steht das Kind weiter auf dem Wunschmond.',
      );
      await lauf.tippen('ort_karte_sparschweinRennen');
      expect(
        find.byKey(const Key('ort_screen_sparschweinRennen')),
        findsOneWidget,
        reason: '$wo: Ein Tipp auf das Sparschwein-Rennen öffnet das Spiel '
            '(seit AP2 spielbar).',
      );
      await lauf.tippen('spiel_zurueck_button');
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: '$wo: Der Pfeil führt zurück in die Übersicht.',
      );
      expect(
        find.text('Wunschmond'),
        findsOneWidget,
        reason: '$wo: Zurück steht das Kind weiter auf dem Wunschmond.',
      );
      expect(
        lauf.ortKachel('eisdiele'),
        findsOneWidget,
        reason: '$wo: Die drei Orte sind weiter zu sehen.',
      );
      expect(
        spielScreens(),
        findsNothing,
        reason: '$wo: Kein Minispiel ist mehr offen.',
      );
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  testWidgets(
    'AK3: Kind, das die erste Welt geschafft hat, betritt den Wunschmond: Kosmo stellt ihn per Sprachausgabe vor – beim Antippen des Planeten spricht Kosmo einen neuen Satz, der in der Sprechblase steht, mit „Willkommen“ beginnt und den Wunschmond beim Namen nennt, kein Sperr-Hinweis; ein Tipp auf die Sprechblase liest ihn erneut vor, und nach einem Neustart stellt Kosmo den Wunschmond wieder vor',
    (tester) async {
      final lauf = Ap5Lauf.starten(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      lauf.hauptdateiSchreiben(
        lauf.standMitWelten(fertig: [WeltId.welt1], alter: 8),
      );
      await lauf.bestandskindOeffnen(8);
      const wo = 'Wunschmond betreten';

      // Vorher hat Kosmo noch nichts über den Wunschmond gesagt.
      expect(
        lauf.gesprochen.any((s) => s.contains('Wunschmond')),
        isFalse,
        reason: '$wo: Vor dem Betreten hat Kosmo den Wunschmond noch nicht '
            'vorgestellt.',
      );

      // 1. Betreten: Kosmo stellt den Wunschmond vor – gesprochen und in der
      //    Blase.
      final satz = await lauf.wunschmondBetreten(wo: wo);
      expect(
        satz.startsWith('Willkommen'),
        isTrue,
        reason: '$wo: Kosmo begrüßt zur neuen Welt (Satz: „$satz“).',
      );
      expect(
        satz,
        contains('Wunschmond'),
        reason: '$wo: Kosmo nennt den Wunschmond beim Namen (Satz: „$satz“).',
      );
      expect(
        satz.contains('noch geschlossen') || genannteFehlendeOrte(satz) > 0,
        isFalse,
        reason: '$wo: Kein Sperr-Hinweis – der Wunschmond ist frei (Satz: '
            '„$satz“).',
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

      // 2. Ein Tipp auf die Sprechblase liest den Satz erneut vor.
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

      // 3. Neustart: Kosmo stellt den Wunschmond wieder vor.
      await lauf.appOeffnen();
      final satzNachNeustart = await lauf.wunschmondBetreten(wo: 'Nach dem Neustart');
      expect(
        satzNachNeustart,
        satz,
        reason: 'Nach dem Neustart stellt Kosmo den Wunschmond wieder vor '
            '(derselbe Satz).',
      );
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );
}
