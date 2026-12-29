import 'dart:convert' show latin1;
import 'dart:io';

import 'package:flutter/rendering.dart' show SemanticsNode;
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/registry/minigame_registry.dart';
import 'package:muenzrakete/core/registry/modules.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/ort_fortschritt.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/screens/minigames/einkaufsladen/einkaufsladen_bezahlen.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/screens/minigames/sparabenteuer/sparabenteuer_werfen.dart';
import 'package:muenzrakete/ui/widgets/minigame_karte.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/layout_check.dart' show setzePruefViewport;
import '../helfer/pruefgroessen.dart';
import '../helfer/symbol_finder.dart' show symbol;
import '../ui/helpers/spiel_oeffnen.dart'
    show appStarten, erstenCharakterErstellen;
import 'ui2t2_kit.dart' show fotografieren;
import 'ui_kit.dart' show alsAufloesung;

/// Abnahme „Minispiel-Karten: Schwierigkeits-Sterne sehen wie verdiente
/// Sterne aus“ (AP1 – Akzeptanzkriterien 1 bis 3).
///
/// Beobachtet wurde eine Karte „Sparabenteuer“ mit 1 von 3 gefüllten Sternen,
/// obwohl der Ort als geschafft mit 3 Sternen angezeigt wurde: Die Karte
/// zeigte die *Schwierigkeit* des Minispiels mit denselben Sternen wie die
/// *Belohnung*. Seit AP1 zeigt die Karte die Schwierigkeit nicht mehr –
/// Sterne im Umfeld eines Orts stehen nur noch für erreichte Sterne. Das
/// Modell (`Minigame.schwierigkeit`) bleibt unverändert.
///
/// Gespielt wird wie ein Kind, das die App öffnet: Charakter gestalten →
/// Spielwelt → Orts-Kachel antippen → Minispiel-Karte ansehen. Die drei
/// Orte der ersten Welt decken alle Schwierigkeiten ab (Geldstadt 2,
/// Einkaufsladen 3, Bank 1) – vor der Änderung zeigte jede Karte so viele
/// volle Sterne und die übrigen als leere Sterne, also beide Symbole
/// (`Symbol.stern` und `Symbol.sternLeer`).
void main() {
  // Bildschirmfotos werden geschrieben, nicht verglichen (kein Kriterium).
  autoUpdateGoldenFiles = true;

  Finder key(String schluessel) => find.byKey(Key(schluessel));

  /// Findet jedes SymbolBild, das einen Stern zeigt – voll oder leer.
  final sterne = find.byWidgetPredicate(
    (w) =>
        w is SymbolBild &&
        (w.symbol == Symbol.stern || w.symbol == Symbol.sternLeer),
    description: 'SymbolBild mit Symbol.stern oder Symbol.sternLeer',
  );

  /// Die drei Orte der ersten Welt mit dem Weg des Kindes zu ihrer
  /// Minispiel-Karte (Reihenfolge der Spielwelt).
  const orte = <_OrtMitKarte>[
    _OrtMitKarte(
      name: 'Geldstadt',
      ortKarte: Key('ort_karte_geldstadt'),
      ortScreen: Key('ort_screen_geldstadt'),
      karte: Key('spiel_karte_geldstadt_sortieren'),
      spiel: 'Münzen sortieren',
    ),
    _OrtMitKarte(
      name: 'Einkaufsladen',
      ortKarte: Key('ort_karte_einkaufsladen'),
      ortScreen: Key('ort_screen_einkaufsladen'),
      karte: Key('spiel_karte_einkaufsladen_bezahlen'),
      spiel: 'Einkaufen',
    ),
    _OrtMitKarte(
      name: 'Bank',
      ortKarte: Key('ort_karte_bank'),
      ortScreen: Key('ort_screen_bank'),
      karte: Key('spiel_karte_sparabenteuer_werfen'),
      spiel: 'Sparabenteuer',
    ),
  ];

  /// Der Weg des Kindes von der Spielwelt in den Ort: Kachel antippen, bis
  /// der Ort steht.
  Future<void> ortOeffnen(WidgetTester tester, _OrtMitKarte ort) async {
    expect(
      find.byKey(ort.ortKarte),
      findsOneWidget,
      reason: '${ort.name}: Die Kachel steht in der Spielwelt.',
    );
    await tester.tap(find.byKey(ort.ortKarte));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(ort.ortScreen),
      findsOneWidget,
      reason: '${ort.name}: Die Kachel öffnet den Ort.',
    );
  }

  /// Was ein Kind auf der Minispiel-Karte sieht (AK1): kein Stern – weder
  /// voll noch leer –, dafür weiterhin das Play-Symbol und der Name; und die
  /// Karte ist noch da.
  void pruefeKarteOhneSterne(
    WidgetTester tester,
    _OrtMitKarte ort, {
    String? wo,
  }) {
    final karte = find.byKey(ort.karte);
    final begruendung = wo == null ? ort.name : '${ort.name} ($wo)';
    expect(
      find.ancestor(of: karte, matching: find.byType(MinigameKarte)),
      findsOneWidget,
      reason: '$begruendung: Die Minispiel-Karte steht im Ort.',
    );
    expect(
      find.descendant(of: karte, matching: sterne),
      findsNothing,
      reason:
          '$begruendung – AK1: Die Minispiel-Karte zeigt kein '
          'SymbolBild mit Symbol.stern oder Symbol.sternLeer. Sterne am Ort '
          'stehen nur für erreichte Sterne, nicht für die Schwierigkeit.',
    );
    expect(
      find.descendant(of: karte, matching: find.text(ort.spiel)),
      findsOneWidget,
      reason:
          '$begruendung: Der Name des Minispiels bleibt auf der Karte '
          '(ohne Lesen: Vorschaubild, Name, Play).',
    );
    expect(
      find.descendant(of: karte, matching: symbol(Symbol.play)),
      findsOneWidget,
      reason: '$begruendung: Das Play-Symbol bleibt das Start-Signal.',
    );
  }

  /// Startet die App mit einem Spielstand, der [fortschritt] an den Orten der
  /// ersten Welt hat (und einem Alter, damit die App direkt in der Spielwelt
  /// startet) – wie ein Kind, das schon gespielt hat.
  Future<void> appMitFortschrittStarten(
    WidgetTester tester,
    Map<String, OrtFortschritt> fortschritt,
  ) async {
    final persistenz = InMemoryPersistence();
    final stand = GameState(
      persistenz: persistenz,
      // Die Sterne im HUD zählen, was die Orte hergegeben haben (3 je Ort).
      sterne: fortschritt.values.fold(0, (sum, ort) => sum + ort.sterne),
      fortschritt: {WeltId.welt1: fortschritt},
    );
    await stand.charakterErstellen(const Character());
    await stand.alterSetzen(7);
    await tester.pumpWidget(
      MuenzRaketeApp(
        sound: FakeSoundService(),
        sprache: FakeSpeechService(),
        persistenz: persistenz,
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      key('welt_zurueck_button'),
      findsOneWidget,
      reason: 'Mit Spielstand und Alter startet die App in der Spielwelt.',
    );
  }

  group('AK1 – Minispiel-Karte ohne Schwierigkeits-Sterne', () {
    testWidgets(
      'AK1: Der Einkaufsladen ist mit 3 Sternen geschafft – die Spielwelt-Kachel zeigt 3 von 3 Sternen, die Minispiel-Karte im Ort zeigt keinen Stern, nur Vorschaubild, Namen und Play',
      (tester) async {
        alsAufloesung(tester, querGross.groesse);

        await appMitFortschrittStarten(tester, {
          Welt1Orte.einkaufsladen: const OrtFortschritt(
            geschafft: true,
            sterne: 3,
          ),
          // Wie im Bildschirmfoto des Issues: auch die Bank ist geschafft.
          Welt1Orte.bank: const OrtFortschritt(geschafft: true, sterne: 3),
        });

        // Die Spielwelt zeigt den Einkaufsladen als geschafft mit 3 von 3
        // Sternen (erreichte Sterne – das bleibt so).
        final kachel = key('ort_karte_einkaufsladen');
        expect(
          find.descendant(of: kachel, matching: key('ort_haken')),
          findsOneWidget,
          reason: 'Spielwelt: Der Einkaufsladen trägt das Häkchen „geschafft“.',
        );
        expect(
          find.descendant(of: kachel, matching: key('ort_stern_voll_0')),
          findsOneWidget,
          reason: 'Spielwelt: erster erreichter Stern.',
        );
        expect(
          find.descendant(of: kachel, matching: key('ort_stern_voll_1')),
          findsOneWidget,
          reason: 'Spielwelt: zweiter erreichter Stern.',
        );
        expect(
          find.descendant(of: kachel, matching: key('ort_stern_voll_2')),
          findsOneWidget,
          reason: 'Spielwelt: dritter erreichter Stern.',
        );
        expect(
          find.descendant(of: kachel, matching: key('ort_stern_leer_0')),
          findsNothing,
          reason: 'Spielwelt: Bei 3 von 3 Sternen bleibt kein Stern leer.',
        );
        await fotografieren(tester, 'ap1-spielwelt-einkaufsladen-3-sterne');

        // Das Kind tippt die Kachel und sieht die Minispiel-Karte des Orts.
        // Vorher: drei volle Sterne (Schwierigkeit 3) auf der Karte.
        final einkaufsladen = orte[1];
        await ortOeffnen(tester, einkaufsladen);
        pruefeKarteOhneSterne(tester, einkaufsladen);
        await fotografieren(
          tester,
          'ap1-karte-einkaufsladen-geschafft-${querGross.name}',
        );

        // Zurück in die Spielwelt, hinein in die Bank (Sparabenteuer,
        // Schwierigkeit 1 – vorher ein voller und zwei leere Sterne).
        await tester.tap(key('ort_zurueck_button'));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          key('welt_zurueck_button'),
          findsOneWidget,
          reason: '„Zurück zur Spielwelt“ führt zurück in die Spielwelt.',
        );
        final bank = orte[2];
        await ortOeffnen(tester, bank);
        pruefeKarteOhneSterne(tester, bank);
        await fotografieren(
          tester,
          'ap1-karte-bank-geschafft-${querGross.name}',
        );
      },
    );

    for (final groesse in pruefgroessen) {
      testWidgets(
        'AK1: In allen drei Orten (Geldstadt, Einkaufsladen, Bank) zeigt die Minispiel-Karte keinen Stern – ${groesse.name}',
        (tester) async {
          alsAufloesung(tester, groesse.groesse);

          await appStarten(tester);
          await erstenCharakterErstellen(tester);

          for (final ort in orte) {
            await ortOeffnen(tester, ort);
            pruefeKarteOhneSterne(tester, ort, wo: groesse.name);
            if (groesse == querGross) {
              final kurz = ort.name.toLowerCase();
              await fotografieren(tester, 'ap1-karte-$kurz-${groesse.name}');
            }
            // Haus-Knopf → zurück in die Spielwelt, weiter zum nächsten Ort.
            await tester.tap(key('ort_zurueck_button'));
            await tester.pumpAndSettle(const Duration(milliseconds: 400));
            expect(
              key('welt_zurueck_button'),
              findsOneWidget,
              reason: '${ort.name}: „Zurück zur Spielwelt“ führt zurück.',
            );
          }
        },
      );
    }

    testWidgets(
      'AK1: Bank im Phone-Querformat – auch die kompakte Minispiel-Karte in der Kopfzeile zeigt keinen Stern',
      (tester) async {
        // Das Bildschirmfoto des Issues stammt aus dem Phone-Querformat; dort
        // steht die kompakte Karte (56 dp) in der Kopfzeile der Bank.
        setzePruefViewport(tester, phoneQuer844);

        await appStarten(tester);
        await erstenCharakterErstellen(tester);

        final bank = orte[2];
        await ortOeffnen(tester, bank);
        expect(
          find.byKey(const Key('bank_minigame_karte')),
          findsOneWidget,
          reason: 'Bank: Die kompakte Startkarte steht in der Kopfzeile.',
        );
        expect(
          tester.getSize(find.byType(MinigameKarte)).height,
          lessThan(96),
          reason:
              'Bank: Die Karte im Phone-Querformat ist die kompakte '
              'Variante.',
        );
        pruefeKarteOhneSterne(tester, bank, wo: phoneQuer844.name);
        await fotografieren(
          tester,
          'ap1-karte-bank-kompakt-${phoneQuer844.name}',
        );
      },
    );

    test('AK1: In lib/ui/widgets/minigame_karte.dart gibt es kein _sterne() mehr – weder die Methode noch ihren Aufruf', () {
      // Der sichtbare Teil von AK1 (keine Sterne) steht in den Tests oben;
      // hier der strukturelle: Die Methode ist mit ihrem Aufruf entfernt.
      final datei = File('lib/ui/widgets/minigame_karte.dart');
      expect(
        datei.existsSync(),
        isTrue,
        reason: 'Die Datei der Minispiel-Karte muss existieren.',
      );
      final zeilen = latin1.decode(datei.readAsBytesSync()).split('\n');
      final treffer = <String>[
        for (var i = 0; i < zeilen.length; i++)
          if (zeilen[i].contains('_sterne')) '${i + 1}: ${zeilen[i].trim()}',
      ];
      expect(
        treffer,
        isEmpty,
        reason:
            'AK1: `_sterne()` und sein Aufruf sind entfernt – '
            'gefunden: ${treffer.join(' | ')}',
      );
    });
  });

  group(
    'AK2 – Semantik-Text der Karte ohne „Schwierigkeit x von 3 Sternen“',
    () {
      /// Der Knoten und alle seine Nachfahr-Knoten.
      List<SemanticsNode> teilbaum(SemanticsNode knoten) {
        final liste = <SemanticsNode>[knoten];
        knoten.visitChildren((kind) {
          liste.addAll(teilbaum(kind));
          return true;
        });
        return liste;
      }

      testWidgets(
        'AK2: Der Vorleser-Text der Minispiel-Karte nennt in allen drei Orten nur das Starten des Minispiels – kein „Schwierigkeit x von 3 Sternen“',
        (tester) async {
          alsAufloesung(tester, querKlein.groesse);
          // Ohne eingeschaltete Semantik wäre der Knoten leer und die Prüfung
          // trügerisch grün (Entwurf, Abschnitt 7).
          final semantik = tester.ensureSemantics();
          try {
            await appStarten(tester);
            await erstenCharakterErstellen(tester);

            for (final ort in orte) {
              await ortOeffnen(tester, ort);
              final karte = find.byKey(ort.karte);
              expect(karte, findsOneWidget);
              final knoten = tester.getSemantics(karte);
              final texte = teilbaum(knoten).map((k) => k.label).toList();

              // Nicht ins Leere geprüft: Die Karte sagt, welches Minispiel sie
              // startet, und ist ein antippbarer Knopf.
              expect(
                knoten.label,
                startsWith('Minispiel ${ort.spiel} starten'),
                reason:
                    '${ort.name} – AK2: Der Vorleser-Text der Karte nennt '
                    'das Minispiel (Knoten: $texte).',
              );
              expect(
                knoten.label.trim(),
                isNotEmpty,
                reason:
                    '${ort.name} – AK2: Der Knoten der Karte trägt '
                    'überhaupt einen Text (Semantik ist eingeschaltet).',
              );
              expect(
                texte.any((t) => t.contains('Schwierigkeit')),
                isFalse,
                reason:
                    '${ort.name} – AK2: Kein Bestandteil „Schwierigkeit“ im '
                    'Semantik-Text der Karte (Knoten: $texte).',
              );
              expect(
                texte.any(
                  (t) =>
                      RegExp(r'Schwierigkeit\s*\d+\s*von\s*3\s*Sternen')
                          .hasMatch(t),
                ),
                isFalse,
                reason:
                    '${ort.name} – AK2: Kein „Schwierigkeit x von 3 '
                    'Sternen“ im Semantik-Text der Karte (Knoten: $texte).',
              );
              expect(
                texte.any((t) => t.contains('Stern')),
                isFalse,
                reason:
                    '${ort.name} – AK2: Die Karte spricht keine Sterne an '
                    '– Sterne am Ort sind erreichte Sterne (Knoten: $texte).',
              );
              expect(
                knoten.getSemanticsData().hasAction(SemanticsAction.tap),
                isTrue,
                reason: '${ort.name}: Die Karte bleibt antippbar.',
              );

              await tester.tap(key('ort_zurueck_button'));
              await tester.pumpAndSettle(const Duration(milliseconds: 400));
              expect(
                key('welt_zurueck_button'),
                findsOneWidget,
                reason: '${ort.name}: „Zurück zur Spielwelt“ führt zurück.',
              );
            }
          } finally {
            semantik.dispose();
          }
        },
      );
    },
  );

  group('AK3 – Minigame.schwierigkeit bleibt im Modell', () {
    test('AK3: Ein Minigame mit Schwierigkeit 2 gibt sie unverändert zurück – auch über die Registry; die drei registrierten Minispiele behalten 1, 2 und 3', () {
      // Angelegt und unverändert wieder ausgelesen – direkt und über die
      // Registry der App, die die Orte für ihre Karten befragen.
      const spiel = _TestMinispiel(schwierigkeit: 2);
      expect(
        spiel.schwierigkeit,
        2,
        reason: 'AK3: Eine angelegte Schwierigkeit kommt unverändert zurück.',
      );
      const spiel3 = _TestMinispiel(schwierigkeit: 3);
      expect(
        spiel3.schwierigkeit,
        3,
        reason: 'AK3: Auch die höchste Schwierigkeit bleibt unverändert.',
      );
      expect(
        const _TestMinispielOhneSchwierigkeit().schwierigkeit,
        1,
        reason: 'AK3: Der Standard (ein Stern) bleibt im Modell.',
      );

      final registry = MinigameRegistry()..registrieren(spiel);
      expect(
        registry.finde(_TestMinispiel.idWert)?.schwierigkeit,
        2,
        reason:
            'AK3: Über die Registry angelegt und unverändert '
            'ausgelesen.',
      );
      registry.zuruecksetzen();

      const erwartet = {
        SparAbenteuerWerfen.idWert: 1,
        GeldstadtSortieren.idWert: 2,
        EinkaufsladenBezahlen.idWert: 3,
      };
      for (final eintrag in erwartet.entries) {
        final registriert = minigameRegistry.finde(eintrag.key);
        expect(
          registriert,
          isNotNull,
          reason: '${eintrag.key} ist in der Registry der App.',
        );
        expect(
          registriert!.schwierigkeit,
          eintrag.value,
          reason:
              'AK3: ${registriert.name} behält seine Schwierigkeit '
              '${eintrag.value} – es entfällt nur die Anzeige in der Karte.',
        );
      }
    });
  });
}

/// Ein Ort der ersten Welt: der Weg des Kindes zu seiner Minispiel-Karte
/// (Kachel in der Spielwelt → Ort → Karte) und der Name des Minispiels.
class _OrtMitKarte {
  const _OrtMitKarte({
    required this.name,
    required this.ortKarte,
    required this.ortScreen,
    required this.karte,
    required this.spiel,
  });

  final String name;
  final Key ortKarte;
  final Key ortScreen;
  final Key karte;
  final String spiel;
}

/// Minispiel nur für den Modell-Test: Schwierigkeit wird gesetzt und
/// unverändert wieder gelesen.
class _TestMinispiel extends Minigame {
  const _TestMinispiel({required this.schwierigkeit});

  static const String idWert = 'test_schwierigkeit_ap1';

  @override
  final int schwierigkeit;

  @override
  String get id => idWert;

  @override
  String get name => 'Test';

  @override
  Widget get pictogram => const SizedBox.shrink();

  @override
  Widget buildScreen(BuildContext context) => const SizedBox.shrink();
}

class _TestMinispielOhneSchwierigkeit extends Minigame {
  const _TestMinispielOhneSchwierigkeit();

  @override
  String get id => 'test_ohne_schwierigkeit_ap1';

  @override
  String get name => 'Test ohne Schwierigkeit';

  @override
  Widget get pictogram => const SizedBox.shrink();

  @override
  Widget buildScreen(BuildContext context) => const SizedBox.shrink();
}
