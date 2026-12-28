// tool: gen_icon_vordergrund.dart
//
// Rechnet die Adaptive-Icon-Vordergründe für mdpi, hdpi, xhdpi und xxhdpi
// (108, 162, 216, 324 px) aus dem freigegebenen xxxhdpi-Vordergrund
// (android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_foreground.png,
// 432×432 px) herunter und schreibt sie nach
// android/app/src/main/res/mipmap-<dichte>/ic_launcher_foreground.png.
// Lauf: `dart run tools/gen_icon_vordergrund.dart` – die Ergebnisse werden
// committet, das Skript ist nicht Teil des Builds (gleiche Idee wie
// tools/gen_rakete.dart).
//
// Hintergrund (Issue „Neue Bilder übernehmen“, AP1): Der Owner hat nur den
// xxxhdpi-Vordergrund freigegeben; die vier kleineren Dichten fehlten in den
// Vorlagen. Seine Entscheidung B im Issue: die vier Vordergründe aus der
// xxxhdpi-Datei herunterrechnen – eine vom Owner freigegebene Ausnahme von
// „nicht skaliert“ (K13). Die fünf Legacy-Symbole ic_launcher.png und der
// xxxhdpi-Vordergrund bleiben unverändert; dieses Skript fasst sie nicht an.
//
// Verfahren: flächengemitteltes Herunterrechnen (Box-Filter mit exakter
// Teilflächen-Deckung – jeder Zielpixel mittelt den Quellbereich, den er
// abdeckt) auf vormultipliziertem Alpha, damit transparente Ränder keinen
// dunklen Saum bekommen; danach zurück in gerades Alpha. Deterministisch und
// ohne Paket-Abhängigkeiten: PNG wird hier selbst gelesen und geschrieben
// (CRC32 selbst, zlib aus dart:io).
import 'dart:io' show File, stdout, zlib;
import 'dart:math' as math;
import 'dart:typed_data';

// ─── Quellen und Ziele ──────────────────────────────────────────────────────

/// Der freigegebene Vordergrund (einzige Quelle dieses Skripts).
const String quellePfad =
    'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_foreground.png';

/// Kantenlänge des freigegebenen Vordergrunds in Pixeln.
const int quellePx = 432;

/// Die vier abgeleiteten Vordergründe: Dichte → Android-Größe des
/// Adaptive-Icon-Vordergrunds (108-dp-Raster, je Stufe das 1,5-Fache).
const List<({String dichte, int px})> ziele = [
  (dichte: 'xxhdpi', px: 324),
  (dichte: 'xhdpi', px: 216),
  (dichte: 'hdpi', px: 162),
  (dichte: 'mdpi', px: 108),
];

/// Dateiname des Vordergrunds im mipmap-Ordner der Dichte.
const String dateiName = 'ic_launcher_foreground.png';

// ─── Bild ───────────────────────────────────────────────────────────────────

/// Rechteckiges RGBA-Bild (8 Bit je Kanal, gerades Alpha, nicht
/// vormultipliziert), zeilenweise von oben links.
class RgbaBild {
  RgbaBild(this.breite, this.hoehe, this.px)
    : assert(px.length == breite * hoehe * 4);

  final int breite;
  final int hoehe;

  /// Pixel zeilenweise, vier Bytes je Pixel (R, G, B, A).
  final Uint8List px;
}

// ─── PNG lesen ──────────────────────────────────────────────────────────────

const List<int> _pngSignatur = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

/// Liest ein PNG mit 8 Bit je Kanal, Farbtyp RGB oder RGBA, ohne Interlace –
/// alles andere wirft eine [FormatException] mit Grund. Farbtyp RGB wird mit
/// Alpha 255 zu RGBA. Die CRC jedes Blocks wird geprüft.
RgbaBild lesePng(Uint8List bytes) {
  if (!_startsWith(bytes, 0, _pngSignatur)) {
    throw const FormatException('keine PNG-Signatur');
  }
  final daten = ByteData.sublistView(bytes);
  var breite = 0, hoehe = 0, bitTiefe = 0, farbtyp = 0, interlace = 0;
  var ihdrGesehen = false;
  final idat = BytesBuilder();
  var pos = 8;
  lesen:
  while (pos + 12 <= bytes.length) {
    final laenge = daten.getUint32(pos);
    final typ = String.fromCharCodes(bytes, pos + 4, pos + 8);
    if (pos + 12 + laenge > bytes.length) {
      throw FormatException('Block $typ reicht über das Dateiende');
    }
    if (crc32(Uint8List.sublistView(bytes, pos + 4, pos + 8 + laenge)) !=
        daten.getUint32(pos + 8 + laenge)) {
      throw FormatException('CRC-Fehler im Block $typ');
    }
    switch (typ) {
      case 'IHDR':
        if (laenge != 13) {
          throw FormatException('IHDR ist $laenge Bytes lang statt 13');
        }
        breite = daten.getUint32(pos + 8);
        hoehe = daten.getUint32(pos + 12);
        bitTiefe = bytes[pos + 16];
        farbtyp = bytes[pos + 17];
        if (bytes[pos + 18] != 0 || bytes[pos + 19] != 0) {
          throw const FormatException(
            'ungültige Kompressions- oder Filter-Methode im IHDR',
          );
        }
        interlace = bytes[pos + 20];
        ihdrGesehen = true;
      case 'IDAT':
        idat.add(Uint8List.sublistView(bytes, pos + 8, pos + 8 + laenge));
      case 'IEND':
        break lesen;
    }
    pos += 12 + laenge;
  }
  if (!ihdrGesehen) throw const FormatException('kein IHDR-Block');
  if (breite == 0 || hoehe == 0) {
    throw FormatException('leeres Bild ($breite×$hoehe px)');
  }
  if (bitTiefe != 8) {
    throw FormatException('Bit-Tiefe $bitTiefe nicht unterstützt (nur 8)');
  }
  if (interlace != 0) {
    throw FormatException('Interlace $interlace nicht unterstützt (nur 0)');
  }
  final kanaele = switch (farbtyp) {
    2 => 3,
    6 => 4,
    _ => throw FormatException(
      'Farbtyp $farbtyp nicht unterstützt (nur 2 = RGB und 6 = RGBA)',
    ),
  };

  // Filter rückgängig machen: je Zeile ein Filter-Byte vor den Pixeln.
  final roh = Uint8List.fromList(zlib.decode(idat.toBytes()));
  final zeilenLaenge = breite * kanaele;
  if (roh.length != hoehe * (zeilenLaenge + 1)) {
    throw FormatException(
      'IDAT entfaltet ${roh.length} Bytes, erwartet sind '
      '${hoehe * (zeilenLaenge + 1)}',
    );
  }
  final px = Uint8List(breite * hoehe * 4);
  var vorher = Uint8List(zeilenLaenge);
  var zeile = Uint8List(zeilenLaenge);
  var off = 0;
  for (var y = 0; y < hoehe; y++) {
    final filter = roh[off];
    for (var i = 0; i < zeilenLaenge; i++) {
      final rohWert = roh[off + 1 + i];
      final links = i >= kanaele ? zeile[i - kanaele] : 0;
      final oben = vorher[i];
      final obenLinks = i >= kanaele ? vorher[i - kanaele] : 0;
      zeile[i] = switch (filter) {
        0 => rohWert,
        1 => rohWert + links,
        2 => rohWert + oben,
        3 => rohWert + ((links + oben) >> 1),
        4 => rohWert + _paeth(links, oben, obenLinks),
        _ => throw FormatException('unbekannter Filter $filter in Zeile $y'),
      } & 0xFF;
    }
    final ziel = y * breite * 4;
    if (kanaele == 4) {
      px.setRange(ziel, ziel + breite * 4, zeile);
    } else {
      for (var x = 0; x < breite; x++) {
        px[ziel + x * 4] = zeile[x * 3];
        px[ziel + x * 4 + 1] = zeile[x * 3 + 1];
        px[ziel + x * 4 + 2] = zeile[x * 3 + 2];
        px[ziel + x * 4 + 3] = 0xFF;
      }
    }
    final tmp = vorher;
    vorher = zeile;
    zeile = tmp;
    off += 1 + zeilenLaenge;
  }
  return RgbaBild(breite, hoehe, px);
}

bool _startsWith(Uint8List bytes, int pos, List<int> werte) {
  if (pos + werte.length > bytes.length) return false;
  for (var i = 0; i < werte.length; i++) {
    if (bytes[pos + i] != werte[i]) return false;
  }
  return true;
}

/// Paeth-Predictor des PNG-Filters 4.
int _paeth(int a, int b, int c) {
  final p = a + b - c;
  final pa = (p - a).abs();
  final pb = (p - b).abs();
  final pc = (p - c).abs();
  if (pa <= pb && pa <= pc) return a;
  if (pb <= pc) return b;
  return c;
}

// ─── PNG schreiben ──────────────────────────────────────────────────────────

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

/// CRC32 nach PNG über [daten] (Typ und Inhalt eines Blocks).
int crc32(List<int> daten) {
  var c = 0xFFFFFFFF;
  for (final b in daten) {
    c = _crcTabelle[(c ^ b) & 0xFF] ^ (c >> 8);
  }
  return (c ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}

/// Ein PNG-Block: Länge, Typ [typ], [daten] und deren CRC32 – so wie er in
/// der Datei liegt.
Uint8List pngBlock(String typ, List<int> daten) {
  final out = BytesBuilder();
  out.add((ByteData(4)..setUint32(0, daten.length)).buffer.asUint8List());
  final typBytes = typ.codeUnits;
  out.add(typBytes);
  out.add(daten);
  out.add(
    (ByteData(4)..setUint32(0, crc32([...typBytes, ...daten]))).buffer
        .asUint8List(),
  );
  return out.toBytes();
}

/// Schreibt [bild] als PNG: 8 Bit RGBA, ohne Interlace, zlib-Kompression aus
/// dart:io. Je Zeile wird der Filter (0–4) gewählt, der die kleinsten
/// Bytewerte ergibt (Summe der Beträge, die Heuristik von libpng) – so
/// bleibt die Datei deutlich kleiner als ohne Filterung.
Uint8List schreibePng(RgbaBild bild) {
  final ihdr = ByteData(13)
    ..setUint32(0, bild.breite)
    ..setUint32(4, bild.hoehe)
    ..setUint8(8, 8) // Bit-Tiefe
    ..setUint8(9, 6) // Farbtyp RGBA
    ..setUint8(10, 0) // Kompression
    ..setUint8(11, 0) // Filter
    ..setUint8(12, 0); // Interlace
  const kanaele = 4;
  final roh = BytesBuilder();
  var vorher = Uint8List(bild.breite * kanaele);
  for (var y = 0; y < bild.hoehe; y++) {
    final zeile = Uint8List.sublistView(
      bild.px,
      y * bild.breite * kanaele,
      (y + 1) * bild.breite * kanaele,
    );
    final (filter, gefiltert) = _besteZeile(zeile, vorher, kanaele);
    roh.addByte(filter);
    roh.add(gefiltert);
    vorher = zeile;
  }
  final png = BytesBuilder();
  png.add(_pngSignatur);
  png.add(pngBlock('IHDR', ihdr.buffer.asUint8List()));
  png.add(pngBlock('IDAT', zlib.encode(roh.toBytes())));
  png.add(pngBlock('IEND', const []));
  return png.toBytes();
}

/// Filtert [zeile] (Pixel der Zeile, [kanaele] Bytes je Pixel) gegen die
/// Zeile darüber ([vorher], Nullen zu Beginn des Bildes) und liefert den
/// Filter mit der kleinsten Summe der gefilterten Bytes zusammen mit seiner
/// gefilterten Zeile – der Filter-Byte der PNG-Datei und ihr Inhalt.
(int, Uint8List) _besteZeile(Uint8List zeile, Uint8List vorher, int kanaele) {
  var beste = 0;
  var besteSumme = 1 << 62;
  Uint8List? besteZeile;
  for (var filter = 0; filter <= 4; filter++) {
    final gefiltert = Uint8List(zeile.length);
    var summe = 0;
    for (var i = 0; i < zeile.length; i++) {
      final links = i >= kanaele ? zeile[i - kanaele] : 0;
      final oben = vorher[i];
      final obenLinks = i >= kanaele ? vorher[i - kanaele] : 0;
      final wert = switch (filter) {
        0 => zeile[i],
        1 => zeile[i] - links,
        2 => zeile[i] - oben,
        3 => zeile[i] - ((links + oben) >> 1),
        _ => zeile[i] - _paeth(links, oben, obenLinks),
      } & 0xFF;
      gefiltert[i] = wert;
      summe += wert;
      if (summe >= besteSumme) break; // schlechter als der bisher Beste
    }
    if (summe < besteSumme) {
      besteSumme = summe;
      beste = filter;
      besteZeile = gefiltert;
    }
  }
  return (beste, besteZeile!);
}

// ─── Herunterrechnen ────────────────────────────────────────────────────────

/// Rechnet [quelle] auf die Kantenlänge [groesse] (quadratisch) herunter:
/// Jeder Zielpixel ist das Flächengewichtsmittel des Quellbereichs, den er
/// abdeckt (Box-Filter mit exakter Teilflächen-Deckung), gerechnet auf
/// vormultipliziertem Alpha – ein Zielpixel, der halb transparente Ränder
/// überdeckt, nimmt deren Farbe im Verhältnis ihrer Deckung an und wird
/// nicht dunkler. Ein Zielpixel ohne jeden Deckungsanteil bleibt
/// (0, 0, 0, 0).
RgbaBild rechneHerunter(RgbaBild quelle, int groesse) {
  if (groesse < 1) {
    throw ArgumentError.value(groesse, 'groesse', 'muss mindestens 1 sein');
  }
  if (groesse > quelle.breite || groesse > quelle.hoehe) {
    throw ArgumentError(
      '$groesse px ist größer als die Quelle (${quelle.breite}×'
      '${quelle.hoehe} px) – Hochrechnen unterstützt dieses Skript nicht.',
    );
  }
  final px = Uint8List(groesse * groesse * 4);
  final sx = quelle.breite / groesse;
  final sy = quelle.hoehe / groesse;
  for (var y = 0; y < groesse; y++) {
    // Bis an den Bildrand begrenzen, damit Rundungsfehler nie über ihn
    // hinaus lesen (der letzte Zielbereich endet genau an der Kante).
    final y0 = math.min(y * sy, quelle.hoehe - 1.0);
    final y1 = math.min((y + 1) * sy, quelle.hoehe.toDouble());
    for (var x = 0; x < groesse; x++) {
      final x0 = math.min(x * sx, quelle.breite - 1.0);
      final x1 = math.min((x + 1) * sx, quelle.breite.toDouble());
      var summeA = 0.0, summeR = 0.0, summeG = 0.0, summeB = 0.0;
      for (var qy = y0.floor(); qy < y1.ceil(); qy++) {
        final wy = _ueberlappung(y0, y1, qy);
        if (wy == 0) continue;
        for (var qx = x0.floor(); qx < x1.ceil(); qx++) {
          final w = _ueberlappung(x0, x1, qx) * wy;
          if (w == 0) continue;
          final i = (qy * quelle.breite + qx) * 4;
          final a = quelle.px[i + 3] / 255;
          summeA += a * w;
          summeR += (quelle.px[i] / 255) * a * w;
          summeG += (quelle.px[i + 1] / 255) * a * w;
          summeB += (quelle.px[i + 2] / 255) * a * w;
        }
      }
      if (summeA <= 0) continue;
      final ziel = (y * groesse + x) * 4;
      px[ziel] = _kanal(summeR / summeA);
      px[ziel + 1] = _kanal(summeG / summeA);
      px[ziel + 2] = _kanal(summeB / summeA);
      px[ziel + 3] = _kanal(summeA / (sx * sy));
    }
  }
  return RgbaBild(groesse, groesse, px);
}

/// Länge der Überlappung des halboffenen Intervalls [von, bis) mit dem
/// Pixel [pixel] (Länge 1) – der Flächenanteil entlang einer Achse.
double _ueberlappung(double von, double bis, int pixel) {
  final unten = von > pixel ? von : pixel.toDouble();
  final oben = bis < pixel + 1 ? bis : pixel + 1.0;
  return oben > unten ? oben - unten : 0;
}

/// Anteil 0..1 als 8-Bit-Kanal (gerundet, auf 0..255 begrenzt).
int _kanal(double anteil) {
  final wert = (anteil * 255).round();
  return wert < 0 ? 0 : (wert > 255 ? 255 : wert);
}

/// Liest den Vordergrund [quellePng], rechnet ihn auf [groesse] px herunter
/// und liefert das Ergebnis als PNG – ein Lauf des Skripts in einer Funktion
/// (für Tests, ohne Dateien zu schreiben).
Uint8List vordergrundPng(Uint8List quellePng, int groesse) =>
    schreibePng(rechneHerunter(lesePng(quellePng), groesse));

// ─── Ausgabe ────────────────────────────────────────────────────────────────

void main() {
  final quelle = lesePng(File(quellePfad).readAsBytesSync());
  if (quelle.breite != quellePx || quelle.hoehe != quellePx) {
    throw StateError(
      '$quellePfad ist ${quelle.breite}×${quelle.hoehe} px, erwartet sind '
      '$quellePx×$quellePx px.',
    );
  }
  stdout.writeln(
    'Quelle: $quellePfad (${quelle.breite}×${quelle.hoehe} px, freigegeben)',
  );
  for (final ziel in ziele) {
    final pfad = 'android/app/src/main/res/mipmap-${ziel.dichte}/$dateiName';
    final png = schreibePng(rechneHerunter(quelle, ziel.px));
    File(pfad).writeAsBytesSync(png);
    stdout.writeln(
      'ok  $pfad (${ziel.px}×${ziel.px} px, ${png.length} Bytes)',
    );
  }
}
