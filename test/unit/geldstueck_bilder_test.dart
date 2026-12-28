import 'dart:convert' show ascii;
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

/// Geldstück-Bilder (Issue „Neue Bilder übernehmen (App-Symbol, Münzen,
/// Charakter)“, AP2 – Neue Euro-Münzen übernehmen): Die acht Münz-Bilder
/// unter `assets/images/muenze_*.png` sind die vom Owner freigegebenen
/// realistischen Euro-Münzen – unverändert übernommen, in denselben Bildmaßen
/// wie zuvor, damit `GeldStueckWidget` sie ohne Codeänderung in echten
/// Größenverhältnissen zeigt; die drei Geldscheine sind unverändert.
///
/// - K5: Die Münz-Bilder sind gültige PNGs in den bisherigen Maßen und
///   dekodieren fehlerfrei – mit transparentem Rand und deckender Mitte.
/// - K7: Die Geldschein-Bilder sind das freigegebene Spielgeld (SHA-256); die
///   neuen Münzen ändern sie nicht.
/// - K13 (Anteil der Münzen): Jede Münz-Datei ist byte-identisch zu ihrer
///   Vorlage (SHA-256 der freigegebenen Dateien).
void main() {
  /// Pixelmaße der acht Münz-Bilder – unverändert zum früheren Stand, denn
  /// danach richtet sich der Rand in `GeldStueckWidget` (6 Einheiten je Seite
  /// bei 5,2 px pro mm, Faktor 3).
  const seitenlaenge = {
    'muenze_c1': 290,
    'muenze_c2': 329,
    'muenze_c5': 368,
    'muenze_c10': 345,
    'muenze_c20': 384,
    'muenze_c50': 415,
    'muenze_e1': 399,
    'muenze_e2': 438,
  };

  /// SHA-256 der freigegebenen Münz-Bilder (Prüfsummen der Vorlagen,
  /// Stand der Übernahme).
  const muenzPruefsummen = {
    'muenze_c1': 'c947b05ded1cdd1dc1ee3e246263a966541068861bc6583c681a55daf5817f26',
    'muenze_c2': '8303d20630ff42a6387f5a1e2a8a403e8797c625648cb756ea5e6cdfd5a3706d',
    'muenze_c5': '9338a3ce67cc10e2cae6ed2491455e57a0c91c30b560368ec2c70f65db761886',
    'muenze_c10': 'c6e154e8b8efbf61ce203248b34dbf0ff58650dedf57472cf61616aaec3bf815',
    'muenze_c20': 'b924d60f85881bf421093c0dbebc1238d954c9a76fb1006807e4d7b45a446896',
    'muenze_c50': '9e2197124bdc8529458b43225503d0c7ad3ddaa9507431a6a87aab9d05cc90fb',
    'muenze_e1': 'd64ecad63f5296913a3f0854b1c1cc426e6021dde5711452c5045f0cb4bcfe74',
    'muenze_e2': '56fe4737735f911ab9b633ebbb8541b782a310fd4a9b5d945a881ce934c7da0c',
  };

  /// SHA-256 der drei Spielgeld-Scheine aus `docs/design/quellen/geld.py`
  /// (28.12.2026; K7: Die neuen Münzen ändern die Scheine nicht).
  const scheinPruefsummen = {
    'schein_5': '00af6201d4e93d7e8410852859d160630daee319b4609f68227c5f20951ce363',
    'schein_10': '0452a783ef4a7eb16d36dcdcf2147d46431d86cc744bc9e3dd42eaaab02328e2',
    'schein_20': 'e963eb71b598a936999d70b847d4e76c635c47ac40c4a5f10bd4ffbd4e55c8f9',
  };

  Uint8List datei(String name) =>
      File('${_projekt().path}/assets/images/$name.png').readAsBytesSync();

  String pruefsumme(String name) => sha256.convert(datei(name)).toString();

  group('K5: Die acht Euro-Münz-Bilder sind ersetzt und laden fehlerfrei', () {
    test('Jede Münz-Datei ist ein gültiges PNG (Signatur, IHDR, IEND) in '
        'denselben Maßen wie zuvor', () {
      for (final eintrag in seitenlaenge.entries) {
        final bytes = datei(eintrag.key);
        expect(
          bytes.length,
          greaterThan(45),
          reason: '${eintrag.key}.png ist nicht leer (PNG-Kopf allein 45 Bytes).',
        );
        expect(
          bytes.sublist(0, 8),
          [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
          reason: '${eintrag.key}.png trägt die PNG-Signatur.',
        );
        // IHDR: Länge 13, Typ „IHDR“, dann Breite und Höhe (je 4 Byte, big endian).
        expect(
          ascii.decode(bytes.sublist(12, 16)),
          'IHDR',
          reason: '${eintrag.key}.png beginnt mit dem IHDR-Block.',
        );
        final breite = _bigEndian(bytes, 16);
        final hoehe = _bigEndian(bytes, 20);
        expect(
          (breite, hoehe),
          (eintrag.value, eintrag.value),
          reason:
              '${eintrag.key}.png ist ${eintrag.value}×${eintrag.value} px wie '
              'vorher – nur so stimmen Rand und Größenverhältnis in '
              'GeldStueckWidget.',
        );
        expect(
          (bytes[24], bytes[25]),
          (8, 6),
          reason:
              '${eintrag.key}.png hat 8 Bit je Kanal und einen Alphakanal '
              '(Farbtyp 6) – die Münze braucht einen transparenten Rand.',
        );
        expect(
          ascii.decode(bytes.sublist(bytes.length - 8, bytes.length - 4)),
          'IEND',
          reason: '${eintrag.key}.png endet mit dem IEND-Block.',
        );
      }
    });

    test('Jede Münz-Datei ist byte-identisch zu ihrer freigegebenen Vorlage '
        '(SHA-256)', () {
      for (final eintrag in muenzPruefsummen.entries) {
        expect(
          pruefsumme(eintrag.key),
          eintrag.value,
          reason:
              '${eintrag.key}.png ist unverändert übernommen – nicht neu '
              'gezeichnet, skaliert oder umgefärbt.',
        );
      }
    });

    testWidgets('Jede Münze dekodiert fehlerfrei mit deckender Mitte und '
        'transparentem Rand; die Durchmesser folgen den echten Millimetern '
        '(K5, K8)', (tester) async {
      final messungen = await tester.runAsync(() async {
        final result = <String, _MuenzMessung>{};
        for (final name in seitenlaenge.keys) {
          final bytes = datei(name);
          final codec = await ui.instantiateImageCodec(bytes);
          final bild = (await codec.getNextFrame()).image;
          final rgba = await bild.toByteData(format: ui.ImageByteFormat.rawRgba);
          final pixel = rgba!.buffer.asUint8List();
          final breite = bild.width, hoehe = bild.height;

          int alpha(int x, int y) => pixel[(y * breite + x) * 4 + 3];
          // Durchmesser: Breite der Pixel mit Alpha ≥ 128 in der Mittelzeile.
          final zeile = hoehe ~/ 2;
          var links = 0, rechts = breite - 1;
          while (links < breite && alpha(links, zeile) < 128) {
            links++;
          }
          while (rechts > 0 && alpha(rechts, zeile) < 128) {
            rechts--;
          }
          result[name] = _MuenzMessung(
            breite: breite,
            hoehe: hoehe,
            alphaMitte: alpha(breite ~/ 2, hoehe ~/ 2),
            alphaEcke: alpha(0, 0),
            durchmesser: rechts - links + 1,
          );
          bild.dispose();
          codec.dispose();
        }
        return result;
      });
      expect(messungen, isNotNull, reason: 'Alle acht Münzen dekodieren.');
      for (final eintrag in messungen!.entries) {
        final m = eintrag.value;
        final soll = seitenlaenge[eintrag.key]!;
        expect(
          (m.breite, m.hoehe),
          (soll, soll),
          reason: '${eintrag.key}.png dekodiert mit den Dateimaßen.',
        );
        expect(
          m.alphaEcke,
          0,
          reason:
              '${eintrag.key}.png hat einen transparenten Rand – die Münze '
              'erscheint rund, ohne quadratischen Hintergrund.',
        );
        expect(
          m.alphaMitte,
          255,
          reason: '${eintrag.key}.png ist in der Mitte deckend.',
        );
        expect(
          m.durchmesser,
          greaterThan(soll * 0.8),
          reason:
              '${eintrag.key}.png: Die Münze füllt das Bild weitgehend aus '
              '(${m.durchmesser} px von $soll px) – kein winziges Motiv '
              'in großem Rahmen.',
        );
      }

      // Echte Größenverhältnisse (K8, programmatisch): Die Durchmesser wachsen
      // mit den Millimetern der echten Münzen – in derselben Reihenfolge
      // (1 ct < 2 ct < 10 ct < 5 ct < 20 ct < 1 € < 50 ct < 2 €) und annähernd
      // proportional: jede Münze hat gegenüber der 2-€-Münze (25,75 mm) den
      // Durchmesser ihres Millimeter-Anteils, mit 8 % Toleranz für den Rand.
      final mm = <String, double>{
        'muenze_c1': 16.25,
        'muenze_c2': 18.75,
        'muenze_c5': 21.25,
        'muenze_c10': 19.75,
        'muenze_c20': 22.25,
        'muenze_c50': 24.25,
        'muenze_e1': 23.25,
        'muenze_e2': 25.75,
      };
      final nachMm = mm.keys.toList()
        ..sort((a, b) => mm[a]!.compareTo(mm[b]!));
      for (var i = 1; i < nachMm.length; i++) {
        final kleiner = messungen[nachMm[i - 1]]!.durchmesser;
        final groesser = messungen[nachMm[i]]!.durchmesser;
        expect(
          groesser,
          greaterThan(kleiner),
          reason:
              'K8: ${nachMm[i]} (${mm[nachMm[i]]} mm) ist größer als '
              '${nachMm[i - 1]} (${mm[nachMm[i - 1]]} mm): $groesser px > '
              '$kleiner px.',
        );
      }
      final durchmesserE2 = messungen['muenze_e2']!.durchmesser;
      for (final eintrag in mm.entries) {
        final anteil = messungen[eintrag.key]!.durchmesser / durchmesserE2;
        final sollAnteil = eintrag.value / 25.75;
        expect(
          anteil,
          closeTo(sollAnteil, 0.08),
          reason:
              'K8: ${eintrag.key} hat ${eintrag.value} mm von 25,75 mm '
              '(${(sollAnteil * 100).toStringAsFixed(0)} %) und misst im Bild '
              '${(anteil * 100).toStringAsFixed(0)} % des 2-€-Durchmessers.',
        );
      }
    });
  });

  group('K7: Die Geldschein-Bilder sind das freigegebene '
      'Spielgeld', () {
    test('schein_5, schein_10 und schein_20 tragen ihre Prüfsumme', () {
      for (final eintrag in scheinPruefsummen.entries) {
        expect(
          pruefsumme(eintrag.key),
          eintrag.value,
          reason:
              '${eintrag.key}.png ist unverändert – der Auftrag tauscht nur '
              'die Münzen.',
        );
      }
    });
  });
}

/// Vier Byte ab [start] als Big-Endian-Zahl (Breite und Höhe im IHDR).
int _bigEndian(Uint8List bytes, int start) =>
    (bytes[start] << 24) |
    (bytes[start + 1] << 16) |
    (bytes[start + 2] << 8) |
    bytes[start + 3];

/// Messung eines dekodierten Münz-Bildes.
class _MuenzMessung {
  const _MuenzMessung({
    required this.breite,
    required this.hoehe,
    required this.alphaMitte,
    required this.alphaEcke,
    required this.durchmesser,
  });

  final int breite;
  final int hoehe;
  final int alphaMitte;
  final int alphaEcke;

  /// Breite der deckenden Pixel (Alpha ≥ 128) in der Mittelzeile.
  final int durchmesser;
}

/// Projektverzeichnis (mit `pubspec.yaml`), von `flutter test` aus nach oben
/// gesucht.
Directory _projekt() {
  var verzeichnis = Directory.current.absolute;
  while (true) {
    if (File('${verzeichnis.path}/pubspec.yaml').existsSync()) return verzeichnis;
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
