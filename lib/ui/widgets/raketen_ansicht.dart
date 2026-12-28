import 'package:material_ui/material_ui.dart';

import '../../core/rakete/raketenteil.dart';
import '../theme.dart';
import 'anzeige_bild.dart';

/// Pfad der Rumpf-Grafik (immer da; die Teile liegen darüber).
const String rumpfAsset = 'assets/images/rakete/rumpf.png';

/// Die Fortschritts-Rakete (Issue „Sechs neue Welten …“, AP6, R5): der
/// Rumpf und – Ebene für Ebenen, alle in gleicher Größe – ihre sieben Teile
/// ([Raketenteil], Annahme A1). Ein errungenes Teil steht in Farbe, ein
/// noch fehlendes als gestrichelte Umriss-Silhouette (Entwurf Abschnitt 5):
/// So zeigt die Rakete den Gesamtfortschritt, ohne dass das Kind liest, und
/// das nächste Ziel bleibt sichtbar.
///
/// Nichts davon wird gespeichert: Welche Teile dazugehören, liefert
/// `RaketenRegeln` aus dem Fortschritt; das Widget zeigt nur [teile].
/// Die Grafiken sind Assets (`tools/gen_rakete.dart`), in der App wird
/// nichts im Code gezeichnet; dekodiert wird in Anzeigegröße
/// ([anzeigeBild], wie die Charakter-Ebenen). Ein [RepaintBoundary] hält
/// die Rakete in der eigenen Ebene (Entwurf Abschnitt 6).
///
/// [schluesselPraefix] stellt die Schlüssel der Ebenen für Tests um
/// (Standard `rakete_…`), wenn zwei Raketen im Baum stehen – etwa die in
/// der Übersicht und die in der Feier darüber.
class RaketenAnsicht extends StatelessWidget {
  const RaketenAnsicht({
    super.key,
    required this.teile,
    this.hoehe = AppRakete.hoehe,
    this.schluesselPraefix = 'rakete',
  });

  /// Die Teile, die die Rakete trägt.
  final Set<Raketenteil> teile;

  /// Höhe der Rakete in dp (die Breite folgt aus dem Seitenverhältnis).
  final double hoehe;

  /// Anfang der Schlüssel aller Ebenen (`<praefix>_teil_<name>`).
  final String schluesselPraefix;

  /// Breite der Rakete in dp bei der Höhe [hoehe].
  static double breiteFuer(double hoehe) =>
      hoehe * AppRakete.breitenVerhaeltnis;

  /// Eine einzelne Ebene in der Box [breite] × [hoehe] – für die Rakete und
  /// für das einfliegende Teil der Feier, das dieselbe Grafik braucht.
  static Widget ebene(
    BuildContext context,
    String asset, {
    required double breite,
    required double hoehe,
    Key? schluessel,
  }) => KeyedSubtree(
    key: schluessel,
    child: anzeigeBild(
      context,
      asset,
      breite: breite,
      hoehe: hoehe,
      fit: BoxFit.contain,
      original: (breite: AppRakete.bildBreite, hoehe: AppRakete.bildHoehe),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final breite = breiteFuer(hoehe);
    Widget ebeneMit(String asset, String name) => KeyedSubtree(
      key: Key('${schluesselPraefix}_teil_$name'),
      child: ebene(context, asset, breite: breite, hoehe: hoehe),
    );
    return Semantics(
      label: 'Deine Rakete: ${teile.length} von ${Raketenteil.values.length} '
          'Teilen',
      child: RepaintBoundary(
        child: SizedBox(
          width: breite,
          height: hoehe,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ebeneMit(rumpfAsset, 'rumpf'),
              for (final teil in Raketenteil.values)
                if (teile.contains(teil))
                  ebeneMit(teil.assetName, teil.name)
                else
                  ebeneMit(teil.rissName, '${teil.name}_fehlt'),
            ],
          ),
        ),
      ),
    );
  }
}
