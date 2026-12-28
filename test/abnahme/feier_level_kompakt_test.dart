import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/ui/widgets/rocket.dart';

import '../helfer/bild_pixels.dart' show bilderAufloesen;
import '../helfer/layout_check.dart'
    show setzePruefViewport, tabletQuerKleinMitInsets;
import '../helfer/pruefgroessen.dart';
import '../ui/helpers/ui_checks.dart' show LayoutWaechter;
import 'ui2t2_kit.dart' show fotografieren;

/// Abnahme AP1 des Blockers „Beim Level-Aufstieg liegt ‚Weiter!‘ außerhalb
/// des Bildes, das Kind hängt fest“ (#106): Die Level-Aufstiegs-Feier passt
/// auf dem Pixel 7 Pro (891×411 dp) komplett ins Bild, zeigt nur eine Rakete
/// und lässt sich überall antippen.
///
/// Akzeptanzkriterien des Arbeitspakets (AP1):
///
/// - AK1: „Bei 891×411 dp, mit Status- und Gestenleiste, liegen ‚Weiter!‘,
///   beide Textzeilen und die Karte vollständig im sichtbaren Bereich.“
///   [test]
/// - AK2: „In der Level-Aufstiegs-Feier ist genau eine Rakete zu sehen.“
///   [test] – im kompakten Layout, in dem das separate Kosmo-Bild (die
///   „zweite Rakete“ aus dem Issue) entfällt (Issue, Schritt 3); die große
///   Ansicht bleibt laut Schritt 5 unverändert.
/// - AK3: „Ein Tipp an beliebiger Stelle auf der Feier beendet sie; der
///   Aufstieg ist abgeschlossen und das Spiel läuft weiter.“ [test]
/// - AK4: „Der Test aus AK1 schlägt gegen den Stand vor dieser Korrektur
///   (cbb7dde, Version 0.2.0) fehl und ist nach der Korrektur grün.“ [test]
///   – der AK1-Test selbst; sein roter Lauf gegen den alten Stand (ohne die
///   Korrektur: „Weiter!“ unter dem Bildrand) ist von der Rolle Test
///   ausgeführt und im Issue dokumentiert.
/// - AK6: „Auf Tablettgröße (z. B. 1280×800 dp) ist die Feier weiterhin
///   vollständig sichtbar.“ [test]
///
/// (AK5 – alter Spielstand nach dem Update – gehört zu AP2.)
///
/// Gespielt wie das Kind es erlebt: Die App wird mit einem fälligen, noch
/// ungefeierten Level-Aufstieg (120 XP → Level 2) geöffnet – so erscheint
/// die Feier nach dem Laden als Overlay über der Spielwelt (wie nach „App
/// während der Feier geschlossen“ oder nach der Belohnung des Minispiels).
/// Dann wird die Start-Animation der Rakete Schritt für Schritt angesehen
/// und in jedem Schritt gemessen, was im Bild ist: Karte, Titel „Level 2!“,
/// „Du bist größer geworden!“, die Rakete und „Weiter!“. Am Ende wird das
/// stehende Bild festgehalten (Bildschirmfoto für den Owner, kein Kriterium),
/// die Raketen gezählt und die Feier beendet – per „Weiter!“ oder per Tipp
/// neben der Karte, oben links und unten rechts auf dem Abdunkler –, das
/// Spiel läuft weiter (Ort öffnen), und nach einem Neustart feiert die App
/// nicht noch einmal.
///
/// Zu den Größen (Spezifikation, Annahme „Testgröße“): 891×411 dp gesamt
/// mit je 24 dp für Status- und Gestenleiste – die Anforderung gilt für den
/// verfügbaren Rest, also wird gegen die Safe Area gemessen. Das Tablet
/// (AK6) mit den Systemleisten des Projekts (32 dp Statusleiste, 48 dp
/// Navigationsleiste).
void main() {
  // Bildschirmfotos werden geschrieben, nicht verglichen (kein Kriterium).
  autoUpdateGoldenFiles = true;

  const feier = Key('levelup_feier');
  const karte = Key('levelup_karte');
  const titel = Key('levelup_titel');
  const rakete = Key('levelup_rakete');
  const kosmo = Key('levelup_kosmo');
  const weiter = Key('levelup_weiter');
  final feierFinder = find.byKey(feier);
  final kartenFinder = find.byKey(karte);
  final weiterFinder = find.byKey(weiter);
  final textFinder = find.text('Du bist größer geworden!');

  /// Pixel 7 Pro im Querformat – das Gerät aus dem Issue: 891×411 dp, davon
  /// 24 dp Statusleiste oben und 24 dp Gestenleiste unten.
  const pixel7ProQuer = Pruefgroesse(
    name: 'quer_891x411',
    groesse: Size(891, 411),
    insets: EdgeInsets.only(top: 24, bottom: 24),
  );

  /// Noch kleineres Phone im Querformat (Issue, Test: „Zusätzlich 667x375“)
  /// mit denselben Leisten.
  const kleinesPhoneQuer = Pruefgroesse(
    name: 'quer_667x375',
    groesse: Size(667, 375),
    insets: EdgeInsets.only(top: 24, bottom: 24),
  );

  /// Die beiden kompakten Prüfgrößen des Issues.
  const kompakteGroessen = [pixel7ProQuer, kleinesPhoneQuer];

  /// Tablettgröße (AK6: „z. B. 1280×800 dp“) mit den Tablet-Systemleisten
  /// des Projekts.
  const tablet = tabletQuerKleinMitInsets;

  /// Der zweite Text der Karte.
  const zweiterText = 'Du bist größer geworden!';

  String kurz(Rect r) =>
      '(${r.left.toStringAsFixed(1)}, ${r.top.toStringAsFixed(1)})–'
      '(${r.right.toStringAsFixed(1)}, ${r.bottom.toStringAsFixed(1)})';

  /// Liegt [innen] auf allen Seiten vollständig in [aussen] (Toleranz eines
  /// halben Pixels für gerundete Kanten)?
  bool liegtIn(Rect innen, Rect aussen) =>
      innen.left >= aussen.left - 0.5 &&
      innen.right <= aussen.right + 0.5 &&
      innen.top >= aussen.top - 0.5 &&
      innen.bottom <= aussen.bottom + 0.5;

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
  /// der App sind aufgelöst. Meldet die Persistenz (für den Neustart und den
  /// gespeicherten Spielstand) und ob die Feier erschienen ist – die
  /// Erwartung prüft der Test selbst, nachdem der Layout-Wächter abgeschlossen
  /// ist.
  Future<({InMemoryPersistence persistenz, bool da})> feierOeffnen(
    WidgetTester tester,
  ) async {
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
    // Erster Ticker-Schlag (Startzeit, die Rakete steht am Start ihrer
    // Bewegung), dann die PNGs der App im echten Event-Loop auflösen.
    await tester.pump();
    await bilderAufloesen(tester);
    return (persistenz: persistenz, da: da);
  }

  /// Die Messung von AK1 und AK6: Jedes Element der Feier steht im Baum und
  /// liegt vollständig in [bereich] (nichts abgeschnitten). [mitKosmo] – ob
  /// das separate Kosmo-Bild dazu gehört (Tablet) oder nicht (kompakt).
  void pruefeImBild(
    WidgetTester tester,
    Rect bereich,
    String wo, {
    required bool mitKosmo,
  }) {
    final elemente = <String, Rect>{
      '„Weiter!“': tester.getRect(weiterFinder),
      'Titel „Level 2!“': tester.getRect(find.byKey(titel)),
      '„$zweiterText“': tester.getRect(textFinder),
      'Karte': tester.getRect(kartenFinder),
      'Rakete': tester.getRect(find.byKey(rakete)),
      if (mitKosmo) 'Kosmo': tester.getRect(find.byKey(kosmo)),
    };
    for (final eintrag in elemente.entries) {
      expect(
        liegtIn(eintrag.value, bereich),
        isTrue,
        reason: '$wo: ${eintrag.key} liegt vollständig im sichtbaren Bereich '
            '– ${kurz(eintrag.value)} in ${kurz(bereich)} (AK1/AK6).',
      );
    }
    expect(
      weiterFinder.hitTestable(),
      findsOneWidget,
      reason: '$wo: „Weiter!“ ist treffbar – ein Tap träfe den Knopf.',
    );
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

  /// Spult die laufende Start-Animation der Rakete Schritt für Schritt vor
  /// (Schritte von 40 ms) und prüft in jedem Schritt, dass alles im Bild
  /// bleibt. Meldet die Zahl der Schritte.
  Future<int> flugAnsehen(
    WidgetTester tester,
    Rect bereich,
    String wo, {
    required bool mitKosmo,
  }) async {
    var schritte = 0;
    while (tester.hasRunningAnimations && schritte < 300) {
      await tester.pump(const Duration(milliseconds: 40));
      schritte++;
      pruefeImBild(tester, bereich, '$wo, Schritt $schritte', mitKosmo: mitKosmo);
    }
    return schritte;
  }

  /// Nach dem Beenden der Feier („Weiter!“ oder Tipp): Die Feier ist weg,
  /// das HUD zeigt das neue Level, der Aufstieg ist im Spielstand als
  /// gefeiert gesichert, nach einem Neustart feiert die App nicht noch
  /// einmal – und das Spiel läuft weiter: Das Kind kann einen Ort öffnen.
  Future<void> pruefeWeiterGespielt(
    WidgetTester tester,
    InMemoryPersistence persistenz,
    String wo,
  ) async {
    expect(
      feierFinder,
      findsNothing,
      reason: '$wo: Die Feier ist beendet.',
    );
    expect(
      find.text('Level 2'),
      findsOneWidget,
      reason: '$wo: Das HUD zeigt nach der Feier das neue Level.',
    );
    final stand = await GameState.laden(persistenz);
    expect(
      stand.levelAufstiegAusstehend,
      isFalse,
      reason: '$wo: Der Aufstieg ist abgeschlossen – im gespeicherten '
          'Spielstand wartet keine Feier mehr (sonst käme sie zurück).',
    );
    expect(
      stand.level,
      2,
      reason: '$wo: Der Spielstand hat das neue Level 2.',
    );

    // Neustart der App (neue Sitzung, Spielstand aus der Persistenz): Die
    // Feier kommt nicht wieder.
    await tester.pumpWidget(
      MuenzRaketeApp(
        sitzung: 1,
        sound: FakeSoundService(),
        sprache: FakeSpeechService(),
        persistenz: persistenz,
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      feierFinder,
      findsNothing,
      reason: '$wo: Nach dem Neustart feiert die App den Aufstieg nicht '
          'noch einmal – das Kind hängt nicht fest.',
    );
    expect(
      find.text('Level 2'),
      findsOneWidget,
      reason: '$wo: Das HUD zeigt nach dem Neustart weiter Level 2.',
    );

    // Das Spiel läuft weiter: Ein Tap öffnet einen Ort.
    final ortKarte = find.byKey(const Key('ort_karte_geldstadt'));
    expect(
      ortKarte.hitTestable(),
      findsOneWidget,
      reason: '$wo: Die Spielwelt ist nach der Feier bedienbar.',
    );
    await tester.tap(ortKarte);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ort_screen_geldstadt')),
      findsOneWidget,
      reason: '$wo: Nach der Feier öffnet ein Tap den Ort – das Spiel läuft '
          'weiter.',
    );
  }

  // -------------------------------------------------------------------------
  // AK1 + AK2 (+ AK4: derselbe Test, rot gegen den Stand vorher): 891×411 und
  // 667×375 mit Status- und Gestenleiste – Feier von ihrem Erscheinen bis zum
  // stehenden Bild angesehen, alles im Bild, genau eine Rakete, „Weiter!“
  // schließt, das Spiel läuft weiter
  // -------------------------------------------------------------------------

  for (final groesse in kompakteGroessen) {
    testWidgets(
      'AK1/AK2/AK4 Level-Feier auf dem Phone (${groesse.name}, mit Status- und '
      'Gestenleiste): App mit fälligem Aufstieg öffnen → die Feier erscheint → '
      '„Weiter!“, beide Textzeilen, Karte und Rakete liegen von Anfang bis Ende '
      'der Animation vollständig im sichtbaren Bereich → genau eine Rakete → '
      'Weiter! schließt die Feier, das HUD zeigt Level 2, nach Neustart keine '
      'zweite Feier, ein Tap öffnet einen Ort',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        setzePruefViewport(tester, groesse);
        final (persistenz: persistenz, da: da) = await feierOeffnen(tester);
        // Layout-Fehler des Aufbaus melden und den Wächter beenden, bevor die
        // Prüfungen beginnen: Solange er `FlutterError.onError` ersetzt, kann
        // der Test-Rahmen einen scheiternden `expect` nicht melden und wartet
        // bis zum Timeout.
        waechter.pruefen();

        final wo = 'Level-Feier auf ${groesse.name}';
        final sichtbar = groesse.safeArea;
        expect(
          tester.view.devicePixelRatio,
          1.0,
          reason: '$wo: Logische Pixel bei devicePixelRatio 1.',
        );
        expect(
          da,
          isTrue,
          reason: '$wo: Nach dem Laden erscheint die Spielwelt mit der '
              'Level-Feier (der Aufstieg wartet im Spielstand).',
        );
        expect(
          find.text('Level 2!'),
          findsOneWidget,
          reason: '$wo: 120 XP – die Feier feiert Level 2.',
        );
        expect(
          textFinder,
          findsOneWidget,
          reason: '$wo: Der zweite Text steht in der Karte.',
        );
        expect(
          weiterFinder,
          findsOneWidget,
          reason: '$wo: „Weiter!“ steht in der Karte.',
        );

        // --- Anfang: Die Rakete sitzt auf der Kartenoberkante, die
        // Start-Animation läuft; schon jetzt ist alles im Bild.
        expect(
          tester.hasRunningAnimations,
          isTrue,
          reason: '$wo: Die Start-Animation der Rakete läuft beim Erscheinen '
              'noch – sie wird Schritt für Schritt angesehen.',
        );
        final anfangsRakete = tester.getRect(find.byKey(rakete));
        final anfangsKarte = tester.getRect(kartenFinder);
        expect(
          anfangsRakete.overlaps(anfangsKarte),
          isTrue,
          reason: '$wo: Die Rakete ${kurz(anfangsRakete)} sitzt auf der '
              'Kartenoberkante ${kurz(anfangsKarte)}.',
        );
        pruefeImBild(tester, sichtbar, '$wo, Anfang der Animation', mitKosmo: false);

        // --- Flug: in jedem Schritt der Animation bleibt alles im Bild.
        final schritte = await flugAnsehen(
          tester,
          sichtbar,
          wo,
          mitKosmo: false,
        );
        expect(
          schritte,
          greaterThan(0),
          reason: '$wo: Die Start-Animation war beim Erscheinen noch nicht '
              'vorbei – sie wurde Schritt für Schritt angesehen.',
        );
        expect(
          tester.hasRunningAnimations,
          isFalse,
          reason: '$wo: Die Start-Animation ist endlich – geprüft wird das '
              'stehende Bild.',
        );

        // --- Ende: das stehende Bild.
        pruefeImBild(tester, sichtbar, '$wo, Ende', mitKosmo: false);
        final endeKarte = tester.getRect(kartenFinder);
        final endeWeiter = tester.getRect(weiterFinder);
        final endeRakete = tester.getRect(find.byKey(rakete));
        expect(
          liegtIn(endeWeiter, endeKarte),
          isTrue,
          reason: '$wo (AK1): „Weiter!“ ${kurz(endeWeiter)} liegt innerhalb '
              'der Karte ${kurz(endeKarte)}.',
        );
        expect(
          endeRakete.overlaps(endeKarte),
          isTrue,
          reason: '$wo: Die Rakete ${kurz(endeRakete)} sitzt am Ende auf der '
              'Kartenoberkante ${kurz(endeKarte)}.',
        );

        // Bildschirmfoto für den Owner (kein Kriterium).
        await foto(tester, 'ap1-level-feier-${groesse.name}');

        // --- AK2: Genau eine Rakete – die auf der Karte. Das separate
        // Kosmo-Bild (die „zweite Rakete“ aus dem Issue) fehlt.
        expect(
          find.byKey(kosmo),
          findsNothing,
          reason: '$wo (AK2): Das separate Kosmo-Bild (die „zweite Rakete“ '
              'aus dem Issue) fehlt im kompakten Layout – oben und unten '
              'standen sonst zwei gleiche Raketen übereinander.',
        );
        expect(
          find.descendant(of: feierFinder, matching: find.byType(Rakete)),
          findsOneWidget,
          reason: '$wo (AK2): Genau eine Rakete ist zu sehen – die auf der '
              'Karte.',
        );
        // Die Rakete ist Kosmo (`assets/images/kosmo.png`, siehe `Rakete`):
        // Genau ein Kosmo-Bild in der Feier heißt genau eine Rakete – vor der
        // Korrektur standen deren zwei übereinander (Kosmo über der Karte
        // plus die Rakete auf der Karte).
        expect(
          find.descendant(
            of: feierFinder,
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Image &&
                  w.image is AssetImage &&
                  (w.image as AssetImage).assetName == 'assets/images/kosmo.png',
            ),
          ),
          findsOneWidget,
          reason: '$wo (AK2): In der Feier ist genau ein Raketen-Bild '
              '(kosmo.png) zu sehen – nicht zwei übereinander.',
        );

        // --- „Weiter!“ schließt die Feier; das Spiel läuft weiter.
        await tester.tap(weiterFinder);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await pruefeWeiterGespielt(tester, persistenz, '$wo, nach „Weiter!“');
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );
  }

  // -------------------------------------------------------------------------
  // AK3: Ein Tipp an beliebiger Stelle – oben links auf dem Abdunkler, unten
  // rechts auf dem Abdunkler, neben der Karte – beendet die Feier; der
  // Aufstieg ist abgeschlossen, das Spiel läuft weiter (891×411), einmal neben
  // der Karte auf dem Tablet (1280×800)
  // -------------------------------------------------------------------------

  testWidgets(
    'AK3 Level-Feier auf dem Pixel 7 Pro (quer_891x411): Ein Tipp oben links '
    'auf dem Abdunkler, ein Tipp unten rechts und ein Tipp neben der Karte '
    'beenden die Feier jeweils – der Aufstieg ist im Spielstand abgeschlossen, '
    'das HUD zeigt Level 2, nach Neustart keine zweite Feier, ein Tap öffnet '
    'einen Ort',
    (tester) async {
      const groesse = pixel7ProQuer;
      final sichtbar = groesse.safeArea;
      final stellen = <(String, Offset Function(Rect karte))>[
        (
          'oben links auf dem Abdunkler',
          (_) => Offset(sichtbar.left + 8, sichtbar.top + 8),
        ),
        (
          'unten rechts auf dem Abdunkler',
          (_) => Offset(sichtbar.right - 8, sichtbar.bottom - 8),
        ),
        ('neben der Karte', (karte) => Offset(karte.left / 2, karte.center.dy)),
      ];

      for (final (name, stelle) in stellen) {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        setzePruefViewport(tester, groesse);
        final (persistenz: persistenz, da: da) = await feierOeffnen(tester);
        waechter.pruefen();

        final wo = 'Level-Feier auf ${groesse.name}, Tipp $name';
        expect(
          da,
          isTrue,
          reason: '$wo: Die Feier ist erschienen (der Aufstieg wartet im '
              'Spielstand).',
        );
        final karteRect = tester.getRect(kartenFinder);
        final weiterRect = tester.getRect(weiterFinder);
        final tipp = stelle(karteRect);
        expect(
          karteRect.contains(tipp),
          isFalse,
          reason: '$wo: Die Stelle $tipp liegt außerhalb der Karte '
              '${kurz(karteRect)} – der Tipp trifft nicht die Karte.',
        );
        expect(
          weiterRect.contains(tipp),
          isFalse,
          reason: '$wo: Die Stelle $tipp liegt nicht auf „Weiter!“ '
              '${kurz(weiterRect)} – der Tipp trifft nicht den Knopf.',
        );
        expect(
          sichtbar.contains(tipp),
          isTrue,
          reason: '$wo: Die Stelle $tipp liegt im sichtbaren Bereich '
              '${kurz(sichtbar)} – ein Kind kann sie erreichen.',
        );

        // Der Tipp irgendwo auf der Feier.
        await tester.tapAt(tipp);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await pruefeWeiterGespielt(tester, persistenz, '$wo, nach dem Tipp');
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  testWidgets(
    'AK3 Level-Feier auf dem Tablet (quer_1280x800): Ein Tipp neben der Karte '
    'auf dem Abdunkler beendet die Feier – der Aufstieg ist im Spielstand '
    'abgeschlossen, das HUD zeigt Level 2, nach Neustart keine zweite Feier, '
    'ein Tap öffnet einen Ort',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      setzePruefViewport(tester, tablet);
      final (persistenz: persistenz, da: da) = await feierOeffnen(tester);
      waechter.pruefen();

      final wo = 'Level-Feier auf ${tablet.name}, Tipp neben der Karte';
      final sichtbar = tablet.safeArea;
      expect(
        da,
        isTrue,
        reason: '$wo: Die Feier ist erschienen (der Aufstieg wartet im '
            'Spielstand).',
      );
      final karteRect = tester.getRect(kartenFinder);
      final tipp = Offset(karteRect.left / 2, karteRect.center.dy);
      expect(
        karteRect.contains(tipp) ||
            tester.getRect(weiterFinder).contains(tipp),
        isFalse,
        reason: '$wo: Die Stelle $tipp trifft weder die Karte '
            '${kurz(karteRect)} noch „Weiter!“.',
      );
      expect(
        sichtbar.contains(tipp),
        isTrue,
        reason: '$wo: Die Stelle $tipp liegt im sichtbaren Bereich '
            '${kurz(sichtbar)} – die Trefferfläche der Feier reicht bis zum '
            'Rand der Safe Area (die Systemleisten bleiben frei).',
      );

      await tester.tapAt(tipp);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await pruefeWeiterGespielt(tester, persistenz, '$wo, nach dem Tipp');
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  // -------------------------------------------------------------------------
  // AK6: Tablettgröße 1280×800 – die Feier bleibt vollständig sichtbar und
  // unverändert (Kosmo über der Rakete, nichts skaliert)
  // -------------------------------------------------------------------------

  testWidgets(
    'AK6 Level-Feier auf dem Tablet (quer_1280x800 mit Systemleisten): App mit '
    'fälligem Aufstieg öffnen → die Feier erscheint → Kosmo, Rakete, Karte, '
    'beide Textzeilen und „Weiter!“ liegen von Anfang bis Ende der Animation '
    'vollständig im sichtbaren Bereich, nichts ist skaliert → Weiter! schließt '
    'die Feier, das HUD zeigt Level 2',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      setzePruefViewport(tester, tablet);
      final (persistenz: persistenz, da: da) = await feierOeffnen(tester);
      waechter.pruefen();

      final wo = 'Level-Feier auf ${tablet.name}';
      final sichtbar = tablet.safeArea;
      expect(
        da,
        isTrue,
        reason: '$wo: Nach dem Laden erscheint die Spielwelt mit der '
            'Level-Feier (der Aufstieg wartet im Spielstand).',
      );
      expect(
        find.byKey(kosmo),
        findsOneWidget,
        reason: '$wo (AK6): Das Tablet-Layout ist unverändert – Kosmo sitzt '
            'weiter über der Rakete.',
      );

      // Anfang: alles im Bild, die Start-Animation läuft.
      expect(
        tester.hasRunningAnimations,
        isTrue,
        reason: '$wo: Die Start-Animation der Rakete läuft beim Erscheinen '
            'noch – sie wird Schritt für Schritt angesehen.',
      );
      pruefeImBild(tester, sichtbar, '$wo, Anfang der Animation', mitKosmo: true);

      // Flug: in jedem Schritt alles im Bild.
      final schritte = await flugAnsehen(
        tester,
        sichtbar,
        wo,
        mitKosmo: true,
      );
      expect(
        schritte,
        greaterThan(0),
        reason: '$wo: Die Start-Animation war beim Erscheinen noch nicht '
            'vorbei – sie wurde Schritt für Schritt angesehen.',
      );
      expect(
        tester.hasRunningAnimations,
        isFalse,
        reason: '$wo: Die Start-Animation ist endlich – geprüft wird das '
            'stehende Bild.',
      );

      // Ende: das stehende Bild – alles im Bild.
      pruefeImBild(tester, sichtbar, '$wo, Ende', mitKosmo: true);
      final karteRect = tester.getRect(kartenFinder);
      final kosmoRect = tester.getRect(find.byKey(kosmo));
      final raketeRect = tester.getRect(find.byKey(rakete));
      expect(
        kosmoRect.overlaps(karteRect) || kosmoRect.overlaps(raketeRect),
        isFalse,
        reason: '$wo (AK6): Kosmo ${kurz(kosmoRect)} steht über der Rakete, '
            'nicht auf der Karte ${kurz(karteRect)} – das Tablet-Layout ist '
            'unverändert.',
      );

      // Unverändert: Auf dem Tablet greift keine Skalierung – die Karte wird
      // in ihrer Layoutgröße gezeichnet.
      final layoutGroesse = tester.getSize(kartenFinder);
      expect(
        (karteRect.width - layoutGroesse.width).abs() < 0.01 &&
            (karteRect.height - layoutGroesse.height).abs() < 0.01,
        isTrue,
        reason: '$wo (AK6): Auf dem Tablet ist die Feier nicht skaliert – '
            'gezeichnet ${kurz(karteRect)}, Layout $layoutGroesse.',
      );

      // Bildschirmfoto für den Owner (kein Kriterium).
      await foto(tester, 'ap1-level-feier-${tablet.name}');

      // „Weiter!“ schließt die Feier; das Spiel läuft weiter.
      await tester.tap(weiterFinder);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await pruefeWeiterGespielt(tester, persistenz, '$wo, nach „Weiter!“');
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
