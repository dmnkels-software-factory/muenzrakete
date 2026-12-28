import 'package:material_ui/material_ui.dart';

import '../../core/registry/modules.dart';
import '../../core/services/service_scope.dart';
import '../../core/services/sound.dart';
import '../routes.dart';
import '../theme.dart';
import 'symbol_bild.dart';

/// Auswahl-Karte eines Minispiels innerhalb eines Orts (AP5; Gestalt nach
/// UI-Überholung AP2, Entwurf Abschnitt 4 „Minispiele: Auswahl als
/// Kartenliste“).
///
/// Die Karte ist mindestens 96 dp hoch und zeigt alles, was ein Kind ohne
/// Lesekenntnisse braucht: das Vorschaubild (Piktogramm des Minispiels) in
/// der Bereichsfarbe Blau, den Namen und die Schwierigkeit als Sterne.
/// Antippen startet einen Klick-Sound und öffnet die Route `/spiel/<id>`;
/// der Ort selbst bleibt unangetastet (Anforderung 4: Minispiele ergänzbar).
class MinigameKarte extends StatelessWidget {
  const MinigameKarte({
    super.key,
    required this.minigame,
    this.kompakt = false,
  });

  final Minigame minigame;

  /// Kompakte 56-dp-Variante (z. B. für die Kopfzeile der Bank im
  /// Phone-Querformat, UI-Überholung 2, Teil 3 – AP3); `false` behält die
  /// reguläre 96-dp-Karte unverändert bei.
  final bool kompakt;

  void _starten(BuildContext context) {
    ServiceScope.maybeOf(context)?.sound.play(SoundEffekt.klick);
    Navigator.of(context).pushNamed(MrRoutes.spiel(minigame.id));
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.all(
      Radius.circular(kompakt ? AppRadius.button : AppRadius.karte),
    );
    return Semantics(
      button: true,
      label:
          'Minispiel ${minigame.name} starten, Schwierigkeit ${minigame.schwierigkeit} von 3 Sternen',
      child: DecoratedBox(
        // Stabile Key-Konvention seit AP5 (`spiel_karte_<id>`) – die Tests
        // der Abnahme finden die Karte darüber.
        key: Key('spiel_karte_${minigame.id}'),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(AppColors.blau, Colors.white, 0.22)!,
              AppColors.blau,
            ],
          ),
          borderRadius: radius,
          boxShadow: AppShadows.karte,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _starten(context),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: kompakt ? AppTouch.comfort : 0,
              ),
              child: Padding(
                padding: kompakt
                    ? const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s12,
                        vertical: AppSpacing.s4,
                      )
                    : const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s16,
                        vertical: AppSpacing.s12,
                      ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _vorschau(),
                    SizedBox(width: kompakt ? AppSpacing.s8 : AppSpacing.s12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          minigame.name,
                          style: kompakt
                              ? AppText.hinweisLeiste.copyWith(
                                  fontWeight: FontWeight.w800,
                                )
                              : AppText.karte,
                        ),
                        SizedBox(height: kompakt ? 2 : AppSpacing.s4),
                        _sterne(),
                      ],
                    ),
                    SizedBox(width: kompakt ? AppSpacing.s8 : AppSpacing.s12),
                    SymbolBild(Symbol.play, groesse: kompakt ? 32 : 48),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Vorschaubild in getönter Fläche der Bereichsfarbe Minispiele (Blau).
  Widget _vorschau() {
    final kasten = kompakt ? 40.0 : 72.0;
    final innen = kompakt ? 32.0 : 56.0;
    return Container(
      width: kasten,
      height: kasten,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.24),
        borderRadius: BorderRadius.all(
          Radius.circular(kompakt ? AppRadius.chip : AppRadius.button),
        ),
      ),
      alignment: Alignment.center,
      child: SizedBox(
        width: innen,
        height: innen,
        child: FittedBox(fit: BoxFit.scaleDown, child: minigame.pictogram),
      ),
    );
  }

  /// Schwierigkeit als 1–3 Sterne (Text ist zusätzlich da, nie alleiniges
  /// Signal): erreichte Sterne golden, die übrigen als leerer Stern in der
  /// Platzhalter-Dämpfung (0,35).
  Widget _sterne() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 3; i++)
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.s4),
            child: SymbolBild(
              i <= minigame.schwierigkeit ? Symbol.stern : Symbol.sternLeer,
              groesse: kompakt ? 14 : 22,
              gedaempft: i > minigame.schwierigkeit,
            ),
          ),
      ],
    );
  }
}
