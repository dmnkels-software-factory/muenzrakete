import '../welten/welt_id.dart';

/// Die sieben Teile der Rakete in fester Reihenfolge (Issue „Sechs neue
/// Welten …“, R5; Annahme A1): Teil n gehört zu Welt n – hat das Kind eine
/// Welt vollständig geschafft, gehört ihr Teil der Rakete (siehe
/// `RaketenRegeln`). Gespeichert wird keines davon; es ergibt sich aus dem
/// Fortschritt.
///
/// Die Grafiken liegen unter `assets/images/rakete/`: `<datei>.png` in Farbe
/// und `<datei>_riss.png` als gestrichelte Umriss-Silhouette für ein noch
/// fehlendes Teil (Entwurf Abschnitt 5), erzeugt von `tools/gen_rakete.dart`.
enum Raketenteil {
  /// Flügel (Welt 1).
  fluegel('fluegel', 'Flügel'),

  /// Lackierung als Streifen (Wunschmond); Kosmo sagt „neue Farbe“.
  lackierung('lackierung', 'neue Farbe'),

  /// Antrieb mit Flammen (Brauchwas).
  antrieb('antrieb', 'Antrieb'),

  /// Fenster (Schnäppchen-Stern).
  fenster('fenster', 'Fenster'),

  /// Antenne auf der Spitze (Fleißstern).
  antenne('antenne', 'Antenne'),

  /// Landebeine (Zinsinsel).
  landebeine('landebeine', 'Landebeine'),

  /// Stern-Anstrich als Aufkleber (Herzstern).
  sternAnstrich('stern_anstrich', 'Stern');

  const Raketenteil(this._datei, this.anrede);

  /// Dateiname der Grafik ohne Endung.
  final String _datei;

  /// Wie Kosmo das Teil nennt („Deine Rakete bekommt Flügel!“).
  final String anrede;

  /// Grafik des Teils in Farbe (relativ zu `assets/`).
  String get assetName => 'assets/images/rakete/$_datei.png';

  /// Gestrichelte Umriss-Silhouette für ein noch fehlendes Teil.
  String get rissName => 'assets/images/rakete/${_datei}_riss.png';

  /// Die Welt, zu der das Teil gehört: Teil n für Welt n.
  WeltId get welt => WeltId.values[index];

  @override
  String toString() => 'Raketenteil($name)';
}
