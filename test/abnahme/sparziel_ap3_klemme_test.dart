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
import 'package:muenzrakete/core/state/game_state.dart';

import '../helfer/pruefgroessen.dart';
import 'ui_kit.dart';
import 'welten_kit.dart' show SpeicherProtokoll;

/// Abnahme AP3 des Issues „Sparziel bleibt nach der Feier bei 5 €, Anzeige
/// z. B. ‚11,40 € / 5,00 €‘“ – K8.
///
/// Der Fall aus dem Issue, durchgespielt wie das Kind ihn erlebt: Das
/// Sparschwein liegt mit 11,40 € über dem 5,00-€-Ziel, die Feier steht offen.
/// Vor AP3 stand in der Sparziel-Zeile „11,40 € / 5,00 €“ – links mehr als
/// rechts. Jetzt zeigt die Zeile links nie mehr als das Ziel, solange die
/// Feier offen ist: „5,00 € / 5,00 €“. Der rechte Betrag (das Ziel) und der
/// Balken bleiben unverändert, der echte Stand (11,40 €) steht weiter in der
/// Datei. Die Klemme gilt nur im Fenster der offenen Feier: Nach „Juhu!“
/// liegt das Ziel über dem Stand (AP1), und die Zeile zeigt „11,40 € /
/// 15,00 €“; spart das Kind weiter, zeigt sie den Stand wie bisher, und beim
/// nächsten überschrittenen Ziel klemmt sie wieder („15,00 € / 15,00 €“
/// statt „15,40 € / 15,00 €“).
///
/// Ein zweiter Ablauf sichert, dass die Klemme nichts ändert, wo nichts über
/// dem Ziel liegt: Trifft das Kind das Ziel genau (5,00 € bei 5,00 €), steht
/// mit offener Feier unverändert „5,00 € / 5,00 €“, und unter dem neuen Ziel
/// zeigt die Zeile den Stand wie bisher.
///
/// Gespielt auf den Ziel-Tablets (1280×800 dp quer wie das Fire HD 10 im
/// ersten Ablauf, 1920×1200 dp quer wie das Lenovo Tab M10 Plus im zweiten;
/// beide mit Status- und Navigationsleiste) mit der echten App und der
/// echten Datei-Persistenz (`DateiPersistenz` auf `IoDateisystem`) in einem
/// Temporärverzeichnis als „Gerätespeicher“ (Muster aus
/// `sparziel_ap1_neues_ziel_test.dart`). Der Spielstand liegt vor dem Start
/// als Datei auf dem „Gerät“; der Neustart ist eine frische App-Instanz, die
/// aus der Datei lädt. Geprüft wird das Sichtbare (Sparziel-Zeile der Bank,
/// Feier-Overlay, Balken) und die gespeicherte Datei – nicht interne
/// Zwischenwerte.
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium, darf keinen Test scheitern lassen.
void main() {
  autoUpdateGoldenFiles = true;
  TestWidgetsFlutterBinding.ensureInitialized();

  /// „Gerätespeicher“: echtes Temporärverzeichnis mit der Spielstanddatei.
  late Directory geraeteSpeicher;
  late File hauptDatei;

  setUp(() {
    geraeteSpeicher = Directory.systemTemp.createTempSync(
      'muenzrakete_sparziel_ap3_',
    );
    hauptDatei = File(
      '${geraeteSpeicher.path}${Platform.pathSeparator}'
      '${DateiPersistenz.dateiName}',
    );
  });

  tearDown(() async {
    try {
      await geraeteSpeicher.delete(recursive: true);
    } on FileSystemException {
      // Reste im Temporärverzeichnis sind für die Prüfung ohne Belang.
    }
  });

  /// Kleinstes Tablet quer (1280×800 dp, DPR 1) mit Status- (32 dp) und
  /// Navigationsleiste (48 dp) wie das Fire HD 10.
  void alsFireHd10Quer(WidgetTester tester) {
    alsAufloesung(tester, querKlein.groesse);
    mitSystemleisten(tester);
  }

  /// Größtes Tablet quer (1920×1200 dp, DPR 1) mit Status- und
  /// Navigationsleiste wie das Lenovo Tab M10 Plus.
  void alsLenovoTabM10PlusQuer(WidgetTester tester) {
    alsAufloesung(tester, querGross.groesse);
    mitSystemleisten(tester);
  }

  bool sichtbar(String schluessel) =>
      find.byKey(Key(schluessel)).evaluate().isNotEmpty;

  /// Wartet, bis [bereit] zutrifft: Pumpt Frames und lässt den echten
  /// Event-Loop für die Datei-Ein-/Ausgabe laufen.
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

  Map<String, Object?>? hauptdateiLesen() => hauptDatei.existsSync()
      ? jsonDecode(hauptDatei.readAsStringSync()) as Map<String, Object?>
      : null;

  /// Schreibt [json] als Hauptdatei auf das „Gerät“.
  void hauptdateiSchreiben(Map<String, Object?> json) {
    hauptDatei.writeAsStringSync(jsonEncode(json), flush: true);
  }

  /// Ein Spielstand mit [sparschweinCent] im Schwein, Ziel [sparzielCent],
  /// [taschengeldCent] im Geldsack und der Feier-Flag [ungefeiert]; ein
  /// Charakter mit Alter 7 – so startet die App direkt in der Spielwelt.
  Map<String, Object?> spielstand({
    required int sparschweinCent,
    required int sparzielCent,
    required int taschengeldCent,
    required bool ungefeiert,
  }) => GameState(
    character: const Character(),
    alter: 7,
    taschengeldCent: taschengeldCent,
    sparschweinCent: sparschweinCent,
    sparzielCent: sparzielCent,
    sparzielUngefeiert: ungefeiert,
  ).toJson();

  /// Öffnet die App komplett neu (frische App-Instanz, lädt aus der Datei im
  /// „Gerätespeicher“) und wartet, bis das Kind in der Spielwelt steht.
  Future<void> appStarten(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    final protokoll = SpeicherProtokoll(const IoDateisystem(), geraeteSpeicher);
    await tester.pumpWidget(
      MuenzRaketeApp(
        persistenz: DateiPersistenz(
          verzeichnis: () async => geraeteSpeicher,
          dateisystem: protokoll,
        ),
        sound: FakeSoundService(),
        sprache: FakeSpeechService(),
      ),
    );
    await warteBis(
      tester,
      () => sichtbar('welt_zurueck_button'),
      'Die App hat die Spielwelt nach 40 s nicht erreicht.',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Das Kind tippt in der Spielwelt die Bank-Kachel an.
  Future<void> bankOeffnen(WidgetTester tester) async {
    final kachel = find.byKey(const Key('ort_karte_bank'));
    expect(
      kachel.hitTestable(),
      findsOneWidget,
      reason: 'Die Bank-Kachel in der Spielwelt muss antippbar sein.',
    );
    await tester.tap(kachel);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ort_screen_bank')),
      findsOneWidget,
      reason: 'Die Bank-Kachel muss die Bank öffnen.',
    );
  }

  /// Das Kind zieht die Münze mit Key [schluessel] aus dem Geldsack ins
  /// Sparschwein.
  Future<void> muenzeEinzahlen(WidgetTester tester, String schluessel) async {
    final muenze = find.byKey(Key(schluessel)).first;
    final ziel = find.byKey(const Key('sparschwein_einzahlen'));
    expect(muenze, findsOneWidget, reason: '„$schluessel“ liegt im Geldsack.');
    final start = tester.getCenter(muenze);
    await tester.dragFrom(start, tester.getCenter(ziel) - start);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Das Kind tippt „Juhu!“ und schließt damit die Feier.
  Future<void> feierSchliessen(WidgetTester tester) async {
    final weiter = find.byKey(const Key('sparziel_feier_weiter'));
    expect(
      weiter.hitTestable(),
      findsOneWidget,
      reason: 'Der „Juhu!“-Button der Feier muss sichtbar und treffbar sein.',
    );
    await tester.tap(weiter);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('sparziel_feier')),
      findsNothing,
      reason: '„Juhu!“ schließt die Feier.',
    );
  }

  /// Wartet, bis die Spielstanddatei auf dem Gerät [erwartet] erfüllt.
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

  /// Der Text der Sparziel-Zeile der Bank („links / rechts“), auch wenn die
  /// Feier darüber liegt – die Zeile bleibt im Baum.
  String sparzielZeile(WidgetTester tester) => tester
      .widget<Text>(find.byKey(const Key('sparziel_betrag')))
      .data!;

  /// Füllstand des Fortschrittsbalkens der Sparziel-Anzeige (Stopp des
  /// Gold-Farbbands, 0 bis 1) – die Klemme darf ihn nicht verändern.
  double balkenFuellung(WidgetTester tester) {
    for (final container in tester.widgetList<Container>(
      find.descendant(
        of: find.byKey(const Key('sparziel_anzeige')),
        matching: find.byType(Container),
      ),
    )) {
      final deko = container.decoration;
      final farbverlauf = deko is BoxDecoration ? deko.gradient : null;
      if (farbverlauf is LinearGradient) return farbverlauf.stops!.first;
    }
    fail('Die Sparziel-Anzeige hat keinen Fortschrittsbalken mit Farbband.');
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

  /// Prüft die geklemmte Sparziel-Zeile hinter der offenen Feier: links
  /// höchstens das Ziel, rechter Betrag und Balken unverändert.
  void pruefeKlemme(WidgetTester tester, {required String grund}) {
    expect(
      find.byKey(const Key('sparziel_feier')),
      findsOneWidget,
      reason: '$grund: Die Feier steht offen.',
    );
    expect(
      sparzielZeile(tester),
      '5,00 € / 5,00 €',
      reason:
          '$grund: Links steht nie mehr als das Ziel – der Stand (11,40 €) '
          'ist geklemmt, solange die Feier offen ist (K8).',
    );
    expect(
      find.text('11,40 € / 5,00 €'),
      findsNothing,
      reason: '$grund: Die Anzeige aus dem Issue erscheint nicht mehr (K8).',
    );
    expect(
      find.text('11,40 €'),
      findsNothing,
      reason: '$grund: Der Stand über dem Ziel steht nirgends in der Bank.',
    );
    expect(
      balkenFuellung(tester),
      1.0,
      reason: '$grund: Der Balken bleibt voll – die Klemme ändert nur links.',
    );
    expect(
      find.byKey(const Key('sparziel_feier_weiter')).hitTestable(),
      findsOneWidget,
      reason: '$grund: Der „Juhu!“-Button der Feier ist treffbar.',
    );
  }

  testWidgets(
    'AP3 K8: Liegt der Stand mit 11,40 € über dem 5,00-€-Ziel und die Feier '
    'steht offen, zeigt die Sparziel-Zeile links höchstens das Ziel – '
    '„5,00 € / 5,00 €“ statt „11,40 € / 5,00 €“ – mit vollem Balken, auch '
    'nach einem Neustart; erst „Juhu!“ zeigt den Stand gegen das neue Ziel '
    '(„11,40 € / 15,00 €“), und beim nächsten überschrittenen Ziel klemmt die '
    'Anzeige wieder („15,00 € / 15,00 €“ statt „15,40 € / 15,00 €“)',
    (tester) async {
      alsFireHd10Quer(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);

      // Der Spielstand aus dem Issue liegt auf dem „Gerät“: 11,40 € im
      // Schwein, Ziel 5,00 €, die Feier steht aus; 4,00 € Taschengeld (zwei
      // 2-€-Münzen) fürs Weitersparen.
      hauptdateiSchreiben(
        spielstand(
          sparschweinCent: 1140,
          sparzielCent: 500,
          taschengeldCent: 400,
          ungefeiert: true,
        ),
      );

      // 1) App starten, Bank öffnen: Die Feier steht offen, und dahinter
      //    zeigt die Sparziel-Zeile „5,00 € / 5,00 €“ – links nie mehr als
      //    das Ziel. Rechter Betrag (Ziel) und Balken sind unverändert.
      await appStarten(tester);
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'In der Spielwelt steht die Sparziel-Feier noch nicht.',
      );
      await bankOeffnen(tester);
      pruefeKlemme(tester, grund: 'K8, Feier offen');
      await fotografieren(tester, 'ap3-klemme-feier-offen');

      // Die Klemme ist reine Anzeige: In der Datei steht weiter der echte
      // Stand von 11,40 €, das Ziel 5,00 € und die offene Feier.
      await warteBis(
        tester,
        () => hauptdateiLesen() != null,
        'Die Spielstanddatei auf dem Gerät',
      );
      final datei = hauptdateiLesen()!;
      expect(
        datei['sparschweinCent'],
        1140,
        reason: 'K8: Der Stand im Schwein bleibt bei 11,40 € – nur die '
            'Anzeige ist geklemmt.',
      );
      expect(
        datei['sparzielCent'],
        500,
        reason: 'K8: Das Ziel bleibt bis „Juhu!“ bei 5,00 € (rechter Betrag).',
      );
      expect(
        datei['sparzielUngefeiert'],
        isTrue,
        reason: 'K8: Die Feier-Flag bleibt gesetzt – die Feier steht offen.',
      );

      // 2) Neustart der App, ohne dass „Juhu!“ getippt wurde: Die Feier
      //    steht weiter offen, und die Zeile ist weiter geklemmt – kein
      //    „11,40 € / 5,00 €“.
      await appStarten(tester);
      await bankOeffnen(tester);
      pruefeKlemme(tester, grund: 'K8, Feier offen nach dem Neustart');
      await fotografieren(tester, 'ap3-klemme-nach-neustart');
      expect(
        hauptdateiLesen()?['sparschweinCent'],
        1140,
        reason: 'K8: Der Stand von 11,40 € hat den Neustart überlebt.',
      );

      // 3) „Juhu!“ schließt die Feier: Das Ziel liegt jetzt über dem Stand
      //    (AP1), die Zeile zeigt den Stand gegen das neue Ziel – die Klemme
      //    ist mit der Feier vorbei –, der Balken füllt sich Richtung 15,00 €.
      await feierSchliessen(tester);
      expect(
        sparzielZeile(tester),
        '11,40 € / 15,00 €',
        reason:
            'K8: Nach der Feier steht der Stand gegen das neue Ziel '
            '(500 → 1000 → 1500) – nicht mehr geklemmt.',
      );
      expect(
        find.text('5,00 € / 5,00 €'),
        findsNothing,
        reason: 'K8: Der geklemmte Zustand ist mit der Feier vorbei.',
      );
      expect(
        find.text('11,40 € / 5,00 €'),
        findsNothing,
        reason: 'K8: Das alte Ziel von 5,00 € ist vorbei.',
      );
      expect(
        balkenFuellung(tester),
        closeTo(1140 / 1500, 0.001),
        reason: 'K8: Der Balken steht bei 76 % (11,40 € von 15,00 €).',
      );
      pruefeBedienbarkeit(tester);
      pruefeKeineUeberlappung(tester);
      waechter.pruefen();
      await warteAufDatei(
        tester,
        (d) =>
            d['sparzielCent'] == 1500 && d['sparzielUngefeiert'] == false,
        'Das nach der Feier angehobene Sparziel von 15,00 €',
      );
      await fotografieren(tester, 'ap3-klemme-nach-feier');

      // 4) Das Kind spart weiter: Unter dem Ziel zeigt die Zeile den Stand
      //    wie bisher („13,40 € / 15,00 €“), keine Feier.
      await muenzeEinzahlen(tester, 'geldsack_200');
      expect(
        sparzielZeile(tester),
        '13,40 € / 15,00 €',
        reason: 'K8: Unter dem Ziel zeigt die Zeile den Stand wie bisher.',
      );
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'K8: Unter dem Ziel steht keine Feier.',
      );
      expect(
        balkenFuellung(tester),
        closeTo(1340 / 1500, 0.001),
        reason: 'K8: Der Balken wächst mit der Einzahlung.',
      );

      // 5) Die zweite 2-€-Münze überspringt das Ziel (15,40 € statt genau
      //    15,00 €): Die Feier erscheint wieder, und links steht wieder nie
      //    mehr als das Ziel – „15,00 € / 15,00 €“ statt „15,40 € / 15,00 €“.
      await muenzeEinzahlen(tester, 'geldsack_200');
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsOneWidget,
        reason: 'K8: Das überschrittene neue Ziel wird gefeiert.',
      );
      expect(
        sparzielZeile(tester),
        '15,00 € / 15,00 €',
        reason:
            'K8: Auch beim nächsten Ziel zeigt die Zeile links höchstens das '
            'Ziel, solange die Feier offen ist.',
      );
      expect(
        find.text('15,40 € / 15,00 €'),
        findsNothing,
        reason: 'K8: Der Stand über dem Ziel erscheint links nicht.',
      );
      expect(
        find.text('15,40 €'),
        findsNothing,
        reason: 'K8: Der Stand über dem Ziel steht nirgends in der Bank.',
      );
      expect(
        find.byKey(const Key('geldsack_leer')),
        findsOneWidget,
        reason: 'Beide 2-€-Münzen sind im Schwein, der Geldsack ist leer.',
      );
      expect(
        balkenFuellung(tester),
        1.0,
        reason: 'K8: Der Balken ist voll – die Klemme ändert nur links.',
      );
      expect(
        find.byKey(const Key('sparziel_feier_weiter')).hitTestable(),
        findsOneWidget,
        reason: 'Der „Juhu!“-Button der zweiten Feier ist treffbar.',
      );
      await fotografieren(tester, 'ap3-klemme-zweite-feier');

      // In der Datei steht der echte Stand von 15,40 € beim Ziel 15,00 € mit
      // offener Feier – die Klemme hat nichts am Spielstand geändert.
      await warteAufDatei(
        tester,
        (d) =>
            d['sparschweinCent'] == 1540 &&
            d['sparzielCent'] == 1500 &&
            d['sparzielUngefeiert'] == true,
        'Der Stand von 15,40 € beim Ziel 15,00 € mit offener Feier',
      );
    },
  );

  testWidgets(
    'AP3 K8, exakter Treffer und Stand unter dem Ziel: Erreicht das Kind das '
    'Ziel genau (5,00 € bei 5,00 €), zeigt die Sparziel-Zeile mit offener Feier '
    'unverändert „5,00 € / 5,00 €“ (auch nach Neustart), nach „Juhu!“ '
    '„5,00 € / 10,00 €“, und eine 2-€-Münze darauf zeigt „7,00 € / 10,00 €“ '
    'ohne Feier – die Klemme ändert nichts, wo nichts über dem Ziel liegt',
    (tester) async {
      alsLenovoTabM10PlusQuer(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);

      // Ein frischer Sparstand: nichts im Schwein, Ziel 5,00 €, 7,00 € im
      // Geldsack (ein 5-€-Schein und eine 2-€-Münze).
      hauptdateiSchreiben(
        spielstand(
          sparschweinCent: 0,
          sparzielCent: 500,
          taschengeldCent: 700,
          ungefeiert: false,
        ),
      );

      // 1) App starten, Bank öffnen: Keine Feier, die Zeile zeigt den Stand
      //    „0,00 € / 5,00 €“, der Balken ist leer.
      await appStarten(tester);
      await bankOeffnen(tester);
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'K8: Ohne erreichtes Ziel steht keine Feier.',
      );
      expect(
        sparzielZeile(tester),
        '0,00 € / 5,00 €',
        reason: 'K8: Unter dem Ziel zeigt die Zeile den Stand wie bisher.',
      );
      expect(
        balkenFuellung(tester),
        0.0,
        reason: 'K8: Der Balken ist leer.',
      );

      // 2) Der 5-€-Schein trifft das Ziel genau: Die Feier erscheint, und
      //    die Zeile zeigt unverändert „5,00 € / 5,00 €“ – die Klemme ändert
      //    bei einem exakten Treffer nichts.
      await muenzeEinzahlen(tester, 'geldsack_500');
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsOneWidget,
        reason: 'K8: Das genau erreichte Ziel wird gefeiert.',
      );
      expect(
        sparzielZeile(tester),
        '5,00 € / 5,00 €',
        reason:
            'K8: Liegt der Stand genau auf dem Ziel, zeigt die Klemme den '
            'Stand unverändert an.',
      );
      expect(
        balkenFuellung(tester),
        1.0,
        reason: 'K8: Der Balken ist voll.',
      );
      await fotografieren(tester, 'ap3-klemme-exakter-treffer');
      await warteAufDatei(
        tester,
        (d) => d['sparschweinCent'] == 500 && d['sparzielUngefeiert'] == true,
        'Der Stand von genau 5,00 € mit offener Feier',
      );

      // 3) Neustart der App: Die Feier steht weiter offen, die Zeile weiter
      //    „5,00 € / 5,00 €“.
      await appStarten(tester);
      await bankOeffnen(tester);
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsOneWidget,
        reason: 'K8: Die offene Feier übersteht den Neustart.',
      );
      expect(
        sparzielZeile(tester),
        '5,00 € / 5,00 €',
        reason: 'K8: Auch nach dem Neustart steht „5,00 € / 5,00 €“.',
      );

      // 4) „Juhu!“: Das Ziel steigt auf 10,00 €, die Zeile zeigt
      //    „5,00 € / 10,00 €“, der Balken halb voll.
      await feierSchliessen(tester);
      expect(
        sparzielZeile(tester),
        '5,00 € / 10,00 €',
        reason: 'K8: Nach der Feier liegt das Ziel bei 10,00 € (AP1).',
      );
      expect(
        balkenFuellung(tester),
        closeTo(0.5, 0.001),
        reason: 'K8: Der Balken steht bei 50 %.',
      );

      // 5) Die 2-€-Münze: „7,00 € / 10,00 €“ – der Stand unter dem Ziel, keine
      //    Feier, die Zeile zeigt den Stand wie bisher.
      await muenzeEinzahlen(tester, 'geldsack_200');
      expect(
        sparzielZeile(tester),
        '7,00 € / 10,00 €',
        reason: 'K8: Unter dem neuen Ziel zeigt die Zeile den Stand wie bisher.',
      );
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'K8: Unter dem Ziel steht keine Feier.',
      );
      expect(
        balkenFuellung(tester),
        closeTo(0.7, 0.001),
        reason: 'K8: Der Balken steht bei 70 %.',
      );
      pruefeBedienbarkeit(tester);
      pruefeKeineUeberlappung(tester);
      waechter.pruefen();
      await warteAufDatei(
        tester,
        (d) =>
            d['sparschweinCent'] == 700 &&
            d['sparzielCent'] == 1000 &&
            d['sparzielUngefeiert'] == false,
        'Der Stand von 7,00 € beim Ziel 10,00 €',
      );
      await fotografieren(tester, 'ap3-klemme-unter-neuem-ziel');
    },
  );
}
