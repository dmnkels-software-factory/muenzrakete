// Ignoriere lint-Regeln des App-Pakets: dieses Skript ist ein reines
// Dart-Werkzeug ohne Flutter.
//
// tool: gen_welt4_bilder.dart
//
// Zeichnet die kleinen Grafiken der Welt 4 (Schnäppchen-Stern, Issue „Sechs
// neue Welten mit 18 Minispielen“) als PNG nach assets/images/ – für die
// zwei Läden (AP7): die beiden Ladenfronten (`laden_rot.png`,
// `laden_blau.png`; die Waren sind die vorhandenen Bilder des Einkaufsladens,
// der Wunschliste und des Brauchwas); für die Kacheln der zwei noch nicht
// gebauten Orte: die Packungen (`packung_gross.png`, `packung_klein.png`,
// AP8) sowie Lupe und Prozent-Symbol (`lupe.png`, `prozent.png`, AP9) – wie
// tools/gen_welt3_bilder.dart mit eigenem PNG-Encoder (CRC32 + zlib aus
// dart:io), ohne Paket-Abhängigkeit. In der App wird nichts im Code
// gezeichnet (Issue „Eigene Symbole statt Material-Icons und keine
// Zeichnungen im Code“): Die Formen entstehen hier, die App lädt die
// fertigen Dateien.
//
// Aufruf (aus dem Projektwurzelverzeichnis): dart run tools/gen_welt4_bilder.dart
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

const _kontur = Farbe(56, 36, 48);
const _glanz = Farbe(255, 255, 255, 0.55);

// ---------- Formen (wie tools/gen_welt3_bilder.dart) ----------

/// Deckung eines Bildpunkts (x + 0.5, y + 0.5) durch einen Kreis.
double _kreis(double px, double py, double cx, double cy, double r) {
  final d = math.sqrt((px - cx) * (px - cx) + (py - cy) * (py - cy));
  return (r - d + 0.5).clamp(0.0, 1.0);
}

/// Deckung durch ein rundes Rechteck (signierter Abstand).
double _rundRect(
  double px,
  double py,
  double x0,
  double y0,
  double x1,
  double y1,
  double r,
) {
  final cx = (x0 + x1) / 2, cy = (y0 + y1) / 2;
  final hx = (x1 - x0) / 2 - r, hy = (y1 - y0) / 2 - r;
  final qx = (px - cx).abs() - hx, qy = (py - cy).abs() - hy;
  final ax = math.max(qx, 0), ay = math.max(qy, 0);
  final d = math.sqrt(ax * ax + ay * ay) + math.min(math.max(qx, qy), 0) - r;
  return (0.5 - d).clamp(0.0, 1.0);
}

/// Deckung durch einen dicken Strich (Kapsel) von [a] nach [b] mit [breite].
double _strich(
  double px,
  double py,
  (double, double) a,
  (double, double) b,
  double breite,
) {
  final ex = b.$1 - a.$1, ey = b.$2 - a.$2;
  final laenge2 = ex * ex + ey * ey;
  final t = laenge2 == 0
      ? 0.0
      : (((px - a.$1) * ex + (py - a.$2) * ey) / laenge2).clamp(0.0, 1.0);
  final dx = px - (a.$1 + ex * t), dy = py - (a.$2 + ey * t);
  return (breite / 2 - math.sqrt(dx * dx + dy * dy) + 0.5).clamp(0.0, 1.0);
}

/// Eine Leinwand mit einer `form`-Funktion, die [farbe] mit der Deckung
/// `deckung(x, y)` über jeden Bildpunkt malt.
class _Leinwand {
  final Float32List bild = Float32List(kante * kante * 4);

  void form(double Function(double x, double y) deckung, Farbe farbe) {
    for (var y = 0; y < kante; y++) {
      for (var x = 0; x < kante; x++) {
        final i = (y * kante + x) * 4;
        final a = deckung(x + 0.5, y + 0.5) * farbe.a;
        if (a <= 0) continue;
        bild[i] = farbe.r * a + bild[i] * (1 - a);
        bild[i + 1] = farbe.g * a + bild[i + 1] * (1 - a);
        bild[i + 2] = farbe.b * a + bild[i + 2] * (1 - a);
        bild[i + 3] = math.max(bild[i + 3], a * 255);
      }
    }
  }

  /// Malt eine Fläche mit Kontur-Zusatz-Parameter (ohne Zusatz) in [farbe].
  void formFlaeche(double Function(double x, double y, double extra) flaeche, Farbe farbe) {
    form((x, y) => flaeche(x, y, 0), farbe);
  }

  /// Eine Form mit Kontur: erst in [_kontur] um [rand] px größer, dann
  /// gefüllt – [umRand] vergrößert die Deckungsfläche (z. B. Radius + rand).
  void mitKontur(
    double Function(double x, double y, double extra) flaeche,
    Farbe farbe, {
    double rand = 5,
  }) {
    form((x, y) => flaeche(x, y, rand), _kontur);
    form((x, y) => flaeche(x, y, 0), farbe);
  }
}

/// Ein rundes Rechteck um [extra] px größer (für [mitKontur]).
double Function(double, double, double) _rr(
  double x0,
  double y0,
  double x1,
  double y1,
  double r,
) => (x, y, e) => _rundRect(x, y, x0 - e, y0 - e, x1 + e, y1 + e, r + e);

/// Ein Kreis um [extra] px größer.
double Function(double, double, double) _kr(double cx, double cy, double r) =>
    (x, y, e) => _kreis(x, y, cx, cy, r + e);

/// Deckungsfläche eines Kreises (ohne Kontur-Zusatz).
double Function(double, double) _kreisForm(double cx, double cy, double r) =>
    (x, y) => _kreis(x, y, cx, cy, r);

/// Deckungsfläche eines Strichs (ohne Kontur-Zusatz).
double Function(double, double) _strichForm(
  (double, double) a,
  (double, double) b,
  double breite,
) => (x, y) => _strich(x, y, a, b, breite);

/// Rechteckform (x0, y0, x1, y1) als Deckungsfläche.
double Function(double, double, double) _rect(
  num x0,
  num y0,
  num x1,
  num y1,
) => (px, py, e) =>
    (px >= x0 - e && px <= x1 + e && py >= y0 - e && py <= y1 + e)
    ? 1.0
    : 0.0;

// ---------- Farben der Welt 4 ----------

const _rot = Farbe(235, 75, 85);
const _dunkelrot = Farbe(180, 45, 60);
const _blau = Farbe(90, 190, 240);
const _dunkelblau = Farbe(50, 110, 190);
const _gelb = Farbe(255, 205, 60);
const _weiss = Farbe(255, 255, 255);
const _creme = Farbe(250, 240, 220);
const _karton = Farbe(205, 160, 100);
const _kartonDunkel = Farbe(165, 120, 65);
const _fenster = Farbe(170, 225, 255);
const _holz = Farbe(200, 150, 95);
const _grau = Farbe(120, 125, 140);
const _steinDunkel = Farbe(90, 90, 110);

// ---------- Zwei Läden (AP7) ----------

/// Eine Ladenfront mit Markise in [farbe] (rot oder blau): Schild, gestreifte
/// Markise mit Rundbogen, Schaufenster und Tür – beide Läden unterscheiden
/// sich nur durch die Farbe, damit das Kind sie ohne Lesen unterscheidet.
Float32List _laden(Farbe farbe, Farbe farbeDunkel) {
  final l = _Leinwand();
  // Fassade.
  l.form((x, y) => _rr(28, 92, 228, 236, 14)(x, y, 5), _kontur);
  l.form((x, y) => _rr(28, 92, 228, 236, 14)(x, y, 0), _creme);
  // Schild über der Markise mit einem Punkt in der Ladenfarbe.
  l.form((x, y) => _rr(56, 24, 200, 66, 12)(x, y, 5), _kontur);
  l.form((x, y) => _rr(56, 24, 200, 66, 12)(x, y, 0), _weiss);
  l.mitKontur(_kr(128, 45, 13), farbe);
  // Schaufenster und Tür.
  l.form((x, y) => _rr(44, 140, 136, 206, 10)(x, y, 5), _kontur);
  l.form((x, y) => _rr(44, 140, 136, 206, 10)(x, y, 0), _fenster);
  l.form(_strichForm((60, 196), (92, 150), 8), _glanz);
  l.form((x, y) => _rr(152, 128, 212, 236, 10)(x, y, 5), _kontur);
  l.form((x, y) => _rr(152, 128, 212, 236, 10)(x, y, 0), farbeDunkel);
  l.form(_kreisForm(202, 184, 6), _gelb);
  // Markise: gestreifter Boden mit Rundbögen am Saum.
  l.form((x, y) => _rr(16, 70, 240, 112, 12)(x, y, 5), _kontur);
  l.form((x, y) => _rr(16, 70, 240, 112, 12)(x, y, 0), farbe);
  for (var x0 = 16.0; x0 < 240; x0 += 48) {
    l.formFlaeche(_rect(x0 + 22, 70, x0 + 46, 112), _weiss);
  }
  for (var x0 = 16.0; x0 < 240; x0 += 48) {
    l.form((x, y) => _kr(x0 + 12, 112, 12)(x, y, 5), _kontur);
    l.form((x, y) => _kr(x0 + 12, 112, 12)(x, y, 0), farbe);
    l.form((x, y) => _kr(x0 + 36, 112, 12)(x, y, 5), _kontur);
    l.form((x, y) => _kr(x0 + 36, 112, 12)(x, y, 0), _weiss);
  }
  // Boden unter dem Laden.
  l.form((x, y) => _rr(20, 228, 236, 244, 8)(x, y, 5), _kontur);
  l.form((x, y) => _rr(20, 228, 236, 244, 8)(x, y, 0), _steinDunkel);
  return l.bild;
}

/// Der rote Laden.
Float32List _ladenRot() => _laden(_rot, _dunkelrot);

/// Der blaue Laden.
Float32List _ladenBlau() => _laden(_blau, _dunkelblau);

// ---------- Große oder kleine Packung (Kachel bis AP8) ----------

/// Ein Karton in [groesse] („groß“ oder „klein“): derselbe Karton in zwei
/// Größen mit einem Etikett – die große Packung trägt drei Punkte, die kleine
/// einen (Inhalt als Stück-Symbole).
Float32List _packung(bool gross) {
  final l = _Leinwand();
  final (x0, y0, x1, y1) = gross ? (40.0, 56.0, 216.0, 224.0) : (80.0, 112.0, 176.0, 224.0);
  // Karton.
  l.form((x, y) => _rr(x0, y0, x1, y1, 10)(x, y, 5), _kontur);
  l.form((x, y) => _rr(x0, y0, x1, y1, 10)(x, y, 0), _karton);
  // Deckel-Falte und Klebestreifen.
  l.formFlaeche(_rect(x0, y0, x1, y0 + (y1 - y0) * 0.2), _kartonDunkel);
  l.formFlaeche(_rect((x0 + x1) / 2 - 8, y0, (x0 + x1) / 2 + 8, y0 + (y1 - y0) * 0.2), _gelb);
  // Etikett mit Stück-Punkten.
  final mitteX = (x0 + x1) / 2, mitteY = y0 + (y1 - y0) * 0.6;
  l.formFlaeche(_rr(x0 + 16, mitteY - 22, x1 - 16, mitteY + 22, 8), _weiss);
  final punkte = gross ? 3 : 1;
  final abstand = gross ? 28.0 : 0.0;
  for (var i = 0; i < punkte; i++) {
    l.form(_kreisForm(mitteX + (i - (punkte - 1) / 2) * abstand, mitteY, 9), _rot);
  }
  return l.bild;
}

/// Die große Packung.
Float32List _packungGross() => _packung(true);

/// Die kleine Packung.
Float32List _packungKlein() => _packung(false);

// ---------- Angebots-Detektiv (Kachel bis AP9) ----------

/// Eine Lupe: dunkler Ring mit hellem Glas und Griff – „Schau genau hin!“.
Float32List _lupe() {
  final l = _Leinwand();
  // Griff (schräg nach rechts unten) unter dem Ring.
  l.form(_strichForm((158, 158), (216, 216), 34), _kontur);
  l.form(_strichForm((158, 158), (216, 216), 24), _holz);
  // Ring und Glas.
  l.mitKontur(_kr(106, 106, 72), _grau);
  l.form(_kreisForm(106, 106, 56), _fenster);
  l.form(_strichForm((74, 84), (98, 58), 10), _glanz);
  l.form(_strichForm((86, 128), (118, 84), 6), _glanz);
  return l.bild;
}

/// Das Prozent-Symbol des Sonderangebots: roter Kreis mit weißem „%“.
Float32List _prozent() {
  final l = _Leinwand();
  l.mitKontur(_kr(128, 128, 96), _rot);
  // Schrägstrich.
  l.form(_strichForm((82, 178), (174, 78), 18), _weiss);
  // Die zwei Punkte.
  l.form(_kreisForm(90, 92, 22), _weiss);
  l.form(_kreisForm(166, 166, 22), _weiss);
  return l.bild;
}

// ---------- PNG-Encoder (wie tools/gen_welt2_bilder.dart) ----------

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
    // Zwei Läden (AP7): die beiden Ladenfronten.
    'laden_rot.png': _ladenRot(),
    'laden_blau.png': _ladenBlau(),
    // Große oder kleine Packung (AP8): die Kachel bis das Spiel kommt.
    'packung_gross.png': _packungGross(),
    'packung_klein.png': _packungKlein(),
    // Angebots-Detektiv (AP9): Lupe und Prozent-Symbol.
    'lupe.png': _lupe(),
    'prozent.png': _prozent(),
  };
  final ziel = Directory('assets/images')..createSync(recursive: true);
  for (final eintrag in dateien.entries) {
    final png = _png(kante, kante, eintrag.value);
    File('${ziel.path}/${eintrag.key}').writeAsBytesSync(png);
    stdout.writeln('${eintrag.key}: ${png.length} Bytes ($kante×$kante)');
  }
}
