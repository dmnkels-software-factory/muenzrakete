import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import '../../tools/gen_sounds.dart';

/// Bausteine und Gerüst des Sound-Generators (Issue „Töne überarbeiten“):
/// AP1 – Reproduzierbares Skriptgerüst und Klick-Pop (deterministischer
/// Zufall, Pegelstufe, WAV-Schreiber, Pop mit Gleiten), AP2 – Münze als
/// Doppelglocke mit Hall (FM-Glocke, Schroeder-Hall, E7 und B7), AP3 –
/// Hinweis als gedämpftes Marimba-Duett (G4 dann C5, Hall 12 %), AP4 –
/// Erfolg als Marimba-Arpeggio C5–E5–G5–C6 mit Glocke C7 und Glitzer am Ende
/// (Hall 20 %) und AP5 – Level-Aufstieg als Marimba-Arpeggio C5–E6 über
/// C-Dur-Pad mit zwei Glocken und Glitzer (Hall 22 %), dazu die Dur-Prüfung
/// aller fünf Effekte.
void main() {
  group('Rng (AK1.1: fester Seed)', () {
    test('gleicher Seed liefert dieselbe Folge, alle Werte in [0, 1)', () {
      final a = Rng(klangSeed), b = Rng(klangSeed);
      for (var i = 0; i < 1000; i++) {
        final x = a.nextDouble(), y = b.nextDouble();
        expect(x, y, reason: 'Seed $klangSeed muss die Folge festlegen.');
        expect(x, inInclusiveRange(0.0, 1.0 - 1e-9));
        expect(y, inInclusiveRange(0.0, 1.0 - 1e-9));
      }
    });

    test('nextDouble füllt [0, 1) gleichmäßig aus (nicht nur [0, 1/256))', () {
      // Review zu #99: Ein Bereichs-Check allein erkennt einen Generator nicht,
      // der fast nur Werte nahe 0 liefert. Deshalb die Verteilung über viele
      // Werte: Mittelwert um 0,5, und beide Ränder werden erreicht.
      final rng = Rng(klangSeed);
      var summe = 0.0, minimum = 1.0, maximum = 0.0;
      const anzahl = 10000;
      for (var i = 0; i < anzahl; i++) {
        final v = rng.nextDouble();
        summe += v;
        minimum = math.min(minimum, v);
        maximum = math.max(maximum, v);
      }
      expect(
        summe / anzahl,
        inInclusiveRange(0.45, 0.55),
        reason: 'Gleichverteilt in [0, 1): Mittelwert nahe 0,5.',
      );
      expect(minimum, lessThan(0.05), reason: 'Kleine Werte kommen vor.');
      expect(maximum, greaterThan(0.95), reason: 'Große Werte kommen vor.');
    });

    test('nextBipolar ist symmetrisch um 0 (Rauschen, kein Gleichimpuls)', () {
      final rng = Rng(klangSeed);
      var summe = 0.0, minimum = 1.0, maximum = -1.0;
      const anzahl = 10000;
      for (var i = 0; i < anzahl; i++) {
        final v = rng.nextBipolar();
        summe += v;
        minimum = math.min(minimum, v);
        maximum = math.max(maximum, v);
      }
      expect(
        summe / anzahl,
        inInclusiveRange(-0.05, 0.05),
        reason:
            'Gleichverteilt in [−1, 1): Mittelwert nahe 0 – ein Anschlag aus '
            'fast nur −1 wäre ein DC-Impuls statt Rauschen.',
      );
      expect(minimum, lessThan(-0.95), reason: 'Negative Werte kommen vor.');
      expect(maximum, greaterThan(0.95), reason: 'Positive Werte kommen vor.');
    });

    test('anderer Seed liefert eine andere Folge', () {
      final a = Rng(klangSeed), b = Rng(klangSeed + 1);
      var gleich = 0;
      for (var i = 0; i < 100; i++) {
        if (a.nextDouble() == b.nextDouble()) gleich++;
      }
      expect(
        gleich,
        0,
        reason: 'Unterschiedliche Seeds, unterschiedliche Werte.',
      );
    });

    test('Seed 0 wird abgelehnt (Xorshift bliebe sonst stehen)', () {
      expect(() => Rng(0), throwsArgumentError);
    });
  });

  group('Pegelstufe', () {
    test(
      'ausblenden60ms lässt den Anfang unangetastet und endet exakt bei 0',
      () {
        const dauer = 0.5;
        final n = anzahlSamples(dauer);
        final x = Float64List(n);
        for (var i = 0; i < n; i++) {
          x[i] = 1.0;
        }
        ausblenden60ms(x);
        final rampenStart = n - anzahlSamples(ausblendenDauer);
        for (var i = 0; i < rampenStart; i++) {
          expect(
            x[i],
            1.0,
            reason: 'Vor den letzten 60 ms ändert sich nichts.',
          );
        }
        expect(x.last, 0.0, reason: 'Letztes Sample exakt 0 (kein Abreißen).');
        // Kubische Rampe: Mitte der Ausblendung auf 1/8.
        expect(
          x[rampenStart + anzahlSamples(ausblendenDauer) ~/ 2],
          closeTo(0.125, 1e-3),
        );
      },
    );

    test('ausblenden60ms drückt die letzten 5 ms unter −60 dB des Pegels', () {
      final n = anzahlSamples(0.5);
      final x = Float64List.fromList(List<double>.filled(n, 1.0));
      ausblenden60ms(x);
      final ende = anzahlSamples(0.005);
      var peakHinten = 0.0;
      for (var i = n - ende; i < n; i++) {
        peakHinten = math.max(peakHinten, x[i].abs());
      }
      expect(
        peakHinten,
        lessThan(1e-3),
        reason:
            'Peak der letzten 5 ms weit unter −50 dBFS '
            '(bei 0 dBFS-Signal rechnerisch −64,7 dB).',
      );
    });

    test('normalisierenAuf hält den Zielpegel nach int16-Rundung ein', () {
      final sin = Float64List(anzahlSamples(0.1));
      for (var i = 0; i < sin.length; i++) {
        sin[i] = 0.4 * math.sin(2 * math.pi * 1000 * i / sampleRate);
      }
      final klickPegel = normalisierenAuf(sin, klickSpitzeDbFs);
      final spitzeKlick = int16SpitzeDbFs(klickPegel);
      expect(
        spitzeKlick,
        closeTo(klickSpitzeDbFs, 0.1),
        reason: 'Spitze −14 dB (±2 dB laut AK1.2), hier exakt.',
      );
      expect(
        spitzeKlick,
        lessThanOrEqualTo(klickSpitzeDbFs),
        reason: 'Nie lauter als das Ziel (Rundung Richtung Null).',
      );

      final laut = normalisierenAuf(sin, -8);
      final spitzeLaut = int16SpitzeDbFs(laut);
      expect(
        spitzeLaut,
        lessThanOrEqualTo(-8),
        reason: 'Ziel −8 dB wird nie überschritten (AK1.2: nie über −8 dB).',
      );
      expect(spitzeLaut, greaterThan(-8.2));
    });

    test('hochpass90 dämpft tiefe Frequenzen und lässt hohe durch', () {
      double rms(double f) {
        final x = Float64List(anzahlSamples(0.2));
        for (var i = 0; i < x.length; i++) {
          x[i] = math.sin(2 * math.pi * f * i / sampleRate);
        }
        final y = hochpass90(x);
        var summe = 0.0;
        for (final v in y) {
          summe += v * v;
        }
        return math.sqrt(summe / y.length);
      }

      expect(rms(50), lessThan(0.6 * 0.7071), reason: '50 Hz werden gedämpft.');
      expect(
        rms(1000),
        greaterThan(0.98 * 0.7071),
        reason: '1 kHz geht fast unverändert durch.',
      );
    });
  });

  group('WAV-Schreiber (Format unverändert: PCM 16 bit mono 44100 Hz)', () {
    test('wavBytes schreibt den 44-Byte-Header und die Samples', () {
      final x = Float64List.fromList([0.5, -1.0, 0.0, 0.00001]);
      final bytes = wavBytes(x);
      expect(
        bytes.length,
        44 + 8,
        reason: '44 Byte Header + 2 Byte je Sample.',
      );
      expect(ascii(bytes, 0, 4), 'RIFF');
      final d = ByteData.view(bytes.buffer);
      expect(d.getUint32(4, Endian.little), 36 + 8);
      expect(ascii(bytes, 8, 12), 'WAVE');
      expect(ascii(bytes, 12, 16), 'fmt ');
      expect(d.getUint32(16, Endian.little), 16, reason: 'PCM-Blockgröße.');
      expect(d.getUint16(20, Endian.little), 1, reason: 'PCM.');
      expect(d.getUint16(22, Endian.little), 1, reason: 'mono.');
      expect(d.getUint32(24, Endian.little), sampleRate);
      expect(d.getUint32(28, Endian.little), sampleRate * 2);
      expect(d.getUint16(32, Endian.little), 2);
      expect(d.getUint16(34, Endian.little), 16, reason: '16 Bit.');
      expect(ascii(bytes, 36, 40), 'data');
      expect(d.getUint32(40, Endian.little), 8);
      // Rundung Richtung Null und Clamping.
      expect(d.getInt16(44, Endian.little), 16383);
      expect(d.getInt16(46, Endian.little), -32767);
      expect(d.getInt16(48, Endian.little), 0);
      expect(
        d.getInt16(50, Endian.little),
        0,
        reason: '0,00001 · 32767 = 0,33 → Richtung Null 0.',
      );
    });

    test('wavSchreiben legt die Datei mit identischem Inhalt an', () {
      final verzeichnis = Directory.systemTemp.createTempSync('gen_sounds');
      addTearDown(() => verzeichnis.deleteSync(recursive: true));
      final x = Float64List.fromList(
        List<double>.generate(100, (i) => i / 100),
      );
      final bytes = wavSchreiben('${verzeichnis.path}/test.wav', x);
      expect(File('${verzeichnis.path}/test.wav').readAsBytesSync(), bytes);
    });
  });

  group('Bausteine', () {
    test('pop gleitet exponentiell von 1100 Hz auf 520 Hz', () {
      final n = anzahlSamples(klickDauer);
      final p = pop(1100, 520, n);
      // Erste Periode: 1100 Hz ist nur bei t = 0 erreicht, im ersten
      // Millisekunde gleitet der Ton bereits (1076 Hz im Mittel).
      final erstePeriode = sampleRate / ersterNulldurchgangAbstand(p);
      expect(
        erstePeriode,
        closeTo(1100, 1100 * 0.03),
        reason: 'AK1.4: Gleiten beginnt bei ca. 1100 Hz (±3 %).',
      );
      // Am Ende ist das Gleiten abgeschlossen (e^(−60/12) ≈ 0,7 %).
      final ende = dftMaximum(p, n ~/ 2, n, 400, 700);
      expect(
        ende,
        closeTo(520, 520 * 0.03),
        reason: 'AK1.4: Pop endet bei ca. 520 Hz (±3 %).',
      );
      expect(p[0], 0.0, reason: 'Beginnt ohne Knacksen bei Phase 0.');
      // Ausklang 38 ms: Amplitude nach 38 ms auf e^(−1) gefallen.
      final anfang = fensterPeak(p, 0, anzahlSamples(0.002));
      final spaeter = fensterPeak(
        p,
        anzahlSamples(0.038),
        anzahlSamples(0.040),
      );
      expect(spaeter / anfang, closeTo(math.exp(-1), 0.05));
    });

    test('marimba ist deterministisch, klingt ab und hat Teiltöne', () {
      const f = 523.25;
      final n = anzahlSamples(0.3);
      final a = marimba(f, n, rng: Rng(klangSeed));
      final b = marimba(f, n, rng: Rng(klangSeed));
      expect(a, b, reason: 'Gleicher Seed → identischer Puffer.');
      // Anderer Seed → ein anderer Anschlag: Die ersten 4 ms (der Rauschimpuls)
      // unterscheiden sich deutlich, nicht nur in letzten Nachkommastellen.
      // Ein Generator, der fast konstant −1 liefert, würde hier einen
      // gleichförmigen DC-Impuls erzeugen – die Differenz bliebe nahe 0.
      final c = marimba(f, n, rng: Rng(klangSeed + 1));
      final anschlagSamples = anzahlSamples(marimbaAnschlagDauer) + 1;
      var summe = 0.0;
      for (var i = 0; i < anschlagSamples; i++) {
        final d = a[i] - c[i];
        summe += d * d;
      }
      final rms = math.sqrt(summe / anschlagSamples);
      expect(
        rms,
        greaterThanOrEqualTo(0.02),
        reason:
            'Anschlag-Rauschen hängt vom Seed ab (RMS der Differenz über die '
            'ersten 4 ms ≥ 0,02 bei marimbaAnschlagAmplitude '
            '$marimbaAnschlagAmplitude; gemessen ${rms.toStringAsFixed(4)}).',
      );
      // Der Rauschimpuls hat Energie in den ersten 4 ms und endet dort: Die
      // Töne (Grundton, Teiltöne) sind seed-unabhängig, dahinter ist die
      // Differenz exakt 0.
      var dahinter = 0.0;
      for (var i = anschlagSamples; i < n; i++) {
        final d = a[i] - c[i];
        dahinter = math.max(dahinter, d.abs());
      }
      expect(dahinter, 0.0, reason: 'Nach dem Anschlag kein Rauschen mehr.');

      // Grundton dominiert nach dem Anschlag, Teilton 3,93 fach ist messbar.
      final von = anzahlSamples(0.02), bis = anzahlSamples(0.1);
      final grund = dftBetrag(a, von, bis, f);
      final teilton = dftBetrag(a, von, bis, f * marimbaTeilton1Faktor);
      final leer = dftBetrag(a, von, bis, f * 2.0);
      expect(grund, greaterThan(teilton * 2), reason: 'Grundton am stärksten.');
      expect(teilton, greaterThan(leer * 2), reason: '3,93-facher Teilton da.');
      // Ausklang 0,35 s: Grundton 300 ms später auf e^(−0,3/0,35) abgeklungen
      // (DFT-Beträge zweier gleich langer Fenster um 100 und 400 ms).
      final nLang = anzahlSamples(0.5);
      final lang = marimba(f, nLang, rng: Rng(klangSeed));
      final frueh = dftBetrag(
        lang,
        anzahlSamples(0.05),
        anzahlSamples(0.15),
        f,
      );
      final spaet = dftBetrag(
        lang,
        anzahlSamples(0.35),
        anzahlSamples(0.45),
        f,
      );
      expect(spaet / frueh, closeTo(math.exp(-0.3 / marimbaGrundtonTau), 0.03));
      expect(
        a[0],
        0.0,
        reason: 'Beginnt bei 0 (Hann-Anschlag, Sinus Phase 0).',
      );
    });

    test('gedämpfte Marimba: Teiltöne 3 dB leiser, Ausklang 0,28 s', () {
      const f = 523.25;
      final n = anzahlSamples(0.5);
      final offen = marimba(f, n, rng: Rng(klangSeed));
      final gedaempft = marimba(f, n, rng: Rng(klangSeed), gedaempft: true);
      double teilton(Float64List x) => dftBetrag(
        x,
        anzahlSamples(0.01),
        anzahlSamples(0.06),
        f * marimbaTeilton1Faktor,
      );
      expect(
        teilton(gedaempft) / teilton(offen),
        lessThan(0.85),
        reason: 'Obere Teiltöne 3 dB leiser (Faktor 0,71).',
      );
      double grund(Float64List x) =>
          dftBetrag(x, anzahlSamples(0.4), anzahlSamples(0.45), f);
      expect(
        grund(gedaempft) / grund(offen),
        lessThan(0.85),
        reason: 'Grundton klingt mit 0,28 s schneller ab als mit 0,35 s.',
      );
    });
  });

  group('klick (AK1.1–AK1.4)', () {
    final klick = pegelstufe(baueKlick(), klickSpitzeDbFs);

    test('dauert 0,08 s', () {
      expect(klick.length, anzahlSamples(0.08));
      expect(klick.length / sampleRate, closeTo(0.08, 0.005));
    });

    test('Spitze −14 dB (±2 dB), nie über −8 dB', () {
      final spitze = int16SpitzeDbFs(klick);
      expect(spitze, closeTo(klickSpitzeDbFs, 2), reason: 'AK1.2.');
      expect(spitze, lessThanOrEqualTo(-8), reason: 'AK1.2: Obergrenze.');
    });

    test('klingt weich aus: letzte 5 ms unter −50 dBFS, Endwert 0', () {
      final n = klick.length;
      final ende = anzahlSamples(0.005);
      var peakHinten = 0.0;
      for (var i = n - ende; i < n; i++) {
        peakHinten = math.max(peakHinten, klick[i].abs());
      }
      // Der Puffer ist auf −14 dBFS normiert: Amplitude 1,0 = 0 dBFS.
      expect(
        20 * math.log(peakHinten) / math.ln10,
        lessThan(-50),
        reason: 'AK1.3: Peak der letzten 5 ms unter −50 dBFS.',
      );
      expect(klick.last, 0.0, reason: 'Letztes Sample exakt 0.');
      // Ausblendrampe: Fenster-Peaks fallen über die letzten 60 ms ab
      // (Beginn 20 ms, Mitte 40 ms, Ende 55 ms).
      double fenster(int vonMs) => fensterPeak(
        klick,
        anzahlSamples(vonMs / 1000),
        anzahlSamples((vonMs + 5) / 1000),
      );
      expect(fenster(20), greaterThan(fenster(40) * 4));
      expect(fenster(40), greaterThan(fenster(55) * 3));
    });

    test('ist ein Pop mit Gleiten 1100 → 520 Hz (±3 %)', () {
      final n = klick.length;
      // Ende: im gemischten Klick dominiert 520 Hz (Pop-Ende, C5-Marimba daneben).
      final ende = dftMaximum(
        klick,
        n * 3 ~/ 4,
        n - anzahlSamples(0.005),
        400,
        700,
      );
      expect(
        ende,
        closeTo(520, 520 * 0.03),
        reason: 'AK1.4: endet bei ca. 520 Hz.',
      );
      // Anfang: der Marimba-Teilton (3,93 × C5) verschiebt die Nulldurchgänge
      // des Gemischs; ohne den Marimba-Anteil bleibt der reine Pop, dessen
      // erste Periode dem Gleitstart bei 1100 Hz entspricht.
      final roh = baueKlick();
      final m = marimba(523.25, n, rng: Rng(klangSeed));
      final popAnteil = Float64List(n);
      for (var i = 0; i < n; i++) {
        popAnteil[i] = roh[i] - 0.25 * m[i];
      }
      final erstePeriode = sampleRate / ersterNulldurchgangAbstand(popAnteil);
      expect(
        erstePeriode,
        closeTo(1100, 1100 * 0.03),
        reason: 'AK1.4: Gleiten beginnt bei ca. 1100 Hz.',
      );
    });

    test(
      'hat einen leichten Marimba-Anteil (Teilton 3,93 × C5 ist messbar)',
      () {
        // Im ersten Viertel: Teilton bei 2057 Hz deutlich über leerem Band.
        final bis = anzahlSamples(0.02);
        final teilton = dftBetrag(
          klick,
          0,
          bis,
          klickMarimbaHz * marimbaTeilton1Faktor,
        );
        final leer = dftBetrag(klick, 0, bis, 1450);
        expect(
          teilton,
          greaterThan(leer * 2),
          reason: 'AK1.4: Marimba-Anteil.',
        );
      },
    );
  });

  group('Glocke (AP2: FM-Klang)', () {
    test(
      'besselJ liefert die bekannten Werte für den Modulationsindex 1,5',
      () {
        expect(besselJ(0, 1.5), closeTo(0.5118277, 1e-6));
        expect(besselJ(1, 1.5), closeTo(0.5579365, 1e-6));
        expect(besselJ(2, 1.5), closeTo(0.2320877, 1e-6));
        expect(besselJ(3, 1.5), closeTo(0.0609633, 1e-6));
        expect(
          besselJ(-1, 1.5),
          closeTo(-0.5579365, 1e-6),
          reason: 'J_−1 = −J_1.',
        );
        expect(
          besselJ(-2, 1.5),
          closeTo(0.2320877, 1e-6),
          reason: 'J_−2 = J_2.',
        );
        expect(
          besselJ(8, 1.5).abs(),
          lessThan(1e-5),
          reason: 'Ab k = 8 vernachlässigbar.',
        );
      },
    );

    test('ist die FM-Schwingung sin(ωc·t + I·sin(ωm·t)), bandbegrenzt', () {
      // Bei tiefer Frequenz liegen alle Seitenbänder unter der Halben
      // Abtastrate: Die Reihe muss der direkten Sinusform entsprechen.
      const f = 500.0;
      final x = glocke(f, anzahlSamples(0.1));
      var groessterUnterschied = 0.0;
      for (var i = 0; i < x.length; i++) {
        final t = i / sampleRate;
        final direkt =
            math.exp(-t / glockeAusklangTau) *
            math.sin(
              2 * math.pi * f * t +
                  glockeModulationsIndex *
                      math.sin(
                        2 * math.pi * f * glockeModulationsVerhaeltnis * t,
                      ),
            );
        groessterUnterschied = math.max(
          groessterUnterschied,
          (x[i] - direkt).abs(),
        );
      }
      expect(
        groessterUnterschied,
        lessThan(1e-5),
        reason: 'Jacobi–Anger-Reihe = FM-Schwingung (ohne Alias identisch).',
      );
    });

    test('FM-Spektrum: Träger bei f, Seitenbänder bei 2,2/4,2 und 5,4/7,4 fach', () {
      const f = muenzeErsteGlockeHz;
      final x = glocke(f, anzahlSamples(0.3));
      final von = anzahlSamples(0.01), bis = anzahlSamples(0.11);
      final traeger = dftBetrag(x, von, bis, f);
      // FM mit Index 1,5: J1 = 0,558 gegen J0 = 0,512 → Seitenbänder bei
      // (1 ∓ 3,2) f = 2,2 f und 4,2 f etwa 1,09-fach so stark wie der Träger;
      // J2 = 0,232 → 5,4 f und 7,4 f etwa 0,45-fach; dazwischen (3,2 f) nichts.
      expect(
        dftMaximum(x, von, bis, f * 0.9, f * 1.1),
        closeTo(f, f * 0.03),
        reason: 'Träger (E7) ist das Maximum im ±10 %-Fenster.',
      );
      for (final (faktor, bereich) in const [
        (2.2, [0.95, 1.25]),
        (4.2, [0.95, 1.25]),
        (5.4, [0.35, 0.55]),
        (7.4, [0.35, 0.55]),
      ]) {
        expect(
          dftBetrag(x, von, bis, f * faktor) / traeger,
          inInclusiveRange(bereich[0], bereich[1]),
          reason: 'Seitenband bei $faktor f wie J_k(1,5)/J_0(1,5).',
        );
      }
      expect(
        dftBetrag(x, von, bis, f * 3.2),
        lessThan(traeger * 0.01),
        reason: 'Zwischen den Seitenbändern (3,2 f) ist nichts – inharmonisch.',
      );
    });

    test('bandbegrenzt: kein Alias im Hörbereich bei der hohen Glocke B7', () {
      // Direkt ausgewertet aliasesen 10,6 × B7 (41,9 kHz) auf 220 Hz und
      // 8,6 × B7 auf 10,1 kHz mit J_3 = 0,061 – hier fehlen beide.
      const f = muenzeZweiteGlockeHz;
      final x = glocke(f, anzahlSamples(0.3));
      final von = anzahlSamples(0.01), bis = anzahlSamples(0.11);
      final traeger = dftBetrag(x, von, bis, f);
      for (final alias in const [220.0, 10122.0, 14863.0]) {
        expect(
          dftBetrag(x, von, bis, alias),
          lessThan(traeger * 0.001),
          reason: 'Kein Alias bei ${alias.toStringAsFixed(0)} Hz.',
        );
      }
      expect(x[0], 0.0, reason: 'sin(0 + I·sin 0) = 0: kein Sprung am Anfang.');
    });

    test('klingt mit 0,4 s ab und beginnt ohne Knacksen bei 0', () {
      const f = muenzeErsteGlockeHz;
      final x = glocke(f, anzahlSamples(0.5));
      final frueh = dftBetrag(x, anzahlSamples(0.05), anzahlSamples(0.15), f);
      final spaet = dftBetrag(x, anzahlSamples(0.35), anzahlSamples(0.45), f);
      expect(
        spaet / frueh,
        closeTo(math.exp(-0.3 / glockeAusklangTau), 0.03),
        reason: 'Träger 300 ms später auf e^(−0,3/0,4) abgeklungen.',
      );
      expect(x[0], 0.0, reason: 'sin(0 + I·sin 0) = 0: kein Sprung am Anfang.');
      expect(
        glocke(f, 100),
        glocke(f, 100),
        reason: 'Ohne Zufall, deterministisch.',
      );
    });
  });

  group('Hall (AP2: Schroeder)', () {
    test(
      'Mischanteil 0 lässt das Signal unverändert (Klick bleibt trocken)',
      () {
        final x = pop(1100, 520, anzahlSamples(0.08));
        expect(hall(x, 0), x, reason: 'Kein Hall → identische Kopie.');
      },
    );

    test(
      'Kammfilter: Echozug im Abstand d, der mit der Rückkopplung abklingt',
      () {
        final x = Float64List(anzahlSamples(0.2));
        x[0] = 1.0; // Impuls
        const d = 1000;
        final y = kammFilter(x, d, 0.7);
        expect(y[0], 0.0, reason: 'Kamm gibt den Direktschall nicht durch.');
        expect(
          y[d],
          closeTo(1.0, 1e-12),
          reason: 'Erstes Echo nach d Samples.',
        );
        expect(y[2 * d], closeTo(0.7, 1e-12));
        expect(y[3 * d], closeTo(0.49, 1e-12), reason: 'drittes Echo 0,7².');
        var sonst = 0.0;
        for (var i = 0; i < y.length; i++) {
          if (i % d != 0) sonst = math.max(sonst, y[i].abs());
        }
        expect(sonst, 0.0, reason: 'Nur an den Echozeiten ist etwas.');
      },
    );

    test('Allpass hat Einheitsverstärkung (färbt nur, verstärkt nicht)', () {
      final x = Float64List(anzahlSamples(0.3));
      for (var i = 0; i < x.length; i++) {
        x[i] = math.sin(2 * math.pi * 1000 * i / sampleRate);
      }
      final y = allpassFilter(x, anzahlSamples(0.005), 0.7);
      final von = anzahlSamples(0.05), bis = x.length;
      double rms(Float64List z) {
        var s = 0.0;
        for (var i = von; i < bis; i++) {
          s += z[i] * z[i];
        }
        return math.sqrt(s / (bis - von));
      }

      expect(rms(y) / rms(x), closeTo(1.0, 0.01), reason: '|H| = 1.');
    });

    test('Schroeder-Hall: trocken skaliert, Echos erst ab 29,7 ms, deterministisch', () {
      final x = Float64List(anzahlSamples(0.6));
      x[0] = 1.0;
      const m = 0.12;
      final y = hall(x, m);
      expect(y.length, x.length, reason: 'Gleiche Länge wie die Eingabe.');
      expect(
        y[0],
        closeTo(1 - m, 1e-12),
        reason: 'Trockenanteil mit 1 − 12 %.',
      );
      final ersterKamm = anzahlSamples(hallKammVerzoegerungenMs.first / 1000);
      var davor = 0.0;
      for (var i = 1; i < ersterKamm; i++) {
        davor = math.max(davor, y[i].abs());
      }
      expect(
        davor,
        0.0,
        reason: 'Vor dem ersten Kammfilter (29,7 ms) kein Hall.',
      );
      var danach = 0.0;
      for (var i = ersterKamm; i < y.length; i++) {
        danach = math.max(danach, y[i].abs());
      }
      expect(danach, greaterThan(0.01), reason: 'Nachhall vorhanden (12 %).');
      expect(y, hall(x, m), reason: 'Deterministisch.');
      // Nachhall klingt ab: 300–400 ms deutlich leiser als 50–150 ms.
      double rms(int vonMs, int bisMs) {
        var s = 0.0;
        for (
          var i = anzahlSamples(vonMs / 1000);
          i < anzahlSamples(bisMs / 1000);
          i++
        ) {
          s += y[i] * y[i];
        }
        return math.sqrt(s / anzahlSamples((bisMs - vonMs) / 1000));
      }

      expect(
        rms(300, 400),
        lessThan(rms(50, 150) / 4),
        reason: 'Rückkopplung 0,7: Nachhall nach 300 ms um mehr als 12 dB gefallen.',
      );
    });
  });

  group('muenze (AK2.1–AK2.4)', () {
    final roh = baueMuenze();
    final muenze = pegelstufe(
      roh,
      muenzeSpitzeDbFs,
      hallAnteil: muenzeHallAnteil,
    );

    test('dauert 0,55 s (±10 ms)', () {
      expect(muenze.length, anzahlSamples(muenzeDauer));
      expect(
        muenze.length / sampleRate,
        closeTo(0.55, 0.010),
        reason: 'AK2.1.',
      );
    });

    test('Spitze −10 dB (±2 dB), nie über −8 dB', () {
      final spitze = int16SpitzeDbFs(muenze);
      expect(spitze, closeTo(muenzeSpitzeDbFs, 2), reason: 'AK2.2.');
      expect(spitze, lessThanOrEqualTo(-8), reason: 'AK2.2: Obergrenze.');
    });

    test('besteht aus zwei Glockenanschlägen E7 dann B7 (45 ms Abstand)', () {
      // Struktur: E7 ab 0, B7 ab 45 ms, beide über die restliche Dauer.
      final n = anzahlSamples(muenzeDauer);
      final abstand = anzahlSamples(muenzeGlockenAbstand);
      expect(abstand / sampleRate, closeTo(0.045, 0.002));
      final erwartet = glocke(muenzeErsteGlockeHz, n);
      addiereAn(erwartet, glocke(muenzeZweiteGlockeHz, n - abstand), abstand);
      expect(roh, erwartet, reason: 'E7 + B7 um 45 ms versetzt.');

      // Klang der fertigen Datei: am Anfang dominiert E7 (±3 %) ...
      final e7 = dftMaximum(
        muenze,
        0,
        anzahlSamples(0.040),
        muenzeErsteGlockeHz * 0.9,
        muenzeErsteGlockeHz * 1.1,
      );
      expect(e7, closeTo(2637, 2637 * 0.03), reason: 'AK2.3: E7 ca. 2637 Hz.');
      // ... danach ist B7 (±3 %) dazu gekommen, E7 bleibt.
      final von = anzahlSamples(0.060), bis = anzahlSamples(0.160);
      final b7 = dftMaximum(
        muenze,
        von,
        bis,
        muenzeZweiteGlockeHz * 0.9,
        muenzeZweiteGlockeHz * 1.1,
      );
      expect(b7, closeTo(3951, 3951 * 0.03), reason: 'AK2.3: B7 ca. 3951 Hz.');
      expect(
        dftMaximum(muenze, von, bis, 2400, 2900),
        closeTo(2637, 2637 * 0.03),
        reason: 'Die erste Glocke klingt weiter.',
      );
      // B7 fehlt vor dem zweiten Anschlag fast völlig.
      final b7Frueh = dftBetrag(
        muenze,
        0,
        anzahlSamples(0.040),
        muenzeZweiteGlockeHz,
      );
      final b7Spaet = dftBetrag(
        muenze,
        von,
        anzahlSamples(0.100),
        muenzeZweiteGlockeHz,
      );
      expect(
        20 * math.log(b7Frueh / b7Spaet) / math.ln10,
        lessThan(-40),
        reason: 'AK2.3: Vor 40 ms kein B7 (zweiter Anschlag kommt später).',
      );

      // Einsatz von B7: Band um 3951 Hz in 8-ms-Fenstern (Hop 1 ms) erreicht
      // die Hälfte seines Plateaus, wenn das Fenster zur Hälfte auf dem
      // Anschlag liegt → Fensterstart + 4 ms = Anschlag.
      final plateau = dftBetrag(
        muenze,
        anzahlSamples(0.060),
        anzahlSamples(0.068),
        muenzeZweiteGlockeHz,
      );
      double rel(int ms) =>
          dftBetrag(
            muenze,
            anzahlSamples(ms / 1000),
            anzahlSamples((ms + 8) / 1000),
            muenzeZweiteGlockeHz,
          ) /
          plateau;
      var einsatz = -1.0;
      for (var ms = 30; ms <= 60; ms++) {
        if (rel(ms) >= 0.5) {
          einsatz = ms + 4.0;
          break;
        }
      }
      expect(
        einsatz,
        closeTo(45, 10),
        reason: 'AK2.3: Zweiter Anschlag 45 ms nach dem ersten (±10 ms).',
      );
    });

    test('klingt über die letzten 60 ms weich aus, kein Knacksen', () {
      final n = muenze.length;
      // 5-ms-Fenster-Peaks über die letzten 60 ms fallen monoton.
      final fenster = <double>[];
      for (var ms = 60; ms >= 5; ms -= 5) {
        fenster.add(
          fensterPeak(
            muenze,
            n - anzahlSamples(ms / 1000),
            n - anzahlSamples((ms - 5) / 1000),
          ),
        );
      }
      for (var i = 1; i < fenster.length; i++) {
        expect(
          fenster[i],
          lessThanOrEqualTo(fenster[i - 1] * 1.2),
          reason:
              'AK2.4: Ausblendrampe fällt (${fenster.map((f) => f.toStringAsFixed(4)).join(', ')}).',
        );
      }
      expect(
        fenster.last * 300,
        lessThan(fenster.first),
        reason:
            'AK2.4: Von Beginn der Ausblendung bis kurz vor Ende fällt '
            'der Pegel um weit mehr als 25 dB.',
      );
      final ende = anzahlSamples(0.005);
      expect(
        20 * math.log(fensterPeak(muenze, n - ende, n)) / math.ln10,
        lessThan(-50),
        reason: 'AK2.4: Peak der letzten 5 ms unter −50 dBFS.',
      );
      expect(
        muenze.last,
        0.0,
        reason: 'AK2.4: Endet exakt bei 0, kein Abbruch.',
      );
    });

    test('hat leichten Hall: erst ab 29,7 ms weicht die Datei vom Trockensignal ab', () {
      final trocken = pegelstufe(roh, muenzeSpitzeDbFs);
      final ersterKamm = anzahlSamples(hallKammVerzoegerungenMs.first / 1000);
      // Beide Versionen sind auf dieselbe Spitze normiert; vor dem ersten
      // Echo ist die Datei mit Hall ein Vielfaches der trockenen.
      var zaehler = 0.0, nenner = 0.0;
      for (var i = 0; i < ersterKamm; i++) {
        zaehler += muenze[i] * trocken[i];
        nenner += trocken[i] * trocken[i];
      }
      final gewinn = zaehler / nenner;
      var davor = 0.0, danach = 0.0;
      for (var i = 0; i < ersterKamm; i++) {
        davor = math.max(davor, (muenze[i] - gewinn * trocken[i]).abs());
      }
      for (var i = ersterKamm; i < muenze.length; i++) {
        danach = math.max(danach, (muenze[i] - gewinn * trocken[i]).abs());
      }
      expect(davor, lessThan(1e-9), reason: 'Vor 29,7 ms nur Trockensignal.');
      expect(
        danach,
        greaterThan(0.005),
        reason: 'Danach setzt der Nachhall ein.',
      );
      // Glocken klingen weiter mit 0,4 s ab (der leichte Hall ändert das kaum).
      final frueh = dftBetrag(
        muenze,
        anzahlSamples(0.05),
        anzahlSamples(0.15),
        muenzeErsteGlockeHz,
      );
      final spaet = dftBetrag(
        muenze,
        anzahlSamples(0.35),
        anzahlSamples(0.45),
        muenzeErsteGlockeHz,
      );
      expect(spaet / frueh, closeTo(math.exp(-0.3 / glockeAusklangTau), 0.05));
    });
  });

  group('hinweis (AK3.1–AK3.4)', () {
    final roh = baueHinweis();
    final hinweis = pegelstufe(
      roh,
      hinweisSpitzeDbFs,
      hallAnteil: hinweisHallAnteil,
    );

    test('dauert 0,7 s (±10 ms)', () {
      expect(hinweis.length, anzahlSamples(hinweisDauer));
      expect(
        hinweis.length / sampleRate,
        closeTo(0.7, 0.010),
        reason: 'AK3.1.',
      );
    });

    test('Spitze −11 dB (±2 dB), nie über −8 dB', () {
      final spitze = int16SpitzeDbFs(hinweis);
      expect(spitze, closeTo(hinweisSpitzeDbFs, 2), reason: 'AK3.2.');
      expect(spitze, lessThanOrEqualTo(-8), reason: 'AK3.2: Obergrenze.');
    });

    test('besteht aus zwei gedämpften Marimba-Tönen G4 dann C5 (110 ms)', () {
      // Struktur: G4 ab 0, C5 ab 110 ms, beide gedämpft und über die restliche
      // Dauer klingend; ein eigener Generator mit festem Seed je Aufruf.
      final n = anzahlSamples(hinweisDauer);
      final abstand = anzahlSamples(hinweisTonAbstand);
      expect(abstand / sampleRate, closeTo(0.110, 0.002));
      final rng = Rng(klangSeed);
      final erwartet = marimba(
        hinweisErsterTonHz,
        n,
        rng: rng,
        gedaempft: true,
      );
      addiereAn(
        erwartet,
        marimba(hinweisZweiterTonHz, n - abstand, rng: rng, gedaempft: true),
        abstand,
      );
      expect(roh, erwartet, reason: 'G4 + C5 um 110 ms versetzt, gedämpft.');
      expect(roh, baueHinweis(), reason: 'Deterministisch (fester Seed).');
      // Offene (nicht gedämpfte) Marimba-Töne wären ein anderer Klang.
      final rngOffen = Rng(klangSeed);
      final offen = marimba(hinweisErsterTonHz, n, rng: rngOffen);
      addiereAn(
        offen,
        marimba(hinweisZweiterTonHz, n - abstand, rng: rngOffen),
        abstand,
      );
      expect(roh, isNot(offen), reason: 'AK3.3: gedämpft, nicht offen.');

      // Klang der fertigen Datei: am Anfang dominiert G4 (±3 %) ...
      final g4 = dftMaximum(
        hinweis,
        0,
        anzahlSamples(0.080),
        hinweisErsterTonHz * 0.9,
        hinweisErsterTonHz * 1.1,
      );
      expect(g4, closeTo(392, 392 * 0.03), reason: 'AK3.3: G4 ca. 392 Hz.');
      // ... danach ist C5 (±3 %) dazu gekommen, G4 klingt weiter.
      final von = anzahlSamples(0.150), bis = anzahlSamples(0.250);
      final c5 = dftMaximum(
        hinweis,
        von,
        bis,
        hinweisZweiterTonHz * 0.9,
        hinweisZweiterTonHz * 1.1,
      );
      expect(
        c5,
        closeTo(523.25, 523.25 * 0.03),
        reason: 'AK3.3: C5 ca. 523 Hz.',
      );
      expect(
        dftMaximum(hinweis, von, bis, 340, 440),
        closeTo(392, 392 * 0.03),
        reason: 'Der erste Ton klingt weiter.',
      );
      // C5 fehlt vor dem zweiten Anschlag fast völlig.
      final c5Frueh = dftBetrag(hinweis, 0, anzahlSamples(0.080), 523.25);
      final c5Spaet = dftBetrag(hinweis, von, anzahlSamples(0.230), 523.25);
      expect(
        20 * math.log(c5Frueh / c5Spaet) / math.ln10,
        lessThan(-40),
        reason: 'AK3.3: Vor 80 ms kein C5 (zweiter Anschlag kommt später).',
      );

      // Einsatz von C5: Band um 523 Hz in 24-ms-Fenstern (Hop 1 ms) erreicht
      // die Hälfte seines Plateaus, wenn das Fenster zur Hälfte auf dem
      // Anschlag liegt → Fensterstart + 12 ms = Anschlag.
      double rel(int ms) => dftBetrag(
        hinweis,
        anzahlSamples(ms / 1000),
        anzahlSamples((ms + 24) / 1000),
        hinweisZweiterTonHz,
      );
      var plateau = 0.0;
      for (var ms = 120; ms <= 160; ms++) {
        plateau = math.max(plateau, rel(ms));
      }
      var einsatz = -1.0;
      for (var ms = 60; ms <= 160; ms++) {
        if (rel(ms) >= 0.5 * plateau) {
          einsatz = ms + 12.0;
          break;
        }
      }
      expect(
        einsatz,
        closeTo(110, 15),
        reason: 'AK3.3: Zweiter Anschlag 110 ms nach dem ersten (±15 ms).',
      );

      // Marimba-Charakter: Teilton 3,93 × G4 ist messbar, der Grundton
      // dominiert; gedämpft liegt der Teilton etwas leiser als bei der offenen
      // Marimba (Entwurf: obere Teiltöne 3 dB leiser).
      final bisErster = anzahlSamples(0.080);
      final grund = dftBetrag(hinweis, 0, bisErster, hinweisErsterTonHz);
      final teilton = dftBetrag(
        hinweis,
        0,
        bisErster,
        hinweisErsterTonHz * marimbaTeilton1Faktor,
      );
      final leer = dftBetrag(hinweis, 0, bisErster, 1000);
      expect(
        teilton,
        greaterThan(math.max(leer * 10, grund * 0.1)),
        reason: 'AK3.3: Marimba-Anteil (Teilton 3,93 fach vorhanden).',
      );
      expect(
        teilton,
        lessThan(grund * 0.5),
        reason: 'Grundton dominiert (kein schriller Klang).',
      );
      final offenDatei = pegelstufe(
        offen,
        hinweisSpitzeDbFs,
        hallAnteil: hinweisHallAnteil,
      );
      final teiltonOffen = dftBetrag(
        offenDatei,
        0,
        bisErster,
        hinweisErsterTonHz * marimbaTeilton1Faktor,
      );
      final grundOffen = dftBetrag(
        offenDatei,
        0,
        bisErster,
        hinweisErsterTonHz,
      );
      expect(
        teilton / grund,
        lessThan(0.85 * teiltonOffen / grundOffen),
        reason: 'AK3.3: Gedämpft – obere Teiltöne mind. 3 dB leiser.',
      );
    });

    test('klingt über die letzten 60 ms weich aus, kein Knacksen', () {
      final n = hinweis.length;
      // 5-ms-Fenster-Peaks über die letzten 60 ms fallen monoton.
      final fenster = <double>[];
      for (var ms = 60; ms >= 5; ms -= 5) {
        fenster.add(
          fensterPeak(
            hinweis,
            n - anzahlSamples(ms / 1000),
            n - anzahlSamples((ms - 5) / 1000),
          ),
        );
      }
      for (var i = 1; i < fenster.length; i++) {
        expect(
          fenster[i],
          lessThanOrEqualTo(fenster[i - 1] * 1.2),
          reason:
              'AK3.4: Ausblendrampe fällt (${fenster.map((f) => f.toStringAsFixed(4)).join(', ')}).',
        );
      }
      expect(
        fenster.last * 300,
        lessThan(fenster.first),
        reason:
            'AK3.4: Von Beginn der Ausblendung bis kurz vor Ende fällt '
            'der Pegel um weit mehr als 25 dB.',
      );
      final ende = anzahlSamples(0.005);
      expect(
        20 * math.log(fensterPeak(hinweis, n - ende, n)) / math.ln10,
        lessThan(-50),
        reason: 'AK3.4: Peak der letzten 5 ms unter −50 dBFS.',
      );
      expect(
        hinweis.last,
        0.0,
        reason: 'AK3.4: Endet exakt bei 0, kein Abbruch.',
      );
      // Vor der Ausblendung ist der Duett bereits leise (die gedämpften Töne
      // klingen mit 0,28 s ab): 100 ms vor dem Ende deutlich unter der Spitze.
      final vorEnde = fensterPeak(
        hinweis,
        n - anzahlSamples(0.120),
        n - anzahlSamples(0.060),
      );
      expect(
        20 * math.log(vorEnde) / math.ln10,
        lessThan(hinweisSpitzeDbFs - 15),
        reason: 'Klingt vorher ab, die Rampe muss nur noch wenig ausblenden.',
      );
    });

    test('hat leichten Hall: erst ab 29,7 ms weicht die Datei vom Trockensignal ab', () {
      final trocken = pegelstufe(roh, hinweisSpitzeDbFs);
      final ersterKamm = anzahlSamples(hallKammVerzoegerungenMs.first / 1000);
      // Beide Versionen sind auf dieselbe Spitze normiert; vor dem ersten
      // Echo ist die Datei mit Hall ein Vielfaches der trockenen.
      var zaehler = 0.0, nenner = 0.0;
      for (var i = 0; i < ersterKamm; i++) {
        zaehler += hinweis[i] * trocken[i];
        nenner += trocken[i] * trocken[i];
      }
      final gewinn = zaehler / nenner;
      var davor = 0.0, danach = 0.0;
      for (var i = 0; i < ersterKamm; i++) {
        davor = math.max(davor, (hinweis[i] - gewinn * trocken[i]).abs());
      }
      for (var i = ersterKamm; i < hinweis.length; i++) {
        danach = math.max(danach, (hinweis[i] - gewinn * trocken[i]).abs());
      }
      expect(davor, lessThan(1e-9), reason: 'Vor 29,7 ms nur Trockensignal.');
      expect(
        danach,
        greaterThan(0.005),
        reason: 'Danach setzt der Nachhall ein (12 %).',
      );
      // G4 klingt mit 0,28 s ab (der leichte Hall ändert das kaum).
      final frueh = dftBetrag(
        hinweis,
        anzahlSamples(0.050),
        anzahlSamples(0.150),
        hinweisErsterTonHz,
      );
      final spaet = dftBetrag(
        hinweis,
        anzahlSamples(0.350),
        anzahlSamples(0.450),
        hinweisErsterTonHz,
      );
      expect(
        spaet / frueh,
        closeTo(math.exp(-0.3 / marimbaGedaempftGrundtonTau), 0.05),
        reason:
            'Gedämpfter Grundton 300 ms später auf e^(−0,3/0,28) abgeklungen.',
      );
    });
  });

  group('Glitzer (AP4: Rauschen über 7 kHz, 23 Hz Flimmern)', () {
    test('ist determinisch und hängt vom Seed ab', () {
      final n = anzahlSamples(0.3);
      final a = glitzer(n, rng: Rng(klangSeed));
      expect(
        a,
        glitzer(n, rng: Rng(klangSeed)),
        reason: 'Gleicher Seed → gleich.',
      );
      expect(
        a,
        isNot(glitzer(n, rng: Rng(klangSeed + 1))),
        reason: 'Anderer Seed → anderes Rauschen.',
      );
    });

    test('hat seine Energie fast nur über 7 kHz (Hochpass 4. Ordnung)', () {
      final n = anzahlSamples(0.5);
      final g = glitzer(n, rng: Rng(klangSeed));
      // Mittlere Leistung je Bin: tiefes Band (0,3–3 kHz) gegen hohes
      // (7,2–21,5 kHz). Der Hochpass vierter Ordnung dämpft bei 3,5 kHz um
      // 24 dB, bei 1,75 kHz um 48 dB – weißes Rauschen wäre in beiden
      // Bändern gleich stark.
      final tief = bandLeistung(g, 0, n, 300, 3000, 100);
      final hoch = bandLeistung(g, 0, n, 7200, 21500, 100);
      expect(
        20 * math.log(tief / hoch) / math.ln10,
        lessThan(-18),
        reason: 'Unter 3 kHz mindestens 18 dB weniger Leistung je Bin.',
      );
    });

    test('hochpass4 dämpft 1 kHz stark und lässt 15 kHz unverändert durch', () {
      double verstaerkung(double f) {
        final x = Float64List(anzahlSamples(0.2));
        for (var i = 0; i < x.length; i++) {
          x[i] = math.sin(2 * math.pi * f * i / sampleRate);
        }
        final y = Float64List.fromList(x);
        hochpass4(y, glitzerHochpassHz);
        final von = anzahlSamples(0.05);
        return rms(y, von, y.length) / rms(x, von, x.length);
      }

      expect(
        20 * math.log(verstaerkung(1000)) / math.ln10,
        lessThan(-40),
        reason:
            'Butterworth 4. Ordnung: 1 kHz (1/7 der Grenzfrequenz) ≈ −68 dB.',
      );
      expect(
        20 * math.log(verstaerkung(3500)) / math.ln10,
        inInclusiveRange(-28, -22),
        reason:
            'Bei der Hälfte der Grenzfrequenz ≈ −24 dB (12 dB je Oktave '
            'bei 4. Ordnung: 2 Oktaven × 12 dB).',
      );
      expect(
        20 * math.log(verstaerkung(15000)) / math.ln10,
        inInclusiveRange(-0.5, 0.5),
        reason: 'Weit über der Grenzfrequenz 0 dB (Einheitsverstärkung).',
      );
    });

    test('flimmert mit 23 Hz, beginnt bei 0 und klingt ab', () {
      final n = anzahlSamples(0.5);
      final g = glitzer(n, rng: Rng(klangSeed));
      expect(g[0], 0.0, reason: 'Beginnt bei 0 (kein Knacksen).');
      // Hüllkurve: Leistung gemittelt über 1 ms (nimmt das Rauschen heraus).
      final huelle = <double>[];
      final ms = anzahlSamples(0.001);
      for (var von = 0; von + ms <= anzahlSamples(0.2); von += ms) {
        huelle.add(rmsQuadrat(g, von, von + ms));
      }
      // Die Hüllkurve schwankt mit der Flimmerperiode 1/23 s ≈ 43,5 ms; ein
      // Hüllkurven-Sample je Millisekunde → 1000 Hz Abtastrate.
      const flimmer = 23.0;
      double anteil(double f) => dftHann(huelle, f, 1000);
      final bei23 = anteil(flimmer);
      expect(
        bei23,
        greaterThan(math.max(anteil(11), anteil(40)) * 4),
        reason: '23-Hz-Komponente dominiert die Hüllkurve.',
      );
      expect(
        rms(g, anzahlSamples(0.4), anzahlSamples(0.5)),
        lessThan(0.25 * rms(g, 0, anzahlSamples(0.1))),
        reason: 'Ausklang 0,25 s: nach 400 ms deutlich leiser.',
      );
      expect(
        rms(g, 0, anzahlSamples(0.1)),
        closeTo(1.0, 1e-9),
        reason: 'Auf Effektivwert 1 über die ersten 100 ms normiert.',
      );
    });
  });

  group('Pad (AP5: C-Dur-Fläche unter dem Arpeggio)', () {
    test('eine Stimme ist ein reiner Sinus: Grundton, keine Obertöne', () {
      const f = 261.63; // C4
      final p = pad([(f, 1.0)], anzahlSamples(1.6), amplitude: 1.0);
      final von = anzahlSamples(0.5), bis = anzahlSamples(1.0);
      expect(
        dftMaximum(p, von, bis, f * 0.9, f * 1.1),
        closeTo(f, f * 0.01),
        reason: 'Grundton bei C4 (das Vibrato verschiebt ihn kaum).',
      );
      final grund = dftBetrag(p, von, bis, f);
      for (final k in const [2, 3, 4]) {
        expect(
          dftBetrag(p, von, bis, f * k),
          lessThan(grund * 0.02),
          reason: 'Kein ${k}facher Oberton – die Arpeggiobänder bleiben frei.',
        );
      }
      // Vibrato: Seitenbänder bei ±4,5 Hz deutlich unter dem Träger.
      expect(
        dftBetrag(p, von, bis, f + padVibratoHz),
        lessThan(grund * 0.1),
        reason: 'Sanftes Vibrato (J1/J0 ≈ 0,05), kein zweiter Ton.',
      );
      expect(p[0], 0.0, reason: 'Beginnt bei 0 (Phase 0, kein Knacksen).');
      expect(
        pad(levelupPadStimmen, anzahlSamples(0.3), amplitude: 0.1),
        pad(levelupPadStimmen, anzahlSamples(0.3), amplitude: 0.1),
        reason: 'Ohne Zufall, deterministisch.',
      );
    });

    test(
      'Hüllkurve: 160 ms Anstieg, gehalten, ab 1,1 s Ausklang mit 0,3 s',
      () {
        const f = 261.63;
        final p = pad([(f, 1.0)], anzahlSamples(levelupDauer), amplitude: 1.0);
        double peak(double vonS, double bisS) =>
            fensterPeak(p, anzahlSamples(vonS), anzahlSamples(bisS));
        // Mitte des Anstiegs (80 ms): raised cosine auf 1/2 (Fenster 78–82 ms).
        expect(peak(0.078, 0.082), closeTo(0.5, 0.05));
        expect(peak(0.150, 0.170), closeTo(1.0, 0.02));
        expect(
          peak(0.9, 1.1),
          closeTo(1.0, 0.02),
          reason: 'Gehalten bis 1,1 s.',
        );
        // 1,45 s: 0,35 s nach Beginn des Ausklangs → e^(−0,35/0,3) = 0,31.
        expect(
          peak(1.44, 1.46),
          closeTo(math.exp(-0.35 / padAusklangTau), 0.03),
        );
        // Weighted voices: the C3 voice of the levelup pad is 0.6 of a full voice.
        final stimmen = pad(
          levelupPadStimmen,
          anzahlSamples(0.3),
          amplitude: 1.0,
        );
        final einzeln = pad(
          [(130.81, 1.0)],
          anzahlSamples(0.3),
          amplitude: 1.0,
        );
        final c3 = dftBetrag(stimmen, 0, stimmen.length, 130.81);
        final c3Allein = dftBetrag(einzeln, 0, einzeln.length, 130.81);
        expect(
          c3 / c3Allein,
          closeTo(0.6, 0.01),
          reason: 'Relativer Pegel 0,6.',
        );
      },
    );
  });

  group('erfolg (AK4.1–AK4.4)', () {
    final roh = baueErfolg();
    final erfolg = pegelstufe(
      roh,
      erfolgSpitzeDbFs,
      hallAnteil: erfolgHallAnteil,
    );
    const toene = [523.25, 659.25, 783.99, 1046.5];

    test('dauert 1,1 s (±20 ms)', () {
      expect(erfolg.length, anzahlSamples(erfolgDauer));
      expect(erfolg.length / sampleRate, closeTo(1.1, 0.020), reason: 'AK4.1.');
    });

    test('Spitze −8 dB (zwischen −10 und −8 dB)', () {
      final spitze = int16SpitzeDbFs(erfolg);
      expect(spitze, inInclusiveRange(-10, -8), reason: 'AK4.2.');
      expect(spitze, closeTo(erfolgSpitzeDbFs, 0.1), reason: 'Ziel −8 dB.');
      expect(spitze, lessThanOrEqualTo(-8), reason: 'AK4.2: nie über −8 dB.');
    });

    test('ist ein Marimba-Arpeggio C5–E5–G5–C6 mit 70 ms Abstand (±10 ms)', () {
      // Struktur: vier offene Marimba-Anschläge bei 0 / 70 / 140 / 210 ms über
      // die restliche Dauer, ein Generator mit festem Seed je Aufruf.
      final n = anzahlSamples(erfolgDauer);
      final abstand = anzahlSamples(erfolgArpeggioAbstand);
      expect(abstand / sampleRate, closeTo(0.070, 0.002));
      final rng = Rng(klangSeed);
      final arpeggio = Float64List(n);
      for (var i = 0; i < toene.length; i++) {
        addiereAn(
          arpeggio,
          marimba(toene[i], n - i * abstand, rng: rng),
          i * abstand,
        );
      }
      // Der Anfang der Datei (vor Glocke und Glitzer bei 280 ms) ist das
      // reine Arpeggio.
      final ende = anzahlSamples(erfolgGlockeZeit);
      expect(
        roh.sublist(0, ende),
        arpeggio.sublist(0, ende),
        reason: 'C5–E5–G5–C6 als Marimba mit 70 ms Abstand.',
      );
      expect(roh, baueErfolg(), reason: 'Deterministisch (fester Seed).');

      // Klang der fertigen Datei: jeder Ton dominiert sein Fenster (±3 %) …
      const fenster = [
        (0.0, 0.065),
        (0.075, 0.135),
        (0.145, 0.205),
        (0.215, 0.275),
      ];
      for (var k = 0; k < toene.length; k++) {
        final (vonS, bisS) = fenster[k];
        final von = anzahlSamples(vonS), bis = anzahlSamples(bisS);
        final maximum = dftMaximum(
          erfolg,
          von,
          bis,
          toene[k] * 0.9,
          toene[k] * 1.1,
        );
        expect(
          maximum,
          closeTo(toene[k], toene[k] * 0.03),
          reason: 'AK4.3: Ton ${k + 1} bei ca. ${toene[k]} Hz.',
        );
        final amplitude = dftBetrag(erfolg, von, bis, toene[k]);
        final leer = math.max(
          dftBetrag(erfolg, von, bis, toene[k] * 0.9),
          dftBetrag(erfolg, von, bis, toene[k] * 1.1),
        );
        expect(
          amplitude,
          greaterThan(leer * 10),
          reason: 'AK4.3: Ton ${k + 1} ist eine deutliche Komponente.',
        );
      }
      // … und setzt später ein als der vorherige: C6 fehlt vor 180 ms fast
      // völlig, E5 vor 50 ms.
      expect(
        20 *
            math.log(
              dftBetrag(erfolg, 0, anzahlSamples(0.180), 1046.5) /
                  dftBetrag(
                    erfolg,
                    anzahlSamples(0.215),
                    anzahlSamples(0.275),
                    1046.5,
                  ),
            ) /
            math.ln10,
        lessThan(-40),
        reason: 'AK4.3: Vor 180 ms kein C6 (vierter Anschlag kommt später).',
      );
      expect(
        20 *
            math.log(
              dftBetrag(erfolg, 0, anzahlSamples(0.050), 659.25) /
                  dftBetrag(
                    erfolg,
                    anzahlSamples(0.075),
                    anzahlSamples(0.135),
                    659.25,
                  ),
            ) /
            math.ln10,
        lessThan(-40),
        reason: 'AK4.3: Vor 50 ms kein E5 (zweiter Anschlag kommt später).',
      );

      // Einsatz-Zeitpunkte über die Bandhüllkurve (12-ms-Fenster, Hop 0,5 ms).
      final einsatz = <double>[];
      for (final f in toene) {
        einsatz.add(einsatzMs(erfolg, f, fensterMs: 12, bisMs: 350));
      }
      expect(
        einsatz.first,
        lessThanOrEqualTo(15),
        reason: 'C5 setzt bei 0 ein.',
      );
      for (var k = 1; k < toene.length; k++) {
        expect(
          einsatz[k] - einsatz[k - 1],
          closeTo(70, 10),
          reason:
              'AK4.3: Abstand Ton ${k + 1} zu Ton $k ist 70 ms ±10 ms '
              '(Einsätze ${einsatz.map((e) => e.toStringAsFixed(1)).join(', ')} ms).',
        );
      }

      // Marimba-Charakter des ersten Tons: Teilton 3,93 × C5 deutlich über
      // leerem Band, Grundton dominiert.
      final teilton = dftBetrag(erfolg, 0, anzahlSamples(0.065), 523.25 * 3.93);
      final leer = dftBetrag(erfolg, 0, anzahlSamples(0.065), 1800);
      expect(
        teilton,
        greaterThan(leer * 10),
        reason: 'AK4.3: Arpeggio klingt nach Marimba (Teilton 3,93 fach).',
      );
    });

    test('hat am Ende eine Glocke C7 (FM-Seitenbänder), vorher nicht', () {
      const f = erfolgGlockeHz;
      final von = anzahlSamples(0.300), bis = anzahlSamples(0.400);
      expect(
        dftMaximum(erfolg, von, bis, f * 0.9, f * 1.1),
        closeTo(f, f * 0.03),
        reason: 'AK4.3: Glocke auf C7 (ca. 2093 Hz) am Ende.',
      );
      // FM wie bei der Münze: Seitenbänder bei 2,2 / 4,2 / 5,4 / 7,4 fach im
      // Verhältnis J_k(1,5)/J_0(1,5).
      final traeger = dftBetrag(erfolg, von, bis, f);
      for (final (faktor, bereich) in const [
        (2.2, [0.95, 1.25]),
        (4.2, [0.95, 1.25]),
        (5.4, [0.35, 0.55]),
        (7.4, [0.35, 0.55]),
      ]) {
        expect(
          dftBetrag(erfolg, von, bis, f * faktor) / traeger,
          inInclusiveRange(bereich[0], bereich[1]),
          reason: 'Seitenband bei $faktor f wie J_k(1,5)/J_0(1,5).',
        );
      }
      expect(
        dftBetrag(erfolg, von, bis, f * 3.2),
        lessThan(traeger * 0.05),
        reason:
            'Zwischen den Seitenbändern (3,2 f) fast nichts – inharmonisch.',
      );
      // Vor 280 ms fehlt die Glocke fast völlig.
      expect(
        20 *
            math.log(
              dftBetrag(erfolg, 0, anzahlSamples(0.270), f) /
                  dftBetrag(erfolg, anzahlSamples(0.290), bis, f),
            ) /
            math.ln10,
        lessThan(-40),
        reason: 'AK4.3: Vor 280 ms keine Glocke – sie gehört ans Ende.',
      );
    });

    test('hat am Ende Glitzer: Rauschen über 7 kHz, vorher nicht', () {
      // Anteil über 7 kHz gegen das tiefe Band (0,3–1 kHz): im Arpeggio
      // (0–210 ms) klein, ab der Glocke mit Glitzer groß.
      double anteil(double vonS, double bisS) {
        final von = anzahlSamples(vonS), bis = anzahlSamples(bisS);
        return bandLeistung(erfolg, von, bis, 7200, 21500, 100) /
            bandLeistung(erfolg, von, bis, 300, 1000, 50);
      }

      final arpeggio = anteil(0, 0.210);
      final mitGlitzer = anteil(0.280, 0.700);
      expect(
        mitGlitzer,
        greaterThan(arpeggio * 20),
        reason:
            'AK4.3: Anteil über 7 kHz am Ende mindestens 20-fach so groß wie '
            'im Arpeggio ($mitGlitzer gegen $arpeggio).',
      );
      // Der Glitzer selbst: Zwischen den Glocken-Seitenbändern (12,5 kHz)
      // hat die Datei mit Glitzer mehr Rauschen als dieselbe ohne.
      final n = anzahlSamples(erfolgDauer);
      final abstand = anzahlSamples(erfolgArpeggioAbstand);
      final rng = Rng(klangSeed);
      final ohne = Float64List(n);
      for (var i = 0; i < erfolgArpeggioHz.length; i++) {
        addiereAn(
          ohne,
          marimba(erfolgArpeggioHz[i], n - i * abstand, rng: rng),
          i * abstand,
        );
      }
      final ende = anzahlSamples(erfolgGlockeZeit);
      addiereAn(
        ohne,
        glocke(erfolgGlockeHz, n - ende),
        ende,
        faktor: erfolgGlockeAmplitude,
      );
      final ohneDatei = pegelstufe(
        ohne,
        erfolgSpitzeDbFs,
        hallAnteil: erfolgHallAnteil,
      );
      final von = anzahlSamples(0.300), bis = anzahlSamples(0.600);
      final mit = bandLeistung(erfolg, von, bis, 12000, 13000, 50);
      final ohneWert = bandLeistung(ohneDatei, von, bis, 12000, 13000, 50);
      expect(
        mit,
        greaterThan(ohneWert * 3),
        reason:
            'AK4.3: Glitzer (Rauschen über 7 kHz) ist ohne ihn nicht da '
            '(12–13 kHz: $mit gegen $ohneWert).',
      );
      // Sehr leise: Effektivwert des Glitzers 30 dB unter dem Arpeggio.
      final glitzerRoh = glitzer(n - ende, rng: Rng(klangSeed));
      final pegel = rms(roh, 0, ende) * dB(erfolgGlitzerAnteilDb);
      final glitter = Float64List(glitzerRoh.length);
      for (var i = 0; i < glitter.length; i++) {
        glitter[i] = pegel * glitzerRoh[i];
      }
      expect(
        20 *
            math.log(rms(glitter, 0, anzahlSamples(0.1)) / rms(roh, 0, ende)) /
            math.ln10,
        closeTo(erfolgGlitzerAnteilDb, 0.01),
        reason: 'Glitzer liegt −30 dB unter dem Grundsignal.',
      );
    });

    test('klingt über die letzten 60 ms weich aus, kein Knacksen', () {
      final n = erfolg.length;
      // Vor der Ausblendung klingt der Erfolg noch (Glocke, Ausklang).
      final vorRampenStart = fensterPeak(
        erfolg,
        n - anzahlSamples(0.120),
        n - anzahlSamples(0.060),
      );
      expect(
        20 * math.log(vorRampenStart) / math.ln10,
        greaterThan(-40),
        reason: '60–120 ms vor dem Ende noch hörbar (kein stiles Ende).',
      );
      // 5-ms-Fenster-Peaks über die letzten 60 ms fallen.
      final fenster = <double>[];
      for (var ms = 60; ms >= 5; ms -= 5) {
        fenster.add(
          fensterPeak(
            erfolg,
            n - anzahlSamples(ms / 1000),
            n - anzahlSamples((ms - 5) / 1000),
          ),
        );
      }
      for (var i = 1; i < fenster.length; i++) {
        expect(
          fenster[i],
          lessThanOrEqualTo(fenster[i - 1] * 1.12),
          reason:
              'AK4.4: Ausblendrampe fällt über die letzten 60 ms '
              '(${fenster.map((f) => (20 * math.log(f) / math.ln10).toStringAsFixed(1)).join(', ')} dBFS).',
        );
      }
      expect(
        fenster.last * 300,
        lessThan(fenster.first),
        reason:
            'AK4.4: Von Beginn der Ausblendung bis kurz vor Ende fällt '
            'der Pegel um weit mehr als 25 dB.',
      );
      final ende = anzahlSamples(0.005);
      expect(
        20 * math.log(fensterPeak(erfolg, n - ende, n)) / math.ln10,
        lessThan(-50),
        reason: 'AK4.4: Peak der letzten 5 ms unter −50 dBFS.',
      );
      expect(
        erfolg.last,
        0.0,
        reason: 'AK4.4: Endet exakt bei 0, kein Abbruch.',
      );
    });

    test(
      'hat Hall 20 %: erst ab 29,7 ms weicht die Datei vom Trockensignal ab',
      () {
        final trocken = pegelstufe(roh, erfolgSpitzeDbFs);
        final ersterKamm = anzahlSamples(hallKammVerzoegerungenMs.first / 1000);
        var zaehler = 0.0, nenner = 0.0;
        for (var i = 0; i < ersterKamm; i++) {
          zaehler += erfolg[i] * trocken[i];
          nenner += trocken[i] * trocken[i];
        }
        final gewinn = zaehler / nenner;
        var davor = 0.0, danach = 0.0;
        for (var i = 0; i < ersterKamm; i++) {
          davor = math.max(davor, (erfolg[i] - gewinn * trocken[i]).abs());
        }
        for (var i = ersterKamm; i < erfolg.length; i++) {
          danach = math.max(danach, (erfolg[i] - gewinn * trocken[i]).abs());
        }
        expect(davor, lessThan(1e-9), reason: 'Vor 29,7 ms nur Trockensignal.');
        expect(
          danach,
          greaterThan(0.005),
          reason: 'Danach setzt der Nachhall ein.',
        );
      },
    );
  });

  group('levelup (AK5.1–AK5.4)', () {
    final roh = baueLevelup();
    final levelup = pegelstufe(
      roh,
      levelupSpitzeDbFs,
      hallAnteil: levelupHallAnteil,
    );
    final toene = levelupArpeggioHz;
    final n = anzahlSamples(levelupDauer);
    final abstand = anzahlSamples(levelupArpeggioAbstand);
    // Glocken und Glitzer setzen im nächsten Glied nach E6 ein (375 ms).
    final glockenStart = abstand * toene.length;

    /// Das Arpeggio allein: fünf offene Marimba-Anschläge bei 0 / 75 / 150 /
    /// 225 / 300 ms über die restliche Dauer, ein Generator mit festem Seed.
    Float64List arpeggioAllein() {
      final rng = Rng(klangSeed);
      final a = Float64List(n);
      for (var i = 0; i < toene.length; i++) {
        addiereAn(a, marimba(toene[i], n - i * abstand, rng: rng), i * abstand);
      }
      return a;
    }

    test('dauert 1,6 s (±20 ms)', () {
      expect(levelup.length, anzahlSamples(levelupDauer));
      expect(
        levelup.length / sampleRate,
        closeTo(1.6, 0.020),
        reason: 'AK5.1.',
      );
    });

    test('Spitze −8 dB (zwischen −10 und −8 dB)', () {
      final spitze = int16SpitzeDbFs(levelup);
      expect(spitze, inInclusiveRange(-10, -8), reason: 'AK5.2.');
      expect(spitze, closeTo(levelupSpitzeDbFs, 0.1), reason: 'Ziel −8 dB.');
      expect(spitze, lessThanOrEqualTo(-8), reason: 'AK5.2: nie über −8 dB.');
    });

    test('ist ein Marimba-Arpeggio C5–E5–G5–C6–E6 mit 75 ms Abstand (±10 ms)', () {
      // Struktur: Vor Glocken und Glitzer (375 ms) ist die Datei das reine
      // Arpeggio plus Pad – in derselben Reihenfolge addiert, also exakt.
      expect(abstand / sampleRate, closeTo(0.075, 0.002));
      final erwartet = arpeggioAllein();
      addiereAn(
        erwartet,
        pad(levelupPadStimmen, n, amplitude: levelupPadAmplitude),
        0,
      );
      expect(
        roh.sublist(0, glockenStart),
        erwartet.sublist(0, glockenStart),
        reason: 'C5–E5–G5–C6–E6 als Marimba mit 75 ms Abstand, Pad darunter.',
      );
      expect(roh, baueLevelup(), reason: 'Deterministisch (fester Seed).');
      expect(roh[0], 0.0, reason: 'Beginnt bei 0 – kein Knacksen am Anfang.');

      // Klang der fertigen Datei: jeder Ton dominiert sein Fenster (±3 %) …
      const fenster = [
        (0.010, 0.060),
        (0.085, 0.135),
        (0.160, 0.210),
        (0.235, 0.285),
        (0.310, 0.360),
      ];
      for (var k = 0; k < toene.length; k++) {
        final (vonS, bisS) = fenster[k];
        final von = anzahlSamples(vonS), bis = anzahlSamples(bisS);
        final maximum = dftMaximum(
          levelup,
          von,
          bis,
          toene[k] * 0.9,
          toene[k] * 1.1,
        );
        expect(
          maximum,
          closeTo(toene[k], toene[k] * 0.03),
          reason: 'AK5.3: Ton ${k + 1} bei ca. ${toene[k]} Hz.',
        );
        final amplitude = dftBetrag(levelup, von, bis, toene[k]);
        final leer = math.max(
          dftBetrag(levelup, von, bis, toene[k] * 0.9),
          dftBetrag(levelup, von, bis, toene[k] * 1.1),
        );
        expect(
          amplitude,
          greaterThan(leer * 10),
          reason: 'AK5.3: Ton ${k + 1} ist eine deutliche Komponente.',
        );
      }
      // … und setzt später ein als der vorherige: In einem gleich langen
      // Fenster, das 20 ms vor dem Einsatz endet, fehlt der Ton fast völlig
      // (E5, C6, E6 unter −40 dB, G5 unter −30 dB – vor G5 klingen bereits
      // C5 und E5 mit ihren Anschlägen).
      double db(double vonS, double bisS, double f) =>
          20 *
          math.log(
            dftBetrag(levelup, anzahlSamples(vonS), anzahlSamples(bisS), f),
          ) /
          math.ln10;
      for (final (name, f, von, bis, grenze) in const [
        ('E5', 659.25, 0.085, 0.135, -40.0),
        ('G5', 783.99, 0.160, 0.210, -30.0),
        ('C6', 1046.5, 0.235, 0.285, -40.0),
        ('E6', 1318.51, 0.310, 0.360, -40.0),
      ]) {
        final vorherBis = von - 0.020;
        expect(
          db(vorherBis - 0.050, vorherBis, f) - db(von, bis, f),
          lessThan(grenze),
          reason:
              'AK5.3: Vor ${vorherBis * 1000} ms kein $name (späterer Anschlag).',
        );
      }

      // Einsatz-Zeitpunkte über die Bandhüllkurve (12-ms-Fenster, Hop 0,5 ms).
      final einsatz = <double>[];
      for (final f in toene) {
        einsatz.add(einsatzMs(levelup, f, fensterMs: 12, bisMs: 360));
      }
      expect(
        einsatz.first,
        lessThanOrEqualTo(15),
        reason: 'C5 setzt bei 0 ein.',
      );
      for (var k = 1; k < toene.length; k++) {
        expect(
          einsatz[k] - einsatz[k - 1],
          closeTo(75, 10),
          reason:
              'AK5.3: Abstand Ton ${k + 1} zu Ton $k ist 75 ms ±10 ms '
              '(Einsätze ${einsatz.map((e) => e.toStringAsFixed(1)).join(', ')} ms).',
        );
      }

      // Marimba-Charakter des ersten Tons: Teilton 3,93 × C5 deutlich über
      // leerem Band, Grundton dominiert – das Pad (reine Sinus) mischt sich
      // nicht in die Teiltöne.
      final teilton = dftBetrag(
        levelup,
        0,
        anzahlSamples(0.065),
        523.25 * 3.93,
      );
      final leer = dftBetrag(levelup, 0, anzahlSamples(0.065), 1800);
      expect(
        teilton,
        greaterThan(leer * 10),
        reason: 'AK5.3: Arpeggio klingt nach Marimba (Teilton 3,93 fach).',
      );
    });

    test('hat ein C-Dur-Pad darunter: C3, C4, E4 und G4 tragen den Rest', () {
      // Im späten Fenster (0,9–1,3 s) sind die Pad-Töne die stärksten Maxima
      // ihrer Bänder (±3 %) und deutlich über den Lücken zwischen den Tönen.
      final von = anzahlSamples(0.9), bis = anzahlSamples(1.3);
      // Lücken zwischen den Pad-Tönen (Hz) als „leere“ Vergleichsbänder.
      final luecken = <double, double>{
        130.81: 200.0,
        261.63: 300.0,
        329.63: 360.0,
        392.0: 440.0,
      };
      for (final (f, _) in levelupPadStimmen) {
        final maximum = dftMaximum(levelup, von, bis, f * 0.9, f * 1.1);
        expect(
          maximum,
          closeTo(f, f * 0.03),
          reason: 'AK5.3: Pad-Stimme bei ca. $f Hz (Dur).',
        );
        expect(
          dftBetrag(levelup, von, bis, maximum),
          greaterThan(dftBetrag(levelup, von, bis, luecken[f]!) * 10),
          reason: 'AK5.3: Pad-Stimme $f Hz ist eine deutliche Komponente.',
        );
      }
      // Das stärkste Maximum unter 500 Hz im späten Fenster ist ein Pad-Ton.
      final staerkster = dftMaximum(levelup, von, bis, 100, 500);
      expect(
        levelupPadStimmen.any((s) => (staerkster / s.$1 - 1).abs() < 0.03),
        isTrue,
        reason:
            'AK5.3: Unter dem Arpeggio klingt C-Dur (stärkstes Maximum '
            '$staerkster Hz unter 500 Hz).',
      );
      // „darunter“: Im Arpeggio liegt jede Pad-Stimme deutlich unter dem
      // frischen ersten Marimba-Ton (mindestens 12 dB) – gleich lange Fenster.
      final c5 = dftBetrag(levelup, 0, anzahlSamples(0.065), 523.25);
      for (final (f, _) in levelupPadStimmen) {
        expect(
          dftBetrag(levelup, anzahlSamples(0.2), anzahlSamples(0.265), f) / c5,
          lessThan(dB(-12)),
          reason: 'AK5.3: Pad-Stimme $f Hz liegt unter dem Arpeggio.',
        );
      }
      // Das Pad schwillt weich an: Im Anstiegsfenster 0–160 ms ist C4
      // höchstens 0,7-fach so stark wie danach (160–320 ms) – ein hart
      // einsetzendes Pad wäre gleich stark; zum Ende klingt es ab (1,4–1,5 s
      // gegen 0,9–1,0 s, je 100 ms).
      final voll = dftBetrag(
        levelup,
        anzahlSamples(0.160),
        anzahlSamples(0.320),
        261.63,
      );
      expect(
        dftBetrag(levelup, 0, anzahlSamples(0.160), 261.63),
        lessThan(voll * 0.7),
        reason: 'AK5.3: Pad setzt nicht hart ein (160 ms Anstieg).',
      );
      expect(
        dftBetrag(levelup, anzahlSamples(1.4), anzahlSamples(1.5), 261.63),
        lessThan(
          0.8 *
              dftBetrag(
                levelup,
                anzahlSamples(0.9),
                anzahlSamples(1.0),
                261.63,
              ),
        ),
        reason: 'AK5.3: Pad klingt ab 1,1 s aus.',
      );
    });

    test('hat zwei Glocken G6 dann C7 (FM-Klang) am Ende, vorher nicht', () {
      // Struktur: Arpeggio + Pad + Glocken (375 / 450 ms, Amplitude 0,45 /
      // 0,5) + Glitzer ab 375 ms, in derselben Reihenfolge und aus demselben
      // Generator (fünf Marimba-Anschläge, dann das Glitzer-Rauschen) → exakt.
      final rng = Rng(klangSeed);
      final erwartet = Float64List(n);
      for (var i = 0; i < toene.length; i++) {
        addiereAn(
          erwartet,
          marimba(toene[i], n - i * abstand, rng: rng),
          i * abstand,
        );
      }
      final glitzerPegel =
          rms(erwartet, 0, glockenStart) * dB(levelupGlitzerAnteilDb);
      for (var i = 0; i < levelupGlockenHz.length; i++) {
        addiereAn(
          erwartet,
          glocke(levelupGlockenHz[i], n - glockenStart - i * abstand),
          glockenStart + i * abstand,
          faktor: levelupGlockenAmplitude[i],
        );
      }
      addiereAn(
        erwartet,
        pad(levelupPadStimmen, n, amplitude: levelupPadAmplitude),
        0,
      );
      addiereAn(
        erwartet,
        glitzer(n - glockenStart, rng: rng),
        glockenStart,
        faktor: glitzerPegel,
      );
      expect(
        roh,
        erwartet,
        reason: 'G6 bei 375 ms, C7 bei 450 ms, Glitzer ab 375 ms, −30 dB.',
      );
      expect(abstand * toene.length / sampleRate, closeTo(0.375, 0.002));

      // Klang der fertigen Datei: Träger (±3 %) mit FM-Seitenbändern wie bei
      // der Münze (2,2 / 4,2 fach etwa so stark wie der Träger, 5,4 / 7,4 fach
      // etwa 0,45 fach), zwischen ihnen (3,2 fach) nichts.
      for (final (name, f, vonS, bisS) in const [
        ('G6', 1567.98, 0.385, 0.445),
        ('C7', 2093.0, 0.500, 0.600),
      ]) {
        final von = anzahlSamples(vonS), bis = anzahlSamples(bisS);
        expect(
          dftMaximum(levelup, von, bis, f * 0.9, f * 1.1),
          closeTo(f, f * 0.03),
          reason: 'AK5.3: Glocke $name bei ca. $f Hz.',
        );
        final traeger = dftBetrag(levelup, von, bis, f);
        for (final faktor in const [2.2, 4.2]) {
          expect(
            dftBetrag(levelup, von, bis, f * faktor) / traeger,
            greaterThan(0.7),
            reason: 'Glocke $name: Seitenband bei $faktor f (FM-Klang).',
          );
        }
        for (final faktor in const [5.4, 7.4]) {
          expect(
            dftBetrag(levelup, von, bis, f * faktor) / traeger,
            inInclusiveRange(0.25, 0.7),
            reason: 'Glocke $name: Seitenband bei $faktor f.',
          );
        }
        expect(
          dftBetrag(levelup, von, bis, f * 3.2),
          lessThan(traeger * 0.1),
          reason: 'Glocke $name: Zwischen den Seitenbändern fast nichts.',
        );
      }
      // Vor 375 ms fehlen beide Glocken fast völlig (gleich lange Fenster,
      // 50 ms, nach dem letzten Arpeggio-Anschlag und vor dem jeweiligen
      // Einsatz, gegen 500–550 ms).
      for (final (f, vonMs, bisMs) in const [
        (1567.98, 305, 355),
        (2093.0, 395, 445),
      ]) {
        expect(
          20 *
                  math.log(
                    dftBetrag(
                          levelup,
                          anzahlSamples(vonMs / 1000),
                          anzahlSamples(bisMs / 1000),
                          f,
                        ) /
                        dftBetrag(
                          levelup,
                          anzahlSamples(0.500),
                          anzahlSamples(0.550),
                          f,
                        ),
                  ) /
                  math.ln10 <
              -30,
          isTrue,
          reason: 'AK5.3: Vor $bisMs ms keine Glocke bei $f Hz.',
        );
      }
    });

    test('hat Glitzer ab der ersten Glocke: Rauschen über 7 kHz, vorher nicht', () {
      // Anteil über 7 kHz gegen das tiefe Band (0,3–1 kHz): im Arpeggio
      // (0–375 ms) klein, ab der Glocke mit Glitzer groß.
      double anteil(double vonS, double bisS) {
        final von = anzahlSamples(vonS), bis = anzahlSamples(bisS);
        return bandLeistung(levelup, von, bis, 7200, 21500, 100) /
            bandLeistung(levelup, von, bis, 300, 1000, 50);
      }

      final arpeggio = anteil(0, 0.375);
      final mitGlitzer = anteil(0.375, 1.0);
      expect(
        mitGlitzer,
        greaterThan(arpeggio * 20),
        reason:
            'AK5.3: Anteil über 7 kHz ab 375 ms mindestens 20-fach so groß wie '
            'im Arpeggio ($mitGlitzer gegen $arpeggio).',
      );
      // Der Glitzer selbst: Zwischen den Glocken-Seitenbändern (12,5 kHz)
      // hat die Datei mit Glitzer mehr Rauschen als dieselbe ohne.
      final ohne = Float64List(n);
      final rng = Rng(klangSeed);
      for (var i = 0; i < toene.length; i++) {
        addiereAn(
          ohne,
          marimba(toene[i], n - i * abstand, rng: rng),
          i * abstand,
        );
      }
      for (var i = 0; i < levelupGlockenHz.length; i++) {
        addiereAn(
          ohne,
          glocke(levelupGlockenHz[i], n - glockenStart - i * abstand),
          glockenStart + i * abstand,
          faktor: levelupGlockenAmplitude[i],
        );
      }
      addiereAn(
        ohne,
        pad(levelupPadStimmen, n, amplitude: levelupPadAmplitude),
        0,
      );
      final ohneDatei = pegelstufe(
        ohne,
        levelupSpitzeDbFs,
        hallAnteil: levelupHallAnteil,
      );
      final von = anzahlSamples(0.5), bis = anzahlSamples(0.8);
      final mit = bandLeistung(levelup, von, bis, 12000, 13000, 50);
      final ohneWert = bandLeistung(ohneDatei, von, bis, 12000, 13000, 50);
      expect(
        mit,
        greaterThan(ohneWert * 3),
        reason:
            'AK5.3: Glitzer (Rauschen über 7 kHz) ist ohne ihn nicht da '
            '(12–13 kHz: $mit gegen $ohneWert).',
      );
      // Sehr leise: Effektivwert des Glitzers 30 dB unter dem Arpeggio.
      final glitzerRoh = glitzer(n - glockenStart, rng: Rng(klangSeed));
      final pegel =
          rms(arpeggioAllein(), 0, glockenStart) * dB(levelupGlitzerAnteilDb);
      final glitter = Float64List(glitzerRoh.length);
      for (var i = 0; i < glitter.length; i++) {
        glitter[i] = pegel * glitzerRoh[i];
      }
      expect(
        20 *
                math.log(
                  rms(glitter, 0, anzahlSamples(0.1)) /
                      rms(arpeggioAllein(), 0, glockenStart),
                ) /
                math.ln10 -
            levelupGlitzerAnteilDb,
        closeTo(0, 0.01),
        reason: 'Glitzer liegt −30 dB unter dem Arpeggio.',
      );
    });

    test('klingt über die letzten 60 ms weich aus, kein Knacksen', () {
      // Vor der Ausblendung klingt der Level-Aufstieg noch (Pad, Glocken,
      // Hall).
      final vorRampenStart = fensterPeak(
        levelup,
        n - anzahlSamples(0.120),
        n - anzahlSamples(0.060),
      );
      expect(
        20 * math.log(vorRampenStart) / math.ln10,
        greaterThan(-40),
        reason: '60–120 ms vor dem Ende noch hörbar (kein stiles Ende).',
      );
      // 5-ms-Fenster-Peaks über die letzten 60 ms fallen.
      final fenster = <double>[];
      for (var ms = 60; ms >= 5; ms -= 5) {
        fenster.add(
          fensterPeak(
            levelup,
            n - anzahlSamples(ms / 1000),
            n - anzahlSamples((ms - 5) / 1000),
          ),
        );
      }
      for (var i = 1; i < fenster.length; i++) {
        expect(
          fenster[i],
          lessThanOrEqualTo(fenster[i - 1] * 1.12),
          reason:
              'AK5.4: Ausblendrampe fällt über die letzten 60 ms '
              '(${fenster.map((f) => (20 * math.log(f) / math.ln10).toStringAsFixed(1)).join(', ')} dBFS).',
        );
      }
      expect(
        fenster.last * 300,
        lessThan(fenster.first),
        reason:
            'AK5.4: Von Beginn der Ausblendung bis kurz vor Ende fällt '
            'der Pegel um weit mehr als 25 dB.',
      );
      final ende = anzahlSamples(0.005);
      expect(
        20 * math.log(fensterPeak(levelup, n - ende, n)) / math.ln10,
        lessThan(-50),
        reason: 'AK5.4: Peak der letzten 5 ms unter −50 dBFS.',
      );
      expect(levelup.last, 0.0, reason: 'AK5.4: Endet exakt bei 0.');
    });

    test(
      'hat Hall 22 %: erst ab 29,7 ms weicht die Datei vom Trockensignal ab',
      () {
        final trocken = pegelstufe(roh, levelupSpitzeDbFs);
        final ersterKamm = anzahlSamples(hallKammVerzoegerungenMs.first / 1000);
        var zaehler = 0.0, nenner = 0.0;
        for (var i = 0; i < ersterKamm; i++) {
          zaehler += levelup[i] * trocken[i];
          nenner += trocken[i] * trocken[i];
        }
        final gewinn = zaehler / nenner;
        var davor = 0.0, danach = 0.0;
        for (var i = 0; i < ersterKamm; i++) {
          davor = math.max(davor, (levelup[i] - gewinn * trocken[i]).abs());
        }
        for (var i = ersterKamm; i < levelup.length; i++) {
          danach = math.max(danach, (levelup[i] - gewinn * trocken[i]).abs());
        }
        expect(davor, lessThan(1e-9), reason: 'Vor 29,7 ms nur Trockensignal.');
        expect(
          danach,
          greaterThan(0.005),
          reason: 'Danach setzt der Nachhall ein.',
        );
      },
    );
  });

  group('Dur (AK4.5, AP5: alle fünf Effekte nur Dur-Töne)', () {
    /// Gleichstufige Stimmung, a′ = 440 Hz.
    double tonhoehe(int midi) => 440 * math.pow(2, (midi - 69) / 12).toDouble();

    /// Die Grundtöne je Effekt (alle in C-Dur) und das Messfenster.
    final effekte =
        <String, ({Float64List x, List<double> toene, (int, int) fenster})>{
          'klick': (
            x: pegelstufe(baueKlick(), klickSpitzeDbFs),
            toene: const [520.0, 523.25],
            // Der Klick ist ein Pop: Gleiten 1100 → 520 Hz, gehalten am Ende.
            fenster: (anzahlSamples(0.035), anzahlSamples(0.075)),
          ),
          'muenze': (
            x: pegelstufe(
              baueMuenze(),
              muenzeSpitzeDbFs,
              hallAnteil: muenzeHallAnteil,
            ),
            toene: const [2637.02, 3951.07],
            fenster: (0, anzahlSamples(muenzeDauer)),
          ),
          'hinweis': (
            x: pegelstufe(
              baueHinweis(),
              hinweisSpitzeDbFs,
              hallAnteil: hinweisHallAnteil,
            ),
            toene: const [392.0, 523.25],
            fenster: (0, anzahlSamples(hinweisDauer)),
          ),
          'erfolg': (
            x: pegelstufe(
              baueErfolg(),
              erfolgSpitzeDbFs,
              hallAnteil: erfolgHallAnteil,
            ),
            toene: const [523.25, 659.25, 783.99, 1046.5, 2093.0],
            fenster: (0, anzahlSamples(erfolgDauer)),
          ),
          'levelup': (
            x: pegelstufe(
              baueLevelup(),
              levelupSpitzeDbFs,
              hallAnteil: levelupHallAnteil,
            ),
            // Pad (C3, C4, E4, G4), Arpeggio C5–E6 und die Glocken G6, C7.
            toene: const [
              130.81,
              261.63,
              329.63,
              392.0,
              523.25,
              659.25,
              783.99,
              1046.5,
              1318.51,
              1567.98,
              2093.0,
            ],
            fenster: (0, anzahlSamples(levelupDauer)),
          ),
        };

    /// Grundtöne in C-Dur (weiße Tasten): C D E F G A B.
    const durKlassen = {0, 2, 4, 5, 7, 9, 11};

    /// Moll-Charakter über C: kleine Terz (Es), kleine Sexte (As) und
    /// kleine Septime (B) – die Töne, die aus einer C-Dur-Linie ein Moll machen.
    const mollKlassen = {3, 8, 10};

    test('jeder Grundton liegt auf einem C-Dur-Ton (±3 %)', () {
      for (final eintrag in effekte.entries) {
        final (von, bis) = eintrag.value.fenster;
        for (final f in eintrag.value.toene) {
          final naechster = (69 + 12 * (math.log(f / 440) / math.log(2)))
              .round();
          expect(
            durKlassen,
            contains(naechster % 12),
            reason:
                'AK4.5: ${eintrag.key} – $f Hz ist ein C-Dur-Ton '
                '(MIDI $naechster).',
          );
          expect(
            dftMaximum(eintrag.value.x, von, bis, f * 0.9, f * 1.1),
            closeTo(f, f * 0.03),
            reason: 'AK4.5: ${eintrag.key} – stärkstes Maximum bei $f Hz.',
          );
        }
      }
    });

    test('kein Moll-Ton (Es, As, B) über die Oktaven 4 bis 8', () {
      for (final eintrag in effekte.entries) {
        final x = eintrag.value.x;
        final (von, bis) = eintrag.value.fenster;
        var lautester = 0.0;
        for (final f in eintrag.value.toene) {
          lautester = math.max(lautester, dftBetrag(x, von, bis, f));
        }
        // Oktaven 3 bis 8: MIDI 48 (C3) bis 108 (C9).
        for (var midi = 48; midi <= 108; midi++) {
          if (!mollKlassen.contains(midi % 12)) continue;
          final f = tonhoehe(midi);
          final moll = dftBetrag(x, von, bis, f);
          expect(
            moll,
            lessThan(lautester * 0.1),
            reason:
                'AK4.5: ${eintrag.key} – kein ${f.toStringAsFixed(1)} Hz '
                '(Moll-Ton, MIDI $midi) über −20 dB unter dem lautesten '
                'Grundton (${(20 * math.log(moll / lautester) / math.ln10).toStringAsFixed(1)} dB).',
          );
        }
      }
    });
  });

  group('erzeugeAlle (AK1.1: fünf Dateien, byte-identisch)', () {
    test(
      'schreibt klick, muenze, erfolg, hinweis, levelup deterministisch',
      () {
        final verzeichnis = Directory.systemTemp.createTempSync('gen_sounds');
        addTearDown(() => verzeichnis.deleteSync(recursive: true));
        final erster = erzeugeAlle(verzeichnis);
        final zweiter = erzeugeAlle(verzeichnis);
        expect(erster.keys.toSet(), {
          'klick.wav',
          'muenze.wav',
          'erfolg.wav',
          'hinweis.wav',
          'levelup.wav',
        }, reason: 'Namen unverändert (Auslösung bleibt unberührt).');
        for (final name in erster.keys) {
          expect(zweiter[name], erster[name], reason: '$name byte-identisch.');
          expect(
            File('${verzeichnis.path}/$name').readAsBytesSync(),
            erster[name],
          );
          expect(erster[name]!.length, greaterThan(44));
        }
      },
    );
  });
}

// ─── Messhelfer (reines Dart) ───────────────────────────────────────────────

String ascii(Uint8List bytes, int von, int bis) =>
    String.fromCharCodes(bytes, von, bis);

/// Spitze der int16-Rundung in dBFS (Rundung Richtung Null wie der Writer).
double int16SpitzeDbFs(Float64List x) {
  var peak = 0;
  for (final v in x) {
    peak = math.max(peak, (v * 32767).truncate().abs());
  }
  return peak == 0
      ? double.negativeInfinity
      : 20 * math.log(peak / 32767) / math.ln10;
}

/// Abstand (in Samples) zwischen den beiden ersten aufsteigenden
/// Nulldurchgängen – die Länge der ersten Periode.
double ersterNulldurchgangAbstand(Float64List x) {
  final stellen = <double>[];
  for (var i = 1; i < x.length && stellen.length < 2; i++) {
    if (x[i - 1] <= 0 && x[i] > 0) {
      stellen.add(i - 1 + x[i - 1] / (x[i - 1] - x[i]));
    }
  }
  return stellen[1] - stellen[0];
}

double fensterPeak(Float64List x, int von, int bis) {
  var peak = 0.0;
  for (var i = von; i < bis; i++) {
    peak = math.max(peak, x[i].abs());
  }
  return peak;
}

/// Betrag der DFT (Hann-Fenster) der Frequenz [f] über das Fenster.
double dftBetrag(Float64List x, int von, int bis, double f) {
  var re = 0.0, im = 0.0;
  final n = bis - von;
  for (var i = von; i < bis; i++) {
    final w = 0.5 * (1 - math.cos(2 * math.pi * (i - von) / (n - 1)));
    final ph = 2 * math.pi * f * (i - von) / sampleRate;
    re += w * x[i] * math.cos(ph);
    im -= w * x[i] * math.sin(ph);
  }
  return math.sqrt(re * re + im * im);
}

/// Frequenz des stärksten DFT-Maximums zwischen [fMin] und [fMax] (1-Hz-Schritt).
double dftMaximum(Float64List x, int von, int bis, double fMin, double fMax) {
  var beste = fMin, besterBetrag = 0.0;
  for (var f = fMin; f <= fMax; f += 1) {
    final betrag = dftBetrag(x, von, bis, f);
    if (betrag > besterBetrag) {
      besterBetrag = betrag;
      beste = f;
    }
  }
  return beste;
}

/// Summe der DFT-Leistung über ein Band ([fMin] … [fMax] in [schritt]-Hz-
/// Schritten, Hann-Fenster) – Energie in einem Frequenzband.
double bandLeistung(
  Float64List x,
  int von,
  int bis,
  double fMin,
  double fMax,
  double schritt,
) {
  var summe = 0.0;
  for (var f = fMin; f <= fMax; f += schritt) {
    final betrag = dftBetrag(x, von, bis, f);
    summe += betrag * betrag;
  }
  return summe;
}

/// Mittlere Leistung (Quadrat des Effektivwerts) zwischen [von] und [bis].
double rmsQuadrat(Float64List x, int von, int bis) {
  var summe = 0.0;
  for (var i = von; i < bis; i++) {
    summe += x[i] * x[i];
  }
  return bis > von ? summe / (bis - von) : 0.0;
}

/// Betrag der DFT (Hann-Fenster) der Frequenz [fHz] über eine Folge, die mit
/// [rate] Hz abgetastet ist (z. B. eine Hüllkurve mit einem Wert je ms).
double dftHann(List<double> x, double fHz, double rate) {
  var re = 0.0, im = 0.0;
  final n = x.length;
  for (var i = 0; i < n; i++) {
    final w = 0.5 * (1 - math.cos(2 * math.pi * i / (n - 1)));
    final ph = 2 * math.pi * fHz * i / rate;
    re += w * x[i] * math.cos(ph);
    im -= w * x[i] * math.sin(ph);
  }
  return math.sqrt(re * re + im * im);
}

/// Zeitpunkt in Millisekunden, zu dem der Ton der Frequenz [frequenzHz]
/// einsetzt: Hüllkurve seines Bandes über ein zentriertes Hann-Fenster der
/// Breite [fensterMs], erster Durchgang durch die Hälfte des Plateaus
/// (Maximum der Hüllkurve bis [bisMs]), linear interpoliert.
double einsatzMs(
  Float64List x,
  double frequenzHz, {
  double fensterMs = 12,
  double schrittMs = 0.5,
  double bisMs = 300,
}) {
  final halbe = (fensterMs / 1000 * sampleRate / 2).round();
  final breite = 2 * halbe;
  final gewichte = List<double>.generate(
    breite,
    (i) => 0.5 * (1 - math.cos(2 * math.pi * i / (breite - 1))),
  );
  final huelle = <double>[];
  var plateau = 0.0;
  for (var ms = 0.0; ms <= bisMs; ms += schrittMs) {
    final mitte = (ms / 1000 * sampleRate).round();
    var re = 0.0, im = 0.0;
    for (var i = 0; i < breite; i++) {
      final k = mitte - halbe + i;
      if (k < 0 || k >= x.length) continue;
      final ph = 2 * math.pi * frequenzHz * i / sampleRate;
      re += gewichte[i] * x[k] * math.cos(ph);
      im -= gewichte[i] * x[k] * math.sin(ph);
    }
    final a = math.sqrt(re * re + im * im);
    huelle.add(a);
    if (a > plateau) plateau = a;
  }
  if (plateau <= 0) return double.nan;
  final schwelle = 0.5 * plateau;
  for (var j = 0; j < huelle.length; j++) {
    if (huelle[j] >= schwelle) {
      if (j == 0) return 0;
      final vorher = huelle[j - 1];
      final anteil = (schwelle - vorher) / (huelle[j] - vorher);
      return (j - 1 + anteil) * schrittMs;
    }
  }
  return double.nan;
}
