import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/screens/world/world_screen.dart';
import 'package:muenzrakete/ui/theme.dart';

import 'helpers/spiel_oeffnen.dart';
import 'helpers/ui_checks.dart';

/// Zentrales Design-System (UI-Überholung AP1): Token-Konsistenz und
/// Theme-Zentralität – alle Screens rendern unter dem ThemeData aus
/// `lib/ui/theme.dart`, die 48-dp-Grenze ist für Widgets UND Tests dieselbe
/// Konstante.
///
/// Theme-Zentralität (UI-Überholung AP6, Kriterium 18): Alle fünf
/// Screen-Gruppen rendern unter dem zentralen ThemeData. Jede Gruppe wird
/// über den echten Ablauf geöffnet (dieselben Helfer wie die UI-Tests:
/// Charakter erstellen bzw. Spielstand anlegen → Spielwelt → Ort →
/// Auswahl-Karte, auf der kleinsten Zielauflösung 1280×800 (Querformat, so
/// läuft die App auf den Tablets), damit jede Navigation
/// wirklich treffbar ist) und dann geprüft:
///
/// - Das von der App gesetzte Theme entspricht `buildAppTheme()` in allen
///   Token-Feldern (Farben, Flächen, Text, Button-Minima aus `AppTouch`).
/// - Das am Screen **wirksame** Theme (`Theme.of`) trägt dieselben Werte –
///   `Theme.of` liefert eine lokalisierte Ableitung der installierten
///   Daten, deshalb wird wert-, nicht instanzgleich geprüft.
/// - `Theme`-Widgets innerhalb eines Screens dürfen das zentrale Theme
///   höchstens weiterreichen, nie durch eigene Werte ersetzen.
///
/// Eine Datei für beide Themen (früher `theme_test.dart` und
/// `theme_zentralitaet_test.dart`): ein Kompilier- und Startvorgang weniger
/// im `flutter test`-Lauf, gleiche Prüfungen.
void main() {
  group('Design-Tokens', () {
    test('Touch-Minima entsprechen der Owner-Entscheidung (Variante A)', () {
      expect(AppTouch.min, 48, reason: '48 dp hart geprüft.');
      expect(AppTouch.comfort, 56, reason: '56 dp Design-Ziel Haupt-Buttons.');
    });

    test('Ecken, Abstände und Schatten-Ebenen sind vollständig definiert', () {
      expect(AppRadius.chip, 12);
      expect(AppRadius.button, 16);
      expect(AppRadius.karte, 24);
      expect(AppRadius.panel, 32);
      expect(AppRadius.balken, 6,
          reason: 'Pillendung des schmalen Fortschrittsbalkens (XP-Balken '
              'im HUD, seit AP6 Token).');
      expect(AppShadows.karte, hasLength(1), reason: 'E1 Karte.');
      expect(AppShadows.dialog, hasLength(1), reason: 'E2 Dialog.');
      expect(AppSpacing.s4, 4);
      expect(AppSpacing.s48, 48);
    });

    test('Bereichsfarben wiederholen zyklisch (Wegfindung über Farbe)', () {
      expect(AppColors.bereich(0), AppColors.blau);
      expect(AppColors.bereich(1), AppColors.violett);
      expect(AppColors.bereich(2), AppColors.rosa);
      expect(AppColors.bereich(3), AppColors.gold);
      expect(AppColors.bereich(4), AppColors.blau);
    });

    test('Typografie-Skala: kein Kinder-Text unter 16 pt', () {
      for (final stil in [
        AppText.display,
        AppText.titel,
        AppText.karte,
        AppText.fliess,
        AppText.fliessFett,
      ]) {
        expect(stil.fontSize, greaterThanOrEqualTo(16),
            reason: 'Bleibender Text für Kinder ist ≥ 16 pt.');
      }
      expect(AppText.hinweis.fontSize, 14,
          reason: 'Hinweis-Größe ist rein begleitend (nur für Erwachsene).');
      expect(AppText.display.height, AppText.hoehe);
      expect(AppText.zahl.fontSize, inInclusiveRange(40, 56),
          reason: 'Zahlen ab Stufe 3 stehen im Entwurfsbereich 40–56 sp '
              '(Issue „Sechs neue Welten“, Abschnitt 5 Typografie).');
      expect(AppText.zahl.height, AppText.hoehe,
          reason: 'Auch die Zahl nutzt die Zeilenhöhe der Skala.');
    });
  });

  group('buildAppTheme', () {
    test('Theme kommt ausschließlich aus den App-Tokens', () {
      final theme = buildAppTheme();
      expect(theme.scaffoldBackgroundColor, AppColors.hintergrund);
      expect(theme.colorScheme.primary, AppColors.primaer);
      expect(theme.colorScheme.error, AppColors.fehler);
      expect(theme.textTheme.bodyLarge?.color, AppColors.text);
    });

    testWidgets(
      'Die App nutzt das zentrale ThemeData (Screens rendern darunter)',
      (tester) async {
        await tester.pumpWidget(MuenzRaketeApp(
          sound: FakeSoundService(),
          sprache: FakeSpeechService(),
          persistenz: InMemoryPersistence(),
        ));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(app.theme?.scaffoldBackgroundColor, AppColors.hintergrund,
            reason: 'Die App nutzt buildAppTheme() aus lib/ui/theme.dart.');
        expect(app.theme?.colorScheme.primary, AppColors.primaer);
      },
    );
  });

  /// Felder, die das zentrale ThemeData aus den Tokens bestimmt.
  void pruefeThemeAusTokens(ThemeData t, String wo) {
    expect(t.scaffoldBackgroundColor, AppColors.hintergrund,
        reason: '$wo: Hintergrund kommt aus AppColors.hintergrund.');
    expect(t.colorScheme.primary, AppColors.primaer,
        reason: '$wo: Primärfarbe kommt aus AppColors.primaer.');
    expect(t.colorScheme.surface, AppColors.karte,
        reason: '$wo: Kartenfläche kommt aus AppColors.karte.');
    expect(t.colorScheme.error, AppColors.fehler,
        reason: '$wo: Fehlerfarbe kommt aus AppColors.fehler.');
    expect(t.textTheme.bodyLarge?.color, AppColors.text,
        reason: '$wo: Textfarbe kommt aus AppColors.text.');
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

  void pruefeZentralesTheme(
    WidgetTester tester,
    Finder bildflaeche,
    String name,
  ) {
    final gesetzt = tester.widget<MaterialApp>(find.byType(MaterialApp)).theme;
    expect(gesetzt, isNotNull,
        reason: 'Die App setzt das ThemeData aus lib/ui/theme.dart.');
    pruefeThemeAusTokens(gesetzt!, 'das von der App gesetzte ThemeData');

    pruefeThemeAusTokens(
      Theme.of(tester.element(bildflaeche)),
      '$name (wirksames Theme)',
    );

    for (final theme in tester.widgetList<Theme>(
      find.descendant(of: bildflaeche, matching: find.byType(Theme)),
    )) {
      pruefeThemeAusTokens(theme.data, '$name (Theme im Screen)');
    }
  }

  group('Kriterium 18: Screen-Gruppen unter dem zentralen ThemeData', () {
    /// Kleinste Zielauflösung (Querformat) – wie in den UI-Tests, damit
    /// jede Navigation auf einer realen Fläche stattfindet.
    void zielFlaeche(WidgetTester tester) {
      alsAufloesung(tester, const Size(1280, 800));
    }

    testWidgets('Spielwelt-Übersicht', (tester) async {
      zielFlaeche(tester);
      await appStarten(tester);
      await erstenCharakterErstellen(tester);
      pruefeZentralesTheme(
        tester,
        find.byType(WorldScreen),
        'Die Spielwelt-Übersicht',
      );
    });

    group('Minispiele', () {
      setUp(GeldstadtSortieren.rundeZuruecksetzen);

      for (final (name, ort, karte, screen) in const [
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
          'Sparabenteuer: Werfen',
          Key('ort_karte_bank'),
          Key('spiel_karte_sparabenteuer_werfen'),
          Key('spiel_screen_sparabenteuer_werfen'),
        ),
      ]) {
        testWidgets(name, (tester) async {
          zielFlaeche(tester);
          await minigameOeffnen(
            tester,
            ortKartenKey: ort,
            spielKartenKey: karte,
            spielScreenKey: screen,
          );
          pruefeZentralesTheme(tester, find.byKey(screen), name);
        });
      }

      testWidgets('Minispiel-Auswahl im Ort', (tester) async {
        zielFlaeche(tester);
        await appStarten(tester);
        await erstenCharakterErstellen(tester);
        await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        pruefeZentralesTheme(
          tester,
          find.byKey(const Key('ort_screen_geldstadt')),
          'Die Minispiel-Auswahl der Geldstadt',
        );
      });
    });

    testWidgets('Charakter (Garderobe)', (tester) async {
      zielFlaeche(tester);
      await garderobeOeffnen(tester);
      pruefeZentralesTheme(
        tester,
        find.byKey(const Key('ankleide_screen')),
        'Die Garderobe',
      );
    });

    testWidgets('Sparschwein/Bank', (tester) async {
      zielFlaeche(tester);
      await bankOeffnen(tester);
      pruefeZentralesTheme(
        tester,
        find.byKey(const Key('ort_screen_bank')),
        'Die Bank',
      );
    });

    testWidgets('Belohnungen: Belohnungs-Karte über dem Minispiel',
        (tester) async {
      zielFlaeche(tester);
      await belohnungOeffnen(tester);
      pruefeZentralesTheme(
        tester,
        find.byKey(const Key('belohnung')),
        'Die Belohnungs-Karte',
      );
      pruefeZentralesTheme(
        tester,
        find.byKey(const Key('spiel_screen_einkaufsladen_bezahlen')),
        'Das Minispiel unter der Belohnungs-Karte',
      );
    });

    testWidgets('Belohnungen: Level-Feier über der Spielwelt',
        (tester) async {
      zielFlaeche(tester);
      await levelFeierOeffnen(tester);
      pruefeZentralesTheme(
        tester,
        find.byKey(const Key('levelup_feier')),
        'Die Level-Feier',
      );
      pruefeZentralesTheme(
        tester,
        find.byType(WorldScreen),
        'Die Spielwelt unter der Level-Feier',
      );
    });
  });
}
