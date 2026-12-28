// Helfer für die Abnahme der Soundeffekte (Issue „Töne überarbeiten“, AP4):
// Spektrum einer WAV über ein Zeitfenster in reinem Dart – eine Hann-DFT
// über ein Frequenzraster, gerechnet mit einem rotierenden Oszillator
// (kein Sinus/Cosinus je Sample), damit auch feine Raster über lange Fenster
// in Testzeit laufen – dazu Notenhöhen (MIDI, Cents, Dur/Moll-Klassen).
import 'dart:math' as math;

import 'wav_analyse.dart';

/// Normierte DFT-Amplituden (Hann-Fenster, dieselbe Normierung wie
/// `Wav.dftAmplitude`: ein Sinus der Amplitude A vollständig im Fenster
/// liefert ≈ A/2) über das Fenster [vonSekunden, bisSekunden) für die
/// Frequenzen [fMinHz] … [fMaxHz] im Abstand [schrittHz]; Eintrag i gehört
/// zur Frequenz [fMinHz] + i · [schrittHz].
List<double> dftSpektrum(
  Wav wav, {
  required double vonSekunden,
  required double bisSekunden,
  required double fMinHz,
  required double fMaxHz,
  double schrittHz = 1,
}) {
  final von = wav.index(vonSekunden), bis = wav.index(bisSekunden);
  final n = bis - von;
  final anzahl = ((fMaxHz - fMinHz) / schrittHz).floor() + 1;
  final resultat = List<double>.filled(anzahl, 0);
  if (n < 2) return resultat;
  final fenster = List<double>.generate(n, (i) {
    final w = 0.5 * (1 - math.cos(2 * math.pi * i / (n - 1)));
    return w * wav.samples[von + i];
  });
  var gewichtSumme = 0.0;
  for (var i = 0; i < n; i++) {
    gewichtSumme += 0.5 * (1 - math.cos(2 * math.pi * i / (n - 1)));
  }
  for (var k = 0; k < anzahl; k++) {
    final f = fMinHz + k * schrittHz;
    final delta = 2 * math.pi * f / wav.sampleRate;
    final cd = math.cos(delta), sd = math.sin(delta);
    var c = 1.0, s = 0.0;
    var re = 0.0, im = 0.0;
    for (var i = 0; i < n; i++) {
      re += fenster[i] * c;
      im -= fenster[i] * s;
      final cNeu = c * cd - s * sd;
      s = s * cd + c * sd;
      c = cNeu;
      if ((i & 4095) == 4095) {
        // Drift des rotierenden Oszillators korrigieren (Länge auf 1 ziehen).
        final norm = 1 / math.sqrt(c * c + s * s);
        c *= norm;
        s *= norm;
      }
    }
    resultat[k] = math.sqrt(re * re + im * im) / gewichtSumme;
  }
  return resultat;
}

/// Frequenz des Eintrags [index] eines Spektrums mit Rasterursprung [fMinHz].
double frequenzVon(int index, double fMinHz, double schrittHz) =>
    fMinHz + index * schrittHz;

/// Indizes der lokalen Maxima (größer als beide Nachbarn), absteigend nach
/// Amplitude.
List<int> lokaleMaxima(List<double> spektrum) {
  final maxima = <int>[];
  for (var i = 1; i < spektrum.length - 1; i++) {
    if (spektrum[i] >= spektrum[i - 1] && spektrum[i] > spektrum[i + 1]) {
      maxima.add(i);
    }
  }
  maxima.sort((a, b) => spektrum[b].compareTo(spektrum[a]));
  return maxima;
}

/// Größte Amplitude des Spektrums zwischen [fVonHz] und [fBisHz] (inklusive).
double maximumImBand(
  List<double> spektrum, {
  required double fMinHz,
  required double schrittHz,
  required double fVonHz,
  required double fBisHz,
}) {
  final i0 = ((fVonHz - fMinHz) / schrittHz).ceil().clamp(0, spektrum.length - 1);
  final i1 = ((fBisHz - fMinHz) / schrittHz).floor().clamp(0, spektrum.length - 1);
  var maximum = 0.0;
  for (var i = i0; i <= i1; i++) {
    if (spektrum[i] > maximum) maximum = spektrum[i];
  }
  return maximum;
}

/// MIDI-Notennummer einer Frequenz (69 = a′ = 440 Hz), nicht gerundet.
double midiVonHz(double hz) => 69 + 12 * math.log(hz / 440) / math.ln2;

/// Frequenz der MIDI-Notennummer [midi] (gleichstufig, a′ = 440 Hz).
double hzVonMidi(double midi) =>
    (440 * math.pow(2, (midi - 69) / 12)).toDouble();

/// Cents vom nächsten Halbton (−50 … +50).
double centsVomNaechstenHalbton(double hz) {
  final m = midiVonHz(hz);
  return (m - m.round()) * 100;
}

/// Halbton-Klassen (C = 0) der C-Dur-Tonleiter: C D E F G A H.
const Set<int> durKlassen = {0, 2, 4, 5, 7, 9, 11};

/// Halbton-Klassen der Moll-Töne gegenüber C – die Töne, die den C-Moll-
/// Dreiklang bzw. die Moll-Tonleiter von Dur unterscheiden: Es, As und B.
const Set<int> mollKlassen = {3, 8, 10};

const List<String> _notenNamen = [
  'C', 'Cis', 'D', 'Es', 'E', 'F', 'Fis', 'G', 'Gis', 'A', 'B', 'H',
];

/// Notenname mit Oktave (C4 = 261,6 Hz) des nächstliegenden Halbtions.
String notenName(double hz) {
  final midi = midiVonHz(hz).round();
  return '${_notenNamen[midi % 12]}${midi ~/ 12 - 1}';
}
