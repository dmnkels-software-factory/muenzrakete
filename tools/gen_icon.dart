// Ignoriere lint-Regeln des App-Pakets: dieses Skript ist ein reines
// Dart-Werkzeug ohne Flutter.
//
// tool: gen_icon.dart
//
// ERSETZT – SCHREIBT NUR AUSDRÜCKLICH: Seit dem Issue „Neue Bilder übernehmen“
// (AP1) sind die App-Icon-PNGs unter android/app/src/main/res/mipmap-*/
// vom Owner freigegebene Bilder und werden unverändert übernommen (nur die
// vier Adaptive-Icon-Vordergründe unter xxxhdpi sind daraus abgeleitet:
// tools/gen_icon_vordergrund.dart, Entscheidung B des Owners im Issue).
// Dieser Generator zeichnet nur noch das frühere Motiv (Rakete + Goldmünze
// über Himmel und Wiese). Ein Lauf ohne das Flag
// `--freigegebene-symbole-ueberschreiben` wird abgelehnt, bevor er eine
// Datei schreibt – so überschreibt kein versehentlicher Aufruf die
// freigegebenen Symbole (K1 und K13 des Issues). Die Datei bleibt als
// Dokumentation des bisherigen Symbols erhalten.
//
// Erzeugte das frühere MünzRakete-App-Icon (Rakete + Goldmünze über Himmel
// und Wiese) als PNG-Mipmaps für alle Dichten plus Adaptive-Icon-Vordergrund.
// Ausdrücklicher Lauf: `dart run tools/gen_icon.dart
// --freigegebene-symbole-ueberschreiben` – die Ergebnisse werden committet,
// das Skript muss nicht Teil des Builds sein.
//
// Bewusst ohne Paket-Abhängigkeiten: PNG wird hier selbst geschrieben
// (CRC32 + zlib aus dart:io).
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

// ---------- Farben (lib/ui/theme.dart) ----------
const _himmelOben = Color3(0x8F, 0xD4, 0xFF);
const _himmelUnten = Color3(0xE3, 0xF5, 0xFF);
const _wiese = Color3(0x7E, 0xD9, 0x57);
const _huegel = Color3(0x8F, 0xE0, 0x6B);
const _papier = Color3(0xFF, 0xF9, 0xEF);
const _tinte = Color3(0x33, 0x47, 0x5B);
const _primaer = Color3(0xFF, 0x7A, 0x45);
const _primaerDunkel = Color3(0xE8, 0x62, 0x2E);
const _fenster = Color3(0x4F, 0xC3, 0xF7);
const _gold = Color3(0xE3, 0xC0, 0x5A);
const _goldDunkel = Color3(0xB8, 0x91, 0x3C);
const _sonne = Color3(0xFF, 0xD4, 0x47);

class Color3 {
  const Color3(this.r, this.g, this.b);
  final int r, g, b;
}

Color3 _mix(Color3 a, Color3 b, double t) => Color3(
      (a.r + (b.r - a.r) * t).round(),
      (a.g + (b.g - a.g) * t).round(),
      (a.b + (b.b - a.b) * t).round(),
    );

// ---------- Komposition ----------
// Alle Koordinaten normalisiert (0..1) auf die Icon-Kante. Das Motiv liegt
// komplett im inneren Kreis um (0.5, 0.5) mit Radius ~0.30, damit es in der
// Adaptive-Icon-Maske vollständig sichtbar bleibt.
const _raketeMitte = Offset2(0.40, 0.46);
const _raketeDreh = -0.30; // rad, Nase leicht nach links oben
const _muenzeMitte = Offset2(0.615, 0.645);
const _muenzeRadius = 0.115;

class Offset2 {
  const Offset2(this.x, this.y);
  final double x, y;
}

bool _imKreis(Offset2 p, Offset2 c, double r) {
  final dx = p.x - c.x, dy = p.y - c.y;
  return dx * dx + dy * dy <= r * r;
}

bool _imRing(Offset2 p, Offset2 c, double rInnen, double rAussen) =>
    _imKreis(p, c, rAussen) && !_imKreis(p, c, rInnen);

bool _imDreieck(Offset2 p, Offset2 a, Offset2 b, Offset2 c) {
  double kreuz(Offset2 u, Offset2 v, Offset2 w) =>
      (v.x - u.x) * (w.y - u.y) - (v.y - u.y) * (w.x - u.x);
  final d1 = kreuz(a, b, p), d2 = kreuz(b, c, p), d3 = kreuz(c, a, p);
  final negativ = d1 < 0 || d2 < 0 || d3 < 0;
  final positiv = d1 > 0 || d2 > 0 || d3 > 0;
  return !(negativ && positiv);
}

/// Rumpf: Rechteck mit runder Spitze (Halbkreis).
bool _imRumpf(Offset2 q, double halbBreite, double oben, double unten,
    {double delta = 0}) {
  final spitzeY = oben + halbBreite;
  final imRechteck = q.x.abs() <= halbBreite + delta &&
      q.y >= spitzeY - delta &&
      q.y <= unten + delta;
  final imBogen =
      _imKreis(q, Offset2(0, spitzeY), halbBreite + delta) && q.y < spitzeY;
  return imRechteck || imBogen;
}

/// Farbe eines Sample-Punkts (0..1), von hinten nach vorn.
Color3 _farbe(Offset2 p, {required bool mitEurozeichen}) {
  // Himmel/Wiese
  final horizon = 0.70;
  if (p.y < horizon) {
    final t = (p.y / horizon).clamp(0.0, 1.0);
    final himmel = _mix(_himmelOben, _himmelUnten, t);
    // Sonne und Wolke nur im Himmel
    if (_imKreis(p, const Offset2(0.84, 0.15), 0.055)) return _sonne;
    if (_imKreis(p, const Offset2(0.18, 0.24), 0.050) ||
        _imKreis(p, const Offset2(0.245, 0.25), 0.036) ||
        _imKreis(p, const Offset2(0.115, 0.265), 0.032)) {
      return _papier;
    }
    if (_imKreis(p, const Offset2(0.80, 0.335), 0.035) ||
        _imKreis(p, const Offset2(0.735, 0.345), 0.026)) {
      return _papier;
    }
    return himmel;
  }
  if (_imKreis(p, const Offset2(0.30, 1.12), 0.48)) return _huegel;
  return _wiese;

  // Hinweis: Münze und Rakete werden in _farbeDetail gezeichnet, damit diese
  // Funktion übersichtlich bleibt.
}

Color3 _farbeDetail(Offset2 p, {required bool mitEurozeichen}) {
  // --- Münze (liegt über der Wiese, unter der Rakete) ---
  final muenzeAussen = _muenzeRadius;
  final muenzeInnen = _muenzeRadius - 0.014;
  if (_imKreis(p, _muenzeMitte, muenzeAussen + 0.010)) {
    if (!_imKreis(p, _muenzeMitte, muenzeAussen)) return _goldDunkel; // Rand
    if (_imRing(p, _muenzeMitte, muenzeInnen * 0.55, muenzeInnen * 0.68)) {
      return _goldDunkel; // innerer Ring
    }
    if (mitEurozeichen) {
      // € aus offenem Ring und zwei Balken
      final c = Offset2(_muenzeMitte.x - 0.004, _muenzeMitte.y + 0.002);
      final d = math.sqrt(
          math.pow(p.x - c.x, 2) + math.pow(p.y - c.y, 2).toDouble());
      final winkel = math.atan2(p.y - c.y, p.x - c.x);
      final geoeffnet = winkel.abs() < 0.55; // Öffnung zeigt nach rechts
      if (d >= muenzeInnen * 0.22 && d <= muenzeInnen * 0.36 && !geoeffnet) {
        return _tinte;
      }
      for (final abstand in const [0.020, 0.042]) {
        if ((p.y - (c.y + abstand)).abs() <= 0.0055 &&
            p.x >= c.x - muenzeInnen * 0.30 &&
            p.x <= c.x + muenzeInnen * 0.24) {
          return _tinte;
        }
      }
    }
    return _gold;
  }

  // --- Rakete in gedrehtem Lokal-Koordinatensystem ---
  final cos = math.cos(_raketeDreh), sin = math.sin(_raketeDreh);
  final rx = p.x - _raketeMitte.x, ry = p.y - _raketeMitte.y;
  final q = Offset2(rx * cos - ry * sin, rx * sin + ry * cos);

  const halbBreite = 0.085;
  const oben = -0.230, unten = 0.180;
  const kontur = 0.012;

  // Flamme
  if (_imDreieck(q, const Offset2(-0.042, unten - 0.004),
          const Offset2(0.042, unten - 0.004), const Offset2(0.0, 0.315))) {
    if (_imDreieck(q, const Offset2(-0.020, unten - 0.004),
        const Offset2(0.020, unten - 0.004), const Offset2(0.0, 0.260))) {
      return _primaer;
    }
    return _sonne;
  }
  // Flossen
  final flossen = [
    [
      const Offset2(-halbBreite + 0.008, 0.075),
      const Offset2(-0.170, 0.195),
      const Offset2(-halbBreite + 0.008, 0.150),
    ],
    [
      const Offset2(halbBreite - 0.008, 0.075),
      const Offset2(0.170, 0.195),
      const Offset2(halbBreite - 0.008, 0.150),
    ],
  ];
  for (final f in flossen) {
    if (_imDreieck(q, f[0], f[1], f[2])) return _primaerDunkel;
  }
  // Rumpf mit Kontur
  if (_imRumpf(q, halbBreite + kontur, oben - kontur, unten + kontur)) {
    if (!_imRumpf(q, halbBreite, oben, unten)) return _tinte;
    // Fenster mit hellem Ring
    if (_imKreis(q, const Offset2(0, -0.085), 0.052)) return _fenster;
    if (_imKreis(q, const Offset2(0, -0.085), 0.062)) return _papier;
    return _papier;
  }
  return _farbe(p, mitEurozeichen: mitEurozeichen);
}

// ---------- Rasterisierung ----------
Uint8List _rendern(int groesse) {
  final img = Uint8List(groesse * groesse * 4);
  const ss = 4; // 4x4 Supersampling für weiche Kanten
  final schritt = 1.0 / groesse;
  var i = 0;
  for (var y = 0; y < groesse; y++) {
    for (var x = 0; x < groesse; x++) {
      var r = 0, g = 0, b = 0;
      for (var sy = 0; sy < ss; sy++) {
        for (var sx = 0; sx < ss; sx++) {
          final p = Offset2(
            (x + (sx + 0.5) / ss) * schritt,
            (y + (sy + 0.5) / ss) * schritt,
          );
          final c = _farbeDetail(p, mitEurozeichen: groesse >= 72);
          r += c.r;
          g += c.g;
          b += c.b;
        }
      }
      final n = ss * ss;
      img[i++] = r ~/ n;
      img[i++] = g ~/ n;
      img[i++] = b ~/ n;
      img[i++] = 255;
    }
  }
  return img;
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
  final crcDaten = <int>[...typBytes, ...daten];
  final crc = ByteData(4)..setUint32(0, _crc32(crcDaten));
  out.add(_bytes(crc));
  return out.toBytes();
}

Uint8List _png(int groesse, Uint8List rgba) {
  final ihdr = ByteData(13)
    ..setUint32(0, groesse)
    ..setUint32(4, groesse)
    ..setUint8(8, 8) // Bit-Tiefe
    ..setUint8(9, 6) // Farbtyp RGBA
    ..setUint8(10, 0)
    ..setUint8(11, 0)
    ..setUint8(12, 0);

  // Scanlines mit Filter-Byte 0
  final roh = BytesBuilder();
  for (var y = 0; y < groesse; y++) {
    roh.addByte(0);
    roh.add(rgba.sublist(y * groesse * 4, (y + 1) * groesse * 4));
  }
  final idat = zlib.encode(roh.toBytes());

  final png = BytesBuilder();
  png.add([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  png.add(_chunk('IHDR', _bytes(ihdr)));
  png.add(_chunk('IDAT', idat));
  png.add(_chunk('IEND', const []));
  return png.toBytes();
}

// ---------- Wächter ----------
/// Argument, mit dem ein Lauf ausdrücklich die freigegebenen App-Icon-Dateien
/// überschreiben darf. Jeder Aufruf ohne dieses Flag wird abgelehnt, bevor
/// eine Datei geschrieben wird (siehe Dateikopf).
const String ueberschreibenFlag = '--freigegebene-symbole-ueberschreiben';

/// `true` nur, wenn [argumente] das [ueberschreibenFlag] enthält.
bool ueberschreibenErwuenscht(List<String> argumente) =>
    argumente.contains(ueberschreibenFlag);

/// Die Ablehnung des Wächters für stderr: warum der Lauf stoppt und wie das
/// frühere Symbol ausdrücklich geschrieben würde.
String waechterMeldung() => 'tools/gen_icon.dart: Abbruch, nichts geschrieben. '
    'Dieses Skript zeichnet nur das frühere Symbol (Rakete + Goldmünze über '
    'Himmel und Wiese) und würde die vom Owner freigegebenen App-Icon-Dateien '
    'unter android/app/src/main/res/mipmap-*/ überschreiben (Issue „Neue '
    'Bilder übernehmen“, AP1). Wer wirklich das frühere Symbol schreiben will, '
    'ruft es mit $ueberschreibenFlag auf; die vier kleineren '
    'Adaptive-Icon-Vordergründe erzeugt tools/gen_icon_vordergrund.dart.';

// ---------- Ausgabe ----------
void main(List<String> argumente) {
  if (!ueberschreibenErwuenscht(argumente)) {
    stderr.writeln(waechterMeldung());
    exitCode = 1;
    return;
  }

  final res =
      Platform.script.resolve('../android/app/src/main/res').toFilePath();
  final ausgaben = <String, int>{
    '$res/mipmap-mdpi/ic_launcher.png': 48,
    '$res/mipmap-hdpi/ic_launcher.png': 72,
    '$res/mipmap-xhdpi/ic_launcher.png': 96,
    '$res/mipmap-xxhdpi/ic_launcher.png': 144,
    '$res/mipmap-xxxhdpi/ic_launcher.png': 192,
    // Vordergrund des Adaptive Icons (108-dp-Raster, 4× Dichte)
    '$res/mipmap-xxxhdpi/ic_launcher_foreground.png': 432,
  };
  for (final e in ausgaben.entries) {
    final bytes = _png(e.value, _rendern(e.value));
    File(e.key).writeAsBytesSync(bytes);
    stdout.writeln('${e.key} (${e.value}x${e.value}, ${bytes.length} Bytes)');
  }
}
