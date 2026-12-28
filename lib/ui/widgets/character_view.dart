import 'package:material_ui/material_ui.dart';

import '../../core/state/character.dart';
import '../../core/state/outfit.dart';
import 'anzeige_bild.dart';

/// Der Spiel-Charakter (kleiner Astronaut) als geschichtetes Bild.
///
/// Jede Kombination aus Frisur, Gesichtsform, Haar- und Anzugfarbe sowie
/// Outfit-Teilen entsteht aus vorgerenderten, deckungsgleichen PNG-Ebenen
/// unter `assets/images/charakter/` (vom Owner freigegebene Bilder).
/// Reihenfolge von hinten nach vorn: Haare hinten, Körper (Anzug), Zopf-
/// Knöpfe, Kopf, Haare vorn, Gesicht, Brille, Kappe, Hut.
///
/// Dieselbe Figur nutzt die Charaktererstellung als große Live-Vorschau
/// (AK6), die Spielwelt als kleine Figur und die Garderobe (AP8, AK30).
///
/// Die Ebenen (600×840 px) werden in der Größe dekodiert, in der sie hier
/// stehen ([size] × Device-Pixel-Ratio des Geräts), nicht in voller Größe –
/// das spart Grafikspeicher auf dem Tablet, Layout und Optik bleiben gleich
/// (Issue „Spielstand sicher speichern, …“, AP9; siehe `anzeige_bild.dart`).
class CharacterView extends StatelessWidget {
  const CharacterView({
    super.key,
    required this.character,
    this.size = 240,
    this.outfits = const {},
    this.semanticLabel,
  });

  final Character character;

  /// Kantenlänge des quadratischen Rahmens; die Figur (Seitenverhältnis
  /// 5 : 7) wird darin vollständig und mittig gezeigt.
  final double size;

  /// Angezogene Outfit-Teile (AP8, AK30).
  final Set<OutfitTeil> outfits;

  /// Fester Semantics-Text; `null` → automatisch aus Charakter und Outfits
  /// („Dein Charakter mit Hut“) – so bleibt angelegte Kleidung auch für
  /// Tests auffindbar.
  final String? semanticLabel;

  static const String _pfad = 'assets/images/charakter';

  /// Größe der Ebenen-Dateien in Pixeln (alle deckungsgleich, Generator
  /// `docs/design/kind_layers.py`): die Obergrenze der Dekodierung.
  static const Bildgroesse ebenenGroesse = (breite: 600, hoehe: 840);

  /// Innenmaße des Ebenen-Rahmens in dp, bevor die [FittedBox] ihn auf
  /// [size] bringt (die Höhe 420 ist die begrenzende Seite der quadratischen
  /// Vorschau, die Breite 300 steht im Seitenverhältnis 5 : 7 der Ebenen).
  static const double _rahmenBreite = 300;
  static const double _rahmenHoehe = 420;

  /// Höhe der Ebenen auf dem Bildschirm in dp: Die FittedBox füllt [size]
  /// über die Rahmenhöhe aus, die Ebenen füllen den Rahmen vollständig.
  double get _ebenenHoehe => size;

  /// Breite der Ebenen auf dem Bildschirm in dp (im Verhältnis des Rahmens).
  double get _ebenenBreite => size * _rahmenBreite / _rahmenHoehe;

  /// Index der Palettenfarbe, die [farbe] am nächsten liegt (exakt, wenn
  /// die Farbe aus der Palette stammt).
  static int _naechster(List<Color> palette, Color farbe) {
    var bester = 0;
    var besteDistanz = double.infinity;
    for (var i = 0; i < palette.length; i++) {
      final dr = palette[i].r - farbe.r;
      final dg = palette[i].g - farbe.g;
      final db = palette[i].b - farbe.b;
      final d = dr * dr + dg * dg + db * db;
      if (d < besteDistanz) {
        besteDistanz = d;
        bester = i;
      }
    }
    return bester;
  }

  Widget _ebene(BuildContext context, String name) => Positioned.fill(
    child: anzeigeBild(
      context,
      '$_pfad/$name.png',
      breite: _ebenenBreite,
      hoehe: _ebenenHoehe,
      fit: BoxFit.fill,
      original: ebenenGroesse,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final label =
        semanticLabel ??
        (outfits.isEmpty
            ? 'Dein Charakter'
            : 'Dein Charakter mit ${outfits.map((t) => t.label).join(', ')}');
    final haar = _naechster(haarfarben, character.haarfarbe);
    final anzug = _naechster(anzugfarben, character.anzugfarbe);
    final frisur = character.frisur.name;
    return Semantics(
      label: label,
      child: SizedBox.square(
        dimension: size,
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: _rahmenBreite,
            height: _rahmenHoehe,
            child: Stack(
              children: [
                if (character.frisur != Frisur.kurz)
                  _ebene(context, 'hinten_${frisur}_$haar'),
                _ebene(context, 'koerper_$anzug'),
                if (character.frisur == Frisur.zipfel)
                  _ebene(context, 'knoepfe_$anzug'),
                _ebene(context, 'kopf_${character.gesichtsform.name}'),
                _ebene(context, 'vorn_${frisur}_$haar'),
                _ebene(context, 'gesicht'),
                if (outfits.contains(OutfitTeil.brille))
                  _ebene(context, 'brille'),
                if (outfits.contains(OutfitTeil.kappe))
                  _ebene(context, 'kappe'),
                if (outfits.contains(OutfitTeil.hut)) _ebene(context, 'hut'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
