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
/// 3/3) ohne Text – vollständig ohne Lesen erkennbar. Das Touch-Ziel ist die
/// ganze Karte (72 bzw. 80 dp, über [AppTouch.comfort]; nur im verkleinerten
/// kompakten Layout [AppTouch.min]) und über [RepaintBoundary] isoliert.
///
/// Gewählt (Issue „Planeten ohne sichtbare Namen, Auswahl kaum erkennbar“,
/// AP1): Ist [ausgewaehlt] gesetzt (und der Planet nicht gesperrt), ist der
/// Ring größer ([AppPlanet.ringGroesseGewaehlt] statt
/// [AppPlanet.ringGroesse]) und trägt einen hellen Rahmen
/// ([AppColors.primaerHell], [AppPlanet.rahmenBreiteGewaehlt]) – die Wahl ist
/// auf einen Blick erkennbar. Der Name des gewählten Planeten steht einmal
/// unter der Reihe (im Screen), nicht auf der Karte.
///
/// Aufbau der Karte von außen nach innen: der 4-dp-Rand der Karte (bei nicht
/// gewählten Planeten Luft in der Farbe der Karte, beim gewählten der helle
/// Rahmen, der diesen Rand ausfüllt) und darin der Ring in seiner Größe –
/// die Karte misst [kartenGroesse] bzw. [kartenGroesseGewaehlt].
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
    this.massstab = 1,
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

  /// Maßstab der ganzen Karte (1 = voll): Ring, Rand und Symbol werden mit
  /// ihm kleiner, das Touch-Ziel ebenfalls. Nur das kompakte
  /// Phone-Querformat nutzt ihn, wenn der Platz für Name und Ortskacheln
  /// sonst nicht reicht (Issue „Planeten ohne sichtbare Namen …“, AP1:
  /// „sonst den Abstand der Reihe verkleinern“) – als echtes Layout statt
  /// einer `FittedBox`-Transformation, damit Größe und Trefferfläche der
  /// Karte überall dasselbe Maß haben.
  final double massstab;

  /// Deckkraft eines gesperrten Planeten (Entwurf Abschnitt 4: 55 %).
  static const double gesperrtOpazitaet = 0.55;

  /// Kantenlänge der Karte eines nicht gewählten Planeten (dp): 64-dp-Ring
  /// plus 4 dp Rand rundum.
  static const double kartenGroesse =
      AppPlanet.ringGroesse + 2 * AppSpacing.s4;

  /// Kantenlänge der Karte des gewählten Planeten (dp): 72-dp-Ring plus
  /// 4 dp Rand rundum – jede Karte ist mindestens so groß, die Reihen bleiben
  /// auch beim Wechsel der Wahl in einer Linie.
  static const double kartenGroesseGewaehlt =
      AppPlanet.ringGroesseGewaehlt + 2 * AppSpacing.s4;

  @override
  Widget build(BuildContext context) {
    final farbe = AppColors.planetFarbe(welt);
    final komplett = !gesperrt && gesamt > 0 && geschafft >= gesamt;
    // Gewählt und nicht gesperrt: größerer Ring mit hellem Rahmen.
    final gewaehlt = ausgewaehlt && !gesperrt;
    // Der Rahmen füllt den Rand der Karte (Padding unten) und schrumpft mit
    // dem Maßstab, wie der Ring: So bleibt die Karte bei jedem Maßstab
    // kartenGroesseGewaehlt × Maßstab und der Rahmen nie über dem Ring.
    final inhalt = DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: gewaehlt ? AppColors.karte : Colors.transparent,
        border: gewaehlt
            ? Border.all(
                color: AppColors.primaerHell,
                width: AppPlanet.rahmenBreiteGewaehlt * massstab,
              )
            : null,
      ),
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.s4 * massstab),
        child: FortschrittsRing(
          key: Key('fortschritts_ring_${welt.name}'),
          geschafft: geschafft,
          gesamt: gesamt,
          farbe: farbe,
          groesse: (gewaehlt
                  ? AppPlanet.ringGroesseGewaehlt
                  : AppPlanet.ringGroesse) *
              massstab,
          ringBreite: 8 * massstab,
          child: DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, color: farbe),
            child: Center(
              child: SymbolBild(
                // Gesperrt: Schloss statt Rakete oder Stern – ohne Lesen
                // erkennbar, dass diese Welt noch zu ist.
                gesperrt
                    ? Symbol.schloss
                    : (komplett ? Symbol.stern : Symbol.rakete),
                groesse: 24 * massstab,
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
    // Die Karte füllt die Höhe, die die Leiste ihr lässt, und mittet ihren
    // Inhalt: Die Leiste ist so hoch wie die gewählte Karte
    // ([kartenGroesseGewaehlt]); die nicht gewählten behalten darin ihre
    // 72 dp und ihre Position in der Reihe.
    if (!gesperrt) return Center(child: karte);
    return Center(
      child: Semantics(
        key: Key('planet_gesperrt_${welt.name}'),
        button: true,
        label:
            '${WeltKatalog.welt(welt).name}: gesperrt.'
            '${gesperrtHinweis == null ? '' : ' $gesperrtHinweis'}',
        child: karte,
      ),
    );
  }
}
