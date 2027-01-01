import 'package:material_ui/material_ui.dart';

import '../../../../core/registry/modules.dart';
import '../../../theme.dart';
import 'einkaufswagen_screen.dart';
import 'rucksack_screen.dart';

/// Die drei Orte des Brauchwas (Welt 3; Issue „Sechs neue Welten mit 18
/// Minispielen“, AP4 bis AP6) in der Reihenfolge des Welt-Katalogs: Rucksack
/// packen (AP4) und Einkaufswagen (AP5) sind spielbar; Kosmo hat Hunger kommt
/// mit AP6 und steht bis dahin als geschlossene Kachel im Raster.
///
/// Die Liste liegt in einer eigenen Datei, damit die Registry sie ohne Kreis
/// zwischen den Spiel-Dateien importiert (`place_registry.dart`).
const List<Place> brauchwasOrte = [
  RucksackOrt(),
  EinkaufswagenOrt(),
  KosmoHungerNochZuOrt(),
];

/// Der Ort „Kosmo hat Hunger“ (AP6) als geschlossene Kachel: sichtbar, mit
/// Schloss; Kosmo sagt beim Antippen, dass hier noch zu ist.
class KosmoHungerNochZuOrt extends Place {
  const KosmoHungerNochZuOrt();

  @override
  String get id => 'kosmoHunger';

  @override
  String get name => 'Kosmo hat Hunger';

  @override
  String get unterzeile => 'Brot oder Bonbon?';

  /// Kosmo mit einem Apfel – ohne Lesen erkennbar.
  @override
  Widget get pictogram => const Row(
    key: Key('kosmoHunger_piktogramm'),
    mainAxisSize: MainAxisSize.min,
    children: [
      Image(
        image: AssetImage('assets/images/kosmo.png'),
        width: 88,
        height: 88,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
      ),
      SizedBox(width: AppSpacing.s4),
      Image(
        image: AssetImage('assets/images/apfel.png'),
        width: 64,
        height: 64,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
      ),
    ],
  );

  @override
  bool get nochZu => true;

  @override
  Widget buildScreen(BuildContext context) => const SizedBox.shrink();
}
