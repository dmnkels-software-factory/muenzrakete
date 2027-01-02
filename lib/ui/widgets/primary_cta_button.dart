import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'symbol_bild.dart';

/// Haupt-Button („Candy-Button“): weiße Pille mit Korallrot-Schrift und
/// dunklerem Bodenstreifen statt schwerem Schatten, Standardhöhe 56 dp
/// ([AppTouch.comfort]), mindestens aber das harte Minimum [AppTouch.min].
///
/// Breite: standardmäßig so breit wie der Inhalt plus großzügiges Padding;
/// mit [vollerBreite] füllt der Button die verfügbare Breite.
class PrimaryCtaButton extends StatefulWidget {
  const PrimaryCtaButton({
    super.key,
    required this.label,
    this.symbol,
    this.symbolFarbe,
    this.onTap,
    this.vollerBreite = false,
    this.hoehe = AppTouch.comfort,
  });

  /// Beschriftung (nie die einzige Information – das Symbol bleibt daneben).
  final String label;

  /// Piktogramm neben dem Text (eigenes Symbol, farbig fertig).
  final Symbol? symbol;

  /// Färbt [symbol] in dieser Farbe (multiplikativ): Für Symbole, die weiß
  /// gezeichnet sind (der Kreispfeil „Nochmal“, gedacht für die lila Fläche
  /// der Belohnung), ist die weiße Pille ein unsichtbarer Grund – mit
  /// [AppColors.aktionText] entsteht das Koralle-Symbol mit mindestens 3:1
  /// Kontrast (Entwurf, Gestaltung; Sichtprüfung zu PR #48). Aus Weiß wird
  /// genau die Farbe, die Zeichnung bleibt erhalten. `null` (Standard) → das
  /// Symbol bleibt, wie es ist.
  final Color? symbolFarbe;

  /// Aktion beim Antippen.
  final VoidCallback? onTap;

  /// `true` → füllt die verfügbare Breite (z. B. „Einzahlen“/„Abholen“).
  final bool vollerBreite;

  /// Höhe in dp (Standard 56).
  final double hoehe;

  @override
  State<PrimaryCtaButton> createState() => _PrimaryCtaButtonState();
}

class _PrimaryCtaButtonState extends State<PrimaryCtaButton> {
  bool _gedrueckt = false;

  @override
  Widget build(BuildContext context) {
    final symbol = widget.symbol;
    final symbolFarbe = widget.symbolFarbe;
    final inhalt = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (symbol != null) ...[
          if (symbolFarbe != null)
            ColorFiltered(
              key: const Key('cta_symbol_farbe'),
              colorFilter: ColorFilter.mode(symbolFarbe, BlendMode.modulate),
              child: SymbolBild(symbol, groesse: 28),
            )
          else
            SymbolBild(symbol, groesse: 28),
          const SizedBox(width: AppSpacing.s8),
        ],
        Flexible(
          child: Text(
            widget.label,
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
            style: AppText.fliessFett.copyWith(color: AppColors.aktionText),
          ),
        ),
      ],
    );

    final button = Listener(
      onPointerDown: (_) => setState(() => _gedrueckt = true),
      onPointerUp: (_) => setState(() => _gedrueckt = false),
      onPointerCancel: (_) => setState(() => _gedrueckt = false),
      child: AnimatedScale(
        scale: _gedrueckt ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: AppMotion.kurve,
        child: DecoratedBox(
          // Dunkler Bodenstreifen (2 dp) statt schwerem Schatten.
          decoration: const BoxDecoration(
            color: AppColors.aktionBoden,
            borderRadius: BorderRadius.all(Radius.circular(AppRadius.button)),
          ),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Material(
              color: AppColors.aktion,
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadius.button),
              ),
              child: InkWell(
                onTap: widget.onTap,
                borderRadius: const BorderRadius.all(
                  Radius.circular(AppRadius.button),
                ),
                child: SizedBox(
                  height: widget.hoehe - 4,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s24,
                      ),
                      child: inhalt,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (!widget.vollerBreite) return button;
    return SizedBox(width: double.infinity, child: button);
  }
}
