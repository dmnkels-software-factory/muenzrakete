import 'dart:io';

import 'package:muenzrakete/core/services/dateisystem.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/state/character.dart';

/// Werkzeugkasten der Abnahme für das Issue „Sechs neue Welten, Fortschritt je
/// Welt, Raketenteile und Schwierigkeit nach Alter“.
///
/// Hält die Bausteine, die mehrere Arbeitspakete brauchen (Hinweis der
/// Spezifikation an Test: „Fixtures für Altstand ohne Alter und ohne
/// Welt-Struktur bereitlegen“):
///
/// - [altstandVersion1] und [altstandOhneVersion]: Spielstände, wie sie die
///   App **vor** der Welt-Struktur geschrieben hat – ohne `fortschritt` und
///   ohne `alter`. Sie werden als Datei auf den „Gerätespeicher“ geschrieben,
///   die App übernimmt sie beim nächsten Start (AP1, R8).
/// - [SpeicherProtokoll]: Dateisystem-Decorator, der abgeschlossene
///   Speichervorgänge zählt – so weiß ein Test mit echter Datei-Persistenz,
///   wann der Spielstand wirklich auf dem „Gerät“ liegt.
/// - [NetzFaenger]: HTTP-Override, der jeden Versuch meldet, einen
///   Netzwerk-Client zu erzeugen (die App arbeitet komplett offline).

/// Spielstand der **Version 1** – das Format bis zur UI-Überholung 2 (Issue
/// „Spielstand sicher speichern“): alle Felder des damaligen Standes, aber
/// weder `fortschritt` (Welt-Struktur) noch `alter`.
///
/// Standardwerte: ein Kind, das schon gespielt hat – 5 Sterne, 130 XP
/// (Level 2), 3,40 € Taschengeld, nichts im Sparschwein. Welches Minispiel es
/// gespielt hat, hat der alte Stand nicht aufgezeichnet.
Map<String, Object?> altstandVersion1({
  required Character charakter,
  int taschengeldCent = 340,
  int sparschweinCent = 0,
  int sparzielCent = 500,
  int sterne = 5,
  int xp = 130,
  bool levelAufstiegAusstehend = false,
  bool sparzielUngefeiert = false,
  List<String> outfitFrei = const [],
  List<String> outfitAngelegt = const [],
}) => {
  'version': 1,
  'character': charakter.toJson(),
  'taschengeldCent': taschengeldCent,
  'sparschweinCent': sparschweinCent,
  'sparzielCent': sparzielCent,
  'sterne': sterne,
  'xp': xp,
  'levelAufstiegAusstehend': levelAufstiegAusstehend,
  'sparzielUngefeiert': sparzielUngefeiert,
  'outfitFrei': outfitFrei,
  'outfitAngelegt': outfitAngelegt,
};

/// **Ganz alter** Spielstand ohne `version`-Feld – das Format von vor dem
/// Issue „Spielstand sicher speichern“: nur Charakter, Geld, Sterne und XP;
/// Sparziel, Feier-Flags und Outfits fehlen ebenso wie `fortschritt` und
/// `alter`. Standardwerte: 3 Sterne, 40 XP, 2,50 € Taschengeld.
Map<String, Object?> altstandOhneVersion({
  required Character charakter,
  int taschengeldCent = 250,
  int sparschweinCent = 0,
  int sterne = 3,
  int xp = 40,
}) => {
  'character': charakter.toJson(),
  'taschengeldCent': taschengeldCent,
  'sparschweinCent': sparschweinCent,
  'sterne': sterne,
  'xp': xp,
};

/// Beobachtender Decorator um das echte Dateisystem ([IoDateisystem]): Jeden
/// Dateizugriff reicht er unverändert weiter; nach dem Umbenennen der
/// Zwischendatei über die Hauptdatei (das Ende eines Speichervorgangs) hält
/// er den Zustand des Verzeichnisses fest. So weiß der Test, wann ein
/// Speichervorgang abgeschlossen ist – die Dateien selbst schreibt die App
/// ganz normal (Muster aus `laden_ap3_robust_und_version_test.dart`).
class SpeicherProtokoll implements DateisystemPort {
  SpeicherProtokoll(this._inner, this._verzeichnis);

  final DateisystemPort _inner;
  final Directory _verzeichnis;

  /// Inhalt der Hauptdatei nach jedem abgeschlossenen Speichervorgang (in
  /// Reihenfolge); `null`, wenn sie fehlt.
  final List<String?> speicherungen = <String?>[];

  String _pfad(String name) =>
      '${_verzeichnis.path}${Platform.pathSeparator}$name';

  @override
  Future<void> umbenennen(String von, String nach) async {
    await _inner.umbenennen(von, nach);
    if (nach == _pfad(DateiPersistenz.dateiName)) {
      final haupt = File(nach);
      speicherungen.add(haupt.existsSync() ? haupt.readAsStringSync() : null);
    }
  }

  @override
  Future<void> schreiben(String pfad, String inhalt) =>
      _inner.schreiben(pfad, inhalt);

  @override
  Future<String> lesen(String pfad) => _inner.lesen(pfad);

  @override
  Future<void> kopieren(String quelle, String ziel) =>
      _inner.kopieren(quelle, ziel);

  @override
  Future<bool> existiert(String pfad) => _inner.existiert(pfad);

  @override
  Future<void> loeschen(String pfad) => _inner.loeschen(pfad);
}

/// Fängt jeden Versuch ab, einen HTTP-Client zu erzeugen – in Tests, die
/// „komplett offline“ prüfen, darf das nie passieren. Jeder Versuch zählt
/// hoch und scheitert, damit ein Netzwerkzugriff sofort auffiele.
class NetzFaenger extends HttpOverrides {
  /// Anzahl der Versuche, einen HTTP-Client zu erzeugen.
  int versuche = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    versuche++;
    throw StateError('Dieser Test darf kein Netzwerk benutzen.');
  }
}
