// Ignoriere lint-Regeln des App-Pakets: dieses Skript ist ein reines
// Dart-Werkzeug ohne Flutter.
//
// tool: gen_rakete.dart
//
// Erzeugt die Grafiken der Fortschritts-Rakete (Issue „Sechs neue Welten …“,
// AP6, R5): den Rumpf und die sieben Raketenteile als übereinanderliegende
// PNG-Ebenen gleicher Größe unter `assets/images/rakete/` – jedes Teil in
// Farbe (`<name>.png`) und als gestrichelte Umriss-Silhouette für ein noch
// fehlendes Teil (`<name>_riss.png`). In der App wird nichts im Code
// gezeichnet (Konvention „Grafiken sind Assets“, wie `gen_icon.dart`).
//
// Lauf: `dart run tools/gen_rakete.dart` – die Ergebnisse werden committet,
// das Skript muss nicht Teil des Builds sein. Bewusst ohne Paket-
// Abhängigkeiten: Die Formen werden als Abstandsfelder gerastert, PNG wird
// hier selbst geschrieben (CRC32 + zlib aus dart:io).
//
// Zur Sichtkontrolle schreibt das Skript zusätzlich eine Zusammenstellung
// aller Teile nach `build/rakete-vorschau.png` (nicht Teil der App).
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

// ---------- Leinwand ----------

/// Breite und Höhe einer Ebene in Pixeln (Seitenverhältnis 1 : 2).
const int breite = 320;
const int hoehe = 640;

/// Mitte der Rakete (x).
const double mitte = breite / 2;

// ---------- Farben ----------
const _kontur = Color(0x1C, 0x2B, 0x4D); // dünne dunkle Kontur
const _rumpf = Color(0xF4, 0xF6, 0xFF); // helles Weiß des Rumpfs
const _rumpfSchatten = Color(0xD9, 0xDF, 0xF2); // unterer Rand des Rumpfs
const _fluegel = Color(0xFF, 0x6B, 0x6B);
const _violett = Color(0x7B, 0x4D, 0xFF);
const _gold = Color(0xFF, 0xB2, 0x1E);
const _duese = Color(0x4A, 0x55, 0x78);
const _flamme = Color(0xFF, 0x7A, 0x45);
const _flammeKern = Color(0xFF, 0xD1, 0x66);
const _fensterRand = Color(0x3A, 0x6B, 0xFF);
const _glas = Color(0xBD, 0xE8, 0xFF);
const _metall = Color(0x8F, 0xA3, 0xC8); // Antenne, Landebeine – und der Riss

/// Strichstärke der Kontur in Pixeln.
const double konturBreite = 3;

/// Farbe und Maße der gestrichelten Silhouette (fehlendes Teil).
const double rissBreite = 3.2;
const double rissStrich = 12;
const double rissLuecke = 9;

class Color {
  const Color(this.r, this.g, this.b, [this.a = 1]);
  final double r, g, b;
  final double a;
}

// ---------- Abstandsfelder ----------

typedef Sdf = double Function(double x, double y);

double _hypot(double dx, double dy) => math.sqrt(dx * dx + dy * dy);

Sdf kreis(double cx, double cy, double r) =>
    (x, y) => _hypot(x - cx, y - cy) - r;

Sdf ellipse(double cx, double cy, double rx, double ry) => (x, y) {
  final k = _hypot((x - cx) / rx, (y - cy) / ry);
  return (k - 1) * math.min(rx, ry);
};

/// Abgerundetes Rechteck (alle Ecken [r]).
Sdf kasten(double x0, double y0, double x1, double y1, double r) => (x, y) {
  final cx = (x0 + x1) / 2, cy = (y0 + y1) / 2;
  final hx = (x1 - x0) / 2 - r, hy = (y1 - y0) / 2 - r;
  final dx = (x - cx).abs() - hx, dy = (y - cy).abs() - hy;
  final aussen = _hypot(math.max(dx, 0), math.max(dy, 0));
  final innen = math.min(math.max(dx, dy), 0);
  return aussen + innen - r;
};

/// Beliebiges (auch nicht-konvexes) Polygon: Abstand zu den Kanten, Vorzeichen
/// über die Gerade-Ungerade-Regel.
Sdf polygon(List<(double, double)> p) => (x, y) {
  var d = 1e18;
  var innen = false;
  final n = p.length;
  for (var i = 0, j = n - 1; i < n; j = i++) {
    final (xi, yi) = p[i];
    final (xj, yj) = p[j];
    final ex = xj - xi, ey = yj - yi;
    final wx = x - xi, wy = y - yi;
    final t = ((wx * ex + wy * ey) / (ex * ex + ey * ey)).clamp(0.0, 1.0);
    final bx = wx - ex * t, by = wy - ey * t;
    d = math.min(d, bx * bx + by * by);
    if ((yi > y) != (yj > y) && x < xi + (y - yi) / (yj - yi) * ex) {
      innen = !innen;
    }
  }
  return (innen ? -1 : 1) * math.sqrt(d);
};

Sdf vereinen(Sdf a, Sdf b) => (x, y) => math.min(a(x, y), b(x, y));
Sdf weichVereinen(Sdf a, Sdf b, double k) => (x, y) {
  final d1 = a(x, y), d2 = b(x, y);
  final h = (0.5 + 0.5 * (d2 - d1) / k).clamp(0.0, 1.0);
  return d2 + (d1 - d2) * h - k * h * (1 - h);
};

/// Schneidet alles oberhalb von [yGrenze] weg (bleibt: y ≥ yGrenze).
Sdf unterhalb(Sdf a, double yGrenze) =>
    (x, y) => math.max(a(x, y), yGrenze - y);

/// Schneidet alles unterhalb von [yGrenze] weg (bleibt: y ≤ yGrenze).
Sdf oberhalb(Sdf a, double yGrenze) =>
    (x, y) => math.max(a(x, y), y - yGrenze);

/// Vergrößert die Form um [r] (runde Ecken).
Sdf aufblaehen(Sdf a, double r) => (x, y) => a(x, y) - r;

/// Verkleinert die Form um [r].
Sdf schrumpfen(Sdf a, double r) => (x, y) => a(x, y) + r;

/// Spiegelt ein Feld an der senkrechten Mittelachse.
Sdf spiegeln(Sdf a) => (x, y) => a(breite - x, y);

/// Stern mit [spitzen] Zacken, Außenradius [aussen], Innenradius [innen].
List<(double, double)> sternPunkte(
  double cx,
  double cy,
  double aussen,
  double innen,
  int spitzen,
) => [
  for (var i = 0; i < spitzen * 2; i++)
    (
      cx +
          math.cos(-math.pi / 2 + i * math.pi / spitzen) *
              (i.isEven ? aussen : innen),
      cy +
          math.sin(-math.pi / 2 + i * math.pi / spitzen) *
              (i.isEven ? aussen : innen),
    ),
];

// ---------- Die Rakete und ihre Teile ----------

/// Ober- und Unterkante des Rumpfs und seine Halbbreite.
const double _rumpfOben = 196; // Übergang Nase → Rumpf
const double _rumpfUnten = 520;
const double _halbBreite = 56;

/// Nase: halbe Ellipse über dem Rumpf (Spitze bei y = 80).
Sdf _nase() => oberhalb(ellipse(mitte, _rumpfOben, _halbBreite, 116), _rumpfOben);

/// Rumpf: Rechteck mit runden unteren Ecken.
Sdf _rumpfForm() => vereinen(
  kasten(mitte - _halbBreite, _rumpfOben - 2, mitte + _halbBreite, 498, 0),
  kasten(mitte - _halbBreite, 470, mitte + _halbBreite, _rumpfUnten, 22),
);

/// Eine zeichnende Fläche: Form [form] in [farbe], mit oder ohne Kontur.
class Form {
  const Form(this.form, this.farbe, {this.mitKontur = true});

  final Sdf form;
  final Color farbe;
  final bool mitKontur;
}

/// Ein Teil: mehrere Formen in Zeichenreihenfolge.
class Teil {
  const Teil(this.datei, this.formen, {this.ohneRiss = false});

  final String datei;
  final List<Form> formen;

  /// Der Rumpf ist immer da: Er bekommt keine Silhouette.
  final bool ohneRiss;

  /// Abstandsfeld der gesamten Fläche des Teils (für die Silhouette).
  Sdf get silhouette => (x, y) {
    var d = 1e18;
    for (final f in formen) {
      d = math.min(d, f.form(x, y));
    }
    return d;
  };
}

Teil _fluegelTeil() => Teil('fluegel', [
  Form(
    aufblaehen(
      polygon([(mitte - _halbBreite + 4, 392), (mitte - 112, 520), (mitte - _halbBreite + 4, 508)]),
      10,
    ),
    _fluegel,
  ),
  Form(
    aufblaehen(
      polygon([(mitte + _halbBreite - 4, 392), (mitte + 112, 520), (mitte + _halbBreite - 4, 508)]),
      10,
    ),
    _fluegel,
  ),
]);

Teil _lackierung() => Teil('lackierung', [
  // Streifen liegen direkt auf dem Rumpf: ohne eigene Kontur.
  Form(
    kasten(mitte - _halbBreite + 4, 300, mitte + _halbBreite - 4, 338, 0),
    _violett,
    mitKontur: false,
  ),
  Form(
    kasten(mitte - _halbBreite + 4, 352, mitte + _halbBreite - 4, 368, 0),
    _gold,
    mitKontur: false,
  ),
]);

Teil _antrieb() => Teil('antrieb', [
  Form(
    polygon([(mitte - 22, _rumpfUnten - 4), (mitte + 22, _rumpfUnten - 4), (mitte + 34, 556), (mitte - 34, 556)]),
    _duese,
  ),
  Form(
    weichVereinen(
      kreis(mitte, 568, 34),
      polygon([(mitte - 34, 560), (mitte + 34, 560), (mitte, 660)]),
      30,
    ),
    _flamme,
  ),
  Form(
    weichVereinen(
      kreis(mitte, 572, 18),
      polygon([(mitte - 18, 568), (mitte + 18, 568), (mitte, 626)]),
      18,
    ),
    _flammeKern,
    mitKontur: false,
  ),
]);

Teil _fenster() => Teil('fenster', [
  Form(kreis(mitte, 250, 40), _fensterRand),
  Form(kreis(mitte, 250, 30), _glas, mitKontur: false),
  Form(ellipse(mitte - 11, 239, 9, 6), const Color(255, 255, 255, 0.85), mitKontur: false),
]);

Teil _antenne() => Teil('antenne', [
  Form(kasten(mitte - 3.5, 24, mitte + 3.5, 90, 3.5), _metall),
  Form(kreis(mitte, 22, 12), _gold),
]);

Teil _landebeine() => Teil('landebeine', [
  // Linkes Bein: Kapsel von der Rumpfkante nach außen-unten samt Fußplatte.
  Form(aufblaehen(_strecke(mitte - _halbBreite + 6, 486, mitte - 98, 572), 4.5), _metall),
  Form(kasten(mitte - 124, 570, mitte - 68, 582, 6), _metall),
  Form(aufblaehen(_strecke(mitte + _halbBreite - 6, 486, mitte + 98, 572), 4.5), _metall),
  Form(kasten(mitte + 68, 570, mitte + 124, 582, 6), _metall),
]);

Teil _sternAnstrich() => Teil('stern_anstrich', [
  Form(polygon(sternPunkte(mitte, 430, 30, 13, 5)), _gold),
]);

/// Abstandsfeld einer Strecke (dickengelose Linie): Kapsel um die Strecke.
Sdf _strecke(double x0, double y0, double x1, double y1) => (x, y) {
  final ex = x1 - x0, ey = y1 - y0;
  final t = (((x - x0) * ex + (y - y0) * ey) / (ex * ex + ey * ey)).clamp(0.0, 1.0);
  return _hypot(x - x0 - ex * t, y - y0 - ey * t);
};

/// Der Rumpf ohne Teile.
Teil _rumpfTeil() => Teil('rumpf', [
  Form(vereinen(_nase(), _rumpfForm()), _rumpf),
  // Unterer Rand als hellerer Streifen (ohne eigene Kontur).
  Form(
    unterhalb(schrumpfen(_rumpfForm(), 5), _rumpfUnten - 20),
    _rumpfSchatten,
    mitKontur: false,
  ),
], ohneRiss: true);

/// Alle Ebenen in Zeichenreihenfolge (unterste zuerst).
List<Teil> _ebenen() => [
  _rumpfTeil(),
  _lackierung(),
  _antrieb(),
  _landebeine(),
  _fluegelTeil(),
  _fenster(),
  _sternAnstrich(),
  _antenne(),
];

// ---------- Rastern ----------

/// Deckung aus dem Abstandsfeld (1 px Kantenglättung).
double _deckung(double sdf) => (0.5 - sdf).clamp(0.0, 1.0);

/// Rechteckige RGBA-Leinwand (gerade Alpha, nicht vormultipliziert).
class Leinwand {
  Leinwand(this.breite, this.hoehe)
    : r = Float32List(breite * hoehe),
      g = Float32List(breite * hoehe),
      b = Float32List(breite * hoehe),
      a = Float32List(breite * hoehe);

  final int breite, hoehe;
  final Float32List r, g, b, a;

  /// Zeichnet [farbe] mit Deckung [deckung] „über“ den Pixel (x, y).
  void ueber(int x, int y, Color farbe, double deckung) {
    final alpha = deckung * farbe.a;
    if (alpha <= 0) return;
    final i = y * breite + x;
    final rest = 1 - alpha;
    // Vormultipliziert rechnen, am Ende entmischen.
    r[i] = farbe.r * alpha + r[i] * rest;
    g[i] = farbe.g * alpha + g[i] * rest;
    b[i] = farbe.b * alpha + b[i] * rest;
    a[i] = alpha + a[i] * rest;
  }

  Uint8List zuPngBytes() {
    final rgba = Uint8List(breite * hoehe * 4);
    for (var i = 0; i < breite * hoehe; i++) {
      final alpha = a[i];
      final scale = alpha <= 0 ? 0.0 : 1 / alpha;
      rgba[i * 4] = (r[i] * scale).round().clamp(0, 255);
      rgba[i * 4 + 1] = (g[i] * scale).round().clamp(0, 255);
      rgba[i * 4 + 2] = (b[i] * scale).round().clamp(0, 255);
      rgba[i * 4 + 3] = (alpha * 255).round().clamp(0, 255);
    }
    return rgba;
  }
}

/// Zeichnet die Formen eines Teils in Farbe: je Form erst die dunkle Kontur
/// (die um [konturBreite] vergrößerte Form), dann die Füllung darüber.
Leinwand _teilZeichnen(Teil teil) {
  final l = Leinwand(breite, hoehe);
  for (final form in teil.formen) {
    if (form.mitKontur) {
      final kontur = aufblaehen(form.form, konturBreite);
      for (var y = 0; y < hoehe; y++) {
        for (var x = 0; x < breite; x++) {
          final d = _deckung(kontur(x + 0.5, y + 0.5));
          if (d > 0) l.ueber(x, y, _kontur, d);
        }
      }
    }
    for (var y = 0; y < hoehe; y++) {
      for (var x = 0; x < breite; x++) {
        final d = _deckung(form.form(x + 0.5, y + 0.5));
        if (d > 0) l.ueber(x, y, form.farbe, d);
      }
    }
  }
  return l;
}

/// Marching Squares auf dem Abstandsfeld [sdf] (0-Linie) → geschlossene
/// Kurvenzüge als Punktlisten.
List<List<(double, double)>> _konturen(Sdf sdf) {
  final w = breite, h = hoehe;
  final f = Float32List((w + 1) * (h + 1));
  for (var j = 0; j <= h; j++) {
    for (var i = 0; i <= w; i++) {
      f[j * (w + 1) + i] = sdf(i.toDouble(), j.toDouble());
    }
  }
  double wert(int i, int j) => f[j * (w + 1) + i];

  (double, double) schnitt(int i0, int j0, int i1, int j1) {
    final a = wert(i0, j0), b = wert(i1, j1);
    final t = (a / (a - b)).clamp(0.0, 1.0);
    return (i0 + (i1 - i0) * t, j0 + (j1 - j0) * t);
  }

  final segmente = <((double, double), (double, double))>[];
  for (var j = 0; j < h; j++) {
    for (var i = 0; i < w; i++) {
      final a = wert(i, j) < 0, b = wert(i + 1, j) < 0;
      final c = wert(i + 1, j + 1) < 0, d = wert(i, j + 1) < 0;
      final fall = (a ? 8 : 0) | (b ? 4 : 0) | (c ? 2 : 0) | (d ? 1 : 0);
      if (fall == 0 || fall == 15) continue;
      (double, double) t() => schnitt(i, j, i + 1, j);
      (double, double) r() => schnitt(i + 1, j, i + 1, j + 1);
      (double, double) btm() => schnitt(i, j + 1, i + 1, j + 1);
      (double, double) l() => schnitt(i, j, i, j + 1);
      switch (fall) {
        case 1:
          segmente.add((l(), btm()));
        case 2:
          segmente.add((btm(), r()));
        case 3:
          segmente.add((l(), r()));
        case 4:
          segmente.add((t(), r()));
        case 5:
          segmente.add((t(), r()));
          segmente.add((l(), btm()));
        case 6:
          segmente.add((t(), btm()));
        case 7:
          segmente.add((t(), l()));
        case 8:
          segmente.add((t(), l()));
        case 9:
          segmente.add((t(), btm()));
        case 10:
          segmente.add((t(), l()));
          segmente.add((btm(), r()));
        case 11:
          segmente.add((t(), r()));
        case 12:
          segmente.add((l(), r()));
        case 13:
          segmente.add((btm(), r()));
        case 14:
          segmente.add((l(), btm()));
      }
    }
  }

  // Segmente zu Zügen verketten: Punktschlüssel → Segment-Indizes.
  String schluessel((double, double) p) =>
      '${p.$1.toStringAsFixed(2)}|${p.$2.toStringAsFixed(2)}';
  final nach = <String, List<int>>{};
  for (final (n, s) in segmente.indexed) {
    nach.putIfAbsent(schluessel(s.$1), () => []).add(n);
    nach.putIfAbsent(schluessel(s.$2), () => []).add(n);
  }
  final benutzt = List<bool>.filled(segmente.length, false);
  final zuege = <List<(double, double)>>[];
  for (var start = 0; start < segmente.length; start++) {
    if (benutzt[start]) continue;
    benutzt[start] = true;
    final zug = [segmente[start].$1, segmente[start].$2];
    // Nach vorne verlängern.
    var weiter = true;
    while (weiter) {
      weiter = false;
      final ende = zug.last;
      for (final n in nach[schluessel(ende)] ?? const <int>[]) {
        if (benutzt[n]) continue;
        final s = segmente[n];
        final sonst = schluessel(s.$1) == schluessel(ende) ? s.$2 : s.$1;
        zug.add(sonst);
        benutzt[n] = true;
        weiter = true;
        break;
      }
    }
    // Nach hinten verlängern.
    weiter = true;
    while (weiter) {
      weiter = false;
      final anfang = zug.first;
      for (final n in nach[schluessel(anfang)] ?? const <int>[]) {
        if (benutzt[n]) continue;
        final s = segmente[n];
        final sonst = schluessel(s.$1) == schluessel(anfang) ? s.$2 : s.$1;
        zug.insert(0, sonst);
        benutzt[n] = true;
        weiter = true;
        break;
      }
    }
    zuege.add(zug);
  }
  return zuege;
}

/// Zeichnet die gestrichelte Umriss-Silhouette eines Teils: Striche entlang
/// der Kontur seiner Gesamtfläche (außen um die Konturbreite), Strich für
/// Strich nach Bogenlänge.
Leinwand _rissZeichnen(Teil teil) {
  final deckung = Float32List(breite * hoehe);
  final zuege = _konturen(aufblaehen(teil.silhouette, konturBreite));
  final periode = rissStrich + rissLuecke;
  final radius = rissBreite / 2;
  for (final zug in zuege) {
    var s = 0.0;
    for (var k = 1; k < zug.length; k++) {
      final (x0, y0) = zug[k - 1];
      final (x1, y1) = zug[k];
      final laenge = _hypot(x1 - x0, y1 - y0);
      final schritte = (laenge * 2).ceil();
      for (var n = 0; n <= schritte; n++) {
        final t = schritte == 0 ? 0.0 : n / schritte;
        if ((s + laenge * t) % periode < rissStrich) {
          _stempel(deckung, x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, radius);
        }
      }
      s += laenge;
    }
  }
  final ausgabe = Leinwand(breite, hoehe);
  for (var i = 0; i < deckung.length; i++) {
    if (deckung[i] > 0) {
      ausgabe.ueber(i % breite, i ~/ breite, _metall, deckung[i]);
    }
  }
  return ausgabe;
}

/// Ein runder Stempel (maximal gemischt) ins Deckungsfeld.
void _stempel(Float32List deckung, double cx, double cy, double r) {
  final x0 = (cx - r - 1).floor().clamp(0, breite - 1);
  final x1 = (cx + r + 1).ceil().clamp(0, breite - 1);
  final y0 = (cy - r - 1).floor().clamp(0, hoehe - 1);
  final y1 = (cy + r + 1).ceil().clamp(0, hoehe - 1);
  for (var y = y0; y <= y1; y++) {
    for (var x = x0; x <= x1; x++) {
      final d = _deckung(_hypot(x + 0.5 - cx, y + 0.5 - cy) - r);
      final i = y * breite + x;
      if (d > deckung[i]) deckung[i] = d;
    }
  }
}

// ---------- PNG-Encoder ----------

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
  final laenge = ByteData(4)..setUint32(0, daten.length);
  out.add(_bytes(laenge));
  final typBytes = typ.codeUnits;
  out.add(typBytes);
  out.add(daten);
  final crc = ByteData(4)
    ..setUint32(0, _crc32(<int>[...typBytes, ...daten]));
  out.add(_bytes(crc));
  return out.toBytes();
}

Uint8List _png(int breite, int hoehe, Uint8List rgba) {
  final ihdr = ByteData(13)
    ..setUint32(0, breite)
    ..setUint32(4, hoehe)
    ..setUint8(8, 8) // Bit-Tiefe
    ..setUint8(9, 6) // Farbtyp RGBA
    ..setUint8(10, 0)
    ..setUint8(11, 0)
    ..setUint8(12, 0);
  final roh = BytesBuilder();
  for (var y = 0; y < hoehe; y++) {
    roh.addByte(0);
    roh.add(rgba.sublist(y * breite * 4, (y + 1) * breite * 4));
  }
  final png = BytesBuilder();
  png.add([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  png.add(_chunk('IHDR', _bytes(ihdr)));
  png.add(_chunk('IDAT', zlib.encode(roh.toBytes())));
  png.add(_chunk('IEND', const []));
  return png.toBytes();
}

// ---------- Ausgabe ----------

/// Legt die Ebene [quelle] (vormultipliziert) über [ziel] (vormultipliziert).
void _ebeneUeber(Leinwand ziel, Leinwand quelle) {
  for (var i = 0; i < ziel.a.length; i++) {
    final alpha = quelle.a[i];
    if (alpha <= 0) continue;
    final rest = 1 - alpha;
    ziel.r[i] = quelle.r[i] + ziel.r[i] * rest;
    ziel.g[i] = quelle.g[i] + ziel.g[i] * rest;
    ziel.b[i] = quelle.b[i] + ziel.b[i] * rest;
    ziel.a[i] = alpha + ziel.a[i] * rest;
  }
}

void main() {
  final ziel = Directory('assets/images/rakete')..createSync(recursive: true);
  // Zusammengesetzte Vorschau auf dunklem Grund: Rumpf + alle Teile.
  final vorschau = Leinwand(breite, hoehe);
  for (var i = 0; i < vorschau.a.length; i++) {
    vorschau.ueber(i % breite, i ~/ breite, const Color(0x16, 0x23, 0x3F), 1);
  }

  for (final teil in _ebenen()) {
    final farbe = _teilZeichnen(teil);
    final png = _png(breite, hoehe, farbe.zuPngBytes());
    File('${ziel.path}/${teil.datei}.png').writeAsBytesSync(png);
    var text = '${teil.datei}.png (${png.length} Bytes)';
    _ebeneUeber(vorschau, farbe);
    if (!teil.ohneRiss) {
      final riss = _png(breite, hoehe, _rissZeichnen(teil).zuPngBytes());
      File('${ziel.path}/${teil.datei}_riss.png').writeAsBytesSync(riss);
      text += ', ${teil.datei}_riss.png (${riss.length} Bytes)';
    }
    stdout.writeln('ok  $text');
  }
  Directory('build').createSync(recursive: true);
  File(
    'build/rakete-vorschau.png',
  ).writeAsBytesSync(_png(breite, hoehe, vorschau.zuPngBytes()));
  stdout.writeln('Vorschau: build/rakete-vorschau.png');
}
