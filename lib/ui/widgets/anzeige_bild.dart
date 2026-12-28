/// Große Grafiken in Anzeigegröße dekodieren (Issue „Spielstand sicher
/// speichern, Fehlerberichte schlanker, Tests schneller“, AP9 – AK18).
///
/// Voll dekodiert belegt jede Charakter-Ebene (600×840 px, bis zu neun
/// übereinander) rund 1,9 MB Grafikspeicher und der Weltraum-Hintergrund
/// (`weltraum.jpg`, 2400×2400 px) rund 22 MB – auf jedem Screen, obwohl das
/// Tablet sie viel kleiner zeigt. [anzeigeBild] und [anzeigeBildQuelle] holen
/// dieselbe Grafik als [ResizeImage]: Dekodiert wird direkt in der Größe, in
/// der sie auf dem Bildschirm steht.
///
/// Zielgröße ist die Anzeige-Box in dp × Device-Pixel-Ratio des Geräts
/// ([anzeigeGroesse]), mindestens 1 px, nie größer als das Original
/// ([Bildgroesse] der Datei, das der Aufrufer angibt) und mit erhaltenem
/// Seitenverhältnis. Steht eine Figur einmal größer als ihre Datei, wird sie
/// in Originalgröße dekodiert und erst die Zeichnung skaliert hoch – genau
/// wie vorher.
///
/// Die Größe ist je Verwendungsort fest (Maß aus dem Layout bzw. der
/// Screen), sie wird nicht je Frame berechnet. Dieselbe Grafik in derselben
/// Größe teilt einen Eintrag im Bild-Cache, und eine Animation (Drehen,
/// Hüpfen) löst keine Neudekodierung aus.
///
/// Gegenüber dem Original wird nur verkleinert: Die Dekodierung schont den
/// Grafikspeicher, Layout, Größe und Optik der Stellen bleiben unverändert.
/// Kleinere Grafiken (Münzen, Symbole, Waren) zeigen weiter `Image.asset`
/// ohne Größenangabe.
///
/// Verwendet im Charakter (`character_view.dart`: Ebenen in der Größe des
/// Figuren-Rahmens) und im Weltraum-Hintergrund (`weltraum_hintergrund.dart`:
/// Hintergrund in Bildschirmgröße).
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Eine Bildgröße in Pixeln.
typedef Bildgroesse = ({int breite, int hoehe});

/// Bild-Quelle von [asset], dekodiert in der Anzeige-Box [breite]×[hoehe] dp
/// und höchstens in [original] (Größe der Datei) – für `Image.image` und
/// `DecorationImage.image`.
///
/// [context] liefert die Device-Pixel-Ratio des Geräts; sie ändert sich nur
/// mit dem Bildschirm, nicht mit einer Animation.
ImageProvider<Object> anzeigeBildQuelle(
  BuildContext context,
  String asset, {
  required double breite,
  required double hoehe,
  required Bildgroesse original,
}) {
  final ziel = anzeigeGroesse(
    breite,
    hoehe,
    MediaQuery.devicePixelRatioOf(context),
    original: original,
  );
  return ResizeImage(
    AssetImage(asset),
    width: ziel.breite,
    height: ziel.hoehe,
    // Seitenverhältnis des Originals erhalten und nie größer dekodieren als
    // das Original – die Größe [ziel] hält beides schon ein; die beiden
    // Angaben sichern es zusätzlich ab.
    policy: ResizeImagePolicy.fit,
    allowUpscaling: false,
  );
}

/// Zeigt [asset] mit der Passform [fit] – dekodiert in der Anzeige-Box
/// [breite]×[hoehe] dp, höchstens in [original]. Die Box selbst gibt der
/// Aufrufer vor (feste Maße); ohne feste Box setzt wie bei `Image.asset` die
/// dekodierte Größe die logische Größe.
///
/// Wie bisher bei den Charakter-Ebenen: `FilterQuality.medium` und
/// [Image.gaplessPlayback] (beim Wechsel einer Ebene bleibt das alte Bild
/// stehen, bis das neue da ist).
Widget anzeigeBild(
  BuildContext context,
  String asset, {
  required double breite,
  required double hoehe,
  required BoxFit fit,
  required Bildgroesse original,
}) {
  return Image(
    image: anzeigeBildQuelle(
      context,
      asset,
      breite: breite,
      hoehe: hoehe,
      original: original,
    ),
    fit: fit,
    filterQuality: FilterQuality.medium,
    gaplessPlayback: true,
  );
}

/// Dekodierte Zielgröße in Pixeln: Anzeige-Box in dp × [dpr], je Seite
/// aufgerundet und mindestens 1 px – und nie größer als [original]: Beide
/// Seiten werden mit demselben Faktor verkleinert, sodass das
/// Seitenverhältnis der Anzeige-Box erhalten bleibt.
Bildgroesse anzeigeGroesse(
  double breite,
  double hoehe,
  double dpr, {
  required Bildgroesse original,
}) {
  final pxBreite = _pixel(breite, dpr);
  final pxHoehe = _pixel(hoehe, dpr);
  final faktor = math.min(
    1.0,
    math.min(original.breite / pxBreite, original.hoehe / pxHoehe),
  );
  return (
    breite: math.max(1, (pxBreite * faktor).round()),
    hoehe: math.max(1, (pxHoehe * faktor).round()),
  );
}

int _pixel(double dp, double dpr) => math.max(1, (dp * dpr).ceil());
