import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Deckende Dialog-Karte der modalen Feiern (UI-Überholung 2, Teil 2 – AP4,
/// Akzeptanzkriterium 7): Level-Feier und Belohnung.
///
/// Die Karte hat zwei Schichten: eine voll deckende Unterlage in
/// [AppColors.hintergrund] und darüber den bisherigen Glas-Verlauf (oben
/// links 55 % [AppColors.weltraumLicht], nach unten rechts in den
/// Hintergrund). Vorher trug eine einzige `BoxDecoration` Farbe *und*
/// Verlauf – Flutter malt dann nur den Verlauf, dessen Lila mit 55 %
/// Deckkraft beginnt: Der Screen darunter (Kachel-Ecken, Münze, „Schublade“)
/// schimmerte durch die Karte (Issue-Punkt 4). Jetzt ist die Unterlage ein
/// eigener, opaker Layer unter dem Verlauf: Nichts hinter der Karte ist
/// durch sie erkennbar.
///
/// Bewusst kein `BackdropFilter`: Unschärfe kostet auf dem Fire HD 10
/// spürbar Frame-Zeit und ist über farbigen Kacheln schwer sauber zu treffen
/// (Spezifikation, Annahme „Dialog-Abdunklung“). Der Abdunkler
/// (`AppColors.scrim`) bleibt Aufgabe des Overlays, nicht der Karte.
///
/// Ecken, Rand und Schatten sind unverändert (Karten-Ecken, Glas-Rand,
/// Dialog-Schatten E2). Die Unterlage trägt den Schatten; der Rand liegt
/// auf dem Verlauf, damit er sichtbar bleibt. Alle Werte aus `theme.dart`.
class DialogKarte extends StatelessWidget {
  const DialogKarte({super.key, required this.child});

  /// Inhalt der Karte (Padding, Texte, Knöpfe).
  final Widget child;

  /// Ecken der Karte ([AppRadius.karte]).
  static const BorderRadius ecken = BorderRadius.all(
    Radius.circular(AppRadius.karte),
  );

  /// Glas-Verlauf über der Unterlage: der bisherige Verlauf der Feier-Karten.
  static final LinearGradient glasVerlauf = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      AppColors.weltraumLicht.withValues(alpha: 0.55),
      AppColors.hintergrund,
    ],
  );

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      // Schicht 1: deckende Unterlage (Alpha 255) mit dem Dialog-Schatten.
      decoration: BoxDecoration(
        color: AppColors.hintergrund,
        borderRadius: ecken,
        boxShadow: AppShadows.dialog,
      ),
      child: DecoratedBox(
        // Schicht 2: Glas-Verlauf mit dem hellen Rand.
        decoration: BoxDecoration(
          gradient: glasVerlauf,
          borderRadius: ecken,
          border: Border.all(color: AppColors.glassRand),
        ),
        child: child,
      ),
    );
  }
}
