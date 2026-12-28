import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'symbol_bild.dart';

/// Runder Zurück-Button (56×56 dp), oben links auf allen Screens außer der
/// Spielwelt-Übersicht – dort mit anderem Symbol (Start/Übersicht).
///
/// Der Button erfüllt das harte Touch-Minimum [AppTouch.min] mit Spiel nach
/// oben ([AppTouch.comfort]) und gibt beim Tipp eine kurze Skalier-Rückmeldung
/// (Scale 0,96 für 100 ms, Entwurf Abschnitt 4).
class BackCircleButton extends StatefulWidget {
  const BackCircleButton({
    super.key,
    required this.symbol,
    required this.semantischesLabel,
    this.onTap,
    this.groesse = AppTouch.comfort,
  });

  /// Piktogramm (z. B. [Symbol.haus] oder [Symbol.pfeilLinks]).
  final Symbol symbol;

  /// Label für Screenreader – Bedienung ohne Blickkontakt.
  final String semantischesLabel;

  /// Aktion beim Antippen.
  final VoidCallback? onTap;

  /// Durchmesser in dp (Standard 56).
  final double groesse;

  @override
  State<BackCircleButton> createState() => _BackCircleButtonState();
}

class _BackCircleButtonState extends State<BackCircleButton> {
  bool _gedrueckt = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.semantischesLabel,
      child: Listener(
        // Rückmeldung beim Tipp: kurz kleiner ziehen (nur transform).
        onPointerDown: (_) => setState(() => _gedrueckt = true),
        onPointerUp: (_) => setState(() => _gedrueckt = false),
        onPointerCancel: (_) => setState(() => _gedrueckt = false),
        child: AnimatedScale(
          scale: _gedrueckt ? 0.96 : 1.0,
          duration: const Duration(milliseconds: 100),
          curve: AppMotion.kurve,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.karte,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.glassRand),
            ),
            child: SizedBox(
              width: widget.groesse,
              height: widget.groesse,
              child: IconButton(
                onPressed: widget.onTap,
                iconSize: widget.groesse * 0.5,
                color: Colors.white,
                padding: EdgeInsets.zero,
                icon: SymbolBild(widget.symbol, groesse: widget.groesse * 0.5),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
