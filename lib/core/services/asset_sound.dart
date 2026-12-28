import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

import '../../fehlerberichte.dart';
import 'sound.dart';

/// Spielt die Soundeffekte aus den APK-Assets ab (AP4, Anforderung 15).
///
/// Die WAV-Dateien liegen komplett in der APK (`assets/sounds/`, erzeugt von
/// `tools/gen_sounds.dart`) – kein Netzwerk, kein Streaming. Sound darf das
/// Spiel nie stören: Schlägt das Abspielen fehl (fehlende Engine, belegter
/// Ausgabekanal), läuft das Spiel einfach stumm weiter – der Fehler wird aber
/// an den Fehlerdienst gemeldet (sofern der Bau einen Schlüssel mitgibt).
///
/// Seit AP5 laufen kurze Effekte gleichzeitig: Münz-Klirren, Belohnungs-Jingle
/// und Sterne-Fanfare dürfen sich überlappen, ohne sich gegenseitig
/// abzuschneiden. Ein kleiner Rundlauf-Pool von Playern sorgt dafür, ohne je
/// zwei Effekte auf denselben Player zu schicken.
class AssetSoundService implements SoundService {
  AssetSoundService() {
    // Dateien vorab in den Cache, damit der erste Klick sofort kommt.
    _vorladen = _cacheVorladen();
  }

  /// Effekt → Asset-Pfad (relativ zum assets-Ordner).
  static const Map<SoundEffekt, String> dateien = {
    SoundEffekt.klick: 'sounds/klick.wav',
    SoundEffekt.muenze: 'sounds/muenze.wav',
    SoundEffekt.erfolg: 'sounds/erfolg.wav',
    SoundEffekt.hinweis: 'sounds/hinweis.wav',
    SoundEffekt.levelUp: 'sounds/levelup.wav',
  };

  static const int _poolGroesse = 4;

  final List<AudioPlayer> _player = List.generate(
    _poolGroesse,
    (i) => AudioPlayer(playerId: 'muenzrakete_$i'),
  );

  late final Future<void> _vorladen;

  int _naechster = 0;

  /// Lädt alle Sound-Assets einmalig vorab in den Cache. Fehler (z. B. voller
  /// Cache-Speicher) dürfen die App nicht abbrechen lassen und werden gemeldet.
  Future<void> _cacheVorladen() async {
    try {
      await AudioCache.instance.loadAll(dateien.values.toList());
    } catch (e, st) {
      unawaited(meldeFehler(e, stapel: st));
    }
  }

  @override
  Future<void> play(SoundEffekt effekt) async {
    try {
      // Erst nach dem Vorladen spielen, damit Vorladen und erster Klick nicht
      // gleichzeitig dieselbe Cache-Datei anlegen und schreiben.
      await _vorladen;
      // Nächster Player im Rundlauf: laufende Effekte bleiben ungestört.
      final player = _player[_naechster];
      _naechster = (_naechster + 1) % _player.length;
      await player.stop();
      await player.play(
        AssetSource(dateien[effekt]!),
        volume: 1.0,
      );
    } catch (e, st) {
      // Stumm weiterspielen (siehe Klassenkommentar), aber melden.
      unawaited(meldeFehler(e, stapel: st));
    }
  }

  /// Gibt alle Player des Pools frei (z. B. in Tests).
  Future<void> dispose() async {
    await Future.wait(_player.map((p) => p.dispose()));
  }
}
