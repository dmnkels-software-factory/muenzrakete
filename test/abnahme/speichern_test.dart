import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/money/money.dart';
import 'package:muenzrakete/core/services/dateisystem.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/outfit.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/screens/minigames/sparabenteuer/sparabenteuer_werfen.dart';
import 'package:muenzrakete/ui/widgets/character_view.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';

import '../helfer/alters_abfrage.dart';
import 'welten_kit.dart' show NetzFaenger, altstandOhneVersion, altstandVersion1;

/// Regressionssuite Speichern (Issue „Testsuite verschlanken“, AP6).
///
/// Die Abnahmetests zum Speichern, Laden, Neustart und zur Übernahme alter
/// Spielstände liegen seit AP6 in genau dieser einen Datei. Sie fasst fünf
/// frühere Dateien mit zusammen 22 Tests zusammen (welcher frühere Test worauf
/// zeigt, steht in `test/REGRESSION.md`):
/// `speichern_ap1_atomar_mit_sicherung_test` (AK1–AK2: atomares Speichern mit
/// Sicherung und Start aus der Sicherung bei abgeschnittener oder leerer
/// Hauptdatei),
/// `speichern_ap2_serialisiert_test` (AK3–AK4: mindestens 20 schnelle
/// Spielstand-Änderungen ohne `await` bei hakendem Speicher und strikte
/// Serialisierung ohne gleichzeitige Schreibzugriffe),
/// `laden_ap3_robust_und_version_test` (AK5–AK6: robustes Laden bei falschen
/// Feldtypen, ungültiger JSON-Struktur, fehlender oder unbekannter Version),
/// `ap9_rundlauf_und_neustart_test` (AK31–AK32: kompletter Rundlauf nur per
/// Touch ohne Lesekenntnisse und Fortschritt über App-Neustart) und
/// `welten_ap1_alten_spielstand_test` (Welten AP1 AK1–AK3: alten Spielstand
/// ohne Welt-Struktur übernehmen, Weiterspielen und komplett offline).
///
/// Jede aktuelle Funktion hat hier genau einen Regressionstest; ein Test darf
/// mehrere Varianten in einem Ablauf prüfen. Entfallen sind nebenbei gemachte
/// Bildschirmfotos (kein Prüfkriterium; die Golden-Vergleiche liegen seit AP1
/// in `test/ui/goldens_test.dart` und `test/langsam/goldens_langsam_test.dart`)
/// sowie doppelte Durchläufe über dieselben Speicher- und Ladewege.
///
/// Die Abläufe mit Minispielen spielen mit 8 Jahren (Stufe 8–9 nach Annahme
/// A2 des Issues „Sechs neue Welten …“, AP7): Geldstücke, Preise und Sparziel
/// kommen aus der Schwierigkeit des Alters. Gelesen wird, was auf dem
/// Bildschirm steht (Geldstücke, Rest-Zähler); feste Erwartungen an die Beträge
/// einer Runde gibt es hier nicht, damit die Feinjustierung der
/// Balancing-Werte (offener Punkt der Spezifikation) die Speicher-Regression
/// nicht bricht.
///
/// Funktion → Testname (jede Zeile nennt genau einen Test dieser Datei):
///
/// - Atomares Speichern mit Sicherung nach jedem Schritt (Speichern AP1 AK1): Hauptdatei ist gültiges JSON, Zwischendatei ist verschwunden und der vorherige Stand liegt als Sicherung bereit → „Atomares Speichern vom ersten Start bis zur Einzahlung: Nach jedem Speichern liegt der Spielstand vollständig und gültig in der Hauptdatei, die Zwischendatei ist weg und der vorherige Stand liegt als Sicherung bereit“
/// - Abgebrochener Schreibvorgang mit abgeschnittener oder leerer Hauptdatei (Speichern AP1 AK2): App startet aus der Sicherung im Spiel mit dem Fortschritt, nicht in der Charaktererstellung, und speichert beim Weiterspielen wieder sauber → „Abgebrochener Schreibvorgang mit abgeschnittener oder leerer Hauptdatei: Die App startet aus der Sicherung im Spiel mit dem Fortschritt, nicht in der Charaktererstellung, und speichert beim Weiterspielen wieder sauber“
/// - Mindestens 20 schnelle Spielstand-Änderungen ohne await bei hakendem Speicher (Speichern AP2 AK3): Nach dem Neustart liegt der neueste Stand vollständig und gültig in der Hauptdatei → „Mindestens 20 schnelle Spielstand-Änderungen ohne await bei hakendem Speicher: Nach dem Neustart liegt der neueste Stand vollständig und gültig in der Hauptdatei“
/// - Strikte Serialisierung der Schreibvorgänge (Speichern AP2 AK4): Das Protokoll der Dateizugriffe zeigt bei Sparabenteuer-Belohnung und schnellen Bank-Einzahlungen nie zwei Schreibvorgänge zugleich → „Speichervorgänge laufen strikt nacheinander: Das Protokoll der Dateizugriffe zeigt bei Sparabenteuer-Belohnung und schnellen Bank-Einzahlungen nie zwei Schreibvorgänge zugleich“
/// - Robustes Laden bei falschen Feldtypen (Laden AP3 AK5): Einzelne falsche Typen, kaputte Charakter-Merkmale oder alle Felder falsch – die App verlässt den Ladebildschirm, ergänzt Standardwerte und speichert beim Weiterspielen wieder sauber → „Spielstand mit falschen Feldtypen (einzelne Felder, Charakter-Merkmale oder alle Felder): Die App verlässt den Ladebildschirm, ergänzt kaputte Felder mit Standardwerten und speichert beim Weiterspielen wieder sauber“
/// - Robustes Laden bei ungültiger Struktur ohne Sicherung (Laden AP3 AK5): Hauptdatei ist eine JSON-Liste statt Objekt – die App verlässt den Ladebildschirm, startet regulär in der Charaktererstellung und speichert normal → „Hauptdatei ist gültiges JSON, aber kein Spielstand-Objekt (eine Liste) ohne Sicherung: Die App verlässt den Ladebildschirm, startet regulär in der Charaktererstellung und speichert normal“
/// - Laden ohne version-Feld und mit fehlenden Feldern (Laden AP3 AK6): Die App startet mit dem Fortschritt in der Spielwelt, ergänzt fehlende Felder mit Standardwerten und schreibt beim Weiterspielen die aktuelle Version → „Spielstand ohne version-Feld und ohne Sparziel, Feier-Flags und Outfits: Die App startet mit dem Fortschritt in der Spielwelt, ergänzt fehlende Felder mit Standardwerten und schreibt beim Weiterspielen die aktuelle Version“
/// - Laden mit unbekannter Version und unbekanntem Feld (Laden AP3 AK6): Version 99, 0 und Text werden geladen, der Fortschritt kommt an und das Weiterspielen schreibt die Version dieser App → „Spielstand mit unbekannter Version (99, 0 und Text) und unbekanntem Feld: Die App lädt den Stand trotzdem in der Spielwelt und schreibt beim Weiterspielen die Version dieser App“
/// - Kompletter Rundlauf ohne Lesekenntnisse und Fortschritt über Neustart (AP9 AK31–AK32): Charakter erstellen, drei Runden Geldstadt mit Level-Aufstieg, Hut anziehen, in der Bank einzahlen – jede Anleitung wird vorgelesen und der gesamte Fortschritt überlebt den Neustart → „Kompletter Rundlauf nur per Touch ohne Lesekenntnisse mit Level-Aufstieg, Hut und Einzahlung: Jede Anleitung wird vorgelesen und der gesamte Fortschritt überlebt den App-Neustart“
/// - Neustart ohne abgeschlossenes Minispiel (AP9 AK32): Der gestaltete Charakter bleibt erhalten, die Belohnung bleibt aus → „Neustart ohne abgeschlossenes Minispiel: Der gestaltete Charakter bleibt erhalten, die Belohnung bleibt aus“
/// - Alten Spielstand ohne Welt-Struktur übernehmen (Welten AP1 AK1–AK2): Version 1, ohne version-Feld, nur gespart ohne Sterne und fällige Level-Feier werden korrekt auf Welt 1 übernommen und Weiterspielen funktioniert wie bisher → „Alten Spielstand ohne Welt-Struktur übernehmen (Version 1, ohne version-Feld, nur gespart ohne Sterne und fällige Level-Feier): Welt 1 und geschaffte Orte werden korrekt übernommen und Weiterspielen funktioniert wie bisher“
/// - Übernahme und Weiterspielen komplett offline (Welten AP1 AK3): Die App öffnet ohne Konto oder Anmeldung direkt in der Spielwelt, speichert nur lokal und startet ohne einen einzigen Netzwerkzugriff neu → „Übernahme und Weiterspielen ohne Netzwerk: Die App öffnet mit altem Spielstand ohne Konto oder Anmeldung direkt in der Spielwelt, speichert nur lokal und startet ohne einen einzigen Netzwerkzugriff neu“
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(GeldstadtSortieren.rundeZuruecksetzen);

  late Directory geraeteSpeicher;
  late File hauptDatei;
  late File zwischenDatei;
  late File sicherungsDatei;

  setUp(() {
    geraeteSpeicher = Directory.systemTemp.createTempSync(
      'muenzrakete_speichern_suite_',
    );
    File datei(String name) =>
        File('${geraeteSpeicher.path}${Platform.pathSeparator}$name');
    hauptDatei = datei(DateiPersistenz.dateiName);
    zwischenDatei = datei(DateiPersistenz.zwischenDateiName);
    sicherungsDatei = datei(DateiPersistenz.sicherungsDateiName);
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

  String hudText(WidgetTester tester, String schluessel) =>
      tester.widget<Text>(find.byKey(Key(schluessel))).data!;

  Character figurLesen(WidgetTester tester) => tester
      .widget<CharacterView>(find.byKey(const Key('charakter_figur')))
      .character;

  Set<OutfitTeil> figurOutfits(WidgetTester tester) => tester
      .widget<CharacterView>(find.byKey(const Key('charakter_figur')))
      .outfits;

  Character vorschauLesen(WidgetTester tester) => tester
      .widget<CharacterView>(find.byKey(const Key('charakter_vorschau')))
      .character;

  Future<void> ziehe(WidgetTester tester, Finder von, Finder zu) async {
    final start = tester.getCenter(von);
    final ziel = tester.getCenter(zu);
    await tester.dragFrom(start, ziel - start);
  }

  Future<void> warteBis(
    WidgetTester tester,
    bool Function() bereit,
    String grund, {
    Duration frameSchritt = Duration.zero,
    int maxVersuche = 1500,
  }) async {
    for (var versuch = 0; versuch < maxVersuche; versuch++) {
      await tester.pump(frameSchritt);
      if (bereit()) return;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
    }
    fail(grund);
  }

  Future<_SpeicherProtokoll> appOeffnen(
    WidgetTester tester, {
    Duration takt = Duration.zero,
  }) async {
    await tester.pumpWidget(const SizedBox());
    final protokoll = _SpeicherProtokoll(
      const IoDateisystem(),
      geraeteSpeicher,
      takt: takt,
    );
    await tester.runAsync(() async {
      runApp(
        MuenzRaketeApp(
          persistenz: DateiPersistenz(
            verzeichnis: () async => geraeteSpeicher,
            dateisystem: protokoll,
          ),
          sound: FakeSoundService(),
          sprache: FakeSpeechService(),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await warteBis(
      tester,
      () =>
          sichtbar('welt_zurueck_button') ||
          sichtbar('alters_abfrage_screen') ||
          sichtbar('start_button'),
      'Die App hat den Startbildschirm nicht erreicht – der Ladebildschirm '
      'wurde nicht verlassen.',
      frameSchritt: takt > Duration.zero
          ? const Duration(milliseconds: 40)
          : Duration.zero,
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byType(ZustandScope),
      findsOneWidget,
      reason: 'Der Ladebildschirm (ohne ZustandScope) ist verlassen.',
    );
    return protokoll;
  }

  Map<String, Object?> dekodieren(String text, String ort) {
    final Object? daten;
    try {
      daten = jsonDecode(text);
    } on FormatException catch (fehler) {
      fail('$ort ist kein gültiges JSON: $fehler');
    }
    expect(
      daten,
      isA<Map<String, Object?>>(),
      reason: '$ort muss ein JSON-Objekt mit dem Spielstand sein.',
    );
    return daten as Map<String, Object?>;
  }

  const fortschrittFelder = [
    'version',
    'character',
    'taschengeldCent',
    'sparschweinCent',
    'sterne',
    'xp',
  ];

  void pruefeJedesSpeichern(_SpeicherProtokoll protokoll) {
    expect(
      protokoll.speicherungen,
      isNotEmpty,
      reason: 'Es muss mindestens ein Speichervorgang stattgefunden haben.',
    );
    for (var i = 0; i < protokoll.speicherungen.length; i++) {
      final moment = protokoll.speicherungen[i];
      final nr = i + 1;
      expect(
        moment.zwischenDateiDa,
        isFalse,
        reason: 'Nach Speichervorgang #$nr muss die Zwischendatei weg sein.',
      );
      expect(
        moment.haupt,
        isNotNull,
        reason: 'Nach Speichervorgang #$nr muss die Hauptdatei vorhanden sein.',
      );
      final haupt = dekodieren(moment.haupt!, 'Hauptdatei nach #$nr');
      for (final feld in fortschrittFelder) {
        expect(
          haupt,
          contains(feld),
          reason: 'Nach Speichervorgang #$nr fehlt das Feld „$feld“.',
        );
      }
      expect(haupt['version'], isA<int>(), reason: 'Version in #$nr.');
      expect(haupt['character'], isNotNull, reason: 'Charakter in #$nr.');
      if (i > 0) {
        expect(
          moment.sicherung,
          isNotNull,
          reason: 'Ab Speichervorgang #2 muss die Sicherungsdatei da sein.',
        );
        expect(
          moment.sicherung,
          protokoll.speicherungen[i - 1].haupt,
          reason:
              'Nach Speichervorgang #$nr muss die Sicherung exakt der Stand '
              'vorher sein.',
        );
      }
    }
  }

  void pruefeGeschlosseneSpeicherVorgaenge(_SpeicherProtokoll protokoll) {
    const erster = [
      'schreiben+',
      'schreiben-',
      'umbenennen+',
      'umbenennen-',
    ];
    const folgender = [
      'schreiben+',
      'schreiben-',
      'kopieren+',
      'kopieren-',
      'umbenennen+',
      'umbenennen-',
    ];
    final bloecke = <List<String>>[];
    for (final eintrag in protokoll.ablauf) {
      if (eintrag == 'schreiben+' || bloecke.isEmpty) {
        bloecke.add([eintrag]);
      } else {
        bloecke.last.add(eintrag);
      }
    }
    expect(
      bloecke,
      isNotEmpty,
      reason: 'Das Protokoll muss Speichervorgänge enthalten.',
    );
    for (final (i, block) in bloecke.indexed) {
      expect(
        block,
        i == 0 ? equals(erster) : equals(folgender),
        reason:
            'Speichervorgang ${i + 1} muss ein geschlossener Block sein '
            '(Zwischendatei schreiben → Sicherung kopieren → umbenennen).',
      );
    }
    expect(
      bloecke,
      hasLength(protokoll.schreibAufrufe),
      reason: 'Jeder Speichervorgang hat genau einmal geschrieben.',
    );
  }

  Map<String, Object?> letzterHaupt(_SpeicherProtokoll protokoll) =>
      dekodieren(protokoll.speicherungen.last.haupt!, 'Letzte Hauptdatei');

  Future<void> altersAbfrageBeantworten(
    WidgetTester tester,
    _SpeicherProtokoll protokoll,
  ) async {
    expect(
      find.byKey(const Key('alters_abfrage_screen')),
      findsOneWidget,
      reason: 'Ohne gültiges Alter fragt die App einmalig danach.',
    );
    final vorher = protokoll.speicherungen.length;
    await alterBeantworten(tester, 7);
    await warteBis(
      tester,
      () =>
          protokoll.speicherungen.length > vorher &&
          !protokoll.offen &&
          sichtbar('welt_zurueck_button'),
      'Nach der Altersabfrage wurden Spielwelt und Speicherung nicht erreicht.',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  void geraeteSpeicherLeeren() {
    for (final datei in [hauptDatei, zwischenDatei, sicherungsDatei]) {
      if (datei.existsSync()) datei.deleteSync();
    }
  }

  Future<Character> charakterGestalten(
    WidgetTester tester,
    _SpeicherProtokoll protokoll, {
    Duration frameSchritt = Duration.zero,
  }) async {
    expect(
      find.byKey(const Key('charakter_vorschau')),
      findsOneWidget,
      reason: 'Ohne Spielstand beginnt die App in der Charaktererstellung.',
    );
    await tester.tap(find.byKey(const Key('frisur_chip_locken')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('gesicht_chip_eckig')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('haarfarbe_3')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('anzugfarbe_1')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    final entwurf = vorschauLesen(tester);

    final vorher = protokoll.speicherungen.length;
    await tester.tap(find.byKey(const Key('start_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    // Mit 8 Jahren (Stufe 8–9 nach Annahme A2): Das Sparabenteuer spielt die
    // Runde der mittleren Stufe (`SparAbenteuerWerfen.rundenZielCent`), und
    // die Uhr steht ab 8 Jahren neben den Minispielen.
    await alterBeantworten(tester, 8);
    await warteBis(
      tester,
      () => protokoll.speicherungen.length >= vorher + 2 && !protokoll.offen,
      'Alterswahl und Charakter-Bestätigung wurden nicht gespeichert.',
      frameSchritt: frameSchritt,
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('welt_zurueck_button')),
      findsOneWidget,
      reason: 'Nach der Charaktererstellung öffnet sich die Spielwelt.',
    );
    return entwurf;
  }

  List<int> geldstueckeSammeln(WidgetTester tester) {
    const moegliche = [1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000];
    return [
      for (final cent in moegliche)
        if (find.byKey(Key('geldstueck_$cent')).evaluate().isNotEmpty) cent,
    ];
  }

  Future<void> geldstadtRundeSpielen(
    WidgetTester tester,
    _SpeicherProtokoll protokoll, {
    int? erwartetSpeicherungen,
  }) async {
    final vorher = protokoll.speicherungen.length;
    await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(
      find.byKey(Key('spiel_karte_${GeldstadtSortieren.idWert}')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    final stuecke = geldstueckeSammeln(tester);
    for (final cent in stuecke) {
      await ziehe(
        tester,
        find.byKey(Key('geldstueck_$cent')),
        find.byKey(Key('kiste_$cent')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    }
    final sortiert = [...stuecke]..sort();
    for (final (platz, cent) in sortiert.indexed) {
      await ziehe(
        tester,
        find.byKey(Key('geldstueck_$cent')),
        find.byKey(Key('fach_$platz')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    }

    final ziel = erwartetSpeicherungen ?? (vorher + 1);
    await warteBis(
      tester,
      () => protokoll.speicherungen.length >= ziel && !protokoll.offen,
      'Die Geldstadt-Belohnung wurde nicht gespeichert.',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('belohnung')),
      findsOneWidget,
      reason: 'Nach der Runde erscheint der Belohnungs-Dialog.',
    );
    await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('ort_zurueck_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  Future<void> einzahlen(
    WidgetTester tester,
    _SpeicherProtokoll protokoll,
    int cent, {
    required int erwartetSpeicherungen,
    String? erwarteterBankText,
  }) async {
    await tester.tap(find.byKey(const Key('ort_karte_bank')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await ziehe(
      tester,
      find.byKey(Key('geldsack_$cent')),
      find.byKey(const Key('sparschwein_einzahlen')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await warteBis(
      tester,
      () =>
          protokoll.speicherungen.length >= erwartetSpeicherungen &&
          !protokoll.offen,
      'Die Bank-Einzahlung wurde nicht gespeichert.',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    if (erwarteterBankText != null) {
      expect(
        find.text(erwarteterBankText),
        findsOneWidget,
        reason: 'Die Bank zeigt denselben Kontostand, der gespeichert ist.',
      );
    }
    await tester.tap(find.byKey(const Key('ort_zurueck_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Der Betrag eines Rest-Zählers mit dem Schlüssel [schluessel] („noch
  /// 2,80 €“) in Cent; `null` ohne Betrag im Text.
  int? restCent(WidgetTester tester, String schluessel) {
    final text = tester.widget<Text>(find.byKey(Key(schluessel))).data;
    final treffer = RegExp(r'(\d+)(?:,(\d{2}))?\s*€').firstMatch(text ?? '');
    if (treffer == null) return null;
    return int.parse(treffer.group(1)!) * 100 +
        (treffer.group(2) == null ? 0 : int.parse(treffer.group(2)!));
  }

  /// Spielt eine Sparabenteuer-Runde fehlerfrei – wie ein Kind, das nur den
  /// Bildschirm liest (Issue „Sechs neue Welten …“, AP7: Ziel und Münzen der
  /// Runde kommen aus der Schwierigkeit des Alters, A2): so lange die kleinste
  /// Münze, die in den offenen Rest passt, ins Sparschwein ziehen, bis die
  /// Belohnung steht. Die Ablenk-Münze über dem Ziel wird nie geworfen. Welche
  /// Beträge die Runde hat, erwartet dieser Schritt nicht.
  Future<void> sparabenteuerRundeSpielen(
    WidgetTester tester, {
    required bool nochmal,
  }) async {
    for (var wurf = 0; wurf < 30 && !sichtbar('belohnung'); wurf++) {
      final rest = restCent(tester, 'sparziel_rest') ?? 0;
      if (rest <= 0) break;
      final muenzen = geldstueckeSammeln(tester);
      final passt = muenzen.where((cent) => cent <= rest);
      expect(
        passt,
        isNotEmpty,
        reason:
            'Für den offenen Rest ($rest Cent) passt eine Münze '
            '($muenzen) ins Sparschwein.',
      );
      await ziehe(
        tester,
        find.byKey(Key('geldstueck_${passt.first}')),
        find.byKey(const Key('sparschwein_einzahlen')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    }
    expect(
      find.byKey(const Key('belohnung')),
      findsOneWidget,
      reason: 'Das Sparabenteuer endet mit dem Belohnungs-Dialog.',
    );
    await tester.tap(
      find.byKey(
        Key(nochmal ? 'belohnung_nochmal_button' : 'belohnung_weiter_button'),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  void hauptdateiSchreiben(Object daten) {
    hauptDatei.writeAsStringSync(jsonEncode(daten));
  }

  const kinderCharakter = Character(
    frisur: Frisur.locken,
    gesichtsform: Gesichtsform.eckig,
  );

  Map<String, Object?> fortschrittWelt1({int geldstadtSterne = 1}) => {
    WeltId.welt1.name: {
      Welt1Orte.geldstadt: {'geschafft': true, 'sterne': geldstadtSterne},
      Welt1Orte.einkaufsladen: {'geschafft': true, 'sterne': 1},
      Welt1Orte.bank: {'geschafft': true, 'sterne': 1},
    },
  };

  group('AP1 – Atomar speichern und Sicherung (AK1–AK2)', () {
    testWidgets(
      'Atomares Speichern vom ersten Start bis zur Einzahlung: Nach jedem Speichern liegt der Spielstand vollständig und gültig in der Hauptdatei, die Zwischendatei ist weg und der vorherige Stand liegt als Sicherung bereit',
      (tester) async {
        alsFireHd10(tester);

        final protokoll = await appOeffnen(tester);
        expect(
          hauptDatei.existsSync(),
          isFalse,
          reason: 'Vor dem ersten Speichern gibt es keine Hauptdatei.',
        );

        final charakter = await charakterGestalten(tester, protokoll);
        expect(
          protokoll.speicherungen,
          hasLength(2),
          reason: 'Alterswahl und Charakter-Bestätigung speichern zweimal.',
        );
        final haupt1 = letzterHaupt(protokoll);
        expect(haupt1['taschengeldCent'], 200);
        expect(haupt1['sterne'], 0);
        expect(zwischenDatei.existsSync(), isFalse);
        expect(hudText(tester, 'hud_geld_text'), '2,00 €');

        await geldstadtRundeSpielen(
          tester,
          protokoll,
          erwartetSpeicherungen: 3,
        );
        final haupt2 = letzterHaupt(protokoll);
        expect(haupt2['sterne'], 3);
        expect(haupt2['taschengeldCent'], 250);
        expect(sicherungsDatei.existsSync(), isTrue);
        expect(
          dekodieren(sicherungsDatei.readAsStringSync(), 'Sicherungsdatei'),
          haupt1,
          reason: 'Die Sicherung ist der Stand vor der Geldstadt-Runde.',
        );

        await einzahlen(
          tester,
          protokoll,
          200,
          erwartetSpeicherungen: 4,
          erwarteterBankText: '2,00 € / 5,00 €',
        );
        final haupt3 = letzterHaupt(protokoll);
        expect(haupt3['taschengeldCent'], 50);
        expect(haupt3['sparschweinCent'], 200);
        expect(
          dekodieren(sicherungsDatei.readAsStringSync(), 'Sicherungsdatei'),
          haupt2,
          reason: 'Die Sicherung ist der Stand vor der Einzahlung.',
        );

        pruefeJedesSpeichern(protokoll);

        // Neustart bestätigt den Stand aus der Hauptdatei.
        await appOeffnen(tester);
        expect(figurLesen(tester), charakter);
        expect(hudText(tester, 'hud_sterne_zahl'), '3');
        expect(
          hudText(tester, 'hud_xp_text'),
          '${GeldstadtSortieren.belohnungXp}/100 XP',
        );
        expect(hudText(tester, 'hud_geld_text'), '0,50 €');
      },
    );

    testWidgets(
      'Abgebrochener Schreibvorgang mit abgeschnittener oder leerer Hauptdatei: Die App startet aus der Sicherung im Spiel mit dem Fortschritt, nicht in der Charaktererstellung, und speichert beim Weiterspielen wieder sauber',
      (tester) async {
        alsFireHd10(tester);

        final protokoll1 = await appOeffnen(tester);
        final charakter = await charakterGestalten(tester, protokoll1);
        await geldstadtRundeSpielen(
          tester,
          protokoll1,
          erwartetSpeicherungen: 3,
        );
        await einzahlen(tester, protokoll1, 200, erwartetSpeicherungen: 4);

        final sicherungVorAbsturz = sicherungsDatei.readAsStringSync();
        expect(
          dekodieren(sicherungVorAbsturz, 'Sicherung')['taschengeldCent'],
          250,
          reason: 'Vorab: Die Sicherung hält den Stand vor der Einzahlung.',
        );

        // Fall 1: Hauptdatei mitten im JSON abgeschnitten + halbe Zwischendatei.
        final original = hauptDatei.readAsStringSync();
        hauptDatei.writeAsStringSync(original.substring(0, original.length ~/ 2));
        zwischenDatei.writeAsStringSync('{"version":1,"taschengeld');

        await appOeffnen(tester);
        expect(find.byKey(const Key('charakter_vorschau')), findsNothing);
        expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
        expect(figurLesen(tester), charakter);
        expect(hudText(tester, 'hud_sterne_zahl'), '3');
        expect(hudText(tester, 'hud_geld_text'), '2,50 €');

        // Fall 2: Hauptdatei komplett leer + leere Zwischendatei.
        hauptDatei.writeAsStringSync('');
        zwischenDatei.writeAsStringSync('');

        final protokoll2 = await appOeffnen(tester);
        expect(find.byKey(const Key('charakter_vorschau')), findsNothing);
        expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
        expect(figurLesen(tester), charakter);
        expect(hudText(tester, 'hud_geld_text'), '2,50 €');

        // Weiterspielen: erneute Einzahlung speichert wieder sauber.
        await einzahlen(
          tester,
          protokoll2,
          200,
          erwartetSpeicherungen: 1,
          erwarteterBankText: '2,00 € / 5,00 €',
        );
        pruefeJedesSpeichern(protokoll2);
        expect(letzterHaupt(protokoll2)['sparschweinCent'], 200);
        expect(zwischenDatei.existsSync(), isFalse);
        expect(
          dekodieren(sicherungsDatei.readAsStringSync(), 'Sicherungsdatei'),
          dekodieren(sicherungVorAbsturz, 'Sicherungsdatei vor dem Absturz'),
          reason:
              'Die kaputte Hauptdatei verdrängt den letzten guten Stand '
              'nicht aus der Sicherung.',
        );

        // Erneuter Neustart bestätigt den wiederhergestellten und weitergespielten Stand.
        await appOeffnen(tester);
        expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
        expect(hudText(tester, 'hud_sterne_zahl'), '3');
        expect(hudText(tester, 'hud_geld_text'), '0,50 €');
        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.text('2,00 € / 5,00 €'),
          findsOneWidget,
          reason: 'Die erneute Einzahlung nach der Wiederherstellung überlebt den Neustart.',
        );
      },
    );
  });

  group('AP2 – Speichern serialisieren (AK3–AK4)', () {
    testWidgets(
      'Mindestens 20 schnelle Spielstand-Änderungen ohne await bei hakendem Speicher: Nach dem Neustart liegt der neueste Stand vollständig und gültig in der Hauptdatei',
      (tester) async {
        alsFireHd10(tester);

        final protokoll = await appOeffnen(
          tester,
          takt: const Duration(milliseconds: 20),
        );
        final charakter = await charakterGestalten(
          tester,
          protokoll,
          frameSchritt: const Duration(milliseconds: 40),
        );
        final speicherungenNachStart = protokoll.speicherungen.length;

        // Speicher hakt: Alle folgenden 23 Speichervorgänge stauen sich.
        protokoll.anhalten();

        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('bank_minigame_karte')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // 9 Runden Sparabenteuer × 2 Speicherungen (Einzahlen + Belohnung) = 18.
        for (var runde = 0; runde < 9; runde++) {
          await sparabenteuerRundeSpielen(tester, nochmal: runde < 8);
        }

        // Sparziel-Feier schließen (+1 Speicherung = 19).
        if (sichtbar('sparziel_feier_weiter')) {
          await tester.tap(find.byKey(const Key('sparziel_feier_weiter')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
        }

        // In der Bank 4 schnelle Einzahlungen direkt hintereinander = 23 total.
        for (final cent in [200, 200, 50, 20]) {
          await ziehe(
            tester,
            find.byKey(Key('geldsack_$cent')).first,
            find.byKey(const Key('sparschwein_einzahlen')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
        }

        // Speicher freigeben und auf alle 23 Schreibvorgänge warten.
        protokoll.fortsetzen();
        await warteBis(
          tester,
          () =>
              protokoll.speicherungen.length >= speicherungenNachStart + 23 &&
              !protokoll.offen,
          'Nicht alle 23 aufgestauten Speichervorgänge wurden abgeschlossen.',
          frameSchritt: const Duration(milliseconds: 40),
          maxVersuche: 3000,
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(
          protokoll.maxGleichzeitig,
          1,
          reason: 'Auch bei 23 aufgestauten Vorgängen läuft immer nur einer.',
        );
        pruefeJedesSpeichern(protokoll);

        // Hauptdatei hält den allerneuesten Stand (9 Runden + Feier + 4
        // Einzahlungen): das Spielgeld der neun Runden (Runden-Ziel der
        // Stufe, `rundenZielCent`) plus die 4,70 € aus dem Geldsack.
        final haupt = dekodieren(hauptDatei.readAsStringSync(), 'Hauptdatei');
        final imSchwein = 9 * SparAbenteuerWerfen.rundenZielCent + 470;
        expect(haupt['sterne'], 27);
        expect(haupt['xp'], 9 * SparAbenteuerWerfen.belohnungXp);
        expect(haupt['taschengeldCent'], 0);
        expect(
          haupt['sparschweinCent'],
          imSchwein,
          reason:
              'Neun Runden à ${Geld.anzeigen(SparAbenteuerWerfen.rundenZielCent)} '
              'plus 4,70 € Einzahlungen liegen im Sparschwein.',
        );
        expect(haupt['sparzielUngefeiert'], isFalse);
        expect(haupt['levelAufstiegAusstehend'], isTrue);
        expect(haupt['character'], charakter.toJson());
        expect(zwischenDatei.existsSync(), isFalse);

        // Neustart liest den neuesten Stand aus der Hauptdatei.
        final protokollNeu = await appOeffnen(tester);
        expect(figurLesen(tester), charakter);
        expect(
          hudText(tester, 'hud_sterne_zahl'),
          '27',
          reason: '9 Runden Sparabenteuer × 3 Sterne = 27 Sterne.',
        );
        expect(hudText(tester, 'hud_level_zahl'), 'Level 4');
        expect(hudText(tester, 'hud_xp_text'), '60/100 XP');
        expect(
          hudText(tester, 'hud_geld_text'),
          '0,00 €',
          reason: 'Die vier schnellen Einzahlungen nach Runde 9 sind im neuesten Stand.',
        );
        expect(
          find.byKey(const Key('levelup_feier')),
          findsOneWidget,
          reason: 'Die offene Level-Feier kommt aus der Hauptdatei.',
        );
        await tester.tap(find.byKey(const Key('levelup_weiter')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await warteBis(
          tester,
          () => protokollNeu.speicherungen.isNotEmpty && !protokollNeu.offen,
          'Die Bestätigung der Level-Feier wurde nicht gespeichert.',
        );
        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        // Issue „Sparziel bleibt nach der Feier bei 5 €“ (AP1): Die oben
        // bestätigte Feier hat das Ziel in 5,00-€-Schritten über den damaligen
        // Stand (9 Runden) angehoben – die vier Einzahlungen danach bleiben
        // darunter. Das angehobene Ziel kommt aus der Hauptdatei.
        final zielNachFeier = sparzielNachFeier(
          9 * SparAbenteuerWerfen.rundenZielCent,
        );
        expect(
          haupt['sparzielCent'],
          zielNachFeier,
          reason:
              'AP1: Die bestätigte Feier hebt das Ziel über den Stand von '
              '${Geld.anzeigen(9 * SparAbenteuerWerfen.rundenZielCent)}.',
        );
        expect(
          find.text('${Geld.anzeigen(imSchwein)} / ${Geld.anzeigen(zielNachFeier)}'),
          findsOneWidget,
          reason:
              '9 Runden (${Geld.anzeigen(9 * SparAbenteuerWerfen.rundenZielCent)}) '
              'plus 4,70 € Einzahlungen überleben den Neustart – gegen das '
              'angehobene Ziel ${Geld.anzeigen(zielNachFeier)} (AP1).',
        );
        expect(
          find.byKey(const Key('sparziel_feier')),
          findsNothing,
          reason: 'Die bestätigte Sparziel-Feier kommt nach dem Neustart nicht wieder.',
        );
      },
    );

    testWidgets(
      'Speichervorgänge laufen strikt nacheinander: Das Protokoll der Dateizugriffe zeigt bei Sparabenteuer-Belohnung und schnellen Bank-Einzahlungen nie zwei Schreibvorgänge zugleich',
      (tester) async {
        alsFireHd10(tester);

        final protokoll = await appOeffnen(
          tester,
          takt: const Duration(milliseconds: 25),
        );
        await charakterGestalten(
          tester,
          protokoll,
          frameSchritt: const Duration(milliseconds: 40),
        );
        final vorher = protokoll.speicherungen.length;

        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('bank_minigame_karte')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await sparabenteuerRundeSpielen(tester, nochmal: false);

        // Die 2 € zuletzt: Mit ihr ist das Sparziel (5 €) erreicht, danach
        // deckt die Feier den Geldsack ab.
        for (final cent in [20, 10, 200]) {
          await ziehe(
            tester,
            find.byKey(Key('geldsack_$cent')).first,
            find.byKey(const Key('sparschwein_einzahlen')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
        }

        await warteBis(
          tester,
          () => protokoll.speicherungen.length >= vorher + 5 && !protokoll.offen,
          'Die 5 Speichervorgänge wurden nicht abgeschlossen.',
          frameSchritt: const Duration(milliseconds: 40),
        );

        expect(
          protokoll.maxGleichzeitig,
          1,
          reason: 'Nie zwei Schreibzugriffe gleichzeitig.',
        );
        // Jeder geöffnete Zugriff (+) schließt (-), bevor der nächste beginnt.
        for (var i = 0; i < protokoll.ablauf.length; i += 2) {
          final start = protokoll.ablauf[i];
          final ende = protokoll.ablauf[i + 1];
          expect(start.endsWith('+'), isTrue);
          expect(
            ende,
            '${start.substring(0, start.length - 1)}-',
            reason: 'Zugriff $start muss schließen, bevor der nächste startet.',
          );
        }
        pruefeGeschlosseneSpeicherVorgaenge(protokoll);
        pruefeJedesSpeichern(protokoll);

        final haupt = dekodieren(hauptDatei.readAsStringSync(), 'Hauptdatei');
        // Im Schwein: das Spielgeld der Runde (Runden-Ziel der Stufe) plus
        // die 2,30 € aus dem Geldsack (Startgeld 2,00 € + Belohnung 0,30 €).
        final imSchwein = SparAbenteuerWerfen.rundenZielCent + 230;
        expect(haupt['taschengeldCent'], 0);
        expect(
          haupt['sparschweinCent'],
          imSchwein,
          reason: 'Runde (${Geld.anzeigen(SparAbenteuerWerfen.rundenZielCent)}) '
              'plus 2,30 € Einzahlungen liegen im Sparschwein.',
        );

        await appOeffnen(tester);
        expect(hudText(tester, 'hud_sterne_zahl'), '3');
        expect(
          hudText(tester, 'hud_xp_text'),
          '${SparAbenteuerWerfen.belohnungXp}/100 XP',
        );
        expect(hudText(tester, 'hud_geld_text'), '0,00 €');
        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        // Die 2 € haben das Sparziel (5,00 €) erreicht; die Feier wurde vor
        // dem Neustart nicht bestätigt – sie steht deshalb weiter offen.
        expect(
          find.byKey(const Key('sparziel_feier')),
          findsOneWidget,
          reason: 'Die offene Sparziel-Feier überlebt den Neustart.',
        );
        // Issue „Sparziel bleibt nach der Feier bei 5 €“ (AP3, K8): Solange
        // die Feier offen ist, zeigt die Sparziel-Zeile links nie mehr als
        // das Ziel – „5,00 € / 5,00 €“ statt „5,10 € / 5,00 €“. Der echte
        // Stand von 5,10 € steht weiter in der Datei (siehe unten).
        expect(
          find.text('5,00 € / 5,00 €'),
          findsOneWidget,
          reason: 'Runde plus schnelle Einzahlungen überleben den Neustart: '
              'Während der offenen Feier zeigt die Bank links höchstens das '
              'Ziel (K8).',
        );
        expect(
          find.text('${Geld.anzeigen(imSchwein)} / 5,00 €'),
          findsNothing,
          reason: 'K8: Der Stand über dem Ziel steht links nicht, solange '
              'die Feier offen ist.',
        );
        final hauptNachNeustart = dekodieren(
          hauptDatei.readAsStringSync(),
          'Hauptdatei nach dem Neustart',
        );
        expect(
          hauptNachNeustart['sparschweinCent'],
          imSchwein,
          reason: 'Der Stand im Schwein (5,10 €) hat den Neustart überlebt – '
              'nur die Anzeige ist geklemmt.',
        );
        expect(
          hauptNachNeustart['sparzielCent'],
          500,
          reason: 'Das noch ungefeierte Ziel bleibt beim Laden bei 5,00 €.',
        );
        expect(
          hauptNachNeustart['sparzielUngefeiert'],
          isTrue,
          reason: 'Die Feier-Flag überlebt den Neustart.',
        );
      },
    );
  });

  group('AP3 – Robustes Laden und Version (AK5–AK6)', () {
    testWidgets(
      'Spielstand mit falschen Feldtypen (einzelne Felder, Charakter-Merkmale oder alle Felder): Die App verlässt den Ladebildschirm, ergänzt kaputte Felder mit Standardwerten und speichert beim Weiterspielen wieder sauber',
      (tester) async {
        alsFireHd10(tester);

        // Fall 1: Einzelne Felder haben falschen Typ, der Rest bleibt erhalten.
        hauptdateiSchreiben({
          'version': 1,
          'alter': 7,
          'character': kinderCharakter.toJson(),
          'taschengeldCent': 'zwei Euro',
          'sparschweinCent': 150,
          'sterne': 3.5,
          'xp': 'vierzig',
          'outfitFrei': 'zauberhut',
          'levelAufstiegAusstehend': 'ja',
        });

        await appOeffnen(tester);
        expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
        expect(figurLesen(tester), kinderCharakter);
        expect(hudText(tester, 'hud_geld_text'), '2,00 €');
        expect(hudText(tester, 'hud_sterne_zahl'), '0');
        expect(hudText(tester, 'hud_xp_text'), '0/100 XP');
        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.text('1,50 € / 5,00 €'),
          findsOneWidget,
          reason: 'Das unbeschädigte Sparschwein bleibt erhalten.',
        );

        // Fall 2: Charakter-Merkmale teilweise kaputt, Gesicht bleibt.
        geraeteSpeicherLeeren();
        hauptdateiSchreiben({
          'version': 1,
          'alter': 7,
          'character': {
            'frisur': 42,
            'gesichtsform': 'eckig',
            'haarfarbe': 'blond',
          },
          'taschengeldCent': 350,
          'sterne': 4,
          'xp': 60,
        });

        await appOeffnen(tester);
        expect(figurLesen(tester).gesichtsform, Gesichtsform.eckig);
        expect(figurLesen(tester).frisur, const Character().frisur);
        expect(hudText(tester, 'hud_geld_text'), '3,50 €');
        expect(hudText(tester, 'hud_sterne_zahl'), '4');

        // Fall 3: Alle Felder inklusive Charakter kaputt → Standard-Astronaut
        // und Weiterspielen schreibt wieder einen sauberen Stand.
        geraeteSpeicherLeeren();
        hauptdateiSchreiben({
          'version': 'eins',
          'alter': 'sieben',
          'character': 'kein Objekt',
          'taschengeldCent': true,
          'sparschweinCent': [],
          'sterne': {},
          'xp': 'viel',
        });

        final protokoll = await appOeffnen(tester);
        if (sichtbar('alters_abfrage_screen')) {
          await altersAbfrageBeantworten(tester, protokoll);
        }
        expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
        expect(figurLesen(tester), const Character());
        expect(hudText(tester, 'hud_geld_text'), '2,00 €');

        await geldstadtRundeSpielen(tester, protokoll);
        final gespeichert = letzterHaupt(protokoll);
        expect(gespeichert['version'], GameState.aktuelleSpielstandVersion);
        expect(gespeichert['character'], const Character().toJson());
        expect(gespeichert['taschengeldCent'], 250);
        expect(gespeichert['sterne'], 3);
      },
    );

    testWidgets(
      'Hauptdatei ist gültiges JSON, aber kein Spielstand-Objekt (eine Liste) ohne Sicherung: Die App verlässt den Ladebildschirm, startet regulär in der Charaktererstellung und speichert normal',
      (tester) async {
        alsFireHd10(tester);
        hauptdateiSchreiben([1, 2, 3]);

        final protokoll = await appOeffnen(tester);
        expect(
          find.byKey(const Key('charakter_vorschau')),
          findsOneWidget,
          reason: 'Ohne gültiges Objekt startet die Charaktererstellung.',
        );
        await charakterGestalten(tester, protokoll);
        pruefeJedesSpeichern(protokoll);
      },
    );

    testWidgets(
      'Spielstand ohne version-Feld und ohne Sparziel, Feier-Flags und Outfits: Die App startet mit dem Fortschritt in der Spielwelt, ergänzt fehlende Felder mit Standardwerten und schreibt beim Weiterspielen die aktuelle Version',
      (tester) async {
        alsFireHd10(tester);
        hauptdateiSchreiben({
          'alter': 7,
          'character': kinderCharakter.toJson(),
          'taschengeldCent': 250,
          'sparschweinCent': 100,
          'sterne': 3,
          'xp': 40,
        });

        final protokoll = await appOeffnen(tester);
        expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
        expect(figurLesen(tester), kinderCharakter);
        expect(hudText(tester, 'hud_sterne_zahl'), '3');
        expect(hudText(tester, 'hud_geld_text'), '2,50 €');

        await geldstadtRundeSpielen(tester, protokoll);
        final gespeichert = letzterHaupt(protokoll);
        expect(gespeichert['version'], GameState.aktuelleSpielstandVersion);
        expect(gespeichert['sparzielCent'], 500);
        expect(gespeichert['outfitFrei'], isEmpty);
        expect(gespeichert['outfitAngelegt'], isEmpty);
        expect(gespeichert['levelAufstiegAusstehend'], isFalse);
        expect(gespeichert['sparzielUngefeiert'], isFalse);
        expect(gespeichert['sterne'], 6);
      },
    );

    testWidgets(
      'Spielstand mit unbekannter Version (99, 0 und Text) und unbekanntem Feld: Die App lädt den Stand trotzdem in der Spielwelt und schreibt beim Weiterspielen die Version dieser App',
      (tester) async {
        alsFireHd10(tester);

        for (final version in <Object>[99, 0, 'zukunft']) {
          geraeteSpeicherLeeren();
          hauptdateiSchreiben({
            'version': version,
            'alter': 7,
            'unbekanntesFeld': 'bleibt folgenlos',
            'character': kinderCharakter.toJson(),
            'taschengeldCent': 300,
            'sterne': 5,
            'xp': 80,
          });

          final protokoll = await appOeffnen(tester);
          expect(
            find.byKey(const Key('welt_zurueck_button')),
            findsOneWidget,
            reason: 'Version $version startet normal in der Spielwelt.',
          );
          expect(hudText(tester, 'hud_sterne_zahl'), '5');
          expect(hudText(tester, 'hud_geld_text'), '3,00 €');

          if (version == 'zukunft') {
            await geldstadtRundeSpielen(tester, protokoll);
            expect(
              letzterHaupt(protokoll)['version'],
              GameState.aktuelleSpielstandVersion,
              reason: 'Weiterspielen schreibt die aktuelle Version.',
            );
            await appOeffnen(tester);
            expect(hudText(tester, 'hud_sterne_zahl'), '8');
          }
        }
      },
    );
  });

  group('AP9 – Kompletter Rundlauf und Neustart (AK31–AK32)', () {
    testWidgets(
      'Kompletter Rundlauf nur per Touch ohne Lesekenntnisse mit Level-Aufstieg, Hut und Einzahlung: Jede Anleitung wird vorgelesen und der gesamte Fortschritt überlebt den App-Neustart',
      (tester) async {
        alsFireHd10(tester);

        final persistenz = InMemoryPersistence();
        final sound = FakeSoundService();
        final sprache = FakeSpeechService();

        await tester.pumpWidget(
          MuenzRaketeApp(
            key: const ValueKey('sitzung_1'),
            persistenz: persistenz,
            sound: sound,
            sprache: sprache,
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // 1. Charakter gestalten.
        await tester.tap(find.byKey(const Key('frisur_chip_locken')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('anzugfarbe_1')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        final charakter = vorschauLesen(tester);
        await tester.tap(find.byKey(const Key('start_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await alterBeantworten(tester, 7);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // 2. Drei Runden Geldstadt → Level 2 (120 XP) + Zauberhut frei.
        await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(
          find.byKey(Key('spiel_karte_${GeldstadtSortieren.idWert}')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(
          find.byKey(const Key('anleitung_demo')),
          findsOneWidget,
          reason: 'Die Anleitung steht als Bild-Demo neben Kosmo.',
        );
        expect(
          sprache.hatGesprochen(KosmoTexte.geldstadtZuordnen),
          isTrue,
          reason: 'Kosmo liest Anleitungen ohne Lesekenntnisse vor.',
        );

        for (var runde = 0; runde < 3; runde++) {
          final stuecke = geldstueckeSammeln(tester);
          for (final cent in stuecke) {
            await ziehe(
              tester,
              find.byKey(Key('geldstueck_$cent')),
              find.byKey(Key('kiste_$cent')),
            );
            await tester.pumpAndSettle(const Duration(milliseconds: 400));
          }
          if (runde == 0) {
            expect(
              sprache.hatGesprochen(KosmoTexte.geldstadtSortieren),
              isTrue,
              reason: 'Auch die zweite Phase erklärt Kosmo beim Vorlesen.',
            );
          }
          final sortiert = [...stuecke]..sort();
          for (final (platz, cent) in sortiert.indexed) {
            await ziehe(
              tester,
              find.byKey(Key('geldstueck_$cent')),
              find.byKey(Key('fach_$platz')),
            );
            await tester.pumpAndSettle(const Duration(milliseconds: 400));
          }
          if (runde == 0) {
            expect(
              sound.hatGespielt(SoundEffekt.erfolg),
              isTrue,
              reason: 'Zur Belohnung spielt der Erfolgs-Jingle.',
            );
            expect(
              sprache.hatGesprochen(KosmoTexte.belohnung),
              isTrue,
              reason: 'Kosmo lobt auch vorgelesen.',
            );
          }
          await tester.tap(
            find.byKey(
              Key(
                runde < 2
                    ? 'belohnung_nochmal_button'
                    : 'belohnung_weiter_button',
              ),
            ),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
        }

        await tester.tap(find.byKey(const Key('ort_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // Level-Feier bestätigen.
        if (sichtbar('levelup_weiter')) {
          await tester.tap(find.byKey(const Key('levelup_weiter')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
        }

        // 3. Zauberhut in der Garderobe anziehen.
        await tester.tap(find.byKey(const Key('charakter_ankleiden_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('outfit_karte_hut')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('outfit_angelegt_hut')), findsOneWidget);
        await tester.tap(find.byKey(const Key('ankleide_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // 4. In der Bank 2,00 € einzahlen.
        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await ziehe(
          tester,
          find.byKey(const Key('geldsack_200')),
          find.byKey(const Key('sparschwein_einzahlen')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('ort_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // 5. App-Neustart mit derselben Persistenz: Alles bleibt erhalten.
        await tester.pumpWidget(
          MuenzRaketeApp(
            key: const ValueKey('sitzung_2'),
            persistenz: persistenz,
            sound: FakeSoundService(),
            sprache: FakeSpeechService(),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(figurLesen(tester), charakter);
        expect(
          figurOutfits(tester),
          contains(OutfitTeil.hut),
          reason: 'Der angezogene Zauberhut überlebt den App-Neustart.',
        );
        expect(hudText(tester, 'hud_sterne_zahl'), '9');
        expect(hudText(tester, 'hud_level_zahl'), 'Level 2');
        expect(hudText(tester, 'hud_xp_text'), '20/100 XP');
        expect(hudText(tester, 'hud_geld_text'), '1,50 €');

        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.text('2,00 € / 5,00 €'), findsOneWidget);
      },
    );

    testWidgets(
      'Neustart ohne abgeschlossenes Minispiel: Der gestaltete Charakter bleibt erhalten, die Belohnung bleibt aus',
      (tester) async {
        alsFireHd10(tester);
        final persistenz = InMemoryPersistence();

        await tester.pumpWidget(
          MuenzRaketeApp(
            key: const ValueKey('sitzung_1'),
            persistenz: persistenz,
            sound: FakeSoundService(),
            sprache: FakeSpeechService(),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        await tester.tap(find.byKey(const Key('frisur_chip_locken')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        final charakter = vorschauLesen(tester);
        await tester.tap(find.byKey(const Key('start_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await alterBeantworten(tester, 7);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // Minispiel starten, nur ein Stück ziehen, dann ohne Abschluss neu starten.
        await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(
          find.byKey(Key('spiel_karte_${GeldstadtSortieren.idWert}')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        final erstes = geldstueckeSammeln(tester).first;
        await ziehe(
          tester,
          find.byKey(Key('geldstueck_$erstes')),
          find.byKey(Key('kiste_$erstes')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // Neustart mitten im Minispiel.
        await tester.pumpWidget(
          MuenzRaketeApp(
            key: const ValueKey('sitzung_2'),
            persistenz: persistenz,
            sound: FakeSoundService(),
            sprache: FakeSpeechService(),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(
          find.byKey(Key('spiel_screen_${GeldstadtSortieren.idWert}')),
          findsNothing,
          reason: 'Nach dem Neustart öffnet sich frisch die Spielwelt.',
        );
        expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
        expect(figurLesen(tester), charakter);
        expect(hudText(tester, 'hud_sterne_zahl'), '0');
        expect(hudText(tester, 'hud_xp_text'), '0/100 XP');
        expect(hudText(tester, 'hud_geld_text'), '2,00 €');
      },
    );
  });

  group('Welten AP1 – Alten Spielstand übernehmen (AK1–AK3)', () {
    testWidgets(
      'Alten Spielstand ohne Welt-Struktur übernehmen (Version 1, ohne version-Feld, nur gespart ohne Sterne und fällige Level-Feier): Welt 1 und geschaffte Orte werden korrekt übernommen und Weiterspielen funktioniert wie bisher',
      (tester) async {
        alsFireHd10(tester);

        // Fall 1: Version 1 mit 5 Sternen und angezogenem Hut → Welt 1 geschafft.
        geraeteSpeicherLeeren();
        hauptdateiSchreiben(
          altstandVersion1(
            charakter: kinderCharakter,
            outfitAngelegt: ['hut'],
          ),
        );
        final protokoll1 = await appOeffnen(tester);
        await altersAbfrageBeantworten(tester, protokoll1);
        expect(figurLesen(tester), kinderCharakter);
        expect(figurOutfits(tester), contains(OutfitTeil.hut));
        expect(hudText(tester, 'hud_sterne_zahl'), '5');
        await geldstadtRundeSpielen(tester, protokoll1);
        final gespeichert1 = letzterHaupt(protokoll1);
        expect(gespeichert1['version'], GameState.aktuelleSpielstandVersion);
        expect(gespeichert1['outfitAngelegt'], ['hut']);
        expect(
          gespeichert1['fortschritt'],
          fortschrittWelt1(geldstadtSterne: 3),
          reason: 'Version 1 wird als Welt 1 mit geschafften Orten übernommen.',
        );

        // Fall 2: Ganz alter Stand ohne version-Feld.
        geraeteSpeicherLeeren();
        hauptdateiSchreiben(altstandOhneVersion(charakter: kinderCharakter));
        final protokoll2 = await appOeffnen(tester);
        await altersAbfrageBeantworten(tester, protokoll2);
        expect(hudText(tester, 'hud_sterne_zahl'), '3');
        await geldstadtRundeSpielen(tester, protokoll2);
        final gespeichert2 = letzterHaupt(protokoll2);
        expect(gespeichert2['version'], GameState.aktuelleSpielstandVersion);
        expect(gespeichert2['sparzielCent'], 500);
        expect(
          gespeichert2['fortschritt'],
          fortschrittWelt1(geldstadtSterne: 3),
        );

        // Fall 3: Nur gespart ohne Sterne/XP → kein Ort als geschafft.
        geraeteSpeicherLeeren();
        hauptdateiSchreiben(
          altstandVersion1(
            charakter: kinderCharakter,
            sterne: 0,
            xp: 0,
            sparschweinCent: 200,
          ),
        );
        final protokoll3 = await appOeffnen(tester);
        await altersAbfrageBeantworten(tester, protokoll3);
        final gespeichert3 = letzterHaupt(protokoll3);
        expect(gespeichert3['sparschweinCent'], 200);
        expect(
          gespeichert3['fortschritt'],
          isEmpty,
          reason: 'Ohne Sterne/XP gilt kein Ort als geschafft.',
        );

        // Fall 4: Fällige Level-Feier im Altstand wird gezeigt, gespeichert und
        // kommt nach einem Neustart nicht wieder.
        geraeteSpeicherLeeren();
        hauptdateiSchreiben(
          altstandVersion1(
            charakter: kinderCharakter,
            levelAufstiegAusstehend: true,
          ),
        );
        final protokoll4 = await appOeffnen(tester);
        await altersAbfrageBeantworten(tester, protokoll4);
        expect(
          find.byKey(const Key('levelup_weiter')),
          findsOneWidget,
          reason: 'Die fällige Level-Feier erscheint nach der Übernahme.',
        );
        final vorQuittieren = protokoll4.speicherungen.length;
        await tester.tap(find.byKey(const Key('levelup_weiter')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await warteBis(
          tester,
          () =>
              protokoll4.speicherungen.length > vorQuittieren &&
              !protokoll4.offen,
          'Quittieren der Level-Feier wurde nicht gespeichert.',
        );
        final gespeichert4 = letzterHaupt(protokoll4);
        expect(gespeichert4['levelAufstiegAusstehend'], isFalse);
        expect(gespeichert4['fortschritt'], fortschrittWelt1());

        await appOeffnen(tester);
        expect(
          find.byKey(const Key('levelup_feier')),
          findsNothing,
          reason: 'Die bestätigte Level-Feier kommt nach dem Neustart nicht wieder.',
        );
      },
    );

    testWidgets(
      'Übernahme und Weiterspielen ohne Netzwerk: Die App öffnet mit altem Spielstand ohne Konto oder Anmeldung direkt in der Spielwelt, speichert nur lokal und startet ohne einen einzigen Netzwerkzugriff neu',
      (tester) async {
        alsFireHd10(tester);
        final netz = NetzFaenger();
        final vorherHttp = HttpOverrides.current;
        HttpOverrides.global = netz;
        addTearDown(() => HttpOverrides.global = vorherHttp);

        hauptdateiSchreiben(altstandVersion1(charakter: kinderCharakter));
        final protokoll = await appOeffnen(tester);
        expect(find.byType(TextField), findsNothing);
        await altersAbfrageBeantworten(tester, protokoll);
        expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
        expect(find.byType(TextField), findsNothing);

        await geldstadtRundeSpielen(tester, protokoll);
        expect(
          letzterHaupt(protokoll)['fortschritt'],
          fortschrittWelt1(geldstadtSterne: 3),
        );

        const spielstandDateien = {
          DateiPersistenz.dateiName,
          DateiPersistenz.sicherungsDateiName,
          DateiPersistenz.zwischenDateiName,
        };
        final dateien = geraeteSpeicher
            .listSync()
            .map((e) => e.path.split(Platform.pathSeparator).last)
            .toSet();
        expect(dateien, isNotEmpty);
        expect(dateien, everyElement(isIn(spielstandDateien)));

        await appOeffnen(tester);
        expect(figurLesen(tester), kinderCharakter);
        expect(hudText(tester, 'hud_sterne_zahl'), '8');
        expect(
          netz.versuche,
          0,
          reason: 'Kein einziger Netzwerkzugriff bei Übernahme und Neustart.',
        );
      },
    );
  });
}

/// Das Sparziel nach einer Feier (Issue „Sparziel bleibt nach der Feier bei
/// 5 €“, AP1): das kleinste Vielfache von 5,00 € (500 Cent), das **strikt
/// über** [stand] liegt – ein exakter Treffer hebt ebenfalls an. So steht
/// es nach „Juhu!“ in der Spielstanddatei und in der Bank-Anzeige.
int sparzielNachFeier(int stand) => (stand ~/ 500 + 1) * 500;

class _SpeicherMoment {
  const _SpeicherMoment({
    required this.zwischenDateiDa,
    required this.haupt,
    required this.sicherung,
  });

  final bool zwischenDateiDa;
  final String? haupt;
  final String? sicherung;
}

class _SpeicherProtokoll implements DateisystemPort {
  _SpeicherProtokoll(
    this._inner,
    this._verzeichnis, {
    this.takt = Duration.zero,
  });

  final DateisystemPort _inner;
  final Directory _verzeichnis;
  final Duration takt;

  int _aktiv = 0;
  int maxGleichzeitig = 0;
  int schreibAufrufe = 0;
  final List<String> ablauf = <String>[];
  final List<_SpeicherMoment> speicherungen = <_SpeicherMoment>[];

  Completer<void>? _pause;

  bool get offen => _aktiv > 0;

  void anhalten() {
    assert(_pause == null, 'Der Speicher ist bereits angehalten.');
    _pause = Completer<void>();
  }

  void fortsetzen() {
    final pause = _pause;
    _pause = null;
    pause?.complete();
  }

  String _pfad(String name) =>
      '${_verzeichnis.path}${Platform.pathSeparator}$name';

  static String? _inhalt(File datei) =>
      datei.existsSync() ? datei.readAsStringSync() : null;

  Future<T> _schreibzugriff<T>(
    String name,
    Future<T> Function() zugriff,
  ) async {
    _aktiv++;
    ablauf.add('$name+');
    if (_aktiv > maxGleichzeitig) maxGleichzeitig = _aktiv;
    try {
      if (takt > Duration.zero) {
        await Future<void>.delayed(takt);
      }
      await _pause?.future;
      return await zugriff();
    } finally {
      _aktiv--;
      ablauf.add('$name-');
    }
  }

  @override
  Future<bool> existiert(String pfad) => _inner.existiert(pfad);

  @override
  Future<String> lesen(String pfad) => _inner.lesen(pfad);

  @override
  Future<void> schreiben(String pfad, String inhalt) {
    schreibAufrufe++;
    return _schreibzugriff('schreiben', () => _inner.schreiben(pfad, inhalt));
  }

  @override
  Future<void> kopieren(String quelle, String ziel) =>
      _schreibzugriff('kopieren', () => _inner.kopieren(quelle, ziel));

  @override
  Future<void> umbenennen(String quelle, String ziel) async {
    await _schreibzugriff('umbenennen', () => _inner.umbenennen(quelle, ziel));
    if (ziel == _pfad(DateiPersistenz.dateiName)) {
      speicherungen.add(
        _SpeicherMoment(
          zwischenDateiDa: File(
            _pfad(DateiPersistenz.zwischenDateiName),
          ).existsSync(),
          haupt: _inhalt(File(_pfad(DateiPersistenz.dateiName))),
          sicherung: _inhalt(
            File(_pfad(DateiPersistenz.sicherungsDateiName)),
          ),
        ),
      );
    }
  }

  @override
  Future<void> loeschen(String pfad) =>
      _schreibzugriff('loeschen', () => _inner.loeschen(pfad));
}
