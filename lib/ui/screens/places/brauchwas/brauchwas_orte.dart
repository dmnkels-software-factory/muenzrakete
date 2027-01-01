import '../../../../core/registry/modules.dart';
import 'einkaufswagen_screen.dart';
import 'kosmo_hunger_screen.dart';
import 'rucksack_screen.dart';

/// Die drei Orte des Brauchwas (Welt 3; Issue „Sechs neue Welten mit 18
/// Minispielen“, AP4 bis AP6) in der Reihenfolge des Welt-Katalogs: Rucksack
/// packen (AP4), Einkaufswagen (AP5) und Kosmo hat Hunger (AP6) sind
/// spielbar – der Brauchwas ist vollständig.
///
/// Die Liste liegt in einer eigenen Datei, damit die Registry sie ohne Kreis
/// zwischen den Spiel-Dateien importiert (`place_registry.dart`).
const List<Place> brauchwasOrte = [
  RucksackOrt(),
  EinkaufswagenOrt(),
  KosmoHungerOrt(),
];
