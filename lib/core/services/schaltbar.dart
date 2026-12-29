import 'sound.dart';
import 'speech.dart';

/// Schalter über den Soundeffekten (Issue „Eltern-Bereich mit
/// Erwachsenen-Sperre, Ton-Schalter und Alter fehlt“, AP2; Entwurf
/// Abschnitt 1–3): Der Wrapper umhüllt den echten [SoundService] und
/// fragt vor jedem Aufruf [an] ab – steht im Spielstand „Töne aus“
/// (`GameState.soundAn == false`), tut [play] nichts. Keine Aufrufstelle
/// im Widget-Baum muss dafür geändert werden: Die App hängt den Wrapper in
/// `app.dart` an der Stelle ein, an der sie den Dienst bereitstellt.
///
/// Der Wrapper hat keinen eigenen Zustand; die Entscheidung fällt je Aufruf
/// neu, sodass ein Umschalten in der Eltern-Seite sofort wirkt und ein
/// App-Neustart mit dem geladenen Spielstand beginnt.
class SchaltbarerSoundService implements SoundService {
  const SchaltbarerSoundService(this.inner, {required this.an});

  /// Der umhüllte Dienst (produktiv `AssetSoundService`, in Tests ein
  /// `FakeSoundService`, der so weiterhin jeden wirklich gespielten Effekt
  /// aufzeichnet).
  final SoundService inner;

  /// Läuft der Sound gerade? (`true` → weiterleiten, `false` → stumm.)
  final bool Function() an;

  @override
  Future<void> play(SoundEffekt effekt) async {
    if (!an()) return;
    await inner.play(effekt);
  }
}

/// Schalter über der Sprachausgabe (dasselbe Issue, AP2): Wie
/// [SchaltbarerSoundService], aber für [SpeechService]. Bei „Sprachausgabe
/// aus“ tut [speak] nichts; [stop] wird immer weitergeleitet, damit eine
/// laufende Ausgabe auch nach dem Ausschalten (oder beim Screen-Wechsel)
/// beendet werden kann. [verfuegbar] meldet der innere Dienst unverändert –
/// die Frage ist, ob eine Stimme vorhanden ist, nicht ob sie eingesaltet ist.
class SchaltbarerSpeechService implements SpeechService {
  const SchaltbarerSpeechService(this.inner, {required this.an});

  /// Der umhüllte Dienst (produktiv `TtsSpeechService`, in Tests ein
  /// `FakeSpeechService`).
  final SpeechService inner;

  /// Läuft die Sprachausgabe gerade? (`true` → vorlesen, `false` → stumm.)
  final bool Function() an;

  @override
  bool get verfuegbar => inner.verfuegbar;

  @override
  Future<void> speak(String text) async {
    if (!an()) return;
    await inner.speak(text);
  }

  @override
  Future<void> stop() => inner.stop();
}
