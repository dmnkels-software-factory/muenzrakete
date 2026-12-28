import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/core/services/asset_sound.dart';
import 'package:muenzrakete/core/services/sound.dart';

import 'helfer/klangerzeugung.dart';
import 'helfer/ton_bild.dart';
import 'helfer/wav_analyse.dart';

/// Abnahme „Töne überarbeiten“ – AP3: Hinweis als gedämpftes Marimba-Duett
/// (AK3.1–AK3.4).
///
/// Gespielter Ablauf wie ein Kind ihn erlebt: In der Garderobe tippt es ein
/// noch gesperrtes Outfit-Teil an → Kosmo erklärt freundlich, wie das Teil
/// freikommt → die App spielt `SoundEffekt.hinweis` → `AssetSoundService`
/// nimmt dazu `sounds/hinweis.wav` – genau die Datei, die
/// `dart run tools/gen_sounds.dart` erzeugt. Der Test lässt das Skript laufen,
/// prüft, dass diese Datei ausgeliefert wird, und misst sie aus: 0,7 s,
/// Spitze −11 dB, zwei Marimba-Töne G4 dann C5 im Abstand von 110 ms, weicher
/// Ausklang über die letzten 60 ms ohne Knacksen. Die Auswertung geschieht in
/// reinem Dart (ffmpeg ist auf dem Runner nicht garantiert vorhanden).
///
/// Messvorschrift aus der Spezifikation (Anforderung 3), nicht aus dem Skript:
/// „Marimba“ heißt Grundton plus inharmonische Teiltöne bei 3,93 und 9,2 fach,
/// obere Teiltöne klingen schneller ab, dazu ein 4-ms-Rauschimpuls als
/// Anschlag – ein Sinuston (oder ein Ton mit harmonischen Obertönen) hätte bei
/// 3,93 × und 9,2 × nichts. Der Abstand der Anschläge wird über die
/// Einsatz-Zeitpunkte der beiden Grundton-Bänder gemessen.
void main() {
  /// G4 und C5 aus der Klangvorgabe (gleichstufig, a′ = 440 Hz).
  const g4Hz = 392.0;
  const c5Hz = 523.25;

  /// Teiltöne der Marimba laut Spezifikation (Anforderung 3).
  const teilton1Faktor = 3.93;
  const teilton2Faktor = 9.2;

  /// Relativer Suchbereich für einen Grundton; das Maximum muss innerhalb
  /// von ±3 % um den Vorgabewert liegen. Teiltöne müssen auf ±1 % ihrer
  /// Vorgabe liegen – ein harmonischer Oberton (4 × statt 3,93 ×, 9 × statt
  /// 9,2 ×) läge außerhalb.
  const suchbereich = 0.10;
  const toleranz = 0.03;
  const teiltonToleranz = 0.01;

  group('AP3 – Hinweis als gedämpftes Marimba-Duett', () {
    late Directory ablage;
    late Wav hinweis;

    setUpAll(() async {
      ablage = await erzeugeKlaengeInAblage();
      hinweis = leseWav(
        File('${ablage.path}/assets/sounds/hinweis.wav').readAsBytesSync(),
        name: 'hinweis.wav',
      );
    });

    tearDownAll(() {
      if (ablage.existsSync()) ablage.deleteSync(recursive: true);
    });

    test(
      'dart run tools/gen_sounds.dart erzeugt hinweis.wav neu – genau die '
      'Datei, die die App für den Hinweis abspielt – und sie dauert 0,7 s '
      '(±10 ms) (AK3.1)',
      () {
        final erzeugt = File('${ablage.path}/assets/sounds/hinweis.wav');
        expect(
          erzeugt.existsSync(),
          isTrue,
          reason: 'AK3.1: Der Skript-Lauf legt assets/sounds/hinweis.wav an.',
        );

        expect(
          hinweis.dauerSekunden,
          closeTo(0.7, 0.010),
          reason:
              'AK3.1: hinweis dauert 0,7 s ±10 ms (gemessen '
              '${(hinweis.dauerSekunden * 1000).toStringAsFixed(1)} ms bei '
              '${hinweis.samples.length} Samples).',
        );
        expect(
          hinweis.istPcm16Mono,
          isTrue,
          reason:
              'AK3.1: hinweis.wav ist PCM 16 Bit mono (WAV-Format '
              'unverändert; Tag ${hinweis.format}, ${hinweis.bits} Bit, '
              '${hinweis.kanaele} Kanäle).',
        );

        // Was die App abspielt, ist genau das Skript-Ergebnis – die Messungen
        // unten gelten für den Klang, den das Kind hört (Anforderung 1: keine
        // Nachbearbeitung; Anforderung 7: Dateiname unverändert).
        expect(
          AssetSoundService.dateien[SoundEffekt.hinweis],
          'sounds/hinweis.wav',
          reason:
              'AK3.1: Die App spielt den Hinweis weiter als '
              'sounds/hinweis.wav – die gemessene Datei ist der Hinweis-Ton.',
        );
        final committet = File(
          '${projektWurzel().path}/assets/sounds/hinweis.wav',
        );
        expect(
          erzeugt.readAsBytesSync(),
          committet.readAsBytesSync(),
          reason:
              'Die ausgelieferte hinweis.wav ist byte-identisch mit dem '
              'Skript-Ergebnis.',
        );
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );

    test('AK3.2 hat eine Spitze von −11 dB (±2 dB), nie über −8 dB', () {
      final spitze = hinweis.spitzeDbFs;
      expect(
        spitze,
        closeTo(-11, 2),
        reason:
            'AK3.2: Spitze −11 dB ±2 dB (gemessen '
            '${spitze.toStringAsFixed(2)} dBFS).',
      );
      expect(
        spitze,
        lessThanOrEqualTo(-8),
        reason:
            'AK3.2: Spitze nie über −8 dB (gemessen '
            '${spitze.toStringAsFixed(2)} dBFS).',
      );
    });

    test(
      'AK3.3 besteht aus zwei Tönen: G4 (ca. 392 Hz) zuerst, C5 (ca. 523 Hz) '
      'danach',
      () {
        // Erster Ton im Fenster vor dem frühestmöglichen zweiten Anschlag
        // (110 ms − 15 ms Toleranz).
        const ersteBis = 0.095;
        final g4 = hinweis.dftMaximum(
          0,
          ersteBis,
          fMinHz: g4Hz * (1 - suchbereich),
          fMaxHz: g4Hz * (1 + suchbereich),
          schrittHz: 0.5,
        );
        expect(
          g4,
          inInclusiveRange(g4Hz * (1 - toleranz), g4Hz * (1 + toleranz)),
          reason:
              'AK3.3: Erster Ton ist G4, ca. 392 Hz ±3 % (stärkstes Maximum '
              'im Fenster 0–95 ms bei $g4 Hz).',
        );
        final g4Amplitude = hinweis.dftAmplitude(0, ersteBis, g4);
        final g4Leer = math.max(
          hinweis.dftAmplitude(0, ersteBis, g4Hz * (1 - suchbereich)),
          hinweis.dftAmplitude(0, ersteBis, g4Hz * (1 + suchbereich)),
        );
        expect(
          g4Amplitude,
          greaterThan(g4Leer * 10),
          reason:
              'AK3.3: G4 ist eine deutliche Komponente (Amplitude $g4Amplitude '
              'gegen leere Bänder bei ±10 %: $g4Leer).',
        );

        // Zweiter Ton im Fenster nach dem spätestmöglichen zweiten Anschlag
        // (110 + 15 ms Toleranz) plus etwas Einlauf.
        const zweiteVon = 0.130, zweiteBis = 0.230;
        final c5 = hinweis.dftMaximum(
          zweiteVon,
          zweiteBis,
          fMinHz: c5Hz * (1 - suchbereich),
          fMaxHz: c5Hz * (1 + suchbereich),
          schrittHz: 0.5,
        );
        expect(
          c5,
          inInclusiveRange(c5Hz * (1 - toleranz), c5Hz * (1 + toleranz)),
          reason:
              'AK3.3: Zweiter Ton ist C5, ca. 523 Hz ±3 % (stärkstes Maximum '
              'im Fenster 130–230 ms bei $c5 Hz).',
        );
        final c5Amplitude = hinweis.dftAmplitude(zweiteVon, zweiteBis, c5);
        final c5Leer = math.max(
          hinweis.dftAmplitude(zweiteVon, zweiteBis, c5Hz * (1 - suchbereich)),
          hinweis.dftAmplitude(zweiteVon, zweiteBis, c5Hz * (1 + suchbereich)),
        );
        expect(
          c5Amplitude,
          greaterThan(c5Leer * 10),
          reason:
              'AK3.3: C5 ist eine deutliche Komponente (Amplitude $c5Amplitude '
              'gegen leere Bänder bei ±10 %: $c5Leer).',
        );

        // C5 setzt erst später ein: vor dem frühestmöglichen zweiten Anschlag
        // ist sein Band (praktisch) leer – der erste Ton ist G4, nicht C5.
        final c5Vorher = hinweis.dftAmplitude(0, 0.080, c5);
        expect(
          c5Vorher,
          lessThan(c5Amplitude * 0.1),
          reason:
              'AK3.3: C5 klingt nicht von Anfang an (Amplitude 0–80 ms: '
              '$c5Vorher gegen 130–230 ms: $c5Amplitude) – es ist ein zweiter, '
              'späterer Anschlag.',
        );

        // Bild für die Owner-Übersicht (kein Kriterium, darf nicht
        // scheitern): Wellenform und Spektrogramm mit beiden Grundtönen und
        // ihren Teiltönen bei 3,93 ×.
        try {
          final bild = tonBild(
            hinweis,
            markierteFrequenzen: const [
              g4Hz,
              c5Hz,
              g4Hz * teilton1Faktor,
              c5Hz * teilton1Faktor,
            ],
          );
          File(
            '${projektWurzel().path}/build/abnahme-bilder/'
            'toene-ap3-hinweis-spektrogramm.png',
          )
            ..createSync(recursive: true)
            ..writeAsBytesSync(bild);
        } on Object {
          // Bild ist optional.
        }
      },
    );

    test('AK3.3 Die Töne liegen 110 ms (±15 ms) auseinander', () {
      // Einsatz der Bänder G4 und C5 über ihre Hüllkurve, zentriertes
      // Hann-Fenster: Halb-Plateau-Durchgang = Einsatz. G4 und C5 liegen nur
      // 131 Hz auseinander – kurze Fenster trennen die Bänder nicht, deshalb
      // 16 und 24 ms; das Ergebnis muss in beiden übereinstimmen.
      for (final fensterMs in const [16.0, 24.0]) {
        final einsatzG4 = hinweis.einsatzMs(
          g4Hz,
          fensterMs: fensterMs,
          bisMs: 300,
        );
        final einsatzC5 = hinweis.einsatzMs(
          c5Hz,
          fensterMs: fensterMs,
          bisMs: 300,
        );
        expect(
          einsatzG4,
          lessThanOrEqualTo(15),
          reason:
              'AK3.3: Der erste Ton (G4) setzt zu Dateibeginn ein, der Hinweis '
              'beginnt nicht mit Stille (gemessen ${einsatzG4.toStringAsFixed(1)} ms).',
        );
        expect(
          einsatzC5 - einsatzG4,
          closeTo(110, 15),
          reason:
              'AK3.3: Abstand der beiden Töne 110 ms ±15 ms (Fenster '
              '${fensterMs.toStringAsFixed(0)} ms; Einsatz G4 '
              '${einsatzG4.toStringAsFixed(1)} ms, C5 '
              '${einsatzC5.toStringAsFixed(1)} ms, Abstand '
              '${(einsatzC5 - einsatzG4).toStringAsFixed(1)} ms).',
        );
      }
    });

    test(
      'AK3.3 klingt nach Marimba (inharmonische Teiltöne 3,93 × und 9,2 ×, '
      'obere klingen schneller ab, Rausch-Anschlag) und nicht nach Sinuston',
      () {
        // Je Ton ein Fenster, in dem nur dieser Ton (und kein zweiter Anschlag
        // desselben) klingt: G4 vor 110 ms; C5 ab 110 ms – G4 klingt dort
        // noch, aber seine Teiltöne liegen weit von denen des C5 entfernt.
        // Je Ton außerdem ein frühes und ein spätes Fenster für den Ausklang.
        const toene = [
          ('G4', g4Hz, 0.0, 0.100, 0.0, 0.050, 0.150, 0.250),
          ('C5', c5Hz, 0.110, 0.210, 0.115, 0.165, 0.300, 0.400),
        ];
        for (final (name, f, von, bis, fruehVon, fruehBis, spaetVon, spaetBis) in toene) {
          // Teiltöne bei 3,93 × und 9,2 × – inharmonisch, nicht 4 × / 9 ×.
          final teilton1 = hinweis.dftMaximum(
            von,
            bis,
            fMinHz: f * 3.5,
            fMaxHz: f * 4.5,
            schrittHz: 0.5,
          );
          expect(
            teilton1,
            closeTo(f * teilton1Faktor, f * teilton1Faktor * teiltonToleranz),
            reason:
                'AK3.3: $name ist ein Marimba-Ton – erster Teilton bei 3,93 × '
                '(gemessen $teilton1 Hz = ${(teilton1 / f).toStringAsFixed(3)} ×; '
                'ein harmonischer Oberton läge bei 4,000 ×).',
          );
          final teilton2 = hinweis.dftMaximum(
            von,
            bis,
            fMinHz: f * 8.5,
            fMaxHz: f * 10.0,
            schrittHz: 1,
          );
          expect(
            teilton2,
            closeTo(f * teilton2Faktor, f * teilton2Faktor * teiltonToleranz),
            reason:
                'AK3.3: $name ist ein Marimba-Ton – zweiter Teilton bei 9,2 × '
                '(gemessen $teilton2 Hz = ${(teilton2 / f).toStringAsFixed(3)} ×; '
                'ein harmonischer Oberton läge bei 9,000 ×).',
          );

          // Beide Teiltöne sind deutlich vorhanden: weit über den leeren
          // harmonischen Bändern (3×, 5×, 6×, 7×, 8×, 10×) – ein Sinuston oder
          // ein Ton mit harmonischen Obertönen hätte dort nichts.
          final teilton1Amplitude = hinweis.dftAmplitude(von, bis, teilton1);
          final teilton2Amplitude = hinweis.dftAmplitude(von, bis, teilton2);
          var leer = 0.0;
          for (final k in const [3, 5, 6, 7, 8, 10]) {
            leer = math.max(leer, hinweis.dftAmplitude(von, bis, f * k));
          }
          expect(
            teilton1Amplitude,
            greaterThan(leer * 20),
            reason:
                'AK3.3: $name hat den Teilton 3,93 × deutlich (Amplitude '
                '$teilton1Amplitude gegen leere harmonische Bänder $leer).',
          );
          expect(
            teilton2Amplitude,
            greaterThan(leer * 20),
            reason:
                'AK3.3: $name hat den Teilton 9,2 × deutlich (Amplitude '
                '$teilton2Amplitude gegen leere harmonische Bänder $leer).',
          );

          // Obere Teiltöne klingen schneller ab als der Grundton: ihr Anteil
          // am Grundton fällt vom frühen zum späten Fenster deutlich.
          final grundFrueh = hinweis.dftAmplitude(fruehVon, fruehBis, f);
          final grundSpaet = hinweis.dftAmplitude(spaetVon, spaetBis, f);
          final anteil1Frueh =
              hinweis.dftAmplitude(fruehVon, fruehBis, teilton1) / grundFrueh;
          final anteil1Spaet =
              hinweis.dftAmplitude(spaetVon, spaetBis, teilton1) / grundSpaet;
          final anteil2Frueh =
              hinweis.dftAmplitude(fruehVon, fruehBis, teilton2) / grundFrueh;
          final anteil2Spaet =
              hinweis.dftAmplitude(spaetVon, spaetBis, teilton2) / grundSpaet;
          expect(
            anteil1Spaet,
            lessThan(anteil1Frueh * 0.7),
            reason:
                'AK3.3: Der Teilton 3,93 × von $name klingt schneller ab als '
                'der Grundton (Anteil früh ${anteil1Frueh.toStringAsFixed(3)} → '
                'spät ${anteil1Spaet.toStringAsFixed(3)}).',
          );
          expect(
            anteil2Spaet,
            lessThan(anteil2Frueh * 0.7),
            reason:
                'AK3.3: Der Teilton 9,2 × von $name klingt schneller ab als '
                'der Grundton (Anteil früh ${anteil2Frueh.toStringAsFixed(3)} → '
                'spät ${anteil2Spaet.toStringAsFixed(3)}).',
          );

          // Der Ton klingt ab (Marimba, kein gehaltener Organ-Ton).
          expect(
            grundSpaet,
            lessThan(grundFrueh * 0.7),
            reason:
                'AK3.3: $name klingt ab (Grundton früh $grundFrueh → spät '
                '$grundSpaet).',
          );
        }

        // Anschlag: 4-ms-Rauschimpuls (Tiefpass 3,5 kHz) am Beginn von G4 –
        // messbar in einem Band, das weder Grundton noch Teiltöne belegen
        // (2,6 kHz, zwischen 3,93 × = 1,54 kHz und 9,2 × = 3,61 kHz): nur in
        // den ersten Millisekunden Energie, danach nicht mehr.
        const bandHz = 2600.0;
        final anschlag = hinweis.dftAmplitude(0, 0.006, bandHz);
        final danach = math.max(
          hinweis.dftAmplitude(0.030, 0.036, bandHz),
          hinweis.dftAmplitude(0.060, 0.066, bandHz),
        );
        expect(
          anschlag,
          greaterThan(danach * 3),
          reason:
              'AK3.3: Der Marimba-Anschlag von G4 ist ein kurzer Rauschimpuls '
              '(Band 2,6 kHz, 0–6 ms: $anschlag gegen 30–36 und 60–66 ms: '
              '$danach).',
        );
      },
    );

    test('AK3.4 klingt über die letzten 60 ms weich aus, kein Knacksen', () {
      final dauer = hinweis.dauerSekunden;

      // Vor der Ausblendung klingt der Hinweis noch – nur so kann man von
      // einem Ausklang sprechen (kein stilles Dateiende).
      final vorRampenStart = hinweis.fensterPeakDbFs(
        dauer - 0.120,
        dauer - 0.060,
      );
      expect(
        vorRampenStart,
        greaterThan(-40),
        reason:
            'AK3.4: 60–120 ms vor dem Ende ist der Klang noch hörbar '
            '(${vorRampenStart.toStringAsFixed(1)} dBFS).',
      );

      // 5-ms-Fenster-Peaks über die letzten 60 ms: fallen monoton.
      final fenster = <double>[];
      for (var ms = 60; ms >= 5; ms -= 5) {
        fenster.add(
          hinweis.fensterPeakDbFs(
            dauer - ms / 1000,
            dauer - (ms - 5) / 1000,
          ),
        );
      }
      for (var i = 1; i < fenster.length; i++) {
        expect(
          fenster[i],
          lessThanOrEqualTo(fenster[i - 1] + 1.0),
          reason:
              'AK3.4: Ausblendrampe fällt über die letzten 60 ms '
              '(Fenster-Peaks: ${fenster.map((f) => f.toStringAsFixed(1)).join(', ')} dBFS).',
        );
      }
      // Die Rampe umfasst die ganzen 60 ms, nicht nur ein kurzes Ende.
      expect(
        fenster.first - fenster[fenster.length - 2],
        greaterThanOrEqualTo(25),
        reason:
            'AK3.4: Von Beginn der Ausblendung bis kurz vor dem Ende fällt '
            'der Pegel um mindestens 25 dB (${fenster.first.toStringAsFixed(1)} '
            '→ ${fenster[fenster.length - 2].toStringAsFixed(1)} dBFS).',
      );

      // Spezifikation Anforderung 6: Peak der letzten 5 ms unter −50 dBFS.
      final letzte5 = hinweis.fensterPeakDbFs(dauer - 0.005, dauer);
      expect(
        letzte5,
        lessThan(-50),
        reason:
            'AK3.4: Peak der letzten 5 ms unter −50 dBFS (gemessen '
            '${letzte5.toStringAsFixed(1)} dBFS).',
      );
      expect(
        hinweis.samples.last.abs(),
        lessThanOrEqualTo(1),
        reason:
            'AK3.4: Die Datei endet nahe null, kein hörbarer Abbruch '
            '(letztes Sample ${hinweis.samples.last}).',
      );
    });
  });
}
