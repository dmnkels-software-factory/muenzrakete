import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Großer Entscheidungs-Knopf mit Bild und Wort (ohne Lesen verständlich),
/// mindestens [AppTouch.ziehObjekt] hoch – die Hälfte der Spielfeldbreite
/// (Issue „Sechs neue Welten mit 18 Minispielen“; bislang als `_EntscheidKnopf`
/// in der Eisdiele, seit dem Sparschwein-Rennen der gemeinsame Baustein
/// aller Entscheidungen „diese oder jene“).
///
/// Der Knopf füllt die Breite, die sein Eltern ihm lässt – in einer Reihe
/// heißt das [Expanded] daneben (ein [PrimaryCtaButton] mit voller Breite
/// braucht dieselbe Grenze, siehe Nachbericht zu PR #33). Das [bild] steht
/// links vom [label]; beides bleibt vollständig sichtbar ([Flexible]).
class EntscheidKnopf extends StatelessWidget {
  const EntscheidKnopf({
    super.key,
    required this.label,
    required this.bild,
    required this.onTap,
  });

  /// Beschriftung (nie die einzige Information – das Bild bleibt daneben).
  final String label;

  /// Piktogramm neben dem Wort (Bild oder Symbol).
  final Widget bild;

  /// Aktion beim Antippen.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: AppColors.aktion,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.button)),
        child: InkWell(
          onTap: onTap,
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadius.button),
          ),
          child: SizedBox(
            height: AppTouch.ziehObjekt,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(child: bild),
                  const SizedBox(width: AppSpacing.s12),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.fliessFett.copyWith(
                        color: AppColors.aktionText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
