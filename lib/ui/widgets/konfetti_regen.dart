import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Ein Konfetti-Teilchen mit fester Startposition, Fallbahn und Drehung
/// (ursprünglich im Belohnungs-Overlay, Issue „Spielstand sicher speichern,
/// …“: Konfetti als Assets, nichts im Code gezeichnet).
///
/// Die Teilchen sind fest bestimmt (seedierter Zufall), damit das Bild
/// deterministisch und Tests stabil bleiben. [KonfettiTeil.neu] streut die
/// fünf Konfetti-Grafiken; [KonfettiTeil.sterne] lässt Sterne regnen
/// (Feier zum Abschluss einer Welt, Issue „Sechs neue Welten …“, AP6) –
/// quadratisch, damit der Stern verzerrungsfrei bleibt.
class KonfettiTeil {
  /// Konstruiert das Teilchen Nummer [index] des Regens: Streifen aus den
  /// Konfetti-Grafiken `konfetti_0..4` (Primär, Gold, Blau, Violett, Rosa).
  factory KonfettiTeil.neu(int index) {
    final zufall = math.Random(7 + index);
    return KonfettiTeil(
      x: zufall.nextDouble(),
      startY: -0.35 - zufall.nextDouble() * 0.45,
      geschwindigkeit: 0.75 + zufall.nextDouble() * 0.45,
      seitenDrift: (zufall.nextDouble() - 0.5) * 0.18,
      drehung: zufall.nextDouble() * math.pi,
      drehGeschwindigkeit: (zufall.nextDouble() - 0.5) * 6,
      breite: 8 + zufall.nextDouble() * 8,
      hoehe: 5 + zufall.nextDouble() * 5,
      bild: 'assets/images/konfetti_${index % 5}.png',
    );
  }

  /// Ein Stern des Sternregens: dasselbe Streuen, aber quadratisch (12–20 dp)
  /// und mit dem Stern-Symbol als Bild.
  factory KonfettiTeil.sterne(int index) {
    final zufall = math.Random(11 + index);
    final kante = 12 + zufall.nextDouble() * 8;
    return KonfettiTeil(
      x: zufall.nextDouble(),
      startY: -0.35 - zufall.nextDouble() * 0.45,
      geschwindigkeit: 0.6 + zufall.nextDouble() * 0.4,
      seitenDrift: (zufall.nextDouble() - 0.5) * 0.18,
      drehung: zufall.nextDouble() * math.pi,
      drehGeschwindigkeit: (zufall.nextDouble() - 0.5) * 4,
      breite: kante,
      hoehe: kante,
      bild: 'assets/images/stern.png',
    );
  }

  const KonfettiTeil({
    required this.x,
    required this.startY,
    required this.geschwindigkeit,
    required this.seitenDrift,
    required this.drehung,
    required this.drehGeschwindigkeit,
    required this.breite,
    required this.hoehe,
    required this.bild,
  });

  final double x;
  final double startY;
  final double geschwindigkeit;
  final double seitenDrift;
  final double drehung;
  final double drehGeschwindigkeit;
  final double breite;
  final double hoehe;

  /// Asset des Teilchens (eine der fünf Konfetti-Farben oder ein Stern).
  final String bild;
}

/// Der einmalige Regen: Jedes Teilchen ist ein Asset
/// (`assets/images/konfetti_0..4.png` bzw. `stern.png`), das fällt, sich
/// dreht und am Ende verblasst. Die Teile hängen als Dekorationsbilder im
/// Baum (keine Bedienelemente, ignorieren Berührungen).
class KonfettiRegen extends StatelessWidget {
  const KonfettiRegen({super.key, required this.animation, required this.teile});

  final Animation<double> animation;
  final List<KonfettiTeil> teile;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, grenzen) => AnimatedBuilder(
          animation: animation,
          builder: (context, _) {
            final t = animation.value;
            final sichtbarkeit = (1.0 - t).clamp(0.0, 1.0);
            final groesse = grenzen.biggest;
            final bahn = groesse.height * 1.3;
            final kinder = <Widget>[];
            for (final teil in teile) {
              final y = (teil.startY + t * teil.geschwindigkeit) * bahn;
              if (y < -20 || y > groesse.height + 20) continue;
              final x = groesse.width * (teil.x + teil.seitenDrift * t);
              kinder.add(
                Positioned(
                  left: x - teil.breite / 2,
                  top: y - teil.hoehe / 2,
                  width: teil.breite,
                  height: teil.hoehe,
                  child: Transform.rotate(
                    angle: teil.drehung + teil.drehGeschwindigkeit * t,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        image: DecorationImage(
                          image: AssetImage(teil.bild),
                          fit: BoxFit.fill,
                          opacity: 0.9 * sichtbarkeit,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }
            return Stack(clipBehavior: Clip.hardEdge, children: kinder);
          },
        ),
      ),
    );
  }
}
