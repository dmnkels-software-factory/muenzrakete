import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Kontostand-Chip: Münz-Piktogramm plus Betrag (Entwurf Abschnitt 4) – Geld
/// ist ohne Lesekenntnisse an der Münze erkennbar.
class CoinChip extends StatelessWidget {
  const CoinChip({
    super.key,
    required this.betrag,
    this.schluessel,
    this.groesse = 22,
  });

  /// Formatierter Betrag, z. B. `2,00 €`.
  final String betrag;

  /// Optionaler Key für den Betrags-Text (HUD-Konvention `hud_geld_text`).
  final Key? schluessel;

  /// Schriftgröße des Betrags.
  final double groesse;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/images/muenze_symbol.png',
          width: groesse + 8,
          height: groesse + 8,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
        ),
        const SizedBox(width: AppSpacing.s8),
        Text(
          key: schluessel,
          betrag,
          style: AppText.fliessFett.copyWith(fontSize: groesse),
        ),
      ],
    );
  }
}
