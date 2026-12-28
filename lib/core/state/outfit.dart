/// Outfit-Teile des Charakters (AP8, AK29/AK30).
///
/// Die Freischaltung ist aus dem Fortschritt **abgeleitet** (Entwurf:
/// Balancing – „Hut ab Level 2, Kappe ab 6 Sternen, Sternbrille ab 12
/// Sternen“): Steigt das Level oder sammelt das Kind Sterne, schaltet sich
/// das Teil von selbst frei – nichts muss gekauft oder gezählt werden, es
/// gibt keine Zufalls-Belohnungen (Anforderung 14).
///
/// Teile derselben [OutfitKategorie] schließen sich gegeseitig aus
/// (UI-Überholung 2, Teil 2 – AP7, Entwurf `10_ankleide_*`): In der Reihe
/// „Kopf“ ist genau eine Auswahl aktiv. Die Logik dazu liegt in
/// `GameState.outfitAnlegen` / `outfitKategorieAblegen`.
library;

/// Kategorie eines Outfit-Teils: Teile derselben Kategorie schließen sich
/// gegeseitig aus – auf den Kopf gehört genau ein Teil (oder keins: die
/// Auswahl „Ohne“ der Garderobe).
enum OutfitKategorie {
  /// Alles auf dem Kopf: Zauberhut, Kappe und Sternbrille.
  kopf('Kopf');

  const OutfitKategorie(this.label);

  /// Name der Reihe in der Garderobe („Kopf“).
  final String label;
}

enum OutfitTeil {
  /// Festlicher Zauberhut – ab Level 2 (mit etwa drei Minispielen erreichbar).
  hut(benoetigtesLevel: 2, kategorie: OutfitKategorie.kopf),

  /// Baseball-Kappe – ab 6 Sternen.
  kappe(benoetigteSterne: 6, kategorie: OutfitKategorie.kopf),

  /// Sternbrille – ab 12 Sternen.
  brille(benoetigteSterne: 12, kategorie: OutfitKategorie.kopf);

  const OutfitTeil({
    required this.kategorie,
    this.benoetigtesLevel = 0,
    this.benoetigteSterne = 0,
  });

  /// Reihe, in der das Teil angezogen wird; Teile derselben Kategorie
  /// schließen sich gegenseitig aus.
  final OutfitKategorie kategorie;

  /// Level, ab dem das Teil freigeschaltet ist (0 = ohne Level-Bedingung).
  final int benoetigtesLevel;

  /// Anzahl Sterne, ab der das Teil freigeschaltet ist (0 = ohne Bedingung).
  final int benoetigteSterne;

  /// Stabile ID im Spielstand (JSON).
  String get id => name;

  /// Lesbarer Name für Semantics und Karten (Entwurf `10_ankleide_*`).
  String get label => switch (this) {
    OutfitTeil.hut => 'Zauberhut',
    OutfitTeil.kappe => 'Kappe',
    OutfitTeil.brille => 'Sternbrille',
  };

  /// Bedingung als kurzer Text für die gesperrte Karte.
  String get bedingung => switch (this) {
    OutfitTeil.hut => 'ab Level $benoetigtesLevel',
    OutfitTeil.kappe => 'ab $benoetigteSterne Sternen',
    OutfitTeil.brille => 'ab $benoetigteSterne Sternen',
  };

  /// Ist das Teil bei diesem Fortschritt freigeschaltet (AK29)?
  bool freigeschaltet({required int level, required int sterne}) =>
      level >= benoetigtesLevel && sterne >= benoetigteSterne;

  /// Outfit-Teil zu einer ID aus dem Spielstand; `null` bei unbekannter ID
  /// (z. B. aus einer künftigen Version – solche Teile werden ignoriert).
  static OutfitTeil? ausId(String? id) {
    if (id == null) return null;
    for (final teil in OutfitTeil.values) {
      if (teil.id == id) return teil;
    }
    return null;
  }
}
