import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app.dart';
import 'core/services/asset_sound.dart';
import 'core/services/persistence.dart';
import 'core/services/tts_speech.dart';
import 'core/services/vollbild.dart';
import 'fehlerberichte.dart';

/// Einstieg der App: Spielstand laden und Erstellung oder Spielwelt zeigen
/// (Anforderung 1). Produktiv wird der Spielstand als JSON-Datei im
/// Application-Support-Verzeichnis des Geräts gespeichert (DateiPersistenz),
/// die Sprachausgabe läuft über das Android-System-TTS (TtsSpeechService,
/// ohne Google-Dienste) und die Soundeffekte kommen aus den APK-Assets
/// (AssetSoundService).
///
/// Vollbild (Issue „Statusleiste und Benachrichtigungen bleiben im Spiel
/// sichtbar“): Direkt nach der Ausrichtung und vor `runApp` aktiviert
/// `vollbildAktivieren()` den immersiven Modus – Status- und
/// Navigationsleiste sind damit weg, bevor der erste Screen erscheint.
///
/// Fehlerberichte: Schlüssel und Umgebung kommen nur aus dem Bau
/// (`--dart-define`, gesetzt von den Bau-Befehlen der Factory). Beginnt der
/// Schlüssel nicht mit einer HTTPS-Adresse (leer, Tests, lokale Bauten),
/// startet die App genau wie bisher ohne Fehlerdienst – siehe
/// `fehlerberichte.dart`.
Future<void> main() async {
  const dsn = String.fromEnvironment('FEHLERBERICHTE_DSN');
  const umgebung = String.fromEnvironment(
    'FEHLERBERICHTE_UMGEBUNG',
    defaultValue: 'test',
  );

  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await vollbildAktivieren();
  await starteApp(
    dsn: dsn,
    umgebung: umgebung,
    appStarten: () => runApp(
      MuenzRaketeApp(
        persistenz: DateiPersistenz(),
        sprache: TtsSpeechService(),
        sound: AssetSoundService(),
      ),
    ),
  );
}
