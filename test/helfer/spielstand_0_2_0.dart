import 'dart:convert';

/// Spielstand, wie ihn die App **0.2.0** (Commit cbb7dde – der Stand vor der
/// Korrektur des Blockers „Beim Level-Aufstieg liegt ‚Weiter!‘ außerhalb des
/// Bildes, das Kind hängt fest“) auf das Gerät geschrieben hat. Fixtur für
/// AK5 (AP2 des Blockers): „Ein Spielstand im Format 0.2.0 mit ausstehendem
/// Level-Aufstieg kommt nach dem Update weiter: Die Feier erscheint
/// vollständig, ist per ‚Weiter!‘ oder Tipp beendbar, das Spiel ist spielbar,
/// und nach Neustart erscheint die Feier nicht erneut.“
///
/// Zum Format: 0.2.0 schreibt bereits die Spielstand-Version 3 (seit Issue
/// „Sechs neue Welten …“, AP6: `weltenUngefeiert`) – dieselben Felder, die
/// auch die aktuelle Version schreibt. Am Format hat sich nichts geändert,
/// deshalb gibt es keine Migration; der ausstehende Aufstieg steht im Feld
/// `levelAufstiegAusstehend` und wird – wie bisher – über „Weiter!“ (bzw. seit
/// AP1 auch per Tipp) verbraucht (`GameState.levelAufstiegGefeiert`).
///
/// Der Stand steht absichtlich als JSON-Text hier – so lag die Datei auf dem
/// Gerät (`JsonEncoder.withIndent('  ')`, wie `DateiPersistenz` schreibt) –
/// und nicht als über `GameState.toJson()` erzeugte Map: Die Fixtur hängt
/// damit nicht vom aktuellen Serialisierer ab. [spielstand020] dekodiert sie
/// genau wie die Datei-Persistenz (`jsonDecode`).
///
/// Inhalt, nach dem Fall aus dem Issue (Kind, 6 Jahre, Aufstieg auf Level 9,
/// der auf dem Pixel 7 Pro im Querformat hängen blieb):
///
/// - 830 XP → Level 9 (30/100 XP), 27 Sterne, 12,40 € Taschengeld, 3,50 € im
///   Sparschwein bei 5,00 € Sparziel; Zauberhut angezogen.
/// - Alle drei Orte der ersten Welt geschafft (Welt 1 damit vollständig), aber
///   keine ausstehende Welt-Feier (`weltenUngefeiert` leer) – nach der
///   Level-Feier schiebt sich keine zweite Feier davor.
/// - Alter 6 gesetzt: Die App startet nach dem Update direkt in der Spielwelt
///   (keine Altersabfrage davor).
/// - `levelAufstiegAusstehend: true` – die Feier wartet im Spielstand, wie
///   nach „App während der Feier geschlossen“; ohne die Korrektur aus AP1
///   war sie auf dem Phone nicht erreichbar und kam nach jedem Start wieder.
const String spielstand020Json = '''
{
  "version": 3,
  "character": {
    "frisur": "locken",
    "gesichtsform": "oval",
    "haarfarbe": 4293380206,
    "anzugfarbe": 4294933061
  },
  "taschengeldCent": 1240,
  "sparschweinCent": 350,
  "sparzielCent": 500,
  "sterne": 27,
  "xp": 830,
  "levelAufstiegAusstehend": true,
  "sparzielUngefeiert": false,
  "outfitFrei": [],
  "outfitAngelegt": [
    "hut"
  ],
  "fortschritt": {
    "welt1": {
      "geldstadt": {
        "geschafft": true,
        "sterne": 3
      },
      "einkaufsladen": {
        "geschafft": true,
        "sterne": 3
      },
      "bank": {
        "geschafft": true,
        "sterne": 2
      }
    }
  },
  "alter": 6,
  "weltenUngefeiert": []
}
''';

/// Die Fixtur als Map – dekodiert wie von der Datei-Persistenz gelesen
/// (`jsonDecode` des Dateiinhalts, `Map<String, Object?>`). Je Aufruf eine
/// frische Map, damit Tests sie verändern können (z. B. vor dem Speichern).
/// Für die In-Memory-Persistenz der Tests:
/// `await persistenz.save(spielstand020())`.
Map<String, Object?> spielstand020() =>
    jsonDecode(spielstand020Json) as Map<String, Object?>;

/// Level des Spielstands 0.2.0 ([spielstand020Json]): 830 XP → Level 9.
const int spielstand020Level = 9;

/// XP des Spielstands 0.2.0.
const int spielstand020Xp = 830;
