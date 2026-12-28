// Helfer für die Abnahme der Soundeffekte (Issue „Töne überarbeiten“):
// `dart run tools/gen_sounds.dart` so starten, wie Entwicklung und Owner
// ihn starten – ohne die committeten Dateien in `assets/sounds/` anzufassen.
import 'dart:io';

/// Projektverzeichnis (mit `pubspec.yaml`), von `flutter test` aus nach
/// oben gesucht.
Directory projektWurzel() {
  var verzeichnis = Directory.current.absolute;
  while (true) {
    if (File('${verzeichnis.path}/pubspec.yaml').existsSync()) {
      return verzeichnis;
    }
    final eltern = verzeichnis.parent;
    if (eltern.path == verzeichnis.path) {
      throw StateError(
        'Kein Projektverzeichnis mit pubspec.yaml oberhalb von '
        '${Directory.current.path} gefunden.',
      );
    }
    verzeichnis = eltern;
  }
}

/// Die `dart`-Programmdatei: die im PATH, sonst die des Flutter-SDK.
Future<String> dartProgramm() async {
  final kandidaten = <String>['dart'];
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null && flutterRoot.isNotEmpty) {
    kandidaten.add('$flutterRoot/bin/dart');
  }
  for (final kandidat in kandidaten) {
    try {
      final version = await Process.run(kandidat, ['--version']);
      if (version.exitCode == 0) return kandidat;
    } on ProcessException {
      // Nicht vorhanden – nächster Kandidat.
    }
  }
  throw StateError('Kein dart-Programm gefunden (PATH und FLUTTER_ROOT).');
}

/// Führt `dart run tools/gen_sounds.dart` einmal aus und liefert das
/// Laufverzeichnis: eine leere Ablage unter `build/` mit eigener
/// `pubspec.yaml`. Das Skript schreibt nach `assets/sounds/` im Verzeichnis,
/// aus dem es gestartet wird und das eine pubspec.yaml enthält – also in
/// `<Ablage>/assets/sounds/`, nicht ins Projekt. Das Aufräumen übernimmt der
/// Aufrufer (`deleteSync(recursive: true)`).
///
/// Wirft [ProcessException], wenn der Lauf nicht mit Exit-Code 0 endet;
/// die Ausgabe steht in der Meldung.
Future<Directory> erzeugeKlaengeInAblage() async {
  final wurzel = projektWurzel();
  final skript = File('${wurzel.path}/tools/gen_sounds.dart');
  if (!skript.existsSync()) {
    throw StateError('tools/gen_sounds.dart fehlt im Projekt.');
  }
  final ablage = Directory('${wurzel.path}/build')..createSync(recursive: true);
  final laufVerzeichnis = ablage.createTempSync('toene_abnahme_');
  File(
    '${laufVerzeichnis.path}/pubspec.yaml',
  ).writeAsStringSync('name: toene_abnahme\n');
  final dart = await dartProgramm();
  final lauf = await Process.run(
    dart,
    ['run', skript.path],
    workingDirectory: laufVerzeichnis.path,
  );
  if (lauf.exitCode != 0) {
    final ausgabe = '${lauf.stdout}${lauf.stderr}';
    laufVerzeichnis.deleteSync(recursive: true);
    throw ProcessException(
      dart,
      ['run', skript.path],
      'dart run tools/gen_sounds.dart endete mit Exit-Code '
      '${lauf.exitCode}. Ausgabe:\n$ausgabe',
      lauf.exitCode,
    );
  }
  return laufVerzeichnis;
}
