import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../fehlerberichte.dart';
import 'dateisystem.dart';

/// Speichert den Spielstand lokal auf dem Gerät (Entwurf: JSON-Datei).
///
/// Dünne Schnittstelle, damit Abnahmetests mit einem Fake arbeiten können.
abstract class PersistenceService {
  /// Schreibt den Spielstand [data] sofort weg (Anforderung 13).
  Future<void> save(Map<String, Object?> data);

  /// Schreibt den Stand, den [zustand] im Moment des Schreibens liefert
  /// (Issue „Spielstand sicher speichern“, AP2): Die Datei-Persistenz führt
  /// ihre Schreibvorgänge nacheinander aus und ruft den Callback erst auf,
  /// wenn der Vorgang an der Reihe ist. Reihen sich mehrere Änderungen
  /// direkt hintereinander ein, ohne dass die Aufrufer warten, steht am Ende
  /// trotzdem der neueste Stand in der Datei.
  ///
  /// Pendants ohne Warteschlange (In-Memory-Fake) werten den Callback sofort
  /// aus und schreiben ihn über [save]: Dort gibt es keine Verzögerung, der
  /// Stand zum Aufrufzeitpunkt ist der zum Schreibzeitpunkt.
  Future<void> speichern(Map<String, Object?> Function() zustand);

  /// Liest den Spielstand oder `null`, wenn noch keiner existiert.
  Future<Map<String, Object?>?> load();

  /// Entfernt den Spielstand (nur für Tests).
  Future<void> clear();
}

/// In-Memory-Fake: für Tests und als Platzhalter, wenn kein Dateisystem
/// zur Verfügung steht (Widget-Tests).
class InMemoryPersistence implements PersistenceService {
  Map<String, Object?>? _data;
  int saveCalls = 0;

  @override
  Future<void> save(Map<String, Object?> data) async {
    saveCalls++;
    // Kopie sichern, damit spätere Änderungen am Original nicht hineinwirken.
    _data = _deepCopy(data);
  }

  /// Ohne Warteschlange wird sofort geschrieben – der Callback liefert
  /// deshalb denselben Stand wie ein Snapshot zum Aufrufzeitpunkt.
  @override
  Future<void> speichern(Map<String, Object?> Function() zustand) =>
      save(zustand());

  @override
  Future<Map<String, Object?>?> load() async =>
      _data == null ? null : _deepCopy(_data!);

  @override
  Future<void> clear() async {
    _data = null;
  }

  Map<String, Object?> _deepCopy(Map<String, Object?> source) {
    return source.map((key, value) {
      if (value is Map<String, Object?>) {
        return MapEntry(key, _deepCopy(value));
      }
      if (value is List) {
        return MapEntry(key, value.toList());
      }
      return MapEntry(key, value);
    });
  }
}

/// Speichert den Spielstand als kleine JSON-Datei im
/// Application-Support-Verzeichnis des Geräts (Entwurf Abschnitt 3).
///
/// **Atomar mit Sicherung** (Issue „Spielstand sicher speichern“, AP1): Jedes
/// [save] schreibt den neuen Stand zuerst in die Zwischendatei und benennt
/// sie erst danach über die Hauptdatei um – wird die App genau beim Speichern
/// beendet (Fire OS, leerer Akku), ist die Hauptdatei entweder noch der alte
/// oder schon der neue Stand, nie leer oder halb geschrieben. Der Stand vor
/// dem letzten Speichern liegt zusätzlich als Sicherung vor. [load] liest die
/// Hauptdatei, bei einer leeren, abgeschnittenen oder ungültigen Hauptdatei
/// die Sicherung – das Kind landet mit seinem letzten guten Fortschritt im
/// Spiel statt in der Charaktererstellung.
///
/// **Nacheinander speichern** (AP2): Die Oberfläche startet Speichervorgänge
/// ohne `await` direkt hintereinander (Sparabenteuer: Einzahlen und Belohnung;
/// Bank: schnelles Einzahlen). Alle Schreibvorgänge laufen deshalb über eine
/// Warteschlange strikt nacheinander – nie schreiben zwei Vorgänge zugleich
/// an Zwischendatei, Sicherung und Hauptdatei; laufen in derselben App noch
/// Schreibvorgänge einer anderen Instanz für denselben Ordner, werden sie
/// abgewartet. [speichern] liest den Stand erst zum Ausführungszeitpunkt, am
/// Ende steht immer der neueste Stand in der Datei.
///
/// [verzeichnis] ist nur für Tests überschreibbar; produktiv zeigt es auf
/// `getApplicationSupportDirectory()` (path_provider, ohne Google-Dienste).
/// [dateisystem] ist der Dateizugriff (produktiv [IoDateisystem]); Tests
/// legen einen protokollierenden Decorator dazwischen.
class DateiPersistenz implements PersistenceService {
  DateiPersistenz({
    Future<Directory> Function()? verzeichnis,
    DateisystemPort? dateisystem,
  })  : _verzeichnis = verzeichnis ?? getApplicationSupportDirectory,
        _dateisystem = dateisystem ?? const IoDateisystem();

  /// Hauptdatei: der aktuelle Spielstand.
  static const String dateiName = 'muenzrakete_spielstand.json';

  /// Zwischendatei: entsteht bei jedem Speichern und verschwindet mit dem
  /// Umbenennen. Liegt sie noch vor, wurde ein Speichervorgang abgebrochen –
  /// sie wird beim nächsten Speichern überschrieben und nie geladen.
  static const String zwischenDateiName = 'muenzrakete_spielstand.json.tmp';

  /// Sicherungsdatei: der Stand vor dem letzten erfolgreichen Speichern
  /// (erst ab dem zweiten Speichern vorhanden).
  static const String sicherungsDateiName =
      'muenzrakete_spielstand.sicherung.json';

  final Future<Directory> Function() _verzeichnis;
  final DateisystemPort _dateisystem;

  /// Ende der Warteschlange: Jeder Schreibvorgang wird an dieses Future
  /// angehängt und beginnt erst, wenn der vorherige abgeschlossen ist. Ein
  /// gescheiterter Vorgang gilt für die Kette als erledigt (sein Fehler geht
  /// an den Aufrufer), sonst würde jeder folgende Vorgang scheitern.
  Future<void> _warteschlange = Future<void>.value();

  /// Laufende Schreibvorgänge aller Instanzen je Ordnerpfad. Die
  /// Zwischendatei hat einen festen Namen: Speicherten zwei Instanzen für
  /// denselben Ordner zugleich (Neustart-Simulation in Tests: neue Instanz,
  /// während die alte noch speichert), könnte die eine die halb geschriebene
  /// Zwischendatei der anderen über die Hauptdatei umbenennen oder ihr das
  /// Umbenennen wegnehmen – die Hauptdatei wäre abgeschnitten oder ein Stand
  /// verloren (gesehen im Abnahmetest „Fortschritt je Ort“ unter Last). In
  /// der App gibt es nur eine Instanz; [_alleinAmOrdner] hält die Zusage
  /// „nie halb geschrieben“ trotzdem ein, ohne den Ablauf der eigenen
  /// Warteschlange zu ändern.
  static final Map<String, Set<Future<void>>> _laufendeVorgaenge =
      <String, Set<Future<void>>>{};

  /// Pfad des Ordners und Pfade der drei Dateien im
  /// Anwendungsunterstützungsverzeichnis.
  Future<({String ordner, String haupt, String zwischen, String sicherung})>
      _pfade() async {
    final ordner = await _verzeichnis();
    final stamm = '${ordner.path}${Platform.pathSeparator}';
    return (
      ordner: ordner.path,
      haupt: '$stamm$dateiName',
      zwischen: '$stamm$zwischenDateiName',
      sicherung: '$stamm$sicherungsDateiName',
    );
  }

  /// Reiht [vorgang] hinter alle bisherigen Schreibvorgänge ein. Das
  /// zurückgegebene Future schließt nach dem eigenen Vorgang ab – mit seinem
  /// Fehler, wenn er scheitert (der Aufrufer fängt und meldet ihn).
  Future<void> _einreihen(Future<void> Function() vorgang) {
    final glied = _warteschlange.then((_) => vorgang());
    // Für die Kette ist das Glied gelungen oder gescheitert erledigt; der
    // Fehler ist beim Aufrufer angekommen (glied), die Kette läuft weiter.
    _warteschlange = glied.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return glied;
  }

  @override
  Future<void> save(Map<String, Object?> data) => speichern(() => data);

  @override
  Future<void> speichern(Map<String, Object?> Function() zustand) {
    return _einreihen(() async {
      // Erst an der Reihe: jetzt den aktuellen Stand lesen und schreiben.
      await _schreibenAtomar(zustand());
    });
  }

  /// Führt [vorgang] erst aus, wenn die Schreibvorgänge anderer Instanzen
  /// für den Ordner [ordner] abgeschlossen sind, und meldet ihn bis zu seinem
  /// Ende (auch im Fehlerfall) selbst als laufend. Melden und Prüfen
  /// geschehen in einem Zug, zwei Vorgänge sehen sich daher immer als
  /// Vorgänger und Nachfolger.
  Future<void> _alleinAmOrdner(
    String ordner,
    Future<void> Function() vorgang,
  ) async {
    final laufende = _laufendeVorgaenge.putIfAbsent(ordner, () => {});
    final fremde = laufende.toList(growable: false);
    final eigener = Completer<void>();
    laufende.add(eigener.future);
    await _nachFremden(fremde, vorgang).whenComplete(() {
      laufende.remove(eigener.future);
      eigener.complete();
    });
  }

  /// Wartet die [fremden] Vorgänge ab (sie enden nie mit einem Fehler, ihr
  /// Completer wird immer abgeschlossen) und führt dann [vorgang] aus.
  Future<void> _nachFremden(
    List<Future<void>> fremde,
    Future<void> Function() vorgang,
  ) async {
    if (fremde.isNotEmpty) await Future.wait(fremde);
    await vorgang();
  }

  /// Ein Schreibvorgang (AP1) in drei Schritten; läuft nur über die
  /// Warteschlange ([_einreihen]) und allein am Ordner ([_alleinAmOrdner]).
  Future<void> _schreibenAtomar(Map<String, Object?> data) async {
    try {
      final pfade = await _pfade();
      await _alleinAmOrdner(pfade.ordner, () async {
        // 1. Zwischendatei vollständig schreiben und schließen. Bricht die
        //    App hier ab, ist nur die Zwischendatei betroffen – die Hauptdatei
        //    bleibt unberührt.
        await _dateisystem.schreiben(
          pfade.zwischen,
          const JsonEncoder.withIndent('  ').convert(data),
        );
        // 2. Bisherige Hauptdatei zur Sicherung kopieren – aber nur, wenn sie
        //    ein lesbarer Spielstand ist. Sonst würde nach einem Laden aus der
        //    Sicherung der nächste Speichervorgang die kaputte Hauptdatei über
        //    den letzten guten Stand legen; die Sicherung bleibt dann stehen.
        if (await _leseSpielstand(pfade.haupt, dateiName) != null) {
          await _dateisystem.kopieren(pfade.haupt, pfade.sicherung);
        }
        // 3. Zwischendatei über die Hauptdatei umbenennen: atomar, die
        //    Hauptdatei ist ab jetzt entweder alt oder neu – nie halb.
        await _dateisystem.umbenennen(pfade.zwischen, pfade.haupt);
      });
    } catch (e) {
      // Ohne Speicherzugriff läuft das Spiel weiter, verliert aber den
      // Fortschritt über Neustarts – deshalb sichtbar protokollieren.
      debugPrint('Spielstand konnte nicht geschrieben werden: $e');
      // Bewusst kein meldeFehler hier: Der Fehler geht weiter zum Aufrufer
      // (GameState._speichern), der ihn abfängt, weiterläuft und meldet –
      // hier zusätzlich zu melden ließe ihn doppelt erscheinen.
      rethrow;
    }
  }

  @override
  Future<Map<String, Object?>?> load() async {
    try {
      final pfade = await _pfade();
      // Stufe 1: Hauptdatei – Stufe 2: Sicherung (leere, abgeschnittene oder
      // ungültige Hauptdatei, z. B. abgebrochener Schreibvorgang). Stufe 3
      // (keine Sicherung): `null`, die App startet regulär mit der
      // Charaktererstellung (GameState.laden).
      final haupt = await _leseSpielstand(pfade.haupt, dateiName);
      if (haupt != null) return haupt;
      final sicherung =
          await _leseSpielstand(pfade.sicherung, sicherungsDateiName);
      if (sicherung != null) {
        debugPrint('Spielstand: Hauptdatei unlesbar – Sicherung geladen.');
      }
      return sicherung;
    } catch (e, st) {
      debugPrint('Spielstand konnte nicht gelesen werden: $e');
      unawaited(meldeFehler(e, stapel: st));
      return null;
    }
  }

  /// Liest die Spielstand-Datei [pfad] (Dateiname [name] nur fürs
  /// Protokoll): `null`, wenn sie fehlt, leer oder kein JSON-Objekt ist.
  /// Lesefehler (z. B. abgeschnittene Datei, kein Zugriff) werden gemeldet
  /// und liefern ebenfalls `null` – der Aufrufer versucht dann die nächste
  /// Stufe bzw. lässt die Sicherung unangetastet.
  Future<Map<String, Object?>?> _leseSpielstand(
    String pfad,
    String name,
  ) async {
    try {
      if (!await _dateisystem.existiert(pfad)) return null;
      final inhalt = await _dateisystem.lesen(pfad);
      if (inhalt.trim().isEmpty) return null;
      final decodiert = jsonDecode(inhalt);
      if (decodiert is Map<String, Object?>) return decodiert;
      return null;
    } catch (e, st) {
      debugPrint('Spielstand $name konnte nicht gelesen werden: $e');
      unawaited(meldeFehler(e, stapel: st));
      return null;
    }
  }

  @override
  Future<void> clear() => _einreihen(_loeschen);

  /// Entfernt die drei Dateien; läuft über die Warteschlange, damit kein
  /// noch ausstehender Schreibvorgang die Dateien danach wieder anlegt.
  Future<void> _loeschen() async {
    try {
      final pfade = await _pfade();
      await _alleinAmOrdner(pfade.ordner, () async {
        for (final pfad in [pfade.haupt, pfade.sicherung, pfade.zwischen]) {
          if (await _dateisystem.existiert(pfad)) {
            await _dateisystem.loeschen(pfad);
          }
        }
      });
    } catch (e, st) {
      debugPrint('Spielstand konnte nicht gelöscht werden: $e');
      unawaited(meldeFehler(e, stapel: st));
    }
  }
}
