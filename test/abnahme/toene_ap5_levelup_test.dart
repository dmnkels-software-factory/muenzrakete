import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show Key;
import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/asset_sound.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';

import '../helfer/bild_pixels.dart';
import '../helfer/pruefgroessen.dart';
import '../ui/helpers/ui_checks.dart';
import 'helfer/klangerzeugung.dart';
import 'helfer/ton_bild.dart';
import 'helfer/wav_analyse.dart';
import 'helfer/wav_spektrum.dart';

/// Abnahme „Töne überarbeiten“ – AP5: Level-Aufstieg mit Pad, Glocken und
/// Glitzer (AK5.1–AK5.4).
///
/// Gespielter Ablauf wie ein Kind ihn erlebt: Es hat genug XP für das nächste
/// Level → die Level-Feier erscheint („Level 2!“) → die App spielt
/// `SoundEffekt.levelUp` → `AssetSoundService` nimmt dazu `sounds/levelup.wav`
/// – genau die Datei, die `dart run tools/gen_sounds.dart` erzeugt → „Weiter!“
/// beendet die Feier. Der Test spielt den Aufstieg mit der App durch, lässt
/// das Skript in einer leeren Ablage laufen, prüft, dass diese Datei
/// ausgeliefert wird, und misst sie aus: 1,6 s, Spitze −8 dB, Marimba-
/// Arpeggio C5-E5-G5-C6-E6 im Abstand von 75 ms, darunter ein getragenes
/// C-Dur-Pad, dazu Glocken (FM-Klang) und Glitzer (Rauschen über 7 kHz, mit
/// 23 Hz flimmernd, sehr leise), weicher Ausklang über die letzten 60 ms ohne
/// Knacksen. Die Auswertung geschieht in reinem Dart (ffmpeg ist auf dem
/// Runner nicht garantiert vorhanden).
///
/// Messvorschrift aus der Spezifikation (Anforderung 3 und 4, Klangvorgabe),
/// nicht aus dem Skript:
/// - „Marimba“ heißt Grundton plus inharmonische Teiltöne bei 3,93 und 9,2
///   fach, obere Teiltöne klingen schneller ab, dazu ein 4-ms-Rauschimpuls
///   als Anschlag – ein Sinuston (oder ein Ton mit harmonischen Obertönen)
///   hätte bei 3,93 × und 9,2 × nichts.
/// - „Arpeggio mit 75 ms Abstand“ wird über die Einsatz-Zeitpunkte der fünf
///   Grundton-Bänder gemessen (Hüllkurve je Band, Halb-Plateau-Durchgang).
/// - „Pad C-Dur darunter“ heißt: Töne der C-Dur-Tonart (Grundton C, Terz E,
///   Quinte G) unter dem Arpeggio – tiefer als dessen tiefsten Ton C5 und
///   leiser als die Arpeggiotöne –, die getragen werden (über Hunderte von
///   Millisekunden vorhanden, kein abklingender Anschlag). Oktavlage, Anzahl
///   der Stimmen und der genaue Anstieg nennt die Spezifikation nicht.
/// - „Glocken“ (Mehrzahl): mindestens zwei verschiedene Anschläge, jeder ein
///   FM-Klang mit Verhältnis 3,0–3,5 und Modulationsindex 1,1–2,0
///   (Klangvorgabe): erste Nebensysteme bei (r − 1)·f und (1 + r)·f, jedes
///   mindestens halb so stark wie der Träger (J₁/J₀ ≥ 0,66 im ganzen
///   Indexbereich), zweite Nebensysteme bei (2r − 1)·f und (1 + 2r)·f mit
///   mindestens 0,15 × Träger (J₂/J₀ ≥ 0,19) – ein Sinuston hätte dort
///   nichts. Tonhöhen und Zeitpunkt der Glocken nennt die Spezifikation
///   nicht – gesucht wird in mehreren Zeitfenstern über die ganze Datei.
/// - „Glitzer“ heißt Rauschen über 7 kHz, flimmert mit 23 Hz, sehr leise:
///   gemessen in Bändern, die kein Marimba-Teilton und kein Glocken-
///   Nebensystem belegt, an der 23-Hz-Periodik der Hüllkurve dieses Rauschens,
///   daran dass das Rauschen oberhalb von 10 kHz deutlich stärker ist als
///   zwischen 3 und 6 kHz (kein Breitband-Rauschen), und an seinem Anteil an
///   der Energie („sehr leise“ hat keine Zahl; den Pegel hört der Owner,
///   AK5.5).
/// - „Dur-Töne, keine Moll-Töne“ (Anforderung 5): Der stärkste Grundton liegt
///   auf einem Halbton der C-Dur-Tonleiter, die Glockenträger ebenso, und in
///   den Moll-Klassen Es, As und B steht kein lokales Maximum über −20 dB
///   unter dem stärksten Grundton.

/// Arpeggio aus der Klangvorgabe: C5-E5-G5-C6-E6 (gleichstufig, a′ = 440 Hz).
const List<double> arpeggioHz = [523.25, 659.25, 783.99, 1046.5, 1318.51];
const List<String> arpeggioNamen = ['C5', 'E5', 'G5', 'C6', 'E6'];

/// Abstand der Arpeggiotöne (Klangvorgabe) und Toleranz (AK5.3).
const double arpeggioAbstandMs = 75;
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

/// Glocke laut Klangvorgabe: Verhältnis und Modulationsindex.
const double glockeVerhaeltnisMin = 3.0;
const double glockeVerhaeltnisMax = 3.5;

/// Zeitfenster, in denen nach Glocken gesucht wird (100 ms breit): über die
/// ganze Datei verteilt, nach dem Arpeggio (0–300 ms) bis vor der
/// Ausblendung (1,54 s). Eine Glocke mit 0,4 s Ausklang ist in mindestens
/// einem davon deutlich zu hören, egal wann sie anschlägt.
const List<(double, double)> glockenFenster = [
  (0.45, 0.55),
  (0.75, 0.85),
  (1.05, 1.15),
  (1.25, 1.35),
];

/// Halbton-Klassen des C-Dur-Dreiklangs: C, E, G.
const Set<int> dreiklangKlassen = {0, 4, 7};

/// AK5.1: `levelup` dauert 1,6 s ±20 ms als PCM-16-Bit-mono-Datei von 44,1 kHz.
void pruefeDauer(Wav levelup) {
  expect(
    levelup.dauerSekunden,
    closeTo(1.6, 0.020),
    reason:
        'AK5.1: levelup dauert 1,6 s ±20 ms (gemessen '
        '${(levelup.dauerSekunden * 1000).toStringAsFixed(1)} ms bei '
        '${levelup.samples.length} Samples).',
  );
  expect(
    levelup.istPcm16Mono,
    isTrue,
    reason:
        'AK5.1: levelup.wav ist PCM 16 Bit mono (WAV-Format unverändert, '
        'Anforderung 7; Tag ${levelup.format}, ${levelup.bits} Bit, '
        '${levelup.kanaele} Kanäle).',
  );
  expect(
    levelup.sampleRate,
    44100,
    reason: 'AK5.1: levelup.wav ist 44,1 kHz (Format laut Spezifikation).',
  );
}

/// AK5.2: Spitze zwischen −10 und −8 dB.
void pruefeSpitze(Wav levelup) {
  final spitze = levelup.spitzeDbFs;
  expect(
    spitze,
    inInclusiveRange(-10, -8),
    reason:
        'AK5.2: Spitze −8 dB, zwischen −10 und −8 dB (gemessen '
        '${spitze.toStringAsFixed(2)} dBFS).',
  );
}

/// AK5.3: Die fünf Grundtöne C5, E5, G5, C6, E6 sind nacheinander zu hören –
/// jeder ist das stärkste Maximum seines Frequenzfensters in seinem eigenen
/// Zeitfenster und fehlt vor seinem Einsatz.
void pruefeArpeggioToene(Wav levelup) {
  for (var i = 0; i < arpeggioHz.length; i++) {
    final f = arpeggioHz[i];
    final name = arpeggioNamen[i];
    final einsatzMs = arpeggioAbstandMs * i;
    // Eigenes Fenster: 10–60 ms nach dem Einsatz (nur dieser Ton ist neu
    // dazugekommen; die vorherigen klingen in anderen Bändern weiter).
    final von = (einsatzMs + 10) / 1000, bis = (einsatzMs + 60) / 1000;
    final maximum = levelup.dftMaximum(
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
          'AK5.3: Arpeggioton ${i + 1} ist $name, ca. ${f.toStringAsFixed(1)} Hz '
          '±3 % (stärkstes Maximum im Fenster ${(von * 1000).toStringAsFixed(0)}–'
          '${(bis * 1000).toStringAsFixed(0)} ms bei $maximum Hz).',
    );
    final amplitude = levelup.dftAmplitude(von, bis, maximum);
    final leer = math.max(
      levelup.dftAmplitude(von, bis, f * (1 - suchbereich)),
      levelup.dftAmplitude(von, bis, f * (1 + suchbereich)),
    );
    expect(
      amplitude,
      greaterThan(leer * 10),
      reason:
          'AK5.3: $name ist eine deutliche Komponente (Amplitude $amplitude '
          'gegen leere Bänder bei ±10 %: $leer).',
    );

    if (i == 0) continue;
    // Vor dem Einsatz (frühestens 20 ms davor) fehlt der Ton: das Arpeggio
    // setzt ihn später, er klingt nicht von Anfang an.
    final vorher = levelup.dftAmplitude(0, (einsatzMs - 20) / 1000, maximum);
    expect(
      vorher,
      lessThan(amplitude * 0.1),
      reason:
          'AK5.3: $name setzt nicht von Anfang an ein (Amplitude 0–'
          '${(einsatzMs - 20).toStringAsFixed(0)} ms: $vorher gegen '
          '${(von * 1000).toStringAsFixed(0)}–${(bis * 1000).toStringAsFixed(0)} '
          'ms: $amplitude) – er ist ein späterer Anschlag im Arpeggio.',
    );
  }
}

/// AK5.3: Einsatz der fünf Grundtöne über ihre Bandhüllkurve (zentriertes
/// Hann-Fenster): Halb-Plateau-Durchgang = Einsatz. C5 und E5 liegen nur
/// 136 Hz auseinander – kurze Fenster trennen die Bänder nicht, deshalb 16
/// und 24 ms; das Ergebnis muss in beiden übereinstimmen. Liefert die
/// Einsatz-Zeitpunkte des 16-ms-Fensters.
List<double> pruefeArpeggioAbstand(Wav levelup) {
  final einsaetze = <double>[];
  for (final fensterMs in const [16.0, 24.0]) {
    final jeFenster = <double>[];
    for (final f in arpeggioHz) {
      jeFenster.add(
        levelup.einsatzMs(
          f,
          fensterMs: fensterMs,
          bisMs: 5 * arpeggioAbstandMs,
        ),
      );
    }
    expect(
      jeFenster.first,
      lessThanOrEqualTo(10),
      reason:
          'AK5.3: Der erste Ton (C5) setzt zu Dateibeginn ein, der Level-'
          'Aufstieg beginnt nicht mit Stille (Fenster ${fensterMs.toStringAsFixed(0)} ms; '
          'gemessen ${jeFenster.first.toStringAsFixed(1)} ms).',
    );
    for (var i = 1; i < arpeggioHz.length; i++) {
      final abstand = jeFenster[i] - jeFenster[i - 1];
      expect(
        abstand,
        closeTo(arpeggioAbstandMs, abstandToleranzMs),
        reason:
            'AK5.3: Abstand ${arpeggioNamen[i - 1]} → ${arpeggioNamen[i]} '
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

/// AK5.3: Die Arpeggiotöne klingen nach Marimba – C5 allein am Anfang mit
/// Teiltönen bei 3,93 × und 9,2 ×, E5 mit schneller abklingenden Teiltönen,
/// E6 am Ende ebenso, dazu der Rausch-Anschlag – nicht nach Sinuston.
void pruefeMarimbaCharakter(Wav levelup) {
  const c5 = 523.25, e5 = 659.25, e6 = 1318.51;

  // C5 im Fenster vor dem frühestmöglichen zweiten Anschlag (75 − 10 ms).
  const ersteBis = 0.065;
  final teilton1 = levelup.dftMaximum(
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
        'AK5.3: C5 ist ein Marimba-Ton – erster Teilton bei 3,93 × (gemessen '
        '$teilton1 Hz = ${(teilton1 / c5).toStringAsFixed(3)} ×; ein '
        'harmonischer Oberton läge bei 4,000 ×).',
  );
  final teilton2 = levelup.dftMaximum(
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
        'AK5.3: C5 ist ein Marimba-Ton – zweiter Teilton bei 9,2 × (gemessen '
        '$teilton2 Hz = ${(teilton2 / c5).toStringAsFixed(3)} ×; ein '
        'harmonischer Oberton läge bei 9,000 ×).',
  );
  final teilton1Amplitude = levelup.dftAmplitude(0, ersteBis, teilton1);
  final teilton2Amplitude = levelup.dftAmplitude(0, ersteBis, teilton2);
  var leer = 0.0;
  for (final k in const [3, 5, 6, 7, 8, 10]) {
    leer = math.max(leer, levelup.dftAmplitude(0, ersteBis, c5 * k));
  }
  expect(
    teilton1Amplitude,
    greaterThan(leer * 20),
    reason:
        'AK5.3: C5 hat den Teilton 3,93 × deutlich (Amplitude '
        '$teilton1Amplitude gegen leere harmonische Bänder $leer).',
  );
  expect(
    teilton2Amplitude,
    greaterThan(leer * 20),
    reason:
        'AK5.3: C5 hat den Teilton 9,2 × deutlich (Amplitude '
        '$teilton2Amplitude gegen leere harmonische Bänder $leer).',
  );

  // E5 (Einsatz 75 ms): Obere Teiltöne klingen schneller ab als der Grundton
  // – ihr Anteil am Grundton fällt vom frühen zum späten Fenster deutlich.
  // Fenster nach dem Einsatz, weg von den Teiltönen der anderen Töne.
  const fruehVon = 0.080, fruehBis = 0.130, spaetVon = 0.250, spaetBis = 0.350;
  final grundFrueh = levelup.dftAmplitude(fruehVon, fruehBis, e5);
  final grundSpaet = levelup.dftAmplitude(spaetVon, spaetBis, e5);
  final anteil1Frueh =
      levelup.dftAmplitude(fruehVon, fruehBis, e5 * teilton1Faktor) /
      grundFrueh;
  final anteil1Spaet =
      levelup.dftAmplitude(spaetVon, spaetBis, e5 * teilton1Faktor) /
      grundSpaet;
  final anteil2Frueh =
      levelup.dftAmplitude(fruehVon, fruehBis, e5 * teilton2Faktor) /
      grundFrueh;
  final anteil2Spaet =
      levelup.dftAmplitude(spaetVon, spaetBis, e5 * teilton2Faktor) /
      grundSpaet;
  expect(
    anteil1Spaet,
    lessThan(anteil1Frueh * 0.7),
    reason:
        'AK5.3: Der Teilton 3,93 × von E5 klingt schneller ab als der '
        'Grundton (Anteil früh ${anteil1Frueh.toStringAsFixed(3)} → spät '
        '${anteil1Spaet.toStringAsFixed(3)}).',
  );
  expect(
    anteil2Spaet,
    lessThan(anteil2Frueh * 0.7),
    reason:
        'AK5.3: Der Teilton 9,2 × von E5 klingt schneller ab als der '
        'Grundton (Anteil früh ${anteil2Frueh.toStringAsFixed(3)} → spät '
        '${anteil2Spaet.toStringAsFixed(3)}).',
  );
  expect(
    grundSpaet,
    lessThan(grundFrueh * 0.7),
    reason:
        'AK5.3: E5 klingt ab (Grundton früh $grundFrueh → spät $grundSpaet) '
        '– Marimba, kein gehaltener Organ-Ton.',
  );

  // E6 (Einsatz 300 ms), der letzte Ton: ebenfalls Marimba mit 3,93 × und
  // 9,2 ×, im Fenster nach seinem Einsatz (310–350 ms).
  const e6Von = 0.310, e6Bis = 0.350;
  for (final faktor in const [teilton1Faktor, teilton2Faktor]) {
    final maximum = levelup.dftMaximum(
      e6Von,
      e6Bis,
      fMinHz: e6 * (faktor - 0.3),
      fMaxHz: e6 * (faktor + 0.3),
      schrittHz: 0.5,
    );
    expect(
      maximum,
      closeTo(e6 * faktor, e6 * faktor * teiltonToleranz),
      reason:
          'AK5.3: E6 ist ein Marimba-Ton – Teilton bei $faktor × (gemessen '
          '$maximum Hz = ${(maximum / e6).toStringAsFixed(3)} ×).',
    );
    final amplitude = levelup.dftAmplitude(e6Von, e6Bis, maximum);
    var neben = 0.0;
    for (final k in const [3.0, 4.0, 8.0, 9.0, 10.0]) {
      neben = math.max(neben, levelup.dftAmplitude(e6Von, e6Bis, e6 * k));
    }
    expect(
      amplitude,
      greaterThan(neben * 10),
      reason:
          'AK5.3: E6 hat den Teilton $faktor × deutlich (Amplitude $amplitude '
          'gegen harmonische Bänder $neben).',
    );
  }

  // Anschlag: 4-ms-Rauschimpuls (Tiefpass 3,5 kHz) am Beginn von C5 –
  // messbar in einem Band, das weder Grundton noch Teiltöne belegt (2,6 kHz,
  // zwischen 3,93 × = 2,06 kHz und 9,2 × = 4,81 kHz): nur in den ersten
  // Millisekunden Energie, danach nicht mehr.
  const bandHz = 2600.0;
  final anschlag = levelup.dftAmplitude(0, 0.006, bandHz);
  final danach = math.max(
    levelup.dftAmplitude(0.030, 0.036, bandHz),
    levelup.dftAmplitude(0.050, 0.056, bandHz),
  );
  expect(
    anschlag,
    greaterThan(danach * 3),
    reason:
        'AK5.3: Der Marimba-Anschlag von C5 ist ein kurzer Rauschimpuls (Band '
        '2,6 kHz, 0–6 ms: $anschlag gegen 30–36 und 50–56 ms: $danach).',
  );
}

/// AK5.3: Darunter ein C-Dur-Pad – Töne unter dem Arpeggio (tiefer als C5),
/// die den C-Dur-Dreiklang bilden (C, E und G hörbar, kein Moll-Ton), unter
/// den Arpeggiotönen liegen (mindestens 10 dB leiser als der frischeste
/// Arpeggioton) und getragen werden (in 0,25–0,45 s und 0,85–1,05 s etwa
/// gleich laut – kein Anschlag, der abklingt).
void pruefePad(Wav levelup) {
  // Unter dem Arpeggio: unter dessen tiefstem Ton C5 (523 Hz); nach unten
  // begrenzt durch den Hochpass der Pegelstufe (90 Hz).
  const fMin = 100.0, fMax = 500.0, schritt = 1.0;
  const fruehVon = 0.25, fruehBis = 0.45, spaetVon = 0.85, spaetBis = 1.05;
  final berichte = <String>[];
  List<double>? spektrumFrueh;
  for (final (von, bis) in const [(fruehVon, fruehBis), (spaetVon, spaetBis)]) {
    final spektrum = dftSpektrum(
      levelup,
      vonSekunden: von,
      bisSekunden: bis,
      fMinHz: fMin,
      fMaxHz: fMax,
      schrittHz: schritt,
    );
    if (von == fruehVon) spektrumFrueh = spektrum;
    final maxima = lokaleMaxima(spektrum);
    expect(
      maxima,
      isNotEmpty,
      reason:
          'AK5.3: Unter dem Arpeggio ist ein Klang vorhanden ($von–$bis s).',
    );
    final staerksteIndex = maxima.first;
    final staerkste = frequenzVon(staerksteIndex, fMin, schritt);
    final staerksteAmplitude = spektrum[staerksteIndex];
    expect(
      dreiklangKlassen.contains(midiVonHz(staerkste).round() % 12),
      isTrue,
      reason:
          'AK5.3: Der lauteste Pad-Ton (${staerkste.toStringAsFixed(1)} Hz = '
          '${notenName(staerkste)}) ist ein Ton des C-Dur-Dreiklangs (C, E, G).',
    );
    for (final klasse in dreiklangKlassen) {
      var bestes = 0.0;
      var bei = 0.0;
      for (final i in maxima) {
        final f = frequenzVon(i, fMin, schritt);
        final cents = centsVomNaechstenHalbton(f);
        if (midiVonHz(f).round() % 12 == klasse &&
            cents.abs() <= 40 &&
            spektrum[i] > bestes) {
          bestes = spektrum[i];
          bei = f;
        }
      }
      expect(
        bestes,
        greaterThanOrEqualTo(staerksteAmplitude * dB(-10)),
        reason:
            'AK5.3: Das Pad enthält ${_notenNamen[klasse]} ($von–$bis s: '
            '${bei.toStringAsFixed(1)} Hz auf '
            '${(20 * math.log(bestes / staerksteAmplitude) / math.ln10).toStringAsFixed(1)} '
            'dB unter dem lautesten Pad-Ton; erlaubt bis −10 dB) – es ist ein '
            'C-Dur-Pad.',
      );
    }
    for (final klasse in mollKlassen) {
      var hoechstes = 0.0;
      var bei = 0.0;
      for (final i in maxima) {
        final f = frequenzVon(i, fMin, schritt);
        final cents = centsVomNaechstenHalbton(f);
        if (midiVonHz(f).round() % 12 == klasse &&
            cents.abs() <= 35 &&
            spektrum[i] > hoechstes) {
          hoechstes = spektrum[i];
          bei = f;
        }
      }
      expect(
        hoechstes,
        lessThan(staerksteAmplitude * dB(-20)),
        reason:
            'AK5.3: Im Pad klingt kein Moll-Ton der Klasse '
            '${_notenNamen[klasse]} ($von–$bis s: ${bei.toStringAsFixed(1)} Hz '
            'auf ${(hoechstes > 0 ? (20 * math.log(hoechstes / staerksteAmplitude) / math.ln10) : double.negativeInfinity).toStringAsFixed(1)} '
            'dB unter dem lautesten Pad-Ton).',
      );
    }
    berichte.add(
      '$von–$bis s: ${notenName(staerkste)} am lautesten, C/E/G mindestens '
      '${(20 * math.log(_klassenAmplitude(spektrum, fMin, schritt, maxima, staerksteAmplitude) / staerksteAmplitude) / math.ln10).toStringAsFixed(1)} dB darunter',
    );
  }

  // Getragen: Der lauteste Pad-Ton (aus dem frühen Fenster) ist 0,6 s später
  // noch mindestens 60 % so laut – ein Marimba-Anschlag (0,35 s Ausklang)
  // hätte auf 42 % abgenommen.
  final frueheMaxima = lokaleMaxima(spektrumFrueh!);
  final padTon = frequenzVon(frueheMaxima.first, fMin, schritt);
  final padFrueh = levelup.dftAmplitude(fruehVon, fruehBis, padTon);
  final padSpaet = levelup.dftAmplitude(spaetVon, spaetBis, padTon);
  expect(
    padSpaet,
    greaterThanOrEqualTo(padFrueh * 0.6),
    reason:
        'AK5.3: Das Pad wird getragen (${notenName(padTon)} ${padTon.toStringAsFixed(1)} Hz: '
        'Amplitude $fruehVon–$fruehBis s $padFrueh → $spaetVon–$spaetBis s '
        '$padSpaet; ein abklingender Anschlag läge unter ${padFrueh * 0.6}).',
  );

  // Unter den Arpeggiotönen: Während C6 (Einsatz 225 ms) und E6 (300 ms)
  // frisch klingen, ist das Pad mindestens 10 dB leiser als der lauteste
  // Arpeggioton – es liegt darunter, nicht davor.
  var arpeggioAmplitude = 0.0;
  for (final f in arpeggioHz) {
    arpeggioAmplitude = math.max(
      arpeggioAmplitude,
      levelup.dftAmplitude(0.25, 0.35, f),
    );
  }
  final padAmplitude = levelup.dftAmplitude(0.25, 0.35, padTon);
  expect(
    padAmplitude,
    lessThan(arpeggioAmplitude * dB(-10)),
    reason:
        'AK5.3: Das Pad liegt unter dem Arpeggio (0,25–0,35 s: Pad '
        '${notenName(padTon)} $padAmplitude gegen lautester Arpeggioton '
        '$arpeggioAmplitude – ${(20 * math.log(padAmplitude / arpeggioAmplitude) / math.ln10).toStringAsFixed(1)} '
        'dB; mindestens 10 dB darunter). $berichte',
  );
}

/// Lauteste Dreiklang-Komponente außer der stärksten (für die Meldung).
double _klassenAmplitude(
  List<double> spektrum,
  double fMin,
  double schritt,
  List<int> maxima,
  double staerksteAmplitude,
) {
  var leiseste = staerksteAmplitude;
  for (final klasse in dreiklangKlassen) {
    var bestes = 0.0;
    for (final i in maxima) {
      final f = frequenzVon(i, fMin, schritt);
      if (midiVonHz(f).round() % 12 == klasse &&
          centsVomNaechstenHalbton(f).abs() <= 40 &&
          spektrum[i] > bestes) {
        bestes = spektrum[i];
      }
    }
    if (bestes > 0 && bestes < leiseste) leiseste = bestes;
  }
  return leiseste;
}

/// AK5.3: Glocken – in den Zeitfenstern [glockenFenster] werden Träger unter
/// 4,66 kHz gesucht, deren erste FM-Nebensysteme bei (r − 1)·f und (1 + r)·f
/// mit r = 3,0–3,5 (Klangvorgabe) jedes mindestens halb so stark sind wie der
/// Träger und deren zweite Nebensysteme bei (2r − 1)·f und (1 + 2r)·f
/// mindestens 0,15 × Träger sind (wo messbar); beide ersten Nebensysteme
/// müssen dasselbe Verhältnis ergeben. Das unterscheidet eine Glocke von
/// Marimba-Teiltönen (3,93 ×, 9,2 ×), den Oktaven des Arpeggios und
/// verschobenen Nebensystemen. Liefert die Träger der verschiedenen Glocken.
List<double> pruefeGlocken(Wav levelup) {
  const fMin = 500.0, fMax = 21500.0, schritt = 2.0;
  const traegerMaxHz =
      4660.0; // 4,5 × darunter bleibt unter der halben Abtastrate
  const messbarBisHz = 20500.0;
  final glocken = <double>[];
  final berichte = <String>[];
  for (final (von, bis) in glockenFenster) {
    final spektrum = dftSpektrum(
      levelup,
      vonSekunden: von,
      bisSekunden: bis,
      fMinHz: fMin,
      fMaxHz: fMax,
      schrittHz: schritt,
    );

    (double, double) bandMaximum(double fVon, double fBis) {
      final i0 = ((fVon - fMin) / schritt).ceil().clamp(0, spektrum.length - 1);
      final i1 = ((fBis - fMin) / schritt).floor().clamp(
        0,
        spektrum.length - 1,
      );
      var beste = i0;
      for (var i = i0; i <= i1; i++) {
        if (spektrum[i] > spektrum[beste]) beste = i;
      }
      return (frequenzVon(beste, fMin, schritt), spektrum[beste]);
    }

    final maxima = lokaleMaxima(spektrum);
    expect(
      maxima,
      isNotEmpty,
      reason: 'AK5.3: Im Fenster $von–$bis s ist ein Klang vorhanden.',
    );
    final schwelle = spektrum[maxima.first] * 0.03;
    for (final index in maxima) {
      final f = frequenzVon(index, fMin, schritt);
      if (f > traegerMaxHz || spektrum[index] < schwelle) continue;
      final traeger = spektrum[index];
      if (glocken.any((g) => (g - f).abs() <= g * 0.03)) continue;
      final (obenF, oben) = bandMaximum(4.0 * f, 4.5 * f);
      final (untenF, unten) = bandMaximum(2.0 * f, 2.5 * f);
      final text =
          '${f.toStringAsFixed(0)} Hz (${notenName(f)}): Träger ${traeger.toStringAsFixed(1)}, '
          'oben ${obenF.toStringAsFixed(0)} Hz ${(oben / traeger).toStringAsFixed(2)} ×, '
          'unten ${untenF.toStringAsFixed(0)} Hz ${(unten / traeger).toStringAsFixed(2)} ×';
      if (oben < 0.5 * traeger || unten < 0.5 * traeger) {
        berichte.add('$text – keine Glocke');
        continue;
      }
      // Oberes Nebensystem bei (1 + r) · f, unteres bei (r − 1) · f.
      final rOben = obenF / f - 1, rUnten = untenF / f + 1;
      if ((rOben - rUnten).abs() > 0.15 ||
          rOben < glockeVerhaeltnisMin ||
          rOben > glockeVerhaeltnisMax) {
        berichte.add('$text – Verhältnis oben $rOben gegen unten $rUnten');
        continue;
      }
      final r = (rOben + rUnten) / 2;
      final zweiterOben = (1 + 2 * r) * f, zweiterUnten = (2 * r - 1) * f;
      final messbarOben = zweiterOben * 1.025 <= messbarBisHz;
      final messbarUnten = zweiterUnten * 1.025 <= messbarBisHz;
      final (zweitesObenF, zweitesOben) = bandMaximum(
        zweiterOben * 0.975,
        zweiterOben * 1.025,
      );
      final (zweitesUntenF, zweitesUnten) = bandMaximum(
        zweiterUnten * 0.975,
        zweiterUnten * 1.025,
      );
      if ((!messbarOben && !messbarUnten) ||
          (messbarOben && zweitesOben < 0.15 * traeger) ||
          (messbarUnten && zweitesUnten < 0.15 * traeger)) {
        berichte.add(
          '$text – zweite Nebensysteme ${zweitesObenF.toStringAsFixed(0)} Hz '
          '${(zweitesOben / traeger).toStringAsFixed(2)} ×${messbarOben ? '' : ' (nicht messbar)'}, '
          '${zweitesUntenF.toStringAsFixed(0)} Hz '
          '${(zweitesUnten / traeger).toStringAsFixed(2)} ×${messbarUnten ? '' : ' (nicht messbar)'}',
        );
        continue;
      }
      glocken.add(f);
      berichte.add(
        '$text – Glocke mit Verhältnis ${r.toStringAsFixed(2)}, zweite '
        'Nebensysteme ${(zweitesOben / traeger).toStringAsFixed(2)} × / '
        '${(zweitesUnten / traeger).toStringAsFixed(2)} × ($von–$bis s)',
      );
    }
  }
  expect(
    glocken.length,
    greaterThanOrEqualTo(2),
    reason:
        'AK5.3: Der Level-Aufstieg enthält Glocken (Mehrzahl: mindestens zwei '
        'verschiedene FM-Klänge mit Verhältnis 3,0–3,5, erste Nebensysteme '
        '≥ 0,5 × Träger, zweite ≥ 0,15 × Träger). Gefunden: '
        '${glocken.map((g) => '${notenName(g)} (${g.toStringAsFixed(0)} Hz)').join(', ')}. '
        'Geprüfte Kandidaten: ${berichte.join('; ')}.',
  );
  for (final g in glocken) {
    final cents = centsVomNaechstenHalbton(g);
    expect(
      cents.abs(),
      lessThanOrEqualTo(50),
      reason:
          'AK5.3: Die Glocke ${g.toStringAsFixed(1)} Hz liegt auf einem '
          'Halbton (${cents.toStringAsFixed(0)} Cents von ${notenName(g)}).',
    );
    expect(
      durKlassen.contains(midiVonHz(g).round() % 12),
      isTrue,
      reason:
          'AK5.3: Die Glocke ${g.toStringAsFixed(1)} Hz ist ein Dur-Ton '
          '(${notenName(g)}; Anforderung 5: alle Töne in Dur).',
    );
  }
  return glocken;
}

/// AK5.3: Glitzer – Rauschen über 7 kHz, das mit 23 Hz flimmert und sehr
/// leise ist. Gemessen in Bändern, die kein Ton belegt (Marimba-Teiltöne,
/// Glocken-Nebensysteme der gefundenen [glocken]): Das Rauschen oberhalb von
/// 10 kHz liegt deutlich über dem Rauschen zwischen 3 und 6 kHz (kein
/// Breitband-Rauschen, sondern eines über 7 kHz), die Hüllkurve des Rauschens
/// hat eine Periodik bei 23 Hz und keine zweite, und der Anteil über 7 kHz
/// an der Energie bleibt klein.
void pruefeGlitzer(Wav levelup, {required List<double> glocken}) {
  // Von Tönen belegte Bänder (±300 Hz): Glocken-Nebensysteme bis zur 6.
  // Ordnung, Marimba-Teiltöne und Grundtöne des Arpeggios.
  final belegt = <double>[];
  for (final g in glocken) {
    belegt.add(g);
    for (final r in const [3.0, 3.2, 3.5]) {
      for (var k = 1; k <= 6; k++) {
        belegt.add((1 + r * k) * g);
        belegt.add((r * k - 1) * g);
      }
    }
  }
  for (final f in arpeggioHz) {
    belegt.add(f);
    belegt.add(f * teilton1Faktor);
    belegt.add(f * teilton2Faktor);
  }
  bool frei(double f) => belegt.every((b) => (f - b).abs() > 300);
  final hochBaender = <double>[
    for (var f = 10000.0; f <= 21000.0; f += 300)
      if (frei(f)) f,
  ];
  final mittelBaender = <double>[
    for (var f = 3000.0; f <= 6000.0; f += 50)
      if (frei(f)) f,
  ];
  expect(
    hochBaender.length,
    greaterThanOrEqualTo(4),
    reason:
        'AK5.3: Auswertbar – mindestens vier Rausch-Bänder über 10 kHz '
        'zwischen den Nebensystemen der Glocken '
        '(${glocken.map(notenName).join(', ')}).',
  );
  expect(
    mittelBaender.length,
    greaterThanOrEqualTo(3),
    reason:
        'AK5.3: Auswertbar – mindestens drei Rausch-Bänder zwischen 3 und '
        '6 kHz zwischen den Tönen.',
  );
  final auswahl = <double>[
    for (var i = 0; i < 8; i++)
      hochBaender[(i * hochBaender.length ~/ 8).clamp(
        0,
        hochBaender.length - 1,
      )],
  ];
  double rauschen(List<double> baender, double von, double bis) {
    var summe = 0.0;
    for (final f in baender) {
      summe += levelup.dftAmplitude(von, bis, f);
    }
    return summe / baender.length;
  }

  // „Rauschen über 7 kHz“: Im Fenster 0,85–1,05 s (Arpeggio-Teiltöne und
  // deren Hall abgeklungen) ist das Rauschen über 10 kHz mindestens 6 dB
  // stärker als zwischen 3 und 6 kHz – und weit über dem Quantisierungs-
  // rauschen von 16 Bit.
  final oben = rauschen(auswahl, 0.85, 1.05);
  final unten = rauschen(mittelBaender, 0.85, 1.05);
  expect(
    oben,
    greaterThan(unten * 2),
    reason:
        'AK5.3: Das Glitzer-Rauschen liegt über 7 kHz (freie Bänder über '
        '10 kHz: ${oben.toStringAsFixed(4)} gegen 3–6 kHz: ${unten.toStringAsFixed(4)} '
        '– Breitband-Rauschen läge gleich hoch).',
  );
  expect(
    oben,
    greaterThan(0.02),
    reason:
        'AK5.3: Das Rauschen über 10 kHz ist messbar (${oben.toStringAsFixed(4)} '
        'gegen etwa 0,004 Quantisierungsrauschen von 16 Bit in 200 ms).',
  );

  // „Sehr leise“: Der Anteil über 7 kHz an der Energie bleibt klein.
  double anteil(double von, double bis) {
    const fMin = 300.0, fMax = 21500.0, schritt = 50.0;
    final s = dftSpektrum(
      levelup,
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

  final gesamt = anteil(0, 1.5);
  expect(
    gesamt,
    lessThan(0.5),
    reason:
        'AK5.3: Der Glitzer ist leise beigemischt (Anteil über 7 kHz an der '
        'Energie 0–1,5 s: ${gesamt.toStringAsFixed(3)}).',
  );

  // Flimmern mit 23 Hz: Hüllkurve des Rauschens über 10 kHz in 10-ms-Fenstern
  // (Hop 1 ms) über 450–1540 ms – nach dem Arpeggio (Teiltöne abgeklungen)
  // und vor der Ausblendung; ihr Spektrum hat sein Maximum bei 23 Hz.
  const fensterMs = 10.0, hopMs = 1.0;
  final huelle = <double>[];
  for (var ms = 450.0; ms + fensterMs <= 1540; ms += hopMs) {
    huelle.add(rauschen(auswahl, ms / 1000, (ms + fensterMs) / 1000));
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
    if (a / mittel > 0.15) {
      zeilen.add('${f.toStringAsFixed(1)}:${(a / mittel).toStringAsFixed(2)}');
    }
  }
  expect(
    besteF,
    closeTo(23, 1.5),
    reason:
        'AK5.3: Das Glitzer-Rauschen flimmert mit 23 Hz (Maximum der '
        'Hüllkurve bei $besteF Hz, ${(besteA / mittel).toStringAsFixed(2)} vom '
        'Mittel; übrige Maxima: ${zeilen.join(' ')}).',
  );
  expect(
    besteA / mittel,
    greaterThanOrEqualTo(0.3),
    reason:
        'AK5.3: Das Flimmern mit 23 Hz ist deutlich '
        '(${(besteA / mittel).toStringAsFixed(2)} vom Mittel der Hüllkurve).',
  );
  expect(
    daneben,
    lessThan(besteA * 0.5),
    reason:
        'AK5.3: Die Hüllkurve des Rauschens hat nur eine Periodik – 23 Hz '
        '(stärkstes übriges Maximum ${(daneben / mittel).toStringAsFixed(2)} vom '
        'Mittel gegen ${(besteA / mittel).toStringAsFixed(2)}).',
  );
}

/// Anforderung 5 (zu AK5.3): Der Level-Aufstieg besteht aus Dur-Tönen – der
/// stärkste Grundton (250–4500 Hz) liegt auf einem Halbton der C-Dur-Tonleiter,
/// und in den Moll-Klassen Es, As, B steht kein lokales Maximum über −20 dB
/// unter ihm.
void pruefeDur(Wav levelup) {
  const fMin = 250.0, fMax = 4500.0, schritt = 2.0;
  final spektrum = dftSpektrum(
    levelup,
    vonSekunden: 0,
    bisSekunden: 1.5,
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
        'AK5.3: Der stärkste Ton des Level-Aufstiegs (${staerkster.toStringAsFixed(1)} Hz) '
        'liegt auf einem Halbton (${cents.toStringAsFixed(0)} Cents von '
        '${notenName(staerkster)}).',
  );
  expect(
    durKlassen.contains(midiVonHz(staerkster).round() % 12),
    isTrue,
    reason:
        'AK5.3: Der stärkste Ton des Level-Aufstiegs ist ein Dur-Ton '
        '(${notenName(staerkster)}, ${staerkster.toStringAsFixed(1)} Hz).',
  );
  for (final klasse in mollKlassen) {
    var hoechstes = 0.0;
    var bei = 0.0;
    for (final i in maxima) {
      final f = frequenzVon(i, fMin, schritt);
      final c = centsVomNaechstenHalbton(f);
      if (midiVonHz(f).round() % 12 == klasse &&
          c.abs() <= 35 &&
          spektrum[i] > hoechstes) {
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
          'AK5.3: Im Level-Aufstieg klingt kein Moll-Ton der Klasse '
          '${_notenNamen[klasse]} (höchstes Maximum in dieser Klasse: '
          '${bei.toStringAsFixed(1)} Hz auf ${abstandDb.toStringAsFixed(1)} dB '
          'unter dem stärksten Ton ${notenName(staerkster)}; erlaubt bis −20 dB).',
    );
  }
}

/// AK5.4: Ausklang über die letzten 60 ms, kein Knacksen (Spezifikation
/// Anforderung 6).
void pruefeAusklang(Wav levelup) {
  final dauer = levelup.dauerSekunden;

  // Vor der Ausblendung klingt der Level-Aufstieg noch – nur so kann man von
  // einem Ausklang sprechen (kein stilles Dateiende).
  final vorRampenStart = levelup.fensterPeakDbFs(dauer - 0.120, dauer - 0.060);
  expect(
    vorRampenStart,
    greaterThan(-40),
    reason:
        'AK5.4: 60–120 ms vor dem Ende ist der Klang noch hörbar '
        '(${vorRampenStart.toStringAsFixed(1)} dBFS).',
  );

  // 5-ms-Fenster-Peaks über die letzten 60 ms: fallen monoton.
  final fenster = <double>[];
  for (var ms = 60; ms >= 5; ms -= 5) {
    fenster.add(
      levelup.fensterPeakDbFs(dauer - ms / 1000, dauer - (ms - 5) / 1000),
    );
  }
  final werte = fenster.map((f) => f.toStringAsFixed(1)).join(', ');
  for (var i = 1; i < fenster.length; i++) {
    expect(
      fenster[i],
      lessThanOrEqualTo(fenster[i - 1] + 1.0),
      reason:
          'AK5.4: Ausblendrampe fällt über die letzten 60 ms '
          '(Fenster-Peaks: $werte dBFS).',
    );
  }
  // Die Rampe umfasst die ganzen 60 ms, nicht nur ein kurzes Ende.
  expect(
    fenster.first - fenster[fenster.length - 2],
    greaterThanOrEqualTo(25),
    reason:
        'AK5.4: Von Beginn der Ausblendung bis kurz vor dem Ende fällt der '
        'Pegel um mindestens 25 dB (${fenster.first.toStringAsFixed(1)} → '
        '${fenster[fenster.length - 2].toStringAsFixed(1)} dBFS).',
  );

  // Spezifikation Anforderung 6: Peak der letzten 5 ms unter −50 dBFS.
  final letzte5 = levelup.fensterPeakDbFs(dauer - 0.005, dauer);
  expect(
    letzte5,
    lessThan(-50),
    reason:
        'AK5.4: Peak der letzten 5 ms unter −50 dBFS (gemessen '
        '${letzte5.toStringAsFixed(1)} dBFS).',
  );
  expect(
    levelup.samples.last.abs(),
    lessThanOrEqualTo(1),
    reason:
        'AK5.4: Die Datei endet nahe null, kein hörbarer Abbruch (letztes '
        'Sample ${levelup.samples.last}).',
  );
}

const List<String> _notenNamen = [
  'C',
  'Cis',
  'D',
  'Es',
  'E',
  'F',
  'Fis',
  'G',
  'Gis',
  'A',
  'B',
  'H',
];

/// 10^(dB/20).
double dB(double dezibel) => math.pow(10, dezibel / 20).toDouble();

void main() {
  // Bildschirmfotos werden geschrieben, nicht verglichen (kein Kriterium).
  autoUpdateGoldenFiles = true;

  group('AP5 – Level-Aufstieg mit Pad, Glocken und Glitzer', () {
    late Directory ablage;
    late Wav levelup;

    /// Träger der Glocken, vom Glocken-Test gesetzt (leer, solange er nicht
    /// lief).
    List<double> glocken = const [];

    setUpAll(() async {
      ablage = await erzeugeKlaengeInAblage();
      levelup = leseWav(
        File('${ablage.path}/assets/sounds/levelup.wav').readAsBytesSync(),
        name: 'levelup.wav',
      );
    });

    tearDownAll(() {
      if (ablage.existsSync()) ablage.deleteSync(recursive: true);
    });

    testWidgets(
      'Das Kind steigt auf: Die Feier erscheint, die App spielt den Level-'
      'Aufstieg – genau die Datei, die dart run tools/gen_sounds.dart '
      'erzeugt – und „Weiter!“ beendet die Feier (AK5.1)',
      (tester) async {
        alsAufloesung(tester, querKlein.groesse);
        final sound = FakeSoundService();
        final persistenz = InMemoryPersistence();
        // 120 XP: Level 2 ist erreicht, der Aufstieg noch nicht gefeiert –
        // so öffnet die App die Feier direkt (wie nach der Belohnung des
        // dritten Minispiels).
        final stand = GameState(
          persistenz: persistenz,
          xp: 120,
          levelAufstiegAusstehend: true,
        );
        await stand.charakterErstellen(const Character());
        await tester.pumpWidget(
          MuenzRaketeApp(
            sound: sound,
            sprache: FakeSpeechService(),
            persistenz: persistenz,
          ),
        );
        final feier = find.byKey(const Key('levelup_feier'));
        var sichtbar = false;
        for (var i = 0; i < 400 && !sichtbar; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          sichtbar = feier.evaluate().isNotEmpty;
        }
        expect(
          sichtbar,
          isTrue,
          reason:
              'AK5.1: Nach dem Laden erscheint die Level-Feier („Level 2!“).',
        );
        expect(
          find.text('Level 2!'),
          findsOneWidget,
          reason: 'AK5.1: Die Feier nennt das neue Level.',
        );
        expect(
          sound.abgespielt,
          contains(SoundEffekt.levelUp),
          reason:
              'AK5.1: Zum Aufstieg spielt die App den Level-Aufstieg – der '
              'Klang, den das Kind hört (abgespielt: ${sound.abgespielt}).',
        );

        // Welchen Klang die App dafür auspielt, steht im echten Sound-Dienst:
        // sounds/levelup.wav – die Datei, die das Skript erzeugt.
        expect(
          AssetSoundService.dateien[SoundEffekt.levelUp],
          'sounds/levelup.wav',
          reason:
              'AK5.1: Die App spielt den Level-Aufstieg als sounds/levelup.wav '
              '– die gemessene Datei ist dieser Klang.',
        );
        final erzeugt = File('${ablage.path}/assets/sounds/levelup.wav');
        expect(
          erzeugt.existsSync(),
          isTrue,
          reason: 'AK5.1: Der Skript-Lauf legt assets/sounds/levelup.wav an.',
        );
        final committet = File(
          '${projektWurzel().path}/assets/sounds/levelup.wav',
        );
        expect(
          erzeugt.readAsBytesSync(),
          committet.readAsBytesSync(),
          reason:
              'AK5.1: Die ausgelieferte levelup.wav ist byte-identisch mit '
              'dem Skript-Ergebnis (Anforderung 1: Lautstärke und Länge '
              'entstehen im Skript, keine Nachbearbeitung).',
        );
        pruefeDauer(levelup);

        // Bildschirmfoto der Feier (kein Kriterium): der Moment, in dem der
        // Klang ertönt.
        await tester.pump();
        await bilderAufloesen(tester);
        await expectLater(
          find.byType(MuenzRaketeApp),
          matchesGoldenFile(
            '../../build/abnahme-bilder/toene-ap5-levelup-feier.png',
          ),
        );

        // „Weiter!“ beendet die Feier – die Spielwelt ist wieder da.
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(find.byKey(const Key('levelup_weiter')));
        for (var i = 0; i < 60 && feier.evaluate().isNotEmpty; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(
          feier,
          findsNothing,
          reason: 'AK5.1: Nach „Weiter!“ ist die Feier vorbei.',
        );
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'AK5.1: Das Kind steht wieder in der Spielwelt.',
        );
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );

    test('AK5.2 hat eine Spitze von −8 dB (zwischen −10 und −8 dB)', () {
      pruefeSpitze(levelup);
    });

    test('AK5.3 ist ein Marimba-Arpeggio: C5, E5, G5, C6 und E6 setzen '
        'nacheinander ein', () {
      pruefeArpeggioToene(levelup);
      pruefeMarimbaCharakter(levelup);
    });

    test('AK5.3 Die Arpeggiotöne liegen 75 ms (±10 ms) auseinander', () {
      pruefeArpeggioAbstand(levelup);
    });

    test('AK5.3 Darunter liegt ein C-Dur-Pad: C, E und G unter dem Arpeggio, '
        'leiser und getragen', () {
      pruefePad(levelup);
    });

    test('AK5.3 Dazu klingen Glocken (FM-Klänge)', () {
      glocken = pruefeGlocken(levelup);

      // Bilder für die Owner-Übersicht (kein Kriterium, darf nicht
      // scheitern): Wellenform und Spektrogramm des Level-Aufstiegs bis
      // 6 kHz mit den Arpeggiotönen und den Glocken samt unterem
      // Nebensystem, dazu eines bis 22 kHz für den Glitzer.
      try {
        final ordner = Directory('${projektWurzel().path}/build/abnahme-bilder')
          ..createSync(recursive: true);
        File('${ordner.path}/toene-ap5-levelup-spektrogramm.png')
            .writeAsBytesSync(
              tonBild(
                levelup,
                markierteFrequenzen: [
                  ...arpeggioHz,
                  ...glocken,
                  2.2 * glocken.first,
                  2.2 * glocken.last,
                ],
                fMaxHz: 6000,
              ),
            );
        File('${ordner.path}/toene-ap5-levelup-spektrogramm-hoch.png')
            .writeAsBytesSync(
              tonBild(
                levelup,
                markierteFrequenzen: [
                  7000,
                  4.2 * glocken.first,
                  4.2 * glocken.last,
                ],
                fMaxHz: 22000,
              ),
            );
      } on Object {
        // Bild ist optional.
      }
    });

    test('AK5.3 Dazu liegt Glitzer darüber: Rauschen über 7 kHz, sehr leise '
        'und mit 23 Hz flimmernd', () {
      // Reihenfolge wie ein Lauf: erst die Glocken (ihre Nebensysteme
      // bleiben bei der Auswertung des Rauschens außen vor), dann Glitzer.
      pruefeGlitzer(
        levelup,
        glocken: glocken.isNotEmpty ? glocken : pruefeGlocken(levelup),
      );
    });

    test('AK5.3 Alle Töne des Level-Aufstiegs liegen in Dur', () {
      pruefeDur(levelup);
    });

    test('AK5.4 klingt über die letzten 60 ms weich aus, kein Knacksen', () {
      pruefeAusklang(levelup);
    });
  });
}
