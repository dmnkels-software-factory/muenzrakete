import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'helfer/klangerzeugung.dart';
import 'helfer/ton_bild.dart';
import 'helfer/wav_analyse.dart';

/// Abnahme „Töne überarbeiten“ – AP2: Münze als Doppelglocke mit Hall
/// (AK2.1–AK2.4).
///
/// Gespielter Ablauf wie Entwicklung und Owner ihn erleben: Skript laufen
/// lassen → in `assets/sounds/` liegt eine neu erzeugte `muenze.wav`, genau
/// die, die die App ausliefert → Datei ausmessen: 0,55 s, Spitze −10 dB,
/// zwei Glockenanschläge E7 dann B7 im Abstand von 45 ms, weicher Ausklang
/// über die letzten 60 ms ohne Knacksen. Die Auswertung geschieht in reinem
/// Dart (ffmpeg ist auf dem Runner nicht garantiert vorhanden).
///
/// Messvorschrift aus der Spezifikation, nicht aus dem Skript: Grundton
/// einer Glocke als stärkstes Maximum im erwarteten Frequenzfenster (die
/// FM-Nebensysteme einer Glocke dürfen stärker sein als der Grundton);
/// „Glocke“ heißt FM-Klang mit Verhältnis 3,0–3,5 und Modulationsindex
/// 1,1–2,0 (Klangvorgabe) – das oberste erste Nebensystem liegt bei
/// 4–4,5-facher Grundtonfrequenz und ist mindestens so stark wie die Hälfte
/// des Grundtons (J₁/J₀ ≥ 0,67 im ganzen Indexbereich), ein Sinuston hätte
/// dort nichts. Der Abstand der Anschläge wird über die Einsatz-Zeitpunkte
/// der beiden Bänder gemessen.
void main() {
  /// E7 und B7 aus der Klangvorgabe (gleichstufig, a′ = 440 Hz).
  const e7Hz = 2637.02;
  const b7Hz = 3951.07;

  /// Relativer Suchbereich für den Grundton; das Maximum muss innerhalb
  /// von ±3 % um den Vorgabewert liegen.
  const suchbereich = 0.10;
  const toleranz = 0.03;

  group('AP2 – Münze als Doppelglocke mit Hall', () {
    late Directory ablage;
    late Wav muenze;

    setUpAll(() async {
      ablage = await erzeugeKlaengeInAblage();
      muenze = leseWav(
        File('${ablage.path}/assets/sounds/muenze.wav').readAsBytesSync(),
        name: 'muenze.wav',
      );
    });

    tearDownAll(() {
      if (ablage.existsSync()) ablage.deleteSync(recursive: true);
    });

    test(
      'dart run tools/gen_sounds.dart erzeugt muenze.wav neu – genau die '
      'ausgelieferte Datei – und sie dauert 0,55 s (±10 ms) (AK2.1)',
      () {
        final erzeugt = File('${ablage.path}/assets/sounds/muenze.wav');
        expect(
          erzeugt.existsSync(),
          isTrue,
          reason: 'AK2.1: Der Skript-Lauf legt assets/sounds/muenze.wav an.',
        );

        expect(
          muenze.dauerSekunden,
          closeTo(0.55, 0.010),
          reason:
              'AK2.1: muenze dauert 0,55 s ±10 ms (gemessen '
              '${(muenze.dauerSekunden * 1000).toStringAsFixed(1)} ms bei '
              '${muenze.samples.length} Samples).',
        );

        // Was die App abspielt (AssetSound: sounds/muenze.wav), ist genau
        // das Skript-Ergebnis – die Messungen unten gelten für den
        // ausgelieferten Klang (Anforderung 1: keine Nachbearbeitung).
        final committet = File(
          '${projektWurzel().path}/assets/sounds/muenze.wav',
        );
        expect(
          erzeugt.readAsBytesSync(),
          committet.readAsBytesSync(),
          reason:
              'Die ausgelieferte muenze.wav ist byte-identisch mit dem '
              'Skript-Ergebnis.',
        );
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );

    test('AK2.2 hat eine Spitze von −10 dB (±2 dB), nie über −8 dB', () {
      final spitze = muenze.spitzeDbFs;
      expect(
        spitze,
        closeTo(-10, 2),
        reason:
            'AK2.2: Spitze −10 dB ±2 dB (gemessen '
            '${spitze.toStringAsFixed(2)} dBFS).',
      );
      expect(
        spitze,
        lessThanOrEqualTo(-8),
        reason:
            'AK2.2: Spitze nie über −8 dB (gemessen '
            '${spitze.toStringAsFixed(2)} dBFS).',
      );
    });

    test(
      'AK2.3 besteht aus zwei Glockenanschlägen: E7 (ca. 2637 Hz) zuerst, '
      'B7 (ca. 3951 Hz) danach',
      () {
        // Erste Glocke im Fenster vor dem frühestmöglichen zweiten Anschlag
        // (45 ms − 10 ms Toleranz).
        const ersteBis = 0.035;
        final e7 = muenze.dftMaximum(
          0,
          ersteBis,
          fMinHz: e7Hz * (1 - suchbereich),
          fMaxHz: e7Hz * (1 + suchbereich),
          schrittHz: 1,
        );
        expect(
          e7,
          inInclusiveRange(e7Hz * (1 - toleranz), e7Hz * (1 + toleranz)),
          reason:
              'AK2.3: Erster Glockenanschlag ist E7, ca. 2637 Hz ±3 % '
              '(stärkstes Maximum im Fenster 0–35 ms bei $e7 Hz).',
        );
        final e7Amplitude = muenze.dftAmplitude(0, ersteBis, e7);
        final e7Leer = math.max(
          muenze.dftAmplitude(0, ersteBis, e7Hz * (1 - suchbereich)),
          muenze.dftAmplitude(0, ersteBis, e7Hz * (1 + suchbereich)),
        );
        expect(
          e7Amplitude,
          greaterThan(e7Leer * 10),
          reason:
              'AK2.3: E7 ist eine deutliche Komponente (Amplitude $e7Amplitude '
              'gegen leere Bänder bei ±10 %: $e7Leer; keine Glocke hat dort '
              'Nebensysteme).',
        );

        // Zweite Glocke im Fenster nach dem spätestmöglichen zweiten
        // Anschlag (45 + 10 ms Toleranz) plus etwas Einlauf.
        const zweiteVon = 0.060, zweiteBis = 0.160;
        final b7 = muenze.dftMaximum(
          zweiteVon,
          zweiteBis,
          fMinHz: b7Hz * (1 - suchbereich),
          fMaxHz: b7Hz * (1 + suchbereich),
          schrittHz: 1,
        );
        expect(
          b7,
          inInclusiveRange(b7Hz * (1 - toleranz), b7Hz * (1 + toleranz)),
          reason:
              'AK2.3: Zweiter Glockenanschlag ist B7, ca. 3951 Hz ±3 % '
              '(stärkstes Maximum im Fenster 60–160 ms bei $b7 Hz).',
        );
        final b7Amplitude = muenze.dftAmplitude(zweiteVon, zweiteBis, b7);
        final b7Leer = math.max(
          muenze.dftAmplitude(zweiteVon, zweiteBis, b7Hz * (1 - suchbereich)),
          muenze.dftAmplitude(zweiteVon, zweiteBis, b7Hz * (1 + suchbereich)),
        );
        expect(
          b7Amplitude,
          greaterThan(b7Leer * 10),
          reason:
              'AK2.3: B7 ist eine deutliche Komponente (Amplitude $b7Amplitude '
              'gegen leere Bänder bei ±10 %: $b7Leer).',
        );

        // B7 setzt erst später ein: vor dem frühestmöglichen zweiten Anschlag
        // ist sein Band (praktisch) leer – die E7-Glocke hat keine
        // Komponente bei 3951 Hz, ihre Nebensysteme liegen bei ≥ 2-fach.
        final b7Vorher = muenze.dftAmplitude(0, 0.030, b7);
        expect(
          b7Vorher,
          lessThan(b7Amplitude * 0.1),
          reason:
              'AK2.3: B7 klingt nicht von Anfang an (Amplitude 0–30 ms: '
              '$b7Vorher gegen 60–160 ms: $b7Amplitude) – es ist ein zweiter, '
              'späterer Anschlag.',
        );

        // Bild für die Owner-Übersicht (kein Kriterium, darf nicht
        // scheitern): Wellenform und Spektrogramm bis 12 kHz mit beiden
        // Grundtönen und dem E7-Nebensystem bei 4,2 × E7.
        try {
          final bild = tonBild(
            muenze,
            markierteFrequenzen: const [e7Hz, b7Hz, 11075],
            fMaxHz: 12000,
          );
          File(
            '${projektWurzel().path}/build/abnahme-bilder/'
            'toene-ap2-muenze-spektrogramm.png',
          )
            ..createSync(recursive: true)
            ..writeAsBytesSync(bild);
        } on Object {
          // Bild ist optional.
        }
      },
    );

    test('AK2.3 Die Glocken liegen 45 ms (±10 ms) auseinander', () {
      // Einsatz der Bänder E7 und B7 über ihre Hüllkurve (8-ms-Fenster,
      // zentriert auf den Zeitpunkt): Halb-Plateau-Durchgang = Einsatz.
      final einsatzE7 = muenze.einsatzMs(e7Hz, bisMs: 40);
      final einsatzB7 = muenze.einsatzMs(b7Hz, bisMs: 120);
      expect(
        einsatzE7,
        closeTo(0, 10),
        reason:
            'AK2.3: Die erste Glocke (E7) setzt zu Dateibeginn ein '
            '(gemessen ${einsatzE7.toStringAsFixed(1)} ms).',
      );
      expect(
        einsatzB7 - einsatzE7,
        closeTo(45, 10),
        reason:
            'AK2.3: Abstand der Glockenanschläge 45 ms ±10 ms (Einsatz E7 '
            '${einsatzE7.toStringAsFixed(1)} ms, B7 '
            '${einsatzB7.toStringAsFixed(1)} ms, Abstand '
            '${(einsatzB7 - einsatzE7).toStringAsFixed(1)} ms).',
      );
    });

    test(
      'AK2.3 klingt nach Glocke (FM-Nebensystem bei 4–4,5 × Grundton, '
      'Ausklang) und nicht nach Sinuston',
      () {
        // Erste Glocke: oberstes erstes Nebensystem bei (1 + Verhältnis) × f
        // mit Verhältnis 3,0–3,5, also 4–4,5 × E7 – mindestens halb so stark
        // wie der Grundton.
        const ersteBis = 0.035;
        final e7 = muenze.dftMaximum(
          0,
          ersteBis,
          fMinHz: e7Hz * (1 - suchbereich),
          fMaxHz: e7Hz * (1 + suchbereich),
          schrittHz: 1,
        );
        final grundtonE7 = muenze.dftAmplitude(0, ersteBis, e7);
        final nebenE7 = muenze.dftMaximum(
          0,
          ersteBis,
          fMinHz: 4 * e7,
          fMaxHz: 4.5 * e7,
          schrittHz: 2,
        );
        final nebenAmplitudeE7 = muenze.dftAmplitude(0, ersteBis, nebenE7);
        expect(
          nebenAmplitudeE7,
          greaterThan(grundtonE7 * 0.5),
          reason:
              'AK2.3: E7 ist eine FM-Glocke – Nebensystem bei '
              '${nebenE7.toStringAsFixed(0)} Hz (4–4,5 × Grundton) mit '
              'Amplitude $nebenAmplitudeE7 gegen Grundton $grundtonE7; ein '
              'Sinuston hätte dort nichts.',
        );

        // Zweite Glocke: dasselbe bei B7.
        const zweiteVon = 0.060, zweiteBis = 0.160;
        final b7 = muenze.dftMaximum(
          zweiteVon,
          zweiteBis,
          fMinHz: b7Hz * (1 - suchbereich),
          fMaxHz: b7Hz * (1 + suchbereich),
          schrittHz: 1,
        );
        final grundtonB7 = muenze.dftAmplitude(zweiteVon, zweiteBis, b7);
        final nebenB7 = muenze.dftMaximum(
          zweiteVon,
          zweiteBis,
          fMinHz: 4 * b7,
          fMaxHz: 4.5 * b7,
          schrittHz: 2,
        );
        final nebenAmplitudeB7 = muenze.dftAmplitude(zweiteVon, zweiteBis, nebenB7);
        expect(
          nebenAmplitudeB7,
          greaterThan(grundtonB7 * 0.5),
          reason:
              'AK2.3: B7 ist eine FM-Glocke – Nebensystem bei '
              '${nebenB7.toStringAsFixed(0)} Hz (4–4,5 × Grundton) mit '
              'Amplitude $nebenAmplitudeB7 gegen Grundton $grundtonB7.',
        );

        // Ausklang: Die Glocke klingt ab – ihr Band ist 350–450 ms deutlich
        // leiser als 50–150 ms („Ausklang 3 bis 5“ der Klangvorgabe, in
        // jeder Lesart ein deutlicher Abfall).
        final frueh = muenze.dftAmplitude(0.05, 0.15, e7);
        final spaet = muenze.dftAmplitude(0.35, 0.45, e7);
        expect(
          spaet,
          lessThan(frueh * 0.75),
          reason:
              'AK2.3: Die Glocke klingt ab (E7-Amplitude 50–150 ms: $frueh, '
              '350–450 ms: $spaet – Faktor ${(spaet / frueh).toStringAsFixed(2)}).',
        );
      },
    );

    test('AK2.4 klingt über die letzten 60 ms weich aus, kein Knacksen', () {
      final dauer = muenze.dauerSekunden;

      // Vor der Ausblendung klingt die Münze noch hörbar – nur so kann man
      // von einem Ausklang sprechen (kein stilles Dateiende).
      final vorRampenStart = muenze.fensterPeakDbFs(dauer - 0.120, dauer - 0.060);
      expect(
        vorRampenStart,
        greaterThan(-40),
        reason:
            'AK2.4: 60–120 ms vor dem Ende ist der Klang noch hörbar '
            '(${vorRampenStart.toStringAsFixed(1)} dBFS).',
      );

      // 5-ms-Fenster-Peaks über die letzten 60 ms: fallen monoton.
      final fenster = <double>[];
      for (var ms = 60; ms >= 5; ms -= 5) {
        fenster.add(
          muenze.fensterPeakDbFs(dauer - ms / 1000, dauer - (ms - 5) / 1000),
        );
      }
      for (var i = 1; i < fenster.length; i++) {
        expect(
          fenster[i],
          lessThanOrEqualTo(fenster[i - 1] + 1.0),
          reason:
              'AK2.4: Ausblendrampe fällt über die letzten 60 ms '
              '(Fenster-Peaks: ${fenster.map((f) => f.toStringAsFixed(1)).join(', ')} dBFS).',
        );
      }
      // Die Rampe umfasst die ganzen 60 ms, nicht nur ein kurzes Ende.
      expect(
        fenster.first - fenster[fenster.length - 2],
        greaterThanOrEqualTo(25),
        reason:
            'AK2.4: Von Beginn der Ausblendung bis kurz vor dem Ende fällt '
            'der Pegel um mindestens 25 dB (${fenster.first.toStringAsFixed(1)} '
            '→ ${fenster[fenster.length - 2].toStringAsFixed(1)} dBFS).',
      );

      // Spezifikation Anforderung 6: Peak der letzten 5 ms unter −50 dBFS.
      final letzte5 = muenze.fensterPeakDbFs(dauer - 0.005, dauer);
      expect(
        letzte5,
        lessThan(-50),
        reason:
            'AK2.4: Peak der letzten 5 ms unter −50 dBFS (gemessen '
            '${letzte5.toStringAsFixed(1)} dBFS).',
      );
      expect(
        muenze.samples.last.abs(),
        lessThanOrEqualTo(1),
        reason:
            'AK2.4: Die Datei endet nahe null, kein hörbarer Abbruch '
            '(letztes Sample ${muenze.samples.last}).',
      );
    });
  });
}
