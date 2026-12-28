import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Kurzes, sanftes Wackeln nach einem Fehlversuch (Entwurf Abschnitt 4: kein
/// Rot-Blitzen, kein Abzug – nur eine freundliche Bewegung).
///
/// [nr] > 0 startet die Animation neu; jedes neue [nr] steht für einen neuen
/// Fehlversuch. Die Animation ist **endlich**, damit `pumpAndSettle` in Tests
/// endet. Wird in den Minispielen gemeinsam genutzt (AP5, AP6).
class Wackler extends StatelessWidget {
  const Wackler({super.key, required this.nr, required this.child});

  /// Nummer des letzten Fehlversuchs (0 = kein Wackeln).
  final int nr;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (nr <= 0) return child;
    return TweenAnimationBuilder<double>(
      key: ValueKey<int>(nr),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 450),
      builder: (context, t, kind) {
        final ausschlag = math.sin(t * math.pi * 3) * 8 * (1 - t);
        return Transform.translate(
          offset: Offset(ausschlag, 0),
          child: kind,
        );
      },
      child: child,
    );
  }
}
