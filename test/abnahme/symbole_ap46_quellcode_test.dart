import 'dart:convert' show latin1;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Abnahme „Eigene Symbole statt Material-Icons und keine Zeichnungen im
/// Code“ (Issue 46), Akzeptanzkriterium 1:
///
/// „`git grep -n "Icons\.\|CustomPainter" -- lib` findet nichts mehr“ [test]
///
/// Zwei Sichtweisen, beide müssen leer bleiben:
///
/// 1. **Der wörtliche Befehl**: `git grep -n "Icons\.\|CustomPainter" -- lib`
///    wird ausgeführt, wenn `git` im Testlauf vorhanden ist. `git grep`
///    endet mit Exit-Code 1, wenn nichts gefunden wurde, und mit 0 (plus
///    Trefferzeilen), sonst.
/// 2. **Dieselbe Suche über den Dateiinhalt**: Jede Zeile mit `Icons.`
///    (Material-Icon) oder `CustomPainter` (Zeichnung im Code) in jeder
///    Datei unter `lib/` ist ein Treffer. So hängt die Prüfung am Quelltext,
///    den die Factory ausliefert – auch ohne `git` (z. B. aus einem
///    entpackten Archiv ohne `.git`).
void main() {
  final muster = RegExp(r'Icons\.|CustomPainter');

  /// Alle Trefferzeilen unter `lib/` (Pfad:Zeile: Text), wie `git grep -n`.
  List<String> trefferImQuelltext() {
    final dateien = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    expect(
      dateien,
      isNotEmpty,
      reason: 'Unter lib/ müssen Dateien liegen – sonst prüft der Test ins '
          'Leere.',
    );
    expect(
      dateien.where((d) => d.path.endsWith('.dart')),
      isNotEmpty,
      reason: 'Unter lib/ müssen Dart-Dateien liegen – der Quelltext der App.',
    );

    final treffer = <String>[];
    for (final datei in dateien) {
      // Verlustfrei gelesen (wie `git grep`_byteweise sucht): Umlaute in
      // Kommentaren sind für das Muster ohne Belang.
      final zeilen = latin1.decode(datei.readAsBytesSync()).split('\n');
      for (var i = 0; i < zeilen.length; i++) {
        if (muster.hasMatch(zeilen[i])) {
          treffer.add('${datei.path}:${i + 1}: ${zeilen[i].trim()}');
        }
      }
    }
    return treffer;
  }

  test(
    'AK1 git grep -n "Icons\\.\\|CustomPainter" -- lib findet nichts',
    () {
      // Vorbereitung: Der reine Quelltext-Suchlauf muss leer sein – sonst
      // würde der Befehl weiter unten ohnehin Treffer melden.
      final treffer = trefferImQuelltext();
      expect(
        treffer,
        isEmpty,
        reason: 'In lib/ gibt es noch Material-Icons oder CustomPainter – '
            'alle Grafiken müssen eigene Assets sein:\n'
            '${treffer.join('\n')}',
      );

      // Der wörtliche Befehl aus dem Kriterium.
      final ProcessResult ergebnis;
      try {
        ergebnis = Process.runSync(
          'git',
          ['grep', '-n', r'Icons\.\|CustomPainter', '--', 'lib'],
        );
      } on ProcessException {
        // Kein git im Testlauf (z. B. Archiv ohne .git): Der Quelltext-Suchlauf
        // oben hat dasselbe Muster bereits geprüft.
        return;
      }
      expect(
        ergebnis.exitCode,
        1,
        reason: 'git grep endet mit 1, wenn es nichts findet (0 = Treffer, '
            'sonst Fehler). Ausgabe:\n${ergebnis.stdout}${ergebnis.stderr}',
      );
      expect(
        ergebnis.stdout,
        isEmpty,
        reason: 'git grep darf nichts ausgeben:\n${ergebnis.stdout}',
      );
    },
  );

  test('AK1 Kein „Icons.“ und kein „CustomPainter“ in lib/ (wie git grep)',
      () {
    final treffer = trefferImQuelltext();
    expect(
      treffer,
      isEmpty,
      reason: 'In lib/ gibt es noch Material-Icons oder CustomPainter – '
          'alle Grafiken müssen eigene Assets sein:\n'
          '${treffer.join('\n')}',
    );
  });
}
