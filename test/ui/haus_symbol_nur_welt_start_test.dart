import 'package:flutter/widgets.dart' show Key;
import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/ui/widgets/back_circle_button.dart';

import '../helfer/layout_check.dart';
import '../helfer/pruefgroessen.dart';
import '../helfer/symbol_finder.dart';
import 'helpers/spiel_oeffnen.dart';
import 'helpers/ui_checks.dart';

/// Haus-Knöpfe der Spielwelt, der Orte, der Bank und der Garderobe (Issue
/// „Haus-Symbol bedeutet mal Start, mal einen Schritt zurück“, AP2 –
/// Akzeptanzkriterium 4).
///
/// Das Haus bedeutet in der App nur „zur Spielwelt bzw. zum Start“. Jeder
/// Knopf, der dieses Ziel hat, trägt `Symbol.haus`; jeder Knopf für einen
/// Schritt zurück (seit AP1 nur noch der Zurück-Knopf der Minispiele) trägt
/// den linken Pfeil. Auf den hier geprüften Bildschirmen gibt es keinen
/// Schritt zurück – darum liegt dort genau ein Haus (im Zurück-Knopf) und
/// kein linker Pfeil, und ein Tipp auf den Knopf führt zur Spielwelt bzw.
/// zum Start.
///
/// Die Bildschirme werden über den echten Ablauf geöffnet (App → Charakter →
/// Spielwelt → Kachel bzw. Garderoben-Knopf), einmal in der Auflösung der
/// Zielgeräte ([aufloesungNormal]: Tablet-Layout) und einmal im kompakten
/// Phone-Querformat ([phoneQuer844]) – der Ort-Rahmen hat dort einen anderen
/// Knopf (56-dp-Kreis statt 96-dp-IconButton).

/// Ein geprüfter Bildschirm: der Weg dorthin, der Key des eigenen Screens,
/// der Key seines Zurück-Knopfs, dessen Label und der Key des Ziels.
typedef Bildschirm = ({
  String name,
  Future<void> Function(WidgetTester) oeffnen,
  Key screen,
  Key knopf,
  String label,
  Key ziel,
});

/// Spielwelt über den Start (Start → Spielwelt per „Los geht’s“): Das Haus
/// führt per Zurück (Stapel) zum Start.
Future<void> _spielweltUeberStart(WidgetTester tester) async {
  await appStarten(tester);
  await erstenCharakterErstellen(tester);
}

void main() {
  const spielwelt = Key('welt_zurueck_button');
  const start = Key('start_button');

  final bildschirme = <Bildschirm>[
    (
      name: 'Spielwelt',
      oeffnen: _spielweltUeberStart,
      screen: spielwelt,
      knopf: spielwelt,
      label: 'Zurück zum Start',
      ziel: start,
    ),
    (
      name: 'Ort-Rahmen (Geldstadt)',
      oeffnen: ortGeldstadtOeffnen,
      screen: const Key('ort_screen_geldstadt'),
      knopf: const Key('ort_zurueck_button'),
      label: 'Zurück zur Spielwelt',
      ziel: spielwelt,
    ),
    (
      name: 'Bank',
      oeffnen: bankOeffnen,
      screen: const Key('ort_screen_bank'),
      knopf: const Key('ort_zurueck_button'),
      label: 'Zurück zur Spielwelt',
      ziel: spielwelt,
    ),
    (
      name: 'Garderobe',
      oeffnen: garderobeOeffnen,
      screen: const Key('ankleide_screen'),
      knopf: const Key('ankleide_zurueck_button'),
      label: 'Zurück zur Spielwelt',
      ziel: spielwelt,
    ),
  ];

  /// Prüft die Symbol-Regel auf dem offenen Bildschirm: genau ein Haus, im
  /// Zurück-Knopf, kein linker Pfeil – weder im Knopf noch sonst auf dem
  /// Screen – und das Label nennt das Ziel.
  void erwarteHausFuehrtZuWeltOderStart(
    WidgetTester tester,
    Bildschirm bildschirm,
  ) {
    final wo = bildschirm.name;
    final knopf = find.byKey(bildschirm.knopf);
    expect(
      knopf,
      findsOneWidget,
      reason: '$wo (AK4): Der Zurück-Knopf steht auf dem Screen.',
    );
    expect(
      symbol(Symbol.haus),
      findsOneWidget,
      reason:
          '$wo (AK4): Auf dem Screen liegt genau ein Haus-Symbol – der '
          'Zurück-Knopf.',
    );
    expect(
      find.descendant(of: knopf, matching: symbol(Symbol.haus)),
      findsOneWidget,
      reason:
          '$wo (AK4): Der Zurück-Knopf zeigt das Haus, weil er zur '
          'Spielwelt bzw. zum Start führt.',
    );
    expect(
      find.descendant(of: knopf, matching: symbol(Symbol.pfeilLinks)),
      findsNothing,
      reason:
          '$wo (AK4): Im Zurück-Knopf liegt kein linker Pfeil – er ist '
          'kein Schritt zurück.',
    );
    expect(
      symbol(Symbol.pfeilLinks),
      findsNothing,
      reason:
          '$wo (AK4): Auf dem Screen liegt kein linker Pfeil – kein Knopf '
          'führt nur einen Schritt zurück.',
    );

    // Das Label für den Screenreader nennt das Ziel des Hauses.
    final widget = tester.widget(knopf);
    if (widget is BackCircleButton) {
      expect(
        widget.semantischesLabel,
        bildschirm.label,
        reason: '$wo (AK4): Der Knopf heißt „${bildschirm.label}“.',
      );
    } else {
      expect(
        find.bySemanticsLabel(bildschirm.label),
        findsWidgets,
        reason: '$wo (AK4): Der Knopf heißt „${bildschirm.label}“.',
      );
    }
  }

  /// Tipp auf den Zurück-Knopf: Das Ziel steht, der Screen ist verlassen.
  Future<void> tippeHaus(WidgetTester tester, Bildschirm bildschirm) async {
    await tester.tap(find.byKey(bildschirm.knopf));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    expect(
      find.byKey(bildschirm.ziel),
      findsOneWidget,
      reason:
          '${bildschirm.name} (AK4): Das Haus führt zur Spielwelt bzw. zum '
          'Start.',
    );
    expect(
      find.byKey(bildschirm.screen),
      findsNothing,
      reason:
          '${bildschirm.name} (AK4): Der Screen ist nach dem Tipp auf das '
          'Haus verlassen.',
    );
  }

  group('Haus nur noch zur Spielwelt oder zum Start (AK4)', () {
    for (final bildschirm in bildschirme) {
      testWidgets(
        '${bildschirm.name} (Tablet 1920×1200): Der Zurück-Knopf zeigt das '
        'Haus und führt zur Spielwelt bzw. zum Start, kein Schritt zurück '
        '(AK4)',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          alsAufloesung(tester, aufloesungNormal.groesse);
          await bildschirm.oeffnen(tester);

          erwarteHausFuehrtZuWeltOderStart(tester, bildschirm);
          await tippeHaus(tester, bildschirm);
          waechter.pruefen();
        },
      );

      testWidgets(
        '${bildschirm.name} (Phone-Quer 844×390): Der Zurück-Knopf zeigt das '
        'Haus und führt zur Spielwelt bzw. zum Start, kein Schritt zurück '
        '(AK4)',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          setzePruefViewport(tester, phoneQuer844);
          await bildschirm.oeffnen(tester);

          erwarteHausFuehrtZuWeltOderStart(tester, bildschirm);
          await tippeHaus(tester, bildschirm);
          waechter.pruefen();
        },
      );
    }

    testWidgets(
      'Spielwelt als Start-Route (Spielstand vorhanden): Das Haus führt '
      'auch ohne Stapel zum Start (AK4)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, aufloesungNormal.groesse);
        await weltMitFortschrittOeffnen(tester);

        final bildschirm = bildschirme.first;
        erwarteHausFuehrtZuWeltOderStart(tester, bildschirm);
        // Kein Screen unter der Spielwelt: Der Knopf nimmt den Ersatzweg
        // (Start ersetzt die Spielwelt) – dasselbe Ziel wie der Stapel.
        await tippeHaus(tester, bildschirm);
        waechter.pruefen();
      },
    );
  });
}
