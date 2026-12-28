/// Sprachausgabe über das Android-System-TTS (Entwurf: Implementierung mit
/// `flutter_tts` folgt in AP4). Fire OS bringt eine eigene Engine mit, die App
/// braucht dafür keine Google-Dienste und kein Internet.
abstract class SpeechService {
  /// Ob eine TTS-Stimme verfügbar ist. Ohne Engine bleibt das Spiel über
  /// Piktogramme und Text nutzbar (Anforderung 6).
  bool get verfuegbar;

  /// Liest [text] vor. Bricht laufende Ausgabe vorher ab.
  Future<void> speak(String text);

  /// Stoppt die laufende Ausgabe.
  Future<void> stop();
}

/// Fake für Tests: zeichnet jeden `speak`-Aufruf auf, damit Abnahmetests die
/// Sprachausgabe nachweisen können (AK11, AK14, AK19, AK25).
class FakeSpeechService implements SpeechService {
  final List<String> aufrufe = <String>[];

  @override
  bool get verfuegbar => true;

  @override
  Future<void> speak(String text) async {
    await stop();
    aufrufe.add(text);
  }

  @override
  Future<void> stop() async {}

  /// Hat die Sprachausgabe [text] (irgendwann einmal) vorgelesen?
  bool hatGesprochen(String text) => aufrufe.contains(text);
}
