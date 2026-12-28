import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/main.dart' as app;

import '../helfer/bekannte_befunde.dart';
import '../helfer/pruefgroessen.dart';
import '../helfer/screen_pruefer.dart';
import '../ui/helpers/spiel_oeffnen.dart' show erstenCharakterErstellen, ziehe;
import '../ui/helpers/ui_checks.dart' show zielAufloesungen;
import 'sentry_kit.dart' show geraetNachbilden, ohneKommentare;
import 'ui2t2_kit.dart' show fotografieren;

/// Abnahme zu AP7 (Issue „Spielstand sicher speichern, …“) –
/// Akzeptanzkriterium 14: „Hochformat-Größen sind aus
/// test/helfer/pruefgroessen.dart entfernt; die Querformat-Prüfungen sind
/// vollständig erhalten.“ [test]
///
/// Die App läuft fest im Querformat (`main.dart` legt die Ausrichtung fest),
/// darum prüft die Testsuite kein Hochformat mehr. Diese Datei sieht im
/// Projekt nach, wie es im Branch liegt, und spielt den Ablauf nach:
///
/// 1. **Keine Hochformat-Größe** – `pruefgroessen` enthält genau die beiden
///    Querformat-Größen 1280×800 und 1920×1200 (kleinste und größte
///    Zielauflösung des Fire HD 10 / Lenovo Tab M10 Plus), und in der Datei
///    `test/helfer/pruefgroessen.dart` steht keine Hochformat-Größe mehr
///    (kein `Size(800, 1280)`, kein `hoch_…`).
/// 2. **Die App lässt kein Hochformat zu** – der echte Einstieg `main()`
///    fordert vom Gerät nur Querformat an (sonst dürften die Hochformat-
///    Prüfungen nicht entfallen).
/// 3. **Querformat vollständig** – für jeden Screen liegen die Goldens in
///    beiden Querformat-Prüfgrößen (die Feiern in der kleinsten), kein
///    Golden ist im Hochformat, und die Zielauflösungen der UI-Tests sind
///    genau die beiden Prüfgrößen.
/// 4. **Gespielt im Querformat** – das Kind öffnet die App auf der kleinsten
///    und der größten Prüfgröße: Charakter-Erstellung → „Fertig – los
///    geht's!“ → Spielwelt → Bank → 2 € einzahlen; dazu die Sparziel-Feier
///    und ihr „Juhu!“. Jeder Screen besteht die Screen-Prüfung ohne neuen
///    Befund.
///
/// Die vollständigen Querformat-Läufe (jeder Screen der App in beiden
/// Prüfgrößen) stehen in `test/ui/screen_pruefer_test.dart` und
/// `test/abnahme/ui2t2_ap1_screen_pruefer_test.dart`, die Golden-Vergleiche
/// in `test/ui/goldens_test.dart`; hier laufen die Abläufe mit Bildschirmfotos
/// nach `build/abnahme-bilder/` (kein Prüfkriterium).
///
/// UI-Überholung 2, Teil 3 (Issue #63, Akzeptanzkriterium 11): Das Golden-Set
/// hat seitdem zusätzlich drei Phone-Quer-Größen – 844×390, 926×428 und
/// 736×414 dp mit Safe-Area-Insets (oben 24, unten 34, links/rechts 47 dp) –
/// für „Münzen sortieren“ und den Ergebnis-Dialog „Geschafft!“. Auch sie sind
/// Querformat; ihre Prüfgrößen stehen in `phoneQuerGroessen` (zusammen mit den
/// Tablet-Größen in `alleQuerPruefgroessen`). Die Tablet-Prüfgrößen
/// `pruefgroessen` (1280×800, 1920×1200) bleiben davon unberührt – das Ziel
/// dieses Pakets (kein Hochformat, Querformat-Prüfungen erhalten) gilt
/// unverändert.
void main() {
  autoUpdateGoldenFiles = true;

  group('AK14: Hochformat-Größen sind aus pruefgroessen.dart entfernt', () {
    test('Die Prüfgrößen sind genau 1280×800 und 1920×1200 – beide im '
        'Querformat, keine Hochformat-Größe', () {
      final groessen =
          pruefgroessen
              .map(
                (p) =>
                    '${p.groesse.width.toInt()}×${p.groesse.height.toInt()}',
              )
              .toSet();
      expect(
        groessen,
        {'1280×800', '1920×1200'},
        reason:
            'Die Querformat-Prüfgrößen sind gegenüber dem Stand vor AP7 '
            'unverändert erhalten: kleinste und größte Zielauflösung im '
            'Querformat (AK14).',
      );
      expect(
        pruefgroessen,
        hasLength(2),
        reason:
            'Nur die beiden Querformat-Größen – die Hochformat-Größen '
            '800×1280 und 1200×1920 sind entfernt (AK14).',
      );
      for (final p in pruefgroessen) {
        expect(
          p.groesse.width,
          greaterThan(p.groesse.height),
          reason:
              'Die Prüfgröße „${p.name}“ ist breiter als hoch – eine Größe '
              'mit Höhe über Breite wäre Hochformat (AK14).',
        );
        expect(
          p.name,
          'quer_${p.groesse.width.toInt()}x${p.groesse.height.toInt()}',
          reason:
              'Der Name der Prüfgröße nennt Format und Größe – die Golden-'
              'Dateien heißen nach ihm (AK14).',
        );
      }
    });

    test('In test/helfer/pruefgroessen.dart steht keine Hochformat-Größe '
        'mehr: jede Size ist im Querformat, kein „hoch“-Name', () {
      final datei = File('${_projekt().path}/test/helfer/pruefgroessen.dart');
      expect(
        datei.existsSync(),
        isTrue,
        reason: 'Die Prüfgrößen liegen zentral in test/helfer/pruefgroessen.dart.',
      );
      // Nur ausführbarer Code und Zeichenketten zählen; Kommentare dürfen
      // die früheren Hochformat-Größen erwähnen.
      final code = ohneKommentare(datei.readAsStringSync());

      final groessen =
          RegExp(
                r'\bSize\s*\(\s*(\d+(?:\.\d+)?)\s*,\s*(\d+(?:\.\d+)?)\s*\)',
              ).allMatches(code).toList();
      expect(
        groessen,
        isNotEmpty,
        reason: 'Die Datei definiert ihre Prüfgrößen als Size(Breite, Höhe).',
      );
      for (final m in groessen) {
        final breite = double.parse(m[1]!);
        final hoehe = double.parse(m[2]!);
        expect(
          breite,
          greaterThan(hoehe),
          reason:
              'Size(${m[1]}, ${m[2]}) in test/helfer/pruefgroessen.dart ist '
              'eine Hochformat-Größe (AK14).',
        );
      }

      final hochformat =
          RegExp(
                r'hoch_|800\s*[x×]\s*1280|1200\s*[x×]\s*1920|portrait',
                caseSensitive: false,
              ).allMatches(code)
              .map((m) => m[0])
              .toSet()
              .toList();
      expect(
        hochformat,
        isEmpty,
        reason:
            'In test/helfer/pruefgroessen.dart stehen noch Hochformat-Größen '
            'oder ihr Namenspräfix (AK14): ${hochformat.join(', ')}',
      );
    });
  });

  testWidgets(
    'AK14: Die App lässt kein Hochformat zu – der echte Einstieg main() '
    'fordert vom Gerät nur Querformat an',
    (tester) async {
      // Gerät nachbilden (wie in der Sentry-Abnahme): Der Spielstand landet
      // in einem echten Temporärverzeichnis, die App läuft mit ihren
      // produktiven Diensten über den echten Einstieg `main()`.
      final speicher =
          Directory.systemTemp.createTempSync('muenzrakete_ap7_querformat_');
      addTearDown(() {
        try {
          speicher.delete(recursive: true);
        } on FileSystemException {
          // Reste im Temporärverzeichnis sind für die Prüfung ohne Belang.
        }
      });
      geraetNachbilden(speicher);

      // Die Ausrichtungs-Anfrage der App am Gerät mitschreiben: SystemChrome
      // spricht über den Kanal „flutter/platform“ (JSON).
      const kanal = OptionalMethodChannel('flutter/platform', JSONMethodCodec());
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final aufrufe = <MethodCall>[];
      messenger.setMockMethodCallHandler(kanal, (aufruf) async {
        aufrufe.add(aufruf);
        return 1;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(kanal, null));

      // Fire HD 10 quer (1920×1200 px, DPR 1,5 → 1280×800 dp).
      tester.view.physicalSize = const Size(1920, 1200);
      tester.view.devicePixelRatio = 1.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      bool sichtbar(String schluessel) =>
          find.byKey(Key(schluessel)).evaluate().isNotEmpty;

      await tester.runAsync(() async {
        await app.main();
        // runApp hängt den Baum an, der Spielstand wird aus der Datei geladen.
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      for (var versuch = 0; versuch < 300 && !sichtbar('start_button'); versuch++) {
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
      }
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('start_button')),
        findsOneWidget,
        reason: 'Die App ist über den echten Einstieg gestartet.',
      );

      final ausrichtung =
          aufrufe
              .where((a) => a.method == 'SystemChrome.setPreferredOrientations')
              .toList();
      expect(
        ausrichtung,
        hasLength(1),
        reason:
            'Beim Start legt die App die Ausrichtung genau einmal fest '
            '(gefundene Anrufe: '
            '${aufrufe.map((a) => a.method).join(', ')}).',
      );
      final argumente = ausrichtung.single.arguments;
      expect(argumente, isA<List<dynamic>>());
      final orientierungen = (argumente as List<dynamic>).cast<String>().toList();
      expect(
        orientierungen,
        ['DeviceOrientation.landscapeLeft', 'DeviceOrientation.landscapeRight'],
        reason:
            'Die App erlaubt nur Querformat – keine Hochformat-Ausrichtung '
            '(AK14).',
      );
      expect(
        orientierungen.any((o) => o.toLowerCase().contains('portrait')),
        isFalse,
        reason: 'Keine Hochformat-Ausrichtung in der Anfrage (AK14).',
      );

      // Die Sound-Player des produktiven Starts warten auf ein „prepared“ des
      // (nachgebildeten) Geräts, das nie kommt – ihre Vorbereitungs-Frist
      // (30 s) läuft ab, bevor der Test endet.
      await tester.pump(const Duration(seconds: 31));
    },
  );

  group('AK14: Die Querformat-Prüfungen sind vollständig erhalten', () {
    test('Jeder Screen hat Goldens in beiden Querformat-Prüfgrößen, die '
        'Feiern in der kleinsten – kein Golden im Hochformat', () {
      final ordner = Directory('${_projekt().path}/test/ui/goldens');
      expect(
        ordner.existsSync(),
        isTrue,
        reason: 'Die Goldens liegen unter test/ui/goldens.',
      );
      final pngs =
          ordner
              .listSync()
              .whereType<File>()
              .map((f) => f.uri.pathSegments.last)
              .where((name) => name.endsWith('.png'))
              .toList()
            ..sort();
      expect(pngs, isNotEmpty, reason: 'Es gibt Vergleichsbilder.');

      // Vollständig: jeder Screen in jeder Prüfgröße, jede Feier in der
      // kleinsten – so lagen die Querformat-Goldens schon vor AP7.
      final fehlend = <String>[];
      for (final screen in _screensJePruefgroesse) {
        for (final groesse in pruefgroessen) {
          final datei = '${screen}_${groesse.name}.png';
          if (!pngs.contains(datei)) fehlend.add(datei);
        }
      }
      for (final feier in _feiernNurKleinsteGroesse) {
        final datei = '${feier}_${querKlein.name}.png';
        if (!pngs.contains(datei)) fehlend.add(datei);
      }
      // UI-Überholung 2, Teil 3 (Issue #63, AK11): „Münzen sortieren“ und
      // der Ergebnis-Dialog „Geschafft!“ liegen zusätzlich in den drei
      // Phone-Quer-Größen mit Safe-Area-Insets.
      for (final screen in _phoneQuerScreens) {
        for (final groesse in phoneQuerGroessen) {
          final datei = '${screen}_${groesse.name}.png';
          if (!pngs.contains(datei)) fehlend.add(datei);
        }
      }
      expect(
        fehlend,
        isEmpty,
        reason:
            'Querformat-Goldens fehlen – die Querformat-Prüfung dieses '
            'Screens ist nicht vollständig erhalten (AK14), bzw. die drei '
            'Phone-Quer-Größen sind nicht für „Münzen sortieren“ und den '
            'Ergebnis-Dialog im Golden-Set (AK11, Issue #63): '
            '${fehlend.join(', ')}',
      );

      // Kein Golden im Hochformat: im Namen und im Pixelmaß.
      final befunde = <String>[];
      final imNamen = RegExp(r'^(.+)_(quer|hoch)_(\d+)x(\d+)\.png$');
      for (final name in pngs) {
        final m = imNamen.firstMatch(name);
        if (m == null) {
          befunde.add('$name nennt weder quer_ noch hoch_ mit einer Größe.');
          continue;
        }
        final (breite: b, hoehe: h) = _pngGroesse(File('${ordner.path}/$name'));
        if (b <= h) befunde.add('$name ist $b×$h Pixel – Hochformat.');
        if (m[2] != 'quer') befunde.add('$name trägt das Präfix „${m[2]}_“.');
        if ('${m[3]}x${m[4]}' != '${b.toInt()}x${h.toInt()}') {
          befunde.add('$name ist $b×$h Pixel statt ${m[3]}×${m[4]}.');
        }
        final groesse = '${m[2]}_${m[3]}x${m[4]}';
        // Gültige Prüfgrößen: die Tablet-Größen (pruefgroessen) und – seit
        // UI-Überholung 2, Teil 3 (Issue #63, AK11) – die drei Phone-Quer-
        // Größen (phoneQuerGroessen); zusammen alleQuerPruefgroessen.
        if (!alleQuerPruefgroessen.any((g) => g.name == groesse)) {
          befunde.add(
            '$name nennt keine Querformat-Prüfgröße aus '
            'test/helfer/pruefgroessen.dart (Tablet- oder Phone-Quer-Größen).',
          );
        }
      }
      expect(
        befunde,
        isEmpty,
        reason:
            'Goldens außerhalb der Querformat-Prüfgrößen (AK14): '
            '${befunde.join(' ')}',
      );
    });

    test('Die Zielauflösungen der UI-Tests sind genau die beiden '
        'Querformat-Prüfgrößen', () {
      expect(
        [
          for (final v in zielAufloesungen) (v.name, v.groesse),
        ],
        [
          for (final p in pruefgroessen) (p.name, p.groesse),
        ],
        reason:
            'Die Screen-Tests der Entwicklung laufen über dieselben '
            'Querformat-Größen wie der Screen-Prüfer – keine eigene '
            'Hochformat-Größe (AK14).',
      );
    });

    for (final groesse in pruefgroessen) {
      testWidgets(
        'AK14: Kind spielt im Querformat auf ${groesse.name} – Charakter '
        'erstellen → Spielwelt → Bank → 2 € einzahlen; Sparziel-Feier feiern '
        'und schließen: jeder Screen ohne neuen Befund',
        (tester) async {
          final faelle = {for (final f in screenFaelle()) f.name: f};
          alsPruefgroesse(tester, groesse);

          // 1. Erster Start ohne Spielstand: die Charakter-Erstellung.
          await faelle['start_erstellung']!.oeffnen(tester);
          expect(
            tester.view.physicalSize.width,
            greaterThan(tester.view.physicalSize.height),
            reason: 'Der Screen entsteht im Querformat (AK14).',
          );
          await _pruefeOhneNeuenBefund(tester, faelle['start_erstellung']!);
          await _foto(tester, 'ap7-start-erstellung-${groesse.name}');

          // 2. „Fertig – los geht's!“ → Alter → die Spielwelt.
          await erstenCharakterErstellen(tester);
          expect(
            find.byKey(const Key('welt_zurueck_button')),
            findsOneWidget,
            reason: 'Das Kind steht in der Spielwelt.',
          );
          await _pruefeOhneNeuenBefund(tester, faelle['welt']!);
          await _foto(tester, 'ap7-spielwelt-${groesse.name}');

          // 3. Die Bank-Kachel öffnet die Bank.
          await tester.tap(find.byKey(const Key('ort_karte_bank')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.byKey(const Key('ort_screen_bank')),
            findsOneWidget,
            reason: 'Die Bank-Kachel öffnet die Bank.',
          );
          await _pruefeOhneNeuenBefund(tester, faelle['ort_bank']!);
          await _foto(tester, 'ap7-bank-${groesse.name}');

          // 4. Das Kind zahlt 2 € ein – der Kontostand wächst sichtbar.
          await ziehe(
            tester,
            find.byKey(const Key('geldsack_200')),
            find.byKey(const Key('sparschwein_einzahlen')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.text('2,00 € / 5,00 €'),
            findsOneWidget,
            reason:
                'Die Einzahlung von 2 € in das leere Schwein (Ziel 5 €) '
                'steht sofort im Kontostand.',
          );
          expect(
            tester.takeException(),
            isNull,
            reason: 'Beim Einzahlen darf keine Layout-Exception fliegen.',
          );

          // 5. Die Sparziel-Feier: App mit Spielstand (3 € im Schwein) öffnen,
          //    die letzten 2 € einzahlen, feiern.
          final feier = faelle['sparziel_feier']!;
          await feier.oeffnen(tester);
          expect(
            find.text('Dein Sparziel ist erreicht!'),
            findsOneWidget,
            reason: 'Die Einzahlung erreicht das Sparziel – die Feier steht.',
          );
          await _pruefeOhneNeuenBefund(tester, feier);
          await _foto(tester, 'ap7-sparziel-feier-${groesse.name}');

          // 6. „Juhu!“ schließt die Feier.
          await tester.tap(find.byKey(const Key('sparziel_feier_weiter')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.byKey(const Key('sparziel_feier')),
            findsNothing,
            reason: '„Juhu!“ schließt die Sparziel-Feier.',
          );
          expect(
            tester.takeException(),
            isNull,
            reason: 'Beim Schließen der Feier darf keine Layout-Exception '
                'fliegen.',
          );
        },
      );
    }
  });
}

/// Screens mit einem Golden in jeder Prüfgröße (Präfix der Golden-Datei in
/// `test/ui/goldens`; die Spielwelt heißt dort `welt_`, die Garderobe aus
/// historischen Gründen `charakter_`).
const _screensJePruefgroesse = [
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
];

/// Feiern mit einem Golden nur in der kleinsten Prüfgröße.
const _feiernNurKleinsteGroesse = ['bank_feier', 'levelup_feier'];

/// Screens mit einem Golden zusätzlich in jeder der drei Phone-Quer-Größen
/// mit Safe-Area-Insets (UI-Überholung 2, Teil 3 – AP4, Akzeptanzkriterium
/// 11: „Münzen sortieren“ und Ergebnis-Dialog „Geschafft!“).
const _phoneQuerScreens = ['minispiel_geldstadt', 'belohnung'];

/// Der Screen [fall] besteht die Screen-Prüfung (Kriterien 1–5 nach Ende
/// aller Animationen) ohne Befund außerhalb der Befund-Listen.
Future<void> _pruefeOhneNeuenBefund(WidgetTester tester, ScreenFall fall) async {
  final befunde = await pruefeScreen(
    tester,
    screen: fall.name,
    modal: fall.modal,
  );
  final abgleich = gleicheBefundeAb(
    screen: fall.name,
    gefunden: befunde,
    bekannt: bekannteBefunde[fall.name] ?? const {},
    ausnahmen: ausnahmen,
  );
  expect(
    abgleich.neu,
    isEmpty,
    reason:
        '„${fall.name}“ im Querformat: neuer Befund der Screen-Prüfung – '
        'die Querformat-Prüfung meldet einen Fehler (AK14): '
        '${befundeAlsQuelltext(abgleich.neu)}',
  );
  expect(
    abgleich.veraltet,
    isEmpty,
    reason:
        '„${fall.name}“: Diese Einträge der Befund-Liste treten nicht mehr '
        'auf – bitte entfernen: ${abgleich.veraltet.join(', ')}',
  );
}

/// Bildschirmfoto nach `build/abnahme-bilder/` – kein Prüfkriterium, ein
/// misslungenes Foto lässt den Test nicht scheitern.
Future<void> _foto(WidgetTester tester, String name) async {
  try {
    await fotografieren(tester, name);
  } on TestFailure catch (fehler) {
    printOnFailure('Bildschirmfoto „$name“ nicht entstanden: $fehler');
  }
}

/// Pixelmaße einer PNG-Datei aus dem IHDR-Chunk (Bytes 16–23).
({int breite, int hoehe}) _pngGroesse(File datei) {
  final bytes = datei.readAsBytesSync();
  expect(
    bytes.sublist(0, 8),
    [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
    reason: '${datei.path} ist keine PNG-Datei.',
  );
  final kopf = ByteData.sublistView(bytes);
  return (
    breite: kopf.getUint32(16),
    hoehe: kopf.getUint32(20),
  );
}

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
