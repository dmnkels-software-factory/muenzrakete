// Helfer für die Abnahme der Soundeffekte (Issue „Töne überarbeiten“).
//
// Wertet WAV-Dateien in reinem Dart aus – ffmpeg ist auf dem Runner nicht
// garantiert vorhanden. Gelesen werden PCM-Dateien über die Chunk-Struktur
// (RIFF/WAVE, `fmt `, `data`); gemessen werden Dauer, Spitze und Fenster-Peaks
// in dBFS sowie dominante Frequenzen über eine DFT mit Hann-Fenster.
import 'dart:math' as math;
import 'dart:typed_data';

/// Vollaussteuerung von 16-Bit-PCM; Bezugsgröße für dBFS wie bei
/// `ffmpeg -af volumedetect`.
const int vollAussteuerung = 32768;

/// Wandelt einen Amplitudenwert (als Bruch der Vollaussteuerung) in dBFS.
double dbFs(double amplitude) {
  if (amplitude <= 0) return double.negativeInfinity;
  return 20 * math.log(amplitude) / math.ln10;
}

/// Eine gelesene WAV-Datei (PCM, 16 Bit).
class Wav {
  Wav({
    required this.name,
    required this.format,
    required this.sampleRate,
    required this.kanaele,
    required this.bits,
    required this.samples,
  });

  /// Dateiname (nur für Meldungen).
  final String name;

  /// Format-Tag des `fmt `-Chunks (1 = PCM).
  final int format;

  /// Abtastrate in Hz.
  final int sampleRate;

  /// Anzahl Kanäle (1 = mono).
  final int kanaele;

  /// Bits pro Sample.
  final int bits;

  /// Samples als int16 (bei mehreren Kanälen interleaved – die Abnahme
  /// erwartet mono).
  final Int16List samples;

  /// PCM 16 Bit mono – das Format der Soundeffekte laut Spezifikation.
  bool get istPcm16Mono => format == 1 && bits == 16 && kanaele == 1;

  /// Dauer in Sekunden aus der Datenlänge.
  double get dauerSekunden => samples.length / (sampleRate * kanaele);

  /// Sample-Index für eine Zeit in Sekunden (gerundet, begrenzt auf die Datei).
  int index(double sekunden) {
    final i = (sekunden * sampleRate).round();
    return i.clamp(0, samples.length);
  }

  /// Größter |x| im Fenster [vonSekunden, bisSekunden).
  int fensterPeak(double vonSekunden, double bisSekunden) {
    final von = index(vonSekunden), bis = index(bisSekunden);
    var peak = 0;
    for (var i = von; i < bis; i++) {
      final betrag = samples[i].abs();
      if (betrag > peak) peak = betrag;
    }
    return peak;
  }

  /// Spitze der ganzen Datei in dBFS.
  double get spitzeDbFs =>
      dbFs(fensterPeak(0, dauerSekunden) / vollAussteuerung);

  /// Größtes |x| im Fenster in dBFS.
  double fensterPeakDbFs(double vonSekunden, double bisSekunden) =>
      dbFs(fensterPeak(vonSekunden, bisSekunden) / vollAussteuerung);

  /// Betrag der DFT (Hann-Fenster) der Frequenz [frequenzHz] über das Fenster.
  double dftBetrag(double vonSekunden, double bisSekunden, double frequenzHz) {
    final von = index(vonSekunden), bis = index(bisSekunden);
    final n = bis - von;
    if (n < 2) return 0;
    var re = 0.0, im = 0.0;
    for (var i = von; i < bis; i++) {
      final w = 0.5 * (1 - math.cos(2 * math.pi * (i - von) / (n - 1)));
      final ph = 2 * math.pi * frequenzHz * (i - von) / sampleRate;
      re += w * samples[i] * math.cos(ph);
      im -= w * samples[i] * math.sin(ph);
    }
    return math.sqrt(re * re + im * im);
  }

  /// Normierte DFT-Amplitude (Hann-Fenster) der Frequenz [frequenzHz] über
  /// das Fenster: Betrag geteilt durch die Summe der Fenstergewichte. Ein
  /// Sinus der Amplitude A vollständig im Fenster liefert ≈ A/2 – so sind
  /// Fenster unterschiedlicher Länge vergleichbar (z. B. „Band vor dem
  /// Anschlag“ gegen „Band nach dem Anschlag“).
  double dftAmplitude(double vonSekunden, double bisSekunden, double frequenzHz) {
    final von = index(vonSekunden), bis = index(bisSekunden);
    final n = bis - von;
    if (n < 2) return 0;
    var re = 0.0, im = 0.0, gewicht = 0.0;
    for (var i = von; i < bis; i++) {
      final w = 0.5 * (1 - math.cos(2 * math.pi * (i - von) / (n - 1)));
      final ph = 2 * math.pi * frequenzHz * (i - von) / sampleRate;
      re += w * samples[i] * math.cos(ph);
      im -= w * samples[i] * math.sin(ph);
      gewicht += w;
    }
    return math.sqrt(re * re + im * im) / gewicht;
  }

  /// Zeitpunkt in Millisekunden, zu dem der Ton der Frequenz [frequenzHz]
  /// einsetzt. Gemessen wird die Hüllkurve seines Bandes: die normierte
  /// DFT-Amplitude über ein Hann-Fenster der Breite [fensterMs], zentriert
  /// auf den Zeitpunkt (außerhalb der Datei Nullen), an allen Zeitpunkten
  /// von [vonMs] bis [bisMs] im Abstand [schrittMs]. Der Einsatz ist der
  /// erste Durchgang durch die Hälfte des Plateaus (Maximum der Hüllkurve),
  /// linear interpoliert. Weil das Fenster symmetrisch um den Zeitpunkt
  /// liegt, fällt der Halb-Durchgang mit dem Einsatz zusammen – ein abrupt
  /// einsetzender und dann abklingender Ton (Glocke, Marimba) wird so auf
  /// wenige Millisekunden genau bestimmt, unabhängig von der Fensterbreite.
  double einsatzMs(
    double frequenzHz, {
    double fensterMs = 8,
    double schrittMs = 0.5,
    double vonMs = 0,
    double? bisMs,
  }) {
    final halbe = (fensterMs / 1000 * sampleRate / 2).round();
    final breite = 2 * halbe;
    final gewichte = List<double>.generate(
      breite,
      (i) => 0.5 * (1 - math.cos(2 * math.pi * i / (breite - 1))),
    );
    final ende = bisMs ?? dauerSekunden * 1000;
    final huelle = <double>[];
    var plateau = 0.0;
    for (var ms = vonMs; ms <= ende; ms += schrittMs) {
      final mitte = (ms / 1000 * sampleRate).round();
      var re = 0.0, im = 0.0;
      for (var i = 0; i < breite; i++) {
        final k = mitte - halbe + i;
        if (k < 0 || k >= samples.length) continue;
        final ph = 2 * math.pi * frequenzHz * i / sampleRate;
        re += gewichte[i] * samples[k] * math.cos(ph);
        im -= gewichte[i] * samples[k] * math.sin(ph);
      }
      final a = math.sqrt(re * re + im * im);
      huelle.add(a);
      if (a > plateau) plateau = a;
    }
    if (plateau <= 0) return double.nan;
    final schwelle = 0.5 * plateau;
    for (var j = 0; j < huelle.length; j++) {
      if (huelle[j] >= schwelle) {
        if (j == 0) return vonMs;
        final vorher = huelle[j - 1];
        final anteil = (schwelle - vorher) / (huelle[j] - vorher);
        return vonMs + (j - 1 + anteil) * schrittMs;
      }
    }
    return double.nan;
  }

  /// Frequenz des stärksten DFT-Maximums zwischen [fMinHz] und [fMaxHz]
  /// (Schrittweite [schrittHz]): die dominante Frequenz im Fenster.
  double dftMaximum(
    double vonSekunden,
    double bisSekunden, {
    required double fMinHz,
    required double fMaxHz,
    double schrittHz = 1,
  }) {
    var beste = fMinHz;
    var besterBetrag = -1.0;
    for (var f = fMinHz; f <= fMaxHz; f += schrittHz) {
      final betrag = dftBetrag(vonSekunden, bisSekunden, f);
      if (betrag > besterBetrag) {
        besterBetrag = betrag;
        beste = f;
      }
    }
    return beste;
  }

  /// Länge der ersten Periode in Hz: Abstand zwischen den beiden ersten
  /// aufsteigenden Nulldurchgängen (linear interpoliert).
  double erstePeriodeHz() {
    final stellen = <double>[];
    for (var i = 1; i < samples.length && stellen.length < 2; i++) {
      final a = samples[i - 1].toDouble(), b = samples[i].toDouble();
      if (a <= 0 && b > 0) stellen.add(i - 1 + a / (a - b));
    }
    if (stellen.length < 2) return double.nan;
    return sampleRate / (stellen[1] - stellen[0]);
  }
}

/// Liest eine WAV-Datei aus Bytes: erwartet RIFF/WAVE mit `fmt `- und
/// `data`-Chunk, PCM 16 Bit.
Wav leseWav(Uint8List bytes, {String name = 'sound.wav'}) {
  String ascii(int von, int bis) => String.fromCharCodes(bytes, von, bis);
  if (bytes.length < 12 || ascii(0, 4) != 'RIFF' || ascii(8, 12) != 'WAVE') {
    throw FormatException('$name: keine RIFF/WAVE-Datei');
  }
  int? format, kanaele, sampleRate, bits;
  Int16List? samples;
  var pos = 12;
  while (pos + 8 <= bytes.length) {
    final id = ascii(pos, pos + 4);
    final groesse = ByteData.sublistView(
      bytes,
      pos + 4,
      pos + 8,
    ).getUint32(0, Endian.little);
    final anfang = pos + 8;
    final ende = math.min(anfang + groesse, bytes.length);
    if (id == 'fmt ' && ende - anfang >= 16) {
      final d = ByteData.sublistView(bytes, anfang, ende);
      format = d.getUint16(0, Endian.little);
      kanaele = d.getUint16(2, Endian.little);
      sampleRate = d.getUint32(4, Endian.little);
      bits = d.getUint16(14, Endian.little);
    } else if (id == 'data') {
      final n = (ende - anfang) ~/ 2;
      samples = Int16List(n);
      final d = ByteData.sublistView(bytes, anfang, anfang + n * 2);
      for (var i = 0; i < n; i++) {
        samples[i] = d.getInt16(i * 2, Endian.little);
      }
    }
    pos = anfang + groesse + (groesse & 1); // Chunks sind word-aligned
  }
  if (format == null || samples == null) {
    throw FormatException('$name: fmt-/data-Chunk fehlt');
  }
  return Wav(
    name: name,
    format: format,
    sampleRate: sampleRate!,
    kanaele: kanaele!,
    bits: bits!,
    samples: samples,
  );
}
