import 'package:material_ui/material_ui.dart';

import '../../core/state/character.dart';
import '../../core/state/outfit.dart';
import '../theme.dart';
import 'character_view.dart';

/// Die eigene Figur oben rechts in der Spielwelt – reine Anzeige (Issue
/// „Garderobe oben rechts: nur ein Knopf führt in die Garderobe“, Variante A).
///
/// Die Figur steht weiter als 48 dp großer Kreis ([groesse]) mit der kleinen
/// [CharacterView] an derselben Stelle neben dem Kleidungs-Knopf
/// (`charakter_ankleiden_button`), der allein die Garderobe öffnet. Ein Tipp
/// auf die Figur löst nichts aus: kein `GestureDetector`/`InkWell`, kein
/// Ripple, keine Skalier-Rückmeldung. Für Screenreader ist sie ein Bild mit
/// der Beschriftung „Deine Figur“ – ohne Knopf-Rolle und ohne Tipp-Aktion.
class CharakterAnzeige extends StatelessWidget {
  const CharakterAnzeige({
    super.key,
    required this.character,
    this.outfits = const {},
  });

  final Character character;

  /// Angezogene Outfit-Teile (AP8, AK30): Die Figur trägt, was der Spielstand
  /// angezogen hat.
  final Set<OutfitTeil> outfits;

  /// Durchmesser des Kreises (dp) – so groß wie bisher das Charakter-Mini,
  /// Position und Maße bleiben damit unverändert.
  static const double groesse = AppTouch.min;

  /// Kantenlänge der Figur im Kreis (dp); die [CharacterView] passt sich mit
  /// einer `FittedBox` hinein.
  static const double figurGroesse = 40;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Deine Figur',
      image: true,
      // Die Figur und ihre Bildebenen bringen eigene Beschriftungen mit
      // („Dein Charakter mit Hut“); für die Anzeige zählt nur der Knoten
      // „Deine Figur“ – ohne Aktion, ohne Knopf-Flag.
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.karte,
            shape: BoxShape.circle,
            boxShadow: AppShadows.karte,
          ),
          child: SizedBox(
            width: groesse,
            height: groesse,
            child: Center(
              child: SizedBox(
                width: figurGroesse,
                height: figurGroesse,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: CharacterView(
                    key: const Key('charakter_figur'),
                    character: character,
                    outfits: outfits,
                    size: figurGroesse,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
