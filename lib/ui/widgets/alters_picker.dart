import 'package:material_ui/material_ui.dart';

import '../../core/state/alter_stufe.dart';
import '../theme.dart';

/// Alterspicker (Issue „Sechs neue Welten …“, AP2, R6): fünf große
/// Zahlenknöpfe 6 7 8 9 10 in einer Reihe – nur Antippen, kein Textfeld,
/// keine Tastatur. Derselbe Picker dient der Charaktererstellung, der
/// einmaligen Abfrage bei alten Spielständen und dem späteren Ändern (AP3;
/// [gewaehlt] hebt das bisherige Alter hervor).
///
/// Jeder Knopf ist mindestens [knopfGroesse] dp hoch und breit (Entwurf:
/// ≥ 72 dp) – deutlich über [AppTouch.min]. Der gewählte Knopf ist gefüllt
/// (weiße Fläche wie der Haupt-Button), die übrigen Glas-Flächen mit Rand,
/// wie die Auswahl-Chips der Charaktererstellung.
///
/// Layout (Issue „Alters-Dialog im Querformat“, AP1): Die Reihe ist nur so
/// breit wie ihre Knöpfe ([MainAxisSize.min]) und sitzt mittig; die Lücke
/// zwischen den Knöpfen ist fest [knopfLuecke] – die Reihe dehnt sich nie
/// über die Kartenbreite, egal ob Tablet oder Phone im Querformat.
class AltersPicker extends StatelessWidget {
  const AltersPicker({
    super.key,
    required this.onGewaehlt,
    this.gewaehlt,
    this.schluesselPraefix = '',
  });

  /// Wird mit dem angetippten Alter aufgerufen.
  final ValueChanged<int> onGewaehlt;

  /// Das bisher gewählte Alter (hervorgehoben) oder `null`.
  final int? gewaehlt;

  /// Vorsatz der Testschlüssel `alters_knopf_<alter>` (Entwurf, AP1); der
  /// Charakterbogen stellt ihm `cb_` voran. Die bisherigen Schlüssel
  /// [schluessel] bleiben unverändert.
  final String schluesselPraefix;

  /// Kantenlänge der Zahlenknöpfe in dp.
  static const double knopfGroesse = 72;

  /// Lücke zwischen zwei Zahlenknöpfen in dp.
  static const double knopfLuecke = AppSpacing.s12;

  /// Testschlüssel des Knopfes für [alter] (`alter_button_<alter>`).
  static Key schluessel(int alter) => Key('alter_button_$alter');

  /// Testschlüssel der Knopf-Hülle für [alter] (`<praefix>alters_knopf_<alter>`).
  static Key huellenSchluessel(int alter, [String praefix = '']) =>
      Key('${praefix}alters_knopf_$alter');

  @override
  Widget build(BuildContext context) {
    return Row(
      key: const Key('alters_picker'),
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final alter in wahlbareAlter) ...[
          if (alter != wahlbareAlter.first)
            const SizedBox(width: knopfLuecke),
          // Die Hülle trägt nur den zusätzlichen Testschlüssel des Entwurfs
          // (gleiche Fläche wie der Knopf); Tipp-Logik und alter Schlüssel
          // bleiben am Knopf selbst.
          KeyedSubtree(
            key: huellenSchluessel(alter, schluesselPraefix),
            child: _AlterKnopf(
              key: schluessel(alter),
              alter: alter,
              gewaehlt: alter == gewaehlt,
              onTap: () => onGewaehlt(alter),
            ),
          ),
        ],
      ],
    );
  }
}

/// Ein Zahlenknopf des Pickers.
class _AlterKnopf extends StatelessWidget {
  const _AlterKnopf({
    super.key,
    required this.alter,
    required this.gewaehlt,
    required this.onTap,
  });

  final int alter;
  final bool gewaehlt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ecken = BorderRadius.circular(AppRadius.button);
    return Semantics(
      button: true,
      selected: gewaehlt,
      label: '$alter Jahre',
      child: Material(
        color: gewaehlt ? AppColors.aktion : AppColors.karte,
        borderRadius: ecken,
        child: InkWell(
          onTap: onTap,
          borderRadius: ecken,
          child: Container(
            width: AltersPicker.knopfGroesse,
            height: AltersPicker.knopfGroesse,
            decoration: BoxDecoration(
              borderRadius: ecken,
              border: gewaehlt ? null : Border.all(color: AppColors.glassRand),
            ),
            child: Center(
              child: Text(
                '$alter',
                style: AppText.titel.copyWith(
                  color: gewaehlt ? AppColors.aktionText : AppColors.text,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
