import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'anzeige_bild.dart';

/// Hintergrund aller Screens: tiefer Weltraum mit violettem Lichtschein oben
/// links, rosa Glut unten rechts und wenigen Sternen.
///
/// Die Grafik ist ein Asset (`assets/images/weltraum.jpg`, Quelle
/// `docs/design/quellen/weltraum.svg`) und füllt den Screen mit
/// `BoxFit.cover`. Sie hängt als Dekorationsbild am Vorfahren des Inhalts –
/// kein eigenes Bild-Element neben den Bedienelementen.
///
/// Dekodiert wird das Bild (2400×2400 px) in Bildschirmgröße statt in voller
/// Größe – bei 1920 × 1200 px Bildschirmauflösung rund 14,7 MB statt
/// 21,97 MB Grafikspeicher, für jedes Screen-Verhältnis 1 : 1 scharf (Issue
/// „Spielstand sicher speichern, …“, AP9; siehe `anzeige_bild.dart`).
class WeltraumHintergrund extends StatelessWidget {
  const WeltraumHintergrund({super.key, this.child});

  final Widget? child;

  /// Pfad der Hintergrundgrafik (auch für das Vorladen in Tests).
  static const String asset = 'assets/images/weltraum.jpg';

  /// Größe der Grafikdatei in Pixeln (quadratisch): die Obergrenze der
  /// Dekodierung.
  static const Bildgroesse bildGroesse = (breite: 2400, hoehe: 2400);

  @override
  Widget build(BuildContext context) {
    // `BoxFit.cover` füllt den Screen mit der längeren Seite des
    // quadratischen Bilds: Die Grafik steht auf dem Bildschirm als
    // Quadrat über der längeren Screen-Seite – in dieser Kante dekodiert.
    final screen = MediaQuery.sizeOf(context);
    final kante = math.max(screen.width, screen.height);
    return DecoratedBox(
      decoration: BoxDecoration(
        image: DecorationImage(
          image: anzeigeBildQuelle(
            context,
            asset,
            breite: kante,
            hoehe: kante,
            original: bildGroesse,
          ),
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
        ),
      ),
      child: SizedBox.expand(child: child),
    );
  }
}
