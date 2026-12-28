import 'dart:convert' show latin1;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'sentry_kit.dart' show ohneKommentare;

/// Abnahme „Release-Signing aus Secret: Factory signiert statt Debug-Schlüssel
/// des Runners“ (Issue 102), Arbeitspaket AP1 „Release-Build von
/// Debug-Signierung befreien“.
///
/// Die Kriterien von AP1 betreffen allein die Android-Build-Konfiguration –
/// in der App gibt sich nichts zu bedienen, deshalb keine Bildschirmfotos.
/// Diese Datei liest nur Dateien und startet keine App:
///
/// - **AK2** [test]: „Der release-Block der Gradle-Datei des Android-Teils
///   enthält keine `signingConfig`, insbesondere keinen Verweis auf
///   `signingConfigs.debug`.“
/// - **AK3** [test]: „Im Repo liegt keine Keystore-Datei (.jks, .keystore,
///   .p12) und keine Datei mit Signier-Geheimnissen (z. B. key.properties);
///   die Gradle-Dateien laden keine Signier-Geheimnisse.“
///
/// Prinzip: Befunde werden erst nach dem Entfernen der Kommentare (`//` und
/// `/* … */`, Zeichenketten bleiben) geprüft, damit Hinweise wie „Signierung
/// durch die Factory“ im release-Block nicht fälschlich zählen. Sowohl
/// `build.gradle` (Groovy: `signingConfig signingConfigs.debug`) als auch
/// `build.gradle.kts` (Kotlin: `signingConfig = signingConfigs.getByName("debug")`)
/// werden erkannt. Die Keystore-Suche meint das Repo ohne `build/` (Annahme
/// der Spezifikation); Werkzeug-Caches (`.dart_tool/`, `.git/`, `.gradle/`,
/// `.kotlin/`) gehören so wenig zum Repo wie die vom SDK verwalteten
/// Debug-Keystores außerhalb des Projekts.
///
/// Kein Scan nimmt `.dart`-Dateien auf – diese Datei trifft sich nicht selbst.
void main() {
  group(
    'AK2: Der release-Block der Gradle-Datei des Android-Teils enthält keine '
    'signingConfig',
    () {
      test('AK2: Der release-Block der Gradle-Datei des Android-Teils enthält '
          'keine signingConfig, insbesondere keinen Verweis auf '
          'signingConfigs.debug (Issue „Release-Signing aus Secret“, AP1)', () {
        // Die Gradle-Datei des App-Moduls muss liegen – dort steht der
        // release-Typ; sonst prüfte der Test ins Leere.
        const appModul = [
          'android/app/build.gradle.kts',
          'android/app/build.gradle',
        ];
        final gradleDateien = _gradleDateien();
        final pfade = gradleDateien.map(_relativ).toList();
        expect(
          pfade,
          anyElement(isIn(appModul)),
          reason:
              'Die Gradle-Datei des App-Moduls (${appModul.join(' oder ')}) '
              'muss im Repo liegen – nur dort lässt sich der release-Typ '
              'prüfen (gefunden: $pfade).',
        );

        // Jeder release-Block in jeder Gradle-Datei des Android-Teils –
        // verschachtelte Blöcke zählen mit – und die Punktschreibweise
        // (Groovy `android.buildTypes.release.signingConfig = …`).
        final befunde = <String>[];
        var releaseBloecke = 0;
        for (final datei in gradleDateien) {
          final text = _kommentarfrei(datei);
          for (final block in _releaseBloecke(text)) {
            releaseBloecke++;
            final verweis = RegExp(
              'signingConfig',
              caseSensitive: false,
            ).firstMatch(block);
            if (verweis != null) {
              befunde.add(
                '${_relativ(datei)}: release-Block enthält '
                '„${_zeileMit(block, verweis.start)}“',
              );
            }
          }
          final punkt = _punktschreibweise.firstMatch(text);
          if (punkt != null) {
            befunde.add('${_relativ(datei)}: ${_zeileMit(text, punkt.start)}');
          }
        }
        if (releaseBloecke == 0) {
          stdout.writeln(
            'AK2: Keine Gradle-Datei konfiguriert einen release-Block – der '
            'Release-Typ hat damit keine Signierung (AGP-Standard).',
          );
        }
        expect(
          befunde,
          isEmpty,
          reason:
              'Der release-Typ ist noch signiert – die Release-APK '
              'dürfe keinen Debug-Schlüssel enthalten; die Signierung '
              'übernimmt die Factory erst beim Ausliefern:\n'
              '${befunde.join('\n')}',
        );
      });

      test('AK2 Selbstprüfung: Die release-Block-Suche sieht den Debug-Verweis '
          'der Flutter-Vorlage (Kotlin, Groovy, getByName) – einen reinen '
          'Kommentar im release-Block aber nicht', () {
        const vorlagen = <String>[
          // Kotlin-DSL-Vorlage von Flutter.
          '''
android {
    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}
''',
          // Groovy-Vorlage von Flutter.
          '''
android {
    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig signingConfigs.debug
        }
    }
}
''',
          // Der release-Typ per Name als Zeichenkette (Kotlin-DSL).
          'buildTypes { getByName("release") { signingConfig = '
              'signingConfigs.getByName("debug") } }',
        ];
        for (final vorlage in vorlagen) {
          final bloecke = _releaseBloecke(ohneKommentare(vorlage));
          expect(
            bloecke,
            hasLength(1),
            reason:
                'Die Suche findet genau einen release-Block in der '
                'Vorlage:\n$vorlage',
          );
          expect(
            bloecke.single,
            contains('signingConfig'),
            reason:
                'Der Debug-Verweis der Vorlage steht im release-Block – '
                'die Suche muss ihn sehen (AK2):\n$vorlage',
          );
          expect(
            bloecke.single,
            contains('signingConfigs'),
            reason:
                'Der Verweis auf signingConfigs.debug steht im '
                'release-Block (AK2):\n$vorlage',
          );
        }

        // Der heutige Stand: nur ein Kommentar im release-Block. Er nennt
        // die Worte Signierung und signingConfigs.debug – ohne Kommentar
        // wäre das ein falscher Treffer.
        const nurKommentar = '''
buildTypes {
    release {
        // Bewusst ohne Signierung: Die Factory signiert (deploy.signieren),
        // nicht signingConfigs.debug im Release-Build.
    }
}
''';
        final bloecke = _releaseBloecke(ohneKommentare(nurKommentar));
        expect(
          bloecke,
          hasLength(1),
          reason:
              'Der release-Block wird auch gefunden, wenn er nur einen '
              'Kommentar enthält.',
        );
        expect(
          bloecke.single.trim(),
          isEmpty,
          reason:
              'Ein Kommentar im release-Block ist keine '
              'Signierungskonfiguration (AK2).',
        );
        expect(
          _punktschreibweise.hasMatch(ohneKommentare(nurKommentar)),
          isFalse,
          reason: 'Die Punktschreibweise schlägt im Kommentar nicht an.',
        );
      });
    },
  );

  group('AK3: Im Repo liegt kein Keystore und keine Signier-Geheimnisse', () {
    test('AK3: Im Repo liegt keine Keystore-Datei (.jks, .keystore, .p12) '
        '(Issue „Release-Signing aus Secret“, AP1)', () {
      final dateien = _repoDateien();
      _derScanSiehtDasRepo(dateien);

      final keystores = [
        for (final datei in dateien)
          if (_keystoreEndungen.contains(_endung(_basename(datei))))
            _relativ(datei),
      ];
      expect(
        keystores,
        isEmpty,
        reason:
            'Im Repo liegt eine Keystore-Datei – ein Schlüssel gehört '
            'nie ins Repo, die Signierung übernimmt die Factory beim '
            'Ausliefern (AK3): ${keystores.join(', ')}',
      );
    });

    test('AK3: Im Repo liegt keine Datei mit Signier-Geheimnissen wie '
        'key.properties (Issue „Release-Signing aus Secret“, AP1)', () {
      final dateien = _repoDateien();
      _derScanSiehtDasRepo(dateien);

      final befunde = <String>[];
      for (final datei in dateien) {
        final name = _basename(datei).toLowerCase();
        if (name == _geheimnisDatei) {
          befunde.add('${_relativ(datei)}: Datei mit Signier-Geheimnissen');
          continue;
        }
        // Geheimnisse im Schlüssel=Wert-Format: Properties- und
        // Env-Dateien mit den Signier-Schlüsseln von Gradle/Java.
        final endung = _endung(name);
        if (endung == '.properties' || name.endsWith('.env')) {
          final text = latin1.decode(datei.readAsBytesSync());
          for (final treffer in _geheimnisSchluessel.allMatches(text)) {
            befunde.add(
              '${_relativ(datei)}: ${_zeileMit(text, treffer.start)}',
            );
          }
        }
      }
      expect(
        befunde,
        isEmpty,
        reason:
            'Im Repo liegt eine Datei mit Signier-Geheimnissen – die '
            'Signierung läuft factory-seitig mit den Secrets aus dem '
            'Environment, ohne Projektdatei (AK3):\n${befunde.join('\n')}',
      );
    });

    test('AK3: Die Gradle-Dateien laden keine Signier-Geheimnisse (Issue '
        '„Release-Signing aus Secret“, AP1)', () {
      final gradleDateien = _gradleDateien();
      expect(
        gradleDateien,
        isNotEmpty,
        reason:
            'Unter android/ müssen Gradle-Dateien liegen – sonst '
            'prüft der Test ins Leere.',
      );

      final befunde = <String>[];
      for (final datei in gradleDateien) {
        final text = _kommentarfrei(datei);
        for (final verweis in _gradleVerweise.entries) {
          for (final treffer in verweis.value.allMatches(text)) {
            befunde.add(
              '${_relativ(datei)}: ${verweis.key} → '
              '${_zeileMit(text, treffer.start)}',
            );
          }
        }
      }
      expect(
        befunde,
        isEmpty,
        reason:
            'Eine Gradle-Datei lädt Signier-Geheimnisse – der Build '
            'darf weder Keystore noch Passwörter lesen (AK3):\n'
            '${befunde.join('\n')}',
      );
    });
  });
}

/// Verzeichnisse, die nicht zum Repo gehören: Bauausgaben und Werkzeug-Caches.
const _ausgenommen = {'build', '.dart_tool', '.git', '.gradle', '.kotlin'};

/// Endungen von Keystore-Dateien (AK3).
const _keystoreEndungen = {'.jks', '.keystore', '.p12'};

/// Datei, in der Flutter-Projekte üblicherweise ihre Signier-Geheimnisse
/// ablegen (AK3, Beispiel der Spezifikation).
const _geheimnisDatei = 'key.properties';

/// Schlüssel, unter denen Gradle/Java Signier-Geheimnisse ablegen – in einer
/// Properties-Datei (AK3: „Datei mit Signier-Geheimnissen“) oder direkt in
/// einer Gradle-Datei (AK3: „die Gradle-Dateien laden keine
/// Signier-Geheimnisse“).
final _geheimnisSchluessel = RegExp(
  r'''\b(?:storePassword|keyPassword|keyAlias|storeFile)\b''',
  caseSensitive: false,
);

/// Was keine Gradle-Datei enthalten darf: die Signier-Schlüssel, die üblichen
/// Dateien, aus denen sie gelesen werden, und Verweise auf Keystore-Dateien.
final _gradleVerweise = <String, RegExp>{
  'Signier-Schlüssel': _geheimnisSchluessel,
  'key.properties': RegExp(
    _geheimnisDatei.replaceAll('.', r'\.'),
    caseSensitive: false,
  ),
  'keystoreProperties': RegExp(
    r'''\bkeystoreProperties\b''',
    caseSensitive: false,
  ),
  'Keystore-Datei': RegExp(
    r'''\.(?:jks|keystore|p12)\b''',
    caseSensitive: false,
  ),
};

/// Zuweisung an den release-Typ in Punktschreibweise (Groovy):
/// `android.buildTypes.release.signingConfig = …` oder
/// `buildTypes["release"].signingConfig = …` – derselbe Verstoß gegen AK2
/// ohne ausgeschriebenen release-Block.
final _punktschreibweise = RegExp(
  r'''buildTypes\s*(?:\.\s*release|\[\s*["']release["']\s*\])\s*\.\s*signingConfig''',
  caseSensitive: false,
);

/// Projektverzeichnis (enthält pubspec.yaml), von der Arbeitsdirectory aus
/// nach oben gesucht – wie die übrigen Abnahmetests.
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

/// Pfad von [eintrag] relativ zum Projektverzeichnis, mit `/` auch unter
/// Windows.
String _relativ(FileSystemEntity eintrag) {
  final wurzel = _projektVerzeichnis().path;
  final trenner = Platform.pathSeparator;
  var pfad = eintrag.path;
  if (pfad.startsWith('$wurzel$trenner')) {
    pfad = pfad.substring(wurzel.length + 1);
  }
  return pfad.replaceAll(trenner, '/');
}

/// Letzter Pfadteil von [eintrag].
String _basename(FileSystemEntity eintrag) => _relativ(eintrag).split('/').last;

/// Endung von [name] (klein, mit Punkt) – leer ohne Endung; `.gitignore` ist
/// ein Name, keine Endung.
String _endung(String name) {
  final punkt = name.lastIndexOf('.');
  return punkt <= 0 ? '' : name.substring(punkt).toLowerCase();
}

/// Alle Dateien im Repo – ohne Bauausgaben und Werkzeug-Caches
/// ([_ausgenommen]), ohne Symlinken zu folgen, sortiert.
List<File> _repoDateien() {
  final dateien = <File>[];
  void sammeln(Directory verzeichnis) {
    final eintraege = verzeichnis.listSync(followLinks: false)
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final eintrag in eintraege) {
      if (eintrag is Directory) {
        if (!_ausgenommen.contains(_basename(eintrag))) sammeln(eintrag);
      } else if (eintrag is File) {
        dateien.add(eintrag);
      }
    }
  }

  sammeln(_projektVerzeichnis());
  return dateien;
}

/// Wächter gegen einen Scan ins Leere: Der Scan sieht `pubspec.yaml` und die
/// Gradle-Datei des App-Moduls.
void _derScanSiehtDasRepo(List<File> dateien) {
  final pfade = dateien.map(_relativ).toList();
  expect(
    pfade,
    contains('pubspec.yaml'),
    reason: 'Der Repo-Scan muss das Projektverzeichnis sehen.',
  );
  expect(
    pfade,
    anyElement(
      isIn(['android/app/build.gradle.kts', 'android/app/build.gradle']),
    ),
    reason:
        'Der Repo-Scan muss den Android-Teil sehen '
        '(gefunden: ${pfade.length} Dateien).',
  );
}

bool _istGradle(String name) =>
    name.endsWith('.gradle') || name.endsWith('.gradle.kts');

/// Alle Gradle-Dateien im Repo (`*.gradle`, `*.gradle.kts`), sortiert.
List<File> _gradleDateien() => [
  for (final datei in _repoDateien())
    if (_istGradle(_basename(datei))) datei,
];

/// Inhalt von [datei] ohne Kommentare (`//`, `/* … */`; Zeichenketten
/// bleiben) – verlustfrei gelesen, Umlaute in Kommentaren sind für die Muster
/// ohne Belang.
String _kommentarfrei(File datei) =>
    ohneKommentare(latin1.decode(datei.readAsBytesSync()));

/// Alle release-Blöcke in [text] (kommentarfrei): Inhalt der `{ … }`-Blöcke,
/// die innerhalb jedes `buildTypes { … }`-Blocks auf `release` folgen – als
/// Name (`release {`) oder als Zeichenkette (`getByName("release") {`,
/// `create('release') {`). Verschachtelte Blöcke zählen mit.
List<String> _releaseBloecke(String text) {
  final bloecke = <String>[];
  final release = RegExp(r'''(?:\brelease\b|\(\s*["']release["']\s*\))\s*\{''');
  for (final buildTypes in RegExp(r'''\bbuildTypes\s*\{''').allMatches(text)) {
    final buildTypesBlock = _blockInhalt(text, buildTypes.end - 1);
    for (final treffer in release.allMatches(buildTypesBlock)) {
      bloecke.add(_blockInhalt(buildTypesBlock, treffer.end - 1));
    }
  }
  return bloecke;
}

/// Inhalt des Blocks, dessen öffnende `{` an Position [oeffnung] in [text]
/// steht – bis zur passenden `}`, ohne die Klammern; Zeichenketten (`'`,
/// `"`, auch dreifach) werden übersprungen.
String _blockInhalt(String text, int oeffnung) {
  var tiefe = 0;
  var i = oeffnung;
  while (i < text.length) {
    final zeichen = text[i];
    if (zeichen == "'" || zeichen == '"') {
      i = _hinterZeichenkette(text, i);
      continue;
    }
    if (zeichen == '{') tiefe++;
    if (zeichen == '}') {
      tiefe--;
      if (tiefe == 0) return text.substring(oeffnung + 1, i);
    }
    i++;
  }
  return text.substring(oeffnung + 1);
}

/// Index hinter der Zeichenkette, die bei [start] beginnt (`'` oder `"`,
/// auch dreifach); `\"` und `\$` werden übersprungen.
int _hinterZeichenkette(String text, int start) {
  final anfuehrung = text[start];
  final schluss = text.startsWith(anfuehrung * 3, start)
      ? anfuehrung * 3
      : anfuehrung;
  var i = start + schluss.length;
  while (i < text.length) {
    if (text[i] == '\\') {
      i += 2;
      continue;
    }
    if (text.startsWith(schluss, i)) return i + schluss.length;
    i++;
  }
  return text.length;
}

/// Zeilennummer und Text der Zeile in [text], in der [position] liegt.
String _zeileMit(String text, int position) {
  final anfang = text.lastIndexOf('\n', position) + 1;
  var ende = text.indexOf('\n', position);
  if (ende == -1) ende = text.length;
  final zeile = '\n'.allMatches(text.substring(0, position)).length + 1;
  return 'Zeile $zeile: ${text.substring(anfang, ende).trim()}';
}
