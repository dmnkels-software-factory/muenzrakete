import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/dateisystem.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/outfit.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/fehlerberichte.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/alters_dialog.dart';
import 'package:muenzrakete/ui/widgets/alters_picker.dart';
import 'package:muenzrakete/ui/widgets/character_view.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'sentry_kit.dart' show dartQuelltext, dateienMit;
import 'ui_kit.dart' show pumpeFuerGolden;
import 'welten_kit.dart';

/// Abnahme AP2 (Issue „Sechs neue Welten, Fortschritt je Welt, Raketenteile
/// und Schwierigkeit nach Alter“) – Alter erfassen und lokal speichern.
///
/// - AK1: „Bei der Charaktererstellung wird das Alter per Antippen angegeben
///   (6–10, ohne Tastatur).“
/// - AK2: „Ein Spielstand ohne Alter fragt das Alter beim nächsten Start
///   genau einmal ab.“
/// - AK3: „Alter und Fortschritt werden lokal gespeichert und überleben einen
///   Neustart.“
/// - AK4: „Alter und Altersgruppe stehen in keinem Fehlerbericht: keine Tags,
///   kein Kontext.“
/// - AK5 („… durch Tests abgedeckt“) nimmt die Factory aus ihrem Lauf von
///   `flutter test`.
///
/// Gespielt wie von einem Kind auf dem Tablet (Fire HD 10 quer) – mit der
/// echten App und der echten Datei-Persistenz (`DateiPersistenz` auf
/// `IoDateisystem`) in einem echten Temporärverzeichnis, das für den Test der
/// „Gerätespeicher“ ist (Muster aus `welten_ap1_alten_spielstand_test.dart`):
/// Die App wird komplett gestartet (Spielstand aus der Datei geladen), das
/// Kind tippt auf die Zahlen, „Los geht's!“ führt in die Spielwelt, und ein
/// Neustart ist ein kompletter Neustart (neue App-Instanz, neu geladen).
/// Geprüft wird das Sichtbare (Kosmos Karte, Zahlenknöpfe, Spielwelt, HUD)
/// und die gespeicherte Datei auf dem „Gerät“ – nicht interne Zwischenwerte.
///
/// Zum Fehlerbericht-Kriterium (AK4): Tests dürfen Sentry nicht
/// initialisieren (`sentry_ap2_kein_test_startet_sentry_test.dart`), ein
/// echter Versand ist im Test deshalb nicht beobachtbar. Geprüft wird deshalb
/// der Weg, den ein Bericht in der App nimmt: die Optionen, die `starteApp`
/// an Sentry reicht (`konfiguriereSentryOptions`), mit ihrem `beforeSend`- und
/// `beforeBreadcrumb`-Filter – gespielt mit dem Alter, das das Kind in der
/// echten App gerade angegeben hat. Dazu der statische Blick: Die App hängt
/// nirgends etwas als Tag, Kontext oder Nutzer an Sentry.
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
      'muenzrakete_welten_ap2_',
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

  /// Fire HD 10 quer (1920×1200 px, DPR 1,5 → 1280×800 dp).
  void alsFireHd10(WidgetTester tester) {
    tester.view.physicalSize = const Size(1920, 1200);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  bool sichtbar(String schluessel) =>
      find.byKey(Key(schluessel)).evaluate().isNotEmpty;

  /// Liest den Text eines HUD-Chips (Sterne-Zahl, Level, XP, Geld).
  String hudText(WidgetTester tester, String schluessel) =>
      tester.widget<Text>(find.byKey(Key(schluessel))).data!;

  /// Die Welt-Figur (Charakter und angezogene Outfits).
  CharacterView figur(WidgetTester tester) =>
      tester.widget<CharacterView>(find.byKey(const Key('charakter_figur')));

  /// Zieht per Drag-and-drop das Stück [von] auf das Ziel [zu].
  Future<void> ziehe(WidgetTester tester, Finder von, Finder zu) async {
    final start = tester.getCenter(von);
    final ziel = tester.getCenter(zu);
    await tester.dragFrom(start, ziel - start);
  }

  /// Wartet, bis [bereit] zutrifft: Pumpt Frames und lässt zwischen den
  /// Schritten den echten Event-Loop laufen – die echte Datei-Persistenz
  /// liest und schreibt außerhalb der Test-Uhr.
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

  /// Öffnet die App wie ein Kind sie öffnet – ein kompletter Start: Der alte
  /// Widget-Baum wird entsorgt, eine neue App-Instanz (wie `main()` sie
  /// startet: Datei-Persistenz im „Gerätespeicher“, Sprachausgabe und Sound
  /// als Fakes) lädt den Spielstand aus der Datei. Die App gilt als geöffnet,
  /// sobald die Spielwelt, die Altersabfrage, die Charaktererstellung oder
  /// der Startbildschirm steht; bleibt sie auf dem Ladebildschirm, scheitert
  /// hier der Test.
  Future<void> appOeffnen(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    final persistenz = DateiPersistenz(
      verzeichnis: () async => geraeteSpeicher,
      dateisystem: const IoDateisystem(),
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
      'Die App hat den Startbildschirm nach 40 s nicht erreicht – der '
      'Ladebildschirm wurde nicht verlassen.',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Dekodiert [text] als JSON-Objekt – schlägt fehl, wenn es keins ist.
  Map<String, Object?> dekodieren(String text, String was) {
    Object? decodiert;
    try {
      decodiert = jsonDecode(text);
    } on FormatException catch (e) {
      fail('$was ist kein gültiges JSON: $e\nInhalt: $text');
    }
    return decodiert! as Map<String, Object?>;
  }

  /// Schreibt [json] als Hauptdatei auf das „Gerät“.
  void hauptdateiSchreiben(Map<String, Object?> json) {
    hauptDatei.writeAsStringSync(jsonEncode(json), flush: true);
  }

  /// Der gespeicherte Spielstand auf dem „Gerät“; `null`, ohne Datei.
  Map<String, Object?>? hauptdateiLesen() => hauptDatei.existsSync()
      ? dekodieren(hauptDatei.readAsStringSync(), 'Hauptdatei')
      : null;

  /// Wartet, bis die Hauptdatei [erwartet] erfüllt – der Speichervorgang mit
  /// genau diesem Ergebnis ist durch.
  Future<void> warteAufDatei(
    WidgetTester tester,
    bool Function(Map<String, Object?> datei) erwartet,
    String was,
  ) => warteBis(
    tester,
    () {
      final datei = hauptdateiLesen();
      return datei != null && erwartet(datei);
    },
    '$was steht nicht in der Spielstanddatei auf dem Gerät.',
  );

  /// Bildschirmfoto des aktuellen Bildschirms (Fire HD 10 quer) nach
  /// `build/abnahme-bilder/` – kein Prüfkriterium, darf nie scheitern.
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

  /// Prüft die Altersabfrage, wie sie dem Kind begegnet – bei der
  /// Charaktererstellung (Dialog über der Erstellung) und beim Start mit
  /// einem Spielstand ohne Alter (`alters_abfrage_screen`): Kosmo fragt per
  /// Text **und** Sprachausgabe, fünf Zahlenknöpfe 6–10, jeder ein
  /// Touch-Ziel, keiner überlappt, kein Weiter ohne Wahl, keine Tastatur –
  /// und kein Weg, die Abfrage ohne Wahl zu verlassen (Antippen neben der
  /// Karte, Zurück-Taste).
  Future<void> pruefeAltersabfrage(WidgetTester tester, String grund) async {
    final karte = find.byKey(const Key('alter_karte'));
    expect(karte, findsOneWidget, reason: '$grund: Kosmos Karte steht da.');
    expect(
      find.text(KosmoTexte.alterFragen),
      findsOneWidget,
      reason: '$grund: Kosmo fragt „Wie alt bist du?“ in der Sprechblase.',
    );
    expect(
      sprache.hatGesprochen(KosmoTexte.alterFragen),
      isTrue,
      reason: '$grund: Kosmo liest die Frage vor – ohne Lesen verständlich.',
    );

    // Per Antippen: fünf Zahlenknöpfe 6–10, sonst nichts.
    final knoepfe = {
      for (final a in wahlbareAlter) a: find.byKey(AltersPicker.schluessel(a)),
    };
    final rechteck = <int, Rect>{};
    for (final eintrag in knoepfe.entries) {
      expect(
        eintrag.value,
        findsOneWidget,
        reason: '$grund: Knopf ${eintrag.key} steht da.',
      );
      final groesse = tester.getSize(eintrag.value);
      expect(
        groesse.width,
        greaterThanOrEqualTo(48),
        reason: '$grund: Knopf ${eintrag.key} ist mindestens 48 dp breit.',
      );
      expect(
        groesse.height,
        greaterThanOrEqualTo(48),
        reason: '$grund: Knopf ${eintrag.key} ist mindestens 48 dp hoch.',
      );
      rechteck[eintrag.key] = tester.getRect(eintrag.value);
      expect(
        find.descendant(
          of: eintrag.value,
          matching: find.text('${eintrag.key}'),
        ),
        findsOneWidget,
        reason: '$grund: Knopf ${eintrag.key} trägt seine Zahl.',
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
          rechteck[a]!.overlaps(rechteck[b]!),
          isFalse,
          reason: '$grund: Knopf $a und Knopf $b überlappen nicht.',
        );
      }
    }
    final texte = tester
        .widgetList<Text>(
          find.descendant(
            of: find.byKey(const Key('alters_picker')),
            matching: find.byType(Text),
          ),
        )
        .map((t) => t.data)
        .toSet();
    expect(
      texte,
      {'6', '7', '8', '9', '10'},
      reason: '$grund: Der Picker zeigt genau die Zahlen 6 bis 10.',
    );

    // Ohne Tastatur: nirgends ein Eingabefeld, kein Text-Eingabe-Client.
    expect(
      find.byType(EditableText),
      findsNothing,
      reason: '$grund: Das Alter wird angetippt, nicht getippt – kein '
          'Eingabefeld, keine Tastatur.',
    );
    expect(
      tester.testTextInput.hasAnyClients,
      isFalse,
      reason: '$grund: Keine Texteingabe angemeldet – keine Tastatur.',
    );

    // Ohne Wahl geht es nicht weiter – und die Abfrage lässt sich nicht
    // umgehen.
    expect(
      find.byKey(AltersDialog.weiterKnopf),
      findsNothing,
      reason: '$grund: Vor der Wahl gibt es keinen Weiter-Knopf.',
    );
    expect(
      find.byKey(const Key('welt_zurueck_button')),
      findsNothing,
      reason: '$grund: Vor der Wahl steht die Spielwelt nicht.',
    );
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      karte,
      findsOneWidget,
      reason: '$grund: Antippen neben der Karte schließt nichts.',
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      karte,
      findsOneWidget,
      reason: '$grund: Die Zurück-Taste schließt die Abfrage nicht.',
    );
    expect(
      find.byKey(AltersDialog.weiterKnopf),
      findsNothing,
      reason: '$grund: Auch nach den Ausbruchsversuchen kein Weiter-Knopf.',
    );
  }

  /// Das Kind tippt die Zahl [alter] an: Sie bleibt hervorgehoben, Kosmo
  /// bestätigt per Text und Sprachausgabe, „Los geht's!“ erscheint (ein
  /// Touch-Ziel). Bildschirmfoto [foto], wenn gesetzt.
  Future<void> alterWaehlen(
    WidgetTester tester,
    int alter, {
    String? foto,
  }) async {
    final knopf = find.byKey(AltersPicker.schluessel(alter));
    await tester.tap(knopf);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.text(KosmoTexte.alterBestaetigt(alter)),
      findsOneWidget,
      reason: 'Kosmo bestätigt die Wahl in der Sprechblase.',
    );
    expect(
      sprache.hatGesprochen(KosmoTexte.alterBestaetigt(alter)),
      isTrue,
      reason: 'Kosmo liest die Bestätigung vor.',
    );
    final weiter = find.byKey(AltersDialog.weiterKnopf);
    expect(
      weiter,
      findsOneWidget,
      reason: 'Nach der Wahl erscheint „Los geht\'s!“.',
    );
    expect(
      tester.getSize(weiter).height,
      greaterThanOrEqualTo(48),
      reason: '„Los geht\'s!“ ist mindestens 48 dp hoch.',
    );
    expect(
      tester
          .widget<Material>(
            find.descendant(of: knopf, matching: find.byType(Material)).first,
          )
          .color,
      AppColors.aktion,
      reason: 'Der getippte Knopf $alter ist hervorgehoben.',
    );
    if (foto != null) await fotografieren(tester, foto);
  }

  /// „Los geht's!“ beendet die Abfrage und führt in die Spielwelt. Bei der
  /// Charaktererstellung legt der Klick vorher den Spielstand an (echter
  /// Speichervorgang auf dem „Gerät“) – deshalb wird mit echter Zeit auf die
  /// Spielwelt gewartet statt nur zu pumpen.
  Future<void> weiter(WidgetTester tester) async {
    await tester.tap(find.byKey(AltersDialog.weiterKnopf));
    await warteBis(
      tester,
      () => sichtbar('welt_zurueck_button'),
      '„Los geht\'s!“ hat nicht in die Spielwelt geführt.',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('alter_karte')),
      findsNothing,
      reason: '„Los geht\'s!“ schließt die Abfrage.',
    );
  }

  /// Prüft, dass die App jetzt in der Spielwelt steht – ohne Abfrage – und
  /// das HUD die übergebenen Werte zeigt.
  void pruefeSpielwelt(
    WidgetTester tester, {
    required String sterne,
    required String level,
    required String xp,
    required String geld,
    String grund = '',
  }) {
    expect(
      find.byKey(const Key('alters_abfrage_screen')),
      findsNothing,
      reason: '$grund: Keine Altersabfrage mehr.',
    );
    expect(
      find.byKey(const Key('alter_karte')),
      findsNothing,
      reason: '$grund: Kosmos Alters-Karte ist weg.',
    );
    expect(
      find.byKey(const Key('welt_zurueck_button')),
      findsOneWidget,
      reason: '$grund: Die App steht in der Spielwelt.',
    );
    expect(hudText(tester, 'hud_sterne_zahl'), sterne, reason: '$grund: Sterne im HUD.');
    expect(hudText(tester, 'hud_level_zahl'), level, reason: '$grund: Level im HUD.');
    expect(hudText(tester, 'hud_xp_text'), xp, reason: '$grund: XP im HUD.');
    expect(hudText(tester, 'hud_geld_text'), geld, reason: '$grund: Taschengeld im HUD.');
  }

  /// Welcher Geldstadt-Runde: 3 Sterne, 40 XP, 0,50 € – die HUD-Werte eines
  /// neuen Kindes (0 Sterne, 0 XP, 2,00 €) danach.
  void pruefeNeuesKindNachGeldstadt(WidgetTester tester, String grund) =>
      pruefeSpielwelt(
        tester,
        sterne: '3',
        level: 'Level 1',
        xp: '40/100 XP',
        geld: '2,50 €',
        grund: grund,
      );

  /// Welche Geldstücke liegen aktuell ziehbar in der Reihe?
  List<int> geldstueckeSammeln(WidgetTester tester) {
    const moegliche = [1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000];
    return [
      for (final cent in moegliche)
        if (find.byKey(Key('geldstueck_$cent')).evaluate().isNotEmpty) cent,
    ];
  }

  /// Spielt eine komplette Geldstadt-Runde fehlerfrei (Phase 1 zuordnen,
  /// Phase 2 sortieren), quittiert die Belohnung und steht danach wieder in
  /// der Spielwelt-Übersicht.
  Future<void> geldstadtRundeSpielen(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(Key('spiel_karte_${GeldstadtSortieren.idWert}')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(Key('spiel_screen_${GeldstadtSortieren.idWert}')),
      findsOneWidget,
      reason: 'Das Minispiel Geldstadt startet.',
    );
    final stuecke = geldstueckeSammeln(tester);
    expect(stuecke, isNotEmpty, reason: 'Die Runde braucht Geldstücke.');
    for (final cent in stuecke) {
      await ziehe(
        tester,
        find.byKey(Key('geldstueck_$cent')),
        find.byKey(Key('kiste_$cent')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    }
    expect(
      find.byKey(const Key('phase_sortieren')),
      findsOneWidget,
      reason: 'Nach dem Zuordnen kommt das Sortieren.',
    );
    final sortiert = [...stuecke]..sort();
    for (final (i, cent) in sortiert.indexed) {
      await ziehe(
        tester,
        find.byKey(Key('geldstueck_$cent')),
        find.byKey(Key('fach_$i')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    }
    expect(
      find.byKey(const Key('belohnung')),
      findsOneWidget,
      reason: 'Die Runde endet in der Belohnung.',
    );
    await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('ort_zurueck_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('welt_zurueck_button')),
      findsOneWidget,
      reason: 'Zurück in der Spielwelt.',
    );
  }

  /// Der Fortschritt der ersten Welt im gespeicherten Spielstand nach einer
  /// fehlerfreien Geldstadt-Runde eines neuen Kindes: nur dieser Ort, mit
  /// drei Sternen.
  final Map<String, Object?> fortschrittNeuesKindNachGeldstadt = {
    'welt1': {
      Welt1Orte.geldstadt: {'geschafft': true, 'sterne': 3},
    },
  };

  /// Der Charakter, den das Kind vor dem Update gestaltet hat.
  const kinderCharakter = Character(
    frisur: Frisur.locken,
    gesichtsform: Gesichtsform.eckig,
    haarfarbe: Color(0xFFE7C86E),
    anzugfarbe: Color(0xFF4FC3F7),
  );

  group('AP2 – Alter bei der Charaktererstellung per Antippen (AK1)', () {
    testWidgets(
      'Erster Start ohne Spielstand: Charakter gestalten → „Fertig – los geht\'s!“ → Kosmo fragt das Alter (vorgelesen), fünf Zahlenknöpfe 6–10, keine Tastatur, nicht wegklickbar → Zahl antippen → Kosmo bestätigt → „Los geht\'s!“ → Spielwelt; das Alter steht in der Datei und nach dem Neustart kommt keine Abfrage',
      (tester) async {
        alsFireHd10(tester);
        expect(hauptdateiLesen(), isNull, reason: 'Vorab: Kein Spielstand auf dem Gerät.');

        await appOeffnen(tester);
        expect(
          find.byKey(const Key('charakter_vorschau')),
          findsOneWidget,
          reason: 'Ohne Spielstand beginnt die App in der Charaktererstellung.',
        );
        expect(
          find.byKey(const Key('alter_karte')),
          findsNothing,
          reason: 'Vor „Fertig“ steht die Altersabfrage nicht.',
        );

        // Gestalten: Locken antippen – die Vorschau zeigt es.
        await tester.tap(find.byKey(const Key('frisur_chip_locken')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        final entwurf = tester
            .widget<CharacterView>(find.byKey(const Key('charakter_vorschau')))
            .character;
        expect(entwurf.frisur, Frisur.locken, reason: 'Die Wahl steht in der Vorschau.');

        // „Fertig – los geht's!“ fragt zuerst das Alter.
        await tester.tap(find.byKey(const Key('start_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await pruefeAltersabfrage(tester, 'Charaktererstellung');
        expect(
          find.byKey(const Key('charakter_vorschau')),
          findsOneWidget,
          reason: 'Die Erstellung steht noch hinter der Abfrage – sie ist nicht '
              'verloren, wenn das Kind die App jetzt schließt.',
        );
        await fotografieren(tester, 'ap2-alter-charaktererstellung-abfrage');

        await alterWaehlen(
          tester,
          8,
          foto: 'ap2-alter-charaktererstellung-gewaehlt',
        );
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsNothing,
          reason: 'Erst „Los geht\'s!“ führt in die Spielwelt.',
        );

        await weiter(tester);
        expect(
          find.byKey(const Key('charakter_vorschau')),
          findsNothing,
          reason: 'Die Charaktererstellung ist abgeschlossen.',
        );
        pruefeSpielwelt(
          tester,
          sterne: '0',
          level: 'Level 1',
          xp: '0/100 XP',
          geld: '2,00 €',
        );
        expect(
          figur(tester).character.frisur,
          Frisur.locken,
          reason: 'Die Welt-Figur trägt den gestalteten Charakter.',
        );
        await fotografieren(tester, 'ap2-alter-charaktererstellung-spielwelt');

        // Gespeichert: Alter und Charakter stehen in der Datei auf dem Gerät.
        await warteAufDatei(
          tester,
          (d) => d['alter'] == 8 && d['character'] != null,
          'Das Alter 8 mit dem angelegten Spielstand',
        );
        final datei = hauptdateiLesen()!;
        expect(datei['alter'], 8, reason: 'Das getippte Alter ist gespeichert.');
        expect(
          datei['character'],
          entwurf.toJson(),
          reason: 'Der gestaltete Charakter ist gespeichert.',
        );

        // Neustart: direkt in der Spielwelt – die Abfrage kommt nicht wieder.
        await appOeffnen(tester);
        pruefeSpielwelt(
          tester,
          sterne: '0',
          level: 'Level 1',
          xp: '0/100 XP',
          geld: '2,00 €',
          grund: 'Nach dem Neustart',
        );
        expect(
          figur(tester).character.frisur,
          Frisur.locken,
          reason: 'Der Charakter kommt nach dem Neustart wieder.',
        );
        expect(hauptdateiLesen()!['alter'], 8, reason: 'Das Alter überlebt den Neustart.');
        expect(netz.versuche, 0, reason: 'Alles läuft ohne Netzwerkzugriff.');
      },
    );

    testWidgets(
      'Das Kind tippt eine andere Zahl an, bevor es „Los geht\'s!“ antippt: Die neue Zahl gilt – Kosmo bestätigt sie, und genau dieses Alter steht am Ende in der Datei',
      (tester) async {
        alsFireHd10(tester);
        await appOeffnen(tester);
        await tester.tap(find.byKey(const Key('start_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await pruefeAltersabfrage(tester, 'Charaktererstellung');

        await tester.tap(find.byKey(AltersPicker.schluessel(6)));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.text(KosmoTexte.alterBestaetigt(6)),
          findsOneWidget,
          reason: 'Erste Wahl: 6.',
        );

        // Umentcheiden: 10 antippen.
        await alterWaehlen(tester, 10);
        expect(
          find.text(KosmoTexte.alterBestaetigt(6)),
          findsNothing,
          reason: 'Die alte Bestätigung ist weg.',
        );
        await weiter(tester);
        pruefeSpielwelt(
          tester,
          sterne: '0',
          level: 'Level 1',
          xp: '0/100 XP',
          geld: '2,00 €',
        );
        await warteAufDatei(
          tester,
          (d) => d['alter'] == 10 && d['character'] != null,
          'Das korrigierte Alter 10',
        );
        expect(
          hauptdateiLesen()!['alter'],
          10,
          reason: 'In der Datei steht das zuletzt getippte Alter.',
        );
      },
    );
  });

  group('AP2 – Spielstand ohne Alter fragt genau einmal nach (AK2)', () {
    testWidgets(
      'Altstand von vor dem Issue (Version 1, ohne Alter) auf dem Gerät: Die aktualisierte App öffnen → statt der Spielwelt fragt Kosmo das Alter ab (vorgelesen, 6–10 per Antippen, nicht wegklickbar) → Zahl antippen → „Los geht\'s!“ → Spielwelt mit dem alten Fortschritt; Haus-Button und „Los geht\'s!“ sowie zwei Neustarts fragen nie wieder',
      (tester) async {
        alsFireHd10(tester);
        hauptdateiSchreiben(
          altstandVersion1(charakter: kinderCharakter, outfitAngelegt: ['hut']),
        );
        expect(
          hauptdateiLesen()!.containsKey('alter'),
          isFalse,
          reason: 'Vorab: Der alte Stand hat kein Alter.',
        );

        // Die aktualisierte App öffnen: die Abfrage statt der Spielwelt.
        await appOeffnen(tester);
        expect(
          find.byKey(const Key('alters_abfrage_screen')),
          findsOneWidget,
          reason: 'Ohne Alter startet die App mit der Altersabfrage.',
        );
        expect(
          find.byKey(const Key('charakter_vorschau')),
          findsNothing,
          reason: 'Der alte Spielstand ist da – keine Charaktererstellung.',
        );
        await pruefeAltersabfrage(tester, 'Altstand');
        await fotografieren(tester, 'ap2-alter-altstand-abfrage');

        // Die Wahl speichert sofort: Alter und übernommener Fortschritt
        // stehen in der Datei, noch vor „Los geht's!“.
        await alterWaehlen(tester, 9);
        await warteAufDatei(tester, (d) => d['alter'] == 9, 'Das Alter 9');
        final datei = hauptdateiLesen()!;
        expect(datei['alter'], 9, reason: 'Das getippte Alter ist gespeichert.');
        expect(
          datei['version'],
          GameState.aktuelleSpielstandVersion,
          reason: 'Die Datei trägt die Version dieser App.',
        );
        expect(datei['sterne'], 5, reason: 'Die alten Sterne bleiben.');
        expect(datei['xp'], 130, reason: 'Die alten XP bleiben.');
        expect(datei['taschengeldCent'], 340, reason: 'Das alte Taschengeld bleibt.');
        expect(
          datei['character'],
          kinderCharakter.toJson(),
          reason: 'Der Charakter bleibt.',
        );
        expect(datei['outfitAngelegt'], ['hut'], reason: 'Der Hut bleibt angezogen.');
        expect(
          datei['fortschritt'],
          {
            'welt1': {
              for (final ort in Welt1Orte.alle) ort: {'geschafft': true, 'sterne': 1},
            },
          },
          reason: 'Die übernommene Welt 1 (alle Orte geschafft) bleibt erhalten.',
        );

        await weiter(tester);
        pruefeSpielwelt(
          tester,
          sterne: '5',
          level: 'Level 2',
          xp: '30/100 XP',
          geld: '3,40 €',
        );
        expect(
          figur(tester).outfits,
          contains(OutfitTeil.hut),
          reason: 'Der Hut aus dem alten Stand ist angezogen.',
        );
        await fotografieren(tester, 'ap2-alter-altstand-spielwelt');

        // Genau einmal – in derselben Sitzung: Haus-Button → Startbildschirm
        // → „Los geht's!“ → Spielwelt, ohne Abfrage.
        await tester.tap(find.byKey(const Key('welt_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('start_button')),
          findsOneWidget,
          reason: 'Der Haus-Button führt zum Startbildschirm.',
        );
        expect(
          find.byKey(const Key('alter_karte')),
          findsNothing,
          reason: 'Dort keine Abfrage.',
        );
        await tester.tap(find.byKey(const Key('start_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        pruefeSpielwelt(
          tester,
          sterne: '5',
          level: 'Level 2',
          xp: '30/100 XP',
          geld: '3,40 €',
          grund: 'Nach „Los geht\'s!“ auf dem Startbildschirm',
        );

        // Genau einmal – über Neustarts: zweimal öffnen, zweimal direkt in der
        // Spielwelt, das Alter kommt aus der Datei.
        for (var neustart = 1; neustart <= 2; neustart++) {
          await appOeffnen(tester);
          pruefeSpielwelt(
            tester,
            sterne: '5',
            level: 'Level 2',
            xp: '30/100 XP',
            geld: '3,40 €',
            grund: 'Neustart $neustart',
          );
          expect(
            hauptdateiLesen()!['alter'],
            9,
            reason: 'Neustart $neustart: Das Alter 9 kommt aus der Datei.',
          );
        }
        expect(netz.versuche, 0, reason: 'Alles läuft ohne Netzwerkzugriff.');
      },
    );

    testWidgets(
      'Das Kind hat in der Abfrage seine Zahl getippt, die App wurde aber vor „Los geht\'s!“ geschlossen: Beim nächsten Start steht das Alter schon fest – direkt in der Spielwelt mit dem alten Fortschritt, keine zweite Abfrage',
      (tester) async {
        alsFireHd10(tester);
        hauptdateiSchreiben(altstandVersion1(charakter: kinderCharakter));
        await appOeffnen(tester);
        expect(
          find.byKey(const Key('alters_abfrage_screen')),
          findsOneWidget,
          reason: 'Vorab: Die Abfrage steht.',
        );

        await tester.tap(find.byKey(AltersPicker.schluessel(10)));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.text(KosmoTexte.alterBestaetigt(10)),
          findsOneWidget,
          reason: 'Die Zahl ist getippt.',
        );
        await warteAufDatei(tester, (d) => d['alter'] == 10, 'Das Alter 10');

        // „App schließen“: neuer Start, ohne „Los geht's!“.
        await appOeffnen(tester);
        pruefeSpielwelt(
          tester,
          sterne: '5',
          level: 'Level 2',
          xp: '30/100 XP',
          geld: '3,40 €',
          grund: 'Nach dem Schließen vor „Los geht\'s!“',
        );
        expect(
          hauptdateiLesen()!['alter'],
          10,
          reason: 'Das getippte Alter ist gespeichert.',
        );
      },
    );
  });

  group('AP2 – Alter und Fortschritt überleben den Neustart (AK3)', () {
    testWidgets(
      'Neues Kind: Charakter mit Alter 6 anlegen → Geldstadt-Runde spielen → Neustart: Alter, Sterne, XP, Geld und der Fortschritt der Welt kommen aus der Datei zurück – ohne Abfrage; ein zweiter Neustart ändert nichts',
      (tester) async {
        alsFireHd10(tester);
        await appOeffnen(tester);

        // Charakter mit Alter anlegen.
        await tester.tap(find.byKey(const Key('start_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await pruefeAltersabfrage(tester, 'Charaktererstellung');
        await alterWaehlen(tester, 6);
        await weiter(tester);
        pruefeSpielwelt(
          tester,
          sterne: '0',
          level: 'Level 1',
          xp: '0/100 XP',
          geld: '2,00 €',
        );
        await warteAufDatei(
          tester,
          (d) => d['alter'] == 6 && d['character'] != null,
          'Der Spielstand mit Alter 6',
        );

        // Fortschritt: eine fehlerfreie Geldstadt-Runde.
        await geldstadtRundeSpielen(tester);
        pruefeNeuesKindNachGeldstadt(tester, 'Nach der Geldstadt-Runde');
        await warteAufDatei(
          tester,
          (d) => d['sterne'] == 3 && d['xp'] == 40,
          'Die Belohnung der Geldstadt-Runde',
        );
        var datei = hauptdateiLesen()!;
        expect(datei['alter'], 6, reason: 'Das Alter ist weiter gespeichert.');
        expect(datei['sterne'], 3, reason: 'Die Sterne sind gespeichert.');
        expect(datei['xp'], 40, reason: 'Die XP sind gespeichert.');
        expect(datei['taschengeldCent'], 250, reason: 'Das Taschengeld ist gespeichert.');
        expect(
          datei['fortschritt'],
          fortschrittNeuesKindNachGeldstadt,
          reason: 'Der Ort ist mit seinem Ergebnis gespeichert.',
        );

        // Neustart: alles kommt wieder, keine Abfrage.
        await appOeffnen(tester);
        pruefeNeuesKindNachGeldstadt(tester, 'Nach dem Neustart');
        expect(
          find.byKey(const Key('ort_karte_geldstadt')),
          findsOneWidget,
          reason: 'Die Spielwelt steht mit ihren Orten.',
        );
        await fotografieren(tester, 'ap2-alter-neustart-spielwelt');
        datei = hauptdateiLesen()!;
        expect(datei['alter'], 6, reason: 'Das Alter überlebt den Neustart.');
        expect(datei['sterne'], 3, reason: 'Die Sterne überleben den Neustart.');
        expect(datei['xp'], 40, reason: 'Die XP überleben den Neustart.');
        expect(
          datei['fortschritt'],
          fortschrittNeuesKindNachGeldstadt,
          reason: 'Der Fortschritt überlebt den Neustart.',
        );

        await appOeffnen(tester);
        pruefeNeuesKindNachGeldstadt(tester, 'Nach dem zweiten Neustart');
        expect(hauptdateiLesen()!['alter'], 6, reason: 'Das Alter kommt wieder.');
        expect(netz.versuche, 0, reason: 'Alles läuft ohne Netzwerkzugriff.');
      },
    );
  });

  group('AP2 – Alter in keinem Fehlerbericht (AK4)', () {
    test(
      'Die App hängt nirgends etwas als Tag, Kontext oder Nutzer an Sentry: unter lib/ gibt es keinen scope-, tag-, kontext- oder nutzer-Aufruf, nur den zentralen meldeFehler – und der Start setzt den Alter-Filter als beforeSend',
      () {
        final quelltext = dartQuelltext('lib');
        final befunde = <String>[];
        for (final nadel in const [
          'configureScope',
          'setTag(',
          'setTags(',
          'setContexts(',
          'captureContext',
          'captureMessage',
          'addBreadcrumb',
          'SentryUser(',
          'setUser(',
        ]) {
          for (final datei in dateienMit(quelltext, nadel)) {
            befunde.add('$datei: $nadel');
          }
        }
        expect(
          befunde,
          isEmpty,
          reason: 'Nichts in der App setzt Tags, Kontexte oder Nutzerdaten an '
              'Sentry – dort könnte das Alter stehen: $befunde',
        );

        // Die einzigen Sentry-Aufrufe der App stehen in fehlerberichte.dart
        // (zentraler meldeFehler und der Start).
        expect(
          dateienMit(quelltext, 'Sentry.'),
          ['lib/fehlerberichte.dart'],
          reason: 'Sentry wird nur in fehlerberichte.dart aufgerufen.',
        );
        // Der Start reicht die konfigurierten Optionen weiter – mit dem Filter.
        final code = quelltext['lib/fehlerberichte.dart']!;
        expect(
          code,
          contains('beforeSend'),
          reason: 'Die Optionen setzen beforeSend (den Alter-Filter).',
        );
        expect(
          code,
          contains('filterFehlerbericht('),
          reason: 'beforeSend ist der Alter-Filter.',
        );
      },
    );

    testWidgets(
      'Das Kind gibt in der echten App sein Alter an (Charaktererstellung, Zahl 9) – der Fehlerbericht, den die App über ihre Sentry-Optionen wegschickt, trägt weder Alter noch Altersgruppe: keine Tags, kein Kontext, keine Extras, keine Nutzerdaten; Kosmos Bestätigung mit dem Alter wird nicht als Breadcrumb aufgezeichnet',
      (tester) async {
        alsFireHd10(tester);
        await appOeffnen(tester);
        await tester.tap(find.byKey(const Key('start_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await pruefeAltersabfrage(tester, 'Charaktererstellung');
        await alterWaehlen(tester, 9);
        await weiter(tester);
        pruefeSpielwelt(
          tester,
          sterne: '0',
          level: 'Level 1',
          xp: '0/100 XP',
          geld: '2,00 €',
        );
        await warteAufDatei(tester, (d) => d['alter'] == 9, 'Das Alter 9');
        final alter = hauptdateiLesen()!['alter'] as int;
        final stufe = altersstufe(alter)!.name;
        expect(alter, 9, reason: 'Vorab: Das Alter kommt aus der Datei.');

        // Die Optionen, die starteApp an Sentry reicht – ohne Sentry zu
        // initialisieren.
        final options = SentryFlutterOptions();
        konfiguriereSentryOptions(options, umgebung: 'test');
        final beforeSend = options.beforeSend;
        expect(beforeSend, isNotNull, reason: 'beforeSend ist gesetzt.');
        expect(
          options.sendDefaultPii,
          isFalse,
          reason: 'Keine personenbezogenen Daten.',
        );

        // Ein Fehlerbericht, der das Alter überall trägt, wo das SDK es
        // einhängen könnte (Tags, Kontext, Extras, Nutzerdaten) – dazu
        // technische Daten, die bleiben sollen.
        final contexts = Contexts();
        contexts['alter'] = alter;
        contexts['Altersgruppe'] = stufe;
        contexts.device = SentryDevice(model: 'Fire HD 10');
        final event = SentryEvent(
          message: SentryMessage(
            'StateError: Spielstand konnte nicht gespeichert werden',
          ),
          tags: {'alter': '$alter', 'ALTERSGRUPPE': stufe, 'level': '2'},
          contexts: contexts,
          // ignore: deprecated_member_use
          extra: {'age': '$alter', 'age_group': stufe, 'spiele': 1},
          user: SentryUser(id: 'u', data: {'age': '$alter', 'name': 'x'}),
        );
        final gefiltert = (await beforeSend!(event, Hint()))!;
        expect(
          gefiltert.tags,
          {'level': '2'},
          reason: 'Alter-Tags sind weg, der Rest bleibt.',
        );
        expect(
          gefiltert.contexts.containsKey('alter'),
          isFalse,
          reason: 'Alter-Kontext weg.',
        );
        expect(
          gefiltert.contexts.containsKey('Altersgruppe'),
          isFalse,
          reason: 'Altersgruppen-Kontext weg.',
        );
        expect(
          gefiltert.contexts.device?.model,
          'Fire HD 10',
          reason: 'Geräte-Kontext bleibt.',
        );
        // ignore: deprecated_member_use
        expect(gefiltert.extra, {'spiele': 1}, reason: 'Alter-Extras weg.');
        expect(
          gefiltert.user?.data,
          {'name': 'x'},
          reason: 'Alter in Nutzerdaten weg.',
        );
        expect(
          gefiltert.message?.formatted,
          contains('StateError'),
          reason: 'Die Meldung bleibt.',
        );

        // Der Bericht, wie er das Gerät verließe (serialisiert): kein
        // Alter-Schlüssel, kein Alterswert.
        final json = jsonEncode(gefiltert.toJson()).toLowerCase();
        for (final nadel in [
          '"alter"',
          '"altersgruppe"',
          '"age"',
          '"age_group"',
          stufe.toLowerCase(),
          '"$alter"',
        ]) {
          expect(
            json,
            isNot(contains(nadel)),
            reason: '„$nadel“ steht im serialisierten Fehlerbericht: $json',
          );
        }
        expect(
          jsonDecode(json),
          isA<Map<String, Object?>>(),
          reason: 'Der Bericht bleibt ein gültiges Ereignis.',
        );

        // Kosmos Bestätigung mit dem Alter stand auf dem Bildschirm – sie
        // darf nicht als Breadcrumb (Widget-Text) aufgezeichnet werden.
        final beforeBreadcrumb = options.beforeBreadcrumb;
        expect(
          beforeBreadcrumb,
          isNotNull,
          reason: 'beforeBreadcrumb ist gesetzt.',
        );
        final klick = Breadcrumb.userInteraction(
          subCategory: 'click',
          data: {'label': KosmoTexte.alterBestaetigt(alter)},
        );
        expect(
          beforeBreadcrumb!(klick, Hint()),
          isNull,
          reason: 'Texte aus der Oberfläche (mit dem Alter) werden verworfen.',
        );
        expect(
          options.enableUserInteractionBreadcrumbs,
          isFalse,
          reason: 'Widget-Beschriftungen entstehen gar nicht erst als Breadcrumb.',
        );
        final navigation = Breadcrumb(
          category: 'navigation',
          type: 'navigation',
          data: {'from': '/altersabfrage', 'to': '/welt'},
        );
        expect(
          beforeBreadcrumb(navigation, Hint()),
          same(navigation),
          reason: 'Die Navigation selbst (ohne Alter) kommt durch.',
        );
        expect(Sentry.isEnabled, isFalse, reason: 'Sentry bleibt im Test aus.');
      },
    );
  });
}
