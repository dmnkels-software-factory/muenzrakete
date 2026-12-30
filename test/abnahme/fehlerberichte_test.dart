import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/fehlerberichte.dart';
import 'package:muenzrakete/main.dart' as app;
import 'package:sentry_flutter/sentry_flutter.dart';

import '../helfer/alters_abfrage.dart';
import '../ui/helpers/ui_checks.dart' show LayoutWaechter, alsAufloesung;
import 'sentry_kit.dart';
import 'ui_kit.dart' show pumpeFuerGolden;

/// Regressionssuite Fehlerberichte (Issue „Testsuite verschlanken“, AP7).
///
/// Die Abnahmetests zu den Fehlerberichten an Sentry liegen seit AP7 in genau
/// dieser einen Datei. Sie fasst acht frühere Dateien mit zusammen 36 Tests
/// zusammen (welcher frühere Test worauf zeigt, steht in `test/REGRESSION.md`):
/// `sentry_ap1_einbindung_und_schluessel_test` (AK1–AK2: Paket-Einbindung,
/// Bau-Variablen, kein Schlüssel im Code, `fehlerberichteAktiv`, Start mit
/// Platzhalter),
/// `sentry_ap1_datenschutz_optionen_test` (AK4: Datenschutz-Optionen,
/// Breadcrumb-Filter, kein Replay/Feedback),
/// `sentry_ap1_start_ohne_schluessel_test` und
/// `sentry_ap1_startbildschirm_wie_zuvor_test` (AK3: echter Start ohne
/// Schlüssel in beiden Querformat-Prüfgrößen 1280×800 und 1920×1200,
/// Charaktererstellung, Begrüßung, Neustart, `meldeFehler`),
/// `sentry_ap2_fangstellen_melden_test` (AK6: statischer Scan aller
/// `try/catch`-Stellen und `meldeFehler`/`rethrow` sowie gespielte Abläufe
/// bei nicht beschreibbarem Speicher und ohne Sprache/Audio),
/// `sentry_ap2_internet_berechtigung_test` (AK7: `android.permission.INTERNET`
/// als einzige neue Berechtigung in Manifesten und Release-APK),
/// `sentry_ap2_kein_test_startet_sentry_test` (AK8: kein Test initialisiert
/// Sentry) und
/// `sentry_ap4_ohne_sitzungen_und_geraete_id_test` (Fehlerberichte AP4
/// AK7–AK9: Sitzungsverfolgung aus, keine native Android-Aktivierung, keine
/// Nutzer-/Geräte-/Installations-Kennung inkl. Transport-Gegenprobe,
/// widerspruchsfreie README-Beschreibung).
///
/// Jede aktuelle Funktion der Fehlerberichte hat hier genau einen
/// Regressionstest; kein Test initialisiert Sentry. Entfallen sind doppelte
/// statische und Ablauf-Prüfungen über mehrere Dateien sowie die nebenbei
/// gemachten Bildschirmfotos (kein Prüfkriterium; die Golden-Vergleiche liegen
/// seit AP1 in `test/ui/goldens_test.dart` und
/// `test/langsam/goldens_langsam_test.dart`).
///
/// Funktion → Testname (jede Zeile nennt genau einen Test dieser Datei):
///
/// - Einbindung von sentry_flutter und Bau-Variablen ohne Schlüssel im Code (Sentry AP1 AK1): Paket direkt in pubspec.yaml, pubspec.lock und Paketplan eingebunden, DSN und Umgebung (Standard „test“) nur aus String.fromEnvironment, kein zweiter Weg und keine Adresse im Quellcode → „Einbindung von sentry_flutter und Bau-Variablen: Paket direkt eingebunden, DSN und Umgebung mit Standard „test“ nur aus String.fromEnvironment, kein Schlüssel, keine Adresse und kein zweiter Weg im Quellcode“
/// - Entscheidung fehlerberichteAktiv und Start mit Platzhalter (Sentry AP1 AK2): leerer Schlüssel und Platzhalter {fehlerberichte.dsn} sind aus, https://-Adresse ist an; mit Platzhalter startet die App wie bisher und Sentry bleibt aus → „fehlerberichteAktiv und Start mit Platzhalter {fehlerberichte.dsn}: leer und Platzhalter sind aus, https://-Adresse ist an – die App startet wie bisher in die Spielwelt und Sentry bleibt aus“
/// - Echter Start ohne Schlüssel auf 1280×800 mit Charaktererstellung, Begrüßung, Neustart und meldeFehler (Sentry AP1 AK3): Startbildschirm ohne Overflow, Spielstand auf dem Gerät, Neustart direkt in die Spielwelt, Sentry bleibt durchgehend aus → „Echter Start ohne Schlüssel auf 1280×800: Charaktererstellung und Begrüßung erscheinen wie zuvor ohne Overflow, Spielstand überlebt den Neustart, meldeFehler bleibt wirkungslos und Sentry bleibt aus“
/// - Echter Start ohne Schlüssel auf 1920×1200 (Sentry AP1 AK3): Charaktererstellung und Begrüßung erscheinen über den echten Einstieg wie zuvor ohne Overflow, Sentry bleibt aus → „Echter Start ohne Schlüssel auf 1920×1200: Charaktererstellung und Begrüßung erscheinen über den echten Einstieg wie zuvor ohne Overflow, Sentry bleibt aus“
/// - Datenschutz-Optionen ohne Replay, Feedback und Interaktions-Breadcrumbs (Sentry AP1 AK4, Fehlerberichte AP4 AK8): environment aus dem Bau (test und produktion), sendDefaultPii, attachScreenshot, attachViewHierarchy, tracesSampleRate, Session Replay, Nutzerfeedback und Interaktions-Breadcrumbs bleiben aus → „Datenschutz-Optionen der Fehlerberichte: environment aus dem Bau, sendDefaultPii, Screenshots, View-Hierarchie, Tracing, Interaktions-Breadcrumbs, Session Replay und Nutzerfeedback sind aus – auch im Quellcode“
/// - Breadcrumb-Filter (Sentry AP1 AK4): Nur Navigation sowie error- und fatal-Fehler kommen durch – Texte aus der Oberfläche, Eingaben, Netzwerk, Lebenszyklus, Warnungen und null werden verworfen → „Breadcrumb-Filter der Fehlerberichte: Nur Navigation sowie error- und fatal-Fehler kommen durch, Texte aus der Oberfläche, Eingaben, Netzwerk, Lebenszyklus und Warnungen werden verworfen“
/// - Fangstellen unter lib/ melden über meldeFehler oder reichen weiter (Sentry AP2 AK6): Jede catch-Klausel meldet oder reicht per rethrow weiter, kein try ohne catch, meldeFehler ist der einzige Weg zu captureException mit Fehler und Stacktrace, jeder Aufrufer von speichern()/save() fängt und meldet → „Fangstellen unter lib/: Jede catch-Klausel meldet über das einzige meldeFehler (mit Fehler und Stacktrace) oder reicht als DateiPersistenz.speichern an meldende Aufrufer weiter – kein try ohne catch“
/// - Gespielter Ablauf bei nicht beschreibbarem Speicher (Sentry AP2 AK6): Start, Charakter erstellen, Spielwelt, Haus-Button und neu öffnen laufen ohne Absturz weiter, Sentry bleibt aus → „Gespielter Ablauf bei nicht beschreibbarem Speicher: Start, Charakter erstellen, Spielwelt, Haus-Button und neu öffnen laufen ohne Absturz weiter, Sentry bleibt aus“
/// - Gespielter Ablauf ohne Sprachausgabe und ohne Audio (Sentry AP2 AK6): Trotz Fehlern auf TTS- und Audio-Kanälen laufen Start, Charakter erstellen, Spielwelt mit gespeichertem Spielstand und Haus-Button ohne Absturz weiter, Sentry bleibt aus → „Gespielter Ablauf ohne Sprachausgabe und ohne Audio: Start, Charakter erstellen, Spielwelt mit gespeichertem Spielstand und Haus-Button laufen ohne Absturz weiter, Sentry bleibt aus“
/// - INTERNET als einzige Berechtigung in Android-Manifesten und Release-APK (Sentry AP2 AK7): App-Manifest und alle Manifeste unter android/ erklären nur INTERNET, ein vorhandenes Release-APK und sein Merger-Bericht enthalten keine weitere neue Berechtigung → „INTERNET als einzige Berechtigung: App-Manifest, alle Manifeste unter android/ und ein vorhandenes Release-APK enthalten nur INTERNET und keine weitere neue Berechtigung“
/// - Kein Test initialisiert Sentry (Sentry AP2 AK8): Keine Datei unter test/ ruft die Initialisierung auf, startet die App mit aktivem https://-Schlüssel oder setzt den Schlüssel über die Bau-Option → „Kein Test initialisiert Sentry: Keine Datei unter test/ ruft die Initialisierung auf, startet die App mit https://-Schlüssel oder setzt den Schlüssel über die Bau-Option“
/// - Sitzungsverfolgung aus, einzige Initialisierung mit appRunner und keine native Aktivierung unter android/ (Sentry AP1 AK1/AK4, Fehlerberichte AP4 AK7): enableAutoSessionTracking ist gegen den Paket-Standard in allen Umgebungen und überall unter lib/ aus, genau eine Initialisierungsstelle mit appRunner und konfiguriereSentryOptions, keine native Aktivierung in Manifest, Gradle oder Kotlin/Java → „Sitzungsverfolgung aus, einzige Initialisierung mit appRunner und keine native Android-Aktivierung: enableAutoSessionTracking ist aktiv abgeschaltet, starteApp reicht die geprüften Optionen über appRunner weiter und unter android/ gibt es keine native Aktivierung“
/// - Keine Nutzer-, Geräte- oder Installations-Kennung im Fehlerbericht und im Quellcode (Fehlerberichte AP4 AK8): Abgesendetes Ereignis trägt keinen Nutzer (Gegenprobe mit sendDefaultPii an sieht einen Nutzer), lib/ setzt keine Kennung und ruft nur Initialisierung, isEnabled und captureException mit Fehler und Stacktrace auf → „Keine Nutzer-, Geräte- oder Installations-Kennung: Fehlerbericht geht ohne Nutzer auf die Reise (Gegenprobe mit sendDefaultPii an), lib/ setzt keine Kennung und ruft nur die drei erlaubten Paket-Schnittstellen auf“
/// - README-Beschreibung der Fehlerberichte ohne Widerspruch (Fehlerberichte AP4 AK9): Der beschreibende Teil nennt nur Absturz- und Fehlerberichte, keine Sitzungsverfolgung, keine persönlichen Daten, keine Geräte- oder Installations-Kennung sowie beide Schalter als aus und verneint jede Nennung widerspruchsfrei → „README beschreibt Fehlerberichte widerspruchsfrei: nur Absturz- und Fehlerberichte, keine Sitzungsverfolgung, keine persönlichen Daten und keine Kennung, beide Schalter aus und keine unverneinte Nennung“
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Nadeln zusammensetzen, damit kein Scan dieser Datei sich selbst trifft.
  final initNadel = ['SentryFlutter', 'init'].join('.');
  final sentryInitNadel = ['Sentry', 'init'].join('.');
  final bauOption = ['dart', 'define'].join('-');

  SentryFlutterOptions konfiguriert(String umgebung) {
    final options = SentryFlutterOptions();
    konfiguriereSentryOptions(options, umgebung: umgebung);
    return options;
  }

  /// Fire HD 10 quer (1920×1200 px, DPR 1,5 → 1280×800 dp).
  void alsFireHd10(WidgetTester tester) {
    tester.view.physicalSize = const Size(1920, 1200);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// Temporäres Geräte-Verzeichnis mit automatischer Bereinigung nach dem Test.
  Directory tempGeraeteSpeicher(String praefix) {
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

  bool sichtbar(String schluessel) =>
      find.byKey(Key(schluessel)).evaluate().isNotEmpty;

  /// Stellt die Frame-Uhr der Testumgebung vor einem neuen `runApp` richtig,
  /// damit keine Animation den späten Zeitstempel eines vorherigen Tests erbt.
  Future<void> uhrVorstellen(WidgetTester tester) async {
    tester.binding.scheduleFrame();
    await tester.pump();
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

  /// Wartet, bis `DateiPersistenz` den Spielstand vollständig geschrieben hat
  /// (Hauptdatei liegt vor, Zwischendatei `.tmp` ist verschwunden und das JSON
  /// enthält Charakter und [erwartetesAlter]), damit ein anschließender
  /// Neustart oder `tearDown` nie mit einem laufenden Schreibvorgang kollidiert.
  Future<void> warteAufGespeichertenStand(
    WidgetTester tester,
    Directory ordner, {
    required int erwartetesAlter,
  }) async {
    final haupt = File(
      '${ordner.path}${Platform.pathSeparator}${DateiPersistenz.dateiName}',
    );
    final zwischen = File(
      '${ordner.path}${Platform.pathSeparator}'
      '${DateiPersistenz.zwischenDateiName}',
    );
    await warteBis(tester, () {
      if (!haupt.existsSync() || zwischen.existsSync()) return false;
      try {
        final daten = jsonDecode(haupt.readAsStringSync());
        return daten is Map &&
            daten['alter'] == erwartetesAlter &&
            daten['character'] != null;
      } on FormatException {
        return false;
      } on FileSystemException {
        return false;
      }
    });
  }

  /// Öffnet die App über den echten Einstieg `main()` (produktive Dienste,
  /// Datei-Persistenz im nachgebildeten Gerätespeicher).
  Future<void> appOeffnen(WidgetTester tester, bool Function() bereit) async {
    await uhrVorstellen(tester);
    await tester.runAsync(() async {
      await app.main();
      // runApp hängt den Baum an, der Spielstand wird aus der Datei geladen.
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await warteBis(tester, bereit);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Sentry ist aus: SDK nicht aktiviert, kein Sentry-Baustein im Widget-Baum.
  void pruefeSentryAus(WidgetTester tester, String moment) {
    expect(
      Sentry.isEnabled,
      isFalse,
      reason: '$moment: Sentry ist nicht aktiviert.',
    );
    expect(
      find.byType(SentryWidget),
      findsNothing,
      reason: '$moment: kein Sentry-Baustein (Screenshots, Klick-Aufzeichnung).',
    );
    expect(
      find.byType(SentryScreenshotWidget),
      findsNothing,
      reason: '$moment: kein Bildschirm-Foto-Baustein.',
    );
    expect(
      find.byType(SentryUserInteractionWidget),
      findsNothing,
      reason: '$moment: keine Aufzeichnung von Interaktionen.',
    );
  }

  /// Kein Fehler hat das Kind erreicht, kein Absturz, Sentry bleibt aus.
  void pruefeKeinAbsturz(WidgetTester tester, String moment) {
    expect(
      tester.takeException(),
      isNull,
      reason: '$moment: kein unbehandelter Fehler, kein Absturz.',
    );
    expect(
      Sentry.isEnabled,
      isFalse,
      reason: '$moment: Sentry ist ohne Schlüssel aus.',
    );
  }

  // ---- AK1: Einbindung von sentry_flutter und Bau-Variablen ----------------

  test(
    'Einbindung von sentry_flutter und Bau-Variablen: Paket direkt '
    'eingebunden, DSN und Umgebung mit Standard „test“ nur aus '
    'String.fromEnvironment, kein Schlüssel, keine Adresse und kein zweiter '
    'Weg im Quellcode',
    () {
      // 1. Direkte Abhängigkeit in pubspec.yaml, pubspec.lock, Paketplan, lib/.
      final pubspec = File('pubspec.yaml').readAsLinesSync();
      expect(
        direkteAbhaengigkeiten(pubspec),
        contains('sentry_flutter'),
        reason: 'sentry_flutter steht direkt unter dependencies:.',
      );

      final lock = File('pubspec.lock').readAsStringSync();
      final eintrag = RegExp(
        r'^  sentry_flutter:\n(?:    .*\n)+',
        multiLine: true,
      ).firstMatch(lock)?.group(0);
      expect(
        eintrag,
        contains('dependency: "direct main"'),
        reason:
            'pubspec.lock führt sentry_flutter als direkte App-Abhängigkeit '
            '(nicht nur transitiv oder als Test-Abhängigkeit).',
      );

      final paketplan = File('.dart_tool/package_config.json');
      expect(
        paketplan.existsSync(),
        isTrue,
        reason:
            'flutter test hat die Abhängigkeiten aufgelöst '
            '(.dart_tool/package_config.json).',
      );
      expect(
        paketplan.readAsStringSync(),
        contains('"name": "sentry_flutter"'),
        reason: 'sentry_flutter ist im Test-Lauf auflösbar.',
      );

      final quelltext = dartQuelltext('lib');
      expect(
        dateienMit(quelltext, 'package:sentry_flutter/sentry_flutter.dart'),
        isNotEmpty,
        reason: 'Der App-Code bindet das Paket auch ein.',
      );

      // 2. Schlüssel und Umgebung ausschließlich aus String.fromEnvironment;
      //    Standard der Umgebung ist „test“.
      final code = quelltext.values.join('\n');
      for (final name in const [
        'FEHLERBERICHTE_DSN',
        'FEHLERBERICHTE_UMGEBUNG',
      ]) {
        final vorkommen = RegExp(name).allMatches(code).length;
        final leseAufrufe = RegExp(
          'String\\s*\\.\\s*fromEnvironment\\s*\\(\\s*'
          "['\"]$name['\"]",
        ).allMatches(code).length;
        expect(
          vorkommen,
          greaterThan(0),
          reason: '$name wird im App-Code gelesen.',
        );
        expect(
          leseAufrufe,
          vorkommen,
          reason:
              'Jedes Vorkommen von $name unter lib/ ist ein '
              "String.fromEnvironment('$name') – kein anderer Weg "
              '(Platform.environment, Datei, eigener Standard).',
        );
      }

      final umgebungsAufrufe = methodenAufrufe(code, 'fromEnvironment')
          .where((argumente) => argumente.contains('FEHLERBERICHTE_UMGEBUNG'))
          .toList();
      expect(umgebungsAufrufe, isNotEmpty, reason: 'Umgebung wird gelesen.');
      for (final argumente in umgebungsAufrufe) {
        expect(
          argumente,
          contains("defaultValue: 'test'"),
          reason:
              'FEHLERBERICHTE_UMGEBUNG hat den Standard „test“ '
              '(Argumente: $argumente).',
        );
      }

      // 3. Kein Sentry-Schlüssel und keine Sentry-Adresse unter lib/.
      final schluesselBefunde = <String>[
        ...RegExp(
          r'''https?://[^\s'"]*sentry''',
          caseSensitive: false,
        ).allMatches(code).map((t) => 'Adresse mit „sentry“: ${t.group(0)}'),
        ...RegExp(
          r'''https?://[0-9a-fA-F]{16,}@''',
        ).allMatches(code).map((t) => 'Schlüssel@Host (DSN-Form): ${t.group(0)}'),
        ...RegExp(
          r'\bsentry\.(io|com)\b',
          caseSensitive: false,
        ).allMatches(code).map((t) => 'Sentry-Domain: ${t.group(0)}'),
      ];
      expect(
        schluesselBefunde,
        isEmpty,
        reason:
            'Im App-Code darf kein Schlüssel und keine Adresse des '
            'Fehlerdienstes stehen (nur der Bau setzt sie): $schluesselBefunde',
      );

      // 4. Kein zweiter Weg zum Schlüssel: keine andere Bau-Variable, keine
      //    Prozess-Umgebung und keine Adresse mit Host.
      final bauVariablen = [
        for (final argumente in methodenAufrufe(code, 'fromEnvironment'))
          RegExp(r'''['"]([A-Za-z0-9_]+)['"]''')
                  .firstMatch(argumente)
                  ?.group(1) ??
              argumente,
      ]..sort();
      const erlaubt = {'FEHLERBERICHTE_DSN', 'FEHLERBERICHTE_UMGEBUNG'};
      expect(
        bauVariablen.where((name) => !erlaubt.contains(name)),
        isEmpty,
        reason:
            'Gelesene Bau-Variablen unter lib/ sind nur die beiden des Issues '
            '(gelesen: $bauVariablen).',
      );

      for (final quelle in const ['Platform.environment', 'hasEnvironment']) {
        expect(
          code,
          isNot(contains(quelle)),
          reason:
              '„$quelle“ liest die Umgebung zur Laufzeit statt aus dem Bau – '
              'der Schlüssel darf nur aus dem Bau kommen.',
        );
      }

      final adressen = RegExp(
        r'''https?://[^\s'"/]+''',
      ).allMatches(code).map((t) => t.group(0)!).toList();
      expect(
        adressen,
        isEmpty,
        reason:
            'Im App-Code steht eine Adresse mit Host – die App ist offline, '
            'das wäre die Adresse des Fehlerdienstes: $adressen',
      );
    },
  );

  // ---- AK2: fehlerberichteAktiv und Start mit Platzhalter ------------------

  testWidgets(
    'fehlerberichteAktiv und Start mit Platzhalter {fehlerberichte.dsn}: leer '
    'und Platzhalter sind aus, https://-Adresse ist an – die App startet wie '
    'bisher in die Spielwelt und Sentry bleibt aus',
    (tester) async {
      // Reine Entscheidung der Funktion fehlerberichteAktiv.
      expect(
        fehlerberichteAktiv(''),
        isFalse,
        reason: 'Ohne Schlüssel (Tests, lokale Bauten) ist aus.',
      );
      expect(
        fehlerberichteAktiv('{fehlerberichte.dsn}'),
        isFalse,
        reason: 'Der unaufgelöste Platzhalter des Bau-Befehls ist aus.',
      );
      expect(
        fehlerberichteAktiv('https://abc@example.invalid/1'),
        isTrue,
        reason: 'Eine https://-Adresse ist an.',
      );

      // Gespielter Ablauf mit unaufgelöstem Platzhalter aus dem Bau-Befehl.
      alsFireHd10(tester);
      expect(Sentry.isEnabled, isFalse, reason: 'Vorher: Sentry ist aus.');
      await uhrVorstellen(tester);

      await starteApp(
        dsn: '{fehlerberichte.dsn}',
        umgebung: 'test',
        appStarten: () => runApp(
          MuenzRaketeApp(
            sound: FakeSoundService(),
            sprache: FakeSpeechService(),
            persistenz: InMemoryPersistence(),
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(
        find.text('MünzRakete'),
        findsOneWidget,
        reason: 'Titel des Startbildschirms wie bisher.',
      );
      expect(
        find.byKey(const Key('charakter_vorschau')),
        findsOneWidget,
        reason: 'Ohne Spielstand beginnt die App in der Erstellung.',
      );
      final startButton = find.byKey(const Key('start_button'));
      expect(startButton, findsOneWidget);
      expect(tester.widget<ElevatedButton>(startButton).enabled, isTrue);

      await tester.tap(startButton);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await alterBeantworten(tester, 7);
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Der Start-Button führt in die Spielwelt.',
      );

      expect(
        Sentry.isEnabled,
        isFalse,
        reason: 'Der Platzhalter ist „aus“: Sentry wurde nicht initialisiert.',
      );
      expect(
        find.byType(SentryWidget),
        findsNothing,
        reason: 'Kein Sentry-Baustein im Widget-Baum.',
      );
    },
  );

  // ---- AK3: Echter Start ohne Schlüssel (1280×800 und 1920×1200) -----------

  testWidgets(
    'Echter Start ohne Schlüssel auf 1280×800: Charaktererstellung und '
    'Begrüßung erscheinen wie zuvor ohne Overflow, Spielstand überlebt den '
    'Neustart, meldeFehler bleibt wirkungslos und Sentry bleibt aus',
    (tester) async {
      alsAufloesung(tester, const Size(1280, 800));
      final geraeteSpeicher = tempGeraeteSpeicher('muenzrakete_sentry_1280_');
      geraetNachbilden(geraeteSpeicher);
      expect(Sentry.isEnabled, isFalse, reason: 'Vor dem Start ist Sentry aus.');

      // 1. Erster Start ohne Spielstand: Charaktererstellung ohne Overflow.
      final waechterErstellung = LayoutWaechter();
      addTearDown(waechterErstellung.stoppen);
      await appOeffnen(tester, () => sichtbar('start_button'));
      expect(
        find.text('MünzRakete'),
        findsOneWidget,
        reason: 'Titel des Startbildschirms wie zuvor.',
      );
      expect(
        find.byKey(const Key('charakter_vorschau')),
        findsOneWidget,
        reason: 'Ohne Spielstand beginnt die App in der Erstellung wie zuvor.',
      );
      expect(
        find.byKey(const Key('charakter_auswahl_karte')),
        findsOneWidget,
        reason: 'Ohne Spielstand startet die App in der Erstellung (1280×800).',
      );
      final startButton = find.byKey(const Key('start_button'));
      expect(startButton, findsOneWidget);
      expect(
        tester.widget<ElevatedButton>(startButton).enabled,
        isTrue,
        reason: 'Der Raketen-Button ist wie zuvor bedienbar.',
      );
      expect(
        find.text("Fertig – los geht's!"),
        findsOneWidget,
        reason: 'Die Beschriftung des Start-Buttons ist die bisherige.',
      );
      expect(find.byKey(const Key('welt_zurueck_button')), findsNothing);
      await pumpeFuerGolden(tester);
      waechterErstellung.pruefen();
      pruefeSentryAus(tester, 'Nach dem Start');

      // 2. „Fertig – los geht's!“ → Altersabfrage → Spielwelt + Spielstanddatei.
      await tester.tap(startButton);
      await alterBeantworten(tester, 7);
      await warteBis(tester, () => sichtbar('welt_zurueck_button'));
      await warteAufGespeichertenStand(
        tester,
        geraeteSpeicher,
        erwartetesAlter: 7,
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Der Start-Button führt wie zuvor in die Spielwelt.',
      );
      // Der Start-Screen ist weg. Das Wort „MünzRakete“ steht seit AP1 des
      // Issues „Planeten ohne sichtbare Namen, Auswahl kaum erkennbar“
      // weiter auf dem Bildschirm – aber genau einmal, als Name des
      // gewählten Planeten unter der Planeten-Reihe (Key planet_name), nicht
      // als Titel des Start-Screens.
      expect(
        find.byKey(const Key('start_button')),
        findsNothing,
        reason: 'Der Start-Screen mit seinem Start-Button ist weg.',
      );
      expect(
        find.text('MünzRakete'),
        findsOneWidget,
        reason:
            '„MünzRakete“ steht genau einmal da – der Titel des '
            'Start-Screens ist weg.',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('planet_name'))).data,
        'MünzRakete',
        reason: 'Das eine „MünzRakete“ ist der Name des gewählten Planeten.',
      );
      expect(
        File(
          '${geraeteSpeicher.path}${Platform.pathSeparator}'
          '${DateiPersistenz.dateiName}',
        ).existsSync(),
        isTrue,
        reason:
            'Der Spielstand liegt wie zuvor als Datei auf dem Gerät '
            '(Datei-Persistenz des produktiven Starts).',
      );
      pruefeSentryAus(tester, 'In der Spielwelt');

      // 3. Haus-Button → Begrüßung auf dem Startbildschirm ohne Overflow.
      final waechterBegruessung = LayoutWaechter();
      addTearDown(waechterBegruessung.stoppen);
      await tester.tap(find.byKey(const Key('welt_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('start_button')), findsOneWidget);
      expect(find.byKey(const Key('welt_zurueck_button')), findsNothing);
      expect(
        find.text('Schön, dass du wieder da bist!'),
        findsOneWidget,
        reason: 'Mit Spielstand begrüßt der Start-Screen wie zuvor.',
      );
      await pumpeFuerGolden(tester);
      waechterBegruessung.pruefen();
      pruefeSentryAus(tester, 'Zurück auf dem Startbildschirm');

      // 4. App neu öffnen – mit Spielstand direkt in der Spielwelt.
      await appOeffnen(tester, () => sichtbar('welt_zurueck_button'));
      expect(
        find.byKey(const Key('charakter_vorschau')),
        findsNothing,
        reason: 'Nach dem Neu-Öffnen kommt kein erneutes Erstellen.',
      );
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Mit Spielstand startet die App wie zuvor in der Spielwelt.',
      );
      pruefeSentryAus(tester, 'Nach dem Neu-Öffnen');

      // 5. Ein bewusst abgefangener Fehler bleibt ohne Schlüssel wirkungslos.
      await meldeFehler(
        StateError('Spielstand beschädigt'),
        stapel: StackTrace.current,
      );
      expect(
        Sentry.isEnabled,
        isFalse,
        reason:
            'meldeFehler ohne Schlüssel ist wirkungslos, Sentry bleibt aus.',
      );

      // Die Sound-Player des produktiven Starts warten auf ein „prepared“ des
      // (nachgebildeten) Geräts – ihre 30-s-Frist läuft ab, bevor der Test endet.
      await tester.pump(const Duration(seconds: 31));
    },
  );

  testWidgets(
    'Echter Start ohne Schlüssel auf 1920×1200: Charaktererstellung und '
    'Begrüßung erscheinen über den echten Einstieg wie zuvor ohne Overflow, '
    'Sentry bleibt aus',
    (tester) async {
      alsAufloesung(tester, const Size(1920, 1200));
      final geraeteSpeicher = tempGeraeteSpeicher('muenzrakete_sentry_1920_');
      geraetNachbilden(geraeteSpeicher);
      expect(Sentry.isEnabled, isFalse, reason: 'Vor dem Start ist Sentry aus.');

      // Erster Start ohne Spielstand: Charaktererstellung ohne Overflow.
      final waechterErstellung = LayoutWaechter();
      addTearDown(waechterErstellung.stoppen);
      await appOeffnen(tester, () => sichtbar('start_button'));
      expect(
        find.byKey(const Key('charakter_auswahl_karte')),
        findsOneWidget,
        reason: 'Ohne Spielstand startet die App in der Erstellung (1920×1200).',
      );
      await pumpeFuerGolden(tester);
      waechterErstellung.pruefen();
      pruefeSentryAus(tester, 'Nach dem Start (1920×1200)');
      expect(
        find.byKey(const Key('start_button')),
        findsOneWidget,
        reason:
            'Der Startbildschirm der Charakter-Erstellung steht mit seinem '
            'Start-Knopf (1920×1200).',
      );

      // „Fertig – los geht's!“ → Altersabfrage → Spielwelt → Haus-Knopf → Begrüßung.
      await tester.tap(find.byKey(const Key('start_button')));
      await alterBeantworten(tester, 7);
      await warteBis(tester, () => sichtbar('welt_zurueck_button'));
      await warteAufGespeichertenStand(
        tester,
        geraeteSpeicher,
        erwartetesAlter: 7,
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Der Start-Button führt in die Spielwelt.',
      );

      final waechterBegruessung = LayoutWaechter();
      addTearDown(waechterBegruessung.stoppen);
      await tester.tap(find.byKey(const Key('welt_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.text('Schön, dass du wieder da bist!'),
        findsOneWidget,
        reason: 'Mit Spielstand begrüßt der Start-Screen das Kind (1920×1200).',
      );
      await pumpeFuerGolden(tester);
      waechterBegruessung.pruefen();
      pruefeSentryAus(tester, 'Begrüßung (1920×1200)');
      expect(
        find.byKey(const Key('start_button')),
        findsOneWidget,
        reason: 'Die Start-Begrüßung steht mit ihrem Start-Knopf (1920×1200).',
      );

      await tester.pump(const Duration(seconds: 31));
    },
  );

  // ---- AK4: Datenschutz-Optionen und Breadcrumb-Filter ---------------------

  test(
    'Datenschutz-Optionen der Fehlerberichte: environment aus dem Bau, '
    'sendDefaultPii, Screenshots, View-Hierarchie, Tracing, '
    'Interaktions-Breadcrumbs, Session Replay und Nutzerfeedback sind aus – '
    'auch im Quellcode',
    () {
      for (final umgebung in const ['test', 'produktion']) {
        final options = konfiguriert(umgebung);
        expect(
          options.environment,
          umgebung,
          reason:
              'Die Umgebung „$umgebung“ kommt aus FEHLERBERICHTE_UMGEBUNG '
              '(Standard „test“).',
        );
        expect(
          options.sendDefaultPii,
          isFalse,
          reason:
              'Umgebung „$umgebung“: Keine personenbezogenen Daten und keine '
              'Geräte-/Installations-Kennung (Zielgruppe Kinder).',
        );
        expect(
          options.attachScreenshot,
          isFalse,
          reason: 'Keine Bildschirmfotos in Fehlerberichten.',
        );
        expect(
          options.attachViewHierarchy,
          isFalse,
          reason: 'Keine View-Hierarchie (sie enthält Texte der Oberfläche).',
        );
        expect(
          options.tracesSampleRate,
          0,
          reason: 'Kein Performance-Tracing.',
        );
        expect(
          options.enableUserInteractionBreadcrumbs,
          isFalse,
          reason:
              'Texte aus der Oberfläche sollen gar nicht erst als '
              'Interaktions-Breadcrumb entstehen.',
        );
        expect(
          options.replay.sessionSampleRate,
          isNull,
          reason: 'Session Replay ist nicht angeschaltet (keine Sampling-Rate).',
        );
        expect(
          options.replay.onErrorSampleRate,
          isNull,
          reason: 'Kein Replay bei Fehlern (keine Sampling-Rate).',
        );
        final integrationen =
            options.integrations.map((i) => i.runtimeType.toString()).toList();
        expect(
          integrationen.where((name) => name.toLowerCase().contains('replay')),
          isEmpty,
          reason: 'Keine Replay-Integration: $integrationen',
        );
        expect(
          integrationen.where(
            (name) => name.toLowerCase().contains('feedback'),
          ),
          isEmpty,
          reason: 'Keine Nutzerfeedback-Integration: $integrationen',
        );
      }
      expect(
        Sentry.isEnabled,
        isFalse,
        reason: 'Die Prüfung der Optionen startet den Fehlerdienst nicht.',
      );

      final code = dartQuelltext('lib').values.join('\n');
      for (final bestandteil in const [
        'SentryWidget',
        'SentryScreenshotWidget',
        'SentryUserInteractionWidget',
        'SentryFeedback',
        'FeedbackIntegration',
        'ReplayIntegration',
        'sessionSampleRate',
        'onErrorSampleRate',
        'showFeedback',
      ]) {
        expect(
          code,
          isNot(contains(bestandteil)),
          reason:
              '„$bestandteil“ hat in der App nichts zu suchen (kein Replay, '
              'kein Feedback, keine Screenshots).',
        );
      }
    },
  );

  test(
    'Breadcrumb-Filter der Fehlerberichte: Nur Navigation sowie error- und '
    'fatal-Fehler kommen durch, Texte aus der Oberfläche, Eingaben, Netzwerk, '
    'Lebenszyklus und Warnungen werden verworfen',
    () {
      final options = konfiguriert('test');
      final filter = options.beforeBreadcrumb;
      expect(filter, isNotNull, reason: 'beforeBreadcrumb ist gesetzt.');

      // Navigation (Ortswechsel) kommt durch.
      final navigation = Breadcrumb(
        category: 'navigation',
        type: 'navigation',
        data: {'from': '/', 'to': '/ort/bank'},
      );
      expect(
        filter!(navigation, Hint()),
        same(navigation),
        reason: 'Navigations-Breadcrumbs sind erlaubt.',
      );

      // Fehler (error und fatal) kommen durch.
      final fehler = Breadcrumb.console(
        message: 'StateError: Spielstand beschädigt',
        level: SentryLevel.error,
      );
      final absturz = Breadcrumb.console(
        message: 'Absturz',
        level: SentryLevel.fatal,
      );
      expect(
        filter(fehler, Hint()),
        same(fehler),
        reason: 'Fehler-Breadcrumbs (error) sind erlaubt.',
      );
      expect(
        filter(absturz, Hint()),
        same(absturz),
        reason: 'Fehler-Breadcrumbs (fatal) sind erlaubt.',
      );

      // Texte aus der Oberfläche, Eingaben, Netzwerk, Lebenszyklus, Warnung, null.
      final klick = Breadcrumb.userInteraction(
        subCategory: 'click',
        data: {'label': "Fertig – los geht's!"},
      );
      expect(
        filter(klick, Hint()),
        isNull,
        reason: 'Widget-Beschriftungen werden nicht aufgezeichnet.',
      );
      final eingabe = Breadcrumb.console(message: 'Name: Emma');
      expect(
        filter(eingabe, Hint()),
        isNull,
        reason: 'Konsolen-Texte könnten Eingaben enthalten – verworfen.',
      );
      final netz = Breadcrumb.http(
        url: Uri.parse('https://example.invalid/x'),
        method: 'GET',
      );
      expect(
        filter(netz, Hint()),
        isNull,
        reason: 'Netzwerk-Breadcrumbs sind nicht erlaubt.',
      );
      final lebenszyklus = Breadcrumb(
        category: 'app.lifecycle',
        level: SentryLevel.info,
      );
      expect(
        filter(lebenszyklus, Hint()),
        isNull,
        reason: 'Lebenszyklus-Breadcrumbs sind nicht erlaubt.',
      );
      final warnung = Breadcrumb.console(
        message: 'Hinweis',
        level: SentryLevel.warning,
      );
      expect(
        filter(warnung, Hint()),
        isNull,
        reason: 'Nur error/fatal, nicht warning.',
      );
      expect(filter(null, Hint()), isNull, reason: 'null bleibt null.');
    },
  );

  // ---- AK6: Fangstellen melden (statisch und gespielt) ---------------------

  test(
    'Fangstellen unter lib/: Jede catch-Klausel meldet über das einzige '
    'meldeFehler (mit Fehler und Stacktrace) oder reicht als '
    'DateiPersistenz.speichern an meldende Aufrufer weiter – kein try ohne '
    'catch',
    () {
      final quelltext = dartQuelltext('lib');

      // 1. Jedes try hat genau ein catch; kein `on Typ {…}` ohne catch;
      //    jedes catch ruft entweder meldeFehler oder rethrow auf (nie beides).
      final fangBefunde = <String>[];
      var tries = 0;
      var faenge = 0;
      for (final eintrag in quelltext.entries) {
        final datei = eintrag.key;
        final code = eintrag.value;
        tries += RegExp(r'\btry\s*\{').allMatches(code).length;
        for (final treffer in RegExp(
          r'\bon\s+[A-Z][A-Za-z0-9_]*\s*\{',
        ).allMatches(code)) {
          fangBefunde.add(
            '$datei:${_zeile(code, treffer.start)}: '
            '„on Typ {…}“ ohne catch – fängt und verschluckt ohne Melden',
          );
        }
        for (final stelle in _fangstellen(code)) {
          faenge++;
          final meldet = stelle.block.contains('meldeFehler(');
          final reichtWeiter = stelle.block.contains('rethrow;');
          if (!meldet && !reichtWeiter) {
            fangBefunde.add(
              '$datei:${stelle.zeile}: fängt und läuft weiter, meldet aber '
              'weder (meldeFehler) noch reicht weiter (rethrow)',
            );
          }
          if (meldet && reichtWeiter) {
            fangBefunde.add(
              '$datei:${stelle.zeile}: meldet und reicht weiter – der Fehler '
              'erschiene doppelt',
            );
          }
        }
      }
      expect(
        faenge,
        greaterThan(0),
        reason: 'Der Scan findet catch-Klauseln unter lib/.',
      );
      expect(
        tries,
        faenge,
        reason:
            'Jedes try hat genau einen catch – kein try/finally ohne Fang, '
            'kein catch ohne try ($tries try, $faenge catch).',
      );
      expect(
        fangBefunde,
        isEmpty,
        reason:
            'Jede try/catch-Stelle, die einen Fehler bewusst abfängt und '
            'weiterläuft, muss ihn per meldeFehler melden oder per rethrow an '
            'einen meldenden Aufrufer weiterreichen: $fangBefunde',
      );

      // 2. meldeFehler ist der einzige Weg zu Sentry.captureException mit
      //    Fehler und Stacktrace.
      final dateienMitCapture = dateienMit(quelltext, 'captureException(');
      expect(
        dateienMitCapture,
        ['lib/fehlerberichte.dart'],
        reason:
            'Sentry.captureException wird nur im zentralen meldeFehler '
            'aufgerufen: $dateienMitCapture',
      );
      final fehlerCode = quelltext['lib/fehlerberichte.dart']!;
      final captureAufrufe = aufrufArgumente(
        fehlerCode,
        'Sentry',
        'captureException',
      );
      expect(captureAufrufe, hasLength(1), reason: 'Genau ein Aufruf.');
      expect(
        captureAufrufe.single,
        contains('stackTrace:'),
        reason:
            'Der Stacktrace wird mitgegeben '
            '(Argumente: ${captureAufrufe.single}).',
      );
      expect(
        captureAufrufe.single,
        contains('fehler'),
        reason:
            'Der gefangene Fehler selbst wird gemeldet '
            '(Argumente: ${captureAufrufe.single}).',
      );

      // 3. Die einzige rethrow-Stelle ist DateiPersistenz.speichern →
      //    _schreibenAtomar; jeder Aufrufer von speichern()/save() fängt und
      //    meldet.
      final weiterReichende = <String>[];
      for (final eintrag in quelltext.entries) {
        for (final stelle in _fangstellen(eintrag.value)) {
          if (stelle.block.contains('rethrow;')) {
            weiterReichende.add('${eintrag.key}:${stelle.zeile}');
          }
        }
      }
      expect(
        weiterReichende,
        [
          'lib/core/services/persistence.dart:'
              '${_zeileDerWeiterReichendenStelle(quelltext)}',
        ],
        reason:
            'Nur DateiPersistenz.speichern reicht weiter (der Aufrufer '
            'GameState._speichern meldet). Eine weitere rethrow-Stelle braucht '
            'hier ihren eigenen Aufrufer-Check: $weiterReichende',
      );

      final aufruferBefunde = <String>[];
      var aufrufer = 0;
      for (final eintrag in quelltext.entries) {
        final code = eintrag.value;
        for (final treffer in RegExp(
          r'\b([A-Za-z_]\w*)\s*\.\s*(?:save|speichern)\s*\(',
        ).allMatches(code)) {
          if (treffer.group(1) == 'canvas') continue;
          aufrufer++;
          final methode = treffer.group(0)!.contains('speichern')
              ? 'speichern()'
              : 'save()';
          final fang = _umschliessenderFang(code, treffer.start);
          if (fang == null) {
            aufruferBefunde.add(
              '${eintrag.key}:${_zeile(code, treffer.start)}: Aufruf von '
              '$methode außerhalb eines try/catch – ein weitergereichter '
              'Fehler würde das Spiel abbrechen',
            );
          } else if (!fang.contains('meldeFehler(')) {
            aufruferBefunde.add(
              '${eintrag.key}:${_zeile(code, treffer.start)}: Fang um '
              '$methode meldet nicht',
            );
          }
        }
      }
      expect(
        aufrufer,
        greaterThan(0),
        reason: 'Es gibt Aufrufer von speichern()/save() unter lib/.',
      );
      expect(
        aufruferBefunde,
        isEmpty,
        reason:
            'DateiPersistenz.speichern meldet selbst nicht – deshalb muss '
            'jeder Aufrufer den Fehler fangen und melden: $aufruferBefunde',
      );
    },
  );

  testWidgets(
    'Gespielter Ablauf bei nicht beschreibbarem Speicher: Start, Charakter '
    'erstellen, Spielwelt, Haus-Button und neu öffnen laufen ohne Absturz '
    'weiter, Sentry bleibt aus',
    (tester) async {
      alsFireHd10(tester);
      // Application-Support zeigt auf eine normale Datei – jedes Speichern des
      // Spielstands scheitert wie bei vollem Gerätespeicher.
      final temp = tempGeraeteSpeicher('muenzrakete_sentry_voll_');
      final sperr = File('${temp.path}${Platform.pathSeparator}belegt');
      sperr.writeAsStringSync('kein Verzeichnis');
      geraetNachbilden(temp, applicationSupport: Directory(sperr.path));
      expect(Sentry.isEnabled, isFalse, reason: 'Vor dem Start ist Sentry aus.');

      await appOeffnen(tester, () => sichtbar('start_button'));
      expect(
        find.text('MünzRakete'),
        findsOneWidget,
        reason: 'Titel des Startbildschirms wie bisher.',
      );
      expect(
        find.byKey(const Key('charakter_vorschau')),
        findsOneWidget,
        reason: 'Ohne Spielstand beginnt die App in der Erstellung.',
      );
      pruefeKeinAbsturz(tester, 'Nach dem Start');

      // „Fertig – los geht's!“ → Speichern scheitert, GameState._speichern
      // fängt, meldet (No-op ohne Schlüssel) und läuft weiter.
      await tester.tap(find.byKey(const Key('start_button')));
      await alterBeantworten(tester, 7);
      await warteBis(tester, () => sichtbar('welt_zurueck_button'));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason:
            'Trotz fehlgeschlagenem Speichern landet das Kind in der '
            'Spielwelt (Fangstelle GameState._speichern läuft weiter).',
      );
      pruefeKeinAbsturz(
        tester,
        'In der Spielwelt nach fehlgeschlagenem Speichern',
      );

      // Haus-Button → zurück auf den Startbildschirm (Sitzungsstand im Speicher).
      await tester.tap(find.byKey(const Key('welt_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('start_button')),
        findsOneWidget,
        reason: 'Der Haus-Button funktioniert wie bisher.',
      );
      expect(
        find.text('Schön, dass du wieder da bist!'),
        findsOneWidget,
        reason:
            'Der Start-Screen grüßt wie bisher (im Speicher steht der Stand '
            'dieser Sitzung).',
      );
      pruefeKeinAbsturz(tester, 'Zurück auf dem Startbildschirm');

      // App neu öffnen: Nichts konnte gespeichert werden → wieder Erstellung.
      await appOeffnen(tester, () => sichtbar('start_button'));
      expect(
        find.byKey(const Key('charakter_vorschau')),
        findsOneWidget,
        reason:
            'Ohne gespeicherten Stand startet die App erneut in der '
            'Erstellung – kein Absturz, kein weißer Bildschirm.',
      );
      pruefeKeinAbsturz(tester, 'Nach dem Neu-Öffnen');

      await tester.pump(const Duration(seconds: 31));
      pruefeKeinAbsturz(tester, 'Nach Ablauf der Audio-Frist');
    },
  );

  testWidgets(
    'Gespielter Ablauf ohne Sprachausgabe und ohne Audio: Start, Charakter '
    'erstellen, Spielwelt mit gespeichertem Spielstand und Haus-Button laufen '
    'ohne Absturz weiter, Sentry bleibt aus',
    (tester) async {
      alsFireHd10(tester);
      final geraeteSpeicher = tempGeraeteSpeicher('muenzrakete_sentry_audio_');
      geraetNachbilden(geraeteSpeicher, ohneSprache: true, ohneAudio: true);
      expect(Sentry.isEnabled, isFalse, reason: 'Vor dem Start ist Sentry aus.');

      await appOeffnen(tester, () => sichtbar('start_button'));
      expect(
        find.text('MünzRakete'),
        findsOneWidget,
        reason:
            'Startbildschirm wie bisher – ohne TTS-Engine und Audio '
            '(Fangstellen TtsSpeechService._initialisieren, AssetSoundService).',
      );
      final startButton = find.byKey(const Key('start_button'));
      expect(
        tester.widget<ElevatedButton>(startButton).enabled,
        isTrue,
        reason: 'Der Raketen-Button ist bedienbar.',
      );
      pruefeKeinAbsturz(tester, 'Nach dem Start ohne Audio und Sprache');

      await tester.tap(startButton);
      await alterBeantworten(tester, 7);
      await warteBis(tester, () => sichtbar('welt_zurueck_button'));
      await warteAufGespeichertenStand(
        tester,
        geraeteSpeicher,
        erwartetesAlter: 7,
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason:
            'Der Start-Button führt wie zuvor in die Spielwelt, obwohl Sound '
            '(AssetSoundService.play) und Sprachausgabe '
            '(TtsSpeechService.speak) fehlschlagen.',
      );
      expect(
        File(
          '${geraeteSpeicher.path}${Platform.pathSeparator}'
          '${DateiPersistenz.dateiName}',
        ).existsSync(),
        isTrue,
        reason:
            'Der Spielstand ist gespeichert – nur Audio und Sprache fehlen '
            'auf diesem Gerät, der Rest funktioniert.',
      );
      pruefeKeinAbsturz(tester, 'In der Spielwelt ohne Audio und Sprache');

      await tester.tap(find.byKey(const Key('welt_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('start_button')),
        findsOneWidget,
        reason: 'Der Haus-Button funktioniert wie zuvor.',
      );
      pruefeKeinAbsturz(tester, 'Zurück auf dem Startbildschirm');
      expect(
        Sentry.isEnabled,
        isFalse,
        reason:
            'Die Fangstellen haben gemeldet (meldeFehler) – ohne Schlüssel '
            'bleibt Sentry aus, nichts wurde initialisiert.',
      );
    },
  );

  // ---- AK7 (Sentry AP2): INTERNET als einzige Berechtigung -----------------

  test(
    'INTERNET als einzige Berechtigung: App-Manifest, alle Manifeste unter '
    'android/ und ein vorhandenes Release-APK enthalten nur INTERNET und keine '
    'weitere neue Berechtigung',
    () {
      const internet = 'android.permission.INTERNET';
      const appManifestPfad = 'android/app/src/main/AndroidManifest.xml';

      // 1. App-Manifest im Repo.
      expect(
        File(appManifestPfad).existsSync(),
        isTrue,
        reason: '$appManifestPfad ist da.',
      );
      final manifest = File(appManifestPfad).readAsStringSync();
      expect(
        _verwendeteBerechtigungen(manifest),
        [internet],
        reason:
            'INTERNET ist die einzige Berechtigung der App – nur für die '
            'Fehlerberichte in einem Bau mit Schlüssel '
            '(gefunden: ${_verwendeteBerechtigungen(manifest)}).',
      );
      final genannte = RegExp(
        r'android\.permission\.[A-Z_]+',
      ).allMatches(manifest).map((t) => t.group(0)).toSet();
      expect(
        genannte,
        {internet},
        reason:
            'Außer INTERNET fällt im App-Manifest keine Berechtigung (auch '
            'nicht als Kommentar zu einer abgeschalteten Zeile): $genannte',
      );
      expect(
        RegExp(r'<permission\b').hasMatch(manifest),
        isFalse,
        reason: 'Die App definiert selbst keine Berechtigung.',
      );

      // 2. Alle Manifeste unter android/ (auch debug/profile).
      final manifests = Directory('android')
          .listSync(recursive: true)
          .whereType<File>()
          .where((datei) => datei.path.endsWith('AndroidManifest.xml'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      expect(manifests, isNotEmpty, reason: 'Manifest-Dateien unter android/.');
      for (final datei in manifests) {
        final berechtigungen = _verwendeteBerechtigungen(
          datei.readAsStringSync(),
        );
        expect(
          berechtigungen,
          everyElement(internet),
          reason:
              '${datei.path}: Nur INTERNET ist erlaubt '
              '(gefunden: $berechtigungen) – auch ein debug-/profile-Manifest '
              'darf keine zusätzliche Berechtigung mitbringen.',
        );
      }

      // 3. Release-APK / gemergtes Release-Manifest (falls ein Bau vorliegt).
      const apkPfad = 'build/app/outputs/flutter-apk/app-release.apk';
      final gemergt = _gemergtesReleaseManifest();
      if (!File(apkPfad).existsSync() && gemergt == null) return;

      final applicationId = _applicationIdAusGradle();
      expect(
        applicationId,
        isNotEmpty,
        reason: 'applicationId steht in android/app/build.gradle.kts.',
      );
      final erlaubt = RegExp(
        '^${RegExp.escape(internet)}\$|^${RegExp.escape(applicationId)}\\.',
      );
      final eigeneDefinitionen = gemergt?.readAsStringSync();

      List<String>? berechtigungen;
      String quelle = '';
      final aapt = _aaptFinden();
      if (File(apkPfad).existsSync() && aapt != null) {
        berechtigungen = _berechtigungenAusApk(apkPfad, aapt);
        quelle = '${aapt.path} dump permissions $apkPfad';
      } else if (gemergt != null) {
        berechtigungen = _verwendeteBerechtigungen(gemergt.readAsStringSync());
        quelle = gemergt.path;
      }
      if (berechtigungen == null) return;

      expect(
        berechtigungen,
        contains(internet),
        reason: 'INTERNET steht im Release-Bau ($quelle): $berechtigungen',
      );
      final weitere = berechtigungen
          .where((b) => !erlaubt.hasMatch(b))
          .toList();
      expect(
        weitere,
        isEmpty,
        reason:
            'Außer INTERNET und selbst definierten Berechtigungen der App '
            'enthält der Release-Bau keine Berechtigung – insbesondere nichts '
            'aus dem Fehlerdienst-Paket ($quelle): $weitere',
      );

      final eigene = berechtigungen
          .where((b) => b.startsWith('$applicationId.'))
          .toList();
      if (eigene.isNotEmpty && eigeneDefinitionen != null) {
        final definiert = RegExp(
          r'<permission\s[^>]*?android:name="([^"]+)"[^>]*?protectionLevel="signature"',
          dotAll: true,
        )
            .allMatches(eigeneDefinitionen)
            .map((t) => t.group(1)!)
            .toSet();
        expect(
          eigene.every(definiert.contains),
          isTrue,
          reason:
              'Selbst definierte Berechtigungen der App sind '
              'Signatur-Berechtigungen (kein Geräte-Zugriff): verwendet '
              '$eigene, so definiert $definiert',
        );
      }

      const bericht = 'build/app/outputs/logs/manifest-merger-release-report.txt';
      if (File(bericht).existsSync()) {
        final herkunft = _berechtigungsHerkunft(
          File(bericht).readAsStringSync().replaceAll(
                r'${applicationId}',
                applicationId,
              ),
        );
        expect(
          herkunft.keys.toSet(),
          berechtigungen.toSet(),
          reason:
              'Merger-Bericht und $quelle nennen dieselben Berechtigungen '
              '(Bericht: ${herkunft.keys.toList()}).',
        );
        expect(
          herkunft[internet],
          anyElement(contains(appManifestPfad)),
          reason:
              'INTERNET kommt aus dem App-Manifest '
              '(Herkunft: ${herkunft[internet]}).',
        );
        final vomFehlerdienst = {
          for (final eintrag in herkunft.entries)
            if (eintrag.value.any((q) => q.contains('[io.sentry')))
              eintrag.key: eintrag.value,
        };
        expect(
          vomFehlerdienst,
          isEmpty,
          reason:
              'Keine Berechtigung wird vom Paket des Fehlerdienstes '
              'eingebracht: $vomFehlerdienst',
        );
      }
    },
  );

  // ---- AK8 (Sentry AP2): Kein Test initialisiert Sentry --------------------

  test(
    'Kein Test initialisiert Sentry: Keine Datei unter test/ ruft die '
    'Initialisierung auf, startet die App mit https://-Schlüssel oder setzt '
    'den Schlüssel über die Bau-Option',
    () {
      final testQuelltext = dartQuelltext('test');

      // 1. Kein direkter Aufruf von SentryFlutter.init oder Sentry.init.
      final initBefunde = <String>[];
      for (final eintrag in testQuelltext.entries) {
        final code = _ohneZeichenketten(eintrag.value);
        for (final nadel in [initNadel, sentryInitNadel]) {
          final treffer = RegExp(
            '${RegExp.escape(nadel)}\\s*\\(',
          ).firstMatch(code);
          if (treffer != null) {
            initBefunde.add(
              '${eintrag.key}:${_zeile(code, treffer.start)}: $nadel(…)',
            );
          }
        }
      }
      expect(
        initBefunde,
        isEmpty,
        reason:
            'Tests initialisieren Sentry nicht – sonst ginge im Test-Lauf '
            'etwas an den Fehlerdienst: $initBefunde',
      );

      // 2. Kein starteApp mit aktivem Schlüssel und kein dsn mit https://.
      final startBefunde = <String>[];
      var starts = 0;
      for (final eintrag in testQuelltext.entries) {
        final code = eintrag.value;
        for (final treffer in RegExp(r'\bstarteApp\s*\(').allMatches(code)) {
          starts++;
          final argumente = klammernInhalt(code, treffer.end - 1);
          if (argumente.contains('https://')) {
            startBefunde.add(
              '${eintrag.key}:${_zeile(code, treffer.start)}: '
              'starteApp mit https://-Schlüssel',
            );
          }
        }
        for (final treffer in RegExp(
          r'''\bdsn\s*[:=]\s*['"]https://''',
        ).allMatches(code)) {
          startBefunde.add(
            '${eintrag.key}:${_zeile(code, treffer.start)}: '
            'dsn mit https://-Adresse',
          );
        }
      }
      expect(
        starts,
        greaterThan(0),
        reason: 'Tests starten die App über starteApp (ohne Schlüssel).',
      );
      expect(
        startBefunde,
        isEmpty,
        reason:
            'Ein Test mit aktivem Schlüssel würde Sentry initialisieren und im '
            'Test-Lauf melden: $startBefunde',
      );

      // 3. Kein Test setzt den Schlüssel über die Bau-Option.
      final bauBefunde = dateienMit(testQuelltext, bauOption);
      expect(
        bauBefunde,
        isEmpty,
        reason:
            'Der Schlüssel kommt nur aus dem Bau-Befehl der Factory, kein Test '
            'setzt ihn nach: $bauBefunde',
      );
    },
  );

  // ---- AK7 (Fehlerberichte AP4): Sitzungsverfolgung aus, appRunner, --------
  // ---- keine native Android-Aktivierung ------------------------------------

  test(
    'Sitzungsverfolgung aus, einzige Initialisierung mit appRunner und keine '
    'native Android-Aktivierung: enableAutoSessionTracking ist aktiv '
    'abgeschaltet, starteApp reicht die geprüften Optionen über appRunner '
    'weiter und unter android/ gibt es keine native Aktivierung',
    () {
      // 1. Paket-Standard ist an; App schaltet ihn in jeder Umgebung ab.
      expect(
        SentryFlutterOptions().enableAutoSessionTracking,
        isTrue,
        reason:
            'Vorher: Der Paket-Standard ist an und schickt bei jedem App-Start '
            'eine Sitzungsmeldung – die App muss ihn aktiv abschalten.',
      );
      for (final umgebung in const ['test', 'produktion']) {
        final options = konfiguriert(umgebung);
        expect(
          options.enableAutoSessionTracking,
          isFalse,
          reason:
              'Umgebung „$umgebung“ aus dem Bau: Mit dem App-Start geht keine '
              'Sitzungsmeldung an den Fehlerdienst (AK7).',
        );
      }
      expect(
        Sentry.isEnabled,
        isFalse,
        reason: 'Die Prüfung der Optionen startet den Fehlerdienst nicht.',
      );

      // 2. Unter lib/ wird enableAutoSessionTracking nirgends wieder an-
      //    geschaltet; genau ein init-Aufruf mit appRunner,
      //    konfiguriereSentryOptions, umgebung und ausschließlich options.dsn.
      final code = dartQuelltext('lib').values.join('\n');
      final nennungen = RegExp(
        'enableAutoSessionTracking',
      ).allMatches(code).length;
      final abgeschaltet = RegExp(
        r'enableAutoSessionTracking\s*=\s*false',
      ).allMatches(code).length;
      expect(
        nennungen,
        greaterThan(0),
        reason: 'Die App schaltet die Option im Code aktiv ab.',
      );
      expect(
        abgeschaltet,
        nennungen,
        reason:
            'Jede Nennung von enableAutoSessionTracking unter lib/ '
            '(Kommentare ausgenommen) ist „= false“ – keine Stelle schaltet '
            'die Sitzungsverfolgung wieder an (AK7).',
      );

      final initAufrufe = aufrufArgumente(code, 'SentryFlutter', 'init');
      expect(
        initAufrufe,
        hasLength(1),
        reason:
            'Genau eine Initialisierungsstelle (starteApp) – kein zweiter Weg '
            'mit anderen Optionen.',
      );
      final argumente = initAufrufe.single;
      expect(
        argumente,
        contains('appRunner:'),
        reason:
            'Die Initialisierung startet die App über den appRunner '
            '(vor dem ersten Frame), Argumente: $argumente',
      );
      expect(
        argumente,
        contains('konfiguriereSentryOptions('),
        reason:
            'Die Initialisierung konfiguriert die Optionen über die geprüfte '
            'Funktion (Argumente: $argumente).',
      );
      expect(
        argumente,
        contains('umgebung: umgebung'),
        reason:
            'Die Umgebung stammt aus dem Bau-Befehl (Argumente: $argumente).',
      );
      final zuweisungen = RegExp(
        r'options\.\w+\s*=\s*[^;]+;',
      ).allMatches(argumente).map((t) => t.group(0)!.trim()).toList();
      expect(
        zuweisungen,
        isNotEmpty,
        reason:
            'Die Initialisierung setzt den Schlüssel aus dem Bau '
            '(Argumente: $argumente).',
      );
      expect(
        zuweisungen,
        everyElement('options.dsn = dsn;'),
        reason:
            'An der Initialisierungsstelle wird nur der Schlüssel gesetzt; '
            'alle Datenschutz-Optionen kommen aus konfiguriereSentryOptions '
            '(gefunden: $zuweisungen).',
      );

      // 3. Keine native Aktivierung unter android/ (Manifeste, Gradle, Kotlin/
      //    Java) und im gemergten Release-Manifest (falls vorhanden).
      final dateien = _androidProjektDateien();
      final pfade = dateien
          .map((d) => d.path.replaceAll(Platform.pathSeparator, '/'))
          .toList();
      for (final erwartet in const [
        'android/app/src/main/AndroidManifest.xml',
        'android/app/src/debug/AndroidManifest.xml',
        'android/app/src/profile/AndroidManifest.xml',
        'android/app/build.gradle.kts',
        'android/build.gradle.kts',
        'android/settings.gradle.kts',
        'android/gradle.properties',
        'android/gradle/wrapper/gradle-wrapper.properties',
        'MainActivity.kt',
      ]) {
        expect(
          pfade,
          anyElement(contains(erwartet)),
          reason: 'Der Scan sieht $erwartet (gescannt: $pfade).',
        );
      }

      final nativeBefunde = <String>[];
      for (final datei in dateien) {
        final pfad = datei.path.replaceAll(Platform.pathSeparator, '/');
        final text = _kommentarfrei(datei);
        for (final treffer in RegExp(
          'sentry',
          caseSensitive: false,
        ).allMatches(text)) {
          nativeBefunde.add('$pfad:${_zeile(text, treffer.start)}');
        }
      }
      expect(
        nativeBefunde,
        isEmpty,
        reason:
            'Die native Android-Seite des Fehlerdienstes wird nirgends selbst '
            'aktiviert – der Start läuft nur über die Dart-Optionen in '
            'lib/fehlerberichte.dart (AK7): $nativeBefunde',
      );

      final gemergt = _gemergtesReleaseManifest();
      if (gemergt != null) {
        final text = _ohneXmlKommentare(gemergt.readAsStringSync());
        final meta = RegExp(r'<meta-data\b[^>]*>', dotAll: true)
            .allMatches(text)
            .where(
              (t) => RegExp(r'android:name="io\.sentry\.').hasMatch(t.group(0)!),
            );
        expect(
          meta.toList(),
          isEmpty,
          reason:
              'Das gemergte Manifest des Release-Baus (${gemergt.path}) trägt '
              'kein Meta-Data des Fehlerdienstes: '
              '${meta.map((t) => t.group(0)).toList()}',
        );
      }
    },
  );

  // ---- AK8 (Fehlerberichte AP4): Keine Nutzer-/Geräte-/Installations-ID ----

  test(
    'Keine Nutzer-, Geräte- oder Installations-Kennung: Fehlerbericht geht '
    'ohne Nutzer auf die Reise (Gegenprobe mit sendDefaultPii an), lib/ setzt '
    'keine Kennung und ruft nur die drei erlaubten Paket-Schnittstellen auf',
    () async {
      // 1. Versandweg mit den Optionen der App: Bericht ohne Nutzer.
      final transport = _AufzeichnenderTransport();
      final options = konfiguriert('produktion')..transport = transport;
      final client = SentryClient(options);

      final id = await client.captureException(
        StateError('Sound fehlt'),
        stackTrace: StackTrace.current,
      );

      expect(
        id,
        isNot(SentryId.empty()),
        reason:
            'Der Bericht ist entstanden und wurde abgeschickt – Absturz- und '
            'Fehlerberichte bleiben voll erhalten.',
      );
      expect(
        transport.umschlaege,
        hasLength(1),
        reason:
            'Genau ein Umschlag geht auf die Reise (gezeichnet: '
            '${transport.umschlaege.length}).',
      );
      final posten = transport.umschlaege.single.items;
      expect(
        posten.map((p) => p.header.type).toList(),
        ['event'],
        reason:
            'Der Umschlag besteht aus genau dem Fehlerbericht, ohne weitere '
            'Posten.',
      );
      final ereignis =
          jsonDecode(utf8.decode(await posten.single.dataFactory()))
              as Map<String, dynamic>;
      expect(
        ereignis['exception'],
        isNotNull,
        reason: 'Es ist ein Fehlerbericht (Inhalt: $ereignis).',
      );
      expect(
        ereignis['environment'],
        'produktion',
        reason: 'Die Umgebung aus dem Bau steht im Bericht.',
      );
      expect(
        ereignis.containsKey('user'),
        isFalse,
        reason:
            'Im Bericht steht kein Nutzer – keine Nutzer-, Geräte- oder '
            'Installations-Kennung und keine automatisch ermittelte Adresse '
            '(AK8). Inhalt: $ereignis',
      );
      expect(
        Sentry.isEnabled,
        isFalse,
        reason: 'Auch dieser Weg initialisiert den Fehlerdienst nicht.',
      );

      // 2. Gegenprobe: Mit sendDefaultPii = true hängt das Paket einen Nutzer an.
      final transportAn = _AufzeichnenderTransport();
      final optionsAn = SentryFlutterOptions()
        ..sendDefaultPii = true
        ..transport = transportAn;
      await SentryClient(optionsAn).captureException(
        StateError('Sound fehlt'),
        stackTrace: StackTrace.current,
      );
      final postenAn = transportAn.umschlaege.single.items.single;
      final ereignisAn =
          jsonDecode(utf8.decode(await postenAn.dataFactory()))
              as Map<String, dynamic>;
      expect(
        ereignisAn['user'],
        isNotNull,
        reason:
            'Mit sendDefaultPii an trägt derselbe Bericht einen Nutzer '
            '(Inhalt: $ereignisAn) – die Prüfung auf „kein Nutzer“ sieht einen '
            'Nutzer, wenn einer dazukommt.',
      );

      // 3. Statisch unter lib/: keine Nutzer-, Geräte- oder Installations-
      //    Kennung, nur die drei erlaubten Paket-Aufrufe, captureException nur
      //    mit Fehler und Stacktrace.
      final quelltext = dartQuelltext('lib');
      final code = quelltext.values.join('\n');

      final kennungsBefunde = <String>[];
      final kennung = RegExp(
        r'\bsetUser\s*\(|\bSentryUser\b|\bconfigureScope\s*\(|'
        r'\bbindToScope\b|\bsetUser(?:Id|Email|Name|name)\b|'
        r'\b[Ii]nstallations?[Ii]d\b|\b[Ii]nstallations?_?[Ii][Dd]\b|'
        r'\b[Dd]evice_?[Ii][Dd]\b|\b[Gg]er(?:ä|ae)te_?[Ii][Dd]\b|'
        r'\buniqueId\b|\bandroidId\b|\badvertisingId\b|\bidentifierForVendor\b',
      );
      for (final eintrag in quelltext.entries) {
        for (final treffer in kennung.allMatches(eintrag.value)) {
          kennungsBefunde.add(
            '${eintrag.key}:${_zeile(eintrag.value, treffer.start)}: '
            '${treffer.group(0)}',
          );
        }
      }
      expect(
        kennungsBefunde,
        isEmpty,
        reason:
            'Unter lib/ wird keine Nutzer-ID gesetzt und keine Geräte- oder '
            'Installations-Kennung geführt: $kennungsBefunde',
      );

      final aufgerufen = <String>{
        for (final eintrag in quelltext.entries)
          for (final treffer in RegExp(
            r'\bSentry(?:Flutter)?\.\w+',
          ).allMatches(eintrag.value))
            treffer.group(0)!,
      };
      expect(
        aufgerufen,
        {'Sentry.isEnabled', 'Sentry.captureException', initNadel},
        reason:
            'Die App ruft vom Fehlerdienst-Paket nur die Initialisierung, '
            'isEnabled und captureException auf: $aufgerufen',
      );

      final nurFehlerUndStapel = RegExp(
        r'^\s*fehler\s*,\s*stackTrace:\s*stapel\s*$',
      );
      final meldungen = methodenAufrufe(code, 'captureException');
      expect(meldungen, isNotEmpty, reason: 'Fehler werden gemeldet.');
      expect(
        meldungen.every(nurFehlerUndStapel.hasMatch),
        isTrue,
        reason:
            'captureException bekommt nur den Fehler und den Stacktrace – '
            'keine Nutzer-ID, keine Kontextdaten (Argumente: $meldungen).',
      );
    },
  );

  // ---- AK9 (Fehlerberichte AP4): Widerspruchsfreie README-Beschreibung -----

  test(
    'README beschreibt Fehlerberichte widerspruchsfrei: nur Absturz- und '
    'Fehlerberichte, keine Sitzungsverfolgung, keine persönlichen Daten und '
    'keine Kennung, beide Schalter aus und keine unverneinte Nennung',
    () {
      final readme = File('README.md').readAsStringSync();
      final beschreibung = _fliesstext(_readmeBeschreibung(readme));
      expect(
        beschreibung,
        isNotEmpty,
        reason:
            'Die README hat einen beschreibenden Teil vor dem '
            'Änderungsprotokoll („## Stand“).',
      );

      expect(
        RegExp(
          r'\b(?:nur|ausschließlich)\s+Absturz-\s*und\s+Fehlerberichte\b',
        ).hasMatch(beschreibung),
        isTrue,
        reason:
            'Die README sagt, dass nur Absturz- und Fehlerberichte den Weg zum '
            'Fehlerdienst finden (AK9).',
      );
      expect(
        RegExp(r'keine\s+Sitzungsverfolgung').hasMatch(beschreibung),
        isTrue,
        reason:
            'Die README sagt, dass keine Sitzungsverfolgung stattfindet (AK9).',
      );
      expect(
        RegExp(
          r'keine\s+(?:persönlichen|personenbezogenen)\s+Daten',
        ).hasMatch(beschreibung),
        isTrue,
        reason:
            'Die README sagt, dass keine persönlichen Daten gesendet werden '
            '(AK9).',
      );
      expect(
        RegExp(
          r'\bkeine\b[^.]*?\bGeräte-\s*oder\s*Installations-?\s?Kennung'
          r'|\bkeine\s+Nutzer-,\s*Geräte-\s*oder\s*Installations-?Kennung',
        ).hasMatch(beschreibung),
        isTrue,
        reason:
            'Die README sagt auch, dass keine Nutzer-, Geräte- oder '
            'Installations-Kennung gesendet wird (AK8).',
      );

      // Beide genannten Schalter stehen auf „aus“ – nirgends auf „an“.
      final zustaende = RegExp(
        r'\b(enableAutoSessionTracking|sendDefaultPii)\s*(?:=|ist)\s*'
        r'(true|false|an|aus)\b',
      )
          .allMatches(beschreibung)
          .map((t) => '${t.group(1)} ${t.group(2)}')
          .toList();
      for (final schalter in const [
        'enableAutoSessionTracking',
        'sendDefaultPii',
      ]) {
        expect(
          zustaende.where((z) => z.startsWith('$schalter ')),
          isNotEmpty,
          reason:
              'Die README nennt den Schalter $schalter mit seinem Zustand '
              '(gefunden: $zustaende).',
        );
        expect(
          zustaende.where((z) => z.startsWith('$schalter ')),
          everyElement(anyOf(endsWith(' false'), endsWith(' aus'))),
          reason:
              'In der README ist $schalter nirgends „an“ oder „true“ '
              '(gefunden: $zustaende).',
        );
      }

      // Widerspruchsfreiheit im gesamten beschreibenden Teil: Jede Nennung
      // einer Sitzungsverfolgung, Kennung oder persönlicher Daten ist im
      // selben Teilsatz verneint.
      final geglaettet = beschreibung.replaceAll('-,', '-');
      final nennung = RegExp(
        r'Sitzungsverfolgung|Sitzungsmeldung(?:en)?|Sitzungsbericht(?:e|es)?|'
        r'\bSitzungstracking\b|\bSession-?\s?Tracking\b|Nutzer-?\s?ID\b|'
        r'Nutzer-?\s?Kennung\b|(?:Installations|Geräte)-?\s?Kennung|'
        r'persönlichen Daten|personenbezogenen?\s(?:Daten|Angaben)',
      );
      final verneint = RegExp(
        r'\bkein\w*|\bohne\b|\bnicht\b|\bnirgends\b|\bniemals\b|\bsonst\b|'
        r'–|\baus\b|\b(?:ab|de|in)aktiviert\b|\babzuschalten\b|\binaktiv\b',
      );
      final widersprueche = <String>[];
      for (final satz in RegExp(r'[^.;:!?(),|]+').allMatches(geglaettet)) {
        final teilsatz = satz.group(0)!.trim();
        if (!nennung.hasMatch(teilsatz)) continue;
        if (!verneint.hasMatch(teilsatz)) widersprueche.add('„$teilsatz“');
      }
      expect(
        nennung.allMatches(geglaettet).length,
        greaterThan(0),
        reason:
            'Der beschreibende Teil der README nennt die Themen '
            '(Sitzungsverfolgung, Nutzer-Kennung, persönliche Daten).',
      );
      expect(
        widersprueche,
        isEmpty,
        reason:
            'Kein Teilsatz der README nennt Sitzungsverfolgung, '
            'Sitzungsmeldungen, eine Nutzer-, Geräte- oder '
            'Installations-Kennung oder persönliche Daten, ohne sie zu '
            'verneinen (AK7–AK9): $widersprueche',
      );
    },
  );
}

// ---- Gemeinsame Helfer der Regressionssuite Fehlerberichte -----------------

/// Zeilennummer (1-basiert) von [position] im [code].
int _zeile(String code, int position) =>
    '\n'.allMatches(code.substring(0, position)).length + 1;

/// Eine `catch`-Klausel im (kommentarfreien) Quelltext: Zeile und Block.
class _Fangstelle {
  const _Fangstelle({required this.zeile, required this.block});

  final int zeile;
  final String block;
}

/// Alle `catch`-Klauseln in [code] (ohne Kommentare, Zeichenketten bleiben).
List<_Fangstelle> _fangstellen(String code) => [
      for (final treffer in RegExp(
        r'\bcatch\b\s*(?:\([^)]*\))?\s*\{',
      ).allMatches(code))
        _Fangstelle(
          zeile: _zeile(code, treffer.start),
          block: _block(code, treffer.end - 1),
        ),
    ];

/// Block ab der öffnenden Klammer bei [oeffnend] bis zur passenden
/// schließenden (Zeichenketten werden übersprungen).
String _block(String code, int oeffnend) {
  var tiefe = 0;
  var i = oeffnend;
  while (i < code.length) {
    final zeichen = code[i];
    if (zeichen == "'" || zeichen == '"') {
      i = _endeZeichenkette(code, i) + 1;
      continue;
    }
    if (zeichen == '{') tiefe++;
    if (zeichen == '}') {
      tiefe--;
      if (tiefe == 0) return code.substring(oeffnend, i + 1);
    }
    i++;
  }
  fail('Kein Blockende nach Position $oeffnend.');
}

/// Der catch-Block des innersten try, das [position] umschließt – oder `null`.
String? _umschliessenderFang(String code, int position) {
  final versuche = RegExp(
    r'\btry\s*\{',
  ).allMatches(code).where((t) => t.start < position);
  for (final treffer in versuche.toList().reversed) {
    final tryBlock = _block(code, treffer.end - 1);
    final tryEnde = treffer.end - 1 + tryBlock.length;
    if (position >= tryEnde) continue;
    final danach = RegExp(
      r'^\s*catch\b\s*(?:\([^)]*\))?\s*\{',
    ).firstMatch(code.substring(tryEnde));
    if (danach == null) return null;
    return _block(code, tryEnde + danach.end - 1);
  }
  return null;
}

/// Zeilennummer der catch-Klausel mit `rethrow` in `DateiPersistenz.speichern`.
int _zeileDerWeiterReichendenStelle(Map<String, String> quelltext) {
  final code = quelltext['lib/core/services/persistence.dart']!;
  final speichern = RegExp(r'Future<void>\s+speichern\s*\(').firstMatch(code);
  expect(
    speichern,
    isNotNull,
    reason: 'DateiPersistenz.speichern existiert.',
  );
  for (final stelle in _fangstellen(code)) {
    if (stelle.zeile > _zeile(code, speichern!.start) &&
        stelle.block.contains('rethrow;')) {
      return stelle.zeile;
    }
  }
  fail('DateiPersistenz.speichern hat keine catch-Klausel mit rethrow.');
}

/// Ende (Index des schließenden Anführungszeichens) der Zeichenkette ab
/// [start]; überliest Escapes und dreifache Anführungszeichen.
int _endeZeichenkette(String code, int start) {
  final anfuehrung = code[start];
  final dreifach = code.startsWith(anfuehrung * 3, start);
  final schluss = dreifach ? anfuehrung * 3 : anfuehrung;
  var i = start + schluss.length;
  while (i < code.length) {
    if (code[i] == r'\' && i + 1 < code.length) {
      i += 2;
      continue;
    }
    if (code.startsWith(schluss, i)) return i + schluss.length - 1;
    i++;
  }
  return code.length - 1;
}

/// Ersetzt den Inhalt jeder Zeichenkette durch Leerzeichen; Zeilenumbrüche
/// bleiben. Voraussetzung: Kommentare sind bereits entfernt.
String _ohneZeichenketten(String code) {
  final ausgabe = StringBuffer();
  var i = 0;
  while (i < code.length) {
    final zeichen = code[i];
    if (zeichen != "'" && zeichen != '"') {
      ausgabe.write(zeichen);
      i++;
      continue;
    }
    final ende = _endeZeichenkette(code, i);
    for (var j = i; j <= ende; j++) {
      ausgabe.write(code[j] == '\n' ? '\n' : ' ');
    }
    i = ende + 1;
  }
  return ausgabe.toString();
}

/// Alle Berechtigungen aus den `uses-permission`-Elementen eines Manifests.
List<String> _verwendeteBerechtigungen(String manifest) => RegExp(
      r'<uses-permission(?:-sdk-\d+)?\s[^>]*?android:name="([^"]+)"',
    ).allMatches(manifest).map((t) => t.group(1)!).toList();

/// Je `uses-permission`-Element des Merger-Berichts die `ADDED from`-Quellen.
Map<String, List<String>> _berechtigungsHerkunft(String bericht) {
  final ergebnis = <String, List<String>>{};
  String? aktuelle;
  for (final zeile in bericht.split('\n')) {
    final kopf = RegExp(
      r'^uses-permission(?:-sdk-\d+)?#(.+)$',
    ).firstMatch(zeile);
    if (kopf != null) {
      aktuelle = kopf.group(1)!.trim();
      ergebnis[aktuelle] = [];
      continue;
    }
    if (aktuelle == null) continue;
    if (zeile.startsWith('\t')) continue;
    final quelle = RegExp(r'^ADDED from (.+)$').firstMatch(zeile);
    if (quelle != null) {
      ergebnis[aktuelle]!.add(quelle.group(1)!.trim());
      continue;
    }
    if (zeile.trim().isNotEmpty) aktuelle = null;
  }
  return ergebnis;
}

/// `applicationId` aus `android/app/build.gradle.kts`.
String _applicationIdAusGradle() {
  final gradle = File('android/app/build.gradle.kts').readAsStringSync();
  final treffer = RegExp(r'applicationId\s*=\s*"([^"]+)"').firstMatch(gradle);
  return treffer?.group(1) ?? '';
}

/// Gemergtes Manifest des Release-Baus, falls ein Bau liegt.
File? _gemergtesReleaseManifest() {
  const wurzel = 'build/app/intermediates/merged_manifests';
  if (!Directory(wurzel).existsSync()) return null;
  for (final datei in Directory(wurzel).listSync(recursive: true)) {
    if (datei is! File || !datei.path.endsWith('AndroidManifest.xml')) {
      continue;
    }
    if (datei.path.replaceAll(Platform.pathSeparator, '/').contains('/release/')) {
      return datei;
    }
  }
  return null;
}

/// `aapt2` (oder `aapt`) aus dem Android-SDK, höchste Build-Tools-Version
/// zuerst – oder `null`.
File? _aaptFinden() {
  final stammPfade = <String?>[
    Platform.environment['ANDROID_HOME'],
    Platform.environment['ANDROID_SDK_ROOT'],
    _sdkAusLocalProperties(),
    '/usr/local/lib/android/sdk',
    Platform.environment['RUNNER_TOOL_CACHE'] != null
        ? '${Platform.environment['RUNNER_TOOL_CACHE']}/android-sdk'
        : null,
    Platform.environment['HOME'] != null
        ? '${Platform.environment['HOME']}/android-sdk'
        : null,
  ];
  final kandidaten = <File>[];
  for (final stamm in stammPfade) {
    if (stamm == null || !Directory(stamm).existsSync()) continue;
    final buildTools = Directory('$stamm/build-tools');
    if (!buildTools.existsSync()) continue;
    for (final version in buildTools.listSync()) {
      if (version is! Directory) continue;
      for (final name in const ['aapt2', 'aapt']) {
        final datei = File('${version.path}/$name');
        if (datei.existsSync()) kandidaten.add(datei);
      }
    }
  }
  if (kandidaten.isEmpty) return null;
  kandidaten.sort((a, b) {
    final va = a.parent.uri.pathSegments.where((s) => s.isNotEmpty).last;
    final vb = b.parent.uri.pathSegments.where((s) => s.isNotEmpty).last;
    final vergleich = _versionVergleichen(vb, va);
    if (vergleich != 0) return vergleich;
    return a.path.endsWith('/aapt2') ? -1 : 1;
  });
  return kandidaten.first;
}

String? _sdkAusLocalProperties() {
  final datei = File('android/local.properties');
  if (!datei.existsSync()) return null;
  for (final zeile in datei.readAsLinesSync()) {
    if (!zeile.startsWith('sdk.dir=')) continue;
    return zeile.substring('sdk.dir='.length).replaceAll(r'\:', ':');
  }
  return null;
}

int _versionVergleichen(String a, String b) {
  final ta = a.split('.').map((t) => int.tryParse(t) ?? 0).toList();
  final tb = b.split('.').map((t) => int.tryParse(t) ?? 0).toList();
  for (var i = 0; i < ta.length || i < tb.length; i++) {
    final x = i < ta.length ? ta[i] : 0;
    final y = i < tb.length ? tb[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}

/// Berechtigungen des APK laut `aapt2 dump permissions` (oder `aapt`).
List<String> _berechtigungenAusApk(String apk, File aapt) {
  final argumente = <String>[
    if (aapt.path.endsWith('aapt2')) 'dump',
    'permissions',
    apk,
  ];
  final ergebnis = Process.runSync(aapt.path, argumente);
  final ausgabe = '${ergebnis.stdout}\n${ergebnis.stderr}';
  expect(
    ergebnis.exitCode,
    0,
    reason: '${aapt.path} ${argumente.join(' ')} schlägt fehl: $ausgabe',
  );
  return RegExp(
    r"""uses-permission(?:-sdk-\d+)?:\s*name='([^']+)'""",
  ).allMatches(ausgabe).map((t) => t.group(1)!).toList();
}

/// Alle vom Projekt gepflegten Dateien unter `android/`.
List<File> _androidProjektDateien() {
  const endungen = [
    '.xml',
    '.gradle',
    '.gradle.kts',
    '.kts',
    '.properties',
    '.kt',
    '.java',
    '.pro',
    '.toml',
  ];
  return Directory('android')
      .listSync(recursive: true)
      .whereType<File>()
      .where((datei) {
        final pfad = datei.path.replaceAll(Platform.pathSeparator, '/');
        if (pfad.endsWith('GeneratedPluginRegistrant.java')) return false;
        if (pfad.endsWith('/local.properties')) return false;
        if (pfad.contains('/.gradle/') || pfad.contains('/build/')) {
          return false;
        }
        return endungen.any(pfad.endsWith);
      })
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
}

String _kommentarfrei(File datei) {
  final pfad = datei.path.replaceAll(Platform.pathSeparator, '/');
  final text = datei.readAsStringSync();
  if (pfad.endsWith('.xml')) return ohneKommentare(_ohneXmlKommentare(text));
  if (pfad.endsWith('.properties')) {
    return text.replaceAll(RegExp(r'#[^\n]*'), '');
  }
  return ohneKommentare(text);
}

String _ohneXmlKommentare(String text) => text.replaceAllMapped(
      RegExp(r'<!--.*?-->', dotAll: true),
      (t) => t.group(0)!.replaceAll(RegExp(r'[^\n]'), ' '),
    );

String _readmeBeschreibung(String readme) {
  final schnitt = RegExp(r'^## Stand\s*$', multiLine: true).firstMatch(readme);
  return schnitt == null ? readme : readme.substring(0, schnitt.start);
}

String _fliesstext(String text) => text
    .replaceAll('**', '')
    .replaceAll('__', '')
    .replaceAll('`', '')
    .replaceAll(RegExp(r'\s+'), ' ');

/// Transport, der Umschläge nur aufzeichnet, ohne Sentry zu initialisieren.
class _AufzeichnenderTransport implements Transport {
  final umschlaege = <SentryEnvelope>[];

  @override
  Future<SentryId?> send(SentryEnvelope envelope) async {
    umschlaege.add(envelope);
    return envelope.header.eventId;
  }
}
