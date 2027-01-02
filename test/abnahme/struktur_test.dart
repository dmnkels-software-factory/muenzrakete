import 'dart:io';
import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';

import '../helfer/companion_pruefung.dart'
    show
        companionViewports,
        fotoViewportNormal,
        fotoViewportsLangsam,
        viewportHochGross,
        viewportHochKlein,
        viewportQuerGross,
        viewportQuerKlein;
import '../helfer/pruefgroessen.dart';

/// Struktur der Testsuite (Issue „Testsuite verschlanken“) – Prüfungen am
/// Projekt, wie es im Branch liegt. AP1: das Tag `langsam` und eine Auflösung
/// je Bildschirmfoto-Test (Akzeptanzkriterien 1, 2, 3 und 5). AP2: die
/// Regressionssuite der Orte – genau eine Suite, die bisherigen Dateien
/// entfernt, Kopfkommentar Funktion → Testname, die Liste in
/// `test/REGRESSION.md` (Akzeptanzkriterien 6, 7 und 8). AP3: dasselbe für
/// die Regressionssuite der Minispiele (Akzeptanzkriterien 9, 10 und 11).
/// AP4: dasselbe für die Regressionssuite der Bank (Akzeptanzkriterien 12,
/// 13 und 14). AP5: dasselbe für die Regressionssuite der Garderobe
/// (Akzeptanzkriterien 15, 16 und 17). AP6: dasselbe für die Regressionssuite
/// zum Speichern (Akzeptanzkriterien 18, 19 und 20). AP7: dasselbe für die
/// Regressionssuite zu den Fehlerberichten (Akzeptanzkriterien 21, 22 und 23).
/// AP8: der README-Abschnitt „Laufzeiten der Testsuite“ mit beiden Befehlen
/// und gemessenen Zeiten sowie die Prüfung, dass keine Unit-Test-Datei in
/// `test/REGRESSION.md` als entfernt gelistet ist (Akzeptanzkriterien 24 und
/// 27).
///
/// Diese Datei prüft nur Dateien und Text – sie startet keine App, macht
/// keine Fotos und trägt kein Tag: Sie läuft im normalen Lauf
/// (`flutter test --exclude-tags langsam`) und im Abnahme-Befehl
/// (`flutter test test/abnahme`). Das Verhalten der beiden Filter-Befehle
/// selbst (Akzeptanzkriterium 4) prüft der Runner-Lauf der Factory.
///
/// Begriffe der Prüfung:
///
/// - **Bildschirmfoto-Test** – ein Vergleich mit einer Golden-Datei unter
///   `test/ui/goldens/` (der Screen wird gerendert und pixelweise mit dem
///   committeden Referenzbild verglichen: `matchesGoldenFile(…)`), dazu die
///   reinen Foto-Tests – Tests, deren Name „Foto …“ lautet und die nur ein
///   Bild nach `build/abnahme-bilder/` schreiben. Fotos, die ein
///   Verhaltenstest nebenbei macht (Helfer wie `fotografieren(tester, name)`),
///   sind keine Bildschirmfoto-Tests: Sie prüfen weiter in allen Prüfgrößen.
/// - **Screen** – der Name der Golden-Datei ohne die Prüfgröße; bei Fotos
///   der Bildname ohne den Viewport.
/// - **Prüfgröße / Auflösung** – das Suffix `_<format>_<breite>x<hoehe>` im
///   Bildnamen (`quer_1920x1200`), bei interpolierten Namen aufgelöst über
///   die Prüfgrößen aus `test/helfer/pruefgroessen.dart` und die Viewports
///   aus `test/helfer/companion_pruefung.dart`.
/// - **weitere Auflösung** – jede Prüfgröße außer der des normalen Laufs
///   (1920×1200, die der Zielgeräte).
///
/// Die Muster stehen in benannten Feldern und sind so zusammengesetzt, dass
/// diese Datei sich nicht selbst trifft – der Scan nimmt sie nicht aus.
void main() {
  group('AK1: dart_test.yaml deklariert das Tag langsam', () {
    test('dart_test.yaml deklariert das Tag langsam: Im Projektverzeichnis liegt '
        'die Datei, unter dem Schlüssel „tags“ steht „langsam“ – und der '
        'Eintrag überspringt nichts, `flutter test --tags langsam` führt die '
        'getaggten Tests aus (Issue „Testsuite verschlanken“, AP1)', () {
      final datei = File('${_projektVerzeichnis().path}/dart_test.yaml');
      expect(
        datei.existsSync(),
        isTrue,
        reason:
            'dart_test.yaml liegt im Projektverzeichnis (neben pubspec.yaml) '
            '– genau dort liest der Test-Runner seine Tags. Ohne die '
            'Deklaration kennt der Runner das Tag „$_tag“ nicht.',
      );

      final yaml = _yamlBaum(datei.readAsStringSync());
      expect(
        yaml.keys,
        contains('tags'),
        reason:
            'dart_test.yaml braucht die Zuordnung „tags“ – unter ihr werden '
            'die Tags deklariert (gefunden: ${yaml.keys.join(', ')}).',
      );
      final tags = yaml['tags'];
      expect(
        tags,
        isA<Map<String, Object?>>(),
        reason:
            'Unter „tags“ steht die Zuordnung der Tags (Tag → Einstellungen), '
            'damit der Runner das Tag kennt (gefunden: $tags).',
      );
      final tagZuordnung = tags as Map<String, Object?>;
      expect(
        tagZuordnung,
        contains(_tag),
        reason:
            'Unter „tags“ ist das Tag „$_tag“ deklariert, mit '
            '`flutter test --tags $_tag` nur die langsamen Tests laufen '
            '(unter „tags“ gefunden: ${tagZuordnung.keys.join(', ')}).',
      );

      // Der Eintrag des Tags überspringt nichts: Der langsame Lauf führt
      // die getaggten Tests aus (alle Auflösungen vor dem Release).
      final eintrag = tagZuordnung[_tag];
      final skip = eintrag is Map ? eintrag['skip'] : null;
      expect(
        skip == null || skip == false || skip == 'false',
        isTrue,
        reason:
            'Unter „tags: $_tag“ steht kein „skip“ (gefunden: $skip) – '
            'sonst liefe `flutter test --tags $_tag` grün durch, ohne die '
            'Bildschirmfotos der weiteren Auflösungen zu vergleichen.',
      );
    });
  });

  group('AK2: Bildschirmfoto-Tests in weiteren Auflösungen tragen das Tag langsam '
      'und liegen unter test/langsam/', () {
    test('Jeder Golden-Vergleich in einer weiteren Auflösung liegt in einer '
        'Datei unter test/langsam/, die das Tag langsam trägt – und jedes '
        'weitere Golden eines Screens wird dort genau einmal verglichen (Issue '
        '„Testsuite verschlanken“, AP1)', () {
      final befunde = <String>[];
      var weitere = 0;

      // (a) Jeder Vergleich einer weiteren Auflösung: getaggt und unter
      //     test/langsam/.
      for (final datei in _dateien) {
        for (final bild in datei.bilder.where((b) => !b.foto)) {
          for (final pfad in bild.pfade) {
            final groesse = _groesseVon(pfad);
            if (groesse == null || groesse == _normal) continue;
            weitere++;
            if (!datei.unterLangsam || !datei.getaggt) {
              befunde.add(
                '${bild.stelle} vergleicht „${_bildName(pfad)}“ (weitere '
                'Auflösung), aber ${[if (!datei.unterLangsam) 'liegt nicht unter $_langsamOrdner/', if (!datei.getaggt) 'trägt das Tag „$_tag“ nicht'].join(' und ')}.',
              );
            }
          }
        }
      }

      // (b) Aus Sicht der Golden-Dateien: Jede Golden-Datei in einer
      //     weiteren Auflösung wird genau einmal verglichen – in einer
      //     getaggten Datei unter test/langsam/. Die Varianten bleiben
      //     also alle erhalten (nur getaggt und verschoben).
      for (final golden in _goldenDateien()) {
        final groesse = _groesseVon(golden);
        if (groesse == null || groesse == _normal) continue;
        final stellen = [
          for (final datei in _dateien)
            for (final bild in datei.bilder)
              if (bild.pfade.any((p) => p.endsWith('/$golden')))
                '${datei.unterLangsam && datei.getaggt ? '' : 'UNGETAGGT '}'
                    '${bild.stelle}',
        ];
        if (stellen.length != 1) {
          befunde.add(
            '$_goldenOrdner/$golden wird ${stellen.length}-mal '
            'verglichen – erwartet ist genau ein getaggter Vergleich '
            'unter $_langsamOrdner/ (${stellen.join('; ')}).',
          );
        } else if (stellen.single.startsWith('UNGETAGGT ')) {
          befunde.add(
            '$_goldenOrdner/$golden wird nur ungetaggt verglichen: '
            '${stellen.single.substring('UNGETAGGT '.length)} – die '
            'weitere Auflösung läuft sonst im normalen Lauf.',
          );
        }
      }

      expect(
        weitere,
        greaterThan(0),
        reason:
            'Die weiteren Auflösungen der Goldens bleiben erhalten – '
            'der Scan muss welche finden (Prüfgrößen: '
            '${_groessenListen().values.expand((n) => n).toSet().join(', ')}).',
      );
      expect(
        befunde,
        isEmpty,
        reason:
            'Jeder Bildschirmfoto-Test in einer weiteren Auflösung trägt '
            'das Tag „$_tag“ und liegt unter $_langsamOrdner/, damit er '
            'nur vor dem Release läuft:\n${befunde.join('\n')}',
      );
    });

    test('Unter test/langsam/ liegt nur eine Datei, die Bildschirmfotos macht, '
        'und jede trägt das Tag langsam als Annotation über „library;“ am '
        'Dateianfang; außerhalb von test/langsam/ trägt keine Dart-Datei '
        'unter test/ das Tag (Issue „Testsuite verschlanken“, AP1)', () {
      expect(
        Directory('${_projektVerzeichnis().path}/$_langsamOrdner').existsSync(),
        isTrue,
        reason:
            'Der Ordner $_langsamOrdner/ existiert – dort liegen die '
            'Bildschirmfoto-Tests der weiteren Auflösungen.',
      );
      final imLangsamOrdner = _dateien.where((d) => d.unterLangsam).toList();
      expect(
        imLangsamOrdner,
        isNotEmpty,
        reason:
            'Unter $_langsamOrdner/ liegen Testdateien – sonst liefe der '
            'langsame Lauf (`flutter test --tags $_tag`) ins Leere.',
      );

      final befunde = <String>[];
      for (final datei in imLangsamOrdner) {
        if (!datei.konvention) {
          befunde.add(
            '${datei.pfad} trägt das Tag „$_tag“ nicht in der '
            'vereinbarten Form (Annotation über „library;“ am '
            'Dateianfang) – der Runner würde die Datei im normalen Lauf '
            'ausführen und im langsamen auslassen.',
          );
        }
        if (datei.bilder.isEmpty) {
          befunde.add(
            '${datei.pfad} liegt unter $_langsamOrdner/, macht aber '
            'kein Bildschirmfoto (kein matchesGoldenFile-Aufruf) – '
            'dort gehören nur Bildschirmfoto-Tests hin: Ein Verhaltens- '
            'oder Unit-Test liefe sonst nur im langsamen Lauf und '
            'fehlte im normalen Lauf.',
          );
        }
      }
      for (final datei in _dateien.where((d) => !d.unterLangsam)) {
        if (datei.getaggt) {
          befunde.add(
            '${datei.pfad} trägt das Tag „$_tag“, liegt aber außerhalb '
            'von $_langsamOrdner/ – so liefe die Datei im normalen Lauf '
            'und im Abnahme-Befehl nicht, obwohl sie dort hingehört.',
          );
        }
      }
      expect(
        befunde,
        isEmpty,
        reason:
            'Unter $_langsamOrdner/ liegen nur getaggte '
            'Bildschirmfoto-Tests, und das Tag „$_tag“ trägt keine '
            'Datei außerhalb:\n${befunde.join('\n')}',
      );
    });

    test('Reine Foto-Tests (Tests namens „Foto …“) in einem weiteren Viewport '
        'liegen nur unter test/langsam/ – ungetaggt gibt es je Screen nur das '
        'Foto in der Auflösung der Zielgeräte (Issue „Testsuite verschlanken“, '
        'AP1)', () {
      final befunde = <String>[];
      for (final datei in _dateien.where((d) => !d.getaggt)) {
        for (final bild in datei.reineFotos) {
          for (final pfad in bild.pfade) {
            final groesse = _groesseVon(pfad);
            if (groesse != null && groesse != _normal) {
              befunde.add(
                '${bild.stelle} (reines Foto) fotografiert '
                '„${_bildName(pfad)}“ – ein reines Foto in einer '
                'weiteren Auflösung außerhalb von $_langsamOrdner/.',
              );
            }
          }
        }
      }
      expect(
        befunde,
        isEmpty,
        reason:
            'Reine Foto-Tests in weiteren Viewports tragen das Tag '
            '„$_tag“ und liegen unter $_langsamOrdner/:\n'
            '${befunde.join('\n')}',
      );
    });
  });

  group(
    'AK3: Je Screen bleibt genau ein ungetaggter Bildschirmfoto-Test in genau '
    'einer Auflösung',
    () {
      test('Jeder Screen hat genau einen ungetaggten Golden-Vergleich, und der '
          'ist in genau einer Auflösung: 1920×1200, die der Zielgeräte (Issue '
          '„Testsuite verschlanken“, AP1)', () {
        expect(
          aufloesungNormal.name,
          _normal,
          reason:
              'Die Auflösung des normalen Laufs ist die der Zielgeräte '
              '(Anforderung 3: 1920×1200) – aufloesungNormal aus '
              'test/helfer/pruefgroessen.dart nennt '
              '„${aufloesungNormal.name}“.',
        );
        expect(
          aufloesungNormal.groesse,
          const Size(1920, 1200),
          reason:
              '1920×1200 sind die Maße der Zielauflösung (Fire HD 10 / '
              'Lenovo Tab M10 Plus).',
        );

        // Screen → ungetaggte Vergleichsstellen mit ihrer Prüfgröße.
        final stellen = <String, List<String>>{};
        final befunde = <String>[];
        for (final datei in _dateien.where((d) => !d.getaggt)) {
          for (final bild in datei.bilder.where((b) => !b.foto)) {
            for (final pfad in bild.pfade) {
              final groesse = _groesseVon(pfad);
              if (groesse == null) {
                befunde.add(
                  '${bild.stelle} vergleicht „${_bildName(pfad)}“ – der '
                  'Name nennt keine Prüfgröße '
                  '(`_<format>_<breite>x<hoehe>`).',
                );
                continue;
              }
              final screen = _screenVon(_bildName(pfad), groesse);
              stellen
                  .putIfAbsent(screen, () => [])
                  .add('${bild.stelle} ($groesse)');
            }
          }
        }

        // Jeder Screen: die vor AP1 (elf Golden-Screens und die Feiern,
        // wie die Abnahme testsuite_ap7_nur_querformat_test.dart sie
        // zählt) und jeder, für den eine Golden-Datei liegt.
        final screens = <String>{..._screensVorAp1};
        for (final golden in _goldenDateien()) {
          final groesse = _groesseVon(golden);
          if (groesse != null) screens.add(_screenVon(golden, groesse));
        }
        for (final screen in screens.toList()..sort()) {
          final gefunden = stellen[screen] ?? const [];
          if (gefunden.isEmpty) {
            befunde.add(
              '„$screen“ hat keinen ungetaggten Golden-Vergleich mehr – '
              'der Screen verliert seine Abdeckung im normalen Lauf.',
            );
          } else if (gefunden.length != 1) {
            befunde.add(
              '„$screen“ hat ${gefunden.length} ungetaggte '
              'Golden-Vergleiche, erwartet ist genau einer: '
              '${gefunden.join('; ')}.',
            );
          } else if (!gefunden.single.endsWith('($_normal)')) {
            befunde.add(
              '„$screen“ wird ungetaggt nicht in der Auflösung der '
              'Zielgeräte verglichen: ${gefunden.single} – erwartet ist '
              '$_normal.',
            );
          }
        }

        expect(
          stellen,
          isNotEmpty,
          reason:
              'Der normale Lauf vergleicht Goldens – der Scan findet '
              'welche.',
        );
        expect(
          befunde,
          isEmpty,
          reason:
              'Je Screen bleibt genau ein ungetaggter Golden-Vergleich, in '
              'genau einer Auflösung ($_normal):\n${befunde.join('\n')}',
        );
      });

      test(
        'Jeder Screen mit reinen Foto-Tests hat genau ein ungetaggtes Foto – '
        'im Viewport der Zielgeräte (Issue „Testsuite verschlanken“, AP1)',
        () {
          // Screen (Foto) → ungetaggte Foto-Stellen mit ihrem Viewport.
          final stellen = <String, List<String>>{};
          final befunde = <String>[];
          // Jeder Screen, für den es reine Foto-Tests gibt – getaggt oder
          // nicht: Fehlt das ungetaggte Foto (gelöscht oder mit getaggt),
          // fehlt der Screen im normalen Lauf.
          final screens = <String>{};
          for (final datei in _dateien) {
            for (final bild in datei.reineFotos) {
              for (final pfad in bild.pfade) {
                final viewport = _groesseVon(pfad);
                if (viewport == null) continue;
                final screen = _screenVon(_bildName(pfad), viewport);
                screens.add(screen);
                if (!datei.getaggt) {
                  stellen
                      .putIfAbsent(screen, () => [])
                      .add('${bild.stelle} ($viewport)');
                }
              }
            }
          }

          expect(
            screens,
            isNotEmpty,
            reason:
                'Es gibt reine Foto-Tests (Orte und Minispiele mit '
                'mehrzeiligem Kosmo-Text) – der Scan muss Screens finden.',
          );
          for (final screen in screens.toList()..sort()) {
            final gefunden = stellen[screen] ?? const [];
            if (gefunden.isEmpty) {
              befunde.add(
                '„${_lesbar(screen)}“ (Foto) hat kein ungetaggtes Foto '
                'mehr – der Screen verliert sein Foto im normalen Lauf.',
              );
            } else if (gefunden.length != 1) {
              befunde.add(
                '„${_lesbar(screen)}“ (Foto) hat ${gefunden.length} '
                'ungetaggte Foto-Tests, erwartet ist genau einer: '
                '${gefunden.join('; ')}.',
              );
            } else if (!gefunden.single.endsWith('($_normal)')) {
              befunde.add(
                '„${_lesbar(screen)}“ (Foto) wird ungetaggt nicht im '
                'Viewport der Zielgeräte fotografiert: ${gefunden.single} – '
                'erwartet ist $_normal.',
              );
            }
          }

          expect(
            befunde,
            isEmpty,
            reason:
                'Je Screen mit reinen Foto-Tests bleibt genau ein '
                'ungetaggtes Foto, in genau einem Viewport ($_normal):\n'
                '${befunde.join('\n')}',
          );
        },
      );
    },
  );

  group('AK5: Kein Unit-Test trägt das Tag langsam', () {
    test('Keine Unit-Test-Datei trägt das Tag langsam – weder als Annotation '
        'noch als tags:-Argument; zu den Unit-Tests zählen alle Dart-Dateien '
        'unter test/unit/ und die Testdateien direkt unter test/ (Issue '
        '„Testsuite verschlanken“, AP1)', () {
      final unit = _dateien.where((d) => d.inUnit).toList();
      expect(
        unit,
        isNotEmpty,
        reason:
            'Unter $_unitOrdner/ und direkt unter test/ liegen die '
            'Unit-Tests (Tests und Helfer) – der Scan muss welche finden.',
      );
      final getaggt = unit.where((d) => d.getaggt).map((d) => d.pfad).toList();
      expect(
        getaggt,
        isEmpty,
        reason:
            'Unit-Tests bleiben vollständig und ohne Tag im normalen Lauf; '
            'diese Dateien tragen das Tag „$_tag“: ${getaggt.join(', ')}.',
      );
    });
  });

  group(
    'AK6: Die Abnahmetests zu den Orten liegen in genau einer Regressionssuite '
    'test/abnahme/orte_test.dart; die bisherigen Testdateien der Orte sind '
    'entfernt',
    () {
      test(
        'Unter test/abnahme/ liegt genau eine Regressionssuite der Orte – '
        'test/abnahme/orte_test.dart –, die fünf bisherigen Orte-Dateien sind '
        'aus dem ganzen test/-Baum entfernt und keiner ihrer Tests lebt in '
        'einer anderen Abnahme-Datei unter anderem Namen weiter (Issue '
        '„Testsuite verschlanken“, AP2)',
        () {
          final projekt = _projektVerzeichnis().path;
          final befunde = <String>[];

          // Die eine Suite der Orte liegt im Branch.
          if (!File('$projekt/$_orteSuite').existsSync()) {
            befunde.add(
              '$_orteSuite fehlt – die Regressionssuite der Orte liegt nicht '
              'im Branch (README und $_regressionDatei nennen sie schon).',
            );
          }

          // Genau eine: Keine weitere Abnahme-Datei heißt nach dem Bereich
          // (etwa `orte_teil2_test.dart`). Die bisherigen Dateien meldet der
          // nächste Schritt.
          const ordner = '$_abnahmeOrdner/';
          for (final datei in _dateien) {
            if (!datei.pfad.startsWith(ordner) ||
                !datei.pfad.endsWith('_test.dart') ||
                datei.pfad == _orteSuite ||
                _orteDateienVorAp2.contains(datei.pfad)) {
              continue;
            }
            final name = datei.pfad.substring(
              ordner.length,
              datei.pfad.length - '_test.dart'.length,
            );
            if (RegExp(r'(^|_)orte($|_)').hasMatch(name)) {
              befunde.add(
                '${datei.pfad} heißt wie eine weitere Suite der Orte – die '
                'Abnahmetests der Orte lägen damit nicht in genau einer Suite.',
              );
            }
          }

          // Die bisherigen Dateien sind entfernt – nicht nur verschoben.
          for (final alt in _orteDateienVorAp2) {
            if (File('$projekt/$alt').existsSync()) {
              befunde.add(
                '$alt liegt noch im Branch – die bisherige Testdatei der '
                'Orte ist nicht entfernt.',
              );
            }
          }

          // Und ihre Tests leben in keiner anderen Abnahme-Datei weiter
          // (unter anderem Namen verschoben oder hineinkopiert).
          for (final datei in _dateien) {
            if (datei.pfad == _orteSuite ||
                !(datei.pfad.startsWith(ordner) ||
                    datei.pfad.startsWith('$_langsamOrdner/'))) {
              continue;
            }
            for (final test in _tests(datei.code)) {
              for (final stamm in _orteTestNamensStemmeVorAp2) {
                if (test.name.contains(stamm)) {
                  befunde.add(
                    '${datei.pfad}:${test.zeile} hat weiter den früheren '
                    'Orte-Test „$stamm …“ – die bisherigen Testdateien der '
                    'Orte sind damit nicht entfernt.',
                  );
                }
              }
            }
          }

          expect(
            befunde,
            isEmpty,
            reason:
                'Die Abnahmetests der Orte liegen in genau einer Suite '
                '($_orteSuite), die bisherigen Testdateien der Orte sind '
                'entfernt:\n${befunde.join('\n')}',
          );
        },
      );
    },
  );

  group(
    'AK7: Jede aktuelle Funktion der Orte hat in der Suite genau einen '
    'Regressionstest; der Kopfkommentar der Suite listet Funktion → Testname',
    () {
      test(
        'Der Kopfkommentar von test/abnahme/orte_test.dart listet Funktion → '
        'Testname: Jede Zeile der Form „- <Funktion> → „<Testname>““ nennt '
        'genau einen Test der Suite, jeder Test der Suite steht in genau einer '
        'Zeile, keine Funktion steht doppelt, kein Test ist übersprungen '
        '(Issue „Testsuite verschlanken“, AP2)',
        () {
          final suite = _orteSuiteLesen();
          final befunde = <String>[];

          // Jeder Test hat einen wörtlichen, nicht interpolierten Namen –
          // nur so kann der Kopfkommentar (und REGRESSION.md) ihn nennen.
          for (final test in suite.tests) {
            if (!test.woerlich) {
              befunde.add(
                '${suite.pfad}:${test.zeile}: Der Test hat keinen wörtlichen '
                'Namen – der Kopfkommentar kann ihn nicht als '
                '„Funktion → Testname“ nennen.',
              );
            } else if (test.interpoliert) {
              befunde.add(
                '${suite.pfad}:${test.zeile}: Der Testname „${_lesbar(test.name)}“ '
                'ist interpoliert – der Kopfkommentar kann ihn nicht wörtlich '
                'nennen.',
              );
            }
          }

          // Kein Test der Suite ist übersprungen: Ein übersprungener Test
          // prüft nichts und ist kein Regressionstest.
          for (final skip in RegExp(r'\bskip\s*:').allMatches(suite.code)) {
            final davor = suite.tests.where((t) => t.offset <= skip.start);
            final name = davor.isEmpty ? '' : ' beim Test „${_lesbar(davor.last.name)}“';
            befunde.add(
              '${suite.pfad}:${_zeile(suite.code, skip.start)}: „skip:“'
              '$name – ein übersprungener Test ist kein Regressionstest, die '
              'Funktion hat keinen laufenden Test.',
            );
          }

          // Zeilen des Kopfkommentars.
          final zeilen = <({int zeile, String funktion, String testname})>[];
          for (final kommentar in _kopfKommentar(suite)) {
            // Nur Zeilen mit Spiegelstrich sind Zuordnungen (eine
            // Überschrift wie „Funktion → Testname:“ zählt nicht).
            if (!_listenZeile.hasMatch(kommentar.text) ||
                !kommentar.text.contains('→')) {
              continue;
            }
            final zeile = _kopfZeile(kommentar.text);
            if (zeile == null) {
              befunde.add(
                '${suite.pfad}:${kommentar.zeile}: Die Zeile des '
                'Kopfkommentars hat einen Pfeil, aber nicht die Form '
                '`- <Funktion> → „<Testname>“`: ${kommentar.text.trim()}',
              );
            } else {
              zeilen.add((
                zeile: kommentar.zeile,
                funktion: zeile.funktion,
                testname: zeile.testname,
              ));
            }
          }

          final tests = suite.tests
              .where((t) => t.woerlich && !t.interpoliert)
              .toList();
          expect(
            tests,
            isNotEmpty,
            reason:
                '${suite.pfad} enthält Tests mit wörtlichem Namen – die '
                'Regressionssuite der Orte prüft etwas.',
          );
          expect(
            zeilen,
            isNotEmpty,
            reason:
                'Der Kopfkommentar von ${suite.pfad} (vor „void main“) listet '
                'in Zeilen der Form `- <Funktion> → „<Testname>“` jede '
                'Funktion mit ihrem Test.',
          );

          // Jede Zeile nennt genau einen Test der Suite …
          for (final zeile in zeilen) {
            if (!tests.any(
              (t) => _normalisiert(t.name) == _normalisiert(zeile.testname),
            )) {
              befunde.add(
                '${suite.pfad}:${zeile.zeile}: Der Kopfkommentar nennt den '
                'Test „${zeile.testname}“ – die Suite hat keinen Test mit '
                'diesem Namen.',
              );
            }
          }
          // … und jeder Test steht in genau einer Zeile.
          for (final test in tests) {
            final nennungen = zeilen.where(
              (z) => _normalisiert(z.testname) == _normalisiert(test.name),
            );
            if (nennungen.isEmpty) {
              befunde.add(
                '${suite.pfad}:${test.zeile}: Der Test „${_lesbar(test.name)}“ '
                'steht in keiner Zeile des Kopfkommentars – seine Funktion '
                'ist nicht zugeordnet.',
              );
            } else if (nennungen.length > 1) {
              befunde.add(
                '${suite.pfad}:${test.zeile}: Der Test „${_lesbar(test.name)}“ '
                'steht in ${nennungen.length} Zeilen des Kopfkommentars '
                '(Zeilen ${nennungen.map((z) => z.zeile).join(', ')}).',
              );
            }
          }
          // Der Testname selbst ist eindeutig, und keine Funktion hat zwei
          // Zeilen – sonst hätte sie zwei Regressionstests.
          final namen = <String, List<int>>{};
          final funktionen = <String, List<int>>{};
          for (final t in tests) {
            namen.putIfAbsent(_normalisiert(t.name), () => []).add(t.zeile);
          }
          for (final z in zeilen) {
            funktionen
                .putIfAbsent(_normalisiert(z.funktion), () => [])
                .add(z.zeile);
          }
          for (final eintrag in namen.entries) {
            if (eintrag.value.length > 1) {
              befunde.add(
                '${suite.pfad}: Der Testname „${_lesbar(eintrag.key)}“ steht '
                '${eintrag.value.length}-mal in der Suite (Zeilen '
                '${eintrag.value.join(', ')}) – ein Doppeltes.',
              );
            }
          }
          for (final eintrag in funktionen.entries) {
            if (eintrag.value.length > 1) {
              befunde.add(
                '${suite.pfad}: Die Funktion „${eintrag.key}“ steht in '
                '${eintrag.value.length} Zeilen des Kopfkommentars (Zeilen '
                '${eintrag.value.join(', ')}) – sie hat damit mehr als einen '
                'Regressionstest.',
              );
            }
          }

          expect(
            befunde,
            isEmpty,
            reason:
                'Der Kopfkommentar der Suite listet Funktion → Testname, '
                '1:1 mit den Tests der Suite:\n${befunde.join('\n')}',
          );
        },
      );

      test(
        'Jede aktuelle Funktion der Orte hat in der Suite genau einen '
        'Regressionstest: Für jede Funktion der bisherigen Orte-Tests (Spielwelt '
        'aus der Registry, großes Sparschwein mit Sparziel, jeden Ort öffnen '
        'und zurück, Zusatz-Ort aus der Registry, Kosmo mit mehrzeiligem '
        'Hinweis in Geldstadt, Einkaufsladen und Bank, antippbare Aktionen, '
        'Ortskacheln im Entwurfsaufbau und nach der Rückkehr, UI-Prüfung mit '
        'SafeArea, Durchspielen, Golden-Ablauf) steht eine Zeile Funktion → '
        'Testname im Kopfkommentar (Issue „Testsuite verschlanken“, AP2)',
        () {
          final suite = _orteSuiteLesen();
          final befunde = <String>[];

          final texte = <String>[];
          for (final kommentar in _kopfKommentar(suite)) {
            final zeile = _kopfZeile(kommentar.text);
            if (zeile != null) {
              texte.add('${zeile.funktion} ${zeile.testname}'.toLowerCase());
            }
          }
          expect(
            texte,
            isNotEmpty,
            reason:
                'Der Kopfkommentar von ${suite.pfad} listet Funktion → '
                'Testname.',
          );

          for (final funktion in _orteFunktionen) {
            if (!texte.any(
              (text) => funktion.wortgruppen.every(
                (gruppe) => gruppe.any((wort) => text.contains(wort)),
              ),
            )) {
              final gesucht = funktion.wortgruppen
                  .map((gruppe) => gruppe.join(' / '))
                  .join(' und ');
              final vorhanden = texte.map((t) => '  - $t').join('\n');
              befunde.add(
                'Kein Regressionstest für: ${funktion.funktion}\n'
                '    (gesucht im Kopfkommentar nach: $gesucht; dort stehen '
                'nur:\n$vorhanden)',
              );
            }
          }

          expect(
            befunde,
            isEmpty,
            reason:
                'Jede aktuelle Funktion der Orte hat in $_orteSuite genau '
                'einen Regressionstest:\n${befunde.join('\n')}',
          );
        },
      );
    },
  );

  group(
    'AK8: Jede entfernte Testdatei der Orte ist in test/REGRESSION.md mit dem '
    'verbleibenden Test gelistet',
    () {
      test(
        'Der Orte-Abschnitt von test/REGRESSION.md listet jede der fünf '
        'bisherigen Orte-Dateien in einer Tabellenzeile, jede gelistete Datei '
        'ist wirklich entfernt, und jede Zeile nennt einen Test, der in seiner '
        'Suite wörtlich existiert (Issue „Testsuite verschlanken“, AP2)',
        () {
          final projekt = _projektVerzeichnis().path;
          final befunde = <String>[];
          final datei = File('$projekt/$_regressionDatei');

          expect(
            datei.existsSync(),
            isTrue,
            reason:
                '$_regressionDatei liegt im Branch und listet die '
                'entfernten Abnahme-Dateien mit dem verbleibenden Test '
                '(Anforderung 9).',
          );

          final text = datei.readAsStringSync();
          final tabelle = _regressionTabelle(text, RegExp(r'\bOrte\b'));
          final abschnitte = RegExp(
            r'^#{1,6}\s+(.*)$',
            multiLine: true,
          ).allMatches(text).map((m) => m[1]!.trim()).toList();
          expect(
            tabelle.abschnitt,
            isNotNull,
            reason:
                '$_regressionDatei hat einen Abschnitt der Orte (Überschrift '
                'mit „Orte“, z. B. „## Orte (AP2) – Suite orte_test.dart“) '
                'mit der Tabelle der entfernten Orte-Dateien – gefunden wurden '
                'nur die Abschnitte: ${abschnitte.join(' | ')}',
          );

          // Jede der bisherigen Orte-Dateien steht in mindestens einer Zeile.
          final gelistet = <String, List<int>>{};
          for (final zeile in tabelle.zeilen) {
            gelistet.putIfAbsent(zeile.links, () => []).add(zeile.zeile);
          }
          for (final alt in _orteDateienVorAp2) {
            if (!gelistet.containsKey(alt)) {
              befunde.add(
                '„$alt“ ist nicht gelistet – jede entfernte Testdatei der '
                'Orte braucht eine Zeile mit dem verbleibenden Test.',
              );
            }
          }

          // Jede Zeile: ein Pfad unter test/abnahme/, die Datei ist wirklich
          // entfernt, und der verbleibende Test existiert in seiner Suite.
          final pfeil = RegExp(r'^(.+?)\s*→\s*(.+)$');
          final suiteNamen = <String, List<String>?>{};
          final nochDa = <String, List<int>>{};
          final suiteFehlt = <String, List<int>>{};
          final zeilenBefunde = <String>[];
          for (final zeile in tabelle.zeilen) {
            if (!zeile.links.startsWith('$_abnahmeOrdner/') ||
                !zeile.links.endsWith('.dart')) {
              zeilenBefunde.add(
                'Zeile ${zeile.zeile}: „${zeile.links}“ ist kein Pfad einer '
                'Datei unter $_abnahmeOrdner/.',
              );
              continue;
            }
            if (File('$projekt/${zeile.links}').existsSync()) {
              nochDa.putIfAbsent(zeile.links, () => []).add(zeile.zeile);
            }

            final rest = pfeil.firstMatch(zeile.rechts);
            final zitat = rest == null
                ? null
                : _zitatInhalt(rest[2]!.trim());
            if (rest == null || zitat == null || zitat.isEmpty) {
              zeilenBefunde.add(
                'Zeile ${zeile.zeile}: „${zeile.rechts}“ nennt den '
                'verbleibenden Test nicht in der Form '
                '`<Suite> → „<Testname>“`.',
              );
              continue;
            }
            final suite = rest[1]!.trim();
            if (!suiteNamen.containsKey(suite)) {
              final dateiDerSuite = File('$projekt/$suite');
              suiteNamen[suite] = dateiDerSuite.existsSync()
                  ? [
                      for (final t in _tests(
                        _ohneKommentare(dateiDerSuite.readAsStringSync()),
                      ))
                        _normalisiert(t.name),
                    ]
                  : null;
            }
            final namen = suiteNamen[suite];
            if (namen == null) {
              suiteFehlt.putIfAbsent(suite, () => []).add(zeile.zeile);
            } else if (!namen.contains(_normalisiert(zitat))) {
              zeilenBefunde.add(
                'Zeile ${zeile.zeile}: Der verbleibende Test „$zitat“ '
                'existiert in $suite nicht (kein Test mit diesem wörtlichen '
                'Namen).',
              );
            }
          }
          for (final eintrag in nochDa.entries) {
            befunde.add(
              '„${eintrag.key}“ ist in Zeile ${_zeilenListe(eintrag.value)} '
              'als entfernt gelistet, liegt aber noch im Branch.',
            );
          }
          for (final eintrag in suiteFehlt.entries) {
            befunde.add(
              'Zeile ${_zeilenListe(eintrag.value)} nennen verbleibende '
              'Tests in ${eintrag.key} – die Datei fehlt im Branch.',
            );
          }
          befunde.addAll(zeilenBefunde);

          expect(
            befunde,
            isEmpty,
            reason:
                'Jede entfernte Testdatei der Orte ist in '
                '$_regressionDatei mit dem verbleibenden Test gelistet:\n'
                '${befunde.join('\n')}',
          );
        },
      );
    },
  );

  group(
    'AK9: Die Abnahmetests zu den Minispielen liegen in genau einer '
    'Regressionssuite test/abnahme/minispiele_test.dart; die bisherigen '
    'Testdateien der Minispiele sind entfernt',
    () {
      test(
        'Unter test/abnahme/ liegt genau eine Regressionssuite der Minispiele – '
        'test/abnahme/minispiele_test.dart –, die acht bisherigen '
        'Minispiele-Dateien sind aus dem ganzen test/-Baum entfernt, keiner '
        'ihrer Tests lebt in einer anderen Abnahme-Datei unter anderem Namen '
        'weiter und kein Test der Suite steht ein zweites Mal in einer anderen '
        'Abnahme-Datei (Issue „Testsuite verschlanken“, AP3)',
        () {
          final projekt = _projektVerzeichnis().path;
          final befunde = <String>[];

          // Die eine Suite der Minispiele liegt im Branch.
          final suiteDatei = File('$projekt/$_minispieleSuite');
          if (!suiteDatei.existsSync()) {
            befunde.add(
              '$_minispieleSuite fehlt – die Regressionssuite der Minispiele '
              'liegt nicht im Branch (README und $_regressionDatei nennen sie '
              'schon).',
            );
          }

          // Genau eine: Keine weitere Abnahme-Datei heißt nach dem Bereich
          // (etwa `minispiele_teil2_test.dart` oder `minigames_test.dart`).
          // Die bisherigen Dateien meldet der nächste Schritt.
          const ordner = '$_abnahmeOrdner/';
          for (final datei in _dateien) {
            if (!datei.pfad.startsWith(ordner) ||
                !datei.pfad.endsWith('_test.dart') ||
                datei.pfad == _minispieleSuite ||
                _minispieleDateienVorAp3.contains(datei.pfad)) {
              continue;
            }
            final name = datei.pfad.substring(
              ordner.length,
              datei.pfad.length - '_test.dart'.length,
            );
            if (RegExp(r'(^|_)(minispiele|minigames?)($|_)').hasMatch(name)) {
              befunde.add(
                '${datei.pfad} heißt wie eine weitere Suite der Minispiele – '
                'die Abnahmetests der Minispiele lägen damit nicht in genau '
                'einer Suite.',
              );
            }
          }

          // Die bisherigen Dateien sind entfernt – nicht nur verschoben.
          for (final alt in _minispieleDateienVorAp3) {
            if (File('$projekt/$alt').existsSync()) {
              befunde.add(
                '$alt liegt noch im Branch – die bisherige Testdatei der '
                'Minispiele ist nicht entfernt.',
              );
            }
          }

          // Abnahme-Dateien außer der Suite: die anderen Suiten und Kits
          // unter test/abnahme/ und die getaggten Dateien unter test/langsam/.
          final andere = [
            for (final datei in _dateien)
              if (datei.pfad != _minispieleSuite &&
                  (datei.pfad.startsWith(ordner) ||
                      datei.pfad.startsWith('$_langsamOrdner/')))
                datei,
          ];

          // Und ihre Tests leben in keiner anderen Abnahme-Datei weiter
          // (unter anderem Namen verschoben oder hineinkopiert).
          for (final datei in andere) {
            for (final test in _tests(datei.code)) {
              for (final stamm in _minispieleTestNamensStemmeVorAp3) {
                if (test.name.contains(stamm)) {
                  befunde.add(
                    '${datei.pfad}:${test.zeile} hat weiter den früheren '
                    'Minispiele-Test „$stamm …“ – die bisherigen Testdateien '
                    'der Minispiele sind damit nicht entfernt.',
                  );
                }
              }
            }
          }

          // Kein Test der Suite steht ein zweites Mal in einer anderen
          // Abnahme-Datei (die Suite kopiert oder ihre Tests verdoppelt –
          // etwa die Bank- und Garderoben-Tests der Suite in der Suite des
          // jeweiligen Bereichs).
          if (suiteDatei.existsSync()) {
            final namen = [
              for (final t
                  in _suiteLesen(_minispieleSuite, 'der Minispiele').tests)
                _normalisiert(t.name),
            ];
            for (final datei in andere) {
              for (final test in _tests(datei.code)) {
                if (!test.woerlich) continue;
                final name = _normalisiert(test.name);
                if (namen.contains(name)) {
                  befunde.add(
                    '${datei.pfad}:${test.zeile} hat denselben Test wie '
                    '$_minispieleSuite („${_lesbar(test.name)}“) – die '
                    'Abnahmetests der Minispiele liegen damit in zwei Dateien.',
                  );
                }
              }
            }
          }

          expect(
            befunde,
            isEmpty,
            reason:
                'Die Abnahmetests der Minispiele liegen in genau einer Suite '
                '($_minispieleSuite), die bisherigen Testdateien der '
                'Minispiele sind entfernt:\n${befunde.join('\n')}',
          );
        },
      );
    },
  );

  group(
    'AK10: Jede aktuelle Funktion der Minispiele hat in der Suite genau einen '
    'Regressionstest; der Kopfkommentar der Suite listet Funktion → Testname',
    () {
      test(
        'Der Kopfkommentar von test/abnahme/minispiele_test.dart listet '
        'Funktion → Testname: Jede Zeile der Form „- <Funktion> → „<Testname>““ '
        'nennt genau einen Test der Suite, jeder Test der Suite steht in genau '
        'einer Zeile, keine Funktion steht doppelt, kein Test ist übersprungen '
        '(Issue „Testsuite verschlanken“, AP3)',
        () {
          final suite = _suiteLesen(_minispieleSuite, 'der Minispiele');
          final befunde = _kopfKommentarBefunde(suite, 'der Minispiele');

          expect(
            befunde,
            isEmpty,
            reason:
                'Der Kopfkommentar der Suite listet Funktion → Testname, '
                '1:1 mit den Tests der Suite:\n${befunde.join('\n')}',
          );
        },
      );

      test(
        'Jede aktuelle Funktion der Minispiele hat in der Suite genau einen '
        'Regressionstest: Für jede Funktion der bisherigen Minispiele-Tests '
        '(die drei Minispiele spielen, Anleitung ohne Lesekenntnisse, '
        'freundlicher Fehler ohne Bestrafung, Belohnung sofort und gesichert, '
        'Nochmal und Weiter, Sparziel-Feier und Einzahlung der Bank, eine '
        'Münze nur mit einem Finger ziehen, Kosmo wiederholt denselben Tipp, '
        'Kosmo mit mehrzeiligem Hinweis, UI-Prüfung mit SafeArea, '
        'Auswahl-Karte, Golden-Ablauf – je Prüfgröße des Querformats) steht '
        'genau eine Zeile Funktion → Testname im Kopfkommentar (Issue '
        '„Testsuite verschlanken“, AP3)',
        () {
          final suite = _suiteLesen(_minispieleSuite, 'der Minispiele');
          final befunde = _funktionsBefunde(suite, _minispieleFunktionen);

          expect(
            befunde,
            isEmpty,
            reason:
                'Jede aktuelle Funktion der Minispiele hat in '
                '$_minispieleSuite genau einen Regressionstest:\n'
                '${befunde.join('\n')}',
          );
        },
      );
    },
  );

  group(
    'AK11: Jede entfernte Testdatei der Minispiele ist in test/REGRESSION.md '
    'mit dem verbleibenden Test gelistet',
    () {
      test(
        'Der Minispiele-Abschnitt von test/REGRESSION.md listet jede der acht '
        'bisherigen Minispiele-Dateien in einer Tabellenzeile, jede gelistete '
        'Datei ist wirklich entfernt, und jede Zeile nennt einen Test, der in '
        'seiner Suite wörtlich existiert (Issue „Testsuite verschlanken“, AP3)',
        () {
          final projekt = _projektVerzeichnis().path;
          final datei = File('$projekt/$_regressionDatei');

          expect(
            datei.existsSync(),
            isTrue,
            reason:
                '$_regressionDatei liegt im Branch und listet die '
                'entfernten Abnahme-Dateien mit dem verbleibenden Test '
                '(Anforderung 9).',
          );

          final text = datei.readAsStringSync();
          final befunde = _regressionBefunde(
            text,
            RegExp(r'\bMinispiele\b'),
            'der Minispiele',
            _minispieleDateienVorAp3,
          );

          expect(
            befunde,
            isEmpty,
            reason:
                'Jede entfernte Testdatei der Minispiele ist in '
                '$_regressionDatei mit dem verbleibenden Test gelistet:\n'
                '${befunde.join('\n')}',
          );
        },
      );
    },
  );

  group(
    'AK12: Die Abnahmetests zur Bank liegen in genau einer Regressionssuite '
    'test/abnahme/bank_test.dart; die bisherigen Testdateien der Bank sind '
    'entfernt',
    () {
      test(
        'Unter test/abnahme/ liegt genau eine Regressionssuite der Bank – '
        'test/abnahme/bank_test.dart –, die drei bisherigen Bank-Dateien sind '
        'aus dem ganzen test/-Baum entfernt, keiner ihrer Tests lebt in einer '
        'anderen Abnahme-Datei unter anderem Namen weiter und kein Test der '
        'Suite steht ein zweites Mal in einer anderen Abnahme-Datei (Issue '
        '„Testsuite verschlanken“, AP4)',
        () {
          final projekt = _projektVerzeichnis().path;
          final befunde = <String>[];

          // Die eine Suite der Bank liegt im Branch.
          final suiteDatei = File('$projekt/$_bankSuite');
          if (!suiteDatei.existsSync()) {
            befunde.add(
              '$_bankSuite fehlt – die Regressionssuite der Bank liegt nicht '
              'im Branch (README und $_regressionDatei nennen sie schon).',
            );
          }

          // Genau eine: Keine weitere Abnahme-Datei heißt nach dem Bereich
          // (etwa `bank_teil2_test.dart` oder `sparschwein_bank_test.dart`).
          // Die bisherigen Dateien meldet der nächste Schritt.
          const ordner = '$_abnahmeOrdner/';
          for (final datei in _dateien) {
            if (!datei.pfad.startsWith(ordner) ||
                !datei.pfad.endsWith('_test.dart') ||
                datei.pfad == _bankSuite ||
                _bankDateienVorAp4.contains(datei.pfad)) {
              continue;
            }
            final name = datei.pfad.substring(
              ordner.length,
              datei.pfad.length - '_test.dart'.length,
            );
            // Die Abnahmetests der „Sechs neuen Welten“ folgen dem Schema
            // `sechs_welten_ap<Nummer>_<ort>` und prüfen Orte eigener Welten,
            // deren Namen die Spezifikation vorgibt (etwa die Bäumchen-Bank
            // der Zinsinsel) – sie sind keine weitere Suite zur Bank der
            // ersten Welt. Deren Schutz bleibt: die drei bisherigen Dateien
            // hießen nicht so, und die nächsten Schritte melden jeden ihrer
            // Tests, der sich unter anderem Namen fortsetzt.
            if (RegExp(r'^sechs_welten_ap\d+_').hasMatch(name)) continue;
            if (RegExp(r'(^|_)bank($|_)').hasMatch(name)) {
              befunde.add(
                '${datei.pfad} heißt wie eine weitere Suite der Bank – die '
                'Abnahmetests zur Bank lägen damit nicht in genau einer Suite.',
              );
            }
          }

          // Die bisherigen Dateien sind entfernt – nicht nur verschoben.
          for (final alt in _bankDateienVorAp4) {
            if (File('$projekt/$alt').existsSync()) {
              befunde.add(
                '$alt liegt noch im Branch – die bisherige Testdatei der Bank '
                'ist nicht entfernt.',
              );
            }
          }

          // Abnahme-Dateien außer der Suite: die anderen Suiten und Kits
          // unter test/abnahme/ und die getaggten Dateien unter test/langsam/.
          final andere = [
            for (final datei in _dateien)
              if (datei.pfad != _bankSuite &&
                  (datei.pfad.startsWith(ordner) ||
                      datei.pfad.startsWith('$_langsamOrdner/')))
                datei,
          ];

          // Und ihre Tests leben in keiner anderen Abnahme-Datei weiter
          // (unter anderem Namen verschoben oder hineinkopiert).
          for (final datei in andere) {
            for (final test in _tests(datei.code)) {
              for (final stamm in _bankTestNamensStemmeVorAp4) {
                if (test.name.contains(stamm)) {
                  befunde.add(
                    '${datei.pfad}:${test.zeile} hat weiter den früheren '
                    'Bank-Test „$stamm …“ – die bisherigen Testdateien der '
                    'Bank sind damit nicht entfernt.',
                  );
                }
              }
            }
          }

          // Kein Test der Suite steht ein zweites Mal in einer anderen
          // Abnahme-Datei (die Suite kopiert oder ihre Tests verdoppelt).
          if (suiteDatei.existsSync()) {
            final namen = [
              for (final t in _suiteLesen(_bankSuite, 'der Bank').tests)
                _normalisiert(t.name),
            ];
            for (final datei in andere) {
              for (final test in _tests(datei.code)) {
                if (!test.woerlich) continue;
                final name = _normalisiert(test.name);
                if (namen.contains(name)) {
                  befunde.add(
                    '${datei.pfad}:${test.zeile} hat denselben Test wie '
                    '$_bankSuite („${_lesbar(test.name)}“) – die Abnahmetests '
                    'zur Bank liegen damit in zwei Dateien.',
                  );
                }
              }
            }
          }

          expect(
            befunde,
            isEmpty,
            reason:
                'Die Abnahmetests zur Bank liegen in genau einer Suite '
                '($_bankSuite), die bisherigen Testdateien der Bank sind '
                'entfernt:\n${befunde.join('\n')}',
          );
        },
      );
    },
  );

  group(
    'AK13: Jede aktuelle Funktion der Bank hat in der Suite genau einen '
    'Regressionstest; der Kopfkommentar der Suite listet Funktion → Testname',
    () {
      test(
        'Der Kopfkommentar von test/abnahme/bank_test.dart listet Funktion → '
        'Testname: Jede Zeile der Form „- <Funktion> → „<Testname>““ nennt '
        'genau einen Test der Suite, jeder Test der Suite steht in genau einer '
        'Zeile, keine Funktion steht doppelt, kein Test ist übersprungen '
        '(Issue „Testsuite verschlanken“, AP4)',
        () {
          final suite = _suiteLesen(_bankSuite, 'der Bank');
          final befunde = _kopfKommentarBefunde(suite, 'der Bank');

          expect(
            befunde,
            isEmpty,
            reason:
                'Der Kopfkommentar der Suite listet Funktion → Testname, '
                '1:1 mit den Tests der Suite:\n${befunde.join('\n')}',
          );
        },
      );

      test(
        'Jede aktuelle Funktion der Bank hat in der Suite genau einen '
        'Regressionstest: Für jede Funktion der bisherigen Bank-Tests '
        '(UI-Prüfung mit Zieh-Objekt, Drop-Ziel, Geldsack neben Sparschwein '
        'und SafeArea bis nach der Sparziel-Feier, Durchspielen der Bank, '
        '12-dp-Abstände im Golden-Ablauf vor und nach Einzahlung, '
        'Sparziel-Feier im Golden-Ablauf, knapper Platz mit Systemleisten und '
        'vollem Geldsack, XP-Chip im HUD in allen Spielständen, Kisten- und '
        'Fächer-Raster über zwei Runden, nach falschem Zug und im knappen '
        'Querformat sowie die vier Gegenproben – je Prüfgröße des Querformats) '
        'steht genau eine Zeile Funktion → Testname im Kopfkommentar (Issue '
        '„Testsuite verschlanken“, AP4)',
        () {
          final suite = _suiteLesen(_bankSuite, 'der Bank');
          final befunde = _funktionsBefunde(suite, _bankFunktionen);

          expect(
            befunde,
            isEmpty,
            reason:
                'Jede aktuelle Funktion der Bank hat in $_bankSuite genau '
                'einen Regressionstest:\n${befunde.join('\n')}',
          );
        },
      );
    },
  );

  group(
    'AK14: Jede entfernte Testdatei der Bank ist in test/REGRESSION.md mit dem '
    'verbleibenden Test gelistet',
    () {
      test(
        'Der Bank-Abschnitt von test/REGRESSION.md listet jede der drei '
        'bisherigen Bank-Dateien in einer Tabellenzeile, jede gelistete Datei '
        'ist wirklich entfernt, und jede Zeile nennt einen Test, der in seiner '
        'Suite wörtlich existiert (Issue „Testsuite verschlanken“, AP4)',
        () {
          final projekt = _projektVerzeichnis().path;
          final datei = File('$projekt/$_regressionDatei');

          expect(
            datei.existsSync(),
            isTrue,
            reason:
                '$_regressionDatei liegt im Branch und listet die '
                'entfernten Abnahme-Dateien mit dem verbleibenden Test '
                '(Anforderung 9).',
          );

          final text = datei.readAsStringSync();
          final befunde = _regressionBefunde(
            text,
            RegExp(r'\bBank\b'),
            'der Bank',
            _bankDateienVorAp4,
            dateien: 'Bank-Dateien',
          );

          expect(
            befunde,
            isEmpty,
            reason:
                'Jede entfernte Testdatei der Bank ist in $_regressionDatei '
                'mit dem verbleibenden Test gelistet:\n${befunde.join('\n')}',
          );
        },
      );
    },
  );

  group(
    'AK15: Die Abnahmetests zur Garderobe liegen in genau einer '
    'Regressionssuite test/abnahme/garderobe_test.dart; die bisherigen '
    'Testdateien der Garderobe sind entfernt',
    () {
      test(
        'Unter test/abnahme/ liegt genau eine Regressionssuite der Garderobe '
        '– test/abnahme/garderobe_test.dart –, die vier bisherigen '
        'Garderoben-Dateien sind aus dem ganzen test/-Baum entfernt, keiner '
        'ihrer Tests lebt in einer anderen Abnahme-Datei unter anderem Namen '
        'weiter und kein Test der Suite steht ein zweites Mal in einer '
        'anderen Abnahme-Datei (Issue „Testsuite verschlanken“, AP5)',
        () {
          final projekt = _projektVerzeichnis().path;
          final befunde = <String>[];

          // Die eine Suite der Garderobe liegt im Branch.
          final suiteDatei = File('$projekt/$_garderobeSuite');
          if (!suiteDatei.existsSync()) {
            befunde.add(
              '$_garderobeSuite fehlt – die Regressionssuite der Garderobe '
              'liegt nicht im Branch (README und $_regressionDatei nennen sie '
              'schon).',
            );
          }

          // Genau eine: Keine weitere Abnahme-Datei heißt nach dem Bereich
          // (etwa `garderobe_teil2_test.dart`, `ankleide_test.dart` oder
          // `outfit_test.dart`). Die bisherigen Dateien meldet der nächste
          // Schritt.
          const ordner = '$_abnahmeOrdner/';
          for (final datei in _dateien) {
            if (!datei.pfad.startsWith(ordner) ||
                !datei.pfad.endsWith('_test.dart') ||
                datei.pfad == _garderobeSuite ||
                _garderobeDateienVorAp5.contains(datei.pfad)) {
              continue;
            }
            final name = datei.pfad.substring(
              ordner.length,
              datei.pfad.length - '_test.dart'.length,
            );
            if (RegExp(r'(^|_)(garderobe|ankleide|outfit)($|_)').hasMatch(
              name,
            )) {
              befunde.add(
                '${datei.pfad} heißt wie eine weitere Suite der Garderobe – '
                'die Abnahmetests zur Garderobe lägen damit nicht in genau '
                'einer Suite.',
              );
            }
          }

          // Die bisherigen Dateien sind entfernt – nicht nur verschoben.
          for (final alt in _garderobeDateienVorAp5) {
            if (File('$projekt/$alt').existsSync()) {
              befunde.add(
                '$alt liegt noch im Branch – die bisherige Testdatei der '
                'Garderobe ist nicht entfernt.',
              );
            }
          }

          // Abnahme-Dateien außer der Suite: die anderen Suiten und Kits
          // unter test/abnahme/ und die getaggten Dateien unter test/langsam/.
          final andere = [
            for (final datei in _dateien)
              if (datei.pfad != _garderobeSuite &&
                  (datei.pfad.startsWith(ordner) ||
                      datei.pfad.startsWith('$_langsamOrdner/')))
                datei,
          ];

          // Und ihre Tests leben in keiner anderen Abnahme-Datei weiter
          // (unter anderem Namen verschoben oder hineinkopiert).
          for (final datei in andere) {
            for (final test in _tests(datei.code)) {
              for (final stamm in _garderobeTestNamensStemmeVorAp5) {
                if (test.name.contains(stamm)) {
                  befunde.add(
                    '${datei.pfad}:${test.zeile} hat weiter den früheren '
                    'Garderoben-Test „$stamm …“ – die bisherigen Testdateien '
                    'der Garderobe sind damit nicht entfernt.',
                  );
                }
              }
            }
          }

          // Kein Test der Suite steht ein zweites Mal in einer anderen
          // Abnahme-Datei (die Suite kopiert oder ihre Tests verdoppelt).
          if (suiteDatei.existsSync()) {
            final namen = [
              for (final t
                  in _suiteLesen(_garderobeSuite, 'der Garderobe').tests)
                _normalisiert(t.name),
            ];
            for (final datei in andere) {
              for (final test in _tests(datei.code)) {
                if (!test.woerlich) continue;
                final name = _normalisiert(test.name);
                if (namen.contains(name)) {
                  befunde.add(
                    '${datei.pfad}:${test.zeile} hat denselben Test wie '
                    '$_garderobeSuite („${_lesbar(test.name)}“) – die '
                    'Abnahmetests zur Garderobe liegen damit in zwei Dateien.',
                  );
                }
              }
            }
          }

          expect(
            befunde,
            isEmpty,
            reason:
                'Die Abnahmetests zur Garderobe liegen in genau einer Suite '
                '($_garderobeSuite), die bisherigen Testdateien der Garderobe '
                'sind entfernt:\n${befunde.join('\n')}',
          );
        },
      );
    },
  );

  group(
    'AK16: Jede aktuelle Funktion der Garderobe hat in der Suite genau einen '
    'Regressionstest; der Kopfkommentar der Suite listet Funktion → Testname',
    () {
      test(
        'Der Kopfkommentar von test/abnahme/garderobe_test.dart listet '
        'Funktion → Testname: Jede Zeile der Form „- <Funktion> → „<Testname>““ '
        'nennt genau einen Test der Suite, jeder Test der Suite steht in genau '
        'einer Zeile, keine Funktion steht doppelt, kein Test ist übersprungen '
        '(Issue „Testsuite verschlanken“, AP5)',
        () {
          final suite = _suiteLesen(_garderobeSuite, 'der Garderobe');
          final befunde = _kopfKommentarBefunde(suite, 'der Garderobe');

          expect(
            befunde,
            isEmpty,
            reason:
                'Der Kopfkommentar der Suite listet Funktion → Testname, '
                '1:1 mit den Tests der Suite:\n${befunde.join('\n')}',
          );
        },
      );

      test(
        'Jede aktuelle Funktion der Garderobe hat in der Suite genau einen '
        'Regressionstest: Für jede Funktion der bisherigen Garderoben-Tests '
        '(Fortschritt im HUD, Level-Aufstieg mit Feier, Outfit-Freischaltung '
        'über Fortschritt und freundliche Erklärung gesperrter Teile, '
        'Anziehen und Tragen in Vorschau, Spielwelt und Spielstand, '
        'Durchspielen mit Ausziehen, UI-Prüfung mit 64-dp-Kacheln, Figur '
        'links und SafeArea, Golden-Ablauf ohne Fortschritt, ein Kopf-Teil '
        'mit Neustart, gesperrt bleibt gesperrt, alter Spielstand mit '
        'mehreren Kopf-Teilen, Kopfzeile ohne Kleiderbügel-Feld und '
        '12-dp-Abstände – je Prüfgröße des Querformats) steht genau eine '
        'Zeile Funktion → Testname im Kopfkommentar (Issue „Testsuite '
        'verschlanken“, AP5)',
        () {
          final suite = _suiteLesen(_garderobeSuite, 'der Garderobe');
          final befunde = _funktionsBefunde(suite, _garderobeFunktionen);

          expect(
            befunde,
            isEmpty,
            reason:
                'Jede aktuelle Funktion der Garderobe hat in $_garderobeSuite '
                'genau einen Regressionstest:\n${befunde.join('\n')}',
          );
        },
      );
    },
  );

  group(
    'AK17: Jede entfernte Testdatei der Garderobe ist in test/REGRESSION.md '
    'mit dem verbleibenden Test gelistet',
    () {
      test(
        'Der Garderobe-Abschnitt von test/REGRESSION.md listet jede der vier '
        'bisherigen Garderoben-Dateien in einer Tabellenzeile, jede gelistete '
        'Datei ist wirklich entfernt, und jede Zeile nennt einen Test, der in '
        'seiner Suite wörtlich existiert (Issue „Testsuite verschlanken“, AP5)',
        () {
          final projekt = _projektVerzeichnis().path;
          final datei = File('$projekt/$_regressionDatei');

          expect(
            datei.existsSync(),
            isTrue,
            reason:
                '$_regressionDatei liegt im Branch und listet die '
                'entfernten Abnahme-Dateien mit dem verbleibenden Test '
                '(Anforderung 9).',
          );

          final text = datei.readAsStringSync();
          final befunde = _regressionBefunde(
            text,
            RegExp(r'\bGarderobe\b'),
            'der Garderobe',
            _garderobeDateienVorAp5,
            dateien: 'Garderoben-Dateien',
          );

          expect(
            befunde,
            isEmpty,
            reason:
                'Jede entfernte Testdatei der Garderobe ist in '
                '$_regressionDatei mit dem verbleibenden Test gelistet:\n'
                '${befunde.join('\n')}',
          );
        },
      );
    },
  );

  group(
    'AK18: Die Abnahmetests zum Speichern liegen in genau einer '
    'Regressionssuite test/abnahme/speichern_test.dart; die bisherigen '
    'Testdateien zum Speichern sind entfernt',
    () {
      test(
        'Unter test/abnahme/ liegt genau eine Regressionssuite zum Speichern – '
        'test/abnahme/speichern_test.dart –, die fünf bisherigen '
        'Speichern-Dateien sind aus dem ganzen test/-Baum entfernt, keiner '
        'ihrer Tests lebt in einer anderen Abnahme-Datei unter anderem Namen '
        'weiter und kein Test der Suite steht ein zweites Mal in einer '
        'anderen Abnahme-Datei (Issue „Testsuite verschlanken“, AP6)',
        () {
          final projekt = _projektVerzeichnis().path;
          final befunde = <String>[];

          // Die eine Suite zum Speichern liegt im Branch.
          final suiteDatei = File('$projekt/$_speichernSuite');
          if (!suiteDatei.existsSync()) {
            befunde.add(
              '$_speichernSuite fehlt – die Regressionssuite zum Speichern '
              'liegt nicht im Branch (README und $_regressionDatei nennen sie '
              'schon).',
            );
          }

          // Genau eine: Keine weitere Abnahme-Datei heißt nach dem Bereich
          // (etwa `speichern_teil2_test.dart`, `laden_test.dart`,
          // `neustart_test.dart` oder `persistenz_test.dart`). Die bisherigen
          // Dateien meldet der nächste Schritt.
          const ordner = '$_abnahmeOrdner/';
          for (final datei in _dateien) {
            if (!datei.pfad.startsWith(ordner) ||
                !datei.pfad.endsWith('_test.dart') ||
                datei.pfad == _speichernSuite ||
                _speichernDateienVorAp6.contains(datei.pfad)) {
              continue;
            }
            final name = datei.pfad.substring(
              ordner.length,
              datei.pfad.length - '_test.dart'.length,
            );
            if (RegExp(r'(^|_)(speichern|laden|neustart|persistenz)($|_)')
                .hasMatch(name)) {
              befunde.add(
                '${datei.pfad} heißt wie eine weitere Suite zum Speichern – '
                'die Abnahmetests zum Speichern lägen damit nicht in genau '
                'einer Suite.',
              );
            }
          }

          // Die bisherigen Dateien sind entfernt – nicht nur verschoben.
          for (final alt in _speichernDateienVorAp6) {
            if (File('$projekt/$alt').existsSync()) {
              befunde.add(
                '$alt liegt noch im Branch – die bisherige Testdatei zum '
                'Speichern ist nicht entfernt.',
              );
            }
            final basisName = alt.split('/').last;
            for (final datei in _dateien) {
              if (datei.pfad != alt && datei.pfad.endsWith('/$basisName')) {
                befunde.add(
                  '${datei.pfad} ist die nur verschobene bisherige Datei $alt '
                  '– sie ist nicht entfernt.',
                );
              }
            }
          }

          // Abnahme-Dateien außer der Suite: die anderen Suiten und Kits
          // unter test/abnahme/ und die getaggten Dateien unter test/langsam/.
          final andere = [
            for (final datei in _dateien)
              if (datei.pfad != _speichernSuite &&
                  (datei.pfad.startsWith(ordner) ||
                      datei.pfad.startsWith('$_langsamOrdner/')))
                datei,
          ];

          // Und ihre Tests leben in keiner anderen Abnahme-Datei weiter
          // (unter anderem Namen verschoben oder hineinkopiert).
          for (final datei in andere) {
            for (final test in _tests(datei.code)) {
              for (final stamm in _speichernTestNamensStemmeVorAp6) {
                if (test.name.contains(stamm)) {
                  befunde.add(
                    '${datei.pfad}:${test.zeile} hat weiter den früheren '
                    'Speichern-Test „$stamm …“ – die bisherigen Testdateien '
                    'zum Speichern sind damit nicht entfernt.',
                  );
                }
              }
            }
          }

          // Kein Test der Suite steht ein zweites Mal in einer anderen
          // Abnahme-Datei (die Suite kopiert oder ihre Tests verdoppelt).
          if (suiteDatei.existsSync()) {
            final namen = [
              for (final t
                  in _suiteLesen(_speichernSuite, 'zum Speichern').tests)
                _normalisiert(t.name),
            ];
            for (final datei in andere) {
              for (final test in _tests(datei.code)) {
                if (!test.woerlich) continue;
                final name = _normalisiert(test.name);
                if (namen.contains(name)) {
                  befunde.add(
                    '${datei.pfad}:${test.zeile} hat denselben Test wie '
                    '$_speichernSuite („${_lesbar(test.name)}“) – die '
                    'Abnahmetests zum Speichern liegen damit in zwei Dateien.',
                  );
                }
              }
            }
          }

          expect(
            befunde,
            isEmpty,
            reason:
                'Die Abnahmetests zum Speichern liegen in genau einer Suite '
                '($_speichernSuite), die bisherigen Testdateien zum Speichern '
                'sind entfernt:\n${befunde.join('\n')}',
          );
        },
      );
    },
  );

  group(
    'AK19: Jede aktuelle Funktion des Speicherns hat in der Suite genau einen '
    'Regressionstest; der Kopfkommentar der Suite listet Funktion → Testname',
    () {
      test(
        'Der Kopfkommentar von test/abnahme/speichern_test.dart listet '
        'Funktion → Testname: Jede Zeile der Form „- <Funktion> → „<Testname>““ '
        'nennt genau einen Test der Suite, jeder Test der Suite steht in genau '
        'einer Zeile, keine Funktion steht doppelt, kein Test ist übersprungen '
        '(Issue „Testsuite verschlanken“, AP6)',
        () {
          final suite = _suiteLesen(_speichernSuite, 'zum Speichern');
          final befunde = _kopfKommentarBefunde(suite, 'zum Speichern');

          expect(
            befunde,
            isEmpty,
            reason:
                'Der Kopfkommentar der Suite listet Funktion → Testname, '
                '1:1 mit den Tests der Suite:\n${befunde.join('\n')}',
          );
        },
      );

      test(
        'Jede aktuelle Funktion des Speicherns hat in der Suite genau einen '
        'Regressionstest: Für jede Funktion der bisherigen Speichern-Tests '
        '(atomares Speichern mit Sicherung, Start aus der Sicherung bei '
        'abgeschnittener und leerer Hauptdatei, mindestens 20 schnelle '
        'Änderungen ohne await bei hakendem Speicher, strikte Serialisierung '
        'ohne gleichzeitige Schreibzugriffe, falsche Feldtypen bei einzelnen '
        'Feldern, Charakter-Merkmalen und allen Feldern, ungültige '
        'JSON-Struktur als Liste ohne Sicherung, fehlendes version-Feld mit '
        'Standardwerten, unbekannte Version mit unbekanntem Feld, kompletter '
        'Rundlauf ohne Lesekenntnisse mit Fortschritt über Neustart, Neustart '
        'ohne abgeschlossenes Minispiel, Übernahme alter Spielstände ohne '
        'Welt-Struktur in allen Varianten und komplett offline ohne Netzwerk) '
        'steht genau eine Zeile Funktion → Testname im Kopfkommentar (Issue '
        '„Testsuite verschlanken“, AP6)',
        () {
          final suite = _suiteLesen(_speichernSuite, 'zum Speichern');
          final befunde = _funktionsBefunde(suite, _speichernFunktionen);

          expect(
            befunde,
            isEmpty,
            reason:
                'Jede aktuelle Funktion des Speicherns hat in $_speichernSuite '
                'genau einen Regressionstest:\n${befunde.join('\n')}',
          );
        },
      );
    },
  );

  group(
    'AK20: Jede entfernte Testdatei zum Speichern ist in test/REGRESSION.md '
    'mit dem verbleibenden Test gelistet',
    () {
      test(
        'Der Speichern-Abschnitt von test/REGRESSION.md listet jede der fünf '
        'bisherigen Speichern-Dateien in einer Tabellenzeile, jede gelistete '
        'Datei ist wirklich entfernt, und jede Zeile nennt einen Test, der in '
        'seiner Suite wörtlich existiert (Issue „Testsuite verschlanken“, AP6)',
        () {
          final projekt = _projektVerzeichnis().path;
          final datei = File('$projekt/$_regressionDatei');

          expect(
            datei.existsSync(),
            isTrue,
            reason:
                '$_regressionDatei liegt im Branch und listet die '
                'entfernten Abnahme-Dateien mit dem verbleibenden Test '
                '(Anforderung 9).',
          );

          final text = datei.readAsStringSync();
          final befunde = _regressionBefunde(
            text,
            RegExp(r'\bSpeichern\b'),
            'zum Speichern',
            _speichernDateienVorAp6,
            dateien: 'Speichern-Dateien',
          );

          expect(
            befunde,
            isEmpty,
            reason:
                'Jede entfernte Testdatei zum Speichern ist in '
                '$_regressionDatei mit dem verbleibenden Test gelistet:\n'
                '${befunde.join('\n')}',
          );
        },
      );
    },
  );

  group(
    'AK21: Die Abnahmetests zu den Fehlerberichten liegen in genau einer '
    'Regressionssuite test/abnahme/fehlerberichte_test.dart; die bisherigen '
    'Testdateien zu den Fehlerberichten sind entfernt',
    () {
      test(
        'Unter test/abnahme/ liegt genau eine Regressionssuite zu den '
        'Fehlerberichten – test/abnahme/fehlerberichte_test.dart –, die acht '
        'bisherigen Fehlerberichte-Dateien sind aus dem ganzen test/-Baum '
        'entfernt, keiner ihrer Tests lebt in einer anderen Abnahme-Datei '
        'unter anderem Namen weiter und kein Test der Suite steht ein zweites '
        'Mal in einer anderen Abnahme-Datei (Issue „Testsuite verschlanken“, '
        'AP7)',
        () {
          final projekt = _projektVerzeichnis().path;
          final befunde = <String>[];

          // Die eine Suite zu den Fehlerberichten liegt im Branch.
          final suiteDatei = File('$projekt/$_fehlerberichteSuite');
          if (!suiteDatei.existsSync()) {
            befunde.add(
              '$_fehlerberichteSuite fehlt – die Regressionssuite zu den '
              'Fehlerberichten liegt nicht im Branch (README und '
              '$_regressionDatei nennen sie schon).',
            );
          }

          // Genau eine: Keine weitere Abnahme-Datei heißt nach dem Bereich
          // (etwa `fehlerberichte_teil2_test.dart` oder `sentry_test.dart`).
          // Die bisherigen Dateien meldet der nächste Schritt.
          const ordner = '$_abnahmeOrdner/';
          for (final datei in _dateien) {
            if (!datei.pfad.startsWith(ordner) ||
                !datei.pfad.endsWith('_test.dart') ||
                datei.pfad == _fehlerberichteSuite ||
                _fehlerberichteDateienVorAp7.contains(datei.pfad)) {
              continue;
            }
            final name = datei.pfad.substring(
              ordner.length,
              datei.pfad.length - '_test.dart'.length,
            );
            if (RegExp(r'(^|_)(fehlerberichte|sentry)($|_)').hasMatch(name)) {
              befunde.add(
                '${datei.pfad} heißt wie eine weitere Suite zu den '
                'Fehlerberichten – die Abnahmetests zu den Fehlerberichten '
                'lägen damit nicht in genau einer Suite.',
              );
            }
          }

          // Die bisherigen Dateien sind entfernt – nicht nur verschoben.
          for (final alt in _fehlerberichteDateienVorAp7) {
            if (File('$projekt/$alt').existsSync()) {
              befunde.add(
                '$alt liegt noch im Branch – die bisherige Testdatei zu den '
                'Fehlerberichten ist nicht entfernt.',
              );
            }
            final basisName = alt.split('/').last;
            for (final datei in _dateien) {
              if (datei.pfad != alt && datei.pfad.endsWith('/$basisName')) {
                befunde.add(
                  '${datei.pfad} ist die nur verschobene bisherige Datei $alt '
                  '– sie ist nicht entfernt.',
                );
              }
            }
          }

          // Abnahme-Dateien außer der Suite: die anderen Suiten und Kits
          // unter test/abnahme/ und die getaggten Dateien unter test/langsam/.
          final andere = [
            for (final datei in _dateien)
              if (datei.pfad != _fehlerberichteSuite &&
                  (datei.pfad.startsWith(ordner) ||
                      datei.pfad.startsWith('$_langsamOrdner/')))
                datei,
          ];

          // Und ihre Tests leben in keiner anderen Abnahme-Datei weiter
          // (unter anderem Namen verschoben oder hineinkopiert).
          for (final datei in andere) {
            for (final test in _tests(datei.code)) {
              for (final stamm in _fehlerberichteTestNamensStemmeVorAp7) {
                if (test.name.contains(stamm)) {
                  befunde.add(
                    '${datei.pfad}:${test.zeile} hat weiter den früheren '
                    'Fehlerberichte-Test „$stamm …“ – die bisherigen '
                    'Testdateien zu den Fehlerberichten sind damit nicht '
                    'entfernt.',
                  );
                }
              }
            }
          }

          // Kein Test der Suite steht ein zweites Mal in einer anderen
          // Abnahme-Datei (die Suite kopiert oder ihre Tests verdoppelt).
          if (suiteDatei.existsSync()) {
            final namen = [
              for (final t in _suiteLesen(
                _fehlerberichteSuite,
                'zu den Fehlerberichten',
              ).tests)
                _normalisiert(t.name),
            ];
            for (final datei in andere) {
              for (final test in _tests(datei.code)) {
                if (!test.woerlich) continue;
                final name = _normalisiert(test.name);
                if (namen.contains(name)) {
                  befunde.add(
                    '${datei.pfad}:${test.zeile} hat denselben Test wie '
                    '$_fehlerberichteSuite („${_lesbar(test.name)}“) – die '
                    'Abnahmetests zu den Fehlerberichten liegen damit in zwei '
                    'Dateien.',
                  );
                }
              }
            }
          }

          expect(
            befunde,
            isEmpty,
            reason:
                'Die Abnahmetests zu den Fehlerberichten liegen in genau einer '
                'Suite ($_fehlerberichteSuite), die bisherigen Testdateien zu '
                'den Fehlerberichten sind entfernt:\n${befunde.join('\n')}',
          );
        },
      );
    },
  );

  group(
    'AK22: Jede aktuelle Funktion der Fehlerberichte hat in der Suite genau '
    'einen Regressionstest; der Kopfkommentar der Suite listet Funktion → '
    'Testname',
    () {
      test(
        'Der Kopfkommentar von test/abnahme/fehlerberichte_test.dart listet '
        'Funktion → Testname: Jede Zeile der Form „- <Funktion> → „<Testname>““ '
        'nennt genau einen Test der Suite, jeder Test der Suite steht in genau '
        'einer Zeile, keine Funktion steht doppelt, kein Test ist übersprungen '
        '(Issue „Testsuite verschlanken“, AP7)',
        () {
          final suite = _suiteLesen(
            _fehlerberichteSuite,
            'zu den Fehlerberichten',
          );
          final befunde = _kopfKommentarBefunde(
            suite,
            'zu den Fehlerberichten',
          );

          expect(
            befunde,
            isEmpty,
            reason:
                'Der Kopfkommentar der Suite listet Funktion → Testname, '
                '1:1 mit den Tests der Suite:\n${befunde.join('\n')}',
          );
        },
      );

      test(
        'Jede aktuelle Funktion der Fehlerberichte hat in der Suite genau '
        'einen Regressionstest: Für jede Funktion der bisherigen '
        'Fehlerberichte-Tests (Einbindung und Bau-Variablen, '
        'fehlerberichteAktiv und Platzhalter, echter Start ohne Schlüssel auf '
        '1280×800 und 1920×1200, Datenschutz-Optionen, Breadcrumb-Filter, '
        'Fangstellen unter lib/, gespielte Abläufe bei nicht beschreibbarem '
        'Speicher und ohne Sprache/Audio, INTERNET-Berechtigung, kein Test '
        'initialisiert Sentry, Sitzungsverfolgung aus und keine native '
        'Android-Aktivierung, keine Nutzer-/Geräte-/Installations-Kennung und '
        'widerspruchsfreie README-Beschreibung) steht genau eine Zeile '
        'Funktion → Testname im Kopfkommentar (Issue „Testsuite '
        'verschlanken“, AP7)',
        () {
          final suite = _suiteLesen(
            _fehlerberichteSuite,
            'zu den Fehlerberichten',
          );
          final befunde = _funktionsBefunde(suite, _fehlerberichteFunktionen);

          expect(
            befunde,
            isEmpty,
            reason:
                'Jede aktuelle Funktion der Fehlerberichte hat in '
                '$_fehlerberichteSuite genau einen Regressionstest:\n'
                '${befunde.join('\n')}',
          );
        },
      );
    },
  );

  group(
    'AK23: Jede entfernte Testdatei zu den Fehlerberichten ist in '
    'test/REGRESSION.md mit dem verbleibenden Test gelistet',
    () {
      test(
        'Der Fehlerberichte-Abschnitt von test/REGRESSION.md listet jede der '
        'acht bisherigen Fehlerberichte-Dateien in einer Tabellenzeile, jede '
        'gelistete Datei ist wirklich entfernt, und jede Zeile nennt einen '
        'Test, der in seiner Suite wörtlich existiert (Issue „Testsuite '
        'verschlanken“, AP7)',
        () {
          final projekt = _projektVerzeichnis().path;
          final datei = File('$projekt/$_regressionDatei');

          expect(
            datei.existsSync(),
            isTrue,
            reason:
                '$_regressionDatei liegt im Branch und listet die '
                'entfernten Abnahme-Dateien mit dem verbleibenden Test '
                '(Anforderung 9).',
          );

          final text = datei.readAsStringSync();
          final befunde = _regressionBefunde(
            text,
            RegExp(r'\bFehlerberichte\b'),
            'zu den Fehlerberichten',
            _fehlerberichteDateienVorAp7,
            dateien: 'Fehlerberichte-Dateien',
          );

          expect(
            befunde,
            isEmpty,
            reason:
                'Jede entfernte Testdatei zu den Fehlerberichten ist in '
                '$_regressionDatei mit dem verbleibenden Test gelistet:\n'
                '${befunde.join('\n')}',
          );
        },
      );
    },
  );

  group(
    'AK24: Das README enthält den Abschnitt „Laufzeiten der Testsuite“ mit '
    'den gemessenen Zeiten für flutter test --exclude-tags langsam und '
    'flutter test --tags langsam',
    () {
      test(
        'README.md enthält genau einen Abschnitt „Laufzeiten der Testsuite“ '
        'mit gemessenen Laufzeiten (gültige Dauer > 0 und gültiges Messdatum, '
        'ohne Platzhalter oder bloße Zielwerte und widerspruchsfrei zwischen '
        'Tabelle und Zeitpaaren) für `flutter test --exclude-tags langsam` '
        'und `flutter test --tags langsam` (Issue „Testsuite verschlanken“, '
        'AP8)',
        () {
          final projekt = _projektVerzeichnis().path;
          final datei = File('$projekt/$_readmeDatei');

          expect(
            datei.existsSync(),
            isTrue,
            reason:
                '$_readmeDatei liegt im Projektverzeichnis und dokumentiert '
                'im Abschnitt „$_laufzeitenAbschnitt“ die gemessenen '
                'Laufzeiten beider Befehle (Anforderung 10, AK24).',
          );

          final befunde = _readmeLaufzeitenBefunde(datei.readAsStringSync());
          expect(
            befunde,
            isEmpty,
            reason:
                '$_readmeDatei enthält den Abschnitt „$_laufzeitenAbschnitt“ '
                'mit gemessenen Zeiten und Datum für `$_befehlNormal` und '
                '`$_befehlLangsam`:\n${befunde.join('\n')}',
          );
        },
      );

      test(
        'Gegenprobe AK24: Die README-Prüfung meldet fehlenden Abschnitt (auch '
        'bei bloßer Erwähnung im Fließtext), fehlenden Befehl, bloßen '
        'Zielwert ohne Messung, Platzhalter, ungültige oder 0-Zeitangabe, '
        'fehlendes oder ungültiges Messdatum und widersprüchliche Zeiten '
        'zwischen Tabelle und Zeitpaar (Issue „Testsuite verschlanken“, AP8)',
        () {
          // 1. Nur im Fließtext erwähnt, keine Überschrift „Laufzeiten der Testsuite“.
          final ohneAbschnitt = _readmeLaufzeitenBefunde(
            '# Projekt\n\n'
            'Die Zeiten stehen im Abschnitt „Laufzeiten der Testsuite“:\n'
            '- `$_befehlNormal` → 12:28 min (2026-12-12)\n'
            '- `$_befehlLangsam` → 02:10 min (2026-12-12)\n',
          );
          expect(
            ohneAbschnitt,
            isNotEmpty,
            reason: 'Ohne eigene Markdown-Überschrift muss AK24 anschlagen.',
          );

          // 2. Ein Befehl fehlt.
          final ohneLangsam = _readmeLaufzeitenBefunde(
            '## $_laufzeitenAbschnitt\n\n'
            '- `$_befehlNormal` → 12:28 min (2026-12-12)\n',
          );
          expect(
            ohneLangsam.join('\n'),
            contains(_befehlLangsam),
            reason: 'Fehlt der langsame Befehl, muss AK24 ihn melden.',
          );

          // 3. Nur Zielwert (< 30 min / < 40 min), keine gemessene Zeit.
          final nurZielwert = _readmeLaufzeitenBefunde(
            '## $_laufzeitenAbschnitt\n\n'
            '| Lauf | Befehl | Dauer | Zielwert | Messdatum |\n'
            '| --- | --- | --- | --- | --- |\n'
            '| Normal | `$_befehlNormal` | — | < 30 min | 2026-12-12 |\n'
            '| Langsam | `$_befehlLangsam` | — | < 40 min | 2026-12-12 |\n',
          );
          expect(
            nurZielwert,
            hasLength(greaterThanOrEqualTo(2)),
            reason:
                'Bloße Zielwerte (< 30 min / < 40 min) dürfen nie als '
                'gemessene Zeiten gelten.',
          );

          // 4. Platzhalter (TBD / --:--) statt Messung.
          final platzhalter = _readmeLaufzeitenBefunde(
            '## $_laufzeitenAbschnitt\n\n'
            '- `$_befehlNormal` → TBD (2026-12-12)\n'
            '- `$_befehlLangsam` → --:-- min (2026-12-12)\n',
          );
          expect(
            platzhalter,
            isNotEmpty,
            reason: 'Platzhalter wie TBD oder --:-- müssen gemeldet werden.',
          );

          // 5. Ungültige Uhrzeit/Dauer (Sekunden >= 60) oder 00:00.
          final ungueltigeDauer = _readmeLaufzeitenBefunde(
            '## $_laufzeitenAbschnitt\n\n'
            '- `$_befehlNormal` → 12:75 min (2026-12-12)\n'
            '- `$_befehlLangsam` → 00:00 min (2026-12-12)\n',
          );
          expect(
            ungueltigeDauer,
            hasLength(greaterThanOrEqualTo(2)),
            reason:
                'Ungültige Sekunden (>= 60) und Dauer 00:00 müssen gemeldet '
                'werden.',
          );

          // 6. Fehlendes oder unmögliches Kalenderdatum (30. Februar).
          final ohneDatum = _readmeLaufzeitenBefunde(
            '## $_laufzeitenAbschnitt\n\n'
            '- `$_befehlNormal` → 12:28 min\n'
            '- `$_befehlLangsam` → 02:10 min (2026-02-30)\n',
          );
          expect(
            ohneDatum,
            hasLength(greaterThanOrEqualTo(2)),
            reason:
                'Fehlendes Messdatum und ungültiges Datum (2026-02-30) '
                'müssen gemeldet werden.',
          );

          // 7. Widerspruch zwischen Tabelle und Zeitpaar.
          final widerspruch = _readmeLaufzeitenBefunde(
            '## $_laufzeitenAbschnitt\n\n'
            '| Lauf | Befehl | Gemessene Dauer | Zielwert | Messdatum |\n'
            '| --- | --- | --- | --- | --- |\n'
            '| Normal | `$_befehlNormal` | 12:28 min | < 30 min | 2026-12-12 |\n'
            '| Langsam | `$_befehlLangsam` | 02:10 min | < 40 min | 2026-12-12 |\n\n'
            '- `$_befehlNormal` → 15:00 min (2026-12-12)\n'
            '- `$_befehlLangsam` → 02:10 min (2026-12-12)\n',
          );
          expect(
            widerspruch,
            isNotEmpty,
            reason:
                'Widersprüchliche Zeiten für denselben Befehl (12:28 vs. '
                '15:00) müssen gemeldet werden.',
          );
        },
      );
    },
  );

  group(
    'AK27: Keine Unit-Test-Datei ist in test/REGRESSION.md als entfernt '
    'gelistet',
    () {
      test(
        'test/REGRESSION.md listet keine Unit-Test-Datei als entfernt: Alle '
        'Tabellenzeilen im gesamten Dokument nennen ausschließlich entfernte '
        'Dateien unter test/abnahme/ (keine Datei unter test/unit/, keine '
        'Testdatei direkt unter test/ wie test/fehlerberichte_test.dart und '
        'keinen Dateinamen einer Unit-Test-Datei), und keine Aufzählungszeile '
        'listet eine Unit-Test-Datei als entfernt (Issue „Testsuite '
        'verschlanken“, AP8)',
        () {
          final projekt = _projektVerzeichnis().path;
          final datei = File('$projekt/$_regressionDatei');

          expect(
            datei.existsSync(),
            isTrue,
            reason:
                '$_regressionDatei liegt im Branch und listet ausschließlich '
                'entfernte Abnahme-Dateien (Anforderung 9, AK27).',
          );

          final unitDateien = [
            for (final d in _dateien)
              if (d.inUnit && d.pfad.endsWith('_test.dart')) d.pfad,
          ]..sort();
          expect(
            unitDateien,
            isNotEmpty,
            reason:
                'Unter $_unitOrdner/ und direkt unter test/ liegen die '
                'Unit-Test-Dateien des Projekts – der Scan muss sie finden.',
          );

          final befunde = _keineUnitTestInRegressionBefunde(
            datei.readAsStringSync(),
            unitDateien: unitDateien,
            projektPfad: projekt,
          );

          expect(
            befunde,
            isEmpty,
            reason:
                'Keine Unit-Test-Datei darf in $_regressionDatei als entfernt '
                'gelistet sein (alle gelisteten entfernten Dateien liegen '
                'unter $_abnahmeOrdner/):\n${befunde.join('\n')}',
          );
        },
      );

      test(
        'Gegenprobe AK27: Die Prüfung meldet eine Unit-Test-Datei unter '
        'test/unit/ (mit und ohne Backticks, auch in einem neuen Abschnitt), '
        'test/fehlerberichte_test.dart direkt unter test/, einen bloßen '
        'Unit-Test-Dateinamen, einen Pfad mit „..“-Ausbruch sowie eine '
        'Unit-Test-Datei in einer Aufzählungszeile – erlaubt aber den '
        'Fließtext-Hinweis, dass test/fehlerberichte_test.dart erhalten '
        'bleibt (Issue „Testsuite verschlanken“, AP8)',
        () {
          const beispielUnit = [
            'test/unit/hud_test.dart',
            'test/fehlerberichte_test.dart',
          ];

          // Sauberes Beispiel inkl. Fließtext-Hinweis auf test/fehlerberichte_test.dart.
          final sauber = _keineUnitTestInRegressionBefunde(
            '## Fehlerberichte (AP7)\n\n'
            'Die Unit-Tests in `test/fehlerberichte_test.dart` bleiben unverändert.\n\n'
            '| Entfernte Testdatei | Verbleibender Test |\n'
            '| --- | --- |\n'
            '| test/abnahme/sentry_ap1_einbindung_und_schluessel_test.dart | '
            'test/abnahme/fehlerberichte_test.dart → „Einbindung“ |\n',
            unitDateien: beispielUnit,
          );
          expect(
            sauber,
            isEmpty,
            reason:
                'Ein bloßer Fließtext-Hinweis, dass eine Unit-Test-Datei '
                'erhalten bleibt, darf keinen Fehlalarm auslösen.',
          );

          // 1. Unit-Test unter test/unit/ (in neuem Abschnitt, mit Backticks).
          final unitInTabelle = _keineUnitTestInRegressionBefunde(
            '## Sonstiges\n\n'
            '| Entfernte Testdatei | Verbleibender Test |\n'
            '| --- | --- |\n'
            '| `test/unit/hud_test.dart` | test/abnahme/bank_test.dart → „HUD“ |\n',
            unitDateien: beispielUnit,
          );
          expect(
            unitInTabelle.join('\n'),
            contains('test/unit/hud_test.dart'),
            reason:
                'Eine Unit-Test-Datei unter test/unit/ in einer Tabelle '
                '(auch mit Backticks und in neuem Abschnitt) muss gemeldet '
                'werden.',
          );

          // 2. Testdatei direkt unter test/ (test/fehlerberichte_test.dart).
          final topLevelUnit = _keineUnitTestInRegressionBefunde(
            '## Fehlerberichte (AP7)\n\n'
            '| Entfernte Testdatei | Verbleibender Test |\n'
            '| --- | --- |\n'
            '| test/fehlerberichte_test.dart | '
            'test/abnahme/fehlerberichte_test.dart → „Test“ |\n',
            unitDateien: beispielUnit,
          );
          expect(
            topLevelUnit.join('\n'),
            contains('test/fehlerberichte_test.dart'),
            reason:
                'Eine Unit-Test-Datei direkt unter test/ in einer Tabelle '
                'muss gemeldet werden.',
          );

          // 3. Bloßer Dateiname einer Unit-Test-Datei in Tabelle.
          final basisName = _keineUnitTestInRegressionBefunde(
            '## Bank (AP4)\n\n'
            '| Entfernte Testdatei | Verbleibender Test |\n'
            '| --- | --- |\n'
            '| hud_test.dart | test/abnahme/bank_test.dart → „HUD“ |\n',
            unitDateien: beispielUnit,
          );
          expect(
            basisName.join('\n'),
            contains('hud_test.dart'),
            reason:
                'Ein bloßer Dateiname einer Unit-Test-Datei in der Tabelle '
                'muss gemeldet werden.',
          );

          // 4. Pfad-Ausbruch über „..“ in test/unit/.
          final ausbruch = _keineUnitTestInRegressionBefunde(
            '## Bank (AP4)\n\n'
            '| Entfernte Testdatei | Verbleibender Test |\n'
            '| --- | --- |\n'
            '| test/abnahme/../unit/hud_test.dart | '
            'test/abnahme/bank_test.dart → „HUD“ |\n',
            unitDateien: beispielUnit,
          );
          expect(
            ausbruch,
            isNotEmpty,
            reason:
                'Ein Pfad-Ausbruch über „..“ nach test/unit/ muss gemeldet '
                'werden.',
          );

          // 5. Unit-Test-Datei in einer Aufzählungszeile.
          final aufzaehlung = _keineUnitTestInRegressionBefunde(
            '## Bank (AP4)\n\n'
            '| Entfernte Testdatei | Verbleibender Test |\n'
            '| --- | --- |\n'
            '| test/abnahme/ui_ap4_bank_test.dart | '
            'test/abnahme/bank_test.dart → „Bank“ |\n\n'
            '- `test/unit/hud_test.dart` (3 Tests): entfernt\n'
            '- `hud_test.dart` (3 Tests): entfernt\n',
            unitDateien: beispielUnit,
          );
          expect(
            aufzaehlung,
            hasLength(greaterThanOrEqualTo(2)),
            reason:
                'Unit-Test-Dateien in Aufzählungszeilen müssen ebenfalls '
                'gemeldet werden.',
          );
        },
      );
    },
  );
}

/// Das Tag des langsamen Laufs (deklariert in `dart_test.yaml`).
const String _tag = 'langsam';

/// Ordner der getaggten Bildschirmfoto-Tests (außerhalb von `test/abnahme`).
const String _langsamOrdner = 'test/langsam';

/// Ordner der Unit-Tests.
const String _unitOrdner = 'test/unit';

/// Der eine Golden-Ordner des Projekts.
const String _goldenOrdner = 'test/ui/goldens';

/// Auflösung des normalen Laufs (Spezifikation, Anforderung 3): die der
/// Zielgeräte – als Name der Prüfgröße `<format>_<breite>x<hoehe>`.
const String _normal = 'quer_1920x1200';

/// Screens mit Golden-Vergleich vor AP1: die zehn Screens je Prüfgröße und
/// die beiden Feiern (dieselben Namen wie in der Abnahme
/// `testsuite_ap7_nur_querformat_test.dart`). „Bleibt genau ein ungetaggter“
/// gilt für jeden von ihnen – geht ein Golden samt Vergleich verloren,
/// meldet sich die Prüfung.
const List<String> _screensVorAp1 = [
  'start_erstellung',
  'start_begruessung',
  'welt',
  'charakter',
  'bank',
  'belohnung',
  'minispiel_auswahl',
  'minispiel_einkaufsladen',
  'minispiel_geldstadt',
  'minispiel_sparabenteuer',
  'bank_feier',
  'levelup_feier',
];

/// Namensbestandteile, die einen reinen Foto-Test ausweisen.
const List<String> _fotoTestNamen = ['Foto', 'Bildschirmfoto'];

/// Platzhalter für einen Bildnamens-Teil, der sich nicht auflösen lässt.
const String _unbekannt = '\u0000';

/// `matchesGoldenFile('…' '…')` – die Zeichenketten-Literale des Aufrufs
/// (auch über Zeilenumbrüche hinweg aneinandergereiht).
final RegExp _goldenAufruf = RegExp(
  r'''matchesGoldenFile\(\s*((?:\s*['"][^'"\n]*['"]\s*)+)''',
);

/// Zeichenketten-Literal ohne Zeilenumbruch (sein Inhalt ist die Gruppe).
final RegExp _literal = RegExp(r'''['"]([^'"\n]*)['"]''');

/// Interpolation in einem Bildnamen: `${…}` (Gruppe 1: der Ausdruck) oder
/// `$name` (Gruppe 2: der Name).
final RegExp _interpolation = RegExp(r'\$(?:\{([^}]*)\}|([A-Za-z_]\w*))');

/// Ein einfacher Name im Interpolationsausdruck (`groesse`, `viewport.name`).
final RegExp _einfacherName = RegExp(r'^(\w+)(?:\.name)?$');

/// `for (final x in Liste)` – die Schleifenvariable steht für die Prüfgrößen
/// der Liste.
final RegExp _forSchleife = RegExp(
  r'\bfor\s*\(\s*final\s+(\w+)\s+in\s+([\w.]+)\s*\)',
);

/// `final x = Liste.single;` – die Variable steht für die eine Prüfgröße.
final RegExp _einzel = RegExp(r'\bfinal\s+(\w+)\s*=\s*([\w.]+)\.single\s*;');

/// Prüfgröße am Ende eines Bildnamens, die keiner Liste der Helfer entstammt.
final RegExp _pruefgroesseMuster = RegExp(r'[_-](quer|hoch)_\d+x\d+(?=\.png$)');

/// Datei-Anfang: die Annotation mit der Tag-Liste.
final RegExp _annotation = RegExp(r'@Tags\s*\(\s*(?:const\s*)?\[([^\]]*)\]');

/// Die Annotation über der `library;`-Direktive am Dateianfang (davor nichts
/// als Kommentare, dazwischen höchstens weitere Annotationen).
final RegExp _annotationUeberLibrary = RegExp(
  r'^\s*@Tags\s*\(\s*(?:const\s*)?\[([^\]]*)\]\s*\)'
  r'(?:\s*@\w+\s*\([^)]*\))*\s*library\b',
);

/// Benanntes Argument `tags:` mit einer Liste oder einem einzelnen Literal.
final RegExp _tagsArgument = RegExp(
  r'''\btags\s*:\s*(?:\[\s*([^\]]*?)\s*\]|'([^'\n]*)'|"([^"\n]*)")''',
);

/// Anfang eines Tests (`testWidgets(…` / `test(…`) mit seinem Namen.
final RegExp _testOeffner = RegExp(
  r"""\b(?:testWidgets|test)\s*\(\s*((?:\s*'[^'\n]*'\s*)+)""",
);

/// Schlüssel einer YAML-Zuordnung (`tags:`), auch in Anführungszeichen.
final RegExp _yamlSchlussel = RegExp(
  r'''([A-Za-z0-9_.-]+|"[^"\n]*"|'[^'\n]*')\s*:(?:\s|$)''',
);

/// Wert in geschweiften Klammern (`{langsam: null}`) hinter einem Schlüssel.
final RegExp _yamlFlow = RegExp(r'^\{(.*)\}$');

/// Alle Dart-Dateien unter `test/` (Tests, Helfer, Kits), mit vom Kommentar
/// befreitem Code, Tag und Bildschirmfoto-Stellen.
final List<_Testdatei> _dateien = [
  for (final datei in _dartDateien()) _Testdatei(datei),
];

/// Liest `dart_test.yaml` so weit, wie die Strukturprüfung sie braucht: eine
/// verschachtelte Zuordnung. Der Wert eines Schlüssels ist eine Zuordnung
/// (seine Kind-Schlüssel), wenn hinter dem Doppelpunkt nichts steht oder eine
/// Zuordnung in geschweiften Klammern folgt – sonst der Text der Zeile ohne
/// Anführungszeichen. Kommentare und leere Zeilen überspringt der Leser;
/// Zeilen ohne Schlüssel (Fortsetzungen mehrzeiliger Skalare, Listeneinträge)
/// lassen die Zuordnung unverändert.
Map<String, Object?> _yamlBaum(String text) {
  final wurzel = <String, Object?>{};
  // Offene Ebenen von außen nach innen; die Wurzel liegt vor jeder Zeile.
  final ebenen = <({int einzug, Map<String, Object?> zuordnung})>[
    (einzug: -1, zuordnung: wurzel),
  ];
  for (final rohzeile in text.split('\n')) {
    final inhalt = _ohneKommentar(rohzeile).trimRight();
    if (inhalt.trim().isEmpty) continue;
    final schlussel = _yamlSchlussel.firstMatch(inhalt.trimLeft());
    if (schlussel == null) continue;
    final einzug = inhalt.length - inhalt.trimLeft().length;
    // Tiefere Ebenen schließen sich, sobald wieder weniger eingerückt wird.
    while (ebenen.last.einzug >= einzug) {
      ebenen.removeLast();
    }
    final zuordnung = ebenen.last.zuordnung;
    final name = _ohneAnfuehrung(schlussel.group(1)!);
    final rest = inhalt.trimLeft().substring(schlussel.end).trim();
    if (rest.isEmpty) {
      // Die Kind-Schlüssel folgen eingerückt in den nächsten Zeilen.
      final kinder = <String, Object?>{};
      zuordnung[name] = kinder;
      ebenen.add((einzug: einzug, zuordnung: kinder));
    } else {
      final flow = _yamlFlow.firstMatch(rest);
      zuordnung[name] = flow != null
          ? _yamlFluss(flow.group(1)!)
          : _ohneAnfuehrung(rest);
    }
  }
  return wurzel;
}

/// Zuordnung in geschweiften Klammern (`langsam: null, x: {y: 2}`) – der
/// Inhalt zwischen `{` und `}`.
Map<String, Object?> _yamlFluss(String inhalt) {
  final zuordnung = <String, Object?>{};
  final eintraege = <String>[];
  var tiefe = 0;
  var anfang = 0;
  for (var i = 0; i <= inhalt.length; i++) {
    final zeichen = i < inhalt.length ? inhalt[i] : ',';
    if (zeichen == '{') tiefe++;
    if (zeichen == '}') tiefe--;
    if (zeichen != ',' || tiefe != 0) continue;
    if (i > anfang) eintraege.add(inhalt.substring(anfang, i).trim());
    anfang = i + 1;
  }
  for (final eintrag in eintraege) {
    final doppelpunkt = eintrag.indexOf(':');
    if (doppelpunkt < 0) continue;
    final name = _ohneAnfuehrung(eintrag.substring(0, doppelpunkt).trim());
    final wert = eintrag.substring(doppelpunkt + 1).trim();
    final kinder = _yamlFlow.firstMatch(wert);
    if (wert.isEmpty || wert == 'null') {
      zuordnung[name] = null;
    } else if (kinder != null) {
      zuordnung[name] = _yamlFluss(kinder.group(1)!);
    } else {
      zuordnung[name] = _ohneAnfuehrung(wert);
    }
  }
  return zuordnung;
}

/// Schneidet den Kommentar einer YAML-Zeile ab (`#` am Zeilenanfang oder nach
/// Leerraum, außerhalb von Anführungszeichen).
String _ohneKommentar(String zeile) {
  var anfuehrung = '';
  for (var i = 0; i < zeile.length; i++) {
    final zeichen = zeile[i];
    if (anfuehrung.isEmpty && (zeichen == "'" || zeichen == '"')) {
      anfuehrung = zeichen;
    } else if (zeichen == anfuehrung) {
      anfuehrung = '';
    } else if (zeichen == '#' && (i == 0 || zeile[i - 1].trim().isEmpty)) {
      return zeile.substring(0, i);
    }
  }
  return zeile;
}

/// Ein Wort ohne führendes und ohne abschließendes Anführungszeichen.
String _ohneAnfuehrung(String wort) =>
    wort.replaceAll(RegExp(r'''^['"]|['"]$'''), '');

/// Trägt der Code das Tag – als Annotation irgendwo oder als `tags:`-Argument?
bool _traegtTag(String code) {
  for (final m in _annotation.allMatches(code)) {
    if (_literale(m.group(1)!).contains(_tag)) return true;
  }
  for (final m in _tagsArgument.allMatches(code)) {
    final werte = m.group(1) ?? m.group(2) ?? m.group(3) ?? '';
    if (m.group(1) == null ? werte == _tag : _literale(werte).contains(_tag)) {
      return true;
    }
  }
  return false;
}

/// Trägt der Code das Tag in der vereinbarten Form: Annotation mit dem Tag
/// über der `library;`-Direktive am Dateianfang?
bool _tagKonvention(String code) {
  final anfang = _annotationUeberLibrary.firstMatch(code);
  return anfang != null && _literale(anfang.group(1)!).contains(_tag);
}

/// Inhalte der Zeichenketten-Literale in [text] (in Reihenfolge).
List<String> _literale(String text) => [
  for (final m in _literal.allMatches(text)) m.group(1)!,
];

/// Prüfgrößen mit ihren Listen-Namen aus den Helfern: ein interpolierter
/// Bildname `${liste}` bzw. eine Schleifenvariable `in liste` steht für
/// genau diese Namen.
Map<String, List<String>> _groessenListen() => {
  'pruefgroessen': [for (final p in pruefgroessen) p.name],
  'aufloesungNormal': [aufloesungNormal.name],
  'aufloesungenLangsam': [for (final p in aufloesungenLangsam) p.name],
  'querKlein': [querKlein.name],
  'querGross': [querGross.name],
  'companionViewports': [for (final v in companionViewports) v.name],
  'fotoViewportNormal': [fotoViewportNormal.name],
  'fotoViewportsLangsam': [for (final v in fotoViewportsLangsam) v.name],
  'viewportHochKlein': [viewportHochKlein.name],
  'viewportQuerKlein': [viewportQuerKlein.name],
  'viewportHochGross': [viewportHochGross.name],
  'viewportQuerGross': [viewportQuerGross.name],
};

/// Alle Prüfgrößen-Namen der Helfer.
final Set<String> _groessenNamen = _groessenListen().values
    .expand((namen) => namen)
    .toSet();

/// Variablen des Codes, die für Prüfgrößen stehen: Schleifenvariablen über
/// eine Liste der Helfer und `x = Liste.single`.
Map<String, List<String>> _groessenVariablen(
  String code,
  Map<String, List<String>> listen,
) => {
  for (final m in _forSchleife.allMatches(code))
    if (listen.containsKey(m[2])) m[1]!: listen[m[2]]!,
  for (final m in _einzel.allMatches(code))
    if (listen.containsKey(m[2])) m[1]!: [listen[m[2]]!.single],
};

/// Löst die Interpolationen eines Bildnamens auf: Steht der Ausdruck für
/// Prüfgrößen, entsteht je Prüfgröße ein Name; was sich nicht auflösen lässt,
/// bleibt Platzhalter.
Set<String> _aufgeloest(
  String literal,
  Map<String, List<String>> listen,
  Map<String, List<String>> variablen,
) {
  var ergebnisse = {literal};
  for (final m in _interpolation.allMatches(literal)) {
    final ausdruck = (m.group(1) ?? m.group(2)!).trim();
    final name = _einfacherName.firstMatch(ausdruck)?.group(1);
    final namen = name == null ? null : variablen[name] ?? listen[name];
    final teile = namen ?? const [_unbekannt];
    ergebnisse = {
      for (final eintrag in ergebnisse)
        for (final teil in teile) eintrag.replaceFirst(m.group(0)!, teil),
    };
  }
  return ergebnisse;
}

/// Prüfgröße im Namen eines Bilds (`…_<format>_<breite>x<hoehe>.png`), oder
/// `null`, wenn der Name keine trägt oder sie sich nicht auflösen ließ.
String? _groesseVon(String pfad) {
  final name = _bildName(pfad);
  // Goldens heißen `<screen>_<prüfgröße>.png`, Fotos `<ablauf>-<viewport>.png`.
  for (final groesse in _groessenNamen) {
    if (name.endsWith('_$groesse.png') || name.endsWith('-$groesse.png')) {
      return groesse;
    }
  }
  final fremd = _pruefgroesseMuster.stringMatch(name);
  return fremd?.substring(1);
}

/// Bildname (letzter Pfadteil).
String _bildName(String pfad) => pfad.split('/').last;

/// Screen eines Bildnamens: der Name ohne die Prüfgröße.
String _screenVon(String bild, String groesse) =>
    bild.substring(0, bild.length - '_$groesse.png'.length);

/// Bildname für eine Meldung: Platzhalter stattdessen „…“.
String _lesbar(String bild) => bild.replaceAll(_unbekannt, '…');

/// Golden-Dateien des Projekts (nur Dateinamen).
List<String> _goldenDateien() {
  final ordner = Directory('${_projektVerzeichnis().path}/$_goldenOrdner');
  return [
    for (final eintrag in ordner.listSync())
      if (eintrag is File && eintrag.path.endsWith('.png'))
        eintrag.uri.pathSegments.last,
  ]..sort();
}

/// Entfernt Zeilen- und Blockkommentare, ohne die Zeilennummern zu ändern –
/// übrig bleibt der ausführbare Code einschließlich der Zeichenketten.
String _ohneKommentare(String quelltext) => quelltext
    .replaceAllMapped(
      RegExp(r'/\*[\s\S]*?\*/'),
      // So viele Leerzeilen wie der Kommentar Zeilen hatte.
      (m) => List<String>.filled('\n'.allMatches(m[0]!).length, '\n').join(),
    )
    .split('\n')
    .map((zeile) => zeile.trimLeft().startsWith('//') ? '' : zeile)
    .join('\n');

/// 1-basierte Zeilennummer der Stelle [offset] im Code.
int _zeile(String code, int offset) =>
    '\n'.allMatches(code.substring(0, offset)).length + 1;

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

/// Alle Dart-Dateien unter `test/`.
List<File> _dartDateien() =>
    Directory('${_projektVerzeichnis().path}/test')
        .listSync(recursive: true)
        .whereType<File>()
        .where((datei) => datei.path.endsWith('.dart'))
        .toList();

/// Liegt [bild] in einem reinen Foto-Test – einem Test, dessen Name „Foto …“
/// bzw. „Bildschirmfoto …“ lautet und der nur ein Bild schreibt?
bool _inReinemFotoTest(String code, _Bild bild) {
  final davor = _testOeffner
      .allMatches(code)
      .where((o) => o.start < bild.offset);
  if (davor.isEmpty) return false; // Foto-Helfer außerhalb eines Tests
  final name = _literale(davor.last.group(1)!).join();
  return _fotoTestNamen.any(name.contains);
}

/// Eine Dart-Datei unter `test/`, wie die Strukturprüfung sie sieht.
class _Testdatei {
  _Testdatei(File datei)
    : pfad = _relativ(datei),
      code = _ohneKommentare(datei.readAsStringSync()) {
    bilder = _bilderSuchen(code, pfad);
  }

  /// Pfad relativ zum Projektverzeichnis.
  final String pfad;

  /// Ausführbarer Code (ohne Kommentare, gleiche Zeilennummern).
  final String code;

  /// Bildschirmfoto-Stellen der Datei (Golden-Vergleiche und Fotos).
  late final List<_Bild> bilder;

  /// Reine Foto-Tests der Datei: Foto-Stellen in Tests namens „Foto …“.
  late final List<_Bild> reineFotos = [
    for (final bild in bilder)
      if (bild.foto && _inReinemFotoTest(code, bild)) bild,
  ];

  late final bool getaggt = _traegtTag(code);
  late final bool konvention = _tagKonvention(code);

  bool get unterLangsam => pfad.startsWith('$_langsamOrdner/');

  /// Unit-Test der Testrolle Entwicklung: unter `test/unit/` oder eine
  /// Testdatei direkt unter `test/` (außerhalb der Screen-Suite `test/ui`,
  /// der Abnahme und des langsamen Ordners).
  bool get inUnit =>
      pfad.startsWith('$_unitOrdner/') ||
      !pfad.substring('test/'.length).contains('/');
}

/// Pfad relativ zum Projektverzeichnis, mit `/` auch unter Windows.
String _relativ(FileSystemEntity eintrag) => eintrag.path
    .substring(_projektVerzeichnis().path.length + 1)
    .replaceAll('\\', '/');

/// Sammelt die Bildschirmfoto-Stellen eines Codes: jeder Aufruf mit seinem
/// aufgelösten Ziel (projektrelativ).
List<_Bild> _bilderSuchen(String code, String pfad) {
  final ordner = pfad.split('/')..removeLast();
  final listen = _groessenListen();
  final variablen = _groessenVariablen(code, listen);
  final bilder = <_Bild>[];
  for (final m in _goldenAufruf.allMatches(code)) {
    final literal = _literale(m.group(1)!).join();
    if (literal.isEmpty || literal.contains(':')) continue;
    final pfade = {
      for (final name in _aufgeloest(literal, listen, variablen))
        _normalisieren([...ordner, ...name.split('/')]),
    };
    bilder.add(
      _Bild(
        stelle: '$pfad:${_zeile(code, m.start)}',
        offset: m.start,
        foto: pfade.any((p) => p.contains('abnahme-bilder')),
        pfade: pfade,
      ),
    );
  }
  return bilder;
}

/// Eine Bildschirmfoto-Stelle: ein `matchesGoldenFile(…)`-Aufruf.
class _Bild {
  const _Bild({
    required this.stelle,
    required this.offset,
    required this.foto,
    required this.pfade,
  });

  /// `<Datei>:<Zeile>`.
  final String stelle;

  /// Stelle im Code (für die Zuordnung zum umgebenden Test).
  final int offset;

  /// Nur ein Foto nach `build/abnahme-bilder/` (kein Vergleich).
  final bool foto;

  /// Ziele des Aufrufs, projektrelativ (bei Interpolation alle Prüfgrößen).
  final Set<String> pfade;
}

// ---- AP2: Regressionssuite Orte (Akzeptanzkriterien 6, 7 und 8) ------------

/// Ordner der Abnahmetests: die Regressionssuiten je Bereich, ihre Kits und
/// die Strukturprüfungen dieser Datei.
const String _abnahmeOrdner = 'test/abnahme';

/// Regressionssuite der Orte (Spezifikation „Testsuite verschlanken“,
/// Anforderung 6).
const String _orteSuite = '$_abnahmeOrdner/orte_test.dart';

/// Liste der entfernten Abnahme-Dateien mit dem verbleibenden Test
/// (Anforderung 9).
const String _regressionDatei = 'test/REGRESSION.md';

/// Die Abnahme-Dateien der Orte vor AP2 (47 Tests) – sie sind die „bisherigen
/// Testdateien der Orte“, die Anforderung 6 als entfernt verlangt. Die Liste
/// ist der Stand vor dem Paket; ein laterer Testsuite-Stand kann sie nicht
/// mehr aus dem Branch ablesen.
const List<String> _orteDateienVorAp2 = [
  '$_abnahmeOrdner/ap3_spielwelt_orte_test.dart',
  '$_abnahmeOrdner/kosmo_ap1_orte_test.dart',
  '$_abnahmeOrdner/ui2t2_ap2_ortskacheln_test.dart',
  '$_abnahmeOrdner/ui_ap1_spielwelt_test.dart',
  '$_abnahmeOrdner/ui_ap1_spielwelt_golden_test.dart',
];

/// Wörtliche Anfänge der Testnamen in den fünf Dateien vor AP2. Steht einer
/// davon im Testnamen einer anderen Abnahme-Datei, lebt der frühere Test
/// dort unter anderem Dateinamen weiter.
const List<String> _orteTestNamensStemmeVorAp2 = [
  'Kind erstellt den Charakter und sieht in der Spielwelt Geldstadt',
  'In der Bank wartet das große Sparschwein mit Sparziel-Anzeige',
  'Jeden Ort per Touch öffnen und mit dem Haus-Button zurück',
  'Ein zusätzlich registrierter Ort erscheint in der Übersicht und ist '
      'spielbar',
  'Kosmo mit mehrzeiligem Hinweis verdeckt kein interaktives Element',
  'Startkarte des Minispiels und Haus-Knopf lassen sich bei mehrzeiligem '
      'Hinweis antippen',
  'AK1 Die Übersicht zeigt jeden Ort, den das Issue nennt',
  'Ortskacheln im Entwurfsaufbau: Erster Start → Charakter → Spielwelt',
  'Nach dem Weg zurück aus einem Ort stehen die Kacheln unverändert',
  'Gegenprobe: Die Messung sieht einen Wortumbruch im Wort und eine Ellipse',
  'UI-Prüfung: Spielwelt – jedes interaktive Element sichtbar',
  'Overflow & SafeArea: Spielwelt ohne Overflow',
  'Durchspielen: Kind tippt jedes Element der Spielwelt an',
  'Durchspielen im Querformat: Spielwelt bleibt komplett bedienbar',
  'Spielwelt-Übersicht im Golden-Ablauf: HUD und Knöpfe stehen wie',
];

/// Die aktuellen Funktionen der Orte – nach den Akzeptanzkriterien der
/// früheren Issues, wie die bisherigen Orte-Tests sie in ihren
/// Kopfkommentaren zitieren (erste Lieferung AP8–AP10, Kosmo AP1–AP3,
/// UI-Überholung Kriterium 3–5, UI-Überholung 2 Teil 2 Kriterium 8). Nicht
/// mehr aktuell ist nur die Prüfung im Hochformat (die App läuft seit dem
/// Issue „Spielstand sicher speichern …“ fest im Querformat).
///
/// Eine Funktion ist abgedeckt, wenn eine Zeile des Kopfkommentars
/// (Funktion und Testname zusammen) jede ihrer Wortgruppen enthält –
/// innerhalb einer Gruppe genügt ein Wort (Groß-/Kleinschreibung egal).
const List<({String funktion, List<List<String>> wortgruppen})>
_orteFunktionen = [
  (
    funktion: 'Spielwelt-Übersicht zeigt jeden Ort der Registry – Geldstadt, '
        'Einkaufsladen und Bank',
    wortgruppen: [
      ['registry', 'jeden ort', 'geldstadt'],
      ['bank'],
    ],
  ),
  (
    funktion: 'In der Bank wartet das große Sparschwein mit Sparziel-Anzeige',
    wortgruppen: [
      ['sparschwein'],
      ['sparziel'],
    ],
  ),
  (
    funktion: 'Jeder Ort ist per Touch erreichbar, der Haus-Button führt '
        'zurück in die Übersicht',
    wortgruppen: [
      ['öffnet', 'erreichbar', 'per touch', 'tippt'],
      ['zurück', 'haus-button', 'haus-knopf'],
    ],
  ),
  (
    funktion: 'Die Übersicht baut ihre Orte aus der Registry: ein zusätzlich '
        'registrierter Ort erscheint, ohne dass die Übersicht geändert wird',
    wortgruppen: [
      ['registriert'],
    ],
  ),
  (
    funktion: 'Kosmo mit mehrzeiligem Hinweis in der Geldstadt: verdeckt kein '
        'interaktives Element, alles mindestens 48×48 dp, kein Overflow',
    wortgruppen: [
      ['kosmo'],
      ['mehrzeilig'],
      ['geldstadt'],
      ['verdeckt'],
      ['48'],
      ['overflow'],
    ],
  ),
  (
    funktion: 'Kosmo mit mehrzeiligem Hinweis im Einkaufsladen: verdeckt kein '
        'interaktives Element, alles mindestens 48×48 dp, kein Overflow',
    wortgruppen: [
      ['kosmo'],
      ['mehrzeilig'],
      ['einkaufsladen'],
      ['verdeckt'],
      ['48'],
      ['overflow'],
    ],
  ),
  (
    funktion: 'Kosmo mit mehrzeiligem Hinweis in der Bank: verdeckt kein '
        'interaktives Element, alles mindestens 48×48 dp, kein Overflow',
    wortgruppen: [
      ['kosmo'],
      ['mehrzeilig'],
      ['bank'],
      ['verdeckt'],
      ['48'],
      ['overflow'],
    ],
  ),
  (
    funktion: 'Aktions-Buttons der Orte lassen sich bei mehrzeiligem '
        'Kosmo-Text antippen: Startkarte und Haus-Knopf (der Tipp trifft '
        'die Aktion, nicht Kosmo)',
    wortgruppen: [
      ['mehrzeilig'],
      ['antipp'],
      ['startkarte'],
      ['haus-knopf', 'haus-button'],
    ],
  ),
  (
    funktion: 'In der Bank lässt sich die Münze bei mehrzeiligem Hinweis '
        'ins Sparschwein Einzahlen (der Kontostand steigt)',
    wortgruppen: [
      ['münze'],
      ['antipp'],
    ],
  ),
  (
    funktion: 'Ortskacheln im Entwurfsaufbau: Name in einer Zeile über die '
        'volle Breite, Unterzeile, Grafik unten rechts, Raster füllt die '
        'Fläche bis zur Kosmo-Leiste',
    wortgruppen: [
      ['kachel'],
      ['unterzeile'],
      ['grafik'],
      ['kosmo-leiste'],
    ],
  ),
  (
    funktion: 'Nach dem Weg zurück aus einem Ort stehen die Kacheln '
        'unverändert (kein Wortumbruch, nichts abgeschnitten)',
    wortgruppen: [
      ['kachel'],
      ['unverändert'],
    ],
  ),
  (
    funktion: 'Spielwelt-Übersicht besteht die UI-Prüfung: jedes interaktive '
        'Element sichtbar und unverdeckt, keine Überschneidung, alle '
        'Touch-Targets mindestens 48×48 dp',
    wortgruppen: [
      ['ui-prüfung'],
      ['unverdeckt'],
      ['48'],
      ['überschneidung'],
      ['overflow'],
    ],
  ),
  (
    funktion: 'Spielwelt-Übersicht ohne Overflow (auch beim Scrollen), '
        'Systemleisten frei (SafeArea)',
    wortgruppen: [
      ['systemleisten', 'safearea'],
      ['overflow'],
    ],
  ),
  (
    funktion: 'Durchspielen der Spielwelt: Kosmos Sprechblase liest wieder '
        'vor, jede Ortskarte öffnet den Ort, Garderobe öffnet und schließt, '
        'Haus-Button und Rakete wechseln zwischen Start und Welt',
    wortgruppen: [
      ['sprechblase', 'vorlesen', 'liest'],
      ['garderobe'],
      ['rakete'],
    ],
  ),
  (
    funktion: 'Spielwelt-Übersicht im Golden-Ablauf: HUD und Knöpfe stehen '
        'wie im Vergleichsbild',
    wortgruppen: [
      ['golden', 'vergleichsbild'],
      ['hud'],
    ],
  ),
];

/// Anfang eines Tests: `testWidgets(` oder `test(`.
final RegExp _testAufruf = RegExp(r'\b(?:testWidgets|test)\s*\(');

/// Eine Zeichenkette mit einfachen oder doppelten Anführungszeichen (Gruppe
/// 1 bzw. 2: ein führendes `r`, also eine rohe Zeichenkette).
final RegExp _zeichenkette = RegExp(
  r'''(r)?'(?:[^'\\\n]|\\.)*'|(r)?"(?:[^"\\\n]|\\.)*"''',
);

/// Kommentarzeile mit ihrem Präfix (`//`, `///`).
final RegExp _kommentarZeile = RegExp(r'^\s*//+ ?');

/// Zeile mit Spiegelstrich (ein Punkt einer Liste).
final RegExp _listenZeile = RegExp(r'^\s*-\s+');
/// Die Regressionssuite der Orte, wie die Strukturprüfung sie sieht – oder
/// ein Fehlschlag mit Grund, wenn sie nicht im Branch liegt.
_Suite _orteSuiteLesen() {
  final datei = File('${_projektVerzeichnis().path}/$_orteSuite');
  expect(
    datei.existsSync(),
    isTrue,
    reason:
        '$_orteSuite liegt im Branch – ohne die Suite gibt es keine '
        'Regressionstests der Orte, keinen Kopfkommentar und keine '
        'verbleibenden Tests für $_regressionDatei.',
  );
  final quelltext = datei.readAsStringSync();
  final code = _ohneKommentare(quelltext);
  return _Suite(
    pfad: _orteSuite,
    quelltext: quelltext,
    code: code,
    tests: _tests(code),
  );
}

/// Kommentarzeilen des Kopfes einer Datei (alles vor `main(`): Zeile und
/// Text ohne Kommentarpräfix.
List<({int zeile, String text})> _kopfKommentar(_Suite suite) {
  final main = RegExp(r'\bmain\s*\(').firstMatch(suite.code);
  final bis = main == null ? -1 : _zeile(suite.code, main.start);
  final zeilen = <({int zeile, String text})>[];
  var nummer = 0;
  for (final text in suite.quelltext.split('\n')) {
    nummer++;
    if (bis >= 0 && nummer >= bis) break;
    if (!_kommentarZeile.hasMatch(text)) continue;
    zeilen.add((zeile: nummer, text: text.replaceFirst(_kommentarZeile, '')));
  }
  return zeilen;
}

/// Eine Zeile des Kopfkommentars der Form `- <Funktion> → „<Testname>“` –
/// der Pfeil ist der erste, hinter dem ein Zitat bis zum Zeilenende folgt
/// (so darf auch die Funktion Pfeile enthalten).
({String funktion, String testname})? _kopfZeile(String zeile) {
  if (!RegExp(r'^\s*-\s+').hasMatch(zeile)) return null;
  final inhalt = zeile.replaceFirst(RegExp(r'^\s*-\s+'), '');
  for (final pfeil in RegExp(r'\s+→\s+').allMatches(inhalt)) {
    final testname = _zitatInhalt(inhalt.substring(pfeil.end));
    final funktion = inhalt.substring(0, pfeil.start).trim();
    if (testname == null || testname.isEmpty || funktion.isEmpty) continue;
    return (funktion: funktion, testname: testname);
  }
  return null;
}

/// Inhalt eines Zitats „…“ (auch "…", '…', ‚…‘, “…” und ‘…’); sonst `null`.
String? _zitatInhalt(String text) {
  const schluss = {
    '„': '“',
    '"': '"',
    "'": "'",
    '‚': '‘',
    '“': '”',
    '‘': '’',
  };
  if (text.length < 2) return null;
  final ende = schluss[text[0]];
  if (ende == null || !text.endsWith(ende)) return null;
  return text.substring(1, text.length - 1).trim();
}

/// Text mit zusammengefasstem Leerraum (gleiche Schreibweise eines
/// Testnamens in Suite, Kopfkommentar und REGRESSION.md vergleichen).
String _normalisiert(String text) => text.replaceAll(RegExp(r'\s+'), ' ').trim();

/// Zeilennummern für eine Meldung („27“, „27 und 31“, „27, 31 und 40“).
String _zeilenListe(List<int> zeilen) {
  final sortiert = [...zeilen]..sort();
  if (sortiert.length <= 1) return sortiert.join();
  return '${sortiert.take(sortiert.length - 1).join(', ')} und '
      '${sortiert.last}';
}

/// Die Tests eines Codes (ohne Kommentare): jeder Aufruf von
/// `testWidgets(…)`/`test(…)` mit Zeile, Stelle und wörtlichem Namen – er
/// setzt sich aus den Zeichenketten des ersten Arguments zusammen.
List<_Test> _tests(String code) {
  final leerraum = RegExp(r'\s*');
  final tests = <_Test>[];
  for (final aufruf in _testAufruf.allMatches(code)) {
    final teile = <String>[];
    var interpoliert = false;
    var stelle = aufruf.end;
    while (true) {
      stelle = leerraum.matchAsPrefix(code, stelle)?.end ?? stelle;
      final zeichenkette = _zeichenkette.matchAsPrefix(code, stelle);
      if (zeichenkette == null) break;
      final roh = zeichenkette[1] != null || zeichenkette[2] != null;
      var inhalt = zeichenkette[0]!.substring(
        (roh ? 1 : 0) + 1,
        zeichenkette[0]!.length - 1,
      );
      if (!roh) inhalt = _escapesAufheben(inhalt);
      // Ein übrig gebliebenes `$` ist eine Interpolation; `\$` zählt nicht.
      if (inhalt.contains(r'$')) interpoliert = true;
      teile.add(inhalt);
      stelle = zeichenkette.end;
    }
    tests.add(
      _Test(
        zeile: _zeile(code, aufruf.start),
        offset: aufruf.start,
        name: teile
            .join()
            .replaceAll('\u0000', r'\')
            .replaceAll('\u0001', r'$'),
        woerlich: teile.isNotEmpty,
        interpoliert: interpoliert,
      ),
    );
  }
  return tests;
}

/// Hebt die Escapes einer nicht-rohen Zeichenkette auf; `\\` und `\$` werden
/// vorerst durch Platzhalter ersetzt, damit sie nicht als Escape bzw.
/// Interpolation zählen.
String _escapesAufheben(String inhalt) => inhalt
    .replaceAll(r'\\', '\u0000')
    .replaceAll(r"\'", "'")
    .replaceAll(r'\"', '"')
    .replaceAll(r'\$', '\u0001')
    .replaceAll(r'\n', '\n')
    .replaceAll(r'\t', '\t');

/// Tabellenzeilen eines Abschnitts in `test/REGRESSION.md`: [muster] trifft
/// den Text der Überschrift; der Abschnitt reicht bis zur nächsten
/// Überschrift gleicher oder höherer Ebene. Datenzeilen sind Zeilen der Form
/// `| <Pfad>.dart | <Text> |` (Kopf- und Trennzeile ausgenommen), mit ihrer
/// 1-basierten Zeilennummer.
({String? abschnitt, List<({int zeile, String links, String rechts})> zeilen})
_regressionTabelle(String text, RegExp muster) {
  final ueberschrift = RegExp(r'^(#+)\s*(.*)$');
  final tabelle = RegExp(r'^\|\s*([^|]*?)\s*\|\s*([^|]*?)\s*\|\s*$');
  String? abschnitt;
  var ebene = 0;
  final zeilen = <({int zeile, String links, String rechts})>[];
  var nummer = 0;
  for (final zeile in text.split('\n')) {
    nummer++;
    final h = ueberschrift.firstMatch(zeile);
    if (h != null) {
      if (abschnitt != null && h[1]!.length <= ebene) break;
      if (abschnitt == null && h[1]!.length > 1 && muster.hasMatch(h[2]!)) {
        abschnitt = h[2]!.trim();
        ebene = h[1]!.length;
      }
      continue;
    }
    if (abschnitt == null) continue;
    final z = tabelle.firstMatch(zeile);
    if (z == null) continue;
    final links = z[1]!.trim();
    if (!links.endsWith('.dart')) continue;
    zeilen.add((zeile: nummer, links: links, rechts: z[2]!.trim()));
  }
  return (abschnitt: abschnitt, zeilen: zeilen);
}

/// Ein Test eines Codes: Aufruf von `testWidgets(…)`/`test(…)` mit Zeile und
/// Stelle, seinem wörtlichen Namen – oder die Information, dass er keinen
/// hat – und ob der Name interpoliert ist.
class _Test {
  const _Test({
    required this.zeile,
    required this.offset,
    required this.name,
    required this.woerlich,
    required this.interpoliert,
  });

  /// 1-basierte Zeile des Aufrufs.
  final int zeile;

  /// Stelle des Aufrufs im Code (ohne Kommentare).
  final int offset;

  /// Name aus den Zeichenketten des ersten Arguments (leer, wenn keins ist).
  final String name;

  /// Der Name steht wörtlich im Aufruf.
  final bool woerlich;

  /// Der Name enthält eine Interpolation (`$x`, `${x}`).
  final bool interpoliert;
}

/// Eine Regressionssuite, wie die Strukturprüfung sie liest.
class _Suite {
  const _Suite({
    required this.pfad,
    required this.quelltext,
    required this.code,
    required this.tests,
  });

  /// Pfad relativ zum Projektverzeichnis.
  final String pfad;

  /// Dateiinhalt (mit Kommentaren, gleiche Zeilennummern wie [code]).
  final String quelltext;

  /// Ausführbarer Code (ohne Kommentare).
  final String code;

  /// Tests der Datei.
  final List<_Test> tests;
}

// ---- AP3: Regressionssuite Minispiele (Akzeptanzkriterien 9, 10 und 11) ----

/// Regressionssuite der Minispiele (Spezifikation „Testsuite verschlanken“,
/// Anforderung 6).
const String _minispieleSuite = '$_abnahmeOrdner/minispiele_test.dart';

/// Die Abnahme-Dateien der Minispiele vor AP3 (103 Tests) – sie sind die
/// „bisherigen Testdateien der Minispiele“, die Anforderung 6 als entfernt
/// verlangt. Die Liste ist der Stand vor dem Paket; ein späterer
/// Testsuite-Stand kann sie nicht mehr aus dem Branch ablesen.
const List<String> _minispieleDateienVorAp3 = [
  '$_abnahmeOrdner/ap5_minispiel_geldstadt_test.dart',
  '$_abnahmeOrdner/ap6_minispiel_einkaufsladen_test.dart',
  '$_abnahmeOrdner/ap7_minispiel_sparabenteuer_test.dart',
  '$_abnahmeOrdner/ui_ap2_minispiele_test.dart',
  '$_abnahmeOrdner/ui_ap2_minispiele_golden_test.dart',
  '$_abnahmeOrdner/kosmo_ap2_minispiele_test.dart',
  '$_abnahmeOrdner/ziehen_ap5_ein_finger_test.dart',
  '$_abnahmeOrdner/kosmo_ap10_wiederholter_tipp_test.dart',
];

/// Wörtliche Anfänge der Testnamen in den acht Dateien vor AP3 (bei
/// interpolierten Namen der wörtliche Teil). Steht einer davon im Testnamen
/// einer anderen Abnahme-Datei, lebt der frühere Test dort unter anderem
/// Dateinamen weiter.
const List<String> _minispieleTestNamensStemmeVorAp3 = [
  // ap5_minispiel_geldstadt_test.dart
  'Kind spielt beide Phasen komplett durch',
  'wird in beiden Phasen vorgelesen',
  'Falsch gezogen: Kosmo erklärt freundlich',
  'Jingle und Stimme spielen',
  // ap6_minispiel_einkaufsladen_test.dart
  'Kind kauft das Malbuch',
  'Zu viel gezahlt: die Schublade öffnet sich',
  'wird in allen drei Phasen vorgelesen',
  'Zu große Münze genommen: Kosmo erklärt freundlich',
  'danach jederzeit wiederholbar',
  // ap7_minispiel_sparabenteuer_test.dart
  'Kind wirft Münzen per Drag-and-drop ins Sparschwein',
  'Das echte Sparziel (5,00 €) wird in der Bank gefeiert',
  'Auch im Minispiel wird das erreichte Runden-Sparziel sofort gefeiert',
  'Wird das echte Sparziel in einer Sparabenteuer-Runde erreicht, feiert die '
      'Bank beim nächsten Betreten',
  'Kind zieht Taschengeld aus dem Geldsack ins Sparschwein',
  'eine zu große Münze wird freundlich abgelehnt – ohne jeden Abzug',
  'Sparziel erreicht!: Sterne fliegen ein',
  // ziehen_ap5_ein_finger_test.dart
  'Kind zieht dieselbe 2-€-Münze mit zwei Fingern zugleich auf die Kasse',
  'Setzt das Kind den zweiten Finger erst, während der erste',
  'Kind zieht in der Bank dieselbe 2-€-Münze mit zwei Fingern',
  // kosmo_ap10_wiederholter_tipp_test.dart
  'Legt das Kind dasselbe Geldstück zweimal in dieselbe falsche Kiste',
  'Legt das Kind dasselbe Geldstück im Regal zweimal ins selbe falsche Fach',
  'Nimmt das Kind zweimal zu viel Wechselgeld',
  'Wirft das Kind dieselbe zu große Münze zweimal',
  'Tippt das Kind dasselbe gesperrte Teil zweimal an',
  // ui_ap2_minispiele_test.dart
  'AK6 UI-Prüfung Phase Zuordnen + Sortieren',
  'AK6 UI-Prüfung Phase Ware wählen',
  'AK6 UI-Prüfung Phase Bezahlen',
  'AK6 UI-Prüfung Phase Wechselgeld',
  'AK6 UI-Prüfung Phase Werfen',
  'AK7 Overflow & SafeArea: alle Phasen ohne Overflow',
  'AK7 Overflow & SafeArea: alle drei Phasen ohne Overflow',
  'AK7 Overflow & SafeArea: Werfen und Ziel erreicht',
  'AK6 Auswahl-Karte im Ort: sichtbar, unverdeckt',
  'AK6 Geldstadt komplett',
  'AK6 Einkaufsladen komplett',
  // ui_ap2_minispiele_golden_test.dart
  'AK8 Ort Geldstadt im Golden-Ablauf',
  'AK8 Münzen sortieren im Golden-Ablauf',
  'AK8 Einkaufsladen im Golden-Ablauf',
  'AK8 Sparabenteuer im Golden-Ablauf',
  // kosmo_ap2_minispiele_test.dart
  'AK5 Die Prüfliste deckt jedes Minispiel der Registry ab',
  ': Kosmo mit mehrzeiligem Hinweis verdeckt im Minispiel kein interaktives '
      'Element',
  ': Spielfeld und Spiel-Buttons lassen sich bei mehrzeiligem Hinweis '
      'bedienen',
];

/// Eine aktuelle Funktion eines Bereichs: ihre Beschreibung und die
/// Wortgruppen, an denen sie im Kopfkommentar einer Suite zu erkennen ist.
///
/// Eine Funktion ist von einer Kopfkommentar-Zeile (Funktion und Testname
/// zusammen, Groß-/Kleinschreibung egal) abgedeckt, wenn die Zeile jede ihrer
/// Wortgruppen enthält – innerhalb einer Gruppe genügt ein Wort.
typedef _Funktion = ({String funktion, List<List<String>> wortgruppen});

/// Die aktuellen Funktionen der Minispiele – nach den Akzeptanzkriterien der
/// früheren Issues, wie die bisherigen Minispiele-Tests sie in ihren
/// Kopfkommentaren zitieren: erste Lieferung AP5–AP7 (AK13–AK26, inklusive
/// der Sparziel-Feier und der Einzahlung der Bank), Kosmo in den Minispielen
/// (AP2, AK5–AK7), UI-Überholung (Kriterien 6–8), eine Münze nur mit einem
/// Finger ziehen (AP5, AK10) und der wiederholte Tipp (AP10, AK21).
/// Nicht mehr aktuell ist nur die Prüfung im Hochformat (die App läuft seit
/// dem Issue „Spielstand sicher speichern …“ fest im Querformat).
///
/// Je Prüfgröße des Querformats (1280×800 und 1920×1200 dp) steht eine
/// eigene Funktion, weil die Messungen je Prüfgröße eigene Tests der
/// bisherigen Dateien waren. Mehrere Funktionen dürfen in einem Test der
/// Suite zusammen geprüft werden (ein Ablauf) – jede von ihnen aber nur in
/// genau einem.
const List<_Funktion> _minispieleFunktionen = [
  // ---- Kosmo in den Minispielen (AP2 des Kosmo-Issues, AK5–AK7) -----------
  (
    funktion: 'Die Prüfliste deckt jedes Minispiel der Registry ab',
    wortgruppen: [
      ['prüfliste'],
      ['registry'],
    ],
  ),
  (
    funktion: 'Kosmo mit mehrzeiligem Hinweis im Minispiel Münzen sortieren '
        'auf 1280×800: verdeckt kein interaktives Element, alles mindestens '
        '48×48 dp, kein Overflow; die Blase liest den vollständigen Hinweis '
        'vor, Ziehen in beiden Phasen, die Knöpfe der Belohnung und der '
        'Zurück-Kreis sind antippbar – der Tipp trifft das Spiel, nicht Kosmo',
    wortgruppen: [
      ['kosmo'],
      ['mehrzeilig'],
      ['münzen sortieren'],
      ['1280×800'],
      ['verdeckt'],
      ['48'],
      ['overflow'],
      ['trifft das spiel'],
    ],
  ),
  (
    funktion: 'Kosmo mit mehrzeiligem Hinweis im Minispiel Münzen sortieren '
        'auf 1920×1200: verdeckt kein interaktives Element, alles mindestens '
        '48×48 dp, kein Overflow; die Blase liest den vollständigen Hinweis '
        'vor, Ziehen in beiden Phasen, die Knöpfe der Belohnung und der '
        'Zurück-Kreis sind antippbar – der Tipp trifft das Spiel, nicht Kosmo',
    wortgruppen: [
      ['kosmo'],
      ['mehrzeilig'],
      ['münzen sortieren'],
      ['1920×1200'],
      ['verdeckt'],
      ['48'],
      ['overflow'],
      ['trifft das spiel'],
    ],
  ),
  (
    funktion: 'Kosmo mit mehrzeiligem Hinweis im Minispiel Einkaufen auf '
        '1280×800: verdeckt kein interaktives Element, alles mindestens '
        '48×48 dp, kein Overflow; die Blase liest den vollständigen Hinweis '
        'vor, Tippen der Ware, Ziehen auf die Kasse, die Knöpfe der Belohnung '
        'und der Zurück-Kreis sind antippbar – der Tipp trifft das Spiel',
    wortgruppen: [
      ['kosmo'],
      ['mehrzeilig'],
      ['einkaufen'],
      ['1280×800'],
      ['verdeckt'],
      ['48'],
      ['overflow'],
      ['trifft das spiel'],
    ],
  ),
  (
    funktion: 'Kosmo mit mehrzeiligem Hinweis im Minispiel Einkaufen auf '
        '1920×1200: verdeckt kein interaktives Element, alles mindestens '
        '48×48 dp, kein Overflow; die Blase liest den vollständigen Hinweis '
        'vor, Tippen der Ware, Ziehen auf die Kasse, die Knöpfe der Belohnung '
        'und der Zurück-Kreis sind antippbar – der Tipp trifft das Spiel',
    wortgruppen: [
      ['kosmo'],
      ['mehrzeilig'],
      ['einkaufen'],
      ['1920×1200'],
      ['verdeckt'],
      ['48'],
      ['overflow'],
      ['trifft das spiel'],
    ],
  ),
  (
    funktion: 'Kosmo mit mehrzeiligem Hinweis im Minispiel Sparabenteuer auf '
        '1280×800: verdeckt kein interaktives Element, alles mindestens '
        '48×48 dp, kein Overflow; die Blase liest den vollständigen Hinweis '
        'vor, Werfen ins Sparschwein, die Knöpfe der Belohnung und der '
        'Zurück-Kreis sind antippbar – der Tipp trifft das Spiel',
    wortgruppen: [
      ['kosmo'],
      ['mehrzeilig'],
      ['sparabenteuer'],
      ['1280×800'],
      ['verdeckt'],
      ['48'],
      ['overflow'],
      ['trifft das spiel'],
    ],
  ),
  (
    funktion: 'Kosmo mit mehrzeiligem Hinweis im Minispiel Sparabenteuer auf '
        '1920×1200: verdeckt kein interaktives Element, alles mindestens '
        '48×48 dp, kein Overflow; die Blase liest den vollständigen Hinweis '
        'vor, Werfen ins Sparschwein, die Knöpfe der Belohnung und der '
        'Zurück-Kreis sind antippbar – der Tipp trifft das Spiel',
    wortgruppen: [
      ['kosmo'],
      ['mehrzeilig'],
      ['sparabenteuer'],
      ['1920×1200'],
      ['verdeckt'],
      ['48'],
      ['overflow'],
      ['trifft das spiel'],
    ],
  ),

  // ---- UI-Prüfung und Overflow & SafeArea (UI-Überholung, Kriterien 6, 7) --
  (
    funktion: 'Münzen sortieren auf 1280×800 besteht die UI-Prüfung und '
        'Overflow & SafeArea: in beiden Phasen ist jedes interaktive Element '
        'sichtbar, unverdeckt und mindestens 48×48 dp, keine Überschneidung, '
        'kein Overflow bis zur Belohnung, Systemleisten frei',
    wortgruppen: [
      ['ui-prüfung'],
      ['münzen sortieren'],
      ['1280×800'],
      ['unverdeckt'],
      ['48'],
      ['überschneidung'],
      ['overflow'],
      ['systemleisten'],
    ],
  ),
  (
    funktion: 'Münzen sortieren auf 1920×1200 besteht die UI-Prüfung und '
        'Overflow & SafeArea: in beiden Phasen ist jedes interaktive Element '
        'sichtbar, unverdeckt und mindestens 48×48 dp, keine Überschneidung, '
        'kein Overflow bis zur Belohnung, Systemleisten frei',
    wortgruppen: [
      ['ui-prüfung'],
      ['münzen sortieren'],
      ['1920×1200'],
      ['unverdeckt'],
      ['48'],
      ['überschneidung'],
      ['overflow'],
      ['systemleisten'],
    ],
  ),
  (
    funktion: 'Einkaufen auf 1280×800 besteht die UI-Prüfung und Overflow & '
        'SafeArea: in allen drei Phasen (Ware wählen, Bezahlen, Wechselgeld) '
        'ist jedes interaktive Element sichtbar, unverdeckt und mindestens '
        '48×48 dp, keine Überschneidung, kein Overflow bis zur Belohnung, '
        'Systemleisten frei',
    wortgruppen: [
      ['ui-prüfung'],
      ['einkaufen'],
      ['1280×800'],
      ['unverdeckt'],
      ['48'],
      ['überschneidung'],
      ['overflow'],
      ['systemleisten'],
    ],
  ),
  (
    funktion: 'Einkaufen auf 1920×1200 besteht die UI-Prüfung und Overflow & '
        'SafeArea: in allen drei Phasen (Ware wählen, Bezahlen, Wechselgeld) '
        'ist jedes interaktive Element sichtbar, unverdeckt und mindestens '
        '48×48 dp, keine Überschneidung, kein Overflow bis zur Belohnung, '
        'Systemleisten frei',
    wortgruppen: [
      ['ui-prüfung'],
      ['einkaufen'],
      ['1920×1200'],
      ['unverdeckt'],
      ['48'],
      ['überschneidung'],
      ['overflow'],
      ['systemleisten'],
    ],
  ),
  (
    funktion: 'Sparabenteuer auf 1280×800 besteht die UI-Prüfung und Overflow '
        '& SafeArea: in der Phase Werfen ist jedes interaktive Element '
        'sichtbar, unverdeckt und mindestens 48×48 dp, keine Überschneidung, '
        'kein Overflow bis zur Belohnung, Systemleisten frei',
    wortgruppen: [
      ['ui-prüfung'],
      ['sparabenteuer'],
      ['1280×800'],
      ['unverdeckt'],
      ['48'],
      ['überschneidung'],
      ['overflow'],
      ['systemleisten'],
    ],
  ),
  (
    funktion: 'Sparabenteuer auf 1920×1200 besteht die UI-Prüfung und Overflow '
        '& SafeArea: in der Phase Werfen ist jedes interaktive Element '
        'sichtbar, unverdeckt und mindestens 48×48 dp, keine Überschneidung, '
        'kein Overflow bis zur Belohnung, Systemleisten frei',
    wortgruppen: [
      ['ui-prüfung'],
      ['sparabenteuer'],
      ['1920×1200'],
      ['unverdeckt'],
      ['48'],
      ['überschneidung'],
      ['overflow'],
      ['systemleisten'],
    ],
  ),

  // ---- Auswahl-Karte im Ort (UI-Überholung, Kriterium 6) ------------------
  (
    funktion: 'Auswahl-Karte im Ort Geldstadt auf 1280×800: sichtbar, '
        'unverdeckt, mindestens 48 dp breit und 96 dp hoch, führt ins '
        'Minispiel',
    wortgruppen: [
      ['auswahl-karte'],
      ['1280×800'],
      ['96 dp'],
      ['führt ins minispiel'],
    ],
  ),
  (
    funktion: 'Auswahl-Karte im Ort Geldstadt auf 1920×1200: sichtbar, '
        'unverdeckt, mindestens 48 dp breit und 96 dp hoch, führt ins '
        'Minispiel',
    wortgruppen: [
      ['auswahl-karte'],
      ['1920×1200'],
      ['96 dp'],
      ['führt ins minispiel'],
    ],
  ),

  // ---- Stand der Vergleichsbilder (UI-Überholung, Kriterium 8) ------------
  (
    funktion: 'Ort Geldstadt im Golden-Ablauf auf 1280×800: Kosmo überdeckt '
        'weder Szene noch Startkarte',
    wortgruppen: [
      ['golden-ablauf'],
      ['kosmo überdeckt weder'],
      ['1280×800'],
    ],
  ),
  (
    funktion: 'Ort Geldstadt im Golden-Ablauf auf 1920×1200: Kosmo überdeckt '
        'weder Szene noch Startkarte',
    wortgruppen: [
      ['golden-ablauf'],
      ['kosmo überdeckt weder'],
      ['1920×1200'],
    ],
  ),
  (
    funktion: 'Münzen sortieren im Golden-Ablauf auf 1280×800: gleich große '
        'Kisten in einer Reihe mit gleichen Abständen, Kosmo-Fläche frei vom '
        'Spielfeld',
    wortgruppen: [
      ['golden-ablauf'],
      ['kisten'],
      ['1280×800'],
    ],
  ),
  (
    funktion: 'Münzen sortieren im Golden-Ablauf auf 1920×1200: gleich große '
        'Kisten in einer Reihe mit gleichen Abständen, Kosmo-Fläche frei vom '
        'Spielfeld',
    wortgruppen: [
      ['golden-ablauf'],
      ['kisten'],
      ['1920×1200'],
    ],
  ),
  (
    funktion: 'Einkaufen im Golden-Ablauf auf 1280×800: Kosmo-Fläche liegt '
        'links neben dem Spielfeld, Blase bleibt in der Fläche',
    wortgruppen: [
      ['golden-ablauf'],
      ['einkaufen'],
      ['1280×800'],
    ],
  ),
  (
    funktion: 'Einkaufen im Golden-Ablauf auf 1920×1200: Kosmo-Fläche liegt '
        'links neben dem Spielfeld, Blase bleibt in der Fläche',
    wortgruppen: [
      ['golden-ablauf'],
      ['einkaufen'],
      ['1920×1200'],
    ],
  ),
  (
    funktion: 'Sparabenteuer im Golden-Ablauf auf 1280×800: der Rest-Betrag '
        'des Sparziels steht lesbar da – eine Zeile, nicht abgekürzt, nicht '
        'vom Fortschrittsbalken überdeckt',
    wortgruppen: [
      ['golden-ablauf'],
      ['sparabenteuer'],
      ['rest-betrag'],
      ['1280×800'],
    ],
  ),
  (
    funktion: 'Sparabenteuer im Golden-Ablauf auf 1920×1200: der Rest-Betrag '
        'des Sparziels steht lesbar da – eine Zeile, nicht abgekürzt, nicht '
        'vom Fortschrittsbalken überdeckt',
    wortgruppen: [
      ['golden-ablauf'],
      ['sparabenteuer'],
      ['rest-betrag'],
      ['1920×1200'],
    ],
  ),

  // ---- Münzen sortieren (erste Lieferung, AP5: AK13–AK16) -----------------
  (
    funktion: 'Münzen sortieren: Münzen und Scheine werden per Drag-and-drop '
        'zugeordnet und nach Wert sortiert – in die Kiste mit der gleichen '
        'Zahl, danach ins Regal',
    wortgruppen: [
      ['ak13'],
      ['zuordnen'],
      ['regal'],
    ],
  ),
  (
    funktion: 'Münzen sortieren: Die Anleitung ist ohne Lesekenntnisse '
        'verstehbar – Piktogramm-Demo und Sprachausgabe in beiden Phasen',
    wortgruppen: [
      ['ak14'],
      ['beiden phasen'],
    ],
  ),
  (
    funktion: 'Münzen sortieren: Falsche Zuordnungen werden freundlich '
        'erklärt – Kosmos Tipp als Text und Sprachausgabe, Hinweis-Sound, das '
        'Stück kommt zurück, Wiederholung ist jederzeit möglich, keine '
        'Bestrafung',
    wortgruppen: [
      ['ak15'],
      ['freundlich'],
      ['stück kommt zurück'],
    ],
  ),
  (
    funktion: 'Münzen sortieren: Nach Abschluss gibt es sofort Sterne, XP und '
        'Taschengeld, begleitet von Animation (hochzählende Zähler), Jingle '
        'und Stimme – der Fortschritt ist sofort gesichert',
    wortgruppen: [
      ['ak16'],
      ['jingle'],
    ],
  ),
  (
    funktion: 'Münzen sortieren: Nochmal startet nach der Belohnung eine '
        'neue Runde mit anderen Stücken, Weiter führt zurück in den Ort',
    wortgruppen: [
      ['ak16'],
      ['nochmal'],
      ['anderen stücken'],
    ],
  ),
  (
    funktion: 'Münzen sortieren: Durchspielen der Belohnung – Nochmal und '
        'Weiter sind sichtbar, treffbar und mindestens 48×48 dp und '
        'überlappen sich nicht',
    wortgruppen: [
      ['münzen sortieren'],
      ['nochmal'],
      ['48×48'],
      ['überlappen'],
    ],
  ),

  // ---- Einkaufen (erste Lieferung, AP6: AK17–AK21) ------------------------
  (
    funktion: 'Einkaufen: Eine Ware kann gewählt und mit Münzen per '
        'Drag-and-drop bezahlt werden',
    wortgruppen: [
      ['ak17'],
    ],
  ),
  (
    funktion: 'Einkaufen: Wird zu viel gezahlt, muss das korrekte Wechselgeld '
        'zurückgegeben werden',
    wortgruppen: [
      ['ak18'],
    ],
  ),
  (
    funktion: 'Einkaufen: Die Anleitung ist ohne Lesekenntnisse verstehbar – '
        'Piktogramm und Sprachausgabe in allen drei Phasen',
    wortgruppen: [
      ['ak19'],
      ['drei phasen'],
    ],
  ),
  (
    funktion: 'Einkaufen: Nach Abschluss gibt es sofort Sterne, XP und '
        'Taschengeld – gesichert, danach jederzeit wiederholbar',
    wortgruppen: [
      ['ak21'],
      ['einkaufen durchspielen'],
      ['wechselgeld'],
    ],
  ),
  (
    funktion: 'Einkaufsladen komplett wie ein Kind: Ware wählen → bezahlen → '
        'Wechselgeld → feiern',
    wortgruppen: [
      ['einkaufen durchspielen'],
      ['wechselgeld'],
      ['belohnung'],
    ],
  ),
  (
    funktion: 'Einkaufen: Fehler werden freundlich erklärt – Kosmos Tipp als '
        'Text und Sprachausgabe, Hinweis-Sound, die Münze bleibt in der '
        'Schublade, Wiederholung ist jederzeit möglich, keine Bestrafung',
    wortgruppen: [
      ['ak20'],
    ],
  ),

  // ---- Sparabenteuer (erste Lieferung, AP7: AK22–AK26) --------------------
  (
    funktion: 'Sparabenteuer: Münzen werden per Drag-and-drop ins Sparschwein '
        'geworfen – Füllstand und Sparguthaben wachsen mit jedem Wurf '
        'sichtbar',
    wortgruppen: [
      ['ak22'],
    ],
  ),
  (
    funktion: 'Sparabenteuer: Das erreichte Runden-Sparziel wird im Minispiel '
        'sofort gefeiert – „Sparziel erreicht!“ mit Geschenk',
    wortgruppen: [
      ['ak23'],
      ['geschenk'],
    ],
  ),
  (
    funktion: 'Sparabenteuer: Anleitung und Fehlermeldungen sind ohne '
        'Lesekenntnisse verstehbar und freundlich – eine zu große Münze wird '
        'freundlich abgelehnt, ohne jeden Abzug',
    wortgruppen: [
      ['ak25'],
    ],
  ),
  (
    funktion: 'Sparabenteuer: Nach Abschluss gibt es sofort Sterne, XP und '
        'Taschengeld – Fortschritt sofort gesichert, danach jederzeit '
        'wiederholbar (jede Runde belohnt erneut)',
    wortgruppen: [
      ['ak26'],
    ],
  ),

  // ---- Bank (aus der Datei des Sparabenteuers, AP7: AK23 und AK24) --------
  (
    funktion: 'Bank: Das echte Sparziel (5,00 €) wird in der Bank gefeiert – '
        'das Kind erspielt Runden, zahlt alles Taschengeld ein, bis das '
        'Schwein voll ist',
    wortgruppen: [
      ['ak23'],
      ['erspielt'],
      ['voll'],
    ],
  ),
  (
    funktion: 'Bank: Wird das echte Sparziel in einer Sparabenteuer-Runde '
        'erreicht, feiert die Bank beim nächsten Betreten – nichts geht '
        'verloren',
    wortgruppen: [
      ['ak23'],
      ['nächsten betreten'],
    ],
  ),
  (
    funktion: 'Bank: In der Bank kann verdientes Taschengeld ins Sparschwein '
        'eingezahlt werden – der Kontostand und die Anzeige ändern sich mit '
        'dem Drop sofort',
    wortgruppen: [
      ['ak24'],
    ],
  ),

  // ---- Eine Münze nur mit einem Finger ziehen (AP5, AK10) -----------------
  (
    funktion: 'Einkaufen: Dieselbe Münze mit zwei Fingern zugleich auf die '
        'Kasse gezogen – die Kasse zählt genau eine Zahlung, 2 € bleiben 2 € '
        'und nicht 4 € (zweiter Finger setzt vorher und während des Zugs auf)',
    wortgruppen: [
      ['ak10'],
      ['kasse'],
    ],
  ),
  (
    funktion: 'Bank: Dieselbe Münze mit zwei Fingern zugleich ins Sparschwein '
        'gezogen – das echte Taschengeld wandert genau einmal und steht so '
        'auch nach einem Neustart der App',
    wortgruppen: [
      ['ak10'],
      ['bank'],
      ['neustart'],
    ],
  ),

  // ---- Kosmo wiederholt denselben Tipp (AP10, AK21) -----------------------
  (
    funktion: 'Münzen sortieren: Legt das Kind dasselbe Geldstück zweimal in '
        'dieselbe falsche Kiste, spricht Kosmo den Tipp beide Mal',
    wortgruppen: [
      ['ak21'],
      ['zuordnen'],
    ],
  ),
  (
    funktion: 'Münzen sortieren: Legt das Kind dasselbe Geldstück im Regal '
        'zweimal ins selbe falsche Fach, spricht Kosmo den Tipp beide Mal',
    wortgruppen: [
      ['ak21'],
      ['regal'],
    ],
  ),
  (
    funktion: 'Einkaufen: Nimmt das Kind zweimal zu viel Wechselgeld, spricht '
        'Kosmo den Tipp beide Mal',
    wortgruppen: [
      ['ak21'],
      ['einkaufen'],
      ['tipp'],
    ],
  ),
  (
    funktion: 'Sparabenteuer: Wirft das Kind dieselbe zu große Münze zweimal, '
        'spricht Kosmo den Tipp beide Mal',
    wortgruppen: [
      ['ak21'],
      ['sparabenteuer'],
    ],
  ),
  (
    funktion: 'Garderobe: Tippt das Kind dasselbe gesperrte Teil zweimal an, '
        'spricht Kosmo den Hinweis beide Mal',
    wortgruppen: [
      ['ak21'],
      ['garderobe'],
    ],
  ),
];

/// Eine Regressionssuite [pfad] des Bereichs [bereich] (im Genitiv, etwa
/// „der Minispiele“), wie die Strukturprüfung sie sieht – oder ein Fehlschlag
/// mit Grund, wenn sie nicht im Branch liegt.
_Suite _suiteLesen(String pfad, String bereich) {
  final datei = File('${_projektVerzeichnis().path}/$pfad');
  expect(
    datei.existsSync(),
    isTrue,
    reason:
        '$pfad liegt im Branch – ohne die Suite gibt es keine '
        'Regressionstests $bereich, keinen Kopfkommentar und keine '
        'verbleibenden Tests für $_regressionDatei.',
  );
  final quelltext = datei.readAsStringSync();
  final code = _ohneKommentare(quelltext);
  return _Suite(
    pfad: pfad,
    quelltext: quelltext,
    code: code,
    tests: _tests(code),
  );
}

/// Eine Zeile des Kopfkommentars der Form `- <Funktion> → „<Testname>“`.
typedef _KopfZeile = ({int zeile, String funktion, String testname});

/// Die Zeilen Funktion → Testname des Kopfkommentars von [suite] – dazu die
/// Befunde zu Zeilen mit Spiegelstrich und Pfeil, die nicht die vereinbarte
/// Form haben.
({List<_KopfZeile> zeilen, List<String> befunde}) _funktionTestZeilen(
  _Suite suite,
) {
  final zeilen = <_KopfZeile>[];
  final befunde = <String>[];
  for (final kommentar in _kopfKommentar(suite)) {
    // Nur Zeilen mit Spiegelstrich sind Zuordnungen (eine Überschrift wie
    // „Funktion → Testname:“ zählt nicht).
    if (!_listenZeile.hasMatch(kommentar.text) ||
        !kommentar.text.contains('→')) {
      continue;
    }
    final zeile = _kopfZeile(kommentar.text);
    if (zeile == null) {
      befunde.add(
        '${suite.pfad}:${kommentar.zeile}: Die Zeile des Kopfkommentars hat '
        'einen Pfeil, aber nicht die Form `- <Funktion> → „<Testname>“`: '
        '${kommentar.text.trim()}',
      );
    } else {
      zeilen.add((
        zeile: kommentar.zeile,
        funktion: zeile.funktion,
        testname: zeile.testname,
      ));
    }
  }
  return (zeilen: zeilen, befunde: befunde);
}

/// Befunde zum Kopfkommentar der Regressionssuite [suite] des Bereichs
/// [bereich] (im Genitiv): Jeder Test hat einen wörtlichen, nicht
/// interpolierten Namen, kein Test ist übersprungen, jede Zeile der Form
/// „- <Funktion> → „<Testname>““ nennt genau einen Test der Suite, jeder Test
/// steht in genau einer Zeile, und kein Testname und keine Funktion steht
/// doppelt. Eine leere Liste heißt: Der Kopfkommentar listet Funktion →
/// Testname, 1:1 mit den Tests der Suite.
List<String> _kopfKommentarBefunde(_Suite suite, String bereich) {
  final befunde = <String>[];

  // Jeder Test hat einen wörtlichen, nicht interpolierten Namen – nur so
  // kann der Kopfkommentar (und REGRESSION.md) ihn nennen.
  for (final test in suite.tests) {
    if (!test.woerlich) {
      befunde.add(
        '${suite.pfad}:${test.zeile}: Der Test hat keinen wörtlichen Namen – '
        'der Kopfkommentar kann ihn nicht als „Funktion → Testname“ nennen.',
      );
    } else if (test.interpoliert) {
      befunde.add(
        '${suite.pfad}:${test.zeile}: Der Testname „${_lesbar(test.name)}“ '
        'ist interpoliert – der Kopfkommentar kann ihn nicht wörtlich nennen.',
      );
    }
  }

  // Kein Test der Suite ist übersprungen: Ein übersprungener Test prüft
  // nichts und ist kein Regressionstest.
  for (final skip in RegExp(r'\bskip\s*:').allMatches(suite.code)) {
    final davor = suite.tests.where((t) => t.offset <= skip.start);
    final name = davor.isEmpty ? '' : ' beim Test „${_lesbar(davor.last.name)}“';
    befunde.add(
      '${suite.pfad}:${_zeile(suite.code, skip.start)}: „skip:“$name – ein '
      'übersprungener Test ist kein Regressionstest, die Funktion hat keinen '
      'laufenden Test.',
    );
  }

  final kopf = _funktionTestZeilen(suite);
  befunde.addAll(kopf.befunde);
  final zeilen = kopf.zeilen;
  final tests = suite.tests
      .where((t) => t.woerlich && !t.interpoliert)
      .toList();

  // Nichts zu ordnen: bei einer Suite ohne Tests oder einem Kopfkommentar
  // ohne Zeile Funktion → Testname wäre jede weitere Meldung nur Rauschen.
  if (tests.isEmpty || zeilen.isEmpty) {
    if (tests.isEmpty) {
      befunde.add(
        '${suite.pfad} enthält keine Tests mit wörtlichem Namen – die '
        'Regressionssuite $bereich prüft nichts.',
      );
    }
    if (zeilen.isEmpty) {
      befunde.add(
        'Der Kopfkommentar von ${suite.pfad} (vor „void main“) listet in '
        'keiner Zeile der Form `- <Funktion> → „<Testname>“` eine Funktion '
        'mit ihrem Test.',
      );
    }
    return befunde;
  }

  // Jede Zeile nennt genau einen Test der Suite …
  for (final zeile in zeilen) {
    if (!tests.any(
      (t) => _normalisiert(t.name) == _normalisiert(zeile.testname),
    )) {
      befunde.add(
        '${suite.pfad}:${zeile.zeile}: Der Kopfkommentar nennt den Test '
        '„${zeile.testname}“ – die Suite hat keinen Test mit diesem Namen.',
      );
    }
  }
  // … und jeder Test steht in genau einer Zeile.
  for (final test in tests) {
    final nennungen = zeilen.where(
      (z) => _normalisiert(z.testname) == _normalisiert(test.name),
    );
    if (nennungen.isEmpty) {
      befunde.add(
        '${suite.pfad}:${test.zeile}: Der Test „${_lesbar(test.name)}“ steht '
        'in keiner Zeile des Kopfkommentars – seine Funktion ist nicht '
        'zugeordnet.',
      );
    } else if (nennungen.length > 1) {
      befunde.add(
        '${suite.pfad}:${test.zeile}: Der Test „${_lesbar(test.name)}“ steht '
        'in ${nennungen.length} Zeilen des Kopfkommentars (Zeilen '
        '${nennungen.map((z) => z.zeile).join(', ')}).',
      );
    }
  }
  // Der Testname selbst ist eindeutig, und keine Funktion hat zwei Zeilen –
  // sonst hätte sie zwei Regressionstests.
  final namen = <String, List<int>>{};
  final funktionen = <String, List<int>>{};
  for (final t in tests) {
    namen.putIfAbsent(_normalisiert(t.name), () => []).add(t.zeile);
  }
  for (final z in zeilen) {
    funktionen.putIfAbsent(_normalisiert(z.funktion), () => []).add(z.zeile);
  }
  for (final eintrag in namen.entries) {
    if (eintrag.value.length > 1) {
      befunde.add(
        '${suite.pfad}: Der Testname „${_lesbar(eintrag.key)}“ steht '
        '${eintrag.value.length}-mal in der Suite (Zeilen '
        '${eintrag.value.join(', ')}) – ein Doppeltes.',
      );
    }
  }
  for (final eintrag in funktionen.entries) {
    if (eintrag.value.length > 1) {
      befunde.add(
        '${suite.pfad}: Die Funktion „${eintrag.key}“ steht in '
        '${eintrag.value.length} Zeilen des Kopfkommentars (Zeilen '
        '${eintrag.value.join(', ')}) – sie hat damit mehr als einen '
        'Regressionstest.',
      );
    }
  }
  return befunde;
}

/// Befunde zu den Funktionen [funktionen] einer Regressionssuite [suite]:
/// Jede Funktion ist von genau einer Zeile des Kopfkommentars (Funktion und
/// Testname zusammen) abgedeckt – keine Zeile heißt ohne Regressionstest,
/// mehrere Zeilen heißen mehrere Regressionstests für dieselbe Funktion.
/// Eine leere Liste heißt: Jede Funktion hat in der Suite genau einen
/// Regressionstest.
List<String> _funktionsBefunde(_Suite suite, List<_Funktion> funktionen) {
  final kopf = _funktionTestZeilen(suite);
  if (kopf.zeilen.isEmpty) {
    return [
      'Der Kopfkommentar von ${suite.pfad} listet keine Zeile der Form '
      '„- <Funktion> → „<Testname>““ – für keine der ${funktionen.length} '
      'Funktionen ist ein Regressionstest zugeordnet.',
    ];
  }
  // Zeile für Zeile der kleingeschriebene Text aus Funktion und Testname.
  final texte = [
    for (final z in kopf.zeilen)
      '${z.funktion} ${z.testname}'.toLowerCase(),
  ];
  final befunde = <String>[];
  for (final funktion in funktionen) {
    final treffer = <int>[
      for (var i = 0; i < texte.length; i++)
        if (funktion.wortgruppen.every(
          (gruppe) => gruppe.any((wort) => texte[i].contains(wort)),
        ))
          i,
    ];
    final gesucht = funktion.wortgruppen
        .map((gruppe) => gruppe.join(' / '))
        .join(' und ');
    if (treffer.isEmpty) {
      final vorhanden = texte.map((t) => '  - $t').join('\n');
      befunde.add(
        'Kein Regressionstest für: ${funktion.funktion}\n'
        '    (gesucht im Kopfkommentar nach: $gesucht; dort stehen nur:'
        '\n$vorhanden)',
      );
    } else if (treffer.length > 1) {
      final zeilen = treffer.map((i) => kopf.zeilen[i].zeile).join(', ');
      befunde.add(
        '${treffer.length} Regressionstests für: ${funktion.funktion}\n'
        '    (die Zeilen $zeilen des Kopfkommentars decken die Funktion alle '
        'ab – genau einer darf es sein:\n'
        '${treffer.map((i) => '  - ${texte[i]}').join('\n')})',
      );
    }
  }
  return befunde;
}

/// Befunde zu einem Abschnitt der Liste `test/REGRESSION.md` – der Abschnitt,
/// dessen Überschrift (ab der zweiten Ebene) auf [muster] passt (etwa
/// „## Minispiele (AP3) – Suite minispiele_test.dart“): Jede der Dateien
/// [entfernt] steht in einer Tabellenzeile; jede Zeile nennt einen Pfad
/// unter `test/abnahme/`, die Datei ist wirklich entfernt, und der
/// verbleibende Test `<Suite> → „<Testname>“` existiert in seiner Suite
/// wörtlich. [bereich] (im Genitiv) und [dateien] benennen den Bereich und
/// die Anzahl für die Meldungen. Eine leere Liste heißt: Jede entfernte
/// Testdatei ist mit dem verbleibenden Test gelistet.
List<String> _regressionBefunde(
  String text,
  RegExp muster,
  String bereich,
  List<String> entfernt, {
  String dateien = 'Dateien',
}) {
  final projekt = _projektVerzeichnis().path;
  final befunde = <String>[];
  final tabelle = _regressionTabelle(text, muster);
  if (tabelle.abschnitt == null) {
    final abschnitte = RegExp(
      r'^#{1,6}\s+(.*)$',
      multiLine: true,
    ).allMatches(text).map((m) => m[1]!.trim()).toList();
    return [
      '$_regressionDatei hat keinen Abschnitt $bereich (Überschrift mit '
      '„${muster.pattern.replaceAll(r'\b', '')}“) mit der Tabelle der '
      'entfernten $dateien – gefunden wurden nur die Abschnitte: '
      '${abschnitte.join(' | ')}',
    ];
  }

  // Jede der bisherigen Dateien steht in mindestens einer Zeile.
  final gelistet = <String, List<int>>{};
  for (final zeile in tabelle.zeilen) {
    gelistet.putIfAbsent(zeile.links, () => []).add(zeile.zeile);
  }
  for (final alt in entfernt) {
    if (!gelistet.containsKey(alt)) {
      befunde.add(
        '„$alt“ ist nicht gelistet – jede entfernte Testdatei $bereich braucht '
        'eine Zeile mit dem verbleibenden Test.',
      );
    }
  }

  // Jede Zeile: ein Pfad unter test/abnahme/, die Datei ist wirklich
  // entfernt, und der verbleibende Test existiert in seiner Suite.
  final pfeil = RegExp(r'^(.+?)\s*→\s*(.+)$');
  final suiteNamen = <String, List<String>?>{};
  final nochDa = <String, List<int>>{};
  final suiteFehlt = <String, List<int>>{};
  final zeilenBefunde = <String>[];
  for (final zeile in tabelle.zeilen) {
    if (!zeile.links.startsWith('$_abnahmeOrdner/') ||
        !zeile.links.endsWith('.dart')) {
      zeilenBefunde.add(
        'Zeile ${zeile.zeile}: „${zeile.links}“ ist kein Pfad einer Datei '
        'unter $_abnahmeOrdner/.',
      );
      continue;
    }
    if (File('$projekt/${zeile.links}').existsSync()) {
      nochDa.putIfAbsent(zeile.links, () => []).add(zeile.zeile);
    }

    final rest = pfeil.firstMatch(zeile.rechts);
    final zitat = rest == null ? null : _zitatInhalt(rest[2]!.trim());
    if (rest == null || zitat == null || zitat.isEmpty) {
      zeilenBefunde.add(
        'Zeile ${zeile.zeile}: „${zeile.rechts}“ nennt den verbleibenden '
        'Test nicht in der Form `<Suite> → „<Testname>“`.',
      );
      continue;
    }
    final suite = rest[1]!.trim();
    if (!suiteNamen.containsKey(suite)) {
      final dateiDerSuite = File('$projekt/$suite');
      suiteNamen[suite] = dateiDerSuite.existsSync()
          ? [
              for (final t in _tests(
                _ohneKommentare(dateiDerSuite.readAsStringSync()),
              ))
                _normalisiert(t.name),
            ]
          : null;
    }
    final namen = suiteNamen[suite];
    if (namen == null) {
      suiteFehlt.putIfAbsent(suite, () => []).add(zeile.zeile);
    } else if (!namen.contains(_normalisiert(zitat))) {
      zeilenBefunde.add(
        'Zeile ${zeile.zeile}: Der verbleibende Test „$zitat“ existiert in '
        '$suite nicht (kein Test mit diesem wörtlichen Namen).',
      );
    }
  }
  for (final eintrag in nochDa.entries) {
    befunde.add(
      '„${eintrag.key}“ ist in Zeile ${_zeilenListe(eintrag.value)} als '
      'entfernt gelistet, liegt aber noch im Branch.',
    );
  }
  for (final eintrag in suiteFehlt.entries) {
    befunde.add(
      'Zeile ${_zeilenListe(eintrag.value)} nennen verbleibende Tests in '
      '${eintrag.key} – die Datei fehlt im Branch.',
    );
  }
  befunde.addAll(zeilenBefunde);
  return befunde;
}

// ---- AP4: Regressionssuite Bank (Akzeptanzkriterien 12, 13 und 14) --------

/// Regressionssuite der Bank (Spezifikation „Testsuite verschlanken“,
/// Anforderung 6).
const String _bankSuite = '$_abnahmeOrdner/bank_test.dart';

/// Die Abnahme-Dateien der Bank vor AP4 (35 Tests) – sie sind die „bisherigen
/// Testdateien der Bank“, die Anforderung 6 als entfernt verlangt. Die Liste
/// ist der Stand vor dem Paket; ein späterer Testsuite-Stand kann sie nicht
/// mehr aus dem Branch ablesen.
const List<String> _bankDateienVorAp4 = [
  '$_abnahmeOrdner/ui_ap4_bank_test.dart',
  '$_abnahmeOrdner/ui_ap4_bank_golden_test.dart',
  '$_abnahmeOrdner/ui2t2_ap8_bank_hud_kisten_test.dart',
];

/// Wörtliche Anfänge der Testnamen in den drei Dateien vor AP4 (bei
/// interpolierten Namen der wörtliche Teil). Steht einer davon im Testnamen
/// einer anderen Abnahme-Datei, lebt der frühere Test dort unter anderem
/// Dateinamen weiter.
const List<String> _bankTestNamensStemmeVorAp4 = [
  // ui_ap4_bank_test.dart
  'AK12 UI-Prüfung: Bank — jedes interaktive Element sichtbar',
  'AK13 Overflow & SafeArea: Bank ohne Overflow',
  'AK12 Durchspielen: einzahlen → Sparziel gefeiert',
  // ui_ap4_bank_golden_test.dart
  'AK14 Bank im Golden-Ablauf: Kopfzeile, Karten, Startkarte und Kosmo',
  'AK14 Sparziel-Feier in der Bank im Golden-Ablauf',
  // ui2t2_ap8_bank_hud_kisten_test.dart
  'AK5 Bank: App öffnen → Bank-Kachel',
  'AK5 Bank bei knappem Platz: Querformat 1280×800',
  'AK5 Gegenprobe: Die Messung meldet eine Startkarte 4 dp über der '
      'Kosmo-Blase',
  'AK5 Gegenprobe HUD: Die Messung meldet die drei HUD-Chips',
  'AK14 Erster Start → Charakter → Spielwelt: Kreis',
  'AK14 Level-Feier → Weiter: Das HUD zeigt Kreis',
  'AK14 Fortgeschrittener Spielstand (Level 13',
  'AK14 Eine Runde „Münzen sortieren“ gewonnen',
  'AK14 Gegenprobe: Die Messung meldet den alten XP-Text',
  'AK15 Geldstadt → Münzen sortieren: Die Kisten stehen gleich groß',
  'AK15 Belohnung → „Nochmal“: Die zweite Runde zeigt vier Kisten',
  'AK15 Falsch gezogen (10 ct in die 5-€-Kiste)',
  'AK15 Knappes Querformat (1280×800 mit Systemleisten)',
  'AK15 Gegenprobe: Die Messung meldet Kisten als 2 + 1',
];

/// Die aktuellen Funktionen der Bank – nach den Akzeptanzkriterien der
/// früheren Issues, wie die drei bisherigen Bank-Dateien sie in ihren
/// Kopfkommentaren zitieren: UI-Überholung (Kriterien 12, 13 und 14:
/// UI-Prüfung, Zieh-Objekt ≥ 64 dp, Drop-Ziel ≥ 96 dp, Geldsack neben
/// Sparschwein, Overflow & SafeArea, Durchspielen der Bank, Golden-Ablauf von
/// Bank und Sparziel-Feier) sowie UI-Überholung 2, Teil 2, AP8 (Kriterium 5:
/// 12-dp-Abstände der Bank, knapper Platz, Gegenproben; Kriterium 14: XP-Chip
/// im HUD; Kriterium 15: Kisten- und Fächer-Raster in „Münzen sortieren“).
/// Nicht mehr aktuell ist nur die Prüfung im Hochformat (die App läuft seit
/// dem Issue „Spielstand sicher speichern …“ fest im Querformat).
///
/// Vier weitere Bank-Funktionen liegen bereits in `orte_test.dart` (AP2:
/// Kosmo mit mehrzeiligem Hinweis in der Bank, großes Sparschwein mit
/// Sparziel-Anzeige) und `minispiele_test.dart` (AP3: echtes Sparziel feiern,
/// nachgeholte Feier beim Betreten, Einzahlung über Ortswechsel hinweg,
/// Zwei-Finger-Einzahlung mit Neustart) und werden hier nicht wiederholt.
///
/// Je Prüfgröße des Querformats (1280×800 und 1920×1200 dp) steht eine eigene
/// Funktion, weil die Messungen je Prüfgröße eigene Tests der bisherigen
/// Dateien waren. Mehrere Funktionen dürfen in einem Test der Suite zusammen
/// geprüft werden (ein Ablauf) – jede von ihnen aber nur in genau einem.
const List<_Funktion> _bankFunktionen = [
  // ---- UI-Prüfung, Overflow & SafeArea, Durchspielen (UI-Überholung, AK12/13)
  (
    funktion: 'Bank auf 1280×800 besteht die UI-Prüfung (Kriterium 12) und '
        'Overflow & SafeArea (Kriterium 13): jedes interaktive Element '
        'sichtbar, unverdeckt und mindestens 48×48 dp, Zieh-Objekt ≥ 64 dp, '
        'Drop-Ziel ≥ 96 dp, Geldsack neben dem Sparschwein, keine '
        'Überschneidung, kein Overflow beim Einzahlen bis nach der '
        'Sparziel-Feier, Systemleisten frei',
    wortgruppen: [
      ['ui-prüfung'],
      ['1280×800'],
      ['unverdeckt'],
      ['48'],
      ['64 dp'],
      ['96 dp'],
      ['geldsack'],
      ['überschneidung'],
      ['overflow'],
      ['systemleisten', 'safearea'],
    ],
  ),
  (
    funktion: 'Bank auf 1920×1200 besteht die UI-Prüfung (Kriterium 12) und '
        'Overflow & SafeArea (Kriterium 13): jedes interaktive Element '
        'sichtbar, unverdeckt und mindestens 48×48 dp, Zieh-Objekt ≥ 64 dp, '
        'Drop-Ziel ≥ 96 dp, Geldsack neben dem Sparschwein, keine '
        'Überschneidung, kein Overflow beim Einzahlen bis nach der '
        'Sparziel-Feier, Systemleisten frei',
    wortgruppen: [
      ['ui-prüfung'],
      ['1920×1200'],
      ['unverdeckt'],
      ['48'],
      ['64 dp'],
      ['96 dp'],
      ['geldsack'],
      ['überschneidung'],
      ['overflow'],
      ['systemleisten', 'safearea'],
    ],
  ),
  (
    funktion: 'Durchspielen der Bank (Kriterium 12): einzahlen, Sparziel mit '
        'drei Sternen, Jingle und Kosmos Lob bei blockierter Bank feiern, '
        'Feier schließen, Sparabenteuer starten und zurück in die Spielwelt',
    wortgruppen: [
      ['durchspielen'],
      ['einzahlen'],
      ['sparziel'],
      ['jingle'],
      ['blockiert'],
      ['sparabenteuer'],
      ['spielwelt'],
    ],
  ),

  // ---- Bank im Golden-Ablauf und 12-dp-Abstände (UI AK14, UI2T2 AP8 AK5) --
  (
    funktion: 'Bank im Golden-Ablauf (Kriterium 14) und 12-dp-Abstände '
        'zwischen getrennten Blöcken (Kriterium 5) auf 1280×800: Kopfzeile, '
        'Sparziel, Geldsack, Sparschwein, Startkarte „Sparabenteuer“ und '
        'Kosmo-Leiste liegen mindestens 12 dp auseinander – vor und nach der '
        'Einzahlung',
    wortgruppen: [
      ['golden-ablauf'],
      ['1280×800'],
      ['kopfzeile'],
      ['startkarte'],
      ['12 dp'],
      ['einzahlung'],
    ],
  ),
  (
    funktion: 'Bank im Golden-Ablauf (Kriterium 14) und 12-dp-Abstände '
        'zwischen getrennten Blöcken (Kriterium 5) auf 1920×1200: Kopfzeile, '
        'Sparziel, Geldsack, Sparschwein, Startkarte „Sparabenteuer“ und '
        'Kosmo-Leiste liegen mindestens 12 dp auseinander – vor und nach der '
        'Einzahlung',
    wortgruppen: [
      ['golden-ablauf'],
      ['1920×1200'],
      ['kopfzeile'],
      ['startkarte'],
      ['12 dp'],
      ['einzahlung'],
    ],
  ),
  (
    funktion: 'Sparziel-Feier in der Bank im Golden-Ablauf (Kriterium 14): '
        'Feier steht offen und alle Blöcke liegen mindestens 12 dp auseinander',
    wortgruppen: [
      ['sparziel-feier'],
      ['golden-ablauf'],
      ['offen'],
      ['12 dp'],
    ],
  ),
  (
    funktion: 'Bank bei knappem Platz auf 1280×800 mit Systemleisten und '
        'vollem Geldsack (7,65 €, Kriterium 5): alle Abstände bleiben '
        'mindestens 12 dp, keine Grafik wächst, Sparschwein bleibt bedienbar',
    wortgruppen: [
      ['knappem platz'],
      ['systemleisten'],
      ['7,65'],
      ['12 dp'],
      ['sparschwein'],
    ],
  ),
  (
    funktion: 'Gegenprobe Bank-Abstände (Kriterium 5): Die Messung meldet '
        'eine Startkarte 4 dp über der Kosmo-Blase und eine überlappende '
        'Szene, bei 12 dp bleibt sie still',
    wortgruppen: [
      ['gegenprobe'],
      ['bank-abstände'],
      ['4 dp'],
      ['überlappende'],
    ],
  ),
  (
    funktion: 'Gegenprobe HUD-Chips (Kriterium 5): Die Messung meldet die '
        'drei HUD-Chips mit 8 dp, 1 dp und 0 dp (Übergreifen), nicht aber mit '
        '12 dp',
    wortgruppen: [
      ['gegenprobe'],
      ['hud-chips'],
      ['8 dp'],
      ['0 dp'],
      ['12 dp'],
    ],
  ),

  // ---- XP-Chip im HUD und Spielwelt-Abstände (UI2T2 AP8, AK14 & AK5) ------
  (
    funktion: 'XP-Chip im HUD beim ersten Start auf 1280×800 (Kriterium 14 '
        'und Kriterium 5): Kreis 1, Level 1 · 0/100 XP, leerer Balken, 0 '
        'Sterne, 2,00 €, alle Spielwelt-Blöcke 12 dp auseinander',
    wortgruppen: [
      ['xp-chip'],
      ['ersten start'],
      ['1280×800'],
      ['0/100 xp'],
      ['12 dp'],
    ],
  ),
  (
    funktion: 'XP-Chip im HUD beim ersten Start auf 1920×1200 (Kriterium 14 '
        'und Kriterium 5): Kreis 1, Level 1 · 0/100 XP, leerer Balken, 0 '
        'Sterne, 2,00 €, alle Spielwelt-Blöcke 12 dp auseinander',
    wortgruppen: [
      ['xp-chip'],
      ['ersten start'],
      ['1920×1200'],
      ['0/100 xp'],
      ['12 dp'],
    ],
  ),
  (
    funktion: 'XP-Chip im HUD nach der Level-Feier auf 1280×800 (Kriterium 14 '
        'und Kriterium 5): Kosmo 12 dp über der Feier-Karte, nach Weiter '
        'zeigt das HUD Kreis 2, Level 2 · 20/100 XP und Balken auf 20 Prozent',
    wortgruppen: [
      ['xp-chip'],
      ['level-feier'],
      ['1280×800'],
      ['20/100 xp'],
      ['12 dp'],
    ],
  ),
  (
    funktion: 'XP-Chip im HUD nach der Level-Feier auf 1920×1200 (Kriterium '
        '14 und Kriterium 5): Kosmo 12 dp über der Feier-Karte, nach Weiter '
        'zeigt das HUD Kreis 2, Level 2 · 20/100 XP und Balken auf 20 Prozent',
    wortgruppen: [
      ['xp-chip'],
      ['level-feier'],
      ['1920×1200'],
      ['20/100 xp'],
      ['12 dp'],
    ],
  ),
  (
    funktion: 'XP-Chip im HUD bei fortgeschrittenem Spielstand auf 1280×800 '
        '(Kriterium 14 und Kriterium 5): Level 13 · 95/100 XP, 456 Sterne '
        'und 123,45 € lesbar nebeneinander, alle Blöcke 12 dp auseinander',
    wortgruppen: [
      ['xp-chip'],
      ['fortgeschritten'],
      ['1280×800'],
      ['level 13'],
      ['123,45'],
      ['12 dp'],
    ],
  ),
  (
    funktion: 'XP-Chip im HUD bei fortgeschrittenem Spielstand auf 1920×1200 '
        '(Kriterium 14 und Kriterium 5): Level 13 · 95/100 XP, 456 Sterne '
        'und 123,45 € lesbar nebeneinander, alle Blöcke 12 dp auseinander',
    wortgruppen: [
      ['xp-chip'],
      ['fortgeschritten'],
      ['1920×1200'],
      ['level 13'],
      ['123,45'],
      ['12 dp'],
    ],
  ),
  (
    funktion: 'XP-Chip im HUD nach einer gewonnenen Runde „Münzen sortieren“ '
        '(Kriterium 14 und Kriterium 5): Kosmo 12 dp über der '
        'Belohnungs-Karte, zurück in der Spielwelt stehen 40/100 XP, Balken '
        '40 Prozent, drei Sterne und 2,50 €',
    wortgruppen: [
      ['xp-chip'],
      ['münzen sortieren'],
      ['belohnungs-karte'],
      ['40/100 xp'],
      ['2,50'],
    ],
  ),
  (
    funktion: 'Gegenprobe XP-Chip im HUD (Kriterium 14): Die Messung meldet '
        'den alten XP-Text (16 dp, gequetscht über dem Balken), zu kleinen '
        'Kreis und Kreis auf dem Text, beim Entwurf bleibt sie still',
    wortgruppen: [
      ['gegenprobe'],
      ['xp-chip'],
      ['16 dp', '16-dp'],
      ['gequetscht'],
      ['kreis'],
    ],
  ),

  // ---- Kisten und Fächer in „Münzen sortieren“ (UI2T2 AP8, AK15 & AK5) ----
  // Seit AP7 („Schwierigkeit nach Alter“) mit einem 10-jährigen Kind: fünf Stücke.
  (
    funktion: 'Kisten und Fächer in „Münzen sortieren“ in Runde 1 auf '
        '1280×800 (Kriterium 15 und Kriterium 5): fünf gleich große Kisten '
        'und fünf Fächer in einer Reihe mit 12 dp Spielfeld-Abstand',
    wortgruppen: [
      ['kisten'],
      ['runde 1'],
      ['fünf'],
      ['fächer'],
      ['1280×800'],
    ],
  ),
  (
    funktion: 'Kisten und Fächer in „Münzen sortieren“ nach „Nochmal“ in '
        'Runde 2 auf 1280×800 (Kriterium 15 und Kriterium 5): fünf gleich '
        'große Kisten und fünf Fächer in einer Reihe, HUD zählt beide Runden '
        '(80/100 XP, 3,00 €)',
    wortgruppen: [
      ['kisten'],
      ['nochmal'],
      ['fünf'],
      ['fächer'],
      ['80/100 xp'],
      ['1280×800'],
    ],
  ),
  (
    funktion: 'Kisten und Fächer in „Münzen sortieren“ in Runde 1 auf '
        '1920×1200 (Kriterium 15 und Kriterium 5): fünf gleich große Kisten '
        'und fünf Fächer in einer Reihe mit 12 dp Spielfeld-Abstand',
    wortgruppen: [
      ['kisten'],
      ['runde 1'],
      ['fünf'],
      ['fächer'],
      ['1920×1200'],
    ],
  ),
  (
    funktion: 'Kisten und Fächer in „Münzen sortieren“ nach „Nochmal“ in '
        'Runde 2 auf 1920×1200 (Kriterium 15 und Kriterium 5): fünf gleich '
        'große Kisten und fünf Fächer in einer Reihe, HUD zählt beide Runden '
        '(80/100 XP, 3,00 €)',
    wortgruppen: [
      ['kisten'],
      ['nochmal'],
      ['fünf'],
      ['fächer'],
      ['80/100 xp'],
      ['1920×1200'],
    ],
  ),
  (
    funktion: 'Kisten nach falschem Zug in „Münzen sortieren“ auf 1280×800 '
        '(Kriterium 15 und Kriterium 5): 5 ct in die 20-€-Kiste, Kisten bleiben '
        'gleich groß in einer Reihe mit 12 dp zur Kosmo-Leiste, richtig '
        'gezogen ist der Tipp weg',
    wortgruppen: [
      ['kisten'],
      ['falschem zug'],
      ['1280×800'],
      ['5 ct'],
      ['12 dp'],
      ['tipp weg'],
    ],
  ),
  (
    funktion: 'Kisten nach falschem Zug in „Münzen sortieren“ auf 1920×1200 '
        '(Kriterium 15 und Kriterium 5): 5 ct in die 20-€-Kiste, Kisten bleiben '
        'gleich groß in einer Reihe mit 12 dp zur Kosmo-Leiste, richtig '
        'gezogen ist der Tipp weg',
    wortgruppen: [
      ['kisten'],
      ['falschem zug'],
      ['1920×1200'],
      ['5 ct'],
      ['12 dp'],
      ['tipp weg'],
    ],
  ),
  (
    funktion: 'Kisten im knappen Querformat auf 1280×800 mit Systemleisten '
        '(Kriterium 15 und Kriterium 5): fünf Kisten, Kosmo 12 dp über '
        'Belohnungs-Karte, nach „Nochmal“ fünf Kisten gleich groß in einer '
        'Reihe und mindestens 48 dp groß',
    wortgruppen: [
      ['kisten'],
      ['knappen querformat'],
      ['systemleisten'],
      ['belohnungs-karte'],
      ['fünf'],
      ['48'],
    ],
  ),
  (
    funktion: 'Gegenprobe Kisten-Raster (Kriterium 15): Die Messung meldet '
        '2 + 1, 2 + 2, Inhaltsgröße, ungleiche Abstände und 4 dp, bei gleich '
        'großer Reihe mit 12 dp bleibt sie still',
    wortgruppen: [
      ['gegenprobe'],
      ['kisten'],
      ['2 + 1'],
      ['2 + 2'],
      ['inhaltsgröße'],
      ['4 dp'],
    ],
  ),
];

// ---- AP5: Regressionssuite Garderobe (Akzeptanzkriterien 15, 16 und 17) ---

/// Regressionssuite der Garderobe (Spezifikation „Testsuite verschlanken“,
/// Anforderung 6).
const String _garderobeSuite = '$_abnahmeOrdner/garderobe_test.dart';

/// Die Abnahme-Dateien der Garderobe vor AP5 (25 Tests) – sie sind die
/// „bisherigen Testdateien der Garderobe“, die Anforderung 6 als entfernt
/// verlangt. Die Liste ist der Stand vor dem Paket; ein späterer
/// Testsuite-Stand kann sie nicht mehr aus dem Branch ablesen.
const List<String> _garderobeDateienVorAp5 = [
  '$_abnahmeOrdner/ap8_fortschritt_level_outfit_test.dart',
  '$_abnahmeOrdner/ui_ap3_charakter_test.dart',
  '$_abnahmeOrdner/ui_ap3_charakter_golden_test.dart',
  '$_abnahmeOrdner/ui2t2_ap7_garderobe_kopf_test.dart',
];

/// Wörtliche Anfänge der Testnamen in den vier Dateien vor AP5 (bei
/// interpolierten Namen der wörtliche Teil). Steht einer davon im Testnamen
/// einer anderen Abnahme-Datei, lebt der frühere Test dort unter anderem
/// Dateinamen weiter.
const List<String> _garderobeTestNamensStemmeVorAp5 = [
  // ap8_fortschritt_level_outfit_test.dart
  'Das HUD zeigt Sterne, Level, XP und Geld von Anfang an',
  'Nach der dritten Runde (120 XP) steigt das Kind auf Level 2',
  'Zuerst sind alle Teile gesperrt und werden freundlich erklärt',
  'Auf Level 2 zieht das Kind den Hut an',
  // ui_ap3_charakter_test.dart
  'AK9 UI-Prüfung: Garderobe',
  'AK10 Overflow & SafeArea: Garderobe ohne Overflow',
  'AK9 Durchspielen: gesperrtes Teil erklärt',
  // ui_ap3_charakter_golden_test.dart
  'AK11 Garderobe im Golden-Ablauf ohne Fortschritt',
  // ui2t2_ap7_garderobe_kopf_test.dart
  'AK10 Ein Kopf-Teil: Garderobe öffnen',
  'AK10 Gesperrt bleibt gesperrt: ohne Fortschritt zieht kein Tipp',
  'AK11 Alter Spielstand mit Hut, Kappe und Sternbrille',
  'AK12 Kopfzeile und Abstände: kein Kleiderbügel-Feld',
];

/// Die aktuellen Funktionen der Garderobe – nach den Akzeptanzkriterien der
/// früheren Issues, wie die vier bisherigen Garderoben-Dateien sie in ihren
/// Kopfkommentaren zitieren: erste Lieferung AP8 (AK27–AK30: Fortschritt im
/// HUD, Level-Aufstieg mit Feier, Outfit-Freischaltung über Fortschritt,
/// Anlegen und Tragen am Charakter), UI-Überholung AP3 (Kriterien 9, 10 und
/// 11: UI-Prüfung mit 64-dp-Kacheln und Querformat-Aufteilung, Overflow &
/// SafeArea beim Scrollen, Durchspielen mit Ausziehen, Golden-Ablauf ohne
/// Fortschritt) sowie UI-Überholung 2, Teil 2, AP7 (Kriterien 10, 11 und 12:
/// ein Kopf-Teil in der Reihe „Kopf“, gesperrt bleibt gesperrt, Reduktion
/// alter Spielstände mit mehreren Kopf-Teilen, Kopfzeile ohne
/// Kleiderbügel-Feld und Abstände). Nicht mehr aktuell ist nur die Prüfung im
/// Hochformat (die App läuft seit dem Issue „Spielstand sicher speichern …“
/// fest im Querformat).
///
/// Eine weitere Garderoben-Funktion liegt bereits in `minispiele_test.dart`
/// (AP3: wiederholter Tipp bei zweimaligem Antippen desselben gesperrten
/// Teils, aus `kosmo_ap10_wiederholter_tipp_test.dart`) und wird hier nicht
/// wiederholt.
///
/// Je Prüfgröße des Querformats (1280×800 und 1920×1200 dp) steht eine eigene
/// Funktion, weil die Messungen je Prüfgröße eigene Tests der bisherigen
/// Dateien waren. Mehrere Funktionen dürfen in einem Test der Suite zusammen
/// geprüft werden (ein Ablauf) – jede von ihnen aber nur in genau einem.
const List<_Funktion> _garderobeFunktionen = [
  // ---- Fortschritt, Level-Aufstieg, Outfit und Durchspielen (AP8, UI AK9) -
  (
    funktion: 'HUD zeigt Sterne, Level, XP und Geld von Anfang an und nach '
        'jedem Minispiel sofort (AP8 AK27)',
    wortgruppen: [
      ['hud'],
      ['sterne'],
      ['level'],
      ['xp'],
      ['geld'],
    ],
  ),
  (
    funktion: 'Level-Aufstieg durch XP (nach drei Runden / 120 XP auf Level '
        '2) wird sichtbar mit Rakete, Fanfare und Kosmo-Lob gefeiert '
        '(AP8 AK28)',
    wortgruppen: [
      ['level-aufstieg', 'level 2'],
      ['120 xp', 'drei runden'],
      ['feier'],
      ['fanfare', 'rakete'],
    ],
  ),
  (
    funktion: 'Outfit-Teile werden über Fortschritt freigeschaltet: ohne '
        'Fortschritt gesperrt und freundlich von Kosmo erklärt ohne Kauf '
        'oder Abzug, Kappe ab sechs Sternen und Zauberhut ab Level 2 frei '
        '(AP8 AK29)',
    wortgruppen: [
      ['freigeschaltet', 'schaltet sich', 'frei'],
      ['kappe'],
      ['sechs sternen', '6 sternen'],
      ['zauberhut'],
      ['level 2'],
    ],
  ),
  (
    funktion: 'Freigeschaltetes Outfit-Teil (Zauberhut auf Level 2) lässt '
        'sich anlegen und ist sofort an Vorschau, Spielwelt und Spielstand '
        'sichtbar (AP8 AK30)',
    wortgruppen: [
      ['level 2'],
      ['zauberhut'],
      ['vorschau'],
      ['spielwelt'],
      ['spielstand'],
    ],
  ),
  (
    funktion: 'Garderobe durchspielen (UI-Überholung AK9): gesperrtes Teil '
        'freundlich erklärt, Fortschritt erspielen, Hut anziehen (bedienbar '
        'ohne Überlappung) und wieder ausziehen, Haus-Button führt zurück in '
        'die Spielwelt',
    wortgruppen: [
      ['durchspielen'],
      ['gesperrte'],
      ['anziehen'],
      ['ausziehen'],
      ['überlappung'],
      ['haus-button', 'spielwelt'],
    ],
  ),

  // ---- UI-Prüfung, Overflow & SafeArea (UI-Überholung AK9 & AK10) ---------
  (
    funktion: 'Garderobe auf 1280×800 besteht die UI-Prüfung (Kriterium 9) '
        'und Overflow & SafeArea (Kriterium 10): jedes interaktive Element '
        'sichtbar, unverdeckt und mindestens 48×48 dp, Outfit-Kacheln '
        'mindestens 64×64 dp, Figur links neben dem Panel, keine '
        'Überschneidung, kein Overflow beim Scrollen, Systemleisten frei',
    wortgruppen: [
      ['ui-prüfung'],
      ['1280×800'],
      ['unverdeckt'],
      ['48'],
      ['64'],
      ['figur links'],
      ['überschneidung'],
      ['overflow'],
      ['systemleisten', 'safearea'],
    ],
  ),
  (
    funktion: 'Garderobe auf 1920×1200 besteht die UI-Prüfung (Kriterium 9) '
        'und Overflow & SafeArea (Kriterium 10): jedes interaktive Element '
        'sichtbar, unverdeckt und mindestens 48×48 dp, Outfit-Kacheln '
        'mindestens 64×64 dp, Figur links neben dem Panel, keine '
        'Überschneidung, kein Overflow beim Scrollen, Systemleisten frei',
    wortgruppen: [
      ['ui-prüfung'],
      ['1920×1200'],
      ['unverdeckt'],
      ['48'],
      ['64'],
      ['figur links'],
      ['überschneidung'],
      ['overflow'],
      ['systemleisten', 'safearea'],
    ],
  ),

  // ---- Golden-Ablauf ohne Fortschritt (UI-Überholung AK11) ----------------
  (
    funktion: 'Garderobe im Golden-Ablauf auf 1280×800 ohne Fortschritt '
        '(Kriterium 11): Auswahl-Karte mit Kopf-Reihe, Ohne aktiv und alle '
        'drei Teile gesperrt, kein Overflow nach fester Animationsphase',
    wortgruppen: [
      ['golden-ablauf'],
      ['1280×800'],
      ['ohne fortschritt'],
      ['kopf-reihe'],
      ['gesperrt'],
      ['overflow'],
    ],
  ),
  (
    funktion: 'Garderobe im Golden-Ablauf auf 1920×1200 ohne Fortschritt '
        '(Kriterium 11): Auswahl-Karte mit Kopf-Reihe, Ohne aktiv und alle '
        'drei Teile gesperrt, kein Overflow nach fester Animationsphase',
    wortgruppen: [
      ['golden-ablauf'],
      ['1920×1200'],
      ['ohne fortschritt'],
      ['kopf-reihe'],
      ['gesperrt'],
      ['overflow'],
    ],
  ),

  // ---- Reihe „Kopf“: ein Kopf-Teil, Gesperrt, Altstand, Kopfzeile (AP7) ---
  (
    funktion: 'Ein Kopf-Teil in der Garderobe auf 1280×800 (UI2T2 AK10): '
        'Zauberhut, Kappe, Sternbrille und Ohne lösen einander ab, immer '
        'höchstens ein Teil aktiv und gesichert – auch in der Spielwelt und '
        'nach Neustart',
    wortgruppen: [
      ['ein kopf-teil'],
      ['1280×800'],
      ['zauberhut'],
      ['kappe'],
      ['sternbrille'],
      ['ohne'],
      ['höchstens ein'],
      ['neustart'],
    ],
  ),
  (
    funktion: 'Ein Kopf-Teil in der Garderobe auf 1920×1200 (UI2T2 AK10): '
        'Zauberhut, Kappe, Sternbrille und Ohne lösen einander ab, immer '
        'höchstens ein Teil aktiv und gesichert – auch in der Spielwelt und '
        'nach Neustart',
    wortgruppen: [
      ['ein kopf-teil'],
      ['1920×1200'],
      ['zauberhut'],
      ['kappe'],
      ['sternbrille'],
      ['ohne'],
      ['höchstens ein'],
      ['neustart'],
    ],
  ),
  (
    funktion: 'Gesperrt bleibt gesperrt in der Garderobe auf 1280×800 '
        '(UI2T2 AK10): ohne Fortschritt zieht kein Tipp etwas an, mit '
        'Zauberhut und gesperrter Kappe oder Sternbrille bleibt der '
        'Zauberhut sitzen',
    wortgruppen: [
      ['gesperrt'],
      ['1280×800'],
      ['ohne fortschritt'],
      ['zauberhut'],
      ['bleibt'],
      ['sitzen'],
    ],
  ),
  (
    funktion: 'Gesperrt bleibt gesperrt in der Garderobe auf 1920×1200 '
        '(UI2T2 AK10): ohne Fortschritt zieht kein Tipp etwas an, mit '
        'Zauberhut und gesperrter Kappe oder Sternbrille bleibt der '
        'Zauberhut sitzen',
    wortgruppen: [
      ['gesperrt'],
      ['1920×1200'],
      ['ohne fortschritt'],
      ['zauberhut'],
      ['bleibt'],
      ['sitzen'],
    ],
  ),
  (
    funktion: 'Alter Spielstand mit mehreren Kopf-Teilen auf 1280×800 '
        '(UI2T2 AK11): beim Laden bleibt dauerhaft nur das zuletzt '
        'angezogene Teil, auch nach Neustart und in anderer Reihenfolge',
    wortgruppen: [
      ['alter spielstand', 'spielstand mit'],
      ['mehreren kopf-teilen'],
      ['1280×800'],
      ['zuletzt angezogene'],
      ['neustart'],
    ],
  ),
  (
    funktion: 'Alter Spielstand mit mehreren Kopf-Teilen auf 1920×1200 '
        '(UI2T2 AK11): beim Laden bleibt dauerhaft nur das zuletzt '
        'angezogene Teil, auch nach Neustart und in anderer Reihenfolge',
    wortgruppen: [
      ['alter spielstand', 'spielstand mit'],
      ['mehreren kopf-teilen'],
      ['1920×1200'],
      ['zuletzt angezogene'],
      ['neustart'],
    ],
  ),
  (
    funktion: 'Kopfzeile ohne Kleiderbügel-Feld und Abstände der Garderobe '
        'auf 1280×800 (UI2T2 AK12): Home-Knopf und Titel ohne '
        'Kleiderbügel-Feld, Vorschau und Kopf-Reihe nebeneinander mit '
        'mindestens 12 dp Abstand, alle vier Kacheln ohne Scrollen im Bild',
    wortgruppen: [
      ['kopfzeile'],
      ['kleiderbügel'],
      ['1280×800'],
      ['12 dp'],
      ['ohne scrollen'],
    ],
  ),
  (
    funktion: 'Kopfzeile ohne Kleiderbügel-Feld und Abstände der Garderobe '
        'auf 1920×1200 (UI2T2 AK12): Home-Knopf und Titel ohne '
        'Kleiderbügel-Feld, Vorschau und Kopf-Reihe nebeneinander mit '
        'mindestens 12 dp Abstand, alle vier Kacheln ohne Scrollen im Bild',
    wortgruppen: [
      ['kopfzeile'],
      ['kleiderbügel'],
      ['1920×1200'],
      ['12 dp'],
      ['ohne scrollen'],
    ],
  ),
];

// ---- AP6: Regressionssuite Speichern (Akzeptanzkriterien 18, 19 und 20) ---

/// Regressionssuite zum Speichern (Spezifikation „Testsuite verschlanken“,
/// Anforderung 6).
const String _speichernSuite = '$_abnahmeOrdner/speichern_test.dart';

/// Die Abnahme-Dateien zum Speichern vor AP6 (22 Tests) – sie sind die
/// „bisherigen Testdateien zum Speichern“, die Anforderung 6 als entfernt
/// verlangt. Die Liste ist der Stand vor dem Paket; ein späterer
/// Testsuite-Stand kann sie nicht mehr aus dem Branch ablesen.
const List<String> _speichernDateienVorAp6 = [
  '$_abnahmeOrdner/speichern_ap1_atomar_mit_sicherung_test.dart',
  '$_abnahmeOrdner/speichern_ap2_serialisiert_test.dart',
  '$_abnahmeOrdner/laden_ap3_robust_und_version_test.dart',
  '$_abnahmeOrdner/ap9_rundlauf_und_neustart_test.dart',
  '$_abnahmeOrdner/welten_ap1_alten_spielstand_test.dart',
];

/// Wörtliche Anfänge bzw. Kennzeichen der Testnamen in den fünf Dateien vor
/// AP6 (bei interpolierten Namen der wörtliche Teil). Steht einer davon im
/// Testnamen einer anderen Abnahme-Datei, lebt der frühere Test dort unter
/// anderem Dateinamen weiter.
const List<String> _speichernTestNamensStemmeVorAp6 = [
  // speichern_ap1_atomar_mit_sicherung_test.dart
  'Kind spielt vom ersten Start an: Nach jedem Speichern liegt der Spielstand',
  'nach abgebrochenem Speichern: Die App startet aus der Sicherung',
  // speichern_ap2_serialisiert_test.dart
  'Kind spielt neunmal Sparabenteuer hintereinander',
  'Kind spielt im Sparabenteuer eine Runde (Einzahlen und Belohnung direkt '
      'hintereinander)',
  // laden_ap3_robust_und_version_test.dart
  'Kind hat gespielt; in der Spielstanddatei stehen die Münzen als Text',
  'In der Spielstanddatei hat jedes Feld den falschen Typ',
  'In der Spielstanddatei hat der Charakter selbst falsche Feldtypen',
  'Die Hauptdatei ist gültiges JSON, aber kein Spielstand-Objekt',
  'Die Spielstanddatei eines älteren Stands hat kein Feld version',
  'Die Spielstanddatei trägt eine unbekannte Version',
  // ap9_rundlauf_und_neustart_test.dart
  'Vom ersten App-Öffnen bis zur Einzahlung: Charakter erstellen',
  'Nach dem kompletten Rundlauf mit Level-Aufstieg, Hut und Einzahlung',
  'Neustart, ohne ein Minispiel abgeschlossen zu haben',
  // welten_ap1_alten_spielstand_test.dart
  'Kind hat mit der alten Version gespielt (Spielstand Version 1 ohne '
      'Welt-Struktur)',
  'Ganz alter Spielstand ohne version-Feld (nur Charakter, Geld, Sterne, XP)',
  'Kind hat noch kein Minispiel gespielt, nur gespart (Alter Spielstand ohne '
      'Sterne und XP)',
  'Nach der Übernahme spielt das Kind alle drei Minispiele, zahlt in der Bank '
      'ein und trägt in der Garderobe den Hut',
  'Das Kind hat die App während der Level-Feier geschlossen (alter Spielstand '
      'mit fälligem, ungefeiertem Level-Aufstieg)',
  'Übernahme und Weiterspielen ohne Netzwerk: Die App öffnet mit altem '
      'Spielstand direkt in der Spielwelt – kein Konto',
];

/// Die aktuellen Funktionen des Speicherns – nach den Akzeptanzkriterien der
/// früheren Issues, wie die fünf bisherigen Speichern-Dateien sie in ihren
/// Kopfkommentaren zitieren: Spielstand sicher speichern AP1 (AK1–AK2:
/// atomares Speichern mit Sicherung, Start aus der Sicherung bei
/// abgeschnittener oder leerer Hauptdatei), AP2 (AK3–AK4: mindestens 20
/// schnelle Änderungen ohne await bei hakendem Speicher, strikte
/// Serialisierung ohne parallele Schreibzugriffe), AP3 (AK5–AK6: robustes
/// Laden bei falschen Feldtypen, Liste statt Objekt ohne Sicherung, fehlendes
/// version-Feld, unbekannte Version mit unbekanntem Feld), erste Lieferung AP9
/// (AK31–AK32: kompletter Rundlauf ohne Lesekenntnisse, Fortschritt inkl. Hut
/// über Neustart, Neustart ohne abgeschlossenes Minispiel) sowie Sechs neue
/// Welten AP1 (AK1–AK3: alten Spielstand ohne Welt-Struktur übernehmen in
/// allen Varianten, Weiterspielen inkl. fälliger Level-Feier, komplett
/// offline).
///
/// Mehrere Varianten derselben Funktion dürfen in einem Test der Suite
/// zusammen geprüft werden (ein Ablauf) – jede von ihnen aber nur in genau
/// einem.
const List<_Funktion> _speichernFunktionen = [
  // ---- Atomar speichern und Sicherung (Speichern AP1 AK1–AK2) -------------
  (
    funktion: 'Atomares Speichern mit Sicherung nach jedem Schritt (Speichern '
        'AP1 AK1): Hauptdatei vollständig und gültiges JSON, Zwischendatei '
        'verschwunden, vorheriger Stand als Sicherung',
    wortgruppen: [
      ['atomares speichern'],
      ['hauptdatei'],
      ['zwischendatei'],
      ['sicherung'],
    ],
  ),
  (
    funktion: 'Abgebrochener Schreibvorgang mit abgeschnittener Hauptdatei '
        '(Speichern AP1 AK2): Start aus der Sicherung im Spiel, nicht in der '
        'Charaktererstellung',
    wortgruppen: [
      ['abgebrochen'],
      ['abgeschnitten'],
      ['sicherung'],
      ['charaktererstellung'],
    ],
  ),
  (
    funktion: 'Abgebrochener Schreibvorgang mit leerer Hauptdatei (Speichern '
        'AP1 AK2): Start aus der Sicherung im Spiel, nicht in der '
        'Charaktererstellung',
    wortgruppen: [
      ['abgebrochen'],
      ['leer'],
      ['sicherung'],
      ['charaktererstellung'],
    ],
  ),

  // ---- Speichern serialisieren (Speichern AP2 AK3–AK4) --------------------
  (
    funktion: 'Mindestens 20 schnelle Änderungen ohne await bei hakendem '
        'Speicher (Speichern AP2 AK3): Nach dem Neustart liegt der neueste '
        'Stand vollständig und gültig in der Hauptdatei',
    wortgruppen: [
      ['20 schnelle', 'mindestens 20'],
      ['ohne await'],
      ['neueste stand'],
      ['neustart'],
    ],
  ),
  (
    funktion: 'Speichervorgänge laufen strikt nacheinander (Speichern AP2 '
        'AK4): Das Protokoll der Dateizugriffe zeigt nie zwei Schreibvorgänge '
        'zugleich',
    wortgruppen: [
      ['strikt nacheinander', 'serialisierung'],
      ['protokoll'],
      ['nie zwei'],
    ],
  ),

  // ---- Robustes Laden und Version (Laden AP3 AK5–AK6) ---------------------
  (
    funktion: 'Spielstand mit falschen Feldtypen einzelner Felder (Laden AP3 '
        'AK5): Ladebildschirm verlassen, Standardwerte ergänzt',
    wortgruppen: [
      ['falschen feldtypen', 'falsche typen'],
      ['einzelne'],
      ['ladebildschirm'],
      ['standardwert'],
    ],
  ),
  (
    funktion: 'Spielstand mit kaputten Charakter-Merkmalen (Laden AP3 AK5): '
        'Ladebildschirm verlassen, kaputte Merkmale mit Standardwerten ergänzt',
    wortgruppen: [
      ['charakter-merkmale'],
      ['ladebildschirm'],
      ['standardwert'],
    ],
  ),
  (
    funktion: 'Spielstand bei dem alle Felder falschen Typ haben (Laden AP3 '
        'AK5): Ladebildschirm verlassen, Standardwerte ergänzt, Weiterspielen '
        'speichert sauber',
    wortgruppen: [
      ['alle felder'],
      ['ladebildschirm'],
      ['standardwert'],
      ['weiterspielen'],
    ],
  ),
  (
    funktion: 'Hauptdatei ist gültiges JSON, aber eine Liste statt '
        'Spielstand-Objekt ohne Sicherung (Laden AP3 AK5): Ladebildschirm '
        'verlassen, Start in der Charaktererstellung',
    wortgruppen: [
      ['liste'],
      ['spielstand-objekt', 'objekt'],
      ['ladebildschirm'],
      ['charaktererstellung'],
    ],
  ),
  (
    funktion: 'Spielstand ohne version-Feld und ohne Sparziel, Feier-Flags '
        'und Outfits (Laden AP3 AK6): Fortschritt geladen, fehlende Felder '
        'ergänzt, Weiterspielen schreibt aktuelle Version',
    wortgruppen: [
      ['ohne version-feld'],
      ['sparziel'],
      ['standardwert'],
      ['aktuelle version'],
    ],
  ),
  (
    funktion: 'Spielstand mit unbekannter Version und unbekanntem Feld '
        '(Laden AP3 AK6): Trotzdem geladen, Weiterspielen schreibt die '
        'Version dieser App',
    wortgruppen: [
      ['unbekannter version', 'unbekannte version'],
      ['unbekanntem feld'],
      ['weiterspielen'],
    ],
  ),

  // ---- Kompletter Rundlauf und Neustart (AP9 AK31–AK32) -------------------
  (
    funktion: 'Kompletter Rundlauf nur per Touch ohne Lesekenntnisse (AP9 '
        'AK31): Charakter, Minispiel, Belohnung, Einzahlung – jede Anleitung '
        'wird vorgelesen',
    wortgruppen: [
      ['rundlauf'],
      ['lesekenntnisse'],
      ['anleitung'],
      ['vorgelesen'],
    ],
  ),
  (
    funktion: 'Fortschritt überlebt den App-Neustart (AP9 AK32): Charakter, '
        'Level-Aufstieg, Hut und Einzahlung bleiben erhalten',
    wortgruppen: [
      ['level-aufstieg'],
      ['hut'],
      ['einzahlung'],
      ['neustart'],
    ],
  ),
  (
    funktion: 'Neustart ohne abgeschlossenes Minispiel (AP9 AK32): Der '
        'gestaltete Charakter bleibt erhalten, die Belohnung bleibt aus',
    wortgruppen: [
      ['neustart'],
      ['ohne abgeschlossenes minispiel'],
      ['belohnung bleibt aus'],
    ],
  ),

  // ---- Alten Spielstand ohne Welt-Struktur übernehmen (Welten AP1 AK1–AK3) -
  (
    funktion: 'Alten Spielstand ohne Welt-Struktur übernehmen – Version 1 und '
        'ohne version-Feld (Welten AP1 AK1): Welt 1 mit geschafften Orten',
    wortgruppen: [
      ['welt-struktur'],
      ['version 1'],
      ['ohne version-feld'],
      ['welt 1'],
      ['geschaffte orte'],
    ],
  ),
  (
    funktion: 'Alten Spielstand ohne Sterne und XP (nur gespart) übernehmen '
        '(Welten AP1 AK1): Welt-Struktur ohne als geschafft markierte Orte',
    wortgruppen: [
      ['welt-struktur'],
      ['nur gespart ohne sterne'],
    ],
  ),
  (
    funktion: 'Nach Übernahme eines alten Spielstands funktionieren fällige '
        'Level-Feier und Weiterspielen wie bisher (Welten AP1 AK2)',
    wortgruppen: [
      ['welt-struktur'],
      ['level-feier'],
      ['weiterspielen'],
    ],
  ),
  (
    funktion: 'Übernahme und Weiterspielen komplett offline (Welten AP1 AK3): '
        'Ohne Konto oder Anmeldung, lokale Speicherung, kein Netzwerkzugriff',
    wortgruppen: [
      ['offline', 'ohne netzwerk'],
      ['konto'],
      ['lokal'],
      ['netzwerkzugriff'],
    ],
  ),
];

// ---- AP7: Regressionssuite Fehlerberichte (Akzeptanzkriterien 21–23) ------

/// Regressionssuite zu den Fehlerberichten (Spezifikation „Testsuite
/// verschlanken“, Anforderung 6).
const String _fehlerberichteSuite = '$_abnahmeOrdner/fehlerberichte_test.dart';

/// Die acht Abnahme-Dateien zu den Fehlerberichten vor AP7 (36 Tests) – sie
/// sind die „bisherigen Testdateien zu den Fehlerberichten“, die Anforderung 6
/// als entfernt verlangt.
const List<String> _fehlerberichteDateienVorAp7 = [
  '$_abnahmeOrdner/sentry_ap1_einbindung_und_schluessel_test.dart',
  '$_abnahmeOrdner/sentry_ap1_datenschutz_optionen_test.dart',
  '$_abnahmeOrdner/sentry_ap1_start_ohne_schluessel_test.dart',
  '$_abnahmeOrdner/sentry_ap1_startbildschirm_wie_zuvor_test.dart',
  '$_abnahmeOrdner/sentry_ap2_fangstellen_melden_test.dart',
  '$_abnahmeOrdner/sentry_ap2_internet_berechtigung_test.dart',
  '$_abnahmeOrdner/sentry_ap2_kein_test_startet_sentry_test.dart',
  '$_abnahmeOrdner/sentry_ap4_ohne_sitzungen_und_geraete_id_test.dart',
];

/// Wörtliche Anfänge bzw. Kennzeichen der Testnamen in den acht Dateien vor
/// AP7. Steht einer davon im Testnamen einer anderen Abnahme-Datei, lebt der
/// frühere Test dort unter anderem Dateinamen weiter.
const List<String> _fehlerberichteTestNamensStemmeVorAp7 = [
  // sentry_ap1_einbindung_und_schluessel_test.dart
  'pubspec.yaml bindet sentry_flutter direkt ein',
  'DSN und Umgebung kommen nur aus String.fromEnvironment',
  'Quellcode enthält keinen Schlüssel und keine Sentry-Adresse',
  'fehlerberichteAktiv entscheidet ohne Start über die Aktivierung',
  // sentry_ap1_datenschutz_optionen_test.dart
  'konfiguriereSentryOptions setzt environment aus dem Bau',
  'beforeBreadcrumb lässt nur Navigation sowie error/fatal durch',
  // sentry_ap1_start_ohne_schluessel_test.dart
  'Ohne Schlüssel startet die App über main() direkt in die Charaktererstellung',
  // sentry_ap1_startbildschirm_wie_zuvor_test.dart
  'Ohne Schlüssel erscheinen Charaktererstellung und Begrüßung wie zuvor',
  // sentry_ap2_fangstellen_melden_test.dart
  'Kind spielt auf einem Gerät, dessen Speicher nicht beschreibbar ist',
  'Kind spielt auf einem Gerät ohne Sprachausgabe und ohne Audio',
  // sentry_ap2_internet_berechtigung_test.dart
  'Das Release-APK (falls ein Bau vorliegt) enthält INTERNET',
  // sentry_ap2_kein_test_startet_sentry_test.dart
  'Keine Datei unter test/ ruft die Sentry-Initialisierung auf',
  // sentry_ap4_ohne_sitzungen_und_geraete_id_test.dart
  'enableAutoSessionTracking ist gegen den Paket-Standard abgeschaltet',
  'Ein abgesendeter Fehlerbericht trägt weder Nutzer noch Kennung',
  'README beschreibt Fehlerberichte ohne Widerspruch',
];

/// Die aktuellen Funktionen der Fehlerberichte – nach den Akzeptanzkriterien
/// der früheren Issues (Sentry AP1 AK1–AK4, AP2 AK6–AK8, Fehlerberichte AP4
/// AK7–AK9). Jede Funktion muss von genau einer Kopfkommentar-Zeile in
/// `test/abnahme/fehlerberichte_test.dart` abgedeckt sein.
const List<_Funktion> _fehlerberichteFunktionen = [
  (
    funktion: 'Einbindung von sentry_flutter und Bau-Variablen ohne Schlüssel '
        'im Code (Sentry AP1 AK1)',
    wortgruppen: [
      ['sentry_flutter'],
      ['bau-variablen'],
      ['string.fromenvironment'],
      ['kein schlüssel'],
    ],
  ),
  (
    funktion: 'fehlerberichteAktiv und Start mit Platzhalter '
        '{fehlerberichte.dsn} (Sentry AP1 AK2)',
    wortgruppen: [
      ['fehlerberichteaktiv'],
      ['platzhalter'],
      ['{fehlerberichte.dsn}'],
    ],
  ),
  (
    funktion: 'Echter Start ohne Schlüssel auf 1280×800 mit Charaktererstellung, '
        'Begrüßung, Neustart und meldeFehler (Sentry AP1 AK3)',
    wortgruppen: [
      ['ohne schlüssel'],
      ['1280×800'],
      ['neustart'],
      ['meldefehler'],
    ],
  ),
  (
    funktion: 'Echter Start ohne Schlüssel auf 1920×1200 (Sentry AP1 AK3)',
    wortgruppen: [
      ['ohne schlüssel'],
      ['1920×1200'],
      ['charaktererstellung'],
      ['begrüßung'],
    ],
  ),
  (
    funktion: 'Datenschutz-Optionen ohne Replay, Feedback und '
        'Interaktions-Breadcrumbs (Sentry AP1 AK4, AP4 AK8)',
    wortgruppen: [
      ['datenschutz-optionen'],
      ['senddefaultpii'],
      ['session replay'],
      ['nutzerfeedback'],
    ],
  ),
  (
    funktion: 'Breadcrumb-Filter: nur Navigation sowie error- und fatal-Fehler '
        '(Sentry AP1 AK4)',
    wortgruppen: [
      ['breadcrumb-filter'],
      ['navigation'],
      ['error-'],
      ['fatal'],
    ],
  ),
  (
    funktion: 'Fangstellen unter lib/ melden über meldeFehler oder reichen '
        'weiter (Sentry AP2 AK6)',
    wortgruppen: [
      ['fangstellen'],
      ['meldefehler'],
      ['captureexception'],
      ['catch'],
    ],
  ),
  (
    funktion: 'Gespielter Ablauf bei nicht beschreibbarem Speicher (Sentry AP2 '
        'AK6)',
    wortgruppen: [
      ['nicht beschreibbarem speicher'],
      ['ohne absturz'],
    ],
  ),
  (
    funktion: 'Gespielter Ablauf ohne Sprachausgabe und ohne Audio (Sentry AP2 '
        'AK6)',
    wortgruppen: [
      ['ohne sprachausgabe'],
      ['ohne audio'],
      ['ohne absturz'],
    ],
  ),
  (
    funktion: 'INTERNET als einzige Berechtigung in Android-Manifesten und '
        'Release-APK (Sentry AP2 AK7)',
    wortgruppen: [
      ['internet'],
      ['berechtigung'],
      ['release-apk'],
    ],
  ),
  (
    funktion: 'Kein Test initialisiert Sentry (Sentry AP2 AK8)',
    wortgruppen: [
      ['kein test initialisiert sentry'],
      ['bau-option'],
    ],
  ),
  (
    funktion: 'Sitzungsverfolgung aus, einzige Initialisierung mit appRunner '
        'und keine native Android-Aktivierung (AP1 AK1/AK4, AP4 AK7)',
    wortgruppen: [
      ['sitzungsverfolgung'],
      ['enableautosessiontracking'],
      ['apprunner'],
      ['android'],
    ],
  ),
  (
    funktion: 'Keine Nutzer-, Geräte- oder Installations-Kennung im '
        'Fehlerbericht und im Quellcode (Fehlerberichte AP4 AK8)',
    wortgruppen: [
      ['nutzer-'],
      ['geräte-'],
      ['installations-kennung'],
      ['gegenprobe'],
    ],
  ),
  (
    funktion: 'README-Beschreibung der Fehlerberichte ohne Widerspruch '
        '(Fehlerberichte AP4 AK9)',
    wortgruppen: [
      ['readme'],
      ['widerspruchsfrei'],
      ['sitzungsverfolgung'],
      ['kennung'],
    ],
  ),
];

// ---- AP8: Laufzeiten im README und keine Unit-Tests in REGRESSION.md -------

/// README im Projektwurzelverzeichnis (Anforderung 10, AK24).
const String _readmeDatei = 'README.md';

/// Pflicht-Überschrift des Laufzeiten-Abschnitts im README (AK24).
const String _laufzeitenAbschnitt = 'Laufzeiten der Testsuite';

/// Die beiden in AK24 verlangten Testbefehle.
const String _befehlNormal = 'flutter test --exclude-tags $_tag';
const String _befehlLangsam = 'flutter test --tags $_tag';

/// Prüft AK24 auf einem README-Text:
/// - Genau eine Markdown-Überschrift „Laufzeiten der Testsuite“ (nicht bloß im
///   Fließtext erwähnt, Codeblöcke ignoriert).
/// - Keine offenen Platzhalter (`TBD`, `TODO`, `ausstehend`, `noch zu messen`,
///   `--:--`, `xx:xx`, `??:??`).
/// - Beide Befehle (`flutter test --exclude-tags langsam` und
///   `flutter test --tags langsam`) stehen im Abschnitt mit je mindestens einer
///   eigenen Messzeile (Tabellenzeile oder Zeitpaar) mit gültiger gemessener
///   Dauer (> 0 s, keine bloße Zielvorgabe wie `< 30 min`, keine ungültigen
///   Sekunden >= 60) und einem gültigen Kalenderdatum (`YYYY-MM-DD` oder
///   `DD.MM.YYYY`).
/// - Mehrere Angaben für denselben Befehl (z. B. Tabelle und Zeitpaar)
///   widersprechen einander nicht.
List<String> _readmeLaufzeitenBefunde(String readmeText) {
  final abschnitte = _markdownAbschnitte(readmeText, _laufzeitenAbschnitt);
  if (abschnitte.isEmpty) {
    return [
      '$_readmeDatei enthält keinen Abschnitt „$_laufzeitenAbschnitt“ '
      '(als Markdown-Überschrift); eine bloße Erwähnung im Fließtext genügt '
      'nicht.',
    ];
  }
  if (abschnitte.length > 1) {
    final zeilen = abschnitte.map((a) => 'Zeile ${a.zeile}').join(', ');
    return [
      '$_readmeDatei enthält den Abschnitt „$_laufzeitenAbschnitt“ mehrfach '
      '($zeilen) – erwartet ist genau ein Abschnitt.',
    ];
  }

  final abschnitt = abschnitte.single;
  final befunde = <String>[];
  final platzhalter = RegExp(
    r'(\b(?:tbd|todo|ausstehend|noch\s+zu\s+messen)\b|--:--|xx:xx|\?\?:\?\?)',
    caseSensitive: false,
  );
  final inhalt = abschnitt.inhalt;

  // Codeblöcke innerhalb des Abschnitts ausblenden.
  final sichtbar = <({int zeile, String text})>[];
  var inCodeBlock = false;
  for (final z in inhalt) {
    final trim = z.text.trim();
    if (trim.startsWith('```') || trim.startsWith('~~~')) {
      inCodeBlock = !inCodeBlock;
      continue;
    }
    if (inCodeBlock) continue;
    sichtbar.add(z);
    final treffer = platzhalter.firstMatch(z.text);
    if (treffer != null) {
      befunde.add(
        '$_readmeDatei:${z.zeile}: Abschnitt „$_laufzeitenAbschnitt“ enthält '
        'den Platzhalter „${treffer.group(0)}“ statt gemessener Laufzeiten.',
      );
    }
  }

  for (final befehl in const [_befehlNormal, _befehlLangsam]) {
    final anderer = befehl == _befehlNormal ? _befehlLangsam : _befehlNormal;
    final befehlMuster = _befehlRegExp(befehl);
    final andererMuster = _befehlRegExp(anderer);

    final gefundeneDauern = <({int zeile, Duration dauer})>[];
    var hatDatumFuerBefehl = false;
    var strukturierteZeilen = 0;

    for (var i = 0; i < sichtbar.length; i++) {
      final zeile = sichtbar[i];
      final text = zeile.text;
      if (!befehlMuster.hasMatch(text)) continue;
      // Eine Prosazeile, die beide Befehle zugleich nennt (z. B. Einleitung),
      // ist keine einzelne Messzeile.
      if (andererMuster.hasMatch(text)) continue;

      final istTabelle = _istTabellenZeile(text);
      if (istTabelle) {
        if (_istTabellenTrennZeile(text)) continue;
        if (i + 1 < sichtbar.length &&
            _istTabellenTrennZeile(sichtbar[i + 1].text)) {
          continue;
        }
      }

      final istStrukturiert =
          istTabelle ||
          text.contains('→') ||
          RegExp(r'^\s*(?:[-*+]|\d+\.)\s+').hasMatch(text);
      if (!istStrukturiert) continue;

      strukturierteZeilen++;
      final messText = istTabelle
          ? _tabellenMessText(text, befehlMuster)
          : _nachBefehlText(text, befehlMuster);

      if (RegExp(r'\boffen\b', caseSensitive: false).hasMatch(messText)) {
        befunde.add(
          '$_readmeDatei:${zeile.zeile}: Eintrag für `$befehl` enthält noch '
          '„offen“ statt einer gemessenen Laufzeit.',
        );
      }

      final ergebnis = _gemesseneDauern(messText);
      for (final fehler in ergebnis.fehler) {
        befunde.add('$_readmeDatei:${zeile.zeile}: `$befehl` – $fehler');
      }
      if (ergebnis.dauern.isEmpty) {
        befunde.add(
          '$_readmeDatei:${zeile.zeile}: Eintrag für `$befehl` nennt keine '
          'gemessene Laufzeit (bloße Zielwerte wie „< 30 min“ zählen nicht).',
        );
      } else {
        final eindeutig = ergebnis.dauern.toSet();
        if (eindeutig.length > 1) {
          befunde.add(
            '$_readmeDatei:${zeile.zeile}: Eintrag für `$befehl` nennt '
            'widersprüchliche Zeitangaben in derselben Zeile '
            '(${eindeutig.map(_dauerKurz).join(' vs. ')}).',
          );
        }
        gefundeneDauern.add((zeile: zeile.zeile, dauer: eindeutig.first));
      }

      final datumErgebnis = _pruefeDatumInZeile(text);
      for (final fehler in datumErgebnis.fehler) {
        befunde.add('$_readmeDatei:${zeile.zeile}: `$befehl` – $fehler');
      }
      if (datumErgebnis.hatGueltigesDatum) {
        hatDatumFuerBefehl = true;
      }
    }

    if (strukturierteZeilen == 0) {
      befunde.add(
        'Abschnitt „$_laufzeitenAbschnitt“ in $_readmeDatei enthält keinen '
        'Laufzeit-Eintrag (Tabellenzeile oder Zeitpaar) für `$befehl`.',
      );
      continue;
    }

    if (gefundeneDauern.isNotEmpty) {
      final werte = {for (final d in gefundeneDauern) d.dauer};
      if (werte.length > 1) {
        final beschreibung = gefundeneDauern
            .map((d) => 'Zeile ${d.zeile}: ${_dauerKurz(d.dauer)}')
            .join(', ');
        befunde.add(
          'Abschnitt „$_laufzeitenAbschnitt“ in $_readmeDatei nennt '
          'widersprüchliche Laufzeiten für `$befehl` ($beschreibung).',
        );
      }
      if (!hatDatumFuerBefehl) {
        befunde.add(
          'Abschnitt „$_laufzeitenAbschnitt“ in $_readmeDatei nennt kein '
          'gültiges Messdatum (YYYY-MM-DD oder DD.MM.YYYY) beim Eintrag für '
          '`$befehl`.',
        );
      }
    }
  }

  return befunde;
}

/// Findet alle Markdown-Abschnitte mit exakt der Überschrift [titel] (ignoriert
/// Codeblöcke). Jeder Abschnitt reicht bis zur nächsten Überschrift gleicher
/// oder höherer Ebene.
List<({int zeile, int ebene, List<({int zeile, String text})> inhalt})>
_markdownAbschnitte(String text, String titel) {
  final zeilen = text.split(RegExp(r'\r?\n'));
  final ueberschrift = RegExp(r'^(#{1,6})\s+(.+?)\s*#*\s*$');
  final ergebnis =
      <({int zeile, int ebene, List<({int zeile, String text})> inhalt})>[];
  var inCodeBlock = false;

  for (var i = 0; i < zeilen.length; i++) {
    final trim = zeilen[i].trim();
    if (trim.startsWith('```') || trim.startsWith('~~~')) {
      inCodeBlock = !inCodeBlock;
      continue;
    }
    if (inCodeBlock) continue;
    final treffer = ueberschrift.firstMatch(zeilen[i]);
    if (treffer == null || treffer.group(2)!.trim() != titel) continue;

    final ebene = treffer.group(1)!.length;
    final inhalt = <({int zeile, String text})>[];
    var innerCode = false;
    for (var j = i + 1; j < zeilen.length; j++) {
      final innerTrim = zeilen[j].trim();
      if (innerTrim.startsWith('```') || innerTrim.startsWith('~~~')) {
        innerCode = !innerCode;
        inhalt.add((zeile: j + 1, text: zeilen[j]));
        continue;
      }
      if (!innerCode) {
        final naechste = ueberschrift.firstMatch(zeilen[j]);
        if (naechste != null && naechste.group(1)!.length <= ebene) break;
      }
      inhalt.add((zeile: j + 1, text: zeilen[j]));
    }
    ergebnis.add((zeile: i + 1, ebene: ebene, inhalt: inhalt));
  }
  return ergebnis;
}

/// Exaktes Wort-/Trennzeichen-Muster für einen Befehl im Markdown-Text.
RegExp _befehlRegExp(String befehl) => RegExp(
  '(^|[`"\'\\s(])${RegExp.escape(befehl)}([`"\'\\s),.:;|]|\$)',
);

/// Beginnt und endet eine Zeile wie eine Markdown-Tabellenzeile?
bool _istTabellenZeile(String zeile) =>
    RegExp(r'^\s*\|.+\|\s*$').hasMatch(zeile);

/// Ist eine Markdown-Tabellenzeile eine Trennzeile (`| --- | --- |`)?
bool _istTabellenTrennZeile(String zeile) =>
    RegExp(r'^\s*\|(?:\s*:?-+:?\s*\|)+\s*$').hasMatch(zeile);

/// Zerlegt eine Markdown-Tabellenzeile in ihre getrimmten Zellen.
List<String> _tabellenZellen(String zeile) {
  final trim = zeile.trim();
  final innen = trim.substring(1, trim.length - 1);
  return [for (final zelle in innen.split('|')) zelle.trim()];
}

/// Liefert für eine Tabellenzeile den Text aller Zellen außer der Befehlsspalte
/// und außer reinen Zielwert-Spalten (`< 30 min`, `unter 40 min`, …).
String _tabellenMessText(String zeile, RegExp befehlMuster) {
  final zielZelle = RegExp(
    r'^(?:<|<=|≤|>|>=|≥|\b(?:unter|über|höchstens|maximal)\b)',
    caseSensitive: false,
  );
  final teile = <String>[];
  for (final zelle in _tabellenZellen(zeile)) {
    if (befehlMuster.hasMatch(zelle)) continue;
    if (zielZelle.hasMatch(zelle)) continue;
    teile.add(zelle);
  }
  return teile.join(' | ');
}

/// Liefert den Text nach dem Befehl in einer nicht-tabellarischen Zeile.
String _nachBefehlText(String zeile, RegExp befehlMuster) {
  final treffer = befehlMuster.firstMatch(zeile);
  if (treffer == null) return '';
  return zeile.substring(treffer.end);
}

/// Extrahiert gemessene Dauern aus [text] und ignoriert Zielwert-Angaben
/// (`< 30 min`, `unter 40 min`, …) sowie Uhrzeiten (`12:30 Uhr`). Meldet
/// ungültige Zeitangaben (Sekunden/Minuten >= 60 oder Dauer 0).
({List<Duration> dauern, List<String> fehler}) _gemesseneDauern(String text) {
  // Inline-Zielwert-Phrasen entfernen, damit sie nie als Messung zählen.
  final bereinigt = text.replaceAll(
    RegExp(
      r'(?:<|<=|≤|>|>=|≥|\b(?:unter|über|höchstens|maximal)\s+)'
      r'\s*\d+(?:[.,:]\d+)?\s*'
      r'(?:h|std\.?|stunden?|min\.?|minuten?|sek\.?|sekunden?|s)(?![a-zäöüß])',
      caseSensitive: false,
    ),
    ' ',
  );

  final dauern = <Duration>[];
  final fehler = <String>[];

  // 1. Doppelpunkt-Notation: H:MM:SS oder MM:SS (optional mit Einheit).
  final doppelpunkt = RegExp(
    r'(?<![\d:])(\d{1,2}):(\d{2})(?::(\d{2}))?(?:\s*(min\.?|minuten?|m|sek\.?|sekunden?|s|h|std\.?|stunden?|uhr|utc)(?![a-zäöüß]))?(?![\d:])',
    caseSensitive: false,
  );
  var rest = bereinigt.replaceAllMapped(doppelpunkt, (m) {
    final einheit = (m.group(4) ?? '').toLowerCase();
    if (einheit == 'uhr' || einheit == 'utc') return ' ';
    final a = int.parse(m.group(1)!);
    final b = int.parse(m.group(2)!);
    final c = m.group(3) == null ? null : int.parse(m.group(3)!);
    Duration dauer;
    if (c != null) {
      if (b >= 60 || c >= 60) {
        fehler.add('ungültige Zeitangabe „${m.group(0)!.trim()}“');
        return ' ';
      }
      dauer = Duration(hours: a, minutes: b, seconds: c);
    } else if (einheit.startsWith('h') || einheit.startsWith('st')) {
      if (b >= 60) {
        fehler.add('ungültige Zeitangabe „${m.group(0)!.trim()}“');
        return ' ';
      }
      dauer = Duration(hours: a, minutes: b);
    } else {
      if (b >= 60) {
        fehler.add('ungültige Zeitangabe „${m.group(0)!.trim()}“');
        return ' ';
      }
      dauer = Duration(minutes: a, seconds: b);
    }
    if (dauer <= Duration.zero) {
      fehler.add('gemessene Zeit ist 0 („${m.group(0)!.trim()}“)');
    } else {
      dauern.add(dauer);
    }
    return ' ';
  });

  // 2. Kombinierte Wort-Notation: „12 Minuten 28 Sekunden“ / „2 min 10 s“.
  final kombiniert = RegExp(
    r'(?<!\d)(\d+)\s*(?:min\.?|minuten?)\s*(?:und\s*)?(\d+)\s*(?:sek\.?|sekunden?|s)(?![a-zäöüß])',
    caseSensitive: false,
  );
  rest = rest.replaceAllMapped(kombiniert, (m) {
    final min = int.parse(m.group(1)!);
    final sek = int.parse(m.group(2)!);
    if (sek >= 60) {
      fehler.add('ungültige Zeitangabe „${m.group(0)!.trim()}“');
      return ' ';
    }
    final dauer = Duration(minutes: min, seconds: sek);
    if (dauer <= Duration.zero) {
      fehler.add('gemessene Zeit ist 0 („${m.group(0)!.trim()}“)');
    } else {
      dauern.add(dauer);
    }
    return ' ';
  });

  // 3. Alleinstehende Minuten („12,5 min“, „2 Minuten“).
  final nurMinuten = RegExp(
    r'(?<!\d)(\d+)(?:[.,](\d+))?\s*(?:min\.?|minuten?)(?![a-zäöüß])',
    caseSensitive: false,
  );
  rest = rest.replaceAllMapped(nurMinuten, (m) {
    final ganz = int.parse(m.group(1)!);
    final nachkomma = m.group(2);
    final wert =
        nachkomma == null ? ganz.toDouble() : double.parse('$ganz.$nachkomma');
    final dauer = Duration(seconds: (wert * 60).round());
    if (dauer <= Duration.zero) {
      fehler.add('gemessene Zeit ist 0 („${m.group(0)!.trim()}“)');
    } else {
      dauern.add(dauer);
    }
    return ' ';
  });

  // 4. Alleinstehende Sekunden („130 s“, „45 Sekunden“).
  final nurSekunden = RegExp(
    r'(?<!\d)(\d+)\s*(?:sek\.?|sekunden?|s)(?![a-zäöüß])',
    caseSensitive: false,
  );
  for (final m in nurSekunden.allMatches(rest)) {
    final sek = int.parse(m.group(1)!);
    final dauer = Duration(seconds: sek);
    if (dauer <= Duration.zero) {
      fehler.add('gemessene Zeit ist 0 („${m.group(0)!.trim()}“)');
    } else {
      dauern.add(dauer);
    }
  }

  return (dauern: dauern, fehler: fehler);
}

/// Formatiert eine Dauer lesbar als `MM:SS min`.
String _dauerKurz(Duration dauer) {
  final min = dauer.inMinutes;
  final sek = (dauer.inSeconds % 60).toString().padLeft(2, '0');
  return '$min:$sek min';
}

/// Prüft, ob [zeile] ein gültiges Kalenderdatum (`YYYY-MM-DD` oder
/// `DD.MM.YYYY`) enthält, und meldet syntaktisch passende aber unmögliche
/// Daten (z. B. `2026-02-30`).
({bool hatGueltigesDatum, List<String> fehler}) _pruefeDatumInZeile(
  String zeile,
) {
  var gueltig = false;
  final fehler = <String>[];

  bool kalenderGueltig(int jahr, int monat, int tag) {
    if (jahr < 2020 || monat < 1 || monat > 12 || tag < 1 || tag > 31) {
      return false;
    }
    final dt = DateTime(jahr, monat, tag);
    return dt.year == jahr && dt.month == monat && dt.day == tag;
  }

  for (final m in RegExp(r'\b(\d{4})-(\d{2})-(\d{2})\b').allMatches(zeile)) {
    final j = int.parse(m.group(1)!);
    final mo = int.parse(m.group(2)!);
    final t = int.parse(m.group(3)!);
    if (kalenderGueltig(j, mo, t)) {
      gueltig = true;
    } else {
      fehler.add('ungültiges Messdatum „${m.group(0)}“');
    }
  }

  for (final m in RegExp(r'\b(\d{2})\.(\d{2})\.(\d{4})\b').allMatches(zeile)) {
    final t = int.parse(m.group(1)!);
    final mo = int.parse(m.group(2)!);
    final j = int.parse(m.group(3)!);
    if (kalenderGueltig(j, mo, t)) {
      gueltig = true;
    } else {
      fehler.add('ungültiges Messdatum „${m.group(0)}“');
    }
  }

  return (hatGueltigesDatum: gueltig, fehler: fehler);
}

/// Prüft AK27 auf dem Inhalt von `test/REGRESSION.md`:
/// - Keine Unit-Test-Datei (unter `test/unit/`, direkt unter `test/` wie
///   `test/fehlerberichte_test.dart`, oder als bloßer Dateiname einer
///   Unit-Test-Datei) steht als entfernt in irgendeiner Tabelle oder
///   Aufzählungszeile des gesamten Dokuments.
/// - Alle Tabellenzeilen im gesamten Dokument nennen ausschließlich Pfade unter
///   `test/abnahme/` (ohne `..`-Ausbruch); ist [projektPfad] gesetzt, ist jede
///   gelistete Datei auch wirklich entfernt.
/// - Reine Fließtext-Hinweise (wie „die Unit-Tests in
///   `test/fehlerberichte_test.dart` bleiben unverändert“) bleiben erlaubt.
List<String> _keineUnitTestInRegressionBefunde(
  String text, {
  required List<String> unitDateien,
  String? projektPfad,
}) {
  final unitPfade = {for (final p in unitDateien) _pfadNormalisieren(p)};
  final unitBasisnamen = {
    for (final p in unitDateien) _pfadNormalisieren(p).split('/').last,
  };

  final zeilen = text.split(RegExp(r'\r?\n'));
  final befunde = <String>[];
  final aufzaehlungDart = RegExp(
    r'''^\s*(?:[-*+]|\d+\.)\s+[`"']?([^\s`"'(→:,]+\.dart)[`"']?(?:[\s(→:,]|$)''',
  );

  var inCodeBlock = false;
  var tabellenZeilen = 0;

  for (var i = 0; i < zeilen.length; i++) {
    final zeile = zeilen[i];
    final trim = zeile.trim();
    if (trim.startsWith('```') || trim.startsWith('~~~')) {
      inCodeBlock = !inCodeBlock;
      continue;
    }
    if (inCodeBlock) continue;

    final zeilenNr = i + 1;

    // 1. Alle Markdown-Tabellen im gesamten Dokument prüfen (unabhängig vom
    //    Abschnitt und unabhängig von Backticks).
    if (_istTabellenZeile(zeile)) {
      if (_istTabellenTrennZeile(zeile)) continue;
      if (i + 1 < zeilen.length && _istTabellenTrennZeile(zeilen[i + 1])) {
        continue;
      }

      tabellenZeilen++;
      final zellen = _tabellenZellen(zeile);
      final linksRoh = zellen.isEmpty ? '' : zellen.first;
      final links = _ohneCodeHuelle(linksRoh);
      final norm = _pfadNormalisieren(links);

      if (_istUnitTestPfad(links, unitPfade, unitBasisnamen)) {
        befunde.add(
          'Zeile $zeilenNr: Unit-Test-Datei „$links“ ist in der Tabelle als '
          'entfernt gelistet – Unit-Tests bleiben unverändert vollständig.',
        );
      } else if (links.contains('..') ||
          !norm.startsWith('$_abnahmeOrdner/') ||
          !norm.endsWith('.dart')) {
        befunde.add(
          'Zeile $zeilenNr: „$links“ liegt nicht unter $_abnahmeOrdner/ – '
          '$_regressionDatei darf nur entfernte Abnahmetest-Dateien listen.',
        );
      } else if (projektPfad != null &&
          File('$projektPfad/$norm').existsSync()) {
        befunde.add(
          'Zeile $zeilenNr: „$norm“ ist in $_regressionDatei als entfernt '
          'gelistet, liegt aber noch im Branch.',
        );
      }
      continue;
    }

    // 2. Aufzählungszeilen der Form `- \`<datei>.dart\` ...` prüfen.
    final punkt = aufzaehlungDart.firstMatch(zeile);
    if (punkt != null) {
      final pfad = _ohneCodeHuelle(punkt.group(1)!);
      final norm = _pfadNormalisieren(pfad);
      if (_istUnitTestPfad(pfad, unitPfade, unitBasisnamen)) {
        befunde.add(
          'Zeile $zeilenNr: Aufzählungszeile nennt Unit-Test-Datei „$pfad“ '
          'als entfernt – Unit-Tests bleiben unverändert vollständig.',
        );
      } else if (pfad.contains('/') &&
          (pfad.contains('..') || !norm.startsWith('$_abnahmeOrdner/'))) {
        befunde.add(
          'Zeile $zeilenNr: Aufzählungszeile nennt „$pfad“ außerhalb von '
          '$_abnahmeOrdner/.',
        );
      }
    }
  }

  if (tabellenZeilen == 0) {
    befunde.add(
      '$_regressionDatei enthält keine Tabellenzeilen mit entfernten '
      'Testdateien.',
    );
  }

  return befunde;
}

/// Entfernt umschließende Backticks oder Anführungszeichen um einen Pfad.
String _ohneCodeHuelle(String text) {
  var wert = text.trim();
  while (wert.length >= 2 &&
      ((wert.startsWith('`') && wert.endsWith('`')) ||
          (wert.startsWith('"') && wert.endsWith('"')) ||
          (wert.startsWith("'") && wert.endsWith("'")))) {
    wert = wert.substring(1, wert.length - 1).trim();
  }
  return wert;
}

/// Normalisiert einen relativen Pfad sicher (auch bei führendem `..`).
String _pfadNormalisieren(String pfad) {
  final stapel = <String>[];
  for (final teil in pfad.replaceAll('\\', '/').split('/')) {
    if (teil.isEmpty || teil == '.') continue;
    if (teil == '..') {
      if (stapel.isNotEmpty && stapel.last != '..') {
        stapel.removeLast();
      } else {
        stapel.add('..');
      }
      continue;
    }
    stapel.add(teil);
  }
  return stapel.join('/');
}

/// Erkennt, ob [pfad] eine Unit-Test-Datei bezeichnet: unter `test/unit/`,
/// direkt unter `test/` (wie `test/fehlerberichte_test.dart`), ein bekannter
/// Unit-Test-Pfad oder (ohne Ordnerangabe) der Dateiname einer Unit-Test-Datei.
bool _istUnitTestPfad(
  String pfad,
  Set<String> unitPfade,
  Set<String> unitBasisnamen,
) {
  final norm = _pfadNormalisieren(_ohneCodeHuelle(pfad));
  if (norm.isEmpty) return false;
  if (norm.startsWith('$_unitOrdner/') ||
      norm == _unitOrdner ||
      norm.contains('/unit/') ||
      norm.startsWith('unit/')) {
    return true;
  }
  if (norm.startsWith('test/') &&
      !norm.substring('test/'.length).contains('/') &&
      norm.endsWith('.dart')) {
    return true;
  }
  if (unitPfade.contains(norm)) return true;
  if (!norm.contains('/') && unitBasisnamen.contains(norm)) return true;
  return false;
}
