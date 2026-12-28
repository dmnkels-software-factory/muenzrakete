import 'package:material_ui/material_ui.dart';

import '../../../../core/registry/minigame_registry.dart';
import '../../../../core/registry/modules.dart';
import '../../../../core/welten/welt1_orte.dart';
import '../../../theme.dart';
import '../../../widgets/companion.dart';
import '../../../widgets/minigame_karte.dart';
import '../../minigames/geldstadt/geldstadt_sortieren.dart';
import '../ort_rahmen.dart';

/// Ort „Geldstadt“ (AK8): Stadtszene mit Häusern und Münzbrunnen und die
/// große Startkarte des Sortier-Minispiels (AK13, aus der Minigame-Registry).
class GeldstadtOrt extends Place {
  const GeldstadtOrt();

  @override
  String get id => Welt1Orte.geldstadt;

  @override
  String get name => 'Geldstadt';

  @override
  String get unterzeile => 'Münzen sortieren';

  @override
  Widget get pictogram => const GeldstadtSzene(breite: 168);

  @override
  Widget buildScreen(BuildContext context) {
    // Der Einstieg entsteht aus der Registry: Ist das Minispiel nicht
    // angemeldet, fehlt die Karte – der Ort selbst läuft weiter (Anf. 4).
    final spiel = minigameRegistry.finde(GeldstadtSortieren.idWert);
    return OrtRahmen(
      ort: const GeldstadtOrt(),
      szene: const GeldstadtSzene(breite: 560),
      kosmoText: KosmoTexte.geldstadt,
      aktion: spiel == null
          ? null
          : MinigameKarte(
              key: const Key('geldstadt_minigame_karte'),
              minigame: spiel,
            ),
    );
  }
}

/// Stadtszene mit Häusern, Straße und Bank als Bild
/// (`assets/images/stadt.png`) – als große Szene und als Piktogramm
/// dieselbe Zeichnung.
class GeldstadtSzene extends StatelessWidget {
  const GeldstadtSzene({super.key, this.breite = 640});

  final double breite;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.karte),
        boxShadow: AppShadows.karte,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.karte),
        child: SizedBox(
          width: breite,
          height: breite * 0.518,
          child: Image.asset(
            'assets/images/stadt.png',
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
          ),
        ),
      ),
    );
  }
}
