import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';

import '../helfer/companion_pruefung.dart' show liegtIn;
import 'helpers/spiel_oeffnen.dart' show ziehe;
import 'helpers/ui_checks.dart';

/// UI-Prüfung zu UI-Überholung 2 – Teil 3, AP3 (Akzeptanzkriterien 8 und 9):
/// Alle übrigen Screens mit Kosmo-Leiste/Overlay-Muster (`WorldScreen`,
/// `GeldstadtOrt`, `EinkaufsladenOrt`, `BankOrt`, `EinkaufsladenBezahlenScreen`,
/// `SparAbenteuerScreen`, `AnkleideScreen`) sind auf `SpielGeruest` umgestellt
/// und bei allen sieben Prüfgrößen (vier Tablet-Größen mit Systemleisten
/// 32/48 dp plus drei Phone-Quer-Größen 844×390, 926×428, 736×414 dp mit
/// Safe-Area-Insets 47/24/34 dp) frei von Überlappung, Abschneiden und
/// Scrollzwang.
void main() {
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

  Rect safeAreaFuer(({
    String name,
    Size groesse,
    FakeViewPadding insets,
    bool istPhoneQuer,
  }) fall) => Rect.fromLTRB(
    fall.insets.left,
    fall.insets.top,
    fall.groesse.width - fall.insets.right,
    fall.groesse.height - fall.insets.bottom,
  );

  void viewportSetzen(
    WidgetTester tester,
    ({
      String name,
      Size groesse,
      FakeViewPadding insets,
      bool istPhoneQuer,
    }) fall,
  ) {
    alsAufloesung(tester, fall.groesse);
    tester.view.padding = fall.insets;
    tester.view.viewPadding = fall.insets;
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
  }

  /// Startet die echte App mit Charakter und Alter – direkt in der Spielwelt.
  Future<void> weltStarten(
    WidgetTester tester, {
    int xp = 0,
    int sterne = 0,
    int taschengeldCent = 200,
    bool orteGeschafft = false,
  }) async {
    final persistenz = InMemoryPersistence();
    final stand = GameState(
      persistenz: persistenz,
      xp: xp,
      sterne: sterne,
      taschengeldCent: taschengeldCent,
    );
    await stand.charakterErstellen(const Character());
    await stand.alterSetzen(7);
    if (orteGeschafft) {
      await stand.gibBelohnung(
        xpGewinn: 0,
        centGewinn: 0,
        sterneGewinn: 3,
        welt: Welt1Orte.welt,
        ort: Welt1Orte.einkaufsladen,
      );
    }

    await tester.pumpWidget(
      MuenzRaketeApp(
        key: UniqueKey(),
        sound: FakeSoundService(),
        sprache: FakeSpeechService(),
        persistenz: persistenz,
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Prüft die universellen AP3-Regeln auf dem aktuellen Screen:
  /// - SafeArea eingehalten für alle aufgeführten Elemente + Rakete + Leiste,
  /// - Rakete (`maskottchen`) und Hinweis-Leiste (`hinweis-leiste`) überlappen
  ///   weder einander noch irgendein Ziel-/Bedienelement,
  /// - alle bedienbaren Elemente ≥ 48×48 dp, sofort `hitTestable()`,
  /// - keine paarweise Überlappung,
  /// - kein Text mit `didExceedMaxLines` oder `…`,
  /// - auf Phone-Quer kein `Scrollable` im Baum (AK9),
  /// - keine Flutter-Exception.
  void pruefeScreen(
    WidgetTester tester, {
    required String wo,
    required Rect safeArea,
    required bool istPhoneQuer,
    required Map<String, Finder> bedienbar,
    Map<String, Finder> deko = const {},
    bool pruefeTexteNichtGekuerzt = true,
  }) {
    if (istPhoneQuer) {
      expect(
        find.byType(Scrollable),
        findsNothing,
        reason: '$wo (AK9): Auf Phone-Quer darf kein Scrollable im Baum sein.',
      );
    }

    final raketeFinder = find.byKey(const Key('maskottchen'));
    final leisteFinder = find.byKey(const Key('hinweis-leiste'));
    expect(raketeFinder, findsOneWidget, reason: '$wo: Rakete fehlt.');
    expect(leisteFinder, findsOneWidget, reason: '$wo: Hinweis-Leiste fehlt.');

    final raketeRect = tester.getRect(raketeFinder);
    final leisteRect = tester.getRect(leisteFinder);
    expect(
      liegtIn(raketeRect, safeArea),
      isTrue,
      reason: '$wo: Rakete ($raketeRect) liegt außerhalb SafeArea ($safeArea).',
    );
    expect(
      liegtIn(leisteRect, safeArea),
      isTrue,
      reason:
          '$wo: Hinweis-Leiste ($leisteRect) liegt außerhalb SafeArea ($safeArea).',
    );
    expect(
      ueberlappenSichtbar(raketeRect, leisteRect),
      isFalse,
      reason: '$wo: Rakete ($raketeRect) überlappt Hinweis-Leiste ($leisteRect).',
    );

    final alleBedienbar = <String, Finder>{
      'Hinweis-Leiste': leisteFinder,
      ...bedienbar,
    };
    for (final eintrag in alleBedienbar.entries) {
      expect(
        eintrag.value,
        findsOneWidget,
        reason: '$wo: Bedienbares Element „${eintrag.key}“ fehlt.',
      );
      final rect = tester.getRect(eintrag.value);
      expect(
        liegtIn(rect, safeArea),
        isTrue,
        reason:
            '$wo: „${eintrag.key}“ ($rect) ragt aus SafeArea ($safeArea) hinaus.',
      );
      expect(
        rect.width,
        greaterThanOrEqualTo(AppTouch.min - 0.5),
        reason: '$wo: „${eintrag.key}“ ist nur ${rect.width} dp breit (< 48).',
      );
      expect(
        rect.height,
        greaterThanOrEqualTo(AppTouch.min - 0.5),
        reason: '$wo: „${eintrag.key}“ ist nur ${rect.height} dp hoch (< 48).',
      );
      expect(
        eintrag.value.hitTestable(),
        findsOneWidget,
        reason: '$wo: „${eintrag.key}“ ist ohne Scrollen nicht treffbar.',
      );
      expect(
        ueberlappenSichtbar(raketeRect, rect),
        isFalse,
        reason:
            '$wo: Rakete ($raketeRect) überlappt „${eintrag.key}“ ($rect).',
      );
      if (eintrag.key != 'Hinweis-Leiste') {
        expect(
          ueberlappenSichtbar(leisteRect, rect),
          isFalse,
          reason:
              '$wo: Hinweis-Leiste ($leisteRect) überlappt „${eintrag.key}“ ($rect).',
        );
      }
    }

    pruefeKeineUeberlappung(tester, interaktiv: alleBedienbar);

    for (final eintrag in deko.entries) {
      expect(
        eintrag.value,
        findsOneWidget,
        reason: '$wo: Element „${eintrag.key}“ fehlt.',
      );
      final rect = tester.getRect(eintrag.value);
      expect(
        liegtIn(rect, safeArea),
        isTrue,
        reason:
            '$wo: „${eintrag.key}“ ($rect) ragt aus SafeArea ($safeArea) hinaus.',
      );
      expect(
        ueberlappenSichtbar(raketeRect, rect),
        isFalse,
        reason: '$wo: Rakete ($raketeRect) überlappt „${eintrag.key}“ ($rect).',
      );
      expect(
        ueberlappenSichtbar(leisteRect, rect),
        isFalse,
        reason:
            '$wo: Hinweis-Leiste ($leisteRect) überlappt „${eintrag.key}“ ($rect).',
      );
    }

    if (pruefeTexteNichtGekuerzt) {
      for (final element in find.byType(RichText).evaluate()) {
        final absatz = element.renderObject as RenderParagraph;
        final text = absatz.text.toPlainText(includeSemanticsLabels: false);
        if (text.trim().isEmpty) continue;
        expect(
          absatz.didExceedMaxLines,
          isFalse,
          reason: '$wo: Text „$text“ ist abgeschnitten (didExceedMaxLines).',
        );
        expect(
          text.contains('…'),
          isFalse,
          reason: '$wo: Text enthält Auslassungszeichen: „$text“.',
        );
      }
    }

    expect(
      tester.takeException(),
      isNull,
      reason: '$wo: Keine Flutter-Exception / kein Overflow.',
    );
  }

  group('AP3 (AK8/AK9): Alle übrigen Overlay-Screens auf allen sieben Prüfgrößen', () {
    for (final fall in siebenGroessen) {
      final safeArea = safeAreaFuer(fall);

      testWidgets(
        'Spielwelt, Geldstadt-Ort, Einkaufsladen-Ort und Garderobe — ${fall.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          viewportSetzen(tester, fall);

          // Spielwelt mit hohen Werten (Level 13, 456 Sterne, 123,45 €) und
          // geschafftem Ort „Einkaufsladen“ (Fortschritts-Abzeichen auf Kachel).
          await weltStarten(
            tester,
            xp: 1295,
            sterne: 456,
            taschengeldCent: 12345,
            orteGeschafft: true,
          );
          pruefeScreen(
            tester,
            wo: 'Spielwelt (${fall.name})',
            safeArea: safeArea,
            istPhoneQuer: fall.istPhoneQuer,
            bedienbar: {
              'Zurück': find.byKey(const Key('welt_zurueck_button')),
              'Garderobe-Knopf': find.byKey(
                const Key('charakter_ankleiden_button'),
              ),
              'Eltern-Knopf': find.byKey(const Key('eltern_knopf')),
              'Planet Welt 1': find.byKey(const Key('planet_welt1')),
              'Geldstadt': find.byKey(const Key('ort_karte_geldstadt')),
              'Einkaufsladen': find.byKey(const Key('ort_karte_einkaufsladen')),
              'Bank': find.byKey(const Key('ort_karte_bank')),
            },
            // Das Charakter-Mini ist eine reine Anzeige (Issue „Garderobe
            // oben rechts“, Variante A): kein Bedienelement, aber weiter in
            // der SafeArea und frei von Rakete und Hinweis-Leiste.
            deko: {
              'HUD': find.byKey(const Key('hud')),
              'Charakter-Mini': find.byKey(const Key('charakter_anzeige')),
            },
          );

          // Ort Geldstadt direkt aus der Spielwelt (ohne Viewport-Wechsel!).
          await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          pruefeScreen(
            tester,
            wo: 'Ort Geldstadt (${fall.name})',
            safeArea: safeArea,
            istPhoneQuer: fall.istPhoneQuer,
            bedienbar: {
              'Zurück': find.byKey(const Key('ort_zurueck_button')),
              'Startkarte': find.byKey(
                const Key('spiel_karte_geldstadt_sortieren'),
              ),
            },
            deko: {'Ortsinhalt': find.byKey(const Key('ort_inhalt'))},
          );

          // Zurück → Ort Einkaufsladen.
          await tester.tap(find.byKey(const Key('ort_zurueck_button')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await tester.tap(find.byKey(const Key('ort_karte_einkaufsladen')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          pruefeScreen(
            tester,
            wo: 'Ort Einkaufsladen (${fall.name})',
            safeArea: safeArea,
            istPhoneQuer: fall.istPhoneQuer,
            bedienbar: {
              'Zurück': find.byKey(const Key('ort_zurueck_button')),
              'Startkarte': find.byKey(
                const Key('spiel_karte_einkaufsladen_bezahlen'),
              ),
            },
            deko: {'Ortsinhalt': find.byKey(const Key('ort_inhalt'))},
          );

          // Zurück → Garderobe (Level 13: alle Teile frei, Anziehen/Ausziehen).
          await tester.tap(find.byKey(const Key('ort_zurueck_button')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await tester.tap(find.byKey(const Key('charakter_ankleiden_button')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          pruefeScreen(
            tester,
            wo: 'Garderobe (${fall.name})',
            safeArea: safeArea,
            istPhoneQuer: fall.istPhoneQuer,
            bedienbar: {
              'Zurück': find.byKey(const Key('ankleide_zurueck_button')),
              'Ohne': find.byKey(const Key('outfit_karte_ohne')),
              'Hut': find.byKey(const Key('outfit_karte_hut')),
              'Kappe': find.byKey(const Key('outfit_karte_kappe')),
              'Brille': find.byKey(const Key('outfit_karte_brille')),
            },
            deko: {'Figur': find.byKey(const Key('ankleide_figur_karte'))},
          );
          await tester.tap(find.byKey(const Key('outfit_karte_hut')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.byKey(const Key('outfit_angelegt_hut')),
            findsOneWidget,
            reason: '${fall.name}: Hut lässt sich ohne Scrollen anziehen.',
          );

          // Garderobe im gesperrten Zustand (Level 1, 0 Sterne) inkl. Tipp.
          await weltStarten(tester);
          await tester.tap(find.byKey(const Key('charakter_ankleiden_button')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await tester.tap(find.byKey(const Key('outfit_karte_hut')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.text(KosmoTexte.outfitGesperrt),
            findsOneWidget,
            reason: '${fall.name}: Tipp bei gesperrtem Hut erscheint.',
          );
          pruefeScreen(
            tester,
            wo: 'Garderobe gesperrt mit Tipp (${fall.name})',
            safeArea: safeArea,
            istPhoneQuer: fall.istPhoneQuer,
            bedienbar: {
              'Zurück': find.byKey(const Key('ankleide_zurueck_button')),
              'Ohne': find.byKey(const Key('outfit_karte_ohne')),
              'Hut': find.byKey(const Key('outfit_karte_hut')),
              'Kappe': find.byKey(const Key('outfit_karte_kappe')),
              'Brille': find.byKey(const Key('outfit_karte_brille')),
            },
            deko: {'Figur': find.byKey(const Key('ankleide_figur_karte'))},
          );

          waechter.pruefen();
        },
      );

      testWidgets(
        'Bank-Ort und Minispiel Sparabenteuer (inkl. langem Tipp) — ${fall.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          viewportSetzen(tester, fall);

          await weltStarten(tester, taschengeldCent: 765);
          await tester.tap(find.byKey(const Key('ort_karte_bank')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          pruefeScreen(
            tester,
            wo: 'Ort Bank mit vollem Geldsack (${fall.name})',
            safeArea: safeArea,
            istPhoneQuer: fall.istPhoneQuer,
            bedienbar: {
              'Zurück': find.byKey(const Key('ort_zurueck_button')),
              'Startkarte': find.byKey(const Key('bank_minigame_karte')),
              for (final cent in const [500, 200, 50, 10, 5])
                'Münze $cent': find.byKey(Key('geldsack_$cent')),
              'Sparschwein': find.byKey(const Key('sparschwein_einzahlen')),
            },
            deko: {'Sparziel': find.byKey(const Key('sparziel_anzeige'))},
          );

          // Weiter ins Minispiel Sparabenteuer.
          await tester.tap(find.byKey(const Key('bank_minigame_karte')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          pruefeScreen(
            tester,
            wo: 'Sparabenteuer Start (${fall.name})',
            safeArea: safeArea,
            istPhoneQuer: fall.istPhoneQuer,
            bedienbar: {
              'Zurück': find.byKey(const Key('spiel_zurueck_button')),
              'Sparschwein': find.byKey(const Key('sparschwein_einzahlen')),
              for (final cent in const [500, 200, 100])
                'Münze $cent': find.byKey(Key('geldstueck_$cent')),
            },
            deko: {
              'Fortschritts-Chip': find.byKey(const Key('fortschritts-chip')),
              'Sparziel': find.byKey(const Key('runden_ziel')),
            },
          );

          // Zu große Münze werfen (5 € – Ablenk-Münze über dem 3-€-Ziel der
          // jüngsten Stufe, AP7) → längster Kosmo-Tipp der App (89 Z.).
          await ziehe(
            tester,
            find.byKey(const Key('geldstueck_500')),
            find.byKey(const Key('sparschwein_einzahlen')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.text(KosmoTexte.sparabenteuerTippZuGross),
            findsOneWidget,
            reason: '${fall.name}: Tipp erscheint nach abgelehnter Münze.',
          );
          pruefeScreen(
            tester,
            wo: 'Sparabenteuer mit Tipp (${fall.name})',
            safeArea: safeArea,
            istPhoneQuer: fall.istPhoneQuer,
            bedienbar: {
              'Zurück': find.byKey(const Key('spiel_zurueck_button')),
              'Sparschwein': find.byKey(const Key('sparschwein_einzahlen')),
              for (final cent in const [500, 200, 100])
                'Münze $cent': find.byKey(Key('geldstueck_$cent')),
            },
            deko: {
              'Fortschritts-Chip': find.byKey(const Key('fortschritts-chip')),
              'Sparziel': find.byKey(const Key('runden_ziel')),
            },
          );

          // Bank mit mehrzeiligem Geldsack (18,85 € = 8 Nennwerte) und viel Geld
          // (123,45 € mit Stapel-Abzeichen 6× und 2×, plus Ziehen eines gestapelten
          // 20-€-Scheins) sowie Extremfall mit allen 11 Nennwerten (1998,88 €).
          if (fall.istPhoneQuer) {
            for (final (label, cent, werte) in const [
              (
                'Ort Bank 18,85 €',
                1885,
                [1000, 500, 200, 100, 50, 20, 10, 5],
              ),
              (
                'Ort Bank viel Geld (123,45 €)',
                12345,
                [2000, 200, 100, 20, 5],
              ),
              (
                'Ort Bank alle 11 Nennwerte (1998,88 €)',
                199888,
                [2000, 1000, 500, 200, 100, 50, 20, 10, 5, 2, 1],
              ),
            ]) {
              await weltStarten(tester, taschengeldCent: cent);
              await tester.tap(find.byKey(const Key('ort_karte_bank')));
              await tester.pumpAndSettle(const Duration(milliseconds: 400));
              pruefeScreen(
                tester,
                wo: '$label (${fall.name})',
                safeArea: safeArea,
                istPhoneQuer: fall.istPhoneQuer,
                bedienbar: {
                  'Zurück': find.byKey(const Key('ort_zurueck_button')),
                  'Startkarte': find.byKey(const Key('bank_minigame_karte')),
                  for (final w in werte)
                    'Stück $w': find.byKey(Key('geldsack_$w')),
                  'Sparschwein': find.byKey(const Key('sparschwein_einzahlen')),
                },
                deko: {
                  'Sparziel': find.byKey(const Key('sparziel_anzeige')),
                  'Geldsack': find.byKey(const Key('geldsack')),
                },
              );
              if (cent == 12345) {
                expect(
                  find.text('6×'),
                  findsOneWidget,
                  reason: '${fall.name}: Sechs 20-€-Scheine zeigen „6×“.',
                );
                expect(
                  find.text('2×'),
                  findsOneWidget,
                  reason: '${fall.name}: Zwei 20-ct-Münzen zeigen „2×“.',
                );
                // Einen gestapelten 20-€-Schein einzahlen: 6× → 5×.
                await ziehe(
                  tester,
                  find.byKey(const Key('geldsack_2000')),
                  find.byKey(const Key('sparschwein_einzahlen')),
                );
                await tester.pumpAndSettle(const Duration(milliseconds: 400));
                if (find
                    .byKey(const Key('sparziel_feier_weiter'))
                    .evaluate()
                    .isNotEmpty) {
                  await tester.tap(
                    find.byKey(const Key('sparziel_feier_weiter')),
                  );
                  await tester.pumpAndSettle(const Duration(milliseconds: 400));
                }
                expect(
                  find.text('5×'),
                  findsOneWidget,
                  reason:
                      '${fall.name}: Nach Einzahlung eines 20-€-Scheins '
                      'aktualisiert sich das Abzeichen auf „5×“.',
                );
              }
            }
          }

          waechter.pruefen();
        },
      );

      testWidgets(
        'Minispiel Einkaufen: alle drei Phasen (Ware, Bezahlen, Wechselgeld + Tipp) — ${fall.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          viewportSetzen(tester, fall);

          await weltStarten(tester);
          await tester.tap(find.byKey(const Key('ort_karte_einkaufsladen')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await tester.tap(
            find.byKey(const Key('spiel_karte_einkaufsladen_bezahlen')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));

          // Phase 1: Ware wählen.
          pruefeScreen(
            tester,
            wo: 'Einkaufen Ware wählen (${fall.name})',
            safeArea: safeArea,
            istPhoneQuer: fall.istPhoneQuer,
            bedienbar: {
              'Zurück': find.byKey(const Key('spiel_zurueck_button')),
              'Apfel': find.byKey(const Key('ware_apfel')),
              // Mit 7 Jahren stehen zwei Waren im Regal (AP7, A2).
              'Ball': find.byKey(const Key('ware_ball')),
            },
            deko: {
              'Fortschritts-Chip': find.byKey(const Key('fortschritts-chip')),
            },
          );

          // Phase 2: Bezahlen (Apfel mit 2 € → Wechselgeld).
          await tester.tap(find.byKey(const Key('ware_apfel')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          pruefeScreen(
            tester,
            wo: 'Einkaufen Bezahlen (${fall.name})',
            safeArea: safeArea,
            istPhoneQuer: fall.istPhoneQuer,
            bedienbar: {
              'Zurück': find.byKey(const Key('spiel_zurueck_button')),
              'Münze 2 €': find.byKey(const Key('geldstueck_200')),
              'Kasse': find.byKey(const Key('kasse')),
            },
            deko: {
              'Fortschritts-Chip': find.byKey(const Key('fortschritts-chip')),
              'Gewählte Ware': find.byKey(const Key('ware_gewaehlt')),
            },
          );

          // Phase 3: Wechselgeld (1 € aus [100] plus Ablenk-Münze 2 € –
          // Apfel 1 €, jüngste Stufe mit 7 Jahren, AP7).
          await ziehe(
            tester,
            find.byKey(const Key('geldstueck_200')),
            find.byKey(const Key('kasse')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          pruefeScreen(
            tester,
            wo: 'Einkaufen Wechselgeld (${fall.name})',
            safeArea: safeArea,
            istPhoneQuer: fall.istPhoneQuer,
            bedienbar: {
              'Zurück': find.byKey(const Key('spiel_zurueck_button')),
              'Wechselgeld-Ablage': find.byKey(const Key('wechselgeld_fach')),
              for (final cent in const [200, 100])
                'Schublade $cent': find.byKey(Key('schublade_$cent')),
            },
            deko: {
              'Fortschritts-Chip': find.byKey(const Key('fortschritts-chip')),
            },
          );

          // Falsche Wechselgeld-Münze (2 €) → Tipp in der Leiste.
          await ziehe(
            tester,
            find.byKey(const Key('schublade_200')),
            find.byKey(const Key('wechselgeld_fach')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.text(KosmoTexte.einkaufsladenTippZuViel),
            findsOneWidget,
            reason: '${fall.name}: Tipp nach zu großer Wechselgeld-Münze.',
          );
          pruefeScreen(
            tester,
            wo: 'Einkaufen Wechselgeld Tipp (${fall.name})',
            safeArea: safeArea,
            istPhoneQuer: fall.istPhoneQuer,
            bedienbar: {
              'Zurück': find.byKey(const Key('spiel_zurueck_button')),
              'Wechselgeld-Ablage': find.byKey(const Key('wechselgeld_fach')),
              for (final cent in const [200, 100])
                'Schublade $cent': find.byKey(Key('schublade_$cent')),
            },
            deko: {
              'Fortschritts-Chip': find.byKey(const Key('fortschritts-chip')),
            },
          );

          waechter.pruefen();
        },
      );
    }
  });
}
