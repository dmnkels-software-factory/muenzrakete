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

/// Abnahme AP2 des Issues „Sparziel bleibt nach der Feier bei 5 €, Anzeige
/// z. B. ‚11,40 € / 5,00 €‘“ – K6 und K7.
///
/// Vor AP1 ließ die Feier das Ziel für immer bei 5,00 €; der Stand stieg
/// darüber („11,40 € / 5,00 €“), ohne dass je wieder gefeiert wurde. So ein
/// Spielstand liegt nach dem Update als Datei auf dem Gerät. Die Abläufe,
/// durchgespielt wie das Kind sie nach dem Update erlebt:
///
/// - K6: Das Ziel wurde schon gefeiert (`sparzielUngefeiert == false`).
///   Das Kind startet die App, öffnet die Bank – kein „11,40 € / 5,00 €“
///   mehr, sondern „11,40 € / 15,00 €“ ohne Feier; das steht in der Datei
///   und übersteht einen weiteren Neustart; das Kind spart weiter Richtung
///   15,00 €.
/// - K7: Das Ziel ist noch ungefeiert (`sparzielUngefeiert == true`) – das
///   Kind hat das 5,00-€-Ziel erreicht, aber „Juhu!“ noch nicht getippt.
///   Das Laden lässt das Ziel bei 5,00 €, die Feier erscheint in der Bank
///   wie gewohnt (auch nach einem Neustart), und erst „Juhu!“ hebt das Ziel
///   auf 15,00 €.
///
/// Gespielt auf dem kleinsten Tablet (1280×800 dp quer, mit Status- und
/// Navigationsleiste wie das Fire HD 10) mit der echten App und der echten
/// Datei-Persistenz (`DateiPersistenz` auf `IoDateisystem`) in einem
/// Temporärverzeichnis als „Gerätespeicher“ (Muster aus
/// `sparziel_ap1_neues_ziel_test.dart`). Der alte Spielstand liegt vor dem
/// Start als Datei auf dem „Gerät“ – wie bei einem Kind, das vor dem Update
/// gespielt hat; der Neustart ist eine frische App-Instanz, die aus der Datei
/// lädt. Geprüft wird das Sichtbare (Sparziel-Zeile der Bank, Feier-Overlay)
/// und die gespeicherte Datei – nicht interne Zwischenwerte.
///
/// Hinweis zu AP3 (noch offen): Solange die Feier offen ist, zeigt die
/// Sparziel-Zeile links weiter den Stand („11,40 € / 5,00 €“); die Klemme
/// auf „5,00 € / 5,00 €“ ist nicht Teil dieses Pakets. Deshalb prüft K7 nur
/// den rechten Betrag (das Ziel) der Zeile.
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
      'muenzrakete_sparziel_ap2_',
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

  /// Ein Spielstand aus der Zeit vor AP1: [sparschweinCent] im Schwein bei
  /// [sparzielCent] Ziel; [ungefeiert] sagt, ob die Feier zum Ziel noch aus
  /// steht (`sparzielUngefeiert == true`) oder schon bestätigt wurde. Ein
  /// Charakter mit Alter 7 – so startet die App direkt in der Spielwelt.
  Map<String, Object?> altersSpielstand({
    required bool ungefeiert,
    int sparschweinCent = 1140,
    int sparzielCent = 500,
    int taschengeldCent = 0,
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
    'AP2 K6: Ein alter Spielstand mit 11,40 €, Ziel 5,00 € und schon '
    'gefeiertem Ziel lädt mit Ziel 15,00 € – die Bank zeigt „11,40 € / 15,00 €“ '
    'ohne Feier, auch nach erneutem Start der App, und das Kind spart weiter '
    'Richtung 15,00 €',
    (tester) async {
      alsFireHd10Quer(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);

      // Der alte Spielstand liegt auf dem „Gerät“: 11,40 € im Schwein, Ziel
      // 5,00 €, die Feier dazu wurde schon bestätigt (vor AP1 blieb das Ziel
      // deshalb für immer bei 5,00 €). 2,00 € Taschengeld fürs Weitersparen.
      hauptdateiSchreiben(altersSpielstand(ungefeiert: false, taschengeldCent: 200));

      // 1) App starten, Bank öffnen: kein „11,40 € / 5,00 €“ mehr, keine
      //    Feier – das Laden hat das Ziel in 5,00-€-Schritten über den Stand
      //    gehoben (500 → 1000 → 1500).
      await appStarten(tester);
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'K6: In der Spielwelt steht keine Sparziel-Feier.',
      );
      await bankOeffnen(tester);
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason:
            'K6: Das schon gefeierte Ziel wird nicht noch einmal gefeiert – '
            'es wird angehoben.',
      );
      expect(
        find.text('11,40 € / 15,00 €'),
        findsOneWidget,
        reason:
            'K6: Nach dem Laden liegt das Ziel in 5,00-€-Schritten über dem '
            'Stand (500 → 1000 → 1500).',
      );
      expect(
        find.text('11,40 € / 5,00 €'),
        findsNothing,
        reason: 'K6: Der Zustand aus dem Issue („11,40 € / 5,00 €“) ist vorbei.',
      );
      pruefeBedienbarkeit(tester);
      pruefeKeineUeberlappung(tester);
      waechter.pruefen();
      await fotografieren(tester, 'ap2-laden-gefeiert-bank');

      // 2) Das angehobene Ziel steht in der Datei auf dem „Gerät“; der Rest
      //    des Spielstands ist unverändert übernommen.
      await warteAufDatei(
        tester,
        (datei) => datei['sparzielCent'] == 1500,
        'Das beim Laden angehobene Sparziel von 15,00 €',
      );
      final datei = hauptdateiLesen()!;
      expect(datei['sparschweinCent'], 1140,
          reason: 'K6: Der Stand im Schwein bleibt bei 11,40 €.');
      expect(datei['sparzielUngefeiert'], false,
          reason: 'K6: Das Ziel gilt weiter als gefeiert.');
      expect(datei['taschengeldCent'], 200,
          reason: 'K6: Das Taschengeld wird unverändert übernommen.');
      expect(datei['alter'], 7,
          reason: 'K6: Das Alter wird unverändert übernommen.');

      // 3) Auch nach erneutem Laden (Neustart der App aus derselben Datei):
      //    weiterhin „11,40 € / 15,00 €“, keine Feier, Ziel weiter 15,00 €.
      await appStarten(tester);
      await bankOeffnen(tester);
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'K6: Auch nach dem Neustart kommt keine Feier.',
      );
      expect(
        find.text('11,40 € / 15,00 €'),
        findsOneWidget,
        reason: 'K6: Das Ziel von 15,00 € übersteht das erneute Laden.',
      );
      await fotografieren(tester, 'ap2-laden-gefeiert-neustart');
      expect(
        hauptdateiLesen()?['sparzielCent'],
        1500,
        reason: 'K6: In der Datei steht nach dem Neustart weiter 15,00 €.',
      );

      // 4) Das Kind spart weiter: Die 2-€-Münze bringt den Stand auf 13,40 €
      //    – noch unter dem neuen Ziel, keine Feier, das Ziel bleibt 15,00 €.
      await muenzeEinzahlen(tester, 'geldsack_200');
      expect(
        find.text('13,40 € / 15,00 €'),
        findsOneWidget,
        reason: 'K6: Das geladene Ziel ist das echte Ziel – weiter geht es '
            'Richtung 15,00 €.',
      );
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'K6: Unter dem angehobenen Ziel wird nicht gefeiert.',
      );
      pruefeBedienbarkeit(tester);
      pruefeKeineUeberlappung(tester);
      waechter.pruefen();
      await warteAufDatei(
        tester,
        (datei) => datei['sparschweinCent'] == 1340 && datei['sparzielCent'] == 1500,
        'Der Stand von 13,40 € beim Ziel 15,00 €',
      );
    },
  );

  testWidgets(
    'AP2 K7: Ein alter Spielstand mit 11,40 €, Ziel 5,00 € und noch '
    'ungefeiertem Ziel bleibt beim Laden bei 5,00 € – die Feier erscheint in '
    'der Bank wie gewohnt (auch nach Neustart), und erst „Juhu!“ hebt das Ziel '
    'auf 15,00 € („11,40 € / 15,00 €“)',
    (tester) async {
      alsFireHd10Quer(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);

      // Der alte Spielstand liegt auf dem „Gerät“: 11,40 € im Schwein, Ziel
      // 5,00 €, die Feier zum Ziel steht noch aus (das Kind hat „Juhu!“ noch
      // nicht getippt – z. B. die App geschlossen, bevor es so weit war).
      hauptdateiSchreiben(altersSpielstand(ungefeiert: true));

      // 1) App starten, Bank öffnen: Die Feier erscheint wie gewohnt, das
      //    Ziel dahinter steht weiter bei 5,00 € – das Laden hebt es nicht an,
      //    damit die Feier erhalten bleibt.
      await appStarten(tester);
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'K7: In der Spielwelt steht die Sparziel-Feier noch nicht.',
      );
      await bankOeffnen(tester);
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsOneWidget,
        reason:
            'K7: Die ausstehende Feier zum 5,00-€-Ziel erscheint in der Bank '
            'wie gewohnt – das Laden hat das Ziel nicht angehoben.',
      );
      expect(
        sparzielZeile(tester),
        endsWith(' / 5,00 €'),
        reason:
            'K7: Das Ziel (rechter Betrag der Sparziel-Zeile) bleibt beim Laden '
            'bei 5,00 €.',
      );
      expect(
        sparzielZeile(tester),
        isNot(contains('15,00 €')),
        reason: 'K7: Erst die Feier hebt das Ziel – nicht das Laden.',
      );
      expect(
        hauptdateiLesen()?['sparzielCent'],
        500,
        reason: 'K7: In der Datei auf dem Gerät steht nach dem Laden weiter '
            'Ziel 5,00 €.',
      );
      expect(
        find.byKey(const Key('sparziel_feier_weiter')).hitTestable(),
        findsOneWidget,
        reason: 'K7: Der „Juhu!“-Button der Feier ist treffbar.',
      );
      await fotografieren(tester, 'ap2-laden-ungefeiert-feier');

      // 2) Neustart der App, ohne dass „Juhu!“ getippt wurde: Die Feier
      //    steht weiter aus, das Ziel ist weiter 5,00 € – auch das erneute
      //    Laden hebt es nicht an.
      await appStarten(tester);
      await bankOeffnen(tester);
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsOneWidget,
        reason: 'K7: Die offene Feier übersteht den Neustart.',
      );
      expect(
        sparzielZeile(tester),
        endsWith(' / 5,00 €'),
        reason: 'K7: Auch nach dem erneuten Laden bleibt das Ziel bei 5,00 €.',
      );
      expect(
        hauptdateiLesen()?['sparzielCent'],
        500,
        reason: 'K7: Auch nach dem erneuten Laden steht in der Datei weiter '
            'Ziel 5,00 €.',
      );

      // 3) „Juhu!“ schließt die Feier – jetzt erst hebt sich das Ziel in
      //    5,00-€-Schritten über den Stand (500 → 1000 → 1500).
      await feierSchliessen(tester);
      expect(
        find.text('11,40 € / 15,00 €'),
        findsOneWidget,
        reason: 'K7: Nach der Feier ist das Ziel 15,00 €.',
      );
      expect(
        find.text('11,40 € / 5,00 €'),
        findsNothing,
        reason: 'K7: Das alte Ziel von 5,00 € ist nach der Feier vorbei.',
      );
      pruefeBedienbarkeit(tester);
      pruefeKeineUeberlappung(tester);
      waechter.pruefen();
      await warteAufDatei(
        tester,
        (datei) =>
            datei['sparzielCent'] == 1500 && datei['sparzielUngefeiert'] == false,
        'Das nach der Feier angehobene Sparziel von 15,00 €',
      );
      expect(
        hauptdateiLesen()?['sparschweinCent'],
        1140,
        reason: 'K7: Der Stand im Schwein bleibt bei 11,40 €.',
      );
      await fotografieren(tester, 'ap2-laden-ungefeiert-neues-ziel');

      // 4) Neustart danach: keine zweite Feier, Ziel weiter 15,00 €.
      await appStarten(tester);
      await bankOeffnen(tester);
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'K7: Die bestätigte Feier kommt nach dem Neustart nicht wieder.',
      );
      expect(
        find.text('11,40 € / 15,00 €'),
        findsOneWidget,
        reason: 'K7: Das Ziel von 15,00 € übersteht den Neustart.',
      );
    },
  );

  testWidgets(
    'AP2 K6, Stand genau auf dem schon gefeierten Ziel: Ein alter Spielstand '
    'mit 15,00 € bei 15,00 € lädt mit Ziel 20,00 € – die Bank zeigt '
    '„15,00 € / 20,00 €“ ohne Feier, auch nach erneutem Start',
    (tester) async {
      alsFireHd10Quer(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);

      // Der Stand liegt genau auf dem Ziel, das schon gefeiert wurde. Ohne
      // Anheben wäre das eine Sackgasse: Das Ziel gilt als erreicht, aber
      // keine Feier steht aus und keine käme je wieder.
      hauptdateiSchreiben(
        altersSpielstand(
          ungefeiert: false,
          sparschweinCent: 1500,
          sparzielCent: 1500,
        ),
      );

      await appStarten(tester);
      await bankOeffnen(tester);
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason:
            'K6: Ein Stand genau auf dem schon gefeierten Ziel löst keine Feier '
            'aus – das Ziel wird angehoben.',
      );
      expect(
        find.text('15,00 € / 20,00 €'),
        findsOneWidget,
        reason:
            'K6: Auch beim Laden hebt die Schleife „while ziel <= stand“ bei '
            'einem exakten Treffer um 5,00 € an.',
      );
      expect(
        find.text('15,00 € / 15,00 €'),
        findsNothing,
        reason: 'K6: Das Ziel liegt nach dem Laden über dem Stand.',
      );
      pruefeBedienbarkeit(tester);
      pruefeKeineUeberlappung(tester);
      waechter.pruefen();
      await fotografieren(tester, 'ap2-laden-exakter-treffer');
      await warteAufDatei(
        tester,
        (datei) => datei['sparzielCent'] == 2000 && datei['sparzielUngefeiert'] == false,
        'Das beim Laden angehobene Sparziel von 20,00 €',
      );

      // Auch nach erneutem Laden: weiter 20,00 €, keine Feier.
      await appStarten(tester);
      await bankOeffnen(tester);
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'K6: Auch nach dem Neustart kommt keine Feier.',
      );
      expect(
        find.text('15,00 € / 20,00 €'),
        findsOneWidget,
        reason: 'K6: Das Ziel von 20,00 € übersteht das erneute Laden.',
      );
      expect(
        hauptdateiLesen()?['sparzielCent'],
        2000,
        reason: 'K6: In der Datei steht nach dem Neustart weiter 20,00 €.',
      );
    },
  );
}
