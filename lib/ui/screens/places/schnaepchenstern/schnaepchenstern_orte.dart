import '../../../../core/registry/modules.dart';
import 'noch_zu_orte.dart';
import 'packung_screen.dart';
import 'zwei_laeden_screen.dart';

/// Die drei Orte des Schnäppchen-Sterns (Welt 4; Issue „Sechs neue Welten
/// mit 18 Minispielen“, AP7 bis AP9) in der Reihenfolge des Welt-Katalogs:
/// Zwei Läden (AP7) und Große oder kleine Packung (AP8) sind spielbar; der
/// „Angebots-Detektiv“ (AP9) steht bis dahin als geschlossene Kachel
/// ([Place.nochZu]) im Raster – sichtbar und ohne Lesen unterscheidbar, Kosmo
/// sagt beim Antippen, dass hier noch zu ist.
///
/// Die Liste liegt in einer eigenen Datei, damit die Registry sie ohne Kreis
/// zwischen den Spiel-Dateien importiert (`place_registry.dart`).
const List<Place> schnaepchenSternOrte = [
  ZweiLaedenOrt(),
  PackungOrt(),
  AngebotsDetektivNochZuOrt(),
];
