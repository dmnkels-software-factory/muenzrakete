// tool: gen_sounds.dart
//
// Erzeugt die Soundeffekte von MünzRakete als WAV-Dateien (PCM 16 bit, mono,
// 44100 Hz) in `assets/sounds/`. Lauf: `dart run tools/gen_sounds.dart`
// – die Ergebnisse werden committet, das Skript ist nicht Teil des Builds
// (gleiche Idee wie tools/gen_icon.dart).
//
// Bewusst ohne Paket-Abhängigkeiten. Seit dem Issue „Töne überarbeiten“ wird
// der Klang neu gebaut (Klangvorgabe, Hörproben v2): keine reinen Sinustöne
// mehr, sondern Bausteine – Marimba, Pop, Glocke, Glitzer, Hall – leiser
// (Spitzen −14 bis −8 dBFS) und ohne Knacksen (60 ms Ausblendung als letzter
// Schritt). Alle Töne bleiben in Dur; Fehler werden erklärt, nicht bestraft.
//
// Aufbau (von oben nach unten): Konstanten → Rng → Filter → Bausteine →
// Hall → Pegelstufe → Effekt-Builder → WAV-Schreiber → main. Jeder Lauf
// schreibt alle fünf Dateien deterministisch (fester Seed, kein Random aus
// dart:math). Alle fünf Effekte sind seit AP5 „Töne überarbeiten“ neu gebaut:
// Klick (Pop mit Marimba), Münze (zwei FM-Glocken), Hinweis (gedämpftes
// Marimba-Duett), Erfolg (Marimba-Arpeggio mit Glocke und Glitzer) und
// Level-Aufstieg (Marimba-Arpeggio über C-Dur-Pad mit zwei Glocken und
// Glitzer).
import 'dart:io' show Directory, File, Platform, stdout;
import 'dart:math' as math;
import 'dart:typed_data';

// ─── Konstanten ─────────────────────────────────────────────────────────────

/// Abtastrate aller WAV-Dateien (16 Bit, mono).
const int sampleRate = 44100;

/// Fester Seed für alle Zufallsanteile (Anschlag-Rauschen, Glitzer): zwei
/// Läufe liefern byte-identische Dateien.
const int klangSeed = 42;

// Marimba: Grundton plus inharmonische Teiltöne; obere klingen schneller ab.
const double marimbaGrundtonTau = 0.35;
const double marimbaTeilton1Faktor = 3.93;
const double marimbaTeilton1Amplitude = 0.5;
const double marimbaTeilton1Tau = 0.12;
const double marimbaTeilton2Faktor = 9.2;
const double marimbaTeilton2Amplitude = 0.2;
const double marimbaTeilton2Tau = 0.05;
// Anschlag: 4 ms Rauschimpuls, Tiefpass 3,5 kHz, „leicht“.
const double marimbaAnschlagDauer = 0.004;
const double marimbaAnschlagFrequenzHz = 3500;
const double marimbaAnschlagAmplitude = 0.25;
// „gedämpft“ (hinweis): Anschlag 6 dB leiser, obere Teiltöne 3 dB leiser,
// Grundton klingt mit 0,28 s ab.
const double marimbaGedaempftGrundtonTau = 0.28;

// Pop: Sinus mit exponentiellem Tonhöhen-Gleiten und exponentiellem Ausklang.
const double popGleitTau = 0.012;
const double popAusklangTau = 0.038;

// Glocke: FM-Klang – der Modulator liegt im Verhältnis 3,2 über dem Träger
// (inharmonische Seitenbänder, klingt nach Metall), Modulationsindex 1,5,
// Ausklang mit 0,4 s (Mittel aus „Ausklang 3 bis 5“ der Klangvorgabe).
// Seitenbänder bis ±8 (J_8(1,5) ≈ 2·10⁻⁶), nur unter der halben Abtastrate.
const double glockeModulationsVerhaeltnis = 3.2;
const double glockeModulationsIndex = 1.5;
const double glockeAusklangTau = 0.4;
const int glockeMaxSeitenband = 8;

// Hall nach Schroeder: vier parallele Kammfilter, deren Summe durch zwei
// Allpässe in Reihe verteilt wird (Allpässe haben Einheitsverstärkung, sie
// machen aus den Einzel-Echozügen ein dichteres Nachhallen).
const List<double> hallKammVerzoegerungenMs = [29.7, 37.1, 41.1, 43.7];
const double hallKammRueckkopplung = 0.7;
const List<double> hallAllpassVerzoegerungenMs = [5.0, 1.7];
const double hallAllpassRueckkopplung = 0.7;

// Pegelstufe, immer in dieser Reihenfolge: Hall → Hochpass 90 Hz →
// Normalisierung auf Zielspitze minus Sicherheitsabstand → 60 ms Ausblendung.
const double hochpassFrequenzHz = 90;
const double sicherheitsAbstandDb = 0.05;
const double ausblendenDauer = 0.06;

// klick: Pop 1100→520 Hz, 0,08 s, Spitze −14 dB, leichter Marimba-Anteil in
// C5 (523,25 Hz, Dur) – kein Hall.
const double klickDauer = 0.08;
const double klickSpitzeDbFs = -14;
const double klickPopStartHz = 1100;
const double klickPopEndHz = 520;
const double klickMarimbaHz = 523.25;
const double klickMarimbaAnteil = 0.25;

// Münze: zwei Glocken E7 und B7 (Quinte, Dur) mit 45 ms Abstand, 0,55 s,
// Spitze −10 dB, Hall 12 %.
const double muenzeDauer = 0.55;
const double muenzeSpitzeDbFs = -10;
const double muenzeErsteGlockeHz = 2637.02; // E7
const double muenzeZweiteGlockeHz = 3951.07; // B7
const double muenzeGlockenAbstand = 0.045;
const double muenzeHallAnteil = 0.12;

// Hinweis: gedämpftes Marimba-Duett G4 dann C5 (Quarte aufwärts, beide in
// C-Dur – freundlich, kein Bestrafen) mit 110 ms Abstand, 0,7 s, Spitze
// −11 dB, Hall 12 %.
const double hinweisDauer = 0.7;
const double hinweisSpitzeDbFs = -11;
const double hinweisErsterTonHz = 392.0; // G4
const double hinweisZweiterTonHz = 523.25; // C5
const double hinweisTonAbstand = 0.11;
const double hinweisHallAnteil = 0.12;

// Glitzer: Rauschen über 7 kHz (Hochpass vierter Ordnung), flimmert mit 23 Hz,
// klingt mit 0,25 s ab und steigt in 10 ms an (kein Knacksen).
const double glitzerHochpassHz = 7000;
const double glitzerFlimmerHz = 23;
const double glitzerAusklangTau = 0.25;
const double glitzerAnstiegDauer = 0.01;
// Q-Werte der beiden Biquad-Stufen für einen Butterworth-Hochpass 4. Ordnung.
const List<double> glitzerHochpassQ = [0.5412, 1.3066];

// Erfolg: Marimba-Arpeggio C5–E5–G5–C6 mit 70 ms Abstand, am Ende (280 ms,
// ein weiteres Glied der Kette) eine Glocke C7 und Glitzer darüber, 1,1 s,
// Spitze −8 dB, Hall 20 %. Alle Töne liegen in C-Dur (gleichstufig, a′ = 440 Hz).
const double erfolgDauer = 1.1;
const double erfolgSpitzeDbFs = -8;
const List<double> erfolgArpeggioHz = [523.25, 659.25, 783.99, 1046.5];
const double erfolgArpeggioAbstand = 0.07;
const double erfolgGlockeZeit = 0.28;
const double erfolgGlockeHz = 2093.0; // C7, eine Oktave über dem letzten Ton
const double erfolgGlockeAmplitude = 0.6;
const double erfolgGlitzerAnteilDb = -30;
const double erfolgHallAnteil = 0.20;

// Level-Aufstieg: Marimba-Arpeggio C5–E5–G5–C6–E6 mit 75 ms Abstand –
// aufsteigend in Dur –, darüber als sechstes und siebtes Glied der Kette zwei
// Glocken G6 (375 ms) und C7 (450 ms) mit Glitzer, darunter ein C-Dur-Pad.
// 1,6 s, Spitze −8 dB, Hall 22 %.
const double levelupDauer = 1.6;
const double levelupSpitzeDbFs = -8;
const List<double> levelupArpeggioHz = [
  523.25,
  659.25,
  783.99,
  1046.5,
  1318.51,
];
const double levelupArpeggioAbstand = 0.075;
const List<double> levelupGlockenHz = [1567.98, 2093.0]; // G6, C7
const List<double> levelupGlockenAmplitude = [0.45, 0.5];
const double levelupGlitzerAnteilDb = -30;
const double levelupHallAnteil = 0.22;

// Pad: C-Dur-Dreiklang unter dem Arpeggio – Grundton gedoppelt (C3, C4),
// Terz E4, Quinte G4 –, jede Stimme (Frequenz, relativer Pegel). Reine Sinus
// mit sanftem Vibrato (keine Obertöne: Die Bänder der Arpeggiotöne bleiben
// frei, das Pad mischt sich nicht in ihre Einsatz-Zeitpunkte).
const List<(double, double)> levelupPadStimmen = [
  (130.81, 0.6), // C3
  (261.63, 1.0), // C4
  (329.63, 1.0), // E4
  (392.0, 1.0), // G4
];
// Pegel jeder Pad-Stimme relativ zum Marimba-Grundton („darunter“: rund
// 20 dB unter einem Arpeggioton zu dessen Einsatz, nach etwa 0,65 s gleich
// laut mit dem abklingenden Marimba-Ton).
const double levelupPadAmplitude = 0.10;
// Hüllkurve des Pads: 160 ms Cosinus-Anstieg, gehalten bis 1,1 s, danach
// exponentieller Ausklang mit 0,3 s (bis zur 60-ms-Ausblendung der Pegelstufe).
const double padAnstiegDauer = 0.16;
const double padAusklangStart = 1.1;
const double padAusklangTau = 0.3;
// Vibrato: ±0,12 % (rund 2 Cent) mit 4,5 Hz – lebendig, aber praktisch ohne
// Seitenbänder (J1/J0 ≈ 0,05).
const double padVibrato = 0.0012;
const double padVibratoHz = 4.5;

/// Linearer Faktor für eine Angabe in dB (z. B. −6 dB → 0,5).
double dB(double dezibel) => math.pow(10, dezibel / 20).toDouble();

/// Samplezahl für eine Dauer in Sekunden (gerundet).
int anzahlSamples(double dauerSekunden) => (dauerSekunden * sampleRate).round();

// ─── Rng: deterministischer Zufall ──────────────────────────────────────────

/// Xorshift32 mit festem Seed. Bewusst kein `Random` aus dart:math, damit die
/// Byte-Identität der WAVs nicht von der Dart-Version abhängt.
class Rng {
  Rng([int seed = klangSeed]) {
    if (seed <= 0) {
      throw ArgumentError.value(seed, 'seed', 'muss positiv sein');
    }
    _zustand = seed & 0xFFFFFFFF;
  }

  int _zustand = 0;

  /// Gleichverteilt in [0, 1): die oberen 24 Bit des Zustands (exakt in
  /// double darstellbar, Division durch 2^24 ohne Rundungsfehler – die
  /// unteren Bits eines Xorshift sind schwächer).
  double nextDouble() {
    var x = _zustand;
    x = (x ^ (x << 13)) & 0xFFFFFFFF;
    x ^= x >>> 17;
    x = (x ^ (x << 5)) & 0xFFFFFFFF;
    _zustand = x;
    return (x >>> 8) / 16777216.0;
  }

  /// Gleichverteilt in [−1, 1) – für Rauschen.
  double nextBipolar() => nextDouble() * 2.0 - 1.0;
}

// ─── Filter ─────────────────────────────────────────────────────────────────

/// Einpol-Tiefpass (in place).
void tiefpass(Float64List x, double grenzFrequenzHz) {
  final alpha = 1 - math.exp(-2 * math.pi * grenzFrequenzHz / sampleRate);
  var y = 0.0;
  for (var i = 0; i < x.length; i++) {
    y += alpha * (x[i] - y);
    x[i] = y;
  }
}

/// Einpol-Hochpass 90 Hz gegen Rumpeln (RC-Glied); liefert einen neuen Puffer.
Float64List hochpass90(Float64List x) {
  final rc = 1 / (2 * math.pi * hochpassFrequenzHz);
  final alpha = rc / (rc + 1 / sampleRate);
  final y = Float64List(x.length);
  var zustand = 0.0;
  var vorher = 0.0;
  for (var i = 0; i < x.length; i++) {
    zustand = alpha * (zustand + x[i] - vorher);
    vorher = x[i];
    y[i] = zustand;
  }
  return y;
}

/// Biquad-Hochpass (RBJ Cookbook, Güte [q]) an der Grenzfrequenz [f], in place
/// (Transposed Direct Form II). Zwei Stufen mit den Q-Werten eines
/// Butterworth-Filters ergeben einen Hochpass vierter Ordnung: 0 dB weit über
/// der Grenzfrequenz, 12 dB je Oktave darunter – bei der Hälfte −24 dB, bei
/// einem Viertel −48 dB.
void biquadHochpass(Float64List x, double f, double q) {
  final w0 = 2 * math.pi * f / sampleRate;
  final cosW0 = math.cos(w0);
  final alpha = math.sin(w0) / (2 * q);
  // Koeffizienten auf a0 = 1 normiert; b2 = b0, b1 negativ (Hochpass).
  final b0 = (1 + cosW0) / 2 / (1 + alpha);
  final b1 = -(1 + cosW0) / (1 + alpha);
  final a1 = -2 * cosW0 / (1 + alpha);
  final a2 = (1 - alpha) / (1 + alpha);
  var z1 = 0.0, z2 = 0.0;
  for (var i = 0; i < x.length; i++) {
    final y = b0 * x[i] + z1;
    z1 = b1 * x[i] - a1 * y + z2;
    z2 = b0 * x[i] - a2 * y;
    x[i] = y;
  }
}

/// Hochpass vierter Ordnung an [grenzfrequenzHz] (zwei Biquad-Stufen mit den
/// Q-Werten eines Butterworth-Filters), in place – der Hochpass des Glitzers.
void hochpass4(Float64List x, double grenzfrequenzHz) {
  for (final q in glitzerHochpassQ) {
    biquadHochpass(x, grenzfrequenzHz, q);
  }
}

/// Effektivwert von [x] zwischen den Samples [von] und [bis].
double rms(Float64List x, int von, int bis) {
  var summe = 0.0;
  for (var i = von; i < bis; i++) {
    summe += x[i] * x[i];
  }
  return bis > von ? math.sqrt(summe / (bis - von)) : 0.0;
}

// ─── Bausteine ──────────────────────────────────────────────────────────────

/// Marimba-Anschlag: 4 ms Rauschimpuls in Hann-Form (0 an beiden Enden, kein
/// Knacksen), Tiefpass 3,5 kHz.
Float64List rauschImpuls(double amplitude, Rng rng) {
  final n = anzahlSamples(marimbaAnschlagDauer);
  final x = Float64List(n + 1);
  for (var i = 0; i <= n; i++) {
    final form = 0.5 * (1 - math.cos(2 * math.pi * i / n));
    x[i] = amplitude * form * rng.nextBipolar();
  }
  tiefpass(x, marimbaAnschlagFrequenzHz);
  return x;
}

/// Marimba-Ton der Frequenz [frequenz] über [n] Samples: Grundton plus
/// inharmonische Teiltöne bei 3,93 und 9,2 fach, obere schneller abklingend,
/// dazu der Anschlag-Rauschimpuls. [gedaempft] nimmt Anschlag und obere
/// Teiltöne zurück und verkürzt den Ausklang (Hinweis).
Float64List marimba(
  double frequenz,
  int n, {
  required Rng rng,
  bool gedaempft = false,
}) {
  final grundtonTau = gedaempft
      ? marimbaGedaempftGrundtonTau
      : marimbaGrundtonTau;
  final obere = gedaempft ? dB(-3) : 1.0;
  final anschlag = rauschImpuls(
    gedaempft ? marimbaAnschlagAmplitude * dB(-6) : marimbaAnschlagAmplitude,
    rng,
  );
  final w1 = 2 * math.pi * frequenz;
  final w2 = 2 * math.pi * frequenz * marimbaTeilton1Faktor;
  final w3 = 2 * math.pi * frequenz * marimbaTeilton2Faktor;
  final x = Float64List(n);
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    var wert =
        math.exp(-t / grundtonTau) * math.sin(w1 * t) +
        marimbaTeilton1Amplitude *
            obere *
            math.exp(-t / marimbaTeilton1Tau) *
            math.sin(w2 * t) +
        marimbaTeilton2Amplitude *
            obere *
            math.exp(-t / marimbaTeilton2Tau) *
            math.sin(w3 * t);
    if (i < anschlag.length) wert += anschlag[i];
    x[i] = wert;
  }
  return x;
}

/// Pop: Sinus, dessen Tonhöhe von [startHz] exponentiell (Zeitkonstante 12 ms)
/// auf [endHz] gleitet, mit exponentiellem Ausklang (38 ms).
Float64List pop(double startHz, double endHz, int n) {
  final x = Float64List(n);
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    // Phase = Integral der momentanen Frequenz endHz + (startHz-endHz)·e^(−t/τ).
    final phase =
        2 *
        math.pi *
        (endHz * t +
            (startHz - endHz) * popGleitTau * (1 - math.exp(-t / popGleitTau)));
    x[i] = math.exp(-t / popAusklangTau) * math.sin(phase);
  }
  return x;
}

/// Bessel-Funktion erster Art J_n(x) als Reihe
/// J_n(x) = Σ_m (−1)^m (x/2)^(2m+n) / (m! (m+n)!) – die Amplituden der
/// FM-Seitenbänder. Für negatives [n] gilt J_−n = (−1)^n J_n.
double besselJ(int n, double x) {
  if (n < 0) return (n.isOdd ? -1.0 : 1.0) * besselJ(-n, x);
  final halb = x / 2;
  var term = math.pow(halb, n).toDouble();
  for (var i = 2; i <= n; i++) {
    term /= i;
  }
  var summe = term;
  for (var m = 1; m <= 60; m++) {
    term *= -(halb * halb) / (m * (m + n));
    summe += term;
    if (term.abs() < 1e-17) break;
  }
  return summe;
}

/// Glocke der Frequenz [frequenz] über [n] Samples: FM-Klang mit Modulator
/// im Verhältnis 3,2 über dem Träger und Modulationsindex 1,5 (Seitenbänder
/// bei 2,2 und 4,2 fach, dazu 5,4 und 7,4 fach – inharmonisch wie Metall),
/// exponentieller Ausklang mit 0,4 s. Beginnt bei Phase 0 (kein Knacksen am
/// Anfang).
///
/// Rechnet die FM-Schwingung nach Jacobi–Anger aus,
/// sin(ωc·t + I·sin(ωm·t)) = Σ_k J_k(I)·sin((ωc + k·ωm)·t), und lässt
/// Komponenten ab der halben Abtastrate weg: Direkt ausgewertet aliasesen sie
/// in den Hörbereich (10,6 × B7 = 41,9 kHz würde auf 220 Hz landen, gut
/// hörbar unterm Glockenklang).
Float64List glocke(double frequenz, int n) {
  final amplitude = <double>[], omega = <double>[];
  for (var k = -glockeMaxSeitenband; k <= glockeMaxSeitenband; k++) {
    final f = (1 + k * glockeModulationsVerhaeltnis) * frequenz;
    if (f.abs() >= sampleRate / 2) continue;
    amplitude.add(besselJ(k, glockeModulationsIndex));
    omega.add(2 * math.pi * f);
  }
  final anzahl = amplitude.length;
  final x = Float64List(n);
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    var schwingung = 0.0;
    for (var j = 0; j < anzahl; j++) {
      schwingung += amplitude[j] * math.sin(omega[j] * t);
    }
    x[i] = math.exp(-t / glockeAusklangTau) * schwingung;
  }
  return x;
}

/// Glitzer über [n] Samples: weißes Rauschen aus [rng], Hochpass vierter
/// Ordnung bei 7 kHz, Hüllkurve aus 10 ms Anstieg, exponentiellem Ausklang
/// (0,25 s) und 23-Hz-Flimmern (0 … 1, beginnt hell). Normiert auf den
/// Effektivwert 1 über die ersten 100 ms – der Effekt-Builder legt den Pegel
/// fest (−30 dB unter dem Grundsignal). Beginnt bei 0: kein Knacksen.
Float64List glitzer(int n, {required Rng rng}) {
  final x = Float64List(n);
  for (var i = 0; i < n; i++) {
    x[i] = rng.nextBipolar();
  }
  hochpass4(x, glitzerHochpassHz);
  final anstieg = anzahlSamples(glitzerAnstiegDauer);
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    final form = i < anstieg
        ? 0.5 * (1 - math.cos(math.pi * i / anstieg))
        : 1.0;
    final flimmer = 0.5 + 0.5 * math.cos(2 * math.pi * glitzerFlimmerHz * t);
    x[i] *= form * math.exp(-t / glitzerAusklangTau) * flimmer;
  }
  final bezug = rms(x, 0, math.min(anzahlSamples(0.1), n));
  if (bezug > 0) {
    for (var i = 0; i < n; i++) {
      x[i] /= bezug;
    }
  }
  return x;
}

/// Pad über [n] Samples: jede Stimme aus [stimmen] (Frequenz, relativer
/// Pegel) als reiner Sinus mit sanftem Vibrato (±[padVibrato] mit
/// [padVibratoHz] – die Phase ist bei t = 0 null und beginnt ohne Sprung),
/// zusammen mit [amplitude] gewichtet. Hüllkurve: [padAnstiegDauer]
/// Cosinus-Anstieg, gehalten bis [padAusklangStart], danach exponentieller
/// Ausklang mit [padAusklangTau]. Keine Obertöne: Das Pad bleibt unter den
/// Arpeggiotönen und mischt sich nicht in deren Bänder.
Float64List pad(
  List<(double, double)> stimmen,
  int n, {
  required double amplitude,
}) {
  final x = Float64List(n);
  final anstieg = anzahlSamples(padAnstiegDauer);
  for (final (f, pegel) in stimmen) {
    final a = amplitude * pegel;
    final w = 2 * math.pi * f;
    final hub = f * padVibrato / padVibratoHz; // Modulationsindex
    for (var i = 0; i < n; i++) {
      final t = i / sampleRate;
      // Phase = 2π·f·t − (f·v/f_v)·(cos(2π·f_v·t) − 1): Integral der
      // schwingenden Frequenz f·(1 + v·sin(2π·f_v·t)).
      final phase =
          w * t - hub * (math.cos(2 * math.pi * padVibratoHz * t) - 1);
      final form = i < anstieg
          ? 0.5 * (1 - math.cos(math.pi * i / anstieg))
          : 1.0;
      final ausklang = t < padAusklangStart
          ? 1.0
          : math.exp(-(t - padAusklangStart) / padAusklangTau);
      x[i] += a * form * ausklang * math.sin(phase);
    }
  }
  return x;
}

/// Addiert [teil] ab Sample [versatz] in [ziel] (mehrere Anschläge in einer
/// Datei), skaliert mit [faktor]; was über das Ende hinausgeht, wird
/// abgeschnitten.
void addiereAn(
  Float64List ziel,
  Float64List teil,
  int versatz, {
  double faktor = 1.0,
}) {
  final n = math.min(teil.length, ziel.length - versatz);
  for (var i = 0; i < n; i++) {
    ziel[versatz + i] += faktor * teil[i];
  }
}

// ─── Hall (Schroeder) ───────────────────────────────────────────────────────

/// Kammfilter: y[k] = x[k − d] + g · y[k − d] – ein Echozug mit Abstand [d]
/// Samples, der mit [rueckkopplung] abklingt.
Float64List kammFilter(Float64List x, int d, double rueckkopplung) {
  final y = Float64List(x.length);
  final puffer = Float64List(d); // letzte d Ausgaben
  for (var i = 0; i < x.length; i++) {
    final j = i % d;
    final v = (i >= d ? x[i - d] : 0.0) + rueckkopplung * puffer[j];
    puffer[j] = v;
    y[i] = v;
  }
  return y;
}

/// Allpass: y[k] = −g · x[k] + x[k − d] + g · y[k − d]; verstärkt keine
/// Frequenz (|H| = 1), zerlegt aber jeden Impuls in einen dichten Echozug.
Float64List allpassFilter(Float64List x, int d, double g) {
  final y = Float64List(x.length);
  final xVerzoegert = Float64List(d), yVerzoegert = Float64List(d);
  for (var i = 0; i < x.length; i++) {
    final j = i % d;
    final v = -g * x[i] + xVerzoegert[j] + g * yVerzoegert[j];
    xVerzoegert[j] = x[i];
    yVerzoegert[j] = v;
    y[i] = v;
  }
  return y;
}

/// Schroeder-Hall: [x] durch vier parallele Kammfilter (29,7 / 37,1 / 41,1 /
/// 43,7 ms, Rückkopplung 0,7), Summe durch zwei Allpässe (5,0 und 1,7 ms).
/// Ausgang = (1 − [mischanteil]) · trocken + [mischanteil] · Hall; der Hall
/// wird auf die gleiche Größenordnung wie das Trockensignal normiert (Summe
/// der vier Kammfilter durch vier), sodass „12 %“ einen leichten Raum ergibt.
/// Gleiche Länge wie [x] – der Nachhall über das Ende hinaus entfällt, die
/// Ausblendung der Pegelstufe folgt danach.
Float64List hall(Float64List x, double mischanteil) {
  if (mischanteil <= 0) return Float64List.fromList(x);
  final nass = Float64List(x.length);
  for (final ms in hallKammVerzoegerungenMs) {
    final kamm = kammFilter(x, anzahlSamples(ms / 1000), hallKammRueckkopplung);
    for (var i = 0; i < nass.length; i++) {
      nass[i] += kamm[i];
    }
  }
  final teiler = 1.0 / hallKammVerzoegerungenMs.length;
  for (var i = 0; i < nass.length; i++) {
    nass[i] *= teiler;
  }
  var verteilt = nass;
  for (final ms in hallAllpassVerzoegerungenMs) {
    verteilt = allpassFilter(
      verteilt,
      anzahlSamples(ms / 1000),
      hallAllpassRueckkopplung,
    );
  }
  final y = Float64List(x.length);
  for (var i = 0; i < y.length; i++) {
    y[i] = (1 - mischanteil) * x[i] + mischanteil * verteilt[i];
  }
  return y;
}

// ─── Pegelstufe ─────────────────────────────────────────────────────────────

/// Skaliert [x] so, dass die Spitze [spitzeDbFs] entspricht (minus 0,05 dB
/// Sicherheitsabstand, damit die int16-Rundung nie darüber landet).
Float64List normalisierenAuf(Float64List x, double spitzeDbFs) {
  var maximum = 0.0;
  for (final wert in x) {
    final betrag = wert.abs();
    if (betrag > maximum) maximum = betrag;
  }
  if (maximum == 0) return Float64List.fromList(x);
  final gewinn = dB(spitzeDbFs - sicherheitsAbstandDb) / maximum;
  final y = Float64List(x.length);
  for (var i = 0; i < x.length; i++) {
    y[i] = x[i] * gewinn;
  }
  return y;
}

/// Blendet die letzten 60 ms mit einer kubischen Rampe (1 − t/T)³ aus (in
/// place), letztes Sample exakt 0 – damit endet kein Klang hörbar abrupt.
void ausblenden60ms(Float64List x) {
  final n = x.length;
  if (n == 0) return;
  final dauer = math.min(anzahlSamples(ausblendenDauer), n);
  for (var k = 0; k < dauer; k++) {
    final rest = 1 - k / dauer;
    x[n - dauer + k] *= rest * rest * rest;
  }
  x[n - 1] = 0;
}

/// Pegelstufe: Hall ([hallAnteil] > 0, sonst trocken wie beim Klick) →
/// Hochpass 90 Hz → Normalisierung auf die Zielspitze → 60 ms Ausblendung als
/// letzter Schritt.
Float64List pegelstufe(
  Float64List roh,
  double spitzeDbFs, {
  double hallAnteil = 0,
}) {
  final mitHall = hallAnteil > 0 ? hall(roh, hallAnteil) : roh;
  final y = normalisierenAuf(hochpass90(mitHall), spitzeDbFs);
  ausblenden60ms(y);
  return y;
}

// ─── Die fünf Effekte (Namen wie SoundEffekt in lib/core/services/sound.dart)

/// Klick (AP1 „Töne überarbeiten“): Pop 1100→520 Hz mit leichtem Marimba-
/// Anteil in C5, roh (ohne Pegelstufe).
Float64List baueKlick() {
  final n = anzahlSamples(klickDauer);
  final rng = Rng(klangSeed);
  final p = pop(klickPopStartHz, klickPopEndHz, n);
  final m = marimba(klickMarimbaHz, n, rng: rng);
  final x = Float64List(n);
  for (var i = 0; i < n; i++) {
    x[i] = p[i] + klickMarimbaAnteil * m[i];
  }
  return x;
}

// Münze (AP2 „Töne überarbeiten“): zwei Glocken E7 dann B7 im Abstand von
// 45 ms, roh (ohne Pegelstufe) über die volle Dateidauer – die Glocken sind
// bei 0,55 s noch nicht ganz abgeklungen, die 60-ms-Ausblendung der
// Pegelstufe beendet die Datei weich.
Float64List baueMuenze() {
  final n = anzahlSamples(muenzeDauer);
  final abstand = anzahlSamples(muenzeGlockenAbstand);
  final x = glocke(muenzeErsteGlockeHz, n);
  addiereAn(x, glocke(muenzeZweiteGlockeHz, n - abstand), abstand);
  return x;
}

// Hinweis (AP3 „Töne überarbeiten“): zwei gedämpfte Marimba-Anschläge, G4
// dann C5 im Abstand von 110 ms – eine Quarte aufwärts in Dur, freundlich und
// ruhig, kein Bestrafen. Roh (ohne Pegelstufe) über die volle Dateidauer: beide
// Töne klingen weiter (wie auf einem echten Instrument), die 60-ms-Ausblendung
// der Pegelstufe beendet die Datei weich. Ein eigener Zufallsgenerator mit
// festem Seed je Aufruf: Die Anschläge unterscheiden sich im Rauschen, der
// Lauf bleibt deterministisch.
Float64List baueHinweis() {
  final n = anzahlSamples(hinweisDauer);
  final abstand = anzahlSamples(hinweisTonAbstand);
  final rng = Rng(klangSeed);
  final x = marimba(hinweisErsterTonHz, n, rng: rng, gedaempft: true);
  addiereAn(
    x,
    marimba(hinweisZweiterTonHz, n - abstand, rng: rng, gedaempft: true),
    abstand,
  );
  return x;
}

// Erfolg (AP4 „Töne überarbeiten“): Marimba-Arpeggio C5–E5–G5–C6 mit 70 ms
// Abstand – aufsteigend in Dur, freundlich –, dazu am Ende (280 ms, ein
// weiteres Glied der Kette) eine Glocke C7 (FM wie bei der Münze) und Glitzer
// darüber. Roh (ohne Pegelstufe) über die volle Dateidauer: die Töne klingen
// weiter, die 60-ms-Ausblendung der Pegelstufe beendet die Datei weich. Ein
// eigener Zufallsgenerator mit festem Seed je Aufruf: Die vier Anschläge
// unterscheiden sich im Rauschen, der Lauf bleibt deterministisch. Der
// Glitzer liegt [erfolgGlitzerAnteilDb] unter dem Effektivwert des Arpeggios.
Float64List baueErfolg() {
  final n = anzahlSamples(erfolgDauer);
  final abstand = anzahlSamples(erfolgArpeggioAbstand);
  final rng = Rng(klangSeed);
  final x = Float64List(n);
  for (var i = 0; i < erfolgArpeggioHz.length; i++) {
    addiereAn(
      x,
      marimba(erfolgArpeggioHz[i], n - i * abstand, rng: rng),
      i * abstand,
    );
  }
  final ende = anzahlSamples(erfolgGlockeZeit);
  final glockenKlang = glocke(erfolgGlockeHz, n - ende);
  for (var i = 0; i < glockenKlang.length; i++) {
    glockenKlang[i] *= erfolgGlockeAmplitude;
  }
  addiereAn(x, glockenKlang, ende);
  final pegel = rms(x, 0, ende) * dB(erfolgGlitzerAnteilDb);
  addiereAn(x, glitzer(n - ende, rng: rng), ende, faktor: pegel);
  return x;
}

// Level-Aufstieg (AP5 „Töne überarbeiten“): Marimba-Arpeggio C5–E5–G5–C6–E6
// mit 75 ms Abstand – zweieinhalb Oktaven aufwärts in Dur –, darüber als
// sechstes und siebtes Glied der Kette zwei Glocken G6 (375 ms) dann C7
// (450 ms, der höchste Ton des Erfolgs) mit Glitzer, darunter ein C-Dur-Pad
// (C3, C4, E4, G4), das mit 160 ms anschwillt, unter allem liegt und ab 1,1 s
// ausklingt. Roh (ohne Pegelstufe) über die volle Dateidauer: Die Töne klingen
// weiter, die 60-ms-Ausblendung der Pegelstufe beendet die Datei weich. Ein
// eigener Zufallsgenerator mit festem Seed je Aufruf: Die fünf Anschläge
// unterscheiden sich im Rauschen, der Lauf bleibt deterministisch. Der
// Glitzer liegt [levelupGlitzerAnteilDb] unter dem Effektivwert des Arpeggios.
Float64List baueLevelup() {
  final n = anzahlSamples(levelupDauer);
  final abstand = anzahlSamples(levelupArpeggioAbstand);
  final rng = Rng(klangSeed);
  final x = Float64List(n);
  for (var i = 0; i < levelupArpeggioHz.length; i++) {
    addiereAn(
      x,
      marimba(levelupArpeggioHz[i], n - i * abstand, rng: rng),
      i * abstand,
    );
  }
  // Glocken: nächstes und übernächstes Glied nach E6 (300 ms) – 375 und
  // 450 ms –, was über das Dateiende hinausginge, wird abgeschnitten.
  final glockenStart =
      anzahlSamples(levelupArpeggioAbstand) * levelupArpeggioHz.length;
  // Glitzer ab der ersten Glocke, sehr leise unter dem Effektivwert des
  // Arpeggios (vor Pad und Glocken).
  final glitzerPegel = rms(x, 0, glockenStart) * dB(levelupGlitzerAnteilDb);
  for (var i = 0; i < levelupGlockenHz.length; i++) {
    addiereAn(
      x,
      glocke(levelupGlockenHz[i], n - glockenStart - i * abstand),
      glockenStart + i * abstand,
      faktor: levelupGlockenAmplitude[i],
    );
  }
  addiereAn(x, pad(levelupPadStimmen, n, amplitude: levelupPadAmplitude), 0);
  addiereAn(
    x,
    glitzer(n - glockenStart, rng: rng),
    glockenStart,
    faktor: glitzerPegel,
  );
  return x;
}

// ─── Erzeugung ──────────────────────────────────────────────────────────────

/// Erzeugt alle fünf Effekte, schreibt sie nach [verzeichnis] und liefert die
/// geschriebenen Bytes (für Tests: zwei Läufe müssen identisch sein).
Map<String, Uint8List> erzeugeAlle(Directory verzeichnis) {
  final effekte = <String, Float64List>{
    'klick.wav': pegelstufe(baueKlick(), klickSpitzeDbFs),
    'muenze.wav': pegelstufe(
      baueMuenze(),
      muenzeSpitzeDbFs,
      hallAnteil: muenzeHallAnteil,
    ),
    'erfolg.wav': pegelstufe(
      baueErfolg(),
      erfolgSpitzeDbFs,
      hallAnteil: erfolgHallAnteil,
    ),
    'hinweis.wav': pegelstufe(
      baueHinweis(),
      hinweisSpitzeDbFs,
      hallAnteil: hinweisHallAnteil,
    ),
    'levelup.wav': pegelstufe(
      baueLevelup(),
      levelupSpitzeDbFs,
      hallAnteil: levelupHallAnteil,
    ),
  };
  final geschrieben = <String, Uint8List>{};
  for (final eintrag in effekte.entries) {
    geschrieben[eintrag.key] = wavSchreiben(
      '${verzeichnis.path}/${eintrag.key}',
      eintrag.value,
    );
  }
  return geschrieben;
}

Directory _zielVerzeichnis() {
  // `dart run` startet im Projektwurzel; wenn dort ein pubspec.yaml liegt,
  // ist das der zuverlässige Anhaltspunkt. Andernfalls (z. B. Snapshot-Lauf)
  // fällt die Suche vom Skriptpfad aus zurück: tools/ → Projektwurzel.
  final hier = Directory.current;
  if (File('${hier.path}/pubspec.yaml').existsSync()) return hier;
  return File.fromUri(Platform.script).parent.parent;
}

void main() {
  final verzeichnis = Directory('${_zielVerzeichnis().path}/assets/sounds')
    ..createSync(recursive: true);
  final dateien = erzeugeAlle(verzeichnis);
  for (final eintrag in dateien.entries) {
    stdout.writeln(
      '${verzeichnis.path}/${eintrag.key} '
      '(${(eintrag.value.length - 44) ~/ 2} Samples)',
    );
  }
}

// ─── WAV-Datei (44-Byte-Header + PCM 16 bit mono) ──────────────────────────

/// Schreibt [samples] als WAV: Rundung Richtung Null und Clamping auf int16.
Uint8List wavBytes(Float64List samples) {
  final bytes = Uint8List(44 + samples.length * 2);
  final dataView = ByteData.view(bytes.buffer);

  void text(int offset, String wert) {
    for (var i = 0; i < wert.length; i++) {
      bytes[offset + i] = wert.codeUnitAt(i);
    }
  }

  text(0, 'RIFF');
  dataView.setUint32(4, 36 + samples.length * 2, Endian.little);
  text(8, 'WAVE');
  text(12, 'fmt ');
  dataView.setUint32(16, 16, Endian.little); // PCM-Blockgröße
  dataView.setUint16(20, 1, Endian.little); // PCM
  dataView.setUint16(22, 1, Endian.little); // mono
  dataView.setUint32(24, sampleRate, Endian.little);
  dataView.setUint32(28, sampleRate * 2, Endian.little); // Bytes pro Sekunde
  dataView.setUint16(32, 2, Endian.little); // Bytes pro Sample
  dataView.setUint16(34, 16, Endian.little); // Bits pro Sample
  text(36, 'data');
  dataView.setUint32(40, samples.length * 2, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    final wert = (samples[i] * 32767).truncate();
    dataView.setInt16(44 + i * 2, wert.clamp(-32768, 32767), Endian.little);
  }
  return bytes;
}

/// Schreibt [samples] als WAV-Datei und liefert die geschriebenen Bytes.
Uint8List wavSchreiben(String pfad, Float64List samples) {
  final bytes = wavBytes(samples);
  File(pfad).writeAsBytesSync(bytes);
  return bytes;
}
