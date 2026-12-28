import 'package:material_ui/material_ui.dart';

import '../../../core/services/sound.dart';
import '../../../core/services/speech.dart';
import '../../../core/state/game_state.dart';
import '../../routes.dart';
import '../../widgets/alters_dialog.dart';
import '../../widgets/scene_background.dart';

/// Start-Screen ohne Alter (Issue „Sechs neue Welten …“, AP2, R6): Ein
/// vorhandener Spielstand, der noch kein Alter kennt (Altstand vor diesem
/// Issue oder abgebrochene Charaktererstellung), fragt das Alter beim Start
/// – genau einmal, denn mit der Wahl ist es gespeichert und der nächste Start
/// landet direkt in der Spielwelt.
///
/// Der Screen zeigt denselben [AltersDialog] wie die Charaktererstellung
/// (Kosmo fragt per Sprachausgabe, fünf Zahlenknöpfe, kein Textfeld, nicht
/// wegklickbar). Die Wahl speichert [GameState.alterSetzen] sofort; „Los
/// geht's!“ fliegt in die Spielwelt.
class AltersAbfrageScreen extends StatelessWidget {
  const AltersAbfrageScreen({
    super.key,
    required this.stand,
    this.sound,
    this.sprache,
  });

  /// Der geladene Spielstand (ohne Alter).
  final GameState stand;

  /// Sound für den Klick; `null` → aus dem ServiceScope.
  final SoundService? sound;

  /// Sprachausgabe für Kosmo; `null` → aus dem ServiceScope.
  final SpeechService? sprache;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('alters_abfrage_screen'),
      body: SceneBackground(
        child: AltersDialog(
          sprache: sprache,
          sound: sound,
          onGewaehlt: stand.alterSetzen,
          beiFertig: (_) =>
              Navigator.of(context).pushReplacementNamed(MrRoutes.welt),
        ),
      ),
    );
  }
}
