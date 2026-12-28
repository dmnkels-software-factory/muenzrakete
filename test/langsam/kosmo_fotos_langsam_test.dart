@Tags(['langsam'])
library;

import 'package:flutter/widgets.dart' show Key;
import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/core/registry/place_registry.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';

import '../helfer/companion_pruefung.dart';
import '../ui/helpers/minispiel_faelle.dart';
import '../ui/helpers/ui_checks.dart' show pumpeFuerGolden;

/// Bildschirmfotos der Orte und Minispiele mit mehrzeiligem Kosmo-Text in den
/// weiteren Viewports (Issue „Testsuite verschlanken“, AP1): Hochformat und
/// Querformat 1280×800 ([fotoViewportsLangsam]) – dieselben Fotos wie im
/// normalen Lauf, nur in den anderen Auflösungen.
///
/// Diese Datei trägt das Tag `langsam` (deklariert in `dart_test.yaml`) und
/// läuft deshalb nur vor dem Release: `flutter test --tags langsam`. Der
/// normale Lauf (`flutter test --exclude-tags langsam`) macht je Screen
/// genau ein Foto im Viewport der Zielgeräte
/// (`test/ui/orte_kosmo_frei_test.dart`,
/// `test/ui/minispiele_kosmo_frei_test.dart`).
///
/// Die Fotos sind keine Vergleiche: Sie werden immer geschrieben (nach
/// `build/abnahme-bilder/`, nicht committet) und lassen keinen Test
/// scheitern – sie zeigen die reservierte Kosmo-Fläche (Fußzeile hoch,
/// Seitenpalte quer) für die Ansicht im Build. Die Layout-Regeln selbst
/// prüfen die ungetaggten Kosmo-Tests in allen vier Viewports.
void main() {
  // Deterministische Aufgaben für die Geldstadt, wie in
  // minispiele_kosmo_frei_test.dart.
  setUp(GeldstadtSortieren.rundeZuruecksetzen);

  setUpAll(() {
    autoUpdateGoldenFiles = true;
  });

  group('Fotos (langsam): Orte mit mehrzeiligem Hinweis', () {
    for (final ort in placeRegistry.places) {
      for (final viewport in fotoViewportsLangsam) {
        testWidgets(
          'Foto Ort „${ort.name}“ mit mehrzeiligem Kosmo-Text – ${viewport.name}',
          (tester) async {
            companionViewportSetzen(tester, viewport);
            await ortMitKosmoTextOeffnen(tester, ort.id);
            await pumpeFuerGolden(tester);
            await expectLater(
              find.byKey(Key('ort_screen_${ort.id}')),
              matchesGoldenFile(
                '../../build/abnahme-bilder/'
                'ap1-ort-${ort.id}-${viewport.name}.png',
              ),
            );
          },
        );
      }
    }
  });

  group('Fotos (langsam): Minispiele mit mehrzeiligem Hinweis', () {
    for (final spiel in minispiele) {
      for (final viewport in fotoViewportsLangsam) {
        testWidgets(
          'Foto ${spiel.name} mit mehrzeiligem Kosmo-Text – ${viewport.name}',
          (tester) async {
            companionViewportSetzen(tester, viewport);
            await minigameMitKosmoTextOeffnen(
              tester,
              ortKartenKey: spiel.ortKarte,
              spielKartenKey: spiel.auswahlKarte,
              spielScreenKey: spiel.screen,
            );
            await pumpeFuerGolden(tester);
            await expectLater(
              find.byKey(spiel.screen),
              matchesGoldenFile(
                '../../build/abnahme-bilder/'
                'ap2-minispiel-${spiel.ortId}-${viewport.name}.png',
              ),
            );
          },
        );
      }
    }
  });
}
