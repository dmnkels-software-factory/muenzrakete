import 'dart:io';

import 'package:flutter/rendering.dart' show RenderPadding;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart' show MuenzRaketeApp;
import 'package:muenzrakete/core/registry/place_registry.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/main.dart' as app;
import 'package:muenzrakete/ui/widgets/alters_dialog.dart';
import 'package:muenzrakete/ui/widgets/alters_picker.dart';

import '../helfer/alters_abfrage.dart' show alterBeantworten, sperreLoesen;
import '../helfer/pruefgroessen.dart'
    show
        phoneQuer844,
        phoneQuerSafeAreaInsets,
        querKlein,
        tabletSystemleistenInsets;
import 'sentry_kit.dart' show geraetNachbilden;
import 'ui2t2_kit.dart' show fotografieren;
import 'ui_kit.dart' show alsAufloesung, sammleInteraktive;

/// Abnahme zu AP2 (Issue „Statusleiste und Benachrichtigungen bleiben im
/// Spiel sichtbar“) – die Akzeptanzkriterien 5 und 7:
///
/// - **AK5** „Bei `AppLifecycleState.resumed` wird der Immersiv-Modus erneut
///   aktiviert; der Abnahmetest belegt das erneute Senden nach `resumed`.“
/// - **AK7** „`SafeArea` ist in allen Screens weiterhin vorhanden; der
///   Abnahmetest prüft das.“
///
/// Die Testumgebung hat kein Gerät: Ob Status- und Navigationsleiste auf dem
/// Bildschirm weg sind, ist nur dort sichtbar (AK6 und AK8, manuell). Prüfbar
/// ist hier der Auftrag, den die App dem Gerät stellt, und das Layout, das
/// sie baut.
///
/// **AK5 – Hintergrundwechsel:** Der echte Einstieg `main()` startet die App
/// mit ihren produktiven Diensten (Gerät nachgebildet wie in der
/// Fehlerberichte-Abnahme); der Platform-Kanal „flutter/platform“
/// (`SystemChannels.platform`), über den SystemChrome spricht, bekommt einen
/// aufzeichnenden Handler – auf beiden Tablet-Zielauflösungen des Projekts.
/// Das Kind spielt bis in die Spielwelt, drückt die Home-Taste (Lebenszyklus
/// inactive → hidden → paused, wie unter Android) und kommt zurück (inactive →
/// resumed): Dann muss der immersive Modus erneut beim Gerät eingehen –
/// unmittelbar mit `resumed`, vor jedem Frame –, bei jeder Rückkehr und von
/// jedem Screen aus; danach steht der Screen, den das Kind verlassen hat,
/// unverändert. Nie geht ein anderer Modus oder ein Zurückholen der Leisten.
///
/// **AK7 – SafeArea:** Das Kind öffnet die App auf dem Fire HD 10 mit Status-
/// und Navigationsleiste und auf einem Telefon im Querformat mit Kamera-
/// Ausschnitt, Statusleiste und Gestenleiste (nachgebildet über die
/// View-Insets der Prüfgrößen) und geht durch jeden Screen: Charakter-
/// Erstellung → Alters-Dialog → Spielwelt → Garderobe → Eltern-Sperre →
/// Eltern-Bereich → jeden Ort → jedes Minispiel → zurück; danach mit dem
/// Haus-Button in die Start-Begrüßung und nach einem App-Neustart mit Altstand
/// in die Altersabfrage. Auf jedem Screen muss eine SafeArea vorhanden sein,
/// die die Insets des Geräts wirklich anwendet, und nichts Bedienbares darf in
/// einer Leiste oder unter dem Ausschnitt antreffbar sein.
///
/// Dazu Bildschirmfotos nach `build/abnahme-bilder/` (kein Prüfkriterium).
void main() {
  // Die Fotos werden immer geschrieben (nicht verglichen).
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
    } on Object catch (fehler) {
      printOnFailure('Bildschirmfoto „$name“ nicht entstanden: $fehler');
    }
  }

  /// Die Startkarte eines Minispiels im Ort (Key `spiel_karte_<id>`).
  bool istSpielKarte(Widget w) =>
      w.key is ValueKey<String> &&
      (w.key as ValueKey<String>).value.startsWith('spiel_karte_');

  // ---- AK5: Vollbild nach dem Hintergrundwechsel ---------------------------

  // Beide Tablet-Zielauflösungen des Projekts (test/helfer/pruefgroessen.dart):
  // das Fire HD 10 zeigt 1280×800 dp auf 1920×1200 px (DPR 1,5), die größte
  // Prüfgröße läuft mit DPR 1.
  const tablets = [
    (name: 'quer_1280x800', pixel: Size(1920, 1200), dpr: 1.5),
    (name: 'quer_1920x1200', pixel: Size(1920, 1200), dpr: 1.0),
  ];

  for (final ziel in tablets) {
    testWidgets(
      'AK5: Kind spielt auf ${ziel.name}, legt die App in den Hintergrund und '
      'kommt zurück – nach resumed sendet die App SystemUiMode.immersiveSticky '
      'erneut an das Gerät, bei jeder Rückkehr und auch aus der Garderobe; der '
      'Screen steht danach unverändert',
      (tester) async {
        tester.view.physicalSize = ziel.pixel;
        tester.view.devicePixelRatio = ziel.dpr;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        geraetNachbilden(
          geraeteSpeicher('muenzrakete_vollbild_ak5_${ziel.name}_'),
        );

        // SystemChrome (flutter/platform) aufzeichnen: jeden Aufruf mit
        // Methode und Argumenten festhalten, das Gerät antwortet mit Erfolg.
        // Dieser Handler ersetzt den antwortenden des nachgebildeten Geräts
        // (gleicher Kanal).
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        final aufrufe = <MethodCall>[];
        messenger.setMockMethodCallHandler(SystemChannels.platform, (aufruf) async {
          aufrufe.add(aufruf);
          return 1;
        });
        addTearDown(
          () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
        );

        /// Die Aufrufe, die den System-UI-Modus festlegen oder die Leisten
        /// zurückholen würden.
        Iterable<MethodCall> modusAufrufe() => aufrufe.where(
              (a) => modusMethoden.contains(a.method),
            );

        /// Das bisher gesendete Protokoll für Meldungen.
        String protokoll() => modusAufrufe()
            .map((a) => '${a.method} ${a.arguments}')
            .join('; ');

        /// Meldet [zustaende] nacheinander an die App – wie unter Android
        /// beim Home-Druck (inactive → hidden → paused) und beim Zurückkommen
        /// (inactive → resumed; erst der Wechsel weg von paused lässt resumed
        /// zum Ereignis werden). Nach jedem Wechsel ein Frame.
        Future<void> lebenszyklus(List<AppLifecycleState> zustaende) async {
          for (final zustand in zustaende) {
            tester.binding.handleAppLifecycleStateChanged(zustand);
            await tester.pump();
          }
        }

        Future<void> wegUndZurueck() async {
          await lebenszyklus([
            AppLifecycleState.inactive,
            AppLifecycleState.hidden,
            AppLifecycleState.paused,
          ]);
          await lebenszyklus([
            AppLifecycleState.inactive,
            AppLifecycleState.resumed,
          ]);
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
        }

        // Nur die kleine Tablet-Auflösung macht die Fotos (höchstens 8 je
        // Paket).
        final mitFotos = ziel == tablets.first;

        // 1. Start über den echten Einstieg `main()`.
        tester.binding.scheduleFrame();
        await tester.pump();
        await tester.runAsync(() async {
          await app.main();
          // runApp hängt den Baum an, der Spielstand wird aus der Datei geladen.
          await Future<void>.delayed(const Duration(milliseconds: 100));
        });

        // 2. Spielen wie ein Kind: Start → „Fertig – los geht's!“ → Alter →
        //    Spielwelt.
        await warteBis(tester, () => sichtbar('start_button'));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('start_button')));
        await alterBeantworten(tester, 7);
        await warteBis(tester, () => sichtbar('welt_zurueck_button'));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Das Kind spielt in der Spielwelt, bevor es die App '
              'verlässt.',
        );
        expect(
          modusAufrufe().map((a) => '${a.method} ${a.arguments}').toList(),
          ['SystemChrome.setEnabledSystemUIMode $immersiveSticky'],
          reason: 'Ausgangslage: Beim Start wurde der Modus genau einmal '
              'gesetzt (AK1) – im Spiel selbst nicht noch einmal.',
        );
        if (mitFotos) await foto(tester, 'ap2-vollbild-spielwelt-vor-hintergrund');

        // 3. Home-Taste: Der Weg in den Hintergrund ändert nichts am Modus.
        await lebenszyklus([
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
        ]);
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Im Hintergrund bleibt die Spielwelt im Baum – die App '
              'wurde nicht beendet, das Kind kommt in dieselbe Ansicht zurück.',
        );
        expect(
          modusAufrufe(),
          hasLength(1),
          reason: 'Beim Weggehen (inactive, hidden, paused) bleibt es beim '
              'einen Aufruf vom Start – erst resumed setzt den Modus erneut '
              '(AK5). Protokoll: ${protokoll()}',
        );

        // 4. Zurück (inactive → resumed): Der Modus geht unmittelbar mit
        //    resumed erneut an das Gerät – vor jedem Frame, das Kind sieht
        //    keinen Frame mit Leisten.
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        expect(
          modusAufrufe(),
          hasLength(2),
          reason: 'Unmittelbar nach resumed – ohne einen Frame abzuwarten – '
              'ist der zweite Aufruf beim Gerät eingegangen (AK5). Protokoll: '
              '${protokoll()}',
        );
        expect(
          modusAufrufe().last.arguments,
          immersiveSticky,
          reason: 'Erneut gesendet wird genau SystemUiMode.immersiveSticky '
              '(AK5): Leisten bleiben weg (Argumente: '
              '${modusAufrufe().last.arguments}).',
        );
        await tester.pump();
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Nach der Rückkehr steht das Kind wieder in der Spielwelt.',
        );
        expect(
          find.byType(SafeArea),
          findsWidgets,
          reason: 'Das Layout ist nach der Rückkehr unverändert: Die Spielwelt '
              'liegt weiter in einer SafeArea (AK7) – nichts rutscht unter '
              'Kamera-Ausschnitt oder Gestenleiste.',
        );
        if (mitFotos) await foto(tester, 'ap2-vollbild-spielwelt-nach-rueckkehr');

        // 5. Erneut weg und zurück: keine einmalige Wirkung.
        await wegUndZurueck();
        expect(
          modusAufrufe(),
          hasLength(3),
          reason: 'Jede Rückkehr aus dem Hintergrund setzt den Modus erneut '
              '(AK5). Protokoll: ${protokoll()}',
        );

        // 6. Aus einem anderen Screen: Die Garderobe ist offen, das Kind
        //    wechselt weg und kommt zurück – der Screen steht unverändert.
        await tester.tap(find.byKey(const Key('charakter_ankleiden_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ankleide_screen')),
          findsOneWidget,
          reason: 'Die Garderobe ist offen, bevor das Kind die App verlässt.',
        );
        await wegUndZurueck();
        expect(
          modusAufrufe(),
          hasLength(4),
          reason: 'Auch aus der Garderobe heraus holt resumed den Vollbild-'
              'Modus zurück (AK5). Protokoll: ${protokoll()}',
        );
        expect(
          modusAufrufe().last.arguments,
          immersiveSticky,
          reason: 'Erneut gesendet wird genau SystemUiMode.immersiveSticky '
              '(AK5): ${modusAufrufe().last.arguments}.',
        );
        expect(
          find.byKey(const Key('ankleide_screen')),
          findsOneWidget,
          reason: 'Das Kind steht wieder vor der Garderobe – dem Screen, den '
              'es verlassen hat.',
        );
        expect(
          find.byType(SafeArea),
          findsWidgets,
          reason: 'Das Layout der Garderobe ist nach der Rückkehr unverändert '
              '(SafeArea vorhanden, AK7).',
        );
        await tester.tap(find.byKey(const Key('ankleide_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Der Zurück-Knopf der Garderobe führt wieder in die '
              'Spielwelt.',
        );

        expect(
          modusAufrufe().map((a) => '${a.method} ${a.arguments}').toSet(),
          {'SystemChrome.setEnabledSystemUIMode $immersiveSticky'},
          reason: 'Nie wurde ein anderer Modus gesendet oder die Leisten '
              'zurückgeholt (AK5): Die App bleibt im Vollbild. Protokoll: '
              '${protokoll()}',
        );
        expect(
          tester.takeException(),
          isNull,
          reason: 'Weder der Hintergrundwechsel noch das Spielen wirft einen '
              'Fehler.',
        );

        // Die Sound-Player des produktiven Starts warten auf ein „prepared“ des
        // (nachgebildeten) Geräts, das nie kommt – ihre Vorbereitungs-Frist
        // (30 s) läuft ab, bevor der Test endet.
        await tester.pump(const Duration(seconds: 31));
      },
    );
  }

  // ---- AK7: SafeArea in allen Screens --------------------------------------

  for (final profil in [
    (
      name: querKlein.name,
      groesse: querKlein.groesse,
      insets: tabletSystemleistenInsets,
      geraet: 'Fire HD 10 mit Status- und Navigationsleiste',
    ),
    (
      name: phoneQuer844.name,
      groesse: phoneQuer844.groesse,
      insets: phoneQuerSafeAreaInsets,
      geraet: 'Telefon im Querformat mit Kamera-Ausschnitt, Statusleiste und '
          'Gestenleiste',
    ),
  ]) {
    testWidgets(
      'AK7: Kind öffnet die App auf ${profil.name} (${profil.geraet}) und geht '
      'durch jeden Screen – überall bleibt die SafeArea erhalten, wendet die '
      'Insets an und lässt nichts Bedienbares in den Leisten liegen',
      (tester) async {
        alsAufloesung(tester, profil.groesse);
        final insets = profil.insets;
        tester.view.padding = FakeViewPadding(
          left: insets.left,
          top: insets.top,
          right: insets.right,
          bottom: insets.bottom,
        );
        tester.view.viewPadding = FakeViewPadding(
          left: insets.left,
          top: insets.top,
          right: insets.right,
          bottom: insets.bottom,
        );
        addTearDown(tester.view.resetPadding);
        addTearDown(tester.view.resetViewPadding);

        final sound = FakeSoundService();
        final sprache = FakeSpeechService();

        /// Startet die App mit [speicher] – frische Wurzel wie nach einem
        /// App-Neustart – und wartet, bis der Spielstand steht.
        Future<void> appStarten(PersistenceService speicher) async {
          await tester.pumpWidget(
            MuenzRaketeApp(
              key: UniqueKey(),
              sound: sound,
              sprache: sprache,
              persistenz: speicher,
            ),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
        }

        /// Tippt das Element mit Key [schluessel] wie ein Kind.
        Future<void> tippen(String schluessel) async {
          await tester.tap(find.byKey(Key(schluessel)));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
        }

        /// Die Streifen, die das Gerät belegt: Statusleiste oben, Gesten- bzw.
        /// Navigationsleiste unten, Kamera-Ausschnitt links (und der rechte
        /// Rand beim Telefon).
        final logisch = profil.groesse;
        final leisten = <String, Rect>{
          if (insets.top > 0)
            'Statusleiste (oben)': Rect.fromLTWH(0, 0, logisch.width, insets.top),
          if (insets.bottom > 0)
            'Gesten-/Navigationsleiste (unten)': Rect.fromLTWH(
              0,
              logisch.height - insets.bottom,
              logisch.width,
              insets.bottom,
            ),
          if (insets.left > 0)
            'Kamera-Ausschnitt (links)': Rect.fromLTWH(
              0,
              0,
              insets.left,
              logisch.height,
            ),
          if (insets.right > 0)
            'rechten Rand (Kamera-Ausschnitt)': Rect.fromLTWH(
              logisch.width - insets.right,
              0,
              insets.right,
              logisch.height,
            ),
        };

        /// Prüft den Screen [screen] (sein Element mit Key [schluessel] steht
        /// oben auf dem Bildschirm):
        ///
        /// 1. eine SafeArea ist vorhanden,
        /// 2. mindestens eine SafeArea wendet die Insets des Geräts an – sie
        ///    hält alle vier Seiten frei –, und
        /// 3. kein bedienbares Element ist in einer Leiste oder unter dem
        ///    Ausschnitt antreffbar (Treffer-Test an der Stelle, damit
        ///    abgeschnittene, hinausgescrollte Elemente nicht zählen).
        void pruefeScreen(String screen, Key schluessel) {
          expect(
            find.byKey(schluessel),
            findsOneWidget,
            reason: '„$screen“ steht auf dem Bildschirm (${profil.name}).',
          );

          // 1. SafeArea vorhanden.
          final safeAreas = find.byType(SafeArea);
          expect(
            safeAreas,
            findsWidgets,
            reason: '„$screen“ liegt in einer SafeArea – nichts rutscht unter '
                'Kamera-Ausschnitt oder Gestenleiste (AK7, ${profil.name}).',
          );

          // 2. Mindestens eine davon wendet alle Insets des Geräts an.
          final wirksame = [
            for (final element in safeAreas.evaluate())
              if (element.renderObject case final RenderPadding polster)
                polster.padding.resolve(TextDirection.ltr),
          ].where(
            (p) =>
                p.top >= insets.top &&
                p.bottom >= insets.bottom &&
                p.left >= insets.left &&
                p.right >= insets.right,
          );
          expect(
            wirksame,
            isNotEmpty,
            reason: '„$screen“: Die SafeArea wendet die Insets des Geräts an '
                '(oben ${insets.top}, unten ${insets.bottom}, links '
                '${insets.left}, rechts ${insets.right} dp) – gefunden: '
                '${[
                  for (final element in safeAreas.evaluate())
                    if (element.renderObject case final RenderPadding polster)
                      polster.padding.toString(),
                ].join(', ')} (AK7, ${profil.name}).',
          );

          // 3. Nichts Bedienbares in den Leisten.
          var geprueft = 0;
          for (final element in sammleInteraktive(tester)) {
            geprueft++;
            for (final leiste in leisten.entries) {
              final schnitt = element.rect.intersect(leiste.value);
              if (schnitt.isEmpty ||
                  schnitt.width < 1 ||
                  schnitt.height < 1) {
                continue;
              }
              // Zählt nur, was dort auch wirklich trifft: Ein Element, das
              // eine Scroll-Fläche an der SafeArea-Kante abschneidet, ragt
              // mit seinem Rechteck in die Leiste, ist dort aber nicht zu
              // sehen und nicht antippbar.
              final treffer = tester.hitTestOnBinding(schnitt.center);
              final antreffbar = treffer.path.any(
                (e) => identical(e.target, element.element.renderObject),
              );
              expect(
                antreffbar,
                isFalse,
                reason: '„$screen“: ${element.name} liegt in der '
                    '${leiste.key} und ist dort antreffbar '
                    '(${element.rect} ∩ ${leiste.value} = $schnitt) – '
                    'SafeArea wird nicht beachtet (AK7, ${profil.name}).',
              );
            }
          }
          expect(
            geprueft,
            greaterThan(0),
            reason: '„$screen“: Es gibt bedienbare Elemente, deren Lage '
                'geprüft wird (AK7, ${profil.name}).',
          );
        }

        // Nur das Tablet macht die Fotos (höchstens 8 je Paket).
        final mitFotos = profil.name == querKlein.name;

        // 1. Erster Start ohne Spielstand: die Charakter-Erstellung.
        await appStarten(InMemoryPersistence());
        expect(
          find.text("Fertig – los geht's!"),
          findsOneWidget,
          reason: 'Ohne Spielstand startet die App in der Charakter-'
              'Erstellung.',
        );
        pruefeScreen('Start-Screen (Charakter-Erstellung)', Key('start_button'));
        if (mitFotos) await foto(tester, 'ap2-safearea-start');

        // 2. „Fertig – los geht's!“ → Alters-Dialog (Alter 7).
        await tippen('start_button');
        expect(
          find.byKey(const Key('alter_karte')),
          findsOneWidget,
          reason: 'Nach „Fertig – los geht\'s!“ fragt Kosmo das Alter.',
        );
        pruefeScreen('Alters-Dialog', Key('alter_karte'));
        if (mitFotos) await foto(tester, 'ap2-safearea-altersdialog');
        await tester.tap(find.byKey(AltersPicker.schluessel(7)));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(AltersDialog.weiterKnopf));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // 3. Spielwelt.
        pruefeScreen('Spielwelt', Key('welt_zurueck_button'));

        // 4. Garderobe über den Garderoben-Knopf, zurück in die Spielwelt.
        await tippen('charakter_ankleiden_button');
        pruefeScreen('Garderobe', Key('ankleide_screen'));
        if (mitFotos) await foto(tester, 'ap2-safearea-garderobe');
        await tippen('ankleide_zurueck_button');
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Der Zurück-Knopf der Garderobe führt in die Spielwelt.',
        );

        // 5. Eltern: Knopf „Für Eltern“ → Sperre → Eltern-Bereich → Zurück.
        await tippen('eltern_knopf');
        pruefeScreen('Eltern-Sperre', Key('sperre_screen'));
        await sperreLoesen(tester);
        pruefeScreen('Eltern-Bereich', Key('eltern_screen'));
        if (mitFotos) await foto(tester, 'ap2-safearea-eltern');
        await tippen('eltern_zurueck');
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: '„Zurück“ in der Eltern-Seite führt in die Spielwelt.',
        );

        // 6. Jeder Ort der Registry mit seinem Minispiel: Kachel → Ort →
        //    Startkarte → Minispiel → Zurück → Ort → Haus-Knopf → Spielwelt.
        expect(
          placeRegistry.places,
          isNotEmpty,
          reason: 'Die Registry kennt Orte, sonst prüft die Schleife nichts.',
        );
        for (final ort in placeRegistry.places) {
          await tippen('ort_karte_${ort.id}');
          pruefeScreen('Ort „${ort.name}“', Key('ort_screen_${ort.id}'));
          if (mitFotos && ort.id == 'bank') {
            await foto(tester, 'ap2-safearea-bank');
          }

          final karte = find.byWidgetPredicate(istSpielKarte);
          expect(
            karte,
            findsOneWidget,
            reason: '„${ort.name}“ zeigt die Startkarte seines Minispiels.',
          );
          final spielId =
              (karte.evaluate().single.widget.key as ValueKey<String>).value
                  .substring('spiel_karte_'.length);
          await tester.tap(karte);
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          pruefeScreen('Minispiel „$spielId“', Key('spiel_screen_$spielId'));
          if (mitFotos && ort.id == 'geldstadt') {
            await foto(tester, 'ap2-safearea-minispiel');
          }
          await tippen('spiel_zurueck_button');
          expect(
            find.byKey(Key('ort_screen_${ort.id}')),
            findsOneWidget,
            reason: 'Der Zurück-Kreis im Minispiel führt in den Ort zurück.',
          );
          await tippen('ort_zurueck_button');
          expect(
            find.byKey(const Key('welt_zurueck_button')),
            findsOneWidget,
            reason: 'Der Haus-Knopf von „${ort.name}“ führt in die Spielwelt.',
          );
        }

        // 7. Haus-Button → Start-Begrüßung → Rakete → Spielwelt.
        await tippen('welt_zurueck_button');
        expect(
          find.text('Schön, dass du wieder da bist!'),
          findsOneWidget,
          reason: 'Der Haus-Button führt zur Start-Begrüßung.',
        );
        pruefeScreen('Start-Screen (Begrüßung)', Key('start_button'));
        await tippen('start_button');
        pruefeScreen('Spielwelt (über die Rakete)', Key('welt_zurueck_button'));

        // 8. App-Neustart mit Altstand (Spielstand ohne Alter): die
        //    einmalige Altersabfrage → Spielwelt.
        final altstand = InMemoryPersistence();
        final vorlage = GameState(
          persistenz: altstand,
          character: const Character(),
        );
        await altstand.speichern(() => {...vorlage.toJson(), 'alter': null});
        await appStarten(altstand);
        pruefeScreen('Altersabfrage', Key('alters_abfrage_screen'));
        await alterBeantworten(tester, 7);
        pruefeScreen('Spielwelt (nach der Altersabfrage)', Key('welt_zurueck_button'));

        expect(
          tester.takeException(),
          isNull,
          reason: 'Auf dem Weg durch die Screens fliegt kein Layout-Fehler '
              '(${profil.name}).',
        );
      },
    );
  }
}
