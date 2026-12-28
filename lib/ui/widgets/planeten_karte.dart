import 'package:material_ui/material_ui.dart';

import '../../core/welten/welt_katalog.dart';
import '../../core/welten/welt_id.dart';
import '../theme.dart';
import 'fortschritts_ring.dart';
import 'symbol_bild.dart';

/// Ein Planet in der Planeten-Leiste der Übersicht (Issue „Sechs neue
/// Welten …“, AP4, R1; Entwurf Abschnitt 4 und 6).
///
/// Zeigt den Planeten in seiner Farbe umgeben vom [FortschrittsRing] (0/3 bis
/// 3/3) ohne Text – vollständig ohne Lesen erkennbar. Das Touch-Ziel liegt
/// über [AppTouch.comfort] (68×68 dp) und ist über [RepaintBoundary] isoliert.
///
/// Gesperrt (AP5, R2, Annahme A5): Ist [gesperrt] gesetzt, ist der Planet
/// auf 55 % abgedunkelt und zeigt in der Mitte ein Schloss statt der Rakete –
/// ohne Lesen erkennbar geschlossen. Antippbar bleibt er: Kosmo sagt dann,
/// was noch fehlt ([semantischesLabel] nennt es für Vorlese-Funktionen).
class PlanetenKarte extends StatelessWidget {
  const PlanetenKarte({
    super.key,
    required this.welt,
    required this.geschafft,
    this.gesamt = 3,
    this.ausgewaehlt = false,
    this.gesperrt = false,
    this.gesperrtHinweis,
    this.onTap,
  });

  /// Die dargestellte Welt.
  final WeltId welt;

  /// Anzahl geschaffter Orte dieser Welt (0 bis [gesamt]).
  final int geschafft;

  /// Gesamtzahl der Orte dieser Welt (Standard: 3).
  final int gesamt;

  /// Ist diese Welt aktuell ausgewählt?
  final bool ausgewaehlt;

  /// Ist die Welt noch gesperrt (AP5)? Dann: abgedunkelt, Schloss statt
  /// Rakete, kein Stern.
  final bool gesperrt;

  /// Was Kosmo sagt, wenn dieser Planet angetippt wird (AP5, A5) – nur für
  /// die Barrierefreiheit (Semantik-Label) gedacht; die Sprachausgabe macht
  /// der Screen.
  final String? gesperrtHinweis;

  /// Aktion beim Antippen des Planeten.
  final VoidCallback? onTap;

  /// Deckkraft eines gesperrten Planeten (Entwurf Abschnitt 4: 55 %).
  static const double gesperrtOpazitaet = 0.55;

  @override
  Widget build(BuildContext context) {
    final farbe = AppColors.planetFarbe(welt);
    final komplett =
        !gesperrt && gesamt > 0 && geschafft >= gesamt;
    final inhalt = DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: ausgewaehlt && !gesperrt ? AppColors.karte : Colors.transparent,
        border: ausgewaehlt && !gesperrt
            ? Border.all(color: AppColors.glassRand, width: 2)
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s4),
        child: FortschrittsRing(
          key: Key('fortschritts_ring_${welt.name}'),
          geschafft: geschafft,
          gesamt: gesamt,
          farbe: farbe,
          groesse: 64,
          ringBreite: 8,
          child: DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, color: farbe),
            child: Center(
              child: SymbolBild(
                // Gesperrt: Schloss statt Rakete oder Stern – ohne Lesen
                // erkennbar, dass diese Welt noch zu ist.
                gesperrt
                    ? Symbol.schloss
                    : (komplett ? Symbol.stern : Symbol.rakete),
                groesse: 24,
              ),
            ),
          ),
        ),
      ),
    );

    final karte = RepaintBoundary(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: gesperrt
              ? Opacity(opacity: gesperrtOpazitaet, child: inhalt)
              : inhalt,
        ),
      ),
    );
    if (!gesperrt) return karte;
    return Semantics(
      key: Key('planet_gesperrt_${welt.name}'),
      button: true,
      label:
          '${WeltKatalog.welt(welt).name}: gesperrt.'
          '${gesperrtHinweis == null ? '' : ' $gesperrtHinweis'}',
      child: karte,
    );
  }
}
