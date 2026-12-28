import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';

import 'ui_kit.dart' show LayoutWaechter;
import 'welten_ap5_kit.dart';

/// Abnahme AP5 (Issue „Sechs neue Welten, Fortschritt je Welt, Raketenteile
/// und Schwierigkeit nach Alter“) – Weltenreihenfolge, Freischaltung und
/// gesperrte Planeten.
///
/// - AK1: „Die Planeten stehen in fester Reihenfolge: bisherige Welt,
///   Wunschmond, Brauchwas, Schnäppchen-Stern, Fleißstern, Zinsinsel,
///   Herzstern.“
///
/// Wer auf einem Platz der Planeten-Leiste steht, erschließen die Tests
/// allein aus dem, was ein Kind sieht und hört – nicht aus dem Schlüssel
/// der Karte:
///
/// - Die **bisherige Welt** zeigt beim Antippen ihre drei Orte (Geldstadt,
///   Einkaufsladen, Bank) und Kosmo begrüßt, wie bei der Ankunft (A8: Name
///   und Optik bleiben).
/// - Einen **gesperrten** Planeten verrät Kosmos Satz: Er nennt den
///   angetippten Planeten beim Namen (Entwurf: „{welt} ist noch
///   geschlossen.“).
/// - Einen **freien** Planeten stellt Kosmo mit seinem Intro vor (Entwurf:
///   „Willkommen auf dem Wunschmond!“ …), und er zeigt die Farbe des
///   Entwurfs (Abschnitt 5).
///
/// Gespielt wie von einem Kind auf den Ziel-Tablets (Fire HD 10 quer,
/// 1280×800 dp, und das große Tablet quer, 1920×1200 dp – die App läuft fest
/// im Querformat) – mit der echten App und der echten Datei-Persistenz in
/// einem echten Temporärverzeichnis als „Gerätespeicher“.
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium.
void main() {
  autoUpdateGoldenFiles = true;

  /// Prüft die Planeten-Karten der Leiste: genau [anzahl], in einer Reihe
  /// von links nach rechts, jede vollständig auf dem Bildschirm, ein
  /// Touch-Ziel ≥ 48 dp und ganz ohne Text.
  List<Element> pruefeReihe(Ap5Lauf lauf, {required int anzahl, required String wo}) {
    final karten = lauf.planeten();
    final bild = Offset.zero & lauf.bildschirm;
    expect(
      karten,
      hasLength(anzahl),
      reason:
          '$wo: Die Planeten-Leiste zeigt $anzahl Planeten nebeneinander '
          '(R2: „Sieben Welten in fester Reihenfolge“).',
    );
    final reihe = lauf.rechteck(karten.first).top;
    var rechts = -1.0;
    for (final (i, karte) in karten.indexed) {
      final stelle = i + 1;
      final rect = lauf.rechteck(karte);
      expect(
        rect.left,
        greaterThanOrEqualTo(rechts),
        reason:
            '$wo: Der Planet an Stelle $stelle steht rechts vom Planeten '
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
        reason:
            '$wo: Der Planet an Stelle $stelle ist vollständig zu sehen '
            '– auch gesperrte Planeten bleiben sichtbar (R2).',
      );
      expect(
        lauf.textAn(stelle),
        findsNothing,
        reason:
            '$wo: Auf dem Planeten an Stelle $stelle steht kein Text – er '
            'ist ohne Lesen zu erkennen.',
      );
    }
    return karten;
  }

  testWidgets(
    'AK1: Neues Kind (7) öffnet die Übersicht auf dem Fire HD 10: sieben Planeten stehen nebeneinander – ganz links die bisherige Welt mit Geldstadt, Einkaufsladen und Bank, danach von links nach rechts Wunschmond, Brauchwas, Schnäppchen-Stern, Fleißstern, Zinsinsel und Herzstern; Kosmo verrät beim Antippen jeden beim Namen, die sechs neuen sind noch zu',
    (tester) async {
      final lauf = Ap5Lauf.starten(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      await lauf.neuesKind(7);

      // 1. Sieben Planeten in einer Reihe, alle zu sehen, ohne Text. (Das
      //    Bildschirmfoto dieses Anfangs steht bei AK3, gleicher Bildschirm.)
      pruefeReihe(lauf, anzahl: 7, wo: 'Neues Kind in der Übersicht');
      // Was Kosmo bei der Ankunft sagt – der Satz der bisherigen Welt.
      final ankunft = lauf.zuletztGesprochen();

      // 2. Das Kind tippt die Planeten der Reihe nach an: Wer steht da?
      for (var stelle = 1; stelle <= 7; stelle++) {
        final zuvor = lauf.gesprochen.length;
        await lauf.planetAntippen(stelle);
        final satz = lauf.blasenText();
        expect(
          lauf.gesprochen.length,
          zuvor + 1,
          reason:
              'AK1: Kosmo reagiert auf das Antippen des Planeten an Stelle '
              '$stelle mit einem Satz.',
        );
        expect(
          lauf.zuletztGesprochen(),
          satz,
          reason:
              'AK1: Was Kosmo zum Planeten an Stelle $stelle sagt, steht '
              'auch in seiner Sprechblase.',
        );
        lauf.pruefeBlaseVollstaendig('Antippen Stelle $stelle');
        if (stelle == 1) {
          // Ganz links: die bisherige Welt – ihre drei Orte, ihre Begrüßung.
          for (final ort in Welt1Orte.alle) {
            expect(
              find.byKey(Key('ort_karte_$ort')),
              findsOneWidget,
              reason:
                  'AK1 (A8): An Stelle 1 steht die bisherige Welt – der Ort '
                  '„$ort“ ist zu sehen.',
            );
          }
          expect(
            satz,
            ankunft,
            reason:
                'AK1 (A8): Die bisherige Welt begrüßt wie bei der Ankunft – '
                'Name und Optik bleiben.',
          );
          expect(
            lauf.schlossAn(1),
            findsNothing,
            reason: 'AK1: Die bisherige Welt steht offen da.',
          );
          continue;
        }
        final name = planetenDerSpezifikation[stelle - 1].name;
        expect(
          satzNenntPlanet(satz, stelle),
          isTrue,
          reason:
              'AK1: An Stelle $stelle steht „$name“ – Kosmo nennt den '
              'angetippten Planeten beim Namen (Satz: „$satz“).',
        );
        expect(
          hinweisNenntNurDieseZahl(satz, 3),
          isTrue,
          reason:
              'AK1: „$name“ ist noch zu – Kosmo sagt, dass in der bisherigen '
              'Welt noch alle drei Orte fehlen (Satz: „$satz“).',
        );
        expect(
          lauf.schlossAn(stelle),
          findsOneWidget,
          reason: 'AK1: „$name“ trägt sein Schloss.',
        );
      }

      // 3. Nach den Tipps steht das Kind weiter in der bisherigen Welt.
      for (final ort in Welt1Orte.alle) {
        expect(
          find.byKey(Key('ort_karte_$ort')),
          findsOneWidget,
          reason:
              'AK1: Ein Tipp auf einen gesperrten Planeten lässt die '
              'bisherige Welt mit dem Ort „$ort“ stehen.',
        );
      }
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  testWidgets(
    'AK1: Kind, das alle sieben Welten geschafft hat (Spielstand auf dem Gerät), großes Tablet quer (1920×1200 dp): sieben Planeten stehen frei nebeneinander von links nach rechts, jeder neue in seiner Farbe aus dem Entwurf; tippt das Kind sie an, stellt Kosmo genau den Planeten vor, der dort steht – Wunschmond, Brauchwas, Schnäppchen-Stern, Fleißstern, Zinsinsel, Herzstern –, ganz links die bisherige Welt mit ihren drei Orten',
    (tester) async {
      final lauf = Ap5Lauf.starten(
        tester,
        physisch: Ap5Lauf.tabletGrossQuer,
        dpr: 1,
      );
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      lauf.hauptdateiSchreiben(
        lauf.standMitWelten(fertig: WeltId.values, alter: 8),
      );
      await lauf.bestandskindOeffnen(8);
      const wo = 'Alle Welten geschafft, großes Tablet quer';

      // 1. Sieben Planeten in einer Reihe – auch auf dem großen Tablet
      //    stehen alle sieben ohne Scrollen in der Leiste.
      pruefeReihe(lauf, anzahl: 7, wo: wo);
      for (var stelle = 1; stelle <= 7; stelle++) {
        expect(
          lauf.schlossAn(stelle),
          findsNothing,
          reason: '$wo: Kein Planet ist mehr gesperrt (Stelle $stelle).',
        );
      }

      // 2. Jeder neue Planet zeigt die Farbe des Entwurfs an seinem Platz.
      final bild = await lauf.bildaufnahme();
      for (var stelle = 2; stelle <= 7; stelle++) {
        final farbe = await lauf.scheibenFarbe(stelle, bild);
        final soll = bildpunkt(planetenDerSpezifikation[stelle - 1].farbe!);
        expect(
          farbAbstand(farbe, soll),
          lessThanOrEqualTo(6),
          reason:
              '$wo: An Stelle $stelle ist der Planet in seiner Farbe aus '
              'dem Entwurf (${hex(soll)}) zu sehen – gemessen ${hex(farbe)}.',
        );
      }
      await lauf.fotografieren('ap5-alle-planeten-frei-grosses-tablet');

      // 3. Das Kind tippt jeden Planeten an: Kosmo stellt den vor, der dort
      //    steht.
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
          reason: '$wo: Kosmo sagt, was in der Sprechblase steht ($stelle).',
        );
        expect(
          hinweisNenntNurDieseZahl(satz, 0),
          isTrue,
          reason:
              '$wo: Ein freier Planet bekommt keinen Sperr-Hinweis '
              '(Satz: „$satz“).',
        );
        if (stelle == 1) {
          for (final ort in Welt1Orte.alle) {
            expect(
              find.byKey(Key('ort_karte_$ort')),
              findsOneWidget,
              reason:
                  '$wo: Ganz links steht die bisherige Welt – der Ort '
                  '„$ort“ ist zu sehen.',
            );
          }
          continue;
        }
        final name = planetenDerSpezifikation[stelle - 1].name;
        expect(
          satz.startsWith('Willkommen'),
          isTrue,
          reason: '$wo: Kosmo begrüßt zur freien Welt an Stelle $stelle.',
        );
        expect(
          satz.contains(name),
          isTrue,
          reason:
              '$wo (AK1): An Stelle $stelle steht „$name“ – Kosmo stellt '
              'ihn vor (Satz: „$satz“).',
        );
      }
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );
}
