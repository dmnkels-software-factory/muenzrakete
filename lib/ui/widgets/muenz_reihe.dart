import 'package:material_ui/material_ui.dart';

import '../../core/money/money.dart';
import '../theme.dart';
import 'coin.dart';
import 'symbol_bild.dart';

/// Geldbetrag als Münz-Reihe (Issue „Sechs neue Welten mit 18 Minispielen“,
/// Entwurf Abschnitt 2 – Baustein `MuenzReihe`): Zeigt [cent] als die Geldstücke
/// des Betrags, damit Kinder einen Preis **ohne Lesen und ohne Rechnen** sehen.
/// Die Stückelung hängt von der Altersstufe ab (Tabelle 1):
///
/// - **Stufen 1–2** ([einEuroStuecke]): Jeder ganze Euro ist ein eigenes
///   1-€-Stück ([Geld.stueckelnZaehlbar]) – ein Euro ist eine Münze, zwei Euro
///   zwei; Ziel, Preis und Gespartes bestehen aus gleich großen Stücken und
///   lassen sich zählen (Review zu PR #35: Ein 2-€-Stück am Ziel sah aus wie
///   die 1 € an der Station).
/// - **ab Stufe 3** (Standard): die größte Münze zuerst ([Geld.stueckeln],
///   2 € als ein Stück) und daneben zusätzlich die Ziffer ([mitZiffer]) für
///   die älteren Kinder.
///
/// 50 ct ist in beiden Fällen die halbe Münze im Wert – gezeigt wird es nur
/// mit [halbeMuenze] auch **als** halbe Münze (Halbkreis, Review zu PR #45);
/// ohne den Schalter bleibt die ganze 50-ct-Münze wie bisher. Ein Betrag von 0
/// zeigt einen leeren Stern als Platzhalter („noch nichts“), damit die Reihe
/// ihre Höhe behält.
///
/// Die Stücke sind reine Anzeige (nicht ziehbar, ≥ [groesse]); die Höhe der
/// Reihe ist [groesse], die Breite folgt der Anzahl der Stücke. Ist die Fläche
/// schmaler als die Reihe (z. B. drei Stücke plus Ziffer in einer Karten-Spalte
/// der Eisdiele, 10 Jahre: 8 €), verkleinert sich die Reihe proportional
/// ([FittedBox], `scaleDown`) statt überzulaufen – die Stücke bleiben zählbar.
/// Mit [maxProZeile] (AP3, Wunschliste) bricht die Reihe stattdessen um: Viele
/// zählbare Stücke behalten ihre Größe und stehen in mehreren Zeilen.
class MuenzReihe extends StatelessWidget {
  const MuenzReihe({
    super.key,
    required this.cent,
    this.groesse = 40,
    this.mitZiffer = false,
    this.zifferStil,
    this.einEuroStuecke = false,
    this.maxProZeile,
    this.halbeMuenze = false,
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

  /// Stückelung der Stufen 1–2 (Tabelle 1; `tabellenStufe < 3`): `true` →
  /// jeder ganze Euro ist ein eigenes 1-€-Stück ([Geld.stueckelnZaehlbar],
  /// Ziel 2 € als zwei Münzen), damit das Kind Ziel, Preis und Gespartes zählen
  /// kann; `false` (Standard) → die größte Münze zuerst ([Geld.stueckeln],
  /// 2 € als ein Stück) – die Stückelung ab Stufe 3, wo die Ziffer
  /// ([mitZiffer]) daneben steht.
  final bool einEuroStuecke;

  /// Höchstens so viele Stücke je Zeile (AP3, Wunschliste): Mehr Stücke
  /// brechen in weitere Zeilen um, damit sie in einer schmalen Karte in
  /// voller [groesse] zählbar bleiben (10 € als zwei Reihen zu fünf 1-€-
  /// Stücken). `null` (Standard) → eine Zeile, die sich in einer schmalen
  /// Fläche verkleinert ([FittedBox]). Mit Zeilenumbruch ist die Reihe auf
  /// diese Breite begrenzt und steht mittig; die Ziffer steht daneben.
  final int? maxProZeile;

  /// 50 ct als halbe Münze zeigen ([GeldStueckWidget.halb]): die rechte Hälfte
  /// der 50-ct-Münze als Halbkreis, halb so breit wie ein ganzes Stück – für
  /// Reihen, die Kinder ohne Ziffer vergleichen (AP8, „Große oder kleine
  /// Packung“: ihr feinster Stückpreis 50 ct gegen 1 € war mit der ganzen
  /// goldenen 50-ct-Münze nur über die Münzfarbe zu unterscheiden, nicht als
  /// „weniger Münzen“ – Review zu PR #45). Andere Stücke als 50 ct zeigt der
  /// Schalter nie halbiert. `false` (Standard) → die ganze 50-ct-Münze wie
  /// bisher; die Darstellung der anderen Screens bleibt unverändert.
  final bool halbeMuenze;

  /// Der Betrag kurz als Text: ganze Euro als „2 €“, sonst mit Komma
  /// („1,50 €“) – über [Geld.anzeigen], nur ohne“,00“.
  static String kurz(int cent) {
    if (cent <= 0) return '0 €';
    if (cent % 100 == 0) return '${cent ~/ 100} €';
    return Geld.anzeigen(cent);
  }

  /// Die Geldstücke, die die Reihe für [cent] zeigt – je nach [einEuroStuecke]
  /// die zählbare oder die Standard-Stückelung (große Werte zuerst).
  List<int> get stuecke =>
      einEuroStuecke ? Geld.stueckelnZaehlbar(cent) : Geld.stueckeln(cent);

  @override
  Widget build(BuildContext context) {
    final stuecke = this.stuecke;
    final Widget reihe;
    if (stuecke.isEmpty) {
      reihe = SymbolBild(
        Symbol.sternLeer,
        key: const Key('muenz_reihe_leer'),
        groesse: groesse * 0.75,
      );
    } else if (maxProZeile != null) {
      // Zeilenumbruch: Die Stücke behalten ihre Größe; die Reihe ist auf
      // `maxProZeile` Stücke Breite begrenzt und bricht entsprechend um.
      reihe = ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth:
              maxProZeile! * groesse + (maxProZeile! - 1) * AppSpacing.s4,
        ),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.s4,
          runSpacing: AppSpacing.s4,
          children: [
            for (final (i, stueck) in stuecke.indexed)
              GeldStueckWidget(
                key: Key('muenz_$i'),
                cent: stueck,
                groesse: groesse,
                halb: halbeMuenze && stueck == 50,
              ),
          ],
        ),
      );
    } else {
      reihe = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, stueck) in stuecke.indexed) ...[
            if (i > 0) const SizedBox(width: AppSpacing.s4),
            GeldStueckWidget(
              key: Key('muenz_$i'),
              cent: stueck,
              groesse: groesse,
              halb: halbeMuenze && stueck == 50,
            ),
          ],
        ],
      );
    }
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
    if (maxProZeile != null && stuecke.isNotEmpty) {
      // Ohne FittedBox: Die Reihe bricht um, statt sich zu verkleinern.
      return inhalt;
    }
    // Schmalere Fläche als die Reihe breit ist: verkleinern statt überlaufen.
    return FittedBox(fit: BoxFit.scaleDown, child: inhalt);
  }
}
