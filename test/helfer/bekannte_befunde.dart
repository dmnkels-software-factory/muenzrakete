/// Bekannte Befunde der Screen-Prüfung (UI-Überholung 2, Teil 2 – AP1b).
///
/// Die Screen-Prüfung (`screen_pruefer.dart`) prüft die Kriterien 1–5 für
/// jeden Screen in allen Prüfgrößen (beide Querformat – die App läuft fest
/// im Querformat, Issue „Spielstand sicher speichern, …“, AP7). Der Entwicklungstest
/// `test/ui/screen_pruefer_test.dart` gleicht jeden Lauf mit dieser Liste ab:
///
/// - Ein Befund, der **nicht** hier steht, ist rot (neuer Fehler – beheben
///   oder hier mit Grund eintragen).
/// - Ein Eintrag, der **nicht mehr auftritt**, ist rot (bitte entfernen).
///   Die Liste darf nur schrumpfen, nie wachsen.
/// - Fehlerstil und fehlender `Material`-Vorfahre (Kriterium 1) dürfen hier
///   nie stehen – jeder solche Befund ist sofort rot.
///
/// Jeder Eintrag ist ein Schlüssel `art: text` (siehe [Befund.schluessel]);
/// die Tests drucken die Schlüssel eines Screens bei Befunden zum Kopieren.
/// Die Namen sind stabil: App-Keys (`Key('bereich_element')`), Bild-Dateien
/// und Textanfänge – Flutter-interne Keys tauchen nicht mehr auf.
///
/// Zwei Arten von Einträgen:
///
/// - [ausnahmen]: bewusst gestaltete Stapelungen oder Enge *innerhalb* eines
///   Bausteins, die auf jedem Screen gleich sind (z. B. Kosmo-Figur und
///   Sprechblase als eine Einheit). Sie gelten überall und bleiben, bis das
///   Layout sie aufhebt.
/// - [bekannteBefunde]: offene Fehler je Screen mit dem Arbeitspaket, das sie
///   behebt (AP2–AP9 der UI-Überholung 2, Teil 2). Das Paket entfernt den
///   Eintrag, sobald der Fehler behoben ist.
library;

/// Bewusste Ausnahmen, die auf jedem Screen gelten: Schlüssel → Grund.
const Map<String, String> ausnahmen = {
  'abstand: Bild(kosmo.png) ↔ Knopf(companion_sprechblase)':
      'Kosmo-Figur und Sprechblase sind eine Einheit (4 dp Luft zwischen '
      'Figur und Blase, in der reservierten Fläche der Orte 8 dp, Entwurf '
      '02_welt_*); die Kosmo-Leiste zählt als ein Block.',
  'ueberlappung: Bild(schwein.png) ↔ Block(sparschwein_fuellstand)':
      'Der Füllbalken liegt als Stack-Geschwister unter der Schwein-Grafik '
      '(Baustein Sparschwein, bewusste Stapelung innerhalb des Bausteins).',
};

/// Offene Befunde je Screen: Screen-Name → Schlüssel → Grund (Paket).
///
/// Die Liste ist seit AP9 leer: Jeder Screen – auch in den Zwischenständen
/// (`welt_fortschritt`, `garderobe_angezogen`, `ort_bank_viel_geld`,
/// `sparziel_feier`, die Minispiel-Phasen) – besteht die Kriterien 1 bis 5
/// in allen Prüfgrößen. Zuvor standen hier die Charakter-Erstellung
/// (AP6), die Garderobe (AP7), Spielwelt, Level-Feier und Bank (AP8) sowie
/// der Start-Screen mit Spielstand: Die geneigte Rakete ragte 3 dp in den
/// Begrüßungstext (AP9, jetzt 24 dp Abstand).
const Map<String, Map<String, String>> bekannteBefunde = {};
