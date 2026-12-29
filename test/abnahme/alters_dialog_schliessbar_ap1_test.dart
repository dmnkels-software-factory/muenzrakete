import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/dateisystem.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/alters_dialog.dart';
import 'package:muenzrakete/ui/widgets/alters_picker.dart';
import 'package:muenzrakete/ui/widgets/back_circle_button.dart';
import 'package:muenzrakete/ui/widgets/charakterbogen.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/alters_abfrage.dart' show charakterbogenZeigen;
import 'ui_kit.dart' show LayoutWaechter, mitSystemleisten, pumpeFuerGolden;
import 'welten_kit.dart';

/// Abnahme AP1 (Issue „Alters-Dialog: ohne Auswahl nicht schließbar, Rakete
/// als Knopf erklärt nichts“) – Charakterbogen-Dialog schließbar machen,
/// Pflichtabfrage bleibt.
///
/// - AK1: „Wird der Dialog über den Knopf oben rechts geöffnet, lässt er sich
///   per Schließen-Knopf (Key alter_schliessen, Label „Schließen“) schließen;
///   das Alter bleibt unverändert.“
/// - AK2: „Wird der Dialog über den Knopf oben rechts geöffnet, lässt er sich
///   per Zurück-Geste (handlePopRoute) schließen; das Alter bleibt
///   unverändert.“
/// - AK3: „Wird der Dialog über den Knopf oben rechts geöffnet, lässt er sich
///   per Tipp neben den Dialog schließen; das Alter bleibt unverändert.“
/// - AK4: „Die einmalige Abfrage ohne gespeichertes Alter bleibt Pflicht: Sie
///   zeigt keinen Schließen-Knopf und lässt sich weder per Zurück-Geste noch
///   per Tipp daneben schließen.“
///
/// Anpassung an das Issue „Eltern-Bereich mit Erwachsenen-Sperre, Ton-Schalter
/// und Alter fehlt“ (AP1): Der Knopf oben rechts ist jetzt „Für Eltern“
/// (`eltern_knopf`) und öffnet die Erwachsenen-Sperre statt des
/// Charakterbogens – das Alter lässt sich nur noch im Eltern-Bereich ändern.
/// Der Charakterbogen ist aus der App nicht mehr erreichbar, der Dialog selbst
/// („über den Knopf oben rechts“ in den Kriterien) ist unverändert und hat
/// weiter Goldens in der Suite; die Tests AK1–AK3 öffnen ihn deshalb direkt
/// über der Spielwelt (Helfer `charakterbogenZeigen`) und prüfen dasselbe wie
/// bisher: schließen ohne Wahl, Alter unverändert, kein Speichervorgang.
///
/// Gespielt wie von einem Kind auf dem Tablet (Fire HD 10 quer) – mit der
/// echten App und der echten Datei-Persistenz (`DateiPersistenz` auf
/// `IoDateisystem`) in einem echten Temporärverzeichnis als „Gerätespeicher“
/// (Muster aus `welten_ap3_alter_aendern_test.dart`). Das Kind legt einen
/// Charakter an, startet die App neu, der Bogen steht über der Spielwelt –
/// und wird geschlossen, ohne ein Alter zu wählen.
/// Geprüft wird das Sichtbare (Karte weg, Spielwelt bedienbar, beim erneuten
/// Öffnen steht dasselbe Alter) und die gespeicherte Datei auf dem „Gerät“
/// (Alter unverändert, kein Speichervorgang) – nicht interne Zwischenwerte.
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
      'muenzrakete_alter_schliessbar_',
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

  String hudText(WidgetTester tester, String schluessel) =>
      tester.widget<Text>(find.byKey(Key(schluessel))).data!;

  /// Die vier HUD-Werte der Spielwelt (Sterne, Level, XP, Geld) – zum
  /// Vergleich vor und nach dem Schließen.
  Map<String, String> hud(WidgetTester tester) => {
    for (final s in [
      'hud_sterne_zahl',
      'hud_level_zahl',
      'hud_xp_text',
      'hud_geld_text',
    ])
      s: hudText(tester, s),
  };

  String bogenAlterText(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(CharakterKopf.alterZahl)).data!;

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

  /// Schreibt [json] als Hauptdatei auf das „Gerät“.
  void hauptdateiSchreiben(Map<String, Object?> json) {
    hauptDatei.writeAsStringSync(jsonEncode(json), flush: true);
  }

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

  final karte = find.byKey(const Key('alter_karte'));
  final schliessen = find.byKey(AltersDialog.schliessKnopf);

  /// Der Charakterbogen öffnet sich über der Spielwelt und zeigt das
  /// bisherige Alter [alter]. Seit dem Issue „Eltern-Bereich mit
  /// Erwachsenen-Sperre …“ führt kein Knopf der App mehr zum Bogen – er wird
  /// direkt geöffnet (Helfer `charakterbogenZeigen`).
  Future<void> bogenOeffnen(WidgetTester tester, int alter) async {
    await charakterbogenZeigen(tester);
    expect(
      karte,
      findsOneWidget,
      reason: 'Der Charakterbogen steht über der Spielwelt.',
    );
    expect(
      find.byKey(const Key('charakterbogen_kopf')),
      findsOneWidget,
      reason: 'Der Bogen zeigt den Charakter-Kopf.',
    );
    expect(
      bogenAlterText(tester),
      '$alter',
      reason: 'Der Bogen zeigt das bisherige Alter $alter.',
    );
    expect(
      find.text(KosmoTexte.alterAendern),
      findsOneWidget,
      reason: 'Kosmo sagt „Tippe dein neues Alter an.“',
    );
  }

  /// Farbe der Fläche eines Zahlenknopfs im [AltersPicker].
  Color knopfFarbe(WidgetTester tester, int alter) => tester
      .widget<Material>(
        find
            .descendant(
              of: find.byKey(AltersPicker.schluessel(alter)),
              matching: find.byType(Material),
            )
            .first,
      )
      .color!;

  /// Prüft den geöffneten Bogen auf das unveränderte Alter [alter]: Die
  /// große Zahl im Kopf, das hervorgehobene Alter und der Aufruf von Kosmo.
  void pruefeBogenZeigtAlter(WidgetTester tester, int alter, String wo) {
    expect(
      bogenAlterText(tester),
      '$alter',
      reason: '$wo: Der Kopf zeigt weiterhin das Alter $alter.',
    );
    expect(
      knopfFarbe(tester, alter),
      AppColors.aktion,
      reason: '$wo: Das Alter $alter ist weiterhin hervorgehoben.',
    );
    expect(
      find.text(KosmoTexte.alterAendern),
      findsOneWidget,
      reason: '$wo: Kosmo fragt erneut nach dem Alter – nichts wurde gewählt.',
    );
    expect(
      find.byKey(AltersDialog.weiterKnopf),
      findsNothing,
      reason: '$wo: Ohne neue Wahl gibt es kein „Los geht\'s!“.',
    );
  }

  /// Prüft nach einem der drei Schließwege: Der Bogen ist zu, die Spielwelt
  /// ist wieder bedienbar, die HUD-Werte und das Alter sind unverändert –
  /// sichtbar und in der Datei auf dem „Gerät“; Schließen hat nichts
  /// gespeichert. Danach öffnet das Kind den Bogen erneut: dasselbe Alter.
  Future<void> pruefeGeschlossen(
    WidgetTester tester, {
    required int alter,
    required Map<String, String> hudVorher,
    required SpeicherProtokoll protokoll,
    required String wo,
  }) async {
    expect(
      karte,
      findsNothing,
      reason: '$wo: Der Charakterbogen ist geschlossen.',
    );
    expect(
      schliessen,
      findsNothing,
      reason: '$wo: Der Schließen-Knopf ist mit dem Bogen weg.',
    );
    expect(
      find.byKey(const Key('eltern_knopf')).hitTestable(),
      findsOneWidget,
      reason: '$wo: Das Kind steht wieder in der bedienbaren Spielwelt '
          '(Knopf „Für Eltern“ oben rechts antippbar).',
    );
    expect(
      find.byKey(const Key('welt_zurueck_button')).hitTestable(),
      findsOneWidget,
      reason: '$wo: Der Zurück-Knopf der Spielwelt ist antippbar.',
    );
    expect(
      hud(tester),
      hudVorher,
      reason: '$wo: Sterne, Level, XP und Taschengeld sind unverändert.',
    );
    expect(
      hauptdateiLesen()!['alter'],
      alter,
      reason: '$wo: Das Alter $alter steht unverändert in der Datei auf dem '
          'Gerät.',
    );
    expect(
      protokoll.speicherungen,
      isEmpty,
      reason: '$wo: Schließen hat keinen Speichervorgang ausgelöst.',
    );

    // Erneut öffnen: dasselbe Alter, nichts wurde geändert.
    await bogenOeffnen(tester, alter);
    pruefeBogenZeigtAlter(tester, alter, wo);
    expect(
      schliessen,
      findsOneWidget,
      reason: '$wo: Der Schließen-Knopf ist beim erneuten Öffnen wieder da.',
    );
  }

  /// Der Charakter, den das Kind vor dem Update gestaltet hat (Altstand ohne
  /// Alter – Muster aus `welten_ap2_alter_test.dart`).
  const kinderCharakter = Character(
    frisur: Frisur.locken,
    gesichtsform: Gesichtsform.eckig,
    haarfarbe: Color(0xFFE7C86E),
    anzugfarbe: Color(0xFF4FC3F7),
  );

  /// Prüft die Pflichtabfrage auf dem Bildschirm ([grund]): kein
  /// Schließen-Knopf, Zurück-Geste und Tipp daneben schließen sie nicht,
  /// kein „Los geht's!“ ohne Wahl, keine Spielwelt dahinter.
  Future<void> pruefePflichtabfrage(WidgetTester tester, String grund) async {
    final semantik = tester.ensureSemantics();
    expect(karte, findsOneWidget, reason: '$grund: Kosmos Karte steht da.');
    expect(
      schliessen,
      findsNothing,
      reason: '$grund: Die Pflichtabfrage zeigt keinen Schließen-Knopf '
          '(Key alter_schliessen).',
    );
    expect(
      find.descendant(of: karte, matching: find.byType(BackCircleButton)),
      findsNothing,
      reason: '$grund: In der Karte gibt es keinen Zurück-Kreis-Knopf.',
    );
    expect(
      find.bySemanticsLabel(AltersDialog.schliessLabel),
      findsNothing,
      reason: '$grund: Nichts auf dem Bildschirm heißt „Schließen“.',
    );
    semantik.dispose();

    // Zurück-Geste: bleibt.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      karte,
      findsOneWidget,
      reason: '$grund: Die Zurück-Geste schließt die Pflichtabfrage nicht.',
    );

    // Tipp neben die Karte (Ecke oben links und rechts neben der Karte):
    // bleibt.
    final kartenRect = tester.getRect(karte);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      karte,
      findsOneWidget,
      reason: '$grund: Ein Tipp in die Ecke neben der Karte schließt die '
          'Pflichtabfrage nicht.',
    );
    final rechts = Offset(kartenRect.right + 24, kartenRect.center.dy);
    expect(
      kartenRect.contains(rechts),
      isFalse,
      reason: '$grund: Der Tipp liegt neben der Karte (Vorab-Check).',
    );
    await tester.tapAt(rechts);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      karte,
      findsOneWidget,
      reason: '$grund: Ein Tipp rechts neben der Karte schließt die '
          'Pflichtabfrage nicht.',
    );
    expect(
      find.byKey(AltersDialog.weiterKnopf),
      findsNothing,
      reason: '$grund: Auch nach den Ausbruchsversuchen gibt es kein '
          '„Los geht\'s!“ – nur die Wahl kommt weiter.',
    );
    expect(
      find.byKey(const Key('welt_zurueck_button')),
      findsNothing,
      reason: '$grund: Vor der Wahl steht die Spielwelt nicht.',
    );
    expect(
      schliessen,
      findsNothing,
      reason: '$grund: Auch nach den Ausbruchsversuchen kein Schließen-Knopf.',
    );
  }

  group('AP1 – Charakterbogen-Dialog schließbar machen (AK1–AK3)', () {
    testWidgets(
      'Kind mit Alter 7: Der Charakterbogen steht über der Spielwelt (in der App seit dem Eltern-Bereich ohne Knopf) → Schließen-Knopf (alter_schliessen, „Schließen“, Pfeil links, ≥ 48 dp, in der Karte) → antippen → Bogen zu, Spielwelt bedienbar, Alter 7 in Datei und beim erneuten Öffnen unverändert; auch nach Neustart',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsFireHd10(tester);
        await kindAnlegen(tester, 7);

        // Kompletter Neustart mit frischem Speicher-Protokoll: das Kind steht
        // in der Spielwelt, die App hat nichts neu gespeichert.
        final protokoll = await appOeffnen(tester);
        expect(
          find.byKey(const Key('alters_abfrage_screen')),
          findsNothing,
          reason: 'Mit gespeichertem Alter kommt keine Abfrage.',
        );
        expect(protokoll.speicherungen, isEmpty);
        final hudVorher = hud(tester);
        expect(hauptdateiLesen()!['alter'], 7);

        // Der Bogen steht über der Spielwelt – mit dem Schließen-Knopf.
        await bogenOeffnen(tester, 7);
        expect(
          schliessen.hitTestable(),
          findsOneWidget,
          reason: 'AK1: Der Schließen-Knopf (alter_schliessen) steht '
              'antippbar im geöffneten Bogen.',
        );
        expect(
          find.descendant(of: karte, matching: schliessen),
          findsOneWidget,
          reason: 'AK1: Der Schließen-Knopf hängt in der Karte.',
        );
        final knopf = tester.widget<BackCircleButton>(schliessen);
        expect(
          knopf.symbol,
          Symbol.pfeilLinks,
          reason: 'AK1: Der Knopf zeigt den Pfeil nach links.',
        );
        expect(
          knopf.semantischesLabel,
          AltersDialog.schliessLabel,
          reason: 'AK1: Das Label des Knopfs lautet „Schließen“.',
        );
        final groesse = tester.getSize(schliessen);
        expect(
          groesse.width,
          greaterThanOrEqualTo(AppTouch.min),
          reason: 'AK1: Der Schließen-Knopf ist mindestens 48 dp breit.',
        );
        expect(
          groesse.height,
          greaterThanOrEqualTo(AppTouch.min),
          reason: 'AK1: Der Schließen-Knopf ist mindestens 48 dp hoch.',
        );
        // Der Screenreader liest „Schließen“ als Knopf.
        final semantik = tester.ensureSemantics();
        final daten = tester.getSemantics(schliessen).getSemanticsData();
        expect(
          daten.label,
          AltersDialog.schliessLabel,
          reason: 'AK1: Der Semantik-Knoten des Knopfs heißt „Schließen“.',
        );
        expect(
          daten.flagsCollection.isButton,
          isTrue,
          reason: 'AK1: Der Screenreader erkennt den Knoten als Knopf.',
        );
        expect(
          find.bySemanticsLabel(AltersDialog.schliessLabel),
          findsOneWidget,
          reason: 'AK1: Genau ein Semantik-Knoten heißt „Schließen“.',
        );
        semantik.dispose();
        await fotografieren(tester, 'ap1-charakterbogen-schliessen-knopf');

        // Antippen: Der Bogen schließt sich, das Alter bleibt.
        await tester.tap(schliessen);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await pruefeGeschlossen(
          tester,
          alter: 7,
          hudVorher: hudVorher,
          protokoll: protokoll,
          wo: 'Schließen per Knopf',
        );

        // Noch einmal per Knopf schließen (der Bogen ist wieder offen) –
        // der Weg ist wiederholbar.
        await tester.tap(schliessen);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(karte, findsNothing, reason: 'Erneutes Schließen per Knopf.');
        expect(hauptdateiLesen()!['alter'], 7);
        await fotografieren(tester, 'ap1-charakterbogen-geschlossen-spielwelt');

        // Neustart: Alter 7 kommt aus der Datei zurück, keine Abfrage.
        await appOeffnen(tester);
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Nach dem Neustart steht das Kind in der Spielwelt.',
        );
        expect(hauptdateiLesen()!['alter'], 7);
        expect(hud(tester), hudVorher);
        expect(netz.versuche, 0, reason: 'Alles läuft komplett offline.');
        waechter.pruefen();
      },
    );

    testWidgets(
      'Kind mit Alter 10: Der Charakterbogen steht über der Spielwelt (in der App seit dem Eltern-Bereich ohne Knopf) → Zurück-Geste (handlePopRoute) → Bogen zu, Spielwelt bedienbar, Alter 10 in Datei und beim erneuten Öffnen unverändert',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsFireHd10(tester);
        await kindAnlegen(tester, 10);

        final protokoll = await appOeffnen(tester);
        expect(protokoll.speicherungen, isEmpty);
        final hudVorher = hud(tester);
        await bogenOeffnen(tester, 10);

        // Zurück-Geste des Geräts.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await pruefeGeschlossen(
          tester,
          alter: 10,
          hudVorher: hudVorher,
          protokoll: protokoll,
          wo: 'Schließen per Zurück-Geste',
        );

        // Erneut die Zurück-Geste – wiederholbar.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(karte, findsNothing, reason: 'Erneutes Schließen per Zurück.');
        expect(hauptdateiLesen()!['alter'], 10);
        expect(netz.versuche, 0, reason: 'Alles läuft komplett offline.');
        waechter.pruefen();
      },
    );

    testWidgets(
      'Kind mit Alter 6: Der Charakterbogen steht über der Spielwelt (in der App seit dem Eltern-Bereich ohne Knopf) → Tipp neben den Dialog (Ecke und rechts neben der Karte) → Bogen zu, Spielwelt bedienbar, Alter 6 in Datei und beim erneuten Öffnen unverändert; hochkant ebenso',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsFireHd10(tester);
        await kindAnlegen(tester, 6);

        final protokoll = await appOeffnen(tester);
        expect(protokoll.speicherungen, isEmpty);
        final hudVorher = hud(tester);

        // 1. Tipp in die Ecke neben der Karte.
        await bogenOeffnen(tester, 6);
        final kartenRect = tester.getRect(karte);
        expect(
          kartenRect.contains(const Offset(5, 5)),
          isFalse,
          reason: 'Vorab: Die Ecke oben links liegt neben der Karte '
              '($kartenRect).',
        );
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await pruefeGeschlossen(
          tester,
          alter: 6,
          hudVorher: hudVorher,
          protokoll: protokoll,
          wo: 'Schließen per Tipp in die Ecke',
        );

        // 2. Tipp rechts neben die Karte – dort, wo die Hand des Kindes landet.
        final karteOffen = tester.getRect(karte);
        final rechts = Offset(karteOffen.right + 24, karteOffen.center.dy);
        expect(
          karteOffen.contains(rechts),
          isFalse,
          reason: 'Vorab: Der Tipp liegt rechts neben der Karte.',
        );
        await tester.tapAt(rechts);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await pruefeGeschlossen(
          tester,
          alter: 6,
          hudVorher: hudVorher,
          protokoll: protokoll,
          wo: 'Schließen per Tipp rechts neben der Karte',
        );

        // 3. Hochformat (800×1280 dp): derselbe Weg.
        alsFireHd10(tester, hochkant: true);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(schliessen);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(karte, findsNothing, reason: 'Hochformat: Bogen per Knopf zu.');
        await bogenOeffnen(tester, 6);
        await fotografieren(tester, 'ap1-charakterbogen-hochkant');
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          karte,
          findsNothing,
          reason: 'Hochformat: Ein Tipp neben den Dialog schließt den Bogen.',
        );
        expect(hauptdateiLesen()!['alter'], 6);
        expect(
          find.byKey(const Key('welt_zurueck_button')).hitTestable(),
          findsOneWidget,
          reason: 'Hochformat: Die Spielwelt ist wieder bedienbar.',
        );
        expect(netz.versuche, 0, reason: 'Alles läuft komplett offline.');
        waechter.pruefen();
      },
    );

    testWidgets(
      'Auf dem Phone im Querformat (844×390 dp mit Systemleisten, Gerät aus der Beobachtung) steht der Bogen ohne Overflow über der Spielwelt, der Schließen-Knopf ist antippbar in der Karte und schließt ihn – das Alter bleibt',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsFireHd10(tester);
        await kindAnlegen(tester, 8);

        // Das Kind dreht das Phone quer und öffnet die App neu.
        alsPhoneQuer(tester);
        final protokoll = await appOeffnen(tester);
        expect(protokoll.speicherungen, isEmpty);
        final hudVorher = hud(tester);
        await bogenOeffnen(tester, 8);
        expect(
          schliessen.hitTestable(),
          findsOneWidget,
          reason: 'AK1 (Phone quer): Der Schließen-Knopf ist antippbar.',
        );
        expect(
          tester.getRect(karte).contains(tester.getRect(schliessen).topLeft) &&
              tester.getRect(karte)
                  .contains(tester.getRect(schliessen).bottomRight),
          isTrue,
          reason: 'AK1 (Phone quer): Der Schließen-Knopf liegt vollständig in '
              'der Karte: ${tester.getRect(schliessen)} in '
              '${tester.getRect(karte)}.',
        );
        expect(
          tester.getSize(schliessen).shortestSide,
          greaterThanOrEqualTo(AppTouch.min),
          reason: 'AK1 (Phone quer): Der Schließen-Knopf ist ≥ 48 dp.',
        );
        await fotografieren(tester, 'ap1-charakterbogen-phone-quer');

        await tester.tap(schliessen);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await pruefeGeschlossen(
          tester,
          alter: 8,
          hudVorher: hudVorher,
          protokoll: protokoll,
          wo: 'Phone quer: Schließen per Knopf',
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(karte, findsNothing, reason: 'Phone quer: Zurück-Geste.');
        expect(hauptdateiLesen()!['alter'], 8);
        expect(netz.versuche, 0, reason: 'Alles läuft komplett offline.');
        waechter.pruefen();
      },
    );
  });

  group('AP1 – Pflichtabfrage bleibt Pflicht (AK4)', () {
    testWidgets(
      'Altstand ohne Alter auf dem Gerät: Die App öffnen → Kosmo fragt das Alter, kein Schließen-Knopf, Zurück-Geste und Tipp daneben schließen nichts, kein „Los geht\'s!“ ohne Wahl → erst die Zahl 8 und „Los geht\'s!“ führen in die Spielwelt',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsFireHd10(tester);
        hauptdateiSchreiben(altstandVersion1(charakter: kinderCharakter));
        expect(hauptdateiLesen()!.containsKey('alter'), isFalse);

        await appOeffnen(tester);
        expect(
          find.byKey(const Key('alters_abfrage_screen')),
          findsOneWidget,
          reason: 'Ohne Alter startet die App mit der Pflichtabfrage.',
        );
        await fotografieren(tester, 'ap1-pflichtabfrage-ohne-schliessen-knopf');

        await pruefePflichtabfrage(tester, 'Altstand ohne Alter');
        expect(
          hauptdateiLesen()!['alter'],
          isNull,
          reason: 'Ohne Wahl ist weiterhin kein Alter gespeichert.',
        );
        expect(
          find.byKey(const Key('alters_abfrage_screen')),
          findsOneWidget,
          reason: 'Die Abfrage steht nach den Ausbruchsversuchen weiterhin.',
        );

        // Der einzige Weg weiter: ein Alter wählen.
        await tester.tap(find.byKey(AltersPicker.schluessel(8)));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(AltersDialog.weiterKnopf));
        await warteBis(
          tester,
          () => sichtbar('welt_zurueck_button'),
          '„Los geht\'s!“ hat nach der Wahl nicht in die Spielwelt geführt.',
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await warteAufDatei(tester, (d) => d['alter'] == 8, 'Das Alter 8');
        expect(karte, findsNothing, reason: 'Nach der Wahl ist die Abfrage weg.');
        expect(netz.versuche, 0, reason: 'Alles läuft komplett offline.');
        waechter.pruefen();
      },
    );

    testWidgets(
      'Erster Start ohne Spielstand: Charakter gestalten → „Fertig – los geht\'s!“ → Kosmo fragt das Alter, kein Schließen-Knopf, Zurück-Geste und Tipp daneben schließen nichts → erst die Zahl 6 und „Los geht\'s!“ führen in die Spielwelt',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsFireHd10(tester);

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
        await fotografieren(
          tester,
          'ap1-charaktererstellung-ohne-schliessen-knopf',
        );

        await pruefePflichtabfrage(tester, 'Charaktererstellung');
        expect(
          hauptdateiLesen(),
          isNull,
          reason: 'Ohne Wahl gibt es noch keinen Spielstand.',
        );

        // Der einzige Weg weiter: ein Alter wählen.
        await tester.tap(find.byKey(AltersPicker.schluessel(6)));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(AltersDialog.weiterKnopf));
        await warteBis(
          tester,
          () => sichtbar('welt_zurueck_button'),
          '„Los geht\'s!“ hat nach der Wahl nicht in die Spielwelt geführt.',
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await warteAufDatei(
          tester,
          (d) => d['alter'] == 6 && d['character'] != null,
          'Der neue Spielstand mit Alter 6',
        );
        expect(karte, findsNothing, reason: 'Nach der Wahl ist die Abfrage weg.');
        expect(netz.versuche, 0, reason: 'Alles läuft komplett offline.');
        waechter.pruefen();
      },
    );
  });
}
