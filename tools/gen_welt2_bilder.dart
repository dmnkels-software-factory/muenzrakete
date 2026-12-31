// Ignoriere lint-Regeln des App-Pakets: dieses Skript ist ein reines
// Dart-Werkzeug ohne Flutter.
//
// tool: gen_welt2_bilder.dart
//
// Zeichnet die kleinen Grafiken der Welt 2 (Wunschmond, Issue „Sechs neue
// Welten mit 18 Minispielen“) als PNG nach assets/images/ – die Eisdiele
// (AP1: eis.png) und das Sparschwein-Rennen (AP2: blitz.png) – wie
// tools/gen_rakete.dart mit eigenem PNG-Encoder (CRC32 + zlib aus dart:io),
// ohne Paket-Abhängigkeit. In der App wird nichts im Code gezeichnet
// (Issue „Eigene Symbole statt Material-Icons und keine Zeichnungen im
// Code“): Die Formen entstehen hier, die App lädt die fertigen Dateien.
//
// Aufruf (aus dem Projektwurzelverzeichnis): dart run tools/gen_welt2_bilder.dart
// Die Ergebnisse werden committet; das Skript muss nicht Teil des Builds sein.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Kantenlänge der Bilder in Pixeln.
const int kante = 256;

/// Eine Farbe (RGB 0–255) mit Deckkraft 0–1.
class Farbe {
  const Farbe(this.r, this.g, this.b, [this.a = 1]);
  final int r, g, b;
  final double a;
}

// Farben der Eisdiele: Erdbeere, Minze, Waffel, Glanz.
const _erdbeere = Farbe(255, 120, 150);
const _erdbeereDunkel = Farbe(200, 70, 105);
const _minze = Farbe(120, 225, 190);
const _minzeDunkel = Farbe(60, 170, 135);
const _waffel = Farbe(225, 170, 100);
const _waffelDunkel = Farbe(165, 110, 55);
const _kontur = Farbe(60, 30, 40);
const _glanz = Farbe(255, 255, 255, 0.55);

/// Deckung eines Bildpunkts (x + 0.5, y + 0.5) durch einen Kreis.
double _kreis(double px, double py, double cx, double cy, double r) {
  final d = math.sqrt((px - cx) * (px - cx) + (py - cy) * (py - cy));
  return (r - d + 0.5).clamp(0.0, 1.0);
}

/// Deckung eines Bildpunkts durch ein Dreieck (konvex, Ecken im Uhrzeigersinn
/// oder dagegen – die Vorzeichen der Kanten werden umgedreht, wenn nötig).
double _dreieck(
  double px,
  double py,
  (double, double) a,
  (double, double) b,
  (double, double) c,
) {
  double seite((double, double) p, (double, double) q) {
    final ex = q.$1 - p.$1;
    final ey = q.$2 - p.$2;
    final laenge = math.sqrt(ex * ex + ey * ey);
    // Positiv links der Kante (Mathematik-Konvention: x rechts, y oben).
    return (ex * (py - p.$2) - ey * (px - p.$1)) / laenge;
  }

  final d1 = seite(a, b), d2 = seite(b, c), d3 = seite(c, a);
  final innen = (d1 >= 0 && d2 >= 0 && d3 >= 0) || (d1 <= 0 && d2 <= 0 && d3 <= 0);
  if (innen) {
    // Abstand zur nächsten Kante (negativ innen).
    final rand = math.min(d1.abs(), math.min(d2.abs(), d3.abs()));
    return (0.5 + rand).clamp(0.0, 1.0);
  }
  // Außerhalb: Abstand zum nächsten Kanten-STÜCK (nicht zur Geraden), damit
  // die Verlängerungen der Kanten nicht als Linien mitgezeichnet werden.
  double stueck((double, double) p, (double, double) q) {
    final ex = q.$1 - p.$1, ey = q.$2 - p.$2;
    final laenge2 = ex * ex + ey * ey;
    final t = (((px - p.$1) * ex + (py - p.$2) * ey) / laenge2).clamp(0.0, 1.0);
    final dx = px - (p.$1 + ex * t), dy = py - (p.$2 + ey * t);
    return math.sqrt(dx * dx + dy * dy);
  }

  final d = math.min(stueck(a, b), math.min(stueck(b, c), stueck(c, a)));
  return (0.5 - d).clamp(0.0, 1.0);
}

/// Malt [farbe] mit Deckung [deckung] über den Bildpunkt [i].
void _ueber(Float32List rgba, int i, Farbe farbe, double deckung) {
  final a = deckung * farbe.a;
  if (a <= 0) return;
  for (final (k, kanal) in [(0, farbe.r), (1, farbe.g), (2, farbe.b)]) {
    rgba[i + k] = kanal * a + rgba[i + k] * (1 - a);
  }
  rgba[i + 3] = math.max(rgba[i + 3], a * 255);
}

/// Zeichnet die Eisdiele: Waffel, zwei Kugeln, Glanz – jede Form zuerst in
/// Konturfarbe etwas größer, dann gefüllt.
Float32List _eis() {
  final bild = Float32List(kante * kante * 4);
  void form(double Function(double x, double y) deckung, Farbe farbe) {
    for (var y = 0; y < kante; y++) {
      for (var x = 0; x < kante; x++) {
        _ueber(bild, (y * kante + x) * 4, farbe, deckung(x + 0.5, y + 0.5));
      }
    }
  }

  final n = kante.toDouble();
  // Waffel: Spitze unten, Breite oben bei den Kugeln.
  (double, double) p(double x, double y) => (x * n, y * n);
  final spitze = p(0.5, 0.96);
  final links = p(0.33, 0.50);
  final rechts = p(0.67, 0.50);
  double waffel(double x, double y, double extra) {
    // „Größer“: Ecken vom Mittelpunkt weg bewegen.
    final mx = (spitze.$1 + links.$1 + rechts.$1) / 3;
    final my = (spitze.$2 + links.$2 + rechts.$2) / 3;
    (double, double) weit((double, double) q) {
      final dx = q.$1 - mx, dy = q.$2 - my;
      final laenge = math.sqrt(dx * dx + dy * dy);
      return (q.$1 + dx / laenge * extra, q.$2 + dy / laenge * extra);
    }

    return _dreieck(x, y, weit(spitze), weit(links), weit(rechts));
  }

  form((x, y) => waffel(x, y, 5), _kontur);
  form((x, y) => waffel(x, y, 0), _waffel);
  // Waffelgitter: drei dunkle Linien quer, von Kante zu Kante der Waffel.
  for (final t in [0.2, 0.4, 0.6]) {
    final y0 = spitze.$2 + (links.$2 - spitze.$2) * t;
    final xl = spitze.$1 + (links.$1 - spitze.$1) * (t + 0.08);
    final xr = spitze.$1 + (rechts.$1 - spitze.$1) * (t + 0.08);
    final schritte = ((xr - xl) / 1.5).ceil();
    for (var s = 0; s <= schritte; s++) {
      final x0 = xl + (xr - xl) * s / schritte;
      form((x, y) => _kreis(x, y, x0, y0, 2.0), _waffelDunkel);
    }
  }
  // Untere Kugel (Erdbeere), obere Kugel (Minze).
  final k1 = p(0.5, 0.45);
  final k2 = p(0.5, 0.30);
  form((x, y) => _kreis(x, y, k1.$1, k1.$2, 0.17 * n + 3), _kontur);
  form((x, y) => _kreis(x, y, k1.$1, k1.$2, 0.17 * n), _erdbeere);
  form((x, y) => _kreis(x, y, k2.$1, k2.$2, 0.15 * n + 3), _kontur);
  form((x, y) => _kreis(x, y, k2.$1, k2.$2, 0.15 * n), _minze);
  // Glanzpunkte oben links.
  form((x, y) => _kreis(x, y, k1.$1 - 0.07 * n, k1.$2 - 0.06 * n, 0.035 * n), _glanz);
  form((x, y) => _kreis(x, y, k2.$1 - 0.06 * n, k2.$2 - 0.05 * n, 0.03 * n), _glanz);
  // Ein paar Streusel auf der unteren Kugel.
  for (final (dx, dy, farbe) in [
    (-0.09, 0.03, _minzeDunkel),
    (0.08, 0.02, _minze),
    (0.02, 0.08, _erdbeereDunkel),
  ]) {
    form(
      (x, y) => _kreis(x, y, k1.$1 + dx * n, k1.$2 + dy * n, 3),
      farbe,
    );
  }
  return bild;
}

/// Zeichnet den kleinen Blitz des Sparschwein-Rennens (AP2): Rückmeldung,
/// wenn das Kind eine Münze ausgibt („Münze weg, kleines Blitz-Symbol“,
/// Entwurf Abschnitt 4). Zwei sich überlappende Dreiecke in Gold mit
/// dunkler Kontur – erst beide Konturen, dann beide Füllungen, damit im
/// Inneren keine Konturlinie durchscheint.
Float32List _blitz() {
  final bild = Float32List(kante * kante * 4);
  void form(double Function(double x, double y) deckung, Farbe farbe) {
    for (var y = 0; y < kante; y++) {
      for (var x = 0; x < kante; x++) {
        _ueber(bild, (y * kante + x) * 4, farbe, deckung(x + 0.5, y + 0.5));
      }
    }
  }

  // Oberer Strich (oben rechts nach links unten) und unterer Strich (oben
  // rechts nach unten links), überlappt in der Mitte.
  const oben = ((152.0, 20.0), (64.0, 150.0), (160.0, 150.0));
  const unten = ((96.0, 236.0), (110.0, 110.0), (196.0, 110.0));
  for (final (a, b, c) in [oben, unten]) {
    form((x, y) => _dreieck(x, y, a, b, c), _kontur);
  }
  // Füllung: Ecken 5 px zum Mittelpunkt hin, sodass die Konture als Rand
  // stehen bleibt.
  (double, double) innen((double, double) q, (double, double) m) {
    final dx = q.$1 - m.$1, dy = q.$2 - m.$2;
    final laenge = math.sqrt(dx * dx + dy * dy);
    return (q.$1 - dx / laenge * 5, q.$2 - dy / laenge * 5);
  }

  for (final (a, b, c) in [oben, unten]) {
    final m = ((a.$1 + b.$1 + c.$1) / 3, (a.$2 + b.$2 + c.$2) / 3);
    form(
      (x, y) => _dreieck(x, y, innen(a, m), innen(b, m), innen(c, m)),
      _blitzGold,
    );
  }
  return bild;
}

const _blitzGold = Farbe(255, 200, 61);

// ---------- PNG-Encoder (wie tools/gen_rakete.dart) ----------

final Uint32List _crcTabelle = _crcTabelleBauen();

Uint32List _crcTabelleBauen() {
  final t = Uint32List(256);
  for (var n = 0; n < 256; n++) {
    var c = n;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
    }
    t[n] = c;
  }
  return t;
}

int _crc32(List<int> daten) {
  var c = 0xFFFFFFFF;
  for (final b in daten) {
    c = _crcTabelle[(c ^ b) & 0xFF] ^ (c >> 8);
  }
  return (c ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}

Uint8List _bytes(ByteData d) =>
    d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes);

Uint8List _chunk(String typ, List<int> daten) {
  final out = BytesBuilder();
  out.add(_bytes(ByteData(4)..setUint32(0, daten.length)));
  final typBytes = typ.codeUnits;
  out.add(typBytes);
  out.add(daten);
  out.add(
    _bytes(ByteData(4)..setUint32(0, _crc32(<int>[...typBytes, ...daten]))),
  );
  return out.toBytes();
}

Uint8List _png(int breite, int hoehe, Float32List rgba) {
  final ihdr = ByteData(13)
    ..setUint32(0, breite)
    ..setUint32(4, hoehe)
    ..setUint8(8, 8)
    ..setUint8(9, 6)
    ..setUint8(10, 0)
    ..setUint8(11, 0)
    ..setUint8(12, 0);
  final roh = BytesBuilder();
  for (var y = 0; y < hoehe; y++) {
    roh.addByte(0);
    for (var x = 0; x < breite * 4; x++) {
      roh.addByte(rgba[y * breite * 4 + x].round().clamp(0, 255));
    }
  }
  final png = BytesBuilder();
  png.add([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  png.add(_chunk('IHDR', _bytes(ihdr)));
  png.add(_chunk('IDAT', zlib.encode(roh.toBytes())));
  png.add(_chunk('IEND', const []));
  return png.toBytes();
}

// ---------- Ausgabe ----------

void main() {
  final dateien = <String, Float32List>{
    'eis.png': _eis(),
    'blitz.png': _blitz(),
  };
  final ziel = Directory('assets/images')..createSync(recursive: true);
  for (final eintrag in dateien.entries) {
    final png = _png(kante, kante, eintrag.value);
    File('${ziel.path}/${eintrag.key}').writeAsBytesSync(png);
    stdout.writeln('${eintrag.key}: ${png.length} Bytes ($kante×$kante)');
  }
}
