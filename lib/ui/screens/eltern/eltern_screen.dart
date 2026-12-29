import 'package:material_ui/material_ui.dart';

import '../../../core/services/service_scope.dart';
import '../../../core/services/sound.dart';
import '../../../core/state/game_state.dart';
import '../../routes.dart';
import '../../theme.dart';
import '../../widgets/alters_picker.dart';
import '../../widgets/scene_background.dart';

/// Eltern-Bereich (Issue „Eltern-Bereich mit Erwachsenen-Sperre, Ton-Schalter
/// und Alter fehlt“, AP1; Entwurf Abschnitt 4): die Seite hinter der
/// Erwachsenen-Sperre. Kopfzeile mit „Zurück“ (Textknopf, kehrt zur
/// Spielwelt zurück) und Titel „Für Eltern“; darunter eine zentrierte Karte.
///
/// AP1 enthält die Karte nur den Alters-Picker („Alter des Kindes“): dieselben
/// Alterswerte wie die Pflichtabfrage ([AltersPicker], 6–10), das
/// gespeicherte Alter voreingestellt. Jeder Tipp speichert
/// ([GameState.alterSetzen]) sofort – es gibt keinen Speichern-Knopf. Die
/// Schalter „Töne“ und „Sprachausgabe“ kommen mit AP2 dazu (keine toten
/// Bedienelemente in AP1).
///
/// Das Alter lässt sich nur hier ändern – von der Spielwelt aus führt der
/// Knopf „Für Eltern“ über die Sperre auf diese Seite; der frühere
/// Charakterbogen des Kindes ist nicht mehr erreichbar.
class ElternScreen extends StatelessWidget {
  const ElternScreen({super.key, this.sound});

  /// Sound für den Tipp; `null` → aus dem ServiceScope.
  final SoundService? sound;

  /// Testschlüssel des Screens.
  static const Key schluessel = Key('eltern_screen');

  /// Testschlüssel des „Zurück“-Knopfs.
  static const Key zurueckSchluessel = Key('eltern_zurueck');

  /// Testschlüssel der Einstellungskarte.
  static const Key kartenSchluessel = Key('eltern_karte');

  /// Vorsatz der Testschlüssel des Alters-Pickers (`eltern_alters_knopf_7`).
  static const String pickerPraefix = 'eltern_';

  /// Beschriftung der Alters-Zeile.
  static const String alterLabel = 'Alter des Kindes';

  /// Größte Breite der Karte (wie die Alters-Karte des Dialogs).
  static const double karteMaxBreite = 720;

  @override
  Widget build(BuildContext context) {
    final stand = ZustandScope.maybeOf(context);
    final sound = this.sound ?? ServiceScope.maybeOf(context)?.sound;
    return Scaffold(
      key: schluessel,
      body: SceneBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    TextButton(
                      key: zurueckSchluessel,
                      onPressed: () {
                        sound?.play(SoundEffekt.klick);
                        final nav = Navigator.of(context);
                        if (nav.canPop()) {
                          nav.pop();
                        } else {
                          nav.pushReplacementNamed(MrRoutes.welt);
                        }
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.text,
                        minimumSize: const Size(AppTouch.min, AppTouch.min),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s16,
                        ),
                        textStyle: AppText.fliessFett,
                      ),
                      child: const Text('Zurück'),
                    ),
                    const SizedBox(width: AppSpacing.s16),
                    const Expanded(
                      child: Text('Für Eltern', style: AppText.titel),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s16),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: karteMaxBreite,
                      ),
                      child: DecoratedBox(
                        key: kartenSchluessel,
                        decoration: BoxDecoration(
                          color: AppColors.karte,
                          borderRadius: const BorderRadius.all(
                            Radius.circular(AppRadius.karte),
                          ),
                          border: Border.all(color: AppColors.glassRand),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.s24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                alterLabel,
                                style: AppText.karte,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: AppSpacing.s16),
                              Align(
                                alignment: Alignment.center,
                                child: AltersPicker(
                                  onGewaehlt: (alter) {
                                    sound?.play(SoundEffekt.klick);
                                    stand?.alterSetzen(alter);
                                  },
                                  gewaehlt: stand?.alter,
                                  schluesselPraefix: pickerPraefix,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
