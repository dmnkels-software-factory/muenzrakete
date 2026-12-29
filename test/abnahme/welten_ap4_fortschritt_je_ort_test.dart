import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/dateisystem.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/ort_fortschritt.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/screens/minigames/einkaufsladen/einkaufsladen_bezahlen.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/alters_abfrage.dart' show alterBeantworten;
import '../helfer/bild_pixels.dart' show Bild, bilddaten, raster;
import '../helfer/pruefgroessen.dart';
import '../helfer/symbol_finder.dart' show bildOhneSymbol;
import 'ui_kit.dart';
import 'welten_kit.dart';

/// Abnahme AP4 (Issue „Sechs neue Welten, Fortschritt je Welt, Raketenteile
/// und Schwierigkeit nach Alter“) – Fortschritt je Welt und Ort anzeigen.
///
/// - AK1: „Jeder Planet zeigt in der Übersicht einen Fortschrittsring mit dem
///   Anteil geschaffter Orte (0/3 bis 3/3).“
/// - AK2: „Jeder geschaffte Ort zeigt ein Häkchen und die erreichten Sterne,
///   ohne Lesen erkennbar.“
/// - AK3: „Der Fortschritt bleibt nach Neustart erhalten.“
/// - AK4: „Touch-Ziele ≥ 48 dp und keine Überlappungen, auch in allen
///   späteren Paketen.“
/// - AK5 („Übersicht läuft flüssig auf Fire HD 10 und Lenovo Tab M10 Plus“)
///   ist [manuell] – kein Test.
///
/// Gespielt wie von einem Kind auf dem Tablet (Fire HD 10 quer und hochkant)
/// – mit der echten App und der echten Datei-Persistenz (`DateiPersistenz` auf
/// `IoDateisystem`) in einem echten Temporärverzeichnis als „Gerätespeicher“
/// (Muster aus `welten_ap3_alter_aendern_test.dart`):
///
/// 1. Neues Kind (Alter 7) steht in der Übersicht: Welt 1 zeigt einen leeren
///    Ring (0/3), keine Ortskachel hat Häkchen oder Sterne. Dann spielt das
///    Kind nacheinander die drei Orte: Geldstadt mit zwei Fehlversuchen
///    (2 Sterne), Einkaufsladen fehlerfrei (3 Sterne), Sparabenteuer mit drei
///    abgelehnten Würfen (1 Stern). Nach jedem Ort zeigt der Ring 1/3, 2/3,
///    3/3 – geprüft am aufgezeichneten Bildschirm (ein Drittel, zwei Drittel,
///    ganz gefüllt) – und die geschaffte Kachel ein grünes Häkchen über genau
///    so vielen vollen Sternen; die übrigen als leere Sterne. Nach dem dritten
///    Ort kommt die Level-Feier, das Kind tippt „Weiter“. Nach einem Neustart
///    kommt alles aus der Datei zurück; wer die Geldstadt danach schlechter
///    wiederholt, behält seine zwei Sterne.
/// 2. Bestehende Spielstände (Altstände ohne Welt-Struktur): Das Kind öffnet
///    die aktualisierte App, tippt sein Alter an und sieht den übernommenen
///    Fortschritt (R8) im Ring und an den Kacheln – auch nach Neustart.
/// 3. Layout (AK4): In allen vier Prüfgrößen öffnet ein Kind, dessen Welt 1
///    vollständig geschafft ist, die Übersicht: alle interaktiven Elemente
///    (generisch gesammelt – neue Elemente späterer Pakete zählen automatisch
///    mit) sind sichtbar, treffbar, ≥ 48 dp und überlappen einander nicht;
///    Häkchen und Sterne überdecken weder Name, Unterzeile noch Grafik ihrer
///    Kachel; die Planeten-Karte ist ≥ 48 dp und lässt Kopfzeile und
///    Kachelraster mindestens 12 dp frei; kein Overflow. Zusätzlich das
///    Fire HD 10 hochkant mit Status- und Navigationsleiste.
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
      'muenzrakete_welten_ap4_',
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
    tester.view.physicalSize = hochkant
        ? const Size(1200, 1920)
        : const Size(1920, 1200);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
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
  /// „Gerätespeicher“) und wartet, bis ein Startbildschirm steht.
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
      'Die App hat den Startbildschirm nach 40 s nicht erreicht.',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  Map<String, Object?>? hauptdateiLesen() => hauptDatei.existsSync()
      ? jsonDecode(hauptDatei.readAsStringSync()) as Map<String, Object?>
      : null;

  Future<void> warteAufDatei(
    WidgetTester tester,
    bool Function(Map<String, Object?> datei) erwartet,
    String was,
  ) => warteBis(tester, () {
    final datei = hauptdateiLesen();
    return datei != null && erwartet(datei);
  }, '$was steht nicht in der Spielstanddatei auf dem Gerät.');

  /// Fortschritt eines Ortes in der Datei (`null`, wenn nicht geschafft).
  Map<String, Object?>? dateiFortschritt(String ort) {
    final fortschritt = hauptdateiLesen()!['fortschritt'];
    if (fortschritt is! Map) return null;
    final welt = fortschritt[WeltId.welt1.name];
    if (welt is! Map) return null;
    final eintrag = welt[ort];
    return eintrag is Map ? Map<String, Object?>.from(eintrag) : null;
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

  Future<void> ziehe(WidgetTester tester, Finder von, Finder zu) async {
    final start = tester.getCenter(von);
    final ziel = tester.getCenter(zu);
    await tester.dragFrom(start, ziel - start);
  }

  /// Die Namens-Suffixe aller Widgets mit einem Schlüssel
  /// `<praefix>_<suffix>` (z. B. `ware_apfel`, `geldstueck_200`).
  List<String> schluesselMitPraefix(WidgetTester tester, String praefix) {
    final voll = '${praefix}_';
    return [
      for (final e
          in find
              .byWidgetPredicate(
                (w) =>
                    w.key is ValueKey<String> &&
                    (w.key as ValueKey<String>).value.startsWith(voll),
              )
              .evaluate())
        ((e.widget.key as ValueKey<String>).value).substring(voll.length),
    ];
  }

  /// Der Geldbetrag im Text von [bereich] in Cent („1,50 €“, „noch 0,80 €“);
  /// `null`, wenn kein Betrag darinsteht.
  int? textCent(WidgetTester tester, Finder bereich) {
    final text = tester
        .widget<Text>(
          find
              .descendant(
                of: bereich,
                matching: find.byType(Text),
                matchRoot: true,
              )
              .first,
        )
        .data!;
    final treffer = RegExp(r'(\d+)(?:,(\d{2}))?\s*€').firstMatch(text);
    if (treffer == null) return null;
    return int.parse(treffer.group(1)!) * 100 +
        (treffer.group(2) == null ? 0 : int.parse(treffer.group(2)!));
  }

  /// Legt beim ersten Start ohne Spielstand einen Charakter (Locken) mit
  /// [alter] an und wartet, bis die Übersicht und die Datei stehen.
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
    await alterBeantworten(tester, alter);
    await warteBis(
      tester,
      () => sichtbar('welt_zurueck_button'),
      '„Los geht\'s!“ hat nicht in die Übersicht geführt.',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await warteAufDatei(
      tester,
      (d) => d['alter'] == alter && d['character'] != null,
      'Der neue Spielstand mit Alter $alter',
    );
  }

  /// Öffnet die App mit einem Spielstand, der schon auf dem „Gerät“ liegt
  /// (ein Kind, das schon gespielt hat), und tippt das Alter an, falls die
  /// App noch danach fragt.
  Future<void> bestandskindOeffnen(WidgetTester tester, int alter) async {
    await appOeffnen(tester);
    expect(
      find.byKey(const Key('charakter_vorschau')),
      findsNothing,
      reason:
          'Mit Spielstand auf dem Gerät beginnt die App nicht in der '
          'Charaktererstellung.',
    );
    if (sichtbar('alters_abfrage_screen')) {
      await alterBeantworten(tester, alter);
      await warteBis(
        tester,
        () => sichtbar('welt_zurueck_button'),
        'Nach der Altersangabe steht das Kind in der Übersicht.',
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    }
    await warteAufDatei(
      tester,
      (d) => d['alter'] == alter,
      'Das Alter $alter im Spielstand',
    );
  }

  /// Schreibt einen Spielstand als Datei auf den „Gerätespeicher“ – entweder
  /// im Format der App (`GameState.toJson`) oder als Altstand von vor der
  /// Welt-Struktur (`altstandVersion1`, `altstandOhneVersion`).
  void hauptdateiSchreiben(Map<String, Object?> stand) {
    hauptDatei.writeAsStringSync(jsonEncode(stand));
  }

  // -------------------------------------------------------------------------
  // Messungen am sichtbaren Fortschritt (nur über Schlüssel, Rechtecke und
  // aufgezeichnete Bildschirme)
  // -------------------------------------------------------------------------

  /// Höchstzahl Sterne je Ort (Spezifikation: „bis zu drei goldene Sterne“).
  const maxSterne = 3;

  /// Größter Unterschied eines Kanals zwischen zwei Bildpunkten (RGBA).
  int abstand(
    ({int r, int g, int b, int a}) a,
    ({int r, int g, int b, int a}) b,
  ) => math.max(
    math.max((a.r - b.r).abs(), (a.g - b.g).abs()),
    (a.b - b.b).abs(),
  );

  /// Liegt die globale Stelle [p] im aufgenommenen [bild]?
  bool imBild(Bild bild, Offset p) {
    final lokal = p - bild.ursprung;
    final x = lokal.dx.floor();
    final y = lokal.dy.floor();
    return x >= 0 &&
        y >= 0 &&
        x < bild.breite &&
        y < bild.pixel.length ~/ 4 ~/ bild.breite;
  }

  /// Rechteck, das alle [finder] umschließt.
  Rect hull(WidgetTester tester, Iterable<Finder> finder) {
    var rect = tester.getRect(finder.first);
    for (final f in finder.skip(1)) {
      rect = rect.expandToInclude(tester.getRect(f));
    }
    return rect;
  }

  bool ueberlappen(Rect a, Rect b) {
    final schnitt = a.intersect(b);
    return !schnitt.isEmpty && schnitt.width > 0.5 && schnitt.height > 0.5;
  }

  /// Finder für genau das Element [element] (Identität).
  Finder dieses(Element element, String name) =>
      find.byElementPredicate((e) => identical(e, element), description: name);

  /// Trägt das Widget [w] den Schlüssel `<praefix><welt>` einer der sieben
  /// Welten – z. B. `planet_<welt>` für die Planeten-Karte oder
  /// `fortschritts_ring_<welt>` für ihren Fortschrittsring?
  bool schluesselFuer(Widget w, String praefix) {
    final schluessel = w.key;
    if (schluessel is! ValueKey<String>) return false;
    return WeltId.values.any(
      (welt) => schluessel.value == '$praefix${welt.name}',
    );
  }

  /// Prüft den Fortschrittsring des Planeten Welt 1 in der Übersicht: Er
  /// steht in der Planeten-Leiste, zeigt ohne Text [geschafft] von 3 Orten
  /// (Semantik und sichtbarer Füllstand), lässt das Planeten-Bild frei, und
  /// die Planeten-Karte ist ein Touch-Ziel ≥ 48 dp. Jeder weitere Planet der
  /// Leiste (spätere Pakete) trägt ebenfalls genau einen Ring.
  void pruefeRing(WidgetTester tester, int geschafft, {required String wo}) {
    final leiste = find.byKey(const Key('planeten_leiste'));
    expect(
      leiste,
      findsOneWidget,
      reason: '$wo: Die Übersicht hat die Planeten-Leiste.',
    );
    final planet = find.byKey(Key('planet_${WeltId.welt1.name}'));
    expect(
      planet,
      findsOneWidget,
      reason: '$wo: Welt 1 ist als Planet zu sehen.',
    );
    final ring = find.byKey(Key('fortschritts_ring_${WeltId.welt1.name}'));
    expect(
      ring,
      findsOneWidget,
      reason: '$wo: Welt 1 trägt ihren Fortschrittsring.',
    );
    // Jeder Planet der Leiste trägt genau einen Fortschrittsring (R1) und
    // ist selbst ein Touch-Ziel ≥ 48 dp – auch die Planeten späterer Pakete.
    // Gefunden über die Schlüssel (`planet_<welt>`, `fortschritts_ring_<welt>`),
    // nicht über die Widget-Klassen.
    final planeten = find.descendant(
      of: leiste,
      matching: find.byWidgetPredicate((w) => schluesselFuer(w, 'planet_')),
    );
    expect(
      planeten,
      findsWidgets,
      reason: '$wo: Die Leiste zeigt mindestens einen Planeten.',
    );
    for (final element in planeten.evaluate()) {
      final name = (element.widget.key as ValueKey<String>).value;
      final eine = dieses(element, name);
      expect(
        find.descendant(
          of: eine,
          matching: find.byWidgetPredicate(
            (w) => schluesselFuer(w, 'fortschritts_ring_'),
          ),
        ),
        findsOneWidget,
        reason: '$wo: Jeder Planet ($name) trägt genau einen Fortschrittsring.',
      );
      final rect = tester.getRect(eine);
      expect(
        rect.width,
        greaterThanOrEqualTo(AppTouch.min),
        reason: '$wo: Die Planeten-Karte ($name) ist mindestens 48 dp breit.',
      );
      expect(
        rect.height,
        greaterThanOrEqualTo(AppTouch.min),
        reason: '$wo: Die Planeten-Karte ($name) ist mindestens 48 dp hoch.',
      );
    }
    // Barrierefreiheit (für Vorlese- und Screenreader-Funktionen): Der Ring
    // benennt seinen Stand – gelesen an der Semantik-Konfiguration des Rings,
    // unabhängig davon, wie der Baum sie zu Knoten zusammenfasst.
    final semantikText = '$geschafft von 3 Orten geschafft';
    expect(
      find.descendant(
        of: ring,
        matching: find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == semantikText,
        ),
      ),
      findsOneWidget,
      reason: '$wo: Der Ring meldet „$semantikText“.',
    );
    // Der sichtbare Füllstand entspricht dem Anteil geschaffter Orte.
    final anzeige = tester.widget<CircularProgressIndicator>(
      find.descendant(
        of: ring,
        matching: find.byType(CircularProgressIndicator),
      ),
    );
    expect(
      anzeige.value,
      closeTo(geschafft / 3, 0.001),
      reason: '$wo: Der Ring ist zu $geschafft/3 gefüllt.',
    );
    // Ohne Lesen: Im Ring und in der Planeten-Karte steht kein Text.
    expect(
      find.descendant(of: planet, matching: find.byType(Text)),
      findsNothing,
      reason: '$wo: Der Planet zeigt seinen Fortschritt ohne Text.',
    );
    expect(
      find.descendant(of: planet, matching: find.byType(RichText)),
      findsNothing,
      reason: '$wo: Der Planet zeigt keinen lesbaren Text.',
    );
    // Sichtbar und groß genug (später der Einstieg in die Welt).
    final planetRect = tester.getRect(planet);
    expect(
      planetRect.width,
      greaterThanOrEqualTo(AppTouch.min),
      reason: '$wo: Die Planeten-Karte ist mindestens 48 dp breit.',
    );
    expect(
      planetRect.height,
      greaterThanOrEqualTo(AppTouch.min),
      reason: '$wo: Die Planeten-Karte ist mindestens 48 dp hoch.',
    );
    expect(
      tester.getRect(leiste).contains(planetRect.topLeft) &&
          tester.getRect(leiste).contains(planetRect.bottomRight),
      isTrue,
      reason: '$wo: Die Planeten-Karte liegt vollständig in der Leiste.',
    );
    final ringRect = tester.getRect(ring);
    expect(
      planetRect.contains(ringRect.topLeft) &&
          planetRect.contains(ringRect.bottomRight),
      isTrue,
      reason: '$wo: Der Ring liegt vollständig auf der Planeten-Karte.',
    );
    // Das Planeten-Bild steht frei in der Mitte des Rings und überdeckt den
    // Ringstrich nicht – der Füllstand bleibt überall zu sehen.
    final bild = find.descendant(of: planet, matching: find.byType(SymbolBild));
    expect(bild, findsOneWidget, reason: '$wo: Der Planet zeigt ein Bild.');
    final bildEcken = [
      tester.getRect(bild).topLeft,
      tester.getRect(bild).topRight,
      tester.getRect(bild).bottomLeft,
      tester.getRect(bild).bottomRight,
    ];
    final freierRadius = ringRect.width / 2 - (anzeige.strokeWidth ?? 4);
    for (final ecke in bildEcken) {
      expect(
        (ecke - ringRect.center).distance,
        lessThanOrEqualTo(freierRadius + 0.5),
        reason:
            '$wo: Das Planeten-Bild bleibt innerhalb des Rings '
            '(Ecke $ecke ist ${(ecke - ringRect.center).distance} dp vom '
            'Ringmittelpunkt entfernt, frei sind $freierRadius dp).',
      );
    }
  }

  /// Was das Kind vom Fortschrittsring sieht: Aufnahme des Bildschirms und
  /// Blick auf vier Stellen des Ringstrichs – oben (Anfang des Rings),
  /// rechts (ein Drittel des Weges), unten (zwei Drittel), links (ganz
  /// herum). `true`, wo der Strich in Planetenfarbe gefüllt ist.
  Future<({bool oben, bool rechts, bool unten, bool links})> ringGemalt(
    WidgetTester tester,
    WeltId welt,
  ) async {
    final ring = find.byKey(Key('fortschritts_ring_${welt.name}'));
    final anzeige = tester.widget<CircularProgressIndicator>(
      find.descendant(
        of: ring,
        matching: find.byType(CircularProgressIndicator),
      ),
    );
    final rect = tester.getRect(ring);
    final mitte = rect.center;
    final rand = rect.width / 2;
    final staerke = anzeige.strokeWidth ?? 4;
    final bild = await bilddaten(tester, ring);
    final farbe = AppColors.planetFarbe(welt);
    int kanal(double wert) => (wert * 255.0).round().clamp(0, 255);
    final voll = (
      r: kanal(farbe.r),
      g: kanal(farbe.g),
      b: kanal(farbe.b),
      a: 255,
    );

    // Irgendwo zwischen Innen- und Außenkante des Strichs in dieser
    // Richtung ist Planetenfarbe zu sehen.
    bool gefuellt(Offset richtung) {
      for (var r = rand - staerke + 1; r <= rand - 1; r += 0.5) {
        final stelle = mitte + richtung * r;
        if (!imBild(bild, stelle)) continue;
        if (abstand(bild.an(stelle), voll) <= 8) return true;
      }
      return false;
    }

    return (
      oben: gefuellt(const Offset(0, -1)),
      rechts: gefuellt(const Offset(1, 0)),
      unten: gefuellt(const Offset(0, 1)),
      links: gefuellt(const Offset(-1, 0)),
    );
  }

  /// Prüft am Bildschirm, dass der Ring von Welt 1 [geschafft] von 3 Orten
  /// zeigt: Der Strich füllt sich im Uhrzeigersinn von oben – bis rechts bei
  /// einem Drittel, bis unten bei zwei Dritteln, ganz herum bei drei.
  Future<void> pruefeRingSichtbar(
    WidgetTester tester,
    int geschafft, {
    required String wo,
  }) async {
    final gemalt = await ringGemalt(tester, WeltId.welt1);
    expect(
      gemalt.rechts,
      geschafft >= 1,
      reason:
          '$wo: Der Ring ist bei $geschafft/3 bis rechts (ein Drittel des '
          'Weges) ${geschafft >= 1 ? '' : 'noch nicht '}in Planetenfarbe '
          'gefüllt.',
    );
    expect(
      gemalt.unten,
      geschafft >= 2,
      reason:
          '$wo: Der Ring ist bei $geschafft/3 bis unten (zwei Drittel des '
          'Weges) ${geschafft >= 2 ? '' : 'noch nicht '}in Planetenfarbe '
          'gefüllt.',
    );
    expect(
      gemalt.links,
      geschafft >= 3,
      reason:
          '$wo: Der Ring ist bei $geschafft/3 bis links (ganz herum) '
          '${geschafft >= 3 ? '' : 'noch nicht '}in Planetenfarbe gefüllt.',
    );
    if (geschafft > 0) {
      expect(
        gemalt.oben,
        isTrue,
        reason: '$wo: Der Ring beginnt oben in Planetenfarbe ($geschafft/3).',
      );
    }
  }

  /// Alle Symbol-Bilder in [finder].
  Iterable<SymbolBild> symboleIn(WidgetTester tester, Finder finder) => find
      .descendant(of: finder, matching: find.byType(SymbolBild))
      .evaluate()
      .map((e) => e.widget as SymbolBild);

  /// Prüft die Ortskachel [ortId] der Übersicht: Ist der Ort offen
  /// ([sterne] `null`), trägt sie weder Häkchen noch Sterne; ist er geschafft,
  /// trägt sie das grüne Häkchen und genau [sterne] volle plus die übrigen
  /// leere Sterne – alles als Bilder ohne Text, innerhalb der Kachel, ohne
  /// Name, Unterzeile oder Grafik zu überdecken.
  void pruefeKachel(
    WidgetTester tester,
    String ortId, {
    required int? sterne,
    required String wo,
  }) {
    final kachel = find.byKey(Key('ort_karte_$ortId'));
    expect(
      kachel,
      findsOneWidget,
      reason: '$wo: Die Kachel „$ortId“ steht da.',
    );
    final kachelRect = tester.getRect(kachel);
    final haken = find.descendant(
      of: kachel,
      matching: find.byKey(const Key('ort_haken')),
    );
    final sterneReihe = find.descendant(
      of: kachel,
      matching: find.byKey(const Key('ort_sterne')),
    );
    final woKachel = '$wo, Kachel „$ortId“';

    if (sterne == null) {
      expect(
        haken,
        findsNothing,
        reason: '$woKachel: Der offene Ort trägt kein Häkchen.',
      );
      expect(
        sterneReihe,
        findsNothing,
        reason: '$woKachel: Der offene Ort trägt keine Sterne.',
      );
      expect(
        symboleIn(
          tester,
          kachel,
        ).where((s) => s.symbol == Symbol.haken || s.symbol == Symbol.stern),
        isEmpty,
        reason: '$woKachel: Der offene Ort zeigt nirgends Häkchen oder Sterne.',
      );
      return;
    }

    expect(
      haken,
      findsOneWidget,
      reason: '$woKachel: Der geschaffte Ort trägt sein Häkchen.',
    );
    expect(
      (tester.widget(haken) as SymbolBild).symbol,
      Symbol.haken,
      reason: '$woKachel: Das Häkchen ist ein Bild-Symbol (ohne Lesen).',
    );
    expect(
      sterneReihe,
      findsOneWidget,
      reason: '$woKachel: Der geschaffte Ort trägt seine Sterne.',
    );
    final voll = <int>{};
    final leer = <int>{};
    for (var i = 0; i < maxSterne + 2; i++) {
      if (find
          .descendant(
            of: kachel,
            matching: find.byKey(Key('ort_stern_voll_$i')),
          )
          .evaluate()
          .isNotEmpty) {
        voll.add(i);
      }
      if (find
          .descendant(
            of: kachel,
            matching: find.byKey(Key('ort_stern_leer_$i')),
          )
          .evaluate()
          .isNotEmpty) {
        leer.add(i);
      }
    }
    expect(voll, {
      for (var i = 0; i < sterne; i++) i,
    }, reason: '$woKachel: Genau $sterne volle Sterne sind zu sehen.');
    expect(
      leer,
      {for (var i = sterne; i < maxSterne; i++) i},
      reason:
          '$woKachel: Die übrigen ${maxSterne - sterne} Sterne sind als leere '
          'Sterne zu sehen.',
    );
    // Die Symbole sind Bilder (voll = Stern, leer = leeren Stern).
    final symbole = symboleIn(
      tester,
      sterneReihe,
    ).map((s) => s.symbol).toList();
    expect(
      symbole.where((s) => s == Symbol.stern).length,
      sterne,
      reason: '$woKachel: $sterne goldene Sterne als Bild.',
    );
    expect(
      symbole.where((s) => s == Symbol.sternLeer).length,
      maxSterne - sterne,
      reason: '$woKachel: ${maxSterne - sterne} leere Sterne als Bild.',
    );
    expect(
      symbole.length,
      maxSterne,
      reason: '$woKachel: Mehr als drei Sterne gibt es nicht.',
    );

    // Ohne Lesen: Das Abzeichen (Häkchen + Sterne) enthält keinen Text.
    final abzeichen = hull(tester, [haken, sterneReihe]);
    for (final element
        in find
            .descendant(of: kachel, matching: find.byType(RichText))
            .evaluate()) {
      final textRect = tester.getRect(
        find.byElementPredicate((e) => identical(e, element)),
      );
      expect(
        ueberlappen(abzeichen, textRect),
        isFalse,
        reason:
            '$woKachel: Häkchen und Sterne kommen ohne Text aus '
            '(Text „${(element.renderObject as RenderParagraph).text.toPlainText()}” '
            'im Abzeichen $abzeichen).',
      );
    }

    // Innerhalb der Kachel, sichtbar, und deckt nichts anderes ab.
    expect(
      kachelRect.contains(abzeichen.topLeft) &&
          kachelRect.contains(abzeichen.bottomRight),
      isTrue,
      reason:
          '$woKachel: Das Abzeichen liegt vollständig auf der Kachel '
          '($abzeichen in $kachelRect).',
    );
    final name = tester.getRect(
      find.descendant(
        of: kachel,
        matching: find.byKey(const Key('kachel_name')),
      ),
    );
    final unterzeile = tester.getRect(
      find.descendant(
        of: kachel,
        matching: find.byKey(const Key('kachel_unterzeile')),
      ),
    );
    final grafik = tester.getRect(
      find.descendant(
        of: kachel,
        matching: find.byKey(const Key('kachel_grafik')),
      ),
    );
    final bild = tester.getRect(
      find.descendant(of: kachel, matching: bildOhneSymbol()).first,
    );
    for (final (was, rect) in [
      ('Name', name),
      ('Unterzeile', unterzeile),
      ('Grafikfläche', grafik),
      ('Bild', bild),
    ]) {
      expect(
        ueberlappen(abzeichen, rect),
        isFalse,
        reason:
            '$woKachel: Das Abzeichen überdeckt den $was nicht '
            '($abzeichen ∩ $rect).',
      );
    }
    // Der Name bleibt mit dem Abzeichen daneben lesbar in einer Zeile.
    final nameAbsatz = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.descendant(
          of: kachel,
          matching: find.byKey(const Key('kachel_name')),
        ),
        matching: find.byType(RichText),
      ),
    );
    expect(
      nameAbsatz.didExceedMaxLines,
      isFalse,
      reason: '$woKachel: Der Name wird nicht abgeschnitten.',
    );
    expect(
      nameAbsatz.text.style?.fontSize ?? 0,
      greaterThanOrEqualTo(AppText.kachelNameMin),
      reason: '$woKachel: Der Name bleibt in lesbarer Größe.',
    );
    // Häkchen oben, Sterne direkt darunter, rechts in der Kachel.
    expect(
      tester.getRect(haken).bottom,
      lessThanOrEqualTo(tester.getRect(sterneReihe).top + 0.5),
      reason: '$woKachel: Die Sterne stehen unter dem Häkchen.',
    );
    expect(
      abzeichen.right,
      greaterThan(kachelRect.center.dx),
      reason: '$woKachel: Das Abzeichen steht in der rechten Kachelhälfte.',
    );
    expect(
      abzeichen.top,
      lessThan(kachelRect.center.dy),
      reason: '$woKachel: Das Abzeichen steht oben auf der Kachel.',
    );
  }

  /// Prüft am aufgezeichneten Bildschirm, dass Häkchen und Sterne der Kachel
  /// [ortId] wirklich zu sehen sind: Jedes Symbol-Bild des Abzeichens ist
  /// dekodiert und hebt sich in seiner Fläche deutlich von der Kachel dahinter
  /// ab (eine nicht geladene Bildfläche sähe aus wie die Kachel). Ist der
  /// Ort offen ([sterne] `null`), gibt es nichts zu sehen.
  Future<void> pruefeAbzeichenSichtbar(
    WidgetTester tester,
    String ortId, {
    required int? sterne,
    required String wo,
  }) async {
    final kachel = find.byKey(Key('ort_karte_$ortId'));
    final woKachel = '$wo, Kachel „$ortId“';
    final symbole = find
        .descendant(
          of: kachel,
          matching: find.byWidgetPredicate(
            (w) =>
                w is SymbolBild &&
                (w.symbol == Symbol.haken ||
                    w.symbol == Symbol.stern ||
                    w.symbol == Symbol.sternLeer),
          ),
        )
        .evaluate()
        .toList();
    if (sterne == null) {
      expect(
        symbole,
        isEmpty,
        reason:
            '$woKachel: Der offene Ort zeigt keine Häkchen- oder '
            'Stern-Bilder.',
      );
      return;
    }
    expect(
      symbole.length,
      maxSterne + 1,
      reason: '$woKachel: Häkchen und drei Sterne sind Bild-Symbole.',
    );
    final bild = await bilddaten(tester, kachel);
    for (final element in symbole) {
      final symbol = element.widget as SymbolBild;
      final rect = tester.getRect(
        dieses(element, 'Symbol ${symbol.symbol.name}'),
      );
      // Farbe der Kachelfläche an der linken oberen Ecke des Symbols (die
      // Symbole haben einen durchsichtigen Hintergrund).
      final flaeche = bild.an(rect.topLeft + const Offset(0.5, 0.5));
      var gesamt = 0;
      var sichtbar = 0;
      for (final p in raster(rect, rand: 1, schritt: 1.5)) {
        if (!imBild(bild, p)) continue;
        gesamt++;
        if (abstand(bild.an(p), flaeche) > 40) sichtbar++;
      }
      expect(
        gesamt,
        greaterThan(0),
        reason: '$woKachel: Das Symbol ${symbol.symbol.name} liegt im Bild.',
      );
      expect(
        sichtbar,
        greaterThanOrEqualTo(gesamt ~/ 10),
        reason:
            '$woKachel: Das Symbol ${symbol.symbol.name} ist auf dem '
            'Bildschirm zu sehen ($sichtbar von $gesamt geprüften Bildpunkten '
            'heben sich von der Kachel ab).',
      );
    }
  }

  /// Prüft den ganzen sichtbaren Fortschritt der Übersicht: Ring und alle
  /// drei Ortskacheln nach [erwartet] (Orts-ID → Sterne oder `null`) – am
  /// Widgetbaum und am aufgezeichneten Bildschirm.
  Future<void> pruefeUebersicht(
    WidgetTester tester, {
    required Map<String, int?> erwartet,
    required String wo,
  }) async {
    expect(
      find.byKey(const Key('welt_zurueck_button')),
      findsOneWidget,
      reason: '$wo: Das Kind steht in der Übersicht.',
    );
    // Wie auf dem Gerät: Grafiken auflösen (Häkchen und Sterne sind Bilder).
    await pumpeFuerGolden(tester);
    final geschafft = erwartet.values.where((s) => s != null).length;
    pruefeRing(tester, geschafft, wo: wo);
    await pruefeRingSichtbar(tester, geschafft, wo: wo);
    for (final ort in Welt1Orte.alle) {
      pruefeKachel(tester, ort, sterne: erwartet[ort], wo: wo);
      await pruefeAbzeichenSichtbar(tester, ort, sterne: erwartet[ort], wo: wo);
    }
  }

  // -------------------------------------------------------------------------
  // Die drei Minispiele der ersten Welt, gespielt wie ein Kind
  // -------------------------------------------------------------------------

  /// Spielt eine Geldstadt-Runde mit [fehler] Fehlversuchen (falsche Kiste)
  /// und kehrt in die Übersicht zurück.
  Future<void> geldstadtSpielen(WidgetTester tester, {int fehler = 0}) async {
    await tester.tap(find.byKey(const Key('ort_karte_${Welt1Orte.geldstadt}')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(
      find.byKey(Key('spiel_karte_${GeldstadtSortieren.idWert}')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    const moegliche = [1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000, 5000];
    final stuecke = [
      for (final cent in moegliche)
        if (find.byKey(Key('geldstueck_$cent')).evaluate().isNotEmpty) cent,
    ];
    expect(stuecke, isNotEmpty, reason: 'Die Geldstadt legt Geldstücke aus.');
    for (var i = 0; i < fehler; i++) {
      final stueck = stuecke.first;
      final falscheKiste = stuecke.firstWhere((c) => c != stueck);
      await ziehe(
        tester,
        find.byKey(Key('geldstueck_$stueck')),
        find.byKey(Key('kiste_$falscheKiste')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    }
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

  /// Spielt einen fehlerfreien Einkauf – wie ein Kind ohne Lesen: die erste
  /// Ware im Regal, Münzen aus dem Beutel auf die Kasse, bis der Preis
  /// bezahlt ist, kam zu viel in die Kasse, das Wechselgeld aus der Schublade
  /// – und kehrt in die Übersicht zurück. Gelesen wird nur, was auf dem
  /// Bildschirm steht; die Werte kommen aus der Schwierigkeit des Alters
  /// (Annahme A2), nicht aus diesem Ablauf.
  Future<void> einkaufsladenSpielen(WidgetTester tester) async {
    await tester.tap(
      find.byKey(const Key('ort_karte_${Welt1Orte.einkaufsladen}')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(
      find.byKey(Key('spiel_karte_${EinkaufsladenBezahlen.idWert}')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    final ware = schluesselMitPraefix(tester, 'ware').first;
    final preis = textCent(tester, find.byKey(Key('preis_$ware')));
    expect(preis, isNotNull, reason: 'Die Ware „$ware“ trägt ein Preisschild.');
    await tester.tap(find.byKey(Key('ware_$ware')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    for (var zug = 0; zug < 30 && !sichtbar('belohnung'); zug++) {
      if (sichtbar('phase_wechselgeld')) {
        final rest =
            textCent(tester, find.byKey(const Key('wechselgeld_rest'))) ?? 0;
        final schublade = schluesselMitPraefix(
          tester,
          'schublade',
        ).map(int.parse).toList()..sort((a, b) => b.compareTo(a));
        final passt = schublade.where((c) => c <= rest);
        expect(
          passt,
          isNotEmpty,
          reason:
              'Für das offene Wechselgeld ($rest ct) liegt eine passende '
              'Münze in der Schublade ($schublade).',
        );
        await ziehe(
          tester,
          find.byKey(Key('schublade_${passt.first}')),
          find.byKey(const Key('wechselgeld_fach')),
        );
      } else {
        final bezahlt =
            textCent(tester, find.byKey(const Key('kasse_bezahlt'))) ?? 0;
        final beutel = schluesselMitPraefix(
          tester,
          'geldstueck',
        ).map(int.parse).toList()..sort((a, b) => b.compareTo(a));
        expect(beutel, isNotEmpty, reason: 'Der Beutel hat noch Münzen.');
        final offen = preis! - bezahlt;
        final passt = beutel.where((c) => c <= offen);
        final muenze = passt.isEmpty ? beutel.last : passt.first;
        await ziehe(
          tester,
          find.byKey(Key('geldstueck_$muenze')),
          find.byKey(const Key('kasse')),
        );
      }
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    }
    expect(
      find.byKey(const Key('belohnung')),
      findsOneWidget,
      reason: 'Der vollständige Einkauf endet in der Belohnung.',
    );
    await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('ort_zurueck_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Spielt eine Sparabenteuer-Runde mit [fehler] abgelehnten Würfen (die
  /// größte Münze auf dem Tisch ist die Ablenk-Münze über dem Runden-Ziel)
  /// und kehrt in die Übersicht zurück. Die Werte kommen aus der
  /// Schwierigkeit des Alters (Annahme A2), nicht aus diesem Ablauf.
  Future<void> sparabenteuerSpielen(
    WidgetTester tester, {
    int fehler = 0,
  }) async {
    await tester.tap(find.byKey(const Key('ort_karte_${Welt1Orte.bank}')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('bank_minigame_karte')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    final ablenk = schluesselMitPraefix(
      tester,
      'geldstueck',
    ).map(int.parse).reduce((a, b) => a > b ? a : b);
    final ziel = textCent(tester, find.byKey(const Key('sparziel_rest')));
    expect(
      ablenk,
      greaterThan(ziel ?? 0),
      reason:
          'Die Ablenk-Münze ($ablenk ct) liegt über dem Sparziel '
          '($ziel ct) und wird abgelehnt.',
    );
    for (var i = 0; i < fehler; i++) {
      await ziehe(
        tester,
        find.byKey(Key('geldstueck_$ablenk')),
        find.byKey(const Key('sparschwein_einzahlen')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    }
    for (var wurf = 0; wurf < 30 && !sichtbar('belohnung'); wurf++) {
      final rest =
          textCent(tester, find.byKey(const Key('sparziel_rest'))) ?? 0;
      if (rest <= 0) break;
      final muenzen = schluesselMitPraefix(
        tester,
        'geldstueck',
      ).map(int.parse).toList()..sort((a, b) => a.compareTo(b));
      final passt = muenzen.where((c) => c <= rest);
      expect(
        passt,
        isNotEmpty,
        reason: 'Für den offenen Rest ($rest ct) passt eine Münze ($muenzen).',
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
      reason: 'Eine vollständige Runde endet in der Belohnung.',
    );
    await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('ort_zurueck_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Steht eine Level-Feier in der Übersicht, tippt das Kind „Weiter“, bis
  /// sie weg ist, und wartet, dass die App den gefeierten Aufstieg gesichert
  /// hat. Steht keine, passiert nichts.
  Future<void> levelFeierWegWennDa(WidgetTester tester) async {
    var versuch = 0;
    while (sichtbar('levelup_feier') && versuch < 3) {
      await tester.tap(find.byKey(const Key('levelup_weiter')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      versuch++;
    }
    if (versuch == 0) return;
    await warteAufDatei(
      tester,
      (d) => d['levelAufstiegAusstehend'] == false,
      'Der gefeierte Level-Aufstieg',
    );
  }

  /// Nach dem dritten Ort wartet die Level-Feier (120 XP) in der Übersicht:
  /// Das Kind tippt „Weiter“, bis die Übersicht bedienbar ist, und wartet,
  /// dass die App die gefeierte Feier auf dem Gerät gesichert hat.
  Future<void> levelFeierWegdruecken(WidgetTester tester) async {
    expect(
      find.byKey(const Key('levelup_feier')),
      findsOneWidget,
      reason: 'In der Übersicht wartet die Level-Feier.',
    );
    await levelFeierWegWennDa(tester);
    expect(
      find.byKey(const Key('levelup_feier')),
      findsNothing,
      reason: 'Die Übersicht ist nach „Weiter“ wieder bedienbar.',
    );
  }

  group('AP4 – Fortschrittsring je Planet, Häkchen und Sterne je Ort (AK1, AK2, AK3)', () {
    testWidgets(
      'Neues Kind (7) → Übersicht: Ring 0/3 (nichts gefüllt), keine Häkchen → Geldstadt mit 2 Fehlern → Ring 1/3 (ein Drittel gefüllt), Kachel mit Häkchen + 2 volle + 1 leerer Stern → Neustart: alles da → Einkaufsladen fehlerfrei → Ring 2/3 (zwei Drittel gefüllt) → Sparabenteuer mit 3 Fehlern → Level-Feier → Ring 3/3 (voll), drei Kacheln mit Häkchen und 1/2/3 Sternen → Neustart: alles aus der Datei → Geldstadt schlechter wiederholt: weiterhin 2 Sterne und Ring 3/3 → Neustart: alles da',
      (tester) async {
        alsFireHd10(tester);
        await neuesKindMitAlter(tester, 7);

        // 1. Frische Übersicht: leerer Ring, keine Abzeichen.
        await pruefeUebersicht(
          tester,
          erwartet: const {
            Welt1Orte.geldstadt: null,
            Welt1Orte.einkaufsladen: null,
            Welt1Orte.bank: null,
          },
          wo: 'Neues Kind in der Übersicht',
        );
        expect(
          dateiFortschritt(Welt1Orte.geldstadt),
          isNull,
          reason: 'Noch ist in der Datei kein Ort geschafft.',
        );
        await fotografieren(tester, 'ap4-uebersicht-fortschritt-0von3');

        // 2. Geldstadt mit zwei Fehlversuchen → 2 Sterne → Ring 1/3.
        await geldstadtSpielen(tester, fehler: 2);
        await warteAufDatei(
          tester,
          (_) => dateiFortschritt(Welt1Orte.geldstadt) != null,
          'Der Fortschritt der Geldstadt',
        );
        expect(dateiFortschritt(Welt1Orte.geldstadt), {
          'geschafft': true,
          'sterne': 2,
        }, reason: 'Die Geldstadt ist mit 2 Sternen in der Datei geschafft.');
        expect(
          dateiFortschritt(Welt1Orte.einkaufsladen),
          isNull,
          reason: 'Der Einkaufsladen ist noch nicht geschafft.',
        );
        await pruefeUebersicht(
          tester,
          erwartet: const {
            Welt1Orte.geldstadt: 2,
            Welt1Orte.einkaufsladen: null,
            Welt1Orte.bank: null,
          },
          wo: 'Nach der Geldstadt',
        );
        await fotografieren(tester, 'ap4-uebersicht-fortschritt-1von3');

        // 3. Neustart: Der halbe Fortschritt kommt aus der Datei zurück.
        await appOeffnen(tester);
        expect(
          find.byKey(const Key('alters_abfrage_screen')),
          findsNothing,
          reason: 'Mit Alter im Spielstand startet die App direkt.',
        );
        await pruefeUebersicht(
          tester,
          erwartet: const {
            Welt1Orte.geldstadt: 2,
            Welt1Orte.einkaufsladen: null,
            Welt1Orte.bank: null,
          },
          wo: 'Nach dem Neustart (1/3)',
        );

        // 4. Einkaufsladen fehlerfrei → 3 Sterne → Ring 2/3.
        await einkaufsladenSpielen(tester);
        await warteAufDatei(
          tester,
          (_) => dateiFortschritt(Welt1Orte.einkaufsladen) != null,
          'Der Fortschritt des Einkaufsladens',
        );
        expect(
          dateiFortschritt(Welt1Orte.einkaufsladen),
          {'geschafft': true, 'sterne': 3},
          reason: 'Der Einkaufsladen ist mit 3 Sternen in der Datei geschafft.',
        );
        await pruefeUebersicht(
          tester,
          erwartet: const {
            Welt1Orte.geldstadt: 2,
            Welt1Orte.einkaufsladen: 3,
            Welt1Orte.bank: null,
          },
          wo: 'Nach dem Einkaufsladen',
        );
        await fotografieren(tester, 'ap4-uebersicht-fortschritt-2von3');

        // 5. Sparabenteuer mit drei abgelehnten Würfen → 1 Stern → Ring 3/3.
        //    Mit 120 XP wartet die Level-Feier in der Übersicht.
        await sparabenteuerSpielen(tester, fehler: 3);
        await warteAufDatei(
          tester,
          (_) => dateiFortschritt(Welt1Orte.bank) != null,
          'Der Fortschritt der Bank',
        );
        expect(
          find.byKey(const Key('levelup_feier')),
          findsOneWidget,
          reason:
              'Nach drei Runden (120 XP) feiert die Übersicht den Aufstieg.',
        );
        await levelFeierWegdruecken(tester);
        expect(dateiFortschritt(Welt1Orte.bank), {
          'geschafft': true,
          'sterne': 1,
        }, reason: 'Die Bank ist mit 1 Stern in der Datei geschafft.');
        await pruefeUebersicht(
          tester,
          erwartet: const {
            Welt1Orte.geldstadt: 2,
            Welt1Orte.einkaufsladen: 3,
            Welt1Orte.bank: 1,
          },
          wo: 'Nach dem Sparabenteuer',
        );
        await fotografieren(tester, 'ap4-uebersicht-fortschritt-3von3');

        // 6. Kompletter Neustart: Ring 3/3 und alle Abzeichen aus der Datei,
        //    keine Feier mehr.
        await appOeffnen(tester);
        expect(
          find.byKey(const Key('levelup_feier')),
          findsNothing,
          reason: 'Die Level-Feier kommt nach dem Neustart nicht zurück.',
        );
        await pruefeUebersicht(
          tester,
          erwartet: const {
            Welt1Orte.geldstadt: 2,
            Welt1Orte.einkaufsladen: 3,
            Welt1Orte.bank: 1,
          },
          wo: 'Nach dem Neustart (3/3)',
        );
        final datei = hauptdateiLesen()!;
        expect(datei['fortschritt'], {
          WeltId.welt1.name: {
            Welt1Orte.geldstadt: {'geschafft': true, 'sterne': 2},
            Welt1Orte.einkaufsladen: {'geschafft': true, 'sterne': 3},
            Welt1Orte.bank: {'geschafft': true, 'sterne': 1},
          },
        }, reason: 'Der Fortschritt je Ort steht in der Datei auf dem Gerät.');

        // 7. Wiederholung mit schlechterem Ergebnis (drei Fehler → 1 Stern):
        //    Die erreichten (besten) zwei Sterne bleiben an der Kachel, der
        //    Ring bleibt voll.
        final xpVorher = datei['xp'] as int;
        await geldstadtSpielen(tester, fehler: 3);
        await warteAufDatei(
          tester,
          (d) => (d['xp'] as int) > xpVorher,
          'Die Belohnung der wiederholten Geldstadt',
        );
        await levelFeierWegWennDa(tester);
        expect(
          dateiFortschritt(Welt1Orte.geldstadt),
          {'geschafft': true, 'sterne': 2},
          reason:
              'Die wiederholte Geldstadt verschlechtert die erreichten '
              'Sterne nicht.',
        );
        await pruefeUebersicht(
          tester,
          erwartet: const {
            Welt1Orte.geldstadt: 2,
            Welt1Orte.einkaufsladen: 3,
            Welt1Orte.bank: 1,
          },
          wo: 'Nach der wiederholten Geldstadt',
        );

        // 8. Erneuter Neustart: unverändert.
        await appOeffnen(tester);
        await pruefeUebersicht(
          tester,
          erwartet: const {
            Welt1Orte.geldstadt: 2,
            Welt1Orte.einkaufsladen: 3,
            Welt1Orte.bank: 1,
          },
          wo: 'Nach dem Neustart (nach der Wiederholung)',
        );

        expect(netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      },
      // Langes Szenario (drei App-Neustarts, vier Minispiel-Durchläufe): Im
      // Factory-Lauf vom 26.12.2026 überschritt es auf dem ausgelasteten
      // Runner (Last 18–20 auf zwei Kernen) das Standard-Limit von zehn
      // Minuten je testWidgets (flutter_test); laut Entwicklung lief es auf
      // demselben Stand unter gleicher Last in 5:03 min grün. Das Limit
      // ändert keine Prüfung.
      timeout: const Timeout(Duration(minutes: 30)),
    );

    testWidgets(
      'Bestandskind mit altem Spielstand (Version 1, ohne Welt-Struktur: 5 Sterne, 130 XP): Die aktualisierte App öffnen → Alter antippen → Übersicht zeigt den übernommenen Fortschritt ohne Lesen: Ring 3/3 (voll), drei Kacheln mit Häkchen und je einem vollen Stern → Kachel öffnen und zurück → Geldstadt fehlerfrei wiederholt: die Kachel zeigt jetzt drei Sterne → Neustart: alles da',
      (tester) async {
        alsFireHd10(tester);
        hauptdateiSchreiben(altstandVersion1(charakter: const Character()));
        expect(
          hauptdateiLesen()!.containsKey('fortschritt'),
          isFalse,
          reason: 'Vorab: Der alte Stand hat keine Welt-Struktur.',
        );

        // 1. Die aktualisierte App öffnen: Kosmo fragt das Alter, dann steht
        //    das Kind in der Übersicht mit seinem übernommenen Fortschritt.
        await bestandskindOeffnen(tester, 9);
        await pruefeUebersicht(
          tester,
          erwartet: const {
            Welt1Orte.geldstadt: 1,
            Welt1Orte.einkaufsladen: 1,
            Welt1Orte.bank: 1,
          },
          wo: 'Bestandskind nach dem Update',
        );
        for (final ort in Welt1Orte.alle) {
          expect(
            dateiFortschritt(ort),
            {'geschafft': true, 'sterne': 1},
            reason:
                'Der bereits gespielte Ort „$ort“ zählt als geschafft und '
                'steht in der Datei.',
          );
        }
        await fotografieren(tester, 'ap4-uebersicht-altstand-uebernommen');

        // 2. Die Kachel bleibt der Weg ins Spiel: öffnen und zurück.
        await tester.tap(
          find.byKey(const Key('ort_karte_${Welt1Orte.einkaufsladen}')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ort_zurueck_button')),
          findsOneWidget,
          reason: 'Die Kachel mit Abzeichen öffnet den Ort.',
        );
        await tester.tap(find.byKey(const Key('ort_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await pruefeUebersicht(
          tester,
          erwartet: const {
            Welt1Orte.geldstadt: 1,
            Welt1Orte.einkaufsladen: 1,
            Welt1Orte.bank: 1,
          },
          wo: 'Bestandskind nach dem Besuch des Einkaufsladens',
        );

        // 3. Wiederholung: Das echte Ergebnis ersetzt den Platzhalter-Stern.
        await geldstadtSpielen(tester);
        await warteAufDatei(
          tester,
          (_) => dateiFortschritt(Welt1Orte.geldstadt)?['sterne'] == 3,
          'Die drei Sterne der Geldstadt',
        );
        await levelFeierWegWennDa(tester);
        await pruefeUebersicht(
          tester,
          erwartet: const {
            Welt1Orte.geldstadt: 3,
            Welt1Orte.einkaufsladen: 1,
            Welt1Orte.bank: 1,
          },
          wo: 'Bestandskind nach der wiederholten Geldstadt',
        );

        // 4. Neustart: alles aus der Datei, keine erneute Altersabfrage.
        await appOeffnen(tester);
        expect(
          find.byKey(const Key('alters_abfrage_screen')),
          findsNothing,
          reason: 'Das Alter ist gespeichert – die Abfrage kommt nicht wieder.',
        );
        await pruefeUebersicht(
          tester,
          erwartet: const {
            Welt1Orte.geldstadt: 3,
            Welt1Orte.einkaufsladen: 1,
            Welt1Orte.bank: 1,
          },
          wo: 'Bestandskind nach dem Neustart',
        );
        expect(netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      },
    );

    testWidgets(
      'Bestandskind, das noch kein Minispiel beendet hat (ganz alter Spielstand ohne Version: 0 Sterne, 0 XP): Die aktualisierte App öffnen → Alter antippen → Übersicht zeigt Ring 0/3 und keine Abzeichen → Geldstadt mit einem Fehler → Ring 1/3, Kachel mit Häkchen und 2 Sternen → Neustart: alles da',
      (tester) async {
        alsFireHd10(tester);
        hauptdateiSchreiben(
          altstandOhneVersion(charakter: const Character(), xp: 0, sterne: 0),
        );

        await bestandskindOeffnen(tester, 6);
        await pruefeUebersicht(
          tester,
          erwartet: const {
            Welt1Orte.geldstadt: null,
            Welt1Orte.einkaufsladen: null,
            Welt1Orte.bank: null,
          },
          wo: 'Bestandskind ohne gespieltes Minispiel',
        );

        await geldstadtSpielen(tester, fehler: 1);
        await warteAufDatei(
          tester,
          (_) => dateiFortschritt(Welt1Orte.geldstadt) != null,
          'Der Fortschritt der Geldstadt',
        );
        await levelFeierWegWennDa(tester);
        expect(dateiFortschritt(Welt1Orte.geldstadt), {
          'geschafft': true,
          'sterne': 2,
        }, reason: 'Die Geldstadt ist mit 2 Sternen in der Datei geschafft.');
        await pruefeUebersicht(
          tester,
          erwartet: const {
            Welt1Orte.geldstadt: 2,
            Welt1Orte.einkaufsladen: null,
            Welt1Orte.bank: null,
          },
          wo: 'Bestandskind nach der Geldstadt',
        );

        await appOeffnen(tester);
        await pruefeUebersicht(
          tester,
          erwartet: const {
            Welt1Orte.geldstadt: 2,
            Welt1Orte.einkaufsladen: null,
            Welt1Orte.bank: null,
          },
          wo: 'Bestandskind nach dem Neustart',
        );
        expect(netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      },
    );
  });

  group('AP4 – Touch-Ziele ≥ 48 dp und keine Überlappungen (AK4)', () {
    /// Ein Kind, dessen Welt 1 komplett geschafft ist (verschiedene
    /// Sternzahlen, damit volle und leere Sterne gleichzeitig sichtbar sind).
    GameState allesGeschafft() => GameState(
      character: const Character(),
      alter: 8,
      xp: 40,
      sterne: 6,
      fortschritt: {
        WeltId.welt1: {
          Welt1Orte.geldstadt: const OrtFortschritt(geschafft: true, sterne: 3),
          Welt1Orte.einkaufsladen: const OrtFortschritt(
            geschafft: true,
            sterne: 2,
          ),
          Welt1Orte.bank: const OrtFortschritt(geschafft: true, sterne: 1),
        },
      },
    );

    for (final groesse in pruefgroessen) {
      testWidgets(
        'Übersicht mit vollständigem Fortschritt: alle interaktiven Elemente sichtbar, treffbar, ≥ 48 dp, keine Überlappung; Häkchen und Sterne decken nichts ab; Planeten-Karte ≥ 48 dp mit 12 dp Luft — ${groesse.name}',
        (tester) async {
          alsAufloesung(tester, groesse.groesse);
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          hauptdateiSchreiben(allesGeschafft().toJson());
          await appOeffnen(tester);

          await pruefeUebersicht(
            tester,
            erwartet: const {
              Welt1Orte.geldstadt: 3,
              Welt1Orte.einkaufsladen: 2,
              Welt1Orte.bank: 1,
            },
            wo: 'Vollständiger Fortschritt (${groesse.name})',
          );
          await pumpeFuerGolden(tester);
          waechter.pruefen();

          // Alle interaktiven Elemente des Screens – generisch gesammelt,
          // damit Elemente späterer Pakete automatisch mitgeprüft werden.
          pruefeBedienbarkeit(tester);
          pruefeKeineUeberlappung(tester);

          // Die Planeten-Karte ist ein eigener Block zwischen Kopfzeile und
          // Kachelraster: ≥ 12 dp zu beiden, Überlappung mit gar nichts.
          final planet = tester.getRect(
            find.byKey(Key('planet_${WeltId.welt1.name}')),
          );
          final leiste = tester.getRect(
            find.byKey(const Key('planeten_leiste')),
          );
          final kacheln = [
            for (final ort in Welt1Orte.alle)
              tester.getRect(find.byKey(Key('ort_karte_$ort'))),
          ];
          final kopfzeileUnten = [
            for (final schluessel in const [
              'welt_zurueck_button',
              'charakter_ankleiden_button',
              'eltern_knopf',
            ])
              tester.getRect(find.byKey(Key(schluessel))).bottom,
          ].reduce((a, b) => a > b ? a : b);
          expect(
            planet.top - kopfzeileUnten,
            greaterThanOrEqualTo(AppSpacing.s12 - 0.5),
            reason:
                'Zwischen Kopfzeile und Planeten-Karte liegen mindestens 12 dp '
                '(${groesse.name}).',
          );
          expect(
            kacheln.map((r) => r.top).reduce((a, b) => a < b ? a : b) -
                planet.bottom,
            greaterThanOrEqualTo(AppSpacing.s12 - 0.5),
            reason:
                'Zwischen Planeten-Karte und Kachelraster liegen mindestens '
                '12 dp (${groesse.name}).',
          );
          expect(
            leiste.contains(planet.topLeft) &&
                leiste.contains(planet.bottomRight),
            isTrue,
            reason: 'Die Planeten-Karte liegt in der Leiste (${groesse.name}).',
          );
          for (final kachel in kacheln) {
            expect(
              ueberlappen(planet, kachel),
              isFalse,
              reason:
                  'Die Planeten-Karte überlappt keine Ortskachel '
                  '(${groesse.name}).',
            );
          }
          // Das Kachelraster füllt die Fläche unter der Leiste bis zur
          // Kosmo-Leiste weiter (kein leerer Streifen durch die neue Leiste).
          final kosmo = tester.getRect(find.byKey(const Key('companion')));
          final unten = kacheln
              .map((r) => r.bottom)
              .reduce((a, b) => a > b ? a : b);
          expect(
            kosmo.top - unten,
            greaterThanOrEqualTo(AppSpacing.s12 - 0.5),
            reason:
                'Mindestens 12 dp zwischen Kachelraster und Kosmo-Leiste '
                '(${groesse.name}).',
          );
          expect(
            kosmo.top - unten,
            lessThanOrEqualTo(AppSpacing.s16 + 0.5),
            reason:
                'Das Kachelraster füllt die Fläche bis zur Kosmo-Leiste weiter '
                'aus (höchstens 16 dp Luft, ${groesse.name}) – die neue '
                'Planeten-Leiste lässt keinen leeren Streifen zurück.',
          );
          waechter.pruefen();
          if (groesse == pruefgroessen.first || groesse == pruefgroessen.last) {
            await fotografieren(
              tester,
              'ap4-uebersicht-vollstaendig-${groesse.name}',
            );
          }
        },
      );
    }

    testWidgets(
      'Übersicht mit halbem Fortschritt im Hochformat (Fire HD 10 hochkant, mit Status- und Navigationsleiste): Ring 1/3, eine Kachel mit Abzeichen, alles bedienbar, nichts überlappt, Systemleisten frei',
      (tester) async {
        alsFireHd10(tester, hochkant: true);
        // Status- (32 dp) und Navigationsleiste (48 dp) des Fire HD 10, in
        // Bildpunkten bei DPR 1,5.
        const statusleiste = 32.0;
        const navigationsleiste = 48.0;
        mitSystemleisten(
          tester,
          oben: statusleiste * tester.view.devicePixelRatio,
          unten: navigationsleiste * tester.view.devicePixelRatio,
        );
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        hauptdateiSchreiben(
          GameState(
            character: const Character(),
            alter: 6,
            fortschritt: {
              WeltId.welt1: {
                Welt1Orte.einkaufsladen: const OrtFortschritt(
                  geschafft: true,
                  sterne: 3,
                ),
              },
            },
          ).toJson(),
        );
        await appOeffnen(tester);
        await pruefeUebersicht(
          tester,
          erwartet: const {
            Welt1Orte.geldstadt: null,
            Welt1Orte.einkaufsladen: 3,
            Welt1Orte.bank: null,
          },
          wo: 'Halber Fortschritt, hochkant',
        );
        await pumpeFuerGolden(tester);
        pruefeBedienbarkeit(tester);
        pruefeKeineUeberlappung(tester);
        waechter.pruefen();

        // Der Fortschritt (Planeten-Karte, Kacheln mit Abzeichen) liegt
        // vollständig zwischen den Systemleisten.
        final logisch = tester.view.physicalSize / tester.view.devicePixelRatio;
        final planet = tester.getRect(
          find.byKey(Key('planet_${WeltId.welt1.name}')),
        );
        final bereiche = [
          ('Planeten-Karte', planet),
          for (final ort in Welt1Orte.alle)
            (
              'Kachel „$ort“',
              tester.getRect(find.byKey(Key('ort_karte_$ort'))),
            ),
        ];
        for (final (was, rect) in bereiche) {
          expect(
            rect.top,
            greaterThanOrEqualTo(statusleiste - 0.5),
            reason: '$was liegt unter der Statusleiste ($rect).',
          );
          expect(
            rect.bottom,
            lessThanOrEqualTo(logisch.height - navigationsleiste + 0.5),
            reason: '$was endet über der Navigationsleiste ($rect).',
          );
        }
        await fotografieren(tester, 'ap4-uebersicht-halber-fortschritt-hoch');
      },
    );
  });
}
