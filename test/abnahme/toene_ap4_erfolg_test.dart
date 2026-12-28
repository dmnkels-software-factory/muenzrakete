import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/core/services/asset_sound.dart';
import 'package:muenzrakete/core/services/sound.dart';

import 'helfer/klangerzeugung.dart';
import 'helfer/ton_bild.dart';
import 'helfer/wav_analyse.dart';
import 'helfer/wav_spektrum.dart';

/// Abnahme „Töne überarbeiten“ – AP4: Erfolg als Marimba-Arpeggio mit Glocke
/// und Glitzer (AK4.1–AK4.5).
///
/// Gespielter Ablauf wie ein Kind ihn erlebt: Es löst ein Puzzle → die
/// „Geschafft!“-Feier beginnt → die App spielt `SoundEffekt.erfolg` →
/// `AssetSoundService` nimmt dazu `sounds/erfolg.wav` – genau die Datei, die
/// `dart run tools/gen_sounds.dart` erzeugt. Der Test lässt das Skript laufen,
/// prüft, dass diese Datei ausgeliefert wird, und misst sie aus: 1,1 s,
/// Spitze −8 dB, Marimba-Arpeggio C5-E5-G5-C6 im Abstand von 70 ms, am Ende
/// Glocke und Glitzer, weicher Ausklang über die letzten 60 ms ohne
/// Knacksen. Danach prüft er, dass die vier bis hier überarbeiteten Effekte
/// nur Dur-Töne enthalten. Die Auswertung geschieht in reinem Dart (ffmpeg
/// ist auf dem Runner nicht garantiert vorhanden).
///
/// Messvorschrift aus der Spezifikation (Anforderung 3 und 4, Klangvorgabe),
/// nicht aus dem Skript:
/// - „Marimba“ heißt Grundton plus inharmonische Teiltöne bei 3,93 und 9,2
///   fach, obere Teiltöne klingen schneller ab, dazu ein 4-ms-Rauschimpuls
///   als Anschlag – ein Sinuston (oder ein Ton mit harmonischen Obertönen)
///   hätte bei 3,93 × und 9,2 × nichts.
/// - „Arpeggio mit 70 ms Abstand“ wird über die Einsatz-Zeitpunkte der vier
///   Grundton-Bänder gemessen (Hüllkurve je Band, Halb-Plateau-Durchgang).
/// - „Glocke“ heißt FM-Klang mit Verhältnis 3,0–3,5 und Modulationsindex
///   1,1–2,0 (Klangvorgabe): erste Nebensysteme bei 2–2,5-fach und 4–4,5-fach
///   der Trägerfrequenz, jedes mindestens halb so stark wie der Träger; ein
///   Sinuston hätte dort nichts. Die Tonhöhe der Glocke nennt die Spezifikation
///   nicht – gesucht wird sie am Ende der Datei.
/// - „Glitzer“ heißt Rauschen über 7 kHz, flimmert mit 23 Hz, sehr leise:
///   gemessen wird der Anteil des Bandes über 7 kHz am Ende gegen das
///   Arpeggio und die 23-Hz-Periodik der Hüllkurve dieses Bandes. „Sehr
///   leise“ hat keine Zahl; der Owner hört den Pegel (AK5.5).
/// - „Dur-Töne, keine Moll-Töne“: Der stärkste Grundton jeder Datei liegt
///   auf einem Halbton der C-Dur-Tonleiter, und in den Moll-Klassen Es, As
///   und B (die Töne, die C-Moll von C-Dur unterscheiden) steht in keiner
///   Datei ein lokales Maximum über −20 dB unter dem stärksten Grundton.
///   Beim Klick ist der Gleiten des Pops (1100 → 520 Hz) kein Ton, sondern
///   der Übergang zum gehaltenen C5 – gemessen wird der gehaltene Anteil.

/// Arpeggio aus der Klangvorgabe: C5-E5-G5-C6 (gleichstufig, a′ = 440 Hz).
const List<double> arpeggioHz = [523.25, 659.25, 783.99, 1046.5];
const List<String> arpeggioNamen = ['C5', 'E5', 'G5', 'C6'];

/// Abstand der Arpeggiotöne (Klangvorgabe) und Toleranz (AK4.3).
const double arpeggioAbstandMs = 70;
const double abstandToleranzMs = 10;

/// Teiltöne der Marimba laut Spezifikation (Anforderung 3).
const double teilton1Faktor = 3.93;
const double teilton2Faktor = 9.2;

/// Relativer Suchbereich für einen Grundton; das Maximum muss innerhalb
/// von ±3 % um den Vorgabewert liegen, Teiltöne auf ±1 % ihrer Vorgabe – ein
/// harmonischer Oberton (4 × statt 3,93 ×, 9 × statt 9,2 ×) läge außerhalb.
const double suchbereich = 0.10;
const double toleranz = 0.03;
const double teiltonToleranz = 0.01;

/// AK4.1: `erfolg` dauert 1,1 s ±20 ms als PCM-16-Bit-mono-Datei.
void pruefeDauer(Wav erfolg) {
  expect(
    erfolg.dauerSekunden,
    closeTo(1.1, 0.020),
    reason:
        'AK4.1: erfolg dauert 1,1 s ±20 ms (gemessen '
        '${(erfolg.dauerSekunden * 1000).toStringAsFixed(1)} ms bei '
        '${erfolg.samples.length} Samples).',
  );
  expect(
    erfolg.istPcm16Mono,
    isTrue,
    reason:
        'AK4.1: erfolg.wav ist PCM 16 Bit mono (WAV-Format unverändert; Tag '
        '${erfolg.format}, ${erfolg.bits} Bit, ${erfolg.kanaele} Kanäle).',
  );
  expect(
    erfolg.sampleRate,
    44100,
    reason: 'AK4.1: erfolg.wav ist 44,1 kHz (Format laut Spezifikation).',
  );
}

/// AK4.2: Spitze zwischen −10 und −8 dB.
void pruefeSpitze(Wav erfolg) {
  final spitze = erfolg.spitzeDbFs;
  expect(
    spitze,
    inInclusiveRange(-10, -8),
    reason:
        'AK4.2: Spitze −8 dB, zwischen −10 und −8 dB (gemessen '
        '${spitze.toStringAsFixed(2)} dBFS).',
  );
}

/// AK4.3: Die vier Grundtöne C5, E5, G5, C6 sind nacheinander zu hören –
/// jeder ist das stärkste Maximum seines Frequenzfensters in seinem eigenen
/// Zeitfenster und fehlt vor seinem Einsatz.
void pruefeArpeggioToene(Wav erfolg) {
  for (var i = 0; i < arpeggioHz.length; i++) {
    final f = arpeggioHz[i];
    final name = arpeggioNamen[i];
    final einsatzMs = arpeggioAbstandMs * i;
    // Eigenes Fenster: 10–60 ms nach dem Einsatz (nur dieser Ton ist neu
    // dazugekommen; die vorherigen klingen in anderen Bändern weiter).
    final von = (einsatzMs + 10) / 1000, bis = (einsatzMs + 60) / 1000;
    final maximum = erfolg.dftMaximum(
      von,
      bis,
      fMinHz: f * (1 - suchbereich),
      fMaxHz: f * (1 + suchbereich),
      schrittHz: 0.5,
    );
    expect(
      maximum,
      inInclusiveRange(f * (1 - toleranz), f * (1 + toleranz)),
      reason:
          'AK4.3: Arpeggioton ${i + 1} ist $name, ca. ${f.toStringAsFixed(1)} Hz '
          '±3 % (stärkstes Maximum im Fenster ${(von * 1000).toStringAsFixed(0)}–'
          '${(bis * 1000).toStringAsFixed(0)} ms bei $maximum Hz).',
    );
    final amplitude = erfolg.dftAmplitude(von, bis, maximum);
    final leer = math.max(
      erfolg.dftAmplitude(von, bis, f * (1 - suchbereich)),
      erfolg.dftAmplitude(von, bis, f * (1 + suchbereich)),
    );
    expect(
      amplitude,
      greaterThan(leer * 10),
      reason:
          'AK4.3: $name ist eine deutliche Komponente (Amplitude $amplitude '
          'gegen leere Bänder bei ±10 %: $leer).',
    );

    if (i == 0) continue;
    // Vor dem Einsatz (frühestens 20 ms davor) fehlt der Ton: das Arpeggio
    // setzt ihn später, er klingt nicht von Anfang an.
    final vorher = erfolg.dftAmplitude(0, (einsatzMs - 20) / 1000, maximum);
    expect(
      vorher,
      lessThan(amplitude * 0.1),
      reason:
          'AK4.3: $name setzt nicht von Anfang an ein (Amplitude 0–'
          '${(einsatzMs - 20).toStringAsFixed(0)} ms: $vorher gegen '
          '${(von * 1000).toStringAsFixed(0)}–${(bis * 1000).toStringAsFixed(0)} '
          'ms: $amplitude) – er ist ein späterer Anschlag im Arpeggio.',
    );
  }
}

/// AK4.3: Einsatz der vier Grundtöne über ihre Bandhüllkurve (zentriertes
/// Hann-Fenster): Halb-Plateau-Durchgang = Einsatz. C5 und E5 liegen nur
/// 136 Hz auseinander – kurze Fenster trennen die Bänder nicht, deshalb 16
/// und 24 ms; das Ergebnis muss in beiden übereinstimmen. Liefert die
/// Einsatz-Zeitpunkte des 16-ms-Fensters.
List<double> pruefeArpeggioAbstand(Wav erfolg) {
  final einsaetze = <double>[];
  for (final fensterMs in const [16.0, 24.0]) {
    final jeFenster = <double>[];
    for (final f in arpeggioHz) {
      jeFenster.add(erfolg.einsatzMs(f, fensterMs: fensterMs, bisMs: 280));
    }
    expect(
      jeFenster.first,
      lessThanOrEqualTo(10),
      reason:
          'AK4.3: Der erste Ton (C5) setzt zu Dateibeginn ein, der Erfolg '
          'beginnt nicht mit Stille (Fenster ${fensterMs.toStringAsFixed(0)} ms; '
          'gemessen ${jeFenster.first.toStringAsFixed(1)} ms).',
    );
    for (var i = 1; i < arpeggioHz.length; i++) {
      final abstand = jeFenster[i] - jeFenster[i - 1];
      expect(
        abstand,
        closeTo(arpeggioAbstandMs, abstandToleranzMs),
        reason:
            'AK4.3: Abstand ${arpeggioNamen[i - 1]} → ${arpeggioNamen[i]} '
            '$arpeggioAbstandMs ms ±$abstandToleranzMs ms (Fenster '
            '${fensterMs.toStringAsFixed(0)} ms; Einsätze '
            '${jeFenster.map((e) => e.toStringAsFixed(1)).join(' / ')} ms, '
            'Abstand ${abstand.toStringAsFixed(1)} ms).',
      );
    }
    if (fensterMs == 16.0) einsaetze.addAll(jeFenster);
  }
  return einsaetze;
}

/// AK4.3: Die Arpeggiotöne klingen nach Marimba – C5 allein am Anfang mit
/// Teiltönen bei 3,93 × und 9,2 ×, E5 mit schneller abklingenden Teiltönen,
/// dazu der Rausch-Anschlag – nicht nach Sinuston.
void pruefeMarimbaCharakter(Wav erfolg) {
  const c5 = 523.25, e5 = 659.25;

  // C5 im Fenster vor dem frühestmöglichen zweiten Anschlag (70 − 10 ms).
  const ersteBis = 0.060;
  final teilton1 = erfolg.dftMaximum(
    0,
    ersteBis,
    fMinHz: c5 * 3.5,
    fMaxHz: c5 * 4.5,
    schrittHz: 0.5,
  );
  expect(
    teilton1,
    closeTo(c5 * teilton1Faktor, c5 * teilton1Faktor * teiltonToleranz),
    reason:
        'AK4.3: C5 ist ein Marimba-Ton – erster Teilton bei 3,93 × (gemessen '
        '$teilton1 Hz = ${(teilton1 / c5).toStringAsFixed(3)} ×; ein '
        'harmonischer Oberton läge bei 4,000 ×).',
  );
  final teilton2 = erfolg.dftMaximum(
    0,
    ersteBis,
    fMinHz: c5 * 8.5,
    fMaxHz: c5 * 10.0,
    schrittHz: 1,
  );
  expect(
    teilton2,
    closeTo(c5 * teilton2Faktor, c5 * teilton2Faktor * teiltonToleranz),
    reason:
        'AK4.3: C5 ist ein Marimba-Ton – zweiter Teilton bei 9,2 × (gemessen '
        '$teilton2 Hz = ${(teilton2 / c5).toStringAsFixed(3)} ×; ein '
        'harmonischer Oberton läge bei 9,000 ×).',
  );
  final teilton1Amplitude = erfolg.dftAmplitude(0, ersteBis, teilton1);
  final teilton2Amplitude = erfolg.dftAmplitude(0, ersteBis, teilton2);
  var leer = 0.0;
  for (final k in const [3, 5, 6, 7, 8, 10]) {
    leer = math.max(leer, erfolg.dftAmplitude(0, ersteBis, c5 * k));
  }
  expect(
    teilton1Amplitude,
    greaterThan(leer * 20),
    reason:
        'AK4.3: C5 hat den Teilton 3,93 × deutlich (Amplitude '
        '$teilton1Amplitude gegen leere harmonische Bänder $leer).',
  );
  expect(
    teilton2Amplitude,
    greaterThan(leer * 20),
    reason:
        'AK4.3: C5 hat den Teilton 9,2 × deutlich (Amplitude '
        '$teilton2Amplitude gegen leere harmonische Bänder $leer).',
  );

  // E5 (Einsatz 70 ms): Obere Teiltöne klingen schneller ab als der Grundton
  // – ihr Anteil am Grundton fällt vom frühen zum späten Fenster deutlich.
  // Fenster nach dem Einsatz, weit weg von den Teiltönen der anderen Töne
  // und den Glocken-Nebensystemen am Ende.
  const fruehVon = 0.075, fruehBis = 0.125, spaetVon = 0.250, spaetBis = 0.350;
  final grundFrueh = erfolg.dftAmplitude(fruehVon, fruehBis, e5);
  final grundSpaet = erfolg.dftAmplitude(spaetVon, spaetBis, e5);
  final anteil1Frueh =
      erfolg.dftAmplitude(fruehVon, fruehBis, e5 * teilton1Faktor) / grundFrueh;
  final anteil1Spaet =
      erfolg.dftAmplitude(spaetVon, spaetBis, e5 * teilton1Faktor) / grundSpaet;
  final anteil2Frueh =
      erfolg.dftAmplitude(fruehVon, fruehBis, e5 * teilton2Faktor) / grundFrueh;
  final anteil2Spaet =
      erfolg.dftAmplitude(spaetVon, spaetBis, e5 * teilton2Faktor) / grundSpaet;
  expect(
    anteil1Spaet,
    lessThan(anteil1Frueh * 0.7),
    reason:
        'AK4.3: Der Teilton 3,93 × von E5 klingt schneller ab als der '
        'Grundton (Anteil früh ${anteil1Frueh.toStringAsFixed(3)} → spät '
        '${anteil1Spaet.toStringAsFixed(3)}).',
  );
  expect(
    anteil2Spaet,
    lessThan(anteil2Frueh * 0.7),
    reason:
        'AK4.3: Der Teilton 9,2 × von E5 klingt schneller ab als der '
        'Grundton (Anteil früh ${anteil2Frueh.toStringAsFixed(3)} → spät '
        '${anteil2Spaet.toStringAsFixed(3)}).',
  );
  expect(
    grundSpaet,
    lessThan(grundFrueh * 0.7),
    reason:
        'AK4.3: E5 klingt ab (Grundton früh $grundFrueh → spät $grundSpaet) '
        '– Marimba, kein gehaltener Organ-Ton.',
  );

  // Anschlag: 4-ms-Rauschimpuls (Tiefpass 3,5 kHz) am Beginn von C5 –
  // messbar in einem Band, das weder Grundton noch Teiltöne belegen (2,6 kHz,
  // zwischen 3,93 × = 2,06 kHz und 9,2 × = 4,81 kHz): nur in den ersten
  // Millisekunden Energie, danach nicht mehr.
  const bandHz = 2600.0;
  final anschlag = erfolg.dftAmplitude(0, 0.006, bandHz);
  final danach = math.max(
    erfolg.dftAmplitude(0.030, 0.036, bandHz),
    erfolg.dftAmplitude(0.050, 0.056, bandHz),
  );
  expect(
    anschlag,
    greaterThan(danach * 3),
    reason:
        'AK4.3: Der Marimba-Anschlag von C5 ist ein kurzer Rauschimpuls (Band '
        '2,6 kHz, 0–6 ms: $anschlag gegen 30–36 und 50–56 ms: $danach).',
  );
}

/// AK4.3: Am Ende eine Glocke – FM-Klang (Verhältnis 3,0–3,5, Index 1,1–2,0
/// nach Klangvorgabe): Der Träger ist unter den stärksten Maxima am Ende
/// (300–400 ms) derjenige mit Nebensystemen bei 2–2,5 × und 4–4,5 ×, jedes
/// mindestens halb so stark wie er; vor dem Arpeggio-Ende (0–200 ms) fehlt
/// er. Liefert Trägerfrequenz und Modulationsverhältnis.
({double traegerHz, double verhaeltnis}) pruefeGlocke(Wav erfolg) {
  const von = 0.300, bis = 0.400;
  const fMin = 1000.0, fMax = 19000.0, schritt = 2.0;
  final spektrum = dftSpektrum(
    erfolg,
    vonSekunden: von,
    bisSekunden: bis,
    fMinHz: fMin,
    fMaxHz: fMax,
    schrittHz: schritt,
  );
  final kandidaten = lokaleMaxima(spektrum)
      .map((i) => frequenzVon(i, fMin, schritt))
      .where((f) => f <= 4200)
      .toList();
  expect(
    kandidaten,
    isNotEmpty,
    reason: 'AK4.3: Am Ende (300–400 ms) ist ein tonaler Klang vorhanden.',
  );
  double? traeger, verhaeltnis;
  double? oberesNebensystem, unteresNebensystem;
  final berichte = <String>[];
  for (final f in kandidaten.take(6)) {
    final a = erfolg.dftAmplitude(von, bis, f);
    final oben = maximumImBand(
      spektrum,
      fMinHz: fMin,
      schrittHz: schritt,
      fVonHz: 4.0 * f,
      fBisHz: 4.5 * f,
    );
    final unten = maximumImBand(
      spektrum,
      fMinHz: fMin,
      schrittHz: schritt,
      fVonHz: 2.0 * f,
      fBisHz: 2.5 * f,
    );
    berichte.add(
      '${f.toStringAsFixed(0)} Hz: Träger ${a.toStringAsFixed(1)}, oben '
      '${(oben / a).toStringAsFixed(2)} ×, unten '
      '${(unten / a).toStringAsFixed(2)} ×',
    );
    if (oben >= 0.5 * a && unten >= 0.5 * a) {
      traeger = f;
      oberesNebensystem = erfolg.dftMaximum(
        von,
        bis,
        fMinHz: 4.0 * f,
        fMaxHz: 4.5 * f,
        schrittHz: 2,
      );
      unteresNebensystem = erfolg.dftMaximum(
        von,
        bis,
        fMinHz: 2.0 * f,
        fMaxHz: 2.5 * f,
        schrittHz: 2,
      );
      // Oberes Nebensystem bei (1 + r) · f, unteres bei (r − 1) · f.
      verhaeltnis = (oberesNebensystem / f + unteresNebensystem / f) / 2;
      break;
    }
  }
  expect(
    traeger,
    isNotNull,
    reason:
        'AK4.3: Am Ende klingt eine Glocke (FM-Klang mit Nebensystemen bei '
        '2–2,5 × und 4–4,5 × des Trägers, jedes ≥ 0,5 × Träger – ein '
        'Sinuston hätte dort nichts). Geprüfte Kandidaten 300–400 ms: '
        '${berichte.join('; ')}.',
  );
  final f = traeger!;
  final frueh = erfolg.dftAmplitude(0, 0.200, f);
  final ende = erfolg.dftAmplitude(von, bis, f);
  expect(
    ende,
    greaterThan(frueh * 10),
    reason:
        'AK4.3: Die Glocke ($f Hz) klingt am Ende, nicht von Anfang an '
        '(Amplitude 0–200 ms: $frueh gegen 300–400 ms: $ende).',
  );
  // Bild für die Owner-Übersicht (kein Kriterium, darf nicht scheitern):
  // Wellenform und Spektrogramm bis 12 kHz mit den Arpeggiotönen, der
  // Glocke und ihrem unteren Nebensystem, dazu eines bis 22 kHz für den
  // Glitzer.
  try {
    final ordner = Directory('${projektWurzel().path}/build/abnahme-bilder')
      ..createSync(recursive: true);
    File('${ordner.path}/toene-ap4-erfolg-spektrogramm.png').writeAsBytesSync(
      tonBild(
        erfolg,
        markierteFrequenzen: [...arpeggioHz, f, 2.2 * f],
        fMaxHz: 6000,
      ),
    );
    File(
      '${ordner.path}/toene-ap4-erfolg-spektrogramm-hoch.png',
    ).writeAsBytesSync(
      tonBild(
        erfolg,
        markierteFrequenzen: [7000, 4.2 * f, 7.4 * f],
        fMaxHz: 22000,
      ),
    );
  } on Object {
    // Bild ist optional.
  }
  return (traegerHz: f, verhaeltnis: verhaeltnis!);
}

/// AK4.3: Glitzer am Ende – Rauschen über 7 kHz (Anteil messbar, weit über
/// dem des Arpeggios) –, das mit 23 Hz flimmert. Die Hüllkurve des Bandes
/// wird über acht schmale Bänder zwischen 10 und 21 kHz gemessen, die
/// fern der Glocken-Nebensysteme liegen, damit nur das Rauschen zählt.
void pruefeGlitzer(
  Wav erfolg, {
  required double glockeTraegerHz,
  required double glockeVerhaeltnis,
}) {
  // Anteil über 7 kHz (7,2–21,5 kHz gegen 0,3–7 kHz) am Ende gegen im
  // Arpeggio (0–210 ms): Rauschen über 7 kHz ist „messbar“, wenn es am Ende
  // deutlich mehr als im Arpeggio ausmacht.
  double anteil(double von, double bis) {
    const fMin = 300.0, fMax = 21500.0, schritt = 50.0;
    final s = dftSpektrum(
      erfolg,
      vonSekunden: von,
      bisSekunden: bis,
      fMinHz: fMin,
      fMaxHz: fMax,
      schrittHz: schritt,
    );
    var hoch = 0.0, tief = 0.0;
    for (var i = 0; i < s.length; i++) {
      final f = frequenzVon(i, fMin, schritt);
      if (f >= 7200) {
        hoch += s[i] * s[i];
      } else if (f <= 7000) {
        tief += s[i] * s[i];
      }
    }
    return hoch / tief;
  }

  final imArpeggio = anteil(0, 0.210);
  final amEnde = anteil(0.280, 0.700);
  expect(
    amEnde,
    greaterThanOrEqualTo(0.02),
    reason:
        'AK4.3: Am Ende ist der Anteil über 7 kHz messbar (Energie 7,2–21,5 kHz '
        'gegen 0,3–7 kHz, 280–700 ms: ${amEnde.toStringAsFixed(3)}).',
  );
  expect(
    amEnde,
    greaterThan(imArpeggio * 3),
    reason:
        'AK4.3: Der Anteil über 7 kHz ist am Ende weit höher als im Arpeggio '
        '(280–700 ms: ${amEnde.toStringAsFixed(3)} gegen 0–210 ms: '
        '${imArpeggio.toStringAsFixed(3)}) – das Glitzer-Rauschen setzt am Ende '
        'ein.',
  );
  // „Sehr leise“ (Klangvorgabe) hat keine Zahl – aber ein Rauschen, das mehr
  // als die Hälfte der Energie am Ende ausmacht, wäre kein Glitzer.
  expect(
    amEnde,
    lessThan(0.5),
    reason:
        'AK4.3: Der Glitzer ist leise beigemischt (Anteil über 7 kHz am Ende '
        '${amEnde.toStringAsFixed(3)}).',
  );

  // Flimmern mit 23 Hz: Hüllkurve des Rauschens über 10 kHz in 10-ms-Fenstern
  // (Hop 1 ms) über 280–1040 ms; ihr Spektrum hat sein Maximum bei 23 Hz.
  final verboten = <double>[];
  for (var k = 1; k <= 5; k++) {
    verboten.add((1 + glockeVerhaeltnis * k) * glockeTraegerHz);
    verboten.add((glockeVerhaeltnis * k - 1).abs() * glockeTraegerHz);
  }

  bool frei(double f) => verboten.every((b) => (f - b).abs() > 300);
  final baender = <double>[
    for (var f = 10000.0; f <= 21000.0; f += 300)
      if (frei(f)) f,
  ];
  expect(
    baender.length,
    greaterThanOrEqualTo(4),
    reason:
        'AK4.3: Auswertbar – mindestens vier Rausch-Bänder zwischen den '
        'Nebensystemen der Glocke (Glocke $glockeTraegerHz Hz).',
  );
  final auswahl = <double>[
    for (var i = 0; i < 8; i++)
      baender[(i * baender.length ~/ 8).clamp(0, baender.length - 1)],
  ];
  const fensterMs = 10.0, hopMs = 1.0;
  final huelle = <double>[];
  for (var ms = 280.0; ms + fensterMs <= 1040; ms += hopMs) {
    var summe = 0.0;
    for (final f in auswahl) {
      summe += erfolg.dftAmplitude(ms / 1000, (ms + fensterMs) / 1000, f);
    }
    huelle.add(summe / auswahl.length);
  }
  final n = huelle.length;
  final mittel = huelle.reduce((a, b) => a + b) / n;
  var besteF = 0.0, besteA = 0.0, daneben = 0.0;
  final zeilen = <String>[];
  for (var f = 5.0; f <= 60; f += 0.5) {
    var re = 0.0, im = 0.0;
    for (var j = 0; j < n; j++) {
      final t = j * hopMs / 1000;
      re += (huelle[j] - mittel) * math.cos(2 * math.pi * f * t);
      im -= (huelle[j] - mittel) * math.sin(2 * math.pi * f * t);
    }
    final a = 2 * math.sqrt(re * re + im * im) / n;
    if (a > besteA) {
      besteA = a;
      besteF = f;
    }
    if ((f - 23).abs() > 3 && a > daneben) daneben = a;
    if (a / mittel > 0.15) zeilen.add('${f.toStringAsFixed(1)}:${(a / mittel).toStringAsFixed(2)}');
  }
  expect(
    besteF,
    closeTo(23, 1.5),
    reason:
        'AK4.3: Das Glitzer-Rauschen flimmert mit 23 Hz (Maximum der '
        'Hüllkurve bei $besteF Hz, ${ (besteA / mittel).toStringAsFixed(2)} vom '
        'Mittel; übrige Maxima: ${zeilen.join(' ')}).',
  );
  expect(
    besteA / mittel,
    greaterThanOrEqualTo(0.3),
    reason:
        'AK4.3: Das Flimmern mit 23 Hz ist deutlich (${(besteA / mittel).toStringAsFixed(2)} '
        'vom Mittel der Hüllkurve).',
  );
  expect(
    daneben,
    lessThan(besteA * 0.5),
    reason:
        'AK4.3: Die Hüllkurve des Rauschens hat nur eine Periodik – 23 Hz '
        '(stärkstes übriges Maximum ${ (daneben / mittel).toStringAsFixed(2)} vom '
        'Mittel gegen ${(besteA / mittel).toStringAsFixed(2)}).',
  );
}

/// AK4.4: Ausklang über die letzten 60 ms, kein Knacksen (Spezifikation
/// Anforderung 6).
void pruefeAusklang(Wav erfolg) {
  final dauer = erfolg.dauerSekunden;

  // Vor der Ausblendung klingt der Erfolg noch – nur so kann man von einem
  // Ausklang sprechen (kein stilles Dateiende).
  final vorRampenStart = erfolg.fensterPeakDbFs(dauer - 0.120, dauer - 0.060);
  expect(
    vorRampenStart,
    greaterThan(-40),
    reason:
        'AK4.4: 60–120 ms vor dem Ende ist der Klang noch hörbar '
        '(${vorRampenStart.toStringAsFixed(1)} dBFS).',
  );

  // 5-ms-Fenster-Peaks über die letzten 60 ms: fallen monoton.
  final fenster = <double>[];
  for (var ms = 60; ms >= 5; ms -= 5) {
    fenster.add(
      erfolg.fensterPeakDbFs(dauer - ms / 1000, dauer - (ms - 5) / 1000),
    );
  }
  final werte = fenster.map((f) => f.toStringAsFixed(1)).join(', ');
  for (var i = 1; i < fenster.length; i++) {
    expect(
      fenster[i],
      lessThanOrEqualTo(fenster[i - 1] + 1.0),
      reason: 'AK4.4: Ausblendrampe fällt über die letzten 60 ms '
          '(Fenster-Peaks: $werte dBFS).',
    );
  }
  // Die Rampe umfasst die ganzen 60 ms, nicht nur ein kurzes Ende.
  expect(
    fenster.first - fenster[fenster.length - 2],
    greaterThanOrEqualTo(25),
    reason:
        'AK4.4: Von Beginn der Ausblendung bis kurz vor dem Ende fällt der '
        'Pegel um mindestens 25 dB (${fenster.first.toStringAsFixed(1)} → '
        '${fenster[fenster.length - 2].toStringAsFixed(1)} dBFS).',
  );

  // Spezifikation Anforderung 6: Peak der letzten 5 ms unter −50 dBFS.
  final letzte5 = erfolg.fensterPeakDbFs(dauer - 0.005, dauer);
  expect(
    letzte5,
    lessThan(-50),
    reason:
        'AK4.4: Peak der letzten 5 ms unter −50 dBFS (gemessen '
        '${letzte5.toStringAsFixed(1)} dBFS).',
  );
  expect(
    erfolg.samples.last.abs(),
    lessThanOrEqualTo(1),
    reason:
        'AK4.4: Die Datei endet nahe null, kein hörbarer Abbruch (letztes '
        'Sample ${erfolg.samples.last}).',
  );
}

/// AK4.5: Eine Datei besteht aus Dur-Tönen – der stärkste Grundton (250–4500
/// Hz) liegt auf einem Halbton der C-Dur-Tonleiter, und in den Moll-Klassen
/// Es, As, B steht kein lokales Maximum über −20 dB unter ihm.
void pruefeDur(Wav wav, {required String name, required double von, required double bis}) {
  const fMin = 250.0, fMax = 4500.0, schritt = 2.0;
  final spektrum = dftSpektrum(
    wav,
    vonSekunden: von,
    bisSekunden: bis,
    fMinHz: fMin,
    fMaxHz: fMax,
    schrittHz: schritt,
  );
  final maxima = lokaleMaxima(spektrum);
  final staerkster = frequenzVon(maxima.first, fMin, schritt);
  final staerksteAmplitude = spektrum[maxima.first];
  final cents = centsVomNaechstenHalbton(staerkster);
  expect(
    cents.abs(),
    lessThanOrEqualTo(50),
    reason:
        'AK4.5: Der stärkste Ton von $name (${staerkster.toStringAsFixed(1)} Hz) '
        'liegt auf einem Halbton (${cents.toStringAsFixed(0)} Cents von '
        '${notenName(staerkster)}).',
  );
  expect(
    durKlassen.contains(midiVonHz(staerkster).round() % 12),
    isTrue,
    reason:
        'AK4.5: Der stärkste Ton von $name ist ein Dur-Ton '
        '(${notenName(staerkster)}, ${staerkster.toStringAsFixed(1)} Hz).',
  );
  for (final klasse in mollKlassen) {
    var hoechstes = 0.0;
    var bei = 0.0;
    for (final i in maxima) {
      final f = frequenzVon(i, fMin, schritt);
      final c = centsVomNaechstenHalbton(f);
      if (midiVonHz(f).round() % 12 == klasse && c.abs() <= 35 && spektrum[i] > hoechstes) {
        hoechstes = spektrum[i];
        bei = f;
      }
    }
    final abstandDb = hoechstes > 0
        ? 20 * math.log(hoechstes / staerksteAmplitude) / math.ln10
        : double.negativeInfinity;
    expect(
      hoechstes,
      lessThan(staerksteAmplitude * dB(-20)),
      reason:
          'AK4.5: In $name klingt kein Moll-Ton der Klasse ${_notenNamen[klasse]} '
          '(höchstes Maximum in dieser Klasse: ${bei.toStringAsFixed(1)} Hz auf '
          '${abstandDb.toStringAsFixed(1)} dB unter dem stärksten Ton '
          '${notenName(staerkster)}; erlaubt bis −20 dB).',
    );
  }
}

const List<String> _notenNamen = [
  'C', 'Cis', 'D', 'Es', 'E', 'F', 'Fis', 'G', 'Gis', 'A', 'B', 'H',
];

/// 10^(dB/20).
double dB(double dezibel) => math.pow(10, dezibel / 20).toDouble();

void main() {
  group('AP4 – Erfolg als Marimba-Arpeggio mit Glocke und Glitzer', () {
    late Directory ablage;
    late Wav erfolg;

    /// Träger und Modulationsverhältnis der Glocke, vom Glocke-Test gesetzt
    /// (Träger 0, solange er nicht lief).
    double glockeTraegerHz = 0;
    double glockeVerhaeltnis = 0;

    setUpAll(() async {
      ablage = await erzeugeKlaengeInAblage();
      erfolg = leseWav(
        File('${ablage.path}/assets/sounds/erfolg.wav').readAsBytesSync(),
        name: 'erfolg.wav',
      );
    });

    tearDownAll(() {
      if (ablage.existsSync()) ablage.deleteSync(recursive: true);
    });

    test(
      'dart run tools/gen_sounds.dart erzeugt erfolg.wav neu – genau die '
      'Datei, die die App nach einem gelösten Puzzle abspielt – und sie dauert '
      '1,1 s (±20 ms) (AK4.1)',
      () {
        final erzeugt = File('${ablage.path}/assets/sounds/erfolg.wav');
        expect(
          erzeugt.existsSync(),
          isTrue,
          reason: 'AK4.1: Der Skript-Lauf legt assets/sounds/erfolg.wav an.',
        );
        pruefeDauer(erfolg);

        // Was die App abspielt, ist genau das Skript-Ergebnis – die Messungen
        // unten gelten für den Klang, den das Kind hört (Anforderung 1: keine
        // Nachbearbeitung; Anforderung 7: Dateiname unverändert).
        expect(
          AssetSoundService.dateien[SoundEffekt.erfolg],
          'sounds/erfolg.wav',
          reason:
              'AK4.1: Die App spielt den Erfolg weiter als sounds/erfolg.wav – '
              'die gemessene Datei ist der Erfolg-Ton.',
        );
        final committet = File(
          '${projektWurzel().path}/assets/sounds/erfolg.wav',
        );
        expect(
          erzeugt.readAsBytesSync(),
          committet.readAsBytesSync(),
          reason:
              'Die ausgelieferte erfolg.wav ist byte-identisch mit dem '
              'Skript-Ergebnis.',
        );
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );

    test('AK4.2 hat eine Spitze von −8 dB (zwischen −10 und −8 dB)', () {
      pruefeSpitze(erfolg);
    });

    test(
      'AK4.3 ist ein Marimba-Arpeggio: C5, E5, G5 und C6 setzen '
      'nacheinander ein',
      () {
        pruefeArpeggioToene(erfolg);
        pruefeMarimbaCharakter(erfolg);
      },
    );

    test('AK4.3 Die Arpeggiotöne liegen 70 ms (±10 ms) auseinander', () {
      pruefeArpeggioAbstand(erfolg);
    });

    test('AK4.3 Am Ende klingt eine Glocke (FM-Klang)', () {
      final glocke = pruefeGlocke(erfolg);
      glockeTraegerHz = glocke.traegerHz;
      glockeVerhaeltnis = glocke.verhaeltnis;
    });

    test(
      'AK4.3 Am Ende liegt Glitzer darüber: Rauschen über 7 kHz, messbar '
      'und mit 23 Hz flimmernd',
      () {
        // Reihenfolge wie ein Lauf: erst die Glocke (liefert Träger und
        // Verhältnis für die Auswertung des Rauschens), dann der Glitzer.
        final glocke = glockeTraegerHz > 0
            ? (traegerHz: glockeTraegerHz, verhaeltnis: glockeVerhaeltnis)
            : pruefeGlocke(erfolg);
        pruefeGlitzer(
          erfolg,
          glockeTraegerHz: glocke.traegerHz,
          glockeVerhaeltnis: glocke.verhaeltnis,
        );
      },
    );

    test('AK4.4 klingt über die letzten 60 ms weich aus, kein Knacksen', () {
      pruefeAusklang(erfolg);
    });

    group('AK4.5 Nur Dur-Töne, keine Moll-Töne', () {
      test('klick: gehaltener Pop-Anteil und Marimba sind C5', () {
        // Der Gleiten des Pops (1100 → 520 Hz) ist ein Übergang, kein Ton;
        // gehalten wird das Ende des Gleitens (520 Hz ≈ C5) vom Marimba-Anteil.
        final klick = leseWav(
          File('${projektWurzel().path}/assets/sounds/klick.wav').readAsBytesSync(),
          name: 'klick.wav',
        );
        pruefeDur(klick, name: 'klick', von: 0.040, bis: klick.dauerSekunden);
      });

      test('muenze: die Glocken E7 und B7 sind Dur-Töne', () {
        final muenze = leseWav(
          File('${projektWurzel().path}/assets/sounds/muenze.wav').readAsBytesSync(),
          name: 'muenze.wav',
        );
        pruefeDur(muenze, name: 'muenze', von: 0, bis: muenze.dauerSekunden);
      });

      test('hinweis: die Marimba-Töne G4 und C5 sind Dur-Töne', () {
        final hinweis = leseWav(
          File('${projektWurzel().path}/assets/sounds/hinweis.wav').readAsBytesSync(),
          name: 'hinweis.wav',
        );
        pruefeDur(hinweis, name: 'hinweis', von: 0, bis: hinweis.dauerSekunden);
      });

      test('erfolg: das Arpeggio C5-E5-G5-C6 und die Glocke sind Dur-Töne', () {
        pruefeDur(erfolg, name: 'erfolg', von: 0, bis: erfolg.dauerSekunden);
        // Die Glocke ist der neue Ton am Ende – auch er liegt auf einem
        // Dur-Halbton.
        final traeger = glockeTraegerHz > 0
            ? glockeTraegerHz
            : pruefeGlocke(erfolg).traegerHz;
        final cents = centsVomNaechstenHalbton(traeger);
        expect(
          cents.abs(),
          lessThanOrEqualTo(50),
          reason:
              'AK4.5: Die Glocke im Erfolg (${traeger.toStringAsFixed(1)} Hz) '
              'liegt auf einem Halbton (${cents.toStringAsFixed(0)} Cents von '
              '${notenName(traeger)}).',
        );
        expect(
          durKlassen.contains(midiVonHz(traeger).round() % 12),
          isTrue,
          reason:
              'AK4.5: Die Glocke im Erfolg ist ein Dur-Ton (${notenName(traeger)}).',
        );
      });
    });
  });
}
