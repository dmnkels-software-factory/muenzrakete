// Ignoriere lint-Regeln des App-Pakets: dieses Skript ist ein reines
// Dart-Werkzeug ohne Flutter.
//
// tool: gen_welt3_bilder.dart
//
// Zeichnet die kleinen Grafiken der Welt 3 (Brauchwas, Issue „Sechs neue
// Welten mit 18 Minispielen“) als PNG nach assets/images/ – für das
// Rucksack-Packen (AP4): der Rucksack (`rucksack.png`), die drei Ausflugs-
// Szenen (`ausflug_see.png`, `ausflug_berge.png`, `ausflug_regen.png`) und
// acht Sachen zum Einpacken (`trinkflasche.png`, `sonnenschutz.png`,
// `sandalen.png`, `badehose.png`, `jacke.png`, `muetze.png`,
// `regenschirm.png`, `gummistiefel.png`; Ball, Kuscheltier, Buch und Apfel
// nutzen die vorhandenen Bilder `ball.png`, `teddy.png`, `buch.png`,
// `apfel.png`); für den Einkaufswagen (AP5): der Wagen (`einkaufswagen.png`)
// und die Waren des Regals (`brot.png`, `milch.png`, `kaese.png`,
// `banane.png`, `tomate.png`, `eier.png`, `saft.png`, `bonbon.png`,
// `schokolade.png`, `keks.png`; Apfel, Ball und Eis nutzen die vorhandenen
// Bilder); für Kosmo hat Hunger (AP6): Kosmo in drei Stimmungen
// (`kosmo_hunger.png`, `kosmo_satt.png`, `kosmo_zahnweh.png`), der Teller
// (`teller.png`) und das Zahnweh-Symbol (`zahnweh.png`; das Herz nutzt das
// vorhandene `herz.png`) – wie tools/gen_welt2_bilder.dart mit eigenem PNG-Encoder
// (CRC32 + zlib aus dart:io), ohne Paket-Abhängigkeit. In der App wird
// nichts im Code gezeichnet (Issue „Eigene Symbole statt Material-Icons und
// keine Zeichnungen im Code“): Die Formen entstehen hier, die App lädt die
// fertigen Dateien.
//
// Aufruf (aus dem Projektwurzelverzeichnis): dart run tools/gen_welt3_bilder.dart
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

// ---------- Formen ----------

/// Deckung eines Bildpunkts (x + 0.5, y + 0.5) durch einen Kreis.
double _kreis(double px, double py, double cx, double cy, double r) {
  final d = math.sqrt((px - cx) * (px - cx) + (py - cy) * (py - cy));
  return (r - d + 0.5).clamp(0.0, 1.0);
}

/// Deckung durch eine Ellipse.
double _ellipse(double px, double py, double cx, double cy, double rx, double ry) {
  final dx = (px - cx) / rx, dy = (py - cy) / ry;
  final d = math.sqrt(dx * dx + dy * dy);
  return ((1 - d) * math.min(rx, ry) + 0.5).clamp(0.0, 1.0);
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

/// Deckung durch ein Dreieck (konvex).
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
    return (ex * (py - p.$2) - ey * (px - p.$1)) / laenge;
  }

  final d1 = seite(a, b), d2 = seite(b, c), d3 = seite(c, a);
  final innen = (d1 >= 0 && d2 >= 0 && d3 >= 0) || (d1 <= 0 && d2 <= 0 && d3 <= 0);
  if (innen) {
    final rand = math.min(d1.abs(), math.min(d2.abs(), d3.abs()));
    return (0.5 + rand).clamp(0.0, 1.0);
  }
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

/// Eine Ellipse um [extra] px größer.
double Function(double, double, double) _el(
  double cx,
  double cy,
  double rx,
  double ry,
) => (x, y, e) => _ellipse(x, y, cx, cy, rx + e, ry + e);

/// Ein Dreieck mit um [extra] px vom Mittelpunkt weg bewegten Ecken.
double Function(double, double, double) _dr(
  (double, double) a,
  (double, double) b,
  (double, double) c,
) {
  final m = ((a.$1 + b.$1 + c.$1) / 3, (a.$2 + b.$2 + c.$2) / 3);
  (double, double) weit((double, double) q, double e) {
    final dx = q.$1 - m.$1, dy = q.$2 - m.$2;
    final laenge = math.sqrt(dx * dx + dy * dy);
    return (q.$1 + dx / laenge * e, q.$2 + dy / laenge * e);
  }

  return (x, y, e) => _dreieck(x, y, weit(a, e), weit(b, e), weit(c, e));
}

/// Ein Strich um [extra] px dicker.
double Function(double, double, double) _st(
  (double, double) a,
  (double, double) b,
  double breite,
) => (x, y, e) => _strich(x, y, a, b, breite + 2 * e);

/// Eine Form, die nur oberhalb von [yMax] sichtbar ist (Halbkreis etc.).
double Function(double, double, double) _oberhalb(
  double Function(double, double, double) flaeche,
  double yMax,
) => (x, y, e) => y <= yMax ? flaeche(x, y, e) : 0;

/// Deckungsfläche eines Kreises (ohne Kontur-Zusatz).
double Function(double, double) _kreisForm(double cx, double cy, double r) =>
    (x, y) => _kreis(x, y, cx, cy, r);

/// Deckungsfläche eines Strichs (ohne Kontur-Zusatz).
double Function(double, double) _strichForm(
  (double, double) a,
  (double, double) b,
  double breite,
) => (x, y) => _strich(x, y, a, b, breite);

// ---------- Sachen zum Einpacken ----------

const _blau = Farbe(90, 190, 240);
const _orange = Farbe(240, 140, 60);
const _gelb = Farbe(255, 205, 60);
const _rot = Farbe(235, 75, 85);
const _dunkelrot = Farbe(180, 45, 60);
const _gruen = Farbe(95, 180, 100);
const _dunkelgruen = Farbe(60, 130, 70);
const _haut = Farbe(230, 180, 120);
const _creme = Farbe(250, 240, 220);
const _hose = Farbe(70, 140, 240);

/// Trinkflasche: blauer Körper mit Etikett, oranger Deckel.
Float32List _trinkflasche() {
  final l = _Leinwand();
  l.mitKontur(_rr(92, 70, 164, 236, 22), _blau);
  l.mitKontur(_rr(104, 28, 152, 76, 10), _orange);
  l.formFlaeche(_rr(92, 150, 164, 192, 8), const Farbe(255, 255, 255, 0.85));
  l.formFlaeche(_st((108, 92), (108, 140), 10), _glanz);
  l.form(_kreisForm(128, 171, 14), const Farbe(60, 150, 230));
  return l.bild;
}

/// Sonnenschutz: Creme-Tube mit orangem Deckel und einer Sonne darauf.
Float32List _sonnenschutz() {
  final l = _Leinwand();
  l.mitKontur(_rr(96, 92, 160, 236, 16), _creme);
  l.mitKontur(_rr(106, 48, 150, 98, 8), _orange);
  l.form(_kreisForm(128, 156, 22), _gelb);
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4;
    l.form(
      _strichForm(
        (128 + math.cos(a) * 28, 156 + math.sin(a) * 28),
        (128 + math.cos(a) * 38, 156 + math.sin(a) * 38),
        5,
      ),
      _orange,
    );
  }
  l.formFlaeche(_rr(106, 206, 150, 220, 6), const Farbe(0, 0, 0, 0.15));
  return l.bild;
}

/// Sandale: helle Sohle von oben mit zwei roten Riemen.
Float32List _sandalen() {
  final l = _Leinwand();
  l.mitKontur(_el(128, 150, 74, 104), _haut);
  l.form(_strichForm((96, 74), (160, 74), 16), _dunkelrot);
  l.form(_strichForm((64, 120), (192, 120), 16), _dunkelrot);
  l.formFlaeche(_el(128, 200, 34, 24), const Farbe(0, 0, 0, 0.12));
  return l.bild;
}

/// Badehose: blaue Badehose mit weißem Bund.
Float32List _badehose() {
  final l = _Leinwand();
  double Function(double, double, double) hosenform(double e) => (x, y, _) {
    return math.max(
      _rundRect(x, y, 44 - e, 64 - e, 212 + e, 116 + e, 10 + e),
      math.max(
        _rundRect(x, y, 44 - e, 100 - e, 122 + e, 192 + e, 12 + e),
        _rundRect(x, y, 134 - e, 100 - e, 212 + e, 192 + e, 12 + e),
      ),
    );
  };
  l.form((x, y) => hosenform(5)(x, y, 0), _kontur);
  l.form((x, y) => hosenform(0)(x, y, 0), _hose);
  l.formFlaeche(_rr(44, 64, 212, 84, 10), const Farbe(255, 255, 255, 0.9));
  l.form(_strichForm((118, 84), (110, 118), 7), const Farbe(255, 255, 255, 0.9));
  l.form(_strichForm((138, 84), (146, 118), 7), const Farbe(255, 255, 255, 0.9));
  return l.bild;
}

/// Jacke: grüner Körper mit zwei Ärmeln, Kragen und Reißverschluss.
Float32List _jacke() {
  final l = _Leinwand();
  // Ärmel und Körper erst konturiert, dann gefüllt – die Kontur liegt unter
  // den Füllungen, damit innen keine Linie durchscheint.
  l.form((x, y) => _st((76, 98), (34, 204), 40)(x, y, 5), _kontur);
  l.form((x, y) => _st((180, 98), (222, 204), 40)(x, y, 5), _kontur);
  l.form((x, y) => _rr(76, 80, 180, 232, 16)(x, y, 5), _kontur);
  l.form((x, y) => _st((76, 98), (34, 204), 40)(x, y, 0), _gruen);
  l.form((x, y) => _st((180, 98), (222, 204), 40)(x, y, 0), _gruen);
  l.form((x, y) => _rr(76, 80, 180, 232, 16)(x, y, 0), _gruen);
  // Kragen: zwei Dreiecke links und rechts vom Hals.
  l.form((x, y) => _dr((84, 82), (126, 82), (112, 114))(x, y, 0), _dunkelgruen);
  l.form((x, y) => _dr((172, 82), (130, 82), (144, 114))(x, y, 0), _dunkelgruen);
  // Reißverschluss und zwei Taschen.
  l.form(_strichForm((128, 100), (128, 230), 6), _kontur);
  l.formFlaeche(_rr(90, 170, 118, 200, 8), _dunkelgruen);
  l.formFlaeche(_rr(138, 170, 166, 200, 8), _dunkelgruen);
  return l.bild;
}

/// Mütze: rote Kappe mit Schild und Knopf.
Float32List _muetze() {
  final l = _Leinwand();
  l.form((x, y) => _oberhalb(_kr(128, 124, 74), 126)(x, y, 5), _kontur);
  l.form((x, y) => _el(128, 128, 104, 20)(x, y, 5), _kontur);
  l.form((x, y) => _oberhalb(_kr(128, 124, 74), 126)(x, y, 0), _rot);
  l.form((x, y) => _el(128, 128, 104, 20)(x, y, 0), _dunkelrot);
  l.form((x, y) => _kr(128, 50, 10)(x, y, 0), _dunkelrot);
  l.form(_strichForm((128, 56), (128, 118), 4), _dunkelrot);
  l.form(_strichForm((70, 100), (96, 92), 8), _glanz);
  return l.bild;
}

/// Regenschirm: roter Schirm mit Spitze, Schienen und Hakenstiel.
Float32List _regenschirm() {
  final l = _Leinwand();
  // Stiel zuerst (liegt unter dem Schirm).
  l.form(_strichForm((128, 128), (128, 236), 12), _kontur);
  l.form(_strichForm((128, 236), (106, 236), 12), _kontur);
  l.form(_strichForm((106, 236), (106, 222), 12), _kontur);
  l.form((x, y) => _strichForm((128, 128), (128, 230), 6)(x, y), _haut);
  l.form((x, y) => _strichForm((128, 230), (106, 230), 6)(x, y), _haut);
  l.form((x, y) => _strichForm((106, 230), (106, 222), 6)(x, y), _haut);
  l.form((x, y) => _oberhalb(_kr(128, 130, 98), 130)(x, y, 5), _kontur);
  l.form((x, y) => _oberhalb(_kr(128, 130, 98), 130)(x, y, 0), _rot);
  // Schienen als dunkle Linien von der Spitze zu den Ecken.
  l.form(_strichForm((128, 36), (48, 124), 4), const Farbe(120, 30, 40, 0.6));
  l.form(_strichForm((128, 36), (208, 124), 4), const Farbe(120, 30, 40, 0.6));
  l.form(_strichForm((128, 36), (128, 128), 4), const Farbe(120, 30, 40, 0.6));
  l.form(_strichForm((128, 20), (128, 40), 10), _kontur);
  l.form(_strichForm((84, 70), (112, 52), 10), _glanz);
  return l.bild;
}

/// Gummistiefel: gelber Stiefel mit dunkler Sohle.
Float32List _gummistiefel() {
  final l = _Leinwand();
  l.form((x, y) => math.max(
    _rr(84, 40, 152, 170, 14)(x, y, 5),
    _rr(84, 136, 200, 206, 22)(x, y, 5),
  ), _kontur);
  l.form((x, y) => math.max(
    _rr(84, 40, 152, 170, 14)(x, y, 0),
    _rr(84, 136, 200, 206, 22)(x, y, 0),
  ), _gelb);
  l.formFlaeche(_rr(78, 30, 158, 56, 12), _orange);
  l.formFlaeche(_rr(76, 194, 206, 226, 12), _kontur);
  l.form(_strichForm((100, 60), (100, 150), 8), _glanz);
  return l.bild;
}

/// Der Rucksack: grüner Rucksack mit Deckel, Vortasche und Griff.
Float32List _rucksack() {
  final l = _Leinwand();
  l.form((x, y) => _rr(40, 36, 216, 232, 56)(x, y, 5), _kontur);
  l.form((x, y) => _rr(40, 36, 216, 232, 56)(x, y, 0), _gruen);
  l.form((x, y) => _rr(40, 36, 216, 124, 40)(x, y, 0), _dunkelgruen);
  l.form(_strichForm((100, 28), (156, 28), 12), _kontur);
  l.form((x, y) => _rr(76, 146, 180, 214, 16)(x, y, 5), _kontur);
  l.form((x, y) => _rr(76, 146, 180, 214, 16)(x, y, 0), _dunkelgruen);
  l.formFlaeche(_rr(116, 150, 140, 170, 6), _gelb);
  l.form(_strichForm((58, 70), (58, 200), 8), _glanz);
  return l.bild;
}

// ---------- Ausflugs-Szenen ----------

const _himmel = Farbe(135, 206, 235);
const _wasser = Farbe(60, 150, 230);
const _sand = Farbe(240, 215, 150);
const _wiese = Farbe(110, 190, 90);
const _stein = Farbe(120, 120, 140);
const _steinDunkel = Farbe(90, 90, 110);
const _wolke = Farbe(235, 238, 245);
const _regen = Farbe(80, 140, 230);

/// Rechteckform (x0, y0, x1, y1) als Deckungsfläche.
double Function(double, double, double) _rect(
  num x0,
  num y0,
  num x1,
  num y1,
) => (px, py, e) => (px >= x0 - e && px <= x1 + e && py >= y0 - e && py <= y1 + e)
    ? 1.0
    : 0.0;

/// Badetag am See: Himmel, Sonne, Meer mit Wellen, Sand.
Float32List _ausflugSee() {
  final l = _Leinwand();
  l.formFlaeche(_rect(0, 0, kante, kante), _himmel);
  l.form((x, y) => _kr(196, 56, 30)(x, y, 0), _gelb);
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4;
    l.form(
      _strichForm(
        (196 + math.cos(a) * 38, 56 + math.sin(a) * 38),
        (196 + math.cos(a) * 50, 56 + math.sin(a) * 50),
        6,
      ),
      _gelb,
    );
  }
  l.formFlaeche(_rect(0, 150, kante, kante), _wasser);
  for (final y in [170.0, 196.0, 222.0]) {
    for (var x = 130.0; x < 250; x += 40) {
      l.form(_strichForm((x, y), (x + 22, y), 4), const Farbe(255, 255, 255, 0.6));
    }
  }
  l.form((x, y) => _el(40, 270, 120, 90)(x, y, 0), _sand);
  // Ein Strandball auf dem Sand.
  l.form(_kreisForm(62, 222, 24), const Farbe(255, 120, 150));
  l.form(_strichForm((38, 222), (86, 222), 7), const Farbe(255, 255, 255));
  l.form(_strichForm((62, 198), (62, 246), 5), const Farbe(255, 255, 255));
  return l.bild;
}

/// Wanderung in die Berge: Himmel, Sonne, zwei Berge mit Schnee, Wiese.
Float32List _ausflugBerge() {
  final l = _Leinwand();
  l.formFlaeche(_rect(0, 0, kante, kante), _himmel);
  l.form((x, y) => _kr(52, 52, 26)(x, y, 0), _gelb);
  l.form((x, y) => _dr((0, 236), (92, 56), (184, 236))(x, y, 0), _stein);
  l.form((x, y) => _dr((92, 236), (176, 92), (256, 236))(x, y, 0), _steinDunkel);
  l.form((x, y) => _dr((74, 86), (92, 56), (110, 86))(x, y, 0), const Farbe(255, 255, 255));
  l.form((x, y) => _dr((162, 116), (176, 92), (190, 116))(x, y, 0), const Farbe(255, 255, 255));
  l.formFlaeche(_rect(0, 224, kante, kante), _wiese);
  // Ein Wanderweg.
  l.form(_strichForm((128, 256), (176, 226), 14), _sand);
  return l.bild;
}

/// Spaziergang im Regen: grauer Himmel, Wolken, Regentropfen, Pfütze.
Float32List _ausflugRegen() {
  final l = _Leinwand();
  l.formFlaeche(_rect(0, 0, kante, kante), const Farbe(165, 178, 200));
  for (final (cx, cy, r) in const [
    (70.0, 72.0, 36.0),
    (120.0, 56.0, 44.0),
    (176.0, 70.0, 36.0),
    (60.0, 96.0, 26.0),
    (186.0, 96.0, 26.0),
  ]) {
    l.form((x, y) => _kr(cx, cy, r)(x, y, 0), _wolke);
  }
  for (final (cx, cy, r) in const [
    (40.0, 128.0, 22.0),
    (76.0, 120.0, 26.0),
    (110.0, 130.0, 20.0),
  ]) {
    l.form((x, y) => _kr(cx, cy, r)(x, y, 0), const Farbe(200, 206, 220));
  }
  for (var i = 0; i < 14; i++) {
    final x = 20.0 + i * 17.0;
    final y = 150.0 + (i % 3) * 24.0;
    l.form(_strichForm((x, y), (x - 6, y + 20), 6), _regen);
  }
  l.formFlaeche(_rect(0, 224, kante, kante), const Farbe(70, 120, 70));
  l.form((x, y) => _el(128, 240, 76, 11)(x, y, 0), const Farbe(150, 200, 240));
  return l.bild;
}

// ---------- Einkaufswagen (AP5) ----------

const _braun = Farbe(190, 125, 60);
const _dunkelbraun = Farbe(115, 70, 30);
const _weiss = Farbe(255, 255, 255);
const _rosa = Farbe(255, 140, 185);
const _metall = Farbe(165, 175, 195);
const _kaeseGelb = Farbe(255, 220, 90);

/// Einkaufswagen: roter Korb mit Gitter, Griff, zwei Rädern; Münze und Apfel
/// schauen heraus.
Float32List _einkaufswagen() {
  final l = _Leinwand();
  // Das Vordergut über dem Korbrand: eine Münze und ein Apfel.
  l.mitKontur(_kr(112, 98, 26), _gelb);
  l.form(_kreisForm(112, 98, 14), _orange);
  l.mitKontur(_kr(176, 92, 22), _rot);
  l.form(_strichForm((176, 72), (182, 58), 6), _dunkelgruen);
  // Griff und Verbindung zum Korb.
  l.form(_strichForm((16, 64), (70, 64), 16), _kontur);
  l.form(_strichForm((16, 64), (70, 64), 8), _metall);
  l.form(_strichForm((66, 64), (92, 100), 14), _kontur);
  l.form(_strichForm((66, 64), (92, 100), 6), _metall);
  // Korb mit Gitter.
  l.form((x, y) => _rr(56, 96, 236, 190, 18)(x, y, 5), _kontur);
  l.form((x, y) => _rr(56, 96, 236, 190, 18)(x, y, 0), _rot);
  l.form(_strichForm((116, 104), (116, 182), 6), _dunkelrot);
  l.form(_strichForm((176, 104), (176, 182), 6), _dunkelrot);
  l.form(_strichForm((64, 144), (228, 144), 6), _dunkelrot);
  l.formFlaeche(_rr(60, 100, 232, 112, 6), const Farbe(255, 255, 255, 0.35));
  // Räder.
  for (final cx in [96.0, 196.0]) {
    l.form((x, y) => _kr(cx, 212, 20)(x, y, 5), _kontur);
    l.form((x, y) => _kr(cx, 212, 20)(x, y, 0), _steinDunkel);
    l.form(_kreisForm(cx, 212, 8), _metall);
  }
  return l.bild;
}

/// Brot: ein Laib in Braun mit hellerem Oberteil und drei Einschnitten.
Float32List _brot() {
  final l = _Leinwand();
  l.form((x, y) => _rr(36, 96, 220, 212, 58)(x, y, 5), _kontur);
  l.form((x, y) => _rr(36, 96, 220, 212, 58)(x, y, 0), _braun);
  l.form((x, y) => _oberhalb(_rr(36, 96, 220, 212, 58), 150)(x, y, 0), _sand);
  for (final dx in [-36.0, 0.0, 36.0]) {
    l.form(_strichForm((128 + dx - 10, 112), (128 + dx + 10, 140), 7), _dunkelbraun);
  }
  return l.bild;
}

/// Milch: weißer Karton mit blauem Band und blauem Deckel.
Float32List _milch() {
  final l = _Leinwand();
  // Dach.
  l.form((x, y) => _dr((84, 66), (172, 66), (128, 20))(x, y, 5), _kontur);
  l.form((x, y) => _dr((84, 66), (172, 66), (128, 20))(x, y, 0), _weiss);
  // Karton.
  l.form((x, y) => _rr(84, 62, 172, 226, 10)(x, y, 5), _kontur);
  l.form((x, y) => _rr(84, 62, 172, 226, 10)(x, y, 0), _weiss);
  l.formFlaeche(_rr(84, 134, 172, 176, 0), _blau);
  l.form(_kreisForm(128, 155, 12), _weiss);
  l.form(_strichForm((98, 80), (98, 214), 6), _glanz);
  return l.bild;
}

/// Käse: ein gelb Keil mit Löchern.
Float32List _kaese() {
  final l = _Leinwand();
  l.form((x, y) => _dr((40, 206), (220, 206), (220, 66))(x, y, 5), _kontur);
  l.form((x, y) => _dr((40, 206), (220, 206), (220, 66))(x, y, 0), _kaeseGelb);
  l.formFlaeche(_rr(44, 186, 216, 202, 6), const Farbe(0, 0, 0, 0.12));
  for (final (cx, cy, r) in const [
    (120.0, 160.0, 14.0),
    (172.0, 120.0, 11.0),
    (180.0, 170.0, 9.0),
    (150.0, 188.0, 7.0),
  ]) {
    l.form(_kreisForm(cx, cy, r), _orange);
  }
  return l.bild;
}

/// Banane: ein gelber Bogen (in der Mitte dicker als an den Enden) mit
/// braunen Enden.
Float32List _banane() {
  final l = _Leinwand();
  // Punkte entlang eines Kreibogens (Mitte oben, öffnet nach oben), als
  // Striche verbunden – die Breite wächst zur Mitte hin.
  final punkte = <(double, double)>[
    for (var i = 0; i <= 12; i++)
      (
        128 + 108 * math.cos(math.pi * (0.19 + 0.62 * i / 12)),
        34 + 108 * math.sin(math.pi * (0.19 + 0.62 * i / 12)),
      ),
  ];
  double breite(int i) => 22 + 24 * math.sin(math.pi * i / 12);
  for (var i = 0; i < punkte.length - 1; i++) {
    l.form(
      _strichForm(punkte[i], punkte[i + 1], breite(i) + 12),
      _kontur,
    );
  }
  for (var i = 0; i < punkte.length - 1; i++) {
    l.form(_strichForm(punkte[i], punkte[i + 1], breite(i)), _gelb);
  }
  l.form(_kreisForm(punkte.first.$1, punkte.first.$2, 13), _dunkelbraun);
  l.form(_kreisForm(punkte.last.$1, punkte.last.$2, 11), _dunkelbraun);
  return l.bild;
}

/// Tomate: rote Kugel mit grünem Stiel und Glanz.
Float32List _tomate() {
  final l = _Leinwand();
  l.mitKontur(_kr(128, 148, 76), _rot);
  l.form(_strichForm((128, 72), (128, 46), 8), _dunkelgruen);
  for (final (a, b) in const [
    ((128.0, 84.0), (84.0, 68.0)),
    ((128.0, 84.0), (172.0, 68.0)),
    ((128.0, 84.0), (102.0, 100.0)),
    ((128.0, 84.0), (154.0, 100.0)),
  ]) {
    l.form(_strichForm(a, b, 16), _gruen);
  }
  l.form(_strichForm((92, 108), (104, 92), 10), _glanz);
  return l.bild;
}

/// Eier: ein Karton mit drei Eiern.
Float32List _eier() {
  final l = _Leinwand();
  for (final (cx, cy) in const [(84.0, 118.0), (128.0, 106.0), (172.0, 118.0)]) {
    l.form((x, y) => _el(cx, cy, 24, 32)(x, y, 5), _kontur);
    l.form((x, y) => _el(cx, cy, 24, 32)(x, y, 0), _creme);
  }
  l.form((x, y) => _rr(36, 126, 220, 212, 16)(x, y, 5), _kontur);
  l.form((x, y) => _rr(36, 126, 220, 212, 16)(x, y, 0), _sand);
  l.formFlaeche(_rr(36, 126, 220, 150, 8), const Farbe(0, 0, 0, 0.12));
  l.formFlaeche(_rr(56, 166, 240, 178, 4), _braun);
  return l.bild;
}

/// Saft: orangeflasche mit gelbem Deckel und weißem Etikett.
Float32List _saft() {
  final l = _Leinwand();
  l.mitKontur(_rr(106, 54, 150, 104, 10), _orange);
  l.mitKontur(_rr(98, 30, 158, 60, 8), _gelb);
  l.mitKontur(_rr(84, 96, 172, 226, 24), _orange);
  l.formFlaeche(_rr(92, 138, 164, 192, 8), _weiss);
  l.form(_kreisForm(128, 165, 14), _gelb);
  l.form(_strichForm((98, 112), (98, 208), 8), _glanz);
  return l.bild;
}

/// Bonbon: rosa Bonbon mit weißem Streifen und Wickel-Spitzen.
Float32List _bonbon() {
  final l = _Leinwand();
  l.form((x, y) => _dr((88, 128), (30, 96), (30, 160))(x, y, 5), _kontur);
  l.form((x, y) => _dr((88, 128), (30, 96), (30, 160))(x, y, 0), _rosa);
  l.form((x, y) => _dr((168, 128), (226, 96), (226, 160))(x, y, 5), _kontur);
  l.form((x, y) => _dr((168, 128), (226, 96), (226, 160))(x, y, 0), _rosa);
  l.mitKontur(_kr(128, 128, 48), _rosa);
  l.form(_strichForm((100, 100), (156, 156), 10), _weiss);
  l.form(_strichForm((94, 150), (120, 176), 8), _weiss);
  return l.bild;
}

/// Schokolade: brauner Riegel mit dunkler Unterteilung und Eck-Etikett.
Float32List _schokolade() {
  final l = _Leinwand();
  l.form((x, y) => _rr(44, 52, 212, 204, 14)(x, y, 5), _kontur);
  l.form((x, y) => _rr(44, 52, 212, 204, 14)(x, y, 0), _braun);
  for (final x0 in [100.0, 156.0]) {
    l.form(_strichForm((x0, 60), (x0, 196), 6), _dunkelbraun);
  }
  l.form(_strichForm((52, 128), (204, 128), 6), _dunkelbraun);
  l.formFlaeche(_rr(160, 60, 204, 100, 6), _gelb);
  return l.bild;
}

/// Keks: heller runder Keks mit Schokostückchen.
Float32List _keks() {
  final l = _Leinwand();
  l.mitKontur(_kr(128, 128, 80), _sand);
  for (final (cx, cy) in const [
    (96.0, 96.0),
    (160.0, 90.0),
    (128.0, 140.0),
    (176.0, 156.0),
    (86.0, 160.0),
  ]) {
    l.form(_kreisForm(cx, cy, 11), _dunkelbraun);
  }
  l.form(_strichForm((86, 84), (110, 68), 8), _glanz);
  return l.bild;
}

// ---------- Kosmo hat Hunger (AP6) ----------

const _kosmoLila = Farbe(124, 108, 246);
const _kosmoLilaDunkel = Farbe(96, 78, 220);
const _kosmoWeiss = Farbe(250, 250, 255);
const _kosmoFenster = Farbe(168, 234, 255);
const _kosmoFlosse = Farbe(255, 122, 90);
const _kosmoFlamme = Farbe(255, 190, 60);
const _kosmoAuge = Farbe(40, 40, 70);
const _kosmoWange = Farbe(255, 140, 150);
const _kosmoHerz = Farbe(255, 100, 140);
const _kosmoTraene = Farbe(120, 200, 255);
const _zahn = Farbe(255, 255, 250);

/// Der kleine Stern (vier Strahlen) an ([cx], [cy]) mit Halber Länge [r].
void _sternchen(_Leinwand l, double cx, double cy, double r, Farbe farbe) {
  l.form(_strichForm((cx - r, cy), (cx + r, cy), r * 0.35), farbe);
  l.form(_strichForm((cx, cy - r), (cx, cy + r), r * 0.35), farbe);
}

/// Ein Herz aus zwei Kreisen (die Lappen) und einem Dreieck (die Spitze),
/// um [extra] px größer – mit der Mittelbreite [s].
double Function(double, double, double) _herz(double cx, double cy, double s) {
  final a = (cx - 1.05 * s, cy + 0.05 * s), b = (cx + 1.05 * s, cy + 0.05 * s);
  final c = (cx, cy + 1.15 * s);
  return (x, y, e) => math.max(
    math.max(
      _kr(cx - 0.5 * s, cy - 0.4 * s, 0.55 * s)(x, y, e),
      _kr(cx + 0.5 * s, cy - 0.4 * s, 0.55 * s)(x, y, e),
    ),
    _dr(a, b, c)(x, y, e),
  );
}

/// Ein Zahn (weiße Krone mit zwei Wurzeln), um [extra] px größer – als Fläche.
double Function(double, double, double) _zahnForm(double cx, double cy, double s) =>
    (x, y, e) =>
        math.max(
          _rundRect(x, y, cx - s, cy - s * 0.9 - e, cx + s + e, cy + s * 0.45 + e, s * 0.45 + e),
          math.max(
            _kreis(x, y, cx - s * 0.5, cy + s * 0.45, s * 0.5 + e),
            _kreis(x, y, cx + s * 0.5, cy + s * 0.45, s * 0.5 + e),
          ),
        );

/// Der rote Blitz auf dem Zahn (drei Striche), um [extra] px dicker.
double Function(double, double, double) _blitz(double cx, double cy, double s) =>
    (x, y, e) =>
        math.max(
          math.max(
            _strich(x, y, (cx + 0.45 * s, cy - 0.7 * s), (cx - 0.25 * s, cy + 0.05 * s), 0.22 * s + 2 * e),
            _strich(x, y, (cx - 0.25 * s, cy + 0.05 * s), (cx + 0.2 * s, cy + 0.05 * s), 0.22 * s + 2 * e),
          ),
          _strich(x, y, (cx + 0.2 * s, cy + 0.05 * s), (cx - 0.4 * s, cy + 0.85 * s), 0.22 * s + 2 * e),
        );

/// Kosmo – die Rakete aus `kosmo.png` im Stil der 256-px-Grafiken – mit
/// Gesicht und Attributen je Stimmung (`hunger`: offener Mund, besorgte
/// Brauen, knurrender Bauch; `froh`: Lachen, Wangen, ein Herz; `zahnweh`:
/// zusammengekniffenes Auge, Träne, Zahnweh-Symbol).
Float32List _kosmo(String stimmung) {
  final l = _Leinwand();
  // Sterne neben der Rakete.
  _sternchen(l, 44, 60, 14, _gelb);
  _sternchen(l, 214, 92, 10, _gelb);
  if (stimmung == 'froh') {
    l.form((x, y) => _herz(206, 40, 20)(x, y, 4), _kontur);
    l.form((x, y) => _herz(206, 40, 20)(x, y, 0), _kosmoHerz);
  } else if (stimmung == 'zahnweh') {
    l.form((x, y) => _zahnForm(206, 44, 22)(x, y, 4), _kontur);
    l.form((x, y) => _zahnForm(206, 44, 22)(x, y, 0), _zahn);
    l.form((x, y) => _blitz(206, 44, 22)(x, y, 2), _kontur);
    l.form((x, y) => _blitz(206, 44, 22)(x, y, 0), _rot);
  }
  // Flammen unter dem Raketenkörper.
  l.form((x, y) => _dr((104, 214), (152, 214), (128, 250))(x, y, 5), _kontur);
  l.form((x, y) => _dr((104, 214), (152, 214), (128, 250))(x, y, 0), _kosmoFlamme);
  l.form((x, y) => _dr((116, 214), (140, 214), (128, 236))(x, y, 0), _gelb);
  // Flossen (orange) links und rechts.
  for (final (a, b, c) in const [
    ((90.0, 150.0), (90.0, 212.0), (34.0, 226.0)),
    ((166.0, 150.0), (166.0, 212.0), (222.0, 226.0)),
  ]) {
    l.form((x, y) => _dr(a, b, c)(x, y, 5), _kontur);
    l.form((x, y) => _dr(a, b, c)(x, y, 0), _kosmoFlosse);
  }
  // Körper (weiß) mit Schattenseite und Spitze (lila).
  l.form((x, y) => _rr(84, 60, 172, 222, 44)(x, y, 5), _kontur);
  l.form((x, y) => _rr(84, 60, 172, 222, 44)(x, y, 0), _kosmoWeiss);
  l.formFlaeche(_rr(136, 70, 168, 214, 34), const Farbe(210, 212, 240, 0.45));
  l.form((x, y) => _oberhalb(_rr(84, 20, 172, 130, 44), 96)(x, y, 5), _kontur);
  l.form((x, y) => _oberhalb(_rr(84, 20, 172, 130, 44), 96)(x, y, 0), _kosmoLila);
  l.formFlaeche(_oberhalb(_rr(120, 26, 168, 100, 30), 96), const Farbe(255, 255, 255, 0.18));
  // Band mit drei Nieten.
  l.form((x, y) => _rr(94, 170, 162, 190, 10)(x, y, 4), _kontur);
  l.form((x, y) => _rr(94, 170, 162, 190, 10)(x, y, 0), _kosmoLila);
  for (final nx in [110.0, 128.0, 146.0]) {
    l.form(_kreisForm(nx, 180, 4), _gelb);
  }
  // Fenster (lila Ring, helles Blau).
  l.form((x, y) => _kr(128, 112, 40)(x, y, 5), _kontur);
  l.form((x, y) => _kr(128, 112, 40)(x, y, 0), _kosmoLilaDunkel);
  l.form((x, y) => _kr(128, 112, 33)(x, y, 0), _kosmoFenster);
  l.form(_strichForm((104, 92), (118, 86), 8), _glanz);

  // Gesicht je Stimmung.
  switch (stimmung) {
    case 'hunger':
      // Besorgte Brauen, offener Mund, knurrender Bauch.
      l.form(_strichForm((104, 90), (118, 95), 5), _kosmoAuge);
      l.form(_strichForm((152, 90), (138, 95), 5), _kosmoAuge);
      for (final ex in [112.0, 144.0]) {
        l.form(_kreisForm(ex, 105, 5.5), _kosmoAuge);
      }
      l.form((x, y) => _el(128, 127, 7, 9)(x, y, 0), _kosmoAuge);
      for (final (a, b) in const [
        ((58.0, 160.0), (72.0, 156.0)),
        ((54.0, 174.0), (70.0, 174.0)),
        ((58.0, 188.0), (72.0, 192.0)),
        ((198.0, 160.0), (184.0, 156.0)),
        ((202.0, 174.0), (186.0, 174.0)),
        ((198.0, 188.0), (184.0, 192.0)),
      ]) {
        l.form((x, y) => _st(a, b, 6)(x, y, 3), _kontur);
        l.form(_strichForm(a, b, 6), _kosmoFlosse);
      }
    case 'froh':
      for (final ex in [112.0, 144.0]) {
        l.form(_kreisForm(ex, 105, 5.5), _kosmoAuge);
        l.form(_kreisForm(ex + 2, 103, 2), _weiss);
      }
      for (final wx in [100.0, 156.0]) {
        l.form(_kreisForm(wx, 120, 7), const Farbe(255, 140, 150, 0.7));
      }
      // Lachen: untere Hälfte eines Kreises.
      l.form((x, y) => _oberhalb(_kr(128, 118, 12), 118)(x, y, 3), _kosmoAuge);
      l.form((x, y) => _oberhalb(_kr(128, 118, 12), 118)(x, y, 0), _kosmoAuge);
      l.form((x, y) => _oberhalb(_kr(128, 126, 7), 126)(x, y, 0), _kosmoWange);
    case 'zahnweh':
      // Zusammengekniffenes Auge links, offenes Auge rechts mit Träne,
      // gezackter Mund, Wangen blass.
      l.form(_strichForm((104, 100), (116, 105), 5), _kosmoAuge);
      l.form(_strichForm((104, 110), (116, 105), 5), _kosmoAuge);
      l.form(_kreisForm(144, 105, 5.5), _kosmoAuge);
      l.form(_kreisForm(146, 103, 2), _weiss);
      l.form((x, y) => _dr((150, 112), (160, 112), (155, 100))(x, y, 0), _kosmoTraene);
      l.form(_kreisForm(155, 116, 5), _kosmoTraene);
      final mund = const [
        ((112.0, 131.0), (120.0, 125.0)),
        ((120.0, 125.0), (128.0, 131.0)),
        ((128.0, 131.0), (136.0, 125.0)),
        ((136.0, 125.0), (144.0, 131.0)),
      ];
      for (final (a, b) in mund) {
        l.form(_strichForm(a, b, 5), _kosmoAuge);
      }
      l.form(_strichForm((104, 92), (118, 96), 5), _kosmoAuge);
      l.form(_strichForm((152, 92), (138, 96), 5), _kosmoAuge);
  }
  return l.bild;
}

/// Ein Teller: weiße Ellipse mit hellem Rand und innerer Fläche – die Ware
/// liegt in der App darauf.
Float32List _teller() {
  final l = _Leinwand();
  l.form((x, y) => _el(128, 172, 120, 60)(x, y, 5), _kontur);
  l.form((x, y) => _el(128, 172, 120, 60)(x, y, 0), _weiss);
  l.form((x, y) => _el(128, 170, 92, 42)(x, y, 0), const Farbe(225, 232, 245));
  l.form((x, y) => _el(128, 170, 78, 33)(x, y, 0), _weiss);
  l.form(_strichForm((60, 150), (90, 136), 8), _glanz);
  return l.bild;
}

/// Das Zahnweh-Symbol: ein Zahn mit rotem Blitz (ohne Lesen: „Au!“).
Float32List _zahnweh() {
  final l = _Leinwand();
  l.form((x, y) => _zahnForm(128, 120, 74)(x, y, 5), _kontur);
  l.form((x, y) => _zahnForm(128, 120, 74)(x, y, 0), _zahn);
  l.form((x, y) => _blitz(128, 120, 74)(x, y, 4), _kontur);
  l.form((x, y) => _blitz(128, 120, 74)(x, y, 0), _rot);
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
    'rucksack.png': _rucksack(),
    'ausflug_see.png': _ausflugSee(),
    'ausflug_berge.png': _ausflugBerge(),
    'ausflug_regen.png': _ausflugRegen(),
    'trinkflasche.png': _trinkflasche(),
    'sonnenschutz.png': _sonnenschutz(),
    'sandalen.png': _sandalen(),
    'badehose.png': _badehose(),
    'jacke.png': _jacke(),
    'muetze.png': _muetze(),
    'regenschirm.png': _regenschirm(),
    'gummistiefel.png': _gummistiefel(),
    // Einkaufswagen (AP5): der Wagen und die Waren des Regals; Apfel, Ball
    // und Eis nutzen die vorhandenen Bilder.
    'einkaufswagen.png': _einkaufswagen(),
    'brot.png': _brot(),
    'milch.png': _milch(),
    'kaese.png': _kaese(),
    'banane.png': _banane(),
    'tomate.png': _tomate(),
    'eier.png': _eier(),
    'saft.png': _saft(),
    'bonbon.png': _bonbon(),
    'schokolade.png': _schokolade(),
    'keks.png': _keks(),
    // Kosmo hat Hunger (AP6): Kosmo in drei Stimmungen, der Teller und das
    // Zahnweh-Symbol (das Herz ist die vorhandene Datei `herz.png`).
    'kosmo_hunger.png': _kosmo('hunger'),
    'kosmo_satt.png': _kosmo('froh'),
    'kosmo_zahnweh.png': _kosmo('zahnweh'),
    'teller.png': _teller(),
    'zahnweh.png': _zahnweh(),
  };
  final ziel = Directory('assets/images')..createSync(recursive: true);
  for (final eintrag in dateien.entries) {
    final png = _png(kante, kante, eintrag.value);
    File('${ziel.path}/${eintrag.key}').writeAsBytesSync(png);
    stdout.writeln('${eintrag.key}: ${png.length} Bytes ($kante×$kante)');
  }
}
