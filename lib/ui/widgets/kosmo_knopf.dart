import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Runder Kosmo-Knopf (Issue „Sechs neue Welten …“, AP3; Entwurf Abschnitt 4:
/// „Rechts oben ein Kosmo-Knopf (48 dp) öffnet den Charakterbogen mit dem
/// Alter“).
///
/// Der Knopf zeigt Kosmos Gesicht (`assets/images/kosmo.png`, nichts im Code
/// gezeichnet) auf einer Glas-Fläche wie das Charakter-Mini der Spielwelt.
/// Er ist mindestens [AppTouch.min] groß (Standard 48 dp) und gibt beim Tipp
/// dieselbe kurze Skalier-Rückmeldung wie [BackCircleButton] (Scale 0,96 für
/// 100 ms, Entwurf Abschnitt 4: „Jedes Antippen gibt sofort Feedback“).
class KosmoKnopf extends StatefulWidget {
  const KosmoKnopf({
    super.key,
    required this.onTap,
    this.semantischesLabel = 'Kosmo',
    this.groesse = AppTouch.min,
  });

  /// Aktion beim Antippen (Charakterbogen öffnen).
  final VoidCallback? onTap;

  /// Label für Screenreader – Bedienung ohne Blickkontakt.
  final String semantischesLabel;

  /// Durchmesser in dp (Standard 48).
  final double groesse;

  /// Anteil der Kosmo-Figur am Durchmesser (Luft zum Kreisrand).
  static const double figurAnteil = 0.78;

  @override
  State<KosmoKnopf> createState() => _KosmoKnopfState();
}

class _KosmoKnopfState extends State<KosmoKnopf> {
  bool _gedrueckt = false;

  @override
  Widget build(BuildContext context) {
    final figur = RepaintBoundary(
      child: Image.asset(
        'assets/images/kosmo.png',
        width: widget.groesse * KosmoKnopf.figurAnteil,
        height: widget.groesse * KosmoKnopf.figurAnteil,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
      ),
    );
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
            decoration: const BoxDecoration(
              color: AppColors.karte,
              shape: BoxShape.circle,
              boxShadow: AppShadows.karte,
            ),
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: widget.onTap,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: widget.groesse,
                  height: widget.groesse,
                  child: Center(child: figur),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
