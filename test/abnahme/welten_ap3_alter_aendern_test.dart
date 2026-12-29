import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/registry/minigame_registry.dart';
import 'package:muenzrakete/core/services/dateisystem.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/ui/screens/minigames/einkaufsladen/einkaufsladen_bezahlen.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/screens/minigames/sparabenteuer/sparabenteuer_werfen.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/alters_dialog.dart';
import 'package:muenzrakete/ui/widgets/alters_picker.dart';
import 'package:muenzrakete/ui/widgets/character_view.dart';

import '../helfer/alters_abfrage.dart' show alterAendern, sperreLoesen;
import 'ui_kit.dart' show LayoutWaechter, pumpeFuerGolden;
import 'welten_kit.dart';

/// Abnahme AP3 (Issue „Sechs neue Welten, Fortschritt je Welt, Raketenteile
/// und Schwierigkeit nach Alter“) – Alter später ändern.
///
/// - AK1: „Das Alter lässt sich später per Antippen ändern (6–10, ohne
///   Tastatur) und bleibt erhalten.“
/// - AK2: „Nach der Änderung gelten die neuen Schwierigkeitswerte in allen
///   Minispielen.“
///
/// Anpassung an das Issue „Eltern-Bereich mit Erwachsenen-Sperre, Ton-Schalter
/// und Alter fehlt“ (AP1): Das Alter lässt sich nur noch im Eltern-Bereich
/// ändern – Knopf „Für Eltern“ (`eltern_knopf`) in der Spielwelt →
/// Erwachsenen-Sperre (Rechenaufgabe, Ziffernfeld) → Eltern-Seite mit dem
/// Alters-Picker. Der frühere Charakterbogen des Kindes ist aus der App nicht
/// mehr erreichbar; derselbe Ablauf (Antippen 6–10 ohne Tastatur, sofort
/// gespeichert, bleibt erhalten, Schwierigkeitswerte folgen) läuft jetzt über
/// den Eltern-Bereich.
///
/// Gespielt wie ein Kind und seine Eltern auf dem Tablet (Fire HD 10 quer und
/// hochkant) – mit der echten App und der echten Datei-Persistenz
/// (`DateiPersistenz` auf `IoDateisystem`) in einem echten Temporärverzeichnis
/// als „Gerätespeicher“ (Muster aus `welten_ap2_alter_test.dart`):
///
/// 1. Das Kind legt einen Charakter mit Alter 7 an, erspielt Fortschritt in
///    der Geldstadt; die Eltern tippen in der Spielwelt rechts oben auf den
///    Knopf „Für Eltern“, lösen die Sperre, sehen im Eltern-Bereich das
///    bisherige Alter 7 voreingestellt („Alter des Kindes“, 6–10 per
///    Antippen, ohne Tastatur, ≥ 72 dp; ohne Wahl kehrt „Zurück“ zur
///    Spielwelt, das Alter bleibt), tippen die neue Zahl 10 an (jeder Tipp
///    wirkt sofort, es gibt kein „Los geht's!“), kehren mit „Zurück“ zurück
///    und starten die App neu: Alter 10, Charakter und Fortschritt kommen aus
///    der Datei zurück; im Eltern-Bereich steht 10 hervorgehoben.
/// 2. Nebenzweige: Tippen des bisherigen Alters speichert nicht doppelt;
///    Umentscheiden vor „Zurück“ zählt die letzte Zahl; Schließen der App
///    vor „Zurück“ behält die angetippte Zahl bereits; im Hochformat
///    (800×1280 dp) passt der Eltern-Bereich ohne Overflow.
/// 3. Schwierigkeitswerte (AK2): Nach dem Ändern (6 → 10 → 8, auch über einen
///    Neustart) öffnet das Kind jedes Minispiel der App (Geldstadt,
///    Einkaufsladen, Sparabenteuer) über die Spielwelt – jedes Minispiel erhält
///    beim Start sofort die neuen A2-Werte (Beträge, Auswahlmöglichkeiten,
///    Runden, Zeitdruck) aus dem Spielstand und bleibt normal spielbar. Die
///    Anpassung der Spiellogik der drei bisherigen Minispiele an das Profil
///    ist AP7 (späteres Arbeitspaket).
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium.
void main() {
  autoUpdateGoldenFiles = true;
  TestWidgetsFlutterBinding.ensureInitialized();

  // Jede Geldstadt-Runde beginnt mit Aufgaben-Set 1 (deterministisch).
  setUp(GeldstadtSortieren.rundeZuruecksetzen);

  /// „Gerätespeicher“: echtes Temporärverzeichnis mit der Spielstanddatei.
  late Directory geraeteSpeicher;
  late File hauptDatei;

  /// Netzwerk-Fänger und Sprachausgabe des laufenden Tests.
  late NetzFaenger netz;
  late FakeSpeechService sprache;

  setUp(() {
    geraeteSpeicher = Directory.systemTemp.createTempSync(
      'muenzrakete_welten_ap3_',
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

  bool sichtbar(String schluessel) =>
      find.byKey(Key(schluessel)).evaluate().isNotEmpty;

  String hudText(WidgetTester tester, String schluessel) =>
      tester.widget<Text>(find.byKey(Key(schluessel))).data!;

  CharacterView weltFigur(WidgetTester tester) =>
      tester.widget<CharacterView>(find.byKey(const Key('charakter_figur')));

  Future<void> ziehe(WidgetTester tester, Finder von, Finder zu) async {
    final start = tester.getCenter(von);
    final ziel = tester.getCenter(zu);
    await tester.dragFrom(start, ziel - start);
  }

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
  /// „Gerätespeicher“) und liefert das Speicher-Protokoll.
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

  /// Legt beim ersten Start ohne Spielstand einen Charakter (Locken) mit
  /// [alter] an und wartet, bis die Spielwelt und die Datei stehen.
  Future<void> neuesKindMitAlter(WidgetTester tester, int alter) async {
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

  /// Öffnet den Eltern-Bereich aus der Spielwelt wie ein Erwachsener: Knopf
  /// „Für Eltern“ antippen (öffnet die Sperre mit Rechenaufgabe und
  /// Ziffernfeld), die Sperre lösen (Helfer `sperreLoesen`). Danach steht die
  /// Eltern-Seite.
  Future<void> elternBereichOeffnen(WidgetTester tester) async {
    expect(
      find.byKey(const Key('welt_zurueck_button')),
      findsOneWidget,
      reason: 'Zum Öffnen des Eltern-Bereichs steht das Kind in der Spielwelt.',
    );
    await tester.tap(find.byKey(const Key('eltern_knopf')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('sperre_screen')),
      findsOneWidget,
      reason: 'Der Knopf „Für Eltern“ öffnet die Sperre.',
    );
    expect(
      find.byKey(const Key('eltern_screen')),
      findsNothing,
      reason: 'Vor der gelösten Sperre ist der Eltern-Bereich nicht offen.',
    );
    await sperreLoesen(tester);
  }

  /// Prüft den geöffneten Eltern-Bereich auf alle Anforderungen (AK1, R6, R10
  /// – seit dem Eltern-Bereich an Stelle des Charakterbogens): Titel „Für
  /// Eltern“, Zeile „Alter des Kindes“, genau die fünf Zahlenknöpfe 6–10
  /// (≥ 72 dp, ohne Überlappung, [erwartetesAlter] hervorgehoben), keine
  /// Tastatur, kein „Los geht's!“ vor der Wahl (jeder Tipp wirkt sofort).
  /// Ohne Wahl schließt „Zurück“ den Bereich gefahrlos (das Alter bleibt);
  /// danach ist die Spielwelt bedienbar und der Bereich öffnet erneut – wieder
  /// nur hinter der gelösten Sperre –, die folgenden Schritte tippen weiter in
  /// ihm.
  Future<void> pruefeElternBereich(
    WidgetTester tester, {
    required int erwartetesAlter,
    required String grund,
  }) async {
    final screen = find.byKey(const Key('eltern_screen'));
    expect(screen, findsOneWidget, reason: '$grund: Der Eltern-Bereich ist offen.');
    expect(
      find.text('Für Eltern'),
      findsOneWidget,
      reason: '$grund: Der Eltern-Bereich trägt den Titel „Für Eltern“.',
    );
    expect(
      find.text('Alter des Kindes'),
      findsOneWidget,
      reason: '$grund: Die Zeile heißt „Alter des Kindes“.',
    );
    expect(
      find.byKey(const Key('sperre_screen')),
      findsNothing,
      reason: '$grund: Die Sperre ist hinter dem Eltern-Bereich weg.',
    );

    final rechtecke = <int, Rect>{};
    for (final a in wahlbareAlter) {
      final knopf = find.byKey(AltersPicker.schluessel(a));
      expect(knopf, findsOneWidget, reason: '$grund: Knopf $a steht da.');
      expect(knopf.hitTestable(), findsOneWidget, reason: '$grund: Knopf $a ist treffbar.');
      final groesse = tester.getSize(knopf);
      expect(
        groesse.width,
        greaterThanOrEqualTo(AltersPicker.knopfGroesse),
        reason: '$grund: Knopf $a ist mindestens 72 dp breit (≥ 48 dp).',
      );
      expect(
        groesse.height,
        greaterThanOrEqualTo(AltersPicker.knopfGroesse),
        reason: '$grund: Knopf $a ist mindestens 72 dp hoch (≥ 48 dp).',
      );
      rechtecke[a] = tester.getRect(knopf);
      expect(
        knopfFarbe(tester, a),
        a == erwartetesAlter ? AppColors.aktion : AppColors.karte,
        reason: a == erwartetesAlter
            ? '$grund: Das bisherige Alter $a ist hervorgehoben.'
            : '$grund: Knopf $a ist nicht hervorgehoben.',
      );
    }
    for (final a in [5, 11, 0]) {
      expect(
        find.byKey(AltersPicker.schluessel(a)),
        findsNothing,
        reason: '$grund: Außerhalb von 6–10 gibt es keinen Knopf ($a).',
      );
    }
    for (final a in wahlbareAlter) {
      for (final b in wahlbareAlter) {
        if (a >= b) continue;
        expect(
          rechtecke[a]!.overlaps(rechtecke[b]!),
          isFalse,
          reason: '$grund: Knopf $a und Knopf $b überlappen nicht.',
        );
      }
    }

    // Ohne Tastatur: kein Textfeld, kein Text-Input-Client.
    expect(
      find.byType(TextField),
      findsNothing,
      reason: '$grund: Kein Textfeld – nur Antippen.',
    );
    expect(
      find.byType(EditableText),
      findsNothing,
      reason: '$grund: Kein Eingabefeld – keine Tastatur.',
    );
    expect(
      tester.testTextInput.hasAnyClients,
      isFalse,
      reason: '$grund: Keine Tastatur angemeldet.',
    );

    // Kein „Los geht's!“: Jeder Tipp wirkt sofort, es gibt nichts zu
    // bestätigen. Ohne Wahl schließt „Zurück“ den Bereich, ohne das Alter zu
    // ändern; danach ist die Spielwelt bedienbar und der Bereich öffnet
    // erneut (wieder nur hinter der gelösten Sperre).
    expect(
      find.byKey(AltersDialog.weiterKnopf),
      findsNothing,
      reason: '$grund: Es gibt kein „Los geht\'s!“ – jeder Tipp wirkt sofort.',
    );
    final zurueck = find.byKey(const Key('eltern_zurueck'));
    expect(zurueck.hitTestable(), findsOneWidget, reason: '$grund: „Zurück“ steht antippbar da.');
    await tester.tap(zurueck);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      screen,
      findsNothing,
      reason: '$grund: „Zurück“ schließt den Eltern-Bereich.',
    );
    expect(
      find.byKey(const Key('welt_zurueck_button')).hitTestable(),
      findsOneWidget,
      reason: '$grund: Nach dem Schließen ist die Spielwelt bedienbar.',
    );
    expect(
      hauptdateiLesen()!['alter'],
      erwartetesAlter,
      reason: '$grund: Schließen ohne Wahl ändert das Alter nicht.',
    );
    await elternBereichOeffnen(tester);
    expect(
      screen,
      findsOneWidget,
      reason: '$grund: Der Eltern-Bereich lässt sich nach dem Schließen erneut '
          'öffnen – wieder nur hinter der gelösten Sperre.',
    );
    expect(
      knopfFarbe(tester, erwartetesAlter),
      AppColors.aktion,
      reason: '$grund: Das Alter $erwartetesAlter ist nach dem Schließen '
          'unverändert hervorgehoben.',
    );
  }

  /// Spielt eine fehlerfreie Geldstadt-Runde und kehrt in die Spielwelt zurück.
  Future<void> geldstadtRundeSpielen(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(
      find.byKey(Key('spiel_karte_${GeldstadtSortieren.idWert}')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    const moegliche = [1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000];
    final stuecke = [
      for (final cent in moegliche)
        if (find.byKey(Key('geldstueck_$cent')).evaluate().isNotEmpty) cent,
    ];
    for (final cent in stuecke) {
      await ziehe(
        tester,
        find.byKey(Key('geldstueck_$cent')),
        find.byKey(Key('kiste_$cent')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    }
    final sortiert = [...stuecke]..sort();
    for (final (i, cent) in sortiert.indexed) {
      await ziehe(
        tester,
        find.byKey(Key('geldstueck_$cent')),
        find.byKey(Key('fach_$i')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    }
    await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('ort_zurueck_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  group('AP3 – Alter später per Antippen ändern und erhalten (AK1)', () {
    testWidgets(
      'Kind legt Charakter mit Alter 7 an, spielt Geldstadt → die Eltern öffnen über den Knopf „Für Eltern“ und die gelöste Sperre den Eltern-Bereich („Alter des Kindes“, Alter 7 voreingestellt, 6–10 per Antippen ohne Tastatur, kein „Los geht\'s!“) → tippen 10 → sofort gespeichert, 10 hervorgehoben → „Zurück“ → Neustart: Alter 10, Charakter und Fortschritt bleiben erhalten; Eltern-Bereich zeigt 10 hervorgehoben',
      (tester) async {
        alsFireHd10(tester);
        await neuesKindMitAlter(tester, 7);

        // Echten Fortschritt erspielen – er darf beim Ändern nicht verloren gehen.
        await geldstadtRundeSpielen(tester);
        await warteAufDatei(
          tester,
          (d) => d['sterne'] == 3 && d['xp'] == 40,
          'Die Belohnung der Geldstadt-Runde',
        );
        expect(hudText(tester, 'hud_sterne_zahl'), '3');
        expect(hudText(tester, 'hud_xp_text'), '40/100 XP');
        expect(hudText(tester, 'hud_geld_text'), '2,50 €');

        // Knopf „Für Eltern“ rechts oben in der Spielwelt: sichtbar, ≥ 48 dp,
        // mindestens 12 dp rechts vom Garderoben-Knopf; der frühere
        // Alters-Knopf des Kindes ist weg.
        final elternKnopf = find.byKey(const Key('eltern_knopf'));
        expect(
          elternKnopf.hitTestable(),
          findsOneWidget,
          reason: 'Der Knopf „Für Eltern“ steht antippbar in der Spielwelt.',
        );
        expect(
          find.byKey(const Key('kosmo_knopf')),
          findsNothing,
          reason: 'Der frühere Alters-Knopf kosmo_knopf ist weg.',
        );
        final knopfGroesse = tester.getSize(elternKnopf);
        expect(
          knopfGroesse.width,
          greaterThanOrEqualTo(AppTouch.min),
          reason: 'Der Knopf „Für Eltern“ ist mindestens 48 dp breit.',
        );
        expect(
          knopfGroesse.height,
          greaterThanOrEqualTo(AppTouch.min),
          reason: 'Der Knopf „Für Eltern“ ist mindestens 48 dp hoch.',
        );
        final garderobeRect = tester.getRect(
          find.byKey(const Key('charakter_ankleiden_button')),
        );
        final elternRect = tester.getRect(elternKnopf);
        expect(
          elternRect.left - garderobeRect.right,
          greaterThanOrEqualTo(AppSpacing.s12 - 0.5),
          reason: 'Der Knopf „Für Eltern“ liegt rechts neben dem Garderoben-Knopf (≥ 12 dp).',
        );
        await fotografieren(tester, 'ap3-spielwelt-mit-eltern-knopf');

        // Eltern-Bereich öffnen (Sperre lösen) und prüfen.
        await elternBereichOeffnen(tester);
        await pruefeElternBereich(
          tester,
          erwartetesAlter: 7,
          grund: 'Erstes Öffnen',
        );
        expect(
          hauptdateiLesen()!['alter'],
          7,
          reason: 'Ohne neue Wahl bleibt Alter 7 in der Datei.',
        );
        await fotografieren(tester, 'ap3-eltern-bereich-offen');

        // Neues Alter 10 antippen: Hervorhebung folgt sofort, kein
        // „Los geht's!“ nötig, sofortige Speicherung.
        await tester.tap(find.byKey(AltersPicker.schluessel(10)));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          knopfFarbe(tester, 10),
          AppColors.aktion,
          reason: 'Die neue Zahl 10 ist hervorgehoben.',
        );
        expect(
          knopfFarbe(tester, 7),
          AppColors.karte,
          reason: 'Die alte Zahl 7 ist nicht mehr hervorgehoben.',
        );
        expect(
          find.byKey(AltersDialog.weiterKnopf),
          findsNothing,
          reason: 'Auch nach der Wahl gibt es kein „Los geht\'s!“ – der Tipp '
              'selbst hat gespeichert.',
        );
        await fotografieren(tester, 'ap3-eltern-bereich-gewaehlt');

        // Sofort gespeichert – ohne weiteren Knopf.
        await warteAufDatei(
          tester,
          (d) => d['alter'] == 10,
          'Das geänderte Alter 10',
        );
        var datei = hauptdateiLesen()!;
        expect(datei['alter'], 10, reason: 'Alter 10 steht in der Datei.');
        expect(datei['sterne'], 3, reason: 'Sterne bleiben unberührt.');
        expect(datei['xp'], 40, reason: 'XP bleiben unberührt.');
        expect(datei['taschengeldCent'], 250, reason: 'Geld bleibt unberührt.');
        expect(
          datei['fortschritt'],
          {
            'welt1': {
              Welt1Orte.geldstadt: {'geschafft': true, 'sterne': 3},
            },
          },
          reason: 'Welt-Fortschritt bleibt unberührt.',
        );

        // „Zurück“ schließt den Eltern-Bereich, die Spielwelt bleibt bedienbar.
        await tester.tap(find.byKey(const Key('eltern_zurueck')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('eltern_screen')),
          findsNothing,
          reason: 'Der Eltern-Bereich ist geschlossen.',
        );
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Die Spielwelt ist wieder sichtbar und bedienbar.',
        );
        expect(hudText(tester, 'hud_sterne_zahl'), '3');
        expect(hudText(tester, 'hud_xp_text'), '40/100 XP');
        expect(hudText(tester, 'hud_geld_text'), '2,50 €');

        // Kompletter Neustart: direkt in der Spielwelt, Alter 10 überlebt.
        await appOeffnen(tester);
        expect(
          find.byKey(const Key('alters_abfrage_screen')),
          findsNothing,
          reason: 'Kein erneutes Zwangs-Fragen nach dem Neustart.',
        );
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Nach dem Neustart steht das Kind direkt in der Spielwelt.',
        );
        expect(weltFigur(tester).character.frisur, Frisur.locken);
        expect(hudText(tester, 'hud_sterne_zahl'), '3');
        expect(hudText(tester, 'hud_xp_text'), '40/100 XP');
        expect(hudText(tester, 'hud_geld_text'), '2,50 €');
        datei = hauptdateiLesen()!;
        expect(datei['alter'], 10, reason: 'Alter 10 überlebt den Neustart.');

        // Eltern-Bereich nach dem Neustart erneut öffnen: zeigt 10 hervorgehoben.
        await elternBereichOeffnen(tester);
        await pruefeElternBereich(
          tester,
          erwartetesAlter: 10,
          grund: 'Nach dem Neustart',
        );
        expect(netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      },
    );

    testWidgets(
      'Bisheriges Alter antippen speichert nicht doppelt; Umentscheiden vor „Zurück“ und Schließen der App vor „Zurück“ bewahren die letzte Wahl; im Hochformat kein Overflow',
      (tester) async {
        alsFireHd10(tester);
        await neuesKindMitAlter(tester, 8);

        // Frischer Start mit Speicher-Protokoll, um Schreibvorgänge zu zählen.
        final protokoll = await appOeffnen(tester);
        expect(protokoll.speicherungen, isEmpty);

        // 1. Dasselbe Alter (8) antippen → „Zurück“ schließt regulär, kein
        //    Speichern.
        await alterAendern(tester, 8);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        expect(
          protokoll.speicherungen,
          isEmpty,
          reason: 'Unverändertes Alter löst keinen unnötigen Schreibvorgang aus.',
        );
        expect(hauptdateiLesen()!['alter'], 8);

        // 2. Umentscheiden (6 → 9) und App vor „Zurück“ schließen:
        //    Die zuletzt getippte Zahl 9 ist schon in der Datei.
        await elternBereichOeffnen(tester);
        await tester.tap(find.byKey(AltersPicker.schluessel(6)));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          knopfFarbe(tester, 6),
          AppColors.aktion,
          reason: 'Die 6 ist nach dem Tipp hervorgehoben.',
        );
        await warteAufDatei(tester, (d) => d['alter'] == 6, 'Das Alter 6');

        await tester.tap(find.byKey(AltersPicker.schluessel(9)));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          knopfFarbe(tester, 9),
          AppColors.aktion,
          reason: 'Die 9 ist nach dem Umentscheiden hervorgehoben.',
        );
        expect(
          knopfFarbe(tester, 6),
          AppColors.karte,
          reason: 'Die 6 ist nicht mehr hervorgehoben.',
        );
        await warteAufDatei(tester, (d) => d['alter'] == 9, 'Das Alter 9');

        // Neustart ohne „Zurück“ – auch gleich im Hochformat (800×1280 dp).
        alsFireHd10(tester, hochkant: true);
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        await appOeffnen(tester);
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Nach dem Schließen vor „Zurück“ startet die Welt.',
        );
        expect(hauptdateiLesen()!['alter'], 9);

        await elternBereichOeffnen(tester);
        await pruefeElternBereich(
          tester,
          erwartetesAlter: 9,
          grund: 'Hochformat nach Neustart',
        );
        await fotografieren(tester, 'ap3-eltern-bereich-hoch');
        await tester.tap(find.byKey(AltersPicker.schluessel(6)));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('eltern_zurueck')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await warteAufDatei(tester, (d) => d['alter'] == 6, 'Das Alter 6');
        waechter.pruefen();
        expect(netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      },
    );
  });

  group(
    'AP3 – Nach der Änderung gelten die neuen Schwierigkeitswerte in allen Minispielen (AK2)',
    () {
      /// Alle aktuell registrierten Minispiele mit ihrem Weg ab der Spielwelt.
      const spiele = [
        (
          id: GeldstadtSortieren.idWert,
          ortKarte: 'ort_karte_geldstadt',
          spielKarte: 'spiel_karte_${GeldstadtSortieren.idWert}',
          screen: 'spiel_screen_${GeldstadtSortieren.idWert}',
        ),
        (
          id: EinkaufsladenBezahlen.idWert,
          ortKarte: 'ort_karte_einkaufsladen',
          spielKarte: 'spiel_karte_${EinkaufsladenBezahlen.idWert}',
          screen: 'spiel_screen_${EinkaufsladenBezahlen.idWert}',
        ),
        (
          id: SparAbenteuerWerfen.idWert,
          ortKarte: 'ort_karte_bank',
          spielKarte: 'bank_minigame_karte',
          screen: 'spiel_screen_${SparAbenteuerWerfen.idWert}',
        ),
      ];

      /// Betritt jedes Minispiel der App über die Spielwelt und prüft, dass es
      /// beim Start genau [erwartet] als Schwierigkeits-Profil erhält.
      Future<void> pruefeAlleMinispiele(
        WidgetTester tester, {
        required SchwierigkeitsProfil erwartet,
        required String grund,
        String? fotoFuerErstes,
      }) async {
        // Sicherstellen, dass kein registriertes Minispiel fehlt.
        expect(
          spiele.map((s) => s.id).toSet(),
          MinigameRegistry().spiele.map((m) => m.id).toSet(),
          reason: 'Alle registrierten Minispiele der App werden geprüft.',
        );
        for (final (index, spiel) in spiele.indexed) {
          await tester.tap(find.byKey(Key(spiel.ortKarte)));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await tester.tap(find.byKey(Key(spiel.spielKarte)));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          final screenFinder = find.byKey(Key(spiel.screen));
          expect(
            screenFinder,
            findsOneWidget,
            reason: '$grund: Minispiel „${spiel.id}“ öffnet sich.',
          );
          final profil =
              ZustandScope.of(tester.element(screenFinder)).schwierigkeit;
          expect(
            profil,
            erwartet,
            reason:
                '$grund: Minispiel „${spiel.id}“ erhält beim Start das '
                'Schwierigkeitsprofil $erwartet (statt $profil).',
          );
          if (index == 0 && fotoFuerErstes != null) {
            await fotografieren(tester, fotoFuerErstes);
          }
          await tester.tap(find.byKey(const Key('spiel_zurueck_button')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await tester.tap(find.byKey(const Key('ort_zurueck_button')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.byKey(const Key('welt_zurueck_button')),
            findsOneWidget,
            reason: '$grund: Zurück in der Spielwelt nach „${spiel.id}“.',
          );
        }
      }

      testWidgets(
        'Kind startet mit Alter 6 (1–5 €, 2 Auswahl, 3–4 Runden, kein Zeitdruck) → die Eltern ändern im Eltern-Bereich auf 10 (1–20 €, 4 Auswahl, 5–6 Runden, spürbarer Zeitdruck) → sofort in Geldstadt, Einkaufsladen und Sparabenteuer wirksam → Einkauf spielbar → ändern auf 8 (1–10 €, 3 Auswahl, 4–5 Runden, leichter Zeitdruck) → Neustart: alle drei Minispiele starten mit den Werten für 8 Jahre',
        (tester) async {
          alsFireHd10(tester);
          await neuesKindMitAlter(tester, 6);

          // 1. Vorher: Alter 6 → jüngste Stufe (Annahme A2).
          const profil6bis7 = SchwierigkeitsProfil(
            stufe: Altersstufe.jahr6bis7,
            minBetrag: 1,
            maxBetrag: 5,
            auswahl: 2,
            rundenMin: 3,
            rundenMax: 4,
            zeitdruck: Zeitdruck.keiner,
          );
          await pruefeAlleMinispiele(
            tester,
            erwartet: profil6bis7,
            grund: 'Mit Start-Alter 6',
          );

          // 2. Ändern auf 10 → sofort wirksam in allen Minispielen (ohne Neustart).
          await alterAendern(tester, 10);
          await warteAufDatei(tester, (d) => d['alter'] == 10, 'Das Alter 10');
          const profil10 = SchwierigkeitsProfil(
            stufe: Altersstufe.jahr10,
            minBetrag: 1,
            maxBetrag: 20,
            auswahl: 4,
            rundenMin: 5,
            rundenMax: 6,
            zeitdruck: Zeitdruck.spuerbar,
          );
          await pruefeAlleMinispiele(
            tester,
            erwartet: profil10,
            grund: 'Direkt nach Änderung auf 10',
            fotoFuerErstes: 'ap3-minispiel-nach-alter-aenderung',
          );

          // Nach der Änderung lässt sich ein Minispiel normal durchspielen
          // und speichert seinen Fortschritt zusammen mit dem neuen Alter 10.
          await geldstadtRundeSpielen(tester);
          await warteAufDatei(
            tester,
            (d) => d['alter'] == 10 && d['sterne'] == 3,
            'Fortschritt nach Spiel mit Alter 10',
          );

          // 3. Ändern auf 7 (noch jüngste Stufe) und auf 8 (mittlere Stufe),
          //    dann kompletter Neustart: alle Minispiele starten mit den neuen
          //    Werten für 8–9 Jahre (Annahme A2).
          await alterAendern(tester, 7);
          await pruefeAlleMinispiele(
            tester,
            erwartet: profil6bis7,
            grund: 'Nach Änderung auf 7 (jüngste Stufe)',
          );

          await alterAendern(tester, 8);
          await warteAufDatei(tester, (d) => d['alter'] == 8, 'Das Alter 8');

          await appOeffnen(tester);
          expect(hauptdateiLesen()!['alter'], 8);
          const profil8bis9 = SchwierigkeitsProfil(
            stufe: Altersstufe.jahr8bis9,
            minBetrag: 1,
            maxBetrag: 10,
            auswahl: 3,
            rundenMin: 4,
            rundenMax: 5,
            zeitdruck: Zeitdruck.leicht,
          );
          await pruefeAlleMinispiele(
            tester,
            erwartet: profil8bis9,
            grund: 'Nach Änderung auf 8 und App-Neustart',
          );

          // 4. Randwert 9 gehört ebenfalls zur mittleren Stufe.
          await alterAendern(tester, 9);
          await warteAufDatei(tester, (d) => d['alter'] == 9, 'Das Alter 9');
          await pruefeAlleMinispiele(
            tester,
            erwartet: profil8bis9,
            grund: 'Nach Änderung auf 9 (mittlere Stufe)',
          );

          expect(netz.versuche, 0, reason: 'Alles läuft komplett offline.');
        },
      );
    },
  );
}
