import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../helfer/pruefgroessen.dart';

/// Abnahme zu AP6 (Issue „Spielstand sicher speichern, …“) –
/// Akzeptanzkriterium 12: „Golden-Dateien liegen nur noch an einer Stelle
/// (test/ui/goldens); jeder Screen wird genau einmal geprüft; die 22
/// byte-identischen Doppelten unter test/abnahme/goldens sind entfernt.“
/// [test]
///
/// Goldens sind die committeten Referenzbilder der Screens; jeder Vergleich
/// rendert den Screen ein weiteres Mal – dieselben Bilder in zwei Ordnern
/// bedeuteten bisher, dass jeder Screen zweimal gezeichnet und verglichen
/// wurde. Diese Datei prüft am Projekt, wie es im Branch liegt:
///
/// 1. **Eine Stelle** – unter `test/` gibt es nur den Golden-Ordner
///    `test/ui/goldens`, und keine PNG liegt außerhalb von ihm; der frühere
///    zweite Ordner `test/abnahme/goldens` existiert nicht mehr.
/// 2. **Keine Doppelten** – keine zwei PNG unter `test/` sind byte-identisch
///    (so waren die 22 identischen Kopien in der Abnahme-Suite entstanden).
/// 3. **Genau einmal** – jede Golden-Datei wird an genau einer Stelle
///    verglichen (`matchesGoldenFile`: genau eine Testdatei, dort ein Aufruf),
///    jede Referenz zeigt auf eine vorhandene Datei in der einen Golden-Stelle,
///    und kein Golden liegt ohne Vergleich herum. Bildschirmfotos nach
///    `build/abnahme-bilder` sind keine Vergleiche (sie werden immer
///    geschrieben, nichts ist committet).
///
/// Interpolationen im Dateinamen (`goldens/bank_${variant.name}.png`) werden
/// mit den Prüfgrößen aus `test/helfer/pruefgroessen.dart` aufgelöst – nur so
/// lässt sich `bank_${…}.png` von `bank_feier_hoch_800x1280.png` unterscheiden.
/// Die pixelweisen Vergleiche selbst führt `test/ui/goldens_test.dart` aus.
void main() {
  test('Goldens liegen nur an einer Stelle: test/ui/goldens ist der einzige '
      'Golden-Ordner, test/abnahme/goldens gibt es nicht mehr, und keine PNG '
      'liegt sonst unter test/ (AK12)', () {
    final projekt = _projektVerzeichnis().path;
    final eintraege = Directory('$projekt/test')
        .listSync(recursive: true)
        .toList();

    final goldenOrdner =
        eintraege
            .whereType<Directory>()
            .map(_relativ)
            .where((pfad) => pfad.endsWith('/goldens'))
            .toList()
          ..sort();
    expect(
      goldenOrdner,
      ['test/ui/goldens'],
      reason:
          'Vergleichsbilder liegen nur in test/ui/goldens (AK12) – ein '
          'zweiter Golden-Ordner ist ein Doppel: '
          '${goldenOrdner.join(', ')}',
    );
    expect(
      Directory('$projekt/test/abnahme/goldens').existsSync(),
      isFalse,
      reason:
          'test/abnahme/goldens ist mit dem Zusammenlegen entfernt '
          '(AK12).',
    );

    final pngs =
        eintraege
            .whereType<File>()
            .map(_relativ)
            .where((pfad) => pfad.endsWith('.png'))
            .toList()
          ..sort();
    final fremde = pngs
        .where((pfad) => !pfad.startsWith('test/ui/goldens/'))
        .toList();
    expect(
      fremde,
      isEmpty,
      reason:
          'Unter test/ liegen Vergleichsbilder nur in test/ui/goldens '
          '(AK12); diese PNG liegen daneben: ${fremde.join(', ')}',
    );
    expect(
      pngs,
      isNotEmpty,
      reason:
          'In test/ui/goldens liegen Vergleichsbilder – die Abdeckung '
          'der Screens bleibt nach dem Zusammenlegen erhalten (AK12).',
    );
  });

  test('Die Doppelten sind entfernt: keine PNG unter test/ ist byte-identisch '
      'zu einer anderen (AK12)', () {
    final projekt = _projektVerzeichnis().path;
    final pngs =
        Directory('$projekt/test')
            .listSync(recursive: true)
            .whereType<File>()
            .where((datei) => datei.path.endsWith('.png'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));

    // Nur Dateien gleicher Länge können byte-identisch sein.
    final nachLaenge = <int, List<MapEntry<String, List<int>>>>{};
    for (final datei in pngs) {
      final bytes = datei.readAsBytesSync();
      nachLaenge
          .putIfAbsent(bytes.length, () => [])
          .add(MapEntry(_relativ(datei), bytes));
    }
    final doppelte = <String>[];
    for (final gruppe in nachLaenge.values) {
      for (var i = 0; i < gruppe.length; i++) {
        for (var j = i + 1; j < gruppe.length; j++) {
          if (_gleich(gruppe[i].value, gruppe[j].value)) {
            doppelte.add('${gruppe[i].key} = ${gruppe[j].key}');
          }
        }
      }
    }
    expect(
      doppelte,
      isEmpty,
      reason:
          'Byte-identische Vergleichsbilder sind Doppelten desselben '
          'Screens (AK12): ${doppelte.join('; ')}',
    );
  });

  test('Jeder Screen wird genau einmal geprüft: jede Golden-Datei gehört zu '
      'genau einer Vergleichsstelle in genau einer Testdatei, jede Referenz '
      'trifft eine vorhandene Datei in test/ui/goldens, und kein Golden liegt '
      'ohne Vergleich (AK12)', () {
    final projekt = _projektVerzeichnis().path;
    final goldens = Directory('$projekt/test/ui/goldens')
        .listSync()
        .whereType<File>()
        .map(_relativ)
        .where((pfad) => pfad.endsWith('.png'))
        .toSet();

    // Golden → Vergleichsstellen (Testdatei und Nummer des Aufrufs in ihr):
    // Ein zweiter Vergleich desselben Goldens in derselben Datei wäre ebenso
    // ein doppelt gerenderter Screen wie einer in einer zweiten Datei.
    final vergleicht = <String, Set<String>>{};
    final befunde = <String>[];
    for (final datei in _dartDateien()) {
      final pfad = _relativ(datei);
      // Nur ausführbarer Code zählt: Kommentar- und Dokumentationszeilen
      // dürfen keine Referenz vortäuschen.
      final code = _ohneKommentare(datei.readAsStringSync());
      final ordner = pfad.split('/')..removeLast();
      var aufruf = 0;
      for (final treffer in _goldenAufruf.allMatches(code)) {
        aufruf++;
        final stelle = '$pfad (Aufruf $aufruf)';
        final literal = treffer.group(1)!;
        // Fotos nach build/abnahme-bilder sind kein Vergleich.
        if (literal.contains('abnahme-bilder')) continue;
        final ziele = literal.contains(r'$')
            ? [
                for (final groesse in pruefgroessen)
                  _normalisieren([
                    ...ordner,
                    ...literal
                        .replaceAll(_interpolation, groesse.name)
                        .split('/'),
                  ]),
              ]
            : [
                _normalisieren([...ordner, ...literal.split('/')]),
              ];
        for (final ziel in ziele) {
          if (goldens.contains(ziel)) {
            vergleicht.putIfAbsent(ziel, () => <String>{}).add(stelle);
          } else {
            befunde.add(
              '$pfad vergleicht „$ziel“ – die Datei liegt nicht in '
              'test/ui/goldens (vorhanden: '
              '${File('$projekt/$ziel').existsSync()})',
            );
          }
        }
      }
    }

    final ohne =
        goldens.where((golden) => !vergleicht.containsKey(golden)).toList()
          ..sort();
    expect(
      ohne,
      isEmpty,
      reason:
          'Jede Golden-Datei gehört zu einem laufenden Vergleich – die '
          'Abdeckung geht durch das Zusammenlegen nicht verloren (AK12): '
          '${ohne.join(', ')}',
    );
    final doppelt =
        goldens
            .where((golden) => (vergleicht[golden]?.length ?? 0) > 1)
            .toList()
          ..sort();
    expect(
      doppelt,
      isEmpty,
      reason:
          'Jedes Golden wird an genau einer Stelle verglichen – in genau '
          'einer Testdatei und dort einmal –, derselbe Screen nicht doppelt '
          'gerendert (AK12): '
          '${doppelt.map((g) => '$g ← ${vergleicht[g]!.join(', ')}').join('; ')}',
    );
    expect(
      befunde,
      isEmpty,
      reason:
          'Golden-Vergleiche zeigen alle auf Dateien in '
          'test/ui/goldens (AK12): ${befunde.join('; ')}',
    );
  });
}

/// `matchesGoldenFile('<literal>')` – erstes Zeichenketten-Literal des Aufrufs
/// (über Zeilenumbrüche hinweg).
final _goldenAufruf = RegExp(r'''matchesGoldenFile\(\s*['"]([^'"]*)['"]''');

/// Interpolation in einem Golden-Literal: `${…}` oder `$name` – steht für
/// den Namen einer Prüfgröße.
final _interpolation = RegExp(r'(\$\{[^}]*\}|\$[A-Za-z_][A-Za-z0-9_]*)');

/// Byte-weiser Vergleich zweier Dateien.
bool _gleich(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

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

/// Löst `.`- und `..`-Segmente auf und setzt die Teile mit `/` zusammen.
String _normalisieren(List<String> teile) {
  final stapel = <String>[];
  for (final teil in teile) {
    if (teil.isEmpty || teil == '.') continue;
    if (teil == '..') {
      stapel.removeLast();
      continue;
    }
    stapel.add(teil);
  }
  return stapel.join('/');
}

/// Entfernt Zeilen- und Blockkommentare – übrig bleibt der ausführbare Code
/// einschließlich der Zeichenketten.
String _ohneKommentare(String quelltext) => quelltext
    .split('\n')
    .where((zeile) => !zeile.trimLeft().startsWith('//'))
    .join('\n')
    .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
