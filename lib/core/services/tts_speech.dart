import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../fehlerberichte.dart';
import 'kosmo_audio_index.g.dart';
import 'speech.dart';

/// Sprachausgabe über das Android-System-TTS (AP4, AK12).
///
/// `flutter_tts` nutzt die TTS-Engine des Systems – auf Fire OS die
/// mitgelieferte Engine, es werden also **keine Google-Dienste und kein
/// Internet** gebraucht (Anforderung 6). Ist keine Engine oder keine deutsche
/// Stimme vorhanden, bleibt `verfuegbar` false: Die App läuft dann stumm
/// weiter, alle Anweisungen stehen weiterhin als Piktogramm und Text bereit.
///
/// Kein Fehler der Sprachausgabe darf das Spiel abbrechen lassen – jede
/// Fangstelle hier läuft bewusst weiter und meldet den Fehler an den
/// Fehlerdienst (`meldeFehler`, No-op ohne Bauschlüssel).
class TtsSpeechService implements SpeechService {
  TtsSpeechService({this.rate = 0.46, this.pitch = 1.1, this.dateien = kosmoAudioDateien}) {
    _bereit = _initialisieren();
  }

  final FlutterTts _tts = FlutterTts();

  /// Vorgerenderte Kosmo-Sätze (MP3 in assets/audio/kosmo/): Text -> Asset-Pfad.
  /// Diese laufen über den Player, alles andere über die Systemstimme.
  final Map<String, String> dateien;

  /// Player für die Sprachdateien. Erst beim ersten vorgerenderten Satz
  /// angelegt, damit Tests und Geräte ohne Audio-Plugin unberührt bleiben.
  AudioPlayer? _kosmo;

  /// Sprechtempo und Tonhöhe: etwas langsamer und etwas höher – gut
  /// verständlich für Grundschulkinder.
  final double rate;
  final double pitch;

  /// Abgeschlossene Initialisierung; `speak` wartet darauf, damit beim
  /// allerersten Hinweis der App nichts verloren geht.
  late final Future<void> _bereit;

  bool _verfuegbar = false;

  @override
  bool get verfuegbar => _verfuegbar;

  Future<void> _initialisieren() async {
    try {
      await _tts.setLanguage('de-DE');
      await _tts.setSpeechRate(rate);
      await _tts.setPitch(pitch);
      // Antworte je nach Plattform `true`, `"1"` oder `1` – alles gilt als
      // verfügbar.
      _verfuegbar = _wahr(await _tts.isLanguageAvailable('de-DE'));
    } catch (e, st) {
      // Keine TTS-Engine (oder Kanal fehlt im Test): Piktogramme + Text
      // übernehmen die Anleitung (Anforderung 6).
      _verfuegbar = false;
      unawaited(meldeFehler(e, stapel: st));
    }
  }

  static bool _wahr(Object? antwort) =>
      antwort == true || antwort == 1 || antwort == '1' || antwort == 'true';

  @override
  Future<void> speak(String text) async {
    try {
      await _bereit;
      // Laufende Ausgabe abbrechen, damit Hinweise sich nicht stapeln.
      await _tts.stop();
      await _kosmoStoppen();

      // Vorgerenderter Satz: direkt aus den Assets, auch ohne TTS-Engine.
      final datei = dateien[text];
      if (datei != null) {
        try {
          final player = _kosmo ??= AudioPlayer(playerId: 'kosmo');
          await player.play(AssetSource(datei));
          return;
        } catch (e, st) {
          // Player nicht verfügbar: Systemstimme übernimmt.
          unawaited(meldeFehler(e, stapel: st));
        }
      }

      if (!_verfuegbar) return;
      await _tts.speak(text);
    } catch (e, st) {
      // Sprachausgabe darf das Spiel nie abbrechen lassen.
      unawaited(meldeFehler(e, stapel: st));
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _bereit;
      await _tts.stop();
      await _kosmoStoppen();
    } catch (e, st) {
      unawaited(meldeFehler(e, stapel: st));
    }
  }

  Future<void> _kosmoStoppen() async {
    try {
      await _kosmo?.stop();
    } catch (e, st) {
      unawaited(meldeFehler(e, stapel: st));
    }
  }
}
