import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show MaterialApp, Rect, RichText, Scrollable, Size, ValueKey;
import 'package:muenzrakete/core/services/service_scope.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';

import '../helfer/companion_pruefung.dart' show liegtIn;
import 'helpers/spiel_oeffnen.dart';
import 'helpers/ui_checks.dart';

/// UI-Qualität aller Minispiel-Screens (UI-Überholung AP2, Kriterien 6–7).
///
/// Geprüft werden die harten Layout-Regeln auf der kleinsten und größten
/// Zielauflösung (1280×800 / 1920×1200), beide im Querformat – so läuft die
/// App auf den Tablets (Issue „Spielstand sicher speichern, …“, AP7):
///
/// - jedes interaktive Element sichtbar, an der Mitte treffbar, ≥ 48×48 dp
///   (Ziel-Boxen der Minispiele sogar ≥ 96×96 dp, Zieh-Objekte ≥ 64 dp –
///   Entwurf Abschnitt 4)
/// - keine zwei interaktiven Elemente überlappen sich (paarweiser Rect-Check)
/// - kein `RenderFlex overflowed` / Layout-Fehler
/// - Kosmo in der reservierten Fläche (Issue „Kosmo überlappt interaktive
///   Elemente“, AP2: Querformat
///   Seitenpalte); Kisten und Fächer von
///   „Münzen sortieren“ gleich groß in einer Reihe, 12 dp zwischen den
///   Blöcken des Spielfelds (UI-Überholung 2, Teil 2 – AP8, Kriterien 5, 15)
///
/// Dokumentierte Ausnahmen von den 48 dp: keine.
///
/// Die Screens werden über den echten Ablauf erreicht (Charakter erstellen →
/// Spielwelt → Ort → Auswahl-Karte) und in allen Phasen geprüft; das
/// Geldstadt-Minispiel wird einmal komplett durchgespielt (inkl. Belohnung
/// und „Nochmal“, AP2-Ziel: von Anfang bis Ende durchspielbar).
void main() {
  const geldstadtScreen = Key('spiel_screen_geldstadt_sortieren');
  const einkaufsladenScreen = Key('spiel_screen_einkaufsladen_bezahlen');
  const sparabenteuerScreen = Key('spiel_screen_sparabenteuer_werfen');

  /// Gemeinsame interaktive Elemente jedes Minispiel-Screens.
  Map<String, Finder> gemeinsameElemente() => {
        'Zurück zum Ort': find.byKey(const Key('spiel_zurueck_button')),
        'Kosmos Sprechblase': find.byKey(const Key('companion_sprechblase')),
      };

  void pruefen(
    WidgetTester tester,
    Map<String, Finder> interaktiv, {
    Map<String, (double, double)> minima = const {},
  }) {
    for (final eintrag in interaktiv.entries) {
      final (minB, minH) = minima[eintrag.key] ?? (AppTouch.min, AppTouch.min);
      pruefeInteraktiv(
        tester,
        finder: eintrag.value,
        name: eintrag.key,
        minBreite: minB,
        minHoehe: minH,
      );
    }
    pruefeKeineUeberlappung(tester, interaktiv: interaktiv);
  }

  group('Geldstadt: Münzen sortieren', () {
    // Set der jüngsten Stufe (deterministisch, Kind mit 7 Jahren – AP7):
    // 1 Euro, 2 Euro, 5-Euro-Schein.
    setUp(GeldstadtSortieren.rundeZuruecksetzen);

    for (final variant in zielAufloesungen) {
      testWidgets('Phase Zuordnen: Bedienbarkeit & Layout — ${variant.name}',
          (tester) async {
        final waechter = LayoutWaechter();
        alsAufloesung(tester, variant.groesse);
        await minigameOeffnen(
          tester,
          ortKartenKey: const Key('ort_karte_geldstadt'),
          spielKartenKey: const Key('spiel_karte_geldstadt_sortieren'),
          spielScreenKey: geldstadtScreen,
        );

        pruefen(tester, {
          ...gemeinsameElemente(),
          for (final cent in const [100, 200, 500])
            'Zieh-Objekt $cent': find.byKey(Key('geldstueck_$cent')),
          for (final cent in const [100, 200, 500])
            'Kiste $cent': find.byKey(Key('kiste_$cent')),
        }, minima: {
          for (final cent in const [100, 200, 500])
            'Zieh-Objekt $cent': (AppTouch.ziehObjekt, AppTouch.ziehObjekt),
          for (final cent in const [100, 200, 500])
            'Kiste $cent': (AppTouch.zielBox, AppTouch.zielBox),
        });
        waechter.pruefen();
      });

      testWidgets('Phase Sortieren: Bedienbarkeit & Layout — ${variant.name}',
          (tester) async {
        final waechter = LayoutWaechter();
        alsAufloesung(tester, variant.groesse);
        await minigameOeffnen(
          tester,
          ortKartenKey: const Key('ort_karte_geldstadt'),
          spielKartenKey: const Key('spiel_karte_geldstadt_sortieren'),
          spielScreenKey: geldstadtScreen,
        );

        // Phase 1 lösen: jedes Stück in seine Kiste.
        for (final cent in const [100, 200, 500]) {
          await ziehe(tester, find.byKey(Key('geldstueck_$cent')),
              find.byKey(Key('kiste_$cent')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
        }
        expect(find.byKey(const Key('phase_sortieren')), findsOneWidget);

        pruefen(tester, {
          ...gemeinsameElemente(),
          for (var i = 0; i < 3; i++)
            'Fach $i': find.byKey(Key('fach_$i')),
          for (final cent in const [100, 200, 500])
            'Zieh-Objekt $cent': find.byKey(Key('geldstueck_$cent')),
        }, minima: {
          for (var i = 0; i < 3; i++)
            'Fach $i': (AppTouch.zielBox, AppTouch.zielBox),
          for (final cent in const [100, 200, 500])
            'Zieh-Objekt $cent': (AppTouch.ziehObjekt, AppTouch.ziehObjekt),
        });
        waechter.pruefen();
      });
    }

    testWidgets(
      'AP2-Ziel: komplett durchspielen – Belohnung, „Nochmal“ und „Weiter“ (1280×800)',
      (tester) async {
        final waechter = LayoutWaechter();
        alsAufloesung(tester, const Size(1280, 800));
        await minigameOeffnen(
          tester,
          ortKartenKey: const Key('ort_karte_geldstadt'),
          spielKartenKey: const Key('spiel_karte_geldstadt_sortieren'),
          spielScreenKey: geldstadtScreen,
        );

        // Löst die aktuelle Runde generisch: Phase 1 jedes vorhandene Stück in
        // „seine“ Kiste, Phase 2 aufsteigend ins Regal – funktioniert für alle
        // Aufgaben-Sets (die zweite Runde bekommt ein anderes).
        Iterable<int> werteMitPraefix(String praefix) {
          final werte = <int>[];
          for (final element in find
              .byWidgetPredicate(
                (w) => w.key is Key && w.key.toString().contains("'$praefix"),
              )
              .evaluate()) {
            final name = (element.widget.key as Key).toString();
            final zahl = RegExp('$praefix(\\d+)').firstMatch(name);
            if (zahl != null) werte.add(int.parse(zahl.group(1)!));
          }
          werte.sort();
          return werte;
        }

        Future<void> rundeLoesen() async {
          // Phase 1: jede vorhandene Kiste mit ihrem Stück bedienen.
          for (final cent in werteMitPraefix('kiste_')) {
            await ziehe(tester, find.byKey(Key('geldstueck_$cent')),
                find.byKey(Key('kiste_$cent')));
            await tester.pumpAndSettle(const Duration(milliseconds: 400));
          }
          expect(find.byKey(const Key('phase_sortieren')), findsOneWidget);

          // Phase 2: aufsteigend sortieren – kleinster Wert ins Fach 0.
          for (final (i, cent) in werteMitPraefix('geldstueck_').indexed) {
            await ziehe(tester, find.byKey(Key('geldstueck_$cent')),
                find.byKey(Key('fach_$i')));
            await tester.pumpAndSettle(const Duration(milliseconds: 400));
          }
        }

        await rundeLoesen();
        expect(find.byKey(const Key('belohnung')), findsOneWidget,
            reason: 'Das Ende des Minispiels wird gefeiert.');

        // Ergebnis-Screen (Entwurf): „Nochmal“ und „Weiter“ je 56 dp hoch,
        // nebeneinander, nicht überlappend.
        pruefen(tester, {
          'Nochmal-Button': find.byKey(const Key('belohnung_nochmal_button')),
          'Weiter-Button': find.byKey(const Key('belohnung_weiter_button')),
        }, minima: {
          'Nochmal-Button': (AppTouch.min, AppTouch.comfort),
          'Weiter-Button': (AppTouch.min, AppTouch.comfort),
        });

        // „Nochmal“ startet eine frische Runde (mit anderem Aufgaben-Set) …
        await tester.tap(find.byKey(const Key('belohnung_nochmal_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('phase_zuordnen')), findsOneWidget,
            reason: '„Nochmal“ beginnt wieder mit dem Zuordnen.');

        // … die sich ebenfalls komplett durchspielen lässt; „Weiter“ führt
        // zurück in den Ort.
        await rundeLoesen();
        expect(find.byKey(const Key('belohnung')), findsOneWidget);
        await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('ort_screen_geldstadt')), findsOneWidget);
        waechter.pruefen();
      },
    );
  });

  group('Einkaufsladen: Einkaufen und bezahlen', () {
    for (final variant in zielAufloesungen) {
      testWidgets('Phase Ware wählen: Bedienbarkeit & Layout — ${variant.name}',
          (tester) async {
        final waechter = LayoutWaechter();
        alsAufloesung(tester, variant.groesse);
        await minigameOeffnen(
          tester,
          ortKartenKey: const Key('ort_karte_einkaufsladen'),
          spielKartenKey: const Key('spiel_karte_einkaufsladen_bezahlen'),
          spielScreenKey: einkaufsladenScreen,
        );

        pruefen(tester, {
          ...gemeinsameElemente(),
          for (final id in const ['apfel', 'ball'])
            'Ware $id': find.byKey(Key('ware_$id')),
        }, minima: {
          for (final id in const ['apfel', 'ball'])
            'Ware $id': (96, 96),
        });
        waechter.pruefen();
      });

      testWidgets('Phase Bezahlen: Bedienbarkeit & Layout — ${variant.name}',
          (tester) async {
        final waechter = LayoutWaechter();
        alsAufloesung(tester, variant.groesse);
        await minigameOeffnen(
          tester,
          ortKartenKey: const Key('ort_karte_einkaufsladen'),
          spielKartenKey: const Key('spiel_karte_einkaufsladen_bezahlen'),
          spielScreenKey: einkaufsladenScreen,
        );
        // Ball (5 €, Beutel 5 €, 2 €, 1 € – jüngste Stufe, AP7) wählen.
        await tester.tap(find.byKey(const Key('ware_ball')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('phase_bezahlen')), findsOneWidget);

        pruefen(tester, {
          ...gemeinsameElemente(),
          'Kasse': find.byKey(const Key('kasse')),
          for (final cent in const [500, 200, 100])
            'Zieh-Objekt $cent': find.byKey(Key('geldstueck_$cent')),
        }, minima: {
          'Kasse': (AppTouch.zielBox, AppTouch.zielBox),
          for (final cent in const [500, 200, 100])
            'Zieh-Objekt $cent': (AppTouch.ziehObjekt, AppTouch.ziehObjekt),
        });
        waechter.pruefen();
      });

      testWidgets('Phase Wechselgeld: Bedienbarkeit & Layout — ${variant.name}',
          (tester) async {
        final waechter = LayoutWaechter();
        alsAufloesung(tester, variant.groesse);
        await minigameOeffnen(
          tester,
          ortKartenKey: const Key('ort_karte_einkaufsladen'),
          spielKartenKey: const Key('spiel_karte_einkaufsladen_bezahlen'),
          spielScreenKey: einkaufsladenScreen,
        );

        // Apfel (1 €, jüngste Stufe – AP7) mit der 2-€-Münze bezahlen →
        // Wechselgeld-Phase (1 € Rückgeld).
        await tester.tap(find.byKey(const Key('ware_apfel')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await ziehe(tester, find.byKey(const Key('geldstueck_200')),
            find.byKey(const Key('kasse')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('phase_wechselgeld')), findsOneWidget);

        pruefen(tester, {
          ...gemeinsameElemente(),
          'Wechselgeld-Ablage': find.byKey(const Key('wechselgeld_fach')),
          for (final cent in const [100])
            'Schublade $cent': find.byKey(Key('schublade_$cent')),
        }, minima: {
          'Wechselgeld-Ablage': (AppTouch.zielBox, AppTouch.zielBox),
          for (final cent in const [100])
            'Schublade $cent': (AppTouch.ziehObjekt, AppTouch.ziehObjekt),
        });
        waechter.pruefen();
      });
    }
  });

  group('Bank: Sparabenteuer', () {
    for (final variant in zielAufloesungen) {
      testWidgets('Werfen: Bedienbarkeit & Layout — ${variant.name}',
          (tester) async {
        final waechter = LayoutWaechter();
        alsAufloesung(tester, variant.groesse);
        await minigameOeffnen(
          tester,
          ortKartenKey: const Key('ort_karte_bank'),
          spielKartenKey: const Key('bank_minigame_karte'),
          spielScreenKey: sparabenteuerScreen,
        );
        expect(find.byKey(const Key('phase_werfen')), findsOneWidget);

        // Runde der jüngsten Stufe (Kind mit 7 Jahren, AP7): Ziel 3 € aus
        // 2 € und 1 €, Ablenk-Münze 5 €.
        pruefen(tester, {
          ...gemeinsameElemente(),
          'Sparschwein (Ziel)': find.byKey(const Key('sparschwein_einzahlen')),
          for (final cent in const [500, 200, 100])
            'Zieh-Objekt $cent': find.byKey(Key('geldstueck_$cent')),
        }, minima: {
          'Sparschwein (Ziel)': (AppTouch.zielBox, AppTouch.zielBox),
          for (final cent in const [500, 200, 100])
            'Zieh-Objekt $cent': (AppTouch.ziehObjekt, AppTouch.ziehObjekt),
        });
        waechter.pruefen();
      });
    }
  });

  // Kosmo in der reservierten Fläche (Issue „Kosmo überlappt interaktive
  // Elemente“, AP2, Entwurf „Kosmo mit reservierter Fläche statt Overlay“):
  // Querformat 320-dp-Seitenpalte links – Demo über
  // Kosmo, Blase unter ihm. Die Regel „verfügbare Breite nutzen“ (AP3, AK13)
  // gilt weiter: Die Blase füllt die Breite, die die Fläche ihr lässt, ein
  // Satz, der passt, steht in einer Zeile, Umbruch nur an Wortgrenzen.
  group('Kosmo in der reservierten Fläche (Kosmo-Issue AP2, AK13)', () {
    setUp(GeldstadtSortieren.rundeZuruecksetzen);

    for (final variant in zielAufloesungen) {
      testWidgets(
        'Minispiel: Demo, Kosmo und Blase liegen in der festen Kosmo-Fläche, die Blase füllt ihre Breite — ${variant.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          alsAufloesung(tester, variant.groesse);
          await minigameOeffnen(
            tester,
            ortKartenKey: const Key('ort_karte_geldstadt'),
            spielKartenKey: const Key('spiel_karte_geldstadt_sortieren'),
            spielScreenKey: geldstadtScreen,
          );

          pruefeKosmoFlaecheMitDemo(
            tester,
            text: KosmoTexte.geldstadtZuordnen,
            bildschirm: variant.groesse,
          );
          // Blase und Zurück-Kreis als Block: 12 dp zum Spielfeld, kein
          // Overflow, keine Überschneidung.
          pruefen(tester, gemeinsameElemente());
          waechter.pruefen();
        },
      );
    }
  });

  // Kisten-Raster (UI-Überholung 2, Teil 2 – AP8, Kriterium 15): In „Münzen
  // sortieren“ stehen alle Kisten gleich groß in einer Reihe (Entwurf
  // `05_spiel_zuordnen_quer`; vorher im Querformat 2 + 1 in zwei Spalten und
  // die Kiste mit dem Schein breiter), die Regal-Fächer nach dem Zuordnen
  // ebenfalls – auch die vier Kisten und Fächer der zweiten Runde. Kopfzeile,
  // Geldstücke, Ziel-Boxen und Kosmo-Leiste liegen mindestens 12 dp auseinander
  // (Kriterium 5).
  group('Kisten gleich groß in einer Reihe (AP8, AK15)', () {
    setUp(GeldstadtSortieren.rundeZuruecksetzen);

    /// Boxen mit dem Key-Präfix (z. B. `kiste_`), die gerade auf dem
    /// Bildschirm stehen: Schlüssel → Rechteck.
    Map<String, Rect> boxen(WidgetTester tester, String praefix) {
      final schluessel = [
        for (final element
            in find
                .byWidgetPredicate(
                  (w) =>
                      w.key is ValueKey<String> &&
                      (w.key as ValueKey<String>).value.startsWith(
                        '${praefix}_',
                      ),
                )
                .evaluate())
          (element.widget.key as ValueKey<String>).value,
      ]..sort();
      expect(
        schluessel,
        isNotEmpty,
        reason: 'Auf dem Screen muss es Boxen „${praefix}_…“ geben.',
      );
      return {
        for (final s in schluessel) s: tester.getRect(find.byKey(Key(s))),
      };
    }

    Map<String, Rect> stuecke(WidgetTester tester) =>
        boxen(tester, 'geldstueck');

    Rect vereinen(Iterable<Rect> rechtecke) =>
        rechtecke.reduce((a, b) => a.expandToInclude(b));

    /// Kopfzeile (Zurück-Kreis, Titel, Phasen-Chip), Geldstücke, Ziel-Boxen
    /// und Kosmo-Leiste als vier Blöcke für die 12-dp-Regel.
    Map<String, Rect> spielfeldBloecke(
      WidgetTester tester, {
      required Map<String, Rect> stuecke,
      required Map<String, Rect> ziele,
    }) {
      final phase = find.byKey(const Key('phase_zuordnen')).evaluate().isEmpty
          ? find.byKey(const Key('phase_sortieren'))
          : find.byKey(const Key('phase_zuordnen'));
      return {
        'Kopfzeile': vereinen([
          tester.getRect(find.byKey(const Key('spiel_zurueck_button'))),
          tester.getRect(find.text('Münzen sortieren')),
          tester.getRect(phase),
        ]),
        'Geldstücke': vereinen(stuecke.values),
        'Ziel-Boxen': vereinen(ziele.values),
        'Kosmo-Leiste': tester.getRect(find.byKey(const Key('companion'))),
      };
    }

    /// Löst Phase 1 (jedes Stück in seine Kiste) generisch.
    Future<void> phaseEinsLoesen(WidgetTester tester) async {
      for (final cent
          in stuecke(tester).keys
              .map((s) => int.parse(s.substring('geldstueck_'.length)))
              .toList()) {
        await ziehe(
          tester,
          find.byKey(Key('geldstueck_$cent')),
          find.byKey(Key('kiste_$cent')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
      }
      expect(
        find.byKey(const Key('phase_sortieren')),
        findsOneWidget,
        reason: 'Alle Stücke zugeordnet – die Sortier-Phase beginnt.',
      );
    }

    for (final variant in zielAufloesungen) {
      testWidgets(
        'Phase Zuordnen: Die Kisten stehen gleich groß in einer Reihe, aufsteigend, die Stücke darüber — ${variant.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          alsAufloesung(tester, variant.groesse);
          await minigameOeffnen(
            tester,
            ortKartenKey: const Key('ort_karte_geldstadt'),
            spielKartenKey: const Key('spiel_karte_geldstadt_sortieren'),
            spielScreenKey: geldstadtScreen,
          );

          final kisten = boxen(tester, 'kiste');
          final stueckeRect = stuecke(tester);
          expect(kisten, hasLength(3), reason: 'Set 1 hat drei Kisten.');
          pruefeRaster(
            kisten,
            wo: 'Münzen sortieren, Phase Zuordnen (${variant.name})',
            name: 'Kisten',
            jeReihe: GeldstadtSortieren.kistenJeReihe,
          );
          // Leserichtung aufsteigend (10 ct, 2 €, 5 €) mit genau 12 dp
          // zwischen den Kisten – nicht 2 + 1 in zwei Spalten.
          final reihe = kisten.values.toList()
            ..sort((a, b) => a.left.compareTo(b.left));
          for (var i = 1; i < reihe.length; i++) {
            expect(
              reihe[i].left - reihe[i - 1].right,
              closeTo(AppSpacing.s12, 0.5),
              reason: '12 dp zwischen Kiste ${i - 1} und Kiste $i.',
            );
          }
          expect(
            {for (final r in reihe) r.top},
            hasLength(1),
            reason: 'Alle Kisten haben dieselbe Oberkante (eine Reihe).',
          );
          // Die Stücke stehen über den Kisten, nicht daneben.
          for (final e in stueckeRect.entries) {
            expect(
              e.value.bottom,
              lessThanOrEqualTo(reihe.first.top - AppSpacing.s12 + 0.5),
              reason: '„${e.key}“ steht mindestens 12 dp über den Kisten.',
            );
          }
          // Blöcke des Spielfelds: mindestens 12 dp.
          pruefeMindestAbstand(
            spielfeldBloecke(tester, stuecke: stueckeRect, ziele: kisten),
            wo: 'Münzen sortieren, Phase Zuordnen (${variant.name})',
          );
          waechter.pruefen();
        },
      );

      testWidgets(
        'Phase Sortieren: Die Fächer stehen gleich breit in einer Reihe, aufsteigend — ${variant.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          alsAufloesung(tester, variant.groesse);
          await minigameOeffnen(
            tester,
            ortKartenKey: const Key('ort_karte_geldstadt'),
            spielKartenKey: const Key('spiel_karte_geldstadt_sortieren'),
            spielScreenKey: geldstadtScreen,
          );
          await phaseEinsLoesen(tester);

          final faecher = boxen(tester, 'fach');
          final stueckeRect = stuecke(tester);
          expect(faecher, hasLength(3), reason: 'Drei Fächer für drei Stücke.');
          // Die Fächer steigen bewusst auf (Entwurf): gleich breit, nicht
          // gleich hoch.
          pruefeRaster(
            faecher,
            wo: 'Münzen sortieren, Phase Sortieren (${variant.name})',
            name: 'Fächer',
            gleichHoch: false,
            jeReihe: GeldstadtSortieren.kistenJeReihe,
          );
          final reihe = faecher.values.toList()
            ..sort((a, b) => a.left.compareTo(b.left));
          expect(
            tester.getRect(find.byKey(const Key('fach_0'))).left,
            closeTo(reihe.first.left, 0.5),
            reason: 'Fach 0 (kleinster Wert) steht links.',
          );
          for (var i = 1; i < reihe.length; i++) {
            expect(
              reihe[i].left - reihe[i - 1].right,
              closeTo(AppSpacing.s12, 0.5),
              reason: '12 dp zwischen Fach ${i - 1} und Fach $i.',
            );
          }
          pruefeMindestAbstand(
            spielfeldBloecke(tester, stuecke: stueckeRect, ziele: faecher),
            wo: 'Münzen sortieren, Phase Sortieren (${variant.name})',
          );
          waechter.pruefen();
        },
      );

      testWidgets(
        'Nochmal: Die zweite Runde zeigt vier Kisten gleich groß in einer Reihe (nicht 2 + 2) und danach vier Fächer in einer Reihe — ${variant.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          alsAufloesung(tester, variant.groesse);
          // Kind mit 8 Jahren (mittlere Stufe, AP7): Nur sie legt in beiden
          // Runden vier Stücke auf den Tisch.
          await minigameOeffnen(
            tester,
            ortKartenKey: const Key('ort_karte_geldstadt'),
            spielKartenKey: const Key('spiel_karte_geldstadt_sortieren'),
            spielScreenKey: geldstadtScreen,
            alter: 8,
          );
          // Erste Runde lösen (Zuordnen, dann aufsteigend ins Regal).
          await phaseEinsLoesen(tester);
          final sortiert =
              stuecke(tester).keys
                  .map((s) => int.parse(s.substring('geldstueck_'.length)))
                  .toList()
                ..sort();
          for (final (i, cent) in sortiert.indexed) {
            await ziehe(
              tester,
              find.byKey(Key('geldstueck_$cent')),
              find.byKey(Key('fach_$i')),
            );
            await tester.pumpAndSettle(const Duration(milliseconds: 400));
          }
          expect(
            find.byKey(const Key('belohnung')),
            findsOneWidget,
            reason: 'Die erste Runde ist geschafft.',
          );

          await tester.tap(find.byKey(const Key('belohnung_nochmal_button')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.byKey(const Key('phase_zuordnen')),
            findsOneWidget,
            reason: '„Nochmal“ beginnt mit dem nächsten Aufgaben-Set.',
          );

          // Vier Kisten (10 ct, 2 €, 5 €, 10 € – Set 2 der mittleren Stufe,
          // AP7) – die breiteste Reihe des Spiels: in keinem Format 2 + 2.
          final kisten = boxen(tester, 'kiste');
          final stueckeRect = stuecke(tester);
          expect(kisten, hasLength(4), reason: 'Set 2 hat vier Kisten.');
          pruefeRaster(
            kisten,
            wo: 'Münzen sortieren, zweite Runde (${variant.name})',
            name: 'Kisten',
            jeReihe: GeldstadtSortieren.kistenJeReihe,
          );
          pruefeMindestAbstand(
            spielfeldBloecke(tester, stuecke: stueckeRect, ziele: kisten),
            wo: 'Münzen sortieren, zweite Runde (${variant.name})',
          );

          await phaseEinsLoesen(tester);
          final faecher = boxen(tester, 'fach');
          expect(faecher, hasLength(4), reason: 'Vier Fächer für vier Stücke.');
          pruefeRaster(
            faecher,
            wo: 'Münzen sortieren, zweite Runde, Sortieren (${variant.name})',
            name: 'Fächer',
            gleichHoch: false,
            jeReihe: GeldstadtSortieren.kistenJeReihe,
          );
          pruefeMindestAbstand(
            spielfeldBloecke(tester, stuecke: stuecke(tester), ziele: faecher),
            wo: 'Münzen sortieren, zweite Runde, Sortieren (${variant.name})',
          );
          waechter.pruefen();
        },
      );
    }

    test('Gegenprobe: Die Messung meldet Kisten als 2 + 1 und 2 + 2, ungleich groß und mit ungleichen Abständen', () {
      Rect r(double l, double t, double w, double h) =>
          Rect.fromLTWH(l, t, w, h);
      // Altes Querformat: drei Kisten als 2 + 1 in zwei Spalten seitlich.
      final zweiPlusEins = rasterBefunde({
        'kiste_10': r(900, 300, 144, 128),
        'kiste_200': r(1056, 300, 144, 128),
        'kiste_500': r(900, 440, 144, 128),
      }, jeReihe: 4);
      expect(
        zweiPlusEins.any((b) => b.contains('2 + 1')),
        isTrue,
        reason: 'Die Messung muss 2 + 1 melden: ${zweiPlusEins.join(' ')}',
      );
      // Vier Kisten als 2 + 2 – kein gleichmäßiges Raster mit vier Stück.
      final zweiPlusZwei = rasterBefunde({
        'kiste_5': r(900, 300, 144, 128),
        'kiste_50': r(1056, 300, 144, 128),
        'kiste_100': r(900, 440, 144, 128),
        'kiste_1000': r(1056, 440, 144, 128),
      }, jeReihe: 4);
      expect(
        zweiPlusZwei.any((b) => b.contains('2 + 2')),
        isTrue,
        reason: 'Die Messung muss 2 + 2 melden: ${zweiPlusZwei.join(' ')}',
      );
      // Inhaltsgröße: die Kiste mit dem Schein breiter als die mit der Münze.
      final ungleich = rasterBefunde({
        'kiste_10': r(400, 300, 96, 128),
        'kiste_200': r(508, 300, 110, 128),
        'kiste_500': r(640, 300, 160, 128),
      });
      expect(
        ungleich.any((b) => b.contains('nicht gleich groß')),
        isTrue,
        reason:
            'Die Messung muss ungleiche Größen melden: ${ungleich.join(' ')}',
      );
      expect(
        ungleich.any((b) => b.contains('Ungleiche Abstände')),
        isTrue,
        reason:
            'Die Messung muss ungleiche Abstände melden: ${ungleich.join(' ')}',
      );
      // Sauber: drei bzw. sechs Kisten in einer Reihe bzw. einem Raster 3 + 3.
      expect(
        rasterBefunde({
          'kiste_10': r(410, 300, 144, 128),
          'kiste_200': r(566, 300, 144, 128),
          'kiste_500': r(722, 300, 144, 128),
        }),
        isEmpty,
        reason: 'Drei gleich große Kisten mit 12 dp in einer Reihe sind in Ordnung.',
      );
      expect(
        rasterBefunde({
          for (var i = 0; i < 6; i++)
            'kiste_$i': r(100 + (i % 3) * 156, 300 + (i ~/ 3) * 140, 144, 128),
        }),
        isEmpty,
        reason: 'Sechs Kisten als Raster 3 + 3 mit gleichen Abständen sind in Ordnung.',
      );
    });
  });

  group('Auswahl-Karte im Ort (Entwurf: Kartenliste der Minispiele)', () {
    for (final variant in zielAufloesungen) {
      testWidgets('Auswahl-Karte ist bedienbar — ${variant.name}',
          (tester) async {
        final waechter = LayoutWaechter();
        alsAufloesung(tester, variant.groesse);
        await appStarten(tester);
        await erstenCharakterErstellen(tester);
        await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        pruefen(tester, {
          'Auswahl-Karte Minispiel':
              find.byKey(const Key('spiel_karte_geldstadt_sortieren')),
        }, minima: {
          // Auswahl-Karten sind mindestens 96 dp hoch (Entwurf Abschnitt 4).
          'Auswahl-Karte Minispiel': (96, 96),
        });
        waechter.pruefen();
      });
    }
  });

  // UI-Überholung 2, Teil 3 – AP1 (AK1–AK4): „Münzen sortieren“ über alle
  // sieben Prüfgrößen (vier Tablet-Größen plus drei Phone-Quer-Größen
  // 844×390, 926×428, 736×414 dp mit Safe-Area-Insets 47/24/34 dp) – mit
  // vier Kisten (Set 2 der mittleren Stufe, AP7: 10 ct, 2 €, 5 €, 10 €),
  // Fehler-Tipp und Sortier-Phase.
  group('AP1 sieben Prüfgrößen: Münzen sortieren quer ohne Überlappung und Scrollzwang (AK1–AK4)', () {
    const siebenGroessen = <({
      String name,
      Size groesse,
      FakeViewPadding insets,
    })>[
      (
        name: 'tablet_hoch_800x1280',
        groesse: Size(800, 1280),
        insets: FakeViewPadding(top: 32, bottom: 48),
      ),
      (
        name: 'tablet_hoch_1200x1920',
        groesse: Size(1200, 1920),
        insets: FakeViewPadding(top: 32, bottom: 48),
      ),
      (
        name: 'tablet_quer_1280x800',
        groesse: Size(1280, 800),
        insets: FakeViewPadding(top: 32, bottom: 48),
      ),
      (
        name: 'tablet_quer_1920x1200',
        groesse: Size(1920, 1200),
        insets: FakeViewPadding(top: 32, bottom: 48),
      ),
      (
        name: 'phone_quer_844x390',
        groesse: Size(844, 390),
        insets: FakeViewPadding(left: 47, top: 24, right: 47, bottom: 34),
      ),
      (
        name: 'phone_quer_926x428',
        groesse: Size(926, 428),
        insets: FakeViewPadding(left: 47, top: 24, right: 47, bottom: 34),
      ),
      (
        name: 'phone_quer_736x414',
        groesse: Size(736, 414),
        insets: FakeViewPadding(left: 47, top: 24, right: 47, bottom: 34),
      ),
    ];

    /// Prüft AK1–AK4 für den aktuell angezeigten Zustand von „Münzen sortieren“.
    void pruefeAk1Bis4(
      WidgetTester tester, {
      required String wo,
      required Size groesse,
      required FakeViewPadding insets,
      required Map<String, Finder> ziele,
      required Map<String, Finder> muenzen,
    }) {
      final nutzbar = Rect.fromLTRB(
        insets.left,
        insets.top,
        groesse.width - insets.right,
        groesse.height - insets.bottom,
      );

      // Kein Scrollable (AK4).
      expect(
        find.byType(Scrollable),
        findsNothing,
        reason: '$wo: „Münzen sortieren“ darf kein Scrollable brauchen (AK4).',
      );

      // Alle festen Entwurfs-Keys müssen eindeutig existieren.
      final kopfFinder = find.byKey(const Key('spiel-kopf'));
      final aufgabeFinder = find.byKey(const Key('aufgabentext'));
      final leisteFinder = find.byKey(const Key('hinweis-leiste'));
      final maskottchenFinder = find.byKey(const Key('maskottchen'));
      final chipFinder = find.byKey(const Key('fortschritts-chip'));
      final rasterFinder = find.byKey(const Key('kisten-raster'));
      for (final (name, finder) in [
        ('spiel-kopf', kopfFinder),
        ('aufgabentext', aufgabeFinder),
        ('hinweis-leiste', leisteFinder),
        ('maskottchen', maskottchenFinder),
        ('fortschritts-chip', chipFinder),
        ('kisten-raster', rasterFinder),
      ]) {
        expect(finder, findsOneWidget, reason: '$wo: Key „$name“ muss stehen.');
      }

      final kopfRect = tester.getRect(kopfFinder);
      final aufgabeRect = tester.getRect(aufgabeFinder);
      final leisteRect = tester.getRect(leisteFinder);
      final maskottchenRect = tester.getRect(maskottchenFinder);
      final chipRect = tester.getRect(chipFinder);
      final rasterRect = tester.getRect(rasterFinder);

      // AK1: Kisten-Raster endet oberhalb der Hinweis-Leiste.
      expect(
        rasterRect.bottom,
        lessThanOrEqualTo(leisteRect.top + 0.5),
        reason: '$wo (AK1): Kisten-Raster ($rasterRect) muss oberhalb der '
            'Hinweis-Leiste ($leisteRect) enden.',
      );

      // AK3: Aufgabentext im Header vollständig innerhalb der Kopfzeile, kein
      // „…“, keine Überlappung mit Rakete/Leiste/Zurück-Button/Titel.
      expect(
        liegtIn(aufgabeRect, kopfRect),
        isTrue,
        reason: '$wo (AK3): Aufgabentext ($aufgabeRect) liegt vollständig in '
            'der Kopfzeile ($kopfRect).',
      );
      final aufgabeAbsatz = tester.renderObject<RenderParagraph>(
        find.descendant(of: aufgabeFinder, matching: find.byType(RichText)),
      );
      expect(
        aufgabeAbsatz.didExceedMaxLines,
        isFalse,
        reason: '$wo (AK3): Aufgabentext darf nicht abgeschnitten werden („…“).',
      );
      expect(
        ueberlappenSichtbar(aufgabeRect, maskottchenRect),
        isFalse,
        reason: '$wo (AK3): Aufgabentext überlappt Rakete nicht.',
      );
      expect(
        ueberlappenSichtbar(aufgabeRect, leisteRect),
        isFalse,
        reason: '$wo (AK3): Aufgabentext überlappt Hinweis-Leiste nicht.',
      );
      expect(
        ueberlappenSichtbar(
          aufgabeRect,
          tester.getRect(find.byKey(const Key('spiel_zurueck_button'))),
        ),
        isFalse,
        reason: '$wo (AK3): Aufgabentext überlappt Zurück-Knopf nicht.',
      );
      expect(
        ueberlappenSichtbar(
          aufgabeRect,
          tester.getRect(find.text('Münzen sortieren')),
        ),
        isFalse,
        reason: '$wo (AK3): Aufgabentext überlappt Titel nicht.',
      );

      // Hinweis-Leisten-Text wird bei echten Phasen-/Tipp-Texten nicht gekürzt.
      final hinweisAbsatz = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.byKey(const Key('companion_text')),
          matching: find.byType(RichText),
        ),
      );
      expect(
        hinweisAbsatz.didExceedMaxLines,
        isFalse,
        reason: '$wo (Anf. 3): Hinweis-Text wird nicht mit „…“ gekürzt.',
      );

      // Alle bedienbaren Elemente (AK4) + Überlappungsfreiheit gegen Leiste,
      // Rakete und Fortschritts-Chip (AK1 & AK2).
      final bedienbar = <String, Finder>{
        'Zurück-Knopf': find.byKey(const Key('spiel_zurueck_button')),
        'Hinweis-Leiste': leisteFinder,
        ...ziele,
        ...muenzen,
      };
      pruefen(tester, bedienbar);

      for (final eintrag in bedienbar.entries) {
        final rect = tester.getRect(eintrag.value);
        expect(
          liegtIn(rect, nutzbar),
          isTrue,
          reason: '$wo (AK4): „${eintrag.key}“ ($rect) liegt vollständig in '
              'der Safe Area ($nutzbar).',
        );
        if (eintrag.key != 'Hinweis-Leiste') {
          expect(
            ueberlappenSichtbar(leisteRect, rect),
            isFalse,
            reason: '$wo (AK1): Hinweis-Leiste überlappt „${eintrag.key}“ nicht.',
          );
        }
        expect(
          ueberlappenSichtbar(maskottchenRect, rect),
          isFalse,
          reason: '$wo (AK2): Rakete überlappt „${eintrag.key}“ nicht.',
        );
        expect(
          ueberlappenSichtbar(chipRect, rect),
          isFalse,
          reason: '$wo (AK2): Fortschritts-Chip überlappt „${eintrag.key}“ nicht.',
        );
      }
      // Auch nicht bedienbare Deko-Elemente respektieren die Safe Area.
      for (final (name, rect) in [
        ('spiel-kopf', kopfRect),
        ('maskottchen', maskottchenRect),
        ('fortschritts-chip', chipRect),
      ]) {
        expect(
          liegtIn(rect, nutzbar),
          isTrue,
          reason: '$wo: „$name“ ($rect) respektiert die Safe Area ($nutzbar).',
        );
      }
      expect(
        tester.takeException(),
        isNull,
        reason: '$wo: Keine Flutter-Exception beim Rendern.',
      );
    }

    for (final variante in siebenGroessen) {
      testWidgets(
        'Vier Kisten (10 ct, 2 €, 5 €, 10 €), Tipp und Sortier-Phase ohne Überlappung/Scrollen — ${variante.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          alsAufloesung(tester, variante.groesse);
          tester.view.padding = variante.insets;
          addTearDown(tester.view.resetPadding);

          // Set 2 (vier Kisten: 10 ct, 2 €, 5 €, 10 € – mittlere Stufe ohne
          // Altersangabe, AP7) deterministisch öffnen: Set 1 einmal
          // überspringen, damit der Screen mit Set 2 startet.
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

          const werte = [10, 200, 500, 1000];
          pruefeAk1Bis4(
            tester,
            wo: '${variante.name} (Phase Zuordnen)',
            groesse: variante.groesse,
            insets: variante.insets,
            ziele: {
              for (final c in werte) 'Kiste $c': find.byKey(Key('kiste-$c')),
            },
            muenzen: {
              for (final c in werte) 'Münze $c': find.byKey(Key('muenze-$c')),
            },
          );

          // Fehlversuch → Tipp-Text prüfen (kein Abschneiden, keine Überlappung).
          await ziehe(
            tester,
            find.byKey(const Key('muenze-10')),
            find.byKey(const Key('kiste-1000')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.text(KosmoTexte.geldstadtTippKiste),
            findsOneWidget,
            reason: '${variante.name}: Tipp nach falscher Kiste steht sichtbar.',
          );
          pruefeAk1Bis4(
            tester,
            wo: '${variante.name} (mit Fehler-Tipp)',
            groesse: variante.groesse,
            insets: variante.insets,
            ziele: {
              for (final c in werte) 'Kiste $c': find.byKey(Key('kiste-$c')),
            },
            muenzen: {
              for (final c in werte) 'Münze $c': find.byKey(Key('muenze-$c')),
            },
          );

          // Alle vier Stücke in ihre Kisten ziehen → Phase Sortieren (4 Fächer).
          for (final c in werte) {
            await ziehe(
              tester,
              find.byKey(Key('muenze-$c')),
              find.byKey(Key('kiste-$c')),
            );
            await tester.pumpAndSettle(const Duration(milliseconds: 400));
          }
          expect(
            find.byKey(const Key('phase_sortieren')),
            findsOneWidget,
            reason: '${variante.name}: Alle vier Züge gelangen ohne Scrollen.',
          );
          pruefeAk1Bis4(
            tester,
            wo: '${variante.name} (Phase Sortieren)',
            groesse: variante.groesse,
            insets: variante.insets,
            ziele: {
              for (var i = 0; i < 4; i++) 'Fach $i': find.byKey(Key('fach_$i')),
            },
            muenzen: {
              for (final c in werte) 'Münze $c': find.byKey(Key('muenze-$c')),
            },
          );

          waechter.pruefen();
        },
      );
    }
  });
}
