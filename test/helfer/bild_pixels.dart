import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart'
    show DecoratedBox, Image, precacheImage;
import 'package:flutter_test/flutter_test.dart';

/// Pixel-Probe für Widget-Tests (UI-Überholung 2, Teil 2 – AP4): nimmt den
/// Bildausschnitt um ein Widget auf (wie der Golden-Vergleich) und liest
/// einzelne Pixel – damit lässt sich prüfen, ob eine Fläche wirklich deckt
/// (kein Pixel in der Karte hängt davon ab, was dahinter liegt).
///
/// Aufgenommen wird über `Layer.toImage` des nächsten Repaint-Boundary-
/// Vorfahren – dieselbe Technik wie `matchesGoldenFile`. Das braucht den
/// echten Event-Loop (`tester.runAsync`); aufgelöste PNG-Grafiken müssen
/// vorher geladen sein (z. B. `precacheImage` in `runAsync`), sonst sind sie
/// im Bild leer.

/// Ein aufgenommenes Bild: RGBA-Bytes, Breite in Pixeln und der globale
/// Ursprung (Bildpixel = globale Position − Ursprung, DPR 1).
class Bild {
  const Bild(this.pixel, this.breite, this.ursprung);

  final Uint8List pixel;
  final int breite;
  final Offset ursprung;

  /// RGBA-Wert an der globalen Position [p] ([-1, -1, -1, -1] außerhalb).
  /// Als Datensatz mit Wertgleichheit, damit zwei Aufnahmen vergleichbar sind.
  ({int r, int g, int b, int a}) an(Offset p) {
    const ausserhalb = (r: -1, g: -1, b: -1, a: -1);
    final lokal = p - ursprung;
    final x = lokal.dx.floor();
    final y = lokal.dy.floor();
    if (x < 0 || y < 0 || x >= breite) return ausserhalb;
    final index = (y * breite + x) * 4;
    if (index + 3 >= pixel.length) return ausserhalb;
    return (
      r: pixel[index],
      g: pixel[index + 1],
      b: pixel[index + 2],
      a: pixel[index + 3],
    );
  }
}

/// Bild des Repaint-Bereichs, der [finder] umschließt.
Future<Bild> bilddaten(WidgetTester tester, Finder finder) async {
  var grenze = tester.renderObject(finder);
  while (!grenze.isRepaintBoundary) {
    grenze = grenze.parent!;
  }
  final box = grenze as RenderBox;
  final layer = box.debugLayer! as OffsetLayer;
  final bild = await tester.runAsync(() async {
    final image = await layer.toImage(box.paintBounds);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final breite = image.width;
    image.dispose();
    return (bytes!.buffer.asUint8List(), breite);
  });
  return Bild(bild!.$1, bild.$2, box.localToGlobal(Offset.zero));
}

/// Gitterpunkte innerhalb von [rect], um [rand] dp eingezogen, alle
/// [schritt] dp.
Iterable<Offset> raster(
  Rect rect, {
  required double rand,
  required double schritt,
}) sync* {
  for (var x = rect.left + rand; x <= rect.right - rand; x += schritt) {
    for (var y = rect.top + rand; y <= rect.bottom - rand; y += schritt) {
      yield Offset(x, y);
    }
  }
}

/// Löst jede aktuell gebaute `Image` im echten Event-Loop auf, damit PNGs in
/// einer Aufnahme sichtbar sind (wie `pumpeFuerGolden`); danach einen Frame
/// pumpen.
Future<void> bilderAufloesen(WidgetTester tester) async {
  final bilder = find.byType(Image).evaluate().toList();
  // Dekorationsbilder (`BoxDecoration.image`): Weltraum-Hintergrund, Podest,
  // Konfetti – sie sind Assets wie die `Image`-Grafiken.
  final deko = find
      .byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).image != null,
      )
      .evaluate()
      .toList();
  if (bilder.isNotEmpty || deko.isNotEmpty) {
    await tester.runAsync(() async {
      for (final element in bilder) {
        await precacheImage((element.widget as Image).image, element);
      }
      for (final element in deko) {
        final box = element.widget as DecoratedBox;
        final bild = (box.decoration as BoxDecoration).image!;
        await precacheImage(bild.image, element);
      }
    });
  }
  await tester.pump();
}
