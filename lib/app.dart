import 'package:material_ui/material_ui.dart';

import 'core/registry/minigame_registry.dart';
import 'core/registry/place_registry.dart';
import 'core/services/persistence.dart';
import 'core/services/schaltbar.dart';
import 'core/services/service_scope.dart';
import 'core/services/speech.dart';
import 'core/services/sound.dart';
import 'core/services/vollbild.dart';
import 'core/state/game_state.dart';
import 'ui/routes.dart';
import 'ui/screens/alters_abfrage/alters_abfrage_screen.dart';
import 'ui/screens/ankleide/ankleide_screen.dart';
import 'ui/screens/eltern/eltern_screen.dart';
import 'ui/screens/eltern/sperre_screen.dart';
import 'ui/screens/start_screen.dart';
import 'ui/screens/world/world_screen.dart';
import 'ui/theme.dart';
import 'ui/widgets/rocket.dart';
import 'ui/widgets/scene_background.dart';

/// Wurzel-Widget von MünzRakete.
///
/// Die Services sind absichtlich Konstruktor-Argumente: Die Abnahmetests
/// (test/abnahme) injizieren Fakes und weisen so Sprachausgabe und Sound
/// nach, ohne ein echtes Gerät zu brauchen.
///
/// Ton- und Sprach-Schalter (Issue „Eltern-Bereich mit Erwachsenen-Sperre,
/// Ton-Schalter und Alter fehlt“, AP2): Die App gibt die Dienste nirgends
/// direkt weiter, sondern über [SchaltbarerSoundService] und
/// [SchaltbarerSpeechService] – im ServiceScope, in den Routen und in der
/// Altersabfrage. Steht im geladenen Spielstand `soundAn`/`spracheAn` auf
/// „aus“ (Eltern-Seite), spielen `play`/`speak` nichts; `stop` bleibt
/// wirksam. Der übergebene Fake (bzw. der echte Dienst) bleibt die innere
/// Instanz und zeichnet weiterhin jeden wirklich ausgeführten Aufruf auf.
///
/// Beim Start wird der Spielstand geladen (Anforderung 1): Ohne Spielstand
/// beginnt die App auf dem Start-Screen mit der Charaktererstellung, mit
/// vorhandenem Spielstand direkt in der Spielwelt.
///
/// Altersabfrage (Issue „Sechs neue Welten …“, AP2, R6): Ein Spielstand ohne
/// Alter – Altstand von vor diesem Issue – fragt das Alter beim Start genau
/// einmal ([AltersAbfrageScreen]); mit der Wahl ist es gespeichert und der
/// nächste Start landet direkt in der Spielwelt. Bei der Charaktererstellung
/// fragt der Start-Screen („Fertig – los geht's!“).
///
/// Neustart-Simulation (AK32, AP9): Erhöht der Aufrufer [MuenzRaketeApp.sitzung]
/// – oder tauscht die Persistenz aus –, verwirft die App den geladenen
/// Spielstand und liest ihn neu aus der Persistenz. Der komplette Widget-Baum
/// (inklusive Navigation) wird dafür neu aufgebaut, exakt wie beim Öffnen der
/// App nach einem Neustart auf dem Gerät: Ohne Spielstand landet das Kind in
/// der Charaktererstellung, mit Spielstand direkt in der Spielwelt.
///
/// Vollbild (Issue „Statusleiste und Benachrichtigungen bleiben im Spiel
/// sichtbar“, AP2): Das Wurzel-Widget beobachtet den App-Lebenszyklus
/// ([WidgetsBindingObserver], angemeldet in `initState`, abgemeldet in
/// `dispose`) und setzt bei jeder Rückkehr in den Vordergrund
/// (`AppLifecycleState.resumed`) den immersiven Modus erneut
/// (`vollbildAktivieren()`): Android zeigt Status- und Navigationsleiste beim
/// Hintergrundwechsel wieder, die App holt sie damit sofort zurück. Das
/// Layout bleibt unverändert – die `SafeArea`-Widgets der Screens sorgen
/// weiter dafür, dass nichts unter Kamera-Ausschnitt oder Gestenleiste rutscht.
class MuenzRaketeApp extends StatefulWidget {
  MuenzRaketeApp({
    super.key,
    SpeechService? sprache,
    SoundService? sound,
    PersistenceService? persistenz,
    this.sitzung = 0,
  }) : sprache = sprache ?? FakeSpeechService(),
       sound = sound ?? FakeSoundService(),
       persistenz = persistenz ?? InMemoryPersistence();

  final SpeechService sprache;
  final SoundService sound;
  final PersistenceService persistenz;

  /// Nummer der App-Sitzung. Jede Änderung wirkt wie ein App-Neustart:
  /// Der Spielstand wird neu aus der Persistenz geladen (AK32) – so lassen
  /// sich Neustarts in Widget-Tests simulieren, ohne die App-Instanz (und
  /// damit den Element-Baum) austauschen zu müssen.
  final int sitzung;

  @override
  State<MuenzRaketeApp> createState() => _MuenzRaketeAppState();

  /// Start-Route für [stand] (Anforderung 1, AP2): ohne Spielstand die
  /// Erstellung, bei Spielstand ohne Alter die einmalige Altersabfrage,
  /// sonst die Spielwelt.
  static String startRouteFuer(GameState stand) {
    if (!stand.spielstandVorhanden) return MrRoutes.start;
    if (stand.alter == null) return MrRoutes.altersAbfrage;
    return MrRoutes.welt;
  }
}

class _MuenzRaketeAppState extends State<MuenzRaketeApp>
    with WidgetsBindingObserver {
  GameState? _spielstand;

  /// Sound- und Sprachdienst hinter dem Ton- bzw. Sprach-Schalter (Issue
  /// „Eltern-Bereich …“, AP2): Sie umhüllen die übergebenen Dienste und
  /// lesen bei jedem Aufruf den **gerade geladenen** Spielstand
  /// ([_toeneAn], [_spracheAn]) – nach der Neustart-Simulation gilt damit
  /// der neu geladene Stand. Die Instanzen bleiben über Neuladen hinweg
  /// dieselben (der ServiceScope benachrichtigt nur bei einem neuen
  /// Dienst); tauscht der Aufrufer einen Dienst aus, entsteht ein neuer
  /// Wrapper um ihn ([didUpdateWidget]).
  late SchaltbarerSoundService _sound = SchaltbarerSoundService(
    widget.sound,
    an: _toeneAn,
  );
  late SchaltbarerSpeechService _sprach = SchaltbarerSpeechService(
    widget.sprache,
    an: _spracheAn,
  );

  /// Spielen die Töne gerade? Ohne geladenen Stand (Ladebildschirm): ja.
  bool _toeneAn() => _spielstand?.soundAn ?? true;

  /// Läuft die Sprachausgabe gerade? Ohne geladenen Stand: ja.
  bool _spracheAn() => _spielstand?.spracheAn ?? true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _laden();
  }

  /// Vollbild nach Hintergrundwechsel (AP2): Nur die Rückkehr in den
  /// Vordergrund setzt den Modus erneut – beim Weggehen (inactive, paused)
  /// wird nichts gesendet. Bewusst ohne `await`: Der Rückruf ist synchron,
  /// der Aufruf erreicht den Platform-Kanal sofort; ein Fehler daraus bliebe
  /// als unbehandelter Fehler sichtbar (kein try/catch, siehe `vollbild.dart`).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) vollbildAktivieren();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didUpdateWidget(MuenzRaketeApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sound != widget.sound) {
      _sound = SchaltbarerSoundService(widget.sound, an: _toeneAn);
    }
    if (oldWidget.sprache != widget.sprache) {
      _sprach = SchaltbarerSpeechService(widget.sprache, an: _spracheAn);
    }
    // Neustart-Simulation (AK32): neue Sitzung oder neuer Speicherort lädt
    // den Spielstand neu – wie ein App-Neustart auf dem Gerät.
    if (oldWidget.sitzung != widget.sitzung ||
        oldWidget.persistenz != widget.persistenz) {
      _neuLaden();
    }
  }

  Future<void> _laden() async {
    final stand = await GameState.laden(widget.persistenz);
    if (mounted) setState(() => _spielstand = stand);
  }

  /// Wirft den geladenen Stand weg und lädt ihn neu: Der Lade-Bildschirm
  /// ersetzt kurz den ganzen Baum, danach baut die App mit dem geladenen
  /// Stand komplett neu auf (frische Navigation, Anforderung 1).
  Future<void> _neuLaden() async {
    if (!mounted) return;
    setState(() => _spielstand = null);
    await _laden();
  }

  @override
  Widget build(BuildContext context) {
    // Solange der Spielstand lädt, sieht das Kind die Rakete auf der Wiese.
    final stand = _spielstand;
    if (stand == null) {
      return MaterialApp(
        title: 'MünzRakete',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: Scaffold(
          body: SceneBackground(
            child: Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.9, end: 1.05),
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOutBack,
                builder: (context, skalierung, kind) =>
                    Transform.scale(scale: skalierung, child: kind),
                child: const Rakete(size: 160),
              ),
            ),
          ),
        ),
      );
    }

    // Services (Sprachausgabe, Sound) für den ganzen Baum: Screens, Orte und
    // Minispiele holen sie sich über den ServiceScope, statt Parameter durch
    // alle Schichten zu reichen (AP4). Seit AP2 liegen die Schalter-Wrapper
    // darin – „Töne aus“/„Sprachausgabe aus“ aus der Eltern-Seite gilt damit
    // für jeden Aufruf im Baum.
    return ServiceScope(
      sprache: _sprach,
      sound: _sound,
      child: ZustandScope(
        spielstand: stand,
        child: MaterialApp(
          // Jeder frisch geladene Stand (Neustart / _neuLaden) bekommt einen
          // frischen Navigator, damit initialRoute auch dann ausgewertet wird,
          // wenn das Neuladen vor dem Ladebildschirm-Frame abschließt.
          key: ValueKey(stand),
          title: 'MünzRakete',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(),
          // Anforderung 1: ohne Spielstand in die Erstellung, mit Spielstand
          // direkt in die Spielwelt – außer das Alter fehlt noch (AP2, R6):
          // dann zuerst die einmalige Abfrage.
          initialRoute: MuenzRaketeApp.startRouteFuer(stand),
          onGenerateRoute: (settings) => _routeFuer(settings, stand),
        ),
      ),
    );
  }

  Route<dynamic> _routeFuer(RouteSettings settings, GameState stand) {
    final name = settings.name;

    // Einmalige Altersabfrage (AP2, R6): nur der Start kennt sie – navigiert
    // wird von hier aus in die Spielwelt, nie zurück.
    if (name == MrRoutes.altersAbfrage) {
      return _fade(
        AltersAbfrageScreen(stand: stand, sound: _sound, sprache: _sprach),
        settings,
      );
    }

    // Ort-Screens entstehen aus der Registry (AK10): `/ort/<id>` öffnet den
    // angemeldeten Ort, eine unbekannte ID landet in der Spielwelt.
    if (name != null && name.startsWith(MrRoutes.ortPraefix)) {
      final id = name.substring(MrRoutes.ortPraefix.length);
      final ort = placeRegistry.finde(id);
      if (ort != null) {
        return _fade(Builder(builder: ort.buildScreen), settings);
      }
      return _fade(WorldScreen(sound: _sound, sprache: _sprach), settings);
    }

    // Minispiel-Screens ebenfalls aus der Registry (AP5): `/spiel/<id>` öffnet
    // das angemeldete Minispiel, eine unbekannte ID landet in der Spielwelt.
    if (name != null && name.startsWith(MrRoutes.spielPraefix)) {
      final id = name.substring(MrRoutes.spielPraefix.length);
      final spiel = minigameRegistry.finde(id);
      if (spiel != null) {
        return _fade(Builder(builder: spiel.buildScreen), settings);
      }
      return _fade(WorldScreen(sound: _sound, sprache: _sprach), settings);
    }

    switch (name) {
      case MrRoutes.welt:
        return _fade(WorldScreen(sound: _sound, sprache: _sprach), settings);
      case MrRoutes.ankleide:
        return _fade(const AnkleideScreen(), settings);
      // Eltern-Bereich (Issue „Eltern-Bereich mit Erwachsenen-Sperre …“, AP1):
      // die Sperre liegt über der Spielwelt, die richtige Lösung ersetzt sie
      // durch die Eltern-Seite – „Zurück“ dort führt nicht erneut zur Sperre.
      // Seit AP2 bekommt die Eltern-Seite auch den Sprachdienst: Beim
      // Ausschalten der Sprachausgabe beendet sie eine laufende Ausgabe.
      case MrRoutes.elternSperre:
        return _fade(SperreScreen(sound: _sound), settings);
      case MrRoutes.elternBereich:
        return _fade(ElternScreen(sound: _sound, sprache: _sprach), settings);
      case MrRoutes.start:
      default:
        return _fade(StartScreen(sound: _sound), settings);
    }
  }

  /// Sanfter Übergang zwischen Screens (Entwurf UI-Überholung: Fade 200 ms,
  /// easeOutCubic).
  PageRouteBuilder<dynamic> _fade(Widget screen, RouteSettings settings) {
    return PageRouteBuilder<dynamic>(
      settings: settings,
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (context, animation, secondary) => screen,
      transitionsBuilder: (context, animation, secondary, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(opacity: curved, child: child);
      },
    );
  }
}
