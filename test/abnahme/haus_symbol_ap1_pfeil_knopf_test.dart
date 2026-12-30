import 'package:flutter/semantics.dart' show SemanticsNode;
import 'package:flutter/widgets.dart' show Key, Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';

import '../helfer/pruefgroessen.dart';
import '../helfer/symbol_finder.dart';
import '../ui/helpers/spiel_oeffnen.dart'
    show appStarten, erstenCharakterErstellen;
import 'ui2t2_kit.dart' show fotografieren;
import 'ui_kit.dart' show LayoutWaechter, alsAufloesung;

/// Abnahme AP1 des Issues „Haus-Symbol bedeutet mal Start, mal einen Schritt
/// zurück“ – Akzeptanzkriterien 1 und 2:
///
/// 1. „Öffnet man ein Minispiel, zeigt der Knopf oben links den linken Pfeil
///    (`Symbol.pfeilLinks`) statt des Hauses; ein Tippen darauf führt zum
///    Ort.“ [test]
/// 2. „Löst man im Minispiel die Zurück-Geste aus, landet man wie beim Tippen
///    auf den Pfeil-Knopf beim Ort.“ [test]
///
/// Gespielt wird wie ein Kind, in der Auflösung der Zielgeräte (1920×1200):
/// App öffnen → Charakter gestalten → Alter nennen → Spielwelt → Kachel des
/// Ortes → Auswahl-Karte → Minispiel. Dort steht der Knopf oben links.
/// Geprüft wird, was das Kind sieht: Im Knopf liegt der linke Pfeil, kein
/// Haus (auch sonst nicht im Minispiel), der Knopf liegt oben links und ist
/// treffbar, und der Vorleser hört weiter „Zurück zum Ort“ (Ziel und
/// Semantik bleiben). Ein Tipp auf den Knopf führt zum Ort.
///
/// Die Zurück-Geste des Geräts (Android: Wischen von der Kante / Zurück-Taste)
/// löst der Test über `tester.binding.handlePopRoute()` aus – derselbe Weg,
/// den das System der App meldet. Anschließend muss derselbe Ort stehen wie
/// nach dem Tipp; im selben Ablauf wird das Minispiel noch einmal geöffnet
/// und der Pfeil-Knopf getippt, damit beide Wege im Vergleich stehen.
///
/// Alle drei Minispiele der Registry teilen sich den Rahmen und werden je
/// über ihren echten Weg geöffnet.
void main() {
  // Bildschirmfotos werden geschrieben, nicht verglichen (kein Kriterium).
  autoUpdateGoldenFiles = true;

  // Deterministische Aufgaben für die Geldstadt, wie in den anderen Tests.
  setUp(GeldstadtSortieren.rundeZuruecksetzen);

  /// Der Zurück-Knopf oben links im Minispiel.
  final zurueck = find.byKey(const Key('spiel_zurueck_button'));

  /// Die drei Minispiele mit dem Weg dorthin: Kachel des Ortes in der
  /// Spielwelt, Auswahl-Karte im Ort, Key des Minispiel-Screens, Key des
  /// Ort-Screens (Ziel des Knopfs und der Geste), der Ortsname mit
  /// Präposition für die Testnamen und der Name des Bildschirmfotos des
  /// Minispiels.
  const spiele = [
    (
      name: 'Münzen sortieren',
      ortKarte: Key('ort_karte_geldstadt'),
      karte: Key('spiel_karte_geldstadt_sortieren'),
      screen: Key('spiel_screen_geldstadt_sortieren'),
      ort: Key('ort_screen_geldstadt'),
      ortName: 'zur Geldstadt',
      foto: 'ap1-haus-symbol-02-minispiel-geldstadt-pfeil',
    ),
    (
      name: 'Einkaufen',
      ortKarte: Key('ort_karte_einkaufsladen'),
      karte: Key('spiel_karte_einkaufsladen_bezahlen'),
      screen: Key('spiel_screen_einkaufsladen_bezahlen'),
      ort: Key('ort_screen_einkaufsladen'),
      ortName: 'zum Einkaufsladen',
      foto: 'ap1-haus-symbol-04-minispiel-einkaufsladen-pfeil',
    ),
    (
      name: 'Sparabenteuer',
      ortKarte: Key('ort_karte_bank'),
      karte: Key('bank_minigame_karte'),
      screen: Key('spiel_screen_sparabenteuer_werfen'),
      ort: Key('ort_screen_bank'),
      ortName: 'zur Bank',
      foto: 'ap1-haus-symbol-05-minispiel-sparabenteuer-pfeil',
    ),
  ];

  /// Bildschirmfoto nach `build/abnahme-bilder/` – kein Prüfkriterium, ein
  /// misslungenes Foto lässt den Test nicht scheitern.
  Future<void> foto(WidgetTester tester, String name) async {
    try {
      await fotografieren(tester, name);
    } on TestFailure catch (fehler) {
      printOnFailure('Bildschirmfoto „$name“ nicht entstanden: $fehler');
    }
  }

  /// Öffnet das Minispiel wie ein Kind: App → Charakter → Alter → Spielwelt
  /// → Kachel des Ortes → Auswahl-Karte. Nach jedem Schritt steht der
  /// erwartete Screen. Mit [fotoVorOrt] entsteht ein Foto des Ortes, bevor
  /// die Auswahl-Karte das Minispiel öffnet.
  Future<void> minigameOeffnen(
    WidgetTester tester, {
    required Key ortKarte,
    required Key karte,
    required Key screen,
    required Key ort,
    required String name,
    String? fotoVorOrt,
  }) async {
    await appStarten(tester);
    await erstenCharakterErstellen(tester);

    await tester.tap(find.byKey(ortKarte));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(ort),
      findsOneWidget,
      reason: '$name: Die Kachel der Spielwelt öffnet den Ort.',
    );
    if (fotoVorOrt != null) await foto(tester, fotoVorOrt);

    await tester.tap(find.byKey(karte));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(screen),
      findsOneWidget,
      reason: '$name: Die Auswahl-Karte öffnet das Minispiel.',
    );
  }

  /// Alle Label des Knotens, seiner Nachfahren und des Rahmen-Knotens, mit
  /// dem die App den runden Knopf unmittelbar umschließt.
  String labels(SemanticsNode knoten) {
    final liste = <String>[knoten.label, ?knoten.parent?.label];
    knoten.visitChildren((kind) {
      liste.add(labels(kind));
      return true;
    });
    return liste.join(' | ');
  }

  /// AK1 an der Station Minispiel: Der Knopf oben links trägt den linken
  /// Pfeil (sichtbar, vollständig im Knopf), kein Haus – im Knopf und sonst
  /// nirgends im Minispiel –, liegt links oben, ist treffbar und heißt für
  /// den Vorleser weiter „Zurück zum Ort“.
  void erwartePfeilObenLinks(WidgetTester tester, String wo) {
    expect(
      zurueck,
      findsOneWidget,
      reason: '$wo (AK1): Der Zurück-Knopf steht genau einmal auf dem '
          'Screen.',
    );
    expect(
      zurueck.hitTestable(),
      findsOneWidget,
      reason: '$wo (AK1): Der Knopf oben links ist treffbar – ein Tipp '
          'träfe ihn.',
    );

    final pfeil = find.descendant(of: zurueck, matching: symbol(Symbol.pfeilLinks));
    expect(
      pfeil,
      findsOneWidget,
      reason: '$wo (AK1): Der Knopf zeigt den linken Pfeil – er führt nur '
          'einen Schritt zurück zum Ort.',
    );
    final knopfRect = tester.getRect(zurueck);
    final pfeilRect = tester.getRect(pfeil);
    expect(
      pfeilRect.width > 0 && pfeilRect.height > 0,
      isTrue,
      reason: '$wo (AK1): Der Pfeil ist sichtbar gezeichnet ($pfeilRect).',
    );
    expect(
      knopfRect.contains(pfeilRect.topLeft) &&
          knopfRect.contains(pfeilRect.bottomRight),
      isTrue,
      reason: '$wo (AK1): Der Pfeil liegt vollständig im Knopf: Pfeil '
          '$pfeilRect, Knopf $knopfRect.',
    );
    expect(
      find.descendant(of: zurueck, matching: symbol(Symbol.haus)),
      findsNothing,
      reason: '$wo (AK1): Im Knopf liegt kein Haus mehr – das Haus bedeutet '
          'nur noch Spielwelt bzw. Start.',
    );
    expect(
      symbol(Symbol.haus),
      findsNothing,
      reason: '$wo (AK1): Im Minispiel steht kein Haus-Symbol.',
    );

    final Size logisch =
        tester.view.physicalSize / tester.view.devicePixelRatio;
    expect(
      knopfRect.center.dx < logisch.width / 2 &&
          knopfRect.center.dy < logisch.height / 2,
      isTrue,
      reason: '$wo (AK1): Der Knopf liegt oben links ($knopfRect auf '
          '$logisch).',
    );

    final label = labels(tester.getSemantics(zurueck));
    expect(
      label,
      contains('Zurück zum Ort'),
      reason: '$wo (AK1): Ziel und Semantik bleiben – der Vorleser hört '
          'weiter „Zurück zum Ort“ (Labels: $label).',
    );
  }

  /// Prüft, dass das Minispiel verlassen und der [ort] erreicht ist.
  void erwarteOrt(Key screen, Key ort, String wo, String ak) {
    expect(
      find.byKey(ort),
      findsOneWidget,
      reason: '$wo ($ak): Der Ort steht nach dem Zurück.',
    );
    expect(
      find.byKey(screen),
      findsNothing,
      reason: '$wo ($ak): Das Minispiel ist verlassen.',
    );
  }

  group('AK1 Im Minispiel zeigt der Knopf oben links den linken Pfeil, ein '
      'Tipp führt zum Ort', () {
    for (final (i, spiel) in spiele.indexed) {
      final wo = 'Minispiel ${spiel.name}';
      testWidgets(
        'AK1 $wo öffnen: Der Knopf oben links zeigt den linken Pfeil statt '
        'des Hauses – ein Tipp darauf führt ${spiel.ortName}',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          alsAufloesung(tester, aufloesungNormal.groesse);

          await minigameOeffnen(
            tester,
            ortKarte: spiel.ortKarte,
            karte: spiel.karte,
            screen: spiel.screen,
            ort: spiel.ort,
            name: spiel.name,
            fotoVorOrt: i == 0 ? 'ap1-haus-symbol-01-ort-geldstadt' : null,
          );
          erwartePfeilObenLinks(tester, wo);
          await foto(tester, spiel.foto);

          await tester.tap(zurueck);
          await tester.pumpAndSettle(const Duration(milliseconds: 400));

          erwarteOrt(spiel.screen, spiel.ort, wo, 'AK1');
          if (i == 0) {
            await foto(tester, 'ap1-haus-symbol-03-ort-nach-tipp-auf-pfeil');
          }
          waechter.pruefen();
        },
        semanticsEnabled: true,
      );
    }
  });

  group('AK2 Die Zurück-Geste im Minispiel führt wie der Pfeil-Knopf zum '
      'Ort', () {
    for (final (i, spiel) in spiele.indexed) {
      final wo = 'Minispiel ${spiel.name}';
      testWidgets(
        'AK2 $wo: Die Zurück-Geste führt wie der Tipp auf den Pfeil-Knopf '
        '${spiel.ortName}',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          alsAufloesung(tester, aufloesungNormal.groesse);

          await minigameOeffnen(
            tester,
            ortKarte: spiel.ortKarte,
            karte: spiel.karte,
            screen: spiel.screen,
            ort: spiel.ort,
            name: spiel.name,
          );
          erwartePfeilObenLinks(tester, wo);

          // Die Geste des Geräts: System-Zurück an die App.
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle(const Duration(milliseconds: 400));

          erwarteOrt(spiel.screen, spiel.ort, wo, 'AK2');
          if (i == 0) {
            await foto(tester, 'ap1-haus-symbol-06-ort-nach-zurueck-geste');
          }

          // Der Vergleich im selben Ablauf: Minispiel noch einmal öffnen und
          // den Pfeil-Knopf tippen – derselbe Ort.
          await tester.tap(find.byKey(spiel.karte));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.byKey(spiel.screen),
            findsOneWidget,
            reason: '$wo (AK2): Die Auswahl-Karte öffnet das Minispiel '
                'erneut.',
          );
          erwartePfeilObenLinks(tester, '$wo (zweiter Besuch)');
          await tester.tap(zurueck);
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          erwarteOrt(spiel.screen, spiel.ort, wo, 'AK2');
          waechter.pruefen();
        },
        semanticsEnabled: true,
      );
    }
  });
}
