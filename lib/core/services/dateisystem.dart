import 'dart:io';

/// Kleine Schnittstelle zum Dateisystem – nur die Operationen, die die
/// Spielstand-Persistenz braucht (Issue „Spielstand sicher speichern“).
///
/// Die Persistenz (`persistence.dart`) hängt nicht direkt an `dart:io`,
/// sondern an diesem Port. So lässt sich der Dateizugriff in Tests umleiten
/// und protokollieren, ohne die Schreibfolge nachzubauen: Ein Decorator
/// zählt z. B. die gleichzeitig laufenden Schreibvorgänge.
///
/// Der Port fängt nichts ab: Fehler laufen zur Persistenz weiter, die sie
/// behandelt (melden oder weiterreichen).
abstract class DateisystemPort {
  /// Schreibt [inhalt] komplett nach [pfad] (eine vorhandene Datei wird
  /// ersetzt) und spült die Daten auf das Speichermedium – nach der Rückkehr
  /// steht der Text auch nach einem Absturz oder leerem Akku vollständig da.
  Future<void> schreiben(String pfad, String inhalt);

  /// Liest die Datei [pfad] als Text.
  Future<String> lesen(String pfad);

  /// Kopiert die Datei [quelle] nach [ziel] (eine vorhandene Zieldatei wird
  /// ersetzt).
  Future<void> kopieren(String quelle, String ziel);

  /// Benennt [von] in [nach] um. Beide Pfade liegen im selben Verzeichnis;
  /// das Umbenennen ist dann atomar: Eine vorhandene Zieldatei wird als
  /// Ganzes ersetzt, nie halb.
  Future<void> umbenennen(String von, String nach);

  /// Liefert `true`, wenn unter [pfad] eine Datei liegt.
  Future<bool> existiert(String pfad);

  /// Entfernt die Datei [pfad].
  Future<void> loeschen(String pfad);
}

/// Produktive Umsetzung über `dart:io`.
class IoDateisystem implements DateisystemPort {
  /// Erzeugt den Port (ohne Zustand, überall wiederverwendbar).
  const IoDateisystem();

  @override
  Future<void> schreiben(String pfad, String inhalt) =>
      File(pfad).writeAsString(inhalt, flush: true);

  @override
  Future<String> lesen(String pfad) => File(pfad).readAsString();

  @override
  Future<void> kopieren(String quelle, String ziel) =>
      File(quelle).copy(ziel);

  @override
  Future<void> umbenennen(String von, String nach) =>
      File(von).rename(nach);

  @override
  Future<bool> existiert(String pfad) => File(pfad).exists();

  @override
  Future<void> loeschen(String pfad) => File(pfad).delete();
}
