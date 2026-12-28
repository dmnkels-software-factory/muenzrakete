import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Kreisförmiger Fortschrittsring um einen Planeten (Issue „Sechs neue
/// Welten …“, AP4, R1; Entwurf Abschnitt 4 und 5).
///
/// Zeigt den Anteil geschaffter Orte (0/3 bis 3/3) als Fortschrittsring in
/// der Planetenfarbe [farbe] auf [leerFarbe], ohne dass das Kind lesen muss.
/// Änderungen animieren weich in 600 ms (bei „Animationen aus“ sofort; mit
/// [fuellenAnimieren] `false` steht der Ring von Anfang an beim Ziel); ein
/// [RepaintBoundary] isoliert die Zeichenfläche für flüssiges Scrollen auf
/// Fire HD 10 / Lenovo Tab M10 Plus.
class FortschrittsRing extends StatelessWidget {
  const FortschrittsRing({
    super.key,
    required this.geschafft,
    this.gesamt = 3,
    required this.farbe,
    this.leerFarbe = AppColors.ringLeer,
    this.groesse = 68,
    this.ringBreite = 8,
    this.fuellenAnimieren = true,
    required this.child,
  });

  /// Anzahl geschaffter Orte (wird auf 0 bis [gesamt] begrenzt).
  final int geschafft;

  /// Gesamtzahl der Orte der Welt (Standard: 3).
  final int gesamt;

  /// Farbe des gefüllten Rings (Planetenfarbe).
  final Color farbe;

  /// Farbe des noch offenen Rings.
  final Color leerFarbe;

  /// Äußerer Durchmesser des Rings in dp.
  final double groesse;

  /// Breite des Rings in dp (Entwurf Abschnitt 5: 8 dp).
  final double ringBreite;

  /// Inhalt in der Mitte des Rings (z. B. das Planeten-Bild).
  final Widget child;

  /// Füllung beim Erscheinen von 0 bis [geschafft] animieren (600 ms)?
  /// Bei `false` steht der Ring vom ersten Frame an beim Ziel – für
  /// Anzeigen, die einen bereits erreichten Stand zeigen (Feier zum
  /// Abschluss einer Welt: „vollständige Welt mit geschlossenem Ring“).
  final bool fuellenAnimieren;

  /// Begrenzte Zahl geschaffter Orte für Anzeige und Semantik.
  int get _begrenzt =>
      geschafft < 0 ? 0 : (geschafft > gesamt ? gesamt : geschafft);

  @override
  Widget build(BuildContext context) {
    final ziel = gesamt <= 0 ? 0.0 : _begrenzt / gesamt;
    final ohneAnimation = MediaQuery.disableAnimationsOf(context);
    return RepaintBoundary(
      child: Semantics(
        label: '$_begrenzt von $gesamt Orten geschafft',
        child: SizedBox(
          width: groesse,
          height: groesse,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: ziel),
            duration: ohneAnimation || !fuellenAnimieren
                ? Duration.zero
                : const Duration(milliseconds: 600),
            curve: AppMotion.kurve,
            builder: (context, anteil, mitte) => Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: anteil,
                    strokeWidth: ringBreite,
                    color: farbe,
                    backgroundColor: leerFarbe,
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(ringBreite + AppSpacing.s4),
                  child: mitte,
                ),
              ],
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
