import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/ui/screens/start_screen.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/rocket.dart';

import '../helfer/layout_check.dart'
    show setzePruefViewport, tabletQuerKleinMitInsets;
import '../helfer/pruefgroessen.dart';
import 'ui2t2_kit.dart' show fotografieren;
import 'ui_kit.dart' show LayoutWaechter, pumpeFuerGolden;

/// Abnahme AP1 des Issues „Startbildschirm: ‚Los geht's!‘ verdeckt die
/// Begrüßung“: Im Handy-Querformat (Pixel 7 Pro, 891×411 dp) zeigt der
/// Startbildschirm Begrüßung, Rakete und Startknopf getrennt und vollständig
/// im Bild; auf dem Tablet (1280×800) bleibt das Bild wie bisher.
///
/// Akzeptanzkriterien des Arbeitspakets (AP1):
///
/// - AK1: „Bei 891×411 dp (Padding 24/24) überlappen sich Begrüßung, Rakete
///   und Startknopf nicht und liegen vollständig im Bild.“ [test]
/// - AK3: „Der neue Layout-Test in test/abnahme/ schlägt fehl, wenn die
///   Kompakt-Änderung in start_screen.dart fehlt, und besteht mit ihr.“
///   [test] – derselbe Test; sein roter Lauf ohne die Kompakt-Änderung ist
///   von der Rolle Test ausgeführt und im Issue dokumentiert.
/// - AK2 („Auf Tablets bleibt das Startbild unverändert“) prüfen die Golden-
///   Läufe der Factory; der Tablet-Ablauf hier liefert nur das Bildschirmfoto
///   zum Vergleich und hält die Tablet-Werte der Spezifikation fest.
///
/// Gespielt wie das Kind es erlebt: Die App wird mit vorhandenem Spielstand
/// geöffnet (Charakter, 7 Jahre) – sie startet in der Spielwelt –, dann tippt
/// das Kind auf den Haus-Knopf und steht in der Begrüßung. Dort wird gemessen,
/// was im Bild ist: die Begrüßung „Schön, dass du wieder da bist!“, die große
/// Rakete (auch wie sie geneigt wirklich gemalt wird) und „Los geht's!“.
/// Danach startet „Los geht's!“ in die Spielwelt.
///
/// Zu „Padding 24/24“: das Pixel 7 Pro im Querformat mit 24 dp Statusleiste
/// oben und 24 dp Gestenleiste unten (Safe-Area-Insets, wie im Level-Feier-
/// Test desselben Geräts) – der Start-Screen hält sie per SafeArea frei.
void main() {
  // Bildschirmfotos werden geschrieben, nicht verglichen (kein Kriterium).
  autoUpdateGoldenFiles = true;

  /// Pixel 7 Pro im Querformat – das Gerät aus dem Issue: 891×411 dp, davon
  /// 24 dp Statusleiste oben und 24 dp Gestenleiste unten.
  const pixel7ProQuer = Pruefgroesse(
    name: 'quer_891x411',
    groesse: Size(891, 411),
    insets: EdgeInsets.only(top: 24, bottom: 24),
  );

  final knopfFinder = find.byKey(const Key('start_button'));
  final begruessungFinder = find.textContaining('Schön, dass du');

  String kurz(Rect r) =>
      '(${r.left.toStringAsFixed(1)}, ${r.top.toStringAsFixed(1)})–'
      '(${r.right.toStringAsFixed(1)}, ${r.bottom.toStringAsFixed(1)})';

  /// Globales Rechteck eines Elements mit allen Transformationen (Drehung der
  /// Rakete, Skalierung durch die FittedBox) – das, was gemalt wird.
  Rect gemalterRect(WidgetTester tester, Finder finder) {
    final ro = tester.renderObject<RenderBox>(finder);
    return MatrixUtils.transformRect(
      ro.getTransformTo(null),
      Offset.zero & ro.size,
    );
  }

  /// Findet genau das Element [element] (Identität).
  Finder genauDas(Element element, String name) =>
      find.byElementPredicate((e) => identical(e, element), description: name);

  /// Die Raketen des Screens nach Fläche ihrer Layout-Box, größte zuerst –
  /// die große Rakete der Begrüßung vor der kleinen Kopf-Rakete.
  List<({Element element, double flaeche})> raketenNachFlaeche(
    WidgetTester tester,
  ) {
    final treffer = <({Element element, double flaeche})>[];
    for (final element in find.byType(Rakete).evaluate()) {
      final ro = element.renderObject! as RenderBox;
      treffer.add((element: element, flaeche: ro.size.width * ro.size.height));
    }
    return treffer..sort((a, b) => b.flaeche.compareTo(a.flaeche));
  }

  /// Öffnet die App mit vorhandenem Spielstand (Charakter, 7 Jahre) – wie ein
  /// Kind, das schon gespielt hat: Die App startet direkt in der Spielwelt.
  Future<void> appMitSpielstandOeffnen(WidgetTester tester) async {
    final persistenz = InMemoryPersistence();
    final stand = GameState(persistenz: persistenz);
    await stand.charakterErstellen(const Character());
    await stand.alterSetzen(7); // mit Alter startet die App direkt (AP2)
    await tester.pumpWidget(
      MuenzRaketeApp(
        sound: FakeSoundService(),
        sprache: FakeSpeechService(),
        persistenz: persistenz,
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Haus-Knopf der Spielwelt → Start-Begrüßung; wartet, bis das Bild steht
  /// und die Grafiken aufgelöst sind.
  Future<void> zurBegruessung(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('welt_zurueck_button')));
    await pumpeFuerGolden(tester);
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

  /// Die Messung: Begrüßung, große Rakete (Layout-Box und geneigtes Bild),
  /// Kopf-Rakete und „Los geht's!“ – paarweise ohne Überlappung, alle
  /// vollständig im Bild und außerhalb der Systemleisten, „Los geht's!“
  /// treffbar; dazu die Werte des Zweigs ([rakete], [kopfRakete], [abstand]).
  void pruefeBegruessung(
    WidgetTester tester, {
    required Pruefgroesse groesse,
    required double rakete,
    required double kopfRakete,
    required double abstand,
  }) {
    final wo = 'Start-Begrüßung auf ${groesse.name}';
    final bild = Offset.zero & groesse.groesse;
    final sichtbar = groesse.safeArea;

    // --- Alles, was das Kind sieht, steht im Baum.
    expect(
      find.byType(StartScreen),
      findsOneWidget,
      reason: '$wo: Der Start-Screen steht im Vordergrund.',
    );
    expect(
      find.byKey(const Key('charakter_auswahl_karte')),
      findsNothing,
      reason: '$wo: Mit Spielstand zeigt der Start-Screen die Begrüßung, '
          'nicht die Charakter-Erstellung.',
    );
    expect(
      begruessungFinder,
      findsOneWidget,
      reason: '$wo: Die Begrüßung „Schön, dass du wieder da bist!“ steht auf '
          'dem Screen.',
    );
    expect(
      knopfFinder,
      findsOneWidget,
      reason: '$wo: „Los geht\'s!“ steht auf dem Screen.',
    );
    final raketen = raketenNachFlaeche(tester);
    expect(
      raketen.length,
      greaterThanOrEqualTo(2),
      reason: '$wo: Kopf-Rakete neben „MünzRakete“ und große Rakete der '
          'Begrüßung sind zu sehen.',
    );

    // --- Rechtecke messen (Transformationen eingerechnet).
    final knopf = gemalterRect(tester, knopfFinder);
    final begruessung = gemalterRect(tester, begruessungFinder);
    final grosseRakete = gemalterRect(
      tester,
      genauDas(raketen.first.element, 'große Rakete'),
    );
    final kleineRakete = gemalterRect(
      tester,
      genauDas(raketen.last.element, 'Kopf-Rakete'),
    );
    // Die geneigte Grafik der großen Rakete, wie sie wirklich gemalt wird.
    final raketeBild = gemalterRect(
      tester,
      find.descendant(
        of: genauDas(raketen.first.element, 'große Rakete'),
        matching: find.byType(Image),
      ),
    );

    // Die Maße für die Fehlersuche (stehen bei einem roten Lauf in der Meldung).
    printOnFailure(
      '$wo: Begrüßung ${kurz(begruessung)}, Rakete ${kurz(grosseRakete)}, '
      'geneigtes Raketen-Bild ${kurz(raketeBild)}, Kopf-Rakete '
      '${kurz(kleineRakete)}, „Los geht\'s!“ ${kurz(knopf)}; Abstand Rakete–'
      'Begrüßung ${(begruessung.top - grosseRakete.bottom).toStringAsFixed(1)} '
      'dp, Begrüßung–Knopf ${(knopf.top - begruessung.bottom).toStringAsFixed(1)} dp.',
    );

    // --- AK1: paarweise keine Überlappung.
    final paare = <(String, Rect, String, Rect)>[
      ('Begrüßung', begruessung, '„Los geht\'s!“', knopf),
      ('Rakete', grosseRakete, '„Los geht\'s!“', knopf),
      ('Begrüßung', begruessung, 'Rakete', grosseRakete),
      ('Begrüßung', begruessung, 'geneigtes Raketen-Bild', raketeBild),
      ('geneigtes Raketen-Bild', raketeBild, '„Los geht\'s!“', knopf),
      ('geneigtes Raketen-Bild', raketeBild, 'Kopf-Rakete', kleineRakete),
      ('Kopf-Rakete', kleineRakete, 'Begrüßung', begruessung),
      ('Kopf-Rakete', kleineRakete, '„Los geht\'s!“', knopf),
    ];
    for (final (nameA, a, nameB, b) in paare) {
      expect(
        a.overlaps(b),
        isFalse,
        reason: '$wo (AK1): $nameA ${kurz(a)} und $nameB ${kurz(b)} '
            'überlappen sich nicht.',
      );
    }

    // --- AK1: vollständig im Bild – und nicht unter den Systemleisten.
    final elemente = <String, Rect>{
      'Begrüßung': begruessung,
      'Rakete': grosseRakete,
      'geneigtes Raketen-Bild': raketeBild,
      'Kopf-Rakete': kleineRakete,
      '„Los geht\'s!“': knopf,
    };
    for (final eintrag in elemente.entries) {
      expect(
        bild.contains(eintrag.value.topLeft) &&
            bild.contains(eintrag.value.bottomRight),
        isTrue,
        reason: '$wo (AK1): ${eintrag.key} ${kurz(eintrag.value)} liegt '
            'vollständig im Bild ${kurz(bild)}.',
      );
      expect(
        sichtbar.contains(eintrag.value.topLeft) &&
            sichtbar.contains(eintrag.value.bottomRight),
        isTrue,
        reason: '$wo: ${eintrag.key} ${kurz(eintrag.value)} liegt '
            'vollständig außerhalb von Status- und Gestenleiste '
            '${kurz(sichtbar)} – die SafeArea ist frei.',
      );
    }

    // --- „Los geht's!“ ist treffbar (kein Tap geht daneben).
    expect(
      knopfFinder.hitTestable(),
      findsOneWidget,
      reason: '$wo: „Los geht\'s!“ ist an seiner Mitte treffbar.',
    );

    // --- Die Werte des Zweigs (Spezifikation, Anforderungen 4 und 5).
    expect(
      grosseRakete.height,
      closeTo(rakete, 0.5),
      reason: '$wo: Die große Rakete ist $rakete dp hoch – gezeichnet '
          '${kurz(grosseRakete)}; eine andere Höhe hieße: falscher Zweig oder '
          'die FittedBox skaliert.',
    );
    expect(
      kleineRakete.height,
      closeTo(kopfRakete, 0.5),
      reason: '$wo: Die Kopf-Rakete ist $kopfRakete dp hoch – gezeichnet '
          '${kurz(kleineRakete)}.',
    );
    expect(
      begruessung.top - grosseRakete.bottom,
      closeTo(abstand, 0.5),
      reason: '$wo: Zwischen Rakete und Begrüßung liegen $abstand dp – '
          'gemessen ${begruessung.top - grosseRakete.bottom} dp.',
    );
  }

  // -------------------------------------------------------------------------
  // AK1 (+ AK3: derselbe Test, rot ohne die Kompakt-Änderung): 891×411 mit
  // Status- und Gestenleiste – Begrüßung, Rakete und „Los geht's!“ getrennt
  // und vollständig im Bild, dann startet „Los geht's!“ in die Spielwelt
  // -------------------------------------------------------------------------

  testWidgets(
    'AK1/AK3 Start-Begrüßung auf dem Pixel 7 Pro (quer_891x411 mit Status- und '
    'Gestenleiste): App mit Spielstand öffnen → Haus-Knopf → Begrüßung, Rakete '
    'und „Los geht\'s!“ überlappen sich nicht und liegen vollständig im Bild '
    '→ „Los geht\'s!“ startet in die Spielwelt',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      setzePruefViewport(tester, pixel7ProQuer);
      final wo = 'Start-Begrüßung auf ${pixel7ProQuer.name}';

      await appMitSpielstandOeffnen(tester);
      await zurBegruessung(tester);
      // Den Fehler-Handler freigeben, bevor die Prüfungen beginnen – sonst
      // überdeckt eine Binding-Assertion des Test-Rahmens den echten Befund.
      waechter.stoppen();

      expect(
        tester.view.devicePixelRatio,
        1.0,
        reason: '$wo: Logische Pixel bei devicePixelRatio 1.',
      );
      pruefeBegruessung(
        tester,
        groesse: pixel7ProQuer,
        rakete: 96,
        kopfRakete: 48,
        abstand: AppSpacing.s8,
      );

      // Kein Layout-Overflow, keine Layout-Exception (AK1: „liegen im Bild“
      // heißt auch: nichts läuft aus dem Screen hinaus).
      waechter.pruefen();
      expect(
        tester.takeException(),
        isNull,
        reason: '$wo: Beim Aufbau der Begrüßung tritt keine Exception auf '
            '(kein „RenderFlex overflowed“).',
      );

      // Bildschirmfoto für den Owner (kein Kriterium).
      await foto(tester, 'ap1-start-begruessung-${pixel7ProQuer.name}');

      // Weiter wie das Kind: „Los geht's!“ → Spielwelt.
      await tester.tap(knopfFinder);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: '$wo: „Los geht\'s!“ startet in die Spielwelt.',
      );
      expect(
        tester.takeException(),
        isNull,
        reason: '$wo: Auch beim Start in die Spielwelt tritt keine '
            'Exception auf.',
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  // -------------------------------------------------------------------------
  // Tablet 1280×800 (AK2: „bleibt wie bisher“ – die Goldens vergleicht die
  // Factory): derselbe Ablauf, die Tablet-Werte der Spezifikation (Rakete
  // 180, Kopf-Rakete 74, Abstand 24) und das Bildschirmfoto zum Vergleich
  // -------------------------------------------------------------------------

  testWidgets(
    'Start-Begrüßung auf dem Tablet (quer_1280x800 mit Systemleisten): App mit '
    'Spielstand öffnen → Haus-Knopf → Begrüßung, Rakete und „Los geht\'s!“ wie '
    'bisher (Rakete 180, Kopf-Rakete 74, 24 dp Abstand), getrennt und '
    'vollständig im Bild → „Los geht\'s!“ startet in die Spielwelt',
    (tester) async {
      const groesse = tabletQuerKleinMitInsets;
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      setzePruefViewport(tester, groesse);
      final wo = 'Start-Begrüßung auf ${groesse.name}';

      await appMitSpielstandOeffnen(tester);
      await zurBegruessung(tester);
      waechter.stoppen();

      pruefeBegruessung(
        tester,
        groesse: groesse,
        rakete: 180,
        kopfRakete: 74,
        abstand: AppSpacing.s24,
      );
      waechter.pruefen();
      expect(
        tester.takeException(),
        isNull,
        reason: '$wo: Beim Aufbau der Begrüßung tritt keine Exception auf.',
      );

      // Bildschirmfoto für den Owner (kein Kriterium).
      await foto(tester, 'ap1-start-begruessung-${groesse.name}');

      // Weiter wie das Kind: „Los geht's!“ → Spielwelt.
      await tester.tap(knopfFinder);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: '$wo: „Los geht\'s!“ startet in die Spielwelt.',
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
