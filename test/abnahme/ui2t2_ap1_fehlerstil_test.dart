import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/registry/minigame_registry.dart';
import 'package:muenzrakete/core/registry/place_registry.dart';

import '../helfer/alters_abfrage.dart';
import '../helfer/pruefgroessen.dart';
import 'ui_kit.dart';
import 'ui2t2_kit.dart';

/// Abnahme der UI-Überholung 2 – Teil 2, AP1: Kein Text trägt den Fehlerstil.
///
/// Akzeptanzkriterium 1: „Kein Text trägt den Fehlerstil von Flutter (gelbe
/// doppelte Unterstreichung); in allen Screens hat kein `RenderParagraph`
/// eine unbewusst gesetzte Unterstreichung.“ [test]
///
/// Gespielter Ablauf wie für ein Kind, in allen vier Prüfgrößen:
///
/// 1. **Erster Start:** App öffnen → Charakter gestalten (Frisur-Chip,
///    Haarfarbe, Gesicht-Chip tippen) → Raketen-Button → Spielwelt → jeden
///    Ort antippen →
///    jedes Minispiel öffnen und wieder verlassen → Garderobe → Haus-Button
///    → Start mit Spielstand → zurück in die Spielwelt.
/// 2. **Feiern:** Mit 80 XP starten → Einkaufsladen spielen (Ware wählen,
///    zahlen, Wechselgeld holen) → Belohnung → „Weiter!“ → zurück in der
///    Spielwelt → Level-Feier nach dem Raketen-Flug → „Weiter!“.
///
/// Nach jedem Schritt werden alle gebauten Texte des Screens durchgegangen:
/// keiner trägt eine Unterstreichung, jeder hat einen `Material`-Vorfahren.
/// Die Texte aus dem Issue (HUD „Level 1“, „0/100 XP“, „2,00 €“; Feier
/// „Level 2!“, „Du bist größer geworden!“) müssen dabei sichtbar sein.
/// Bildschirmfotos der wichtigsten Screens landen in
/// `build/abnahme-bilder/` (kleinste und größte Prüfgröße).
void main() {
  // Bildschirmfotos werden geschrieben, nicht verglichen (kein Kriterium).
  autoUpdateGoldenFiles = true;

  for (final groesse in pruefgroessen) {
    // Fotos: jeder Ablauf in der kleinsten Prüfgröße, die Spielwelt
    // zusätzlich in der größten – zusammen höchstens 8 Bilder.
    Future<void> foto(WidgetTester tester, String ablauf) async {
      final klein = groesse.groesse == const Size(800, 1280);
      final gross =
          ablauf == 'spielwelt' && groesse.groesse == const Size(1920, 1200);
      if (!klein && !gross) return;
      await fotografieren(tester, 'ap1-$ablauf-${groesse.name}');
    }

    testWidgets(
      'AK1 Kein Fehlerstil: Erster Start → Charakter erstellen → Spielwelt → jeder Ort, jedes Minispiel, Garderobe, Start mit Spielstand — ${groesse.name}',
      (tester) async {
        alsAufloesung(tester, groesse.groesse);
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);

        await appStarten(tester);
        expect(
          find.byKey(const Key('charakter_vorschau')),
          findsOneWidget,
          reason: 'Ohne Spielstand beginnt die App in der Charakter-'
              'Erstellung.',
        );
        pruefeKeinFehlerstil(tester, screen: 'Charakter-Erstellung');

        // Das Kind gestaltet: Frisur, Haarfarbe und Gesicht wechseln – die
        // Auswahl-Chips (seit AP6 der UI-Überholung 2, Anforderung 9, steht
        // jede Option als eigener Chip `frisur_chip_<Option>` bzw.
        // `gesicht_chip_<Option>` da) stehen mit auf dem Bild.
        for (final schluessel in const ['frisur_chip_lang', 'haarfarbe_2']) {
          await tester.tap(find.byKey(Key(schluessel)));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
        }
        expect(
          find.byKey(const Key('gesicht_chip_oval')),
          findsOneWidget,
          reason: 'Jede Gesicht-Option steht als eigener Auswahl-Chip da.',
        );
        await tester.tap(find.byKey(const Key('gesicht_chip_oval')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        pruefeKeinFehlerstil(tester, screen: 'Charakter-Erstellung (geändert)');
        await foto(tester, 'charakter-erstellung');

        // Raketen-Button → Altersabfrage (AP2) → Spielwelt: Das HUD zeigt
        // Sterne, Level, XP und Taschengeld – ohne gelbe Unterstreichung
        // (Fehler 1 im Issue).
        await tester.tap(find.byKey(const Key('start_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await alterBeantworten(tester, 7);
        expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
        pruefeKeinFehlerstil(
          tester,
          screen: 'Spielwelt',
          mussZeigen: const ['Level 1', '0/100 XP', '2,00 €'],
        );
        await foto(tester, 'spielwelt');

        // Jeden Ort antippen, jedes Minispiel öffnen und wieder verlassen.
        for (final ort in placeRegistry.places) {
          await tester.tap(find.byKey(Key('ort_karte_${ort.id}')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.byKey(Key('ort_screen_${ort.id}')),
            findsOneWidget,
            reason: 'Die Kachel öffnet den Ort „${ort.id}“.',
          );
          pruefeKeinFehlerstil(tester, screen: 'Ort ${ort.id}');
          if (ort.id == 'bank') await foto(tester, 'bank');

          for (final spiel in minigameRegistry.spiele) {
            final karte = find.byKey(Key('spiel_karte_${spiel.id}'));
            if (karte.evaluate().isEmpty) continue;
            await tester.tap(karte);
            await tester.pumpAndSettle(const Duration(milliseconds: 400));
            expect(
              find.byKey(Key('spiel_screen_${spiel.id}')),
              findsOneWidget,
              reason: 'Die Startkarte öffnet das Minispiel „${spiel.id}“.',
            );
            pruefeKeinFehlerstil(tester, screen: 'Minispiel ${spiel.id}');
            await tester.tap(find.byKey(const Key('spiel_zurueck_button')));
            await tester.pumpAndSettle(const Duration(milliseconds: 400));
            expect(
              find.byKey(Key('ort_screen_${ort.id}')),
              findsOneWidget,
              reason: '„Zurück“ führt aus dem Minispiel wieder in den Ort.',
            );
          }

          await tester.tap(find.byKey(const Key('ort_zurueck_button')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
        }

        // Garderoben-Knopf → Garderobe → zurück.
        await tester.tap(find.byKey(const Key('charakter_ankleiden_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('ankleide_screen')), findsOneWidget);
        pruefeKeinFehlerstil(tester, screen: 'Garderobe');
        await foto(tester, 'garderobe');
        await tester.tap(find.byKey(const Key('ankleide_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);

        // Haus-Button → Start-Screen mit Spielstand → zurück in die Welt.
        await tester.tap(find.byKey(const Key('welt_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('start_button')), findsOneWidget);
        pruefeKeinFehlerstil(tester, screen: 'Start mit Spielstand');
        await foto(tester, 'start-mit-spielstand');
        await tester.tap(find.byKey(const Key('start_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
        pruefeKeinFehlerstil(
          tester,
          screen: 'Spielwelt (nach dem Start)',
          mussZeigen: const ['Level 1', '0/100 XP'],
        );
        waechter.pruefen();
      },
    );

    testWidgets(
      'AK1 Kein Fehlerstil: Einkauf bis zur Belohnung → Level-Feier nach dem Raketen-Flug → Weiter — ${groesse.name}',
      (tester) async {
        alsAufloesung(tester, groesse.groesse);
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);

        // Mit 80 XP startet die App direkt in der Spielwelt.
        await appStarten(tester, mitSpielstand: true, xp: 80);
        expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
        pruefeKeinFehlerstil(
          tester,
          screen: 'Spielwelt mit Fortschritt',
          mussZeigen: const ['Level 1', '80/100 XP'],
        );

        // In den Einkaufsladen: Ware wählen, zu viel zahlen, Wechselgeld
        // holen – jeder Zwischenstand ist ein Bild, das das Kind sieht.
        await tester.tap(find.byKey(const Key('ort_karte_einkaufsladen')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('spiel_karte_einkaufsladen_bezahlen')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('spiel_screen_einkaufsladen_bezahlen')),
          findsOneWidget,
          reason: 'Die Startkarte öffnet den Einkauf.',
        );
        pruefeKeinFehlerstil(tester, screen: 'Einkaufsladen (Ware wählen)');

        await tester.tap(find.byKey(const Key('ware_apfel')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await ziehe(
          tester,
          find.byKey(const Key('geldstueck_200')),
          find.byKey(const Key('kasse')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('phase_wechselgeld')), findsOneWidget);
        pruefeKeinFehlerstil(tester, screen: 'Einkaufsladen (Wechselgeld)');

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

        // Die Belohnungs-Karte steht über dem Minispiel.
        expect(
          find.byKey(const Key('belohnung')),
          findsOneWidget,
          reason: 'Der vollständige Einkauf endet in der Belohnung.',
        );
        pruefeKeinFehlerstil(
          tester,
          screen: 'Belohnung',
          mussZeigen: const ['Geschafft!'],
        );
        await foto(tester, 'belohnung');

        // „Weiter!“ → Ort → zurück in die Spielwelt: Level-Feier (40 XP
        // bringen das Kind auf 120 XP = Level 2).
        await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ort_screen_einkaufsladen')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('ort_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('levelup_feier')),
          findsOneWidget,
          reason: 'Zurück in der Spielwelt wird der Aufstieg gefeiert.',
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          tester.hasRunningAnimations,
          isFalse,
          reason: 'Der Raketen-Flug ist endlich – nach pumpAndSettle steht '
              'die Feier in ihrem Endzustand.',
        );
        pruefeKeinFehlerstil(
          tester,
          screen: 'Level-Feier',
          mussZeigen: const ['Level 2!', 'Du bist größer geworden!'],
        );
        await foto(tester, 'level-feier');

        await tester.tap(find.byKey(const Key('levelup_weiter')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('levelup_feier')), findsNothing);
        pruefeKeinFehlerstil(
          tester,
          screen: 'Spielwelt nach der Feier',
          mussZeigen: const ['Level 2', '20/100 XP'],
        );
        waechter.pruefen();
      },
    );
  }

  group('AK1 Gegenprobe: Die Prüfung erkennt den echten Fehlerstil', () {
    testWidgets(
      'Ein Text ohne Material-Vorfahren trägt Flutters Fehlerstil und wird rot',
      (tester) async {
        alsAufloesung(tester, const Size(800, 1280));
        await tester.pumpWidget(
          const MaterialApp(
            home: Align(alignment: Alignment.topLeft, child: Text('Level 1')),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        final texte = sammleTexte(tester);
        expect(texte, hasLength(1));
        final unterstreichungen = texte.single.unterstreichungen();
        expect(
          unterstreichungen,
          isNotEmpty,
          reason: 'Ohne Material-Vorfahren setzt Flutter den Fehlerstil '
              '(Unterstreichung) – genau wie früher im HUD der Spielwelt.',
        );
        expect(
          unterstreichungen.join(' '),
          contains('fallback style'),
          reason: 'Es ist Flutters Fehlerstil, keine bewusste Dekoration.',
        );
        expect(texte.single.hatMaterialVorfahren(), isFalse);
        expect(
          () => pruefeKeinFehlerstil(tester, screen: 'Probe'),
          throwsA(isA<TestFailure>()),
          reason: 'Die Prüfung muss den Fehlerstil melden.',
        );
      },
    );

    testWidgets('Ein Text unter Scaffold ist sauber', (tester) async {
      alsAufloesung(tester, const Size(800, 1280));
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Center(child: Text('Level 1'))),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(sammleTexte(tester).single.unterstreichungen(), isEmpty);
      expect(pruefeKeinFehlerstil(tester, screen: 'Probe'), 1);
    });

    testWidgets(
      'Wortumbruch mitten im Wort wird erkannt, an der Wortgrenze und bei Ellipse nicht',
      (tester) async {
        alsAufloesung(tester, const Size(800, 1280));
        Future<TextFund> text(double breite, String inhalt, {int? maxLines}) async {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: breite,
                    child: Text(
                      inhalt,
                      maxLines: maxLines,
                      overflow: maxLines == null ? null : TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          return sammleTexte(tester).single;
        }

        expect(
          (await text(60, 'Einkaufsladen')).brichtImWortUm(),
          isTrue,
          reason: '„Einkaufsladen“ passt nicht in 60 dp – Flutter bricht im Wort.',
        );
        expect(
          (await text(100, 'Hallo Welt')).brichtImWortUm(),
          isFalse,
          reason: 'Ein Umbruch nach dem Leerzeichen ist eine Wortgrenze.',
        );
        final abgeschnitten = await text(100, 'Ein sehr langer Text', maxLines: 1);
        expect(abgeschnitten.abgeschnitten, isTrue, reason: 'Ellipse bei maxLines.');
        expect(
          abgeschnitten.brichtImWortUm(),
          isFalse,
          reason: 'Abgeschnittene Zeilen sind nicht sichtbar.',
        );
      },
    );
  });
}
