import 'dart:io';
import 'dart:typed_data' show ByteData;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';

import '../helfer/bild_pixels.dart' show bilderAufloesen;
import '../helfer/layout_check.dart'
    show setzePruefViewport, tabletHochGross, tabletHochKlein;
import '../helfer/pruefgroessen.dart';
import '../ui/helpers/ui_checks.dart' show LayoutWaechter, pumpeFuerGolden;
import 'ui2t2_kit.dart' show fotografieren;

/// Abnahme AP1 (Issue „Level-Aufstieg-Feier im Querformat: Rakete verdeckt
/// Kopfzeile“) – die Level-Feier im Querformat beruhigt.
///
/// Akzeptanzkriterien der Spezifikation:
///
/// - 1: „Golden-Tests der Level-Feier im Querformat bei 1280×800 und
///   2576×1189: Die Kopfzeile ist vollständig sichtbar, der „Weiter!“-Knopf
///   liegt vollständig im Bild (beides zusätzlich über die Layout-Grenzen im
///   Test geprüft).“ [test]
/// - 2: „Die Rakete überlappt in beiden Querformat-Größen keine Texte und
///   keine Kopfzeilen-Elemente (Prüfung über die Layout-Grenzen im Test).“
///   [test]
/// - 4a: „Die Goldens der Feier sind mit dem neuen Layout neu erzeugt: Die
///   Golden-Vergleiche der Level-Feier in 1280×800 und 2576×1189 sind
///   pixelgleich gegen die neu erzeugten Goldens und laufen grün.“ [test]
///   (nach der Trennung des vierten Kriteriums durch die Spezifikation)
/// - 5: „Die Feier im Hochformat bleibt vollständig sichtbar: Kopfzeile,
///   Kosmo, Rakete, Karte und „Weiter!“-Knopf liegen vollständig im Bild
///   (Prüfung über die Layout-Grenzen im Hochformat-Test).“ [test]
///
/// Kriterien 3 und 4b sind Schritte der Factory, beide über denselben Befehl
/// `flutter test --exclude-tags langsam` (er läuft ohne Pfadfilter über das
/// ganze `test/`-Verzeichnis, also auch über diese Datei; kein Abnahmetest
/// trägt das Tag `langsam` – nur die beiden Dateien unter `test/langsam/`):
/// „Die bestehenden Tests zur Bedienung der Feier bleiben grün.“ und „Die
/// Abnahme-Suite läuft grün – alle Abnahmetests in `test/abnahme` sind
/// Bestandteil des grünen Laufs von `flutter test --exclude-tags langsam`.“
///
/// Gespielt wie ein Kind: Die App wird mit einem fälligen, noch ungefeierten
/// Level-Aufstieg (120 XP → Level 2) geöffnet – so erscheint die Feier nach
/// dem Laden als Overlay über der Spielwelt (wie nach „App während der Feier
/// geschlossen“). Dann wird die Feier angesehen, sobald sie da ist: Die Rakete
/// sitzt von Anfang an auf der Kartenoberkante und gleitet zu ihrem Anker – in
/// jedem Schritt überdeckt sie kein Kopfzeilen-Element und keinen Text, die
/// Karte steht still, „Weiter!“ ist treffbar. Am Ende wird das stehende Bild
/// angesehen (Golden-Vergleich gegen das neu erzeugte Golden der einen
/// Golden-Suite, Bildschirmfoto für den Owner), die Layout-Grenzen gelesen
/// (Kopfzeile, Rakete, Texte, Karte, „Weiter!“) und „Weiter!“ getippt: Die
/// Feier schließt, das HUD zeigt „Level 2“, die Spielwelt ist wieder bedienbar.
///
/// Zu den Größen (Spezifikation, Annahmen): 1280×800 und 2576×1189 sind die
/// logischen Querformat-Größen bei devicePixelRatio 1 – so sind auch die
/// Goldens der Feier erzeugt. Die Goldens liegen in der einen Golden-Suite des
/// Projekts (`test/ui/goldens`, verglichen in
/// `test/langsam/goldens_langsam_test.dart`) und werden hier nicht ein zweites
/// Mal über `matchesGoldenFile` referenziert (jede Golden-Datei an genau einer
/// Stelle); der aktuelle Bildschirm wird mit demselben Vergleich
/// (`GoldenFileComparator`) gegen die committeten Bilder geprüft. Ein Golden
/// im Hochformat ist im Golden-Set nicht erlaubt (die App läuft fest im
/// Querformat) – das Hochformat (800×1280 und 1200×1920 mit Systemleisten)
/// prüfen hier die Rect-Tests (Kriterium 5) und ein Bildschirmfoto nach
/// `build/abnahme-bilder/`.
///
/// Kopfzeilen-Elemente sind Sterne, Level-Anzeige und Münzen-/XP-Anzeige (wie
/// im Issue genannt) samt den drei Knöpfen der Kopfzeile (Haus, Garderobe,
/// Kosmo) – gefunden über die Testschlüssel des HUD und der Spielwelt; die
/// Rakete über `levelup_rakete`, die Texte der Feier als alle `RichText` unter
/// `levelup_feier` (Titel, Text, Aufschrift des „Weiter!“-Knopfs). „Die
/// Kopfzeile ist vollständig sichtbar“ (Kriterium 1) heißt hier: Jedes
/// Kopfzeilen-Element liegt im Bild, und keins liegt unter der Rakete, Kosmo
/// oder der Karte (nur unter dem Abdunkler, der absichtlich über allem liegt).
void main() {
  // Bildschirmfotos werden geschrieben, nicht verglichen (kein Kriterium).
  autoUpdateGoldenFiles = true;

  const feier = Key('levelup_feier');
  const rakete = Key('levelup_rakete');
  const karte = Key('levelup_karte');
  const kosmo = Key('levelup_kosmo');
  const weiter = Key('levelup_weiter');
  final feierFinder = find.byKey(feier);

  /// Kopfzeilen-Elemente der Spielwelt unter der Feier: Sterne, Level-Anzeige,
  /// XP und Münzen (wie im Issue genannt) samt den drei Knöpfen der
  /// Kopfzeile (Haus, Garderobe, Für Eltern – seit dem Issue „Eltern-Bereich
  /// mit Erwachsenen-Sperre …“ ersetzt `eltern_knopf` den Kosmo-Knopf).
  const kopfzeilenKeys = [
    'hud',
    'hud_sterne',
    'hud_sterne_zahl',
    'hud_xp',
    'hud_level_zahl',
    'hud_xp_text',
    'hud_xp_balken',
    'hud_level_kreis',
    'hud_level_kreis_zahl',
    'hud_geld',
    'hud_geld_text',
    'welt_zurueck_button',
    'charakter_ankleiden_button',
    'eltern_knopf',
  ];

  /// Die Querformat-Größen der Kriterien 1 und 2 (logische Pixel, DPR 1) mit
  /// dem Namen ihres Bildschirmfotos (sortiert innerhalb der ersten zwölf
  /// Bilder des Verzeichnisses, damit die Sichtprüfung die Feier zeigt).
  const querGroessen = [
    (groesse: querKlein, foto: 'ap1-00a-level-feier-quer-1280x800'),
    (groesse: phoneQuerGross, foto: 'ap1-00b-level-feier-quer-2576x1189'),
  ];

  /// Die Hochformat-Größen des Kriteriums 5 (mit Systemleisten).
  const hochGroessen = [
    (groesse: tabletHochKlein, foto: 'ap1-00c-level-feier-hoch-800x1280'),
    (groesse: tabletHochGross, foto: 'ap1-00d-level-feier-hoch-1200x1920'),
  ];

  /// Zielgröße der Rakete laut Spezifikation: „etwa 110 dp“, das Design darf
  /// innerhalb von etwa 100–120 dp abweichen – statt 170 dp wie bisher.
  const raketeMin = 100.0;
  const raketeMax = 120.0;

  /// Liegt [innen] auf allen Seiten vollständig in [aussen] (Toleranz eines
  /// halben Pixels für gerundete Kanten)?
  bool liegtIn(Rect innen, Rect aussen) =>
      innen.left >= aussen.left - 0.5 &&
      innen.right <= aussen.right + 0.5 &&
      innen.top >= aussen.top - 0.5 &&
      innen.bottom <= aussen.bottom + 0.5;

  String kurz(Rect r) =>
      '(${r.left.toStringAsFixed(1)}, ${r.top.toStringAsFixed(1)})–'
      '(${r.right.toStringAsFixed(1)}, ${r.bottom.toStringAsFixed(1)})';

  String name(Pruefgroesse groesse) =>
      '${groesse.groesse.width.toInt()}×${groesse.groesse.height.toInt()}';

  /// Pumpt in Schritten von [schritt], bis [bedingung] erfüllt ist – höchstens
  /// [maxSchritte] Schritte. Meldet, ob die Bedingung erfüllt ist.
  Future<bool> pumpenBis(
    WidgetTester tester,
    bool Function() bedingung, {
    Duration schritt = const Duration(milliseconds: 16),
    int maxSchritte = 400,
  }) async {
    for (var i = 0; i < maxSchritte; i++) {
      if (bedingung()) return true;
      await tester.pump(schritt);
    }
    return bedingung();
  }

  /// Öffnet die App mit einem fälligen, noch ungefeierten Level-Aufstieg
  /// (120 XP → Level 2) und wartet nur, bis die Feier steht: Die Rakete ist
  /// dann beim ersten Ticker-Schlag ihrer Start-Animation (0 %), die Grafiken
  /// der App sind aufgelöst.
  Future<void> feierErscheint(WidgetTester tester) async {
    final persistenz = InMemoryPersistence();
    final stand = GameState(
      persistenz: persistenz,
      xp: 120,
      levelAufstiegAusstehend: true,
    );
    await stand.charakterErstellen(const Character());
    await stand.alterSetzen(7); // mit Alter startet die App direkt (AP2)
    await tester.pumpWidget(
      MuenzRaketeApp(
        sound: FakeSoundService(),
        sprache: FakeSpeechService(),
        persistenz: persistenz,
      ),
    );
    final da = await pumpenBis(
      tester,
      () => feierFinder.evaluate().isNotEmpty,
      schritt: const Duration(milliseconds: 16),
      maxSchritte: 400,
    );
    expect(
      da,
      isTrue,
      reason: 'Nach dem Laden erscheint die Spielwelt mit der Level-Feier '
          '(der Aufstieg wartet im Spielstand).',
    );
    // Erster Ticker-Schlag (Startzeit, die Rakete steht am Start ihrer
    // Bewegung), dann die PNGs der App im echten Event-Loop auflösen.
    await tester.pump();
    await bilderAufloesen(tester);
  }

  /// Rechtecke aller sichtbaren Texte *der Feier* (Titel, Text, „Weiter!“).
  List<Rect> texteDerFeier(WidgetTester tester) => [
    for (final element in find
        .descendant(of: feierFinder, matching: find.byType(RichText))
        .evaluate())
      tester.getRect(find.byElementPredicate((e) => identical(e, element))),
  ];

  /// Kriterium 1 bzw. 5: Jedes Kopfzeilen-Element steht im Baum und liegt
  /// vollständig in [bereich] (nichts verdeckt, nichts abgeschnitten).
  void pruefeKopfzeile(WidgetTester tester, Rect bereich, String wo) {
    for (final schluessel in kopfzeilenKeys) {
      expect(
        find.byKey(Key(schluessel)),
        findsOneWidget,
        reason: '$wo: Kopfzeilen-Element $schluessel steht im Baum.',
      );
      final rect = tester.getRect(find.byKey(Key(schluessel)));
      expect(
        liegtIn(rect, bereich),
        isTrue,
        reason: '$wo: Kopfzeilen-Element $schluessel liegt vollständig im '
            'Bild – ${kurz(rect)} in ${kurz(bereich)}.',
      );
    }
  }

  /// Unterkante der Kopfzeile (der tiefste Rand ihrer Elemente).
  double kopfzeileUnten(WidgetTester tester) => kopfzeilenKeys
      .map((k) => tester.getRect(find.byKey(Key(k))).bottom)
      .reduce((a, b) => a > b ? a : b);

  /// Kriterium 1 („Die Kopfzeile ist vollständig sichtbar“): Kein Element
  /// der Feier – Rakete, Kosmo, Karte – liegt über einem Kopfzeilen-Element.
  /// (Den Abdunkler ausgenommen: Er liegt absichtlich über der ganzen
  /// Spielwelt, die Kopfzeile bleibt dadurch ablesbar.)
  void pruefeKopfzeileFrei(WidgetTester tester, String wo) {
    for (final schluessel in const [rakete, kosmo, karte]) {
      final element = tester.getRect(find.byKey(schluessel));
      for (final kopf in kopfzeilenKeys) {
        final rect = tester.getRect(find.byKey(Key(kopf)));
        expect(
          element.overlaps(rect),
          isFalse,
          reason: '$wo: $schluessel ${kurz(element)} überdeckt das '
              'Kopfzeilen-Element $kopf ${kurz(rect)} – die Kopfzeile wäre '
              'nicht vollständig sichtbar.',
        );
      }
    }
  }

  /// Kriterium 2: Die Rakete überlappt kein Kopfzeilen-Element und keinen
  /// Text der Feier.
  void pruefeRaketeFrei(WidgetTester tester, String wo) {
    final raketenRect = tester.getRect(find.byKey(rakete));
    for (final schluessel in kopfzeilenKeys) {
      final rect = tester.getRect(find.byKey(Key(schluessel)));
      expect(
        raketenRect.overlaps(rect),
        isFalse,
        reason: '$wo: Die Rakete ${kurz(raketenRect)} überdeckt das '
            'Kopfzeilen-Element $schluessel ${kurz(rect)}.',
      );
    }
    final texte = texteDerFeier(tester);
    expect(
      texte,
      isNotEmpty,
      reason: '$wo: In der Feier stehen Texte (Titel, Text, Knopf) – sonst '
          'prüft die Überlappung nichts.',
    );
    for (final rect in texte) {
      expect(
        raketenRect.overlaps(rect),
        isFalse,
        reason: '$wo: Die Rakete ${kurz(raketenRect)} überdeckt den Text '
            '${kurz(rect)}.',
      );
    }
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` – kein Prüfkriterium, ein
  /// misslungenes Foto lässt keinen Test scheitern.
  Future<void> foto(WidgetTester tester, String name) async {
    try {
      await fotografieren(tester, name);
    } catch (fehler) {
      printOnFailure('Bildschirmfoto „$name“ nicht entstanden: $fehler');
    }
  }

  // Der aktuelle Bildschirm ist pixelgleich mit dem committeten Golden –
  // derselbe Vergleich, den `matchesGoldenFile` fährt (GoldenFileComparator),
  // nur ohne eine zweite Golden-Referenz in der Abnahme-Suite.
  Future<void> pruefeGleichGolden(
    WidgetTester tester,
    Pruefgroesse groesse,
  ) async {
    final wo = 'Level-Feier in ${name(groesse)}';
    final goldenName = 'levelup_feier_${groesse.name}.png';
    final goldenDatei = File('${_projekt().path}/test/ui/goldens/$goldenName');
    expect(
      goldenDatei.existsSync(),
      isTrue,
      reason: '$wo (AK1): Das Golden $goldenName liegt in der Golden-Suite '
          '(test/ui/goldens) – die Goldens der Feier sind neu erzeugt.',
    );
    final (breite: b, hoehe: h) = _pngGroesse(goldenDatei);
    expect(
      (b, h),
      (groesse.groesse.width.toInt(), groesse.groesse.height.toInt()),
      reason: '$wo (AK1): Das Golden ist in der Prüfgröße erzeugt '
          '(devicePixelRatio 1) – gefunden $b×$h Pixel.',
    );

    final element = tester.element(feierFinder);
    final png = await tester.runAsync(() async {
      final bild = await captureImage(element);
      final bytes = await bild.toByteData(format: ui.ImageByteFormat.png);
      return bytes!.buffer.asUint8List();
    });
    final golden = goldenDatei.readAsBytesSync();
    final vergleich = await tester.runAsync(
      () => GoldenFileComparator.compareLists(png!, golden),
    );
    final diff = vergleich!.diffPercent;
    final bestanden = vergleich.passed;
    vergleich.dispose();
    expect(
      bestanden,
      isTrue,
      reason: '$wo (AK1): Der Golden-Vergleich läuft gegen das neu erzeugte '
          'Golden $goldenName grün – der aktuelle Bildschirm weicht um '
          '${diff.toStringAsFixed(3)} % der Pixel ab (Goldens nicht neu erzeugt '
          'oder Layout geändert).',
    );
  }

  /// Spult die laufende Start-Animation der Rakete Schritt für Schritt vor
  /// (Schritte von 40 ms) und prüft Kriterium 2 in jedem Schritt: Die Rakete
  /// überdeckt kein Kopfzeilen-Element und keinen Text, die Karte steht
  /// still, „Weiter!“ ist treffbar. Meldet die Zahl der Schritte.
  Future<int> flugAnsehen(
    WidgetTester tester,
    String wo,
    Rect kartenRect,
  ) async {
    var schritte = 0;
    while (tester.hasRunningAnimations && schritte < 300) {
      await tester.pump(const Duration(milliseconds: 40));
      schritte++;
      pruefeRaketeFrei(tester, '$wo, Schritt $schritte');
      expect(
        tester.getRect(find.byKey(karte)),
        kartenRect,
        reason: '$wo, Schritt $schritte: Die Karte steht während der '
            'Animation still.',
      );
      expect(
        find.byKey(weiter).hitTestable(),
        findsOneWidget,
        reason: '$wo, Schritt $schritte: „Weiter!“ ist mitten in der '
            'Animation treffbar – die Rakete verdeckt den Knopf nicht.',
      );
    }
    return schritte;
  }

  // -------------------------------------------------------------------------
  // AK1 + AK2 + AK4a: Querformat 1280×800 und 2576×1189 – Feier von ihrem
  // Erscheinen bis zum stehenden Bild angesehen: Golden, Kopfzeile frei,
  // Rakete überdeckt nichts, „Weiter!“ im Bild, Feier lässt sich schließen
  // -------------------------------------------------------------------------

  for (final (groesse: groesse, foto: fotoName) in querGroessen) {
    testWidgets(
      'AK1/AK2/AK4a Level-Feier in ${name(groesse)} (quer): App mit fälligem Aufstieg '
      'öffnen → die Feier erscheint, die Rakete sitzt auf der Kartenoberkante '
      'und überdeckt von Anfang bis Ende der Animation kein Kopfzeilen-Element '
      'und keinen Text → das stehende Bild ist pixelgleich mit dem neu erzeugten '
      'Golden → Kopfzeile vollständig sichtbar, Rakete (ca. 110 dp) am oberen '
      'Kartenrand, „Weiter!“ vollständig im Bild → Weiter! schließt die Feier, '
      'das HUD zeigt Level 2',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        setzePruefViewport(tester, groesse);
        await feierErscheint(tester);
        // Layout-Fehler des Aufbaus melden und den Wächter beenden, bevor
        // die Prüfungen beginnen: Solange er `FlutterError.onError` ersetzt,
        // kann der Test-Rahmen einen scheiternden `expect` nicht melden und
        // wartet bis zum Timeout. Danach meldet der Rahmen Layout-Fehler
        // selbst.
        waechter.pruefen();

        final wo = 'Level-Feier in ${name(groesse)}';
        final bild = Offset.zero & groesse.groesse;
        expect(
          tester.view.devicePixelRatio,
          1.0,
          reason: '$wo: Logische Pixel bei devicePixelRatio 1 (Annahme der '
              'Spezifikation).',
        );

        // --- Anfang: Die Feier zeigt Titel, Text und „Weiter!“; die Rakete
        // sitzt bereits auf der Kartenoberkante (Halbbadge), die
        // Start-Animation läuft.
        expect(
          find.text('Level 2!'),
          findsOneWidget,
          reason: '$wo: 120 XP – die Feier feiert Level 2.',
        );
        expect(
          find.text('Du bist größer geworden!'),
          findsOneWidget,
          reason: '$wo: Der Text der Feier steht in der Karte.',
        );
        expect(
          tester.hasRunningAnimations,
          isTrue,
          reason: '$wo: Die Start-Animation der Rakete läuft noch – sie wird '
              'Schritt für Schritt angesehen.',
        );
        final kartenRect = tester.getRect(find.byKey(karte));
        final anfangsRect = tester.getRect(find.byKey(rakete));
        expect(
          anfangsRect.overlaps(bild),
          isTrue,
          reason: '$wo: Zu Beginn der Feier ist die Rakete im Bild – '
              '${kurz(anfangsRect)}.',
        );
        expect(
          anfangsRect.overlaps(kartenRect),
          isTrue,
          reason: '$wo: Am Anfang sitzt die Rakete ${kurz(anfangsRect)} am '
              'oberen Rand der Karte ${kurz(kartenRect)} – sie startet auf der '
              'Karte, nicht über der Kopfzeile.',
        );
        expect(
          anfangsRect.bottom,
          lessThanOrEqualTo(kartenRect.top + kartenRect.height / 2),
          reason: '$wo: Am Anfang sitzt die Rakete ${kurz(anfangsRect)} am '
              '*oberen* Rand der Karte ${kurz(kartenRect)}.',
        );
        pruefeRaketeFrei(tester, '$wo, Anfang der Animation');

        // --- Flug (Kriterium 2 in jedem Schritt der Animation).
        final schritte = await flugAnsehen(tester, wo, kartenRect);
        expect(
          schritte,
          greaterThan(0),
          reason: '$wo: Die Start-Animation war beim Erscheinen noch nicht '
              'vorbei – sie wurde Schritt für Schritt angesehen.',
        );

        // --- Ende: Das stehende Bild.
        await pumpeFuerGolden(tester);
        expect(
          tester.hasRunningAnimations,
          isFalse,
          reason: '$wo: Die Start-Animation ist endlich – geprüft wird das '
              'stehende Bild.',
        );

        // Kriterium 1 und 4a: Golden-Vergleich gegen das neu erzeugte Golden.
        await pruefeGleichGolden(tester, groesse);

        // Bildschirmfoto für den Owner (kein Kriterium).
        await foto(tester, fotoName);

        // Kriterium 1: Die Kopfzeile ist vollständig sichtbar – im Bild und
        // ohne ein Element der Feier darüber (Rakete, Kosmo, Karte).
        pruefeKopfzeile(tester, bild, wo);
        pruefeKopfzeileFrei(tester, wo);
        final kopfUnten = kopfzeileUnten(tester);

        // Anforderung 1: Die Rakete ist kleiner geworden (ca. 110 dp statt
        // 170 dp) und sitzt am oberen Rand der Karte.
        final raketenRect = tester.getRect(find.byKey(rakete));
        final kartenRectEnde = tester.getRect(find.byKey(karte));
        expect(
          kartenRectEnde,
          kartenRect,
          reason: '$wo: Die Karte steht am Ende der Animation noch immer '
              'an derselben Stelle.',
        );
        expect(
          raketenRect.width,
          inInclusiveRange(raketeMin, raketeMax),
          reason: '$wo: Die Rakete ist etwa 110 dp breit (${kurz(raketenRect)}) '
              '– kleiner als bisher (170 dp).',
        );
        expect(
          raketenRect.height,
          inInclusiveRange(raketeMin, raketeMax),
          reason: '$wo: Die Rakete ist etwa 110 dp hoch (${kurz(raketenRect)}) '
              '– kleiner als bisher (170 dp).',
        );
        expect(
          raketenRect.overlaps(kartenRect),
          isTrue,
          reason: '$wo: Die Rakete ${kurz(raketenRect)} sitzt am oberen Rand '
              'der Karte ${kurz(kartenRect)} – sie berührt die Karte.',
        );
        expect(
          raketenRect.bottom,
          lessThanOrEqualTo(kartenRect.top + kartenRect.height / 2),
          reason: '$wo: Die Rakete ${kurz(raketenRect)} sitzt am *oberen* Rand '
              'der Karte ${kurz(kartenRect)}, nicht in ihrer Mitte oder unten.',
        );
        expect(
          kartenRect.left <= raketenRect.center.dx &&
              raketenRect.center.dx <= kartenRect.right,
          isTrue,
          reason: '$wo: Die Rakete ${kurz(raketenRect)} sitzt über der Breite '
              'der Karte ${kurz(kartenRect)}.',
        );
        expect(
          raketenRect.top,
          greaterThanOrEqualTo(kopfUnten),
          reason: '$wo: Die Rakete ${kurz(raketenRect)} sitzt nicht über der '
              'Kopfzeile (Unterkante $kopfUnten).',
        );

        // Kriterium 2: Kein Kopfzeilen-Element, kein Text unter der Rakete
        // (im stehenden Bild).
        pruefeRaketeFrei(tester, '$wo, Ende');

        // Anforderung 2: Die Karte steht vertikal mittig – in der Fläche
        // zwischen der Kopfzeile und dem unteren Bildrand (Toleranz 10 dp:
        // die Klemmregel des Entwurfs darf die Karte um einige dp versetzen,
        // „zu weit unten“ wie im Issue wäre ein Vielfaches davon).
        final kartenMitte = (kartenRect.top + kartenRect.bottom) / 2;
        expect(
          kartenMitte,
          closeTo((kopfUnten + bild.bottom) / 2, 10),
          reason: '$wo: Die Karte steht vertikal mittig zwischen Kopfzeile '
              '($kopfUnten) und unterem Bildrand (${bild.bottom}): Kartenmitte '
              '${kartenMitte.toStringAsFixed(1)} (${kurz(kartenRect)}).',
        );

        // Kosmo über der Rakete, im Bild, nicht auf der Karte.
        final kosmoRect = tester.getRect(find.byKey(kosmo));
        expect(
          liegtIn(kosmoRect, bild),
          isTrue,
          reason: '$wo: Kosmo liegt vollständig im Bild – ${kurz(kosmoRect)}.',
        );
        expect(
          kosmoRect.overlaps(kartenRect) || kosmoRect.overlaps(raketenRect),
          isFalse,
          reason: '$wo: Kosmo ${kurz(kosmoRect)} überlappt weder Karte noch '
              'Rakete.',
        );

        // Kriterium 1: „Weiter!“ liegt vollständig im Bild (und in der
        // Karte) und ist treffbar.
        final weiterRect = tester.getRect(find.byKey(weiter));
        expect(
          liegtIn(weiterRect, bild),
          isTrue,
          reason: '$wo: Der „Weiter!“-Knopf ${kurz(weiterRect)} liegt '
              'vollständig im Bild ${kurz(bild)}.',
        );
        expect(
          liegtIn(weiterRect, kartenRect),
          isTrue,
          reason: '$wo: Der „Weiter!“-Knopf ${kurz(weiterRect)} liegt '
              'innerhalb der Karte ${kurz(kartenRect)}.',
        );
        expect(
          find.byKey(weiter).hitTestable(),
          findsOneWidget,
          reason: '$wo: „Weiter!“ ist treffbar – ein Tap träfe den Knopf.',
        );

        // Weiter! schließt die Feier; das HUD zeigt das neue Level, die
        // Spielwelt ist wieder bedienbar.
        await tester.tap(find.byKey(weiter));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          feierFinder,
          findsNothing,
          reason: '$wo: Nach „Weiter!“ ist die Feier vorbei.',
        );
        expect(
          find.text('Level 2'),
          findsOneWidget,
          reason: '$wo: Nach der Feier zeigt das HUD das neue Level.',
        );
        expect(
          find.byKey(const Key('ort_karte_geldstadt')).hitTestable(),
          findsOneWidget,
          reason: '$wo: Die Spielwelt ist wieder bedienbar.',
        );
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );
  }

  // -------------------------------------------------------------------------
  // AK5: Hochformat 800×1280 und 1200×1920 (mit Systemleisten) – alles im Bild
  // -------------------------------------------------------------------------

  for (final (groesse: groesse, foto: fotoName) in hochGroessen) {
    testWidgets(
      'AK5 Level-Feier im Hochformat ${name(groesse)}: Kopfzeile, Kosmo, Rakete, '
      'Karte und „Weiter!“ liegen vollständig im Bild, die Rakete überdeckt '
      'nichts, „Weiter!“ ist treffbar und schließt die Feier',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        setzePruefViewport(tester, groesse);
        await feierErscheint(tester);
        // Layout-Fehler des Aufbaus melden und den Wächter beenden, bevor
        // die Prüfungen beginnen (siehe Querformat-Test).
        waechter.pruefen();

        // Die Start-Animation der Rakete bis zum Ende ansehen (auch im
        // Hochformat überdeckt sie in keinem Schritt etwas), dann das stehende
        // Bild prüfen.
        final anfangsKarte = tester.getRect(find.byKey(karte));
        final schritte = await flugAnsehen(
          tester,
          'Level-Feier im Hochformat ${name(groesse)}',
          anfangsKarte,
        );
        await pumpeFuerGolden(tester);

        final wo = 'Level-Feier im Hochformat ${name(groesse)}';
        // Der nutzbare Bereich zwischen Status- und Navigationsleiste.
        final safe = groesse.safeArea;
        expect(
          schritte,
          greaterThan(0),
          reason: '$wo: Die Start-Animation der Rakete lief beim Erscheinen '
              'der Feier und wurde bis zum Ende angesehen.',
        );
        expect(
          tester.hasRunningAnimations,
          isFalse,
          reason: '$wo: Die Start-Animation ist endlich – geprüft wird das '
              'stehende Bild.',
        );

        // Kopfzeile vollständig im Bild (unter der Statusleiste).
        pruefeKopfzeile(tester, safe, wo);

        // Kosmo, Rakete, Karte und „Weiter!“ vollständig im Bild.
        for (final schluessel in [kosmo, rakete, karte, weiter]) {
          expect(
            find.byKey(schluessel),
            findsOneWidget,
            reason: '$wo: $schluessel steht im Baum.',
          );
          final rect = tester.getRect(find.byKey(schluessel));
          expect(
            liegtIn(rect, safe),
            isTrue,
            reason: '$wo (AK5): $schluessel liegt vollständig im Bild – '
                '${kurz(rect)} in ${kurz(safe)}.',
          );
        }
        expect(
          liegtIn(
            tester.getRect(find.byKey(weiter)),
            tester.getRect(find.byKey(karte)),
          ),
          isTrue,
          reason: '$wo: „Weiter!“ liegt innerhalb der Karte.',
        );
        expect(
          find.byKey(weiter).hitTestable(),
          findsOneWidget,
          reason: '$wo: „Weiter!“ ist treffbar – die Feier bleibt bedienbar.',
        );

        // Auch im Hochformat: Die Rakete überdeckt weder Kopfzeile noch Texte.
        pruefeRaketeFrei(tester, wo);

        // Bildschirmfoto für den Owner (kein Kriterium).
        await foto(tester, fotoName);

        // „Weiter!“ schließt die Feier auch im Hochformat.
        await tester.tap(find.byKey(weiter));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          feierFinder,
          findsNothing,
          reason: '$wo: Nach „Weiter!“ ist die Feier vorbei.',
        );
        expect(
          find.text('Level 2'),
          findsOneWidget,
          reason: '$wo: Nach der Feier zeigt das HUD das neue Level.',
        );
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );
  }
}

/// Pixelmaße einer PNG-Datei aus dem IHDR-Chunk (Bytes 16–23).
({int breite, int hoehe}) _pngGroesse(File datei) {
  final bytes = datei.readAsBytesSync();
  expect(
    bytes.sublist(0, 8),
    [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
    reason: '${datei.path} ist keine PNG-Datei.',
  );
  final kopf = ByteData.sublistView(bytes);
  return (breite: kopf.getUint32(16), hoehe: kopf.getUint32(20));
}

/// Projektverzeichnis (mit `pubspec.yaml`), von `flutter test` aus nach oben
/// gesucht.
Directory _projekt() {
  var verzeichnis = Directory.current.absolute;
  while (true) {
    if (File('${verzeichnis.path}/pubspec.yaml').existsSync()) {
      return verzeichnis;
    }
    final eltern = verzeichnis.parent;
    if (eltern.path == verzeichnis.path) {
      fail(
        'Kein Projektverzeichnis mit pubspec.yaml oberhalb von '
        '${Directory.current.path} gefunden.',
      );
    }
    verzeichnis = eltern;
  }
}
