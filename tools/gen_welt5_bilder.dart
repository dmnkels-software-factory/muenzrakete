// Ignoriere lint-Regeln des App-Pakets: dieses Skript ist ein reines
// Dart-Werkzeug ohne Flutter.
//
// tool: gen_welt5_bilder.dart
//
// Zeichnet die kleinen Grafiken der Welt 5 (Fleißstern, Issue „Sechs neue
// Welten mit 18 Minispielen“) als PNG nach assets/images/ – für die Jobs
// (AP10): Gießkanne (`giesskanne.png`) und Blume (`blume.png`) für „Blumen
// gießen“, Roboter (`roboter.png`), Fleck (`fleck.png`) und Schwamm
// (`schwamm.png`) für „Roboter putzen“, Paket (`paket.png`) und Kiste
// (`kiste.png`) für „Pakete sortieren“ (der Farbpunkt des Pakets und der
// Kisten kommt aus den Bereichsfarben der App, nicht aus dem Bild); für die
// Kachel des noch nicht gebauten Orts „Fleiß-Uhr“ (AP11) die Uhr
// (`uhr.png`); die Kachel „Limonadenstand“ (AP12) nutzt das vorhandene
// `saft.png`. Wie tools/gen_welt4_bilder.dart mit eigenem PNG-Encoder (CRC32
// + zlib aus dart:io), ohne Paket-Abhängigkeit. In der App wird nichts im
// Code gezeichnet: Die Formen entstehen hier, die App lädt die fertigen
// Dateien.
//
// Aufruf (aus dem Projektwurzelverzeichnis): dart run tools/gen_welt5_bilder.dart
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

// ---------- Formen (wie tools/gen_welt4_bilder.dart) ----------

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

/// Deckung durch eine Ellipse mit den Halbachsen (rx, ry) um (cx, cy); die
/// Kantenbreite folgt der kleineren Halbachse.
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

  /// Malt eine Fläche mit Kontur-Zusatz-Parameter (ohne Zusatz) in [farbe].
  void formFlaeche(double Function(double x, double y, double extra) flaeche, Farbe farbe) {
    form((x, y) => flaeche(x, y, 0), farbe);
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

// ---------- Farben der Welt 5 ----------

const _rot = Farbe(235, 75, 85);
const _rosa = Farbe(255, 140, 170);
const _blau = Farbe(90, 190, 240);
const _dunkelblau = Farbe(50, 110, 190);
const _gelb = Farbe(255, 205, 60);
const _dunkelgelb = Farbe(220, 160, 40);
const _weiss = Farbe(255, 255, 255);
const _karton = Farbe(205, 160, 100);
const _kartonDunkel = Farbe(165, 120, 65);
const _holz = Farbe(200, 150, 95);
const _holzDunkel = Farbe(140, 95, 50);
const _gruen = Farbe(96, 190, 90);
const _grau = Farbe(150, 160, 180);
const _grauDunkel = Farbe(95, 105, 130);
const _silber = Farbe(205, 215, 230);
const _braun = Farbe(110, 70, 40);
const _tuerkis = Farbe(70, 200, 190);
const _fenster = Farbe(170, 225, 255);
const _erfolg = Farbe(96, 200, 120);

// ---------- Blumen gießen (AP10) ----------

/// Eine Gießkanne in Türkis: Körper, Ausguss nach links, Henkel nach
/// rechts – „Wasser für die Blumen“.
Float32List _giesskanne() {
  final l = _Leinwand();
  // Henkel (Bogen rechts).
  l.form(_strichForm((190, 110), (214, 150), 18), _kontur);
  l.form(_strichForm((214, 150), (196, 190), 18), _kontur);
  l.form(_strichForm((190, 110), (214, 150), 8), _tuerkis);
  l.form(_strichForm((214, 150), (196, 190), 8), _tuerkis);
  // Ausguss (schräg nach links oben) mit Tropfen.
  l.form(_strichForm((70, 150), (24, 96), 30), _kontur);
  l.form(_strichForm((70, 150), (24, 96), 20), _tuerkis);
  l.form(_strichForm((36, 92), (20, 78), 16), _kontur);
  l.form(_strichForm((36, 92), (20, 78), 8), _tuerkis);
  // Körper.
  l.form((x, y) => _rr(58, 100, 198, 226, 20)(x, y, 5), _kontur);
  l.form((x, y) => _rr(58, 100, 198, 226, 20)(x, y, 0), _tuerkis);
  l.form((x, y) => _rr(58, 100, 198, 130, 14)(x, y, 0), _dunkelblau);
  // Deckel und Glasstreifen.
  l.form((x, y) => _rr(80, 84, 176, 110, 10)(x, y, 5), _kontur);
  l.form((x, y) => _rr(80, 84, 176, 110, 10)(x, y, 0), _gelb);
  l.form(_strichForm((80, 150), (78, 200), 8), _glanz);
  // Wassertropfen unter dem Ausguss.
  l.mitKontur(_kr(40, 190, 12), _blau, rand: 3);
  l.mitKontur(_kr(20, 226, 8), _blau, rand: 3);
  return l.bild;
}

/// Eine Blume mit roten Blütenblättern, gelber Mitte, Stängel und zwei
/// Blättern – ohne Lesen: „gieße mich“.
Float32List _blume() {
  final l = _Leinwand();
  // Stängel.
  l.form(_strichForm((128, 150), (128, 236), 20), _kontur);
  l.form(_strichForm((128, 150), (128, 236), 12), _gruen);
  // Blätter.
  l.form((x, y) => _ellipse(x, y, 96, 206, 34, 16), _kontur);
  l.form((x, y) => _ellipse(x, y, 96, 206, 28, 11), _gruen);
  l.form((x, y) => _ellipse(x, y, 162, 190, 34, 16), _kontur);
  l.form((x, y) => _ellipse(x, y, 162, 190, 28, 11), _gruen);
  // Blütenblätter (sechs um die Mitte).
  for (var i = 0; i < 6; i++) {
    final a = i * math.pi / 3;
    final cx = 128 + math.cos(a) * 48, cy = 104 + math.sin(a) * 48;
    l.form((x, y) => _kr(cx, cy, 36)(x, y, 5), _kontur);
  }
  for (var i = 0; i < 6; i++) {
    final a = i * math.pi / 3;
    final cx = 128 + math.cos(a) * 48, cy = 104 + math.sin(a) * 48;
    l.form((x, y) => _kr(cx, cy, 36)(x, y, 0), _rot);
    l.form(_kreisForm(cx - 8, cy - 10, 10), _rosa);
  }
  // Mitte.
  l.mitKontur(_kr(128, 104, 30), _gelb);
  l.form(_kreisForm(118, 94, 6), _glanz);
  return l.bild;
}

// ---------- Roboter putzen (AP10) ----------

/// Ein freundlicher Roboter in Silber: Kopf mit Augen und Antenne, Körper
/// mit einem Panel – „putz mich sauber“.
Float32List _roboter() {
  final l = _Leinwand();
  // Antenne.
  l.form(_strichForm((128, 44), (128, 16), 10), _kontur);
  l.form(_strichForm((128, 44), (128, 16), 5), _grauDunkel);
  l.mitKontur(_kr(128, 14, 12), _rot, rand: 3);
  // Kopf.
  l.form((x, y) => _rr(56, 44, 200, 136, 26)(x, y, 5), _kontur);
  l.form((x, y) => _rr(56, 44, 200, 136, 26)(x, y, 0), _silber);
  // Gesichtsfeld.
  l.form((x, y) => _rr(72, 62, 184, 120, 16)(x, y, 0), _grauDunkel);
  // Augen.
  l.mitKontur(_kr(102, 90, 16), _fenster, rand: 3);
  l.mitKontur(_kr(154, 90, 16), _fenster, rand: 3);
  l.form(_kreisForm(102, 90, 7), _dunkelblau);
  l.form(_kreisForm(154, 90, 7), _dunkelblau);
  // Mund (Lächeln).
  l.form(_strichForm((108, 112), (148, 112), 6), _weiss);
  // Ohren.
  l.form((x, y) => _rr(36, 76, 58, 108, 8)(x, y, 5), _kontur);
  l.form((x, y) => _rr(36, 76, 58, 108, 8)(x, y, 0), _gelb);
  l.form((x, y) => _rr(198, 76, 220, 108, 8)(x, y, 5), _kontur);
  l.form((x, y) => _rr(198, 76, 220, 108, 8)(x, y, 0), _gelb);
  // Körper.
  l.form((x, y) => _rr(66, 140, 190, 236, 20)(x, y, 5), _kontur);
  l.form((x, y) => _rr(66, 140, 190, 236, 20)(x, y, 0), _grau);
  // Panel mit Lichtern.
  l.form((x, y) => _rr(84, 158, 172, 200, 10)(x, y, 0), _grauDunkel);
  l.form(_kreisForm(104, 179, 9), _erfolg);
  l.form(_kreisForm(128, 179, 9), _gelb);
  l.form(_kreisForm(152, 179, 9), _blau);
  // Beine.
  l.form((x, y) => _rr(80, 220, 116, 244, 8)(x, y, 5), _kontur);
  l.form((x, y) => _rr(80, 220, 116, 244, 8)(x, y, 0), _silber);
  l.form((x, y) => _rr(140, 220, 176, 244, 8)(x, y, 5), _kontur);
  l.form((x, y) => _rr(140, 220, 176, 244, 8)(x, y, 0), _silber);
  return l.bild;
}

/// Ein Schmutzfleck: unregelmäßiger brauner Klecks mit dunklerem Kern und
/// drei Spritzern – „wegwischen!“.
Float32List _fleck() {
  final l = _Leinwand();
  l.form((x, y) => _ellipse(x, y, 128, 128, 74, 62), _braun);
  l.form((x, y) => _ellipse(x, y, 96, 112, 40, 34), _braun);
  l.form((x, y) => _ellipse(x, y, 164, 146, 42, 36), _braun);
  l.form((x, y) => _ellipse(x, y, 128, 128, 44, 36), Farbe(80, 48, 26));
  l.form(_kreisForm(52, 60, 14), _braun);
  l.form(_kreisForm(206, 84, 11), _braun);
  l.form(_kreisForm(196, 206, 9), _braun);
  return l.bild;
}

/// Ein Schwamm in Gelb mit dunklerem Rand und Poren – „sauber!“.
Float32List _schwamm() {
  final l = _Leinwand();
  l.form((x, y) => _rr(24, 84, 232, 190, 26)(x, y, 5), _kontur);
  l.form((x, y) => _rr(24, 84, 232, 190, 26)(x, y, 0), _gelb);
  l.form((x, y) => _rr(24, 84, 232, 118, 22)(x, y, 0), _dunkelgelb);
  // Poren.
  l.form(_kreisForm(80, 150, 10), _dunkelgelb);
  l.form(_kreisForm(128, 160, 8), _dunkelgelb);
  l.form(_kreisForm(176, 146, 11), _dunkelgelb);
  l.form(_kreisForm(104, 100, 7), _glanz);
  l.form(_kreisForm(160, 98, 6), _glanz);
  // Glanzstreifen.
  l.form(_strichForm((40, 126), (76, 100), 8), _glanz);
  // Glitzersterne („sauber“).
  l.mitKontur(_kr(44, 40, 14), _weiss, rand: 3);
  l.mitKontur(_kr(214, 48, 11), _weiss, rand: 3);
  l.mitKontur(_kr(190, 222, 9), _weiss, rand: 3);
  return l.bild;
}

// ---------- Pakete sortieren (AP10) ----------

/// Ein Karton mit Klebestreifen und Adress-Etikett; der Farbpunkt des Pakets
/// setzt die App daneben (Bereichsfarbe).
Float32List _paket() {
  final l = _Leinwand();
  l.form((x, y) => _rr(36, 60, 220, 224, 12)(x, y, 5), _kontur);
  l.form((x, y) => _rr(36, 60, 220, 224, 12)(x, y, 0), _karton);
  // Deckel-Falte und Klebestreifen.
  l.formFlaeche(_rect(36, 60, 220, 96), _kartonDunkel);
  l.formFlaeche(_rect(120, 60, 136, 224), _gelb);
  // Etikett.
  l.formFlaeche(_rr(58, 124, 112, 176, 8), _weiss);
  l.formFlaeche(_rect(66, 134, 104, 140), _grauDunkel);
  l.formFlaeche(_rect(66, 148, 96, 154), _grauDunkel);
  return l.bild;
}

/// Eine Holzkiste mit Brettern und dunklem Inneren – der Farbpunkt der Kiste
/// setzt die App darüber (Bereichsfarbe).
Float32List _kiste() {
  final l = _Leinwand();
  // Inneres.
  l.form((x, y) => _rr(28, 72, 228, 236, 14)(x, y, 5), _kontur);
  l.form((x, y) => _rr(28, 72, 228, 236, 14)(x, y, 0), _holzDunkel);
  // Wand (unteres Drittel heller).
  l.form((x, y) => _rr(28, 150, 228, 236, 14)(x, y, 0), _holz);
  // Bretter-Linien.
  l.formFlaeche(_rect(28, 190, 228, 196), _holzDunkel);
  // Rand oben.
  l.form((x, y) => _rr(16, 56, 240, 92, 12)(x, y, 5), _kontur);
  l.form((x, y) => _rr(16, 56, 240, 92, 12)(x, y, 0), _holz);
  // Henkel.
  l.form(_strichForm((100, 150), (156, 150), 12), _kontur);
  l.form(_strichForm((100, 150), (156, 150), 6), _grauDunkel);
  return l.bild;
}

// ---------- Fleiß-Uhr (Kachel bis AP11) ----------

/// Eine Uhr: dunkler Ring, weißes Zifferblatt, gelber Zeiger auf „gleich“,
/// zwei Knöpfe – „die Zeit läuft“.
Float32List _uhr() {
  final l = _Leinwand();
  l.mitKontur(_kr(128, 132, 100), _grauDunkel);
  l.form(_kreisForm(128, 132, 82), _weiss);
  // Stundenmarken.
  for (var i = 0; i < 12; i++) {
    final a = i * math.pi / 6;
    l.form(
      _kreisForm(128 + math.cos(a) * 68, 132 + math.sin(a) * 68, i % 3 == 0 ? 7 : 4),
      _grauDunkel,
    );
  }
  // Zeiger.
  l.form(_strichForm((128, 132), (128, 76), 12), _rot);
  l.form(_strichForm((128, 132), (176, 132), 10), _dunkelblau);
  l.form(_kreisForm(128, 132, 10), _gelb);
  // Knöpfe oben.
  l.form((x, y) => _rr(90, 8, 118, 36, 8)(x, y, 4), _kontur);
  l.form((x, y) => _rr(90, 8, 118, 36, 8)(x, y, 0), _gelb);
  l.form((x, y) => _rr(138, 8, 166, 36, 8)(x, y, 4), _kontur);
  l.form((x, y) => _rr(138, 8, 166, 36, 8)(x, y, 0), _gelb);
  return l.bild;
}

// ---------- Limonadenstand (AP12) ----------

const _zitrone = Farbe(255, 235, 120);
const _haut = Farbe(255, 214, 170);
const _lila = Farbe(170, 120, 230);
const _orange = Farbe(255, 150, 60);

/// Ein Limonadenkrug: Glas mit gelber Limonade, Henkel rechts, weißer Deckel
/// mit Zitrone und Ausguss links – „hier ist Limonade drin“.
Float32List _krug() {
  final l = _Leinwand();
  // Henkel (Bogen rechts).
  l.form(_strichForm((196, 110), (224, 150), 22), _kontur);
  l.form(_strichForm((224, 150), (198, 196), 22), _kontur);
  l.form(_strichForm((196, 110), (224, 150), 12), _fenster);
  l.form(_strichForm((224, 150), (198, 196), 12), _fenster);
  // Körper (Glas) mit Limonade.
  l.form((x, y) => _rr(40, 96, 200, 232, 28)(x, y, 5), _kontur);
  l.form((x, y) => _rr(40, 96, 200, 232, 28)(x, y, 0), _fenster);
  l.form((x, y) => _rr(46, 140, 194, 226, 22)(x, y, 0), _gelb);
  // Deckel.
  l.form((x, y) => _rr(44, 72, 196, 104, 16)(x, y, 5), _kontur);
  l.form((x, y) => _rr(44, 72, 196, 104, 16)(x, y, 0), _weiss);
  // Zitrone auf dem Deckel.
  l.mitKontur(_kr(120, 56, 22), _zitrone);
  l.form(_kreisForm(112, 48, 6), _weiss);
  // Ausguss links.
  l.form(_strichForm((56, 100), (30, 80), 22), _kontur);
  l.form(_strichForm((56, 100), (30, 80), 13), _fenster);
  // Glanzstreifen.
  l.form(_strichForm((64, 150), (64, 210), 8), _glanz);
  return l.bild;
}

/// Ein Becher Limonade mit weißem Deckel und rotem Strohhalm – „ein Becher
/// zum Verkaufen“.
Float32List _becher() {
  final l = _Leinwand();
  // Strohhalm.
  l.form(_strichForm((158, 16), (130, 104), 18), _kontur);
  l.form(_strichForm((158, 16), (130, 104), 11), _rot);
  l.form(_strichForm((150, 38), (142, 60), 11), _weiss);
  // Becher mit Limonade.
  l.form((x, y) => _rr(68, 92, 188, 236, 22)(x, y, 5), _kontur);
  l.form((x, y) => _rr(68, 92, 188, 236, 22)(x, y, 0), _fenster);
  l.form((x, y) => _rr(74, 124, 182, 230, 18)(x, y, 0), _gelb);
  // Schaum.
  l.form((x, y) => _rr(74, 112, 182, 134, 10)(x, y, 0), _weiss);
  // Deckel.
  l.form((x, y) => _rr(60, 84, 196, 104, 10)(x, y, 5), _kontur);
  l.form((x, y) => _rr(60, 84, 196, 104, 10)(x, y, 0), _weiss);
  // Glanz.
  l.form(_strichForm((92, 150), (92, 210), 8), _glanz);
  return l.bild;
}

/// Ein Kunde: Kopf mit Haaren, Augen und Lächeln, Körper in [kleidung] –
/// „jemand, der Limonade kaufen möchte“. Vier Varianten mit verschiedenen
/// Farben unterscheiden die Kunden der Schlange.
Float32List _kunde(Farbe kleidung, Farbe haar) {
  final l = _Leinwand();
  // Körper.
  l.form((x, y) => _rr(56, 128, 200, 236, 40)(x, y, 5), _kontur);
  l.form((x, y) => _rr(56, 128, 200, 236, 40)(x, y, 0), kleidung);
  // Haare (ragen oben heraus), dann das Gesicht.
  l.mitKontur(_kr(128, 70, 56), haar);
  l.form(_kreisForm(128, 88, 50), _haut);
  // Augen.
  l.form(_kreisForm(110, 84, 7), _kontur);
  l.form(_kreisForm(146, 84, 7), _kontur);
  // Lächeln.
  l.form(_strichForm((110, 104), (120, 112), 6), _kontur);
  l.form(_strichForm((120, 112), (136, 112), 6), _kontur);
  l.form(_strichForm((136, 112), (146, 104), 6), _kontur);
  return l.bild;
}

/// Ein runder Knopf mit weißem Plus (grün) oder Minus (rot) – „mehr“ / „weniger“.
Float32List _zeichen(bool plus) {
  final l = _Leinwand();
  l.mitKontur(_kr(128, 128, 100), plus ? _erfolg : _rot);
  l.form(_strichForm((72, 128), (184, 128), 26), _weiss);
  if (plus) l.form(_strichForm((128, 72), (128, 184), 26), _weiss);
  return l.bild;
}

/// Gewinn: dicker grüner Pfeil nach oben mit einer Münze – „mehr Geld als
/// vorher“.
Float32List _gewinn() {
  final l = _Leinwand();
  for (final farbe in [_kontur, _erfolg]) {
    final breite = farbe == _kontur ? 48.0 : 36.0;
    l.form(_strichForm((100, 232), (100, 100), breite), farbe);
    l.form(_strichForm((36, 112), (100, 40), breite), farbe);
    l.form(_strichForm((164, 112), (100, 40), breite), farbe);
  }
  l.mitKontur(_kr(196, 196, 40), _gelb);
  l.form(_strichForm((196, 172), (196, 220), 8), _dunkelgelb);
  l.form(_strichForm((172, 196), (220, 196), 8), _dunkelgelb);
  return l.bild;
}

/// Verlust: dicker roter Pfeil nach unten mit einer Münze, die durchgestrichen
/// ist – „weniger Geld als vorher“.
Float32List _verlust() {
  final l = _Leinwand();
  for (final farbe in [_kontur, _rot]) {
    final breite = farbe == _kontur ? 48.0 : 36.0;
    l.form(_strichForm((100, 40), (100, 172), breite), farbe);
    l.form(_strichForm((36, 160), (100, 232), breite), farbe);
    l.form(_strichForm((164, 160), (100, 232), breite), farbe);
  }
  l.mitKontur(_kr(196, 196, 40), _gelb);
  l.form(_strichForm((176, 176), (216, 216), 8), _dunkelgelb);
  l.form(_strichForm((216, 176), (176, 216), 8), _dunkelgelb);
  return l.bild;
}

/// Gleichstand: eine Waage mit zwei gleich schweren Münzen – „genauso viel
/// Geld wie vorher“.
Float32List _gleichstand() {
  final l = _Leinwand();
  // Mast und Fuß.
  l.form(_strichForm((128, 60), (128, 200), 22), _kontur);
  l.form(_strichForm((128, 60), (128, 200), 14), _grau);
  l.form((x, y) => _rr(64, 196, 192, 224, 12)(x, y, 5), _kontur);
  l.form((x, y) => _rr(64, 196, 192, 224, 12)(x, y, 0), _grauDunkel);
  // Balken.
  l.form(_strichForm((40, 64), (216, 64), 20), _kontur);
  l.form(_strichForm((40, 64), (216, 64), 12), _grau);
  // Ketten.
  l.form(_strichForm((52, 70), (52, 120), 8), _kontur);
  l.form(_strichForm((204, 70), (204, 120), 8), _kontur);
  // Zwei gleiche Münzen.
  for (final cx in [52.0, 204.0]) {
    l.mitKontur(_kr(cx, 160, 44), _gelb);
    l.form(_strichForm((cx - 22, 160), (cx + 22, 160), 10), _dunkelgelb);
  }
  return l.bild;
}

/// Ein rotes X mit dunkler Kontur – „hat nicht geklappt“ (der Kunde geht ohne
/// Kauf, weil der Becher ihm zu teuer ist).
Float32List _xRot() {
  final l = _Leinwand();
  for (final farbe in [_kontur, _rot]) {
    final breite = farbe == _kontur ? 52.0 : 38.0;
    l.form(_strichForm((48, 48), (208, 208), breite), farbe);
    l.form(_strichForm((208, 48), (48, 208), breite), farbe);
  }
  return l.bild;
}

/// Ein leerer, gekippter Becher ohne Limonade – „ausverkauft, kein Becher
/// mehr“.
Float32List _becherLeer() {
  final l = _Leinwand();
  // Strohhalm (ragt seitlich heraus).
  l.form(_strichForm((170, 70), (214, 44), 18), _kontur);
  l.form(_strichForm((170, 70), (214, 44), 11), _grau);
  // Becher (gekippt: über die rundRect-Fläche gedreht – hier als schräg
  // liegendes rundes Rechteck mit Hilfe einer Drehung der Punkte).
  double gedreht(double px, double py, double extra) {
    final dx = px - 128, dy = py - 128;
    final c = math.cos(0.5), s = math.sin(0.5);
    final x = 128 + dx * c - dy * s, y = 128 + dx * s + dy * c;
    return _rundRect(x, y, 60 - extra, 100 - extra, 196 + extra, 176 + extra, 18 + extra);
  }

  l.form((x, y) => gedreht(x, y, 5), _kontur);
  l.form((x, y) => gedreht(x, y, 0), _fenster);
  // Boden (jetzt links oben) als Streifen.
  l.form(_strichForm((70, 88), (110, 68), 12), _grau);
  // Glanz.
  l.form(_strichForm((110, 150), (180, 116), 8), _glanz);
  // Rotes X darüber.
  l.form(_strichForm((150, 150), (214, 214), 20), _kontur);
  l.form(_strichForm((214, 150), (150, 214), 20), _kontur);
  l.form(_strichForm((150, 150), (214, 214), 12), _rot);
  l.form(_strichForm((214, 150), (150, 214), 12), _rot);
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
    // Blumen gießen: Gießkanne (Kachel und Demo) und Blume.
    'giesskanne.png': _giesskanne(),
    'blume.png': _blume(),
    // Roboter putzen: Roboter, Fleck und Schwamm.
    'roboter.png': _roboter(),
    'fleck.png': _fleck(),
    'schwamm.png': _schwamm(),
    // Pakete sortieren: Paket und Kiste (Farbpunkte aus der App).
    'paket.png': _paket(),
    'kiste.png': _kiste(),
    // Fleiß-Uhr: die Kachel bis das Spiel kommt (AP11).
    'uhr.png': _uhr(),
    // Limonadenstand (AP12): Krug und Becher, vier Kunden, Plus/Minus,
    // Gewinn / Verlust / Gleichstand.
    'krug.png': _krug(),
    'becher.png': _becher(),
    'kunde_1.png': _kunde(_blau, _braun),
    'kunde_2.png': _kunde(_rosa, _kontur),
    'kunde_3.png': _kunde(_gruen, _dunkelgelb),
    'kunde_4.png': _kunde(_lila, _orange),
    'plus.png': _zeichen(true),
    'minus.png': _zeichen(false),
    'gewinn.png': _gewinn(),
    'verlust.png': _verlust(),
    'gleichstand.png': _gleichstand(),
    'x_rot.png': _xRot(),
    'becher_leer.png': _becherLeer(),
  };
  final ziel = Directory('assets/images')..createSync(recursive: true);
  for (final eintrag in dateien.entries) {
    final png = _png(kante, kante, eintrag.value);
    File('${ziel.path}/${eintrag.key}').writeAsBytesSync(png);
    stdout.writeln('${eintrag.key}: ${png.length} Bytes ($kante×$kante)');
  }
}
