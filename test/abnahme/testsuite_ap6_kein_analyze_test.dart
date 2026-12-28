import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Abnahme zu AP6 (Issue „Spielstand sicher speichern, …“) –
/// Akzeptanzkriterium 11: „test/abnahme/ui2_analyze_ohne_befunde_test.dart
/// existiert nicht mehr; innerhalb der Testsuite wird kein flutter analyze
/// gestartet.“ [test]
///
/// Die Factory führt den Analyzer in ihrem eigenen Lauf aus (`flutter analyze`
/// gehört zu den Prüfungen des Projekts). Ein Test, der ihn zusätzlich als
/// Prozess startet, zahlt den Kaltstart des Analyzers in jedem `flutter test`-
/// Lauf und macht die Suite langsamer, ohne etwas zusätzlich zu prüfen. Diese
/// Datei sieht im Projekt nach, wie es im Branch liegt:
///
/// 1. Die frühere Abnahme-Datei gibt es nicht mehr.
/// 2. Keine Dart-Datei unter `test/` – Tests, Helfer, Kits – startet einen
///    Prozess und übergibt dabei den Analyse-Befehl: Im ausführbaren Code
///    (ohne Kommentare) steht ein Aufruf der Prozess-Schnittstelle von
///    `dart:io` (_runner_ oder _start_, synchron oder nicht) und im selben
///    Code ein Zeichenketten-Literal, das den Analyse-Befehl nennt – für
///    `flutter` oder `dart`. Andere Prozessstarts (z. B. `aapt` für die
///    Internet-Berechtigung der APK) bleiben erlaubt.
///
/// Die beiden Muster stehen hier absichtlich zusammengesetzt im Quelltext,
/// damit diese Datei sich nicht selbst trifft; sie wird vom Scan nicht
/// ausgenommen.
void main() {
  test('Der Analyzer-Test der Abnahme-Suite ist entfernt: '
      'ui2_analyze_ohne_befunde_test.dart existiert nicht mehr (AK11)', () {
    final datei = File(
      '${_projektVerzeichnis().path}'
      '/test/abnahme/ui2_analyze_ohne_befunde_test.dart',
    );
    expect(
      datei.existsSync(),
      isFalse,
      reason:
          'test/abnahme/ui2_analyze_ohne_befunde_test.dart liegt noch im '
          'Projekt (AP6, Akzeptanzkriterium 11) – der Analyzer gehört in '
          'den Lauf der Factory, nicht in die Testsuite.',
    );
  });

  test('Innerhalb der Testsuite startet keine Dart-Datei unter test/ den '
      'Analyzer als Prozess (AK11)', () {
    final starter = <String>[];
    for (final datei in _dartDateien()) {
      final code = _ohneKommentare(datei.readAsStringSync());
      if (_prozessAufruf.hasMatch(code) && _analyzeLiteral.hasMatch(code)) {
        starter.add(_relativ(datei));
      }
    }
    expect(
      starter,
      isEmpty,
      reason:
          'Diese Dateien starten den Analyzer als Prozess (AP6, '
          'Akzeptanzkriterium 11): ${starter.join(', ')}',
    );
  });
}

/// Aufruf der Prozess-Schnittstelle von `dart:io` (asynchron oder synchron).
final _prozessAufruf = RegExp(
  'Pro'
  r'cess\s*\.\s*(run|start|runSync|startSync)\s*\(',
);

/// Zeichenketten-Literal, das den Analyse-Befehl als eigenes Wort nennt.
final _analyzeLiteral = RegExp('''['"][^'"]*\\b${['anal', 'yze'].join()}\\b''');

/// Projektverzeichnis (mit `pubspec.yaml`), von `flutter test` aus nach oben
/// gesucht.
Directory _projektVerzeichnis() {
  var verzeichnis = Directory.current.absolute;
  while (true) {
    if (File('${verzeichnis.path}/pubspec.yaml').existsSync()) {
      return verzeichnis;
    }
    final eltern = verzeichnis.parent;
    if (eltern.path == verzeichnis.path) {
      fail(
        'Kein Projektverzeichnis mit pubspec.yaml oberhalb von '
        '${Directory.current.path} gefunden.',
      );
    }
    verzeichnis = eltern;
  }
}

/// Pfad relativ zum Projektverzeichnis, mit `/` auch unter Windows.
String _relativ(FileSystemEntity eintrag) => eintrag.path
    .substring(_projektVerzeichnis().path.length + 1)
    .replaceAll('\\', '/');

/// Alle Dart-Dateien unter `test/` (Tests, Helfer, Kits).
List<File> _dartDateien() =>
    Directory('${_projektVerzeichnis().path}/test')
        .listSync(recursive: true)
        .whereType<File>()
        .where((datei) => datei.path.endsWith('.dart'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

/// Entfernt Zeilen- und Blockkommentare – übrig bleibt der ausführbare Code
/// einschließlich der Zeichenketten (ein Befehlsargument ist ein String).
String _ohneKommentare(String quelltext) => quelltext
    .split('\n')
    .where((zeile) => !zeile.trimLeft().startsWith('//'))
    .join('\n')
    .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
