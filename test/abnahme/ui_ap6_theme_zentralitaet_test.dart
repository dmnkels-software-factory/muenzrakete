import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/theme.dart';

import 'ui_kit.dart';

/// Abnahme der UI-Überholung, AP6 – QA-Abschluss.
///
/// Akzeptanzkriterium der Spezifikation (UI-Überholung):
///
/// - **Kriterium 18:** „Alle fünf Screen-Gruppen rendern unter dem zentralen
///   ThemeData aus `lib/ui/theme.dart` (Widget-Test je Screen).“ [test]
///
/// Jede Screen-Gruppe wird wie von einem Kind bedient über den echten Ablauf
/// geöffnet (App mit Spielstand starten → Spielwelt → Ort antippen →
/// Auswahl-Karte starten bzw. Garderoben-Knopf antippen; die Belohnungs-Karte
/// wird erspielt, die Level-Feier durch ausstehenden Aufstieg geöffnet). Dann
/// wird je Screen geprüft:
///
/// - Die App setzt überhaupt ein ThemeData (aus `buildAppTheme()`).
/// - Das am Screen **wirksame** Theme (`Theme.of`) trägt in allen Token-Feldern
///   die Werte aus `lib/ui/theme.dart` (Farben, Schrift, Button-Minima).
/// - Kein `Theme`-Widget im Baum ersetzt das zentrale Theme durch eigene
///   Werte – Wertevergleich gegen die Tokens, denn `Theme.of` liefert eine
///   lokalisierte Ableitung.
void main() {
  /// Token-Felder, die das zentrale ThemeData laut Design-System füllen muss.
  void pruefeThemeTokens(ThemeData t, String wo) {
    expect(t.scaffoldBackgroundColor, AppColors.hintergrund,
        reason: '$wo: Hintergrund muss AppColors.hintergrund sein.');
    expect(t.colorScheme.primary, AppColors.primaer,
        reason: '$wo: Primärfarbe muss AppColors.primaer sein.');
    expect(t.colorScheme.secondary, AppColors.blau,
        reason: '$wo: Sekundärfarbe muss AppColors.blau sein.');
    expect(t.colorScheme.surface, AppColors.karte,
        reason: '$wo: Kartenfläche muss AppColors.karte sein.');
    expect(t.colorScheme.error, AppColors.fehler,
        reason: '$wo: Fehlerfarbe muss AppColors.fehler sein.');
    expect(t.textTheme.bodyLarge?.color, AppColors.text,
        reason: '$wo: Textfarbe muss AppColors.text sein.');
    expect(t.textTheme.bodyLarge?.fontFamily, AppText.fontFamily,
        reason: '$wo: Schrift muss die zentrale AppText.fontFamily sein.');
    expect(
      t.elevatedButtonTheme.style?.minimumSize?.resolve(const {}),
      const Size(64, AppTouch.comfort),
      reason: '$wo: Haupt-Buttons mindestens 64×56 dp (AppTouch.comfort).',
    );
    expect(
      t.iconButtonTheme.style?.minimumSize?.resolve(const {}),
      const Size.square(AppTouch.min),
      reason: '$wo: Icon-Buttons mindestens 48×48 dp (AppTouch.min).',
    );
  }

  /// Prüft Kriterium 18 für den gerade geöffneten Screen [bereich]:
  /// zentrales ThemeData gesetzt, wirksames Theme davon, kein eigenes Theme.
  void pruefeZentralesTheme(WidgetTester tester, Finder bereich, String name) {
    final gesetzt = tester.widget<MaterialApp>(find.byType(MaterialApp)).theme;
    expect(gesetzt, isNotNull,
        reason: 'Die App muss das ThemeData aus lib/ui/theme.dart setzen.');
    pruefeThemeTokens(gesetzt!, 'das von der App gesetzte ThemeData');

    pruefeThemeTokens(
      Theme.of(tester.element(bereich)),
      '$name (wirksames Theme)',
    );

    // Kein Screen darf das zentrale Theme durch ein eigenes ersetzen: Alle
    // Theme-Widgets im Baum (auch die von Overlays/Dialogen) müssen in den
    // Token-Feldern dem zentralen Design-System entsprechen.
    for (final theme
        in tester.widgetList<Theme>(find.byType(Theme)).toList()) {
      pruefeThemeTokens(theme.data, '$name (Theme-Widget im Baum)');
    }
  }

  /// Startet die App wie ein Kind sie öffnet (mit Fakes für Ton und Sprache,
  /// Umgebung „keine“). Fortschritt lässt sich mitgeben, ohne ihn erspielen
  /// zu müssen – geprüft wird der Screen, nicht das Leveln.
  Future<void> appStarten(
    WidgetTester tester, {
    int xp = 0,
    bool levelAufstiegAusstehend = false,
  }) async {
    final persistenz = InMemoryPersistence();
    final stand = GameState(
      persistenz: persistenz,
      xp: xp,
      levelAufstiegAusstehend: levelAufstiegAusstehend,
    );
    await stand.charakterErstellen(const Character());
    await tester.pumpWidget(
      MuenzRaketeApp(
        sound: FakeSoundService(),
        sprache: FakeSpeechService(),
        persistenz: persistenz,
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Zieht per Drag-and-drop (Finger) [von] auf [zu].
  Future<void> ziehe(WidgetTester tester, Finder von, Finder zu) async {
    final start = tester.getCenter(von);
    final ziel = tester.getCenter(zu);
    await tester.dragFrom(start, ziel - start);
  }

  /// Öffnet ein Minispiel über den echten Ablauf: Spielwelt → Ort →
  /// Auswahl-Karte.
  Future<void> minigameOeffnen(
    WidgetTester tester, {
    required Key ortKarte,
    required Key spielKarte,
    required Key spielScreen,
  }) async {
    await appStarten(tester);
    await tester.tap(find.byKey(ortKarte));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(spielKarte));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(spielScreen),
      findsOneWidget,
      reason: 'Die Auswahl-Karte muss das Minispiel öffnen.',
    );
  }

  /// Spielt den Einkauf deterministisch bis zur Belohnungs-Karte: Apfel
  /// (0,50 €) mit der 2-€-Münze bezahlen, dann das Wechselgeld (1 € + 50 ct)
  /// aus der Schublade holen.
  Future<void> belohnungErspielen(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('ort_karte_einkaufsladen')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(
      find.byKey(const Key('spiel_karte_einkaufsladen_bezahlen')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('spiel_screen_einkaufsladen_bezahlen')),
      findsOneWidget,
      reason: 'Die Auswahl-Karte muss das Minispiel öffnen.',
    );
    await tester.tap(find.byKey(const Key('ware_apfel')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await ziehe(
      tester,
      find.byKey(const Key('geldstueck_200')),
      find.byKey(const Key('kasse')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await ziehe(
      tester,
      find.byKey(const Key('schublade_100')),
      find.byKey(const Key('wechselgeld_fach')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await ziehe(
      tester,
      find.byKey(const Key('schublade_50')),
      find.byKey(const Key('wechselgeld_fach')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('belohnung')),
      findsOneWidget,
      reason: 'Der vollständige Einkauf endet in der Belohnungs-Feier.',
    );
  }

  group('AK18: Screen-Gruppen unter dem zentralen ThemeData', () {
    // Kleinste Zielauflösung (Hochformat) – wie in den UI-Tests, damit jede
    // Navigation auf einer realen Fläche stattfindet.
    void zielFlaeche(WidgetTester tester) {
      alsAufloesung(tester, const Size(800, 1280));
    }

    testWidgets('Spielwelt-Übersicht', (tester) async {
      zielFlaeche(tester);
      await appStarten(tester);
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Mit Spielstand startet die App direkt in der Spielwelt.',
      );
      pruefeZentralesTheme(
        tester,
        find.byKey(const Key('welt_zurueck_button')),
        'Die Spielwelt-Übersicht',
      );
    });

    group('Minispiele', () {
      setUp(GeldstadtSortieren.rundeZuruecksetzen);

      testWidgets('Minispiel-Auswahl im Ort Geldstadt', (tester) async {
        zielFlaeche(tester);
        await appStarten(tester);
        await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ort_screen_geldstadt')),
          findsOneWidget,
          reason: 'Die Geldstadt-Kachel muss den Ort öffnen.',
        );
        pruefeZentralesTheme(
          tester,
          find.byKey(const Key('ort_screen_geldstadt')),
          'Die Minispiel-Auswahl der Geldstadt',
        );
      });

      for (final (name, ortKarte, spielKarte, spielScreen) in const [
        (
          'Geldstadt: Münzen sortieren',
          Key('ort_karte_geldstadt'),
          Key('spiel_karte_geldstadt_sortieren'),
          Key('spiel_screen_geldstadt_sortieren'),
        ),
        (
          'Einkaufsladen: Bezahlen',
          Key('ort_karte_einkaufsladen'),
          Key('spiel_karte_einkaufsladen_bezahlen'),
          Key('spiel_screen_einkaufsladen_bezahlen'),
        ),
        (
          'Sparabenteuer: Werfen (über die Bank)',
          Key('ort_karte_bank'),
          Key('spiel_karte_sparabenteuer_werfen'),
          Key('spiel_screen_sparabenteuer_werfen'),
        ),
      ]) {
        testWidgets(name, (tester) async {
          zielFlaeche(tester);
          await minigameOeffnen(
            tester,
            ortKarte: ortKarte,
            spielKarte: spielKarte,
            spielScreen: spielScreen,
          );
          pruefeZentralesTheme(tester, find.byKey(spielScreen), name);
        });
      }
    });

    testWidgets('Charakter (Garderobe)', (tester) async {
      zielFlaeche(tester);
      await appStarten(tester);
      await tester.tap(find.byKey(const Key('charakter_ankleiden_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('ankleide_screen')),
        findsOneWidget,
        reason: 'Der Garderoben-Knopf muss die Garderobe öffnen.',
      );
      pruefeZentralesTheme(
        tester,
        find.byKey(const Key('ankleide_screen')),
        'Die Garderobe',
      );
    });

    testWidgets('Sparschwein/Bank', (tester) async {
      zielFlaeche(tester);
      await appStarten(tester);
      await tester.tap(find.byKey(const Key('ort_karte_bank')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('ort_screen_bank')),
        findsOneWidget,
        reason: 'Die Bank-Kachel muss die Bank öffnen.',
      );
      pruefeZentralesTheme(
        tester,
        find.byKey(const Key('ort_screen_bank')),
        'Die Bank',
      );
    });

    testWidgets('Belohnungen: Belohnungs-Karte über dem Minispiel',
        (tester) async {
      zielFlaeche(tester);
      await appStarten(tester);
      await belohnungErspielen(tester);
      pruefeZentralesTheme(
        tester,
        find.byKey(const Key('belohnung')),
        'Die Belohnungs-Karte',
      );
      // Auch das Minispiel unter dem Overlay bleibt unter dem zentralen
      // Theme (seine Theme-Widgets sind im Baum weiter oben mitgeprüft).
      pruefeZentralesTheme(
        tester,
        find.byKey(const Key('spiel_screen_einkaufsladen_bezahlen')),
        'Das Minispiel unter der Belohnungs-Karte',
      );
    });

    testWidgets('Belohnungen: Level-Feier über der Spielwelt',
        (tester) async {
      zielFlaeche(tester);
      await appStarten(tester, levelAufstiegAusstehend: true);
      expect(
        find.byKey(const Key('levelup_feier')),
        findsOneWidget,
        reason: 'Ein ausstehender Level-Aufstieg wird in der Spielwelt '
            'gefeiert.',
      );
      pruefeZentralesTheme(
        tester,
        find.byKey(const Key('levelup_feier')),
        'Die Level-Feier',
      );
      pruefeZentralesTheme(
        tester,
        find.byKey(const Key('charakter_ankleiden_button')),
        'Die Spielwelt unter der Level-Feier',
      );
    });
  });
}
