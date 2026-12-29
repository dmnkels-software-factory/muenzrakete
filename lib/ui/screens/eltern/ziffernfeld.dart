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
/// Schrift eine Stufe kleiner als die Ziffern ([AppText.titel] statt
/// [AppText.display]) und schrumpfen in einer engen Zelle statt umzubrechen;
/// „OK“ trägt den hervorgehobenen Knopfstil der App (weiße Fläche,
/// Korallrot-Schrift).
///
/// Zellen: quadratisch mit der Kantenlänge ein Drittel der verfügbaren
/// Feldbreite, begrenzt auf [Ziffernfeld.zelleMin] … [Ziffernfeld.zelleMax]
/// dp; die Lücken kommen aus dem Abstand-Token. Reicht die Höhe nicht (Phone
/// im Querformat), behält die Zelle ihre Breite und schrumpft nur in der
/// Höhe – nie unter das Touch-Minimum [AppTouch.min] – und die Lücke weicht
/// von 16 auf 8 dp. So bleibt das Feld ohne Scrollen vollständig bedienbar
/// und die Tasten-Texte bleiben einzeilig lesbar. Reicht die Höhe nicht
/// einmal dafür (Befund der Rolle Test zu #16: 214 dp statt 216 dp), bleiben
/// die Zellen beim Touch-Minimum und die Lücke schrumpft auf den Rest – das
/// Feld überläuft nie, solange vier Touch-Minima in die Höhe passen; der
/// Sperre-Screen gibt ihm dafür die Höhe frei ([Ziffernfeld.minHoehe]).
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

  /// Anzahl der Reihen (1–9, Löschen/0/OK) und Spalten.
  static const int reihen = 4;
  static const int spalten = 3;

  /// Breite des Feldes bei größter Zelle (drei Zellen, zwei Lücken) – so
  /// breit darf es höchstens werden; der Sperre-Screen gibt ihm im
  /// zweispaltigen Layout genau diese Breite.
  static const double feldBreiteMax =
      spalten * zelleMax + (spalten - 1) * luecke;

  /// Kleinste Höhe in dp, in der das Feld noch mit einer Lücke aus dem
  /// Abstand-Token passt: vier Zellen im Touch-Minimum mit drei engen Lücken
  /// (216 dp). Ab dieser Fläche bleibt die Lücke ein Token; der Sperre-Screen
  /// stellt sie über [SperreScreen.hoeheKomfortabel] frei.
  static const double minHoehe =
      reihen * AppTouch.min + (reihen - 1) * lueckeEng;

  /// Kleinste Schriftgröße der Texttasten „Löschen“/„OK“, bis zu der sie in
  /// einer engen Zelle schrumpfen (die normale Textart [AppText.fliess]) –
  /// statt umzubrechen.
  static double get textTasteMin => AppText.fliess.fontSize!;

  /// Testschlüssel des Feldes.
  static const Key schluessel = Key('ziffernfeld');

  /// Testschlüssel der Zifferntaste [ziffer] (`ziffer_0` … `ziffer_9`).
  static Key zifferSchluessel(int ziffer) => Key('ziffer_$ziffer');

  /// Testschlüssel der Taste „Löschen“.
  static const Key loeschenSchluessel = Key('ziffernfeld_loeschen');

  /// Testschlüssel der Taste „OK“.
  static const Key okSchluessel = Key('ziffernfeld_ok');

  /// Zellgröße (Breite × Höhe in dp) und Lücke für eine Feldfläche von
  /// [breite] × [hoehe] – beides aus einer Rechnung, weil Zellhöhe und Lücke
  /// zusammen in die Höhe passen müssen.
  ///
  /// Zellbreite: ein Drittel der Feldbreite (ohne Lücken), begrenzt auf
  /// 64 … 104. Zellhöhe: quadratisch, sofern vier Reihen mit der großen
  /// Lücke in die Höhe passen (unendliche Höhe: immer); sonst so hoch, dass
  /// vier Reihen mit der engen Lücke hineinpassen – nie unter [AppTouch.min].
  /// Reicht die Höhe nicht einmal für [minHoehe], bleiben die Zellen beim
  /// Touch-Minimum und die Lücke schrumpft auf den Rest (höchstens die enge
  /// Lücke) – das Feld überläuft nie, solange vier Touch-Minima in die Höhe
  /// passen.
  static ({Size zelle, double luecke}) layout({
    required double breite,
    required double hoehe,
  }) {
    final ausBreite = ((breite - 2 * luecke) / spalten).clamp(zelleMin, zelleMax);
    if (!hoehe.isFinite ||
        reihen * ausBreite + (reihen - 1) * luecke <= hoehe) {
      return (zelle: Size(ausBreite, ausBreite), luecke: luecke);
    }
    if (hoehe >= minHoehe) {
      final ausHoehe = ((hoehe - (reihen - 1) * lueckeEng) / reihen)
          .clamp(AppTouch.min, ausBreite);
      return (zelle: Size(ausBreite, ausHoehe), luecke: lueckeEng);
    }
    final rest = (hoehe - reihen * AppTouch.min) / (reihen - 1);
    return (
      zelle: Size(ausBreite, AppTouch.min),
      luecke: rest.clamp(0.0, lueckeEng),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sound = this.sound ?? ServiceScope.maybeOf(context)?.sound;
    return LayoutBuilder(
      builder: (context, mass) {
        final breite = mass.hasBoundedWidth ? mass.maxWidth : feldBreiteMax;
        final hoehe = mass.hasBoundedHeight ? mass.maxHeight : double.infinity;
        final raster = Ziffernfeld.layout(breite: breite, hoehe: hoehe);
        final zelle = raster.zelle;
        final luecke = raster.luecke;
        Widget taste(Key key, String text, VoidCallback onTap,
            {bool ok = false, bool ziffer = true}) {
          // Ziffern in der größten Textart, Texttasten eine Stufe kleiner
          // („Löschen“ schrumpft in einer engen Zelle statt umzubrechen).
          final stil = ziffer
              ? AppText.display
              : (ok
                    ? AppText.titel.copyWith(color: AppColors.aktionText)
                    : AppText.titel);
          final inhalt = ziffer
              ? Text(text, style: stil, textAlign: TextAlign.center)
              : AutoScaleText(
                  text,
                  style: stil,
                  mindestGroesse: textTasteMin,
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
                  width: zelle.width,
                  height: zelle.height,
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
          for (var spalte = 0; spalte < spalten; spalte++) {
            if (spalte > 0) zeile.add(SizedBox(width: luecke));
            final wert = reihe * spalten + spalte + 1;
            if (reihe < reihen - 1) {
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
