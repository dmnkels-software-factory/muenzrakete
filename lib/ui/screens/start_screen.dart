import 'package:material_ui/material_ui.dart';

import '../../core/services/sound.dart';
import '../../core/state/character.dart';
import '../../core/state/game_state.dart';
import '../routes.dart';
import '../theme.dart';
import '../widgets/alters_dialog.dart';
import '../widgets/rocket.dart';
import '../widgets/scene_background.dart';
import '../widgets/spiel_geruest.dart';
import '../widgets/symbol_bild.dart';
import 'character_creation/character_creation.dart';

/// Start-Screen der App (AK4) und gleichzeitig erster Anlaufpunkt der
/// Charaktererstellung (AK5–AK7).
///
/// Ohne Spielstand zeigt der Screen direkt die Gestaltung: Live-Vorschau,
/// Auswahl-Chips (Frisur, Gesicht) und Farbpaletten – bestätigt wird mit dem großen
/// Raketen-Start-Button, der vorher noch das Alter abfragt (Issue „Sechs neue
/// Welten …“, AP2: Kosmo fragt per Antippen, 6–10, ohne Tastatur –
/// [zeigeAltersDialog]), dann den Spielstand anlegt und in die Spielwelt
/// startet. Mit vorhandenem Spielstand begrüßt der Screen nur noch kurz.
///
/// Handy-Querformat (Issue „Startbildschirm: ‚Los geht's!‘ verdeckt die
/// Begrüßung“, AP1): Unter der Kompaktschwelle des Gerüsts (verfügbare Höhe
/// unter 480 dp) zeigt die Begrüßung kleinere Raketen (96 statt 180 dp, Kopf-
/// Rakete 48 statt 74 dp) und 8 statt 24 dp Abstand; die Column aus Rakete und
/// Begrüßung sitzt in einer `FittedBox(scaleDown)`, die größere Systemschrift
/// oder noch kleinere Höhen auffängt. Der Startknopf bleibt außerhalb der
/// FittedBox – seine Trefferfläche wird nie mitskaliert. Auf Tablets (ab
/// 480 dp) bleibt das Layout unverändert.
class StartScreen extends StatefulWidget {
  const StartScreen({super.key, required this.sound, this.beimStart});

  final SoundService sound;

  /// Optionaler Hook für Tests und spätere Navigation-Erweiterungen.
  final VoidCallback? beimStart;

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> {
  /// Der entworfene Charakter – noch nicht gespeichert, nur Vorschau.
  Character _entwurf = const Character();

  Future<void> _start() async {
    final stand = ZustandScope.of(context);
    widget.sound.play(SoundEffekt.klick);
    if (stand.character == null) {
      // Erst das Alter (Issue „Sechs neue Welten …“, AP2, R6): Kosmo fragt es
      // per Antippen ab, ohne Tastatur; die Wahl speichert sofort. Ohne Wahl
      // (nicht wegklickbar, nur bei Abbruch) bleibt alles wie zuvor.
      final alter = await zeigeAltersDialog(
        context,
        onGewaehlt: stand.alterSetzen,
      );
      if (!mounted || alter == null) return;
      // Bestätigen legt den Spielstand an (AK7) …
      await stand.charakterErstellen(_entwurf);
    }
    widget.beimStart?.call();
    if (!mounted) return;
    // … und startet in die Spielwelt.
    await Navigator.of(context).pushNamed(MrRoutes.welt);
  }

  @override
  Widget build(BuildContext context) {
    final stand = ZustandScope.maybeOf(context);
    final erstellung = stand?.character == null;
    // Kompaktes Phone-Querformat (Issue „Startbildschirm: ‚Los geht's!‘
    // verdeckt die Begrüßung“, AP1): derselbe Breakpoint wie das Gerüst der
    // Spiel-Screens (verfügbare Höhe nach Safe Area unter 480 dp). Der
    // Start-Screen hängt nicht im SpielGerüst, deshalb kommt die Schwelle aus
    // dem Bildschirm (wie `world_screen.dart` und die Level-Feier).
    final kompakt = istSpielGeruestKompaktAuf(context);

    return Scaffold(
      body: SceneBackground(
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Rakete(size: kompakt ? 48 : 74, mitFlamme: false),
                  const SizedBox(width: 14),
                  Text(
                    'MünzRakete',
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Center(
                  child: erstellung
                      ? CharacterCreationPanel(
                          entwurf: _entwurf,
                          onGeaendert: (entwurf) =>
                              setState(() => _entwurf = entwurf),
                          sound: widget.sound,
                        )
                      // Passt Rakete plus Begrüßung nicht in die Höhe, skaliert
                      // die FittedBox beides gemeinsam herunter (Tablet: Skalierung
                      // 1, das Bild bleibt pixelgleich); der Startknopf unten
                      // gehört nicht dazu.
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Rakete(size: kompakt ? 96 : 180),
                              // Tablet 24 dp statt 10 dp (UI-Überholung 2, Teil 2
                              // – AP9): Die geneigte Rakete ragt mit ihrem
                              // gedrehten Bildrand rund 13 dp über ihren
                              // 180-dp-Kasten hinaus – bei 10 dp Abstand schnitt
                              // sie den Begrüßungstext an. Jetzt bleiben rund
                              // 11 dp Luft bis zum Bildrand, zur Flammenspitze
                              // mehr. Kompakt 8 dp (Issue AP1).
                              SizedBox(
                                height: kompakt
                                    ? AppSpacing.s8
                                    : AppSpacing.s24,
                              ),
                              Text(
                                'Schön, dass du wieder da bist!',
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.text,
                                    ),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Semantics(
                  button: true,
                  label: erstellung ? 'Fertig! Los geht\'s' : 'Los geht\'s',
                  child: ElevatedButton.icon(
                    key: const Key('start_button'),
                    onPressed: _start,
                    icon: const SymbolBild(Symbol.rakete, groesse: 40),
                    label: Text(
                      erstellung ? 'Fertig – los geht\'s!' : 'Los geht\'s!',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
