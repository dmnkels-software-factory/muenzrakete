import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart' show MuenzRaketeApp;
import 'package:muenzrakete/main.dart' as app;

import '../helfer/alters_abfrage.dart' show alterBeantworten;
import 'sentry_kit.dart' show geraetNachbilden;
import 'ui2t2_kit.dart' show fotografieren;

/// Abnahme zu AP1 (Issue „Statusleiste und Benachrichtigungen bleiben im
/// Spiel sichtbar“) – Akzeptanzkriterium 1: „Beim Start sendet die App
/// `SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky)` über
/// den Platform-Kanal; der Abnahmetest in `test/abnahme/` fängt
/// `SystemChannels.platform` ab und belegt das.“ [test]
///
/// Die Testumgebung hat kein Gerät: Ob Status- und Navigationsleiste auf dem
/// Bildschirm verschwinden, ist nur dort sichtbar (AK2, manuell). Was sich hier
/// prüfen lässt, ist der Auftrag, den die App dem Gerät dafür gibt – und zwar
/// auf dem Weg, den ein Kind geht: Der echte Einstieg `main()` startet die App
/// mit ihren produktiven Diensten (Gerät nachgebildet wie in der
/// Fehlerberichte-Abnahme), und der Platform-Kanal „flutter/platform“
/// (`SystemChannels.platform`), über den SystemChrome spricht, bekommt einen
/// aufzeichnenden Handler. Das Kind öffnet die App auf beiden Tablet-Ziel-
/// auflösungen des Projekts (1280×800 dp wie das Fire HD 10 mit 1920×1200 px
/// bei DPR 1,5; 1920×1200 dp):
///
/// 1. **Start** – als `SystemChrome.setEnabledSystemUIMode` beim Gerät
///    eingeht, hängt die App noch nicht im Baum (`runApp` kommt danach): Der
///    Modus steht also, bevor der erste Frame erscheint. Gesendet wird genau
///    `SystemUiMode.immersiveSticky`, und zwar nach der Querformat-Ausrichtung.
/// 2. **Erster Screen** – die Charakter-Erstellung steht (Start-Button).
/// 3. **Spielen** – „Fertig – los geht's!“ → Alter → Spielwelt: Die App hat
///    keinem anderen Modus gesendet, die Leisten nicht zurückgeholt – sie
///    bleibt im Vollbild.
///
/// Dazu Bildschirmfotos nach `build/abnahme-bilder/` (kein Prüfkriterium).
void main() {
  autoUpdateGoldenFiles = true;

  /// Der Modus, wie `SystemChrome.setEnabledSystemUIMode` ihn sendet
  /// (`mode.toString()`).
  const immersiveSticky = 'SystemUiMode.immersiveSticky';

  /// Methoden von SystemChrome, die den System-UI-Modus festlegen oder die
  /// Leisten zurückholen würden.
  const modusMethoden = {
    'SystemChrome.setEnabledSystemUIMode',
    'SystemChrome.setEnabledSystemUIOverlays',
    'SystemChrome.restoreSystemUIOverlays',
  };

  bool sichtbar(String schluessel) =>
      find.byKey(Key(schluessel)).evaluate().isNotEmpty;

  /// Temporäres Geräte-Verzeichnis mit automatischer Bereinigung.
  Directory geraeteSpeicher(String praefix) {
    final speicher = Directory.systemTemp.createTempSync(praefix);
    addTearDown(() async {
      try {
        await speicher.delete(recursive: true);
      } on FileSystemException {
        // Reste im Temporärverzeichnis sind für die Prüfung ohne Belang.
      }
    });
    return speicher;
  }

  /// Pumpt, bis [bereit] zutrifft – zwischen den Schritten bekommt der echte
  /// Event-Loop Zeit für Datei-Zugriffe und Asset-Laden.
  Future<void> warteBis(WidgetTester tester, bool Function() bereit) async {
    for (var versuch = 0; versuch < 300; versuch++) {
      await tester.pump();
      if (bereit()) return;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    fail('Die App hat nach 6 s echten Wartens nicht reagiert.');
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` – kein Prüfkriterium, ein
  /// misslungenes Foto lässt den Test nicht scheitern.
  Future<void> foto(WidgetTester tester, String name) async {
    try {
      await fotografieren(tester, name);
    } on TestFailure catch (fehler) {
      printOnFailure('Bildschirmfoto „$name“ nicht entstanden: $fehler');
    }
  }

  // Beide Tablet-Zielauflösungen des Projekts (test/helfer/pruefgroessen.dart):
  // das Fire HD 10 zeigt 1280×800 dp auf 1920×1200 px (DPR 1,5), die größte
  // Prüfgröße läuft mit DPR 1.
  const ziele = [
    (name: 'quer_1280x800', pixel: Size(1920, 1200), dpr: 1.5),
    (name: 'quer_1920x1200', pixel: Size(1920, 1200), dpr: 1.0),
  ];

  for (final ziel in ziele) {
    testWidgets(
      'AK1: Kind öffnet die App auf ${ziel.name} – beim Start sendet die App '
      'SystemUiMode.immersiveSticky an das Gerät, bevor der erste Screen '
      'erscheint und nach der Querformat-Ausrichtung; beim Spielen bleibt es '
      'beim Vollbild',
      (tester) async {
        tester.view.physicalSize = ziel.pixel;
        tester.view.devicePixelRatio = ziel.dpr;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        geraetNachbilden(geraeteSpeicher('muenzrakete_vollbild_${ziel.name}_'));

        // SystemChrome (flutter/platform) aufzeichnen: jeden Aufruf mit
        // Methode und Argumenten festhalten, das Gerät antwortet mit Erfolg.
        // Dieser Handler ersetzt den antwortenden des nachgebildeten Geräts
        // (gleicher Kanal).
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        final aufrufe = <MethodCall>[];
        // Hing die App schon im Baum, als der Modus gesendet wurde? Wird im
        // Moment des Aufrufs festgehalten.
        var appImBaumBeimModus = true;
        messenger.setMockMethodCallHandler(SystemChannels.platform, (aufruf) async {
          if (aufruf.method == 'SystemChrome.setEnabledSystemUIMode') {
            appImBaumBeimModus = find.byType(MuenzRaketeApp).evaluate().isNotEmpty;
          }
          aufrufe.add(aufruf);
          return 1;
        });
        addTearDown(
          () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
        );

        Iterable<MethodCall> modusAufrufe() =>
            aufrufe.where((a) => modusMethoden.contains(a.method));

        // 1. Start über den echten Einstieg `main()`.
        tester.binding.scheduleFrame();
        await tester.pump();
        await tester.runAsync(() async {
          await app.main();
          // runApp hängt den Baum an, der Spielstand wird aus der Datei geladen.
          await Future<void>.delayed(const Duration(milliseconds: 100));
        });

        final modus = aufrufe
            .where((a) => a.method == 'SystemChrome.setEnabledSystemUIMode')
            .toList();
        expect(
          modus,
          isNotEmpty,
          reason: 'Beim Start aktiviert die App den immersiven Vollbild-Modus – '
              'Status- und Navigationsleiste bleiben im Spiel weg (AK1). '
              'Gesendete SystemChrome-Aufrufe: '
              '${aufrufe.map((a) => a.method).join(', ')}',
        );
        expect(
          appImBaumBeimModus,
          isFalse,
          reason: 'Der Vollbild-Modus ging dem Gerät ein, bevor die App im '
              'Baum hing (vor runApp) – der erste Screen erscheint im '
              'Vollbild, nicht erst einen Frame nach den Leisten (AK1).',
        );
        expect(
          modus.single.arguments,
          immersiveSticky,
          reason: 'Gesendet wird genau SystemUiMode.immersiveSticky (AK1): '
              'Leisten bleiben weg, Wischen vom Rand blendet sie kurz ein '
              '(Argumente: ${modus.single.arguments}).',
        );
        final ausrichtung = aufrufe
            .where((a) => a.method == 'SystemChrome.setPreferredOrientations')
            .toList();
        expect(
          ausrichtung,
          hasLength(1),
          reason: 'Die Querformat-Ausrichtung wird beim Start genau einmal '
              'gesetzt (gefundene Aufrufe: ${ausrichtung.length}).',
        );
        expect(
          aufrufe.indexOf(modus.single),
          greaterThan(aufrufe.indexOf(ausrichtung.single)),
          reason: 'vollbildAktivieren() läuft nach setPreferredOrientations, wie '
              'es das Issue vorgibt (AK1).',
        );

        // 2. Erster Screen: die Charakter-Erstellung steht.
        await warteBis(tester, () => sichtbar('start_button'));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('start_button')),
          findsOneWidget,
          reason: 'Der erste Screen erscheint nach dem Vollbild-Aufruf: die '
              'App ist im Vollbild gestartet.',
        );
        expect(
          find.text("Fertig – los geht's!"),
          findsOneWidget,
          reason: 'Es ist die Charakter-Erstellung – der erste Screen der App.',
        );
        await foto(tester, 'ap1-vollbild-start-${ziel.name}');

        // 3. Spielen: „Fertig – los geht's!“ → Alter → Spielwelt.
        await tester.tap(find.byKey(const Key('start_button')));
        await alterBeantworten(tester, 7);
        await warteBis(tester, () => sichtbar('welt_zurueck_button'));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Das Kind steht in der Spielwelt.',
        );
        await foto(tester, 'ap1-vollbild-spielwelt-${ziel.name}');

        expect(
          modusAufrufe().map((a) => '${a.method} ${a.arguments}').toList(),
          ['SystemChrome.setEnabledSystemUIMode $immersiveSticky'],
          reason: 'Vom Start bis zum Spielen hat die App dem Gerät genau einmal '
              'den Modus gesetzt – immersiveSticky – und weder einen anderen '
              'Modus gesendet noch die Leisten zurückgeholt (AK1): die App '
              'bleibt im Vollbild.',
        );
        expect(
          tester.takeException(),
          isNull,
          reason: 'Beim Start und Spielen darf keine Layout-Exception fliegen.',
        );

        // Die Sound-Player des produktiven Starts warten auf ein „prepared“ des
        // (nachgebildeten) Geräts, das nie kommt – ihre Vorbereitungs-Frist
        // (30 s) läuft ab, bevor der Test endet.
        await tester.pump(const Duration(seconds: 31));
      },
    );
  }
}
