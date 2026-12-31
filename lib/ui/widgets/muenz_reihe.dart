import 'package:material_ui/material_ui.dart';

import '../../core/money/money.dart';
import '../theme.dart';
import 'coin.dart';
import 'symbol_bild.dart';

/// Geldbetrag als Münz-Reihe (Issue „Sechs neue Welten mit 18 Minispielen“,
/// Entwurf Abschnitt 2 – Baustein `MuenzReihe`): Zeigt [cent] als die Geldstücke
/// des Betrags ([Geld.stueckeln], große Werte zuerst), damit Kinder einen Preis
/// **ohne Lesen und ohne Rechnen** sehen – ein Euro ist eine Münze, zwei Euro
/// zwei. Ab Altersstufe 3 steht daneben zusätzlich die Ziffer ([mitZiffer]),
/// für die älteren Kinder. Ein Betrag von 0 zeigt einen leeren Stern als
/// Platzhalter („noch nichts“), damit die Reihe ihre Höhe behält.
///
/// Die Stücke sind reine Anzeige (nicht ziehbar, ≥ [groesse]); die Höhe der
/// Reihe ist [groesse], die Breite folgt der Anzahl der Stücke. Ist die Fläche
/// schmaler als die Reihe (z. B. drei Stücke plus Ziffer in einer Karten-Spalte
/// der Eisdiele, 10 Jahre: 8 €), verkleinert sich die Reihe proportional
/// ([FittedBox], `scaleDown`) statt überzulaufen – die Stücke bleiben zählbar.
class MuenzReihe extends StatelessWidget {
  const MuenzReihe({
    super.key,
    required this.cent,
    this.groesse = 40,
    this.mitZiffer = false,
    this.zifferStil,
  });

  /// Betrag in Cent (0 oder positiv).
  final int cent;

  /// Höhe eines Stücks in dp (Münzen rund, Scheine etwa doppelt so breit).
  final double groesse;

  /// Zeigt den Betrag zusätzlich als Ziffer (ab Altersstufe 3) rechts neben
  /// der Reihe.
  final bool mitZiffer;

  /// Textstil der Ziffer; `null` → [AppText.titel].
  final TextStyle? zifferStil;

  /// Der Betrag kurz als Text: ganze Euro als „2 €“, sonst mit Komma
  /// („1,50 €“) – über [Geld.anzeigen], nur ohne“,00“.
  static String kurz(int cent) {
    if (cent <= 0) return '0 €';
    if (cent % 100 == 0) return '${cent ~/ 100} €';
    return Geld.anzeigen(cent);
  }

  @override
  Widget build(BuildContext context) {
    final stuecke = Geld.stueckeln(cent);
    final Widget reihe = stuecke.isEmpty
        ? SymbolBild(
            Symbol.sternLeer,
            key: const Key('muenz_reihe_leer'),
            groesse: groesse * 0.75,
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, stueck) in stuecke.indexed) ...[
                if (i > 0) const SizedBox(width: AppSpacing.s4),
                GeldStueckWidget(
                  key: Key('muenz_$i'),
                  cent: stueck,
                  groesse: groesse,
                ),
              ],
            ],
          );
    final Widget inhalt = !mitZiffer
        ? reihe
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              reihe,
              const SizedBox(width: AppSpacing.s8),
              Text(
                key: const Key('muenz_reihe_ziffer'),
                kurz(cent),
                style: zifferStil ?? AppText.titel,
              ),
            ],
          );
    // Schmalere Fläche als die Reihe breit ist: verkleinern statt überlaufen.
    return FittedBox(fit: BoxFit.scaleDown, child: inhalt);
  }
}
