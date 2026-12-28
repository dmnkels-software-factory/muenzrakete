import 'welt1_orte.dart';
import 'welt_id.dart';

/// Ein Ort einer Welt im Welt-Katalog (Issue „Sechs neue Welten …“, AP5, R2
/// und R4; Entwurf Abschnitt 2): reine Daten – die stabile [id] ist der
/// Schlüssel, unter dem der Fortschritt gespeichert wird (`fortschritt`), und
/// der Schlüssel, unter dem das Minispiel des Orts später als `Place`
/// registriert wird. Der [name] steht kleingedruckt auf der Ortskarte.
class WeltOrt {
  const WeltOrt({required this.id, required this.name});

  /// Stabile Orts-ID (Schlüssel im Spielstand und in der Ort-Registry).
  final String id;

  /// Kurzer, kindgerechter Name des Orts.
  final String name;

  @override
  String toString() => 'WeltOrt($id)';
}

/// Eine Welt der App (Issue „Sechs neue Welten …“, R2): ein Planet mit drei
/// Orten in fester Reihenfolge. Nichts davon wird gespeichert – ob eine Welt
/// frei oder abgeschlossen ist, rechnen die `FreischaltungsRegeln` aus dem
/// Spielstand.
class Welt {
  const Welt({
    required this.id,
    required this.name,
    required this.auf,
    required this.orte,
  });

  /// Stabile ID (Reihenfolge in [WeltId] = Planetenreihenfolge).
  final WeltId id;

  /// Name des Planeten, kindgerecht (z. B. „Wunschmond“). Die bisherige Welt
  /// trägt den Namen der App, unter dem sie schon immer läuft (A8: Name und
  /// Optik bleiben unverändert).
  final String name;

  /// Wie man „auf“ der Welt ist, für Sätze wie „Auf dem Wunschmond musst du
  /// noch zwei Orte schaffen“: „auf dem Wunschmond“, „auf Brauchwas“ – für die
  /// bisherige Welt „hier“, denn ihre Übersicht ist der Screen, auf dem das
  /// Kind gerade steht.
  final String auf;

  /// Die drei Orte der Welt in Anzeige-Reihenfolge.
  final List<WeltOrt> orte;

  @override
  String toString() => 'Welt(${id.name})';
}

/// Der Welt-Katalog: sieben Welten in fester Reihenfolge (Issue „Sechs neue
/// Welten …“, R2; Entwurf Abschnitt 3). Die bisherige Welt (Geldstadt,
/// Einkaufsladen, Bank) bleibt die erste (A8), danach folgen Wunschmond,
/// Brauchwas, Schnäppchen-Stern, Fleißstern, Zinsinsel und Herzstern – je mit
/// drei Orten und ihren Minispielen (R4).
///
/// Die Orts-IDs der ersten Welt sind die aus [Welt1Orte] (eine Quelle). Die
/// Orte der neuen Welten sind hier nur als Daten angelegt; ihre Screens und
/// Minispiele kommen mit ihren Paketen und registrieren sich unter genau
/// diesen IDs in der Ort-Registry.
abstract final class WeltKatalog {
  /// Alle Welten in Planetenreihenfolge (unveränderlich, `const`).
  static const List<Welt> welten = [
    Welt(
      id: WeltId.welt1,
      name: 'MünzRakete',
      auf: 'hier',
      orte: [
        WeltOrt(id: Welt1Orte.geldstadt, name: 'Geldstadt'),
        WeltOrt(id: Welt1Orte.einkaufsladen, name: 'Einkaufsladen'),
        WeltOrt(id: Welt1Orte.bank, name: 'Bank'),
      ],
    ),
    Welt(
      id: WeltId.wunschmond,
      name: 'Wunschmond',
      auf: 'auf dem Wunschmond',
      orte: [
        WeltOrt(id: 'eisdiele', name: 'Eisdiele'),
        WeltOrt(id: 'sparschweinRennen', name: 'Sparschwein-Rennen'),
        WeltOrt(id: 'wunschliste', name: 'Wunschliste'),
      ],
    ),
    Welt(
      id: WeltId.brauchwas,
      name: 'Brauchwas',
      auf: 'auf Brauchwas',
      orte: [
        WeltOrt(id: 'rucksack', name: 'Rucksack packen'),
        WeltOrt(id: 'einkaufswagen', name: 'Einkaufswagen'),
        WeltOrt(id: 'kosmoHunger', name: 'Kosmo hat Hunger'),
      ],
    ),
    Welt(
      id: WeltId.schnaepchenStern,
      name: 'Schnäppchen-Stern',
      auf: 'auf dem Schnäppchen-Stern',
      orte: [
        WeltOrt(id: 'zweiLaeden', name: 'Zwei Läden'),
        WeltOrt(id: 'packung', name: 'Große oder kleine Packung'),
        WeltOrt(id: 'angebotsDetektiv', name: 'Angebots-Detektiv'),
      ],
    ),
    Welt(
      id: WeltId.fleissStern,
      name: 'Fleißstern',
      auf: 'auf dem Fleißstern',
      orte: [
        WeltOrt(id: 'jobs', name: 'Jobs'),
        WeltOrt(id: 'fleissUhr', name: 'Fleiß-Uhr'),
        WeltOrt(id: 'limonadenstand', name: 'Limonadenstand'),
      ],
    ),
    Welt(
      id: WeltId.zinsinsel,
      name: 'Zinsinsel',
      auf: 'auf der Zinsinsel',
      orte: [
        WeltOrt(id: 'baeumchenBank', name: 'Bäumchen-Bank'),
        WeltOrt(id: 'leihen', name: 'Leihen kostet etwas'),
        WeltOrt(id: 'sparenOderLeihen', name: 'Erst sparen oder gleich leihen'),
      ],
    ),
    Welt(
      id: WeltId.herzstern,
      name: 'Herzstern',
      auf: 'auf dem Herzstern',
      orte: [
        WeltOrt(id: 'geschenk', name: 'Geschenk aussuchen'),
        WeltOrt(id: 'spendenTopf', name: 'Spenden-Topf'),
        WeltOrt(id: 'gemeinsamesZiel', name: 'Gemeinsames Ziel'),
      ],
    ),
  ];

  /// Die Welt mit der [id] – Reihenfolge in [welten] ist die von [WeltId].
  static Welt welt(WeltId id) => welten[id.index];

  /// Die Orts-IDs der Welt [id] in Anzeige-Reihenfolge.
  static List<String> orte(WeltId id) =>
      [for (final ort in welten[id.index].orte) ort.id];

  /// Die Orte der Welt [id] in Anzeige-Reihenfolge.
  static List<WeltOrt> orteDetails(WeltId id) => welten[id.index].orte;
}
