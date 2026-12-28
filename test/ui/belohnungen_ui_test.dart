import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show MaterialApp, Rect, RichText, Scrollable, Size, SizedBox, ValueKey;
import 'package:muenzrakete/core/money/money.dart';
import 'package:muenzrakete/core/services/service_scope.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/ui/screens/minigames/einkaufsladen/einkaufsladen_bezahlen.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/routes.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/reward.dart';
import 'package:muenzrakete/ui/widgets/screen_scaffold.dart';

import '../helfer/bekannte_befunde.dart' show ausnahmen;
import '../helfer/companion_pruefung.dart' show liegtIn;
import '../helfer/screen_pruefer.dart' show pruefeScreen;
import 'helpers/spiel_oeffnen.dart';
import 'helpers/ui_checks.dart';
import '../helfer/symbol_finder.dart';

/// UI-Qualität der Belohnungs-Momente (UI-Überholung AP5, Kriterien 15–16).
///
/// „Belohnungen“ ist in dieser App die Feier-Karte, die jedes Minispiel
/// beschließt ([BelohnungsOverlay], `belohnung`), plus die Level-Feier in der
/// Spielwelt (`levelup_feier`) – beide laufen als modale Overlays über dem
/// Screen darunter (Absorber blockiert die Bedienung). Geprüft wird auf der
/// kleinsten und größten Zielauflösung (1280×800 / 1920×1200), beide im
/// Querformat – so läuft die App auf den Tablets (Issue „Spielstand sicher
/// speichern, …“, AP7):
///
/// - jedes interaktive Element sichtbar, an der Mitte treffbar, ≥ 48×48 dp
///   („Nochmal“/„Weiter“ je 56 dp hoch – Entwurf Abschnitt 4, Ergebnis-Screen)
/// - keine zwei interaktiven Elemente überlappen sich (paarweiser Rect-Check)
/// - kein `RenderFlex overflowed` / Layout-Fehler – die Karte scrollt, wenn
///   der Platz nicht reicht
/// - SafeArea: mit simulierten Status-/Navigationsleisten liegt kein
///   interaktives Element in den Systemstreifen
///
/// Dokumentierte Ausnahmen von den 48 dp: keine.
///
/// Reihenfolge des [LayoutWaechter]: Er fängt Layout-Fehler nur während der
/// Navigation und des Aufbaus ab und wird VOR den ersten expect gestoppt –
/// schlägt eine Bedienbarkeits-Prüfung fehl (z. B. Touch-Target zu klein),
/// meldet sich der Test schnell und mit der echten Begründung rot, statt die
/// Fehlermeldung hinter einer Binding-Assertion zu verlieren.
///
/// Die Feier wird über den echten Ablauf erreicht (Einkauf komplett
/// durchspielen) und einmal komplett bedient („Nochmal“ startet eine neue
/// Runde, „Weiter“ führt zurück in den Ort – AP5-Ziel: das Ansehen der
/// Belohnung bleibt vollständig bedienbar).
void main() {
  /// Interaktive Elemente der Belohnungs-Karte.
  Map<String, Finder> belohnungsElemente() => {
    'Nochmal-Button': find.byKey(const Key('belohnung_nochmal_button')),
    'Weiter-Button': find.byKey(const Key('belohnung_weiter_button')),
  };

  Map<String, (double, double)> belohnungsMinima() => {
    // Entwurf Abschnitt 4 (Ergebnis-Screen): „Nochmal“/„Weiter“ je 56 dp
    // hoch – 48 dp bleiben hart geprüftes Minimum (Variante A).
    'Nochmal-Button': (AppTouch.min, AppTouch.comfort),
    'Weiter-Button': (AppTouch.min, AppTouch.comfort),
  };

  void belohnungPruefen(WidgetTester tester) {
    for (final eintrag in belohnungsElemente().entries) {
      final (minB, minH) = belohnungsMinima()[eintrag.key]!;
      pruefeInteraktiv(
        tester,
        finder: eintrag.value,
        name: eintrag.key,
        minBreite: minB,
        minHoehe: minH,
      );
    }
    pruefeKeineUeberlappung(tester, interaktiv: belohnungsElemente());
  }

  /// SafeArea: Kein interaktives Element der Feier darf in den simulierten
  /// Systemstreifen (Statusleiste oben, Navigationsleiste unten) liegen.
  void pruefeSafeArea(WidgetTester tester, Map<String, Finder> interaktiv) {
    final logisch = tester.view.physicalSize / tester.view.devicePixelRatio;
    final padding = tester.view.padding;
    final streifen = <String, Rect>{
      'Statusleiste': Offset.zero & Size(logisch.width, padding.top),
      'Navigationsleiste':
          Offset(0, logisch.height - padding.bottom) &
          Size(logisch.width, padding.bottom),
    };
    for (final eintrag in interaktiv.entries) {
      final box = globaleBox(tester, eintrag.value);
      for (final s in streifen.entries) {
        final schnitt = box.intersect(s.value);
        final drin =
            !schnitt.isEmpty && schnitt.width > 0.5 && schnitt.height > 0.5;
        expect(
          drin,
          isFalse,
          reason: '${eintrag.key} liegt in der ${s.key}: $schnitt.',
        );
      }
    }
  }

  group('Belohnungs-Karte nach dem Minispiel', () {
    for (final variant in zielAufloesungen) {
      testWidgets(
        'AK15 UI-Prüfung: Belohnung — jedes interaktive Element sichtbar, '
        'unverdeckt, ≥ 48×48 dp, keine Überschneidung — ${variant.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          alsAufloesung(tester, variant.groesse);
          await belohnungOeffnen(tester);
          waechter.stoppen();

          // Die Karte zeigt die erspielte Belohnung vollständig (Sterne,
          // XP, Geld – „Ansehen der Belohnung“).
          expect(find.byKey(const Key('belohnung_titel')), findsOneWidget);
          expect(symbol(Symbol.stern), findsNWidgets(3));
          expect(
            find.text('+${EinkaufsladenBezahlen.belohnungXp} XP'),
            findsOneWidget,
            reason: 'Der XP-Zähler zählt bis zur vollen Belohnung hoch.',
          );
          expect(
            find.text('+${Geld.anzeigen(EinkaufsladenBezahlen.belohnungCent)}'),
            findsOneWidget,
            reason: 'Der Geld-Zähler zählt bis zur vollen Belohnung hoch.',
          );

          // Während die Feier offen ist, ist das Minispiel darunter
          // blockiert (Overlay wie ein Dialog).
          expect(
            find.byKey(const Key('spiel_zurueck_button')).hitTestable(),
            findsNothing,
            reason: 'Die Feier sperrt die Bedienung darunter.',
          );

          belohnungPruefen(tester);
          waechter.pruefen();
        },
      );
    }

    // SafeArea mit simulierten Systemleisten (Fire HD 10: Statusleiste oben,
    // Navigationsleiste unten) in der kleinsten Querformat-Auflösung – dem
    // knappesten Fall.
    for (final variant in zielAufloesungen.where(
      (v) => v.name == 'quer_1280x800',
    )) {
      testWidgets(
        'AK16 SafeArea mit Systemleisten: Belohnung — ${variant.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          alsAufloesung(tester, variant.groesse);
          tester.view.padding = FakeViewPadding(
            top: 32,
            bottom: 48,
            left: 0,
            right: 0,
          );
          tester.view.viewPadding = FakeViewPadding(
            top: 32,
            bottom: 48,
            left: 0,
            right: 0,
          );
          addTearDown(tester.view.resetPadding);
          addTearDown(tester.view.resetViewPadding);

          await belohnungOeffnen(tester);
          waechter.stoppen();
          belohnungPruefen(tester);
          pruefeSafeArea(tester, belohnungsElemente());
          waechter.pruefen();
        },
      );
    }

    testWidgets(
      'AP5-Ziel: Belohnung ansehen, „Nochmal“ und „Weiter“ bleiben bedienbar',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, const Size(1280, 800));

        await belohnungOeffnen(tester);
        waechter.stoppen();

        // „Nochmal“ startet einen frischen Einkauf (wieder Ware wählen) …
        await tester.tap(find.byKey(const Key('belohnung_nochmal_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('phase_ware')),
          findsOneWidget,
          reason: '„Nochmal“ beginnt den Einkauf von vorn.',
        );
        expect(
          find.byKey(const Key('belohnung')),
          findsNothing,
          reason: 'Die Feier schließt mit „Nochmal“.',
        );

        // … die zweite Runde endet wieder in der Belohnung (Apfel 1 € mit
        // 2 € bezahlt, 1 € Wechselgeld zurück – AP7, Kind mit 7 Jahren), und
        // „Weiter“ führt zurück in den Ort.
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
        expect(find.byKey(const Key('belohnung')), findsOneWidget);

        await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ort_screen_einkaufsladen')),
          findsOneWidget,
          reason: '„Weiter“ führt zurück in den Ort.',
        );
        waechter.pruefen();
      },
    );
  });

  group('Level-Feier in der Spielwelt', () {
    for (final variant in zielAufloesungen) {
      testWidgets(
        'AK15 UI-Prüfung: Level-Feier — Weiter-Button bedienbar, keine '
        'Überschneidung — ${variant.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          alsAufloesung(tester, variant.groesse);
          await levelFeierOeffnen(tester);
          waechter.stoppen();

          // Die Spielwelt darunter ist blockiert, solange die Feier offen ist.
          expect(
            find.byKey(const Key('charakter_ankleiden_button')).hitTestable(),
            findsNothing,
            reason: 'Die Feier verhält sich wie ein Dialog: darunter gesperrt.',
          );

          final interaktiv = {
            'Feier-Weiter-Button': find.byKey(const Key('levelup_weiter')),
          };
          for (final eintrag in interaktiv.entries) {
            pruefeInteraktiv(
              tester,
              finder: eintrag.value,
              name: eintrag.key,
              minHoehe: AppTouch.comfort,
            );
          }
          pruefeKeineUeberlappung(tester, interaktiv: interaktiv);
          waechter.pruefen();
        },
      );
    }

    testWidgets('Level-Feier bestätigen: Spielwelt danach wieder bedienbar', (
      tester,
    ) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, const Size(1280, 800));
      await levelFeierOeffnen(tester);
      waechter.stoppen();

      await tester.tap(find.byKey(const Key('levelup_weiter')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('levelup_feier')), findsNothing);
      expect(
        find.byKey(const Key('charakter_ankleiden_button')).hitTestable(),
        findsOneWidget,
        reason: 'Nach der Feier ist die Spielwelt wieder bedienbar.',
      );
      waechter.pruefen();
    });
  });

  // UI-Überholung 2, Teil 3 – AP2 (AK5–AK7): Ergebnis-Dialog „Geschafft!“ über
  // alle sieben Prüfgrößen (vier Tablet-Größen mit Systemleisten 32/48 dp plus
  // drei Phone-Quer-Größen 844×390, 926×428, 736×414 dp mit Safe-Area-Insets
  // 47/24/34 dp) – erspielt durch „Münzen sortieren“ (Set 2 mit vier Kisten).
  group('AP2 sieben Prüfgrößen: Ergebnis-Dialog „Geschafft!“ passt bei Phone-Quer (AK5–AK7)', () {
    const siebenGroessen = <({
      String name,
      Size groesse,
      FakeViewPadding insets,
      bool istPhoneQuer,
    })>[
      (
        name: 'tablet_hoch_800x1280',
        groesse: Size(800, 1280),
        insets: FakeViewPadding(top: 32, bottom: 48),
        istPhoneQuer: false,
      ),
      (
        name: 'tablet_hoch_1200x1920',
        groesse: Size(1200, 1920),
        insets: FakeViewPadding(top: 32, bottom: 48),
        istPhoneQuer: false,
      ),
      (
        name: 'tablet_quer_1280x800',
        groesse: Size(1280, 800),
        insets: FakeViewPadding(top: 32, bottom: 48),
        istPhoneQuer: false,
      ),
      (
        name: 'tablet_quer_1920x1200',
        groesse: Size(1920, 1200),
        insets: FakeViewPadding(top: 32, bottom: 48),
        istPhoneQuer: false,
      ),
      (
        name: 'phone_quer_844x390',
        groesse: Size(844, 390),
        insets: FakeViewPadding(left: 47, top: 24, right: 47, bottom: 34),
        istPhoneQuer: true,
      ),
      (
        name: 'phone_quer_926x428',
        groesse: Size(926, 428),
        insets: FakeViewPadding(left: 47, top: 24, right: 47, bottom: 34),
        istPhoneQuer: true,
      ),
      (
        name: 'phone_quer_736x414',
        groesse: Size(736, 414),
        insets: FakeViewPadding(left: 47, top: 24, right: 47, bottom: 34),
        istPhoneQuer: true,
      ),
    ];

    /// Öffnet „Münzen sortieren“ (Set 2 der mittleren Stufe: 10 ct, 2 €, 5 €,
    /// 10 €) auf [variante] und spielt beide Phasen bis zum Ergebnis-Dialog
    /// „Geschafft!“ durch.
    Future<void> geldstadtBisErgebnisSpielen(
      WidgetTester tester,
      ({String name, Size groesse, FakeViewPadding insets, bool istPhoneQuer})
      variante,
    ) async {
      alsAufloesung(tester, variante.groesse);
      tester.view.padding = variante.insets;
      tester.view.viewPadding = variante.insets;
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);

      GeldstadtSortieren.rundeZuruecksetzen();
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: ServiceScope(
            sound: FakeSoundService(),
            sprache: FakeSpeechService(),
            child: ZustandScope(
              spielstand: GameState(persistenz: null),
              child: const GeldstadtSortierenScreen(key: ValueKey('set1')),
            ),
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: ServiceScope(
            sound: FakeSoundService(),
            sprache: FakeSpeechService(),
            child: ZustandScope(
              spielstand: GameState(persistenz: null),
              child: const GeldstadtSortierenScreen(key: ValueKey('set2')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      // Set 2 der mittleren Stufe (ohne Alter: 8–9 Jahre, AP7): 10 ct, 2 €,
      // 5 €, 10 € – vier Kisten, die breiteste Reihe.
      const werte = [10, 200, 500, 1000];
      for (final cent in werte) {
        await ziehe(
          tester,
          find.byKey(Key('muenze-$cent')),
          find.byKey(Key('kiste-$cent')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
      }
      for (final (i, cent) in werte.indexed) {
        await ziehe(
          tester,
          find.byKey(Key('muenze-$cent')),
          find.byKey(Key('fach_$i')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
      }
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason: '${variante.name}: Nach dem letzten Zug öffnet der Dialog.',
      );
    }

    for (final variante in siebenGroessen) {
      testWidgets(
        'AK5–AK7 Ergebnis-Dialog „Geschafft!“ komplett sichtbar, Safe Area eingehalten, Rakete korrekt und kein Scrollen — ${variante.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          await geldstadtBisErgebnisSpielen(tester, variante);
          waechter.stoppen();

          final wo = variante.name;
          final safeArea = Rect.fromLTRB(
            variante.insets.left,
            variante.insets.top,
            variante.groesse.width - variante.insets.right,
            variante.groesse.height - variante.insets.bottom,
          );

          // AK5: kein Scrollable im Baum (weder Screen noch Dialog).
          expect(
            find.byType(Scrollable),
            findsNothing,
            reason: '$wo (AK5): Ergebnis-Dialog braucht kein Scrollable.',
          );

          // Alle Entwurfs- und Bestands-Keys eindeutig vorhanden.
          final dialogFinder = find.byKey(const Key('ergebnis-dialog'));
          final karteFinder = find.byKey(const Key('belohnung_karte'));
          final raketeFinder = find.byKey(const Key('dialog-rakete'));
          final titelFinder = find.byKey(const Key('belohnung_titel'));
          final xpFinder = find.byKey(const Key('belohnung_xp'));
          final geldFinder = find.byKey(const Key('belohnung_geld'));
          final nochmalFinder = find.byKey(const Key('dialog-nochmal'));
          final weiterFinder = find.byKey(const Key('dialog-weiter'));
          for (final (name, finder) in [
            ('ergebnis-dialog', dialogFinder),
            ('belohnung_karte', karteFinder),
            ('dialog-rakete', raketeFinder),
            ('belohnung_titel', titelFinder),
            ('belohnung_xp', xpFinder),
            ('belohnung_geld', geldFinder),
            ('dialog-nochmal', nochmalFinder),
            ('dialog-weiter', weiterFinder),
          ]) {
            expect(finder, findsOneWidget, reason: '$wo: $name fehlt.');
          }
          expect(find.text('Geschafft!'), findsOneWidget);
          expect(find.text('+${GeldstadtSortieren.belohnungXp} XP'), findsOneWidget);
          expect(
            find.text('+${Geld.anzeigen(GeldstadtSortieren.belohnungCent)}'),
            findsOneWidget,
          );
          for (var i = 0; i < 3; i++) {
            expect(find.byKey(Key('belohnung_stern_$i')), findsOneWidget);
          }

          final dialogRect = tester.getRect(dialogFinder);
          final karteRect = tester.getRect(karteFinder);
          final raketeRect = tester.getRect(raketeFinder);

          // AK6: Safe-Area-Abstände einhalten (oben ≥ oberes Inset, unten ≤
          // Höhe − unteres Inset, plus seitliche Insets und 8 dp Außenrand).
          expect(
            dialogRect.top,
            greaterThanOrEqualTo(variante.insets.top + AppSpacing.s8 - 0.5),
            reason: '$wo (AK6): Dialog-Oberkante ($dialogRect) hält oberes '
                'Inset (${variante.insets.top}) + 8 dp Rand ein.',
          );
          expect(
            dialogRect.bottom,
            lessThanOrEqualTo(
              variante.groesse.height - variante.insets.bottom - AppSpacing.s8 + 0.5,
            ),
            reason: '$wo (AK6): Dialog-Unterkante ($dialogRect) hält unteres '
                'Inset (${variante.insets.bottom}) + 8 dp Rand ein.',
          );
          expect(
            liegtIn(dialogRect, safeArea),
            isTrue,
            reason: '$wo (AK6): Dialog ($dialogRect) liegt komplett in SafeArea '
                '($safeArea).',
          );
          expect(
            liegtIn(karteRect, safeArea),
            isTrue,
            reason: '$wo (AK6): Dialog-Karte ($karteRect) liegt komplett in '
                'SafeArea ($safeArea).',
          );

          // AK5: Sterne, XP-/Geld-Chips, Titel und beide Knöpfe komplett im
          // Dialog-Rechteck und ohne Abschneiden („…“).
          final inhaltselemente = <String, Finder>{
            'Titel': titelFinder,
            for (var i = 0; i < 3; i++)
              'Stern $i': find.byKey(Key('belohnung_stern_$i')),
            'XP-Chip': xpFinder,
            'Geld-Chip': geldFinder,
            'Nochmal': nochmalFinder,
            'Weiter!': weiterFinder,
          };
          for (final eintrag in inhaltselemente.entries) {
            final rect = tester.getRect(eintrag.value);
            expect(
              liegtIn(rect, dialogRect),
              isTrue,
              reason: '$wo (AK5): ${eintrag.key} ($rect) liegt komplett im '
                  'Dialog ($dialogRect).',
            );
            expect(
              liegtIn(rect, karteRect),
              isTrue,
              reason: '$wo (AK5): ${eintrag.key} ($rect) liegt komplett auf der '
                  'Dialog-Karte ($karteRect).',
            );
          }

          // Kein Text im Dialog darf abgeschnitten sein („…“).
          for (final element in find
              .descendant(of: dialogFinder, matching: find.byType(RichText))
              .evaluate()) {
            final absatz = element.renderObject! as RenderParagraph;
            final text = absatz.text.toPlainText(includeSemanticsLabels: false);
            expect(
              absatz.didExceedMaxLines,
              isFalse,
              reason: '$wo (AK5): Dialog-Text „$text“ wurde abgeschnitten.',
            );
            expect(
              text.contains('…'),
              isFalse,
              reason: '$wo (AK5): Dialog-Text „$text“ enthält Auslassung.',
            );
          }

          // AK7: Rakete vollständig innerhalb von ergebnis-dialog und niemals
          // von der Statusleiste geschnitten; auf Phone-Quer (kompakt)
          // vollständig innerhalb der DialogKarte ohne Inhalts-Überlappung,
          // auf Tablets (aufrecht) vollständig außerhalb (12 dp über) der Karte.
          expect(
            liegtIn(raketeRect, dialogRect),
            isTrue,
            reason: '$wo (AK7): Rakete ($raketeRect) liegt vollständig im '
                'ergebnis-dialog ($dialogRect).',
          );
          expect(
            raketeRect.top,
            greaterThanOrEqualTo(variante.insets.top - 0.5),
            reason: '$wo (AK7): Rakete ($raketeRect) ragt nicht in die '
                'Statusleiste (top ${variante.insets.top}).',
          );
          if (variante.istPhoneQuer) {
            expect(
              liegtIn(raketeRect, karteRect),
              isTrue,
              reason: '$wo (AK7): Im kompakten Phone-Quer-Modus liegt die '
                  'Rakete ($raketeRect) vollständig in der Karte ($karteRect).',
            );
            expect(
              karteRect.width,
              lessThanOrEqualTo(ergebnisDialogKompaktMaxBreite + 0.5),
              reason: '$wo: Kompakte Karte höchstens 560 dp breit.',
            );
          } else {
            expect(
              ueberlappenSichtbar(raketeRect, karteRect),
              isFalse,
              reason: '$wo (AK7): Auf Tablets steht die Rakete vollständig '
                  'außerhalb der Karte (12 dp darüber).',
            );
            expect(
              karteRect.top - raketeRect.bottom,
              closeTo(AppSpacing.s12, 0.5),
              reason: '$wo (AK7): 12 dp Abstand über der Karte auf Tablets.',
            );
          }
          for (final eintrag in inhaltselemente.entries) {
            final rect = tester.getRect(eintrag.value);
            expect(
              ueberlappenSichtbar(raketeRect, rect),
              isFalse,
              reason: '$wo (AK7): Rakete ($raketeRect) überlappt '
                  '${eintrag.key} ($rect) nicht.',
            );
          }

          // Beide Knöpfe ohne Scrollen treffbar, ≥ 56 dp hoch, überlappungsfrei;
          // Screen dahinter gesperrt (Masken-Check).
          belohnungPruefen(tester);
          pruefeSafeArea(tester, belohnungsElemente());
          expect(
            nochmalFinder.hitTestable(),
            findsOneWidget,
            reason: '$wo: dialog-nochmal ist ohne Scrollen treffbar.',
          );
          expect(
            weiterFinder.hitTestable(),
            findsOneWidget,
            reason: '$wo: dialog-weiter ist ohne Scrollen treffbar.',
          );
          expect(
            find.byKey(const Key('spiel_zurueck_button')).hitTestable(),
            findsNothing,
            reason: '$wo: Spiel-Buttons hinter der Maske sind gesperrt.',
          );
          expect(
            find.byKey(const Key('hinweis-leiste')).hitTestable(),
            findsNothing,
            reason: '$wo: Hinweis-Leiste hinter der Maske ist gesperrt.',
          );

          // Screen-Prüfer auf allen sieben Größen: keine Fehlerstil-,
          // Wortumbruch-, Abschneide-, Überlappungs- oder Abstands-Befunde.
          final befunde = await pruefeScreen(
            tester,
            screen: 'ergebnis_dialog_$wo',
            modal: find.byKey(const Key('belohnung')),
          );
          final unerwartet = befunde
              .where((b) => !ausnahmen.containsKey(b.schluessel))
              .toList();
          expect(
            unerwartet,
            isEmpty,
            reason: '$wo (Screen-Prüfer): Unerwartete Befunde: '
                '${unerwartet.join(', ')}',
          );

          expect(tester.takeException(), isNull);
          waechter.pruefen();
        },
      );
    }

    testWidgets(
      'Phone-Quer 844×390: „Nochmal“ und „Weiter!“ im kompakten Dialog lassen sich ohne Scrollen bedienen',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        const fall = (
          name: 'phone_quer_844x390',
          groesse: Size(844, 390),
          insets: FakeViewPadding(left: 47, top: 24, right: 47, bottom: 34),
          istPhoneQuer: true,
        );
        alsAufloesung(tester, fall.groesse);
        tester.view.padding = fall.insets;
        tester.view.viewPadding = fall.insets;
        addTearDown(tester.view.resetPadding);
        addTearDown(tester.view.resetViewPadding);

        var nochmalGeklickt = 0;
        var weiterGeklickt = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(),
            routes: {
              MrRoutes.welt: (_) => const SizedBox(key: Key('welt_ziel')),
            },
            home: ServiceScope(
              sound: FakeSoundService(),
              sprache: FakeSpeechService(),
              child: ScreenScaffold(
                body: const SizedBox.expand(),
                overlay: BelohnungsOverlay(
                  sterne: 3,
                  xpGewinn: 40,
                  centGewinn: 50,
                  beimNochmal: () => nochmalGeklickt++,
                  beimWeiter: () => weiterGeklickt++,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        waechter.stoppen();

        // Tap neben den Dialog (Ecke in Safe Area) löst nichts aus.
        await tester.tapAt(const Offset(60, 40));
        await tester.pump();
        expect(nochmalGeklickt, 0);
        expect(weiterGeklickt, 0);

        await tester.tap(find.byKey(const Key('dialog-nochmal')));
        await tester.pump();
        expect(
          nochmalGeklickt,
          1,
          reason: '„Nochmal“ reagiert auf 844×390 ohne Scrollen.',
        );

        await tester.tap(find.byKey(const Key('dialog-weiter')));
        await tester.pump();
        expect(
          weiterGeklickt,
          1,
          reason: '„Weiter!“ reagiert auf 844×390 ohne Scrollen.',
        );
        waechter.pruefen();
      },
    );
  });
}
