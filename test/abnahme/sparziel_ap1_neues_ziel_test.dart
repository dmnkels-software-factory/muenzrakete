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

/// Abnahme AP1 des Issues „Sparziel bleibt nach der Feier bei 5 €, Anzeige
/// z. B. ‚11,40 € / 5,00 €‘“ – K1 bis K3.
///
/// Der Fall aus dem Issue, durchgespielt wie das Kind ihn erlebt: Das
/// Sparschwein liegt mit 11,40 € über dem 5,00-€-Ziel, die Feier steht aus.
/// Das Kind öffnet die Bank, feiert („Juhu!“), und danach startet ein neues,
/// höheres Ziel – in Schritten von 5,00 € über dem Stand (11,40 € → 15,00 €).
/// Das neue Ziel ist gespeichert (Neustart der App: weiterhin 15,00 €, keine
/// zweite Feier), und wird es erreicht, erscheint die Feier wieder – danach
/// liegt das Ziel erneut über dem Stand (K3).
///
/// Gespielt auf dem kleinsten Tablet (1280×800 dp quer, mit Status- und
/// Navigationsleiste wie das Fire HD 10) mit der echten App und der echten
/// Datei-Persistenz (`DateiPersistenz` auf `IoDateisystem`) in einem
/// Temporärverzeichnis als „Gerätespeicher“ (Muster aus
/// `alters_dialog_schliessbar_ap1_test.dart`). Der Spielstand liegt vor dem
/// Start als Datei auf dem „Gerät“ – wie bei einem Kind, das schon gespielt
/// hat; der Neustart ist eine frische App-Instanz, die aus der Datei lädt.
/// Geprüft wird das Sichtbare (Sparziel-Zeile der Bank, Feier-Overlay) und
/// die gespeicherte Datei – nicht interne Zwischenwerte.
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
      'muenzrakete_sparziel_ap1_',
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

  /// Der Spielstand aus dem Issue: 11,40 € im Schwein, Ziel 5,00 €, Feier
  /// steht aus; 4,00 € Taschengeld (zwei 2-€-Münzen für das Weitersparen),
  /// ein Charakter mit Alter 7 – so startet die App direkt in der Spielwelt.
  Map<String, Object?> spielstandAusIssue() => GameState(
    character: const Character(),
    alter: 7,
    taschengeldCent: 400,
    sparschweinCent: 1140,
    sparzielCent: 500,
    sparzielUngefeiert: true,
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

  testWidgets(
    'AP1 K1–K3: Nach der Sparziel-Feier startet ein neues, höheres Ziel – '
    'aus 11,40 € bei 5,00 € wird 15,00 € („11,40 € / 15,00 €“), das Ziel '
    'überlebt den Neustart der App, und das erneute Erreichen feiert wieder '
    '(danach „15,40 € / 20,00 €“)',
    (tester) async {
      alsFireHd10Quer(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);

      // Der Spielstand aus dem Issue liegt auf dem „Gerät“: 11,40 € im
      // Schwein, Ziel 5,00 €, die Feier steht aus.
      hauptdateiSchreiben(spielstandAusIssue());

      // 1) K1: App starten, Bank öffnen – die Feier steht offen; „Juhu!“
      //    schließt sie, und die Bank zeigt den Stand gegen das neue Ziel.
      await appStarten(tester);
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'In der Spielwelt steht die Sparziel-Feier noch nicht.',
      );
      await bankOeffnen(tester);
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsOneWidget,
        reason: 'K1: Das erreichte Sparziel (5,00 €) wird in der Bank gefeiert.',
      );
      await fotografieren(tester, 'ap1-sparziel-feier-offen');

      await feierSchliessen(tester);
      expect(
        find.text('11,40 € / 15,00 €'),
        findsOneWidget,
        reason:
            'K1: Nach der Feier liegt das Ziel in 5,00-€-Schritten über dem '
            'Stand (500 → 1000 → 1500) – nicht mehr „11,40 € / 5,00 €“.',
      );
      expect(
        find.text('11,40 € / 5,00 €'),
        findsNothing,
        reason: 'K1: Das alte Ziel von 5,00 € ist vorbei.',
      );
      pruefeBedienbarkeit(tester);
      pruefeKeineUeberlappung(tester);
      waechter.pruefen();
      await fotografieren(tester, 'ap1-sparziel-neues-ziel');

      // 2) K2: Das angehobene Ziel ist mit der Feier in der Datei auf dem
      //    „Gerät“ gespeichert.
      await warteAufDatei(
        tester,
        (datei) =>
            datei['sparzielCent'] == 1500 && datei['sparzielUngefeiert'] == false,
        'Das angehobene Sparziel von 15,00 €',
      );
      expect(
        hauptdateiLesen()?['sparschweinCent'],
        1140,
        reason: 'K2: Der Stand im Schwein bleibt bei 11,40 €.',
      );

      // 3) K2: Neustart der App – das Kind landet in der Spielwelt, die Bank
      //    zeigt weiterhin „11,40 € / 15,00 €“ und feiert nicht noch einmal.
      await appStarten(tester);
      await bankOeffnen(tester);
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'K2: Nach dem Neustart kommt die bestätigte Feier nicht wieder.',
      );
      expect(
        find.text('11,40 € / 15,00 €'),
        findsOneWidget,
        reason: 'K2: Das neue Ziel von 15,00 € überlebt den Neustart.',
      );
      await fotografieren(tester, 'ap1-sparziel-nach-neustart');

      // 4) K3: Das Kind zahlt zwei 2-€-Münzen ein. Die erste bleibt unter
      //    dem Ziel, die zweite überspringt es (15,40 € statt genau 15,00 € –
      //    die Feier darf nicht von einem exakten Treffer abhängen): Die
      //    Feier erscheint wieder, und danach liegt das Ziel erneut über dem
      //    Stand.
      await muenzeEinzahlen(tester, 'geldsack_200');
      expect(
        find.text('13,40 € / 15,00 €'),
        findsOneWidget,
        reason: 'K3: 13,40 € liegen noch unter dem neuen Ziel.',
      );
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'K3: Unter dem Ziel wird nicht gefeiert.',
      );

      await muenzeEinzahlen(tester, 'geldsack_200');
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsOneWidget,
        reason: 'K3: Das neue Ziel ist überschritten – die Feier erscheint '
            'wieder.',
      );
      expect(
        find.byKey(const Key('geldsack_leer')),
        findsOneWidget,
        reason: 'K3: Beide 2-€-Münzen sind im Schwein, der Geldsack ist leer.',
      );
      await fotografieren(tester, 'ap1-sparziel-zweite-feier');

      await feierSchliessen(tester);
      expect(
        find.text('15,40 € / 20,00 €'),
        findsOneWidget,
        reason:
            'K3: Danach liegt das Ziel erneut in 5,00-€-Schritten über dem '
            'Stand (1500 → 2000).',
      );
      pruefeBedienbarkeit(tester);
      pruefeKeineUeberlappung(tester);
      waechter.pruefen();

      // Auch das zweite neue Ziel ist gespeichert.
      await warteAufDatei(
        tester,
        (datei) =>
            datei['sparzielCent'] == 2000 &&
            datei['sparschweinCent'] == 1540 &&
            datei['sparzielUngefeiert'] == false,
        'Das erneut angehobene Sparziel von 20,00 €',
      );
      await fotografieren(tester, 'ap1-sparziel-zweites-neues-ziel');
    },
  );

  testWidgets(
    'AP1 K1–K3, exakter Treffer: Erreicht das Kind das neue Ziel genau '
    '(15,00 € bei 15,00 €), feiert die Bank erneut und hebt das Ziel auf '
    '20,00 € – „15,00 € / 20,00 €“',
    (tester) async {
      alsFireHd10Quer(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);

      // Derselbe Stand wie im Issue, aber mit 3,60 € Taschengeld
      // (2 € + 1 € + 50 ct + 10 ct): Zusammen mit den 11,40 € im Schwein
      // landet das Kind mit der letzten Münze genau auf 15,00 €.
      hauptdateiSchreiben(
        GameState(
          character: const Character(),
          alter: 7,
          taschengeldCent: 360,
          sparschweinCent: 1140,
          sparzielCent: 500,
          sparzielUngefeiert: true,
        ).toJson(),
      );

      await appStarten(tester);
      await bankOeffnen(tester);
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsOneWidget,
        reason: 'K1: Die ausstehende Feier zum 5,00-€-Ziel steht.',
      );
      await feierSchliessen(tester);
      expect(
        find.text('11,40 € / 15,00 €'),
        findsOneWidget,
        reason: 'K1: Nach der Feier liegt das Ziel bei 15,00 €.',
      );
      await warteAufDatei(
        tester,
        (datei) => datei['sparzielCent'] == 1500,
        'Das angehobene Sparziel von 15,00 €',
      );

      // Vier Münzen einzahlen: 13,40 €, 14,40 €, 14,90 € – noch nichts zu
      // feiern; die letzten 10 ct bringen den Stand genau aufs Ziel.
      await muenzeEinzahlen(tester, 'geldsack_200');
      expect(
        find.text('13,40 € / 15,00 €'),
        findsOneWidget,
        reason: '13,40 € liegen unter dem Ziel.',
      );
      await muenzeEinzahlen(tester, 'geldsack_100');
      expect(
        find.text('14,40 € / 15,00 €'),
        findsOneWidget,
        reason: '14,40 € liegen unter dem Ziel.',
      );
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'K3: Unter dem Ziel erscheint keine Feier.',
      );
      await muenzeEinzahlen(tester, 'geldsack_50');
      expect(
        find.text('14,90 € / 15,00 €'),
        findsOneWidget,
        reason: '14,90 € liegen unter dem Ziel.',
      );
      await muenzeEinzahlen(tester, 'geldsack_10');
      expect(
        find.text('15,00 € / 15,00 €'),
        findsOneWidget,
        reason: 'Der Stand steht genau auf dem Ziel.',
      );
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsOneWidget,
        reason: 'K3: Das genau erreichte Ziel wird gefeiert.',
      );
      await feierSchliessen(tester);
      expect(
        find.text('15,00 € / 20,00 €'),
        findsOneWidget,
        reason:
            'K3: Auch bei einem exakten Treffer liegt das Ziel danach über '
            'dem Stand (while ziel <= stand) – nicht „15,00 € / 15,00 €“.',
      );
      pruefeBedienbarkeit(tester);
      pruefeKeineUeberlappung(tester);
      waechter.pruefen();
      await warteAufDatei(
        tester,
        (datei) =>
            datei['sparzielCent'] == 2000 &&
            datei['sparzielUngefeiert'] == false,
        'Das nach dem exakten Treffer angehobene Sparziel von 20,00 €',
      );
      await fotografieren(tester, 'ap1-sparziel-exakter-treffer');
    },
  );
}
