import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/fehlerberichte.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Fehlerberichte an Sentry (Issue „Abstürze und Fehler an Sentry melden“):
/// Entscheidung je Bauschlüssel (AK2), Datenschutz-Optionen (AK4), der Start
/// ohne Schlüssel (AK3), die Fangstellen unter `lib/` (AK6) und die
/// INTERNET-Berechtigung im App-Manifest (AK7). Kein Test hier initialisiert
/// Sentry.
void main() {
  group('fehlerberichteAktiv (AK2)', () {
    test('leerer Schlüssel ist aus', () {
      expect(
        fehlerberichteAktiv(''),
        isFalse,
        reason: 'Ohne Schlüssel (Tests, lokale Bauten) meldet die App nichts.',
      );
    });

    test('der Platzhalter aus dem Bau-Befehl ist aus', () {
      expect(
        fehlerberichteAktiv('{fehlerberichte.dsn}'),
        isFalse,
        reason: 'Der unaufgelöste Platzhalter ist kein Schlüssel.',
      );
    });

    test('eine https://-Adresse ist an', () {
      expect(
        fehlerberichteAktiv('https://abc@example.invalid/1'),
        isTrue,
        reason: 'Nur ein Schlüssel mit HTTPS-Adresse aktiviert die Berichte.',
      );
    });

    test('Alles ohne HTTPS-Präfix ist aus', () {
      expect(
        fehlerberichteAktiv('http://abc@example.invalid/1'),
        isFalse,
        reason: 'Unverschlüsselt ist kein gültiger Schlüssel.',
      );
      expect(
        fehlerberichteAktiv(' https://abc@example.invalid/1'),
        isFalse,
        reason: 'Der Schlüssel muss selbst mit der Adresse beginnen.',
      );
    });
  });

  group('konfiguriereSentryOptions (AK4)', () {
    test('setzt environment, sendDefaultPii, attachScreenshot, '
        'attachViewHierarchy und tracesSampleRate wie gefordert', () {
      final options = SentryFlutterOptions();
      konfiguriereSentryOptions(options, umgebung: 'produktion');

      expect(
        options.environment,
        'produktion',
        reason: 'Die Umgebung kommt aus dem Bau (FEHLERBERICHTE_UMGEBUNG).',
      );
      expect(
        options.sendDefaultPii,
        isFalse,
        reason: 'Keine personenbezogenen Daten (Zielgruppe Kinder).',
      );
      expect(
        options.attachScreenshot,
        isFalse,
        reason: 'Keine Bildschirmfotos in Fehlerberichten.',
      );
      expect(
        options.attachViewHierarchy,
        isFalse,
        reason: 'Keine View-Hierarchie (enthält Texte der Oberfläche).',
      );
      expect(options.tracesSampleRate, 0, reason: 'Kein Performance-Tracing.');
    });

    test('hängt den Breadcrumb-Filter als beforeBreadcrumb an', () {
      final options = SentryFlutterOptions();
      konfiguriereSentryOptions(options, umgebung: 'test');

      final callback = options.beforeBreadcrumb;
      expect(callback, isNotNull, reason: 'beforeBreadcrumb ist gesetzt.');
      final klick = Breadcrumb.userInteraction(
        subCategory: 'click',
        data: {'label': 'Los geht’s!'},
      );
      expect(
        callback!(klick, Hint()),
        isNull,
        reason:
            'Breadcrumbs mit Texten aus der Oberfläche fallen durch den '
            'Filter weg (auch über beforeBreadcrumb).',
      );
      final navigation = Breadcrumb(category: 'navigation');
      expect(
        callback(navigation, Hint()),
        same(navigation),
        reason: 'Navigation kommt über beforeBreadcrumb durch.',
      );
    });

    test('lässt Session Replay und Nutzerfeedback auf Paket-Standard (aus) '
        'und fügt keine Integration hinzu', () {
      final frisch = SentryFlutterOptions();
      final options = SentryFlutterOptions();
      konfiguriereSentryOptions(options, umgebung: 'test');

      expect(
        options.replay.sessionSampleRate,
        isNull,
        reason: 'Session Replay ist aus (keine Sampling-Rate gesetzt).',
      );
      expect(
        options.replay.onErrorSampleRate,
        isNull,
        reason: 'Session Replay bei Fehlern ist aus (keine Sampling-Rate).',
      );
      expect(
        options.replay.sessionSampleRate,
        frisch.replay.sessionSampleRate,
        reason: 'Die Replay-Sampling-Raten bleiben auf Paket-Standard.',
      );
      expect(
        options.replay.onErrorSampleRate,
        frisch.replay.onErrorSampleRate,
        reason: 'Die Replay-Sampling-Raten bleiben auf Paket-Standard.',
      );
      expect(
        options.feedback.showBranding,
        frisch.feedback.showBranding,
        reason: 'Die Feedback-Optionen bleiben auf Paket-Standard.',
      );
      expect(
        options.integrations,
        isEmpty,
        reason: 'Weder Replay- noch Feedback-Integration wird hinzugefügt.',
      );
    });
  });

  group('Fehlerberichte ohne Sitzungen und Geräte-ID (AP4, AK7, AK8)', () {
    test(
      'AK7: Sitzungsverfolgung ist aus – enableAutoSessionTracking ist false, '
      'obwohl der Paket-Standard an ist',
      () {
        final frisch = SentryFlutterOptions();
        expect(
          frisch.enableAutoSessionTracking,
          isTrue,
          reason: 'Vorher: Der Paket-Standard ist an (eine Sitzungsmeldung je '
              'App-Start) – die Option muss also aktiv abgeschaltet werden, '
              'sonst prüft dieser Test nichts.',
        );

        final options = SentryFlutterOptions();
        konfiguriereSentryOptions(options, umgebung: 'test');
        expect(
          options.enableAutoSessionTracking,
          isFalse,
          reason: 'Sitzungsverfolgung ist aus: Der Fehlerdienst bekommt nur '
              'Absturz- und Fehlerberichte, keine Sitzungsmeldung beim '
              'App-Start (AK7).',
        );
      },
    );

    test(
      'AK7: starteApp reicht die Optionen mit abgeschalteter Sitzungs-'
      'verfolgung an genau einer Stelle an SentryFlutter.init',
      () {
        final options = SentryFlutterOptions();
        konfiguriereSentryOptions(options, umgebung: 'produktion');
        expect(
          options.enableAutoSessionTracking,
          isFalse,
          reason: 'Die Umgebung ändert nichts an der Sitzungs-Verfolgung.',
        );

        final code = dartDateienUnter('lib').values.join('\n');
        final initAufrufe = RegExp(r'SentryFlutter\s*\.\s*init\s*\(')
            .allMatches(code)
            .length;
        expect(initAufrufe, 1, reason: 'Genau eine Initialisierung (starteApp).');
        final quelltext = dartDateienUnter('lib')['lib/fehlerberichte.dart']!;
        expect(
          quelltext,
          contains('konfiguriereSentryOptions(options, umgebung: umgebung)'),
          reason: 'Der init-Aufruf konfiguriert die Optionen über die geprüfte '
              'Funktion – die abgeschaltete Sitzungsverfolgung ist damit Teil '
              'jeden Starts mit Schlüssel.',
        );
      },
    );

    test(
      'AK8: Es wird keine Nutzer-ID gesendet – sendDefaultPii ist false und '
      'lib/ setzt nirgends einen Nutzer',
      () {
        final options = SentryFlutterOptions();
        konfiguriereSentryOptions(options, umgebung: 'test');
        expect(
          options.sendDefaultPii,
          isFalse,
          reason: 'Nur mit sendDefaultPii würde das Paket eine Geräte- bzw. '
              'Installations-Kennung mitsenden (AK8).',
        );

        // Kein Code unter lib/ setzt einen Nutzer, eine Nutzer-Kennung oder
        // reichert Ereignisse mit Nutzerdaten an. Kommentare zählen nicht.
        final befunde = <String>[];
        final muster = RegExp(
          r'\bsetUser\s*\(|\bSentryUser\b|\bconfigureScope\s*\(|'
          r'\bbindToScope\b|\bsetUsername\b|\bsetUserEmail\b|'
          r'\b[Ii]nstallation_?[Ii][Dd]\b|\b[Dd]evice_?[Ii][Dd]\b',
        );
        for (final eintrag in dartDateienUnter('lib').entries) {
          final code = ohneKommentare(eintrag.value);
          for (final treffer in muster.allMatches(code)) {
            befunde.add(
              '${eintrag.key}:${zeileVon(code, treffer.start)}: '
              '${treffer.group(0)}',
            );
          }
        }
        expect(
          befunde,
          isEmpty,
          reason: 'Unter lib/ wird keine Nutzer- oder Geräte-Kennung gesetzt '
              '(kein setUser, kein SentryUser, kein configureScope/bindToScope): '
              '$befunde',
        );
      },
    );

    test(
      'AK7: Keine native Aktivierung – kein Manifest unter android/ enthält '
      'Meta-Data oder Provider des Fehlerdienstes, keine Gradle-Datei ein '
      'Sentry-Plugin',
      () {
        final dateien = dateienUnter('android')
          .where((datei) =>
              datei.path.endsWith('.xml') ||
              datei.path.endsWith('.gradle') ||
              datei.path.endsWith('.gradle.kts') ||
              datei.path.endsWith('.properties'))
          .toList();
        final pfade =
            dateien.map((d) => d.path.replaceAll(Platform.pathSeparator, '/'));
        expect(
          pfade,
          contains('android/app/src/main/AndroidManifest.xml'),
          reason: 'Der Scan sieht das App-Manifest.',
        );
        expect(
          pfade,
          contains('android/app/build.gradle.kts'),
          reason: 'Der Scan sieht die Gradle-Datei des App-Moduls.',
        );

        final befunde = <String>[];
        for (final datei in dateien) {
          final pfad = datei.path.replaceAll(Platform.pathSeparator, '/');
          final text = ohneKommentare(datei.readAsStringSync());
          if (pfad.endsWith('.xml')) {
            final meta = RegExp(r'<(meta-data|provider)\b[^>]*>', dotAll: true);
            for (final element in meta.allMatches(text)) {
              if (RegExp(
                r'sentry',
                caseSensitive: false,
              ).hasMatch(element.group(0)!)) {
                befunde.add('$pfad: ${element.group(0)}');
              }
            }
          } else {
            // Gradle: Plugin-Id, Sentry-Block (sentry { … }) oder sentry.*-
            // Eigenschaft (Auto-Init, DSN, Tracing) aktivieren das native SDK.
            final gradleMuster = RegExp(
              r'io\.sentry|(?:^|[^\w.])sentry\s*\{|\bsentry\.[\w.-]+\s*=',
              caseSensitive: false,
              multiLine: true,
            );
            for (final treffer in gradleMuster.allMatches(text)) {
              befunde.add('$pfad:${zeileVon(text, treffer.start)}: '
                  '${treffer.group(0)}');
            }
          }
        }
        expect(
          befunde,
          isEmpty,
          reason: 'Der Fehlerdienst wird nur über die Dart-Optionen '
              'initialisiert – keine native Aktivierung in AndroidManifest '
              'oder Gradle (AK7): $befunde',
        );
      },
    );

    test(
      'AK9: Die README beschreibt nur Absturz- und Fehlerberichte, keine '
      'Sitzungsverfolgung und keine persönlichen Daten',
      () {
        final readme = File('README.md').readAsStringSync();
        expect(
          readme,
          contains('Absturz- und Fehlerberichte'),
          reason: 'Die README nennt, dass nur Absturz- und Fehlerberichte '
              'gesendet werden.',
        );
        expect(
          RegExp(r'keine Sitzungsverfolgung').hasMatch(readme),
          isTrue,
          reason: 'Die README nennt, dass keine Sitzungsverfolgung stattfindet.',
        );
        expect(
          RegExp(r'keine (personenbezogenen|persönlichen) Daten').hasMatch(readme),
          isTrue,
          reason: 'Die README nennt, dass keine persönlichen Daten gesendet '
              'werden.',
        );
        expect(
          RegExp(r'Geräte- oder\s+Installations-Kennung|Installations-?Kennung')
              .hasMatch(readme),
          isTrue,
          reason: 'Die README nennt, dass keine Nutzer-, Geräte- oder '
              'Installations-Kennung gesendet wird.',
        );
      },
    );
  });

  group('filterBreadcrumb (AK4)', () {
    test('lässt Navigation durch', () {
      final navigation = Breadcrumb(
        category: 'navigation',
        type: 'navigation',
        data: {'from': '/', 'to': '/ort/bank'},
      );
      expect(
        filterBreadcrumb(navigation),
        same(navigation),
        reason: 'Navigations-Breadcrumbs sind erlaubt.',
      );
    });

    test('lässt error und fatal durch', () {
      final fehler = Breadcrumb(
        category: 'console',
        level: SentryLevel.error,
        message: 'StateError: Spielstand beschädigt',
      );
      final absturz = Breadcrumb(
        category: 'console',
        level: SentryLevel.fatal,
        message: 'Absturz',
      );
      expect(
        filterBreadcrumb(fehler),
        same(fehler),
        reason: 'Fehler-Breadcrumbs (error) sind erlaubt.',
      );
      expect(
        filterBreadcrumb(absturz),
        same(absturz),
        reason: 'Fehler-Breadcrumbs (fatal) sind erlaubt.',
      );
    });

    test('verwirft Breadcrumbs mit Texten aus der Oberfläche', () {
      final klick = Breadcrumb.userInteraction(
        subCategory: 'click',
        data: {'label': 'Los geht’s!'},
      );
      final konsole = Breadcrumb.console(message: 'Name: Emma');
      final netz = Breadcrumb.http(
        url: Uri.parse('https://example.invalid/x'),
        method: 'GET',
      );
      expect(
        filterBreadcrumb(klick),
        isNull,
        reason: 'Widget-Beschriftungen werden nicht aufgezeichnet.',
      );
      expect(
        filterBreadcrumb(konsole),
        isNull,
        reason: 'Konsolen-Texte (könnten Eingaben enthalten) fallen weg.',
      );
      expect(
        filterBreadcrumb(netz),
        isNull,
        reason: 'Netzwerk-Breadcrumbs sind weder Navigation noch Fehler.',
      );
    });

    test('verwirft alles andere und gibt null für null zurück', () {
      final lebenszyklus = Breadcrumb(
        category: 'app.lifecycle',
        level: SentryLevel.info,
      );
      final warnung = Breadcrumb(
        category: 'console',
        level: SentryLevel.warning,
      );
      expect(
        filterBreadcrumb(lebenszyklus),
        isNull,
        reason: 'Info-Breadcrumbs sind nicht erlaubt.',
      );
      expect(
        filterBreadcrumb(warnung),
        isNull,
        reason: 'Nur error/fatal, nicht warning.',
      );
      expect(filterBreadcrumb(null), isNull, reason: 'null bleibt null.');
    });
  });

  group('meldeFehler ohne Initialisierung', () {
    test('Sentry.isEnabled bleibt falsch und es wird nicht geworfen', () async {
      expect(Sentry.isEnabled, isFalse, reason: 'Vorher: Sentry ist aus.');
      await meldeFehler(StateError('Test'), stapel: StackTrace.current);
      expect(
        Sentry.isEnabled,
        isFalse,
        reason: 'Melden ohne Schlüssel ist ein No-op und startet Sentry nicht.',
      );
    });
  });

  group('starteApp (AK3)', () {
    test(
      'ohne Schlüssel ruft appStarten direkt auf und lässt Sentry aus',
      () async {
        var gestartet = 0;
        await starteApp(
          dsn: '',
          umgebung: 'test',
          appStarten: () => gestartet++,
        );
        expect(gestartet, 1, reason: 'Die App startet genau wie bisher.');
        expect(Sentry.isEnabled, isFalse, reason: 'Sentry bleibt inaktiv.');
      },
    );

    test(
      'mit Platzhalter ruft appStarten direkt auf und lässt Sentry aus',
      () async {
        var gestartet = 0;
        await starteApp(
          dsn: '{fehlerberichte.dsn}',
          umgebung: 'test',
          appStarten: () => gestartet++,
        );
        expect(gestartet, 1, reason: 'Die App startet genau wie bisher.');
        expect(Sentry.isEnabled, isFalse, reason: 'Sentry bleibt inaktiv.');
      },
    );

    testWidgets('ohne Schlüssel erscheint der Startbildschirm wie zuvor und '
        'Sentry bleibt aus', (tester) async {
      tester.view.physicalSize = const Size(2560, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await starteApp(
        dsn: '',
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
        reason: 'Startbildschirm wie zuvor (AK3).',
      );
      expect(
        find.byKey(const Key('start_button')),
        findsOneWidget,
        reason: 'Der große Start-Button ist sichtbar.',
      );
      expect(Sentry.isEnabled, isFalse, reason: 'Sentry ist nicht aktiviert.');
    });
  });

  group('Fangstellen unter lib/ (AP2, AK6)', () {
    test('jede Fangstelle, die bewusst weiterläuft, ruft meldeFehler auf – '
        'oder reicht den Fehler weiter', () {
      final befunde = <String>[];
      var anzahl = 0;
      for (final eintrag in dartDateienUnter('lib').entries) {
        for (final stelle in fangstellen(eintrag.value)) {
          anzahl++;
          final meldet = stelle.block.contains('meldeFehler(');
          final reichtWeiter = stelle.block.contains('rethrow;');
          if (!meldet && !reichtWeiter) {
            befunde.add('${eintrag.key}:${stelle.zeile}');
          }
        }
      }
      expect(anzahl, greaterThan(0), reason: 'Der Scan findet Fangstellen.');
      expect(
        befunde,
        isEmpty,
        reason: 'Diese Fangstellen fangen einen Fehler ab und laufen weiter, '
            'ohne ihn zu melden (meldeFehler) oder weiterzureichen (rethrow): '
            '$befunde',
      );
    });

    test('die Fangstellen entsprechen der dokumentierten Liste', () {
      final jeDatei = <String, int>{};
      for (final eintrag in dartDateienUnter('lib').entries) {
        final n = fangstellen(eintrag.value).length;
        if (n > 0) jeDatei[eintrag.key] = n;
      }
      expect(
        jeDatei,
        {
          'lib/core/services/asset_sound.dart': 2,
          'lib/core/services/persistence.dart': 4,
          'lib/core/services/tts_speech.dart': 5,
          'lib/core/state/game_state.dart': 2,
        },
        reason: 'Liste aus lib/fehlerberichte.dart (meldeFehler) und README: '
            '13 Fangstellen, davon meldet jede außer dem Schreibvorgang der '
            'Datei-Persistenz (rethrow, meldet der Aufrufer). Eine neue '
            'Fangstelle muss hier und in der Dokumentation ergänzt werden.',
      );
      // Einzige Ausnahme: der Schreibvorgang der Datei-Persistenz
      // (`_schreibenAtomar` hinter save/speichern) reicht weiter (rethrow),
      // alle anderen melden.
      var rethrows = 0;
      for (final eintrag in dartDateienUnter('lib').entries) {
        for (final stelle in fangstellen(eintrag.value)) {
          if (stelle.block.contains('rethrow;')) rethrows++;
        }
      }
      expect(rethrows, 1,
          reason: 'Nur der Schreibvorgang der Datei-Persistenz reicht '
              'weiter.');
    });

    test('jeder meldeFehler-Aufruf an einer Fangstelle reicht den Stacktrace '
        'weiter und wartet nicht auf den Versand', () {
      final befunde = <String>[];
      for (final eintrag in dartDateienUnter('lib').entries) {
        if (eintrag.key == 'lib/fehlerberichte.dart') continue;
        final quelltext = eintrag.value;
        final aufrufe =
            RegExp(r'\bmeldeFehler\s*\(').allMatches(quelltext).length;
        final korrekt = RegExp(
          r'unawaited\(\s*meldeFehler\(\s*\w+\s*,\s*stapel:\s*\w+\s*\)\s*\)',
        ).allMatches(quelltext).length;
        if (aufrufe != korrekt) {
          befunde.add('${eintrag.key}: $aufrufe Aufrufe, $korrekt korrekt');
        }
      }
      expect(
        befunde,
        isEmpty,
        reason: 'Muster ist `unawaited(meldeFehler(e, stapel: st))`: Stacktrace '
            'mitgeben und nicht warten (das Spiel darf nicht hängen): $befunde',
      );
    });

    test('fehlerberichte.dart bleibt die einzige Datei mit Sentry-Import und '
        'direktem Sentry-Aufruf', () {
      final mitImport = <String>[];
      final mitDirektemAufruf = <String>[];
      for (final eintrag in dartDateienUnter('lib').entries) {
        if (eintrag.value.contains('package:sentry_flutter/')) {
          mitImport.add(eintrag.key);
        }
        if (RegExp(r'\bSentry\.(capture|init|isEnabled)').hasMatch(eintrag.value)) {
          mitDirektemAufruf.add(eintrag.key);
        }
      }
      expect(mitImport, ['lib/fehlerberichte.dart'],
          reason: 'Alles zu Sentry liegt in fehlerberichte.dart.');
      expect(mitDirektemAufruf, ['lib/fehlerberichte.dart'],
          reason: 'Fangstellen rufen nur meldeFehler auf.');
    });

    test('Fangstellen laufen weiter und lassen Sentry aus: defekter '
        'Spielstand, Speichern schlägt fehl', () async {
      expect(Sentry.isEnabled, isFalse, reason: 'Vorher: Sentry ist aus.');
      final ordner = await Directory.systemTemp.createTemp('muenzrakete');
      addTearDown(() => ordner.delete(recursive: true));
      final datei = File(
          '${ordner.path}${Platform.pathSeparator}${DateiPersistenz.dateiName}');
      await datei.writeAsString('{kein gültiges json');

      final persistenz = DateiPersistenz(verzeichnis: () async => ordner);
      expect(await persistenz.load(), isNull,
          reason: 'Fangstelle DateiPersistenz.load: null statt Absturz.');
      await persistenz.clear();
      expect(await datei.exists(), isFalse,
          reason: 'Fangstelle DateiPersistenz.clear: danach ist weg.');

      // Speichern schlägt fehl: Das Spiel läuft weiter (Fangstelle
      // GameState._speichern), Sentry bleibt aus.
      final stand = GameState(persistenz: _WerfendePersistenz());
      await stand.gibBelohnung(xpGewinn: 40, centGewinn: 50, sterneGewinn: 3);
      expect(stand.taschengeldCent, 250,
          reason: 'Startgeld 200 plus 50 Cent – trotz fehlgeschlagenem '
              'Speichern.');
      expect(Sentry.isEnabled, isFalse,
          reason: 'Melden ohne Schlüssel ist ein No-op, Sentry bleibt aus.');
    });
  });

  group('Android-Manifest (AP2, AK7)', () {
    test('das App-Manifest erklärt INTERNET und keine weitere Berechtigung',
        () {
      final manifest =
          File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(
        berechtigungen(manifest),
        ['android.permission.INTERNET'],
        reason: 'INTERNET ist die einzige Berechtigung der App – nur für die '
            'Fehlerberichte in einem Bau mit Schlüssel.',
      );
    });

    test('das gemergte Manifest des Release-Baus (falls vorhanden) erklärt '
        'INTERNET und sonst keine Geräte-Berechtigung', () {
      final datei = _gemergtesReleaseManifest();
      if (datei == null) {
        markTestSkipped('Kein Release-Bau vorhanden (build/app/...).');
        return;
      }
      final manifest = datei.readAsStringSync();
      final verwendet = berechtigungen(manifest);
      expect(
        verwendet,
        contains('android.permission.INTERNET'),
        reason: 'INTERNET steht in der gemergten Manifest des Release-Baus.',
      );
      // Erlaubt ist außerdem nur, was die App selbst definiert: Die
      // AndroidX-Bibliothek des Flutter-Gerüsts legt eine eigene
      // Signatur-Berechtigung an (DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION)
      // und verwendet sie selbst – das ist keine Geräte-Berechtigung und
      // stand schon in jedem Bau vor dem Fehlerdienst.
      final eigene = RegExp(
        r'<permission\s[^>]*?android:name="([^"]+)"[^>]*?protectionLevel="signature"',
        dotAll: true,
      ).allMatches(manifest).map((t) => t.group(1)!).toSet();
      expect(eigene, isNotEmpty, reason: 'Die Signatur-Berechtigung der '
          'AndroidX-Bibliothek ist definiert.');
      expect(
        eigene.every((name) => name.startsWith('de.muenzrakete.prototype.')),
        isTrue,
        reason: 'Selbst definierte Berechtigungen tragen die App-ID als '
            'Präfix: $eigene',
      );
      final weitere = verwendet
          .where((b) => b != 'android.permission.INTERNET' && !eigene.contains(b))
          .toList();
      expect(
        weitere,
        isEmpty,
        reason: 'Außer INTERNET und der eigenen Signatur-Berechtigung der '
            'AndroidX-Bibliothek darf das Release-APK nichts verwenden '
            '(insbesondere nichts aus dem Fehlerdienst-Paket): $weitere',
      );
    });
  });

  _alterFilterGruppe();
}

/// Alter-Filter der Fehlerberichte (Issue „Sechs neue Welten …“, AP2a,
/// R9 / AK4): Alter und Altersgruppe stehen in keinem Fehlerbericht – keine
/// Tags, kein Kontext, keine Extras, keine Nutzerdaten. Als Gruppe in dieser
/// Sammel-Testdatei (jede Testdatei kostet rund 10 s Kompilierzeit).
void _alterFilterGruppe() {
  group('istAlterSchluessel (R9)', () {
    test('erkennt die Alter-Schlüssel unabhängig von Schreibweise und '
        'Trennzeichen', () {
      for (final schluessel in [
        'alter',
        'Alter',
        'ALTER',
        'altersgruppe',
        'AltersGruppe',
        'age',
        'Age',
        'agegroup',
        'age_group',
        'Age-Group',
        'age group',
      ]) {
        expect(istAlterSchluessel(schluessel), isTrue,
            reason: '$schluessel ist ein Alter-Schlüssel.');
      }
    });

    test('andere Schlüssel bleiben', () {
      for (final schluessel in [
        'level',
        'sterne',
        'xp',
        'taschengeldCent',
        'welt',
        'device',
        'alterx',
        'image',
      ]) {
        expect(istAlterSchluessel(schluessel), isFalse,
            reason: '$schluessel ist kein Alter-Schlüssel.');
      }
    });
  });

  group('filterFehlerbericht (R9, AP2)', () {
    test('null bleibt null', () {
      expect(filterFehlerbericht(null), isNull);
    });

    test('Alter-Schlüssel verschwinden aus Tags, Kontext, Extras und '
        'Nutzerdaten – alles andere bleibt', () {
      final contexts = Contexts();
      contexts['alter'] = 7;
      contexts['device'] = {'model': 'Tablet'};
      final event = SentryEvent(
        tags: {'Alter': '7', 'Level': '2'},
        contexts: contexts,
        // ignore: deprecated_member_use
        extra: {'Age_Group': '6-7', 'spiele': 3},
        user: SentryUser(id: 'u', data: {'age': '7', 'name': 'x'}),
      );

      final gefiltert = filterFehlerbericht(event);

      expect(gefiltert, same(event), reason: 'Das Ereignis bleibt dasselbe.');
      expect(gefiltert!.tags, {'Level': '2'}, reason: 'Alter-Tag weg.');
      expect(gefiltert.contexts.containsKey('alter'), isFalse,
          reason: 'Alter-Kontext weg.');
      expect(gefiltert.contexts['device'], {
        'model': 'Tablet',
      }, reason: 'Andere Kontexte bleiben.');
      // ignore: deprecated_member_use
      expect(gefiltert.extra, {'spiele': 3}, reason: 'Alter-Extra weg.');
      expect(gefiltert.user?.data, {'name': 'x'},
          reason: 'Alter in Nutzerdaten weg.');
    });

    test('Ein Ereignis ohne Alter-Felder kommt unverändert zurück', () {
      final contexts = Contexts();
      contexts['device'] = {'model': 'Tablet'};
      final event = SentryEvent(tags: {'Level': '2'}, contexts: contexts);
      final gefiltert = filterFehlerbericht(event)!;
      expect(gefiltert.tags, {'Level': '2'});
      expect(gefiltert.contexts['device'], {'model': 'Tablet'});
    });
  });

  group('konfiguriereSentryOptions mit Alter-Filter', () {
    test('beforeSend ist gesetzt und filtert Alter-Tags heraus', () async {
      final options = SentryFlutterOptions();
      konfiguriereSentryOptions(options, umgebung: 'test');

      final callback = options.beforeSend;
      expect(callback, isNotNull, reason: 'beforeSend ist gesetzt.');
      final gefiltert = (await callback!(
        SentryEvent(tags: {'alter': '7', 'Level': '2'}),
        Hint(),
      ))!;
      expect(gefiltert.tags, {'Level': '2'},
          reason: 'Der Alter-Tag verlässt das Gerät nicht.');
    });
  });
}

/// Persistenz, deren `save`/`speichern` immer fehlschlägt (z. B. voller
/// Speicher).
class _WerfendePersistenz implements PersistenceService {
  int saveCalls = 0;

  @override
  Future<void> save(Map<String, Object?> data) async {
    saveCalls++;
    throw const FileSystemException('Kein Speicherplatz');
  }

  @override
  Future<void> speichern(Map<String, Object?> Function() zustand) =>
      save(zustand());

  @override
  Future<Map<String, Object?>?> load() async => null;

  @override
  Future<void> clear() async {}
}

/// Alle Dart-Dateien unter [wurzel] (Pfad relativ zum Paket, Slashes) mit
/// ihrem Quelltext.
Map<String, String> dartDateienUnter(String wurzel) {
  final verzeichnis = Directory(wurzel);
  if (!verzeichnis.existsSync()) return {};
  final ergebnis = <String, String>{};
  for (final datei in verzeichnis.listSync(recursive: true)) {
    if (datei is! File || !datei.path.endsWith('.dart')) continue;
    final pfad = datei.path.replaceAll(Platform.pathSeparator, '/');
    ergebnis[pfad] = datei.readAsStringSync();
  }
  return ergebnis;
}

/// Alle Dateien unter [wurzel] (rekursiv).
List<File> dateienUnter(String wurzel) {
  final verzeichnis = Directory(wurzel);
  if (!verzeichnis.existsSync()) return [];
  return verzeichnis
      .listSync(recursive: true)
      .whereType<File>()
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
}

/// [quelltext] ohne Kommentare: Zeilen- (`//`), Dokumentations- (`///`) und
/// Blockkommentare (`/* … */`) sowie XML-Kommentare (`<!-- … -->`) werden zu
/// Leerzeichen; Zeilenumbrüche bleiben, Zeichenketten bleiben unverändert
/// (ein `//` in `'https://'` ist kein Kommentar).
String ohneKommentare(String quelltext) {
  final ausgabe = StringBuffer();
  var i = 0;
  while (i < quelltext.length) {
    final zeichen = quelltext[i];
    final folgt = i + 1 < quelltext.length ? quelltext[i + 1] : '';
    if (zeichen == '/' && folgt == '/') {
      while (i < quelltext.length && quelltext[i] != '\n') {
        ausgabe.write(' ');
        i++;
      }
      continue;
    }
    if (zeichen == '/' && folgt == '*') {
      final ende = quelltext.indexOf('*/', i + 2);
      final bis = ende == -1 ? quelltext.length : ende + 2;
      while (i < bis) {
        ausgabe.write(quelltext[i] == '\n' ? '\n' : ' ');
        i++;
      }
      continue;
    }
    if (zeichen == '<' && quelltext.startsWith('<!--', i)) {
      final ende = quelltext.indexOf('-->', i + 4);
      final bis = ende == -1 ? quelltext.length : ende + 3;
      while (i < bis) {
        ausgabe.write(quelltext[i] == '\n' ? '\n' : ' ');
        i++;
      }
      continue;
    }
    if (zeichen == "'" || zeichen == '"') {
      final ende = _endeDerZeichenkette(quelltext, i);
      ausgabe.write(quelltext.substring(i, ende + 1));
      i = ende + 1;
      continue;
    }
    ausgabe.write(zeichen);
    i++;
  }
  return ausgabe.toString();
}

/// Zeilennummer (1-basiert) von [position] im [code].
int zeileVon(String code, int position) =>
    '\n'.allMatches(code.substring(0, position)).length + 1;

/// Eine `catch`-Klausel im Quelltext: Zeile und Inhalt des Blocks.
class Fangstelle {
  const Fangstelle({required this.zeile, required this.block});

  final int zeile;
  final String block;
}

/// Findet alle `catch`-Klauseln in [quelltext] und liefert Zeile und Block
/// (bis zur passenden schließenden Klammer; Zeichenketten werden
/// übersprungen). Kommentare mit der Klausel-Syntax zählen mit – deshalb
/// steht in Kommentaren unter lib/ keine `catch (`-Syntax.
List<Fangstelle> fangstellen(String quelltext) {
  final klausel = RegExp(r'\bcatch\b\s*(?:\([^)]*\))?\s*\{');
  final stellen = <Fangstelle>[];
  for (final treffer in klausel.allMatches(quelltext)) {
    final oeffnende = treffer.end - 1;
    var tiefe = 0;
    var i = oeffnende;
    while (i < quelltext.length) {
      final zeichen = quelltext[i];
      if (zeichen == "'" || zeichen == '"') {
        i = _endeDerZeichenkette(quelltext, i) + 1;
        continue;
      }
      if (zeichen == '{') tiefe++;
      if (zeichen == '}') {
        tiefe--;
        if (tiefe == 0) break;
      }
      i++;
    }
    final zeile = '\n'.allMatches(quelltext.substring(0, treffer.start)).length + 1;
    stellen.add(
      Fangstelle(
        zeile: zeile,
        block: quelltext.substring(oeffnende, i + 1),
      ),
    );
  }
  return stellen;
}

/// Index des schließenden Anführungszeichens der Zeichenkette, die bei
/// [start] beginnt (überliest Escapes mit Backslash).
int _endeDerZeichenkette(String text, int start) {
  final anfuehrung = text[start];
  var i = start + 1;
  while (i < text.length) {
    final zeichen = text[i];
    if (zeichen == r'\') {
      i += 2;
      continue;
    }
    if (zeichen == anfuehrung) return i;
    i++;
  }
  return text.length - 1;
}

/// Alle Berechtigungen aus den `uses-permission`-Elementen einer Manifest.
List<String> berechtigungen(String manifest) => RegExp(
      r'<uses-permission(?:-sdk-\d+)?\s[^>]*?android:name="([^"]+)"',
    ).allMatches(manifest).map((t) => t.group(1)!).toList();

/// Gemergte Manifest des Release-Baus, falls ein Bau liegt.
File? _gemergtesReleaseManifest() {
  const wurzel = 'build/app/intermediates/merged_manifests';
  if (!Directory(wurzel).existsSync()) return null;
  for (final datei in Directory(wurzel).listSync(recursive: true)) {
    if (datei is! File || !datei.path.endsWith('AndroidManifest.xml')) continue;
    final pfad = datei.path.replaceAll(Platform.pathSeparator, '/');
    if (pfad.contains('/release/')) return datei;
  }
  return null;
}
