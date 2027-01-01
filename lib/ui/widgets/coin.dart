import 'package:material_ui/material_ui.dart';

import '../../core/money/money.dart';
import '../theme.dart';
import 'companion.dart';
import 'game_drag_item.dart';

/// Ein Geldstück (Münze oder Schein) als Bild – Münzen in den Farben und
/// Größenverhältnissen echter Euro-Münzen, Scheine als eigenes Spielgeld
/// (bewusst kein Abbild echter Scheine).
///
/// Die Bilder liegen unter `assets/images/muenze_*.png` und `schein_*.png`
/// (Quellen/Generator: `docs/design/quellen/`). Münzen behalten ihre echten
/// Größenverhältnisse: 2 Euro (25,75 mm) füllt [groesse] ganz, 1 Cent
/// (16,25 mm) ist entsprechend kleiner – das Kind sieht, dass eine größere
/// Münze nicht immer mehr wert ist. Scheine sind etwa doppelt so breit wie
/// hoch.
///
/// Mit [halb] zeigt ein 50-ct-Stück die **halbe Münze** (Entwurf Abschnitt 2,
/// Baustein `MuenzReihe`: „50 ct als halbe Münze“): nur die rechte Hälfte der
/// Münze als Halbkreis, halb so breit wie die ganze Münze bei gleicher Höhe.
class GeldStueckWidget extends StatelessWidget {
  const GeldStueckWidget({
    super.key,
    required this.cent,
    this.groesse = 84,
    this.halb = false,
  }) : assert(
         !halb || cent == 50,
         'Nur 50 ct sind die halbe Münze (ein halber Euro): $cent Cent',
       );

  /// Wert in Cent – muss ein bekanntes Geldstück sein (siehe [Geld]).
  final int cent;

  /// Höhe in Pixeln; Münzen sind rund, Scheine etwa doppelt so breit wie
  /// hoch. Spielsteine sind 80–96 dp groß (Entwurf Abschnitt 4).
  final double groesse;

  /// Die halbe Münze (Review zu PR #45, „Große oder kleine Packung“): `true`
  /// zeigt von einem 50-ct-Stück nur die rechte Hälfte als Halbkreis (flache
  /// Kante links, Schlüssel `muenz_haelfte` auf dem [ClipRect]) – in der
  /// Breite halb so groß wie die ganze Münze, in der Höhe gleich. So sehen
  /// nicht lesende Kinder in den Stufen 1–2 (ohne Ziffer) am Stückpreis
  /// „ein Stück kostet“ unmittelbar, dass 50 ct **weniger** als ein 1-€-Stück
  /// sind; die ganze 50-ct-Münze ist golden und sogar größer als die 1-€-Münze
  /// und ließe sich nur über die Wertzahl unterscheiden. Nur für 50 ct
  /// (ein halber Euro). `false` (Standard) → die ganze Münze wie bisher; die
  /// Darstellung der anderen Screens bleibt unverändert.
  final bool halb;

  /// Durchmesser der echten Münzen in Millimetern.
  static const Map<int, double> _durchmesserMm = {
    1: 16.25,
    2: 18.75,
    5: 21.25,
    10: 19.75,
    20: 22.25,
    50: 24.25,
    100: 23.25,
    200: 25.75,
  };

  static const Map<int, String> _muenzDatei = {
    1: 'c1',
    2: 'c2',
    5: 'c5',
    10: 'c10',
    20: 'c20',
    50: 'c50',
    100: 'e1',
    200: 'e2',
  };

  @override
  Widget build(BuildContext context) {
    assert(Geld.istBekannt(cent), 'Unbekannter Geldwert: $cent Cent');
    if (Geld.istSchein(cent)) {
      return SizedBox(
        width: groesse * 1.9,
        height: groesse * 0.96,
        child: Image.asset(
          'assets/images/schein_${cent ~/ 100}.png',
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
        ),
      );
    }
    // Das PNG enthält 6 Einheiten Rand je Seite (bei 5,2 px je mm); die
    // Münze belegt also (mm·5,2+12) von (25,75·5,2+12) der Kantenlänge.
    final mm = _durchmesserMm[cent]!;
    final anteil = (mm * 5.2 + 12) / (25.75 * 5.2 + 12);
    final bild = Image.asset(
      'assets/images/muenze_${_muenzDatei[cent]}.png',
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
    );
    if (halb) return _HalbeMuenze(groesse: groesse, anteil: anteil, bild: bild);
    return SizedBox.square(
      dimension: groesse,
      child: Center(
        child: SizedBox.square(dimension: groesse * anteil, child: bild),
      ),
    );
  }
}

/// Die halbe Münze ([GeldStueckWidget.halb]): das Münzen-Bild in der
/// Kantenlänge `groesse · anteil` (wie die ganze Münze, mit ihrem Rand im
/// PNG), beschnitten auf seine rechte Hälfte – Schnitt durch die Mitte, flache
/// Kante links, Rundung rechts. Das Widget ist in der Höhe [groesse] wie die
/// ganze Münze (die Reihe behält ihre Höhe, das Stück steht mittig) und in der
/// Breite halb so groß wie das Münzen-Bild: Für nicht lesende Kinder ist die
/// halbe Münze neben einem ganzen Stück „weniger Münze“, nicht eine andere
/// Münze. Das Bild läuft links aus seiner Fläche hinaus ([OverflowBox]) und
/// wird dort abgeschnitten ([ClipRect], Schlüssel `muenz_haelfte`).
class _HalbeMuenze extends StatelessWidget {
  const _HalbeMuenze({
    required this.groesse,
    required this.anteil,
    required this.bild,
  });

  /// Höhe des Stücks (dp) – wie bei der ganzen Münze.
  final double groesse;

  /// Anteil des Münzen-Bilds an der Kantenlänge (Rand im PNG).
  final double anteil;

  /// Das Münzen-Bild in der Kantenlänge `groesse · anteil`.
  final Widget bild;

  @override
  Widget build(BuildContext context) {
    final kante = groesse * anteil;
    return SizedBox(
      width: kante / 2,
      height: groesse,
      child: Center(
        child: ClipRect(
          key: const Key('muenz_haelfte'),
          child: SizedBox(
            width: kante / 2,
            height: kante,
            child: OverflowBox(
              minWidth: kante,
              maxWidth: kante,
              minHeight: kante,
              maxHeight: kante,
              alignment: Alignment.centerRight,
              child: SizedBox.square(dimension: kante, child: bild),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ziehbares Geldstück für die Minispiele (Drag-and-drop, AP5 ff.; Layout
/// seit der UI-Überholung AP2 über [GameDragItem]).
///
/// Ruht mit 84 dp und holt beim Ziehen auf 96 dp auf (Entwurf Abschnitt 4:
/// Münzen 80–96 dp, mindestens `AppTouch.ziehObjekt`); unter dem Finger
/// bleibt das Original als halbtransparente Spur liegen. Der Key folgt der
/// AP5-Konvention `geldstueck_<cent>` – über [keyPraefix] können weitere
/// Reihen unterschieden werden (z. B. die Wechselgeld-Schublade in AP6).
///
/// Ein Tipp auf das ruhende Stück (Issue „Münze nur angetippt: keine Hilfe,
/// dass man ziehen muss“, AP1) zeigt und spricht standardmäßig Kosmos
/// Hinweis [KosmoTexte.zieheMuenze] ([kosmoHinweisZumZiehen]): So bekommt
/// jedes Spiel mit ziehbaren Münzen den Hinweis, ohne ihn selbst zu setzen.
/// Ein Spiel mit eigener Tipp-Behandlung übergibt seinen [beimAntippen].
class ZiehbaresGeldstueck extends StatelessWidget {
  const ZiehbaresGeldstueck({
    super.key,
    required this.cent,
    this.keyPraefix = 'geldstueck',
    this.padding = const EdgeInsets.symmetric(horizontal: 9),
    this.groesse = 84,
    this.minGroesse = AppTouch.ziehObjekt,
    this.aussenKey,
    this.beimAntippen,
  });

  /// Wert in Cent (Münze oder Schein, siehe [Geld]).
  final int cent;

  /// Präfix des Widget-Keys: `Key('$keyPraefix_$cent')`.
  final String keyPraefix;

  /// Abstand zu den Nachbar-Stücken der Reihe.
  final EdgeInsetsGeometry padding;

  /// Ruhende Größe in dp (Standard 84; im kompakten Phone-Querformat 48–64).
  final double groesse;

  /// Mindestkantenlänge des Zieh-Objekts in dp (Standard [AppTouch.ziehObjekt]).
  final double minGroesse;

  /// Optionaler zusätzlicher Key um das [GameDragItem] (z. B. `muenze-<cent>`
  /// für die Abnahme), mit identischem Rechteck.
  final Key? aussenKey;

  /// Was ein Tipp auf das ruhende Stück auslöst (an [GameDragItem] gereicht).
  /// `null` (Standard) → [kosmoHinweisZumZiehen]: Kosmo zeigt und spricht
  /// „Halte die Münze fest und zieh sie mit dem Finger!“.
  final VoidCallback? beimAntippen;

  /// Kosmos Hinweis für einen Tipp auf die Münze (Standard von [beimAntippen]):
  /// meldet [KosmoTexte.zieheMuenze] dem sichtbaren Companion – ohne Fehler,
  /// ohne Betrag, ohne Spielzustand.
  static void kosmoHinweisZumZiehen() =>
      KosmoZusatzHinweis.instanz.zeigen(KosmoTexte.zieheMuenze);

  @override
  Widget build(BuildContext context) {
    final stueck = GameDragItem<int>(
      key: Key('${keyPraefix}_$cent'),
      daten: cent,
      label: '${Geld.wertzahl(cent)} ${Geld.einheit(cent)} ziehen',
      minGroesse: minGroesse,
      beimAntippen: beimAntippen ?? kosmoHinweisZumZiehen,
      kind: GeldStueckWidget(cent: cent, groesse: groesse),
      zug: GeldStueckWidget(cent: cent, groesse: groesse + 12),
    );
    return Padding(
      padding: padding,
      child: aussenKey == null
          ? stueck
          : KeyedSubtree(key: aussenKey, child: stueck),
    );
  }
}
