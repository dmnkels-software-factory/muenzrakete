import 'package:material_ui/material_ui.dart';

import '../../../../core/registry/minigame_registry.dart';
import '../../../../core/registry/modules.dart';
import '../../../../core/welten/welt1_orte.dart';
import '../../../theme.dart';
import '../../../widgets/companion.dart';
import '../../../widgets/minigame_karte.dart';
import '../../minigames/einkaufsladen/einkaufsladen_bezahlen.dart';
import '../ort_rahmen.dart';

/// Ort „Einkaufsladen“ (AK8): Marktstand mit Markise, Theke, Waren und
/// Preisschildern mit Münz-Piktogramm (Entwurf Abschnitt 4) – und die große
/// Startkarte des Bezahl-Minispiels (AP6, aus der Minigame-Registry).
class EinkaufsladenOrt extends Place {
  const EinkaufsladenOrt();

  @override
  String get id => Welt1Orte.einkaufsladen;

  @override
  String get name => 'Einkaufsladen';

  @override
  String get unterzeile => 'Bezahlen lernen';

  @override
  Widget get pictogram => const LadenSzene(breite: 168);

  @override
  Widget buildScreen(BuildContext context) {
    // Der Einstieg entsteht aus der Registry: Ist das Minispiel nicht
    // angemeldet, fehlt die Karte – der Ort selbst läuft weiter (Anf. 4).
    final spiel = minigameRegistry.finde(EinkaufsladenBezahlen.idWert);
    return OrtRahmen(
      ort: const EinkaufsladenOrt(),
      szene: const LadenSzene(breite: 620),
      kosmoText: KosmoTexte.einkaufsladen,
      aktion: spiel == null
          ? null
          : MinigameKarte(
              key: const Key('einkaufsladen_minigame_karte'),
              minigame: spiel,
            ),
    );
  }
}

/// Marktstand-Szene als Bild (`assets/images/laden.png`) – als große Szene
/// und als Piktogramm dieselbe Zeichnung. Im Regal und auf der Theke liegen
/// dieselben Waren wie im Minispiel (Apfel, Malbuch, Ball); die Kasse zeigt
/// einen Preis.
class LadenSzene extends StatelessWidget {
  const LadenSzene({super.key, this.breite = 640});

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
          height: breite * 0.59,
          child: Image.asset(
            'assets/images/laden.png',
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
          ),
        ),
      ),
    );
  }
}
