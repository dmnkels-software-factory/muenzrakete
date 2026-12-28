// Bild eines Sounds für die Owner-Übersicht (Abnahme „Töne überarbeiten“):
// Wellenform und Spektrogramm einer WAV-Datei als PNG – in reinem Dart ohne
// Pakete (zlib aus dart:io, CRC32 und PNG-Chunks von Hand). Das Bild ist
// kein Prüfkriterium; ein Fehler beim Zeichnen darf keinen Test scheitern
// lassen.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'wav_analyse.dart';

/// Schreibt ein PNG (RGB, 8 Bit) aus [breite] × [hoehe] Pixeln (3 Bytes je
/// Pixel, zeilenweise von oben).
Uint8List pngAusRgb(Uint8List rgb, int breite, int hoehe) {
  final bytes = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  void chunk(String typ, List<int> daten) {
    final laenge = ByteData(4)..setUint32(0, daten.length, Endian.big);
    final t = typ.codeUnits;
    final crc = ByteData(4)..setUint32(0, crc32([...t, ...daten]), Endian.big);
    bytes.addAll(laenge.buffer.asUint8List());
    bytes.addAll(t);
    bytes.addAll(daten);
    bytes.addAll(crc.buffer.asUint8List());
  }

  final ihdr = ByteData(13)
    ..setUint32(0, breite, Endian.big)
    ..setUint32(4, hoehe, Endian.big)
    ..setUint8(8, 8) // Farbtiefe
    ..setUint8(9, 2) // RGB
    ..setUint8(10, 0)
    ..setUint8(11, 0)
    ..setUint8(12, 0);
  chunk('IHDR', ihdr.buffer.asUint8List());

  final zeile = 1 + breite * 3;
  final roh = Uint8List(zeile * hoehe);
  for (var y = 0; y < hoehe; y++) {
    roh[y * zeile] = 0; // Filter „None“
    roh.setRange(y * zeile + 1, (y + 1) * zeile, rgb, y * breite * 3);
  }
  chunk('IDAT', ZLibEncoder(level: 1).convert(roh));
  chunk('IEND', const []);
  return Uint8List.fromList(bytes);
}

final List<int> _crcTabelle = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? (c >>> 1) ^ 0xEDB88320 : c >>> 1;
  }
  return c;
});

/// CRC-32 (PNG) über [daten].
int crc32(List<int> daten) {
  var crc = 0xFFFFFFFF;
  for (final b in daten) {
    crc = _crcTabelle[(crc ^ b) & 0xFF] ^ (crc >>> 8);
  }
  return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}

/// Minimaler RGB-Malgrund.
class Malgrund {
  Malgrund(this.breite, this.hoehe, int r, int g, int b)
    : px = Uint8List(breite * hoehe * 3) {
    for (var i = 0; i < breite * hoehe; i++) {
      px[i * 3] = r;
      px[i * 3 + 1] = g;
      px[i * 3 + 2] = b;
    }
  }

  final int breite;
  final int hoehe;
  final Uint8List px;

  void setze(int x, int y, int r, int g, int b) {
    if (x < 0 || y < 0 || x >= breite || y >= hoehe) return;
    final i = (y * breite + x) * 3;
    px[i] = r;
    px[i + 1] = g;
    px[i + 2] = b;
  }

  /// Senkrechte Linie über [yVon]…[bisY].
  void senkrecht(int x, int yVon, int bisY, int r, int g, int b) {
    for (var y = yVon; y <= bisY; y++) {
      setze(x, y, r, g, b);
    }
  }

  /// Waagerechte Linie über [xVon]…[bisX].
  void waagerecht(int y, int xVon, int bisX, int r, int g, int b) {
    for (var x = xVon; x <= bisX; x++) {
      setze(x, y, r, g, b);
    }
  }
}

/// Wellenform (oben) und Spektrogramm (unten, 0–[fMaxHz], standardmäßig
/// 6 kHz) von [wav] als PNG im Tablet-Format 1280 × 800; Rasterlinien alle
/// 50 ms bzw. [fMaxHz]/6, die Vorgaben in [markierteFrequenzen] als grüne
/// Linien.
Uint8List tonBild(
  Wav wav, {
  List<double> markierteFrequenzen = const [],
  double fMaxHz = 6000,
}) {
  const breite = 1280, hoehe = 800, rand = 60;
  final grafik = Malgrund(breite, hoehe, 14, 18, 38);
  const plotBreite = breite - 2 * rand;

  int xVon(double sekunden) =>
      rand + (sekunden / wav.dauerSekunden * plotBreite).round();

  // Raster: alle 50 ms eine senkrechte Linie über beide Tafeln (bei 10 ms
  // läge der Rasterabstand unter 8 Pixeln; die Rundung ergäbe ein
  // Streifen-Muster, das wie eine Amplitudenmodulation im Klang aussähe).
  for (var ms = 0; ms <= wav.dauerSekunden * 1000; ms += 50) {
    grafik.senkrecht(xVon(ms / 1000), 40, hoehe - 40, 52, 60, 92);
  }

  // Wellenform: Tafel 60…400, Peaks je Pixelspalte.
  const wellenMitte = 230, wellenHalb = 150;
  grafik.waagerecht(wellenMitte, rand, breite - rand, 70, 80, 120);
  final peak = wav.fensterPeak(0, wav.dauerSekunden).toDouble();
  for (var x = 0; x < plotBreite; x++) {
    final von = (x / plotBreite * wav.samples.length).floor();
    final bis = math.max(
      von + 1,
      ((x + 1) / plotBreite * wav.samples.length).ceil(),
    );
    var min = 0, max = 0;
    for (var i = von; i < bis && i < wav.samples.length; i++) {
      final v = wav.samples[i];
      if (v < min) min = v;
      if (v > max) max = v;
    }
    final yMin = wellenMitte - (max / peak * wellenHalb).round();
    final yMax = wellenMitte - (min / peak * wellenHalb).round();
    grafik.senkrecht(rand + x, yMin, yMax, 120, 220, 255);
  }

  // Spektrogramm: Tafel 440…760, linear 0–fMax; kurzes Fenster (2 ms),
  // Sprung 0,2 ms; Helligkeit aus Betrag in dB unter dem Maximum.
  const specOben = 440, specUnten = 760;
  final fMax = fMaxHz;
  const zeilen = (specUnten - specOben) ~/ 2;
  final fenster = wav.index(0.002);
  final spruenge = plotBreite ~/ 3;
  final betraege = List<double>.generate(spruenge * zeilen, (_) => 0);
  var maximal = 0.0;
  for (var s = 0; s < spruenge; s++) {
    final von = (s / spruenge * (wav.samples.length - fenster)).floor();
    for (var z = 0; z < zeilen; z++) {
      final f = (z + 0.5) / zeilen * fMax;
      var re = 0.0, im = 0.0;
      for (var i = 0; i < fenster; i++) {
        final w = 0.5 * (1 - math.cos(2 * math.pi * i / (fenster - 1)));
        final ph = 2 * math.pi * f * i / wav.sampleRate;
        final v = w * wav.samples[von + i];
        re += v * math.cos(ph);
        im -= v * math.sin(ph);
      }
      final betrag = math.sqrt(re * re + im * im);
      betraege[s * zeilen + z] = betrag;
      if (betrag > maximal) maximal = betrag;
    }
  }
  for (var s = 0; s < spruenge; s++) {
    for (var z = 0; z < zeilen; z++) {
      final dB = 20 * math.log(betraege[s * zeilen + z] / maximal) / math.ln10;
      final t = ((dB + 70) / 70).clamp(0.0, 1.0);
      // Farben: dunkelblau → violett → orange → hellgelb
      final r = (255 * math.pow(t, 1.4)).round();
      final g = (255 * math.pow(t, 2.6)).round();
      final b = (90 + 165 * (1 - t) * (1 - t) + 100 * math.pow(t, 9)).round();
      final y = specUnten - z * 2;
      for (var dx = 0; dx < 3; dx++) {
        for (var dy = 0; dy < 2; dy++) {
          grafik.setze(rand + s * 3 + dx, y - dy, r, g, b);
        }
      }
    }
  }
  final rasterHz = fMax / 6;
  for (var f = 0.0; f <= fMax + 1; f += rasterHz) {
    final y = specUnten - (f / fMax * zeilen).round() * 2;
    grafik.waagerecht(y, rand, breite - rand, 52, 60, 92);
  }
  for (final f in markierteFrequenzen) {
    final y = specUnten - (f / fMax * zeilen).round() * 2;
    grafik.waagerecht(y, rand, breite - rand, 80, 230, 120);
  }
  grafik.waagerecht(specOben - 20, rand, breite - rand, 90, 100, 140);
  return pngAusRgb(grafik.px, breite, hoehe);
}
