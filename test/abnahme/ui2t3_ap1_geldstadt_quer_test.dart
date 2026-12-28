import 'package:flutter/rendering.dart' show RenderBox, RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';

import 'ui2t2_kit.dart'
    show fotografieren, pruefeKeinFehlerstil, sammleTexte, ziehe;
import 'ui_kit.dart'
    show
        LayoutWaechter,
        alsAufloesung,
        pruefeBedienbarkeit,
        pruefeKeineUeberlappung,
        pruefeSafeAreaEingehalten,
        sammleInteraktive,
        touchMinimum;

/// Abnahme zu UI-Überholung 2 – Teil 3, AP1 („Münzen sortieren“ quer ohne
/// Überlappung: Leiste, Rakete, Chip, Header).
///
/// Prüft die vier Akzeptanzkriterien von AP1 aus der Spezifikation auf allen
/// sieben Prüfgrößen (vier Tablet-Größen mit Systemleisten wie in #27 sowie
/// drei Phone-Quer-Größen 844×390, 926×428, 736×414 dp mit Safe-Area-Insets
/// oben 24, unten 34, links/rechts 47 dp):
///
/// 1. Die Hinweis-Leiste überdeckt keine Kiste und kein bedienbares Element;
///    das Kisten-Raster endet oberhalb der Leiste.
/// 2. Rakete und Fortschritts-Chip überlappen keine Kiste und kein bedienbares
///    Element.
/// 3. Der Aufgabentext im Header wird nie überlappt oder abgeschnitten
///    (kein „…“); im Querformat steht er zweizeilig oder als definierter
///    Kurztext.
/// 4. „Münzen sortieren“ ist ohne Scrollen vollständig bedienbar: alle vier
///    Kisten, alle Münzen und alle Knöpfe sind sichtbar und ohne Scroll-Geste
///    treffbar, keine Overflow-Fehler.
///
/// Jeder Test startet die echte Anwendung (`MuenzRaketeApp`) und öffnet das
/// Minispiel über die Spielwelt und den Ort Geldstadt mit einem Kind von
/// 8 Jahren (mittlere Stufe, Annahme A2) in Set 1 mit vier Kisten
/// (50 ct, 1 €, 5 €, 10 €) und spielt die echten Abläufe durch (Zuordnen,
/// falscher Zug mit Tipp, Sortieren im Regal, Vorlesen, Zurück).
///
/// Bildschirmfotos (kein Prüfkriterium) landen nach `build/abnahme-bilder/`.
void main() {
  autoUpdateGoldenFiles = true;

  setUp(GeldstadtSortieren.rundeZuruecksetzen);

  testWidgets('AK1: Hinweis-Leiste überdeckt keine Kiste und kein bedienbares Element '
      'und das Kisten-Raster endet oberhalb der Leiste – auf allen sieben '
      'Prüfgrößen in Zuordnen, Fehler-Tipp und Sortieren', (tester) async {
    for (final groesse in _siebenGroessen) {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      await _geldstadtVierKistenOeffnen(tester, groesse);

      // Phase 1 (Zuordnen): 4 Kisten (50 ct, 1 €, 5 €, 10 €).
      _pruefeAk1(
        tester,
        wo: '${groesse.name} (Phase Zuordnen)',
        groesse: groesse,
        zielKeys: const [
          Key('kiste-50'),
          Key('kiste-100'),
          Key('kiste-500'),
          Key('kiste-1000'),
        ],
      );
      await _fotoFuerGroesse(tester, groesse, phase: 'zuordnen');

      // Falscher Zug → langer Fehler-Tipp in der Hinweis-Leiste (mitten in
      // Kosmos Sprech-Animation und nach Ende der Animation).
      await ziehe(
        tester,
        find.byKey(const Key('muenze-50')),
        find.byKey(const Key('kiste-1000')),
      );
      await tester.pump(const Duration(milliseconds: 200));
      _pruefeAk1(
        tester,
        wo: '${groesse.name} (Fehler-Tipp während Animation)',
        groesse: groesse,
        zielKeys: const [
          Key('kiste-50'),
          Key('kiste-100'),
          Key('kiste-500'),
          Key('kiste-1000'),
        ],
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.text(KosmoTexte.geldstadtTippKiste),
        findsOneWidget,
        reason:
            '${groesse.name}: Nach falschem Ablegen zeigt die Hinweis-Leiste '
            'den freundlichen Tipp.',
      );
      _pruefeAk1(
        tester,
        wo: '${groesse.name} (Fehler-Tipp nach Animation)',
        groesse: groesse,
        zielKeys: const [
          Key('kiste-50'),
          Key('kiste-100'),
          Key('kiste-500'),
          Key('kiste-1000'),
        ],
      );
      if (groesse.name == 'phone_quer_844x390') {
        await _foto(tester, 'ap1-00b-geldstadt-tipp-844x390');
      }

      // Alle vier Geldstücke richtig zuordnen → Phase 2 (Sortieren, 4 Fächer).
      for (final cent in _vierWerte) {
        await ziehe(
          tester,
          find.byKey(Key('muenze-$cent')),
          find.byKey(Key('kiste-$cent')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
      }
      expect(
        find.byKey(const Key('phase_sortieren')),
        findsOneWidget,
        reason: '${groesse.name}: Nach dem Zuordnen startet das Sortieren.',
      );
      _pruefeAk1(
        tester,
        wo: '${groesse.name} (Phase Sortieren)',
        groesse: groesse,
        zielKeys: const [
          Key('fach_0'),
          Key('fach_1'),
          Key('fach_2'),
          Key('fach_3'),
        ],
      );
      if (groesse.name == 'phone_quer_844x390') {
        await _foto(tester, 'ap1-00c-geldstadt-sortieren-844x390');
      } else if (groesse.name == 'phone_quer_736x414') {
        await _foto(tester, 'ap1-00h-geldstadt-sortieren-736x414');
      }

      // Falscher Zug im Regal → Tipp „weiter nach rechts“ in der Leiste.
      await ziehe(
        tester,
        find.byKey(const Key('muenze-1000')),
        find.byKey(const Key('fach_0')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.text(KosmoTexte.geldstadtTippRechts),
        findsOneWidget,
        reason:
            '${groesse.name}: Falscher Zug im Regal zeigt den Tipp in der '
            'Hinweis-Leiste.',
      );
      _pruefeAk1(
        tester,
        wo: '${groesse.name} (Sortieren mit Fehler-Tipp)',
        groesse: groesse,
        zielKeys: const [
          Key('fach_0'),
          Key('fach_1'),
          Key('fach_2'),
          Key('fach_3'),
        ],
      );

      waechter.pruefen();
    }
  });

  testWidgets(
    'AK2: Rakete und Fortschritts-Chip überlappen keine Kiste und kein '
    'bedienbares Element – auf allen sieben Prüfgrößen in Zuordnen, '
    'Fehler-Tipp (auch während Animation) und Sortieren',
    (tester) async {
      for (final groesse in _siebenGroessen) {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        await _geldstadtVierKistenOeffnen(tester, groesse);

        _pruefeAk2(
          tester,
          wo: '${groesse.name} (Phase Zuordnen)',
          groesse: groesse,
          zielKeys: const [
            Key('kiste-50'),
            Key('kiste-100'),
            Key('kiste-500'),
            Key('kiste-1000'),
          ],
        );

        // Falscher Zug → Kosmo wippt/hüpft beim Sprechen; weder im Ausschlag
        // noch im Ruhezustand darf die Rakete eine Kiste oder ein bedienbares
        // Element überlappen.
        await ziehe(
          tester,
          find.byKey(const Key('muenze-50')),
          find.byKey(const Key('kiste-1000')),
        );
        for (final ms in const [100, 250, 400]) {
          await tester.pump(Duration(milliseconds: ms));
          _pruefeAk2(
            tester,
            wo: '${groesse.name} (Fehler-Tipp Animation +${ms}ms)',
            groesse: groesse,
            zielKeys: const [
              Key('kiste-50'),
              Key('kiste-100'),
              Key('kiste-500'),
              Key('kiste-1000'),
            ],
          );
        }
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        _pruefeAk2(
          tester,
          wo: '${groesse.name} (Fehler-Tipp ruhig)',
          groesse: groesse,
          zielKeys: const [
            Key('kiste-50'),
            Key('kiste-100'),
            Key('kiste-500'),
            Key('kiste-1000'),
          ],
        );

        // Weiter in Phase 2 (Fortschritts-Chip wechselt auf „Sortieren“).
        for (final cent in _vierWerte) {
          await ziehe(
            tester,
            find.byKey(Key('muenze-$cent')),
            find.byKey(Key('kiste-$cent')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
        }
        expect(find.byKey(const Key('phase_sortieren')), findsOneWidget);
        _pruefeAk2(
          tester,
          wo: '${groesse.name} (Phase Sortieren)',
          groesse: groesse,
          zielKeys: const [
            Key('fach_0'),
            Key('fach_1'),
            Key('fach_2'),
            Key('fach_3'),
          ],
        );

        waechter.pruefen();
      }
    },
  );

  testWidgets(
    'AK3: Aufgabentext im Header wird nie überlappt oder abgeschnitten '
    '(kein „…“) und steht im Querformat zweizeilig – auf allen sieben '
    'Prüfgrößen in beiden Phasen',
    (tester) async {
      for (final groesse in _siebenGroessen) {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        await _geldstadtVierKistenOeffnen(tester, groesse);

        _pruefeAk3(
          tester,
          wo: '${groesse.name} (Phase Zuordnen)',
          groesse: groesse,
        );

        // Falscher Zug ändert den Tipp in der Fußzeile, aber nicht den Header.
        await ziehe(
          tester,
          find.byKey(const Key('muenze-50')),
          find.byKey(const Key('kiste-1000')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        _pruefeAk3(
          tester,
          wo: '${groesse.name} (Phase Zuordnen mit Tipp)',
          groesse: groesse,
        );

        // Weiter in Phase 2: längerer Aufgabentext im Header.
        for (final cent in _vierWerte) {
          await ziehe(
            tester,
            find.byKey(Key('muenze-$cent')),
            find.byKey(Key('kiste-$cent')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
        }
        expect(find.byKey(const Key('phase_sortieren')), findsOneWidget);
        _pruefeAk3(
          tester,
          wo: '${groesse.name} (Phase Sortieren)',
          groesse: groesse,
        );

        // Beide Regal-Tipps ebenfalls ohne „…“-Kürzung prüfen.
        await ziehe(
          tester,
          find.byKey(const Key('muenze-1000')),
          find.byKey(const Key('fach_0')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        _pruefeAk3(
          tester,
          wo: '${groesse.name} (Sortieren Tipp rechts)',
          groesse: groesse,
        );
        await ziehe(
          tester,
          find.byKey(const Key('muenze-50')),
          find.byKey(const Key('fach_3')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        _pruefeAk3(
          tester,
          wo: '${groesse.name} (Sortieren Tipp links)',
          groesse: groesse,
        );

        waechter.pruefen();
      }
    },
  );

  testWidgets(
    'AK4: „Münzen sortieren“ ist ohne Scrollen vollständig bedienbar – alle '
    'vier Kisten, alle Münzen und alle Knöpfe sichtbar und ohne Scroll-Geste '
    'treffbar, keine Overflow-Fehler auf allen sieben Prüfgrößen',
    (tester) async {
      for (final groesse in _siebenGroessen) {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        final sprache = FakeSpeechService();
        await _geldstadtVierKistenOeffnen(tester, groesse, sprache: sprache);

        // 1. Kein Scrollable, alle 4 Kisten, 4 Münzen und Knöpfe bedienbar.
        _pruefeAk4Zustand(
          tester,
          wo: '${groesse.name} (Phase Zuordnen)',
          groesse: groesse,
          zielKeys: const [
            Key('kiste-50'),
            Key('kiste-100'),
            Key('kiste-500'),
            Key('kiste-1000'),
          ],
          muenzKeys: const [
            Key('muenze-50'),
            Key('muenze-100'),
            Key('muenze-500'),
            Key('muenze-1000'),
          ],
        );

        // 2. Hinweis-Leiste (Vorlesen-Knopf) ohne Scroll-Geste antippbar.
        final vorherGesprochen = sprache.aufrufe.length;
        await tester.tap(find.byKey(const Key('hinweis-leiste')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          sprache.aufrufe.length,
          greaterThan(vorherGesprochen),
          reason:
              '${groesse.name} (AK4): Tipp auf die Hinweis-Leiste löst das '
              'Vorlesen aus.',
        );

        // 3. Schwebender Zug über einer Kiste (dicker aktiver Rand) erzeugt
        //    keinen RenderFlex-Overflow in der Kiste.
        final start = tester.getCenter(find.byKey(const Key('muenze-50')));
        final ziel = tester.getCenter(find.byKey(const Key('kiste-50')));
        final geste = await tester.startGesture(start);
        await tester.pump(const Duration(milliseconds: 50));
        await geste.moveTo(ziel);
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          tester.takeException(),
          isNull,
          reason:
              '${groesse.name} (AK4): Kein Overflow, während eine Münze über '
              'einer Kiste schwebt (aktiver 8-dp-Rand).',
        );
        await geste.up();
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('muenze-50')),
          findsNothing,
          reason:
              '${groesse.name} (AK4): 50 Cent wurde per Drag-and-drop ohne '
              'Scrollen erfolgreich in die 50-Cent-Kiste gelegt.',
        );

        // 4. Die übrigen drei Geldstücke (inkl. 10-Euro-Schein) zuordnen.
        for (final cent in const [100, 500, 1000]) {
          await ziehe(
            tester,
            find.byKey(Key('muenze-$cent')),
            find.byKey(Key('kiste-$cent')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
        }
        expect(
          find.byKey(const Key('phase_sortieren')),
          findsOneWidget,
          reason:
              '${groesse.name} (AK4): Alle vier Kisten sind ohne Scrollen '
              'bedienbar und führen in Phase 2.',
        );

        // 5. Phase 2 (Sortieren): alle 4 Fächer, alle 4 Stücke und beide
        //    Knöpfe ohne Scrollen sichtbar, treffbar und überlappungsfrei.
        _pruefeAk4Zustand(
          tester,
          wo: '${groesse.name} (Phase Sortieren)',
          groesse: groesse,
          zielKeys: const [
            Key('fach_0'),
            Key('fach_1'),
            Key('fach_2'),
            Key('fach_3'),
          ],
          muenzKeys: const [
            Key('muenze-50'),
            Key('muenze-100'),
            Key('muenze-500'),
            Key('muenze-1000'),
          ],
        );

        // 6. Drei Stücke ins Regal ziehen und das vierte über das letzte Fach
        //    halten (den Abschluss-Dialog prüft erst AP2; hier bleibt das
        //    Spielfeld aktiv, damit auch der Zurück-Knopf echt getippt wird).
        for (final (i, cent) in const [50, 100, 500].indexed) {
          await ziehe(
            tester,
            find.byKey(Key('muenze-$cent')),
            find.byKey(Key('fach_$i')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.byKey(Key('muenze-$cent')),
            findsNothing,
            reason:
                '${groesse.name} (AK4): $cent Cent ließ sich ohne Scrollen '
                'ins Fach $i legen.',
          );
        }
        // Viertes Stück (10-Euro-Schein) lässt sich ohne Scrollen über Fach 3
        // ziehen (ohne den noch nicht umgestellten AP2-Dialog auszulösen).
        final scheinStart = tester.getCenter(
          find.byKey(const Key('muenze-1000')),
        );
        final fach3Mitte = tester.getCenter(find.byKey(const Key('fach_3')));
        final scheinGeste = await tester.startGesture(scheinStart);
        await tester.pump(const Duration(milliseconds: 50));
        await scheinGeste.moveTo(fach3Mitte);
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          tester.takeException(),
          isNull,
          reason:
              '${groesse.name} (AK4): Kein Overflow beim Ziehen des '
              '10-Euro-Scheins über das vierte Fach.',
        );
        // Zurückziehen und loslassen, damit der Screen für den Zurück-Tipp
        // offen bleibt.
        await scheinGeste.moveTo(scheinStart);
        await scheinGeste.up();
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // 7. Zurück-Knopf funktioniert ohne Scroll-Geste. Vor dem Pop den
        //    AP1-Wächter auswerten, weil der Ort-Screen darunter erst in AP3
        //    auf Phone-Quer umgestellt wird.
        waechter.pruefen();
        expect(
          find.byKey(const Key('spiel_zurueck_button')).hitTestable(),
          findsOneWidget,
          reason:
              '${groesse.name} (AK4): Der Zurück-Knopf ist ohne Scrollen '
              'treffbar.',
        );
        await tester.tap(find.byKey(const Key('spiel_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ort_screen_geldstadt')),
          findsOneWidget,
          reason:
              '${groesse.name} (AK4): Tipp auf den Zurück-Knopf führt zurück '
              'in die Geldstadt.',
        );
      }
    },
  );
}

/// Vier Geldwerte aus Aufgaben-Set 1 der Altersstufe 8–9 Jahre (50 ct, 1 €,
/// 5 €, 10 € – Annahme A2: vier Geldstücke; ab 8 Jahren beginnt jede Runde
/// mit diesem Set, mit 6–7 Jahren gibt es nur ein Set mit drei ganzen Euro).
const List<int> _vierWerte = [50, 100, 500, 1000];

/// Kantentoleranz in dp (Kantenberührung gilt nicht als Überlappung).
const double _toleranz = 0.5;

/// Eine der sieben Prüfgrößen aus der Spezifikation: vier Tablet-Größen (mit
/// Systemleisten wie in #27 / `ui_kit.dart`: oben 32, unten 48 dp) plus die
/// drei Phone-Quer-Größen mit Safe-Area-Insets (oben 24, unten 34, L/R 47 dp).
class _PruefFall {
  const _PruefFall({
    required this.name,
    required this.groesse,
    required this.insets,
    required this.istQuerformat,
    required this.istPhoneQuer,
  });

  final String name;
  final Size groesse;
  final FakeViewPadding insets;
  final bool istQuerformat;
  final bool istPhoneQuer;

  /// Nutzbare Fläche innerhalb der Safe Area.
  Rect get safeArea => Rect.fromLTRB(
    insets.left,
    insets.top,
    groesse.width - insets.right,
    groesse.height - insets.bottom,
  );
}

const List<_PruefFall> _siebenGroessen = [
  _PruefFall(
    name: 'tablet_hoch_800x1280',
    groesse: Size(800, 1280),
    insets: FakeViewPadding(top: 32, bottom: 48),
    istQuerformat: false,
    istPhoneQuer: false,
  ),
  _PruefFall(
    name: 'tablet_hoch_1200x1920',
    groesse: Size(1200, 1920),
    insets: FakeViewPadding(top: 32, bottom: 48),
    istQuerformat: false,
    istPhoneQuer: false,
  ),
  _PruefFall(
    name: 'tablet_quer_1280x800',
    groesse: Size(1280, 800),
    insets: FakeViewPadding(top: 32, bottom: 48),
    istQuerformat: true,
    istPhoneQuer: false,
  ),
  _PruefFall(
    name: 'tablet_quer_1920x1200',
    groesse: Size(1920, 1200),
    insets: FakeViewPadding(top: 32, bottom: 48),
    istQuerformat: true,
    istPhoneQuer: false,
  ),
  _PruefFall(
    name: 'phone_quer_844x390',
    groesse: Size(844, 390),
    insets: FakeViewPadding(left: 47, top: 24, right: 47, bottom: 34),
    istQuerformat: true,
    istPhoneQuer: true,
  ),
  _PruefFall(
    name: 'phone_quer_926x428',
    groesse: Size(926, 428),
    insets: FakeViewPadding(left: 47, top: 24, right: 47, bottom: 34),
    istQuerformat: true,
    istPhoneQuer: true,
  ),
  _PruefFall(
    name: 'phone_quer_736x414',
    groesse: Size(736, 414),
    insets: FakeViewPadding(left: 47, top: 24, right: 47, bottom: 34),
    istQuerformat: true,
    istPhoneQuer: true,
  ),
];

/// Setzt Auflösung und Safe-Area-Insets auf den [fall].
void _viewportSetzen(WidgetTester tester, _PruefFall fall) {
  alsAufloesung(tester, fall.groesse);
  tester.view.padding = fall.insets;
  tester.view.viewPadding = fall.insets;
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
}

/// Startet die echte `MuenzRaketeApp` mit vorhandenem Charakter und Alter,
/// navigiert über Spielwelt → Geldstadt → „Münzen sortieren“ (Set 1 der
/// mittleren Stufe mit vier Kisten: 50 ct, 1 €, 5 €, 10 €) und
/// prüft danach im Ziel-Viewport [fall].
///
/// Bei Phone-Quer-Größen erfolgt die Navigation über Spielwelt und Ort vor dem
/// Umschalten auf die Phone-Höhe, damit noch nicht in AP1 umgestellte Screens
/// (Welt, Ort – erst AP3) keinen vorzeitigen Fehler auf die AP1-Prüfung werfen;
/// das Minispiel selbst läuft vollständig in der echten App auf dem Ziel-Viewport.
Future<void> _geldstadtVierKistenOeffnen(
  WidgetTester tester,
  _PruefFall fall, {
  FakeSpeechService? sprache,
}) async {
  GeldstadtSortieren.rundeZuruecksetzen();
  // Ausgangsgröße für die Navigation durch Welt und Ort (bei Tablets direkt
  // die Zielgröße; bei Phone-Quer erst nach Erreichen des Minispiels umstellen).
  if (fall.istPhoneQuer) {
    alsAufloesung(tester, const Size(1280, 800));
    tester.view.padding = const FakeViewPadding(top: 32, bottom: 48);
    tester.view.viewPadding = const FakeViewPadding(top: 32, bottom: 48);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
  } else {
    _viewportSetzen(tester, fall);
  }

  final persistenz = InMemoryPersistence();
  final stand = GameState(persistenz: persistenz);
  await stand.charakterErstellen(const Character());
  await stand.alterSetzen(8);

  await tester.pumpWidget(
    MuenzRaketeApp(
      key: UniqueKey(),
      sound: FakeSoundService(),
      sprache: sprache ?? FakeSpeechService(),
      persistenz: persistenz,
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));

  // Spielwelt → Geldstadt → Minispiel (Set 1 der mittleren Stufe: vier
  // Kisten, 50 ct, 1 €, 5 €, 10 €).
  await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await tester.tap(find.byKey(const Key('spiel_karte_geldstadt_sortieren')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));

  if (fall.istPhoneQuer) {
    _viewportSetzen(tester, fall);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  expect(
    find.byKey(const Key('spiel_screen_geldstadt_sortieren')),
    findsOneWidget,
    reason: '${fall.name}: Minispiel „Münzen sortieren“ ist geöffnet.',
  );
  for (final cent in _vierWerte) {
    expect(
      find.byKey(Key('kiste-$cent')),
      findsOneWidget,
      reason:
          '${fall.name}: Aufgaben-Set 1 (8–9 Jahre) zeigt alle vier Kisten '
          '(50 ct, 1 €, 5 €, 10 €); fehlend: kiste-$cent.',
    );
  }
}

/// Ob sich [a] und [b] um mehr als [_toleranz] in beiden Achsen schneiden.
bool _ueberlappen(Rect a, Rect b) {
  final schnitt = a.intersect(b);
  return !schnitt.isEmpty &&
      schnitt.width > _toleranz &&
      schnitt.height > _toleranz;
}

/// Ob [innen] vollständig in [aussen] liegt (mit [_toleranz]).
bool _liegtIn(Rect innen, Rect aussen) =>
    innen.left >= aussen.left - _toleranz &&
    innen.top >= aussen.top - _toleranz &&
    innen.right <= aussen.right + _toleranz &&
    innen.bottom <= aussen.bottom + _toleranz;

/// Ist [element] Teil des Teilbaums von [vorfahre]?
bool _istInTeilbaum(Element element, Element vorfahre) {
  if (identical(element, vorfahre)) return true;
  var gefunden = false;
  element.visitAncestorElements((e) {
    if (identical(e, vorfahre)) {
      gefunden = true;
      return false;
    }
    return true;
  });
  return gefunden;
}

/// Prüft Akzeptanzkriterium 1:
/// „Die Hinweis-Leiste überdeckt keine Kiste und kein bedienbares Element;
/// das Kisten-Raster endet oberhalb der Leiste.“
void _pruefeAk1(
  WidgetTester tester, {
  required String wo,
  required _PruefFall groesse,
  required List<Key> zielKeys,
}) {
  final leisteFinder = find.byKey(const Key('hinweis-leiste'));
  final rasterFinder = find.byKey(const Key('kisten-raster'));
  expect(
    leisteFinder,
    findsOneWidget,
    reason: '$wo (AK1): Hinweis-Leiste (hinweis-leiste) muss sichtbar sein.',
  );
  expect(
    rasterFinder,
    findsOneWidget,
    reason: '$wo (AK1): Kisten-Raster (kisten-raster) muss sichtbar sein.',
  );

  final leisteElement = leisteFinder.evaluate().single;
  final leisteRect = tester.getRect(leisteFinder);
  final rasterRect = tester.getRect(rasterFinder);

  expect(
    _liegtIn(leisteRect, groesse.safeArea),
    isTrue,
    reason:
        '$wo (AK1): Hinweis-Leiste ($leisteRect) muss innerhalb der Safe Area '
        '(${groesse.safeArea}) liegen.',
  );

  // Das Kisten-Raster endet oberhalb der Hinweis-Leiste.
  expect(
    rasterRect.bottom,
    lessThanOrEqualTo(leisteRect.top + _toleranz),
    reason:
        '$wo (AK1): Kisten-Raster endet bei y=${rasterRect.bottom}, die '
        'Hinweis-Leiste beginnt erst bei y=${leisteRect.top} – das Raster '
        'muss vollständig oberhalb der Leiste enden.',
  );

  // Jede einzelne Kiste / jedes Fach liegt oberhalb und überlappt nicht.
  for (final key in zielKeys) {
    final kisteFinder = find.byKey(key);
    expect(kisteFinder, findsOneWidget, reason: '$wo (AK1): $key fehlt.');
    final kisteRect = tester.getRect(kisteFinder);
    expect(
      _ueberlappen(leisteRect, kisteRect),
      isFalse,
      reason:
          '$wo (AK1): Hinweis-Leiste ($leisteRect) überdeckt $key ($kisteRect).',
    );
    expect(
      kisteRect.bottom,
      lessThanOrEqualTo(leisteRect.top + _toleranz),
      reason:
          '$wo (AK1): $key ($kisteRect) endet nicht oberhalb der '
          'Hinweis-Leiste ($leisteRect).',
    );
  }

  // Kein anderes bedienbares Element (generisch im Baum gesammelt) wird von
  // der Hinweis-Leiste überdeckt.
  for (final interaktiv in sammleInteraktive(tester)) {
    if (_istInTeilbaum(interaktiv.element, leisteElement)) continue;
    expect(
      _ueberlappen(leisteRect, interaktiv.rect),
      isFalse,
      reason:
          '$wo (AK1): Hinweis-Leiste ($leisteRect) überdeckt bedienbares '
          'Element ${interaktiv.name} (${interaktiv.rect}).',
    );
  }

  // Text der Hinweis-Leiste darf nicht gekürzt sein.
  final hinweisText = find.byKey(const Key('companion_text'));
  expect(hinweisText, findsOneWidget, reason: '$wo (AK1): Hinweistext fehlt.');
  final hinweisAbsatz = tester.renderObject<RenderParagraph>(
    find.descendant(of: hinweisText, matching: find.byType(RichText)),
  );
  expect(
    hinweisAbsatz.didExceedMaxLines,
    isFalse,
    reason:
        '$wo (AK1): Hinweistext in der Hinweis-Leiste wurde mit „…“ '
        'abgeschnitten.',
  );
}

/// Prüft Akzeptanzkriterium 2:
/// „Rakete und Fortschritts-Chip überlappen keine Kiste und kein bedienbares
/// Element.“
void _pruefeAk2(
  WidgetTester tester, {
  required String wo,
  required _PruefFall groesse,
  required List<Key> zielKeys,
}) {
  final raketeFinder = find.byKey(const Key('maskottchen'));
  final chipFinder = find.byKey(const Key('fortschritts-chip'));
  final rasterFinder = find.byKey(const Key('kisten-raster'));

  expect(
    raketeFinder,
    findsOneWidget,
    reason: '$wo (AK2): Rakete (maskottchen) muss sichtbar sein.',
  );
  expect(
    chipFinder,
    findsOneWidget,
    reason:
        '$wo (AK2): Fortschritts-Chip (fortschritts-chip) muss sichtbar sein.',
  );

  final raketeRect = tester.getRect(raketeFinder);
  final chipRect = tester.getRect(chipFinder);
  final rasterRect = tester.getRect(rasterFinder);

  // Auch das tatsächlich gemalte Raketen-Bild innerhalb des Slots prüfen
  // (erfasst Versatz durch Wipp-/Hüpf-Animation).
  final raketenBildFinder = find.descendant(
    of: raketeFinder,
    matching: find.byType(Image),
  );
  expect(
    raketenBildFinder,
    findsOneWidget,
    reason: '$wo (AK2): Raketen-Grafik im Slot maskottchen fehlt.',
  );
  final raketenBildBox = tester.renderObject<RenderBox>(raketenBildFinder);
  final raketenBildRect = _transformierteBox(raketenBildBox);

  expect(
    _liegtIn(raketeRect, groesse.safeArea),
    isTrue,
    reason:
        '$wo (AK2): Rakete ($raketeRect) liegt außerhalb der Safe Area '
        '(${groesse.safeArea}).',
  );
  expect(
    _liegtIn(chipRect, groesse.safeArea),
    isTrue,
    reason:
        '$wo (AK2): Fortschritts-Chip ($chipRect) liegt außerhalb der Safe '
        'Area (${groesse.safeArea}).',
  );

  // Rakete und Fortschritts-Chip überlappen einander nicht.
  expect(
    _ueberlappen(raketeRect, chipRect),
    isFalse,
    reason:
        '$wo (AK2): Rakete ($raketeRect) und Fortschritts-Chip ($chipRect) '
        'überlappen sich.',
  );
  expect(
    _ueberlappen(raketenBildRect, chipRect),
    isFalse,
    reason:
        '$wo (AK2): Animierte Rakete ($raketenBildRect) überlappt '
        'Fortschritts-Chip ($chipRect).',
  );

  // Weder Rakete noch Fortschritts-Chip überlappen das Kisten-Raster oder
  // eine einzelne Kiste/Fach.
  expect(
    _ueberlappen(raketeRect, rasterRect),
    isFalse,
    reason:
        '$wo (AK2): Rakete ($raketeRect) überlappt Kisten-Raster ($rasterRect).',
  );
  expect(
    _ueberlappen(raketenBildRect, rasterRect),
    isFalse,
    reason:
        '$wo (AK2): Animierte Rakete ($raketenBildRect) überlappt '
        'Kisten-Raster ($rasterRect).',
  );
  expect(
    _ueberlappen(chipRect, rasterRect),
    isFalse,
    reason:
        '$wo (AK2): Fortschritts-Chip ($chipRect) überlappt Kisten-Raster '
        '($rasterRect).',
  );

  for (final key in zielKeys) {
    final kisteRect = tester.getRect(find.byKey(key));
    expect(
      _ueberlappen(raketeRect, kisteRect),
      isFalse,
      reason: '$wo (AK2): Rakete ($raketeRect) überlappt $key ($kisteRect).',
    );
    expect(
      _ueberlappen(raketenBildRect, kisteRect),
      isFalse,
      reason:
          '$wo (AK2): Animierte Rakete ($raketenBildRect) überlappt $key '
          '($kisteRect).',
    );
    expect(
      _ueberlappen(chipRect, kisteRect),
      isFalse,
      reason:
          '$wo (AK2): Fortschritts-Chip ($chipRect) überlappt $key ($kisteRect).',
    );
  }

  // Weder Rakete noch Fortschritts-Chip überlappen irgendein bedienbares
  // Element (inkl. Hinweis-Leiste, Zurück-Knopf, Münzen, Kisten).
  for (final interaktiv in sammleInteraktive(tester)) {
    expect(
      _ueberlappen(raketeRect, interaktiv.rect),
      isFalse,
      reason:
          '$wo (AK2): Rakete ($raketeRect) überlappt bedienbares Element '
          '${interaktiv.name} (${interaktiv.rect}).',
    );
    expect(
      _ueberlappen(raketenBildRect, interaktiv.rect),
      isFalse,
      reason:
          '$wo (AK2): Animierte Rakete ($raketenBildRect) überlappt '
          'bedienbares Element ${interaktiv.name} (${interaktiv.rect}).',
    );
    expect(
      _ueberlappen(chipRect, interaktiv.rect),
      isFalse,
      reason:
          '$wo (AK2): Fortschritts-Chip ($chipRect) überlappt bedienbares '
          'Element ${interaktiv.name} (${interaktiv.rect}).',
    );
  }
}

/// Globale Bounding-Box einer [RenderBox] einschließlich aktiver Transformation
/// (`MatrixUtils.transformRect` auf den vier Ecken).
Rect _transformierteBox(RenderBox box) {
  final transform = box.getTransformTo(null);
  return MatrixUtils.transformRect(transform, Offset.zero & box.size);
}

/// Prüft Akzeptanzkriterium 3:
/// „Der Aufgabentext im Header wird nie überlappt oder abgeschnitten
/// (kein „…“); im Querformat steht er zweizeilig oder als definierter
/// Kurztext.“
void _pruefeAk3(
  WidgetTester tester, {
  required String wo,
  required _PruefFall groesse,
}) {
  final kopfFinder = find.byKey(const Key('spiel-kopf'));
  final aufgabeFinder = find.byKey(const Key('aufgabentext'));
  final titelFinder = find.text('Münzen sortieren');
  final zurueckFinder = find.byKey(const Key('spiel_zurueck_button'));
  final raketeFinder = find.byKey(const Key('maskottchen'));
  final leisteFinder = find.byKey(const Key('hinweis-leiste'));
  final chipFinder = find.byKey(const Key('fortschritts-chip'));

  expect(kopfFinder, findsOneWidget, reason: '$wo (AK3): Header fehlt.');
  expect(
    aufgabeFinder,
    findsOneWidget,
    reason: '$wo (AK3): Aufgabentext (aufgabentext) im Header fehlt.',
  );
  expect(titelFinder, findsOneWidget, reason: '$wo (AK3): Titel fehlt.');

  final kopfRect = tester.getRect(kopfFinder);
  final aufgabeRect = tester.getRect(aufgabeFinder);
  final titelRect = tester.getRect(titelFinder);
  final zurueckRect = tester.getRect(zurueckFinder);
  final raketeRect = tester.getRect(raketeFinder);
  final leisteRect = tester.getRect(leisteFinder);
  final chipRect = tester.getRect(chipFinder);

  // Header und Aufgabentext bleiben vollständig in der Safe Area und der
  // Aufgabentext vollständig im Header.
  expect(
    _liegtIn(kopfRect, groesse.safeArea),
    isTrue,
    reason:
        '$wo (AK3): Header ($kopfRect) liegt außerhalb der Safe Area '
        '(${groesse.safeArea}).',
  );
  expect(
    _liegtIn(aufgabeRect, kopfRect),
    isTrue,
    reason:
        '$wo (AK3): Aufgabentext ($aufgabeRect) ragt über den Header '
        '($kopfRect) hinaus.',
  );
  expect(
    _liegtIn(titelRect, kopfRect),
    isTrue,
    reason:
        '$wo (AK3): Titel ($titelRect) ragt über den Header ($kopfRect) '
        'hinaus.',
  );

  // Im Querformat steht der Header zweizeilig: Titel in Zeile 1, Aufgabentext
  // in Zeile 2 darunter (nie neben Rakete/Titel eingequetscht).
  if (groesse.istQuerformat) {
    expect(
      aufgabeRect.top,
      greaterThanOrEqualTo(titelRect.bottom - _toleranz),
      reason:
          '$wo (AK3): Im Querformat steht der Aufgabentext ($aufgabeRect) in '
          'einer eigenen Zeile unter dem Titel ($titelRect).',
    );
  }

  // Kein Abschneiden, kein „…“, kein Wortumbruch mitten im Wort.
  final aufgabeRichText = find.descendant(
    of: aufgabeFinder,
    matching: find.byType(RichText),
  );
  final aufgabeParagraph = tester.renderObject<RenderParagraph>(
    aufgabeRichText,
  );
  final aufgabeText = aufgabeParagraph.text.toPlainText(
    includeSemanticsLabels: false,
  );
  expect(
    aufgabeText.trim(),
    isNotEmpty,
    reason: '$wo (AK3): Aufgabentext darf nicht leer sein.',
  );
  expect(
    aufgabeText.contains('…') || aufgabeText.contains('...'),
    isFalse,
    reason:
        '$wo (AK3): Aufgabentext enthält Auslassungszeichen: „$aufgabeText“.',
  );
  expect(
    aufgabeParagraph.didExceedMaxLines,
    isFalse,
    reason:
        '$wo (AK3): Aufgabentext überschreitet maxLines (abgeschnitten): '
        '„$aufgabeText“.',
  );
  expect(
    aufgabeParagraph.size.width,
    lessThanOrEqualTo(kopfRect.right - aufgabeRect.left + _toleranz),
    reason:
        '$wo (AK3): Aufgabentext läuft rechts aus dem Header hinaus '
        '(Breite ${aufgabeParagraph.size.width} dp).',
  );

  // Aufgabentext überlappt kein anderes Element.
  for (final (name, rect) in [
    ('Titel', titelRect),
    ('Zurück-Knopf', zurueckRect),
    ('Rakete', raketeRect),
    ('Hinweis-Leiste', leisteRect),
    ('Fortschritts-Chip', chipRect),
    ('Kisten-Raster', tester.getRect(find.byKey(const Key('kisten-raster')))),
  ]) {
    expect(
      _ueberlappen(aufgabeRect, rect),
      isFalse,
      reason: '$wo (AK3): Aufgabentext ($aufgabeRect) überlappt $name ($rect).',
    );
  }
  for (final interaktiv in sammleInteraktive(tester)) {
    expect(
      _ueberlappen(aufgabeRect, interaktiv.rect),
      isFalse,
      reason:
          '$wo (AK3): Aufgabentext ($aufgabeRect) überlappt bedienbares '
          'Element ${interaktiv.name} (${interaktiv.rect}).',
    );
  }

  // Gegenprüfung aller sichtbaren Texte auf dem Screen: kein Fehlerstil, kein
  // Abschneiden, kein Umbruch mitten im Wort.
  pruefeKeinFehlerstil(
    tester,
    screen: wo,
    mussZeigen: ['Münzen sortieren', aufgabeText],
  );
  for (final textFund in sammleTexte(tester)) {
    expect(
      textFund.abgeschnitten,
      isFalse,
      reason:
          '$wo (AK3/Anf. 3): Text „${textFund.text}“ ist abgeschnitten '
          '(didExceedMaxLines).',
    );
    expect(
      textFund.text.contains('…'),
      isFalse,
      reason:
          '$wo (AK3/Anf. 3): Text enthält „…“ (Laufzeitkürzung): '
          '„${textFund.text}“.',
    );
    expect(
      textFund.brichtImWortUm(),
      isFalse,
      reason:
          '$wo (AK3): Text „${textFund.text}“ bricht mitten in einem Wort um.',
    );
  }
}

/// Prüft Akzeptanzkriterium 4 für den aktuellen Zustand:
/// kein Scrollable, alle vier Kisten/Fächer, alle vier Münzen/Scheine und alle
/// Knöpfe vollständig in der Safe Area, ≥ 48×48 dp, ohne Scroll-Geste treffbar,
/// keine Überlappung, keine Flutter-Exception.
void _pruefeAk4Zustand(
  WidgetTester tester, {
  required String wo,
  required _PruefFall groesse,
  required List<Key> zielKeys,
  required List<Key> muenzKeys,
}) {
  expect(
    find.byType(Scrollable),
    findsNothing,
    reason:
        '$wo (AK4): „Münzen sortieren“ darf kein Scrollable enthalten – alles '
        'muss ohne Scrollen bedienbar sein.',
  );

  // Alle vier Kisten/Fächer, alle vier Münzen und beide Knöpfe ausdrücklich
  // prüfen: sichtbar, in Safe Area, ≥ 48×48 dp, sofort hitTestable().
  final pflichtElemente = <String, Key>{
    'Zurück-Knopf': const Key('spiel_zurueck_button'),
    'Hinweis-Leiste': const Key('hinweis-leiste'),
    for (final k in zielKeys) k.toString(): k,
    for (final k in muenzKeys) k.toString(): k,
  };
  for (final eintrag in pflichtElemente.entries) {
    final finder = find.byKey(eintrag.value);
    expect(
      finder,
      findsOneWidget,
      reason: '$wo (AK4): ${eintrag.key} muss sichtbar sein.',
    );
    final rect = tester.getRect(finder);
    expect(
      _liegtIn(rect, groesse.safeArea),
      isTrue,
      reason:
          '$wo (AK4): ${eintrag.key} ($rect) ragt aus der Safe Area '
          '(${groesse.safeArea}) heraus.',
    );
    expect(
      rect.width,
      greaterThanOrEqualTo(touchMinimum - _toleranz),
      reason:
          '$wo (AK4): ${eintrag.key} ist nur ${rect.width} dp breit '
          '(Minimum $touchMinimum dp).',
    );
    expect(
      rect.height,
      greaterThanOrEqualTo(touchMinimum - _toleranz),
      reason:
          '$wo (AK4): ${eintrag.key} ist nur ${rect.height} dp hoch '
          '(Minimum $touchMinimum dp).',
    );
    expect(
      finder.hitTestable(),
      findsOneWidget,
      reason:
          '$wo (AK4): ${eintrag.key} ist ohne Scroll-Geste nicht an der Mitte '
          'treffbar.',
    );
  }

  // Generische Prüfung aller interaktiven Elemente im Baum (Sichtbarkeit,
  // Treffbarkeit, ≥ 48×48 dp, keine Überlappung, Safe Area).
  pruefeBedienbarkeit(tester);
  pruefeKeineUeberlappung(tester);
  pruefeSafeAreaEingehalten(tester);

  expect(
    tester.takeException(),
    isNull,
    reason: '$wo (AK4): Keine Flutter-Exception / kein Overflow.',
  );
}

/// Fotografiert den Startzustand von Phase 1 für die repräsentativen
/// Phone-Quer- und Tablet-Quer-Größen (insgesamt 8 Bilder ≤ 8 je Paket).
Future<void> _fotoFuerGroesse(
  WidgetTester tester,
  _PruefFall groesse, {
  required String phase,
}) async {
  final dateiname = switch (groesse.name) {
    'phone_quer_844x390' => 'ap1-00a-geldstadt-$phase-844x390',
    'phone_quer_736x414' => 'ap1-00d-geldstadt-$phase-736x414',
    'phone_quer_926x428' => 'ap1-00e-geldstadt-$phase-926x428',
    'tablet_quer_1280x800' => 'ap1-00f-geldstadt-$phase-1280x800',
    'tablet_quer_1920x1200' => 'ap1-00g-geldstadt-$phase-1920x1200',
    _ => null,
  };
  if (dateiname != null) await _foto(tester, dateiname);
}

/// Bildschirmfoto nach `build/abnahme-bilder/` – kein Prüfkriterium, darf
/// keinen Test scheitern lassen.
Future<void> _foto(WidgetTester tester, String name) async {
  try {
    await fotografieren(tester, name);
  } on TestFailure catch (fehler) {
    printOnFailure('Bildschirmfoto „$name“ nicht entstanden: $fehler');
  }
}
