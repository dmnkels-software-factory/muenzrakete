import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'helfer/ton_bild.dart';
import 'helfer/wav_analyse.dart';

/// Abnahme „Töne überarbeiten“ – AP1: Reproduzierbares Skriptgerüst und
/// Klick-Pop (AK1.1–AK1.4).
///
/// Gespielter Ablauf wie Entwicklung und Owner ihn erleben: Skript laufen
/// lassen → im `assets/sounds/` liegen fünf neu erzeugte WAV-Dateien →
/// nochmal laufen lassen → byte-identische Dateien → `klick.wav` ausmessen:
/// 0,08 s, Spitze −14 dB, weicher Ausklang über 60 ms, Pop mit Gleiten
/// 1100→520 Hz und leichtem Marimba-Anteil. Die Auswertung geschieht in
/// reinem Dart (ffmpeg ist auf dem Runner nicht garantiert vorhanden).
void main() {
  /// Die fünf Effekte (Namen unverändert, damit die Auslösung unberührt
  /// bleibt).
  const effektNamen = ['klick', 'muenze', 'erfolg', 'hinweis', 'levelup'];

  /// Pop-Referenz aus der Spezifikation (Anforderung 3 und 4): Sinus mit
  /// exponentiellem Tonhöhen-Gleiten (Zeitkonstante 12 ms) von [startHz] auf
  /// 520 Hz, Ausklang 38 ms.
  List<double> referenzPop(double startHz, int n, int rate) {
    const gleitTau = 0.012;
    const ausklangTau = 0.038;
    const endeHz = 520.0;
    return List<double>.generate(n, (i) {
      final t = i / rate;
      final phase =
          2 *
          math.pi *
          (endeHz * t +
              (startHz - endeHz) * gleitTau * (1 - math.exp(-t / gleitTau)));
      return math.exp(-t / ausklangTau) * math.sin(phase);
    });
  }

  /// Normierte Kreuzkorrelation zweier Folgen gleicher Länge (−1 … 1).
  double korrelation(List<double> a, List<double> b) {
    var aa = 0.0, bb = 0.0, ab = 0.0;
    for (var i = 0; i < a.length; i++) {
      aa += a[i] * a[i];
      bb += b[i] * b[i];
      ab += a[i] * b[i];
    }
    return ab / math.sqrt(aa * bb);
  }

  /// Projektverzeichnis (mit `pubspec.yaml`), von `flutter test` aus nach
  /// oben gesucht.
  Directory projektWurzel() {
    var verzeichnis = Directory.current.absolute;
    while (true) {
      if (File('${verzeichnis.path}/pubspec.yaml').existsSync()) {
        return verzeichnis;
      }
      final eltern = verzeichnis.parent;
      if (eltern.path == verzeichnis.path) {
        fail(
          'Kein Projektverzeichnis mit pubspec.yaml oberhalb von '
          '${Directory.current.path} gefunden.',
        );
      }
      verzeichnis = eltern;
    }
  }

  /// Die `dart`-Programmdatei: die im PATH, sonst die des Flutter-SDK.
  Future<String> dartProgramm() async {
    final kandidaten = <String>['dart'];
    final flutterRoot = Platform.environment['FLUTTER_ROOT'];
    if (flutterRoot != null && flutterRoot.isNotEmpty) {
      kandidaten.add('$flutterRoot/bin/dart');
    }
    for (final kandidat in kandidaten) {
      try {
        final version = await Process.run(kandidat, ['--version']);
        if (version.exitCode == 0) return kandidat;
      } on ProcessException {
        // Nicht vorhanden – nächster Kandidat.
      }
    }
    fail('Kein dart-Programm gefunden (PATH und FLUTTER_ROOT).');
  }

  group('AP1 – Reproduzierbares Skriptgerüst und Klick-Pop', () {
    late Directory wurzel;
    late Directory sounds;

    setUpAll(() {
      wurzel = projektWurzel();
      sounds = Directory('${wurzel.path}/assets/sounds');
    });

    group('AK1.1 dart run tools/gen_sounds.dart', () {
      test('erzeugt alle fünf Dateien in assets/sounds/ neu; ein zweiter Lauf '
          'liefert byte-identische Dateien (AK1.1)', () async {
        // Das Skript schreibt nach `assets/sounds/` im Verzeichnis, aus dem
        // es gestartet wird und das eine pubspec.yaml enthält (die
        // Projektwurzel). Damit der Lauf die committeten Dateien nicht
        // anfasst, startet er in einer leeren Ablage mit eigener
        // pubspec.yaml – dasselbe Zielverzeichnis, nur ohne Nebeneffekte.
        final ablage = Directory('${wurzel.path}/build')
          ..createSync(recursive: true);
        final laufVerzeichnis = ablage.createTempSync('toene_ap1_');
        addTearDown(() => laufVerzeichnis.deleteSync(recursive: true));
        File('${laufVerzeichnis.path}/pubspec.yaml')
            .writeAsStringSync('name: toene_abnahme\n');
        final skript = File('${wurzel.path}/tools/gen_sounds.dart');
        expect(
          skript.existsSync(),
          isTrue,
          reason:
              'tools/gen_sounds.dart '
              'liegt im Projekt.',
        );
        final ziel = Directory('${laufVerzeichnis.path}/assets/sounds');
        final dart = await dartProgramm();

        Future<ProcessResult> lauf() => Process.run(dart, [
          'run',
          skript.path,
        ], workingDirectory: laufVerzeichnis.path);

        // Erster Lauf: fünf Dateien entstehen.
        final erster = await lauf();
        expect(
          erster.exitCode,
          0,
          reason:
              'dart run tools/gen_sounds.dart endet ohne Fehler. '
              'Ausgabe:\n${erster.stdout}${erster.stderr}',
        );
        final namen = ziel
            .listSync()
            .map((e) => e.uri.pathSegments.last)
            .toSet();
        expect(
          namen,
          {for (final n in effektNamen) '$n.wav'},
          reason:
              'AK1.1: Genau klick, muenze, erfolg, hinweis und levelup '
              'erzeugt (Namen unverändert). Gefunden: $namen',
        );
        final ersterStand = <String, Uint8List>{};
        for (final name in effektNamen) {
          final bytes = File('${ziel.path}/$name.wav').readAsBytesSync();
          final wav = leseWav(bytes, name: '$name.wav');
          expect(wav.samples, isNotEmpty, reason: '$name.wav hat Samples.');
          expect(
            wav.istPcm16Mono,
            isTrue,
            reason:
                'AK1.1: $name.wav ist PCM 16 Bit mono (Format laut '
                'Spezifikation; Tag ${wav.format}, ${wav.bits} Bit, '
                '${wav.kanaele} Kanäle).',
          );
          expect(
            wav.sampleRate,
            44100,
            reason:
                'AK1.1: $name.wav ist 44,1 kHz (Format laut Spezifikation).',
          );
          ersterStand[name] = bytes;
        }

        // Zweiter Lauf: byte-identisch.
        final zweiter = await lauf();
        expect(
          zweiter.exitCode,
          0,
          reason:
              'Zweiter Lauf endet ohne Fehler. '
              'Ausgabe:\n${zweiter.stdout}${zweiter.stderr}',
        );
        for (final name in effektNamen) {
          final bytes = File('${ziel.path}/$name.wav').readAsBytesSync();
          expect(
            bytes,
            ersterStand[name],
            reason: 'AK1.1: $name.wav ist beim zweiten Lauf byte-identisch.',
          );
        }

        // Was die App ausliefert, ist genau das Skript-Ergebnis
        // (Anforderung 1: Effekte ausschließlich über das Skript erzeugt).
        for (final name in effektNamen) {
          final committet = File('${sounds.path}/$name.wav');
          expect(
            committet.existsSync(),
            isTrue,
            reason: 'assets/sounds/$name.wav liegt im Projekt.',
          );
          expect(
            committet.readAsBytesSync(),
            ersterStand[name],
            reason:
                'AK1.1: Die ausgelieferte $name.wav entspricht dem '
                'Skript-Ergebnis (keine nachträglich bearbeitete Datei).',
          );
        }
      }, timeout: const Timeout(Duration(minutes: 2)));
    });

    group('klick.wav (assets/sounds/klick.wav)', () {
      late Wav klick;

      setUpAll(() {
        klick = leseWav(
          File('${sounds.path}/klick.wav').readAsBytesSync(),
          name: 'klick.wav',
        );
      });

      test('AK1.2 dauert 0,08 s (±5 ms)', () {
        expect(
          klick.dauerSekunden,
          closeTo(0.08, 0.005),
          reason:
              'AK1.2: klick dauert 0,08 s ±5 ms '
              '(gemessen ${(klick.dauerSekunden * 1000).toStringAsFixed(1)} ms '
              'bei ${klick.samples.length} Samples).',
        );
      });

      test('AK1.2 Spitze −14 dB (±2 dB), nie über −8 dB', () {
        final spitze = klick.spitzeDbFs;
        expect(
          spitze,
          closeTo(-14, 2),
          reason:
              'AK1.2: Spitze −14 dB ±2 dB (gemessen '
              '${spitze.toStringAsFixed(2)} dBFS).',
        );
        expect(
          spitze,
          lessThanOrEqualTo(-8),
          reason:
              'AK1.2: Spitze nie über −8 dB (gemessen '
              '${spitze.toStringAsFixed(2)} dBFS).',
        );
      });

      test('AK1.3 klingt weich aus: 60 ms fallende Ausblendrampe, Peak der '
          'letzten 5 ms unter −50 dBFS', () {
        final dauer = klick.dauerSekunden;
        // 5-ms-Fenster-Peaks über die letzten 60 ms: fallen monoton.
        final fenster = <double>[];
        for (var ms = 60; ms >= 5; ms -= 5) {
          fenster.add(
            klick.fensterPeakDbFs(dauer - ms / 1000, dauer - (ms - 5) / 1000),
          );
        }
        for (var i = 1; i < fenster.length; i++) {
          expect(
            fenster[i],
            lessThanOrEqualTo(fenster[i - 1] + 1.0),
            reason:
                'AK1.3: Ausblendrampe fällt über die letzten 60 ms '
                '(Fenster-Peaks: ${fenster.map((f) => f.toStringAsFixed(1)).join(', ')} dBFS).',
          );
        }
        // Die Rampe umfasst die ganzen 60 ms, nicht nur ein kurzes Ende.
        expect(
          fenster.first - fenster[fenster.length - 2],
          greaterThanOrEqualTo(25),
          reason:
              'AK1.3: Von Beginn der Ausblendung bis kurz vor dem Ende '
              'fällt der Pegel um mindestens 25 dB '
              '(${fenster.first.toStringAsFixed(1)} → '
              '${fenster[fenster.length - 2].toStringAsFixed(1)} dBFS).',
        );
        final letzte5 = klick.fensterPeakDbFs(dauer - 0.005, dauer);
        expect(
          letzte5,
          lessThan(-50),
          reason:
              'AK1.3: Peak der letzten 5 ms unter −50 dBFS (gemessen '
              '${letzte5.toStringAsFixed(1)} dBFS).',
        );
        expect(
          klick.samples.last.abs(),
          lessThanOrEqualTo(1),
          reason:
              'AK1.3: Die Datei endet nahe null, kein hörbarer Abbruch '
              '(letztes Sample ${klick.samples.last}).',
        );
      });

      test('AK1.4 ist ein Pop mit Gleiten von ca. 1100 Hz auf ca. 520 Hz (±3 %)', () {
        // Anfang: Welche Startfrequenz erklärt den Klick der ersten 8 ms
        // am besten? Pop-Referenzen mit Start 1000–1200 Hz korrelieren mit
        // der Datei; das Maximum liegt beim Gleit-Anfang.
        final n = klick.index(0.008);
        final datei = klick.samples.take(n).map((v) => v.toDouble()).toList();
        var beste = 1000.0, besteKorrelation = -1.0;
        for (var f = 1000.0; f <= 1200.0; f += 2.5) {
          final r = korrelation(datei, referenzPop(f, n, klick.sampleRate));
          if (r > besteKorrelation) {
            besteKorrelation = r;
            beste = f;
          }
        }
        expect(
          besteKorrelation,
          greaterThan(0.8),
          reason:
              'AK1.4: Der Klick beginnt als Pop (Modell aus der '
              'Spezifikation erklärt den Anfang, Korrelation '
              '${besteKorrelation.toStringAsFixed(3)}).',
        );
        expect(
          beste,
          inInclusiveRange(1100 * 0.97, 1100 * 1.03),
          reason:
              'AK1.4: Gleiten beginnt bei ca. 1100 Hz ±3 % '
              '(beste Anpassung $beste Hz).',
        );

        // Ende: dominante Frequenz der letzten 25 ms vor dem Ausklang.
        final ende = klick.dftMaximum(
          klick.dauerSekunden - 0.030,
          klick.dauerSekunden - 0.005,
          fMinHz: 300,
          fMaxHz: 900,
          schrittHz: 0.5,
        );
        expect(
          ende,
          inInclusiveRange(520 * 0.97, 520 * 1.03),
          reason:
              'AK1.4: Gleiten endet bei ca. 520 Hz ±3 % (gemessen '
              '$ende Hz).',
        );

        // Bild für die Owner-Übersicht (kein Kriterium, darf nicht
        // scheitern): Wellenform und Spektrogramm des Klicks.
        try {
          final bild = tonBild(klick, markierteFrequenzen: const [520, 1100]);
          File(
              '${wurzel.path}/build/abnahme-bilder/toene-ap1-klick-spektrogramm.png',
            )
            ..createSync(recursive: true)
            ..writeAsBytesSync(bild);
        } on Object {
          // Bild ist optional.
        }
      });

      test('AK1.4 hat einen leichten Marimba-Anteil (Teilton 3,93 × C5 ist '
          'messbar, aber schwächer als der Pop)', () {
        // Marimba in C5: Teilton bei 3,93 × 523,25 Hz ≈ 2056 Hz; im
        // Anfangsfenster deutlich über leeren Bändern, aber unter dem
        // Hauptanteil des Pops (500–1100 Hz).
        const teiltonHz = 523.25 * 3.93;
        final teilton = klick.dftBetrag(0, 0.008, teiltonHz);
        final leer1 = klick.dftBetrag(0, 0.008, 1500);
        final leer2 = klick.dftBetrag(0, 0.008, 2700);
        final popMax = klick.dftMaximum(
          0,
          0.008,
          fMinHz: 300,
          fMaxHz: 1900,
          schrittHz: 1,
        );
        final pop = klick.dftBetrag(0, 0.008, popMax);
        expect(
          teilton,
          greaterThan(math.max(leer1, leer2) * 3),
          reason:
              'AK1.4: Marimba-Teilton bei ${teiltonHz.toStringAsFixed(0)} Hz '
              'ist vorhanden (DFT $teilton gegen leere Bänder $leer1 / $leer2).',
        );
        expect(
          teilton,
          lessThan(pop * 0.5),
          reason:
              'AK1.4: Der Marimba-Anteil ist leicht – der Pop '
              '(Maximum bei $popMax Hz, DFT $pop) dominiert.',
        );
      });
    });
  });
}
