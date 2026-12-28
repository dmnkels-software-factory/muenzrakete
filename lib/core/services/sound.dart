/// Soundeffekte der App. Die Audiodateien liegen später komplett in der APK
/// (Assets, Entwurf AP4); hier ist nur die Benennung festgelegt.
enum SoundEffekt {
  /// Antippen eines Buttons.
  klick,

  /// Münze landet (Bezahlen, Sparschwein).
  muenze,

  /// Minispiel geschafft / Belohnung.
  erfolg,

  /// Freundlicher Hinweis auf einen Versuch, kein Bestrafen (Anforderung 14).
  hinweis,

  /// Level-Aufstieg.
  levelUp,
}

/// Spielt Soundeffekte ab (Implementierung mit `audioplayers` in AP4).
abstract class SoundService {
  Future<void> play(SoundEffekt effekt);
}

/// Fake für Tests: zeichnet jeden Aufruf auf, damit Abnahmetests die
/// Soundauslösung nachweisen können (AK16).
class FakeSoundService implements SoundService {
  final List<SoundEffekt> abgespielt = <SoundEffekt>[];

  @override
  Future<void> play(SoundEffekt effekt) async {
    abgespielt.add(effekt);
  }

  /// Wurde [effekt] mindestens einmal abgespielt?
  bool hatGespielt(SoundEffekt effekt) => abgespielt.contains(effekt);
}
