// Ignoriere lint-Regeln des App-Pakets: dieses Skript ist ein reines
// Dart-Werkzeug ohne Flutter.
//
// tool: gen_welt6_bilder.dart
//
// Zeichnet die kleinen Grafiken der Welt 6 (Zinsinsel, Issue „Sechs neue
// Welten mit 18 Minispielen“) als PNG nach assets/images/ – für die
// Bäumchen-Bank (AP13): das Bäumchen in vier Wachstumsstufen auf seinem
// Erdhügel (`baeumchen_0.png` Setzling, `baeumchen_1.png` klein,
// `baeumchen_2.png` groß, `baeumchen_3.png` groß mit goldenen Früchten – die
// Früchte sind die Zinsen; `baeumchen_3.png` ist zugleich das Kachel-Bild),
// eine einzelne Frucht (`frucht.png`, Abzeichen der Belohnung), eine Münze
// mit Kreispfeil (`leihen.png`: Geld geht weg und kommt zurück – Bild der
// Kachel „Erst sparen oder gleich leihen“, AP15, zusammen mit dem
// Sparschwein) und für „Leihen kostet etwas“ (AP14) eine offene Hand mit
// drei goldenen und einer roten Münze (`leihen_hand.png`: Kachel und Knopf
// „Geld nehmen“) sowie die rote Münze (`muenze_rot.png`: die Münze, die das
// Leihen kostet – sie kommt aus dem eigenen Beutel des Kindes). Wie
// tools/gen_welt5_bilder.dart mit eigenem PNG-Encoder (CRC32 + zlib aus
// dart:io), ohne Paket-Abhängigkeit. In der App wird nichts im Code
// gezeichnet: Die Formen entstehen hier, die App lädt die fertigen Dateien.
//
// Aufruf (aus dem Projektwurzelverzeichnis): dart run tools/gen_welt6_bilder.dart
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

// ---------- Formen (wie tools/gen_welt5_bilder.dart) ----------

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

/// Deckung durch eine Ellipse mit den Halbachsen (rx, ry) um (cx, cy).
double _ellipse(
  double px,
  double py,
  double cx,
  double cy,
  double rx,
  double ry,
) {
  final dx = (px - cx) / rx, dy = (py - cy) / ry;
  final d = 1 - math.sqrt(dx * dx + dy * dy);
  return (d * math.min(rx, ry) + 0.5).clamp(0.0, 1.0);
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

  /// Eine Form mit Kontur: erst in [_kontur] um [rand] px größer, dann
  /// gefüllt.
  void mitKontur(
    double Function(double x, double y, double extra) flaeche,
    Farbe farbe, {
    double rand = 5,
  }) {
    form((x, y) => flaeche(x, y, rand), _kontur);
    form((x, y) => flaeche(x, y, 0), farbe);
  }
}

/// Ein Kreis um [extra] px größer (für [mitKontur]).
double Function(double, double, double) _kr(double cx, double cy, double r) =>
    (x, y, e) => _kreis(x, y, cx, cy, r + e);

/// Ein rundes Rechteck um [extra] px größer (für [mitKontur]).
double Function(double, double, double) _rr(
  double x0,
  double y0,
  double x1,
  double y1,
  double r,
) =>
    (x, y, e) => _rundRect(x, y, x0 - e, y0 - e, x1 + e, y1 + e, r + e);

/// Eine Ellipse um [extra] px größer (für [mitKontur]).
double Function(double, double, double) _el(
  double cx,
  double cy,
  double rx,
  double ry,
) =>
    (x, y, e) => _ellipse(x, y, cx, cy, rx + e, ry + e);

/// Deckungsfläche eines Strichs (ohne Kontur-Zusatz).
double Function(double, double) _strichForm(
  (double, double) a,
  (double, double) b,
  double breite,
) =>
    (x, y) => _strich(x, y, a, b, breite);

// ---------- Farben der Welt 6 ----------

const _stamm = Farbe(150, 98, 52);
const _stammDunkel = Farbe(112, 70, 36);
const _blatt = Farbe(96, 190, 90);
const _blattHell = Farbe(150, 226, 120);
const _erde = Farbe(132, 88, 54);
const _erdeDunkel = Farbe(96, 60, 34);
const _frucht = Farbe(255, 200, 60);
const _gold = Farbe(255, 200, 60);
const _goldHell = Farbe(255, 228, 130);
const _weiss = Farbe(255, 255, 255, 0.6);
const _tuerkis = Farbe(70, 200, 190);
const _tuerkisDunkel = Farbe(40, 150, 145);
const _rot = Farbe(255, 93, 93);
const _rotDunkel = Farbe(190, 40, 56);
const _rotHell = Farbe(255, 150, 150);
const _haut = Farbe(246, 200, 160);
const _hautDunkel = Farbe(214, 160, 120);

// ---------- Bäumchen-Bank (AP13) ----------

/// Zeichnet den Erdhügel, in dem das Geld liegt: ein brauner Hügel am
/// unteren Rand mit dunkler Erde um den Stamm.
void _erdeUndHuegel(_Leinwand l) {
  l.mitKontur(_el(128, 256, 110, 40), _erde);
  l.form((x, y) => _ellipse(x, y, 128, 238, 54, 12), _erdeDunkel);
}

/// Das Bäumchen in der Wachstumsstufe [stufe] (0 Setzling, 1 klein, 2 groß,
/// 3 groß mit Früchten) auf seinem Erdhügel – in allen Stufen an derselben
/// Stelle, damit die App beim Wachsen nur das Bild wechselt.
Float32List _baeumchen(int stufe) {
  final l = _Leinwand();
  // Stamm (hinter der Krone, vor dem Hügel).
  switch (stufe) {
    case 0:
      l.mitKontur(_rr(123, 192, 133, 238, 5), _stamm);
    case 1:
      l.mitKontur(_rr(119, 168, 137, 238, 7), _stamm);
    default:
      l.mitKontur(_rr(113, 128, 143, 238, 10), _stamm);
  }
  // Krone: zuerst alle Kreise in Kontur, dann gefüllt (eine gemeinsame
  // Silhouette statt einzelner Kreise mit Rändern).
  final List<(double, double, double)> kronenKreise;
  switch (stufe) {
    case 0:
      kronenKreise = [(102, 180, 20), (154, 180, 20), (128, 164, 17)];
    case 1:
      kronenKreise = [(128, 148, 38), (100, 166, 24), (156, 166, 24)];
    default:
      kronenKreise = [(128, 116, 58), (90, 140, 38), (166, 140, 38)];
  }
  for (final (cx, cy, r) in kronenKreise) {
    l.form((x, y) => _kreis(x, y, cx, cy, r + 5), _kontur);
  }
  for (final (cx, cy, r) in kronenKreise.reversed) {
    l.form((x, y) => _kreis(x, y, cx, cy, r), _blatt);
  }
  // Glanz oben links in der Krone.
  final (gx, gy, gr) = kronenKreise.first;
  l.form(
    (x, y) => _kreis(x, y, gx - gr * 0.35, gy - gr * 0.35, gr * 0.3),
    _blattHell,
  );
  // Früchte (Stufe 3): goldene Kugeln mit Glanzpunkt – die Zinsen.
  if (stufe == 3) {
    for (final (fx, fy) in <(double, double)>[
      (104, 98),
      (152, 84),
      (128, 136),
      (84, 146),
      (172, 146),
      (150, 164),
    ]) {
      l.mitKontur(_kr(fx, fy, 12), _frucht);
      l.form((x, y) => _kreis(x, y, fx - 4, fy - 4, 3), _weiss);
    }
  }
  _erdeUndHuegel(l);
  return l.bild;
}

/// Eine einzelne goldene Frucht mit Stiel und Blatt (Abzeichen der Belohnung).
Float32List _fruchtBild() {
  final l = _Leinwand();
  l.form(_strichForm((128, 70), (136, 36), 10), _kontur);
  l.form(_strichForm((128, 70), (136, 36), 5), _stammDunkel);
  l.mitKontur(_el(166, 46, 30, 16), _blatt);
  l.mitKontur(_kr(128, 150, 78), _frucht);
  l.form((x, y) => _kreis(x, y, 100, 118, 18), _weiss);
  return l.bild;
}

/// Eine Münze mit türkisem Kreispfeil: Geld geht weg und kommt zurück –
/// „Leihen“ (Kachel des noch nicht gebauten Orts, AP14).
Float32List _leihen() {
  final l = _Leinwand();
  l.mitKontur(_kr(128, 134, 72), _gold);
  l.form(
    (x, y) => _kreis(x, y, 128, 134, 52) * (1 - _kreis(x, y, 128, 134, 44)),
    _goldHell,
  );
  l.form((x, y) => _kreis(x, y, 104, 110, 12), _weiss);
  // Kreispfeil: ein flacher Ellipsenbogen von links über oben nach rechts
  // (im Uhrzeigersinn) als Strichkette, am rechten Ende eine Pfeilspitze.
  (double, double) punkt(double winkel) {
    const rx = 100.0, ry = 66.0;
    return (128 + rx * math.cos(winkel), 136 - ry * math.sin(winkel));
  }

  const start = 1.15 * math.pi;
  const ende = -0.1 * math.pi;
  const segmente = 30;
  (double, double) bogenPunkt(int i) =>
      punkt(start + (ende - start) * i / segmente);
  for (var i = 0; i < segmente; i++) {
    l.form(_strichForm(bogenPunkt(i), bogenPunkt(i + 1), 18), _kontur);
  }
  for (var i = 0; i < segmente; i++) {
    l.form(_strichForm(bogenPunkt(i), bogenPunkt(i + 1), 9), _tuerkis);
  }
  // Pfeilspitze am rechten Ende: Schenkel gegen die Bogenrichtung und quer
  // dazu (erst Kontur, dann dunkler türkis).
  final spitze = bogenPunkt(segmente);
  final davor = bogenPunkt(segmente - 1);
  final dx = spitze.$1 - davor.$1, dy = spitze.$2 - davor.$2;
  final laenge = math.sqrt(dx * dx + dy * dy);
  final (tx, ty) = (dx / laenge, dy / laenge); // Bogenrichtung an der Spitze
  final (px, py) = (-ty, tx); // quer dazu
  (double, double) schenkel(double seitlich) => (
    spitze.$1 - tx * 30 + px * seitlich,
    spitze.$2 - ty * 30 + py * seitlich,
  );
  final schenkelA = schenkel(16);
  final schenkelB = schenkel(-16);
  l.form(_strichForm(spitze, schenkelA, 18), _kontur);
  l.form(_strichForm(spitze, schenkelB, 18), _kontur);
  l.form(_strichForm(spitze, schenkelA, 9), _tuerkisDunkel);
  l.form(_strichForm(spitze, schenkelB, 9), _tuerkisDunkel);
  return l.bild;
}

/// Die rote Münze („Leihen kostet etwas“, AP14): so groß wie ein ganzes
/// Stück, in Rot mit dunklem Rand – ohne Wertzahl, denn was sie kostet zeigt
/// die Stückelung daneben (in Stufe 3 die Ziffer). Sie ist die Münze, die das
/// Kind zusätzlich aus seinem eigenen Beutel zurückgibt.
Float32List _roteMuenze() {
  final l = _Leinwand();
  l.mitKontur(_kr(128, 128, 100), _rot);
  l.form(
    (x, y) => _kreis(x, y, 128, 128, 80) * (1 - _kreis(x, y, 128, 128, 70)),
    _rotDunkel,
  );
  l.form((x, y) => _kreis(x, y, 128, 128, 56), _rotHell);
  l.form((x, y) => _kreis(x, y, 96, 94, 16), _weiss);
  return l.bild;
}

/// Eine offene Hand mit drei goldenen und einer roten Münze darüber
/// („Leihen kostet etwas“, AP14): Kosmo reicht Geld, eine Münze kommt teurer
/// zurück – ohne Lesen erkennbar als Kachel-Bild und Knopf „Geld nehmen“.
Float32List _leihenHand() {
  final l = _Leinwand();
  // Daumen (Kapsel von der linken Handkante nach oben links).
  l.form(_strichForm((78, 206), (40, 172), 34), _kontur);
  l.form(_strichForm((78, 206), (40, 172), 24), _haut);
  // Vier Finger als runde Rechtecke, erst alle Konturen, dann gefüllt.
  for (final x in [72.0, 104.0, 136.0, 168.0]) {
    l.form(
      (px, py) => _rundRect(px, py, x - 17, 145, x + 17, 204, 12),
      _kontur,
    );
  }
  for (final x in [72.0, 104.0, 136.0, 168.0]) {
    l.form(
      (px, py) => _rundRect(px, py, x - 12, 150, x + 12, 204, 12),
      _haut,
    );
  }
  // Handfläche (Ellipse) über den Fingerwurzeln.
  l.mitKontur(_el(128, 200, 72, 40), _haut);
  l.form((x, y) => _ellipse(x, y, 150, 212, 26, 12), _hautDunkel);
  // Münzen darüber: hinten drei goldene, davor eine rote.
  for (final (cx, cy) in <(double, double)>[(74, 78), (128, 64), (182, 78)]) {
    l.mitKontur(_kr(cx, cy, 30), _gold);
    l.form((x, y) => _kreis(x, y, cx - 9, cy - 9, 6), _weiss);
  }
  l.mitKontur(_kr(128, 122, 36), _rot);
  l.form(
    (x, y) => _kreis(x, y, 128, 122, 28) * (1 - _kreis(x, y, 128, 122, 22)),
    _rotDunkel,
  );
  l.form((x, y) => _kreis(x, y, 116, 110, 7), _weiss);
  return l.bild;
}

// ---------- PNG-Encoder (wie tools/gen_welt5_bilder.dart) ----------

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
    // Bäumchen-Bank: vier Wachstumsstufen (Setzling → groß mit Früchten).
    'baeumchen_0.png': _baeumchen(0),
    'baeumchen_1.png': _baeumchen(1),
    'baeumchen_2.png': _baeumchen(2),
    'baeumchen_3.png': _baeumchen(3),
    // Abzeichen der Belohnung: eine einzelne Frucht.
    'frucht.png': _fruchtBild(),
    // Münze mit Kreispfeil (Kachel „Erst sparen oder gleich leihen“, AP15).
    'leihen.png': _leihen(),
    // Leihen kostet etwas (AP14): Hand mit Geld und die rote Münze.
    'leihen_hand.png': _leihenHand(),
    'muenze_rot.png': _roteMuenze(),
  };
  final ziel = Directory('assets/images')..createSync(recursive: true);
  for (final eintrag in dateien.entries) {
    final png = _png(kante, kante, eintrag.value);
    File('${ziel.path}/${eintrag.key}').writeAsBytesSync(png);
    stdout.writeln('${eintrag.key}: ${png.length} Bytes ($kante×$kante)');
  }
}
