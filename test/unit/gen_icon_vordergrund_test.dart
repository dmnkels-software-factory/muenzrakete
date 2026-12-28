import 'dart:io' show File, zlib;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import '../../tools/gen_icon_vordergrund.dart';

/// Werkzeug `tools/gen_icon_vordergrund.dart` (Issue „Neue Bilder übernehmen“,
/// AP1 – App-Symbol mit Weltraum-Hintergrund übernehmen): Der Owner hat nur
/// den xxxhdpi-Vordergrund freigegeben; auf seine Entscheidung B im Issue
/// rechnet das Werkzeug die vier Vordergründe für mdpi–xxhdpi (K1) daraus
/// herunter. Geprüft werden das flächengemittelte Herunterrechnen, das PNG-
/// Lesen und Schreiben und dass die Dateien im Branch genau das Ergebnis des
/// Werkzeugs aus der freigegebenen Quelle sind.
void main() {
  group('Flächengemitteltes Herunterrechnen (K1: Vordergründe je Dichte)', () {
    test('Gleich große Blöcke werden gemittelt: 4×4 px → 2×2 px', () {
      // Rot wächst mit x, Grün mit y, Blau und Alpha sind konstant.
      final quelle = _bild(4, 4, (x, y) => (x * 60, y * 60, 100, 255));

      final ziel = rechneHerunter(quelle, 2);

      expect((ziel.breite, ziel.hoehe), (2, 2), reason: 'Zielgröße 2×2 px.');
      expect(
        _pixel(ziel, 0, 0),
        (30, 30, 100, 255),
        reason: 'Block oben links: (0 + 60)/2.',
      );
      expect(
        _pixel(ziel, 1, 0),
        (150, 30, 100, 255),
        reason: 'Block oben rechts: (120 + 180)/2.',
      );
      expect(_pixel(ziel, 0, 1), (30, 150, 100, 255), reason: 'Block unten links.');
      expect(
        _pixel(ziel, 1, 1),
        (150, 150, 100, 255),
        reason: 'Block unten rechts.',
      );
    });

    test('Farben werden mit ihrem Alpha gewichtet, nicht verdunkelt', () {
      // Ein rotes Pixel unter drei vollständig transparenten: Ohne Alpha-
      // Wichtung ergäbe das ein dunkles Rot (64, 0, 0); richtig ist die Farbe
      // selbst mit einem Viertel der Deckung.
      final eineEcke = _bild(
        2,
        2,
        (x, y) => (x, y) == (0, 0) ? _rot : _durchsichtig,
      );
      expect(
        _pixel(rechneHerunter(eineEcke, 1), 0, 0),
        (255, 0, 0, 64),
        reason: 'Volles Rot, Alpha 255/4 = 64 – kein dunkler Saum.',
      );

      // Halb transparentes Grün entsprechend: Farbe bleibt, Deckung geviertelt.
      final halb = _bild(
        2,
        2,
        (x, y) => (x, y) == (0, 0) ? (0, 255, 0, 128) : _durchsichtig,
      );
      expect(
        _pixel(rechneHerunter(halb, 1), 0, 0),
        (0, 255, 0, 32),
        reason: 'Grün bleibt Grün, Alpha 128/4 = 32.',
      );

      // Rot und Blau zu gleichen Teilen ergeben Violett, nicht ein Dunkleres.
      final rotBlau = _bild(2, 2, (x, y) => switch ((x, y)) {
        (0, 0) => _rot,
        (1, 1) => _blau,
        _ => _durchsichtig,
      });
      expect(
        _pixel(rechneHerunter(rotBlau, 1), 0, 0),
        (128, 0, 128, 128),
        reason: 'Halbe Deckung je Farbe: Violett mit Alpha 128.',
      );
    });

    test('Nicht-ganzzahlige Maße wichten exakt nach Teilfläche: 3×3 px → 2×2 px', () {
      // Jeder Zielpixel deckt 1,5 × 1,5 Quellpixel; Rot wächst mit x
      // (0, 10, 20), Grün mit y.
      final quelle = _bild(3, 3, (x, y) => (x * 10, y * 10, 0, 255));

      final ziel = rechneHerunter(quelle, 2);

      // Ziel (0,0) deckt (0,0) zu 1, (1,0) und (0,1) zu 0,5, (1,1) zu 0,25.
      expect(
        _pixel(ziel, 0, 0),
        (3, 3, 0, 255),
        reason: 'Flächenmittel 7,5/2,25 = 3,3.',
      );
      // Ziel (1,0) deckt in x (1) zu 0,5 und (2) zu 1, in y (0) zu 1 und (1) zu 0,5.
      expect(_pixel(ziel, 1, 0), (17, 3, 0, 255), reason: 'Rot 37,5/2,25 = 16,7.');
      expect(_pixel(ziel, 0, 1), (3, 17, 0, 255), reason: 'Spiegelbild davon.');
      expect(_pixel(ziel, 1, 1), (17, 17, 0, 255), reason: 'Unten rechts.');
    });

    test('Ein Zielbereich ohne jede Deckung bleibt vollständig transparent', () {
      final quelle = _bild(4, 2, (x, y) => x < 2 ? _rot : _durchsichtig);

      final ziel = rechneHerunter(quelle, 2);

      expect(_pixel(ziel, 0, 0), (255, 0, 0, 255), reason: 'Linke Hälfte rot.');
      expect(
        _pixel(ziel, 1, 0),
        (0, 0, 0, 0),
        reason: 'Rechte Hälfte ohne Deckung: (0, 0, 0, 0), keine Nullteilung.',
      );
    });

    test('Hochrechnen und leere Größen werden abgelehnt, gleiche Größe nicht', () {
      final quelle = _bild(2, 2, (x, y) => _rot);
      expect(
        () => rechneHerunter(quelle, 3),
        throwsArgumentError,
        reason: '3 px > 2 px: kein Hochrechnen.',
      );
      expect(
        () => rechneHerunter(quelle, 0),
        throwsArgumentError,
        reason: '0 px ist keine Größe.',
      );
      expect(
        () => rechneHerunter(quelle, 2),
        returnsNormally,
        reason: 'Gleiche Größe (Faktor 1) ist erlaubt.',
      );
    });
  });

  group('PNG lesen und schreiben', () {
    test('Schreiben und Lesen ist verlustfrei: 8 Bit RGBA, Filter je Zeile', () {
      final bild = _bild(
        3,
        2,
        (x, y) => (
          x * 100 + y,
          255 - x * 50,
          y * 200,
          x == 1 && y == 1 ? 0 : 128 + x * 40,
        ),
      );

      final png = schreibePng(bild);

      expect(
        png.sublist(0, 8),
        [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
        reason: 'PNG-Signatur.',
      );
      expect((png[24], png[25]), (8, 6), reason: 'IHDR: 8 Bit, Farbtyp RGBA.');

      final gelesen = lesePng(png);
      expect((gelesen.breite, gelesen.hoehe), (3, 2), reason: 'Maße bleiben.');
      expect(gelesen.px, bild.px, reason: 'Jeder Kanal unverändert.');
    });

    test('Ein PNG mit Farbtyp RGB wird mit Alpha 255 gelesen', () {
      // 2×1 px RGB (3 Bytes je Pixel), Filter 0 – von Hand aufgebaut.
      final ihdr = ByteData(13)
        ..setUint32(0, 2)
        ..setUint32(4, 1)
        ..setUint8(8, 8)
        ..setUint8(9, 2)
        ..setUint8(10, 0)
        ..setUint8(11, 0)
        ..setUint8(12, 0);
      final png = _pngAusBloecken([
        pngBlock('IHDR', ihdr.buffer.asUint8List()),
        pngBlock('IDAT', zlib.encode([0, 10, 20, 30, 200, 100, 50])),
        pngBlock('IEND', const []),
      ]);

      final gelesen = lesePng(png);

      expect((gelesen.breite, gelesen.hoehe), (2, 1), reason: 'Maße aus dem IHDR.');
      expect(_pixel(gelesen, 0, 0), (10, 20, 30, 255), reason: 'Erstes Pixel, Alpha ergänzt.');
      expect(_pixel(gelesen, 1, 0), (200, 100, 50, 255), reason: 'Zweites Pixel.');
    });

    test('Andere PNG-Varianten und beschädigte Dateien werden mit Grund abgelehnt', () {
      final gueltig = schreibePng(_bild(1, 1, (x, y) => _rot));

      // Kein PNG.
      expect(
        () => lesePng(Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8, 9])),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('Signatur'),
          ),
        ),
        reason: 'Ohne PNG-Signatur gibt es nichts zu lesen.',
      );

      // Bit-Tiefe 16 im IHDR (CRC neu gerechnet, damit nur die Tiefe stört).
      final ihdr16 = Uint8List.fromList(gueltig.sublist(16, 29))..[8] = 16;
      final png16 = _pngAusBloecken([
        pngBlock('IHDR', ihdr16),
        pngBlock('IDAT', _idat(gueltig)),
        pngBlock('IEND', const []),
      ]);
      expect(
        () => lesePng(png16),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('Bit-Tiefe'),
          ),
        ),
        reason: '16 Bit wird nicht gelesen.',
      );

      // Kippt ein Byte im IDAT, meldet der CRC-Check den Block.
      final kaputt = Uint8List.fromList(gueltig);
      kaputt[45] ^= 0xFF;
      expect(
        () => lesePng(kaputt),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('CRC'),
          ),
        ),
        reason: 'Beschädigter Block wird erkannt.',
      );
    });
  });

  test(
    'Die vier Vordergründe im Branch sind genau das Herunterrechnen des freigegebenen xxxhdpi-Vordergrunds (K1, Entscheidung B)',
    () {
      final quelle = lesePng(File(quellePfad).readAsBytesSync());
      expect(
        (quelle.breite, quelle.hoehe),
        (quellePx, quellePx),
        reason: 'Die freigegebene Quelle ist $quellePx×$quellePx px.',
      );
      expect(
        ziele.map((z) => z.px),
        [324, 216, 162, 108],
        reason: 'Android-Größen der Vordergründe xxhdpi–mdpi.',
      );

      for (final ziel in ziele) {
        final pfad =
            'android/app/src/main/res/mipmap-${ziel.dichte}/$dateiName';
        final datei = File(pfad);
        expect(datei.existsSync(), isTrue, reason: '$pfad liegt im Branch (K1).');

        final imBranch = lesePng(datei.readAsBytesSync());
        final gerechnet = rechneHerunter(quelle, ziel.px);
        expect(
          (imBranch.breite, imBranch.hoehe),
          (ziel.px, ziel.px),
          reason: '$pfad hat die Android-Größe der Dichte ${ziel.dichte}.',
        );
        expect(
          imBranch.px,
          gerechnet.px,
          reason:
              '$pfad ist pixelidentisch mit dem, was das Werkzeug aus '
              '$quellePfad rechnet – die Datei stammt aus der freigegebenen '
              'Quelle und niemand hat sie nachträglich verändert.',
        );
      }
    },
  );
}

const _rot = (255, 0, 0, 255);
const _blau = (0, 0, 255, 255);
const _durchsichtig = (0, 0, 0, 0);

/// Bild mit [breite]×[hoehe] px; [pixel] liefert das Pixel (x, y) als
/// (R, G, B, A).
RgbaBild _bild(
  int breite,
  int hoehe,
  (int, int, int, int) Function(int x, int y) pixel,
) {
  final px = Uint8List(breite * hoehe * 4);
  for (var y = 0; y < hoehe; y++) {
    for (var x = 0; x < breite; x++) {
      final (r, g, b, a) = pixel(x, y);
      final i = (y * breite + x) * 4;
      px.setRange(i, i + 4, [r, g, b, a]);
    }
  }
  return RgbaBild(breite, hoehe, px);
}

/// Pixel (x, y) als (R, G, B, A).
(int, int, int, int) _pixel(RgbaBild bild, int x, int y) {
  final i = (y * bild.breite + x) * 4;
  return (bild.px[i], bild.px[i + 1], bild.px[i + 2], bild.px[i + 3]);
}

/// PNG-Datei aus der Signatur und ihren [bloecken].
Uint8List _pngAusBloecken(List<Uint8List> bloecke) => Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  ...bloecke.expand((b) => b),
]);

/// Komprimierter Bildinhalt des IDAT-Blocks einer vom Werkzeug geschriebenen
/// Datei – zum Wiedereinpacken in eine andere Datei.
Uint8List _idat(Uint8List png) {
  final laenge = ByteData.sublistView(png).getUint32(33);
  return Uint8List.sublistView(png, 41, 41 + laenge);
}
