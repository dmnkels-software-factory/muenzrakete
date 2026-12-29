import 'package:material_ui/material_ui.dart';

import '../../../core/services/service_scope.dart';
import '../../../core/services/sound.dart';
import '../../theme.dart';
import '../../widgets/auto_scale_text.dart';

/// Ziffernfeld der Erwachsenen-Sperre (Issue „Eltern-Bereich mit
/// Erwachsenen-Sperre, Ton-Schalter und Alter fehlt“, AP1; Entwurf
/// Abschnitt 4): Raster 3×4 mit den Ziffern 1 2 3 / 4 5 6 / 7 8 9 / Löschen
/// 0 OK – reine Texttasten ohne Symbole (keine Material-Icons, nichts im Code
/// gezeichnet). „Löschen“ und „OK“ sind Texttasten in gleicher Zellgröße,
/// Schrift eine Stufe kleiner als die Ziffern; „OK“ trägt den
/// hervorgehobenen Knopfstil der App (weiße Fläche, Korallrot-Schrift).
///
/// Zifferntasten sind quadratisch: Kantenlänge ein Drittel der verfügbaren
/// Feldbreite, begrenzt auf [Ziffernfeld.zelleMin] … [Ziffernfeld.zelleMax]
/// dp; die Lücken kommen aus dem Abstand-Token. Reicht die Höhe nicht (Phone
/// im Querformat), schrumpfen die Zellen mit der Höhe – nie unter das
/// Touch-Minimum [AppTouch.min] – und die Lücke weicht von 16 auf 8 dp, wie
/// es der Alters-Dialog bei knapper Höhe handhabt. So bleibt das Feld ohne
/// Scrollen vollständig bedienbar.
///
/// Zustandsloser Baustein: Das Feld kennt weder Eingabe noch Lösung, es
/// meldet nur die Tipps ([onZiffer], [onLoeschen], [onOk]); der Screen
/// entscheidet. Jeder Tipp spielt den kurzen Klick-Sound (über [sound], `null`
/// → aus dem ServiceScope).
class Ziffernfeld extends StatelessWidget {
  const Ziffernfeld({
    super.key,
    required this.onZiffer,
    required this.onLoeschen,
    required this.onOk,
    this.sound,
  });

  /// Wird mit der angetippten Ziffer (0–9) aufgerufen.
  final ValueChanged<int> onZiffer;

  /// Wird beim Antippen von „Löschen“ aufgerufen.
  final VoidCallback onLoeschen;

  /// Wird beim Antippen von „OK“ aufgerufen.
  final VoidCallback onOk;

  /// Sound für den Tipp; `null` → aus dem ServiceScope.
  final SoundService? sound;

  /// Kleinstmögliche Kantenlänge einer Zelle in dp (Entwurf).
  static const double zelleMin = 64;

  /// Größtmögliche Kantenlänge einer Zelle in dp (Entwurf).
  static const double zelleMax = 104;

  /// Lücke zwischen den Zellen in dp (Entwurf: 16).
  static const double luecke = AppSpacing.s16;

  /// Lücke zwischen den Zellen bei knapper Höhe in dp.
  static const double lueckeEng = AppSpacing.s8;

  /// Anzahl der Reihen (1–9, Löschen/0/OK).
  static const int reihen = 4;

  /// Testschlüssel des Feldes.
  static const Key schluessel = Key('ziffernfeld');

  /// Testschlüssel der Zifferntaste [ziffer] (`ziffer_0` … `ziffer_9`).
  static Key zifferSchluessel(int ziffer) => Key('ziffer_$ziffer');

  /// Testschlüssel der Taste „Löschen“.
  static const Key loeschenSchluessel = Key('ziffernfeld_loeschen');

  /// Testschlüssel der Taste „OK“.
  static const Key okSchluessel = Key('ziffernfeld_ok');

  /// Kantenlänge der Zellen (dp) für eine Feldfläche von [breite] × [hoehe]:
  /// ein Drittel der Breite (ohne Lücken), begrenzt auf 64 … 104; bei
  /// begrenzter Höhe höchstens so groß, dass vier Reihen mit Lücken hinein
  /// passen (Lücke 16, ab knapper Höhe 8) – nie unter [AppTouch.min].
  static double zellenGroesse({
    required double breite,
    required double hoehe,
  }) {
    final ausBreite = ((breite - 2 * luecke) / 3).clamp(zelleMin, zelleMax);
    if (!hoehe.isFinite) return ausBreite;
    var groesse = ausBreite;
    if (reihen * groesse + (reihen - 1) * luecke > hoehe) {
      groesse = (hoehe - (reihen - 1) * lueckeEng) / reihen;
    }
    return groesse.clamp(AppTouch.min, zelleMax);
  }

  /// Lücke, die zu [zelle] und [hoehe] passt: die große Lücke, wenn vier
  /// Reihen damit hineinpassen, sonst die kleine.
  static double lueckeFuer({required double zelle, required double hoehe}) =>
      reihen * zelle + (reihen - 1) * luecke <= hoehe ? luecke : lueckeEng;

  @override
  Widget build(BuildContext context) {
    final sound = this.sound ?? ServiceScope.maybeOf(context)?.sound;
    return LayoutBuilder(
      builder: (context, mass) {
        final breite = mass.hasBoundedWidth ? mass.maxWidth : zelleMax * 3;
        final hoehe = mass.hasBoundedHeight ? mass.maxHeight : double.infinity;
        final zelle = zellenGroesse(breite: breite, hoehe: hoehe);
        final luecke = lueckeFuer(zelle: zelle, hoehe: hoehe);
        Widget taste(Key key, String text, VoidCallback onTap,
            {bool ok = false, bool ziffer = true}) {
          // Ziffern in der größten Textart, Texttasten eine Stufe kleiner
          // („Löschen“ schrumpft in einer engen Zelle statt umzubrechen).
          final stil = ziffer
              ? AppText.display
              : (ok ? AppText.titel.copyWith(color: AppColors.aktionText)
                    : AppText.titel);
          final inhalt = ziffer
              ? Text(text, style: stil, textAlign: TextAlign.center)
              : AutoScaleText(
                  text,
                  style: stil,
                  mindestGroesse: AppText.karte.fontSize!,
                  textAlign: TextAlign.center,
                );
          return Semantics(
            button: true,
            child: Material(
              key: key,
              color: ok ? AppColors.aktion : AppColors.karte,
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadius.button),
              ),
              child: InkWell(
                onTap: () {
                  sound?.play(SoundEffekt.klick);
                  onTap();
                },
                borderRadius: const BorderRadius.all(
                  Radius.circular(AppRadius.button),
                ),
                child: Container(
                  width: zelle,
                  height: zelle,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.all(
                      Radius.circular(AppRadius.button),
                    ),
                    border: ok ? null : Border.all(color: AppColors.glassRand),
                  ),
                  padding: const EdgeInsets.all(AppSpacing.s4),
                  child: Center(child: inhalt),
                ),
              ),
            ),
          );
        }

        final ziffern = <Widget>[];
        for (var reihe = 0; reihe < reihen; reihe++) {
          if (reihe > 0) ziffern.add(SizedBox(height: luecke));
          final zeile = <Widget>[];
          for (var spalte = 0; spalte < 3; spalte++) {
            if (spalte > 0) zeile.add(SizedBox(width: luecke));
            final wert = reihe * 3 + spalte + 1;
            if (reihe < 3) {
              final z = wert;
              zeile.add(taste(zifferSchluessel(z), '$z', () => onZiffer(z)));
            } else if (spalte == 0) {
              zeile.add(taste(
                loeschenSchluessel,
                'Löschen',
                onLoeschen,
                ziffer: false,
              ));
            } else if (spalte == 1) {
              zeile.add(taste(zifferSchluessel(0), '0', () => onZiffer(0)));
            } else {
              zeile.add(taste(okSchluessel, 'OK', onOk, ok: true, ziffer: false));
            }
          }
          ziffern.add(Row(mainAxisSize: MainAxisSize.min, children: zeile));
        }
        return KeyedSubtree(
          key: schluessel,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: ziffern,
          ),
        );
      },
    );
  }
}
