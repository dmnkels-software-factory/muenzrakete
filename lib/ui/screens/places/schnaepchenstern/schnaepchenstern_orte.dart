import '../../../../core/registry/modules.dart';
import 'angebots_detektiv_screen.dart';
import 'packung_screen.dart';
import 'zwei_laeden_screen.dart';

/// Die drei Orte des Schnäppchen-Sterns (Welt 4; Issue „Sechs neue Welten
/// mit 18 Minispielen“, AP7 bis AP9) in der Reihenfolge des Welt-Katalogs:
/// Zwei Läden (AP7), Große oder kleine Packung (AP8) und Angebots-Detektiv
/// (AP9) sind spielbar. Schafft das Kind alle drei, schließt der
/// Schnäppchen-Stern ab und der Fleißstern wird freigeschaltet (bestehender
/// Mechanismus des Spielstands).
///
/// Die Liste liegt in einer eigenen Datei, damit die Registry sie ohne Kreis
/// zwischen den Spiel-Dateien importiert (`place_registry.dart`).
const List<Place> schnaepchenSternOrte = [
  ZweiLaedenOrt(),
  PackungOrt(),
  AngebotsDetektivOrt(),
];
