import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/character_view.dart';

import '../helfer/bekannte_befunde.dart';
import '../helfer/pruefgroessen.dart';
import '../helfer/screen_pruefer.dart';
import 'helpers/spiel_oeffnen.dart';
import 'helpers/ui_checks.dart';

/// UI-Qualität der Charakter-Erstellung (UI-Überholung 2, Teil 2 – AP6,
/// Akzeptanzkriterium 9: „In der Charakter-Erstellung ist jede Auswahl
/// vollständig lesbar.“).
///
/// Die Frisur- und Gesicht-Auswahl steht als Auswahl-Chips da (Entwurf
/// `01_charakter_*`): „Kurz“, „Lang“, „Locken“, „Zöpfe“ und „Rund“, „Oval“,
/// „Eckig“ – die Pfeil-Karussells mit dem fest 250 dp breiten Anzeige-Feld
/// („Gesicht: Rundes G…“) sind weg. Geprüft wird über den echten ersten
/// Start in beiden Querformat-Prüfgrößen (1280×800, 1920×1200) – so läuft die
/// App auf den Tablets (Issue „Spielstand sicher speichern, …“, AP7):
///
/// - jeder Chip existiert, sein Text steht in einer Zeile, ohne Ellipse und
///   vollständig innerhalb des Chips (Kriterium 3)
/// - jeder Chip ist sichtbar, an seiner Mitte treffbar und ≥ 48×48 dp; keine
///   zwei interaktiven Elemente überlappen sich; kein Overflow
/// - der aktive Chip ist gekennzeichnet, ein Tipp wählt die Option und die
///   Vorschau zeigt sie sofort (AK6)
/// - Aufbau wie der Entwurf: Querformat Vorschau-Karte links von der
///   Auswahl-Karte (gleich hoch), mindestens
///   12 dp zwischen den Karten
/// - der Screen-Prüfer meldet auf dem Screen nichts mehr (vorher: „Gesicht:
///   Rundes Gesicht“ abgeschnitten, Pfeil-Abstände 10 dp, Podest-Überlappung)
void main() {
  /// Alle Auswahl-Chips mit Schlüssel und Option.
  final chips = [
    for (final f in Frisur.values) ('frisur_chip_${f.name}', f.kurzLabel, f.label),
    for (final g in Gesichtsform.values) ('gesicht_chip_${g.name}', g.kurzLabel, g.label),
  ];

  /// Die früheren Pfeil-Karussells – sie dürfen nicht mehr existieren.
  const pfeile = [
    'frisur_zurueck',
    'frisur_vor',
    'gesicht_zurueck',
    'gesicht_vor',
    'frisur_anzeige',
    'gesicht_anzeige',
  ];

  /// Interaktive Elemente der Charakter-Erstellung.
  Map<String, Finder> interaktiv() => {
        for (final (schluessel, _, _) in chips) 'Chip $schluessel': find.byKey(Key(schluessel)),
        for (var i = 0; i < haarfarben.length; i++)
          'Farbpunkt Haarfarbe $i': find.byKey(Key('haarfarbe_$i')),
        for (var i = 0; i < anzugfarben.length; i++)
          'Farbpunkt Anzug $i': find.byKey(Key('anzugfarbe_$i')),
        'Start-Button': find.byKey(const Key('start_button')),
      };

  /// Der Text eines Chips (genau einer) und sein Absatz.
  RenderParagraph chipText(WidgetTester tester, String schluessel) =>
      tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.byKey(Key(schluessel)),
          matching: find.byType(RichText),
        ),
      );

  /// Die Fläche eines Chips (die `Material`-Farbe): gefüllt, wenn aktiv.
  Color chipFlaeche(WidgetTester tester, String schluessel) => tester
      .widget<Material>(
        find.descendant(
          of: find.byKey(Key(schluessel)),
          matching: find.byType(Material),
        ),
      )
      .color!;

  Character vorschau(WidgetTester tester) => tester
      .widget<CharacterView>(find.byKey(const Key('charakter_vorschau')))
      .character;

  /// Jeder Chip: Text in einer Zeile, nicht abgeschnitten, vollständig im
  /// Chip, Beschriftung = Kurzlabel der Option.
  void pruefeChipsLesbar(WidgetTester tester) {
    for (final (schluessel, kurz, _) in chips) {
      final chip = find.byKey(Key(schluessel));
      expect(chip, findsOneWidget, reason: 'Der Chip „$schluessel“ fehlt.');
      final absatz = chipText(tester, schluessel);
      expect(
        absatz.text.toPlainText(includeSemanticsLabels: false),
        kurz,
        reason: '„$schluessel“ zeigt das Kurzlabel „$kurz“ (Entwurf).',
      );
      expect(
        absatz.didExceedMaxLines,
        isFalse,
        reason: '„$schluessel“: Der Text ist nicht mit Ellipse abgekürzt '
            '(Kriterium 3, vorher „Gesicht: Rundes G…“).',
      );
      expect(
        zeilenAnfaenge(absatz),
        isEmpty,
        reason: '„$schluessel“: Der Text steht in einer Zeile.',
      );
      final textRect = tester.getRect(
        find.descendant(of: chip, matching: find.byType(RichText)),
      );
      final chipRect = tester.getRect(chip);
      expect(
        textRect.left,
        greaterThanOrEqualTo(chipRect.left),
        reason: '„$schluessel“: Der Text beginnt im Chip.',
      );
      expect(
        textRect.right,
        lessThanOrEqualTo(chipRect.right + 0.5),
        reason: '„$schluessel“: Der Text endet im Chip (rechts abgeschnitten?).',
      );
      expect(
        textRect.right - textRect.left,
        lessThanOrEqualTo(absatz.size.width + 0.5),
        reason: '„$schluessel“: Der Text passt in seine Box.',
      );
    }
  }

  /// Ausrichtung des Panels: Querformat nebeneinander – mit gleichem
  /// Kartenmaß und 24 dp Abstand.
  void pruefeAufbau(WidgetTester tester, Size groesse) {
    final vorschauKarte =
        tester.getRect(find.byKey(const Key('charakter_vorschau_karte')));
    final auswahlKarte =
        tester.getRect(find.byKey(const Key('charakter_auswahl_karte')));
    expect(
      vorschauKarte.right,
      lessThanOrEqualTo(auswahlKarte.left + 0.5),
      reason: 'Querformat: Die Vorschau steht links von der Auswahl '
          '(Entwurf 01_charakter_quer).',
    );
    expect(
      vorschauKarte.top,
      closeTo(auswahlKarte.top, 0.5),
      reason: 'Querformat: Beide Karten beginnen auf gleicher Höhe.',
    );
    expect(
      vorschauKarte.height,
      closeTo(auswahlKarte.height, 0.5),
      reason: 'Querformat: Beide Karten sind gleich hoch.',
    );
    expect(
      auswahlKarte.left - vorschauKarte.right,
      greaterThanOrEqualTo(12),
      reason: 'Mindestens 12 dp zwischen den Karten (Kriterium 5).',
    );
    final bildschirm = Offset.zero & groesse;
    for (final (name, rect) in [
      ('Vorschau-Karte', vorschauKarte),
      ('Auswahl-Karte', auswahlKarte),
      (
        'Start-Button',
        tester.getRect(find.byKey(const Key('start_button'))),
      ),
    ]) {
      expect(
        bildschirm.contains(rect.topLeft) && bildschirm.contains(rect.bottomRight),
        isTrue,
        reason: '$name liegt vollständig im Bild ($rect).',
      );
    }
    // Alles in Nenngröße: Das Panel wird nicht herunterskaliert – die Chips
    // sind global exakt 48 dp hoch (die Schrift bleibt in ihrer lesbaren
    // Größe).
    expect(
      tester.getRect(find.byKey(const Key('frisur_chip_kurz'))).height,
      closeTo(AppTouch.min, 0.5),
      reason: 'Die Chips haben ihre Nennhöhe (kein FittedBox-Schrumpfen).',
    );
  }

  group('Charakter-Erstellung: Auswahl lesbar (AP6, AK9)', () {
    for (final groesse in pruefgroessen) {
      testWidgets(
          'Jede Frisur- und Gesicht-Auswahl steht als Chip vollständig lesbar da, ohne Pfeile — ${groesse.name}',
          (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, groesse.groesse);
        await appStarten(tester);

        // Die Pfeil-Karussells sind weg; jede Option ist ein eigener Chip.
        for (final schluessel in pfeile) {
          expect(
            find.byKey(Key(schluessel)),
            findsNothing,
            reason: '„$schluessel“ (Pfeil-Karussell) gibt es nicht mehr.',
          );
        }
        expect(find.text('Gesicht: Rundes Gesicht'), findsNothing,
            reason: 'Das alte Anzeige-Feld ist weg.');

        pruefeChipsLesbar(tester);

        // Die Chips stehen je Gruppe in einer Reihe.
        for (final praefix in const ['frisur_chip', 'gesicht_chip']) {
          final zeilen = [
            for (final (schluessel, _, _) in chips)
              if (schluessel.startsWith(praefix))
                tester.getRect(find.byKey(Key(schluessel))).top,
          ];
          expect(
            zeilen.toSet(),
            hasLength(1),
            reason: '„$praefix“: Alle Chips stehen in einer Reihe ($zeilen).',
          );
        }

        // Bedienbarkeit: sichtbar, treffbar, ≥ 48×48 dp, keine Überlappung.
        final elemente = interaktiv();
        for (final eintrag in elemente.entries) {
          pruefeInteraktiv(tester,
              finder: eintrag.value, name: eintrag.key);
        }
        pruefeKeineUeberlappung(tester, interaktiv: elemente);
        pruefeAufbau(tester, groesse.groesse);
        waechter.pruefen();
      });

      testWidgets(
          'Der aktive Chip ist gefüllt, ein Tipp wählt die Option und die Vorschau zeigt sie sofort — ${groesse.name}',
          (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, groesse.groesse);
        await appStarten(tester);

        // Anfangs: „Kurz“ und „Rund“ sind aktiv – genau ein Chip je Gruppe.
        for (final praefix in const ['frisur_chip', 'gesicht_chip']) {
          final aktiv = [
            for (final (schluessel, _, _) in chips)
              if (schluessel.startsWith(praefix) &&
                  chipFlaeche(tester, schluessel) == AppColors.aktion)
                schluessel,
          ];
          expect(
            aktiv,
            [praefix == 'frisur_chip' ? 'frisur_chip_kurz' : 'gesicht_chip_rund'],
            reason: '„$praefix“: Genau der Standard-Chip ist gefüllt.',
          );
        }

        // Jede Option ist mit einem Tipp erreichbar und sofort sichtbar.
        for (final f in Frisur.values) {
          await tester.tap(find.byKey(Key('frisur_chip_${f.name}')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(vorschau(tester).frisur, f,
              reason: 'Chip „${f.kurzLabel}“ wählt die Frisur (AK6).');
          final aktiv = [
            for (final x in Frisur.values)
              if (chipFlaeche(tester, 'frisur_chip_${x.name}') == AppColors.aktion)
                x.name,
          ];
          expect(aktiv, [f.name],
              reason: 'Nach dem Tipp ist nur „${f.kurzLabel}“ gefüllt.');
        }
        for (final g in Gesichtsform.values) {
          await tester.tap(find.byKey(Key('gesicht_chip_${g.name}')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(vorschau(tester).gesichtsform, g,
              reason: 'Chip „${g.kurzLabel}“ wählt das Gesicht (AK6).');
          final aktiv = [
            for (final x in Gesichtsform.values)
              if (chipFlaeche(tester, 'gesicht_chip_${x.name}') == AppColors.aktion)
                  x.name,
          ];
          expect(aktiv, [g.name],
              reason: 'Nach dem Tipp ist nur „${g.kurzLabel}“ gefüllt.');
        }

        // Auch im geänderten Zustand bleibt alles lesbar und bedienbar.
        pruefeChipsLesbar(tester);
        pruefeKeineUeberlappung(tester, interaktiv: interaktiv());
        waechter.pruefen();
      });

      testWidgets(
          'Screen-Prüfer: kein Abschneiden, kein Wortumbruch, keine Überlappung, Abstände ≥ 12 dp — ${groesse.name}',
          (tester) async {
        alsAufloesung(tester, groesse.groesse);
        await appStarten(tester);

        // Standardeinstellung …
        var befunde =
            await pruefeScreen(tester, screen: 'start_erstellung');
        expect(
          befunde,
          isEmpty,
          reason: 'Der Screen-Prüfer meldet nichts mehr (vorher: „Gesicht: '
              'Rundes Gesicht“ abgeschnitten, Pfeil-Abstände 10 dp, '
              'Podest-Überlappung):\n${befunde.join('\n')}',
        );
        final abgleich = gleicheBefundeAb(
          screen: 'start_erstellung',
          gefunden: befunde,
          bekannt: bekannteBefunde['start_erstellung'] ?? const {},
          ausnahmen: ausnahmen,
        );
        expect(
          abgleich.ok,
          isTrue,
          reason: 'Die Befund-Liste hat für die Charakter-Erstellung keinen '
              'Eintrag mehr (Liste schrumpft): ${abgleich.veraltet}',
        );

        // … und nach einer Änderung (andere Frisur, anderes Gesicht).
        await tester.tap(find.byKey(const Key('frisur_chip_locken')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('gesicht_chip_eckig')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        befunde = await pruefeScreen(tester, screen: 'start_erstellung');
        expect(
          befunde,
          isEmpty,
          reason: 'Auch nach der Auswahl meldet der Prüfer nichts:\n'
              '${befunde.join('\n')}',
        );
      });
    }
  });

  testWidgets(
      'Semantics: Ein Chip ist ein Knopf mit dem ausführlichen Namen der Option, der aktive ist ausgewählt',
      (tester) async {
    final semantik = tester.ensureSemantics();
    alsAufloesung(tester, pruefgroessen.first.groesse);
    await appStarten(tester);
    try {
      // Ein Knoten je Chip: ausführlicher Name, Knopf, fokussierbar, tippbar;
      // der aktive ist ausgewählt.
      expect(
        tester.getSemantics(find.byKey(const Key('frisur_chip_kurz'))),
        matchesSemantics(
          label: 'Kurze Haare',
          isButton: true,
          isSelected: true,
          isFocusable: true,
          hasSelectedState: true,
          hasFocusAction: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.byKey(const Key('gesicht_chip_eckig'))),
        matchesSemantics(
          label: 'Eckiges Gesicht',
          isButton: true,
          isFocusable: true,
          hasSelectedState: true,
          hasFocusAction: true,
          hasTapAction: true,
        ),
      );
    } finally {
      semantik.dispose();
    }
  });
}
