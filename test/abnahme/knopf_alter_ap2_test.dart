import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/dateisystem.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/alters_dialog.dart';
import 'package:muenzrakete/ui/widgets/alters_picker.dart';
import 'package:muenzrakete/ui/widgets/charakterbogen.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import 'ui_kit.dart' show LayoutWaechter, mitSystemleisten, pumpeFuerGolden;
import 'welten_kit.dart';

/// Abnahme AP2 (Issue „Alters-Dialog: ohne Auswahl nicht schließbar, Rakete
/// als Knopf erklärt nichts“) – Knopf oben rechts zeigt das Alter als Zahl
/// statt Rakete.
///
/// - AK5: „Der Knopf oben rechts ist rund, behält den Key kosmo_knopf und
///   zeigt das gespeicherte Alter als Zahl (auch zweistellig, z. B. „10“) in
///   AppText.karte statt der Rakete; seine Größe ist mindestens AppTouch.min.“
/// - AK6: „Ein Tipp auf den Knopf oben rechts öffnet weiterhin den
///   Charakterbogen.“
///
/// Gespielt wie ein Kind auf dem Tablet (Fire HD 10 quer und hochkant) und
/// auf dem Phone aus der Beobachtung des Issues (Pixel 7 Pro quer) – mit der
/// echten App und der echten Datei-Persistenz (`DateiPersistenz` auf
/// `IoDateisystem`) in einem echten Temporärverzeichnis als „Gerätespeicher“
/// (Muster aus `alters_dialog_schliessbar_ap1_test.dart`). Das Kind legt einen
/// Charakter an, startet die App neu, liest die Zahl oben rechts, tippt den
/// Knopf an, ändert das Alter im Bogen und liest erneut. Geprüft wird das
/// Sichtbare (Zahl im runden Knopf, Bogen offen und zu) und die Datei auf dem
/// „Gerät“ – nicht interne Zwischenwerte.
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium.
void main() {
  autoUpdateGoldenFiles = true;
  TestWidgetsFlutterBinding.ensureInitialized();

  /// „Gerätespeicher“: echtes Temporärverzeichnis mit der Spielstanddatei.
  late Directory geraeteSpeicher;
  late File hauptDatei;

  /// Netzwerk-Fänger und Sprachausgabe des laufenden Tests.
  late NetzFaenger netz;
  late FakeSpeechService sprache;

  setUp(() {
    geraeteSpeicher = Directory.systemTemp.createTempSync(
      'muenzrakete_knopf_alter_',
    );
    hauptDatei = File(
      '${geraeteSpeicher.path}${Platform.pathSeparator}'
      '${DateiPersistenz.dateiName}',
    );
    netz = NetzFaenger();
    final vorher = HttpOverrides.current;
    HttpOverrides.global = netz;
    addTearDown(() => HttpOverrides.global = vorher);
    sprache = FakeSpeechService();
  });

  tearDown(() async {
    try {
      await geraeteSpeicher.delete(recursive: true);
    } on FileSystemException {
      // Reste im Temporärverzeichnis sind für die Prüfung ohne Belang.
    }
  });

  /// Fire HD 10 (quer: 1920×1200 px, hochkant: 1200×1920 px; DPR 1,5).
  void alsFireHd10(WidgetTester tester, {bool hochkant = false}) {
    tester.view.physicalSize =
        hochkant ? const Size(1200, 1920) : const Size(1920, 1200);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// Phone im Querformat (844×390 dp) mit Status- und Navigationsleiste – das
  /// Gerät aus der Beobachtung des Issues (Pixel 7 Pro quer).
  void alsPhoneQuer(WidgetTester tester) {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    mitSystemleisten(tester);
  }

  bool sichtbar(String schluessel) =>
      find.byKey(Key(schluessel)).evaluate().isNotEmpty;

  /// Wartet, bis [bereit] zutrifft: Pumpt Frames und lässt den echten
  /// Event-Loop für Datei-Ein-/Ausgabe laufen.
  Future<void> warteBis(
    WidgetTester tester,
    bool Function() bereit,
    String grund,
  ) async {
    for (var versuch = 0; versuch < 2000; versuch++) {
      await tester.pump();
      if (bereit()) return;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    fail(grund);
  }

  /// Öffnet die App komplett neu (frische App-Instanz, lädt aus der Datei im
  /// „Gerätespeicher“) und liefert das Speicher-Protokoll – so merkt der
  /// Test, wenn die App nach dem Öffnen noch etwas speichert.
  Future<SpeicherProtokoll> appOeffnen(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    final protokoll = SpeicherProtokoll(const IoDateisystem(), geraeteSpeicher);
    final persistenz = DateiPersistenz(
      verzeichnis: () async => geraeteSpeicher,
      dateisystem: protokoll,
    );
    await tester.pumpWidget(
      MuenzRaketeApp(
        persistenz: persistenz,
        sound: FakeSoundService(),
        sprache: sprache,
      ),
    );
    await warteBis(
      tester,
      () =>
          sichtbar('welt_zurueck_button') ||
          sichtbar('alters_abfrage_screen') ||
          sichtbar('charakter_vorschau') ||
          sichtbar('start_button'),
      'Die App hat den Startbildschirm nach 40 s nicht erreicht.',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    return protokoll;
  }

  Map<String, Object?>? hauptdateiLesen() => hauptDatei.existsSync()
      ? jsonDecode(hauptDatei.readAsStringSync()) as Map<String, Object?>
      : null;

  Future<void> warteAufDatei(
    WidgetTester tester,
    bool Function(Map<String, Object?> datei) erwartet,
    String was,
  ) =>
      warteBis(
        tester,
        () {
          final datei = hauptdateiLesen();
          return datei != null && erwartet(datei);
        },
        '$was steht nicht in der Spielstanddatei auf dem Gerät.',
      );

  /// Bildschirmfoto nach `build/abnahme-bilder/` – kein Prüfkriterium.
  Future<void> fotografieren(WidgetTester tester, String name) async {
    try {
      await pumpeFuerGolden(tester);
      await expectLater(
        find.byType(MuenzRaketeApp),
        matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
      );
    } catch (e) {
      debugPrint('Bildschirmfoto $name konnte nicht erstellt werden: $e');
    }
  }

  /// Legt beim ersten Start ohne Spielstand einen Charakter (Locken) mit
  /// [alter] an und wartet, bis die Spielwelt und die Datei stehen.
  Future<void> kindAnlegen(WidgetTester tester, int alter) async {
    await appOeffnen(tester);
    expect(
      find.byKey(const Key('charakter_vorschau')),
      findsOneWidget,
      reason: 'Ohne Spielstand beginnt die App in der Charaktererstellung.',
    );
    await tester.tap(find.byKey(const Key('frisur_chip_locken')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('start_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(AltersPicker.schluessel(alter)));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(AltersDialog.weiterKnopf));
    await warteBis(
      tester,
      () => sichtbar('welt_zurueck_button'),
      '„Los geht\'s!“ hat nicht in die Spielwelt geführt.',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await warteAufDatei(
      tester,
      (d) => d['alter'] == alter && d['character'] != null,
      'Der neue Spielstand mit Alter $alter',
    );
  }

  /// Der Knopf oben rechts in der Spielwelt.
  final knopf = find.byKey(const Key('kosmo_knopf'));

  /// Kreisflächen im Knopf: bemalte Flächen mit Kreisform – so zeichnen die
  /// runden Knöpfe der Welt ihre Fläche (wie der Haus-Knopf daneben).
  Finder kreisflaechen() => find.descendant(
    of: knopf,
    matching: find.byWidgetPredicate(
      (w) =>
          (w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).shape == BoxShape.circle) ||
          (w is Material && w.shape is CircleBorder),
    ),
  );

  /// Prüft den Knopf oben rechts mit dem Alter [alter] (AK5): Key kosmo_knopf,
  /// oben rechts, antippbar, mindestens AppTouch.min, rund (quadratisch mit
  /// Kreisfläche), das Alter als Zahl in AppText.karte vollständig im Kreis,
  /// kein Bild und kein Symbol (Rakete) im Knopf.
  void pruefeAlterKnopf(
    WidgetTester tester, {
    required int alter,
    required String wo,
  }) {
    expect(
      knopf,
      findsOneWidget,
      reason: '$wo: Der Knopf oben rechts behält den Key kosmo_knopf (AK5).',
    );
    expect(
      knopf.hitTestable(),
      findsOneWidget,
      reason: '$wo: Der Knopf oben rechts ist in der Spielwelt antippbar.',
    );
    final rect = tester.getRect(knopf);
    final screen =
        tester.view.physicalSize / tester.view.devicePixelRatio;
    expect(
      rect.center.dx,
      greaterThan(screen.width / 2),
      reason: '$wo: Der Knopf steht rechts ($rect bei $screen).',
    );
    expect(
      rect.center.dy,
      lessThan(screen.height / 2),
      reason: '$wo: Der Knopf steht oben ($rect bei $screen).',
    );

    final groesse = tester.getSize(knopf);
    expect(
      groesse.width,
      greaterThanOrEqualTo(AppTouch.min),
      reason: '$wo: Der Knopf ist mindestens ${AppTouch.min} dp breit (AK5).',
    );
    expect(
      groesse.height,
      greaterThanOrEqualTo(AppTouch.min),
      reason: '$wo: Der Knopf ist mindestens ${AppTouch.min} dp hoch (AK5).',
    );

    // Rund: quadratisches Maß und eine Kreisfläche in der Größe des Knopfs.
    expect(
      groesse.width,
      closeTo(groesse.height, 0.5),
      reason: '$wo: Der Knopf ist rund – Breite und Höhe sind gleich (AK5).',
    );
    final flaechen = kreisflaechen().evaluate().toList();
    expect(
      flaechen,
      isNotEmpty,
      reason: '$wo: Der Knopf hat eine Kreisfläche (AK5).',
    );
    final kreisDecktKnopf = flaechen.any((element) {
      final flaeche = tester.getRect(
        find.byElementPredicate((e) => identical(e, element)),
      );
      return (flaeche.width - rect.width).abs() < 1 &&
          (flaeche.height - rect.height).abs() < 1;
    });
    expect(
      kreisDecktKnopf,
      isTrue,
      reason: '$wo: Die Kreisfläche ist der ganze Knopf – nicht etwa nur '
          'eine kleine Fläche darin ($rect).',
    );

    // Statt der Rakete: das Alter als Zahl in AppText.karte.
    final zahl = find.descendant(of: knopf, matching: find.text('$alter'));
    expect(
      zahl,
      findsOneWidget,
      reason: '$wo: Der Knopf zeigt das gespeicherte Alter $alter als Zahl '
          '(AK5).',
    );
    final text = tester.widget<Text>(zahl);
    final stil =
        text.style ?? DefaultTextStyle.of(tester.element(zahl)).style;
    expect(
      stil.fontFamily,
      AppText.karte.fontFamily,
      reason: '$wo: Die Zahl steht in der Schrift von AppText.karte (AK5).',
    );
    expect(
      stil.fontSize,
      AppText.karte.fontSize,
      reason: '$wo: Die Zahl steht in der Größe von AppText.karte (AK5).',
    );
    expect(
      stil.fontWeight,
      AppText.karte.fontWeight,
      reason: '$wo: Die Zahl steht in der Strichstärke von AppText.karte '
          '(AK5).',
    );
    expect(
      stil.height,
      AppText.karte.height,
      reason: '$wo: Die Zahl hat den Zeilenabstand von AppText.karte (AK5).',
    );
    final textRect = tester.getRect(zahl);
    expect(
      rect.contains(textRect.topLeft) && rect.contains(textRect.bottomRight),
      isTrue,
      reason: '$wo: Die Zahl „$alter“ steht vollständig im Kreis, nichts '
          'beschnitten: $textRect in $rect (AK5).',
    );
    expect(
      find.descendant(of: knopf, matching: find.byType(Image)),
      findsNothing,
      reason: '$wo: Kein Bild (die frühere Rakete) im Knopf (AK5).',
    );
    expect(
      find.descendant(of: knopf, matching: find.byType(SymbolBild)),
      findsNothing,
      reason: '$wo: Kein Symbol (die frühere Rakete) im Knopf – die Zahl ist '
          'der Inhalt (AK5).',
    );
  }

  /// Prüft den geöffneten Charakterbogen (AK6): Karte und Kopf stehen da, der
  /// Kopf zeigt dasselbe Alter [alter] wie der Knopf, Kosmo ruft zum Ändern
  /// auf, der Schließen-Knopf aus AP1 ist da.
  void pruefeBogenOffen(WidgetTester tester, int alter, String wo) {
    expect(
      find.byKey(const Key('alter_karte')),
      findsOneWidget,
      reason: '$wo: Ein Tipp auf den Knopf oben rechts öffnet den '
          'Charakterbogen (AK6).',
    );
    expect(
      find.byKey(const Key('charakterbogen_kopf')),
      findsOneWidget,
      reason: '$wo: Der Bogen zeigt den Kopf aus Figur und Alter (AK6).',
    );
    expect(
      tester.widget<Text>(find.byKey(CharakterKopf.alterZahl)).data,
      '$alter',
      reason: '$wo: Der Bogen zeigt das Alter $alter – dieselbe Zahl wie der '
          'Knopf oben rechts (AK6).',
    );
    expect(
      find.text(KosmoTexte.alterAendern),
      findsOneWidget,
      reason: '$wo: Kosmo sagt „Tippe dein neues Alter an.“ (AK6).',
    );
    expect(
      find.byKey(AltersDialog.schliessKnopf),
      findsOneWidget,
      reason: '$wo: Es ist der abbrechbare Bogen (AP1) – nicht die '
          'Pflichtabfrage.',
    );
  }

  /// Das Kind ändert das Alter im geöffneten Bogen auf [neu]: Zahl tippen,
  /// „Los geht's!“ – der Bogen schließt, die Datei auf dem Gerät hat [neu].
  Future<void> alterImBogenAendern(WidgetTester tester, int neu) async {
    await tester.tap(find.byKey(AltersPicker.schluessel(neu)));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(AltersDialog.weiterKnopf));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('alter_karte')),
      findsNothing,
      reason: '„Los geht\'s!“ schließt den Charakterbogen.',
    );
    await warteAufDatei(tester, (d) => d['alter'] == neu, 'Das Alter $neu');
  }

  group('AP2 – Knopf oben rechts zeigt das Alter als Zahl (AK5)', () {
    testWidgets(
      'Erster Start auf dem Fire HD 10 (quer): Charakter anlegen und Alter 10 wählen → Spielwelt → oben rechts steht ein runder Knopf (kosmo_knopf, ≥ 48 dp) mit der Zahl „10“ in AppText.karte, vollständig im Kreis, ohne Rakete → Neustart → wieder „10“ → hochkant ebenso',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsFireHd10(tester);
        await kindAnlegen(tester, 10);

        // Nach der Anmeldung: Das gespeicherte Alter 10 steht oben rechts.
        expect(hauptdateiLesen()!['alter'], 10);
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Das Kind steht in der Spielwelt.',
        );
        pruefeAlterKnopf(tester, alter: 10, wo: 'Alter 10 nach der Anmeldung');
        await fotografieren(tester, 'ap2-knopf-alter-10-quer');

        // Kompletter Neustart: Die Zahl kommt aus der Datei auf dem Gerät,
        // ohne Abfrage, ohne neuen Speichervorgang.
        final protokoll = await appOeffnen(tester);
        expect(
          find.byKey(const Key('alters_abfrage_screen')),
          findsNothing,
          reason: 'Mit gespeichertem Alter kommt keine Abfrage.',
        );
        expect(protokoll.speicherungen, isEmpty);
        pruefeAlterKnopf(tester, alter: 10, wo: 'Alter 10 nach Neustart');

        // Das Kind dreht das Tablet hochkant: derselbe Knopf, dieselbe Zahl.
        alsFireHd10(tester, hochkant: true);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        pruefeAlterKnopf(tester, alter: 10, wo: 'Alter 10 hochkant');
        await fotografieren(tester, 'ap2-knopf-alter-10-hochkant');

        expect(netz.versuche, 0, reason: 'Alles läuft komplett offline.');
        waechter.pruefen();
      },
    );

    testWidgets(
      'Kind mit Alter 6: Der Knopf oben rechts zeigt „6“ → im Charakterbogen die Zahl 10 tippen und „Los geht\'s!“ → der Knopf zeigt sofort „10“ (zweistellig, vollständig im Kreis), die Datei auf dem Gerät enthält 10 → Neustart → „10“',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsFireHd10(tester);
        await kindAnlegen(tester, 6);
        final protokoll = await appOeffnen(tester);
        expect(protokoll.speicherungen, isEmpty);

        pruefeAlterKnopf(tester, alter: 6, wo: 'Alter 6 vor der Änderung');
        await fotografieren(tester, 'ap2-knopf-alter-6-quer');

        // Das Kind ändert sein Alter wie bisher: Knopf, Zahl, „Los geht's!“.
        await tester.tap(knopf);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        pruefeBogenOffen(tester, 6, 'Alter 6 im Bogen');
        await alterImBogenAendern(tester, 10);

        // Ohne Neustart zeigt der Knopf das neue, gespeicherte Alter –
        // zweistellig und vollständig.
        pruefeAlterKnopf(tester, alter: 10, wo: 'Alter 10 nach der Änderung');
        await fotografieren(tester, 'ap2-knopf-alter-10-nach-aenderung');

        // Neustart: 10 kommt aus der Datei zurück.
        final protokollNeu = await appOeffnen(tester);
        expect(protokollNeu.speicherungen, isEmpty);
        pruefeAlterKnopf(tester, alter: 10, wo: 'Alter 10 nach Neustart');
        expect(hauptdateiLesen()!['alter'], 10);

        expect(netz.versuche, 0, reason: 'Alles läuft komplett offline.');
        waechter.pruefen();
      },
    );

    testWidgets(
      'Auf dem Phone im Querformat (844×390 dp mit Systemleisten, Gerät aus der Beobachtung) zeigt der runde Knopf oben rechts das Alter als Zahl, vollständig im Kreis und antippbar – auch mit „10“',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsFireHd10(tester);
        await kindAnlegen(tester, 10);

        // Das Kind dreht das Phone quer und öffnet die App neu.
        alsPhoneQuer(tester);
        final protokoll = await appOeffnen(tester);
        expect(protokoll.speicherungen, isEmpty);
        pruefeAlterKnopf(tester, alter: 10, wo: 'Phone quer: Alter 10');
        await fotografieren(tester, 'ap2-knopf-alter-phone-quer');

        expect(netz.versuche, 0, reason: 'Alles läuft komplett offline.');
        waechter.pruefen();
      },
    );
  });

  group('AP2 – Ein Tipp auf den Knopf öffnet den Charakterbogen (AK6)', () {
    testWidgets(
      'Kind mit Alter 7 auf dem Fire HD 10 (quer): Knopf oben rechts antippen → der Charakterbogen öffnet sich mit Alter 7, Kosmo ruft zum Ändern auf → per Schließen-Knopf schließen → Knopf zeigt weiter „7“, das Alter in der Datei bleibt 7',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsFireHd10(tester);
        await kindAnlegen(tester, 7);

        final protokoll = await appOeffnen(tester);
        expect(protokoll.speicherungen, isEmpty);
        expect(
          find.byKey(const Key('alter_karte')),
          findsNothing,
          reason: 'Vorab: Kein Bogen offen.',
        );
        pruefeAlterKnopf(tester, alter: 7, wo: 'Alter 7 vor dem Tipp');

        // Der Tipp auf den Knopf: Der Charakterbogen öffnet sich.
        await tester.tap(knopf);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        pruefeBogenOffen(tester, 7, 'Alter 7 im Bogen');
        await fotografieren(tester, 'ap2-knopf-oeffnet-charakterbogen');

        // Ohne Wahl schließen: Der Knopf steht unverändert da.
        await tester.tap(find.byKey(AltersDialog.schliessKnopf));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('alter_karte')),
          findsNothing,
          reason: 'Der Schließen-Knopf beendet den Bogen.',
        );
        pruefeAlterKnopf(tester, alter: 7, wo: 'Alter 7 nach dem Schließen');
        expect(
          hauptdateiLesen()!['alter'],
          7,
          reason: 'Das Alter 7 steht unverändert in der Datei auf dem Gerät.',
        );
        expect(
          protokoll.speicherungen,
          isEmpty,
          reason: 'Öffnen und Schließen haben nichts gespeichert.',
        );

        // Erneut öffnen – der Weg ist wiederholbar (AK6).
        await tester.tap(knopf);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        pruefeBogenOffen(tester, 7, 'Alter 7 beim zweiten Öffnen');

        expect(netz.versuche, 0, reason: 'Alles läuft komplett offline.');
        waechter.pruefen();
      },
    );

    testWidgets(
      'Auf dem Phone im Querformat (844×390 dp mit Systemleisten): Ein Tipp auf den Knopf oben rechts öffnet den Charakterbogen mit demselben Alter wie der Knopf, die Zurück-Geste schließt ihn, der Knopf steht unverändert da',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsFireHd10(tester);
        await kindAnlegen(tester, 8);

        alsPhoneQuer(tester);
        final protokoll = await appOeffnen(tester);
        expect(protokoll.speicherungen, isEmpty);
        pruefeAlterKnopf(tester, alter: 8, wo: 'Phone quer: Alter 8 vor dem Tipp');

        await tester.tap(knopf);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        pruefeBogenOffen(tester, 8, 'Phone quer: Alter 8 im Bogen');
        await fotografieren(tester, 'ap2-knopf-phone-quer-charakterbogen');

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('alter_karte')),
          findsNothing,
          reason: 'Phone quer: Die Zurück-Geste schließt den Bogen (AP1).',
        );
        pruefeAlterKnopf(tester, alter: 8, wo: 'Phone quer: Alter 8 nach dem Schließen');
        expect(hauptdateiLesen()!['alter'], 8);
        expect(protokoll.speicherungen, isEmpty);

        expect(netz.versuche, 0, reason: 'Alles läuft komplett offline.');
        waechter.pruefen();
      },
    );
  });
}
