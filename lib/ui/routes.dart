/// Routennamen der App.
///
/// Screens werden benannt angesprungen, damit Navigation und Tests stabil
/// sind. Orte hängen seit AP3 hinter der Place-Registry und werden über
/// `/ort/<id>` angesprungen – die ID kommt aus dem registrierten Ort.
class MrRoutes {
  MrRoutes._();

  static const String start = '/';
  static const String welt = '/welt';

  /// Einmalige Altersabfrage beim Start (Issue „Sechs neue Welten …“, AP2,
  /// R6): Start-Route, wenn ein Spielstand vorhanden, aber noch ohne Alter ist.
  static const String altersAbfrage = '/altersabfrage';

  /// Garderobe des Charakters (AP8): aus der Spielwelt per Tipp auf den
  /// Kleidungs-Knopf neben der eigenen Figur erreichbar (Issue „Garderobe
  /// oben rechts“, Variante A).
  static const String ankleide = '/ankleide';

  /// Erwachsenen-Sperre vor dem Eltern-Bereich (Issue „Eltern-Bereich mit
  /// Erwachsenen-Sperre, Ton-Schalter und Alter fehlt“, AP1): Rechenaufgabe
  /// mit Ziffernfeld; die richtige Lösung ersetzt diese Route durch
  /// [elternBereich].
  static const String elternSperre = '/elternsperre';

  /// Eltern-Bereich (dasselbe Issue, AP1): Alters-Picker (ab AP2 außerdem die
  /// Schalter „Töne“ und „Sprachausgabe“); nur über [elternSperre] erreichbar.
  static const String elternBereich = '/elternbereich';

  /// Präfix aller Ort-Screens: `/ort/`.
  static const String ortPraefix = '/ort/';

  /// Route eines Ortes, z. B. `/ort/geldstadt` für die Geldstadt.
  static String ort(String id) => '$ortPraefix$id';

  /// Präfix aller Minispiel-Screens: `/spiel/`.
  static const String spielPraefix = '/spiel/';

  /// Route eines Minispiels, z. B. `/spiel/geldstadt_sortieren`.
  static String spiel(String id) => '$spielPraefix$id';
}
