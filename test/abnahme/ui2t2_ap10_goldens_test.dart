import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart' show EdgeInsets;
import 'package:flutter_test/flutter_test.dart';

import '../helfer/pruefgroessen.dart';

/// Abnahme der UI-Überholung 2 – Teil 2, AP10 („Goldens und Release-Build“).
///
/// Akzeptanzkriterium: „Die optischen Goldens (test/ui, test/abnahme) sind für
/// die geänderten Screens neu erzeugt.“ [test]
///
/// Goldens sind die fest committeden Referenzbilder der Screens; „neu erzeugt“
/// heißt für das Kind: Die Referenzbilder zeigen den überholten Stand – nicht
/// die alten Fehler (gelbe Unterstreichung, „Einkaufsla / den“, halbe Rakete,
/// durchscheinende Dialoge, Pfeil-Karussell). Zwei Dinge müssen dafür
/// zusammenstimmen, und genau die prüft diese Datei:
///
/// 1. **Abdeckung** – jeder in Teil 2 geänderte Screen hat ein Golden in den
///    Prüfgrößen, und in der Golden-Suite liegt kein Golden eines Screens,
///    den es nicht mehr gibt.
/// 2. **Strenge** – die Goldens werden wirklich verglichen: keines wird durch
///    `autoUpdateGoldenFiles` immer überschrieben, kein Golden-Test ist
///    übersprungen, jedes Golden-File gehört zu einem laufenden Vergleich, und
///    jedes Golden ist eine PNG in der Größe seiner Prüfgröße (kein Bild aus
///    der Test-Standardgröße 800×600).
///
/// Die Vergleiche selbst (Start-Screens über den echten Ablauf, Garderobe,
/// Minispiele, Bank, Belohnung und die Feiern) führt einheitlich
/// `test/ui/goldens_test.dart` aus; diese Datei hier prüft nur, dass diese
/// eine Suite vollständig und streng ist.
///
/// Issue „Spielstand sicher speichern, …“ (AP6, Akzeptanzkriterium 12): Seit
/// diesem Paket liegt jeder Screenshot-Vergleich genau einmal im Projekt – in
/// `test/ui/goldens_test.dart`. Die zweite Suite `test/abnahme/goldens` und
/// die früheren „Frische“-Gegenproben dieser Datei (ein zweiter Vergleich
/// derselben Start- und Garderoben-Screens, gerendert über denselben Ablauf)
/// sind deshalb entfernt. „Jede Golden-Datei gehört zu genau einer
/// Testdatei“ prüft zusätzlich
/// `test/abnahme/testsuite_ap6_goldens_eine_stelle_test.dart`.
///
/// Issue „Spielstand sicher speichern, …“ (AP7, Akzeptanzkriterium 14): Die
/// App läuft fest im Querformat, die Hochformat-Prüfgrößen sind aus
/// `test/helfer/pruefgroessen.dart` entfernt. Die Abdeckung gilt seitdem für
/// die beiden Querformat-Prüfgrößen; die Feiern liegen – wie bisher „nur in
/// der kleinsten Prüfgröße“ – jetzt als `bank_feier_quer_1280x800.png` und
/// `levelup_feier_quer_1280x800.png` vor (vorher `…_hoch_800x1280.png`).
///
/// UI-Überholung 2, Teil 3 (Issue #63, Akzeptanzkriterium 11): Das Golden-Set
/// wird um die drei Phone-Quer-Größen 844×390, 926×428 und 736×414 dp mit
/// Safe-Area-Insets (oben 24, unten 34, links/rechts 47 dp) ergänzt – für
/// „Münzen sortieren“ (`minispiel_geldstadt_`) und den Ergebnis-Dialog
/// „Geschafft!“ (`belohnung_`). Diese sechs Goldens sind kein „Screen, der
/// nicht mehr existiert“: Ihre Prüfgröße ist eine aus `alleQuerPruefgroessen`
/// (Tablet- und Phone-Quer-Größen), und sie werden in
/// `test/langsam/goldens_langsam_test.dart` verglichen. Die Abdeckung der
/// drei Phone-Quer-Größen prüft seitdem ein eigener Test dieser Gruppe.
///
/// Issue „Sparziel bleibt nach der Feier bei 5 €“ (AP3, K9): Die Bank hat
/// zwei weitere Goldens in beiden Querformat-Prüfgrößen – die Sparziel-Feier
/// über dem Ziel mit geklemmter Anzeige (`bank_feier_klemme_`, „5,00 € /
/// 5,00 €“) und die Bank mit dem neuen Ziel nach der Feier (`bank_neues_ziel_`,
/// „11,40 € / 15,00 €“). Sie stehen in `_geaenderteScreens` und unterliegen
/// damit der Abdeckungs- und der Strenge-Prüfung wie jeder andere Screen.
void main() {
  group('AK17 Abdeckung: jeder geänderte Screen hat Goldens', () {
    test('Jeder in Teil 2 geänderte Screen hat in den Prüfgrößen ein Golden in '
        'der Golden-Suite des Projekts', () {
      final fehlend = <String>[];
      for (final eintrag in _geaenderteScreens.entries) {
        // Feiern nur in der kleinsten Prüfgröße (seit AP7 im Querformat:
        // quer_1280x800 statt des früheren hoch_800x1280), alle anderen
        // Screens in jeder Prüfgröße.
        final groessen = _nurKleinsteGroesse.contains(eintrag.key)
            ? [querKlein.name]
            : [for (final g in pruefgroessen) g.name];
        for (final groesse in groessen) {
          final vorhanden = eintrag.value.any(
            (praefix) => _suiten.any(
              (suite) =>
                  File('${_projekt().path}/$suite/$praefix$groesse.png')
                      .existsSync(),
            ),
          );
          if (!vorhanden) {
            fehlend.add(
              '${eintrag.key}: '
              '${eintrag.value.map((p) => '$p$groesse.png').join(' oder ')} '
              'fehlt in ${_suiten.join(' und ')}',
            );
          }
        }
      }
      expect(
        fehlend,
        isEmpty,
        reason:
            'Goldens für geänderte Screens (AK17): '
            '${fehlend.join('; ')}',
      );
    });

    test('In der Golden-Suite liegt kein Golden eines Screens, der nicht mehr '
        'existiert', () {
      final praefixe = _geaenderteScreens.values.expand((p) => p).toList()
        ..sort((a, b) => b.length.compareTo(a.length));
      // Gültige Prüfgrößen im Golden-Namen: die Tablet-Größen wie bisher plus
      // – seit UI-Überholung 2, Teil 3 (Issue #63, AK11) – die drei
      // Phone-Quer-Größen (alle Querformat, siehe unten im Pixelmaß-Test).
      final groessen = {for (final g in alleQuerPruefgroessen) g.name};
      final fremd = <String>[];
      for (final suite in _suiten) {
        for (final png in _goldens(suite)) {
          final name = png.uri.pathSegments.last;
          final praefix = praefixe.firstWhere(
            (p) => name.startsWith(p),
            orElse: () => '',
          );
          final rest = praefix.isEmpty ? '' : name.substring(praefix.length);
          if (praefix.isEmpty ||
              !rest.endsWith('.png') ||
              !groessen.contains(rest.substring(0, rest.length - 4))) {
            fremd.add('$suite/$name');
          }
        }
      }
      expect(
        fremd,
        isEmpty,
        reason:
            'Goldens ohne Screen oder ohne Prüfgröße im Namen '
            '(AK17; Prüfgrößen sind die Tablet- und Phone-Quer-Größen '
            'aus test/helfer/pruefgroessen.dart): ${fremd.join(', ')}',
      );
    });

    test('AK11 (UI-Überholung 2, Teil 3): Die drei Phone-Quer-Größen '
        '844×390, 926×428 und 736×414 dp mit Safe-Area-Insets liegen für '
        '„Münzen sortieren“ und den Ergebnis-Dialog „Geschafft!“ im '
        'Golden-Set', () {
      // Die Prüfgrößen der Spezifikation (Annahme „Prüf-Insets“): exakt
      // drei Phone-Quer-Größen, alle im Querformat, mit den Insets oben 24,
      // unten 34, links/rechts 47 dp.
      expect(
        [
          for (final g in phoneQuerGroessen)
            '${g.groesse.width.toInt()}×${g.groesse.height.toInt()}',
        ],
        ['844×390', '926×428', '736×414'],
        reason:
            'Die drei Phone-Quer-Größen der Spezifikation (AK11) – gefunden: '
            '${phoneQuerGroessen.map((g) => g.name).join(', ')}.',
      );
      expect(
        phoneQuerSafeAreaInsets,
        const EdgeInsets.fromLTRB(47, 24, 47, 34),
        reason:
            'Die Phone-Quer-Größen tragen die Safe-Area-Insets der Spezifikation '
            '(oben 24, unten 34, links/rechts 47 dp).',
      );
      for (final g in phoneQuerGroessen) {
        expect(
          g.insets,
          phoneQuerSafeAreaInsets,
          reason: '${g.name} nutzt die Phone-Quer-Safe-Area-Insets.',
        );
        expect(
          g.groesse.width,
          greaterThan(g.groesse.height),
          reason: '${g.name} ist eine Querformat-Größe (kein Hochformat).',
        );
      }

      // Abdeckung: „Münzen sortieren“ und der Ergebnis-Dialog liegen je
      // Phone-Quer-Größe als Golden in der einen Golden-Suite.
      final fehlend = <String>[];
      for (final praefix in _phoneQuerScreens) {
        for (final g in phoneQuerGroessen) {
          final vorhanden = _suiten.any(
            (suite) =>
                File('${_projekt().path}/$suite/$praefix${g.name}.png')
                    .existsSync(),
          );
          if (!vorhanden) {
            fehlend.add(
              '${_projekt().path}/${_suiten.join(' und ')}/$praefix${g.name}.png',
            );
          }
        }
      }
      expect(
        fehlend,
        isEmpty,
        reason:
            'Die drei Phone-Quer-Größen sind für „Münzen sortieren“ und den '
            'Ergebnis-Dialog im Golden-Set (AK11) – es fehlen: '
            '${fehlend.join('; ')}',
      );
    });
  });

  group('AK17 Strenge: die Goldens werden wirklich verglichen', () {
    test('Kein Golden-Test überschreibt oder überspringt seinen Vergleich, und '
        'jedes Golden-File gehört zu einem laufenden Vergleich', () {
      final befunde = <String>[];
      final referenzen = <RegExp>[];
      for (final datei in _testDateien()) {
        final inhalt = datei.readAsStringSync();
        final aufrufe = _goldenAufruf
            .allMatches(inhalt)
            .map((m) => m.group(1)!)
            .where((l) => !l.contains('abnahme-bilder'))
            .toList();
        if (aufrufe.isEmpty) continue;
        // Nur der ausführbare Code zählt: Kommentare und Zeichenketten
        // (z. B. Meldetexte wie diese) dürfen die Prüfung nicht auslösen.
        final code = _ohneZeichenkettenUndKommentare(inhalt);
        if (RegExp(r'autoUpdateGoldenFiles\s*=\s*true').hasMatch(code)) {
          befunde.add(
            '${_relativ(datei)} setzt autoUpdateGoldenFiles = true – der '
            'Vergleich überschreibt das Golden immer und schlägt nie fehl.',
          );
        }
        if (RegExp(r'\bskip\s*:').hasMatch(code)) {
          befunde.add(
            '${_relativ(datei)} überspringt Tests (skip:) – ein '
            'übersprungenes Golden wird nicht verglichen.',
          );
        }
        final ordner = _relativ(datei).split('/')..removeLast();
        for (final literal in aufrufe) {
          referenzen.add(
            RegExp(
              '^${_muster(_normalisieren([...ordner, ...literal.split('/')]))}\$',
            ),
          );
        }
      }
      for (final suite in _suiten) {
        for (final png in _goldens(suite)) {
          if (!referenzen.any((r) => r.hasMatch(_relativ(png)))) {
            befunde.add(
              '${_relativ(png)} gehört zu keinem Golden-Test – das Golden '
              'wird nicht mehr verglichen.',
            );
          }
        }
      }
      expect(
        befunde,
        isEmpty,
        reason:
            'Goldens werden nicht wirklich verglichen (AK17): '
            '${befunde.join(' ')}',
      );
    });

    test('Jedes Golden ist eine PNG in der Größe seiner Prüfgröße', () {
      final befunde = <String>[];
      final groesseImNamen = RegExp(r'(\d+)x(\d+)\.png$');
      for (final suite in _suiten) {
        for (final png in _goldens(suite)) {
          final name = png.uri.pathSegments.last;
          final m = groesseImNamen.firstMatch(name);
          if (m == null) {
            befunde.add('$suite/$name nennt keine Prüfgröße.');
            continue;
          }
          final (breite: b, hoehe: h) = _pngGroesse(png);
          if (b != int.parse(m[1]!) || h != int.parse(m[2]!)) {
            befunde.add('$suite/$name ist $b×$h Pixel statt ${m[1]}×${m[2]}.');
          }
        }
      }
      expect(
        befunde,
        isEmpty,
        reason:
            'Goldens nicht in der Prüfgröße erzeugt (AK17): '
            '${befunde.join(' ')}',
      );
    });
  });
}

/// Die einzige Golden-Suite des Projekts (relativ zum Projektverzeichnis):
/// seit Issue „Spielstand sicher speichern, …“ (AP6, Akzeptanzkriterium 12)
/// liegen Vergleichsbilder nur noch unter `test/ui/goldens`.
const _suiten = ['test/ui/goldens'];

/// Die in der UI-Überholung 2 – Teil 2 geänderten Screens und der Präfix
/// ihrer Golden-Dateien in der Suite. Ein Screen gilt für die Abdeckung als
/// „hat ein Golden“, wenn mindestens einer der Präfixe dort liegt (die
/// Spielwelt heißt in `test/ui` `welt_`; in der früheren Abnahme-Suite hieß
/// sie `spielwelt_`; die Garderobe trägt aus historischen Gründen den Präfix
/// `charakter_`).
const _geaenderteScreens = <String, List<String>>{
  'Start-Screen beim ersten Start (Charakter-Erstellung, AP6)': [
    'start_erstellung_',
  ],
  'Start-Screen mit Spielstand (Begrüßung, AP9)': ['start_begruessung_'],
  'Spielwelt (AP1, AP2, AP3, AP8)': ['spielwelt_', 'welt_'],
  'Garderobe (AP7)': ['charakter_'],
  'Bank (AP3, AP8)': ['bank_'],
  'Sparziel-Feier in der Bank (AP3)': ['bank_feier_'],
  // Issue „Sparziel bleibt nach der Feier bei 5 €“ (AP3, K9): Zwei neue
  // Goldens der Bank – die Sparziel-Feier über dem Ziel (Anzeige links
  // geklemmt, „5,00 € / 5,00 €“) und die Bank mit dem neuen Ziel nach der
  // Feier („11,40 € / 15,00 €“) – je in beiden Querformat-Prüfgrößen
  // (1920×1200 in `test/ui/goldens_test.dart`, 1280×800 in
  // `test/langsam/goldens_langsam_test.dart`); darum nicht in
  // `_nurKleinsteGroesse`.
  'Sparziel-Feier über dem Ziel, Anzeige geklemmt (Issue „Sparziel bleibt '
      'nach der Feier bei 5 €“, AP3)': ['bank_feier_klemme_'],
  'Bank mit dem neuen Ziel nach der Feier (Issue „Sparziel bleibt nach der '
      'Feier bei 5 €“, AP3)': ['bank_neues_ziel_'],
  'Belohnung (AP5)': ['belohnung_'],
  'Level-Feier (AP1, AP4, AP8)': ['levelup_feier_'],
  'Minispiel-Auswahl (AP3)': ['minispiel_auswahl_'],
  'Einkaufsladen (AP3)': ['minispiel_einkaufsladen_'],
  'Münzen sortieren in der Geldstadt (AP3, AP8)': ['minispiel_geldstadt_'],
  'Sparabenteuer (AP3, AP9)': ['minispiel_sparabenteuer_'],
  // Issue „Alters-Dialog im Querformat“ (AP1, Akzeptanzkriterien 1 und 5):
  // Alters-Dialog und Charakterbogen haben seit dem Layout-Fix eigene,
  // neu erzeugte Goldens (1280×800, 1920×1200, 2576×1189) in der Suite.
  'Alters-Dialog (Issue „Alters-Dialog im Querformat“, AP1)': [
    'alters_dialog_',
  ],
  'Charakterbogen (Issue „Alters-Dialog im Querformat“, AP1)': [
    'charakterbogen_',
  ],
  // Issue „Eltern-Bereich mit Erwachsenen-Sperre, Ton-Schalter und Alter
  // fehlt“ (AP1): Die Erwachsenen-Sperre (Rechenaufgabe mit Ziffernfeld) und
  // die Eltern-Seite haben eigene, neu erzeugte Goldens in beiden
  // Querformat-Prüfgrößen in der Suite.
  'Erwachsenen-Sperre (Issue „Eltern-Bereich mit Erwachsenen-Sperre …“, AP1)': [
    'sperre_',
  ],
  'Eltern-Bereich (Issue „Eltern-Bereich mit Erwachsenen-Sperre …“, AP1)': [
    'eltern_',
  ],
};

/// Screens, die – wie seit AP4 für die Feiern etabliert – nur im Golden der
/// kleinsten Prüfgröße liegen (`querKlein`, 1280×800); alle anderen
/// geänderten Screens in beiden Querformat-Prüfgrößen.
const _nurKleinsteGroesse = {
  'Sparziel-Feier in der Bank (AP3)',
  'Level-Feier (AP1, AP4, AP8)',
};

/// Screens mit einem Golden in jeder der drei Phone-Quer-Größen
/// (UI-Überholung 2, Teil 3 – AP4, Akzeptanzkriterium 11: mindestens
/// „Münzen sortieren“ und Ergebnis-Dialog „Geschafft!“).
const _phoneQuerScreens = ['minispiel_geldstadt_', 'belohnung_'];

/// `matchesGoldenFile('<literal>')` – erstes Zeichenketten-Literal des Aufrufs.
final _goldenAufruf = RegExp(r'''matchesGoldenFile\(\s*['"]([^'"]*)['"]''');

/// Projektverzeichnis (mit `pubspec.yaml`), von `flutter test` aus nach oben
/// gesucht.
Directory _projekt() {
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
String _relativ(File datei) =>
    datei.path.substring(_projekt().path.length + 1).replaceAll('\\', '/');

/// Alle Golden-Dateien (PNG) einer Suite, sortiert.
List<File> _goldens(String suite) =>
    Directory('${_projekt().path}/$suite')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.png'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

/// Alle Dart-Dateien unter `test/`.
List<File> _testDateien() =>
    Directory('${_projekt().path}/test')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();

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

/// RegExp-Muster für ein Golden-Literal: Zeichen mit Regex-Bedeutung werden
/// maskiert, Interpolationen (`${…}`, `$name`) stehen für beliebigen Text.
String _muster(String literal) {
  const platzhalter = '\u0000';
  final ohneInterpolation = literal
      .replaceAll(RegExp(r'\$\{[^}]*\}'), platzhalter)
      .replaceAll(RegExp(r'\$[A-Za-z_][A-Za-z0-9_]*'), platzhalter);
  return ohneInterpolation
      .replaceAllMapped(RegExp(r'[\\^$.|?*+()\[\]{}]'), (m) => '\\${m[0]}')
      .replaceAll(platzhalter, '.*');
}

/// Zeichenketten-Literale von Dart: `'''…'''`, `"""…"""` (mehrzeilig) und
/// `'…'`, `"…"` (eine Zeile; maskierte Anführungszeichen erlaubt).
final _zeichenkette = RegExp('''
"""[\\s\\S]*?"""|\'\'\'[\\s\\S]*?\'\'\'|'(?:[^'\\\\\\n]|\\\\.)*'|"(?:[^"\\\\\\n]|\\\\.)*"
''');

/// Entfernt Zeichenketten und Kommentare aus Dart-Quelltext – übrig bleibt
/// nur der ausführbare Code (Zeichenketten zuerst, damit ein `//` in einer
/// Zeichenkette wie einer URL nicht als Kommentar zählt).
String _ohneZeichenkettenUndKommentare(String quelltext) => quelltext
    .replaceAll(_zeichenkette, "''")
    .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
    .replaceAll(RegExp(r'//[^\n]*'), '');

/// Pixelmaße einer PNG-Datei aus dem IHDR-Chunk (Bytes 16–23).
({int breite, int hoehe}) _pngGroesse(File datei) {
  final kopf = datei.readAsBytesSync().sublist(0, 24);
  expect(kopf.sublist(0, 8), [
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
  ], reason: '${_relativ(datei)} ist keine PNG-Datei.');
  final bytes = ByteData.sublistView(kopf);
  return (breite: bytes.getUint32(16), hoehe: bytes.getUint32(20));
}
