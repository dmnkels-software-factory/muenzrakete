import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'ui_kit.dart' show alsAufloesung;

/// Abnahme AP1 des Issues „Neue Bilder übernehmen (App-Symbol, Münzen,
/// Charakter)“ – App-Symbol mit Weltraum-Hintergrund.
///
/// Was der Nutzer auf dem Tablet sieht, ist das Launcher-Symbol der App: das
/// Adaptive Icon aus dem Vordergrund `ic_launcher_foreground.png` auf dem
/// Hintergrund `@color/ic_launcher_background` – und auf Launchern ohne
/// Adaptive Icons das Legacy-Symbol `ic_launcher.png` in der Dichte des
/// Geräts. Geprüft wird an genau den Dateien, die Android dafür einbindet:
///
/// - **K1:** Für mdpi, hdpi, xhdpi, xxhdpi und xxxhdpi liegen
///   `android/app/src/main/res/mipmap-<dichte>/ic_launcher.png` und
///   `ic_launcher_foreground.png` vor – jede Datei ein gültiges PNG
///   (Signatur, lesbarer IHDR-Block, vom Bilddekoder der Engine entziffert)
///   in der Android-Größe der Dichte (48/72/96/144/192 px für das Symbol,
///   108/162/216/324/432 px für den Vordergrund).
/// - **K2:** `@color/ic_launcher_background` ist `#3B1F8F` statt Himmelblau,
///   und das Launcher-Symbol nutzt genau diese Farbe als Hintergrund: Das
///   Manifest verweist auf `@mipmap/ic_launcher`, das Adaptive Icon auf
///   `@color/ic_launcher_background` (Hintergrund) und
///   `@mipmap/ic_launcher_foreground` (Vordergrund).
///
/// K3 (`apk/icon`) prüft die Factory am gebauten Artefakt; K4 (Vergleich mit
/// `V_muenz_icon.png` auf dem Tablet) prüft der Owner manuell. Für diesen
/// Vergleich entsteht das Foto `ap1-launcher-symbol-quer_1920x1200.png` unter
/// `build/abnahme-bilder/`: Es setzt das Symbol aus den Dateien im Branch
/// zusammen (Hintergrundfarbe + Vordergrund, maskiert und wie im Launcher auf
/// die mittleren 72 von 108 dp zugeschnitten, dazu die Legacy-Symbole und alle
/// Vordergründe je Dichte). Das Foto ist keine Prüfung und lässt keinen Test
/// scheitern.
void main() {
  // Das Bildschirmfoto wird geschrieben, nicht verglichen (kein Kriterium).
  autoUpdateGoldenFiles = true;

  group('K1: Launcher-Symbol-Dateien je Dichte (Issue „Neue Bilder übernehmen“)', () {
    test(
      'K1: Für mdpi, hdpi, xhdpi, xxhdpi und xxxhdpi liegen '
      'ic_launcher.png und ic_launcher_foreground.png als gültige PNGs in '
      'der Android-Größe der Dichte vor',
      () async {
        final befunde = <String>[];

        for (final (:dichte, :symbolPx, :vordergrundPx) in _dichten) {
          for (final datei in _Datei.values) {
            final pfad =
                'android/app/src/main/res/mipmap-$dichte/${datei.name}';
            final sollPx = datei == _Datei.symbol ? symbolPx : vordergrundPx;
            final befund = StringBuffer();

            final dateiAmPlatz = File(pfad);
            if (!dateiAmPlatz.existsSync()) {
              befunde.add(
                '$pfad fehlt – für $dichte liegt ${datei.name} nicht vor '
                '(erwartet $sollPx×$sollPx px).',
              );
              continue;
            }
            final bytes = dateiAmPlatz.readAsBytesSync();

            // Signatur und IHDR-Block.
            if (bytes.length < 33 ||
                String.fromCharCodes(bytes.sublist(0, 8)) != _pngSignatur) {
              befunde.add(
                '$pfad trägt nicht die PNG-Signatur – keine gültige PNG-Datei.',
              );
              continue;
            }
            final ihdr = _ihdr(bytes);
            if (ihdr == null) {
              befunde.add(
                '$pfad hat keinen lesbaren IHDR-Block (13 Bytes, „IHDR“ an '
                'Position 8) – keine gültige PNG-Datei.',
              );
              continue;
            }

            // Der Dekoder der Engine muss das Bild entziffern.
            final bild = await _dekodiere(bytes);
            if (bild == null) {
              befunde.add(
                '$pfad lässt sich nicht dekodieren – keine gültige PNG-Datei '
                '(IHDR ${ihdr.breite}×${ihdr.hoehe} px).',
              );
              continue;
            }
            final breite = bild.width;
            final hoehe = bild.height;
            bild.dispose();

            if (breite != ihdr.breite || hoehe != ihdr.hoehe) {
              befund.write(
                'IHDR nennt ${ihdr.breite}×${ihdr.hoehe} px, dekodiert '
                'sind $breite×$hoehe px; ',
              );
            }
            if (breite != sollPx || hoehe != sollPx) {
              befund.write(
                '$breite×$hoehe px statt '
                '$sollPx×$sollPx px (Android-Größe für $dichte)',
              );
            }
            if (befund.isNotEmpty) befunde.add('$pfad: $befund');
          }
        }

        expect(
          befunde,
          isEmpty,
          reason:
              'K1: In jeder der fünf Dichten liegen ic_launcher.png und '
              'ic_launcher_foreground.png als gültige PNGs in der '
              'Android-Größe vor:\n${befunde.join('\n')}',
        );
      },
    );
  });

  group('K2: Hintergrundfarbe des Adaptive Icon (Issue „Neue Bilder übernehmen“)', () {
    test(
      'K2: @color/ic_launcher_background ist #3B1F8F statt Himmelblau – und '
      'das Launcher-Symbol nutzt diese Farbe als seinen Hintergrund',
      () {
        const soll = '3B1F8F';
        final befunde = <String>[];

        // (1) Der Farbwert: in jeder colors.xml unter res/ gleich #3B1F8F
        //     (ein Alpha-Präfix wie „FF“ wird normiert), mindestens einmal
        //     definiert.
        final definitions = <String>[];
        for (final datei in _colorsDateien()) {
          for (final wert in _farbWerte(
            datei.readAsStringSync(),
            'ic_launcher_background',
          )) {
            definitions.add('${datei.path} = #$wert');
            if (wert != soll) {
              befunde.add(
                '${datei.path}: ic_launcher_background ist #$wert, erwartet '
                '#$soll (dunkles Weltraum-Violett statt Himmelblau).',
              );
            }
          }
        }
        if (definitions.isEmpty) {
          befunde.add(
            'Keine colors.xml unter android/app/src/main/res definiert '
            'ic_launcher_background.',
          );
        }

        // (2) Die Kette vom Manifest zum Symbol: Die App nennt das Symbol,
        //     das Adaptive Icon nutzt die Farbe als Hintergrund und den
        //     Vordergrund als Vordergrund – nur so erreicht #3B1F8F den
        //     Launcher.
        final manifest = File(
          'android/app/src/main/AndroidManifest.xml',
        ).readAsStringSync();
        final symbole = RegExp(
          r'android:(?:roundIcon|icon)="([^"]+)"',
        ).allMatches(manifest).map((m) => m.group(1)!).toSet();
        if (!symbole.contains('@mipmap/ic_launcher')) {
          befunde.add(
            'Das Manifest verweist nicht auf @mipmap/ic_launcher '
            '(gefunden: ${symbole.join(', ')}).',
          );
        }
        for (final symbol in symbole) {
          if (symbol != '@mipmap/ic_launcher') {
            befunde.add(
              'Das Manifest verweist zusätzlich auf $symbol – die Icon-'
              'Definition ist damit nicht unverändert.',
            );
          }
        }

        final adaptive = File(
          'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml',
        ).readAsStringSync();
        if (!RegExp(
          r'<background\s+android:drawable="@color/ic_launcher_background"',
        ).hasMatch(adaptive)) {
          befunde.add(
            'mipmap-anydpi-v26/ic_launcher.xml nutzt '
            '@color/ic_launcher_background nicht als Hintergrund.',
          );
        }
        if (!RegExp(
          r'<foreground\s+android:drawable="@mipmap/ic_launcher_foreground"',
        ).hasMatch(adaptive)) {
          befunde.add(
            'mipmap-anydpi-v26/ic_launcher.xml nutzt '
            '@mipmap/ic_launcher_foreground nicht als Vordergrund.',
          );
        }

        expect(
          befunde,
          isEmpty,
          reason:
              'K2: @color/ic_launcher_background ist #$soll statt Himmelblau, '
              'und das Launcher-Symbol holt seinen Hintergrund von dort '
              '(gefunden: ${definitions.join(', ')}):\n${befunde.join('\n')}',
        );
      },
    );
  });

  testWidgets(
    'Foto des Launcher-Symbols: Adaptive Icon aus Hintergrundfarbe und '
    'Vordergrund maskiert wie im Launcher, Vordergründe und Legacy-Symbole je '
    'Dichte – Vorschau für den Vergleich mit V_muenz_icon.png (kein Kriterium)',
    (tester) async {
      alsAufloesung(tester, const Size(1920, 1200));

      // Bilder im echten Event-Loop dekodieren; fehlende Dateien bleiben
      // markiert (null), das Foto soll den Stand im Branch zeigen.
      final bilder = await tester.runAsync(() async {
        final vordergruende = <String, ui.Image?>{};
        final legacy = <String, ui.Image?>{};
        for (final eintrag in _dichten) {
          final dichte = eintrag.dichte;
          vordergruende[dichte] = await _dekodiereDatei(
            'android/app/src/main/res/mipmap-$dichte/ic_launcher_foreground.png',
          );
          legacy[dichte] = await _dekodiereDatei(
            'android/app/src/main/res/mipmap-$dichte/ic_launcher.png',
          );
        }

        // Der Vergleich des Issues (in AP4 entfernt) – nur solange er da ist.
        final referenz = await _dekodiereDatei(
          'design/neue-bilder/V_muenz_icon.png',
        );

        // Deckt der Vordergrund das Raster vollständig, ist die
        // Hintergrundfarbe im Launcher nicht zu sehen (nur eine Beobachtung
        // für den Vergleich, kein Kriterium).
        final alpha = await _kleinsterAlpha(vordergruende['xxxhdpi']);
        return (
          vordergruende: vordergruende,
          legacy: legacy,
          referenz: referenz,
          kleinsterAlpha: alpha,
        );
      });
      final vordergruende = bilder!.vordergruende;
      final legacy = bilder.legacy;
      final referenz = bilder.referenz;
      addTearDown(() {
        for (final bild in [
          ...vordergruende.values,
          ...legacy.values,
          referenz,
        ]) {
          bild?.dispose();
        }
      });

      // Fehlt der Hex-Wert (K2 meldet das), zeigt das Foto dunkles Grau.
      final hintergrund =
          _hintergrundFarbe() ?? _LauncherVorschau.hintergrundUnbekannt;
      final alphaHinweis = switch (bilder.kleinsterAlpha) {
        null => 'Vordergrund xxxhdpi nicht lesbar.',
        255 =>
          'Der Vordergrund ist an jedem Pixel deckend (Alpha 255): Die '
          'Hintergrundfarbe ist im Launcher nicht sichtbar, das Motiv bringt '
          'seinen Weltraum-Hintergrund selbst mit.',
        final alpha =>
          'Der Vordergrund hat durchsichtige Pixel (kleinster Alpha $alpha): '
          'Dort scheint die Hintergrundfarbe durch.',
      };

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          // Schrift der App (global geladen): Text im Foto lesbar.
          theme: ThemeData(fontFamily: 'Poppins', brightness: Brightness.dark),
          home: Scaffold(
            backgroundColor: _LauncherVorschau.nacht,
            body: _LauncherVorschau(
              hintergrund: hintergrund,
              vordergruende: vordergruende,
              legacy: legacy,
              referenz: referenz,
              alphaHinweis: alphaHinweis,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          '../../build/abnahme-bilder/ap1-launcher-symbol-quer_1920x1200.png',
        ),
      );
    },
  );
}

/// Die fünf Dichten mit der Android-Größe ihrer Launcher-Symbole: `mdpi`
/// 48 px (Symbol) bzw. 108 px (Vordergrund des Adaptive Icon, 108-dp-Raster),
/// je Stufe das 1,5-Fache.
const List<({String dichte, int symbolPx, int vordergrundPx})> _dichten = [
  (dichte: 'mdpi', symbolPx: 48, vordergrundPx: 108),
  (dichte: 'hdpi', symbolPx: 72, vordergrundPx: 162),
  (dichte: 'xhdpi', symbolPx: 96, vordergrundPx: 216),
  (dichte: 'xxhdpi', symbolPx: 144, vordergrundPx: 324),
  (dichte: 'xxxhdpi', symbolPx: 192, vordergrundPx: 432),
];

/// Die zwei Symbol-Dateien je Dichte.
enum _Datei {
  symbol('ic_launcher.png'),
  vordergrund('ic_launcher_foreground.png');

  const _Datei(this.name);

  /// Dateiname im mipmap-Ordner der Dichte.
  final String name;
}

/// PNG-Signatur (8 Bytes).
const String _pngSignatur = '\x89PNG\r\n\x1a\n';

/// IHDR-Block eines PNG: Breite, Höhe, Bittiefe und Farbtyp – oder `null`,
/// wenn der Block nicht an erster Stelle und 13 Bytes lang ist.
({int breite, int hoehe, int bitTiefe, int farbtyp})? _ihdr(Uint8List bytes) {
  final d = ByteData.sublistView(bytes);
  if (d.getUint32(8) != 13 ||
      String.fromCharCodes(bytes.sublist(12, 16)) != 'IHDR') {
    return null;
  }
  return (
    breite: d.getUint32(16),
    hoehe: d.getUint32(20),
    bitTiefe: bytes[24],
    farbtyp: bytes[25],
  );
}

/// Dekodiert [bytes] mit dem Bilddekoder der Engine – `null`, wenn er das
/// Bild nicht entziffern kann.
Future<ui.Image?> _dekodiere(Uint8List bytes) async {
  try {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  } catch (_) {
    return null;
  }
}

/// Dekodiert die Datei [pfad] – `null`, wenn sie fehlt oder kein Bild ist.
Future<ui.Image?> _dekodiereDatei(String pfad) async {
  final datei = File(pfad);
  if (!datei.existsSync()) return null;
  return _dekodiere(datei.readAsBytesSync());
}

/// Der kleinste Alpha-Wert der Pixel von [bild] (255 = überall deckend) –
/// `null`, wenn es kein Bild ist.
Future<int?> _kleinsterAlpha(ui.Image? bild) async {
  if (bild == null) return null;
  final bytes = await bild.toByteData(format: ui.ImageByteFormat.rawRgba);
  if (bytes == null) return null;
  var kleinster = 255;
  for (var i = 3; i < bytes.lengthInBytes; i += 4) {
    final alpha = bytes.getUint8(i);
    if (alpha < kleinster) kleinster = alpha;
  }
  return kleinster;
}

/// Alle `colors.xml` unter den Android-Ressourcen.
List<File> _colorsDateien() => Directory('android/app/src/main/res')
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.uri.pathSegments.last == 'colors.xml')
    .toList();

/// Farbwert `@color/ic_launcher_background` aus den Ressourcen, als Farbe –
/// oder `null`, wenn er nicht (als Hex-Wert) definiert ist.
Color? _hintergrundFarbe() {
  for (final datei in _colorsDateien()) {
    final werte = _farbWerte(
      datei.readAsStringSync(),
      'ic_launcher_background',
    );
    if (werte.isEmpty) continue;
    final hex = werte.first;
    if (hex.length != 6) return null;
    return Color(0xFF000000 | int.parse(hex, radix: 16));
  }
  return null;
}

/// Alle Werte der `<color name="…">`-Definitionen [name] in [xml], normiert
/// auf sechs Hex-Stellen (ohne `#`, ein Alpha-Präfix fällt weg).
List<String> _farbWerte(String xml, String name) => RegExp(
  '<color\\s+name="$name"\\s*>\\s*([^<]*?)\\s*</color>',
).allMatches(xml).map((m) => _normalisiereFarbe(m.group(1)!)).toList();

String _normalisiereFarbe(String roh) {
  var wert = roh.trim();
  while (wert.startsWith('#') || wert.startsWith('@')) {
    wert = wert.substring(1);
  }
  if (wert.length == 8) wert = wert.substring(2);
  return wert.toUpperCase();
}

/// Vorschau des Launcher-Symbols aus den Dateien im Branch: das Adaptive
/// Icon (Hintergrundfarbe + Vordergrund xxxhdpi) in zwei Launcher-Masken mit
/// dem Zuschnitt des Launchers (72 von 108 dp sichtbar), einmal randvoll,
/// daneben der Vorher/Nachher-Vergleich des Issues, darunter die Vordergründe
/// und die Legacy-Symbole je Dichte – fehlende Dateien sind markiert.
class _LauncherVorschau extends StatelessWidget {
  const _LauncherVorschau({
    required this.hintergrund,
    required this.vordergruende,
    required this.legacy,
    required this.referenz,
    required this.alphaHinweis,
  });

  /// Hintergrundfarbe des Adaptive Icon (aus `colors.xml`).
  final Color hintergrund;

  /// Satz dazu, ob der Vordergrund deckend ist (Alpha-Kanal des xxxhdpi-
  /// Vordergrunds) – eine deckende Ebene verdeckt die Hintergrundfarbe.
  final String alphaHinweis;

  /// Vordergrund je Dichte (null = Datei fehlt oder ist kein Bild).
  final Map<String, ui.Image?> vordergruende;

  /// Legacy-Symbol `ic_launcher.png` je Dichte (null = fehlt).
  final Map<String, ui.Image?> legacy;

  /// Vorher/Nachher-Vergleich des Issues, falls er noch im Branch liegt.
  final ui.Image? referenz;

  /// Nachtblauer Grund der Vorschau (wie die Kacheln in `V_muenz_icon.png`).
  static const Color nacht = Color(0xFF1E2235);

  /// Hintergrund, wenn colors.xml keinen Hex-Wert hergibt (K2 meldet das).
  static const Color hintergrundUnbekannt = Color(0xFF444444);

  static const Color _tinte = Color(0xFFFFFFFF);
  static const Color _gedaempft = Color(0xFFB9BED6);
  static const Color _fehlt = Color(0xFFFF7A6B);

  static const TextStyle _ueberschrift = TextStyle(
    color: _tinte,
    fontSize: 30,
    fontWeight: FontWeight.w700,
  );
  static const TextStyle _text = TextStyle(color: _gedaempft, fontSize: 20);
  static const TextStyle _abschnitt = TextStyle(
    color: _tinte,
    fontSize: 23,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle _bildunterschrift = TextStyle(
    color: _gedaempft,
    fontSize: 19,
  );

  @override
  Widget build(BuildContext context) {
    final vordergrundXxxhdpi = vordergruende['xxxhdpi'];
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Launcher-Symbol – Vorschau aus den Dateien im Branch '
            '(AP1, Issue „Neue Bilder übernehmen“)',
            style: _ueberschrift,
          ),
          const SizedBox(height: 8),
          Text(
            'Adaptive Icon: Hintergrund @color/ic_launcher_background = '
            '${_hex(hintergrund)} (colors.xml), darüber der Vordergrund '
            'mipmap-xxxhdpi/ic_launcher_foreground.png. Wie im Launcher: Vorder- '
            'und Hintergrund füllen das 108-dp-Raster, die Maske gibt nur die '
            'mittleren 72 dp frei (je Seite ein Sechstel abgeschnitten). '
            '$alphaHinweis Keine Prüfung – Hilfe für den Vergleich (K4).',
            style: _text,
          ),
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _mitBildunterschrift(
                'Kreis-Maske – wie der Launcher zuschneidet '
                '(72 von 108 dp sichtbar)',
                _launcherIcon(vordergrundXxxhdpi, 300, kreis: true),
                300,
              ),
              const SizedBox(width: 36),
              _mitBildunterschrift(
                'Abgerundetes Quadrat – wie der Launcher zuschneidet '
                '(72 von 108 dp sichtbar)',
                _launcherIcon(vordergrundXxxhdpi, 300, kreis: false),
                300,
              ),
              const SizedBox(width: 36),
              _mitBildunterschrift(
                'Abgerundetes Quadrat – Vordergrund randvoll (ohne Zuschnitt)',
                ClipRRect(
                  borderRadius: BorderRadius.circular(82),
                  child: _adaptiveIcon(vordergrundXxxhdpi, 300),
                ),
                300,
              ),
              if (referenz != null) ...[
                const SizedBox(width: 36),
                _mitBildunterschrift(
                  'Vergleich des Issues: design/neue-bilder/V_muenz_icon.png',
                  SizedBox(
                    width: 560,
                    height: 300,
                    child: RawImage(
                      image: referenz,
                      fit: BoxFit.contain,
                      filterQuality: ui.FilterQuality.high,
                    ),
                  ),
                  560,
                ),
              ],
            ],
          ),
          const SizedBox(height: 36),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _dichteBlock(
                'Vordergrund ic_launcher_foreground.png je Dichte '
                '(Android-Größe)',
                (eintrag) => _kachel(
                  vordergruende[eintrag.dichte],
                  '${eintrag.dichte} · ${eintrag.vordergrundPx} px',
                ),
              ),
              const SizedBox(width: 72),
              _dichteBlock(
                'Legacy-Symbole ic_launcher.png je Dichte (Launcher ohne '
                'Adaptive Icons)',
                (eintrag) => _kachel(
                  legacy[eintrag.dichte],
                  '${eintrag.dichte} · ${eintrag.symbolPx} px',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Eine Kachel je Dichte unter der Überschrift [titel]; [kachel] bekommt
  /// den Eintrag der Dichte und liefert das Bild dazu.
  Widget _dichteBlock(
    String titel,
    Widget Function(({String dichte, int symbolPx, int vordergrundPx}) eintrag)
    kachel,
  ) => SizedBox(
    width: 820,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titel, style: _abschnitt),
        const SizedBox(height: 12),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final eintrag in _dichten) ...[
              kachel(eintrag),
              const SizedBox(width: 20),
            ],
          ],
        ),
      ],
    ),
  );

  /// Das Adaptive Icon in der Kantenlänge [groesse]: Hintergrundfarbe,
  /// darüber der Vordergrund randvoll.
  Widget _adaptiveIcon(ui.Image? vordergrund, double groesse) => SizedBox(
    width: groesse,
    height: groesse,
    child: Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: hintergrund),
        if (vordergrund != null)
          RawImage(
            image: vordergrund,
            fit: BoxFit.cover,
            filterQuality: ui.FilterQuality.high,
          ),
      ],
    ),
  );

  /// Das Adaptive Icon, wie der Launcher es zeigt: Vorder- und Hintergrund
  /// füllen das 108-dp-Raster, die Maske ([kreis] oder abgerundetes Quadrat)
  /// gibt in der Kantenlänge [groesse] nur die mittleren 72 dp frei – je Seite
  /// fällt ein Sechstel des Vordergrunds weg.
  Widget _launcherIcon(ui.Image? vordergrund, double groesse, {required bool kreis}) {
    final raster = groesse * 108 / 72;
    final inhalt = SizedBox(
      width: groesse,
      height: groesse,
      child: OverflowBox(
        minWidth: raster,
        maxWidth: raster,
        minHeight: raster,
        maxHeight: raster,
        child: _adaptiveIcon(vordergrund, raster),
      ),
    );
    if (kreis) return ClipOval(child: inhalt);
    return ClipRRect(
      borderRadius: BorderRadius.circular(groesse * 0.27),
      child: inhalt,
    );
  }

  /// Bild (oder Platzhalter „fehlt“) mit Bildunterschrift: 108 px Kachel
  /// in einer 140 px breiten Spalte.
  static Widget _kachel(ui.Image? bild, String unterschrift) =>
      _mitBildunterschrift(
        unterschrift,
        Center(
          child: SizedBox(
            width: 108,
            height: 108,
            child: bild == null
                ? _fehltPlatzhalter
                : RawImage(
                    image: bild,
                    fit: BoxFit.contain,
                    filterQuality: ui.FilterQuality.high,
                  ),
          ),
        ),
        140,
      );

  /// Platzhalter für eine fehlende Datei.
  static const Widget _fehltPlatzhalter = DecoratedBox(
    decoration: BoxDecoration(
      border: Border.fromBorderSide(BorderSide(color: _fehlt, width: 3)),
      borderRadius: BorderRadius.all(Radius.circular(12)),
    ),
    child: Center(
      child: Text(
        'fehlt',
        style: TextStyle(
          color: _fehlt,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );

  static Widget _mitBildunterschrift(
    String text,
    Widget bild,
    double breite,
  ) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      bild,
      const SizedBox(height: 10),
      SizedBox(
        width: breite,
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: _bildunterschrift,
        ),
      ),
    ],
  );

  static String _hex(Color farbe) =>
      farbe.toARGB32().toRadixString(16).substring(2).toUpperCase();
}
