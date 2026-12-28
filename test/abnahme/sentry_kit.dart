import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Helfer für die Abnahme der Fehlerberichte an Sentry: lesen und
/// durchsuchen den Dart-Quelltext des Projekts – ohne Sentry zu
/// initialisieren – und das Gerät für den produktiven Start nachbilden.
///
/// Alle Pfade sind relativ zum Projektverzeichnis, in dem `flutter test`
/// läuft (gleiche Art wie `test/unit/assets_gebuendelt_test.dart`).

/// Alle `.dart`-Dateien unter [verzeichnis], alphabetisch sortiert.
List<File> dartDateien(String verzeichnis) => Directory(verzeichnis)
    .listSync(recursive: true)
    .whereType<File>()
    .where((datei) => datei.path.endsWith('.dart'))
    .toList()
  ..sort((a, b) => a.path.compareTo(b.path));

/// Kommentarfreier Quelltext aller `.dart`-Dateien unter [verzeichnis],
/// je Datei ein Eintrag (Pfad → Quelltext ohne Kommentare).
///
/// Kommentare werden zu Leerzeichen, damit sie bei der Suche nach Namen und
/// Adressen nicht zählen; Zeichenketten (auch interpolierte) bleiben erhalten,
/// denn genau in ihnen stünde ein Schlüssel.
Map<String, String> dartQuelltext(String verzeichnis) => {
      for (final datei in dartDateien(verzeichnis))
        datei.path: ohneKommentare(datei.readAsStringSync()),
    };

/// Alle Dateien aus [quelltext], deren Code [teil] enthält.
List<String> dateienMit(Map<String, String> quelltext, String teil) => [
      for (final eintrag in quelltext.entries)
        if (eintrag.value.contains(teil)) eintrag.key,
    ];

/// Ersetzt Zeilen- (`//`) und Blockkommentare (`/* … */`) durch Leerzeichen;
/// Zeilenumbrüche bleiben, Zeichenketten bleiben unverändert.
String ohneKommentare(String quelle) {
  final ausgabe = StringBuffer();
  var i = 0;
  while (i < quelle.length) {
    final zeichen = quelle[i];
    final folgt = i + 1 < quelle.length ? quelle[i + 1] : '';
    if (zeichen == '/' && folgt == '/') {
      while (i < quelle.length && quelle[i] != '\n') {
        ausgabe.write(' ');
        i++;
      }
      continue;
    }
    if (zeichen == '/' && folgt == '*') {
      final ende = quelle.indexOf('*/', i + 2);
      final bis = ende == -1 ? quelle.length : ende + 2;
      while (i < bis) {
        ausgabe.write(quelle[i] == '\n' ? '\n' : ' ');
        i++;
      }
      continue;
    }
    if (zeichen == "'" || zeichen == '"') {
      i = _zeichenkette(quelle, i, ausgabe, zeichen);
      continue;
    }
    ausgabe.write(zeichen);
    i++;
  }
  return ausgabe.toString();
}

/// Übernimmt die Zeichenkette ab [start] (Anführungszeichen [anfuehrung])
/// unverändert in [ausgabe] und liefert den Index hinter ihrem Ende.
int _zeichenkette(String quelle, int start, StringBuffer ausgabe, String anfuehrung) {
  var i = start;
  final dreifach = quelle.startsWith(anfuehrung * 3, i);
  final schluss = dreifach ? anfuehrung * 3 : anfuehrung;
  ausgabe.write(schluss);
  i += schluss.length;
  while (i < quelle.length) {
    if (quelle[i] == '\\' && i + 1 < quelle.length) {
      ausgabe.write(quelle.substring(i, i + 2));
      i += 2;
      continue;
    }
    if (quelle.startsWith(schluss, i)) {
      ausgabe.write(schluss);
      return i + schluss.length;
    }
    ausgabe.write(quelle[i]);
    i++;
  }
  return i;
}

/// Inhalt der runden Klammern, die bei [oeffnend] (Index von „(“) beginnen.
String klammernInhalt(String text, int oeffnend) {
  var tiefe = 0;
  for (var i = oeffnend; i < text.length; i++) {
    final zeichen = text[i];
    if (zeichen == '(') tiefe++;
    if (zeichen == ')') {
      tiefe--;
      if (tiefe == 0) return text.substring(oeffnend + 1, i);
    }
  }
  fail('Keine schließende Klammer nach Position $oeffnend.');
}

/// Argumentliste jedes Aufrufs `<empfaenger>.<methode>(…)` im [code]
/// (Beispiel: `empfaenger` „SentryFlutter“, `methode` „init“).
List<String> aufrufArgumente(String code, String empfaenger, String methode) {
  final muster = RegExp('$empfaenger\\s*\\.\\s*$methode\\s*\\(');
  return [
    for (final treffer in muster.allMatches(code))
      klammernInhalt(code, treffer.end - 1),
  ];
}

/// Argumentliste jedes Aufrufs einer Funktion/Methode mit einem bestimmten
/// Namen, egal auf welchem Objekt (Beispiel: `methode` „fromEnvironment“).
List<String> methodenAufrufe(String code, String methode) {
  final muster = RegExp('\\.$methode\\s*\\(');
  return [
    for (final treffer in muster.allMatches(code))
      klammernInhalt(code, treffer.end - 1),
  ];
}

/// Schlüssel direkt unter `dependencies:` in einer pubspec.yaml (Zeilen der
/// Datei; Einträge unter `dev_dependencies:` zählen nicht).
Set<String> direkteAbhaengigkeiten(List<String> zeilen) {
  final schluessel = <String>{};
  String? block;
  for (final zeile in zeilen) {
    if (zeile.startsWith('dependencies:')) {
      block = 'dependencies';
      continue;
    }
    if (zeile.startsWith('dev_dependencies:')) {
      block = 'dev';
      continue;
    }
    // Nächster Abschnitt auf oberster Ebene beendet den Block.
    if (zeile.isNotEmpty && !zeile.startsWith(' ')) block = null;
    if (block != 'dependencies') continue;
    final eintrag = RegExp(r'^  ([A-Za-z0-9_]+):').firstMatch(zeile);
    if (eintrag != null) schluessel.add(eintrag.group(1)!);
  }
  return schluessel;
}

/// Bildet die Geräte-Schnittstellen nach, die der produktive Start über den
/// echten Einstieg `main()` braucht: Ausrichtung (flutter/platform),
/// Verzeichnisse (path_provider), System-TTS (flutter_tts) und Sound-Player
/// (audioplayers, je Player ein Ereignis-Kanal). Die Aufrufe beantwortet das
/// Gerät mit Erfolg; der Spielstand und die Audio-Cache-Dateien landen in
/// [speicher]. Nur die Method Channels sind nachgebildet – die App läuft mit
/// ihren produktiven Diensten (Datei-Persistenz, TTS, Asset-Sound).
///
/// Abweichungen für Fehler-Szenarien (AP2): Mit [applicationSupport] meldet
/// path_provider dieses Verzeichnis als Application-Support-Verzeichnis
/// (die Datei-Persistenz der App schreibt dort), [speicher bleibt das
/// Temporärverzeichnis (Audio-Cache). Mit [ohneSprache] meldet der TTS-
/// Kanal für jeden Aufruf einen Fehler (keine TTS-Engine), mit [ohneAudio]
/// der Player-Kanal außer dem Anlegen (create) – die Spieler entstehen,
/// play/stop scheitern.
///
/// Muss innerhalb eines Tests oder `setUp` aufgerufen werden: Die Freigabe
/// der Kanäle wird als `addTearDown` registriert.
void geraetNachbilden(
  Directory speicher, {
  Directory? applicationSupport,
  bool ohneSprache = false,
  bool ohneAudio = false,
}) {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  Future<Object?> antworten(MethodCall aufruf) async {
    if (aufruf.method.endsWith('Directory')) {
      if (aufruf.method == 'getApplicationSupportDirectory' &&
          applicationSupport != null) {
        return applicationSupport.path;
      }
      return speicher.path;
    }
    if (aufruf.method == 'isLanguageAvailable') return true;
    return 1;
  }

  /// Das Gerät kennt diese Funktion nicht (keine Engine, kein Kanal).
  Future<Object?> fehler(MethodCall aufruf) async =>
      throw PlatformException(code: 'unavailable', message: aufruf.method);

  /// Audio: Player anlegen geht, alles andere (stop, play, setSource …)
  /// scheitert – so landet der Fehler in den Fangstellen der App
  /// (AssetSoundService.play), nicht als unbehandelter Fehler im Plugin.
  Future<Object?> audioKanal(MethodCall aufruf) async =>
      aufruf.method == 'create' ? 1 : fehler(aufruf);

  const player = [
    'muenzrakete_0',
    'muenzrakete_1',
    'muenzrakete_2',
    'muenzrakete_3',
    'kosmo',
  ];
  final kanale = <MethodChannel, Future<Object?> Function(MethodCall)>{
    // flutter/platform spricht JSON (SystemChrome), die übrigen Standard.
    const OptionalMethodChannel('flutter/platform', JSONMethodCodec()): antworten,
    const MethodChannel('plugins.flutter.io/path_provider'): antworten,
    const MethodChannel('flutter_tts'): ohneSprache ? fehler : antworten,
    const MethodChannel('xyz.luan/audioplayers'): ohneAudio ? audioKanal : antworten,
    const MethodChannel('xyz.luan/audioplayers.global'): antworten,
    const MethodChannel('xyz.luan/audioplayers.global/events'): antworten,
    for (final id in player)
      MethodChannel('xyz.luan/audioplayers/events/$id'): antworten,
  };
  kanale.forEach((kanal, handler) {
    messenger.setMockMethodCallHandler(kanal, handler);
    addTearDown(() => messenger.setMockMethodCallHandler(kanal, null));
  });
}
