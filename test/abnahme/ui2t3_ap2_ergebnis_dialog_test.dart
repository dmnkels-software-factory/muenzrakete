import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';

import 'ui2t2_kit.dart' show fotografieren, ziehe;
import 'ui_kit.dart' show LayoutWaechter, alsAufloesung, touchMinimum;

/// Abnahme zu UI-Überholung 2 – Teil 3, AP2 (Ergebnis-Dialog „Geschafft!“
/// passt bei Phone-Quer).
///
/// Prüft die drei Akzeptanzkriterien von AP2 aus der Spezifikation auf allen
/// sieben Prüfgrößen (vier Tablet-Größen mit Systemleisten wie in #27: oben
/// 32, unten 48 dp; drei Phone-Quer-Größen 844×390, 926×428, 736×414 dp mit
/// Safe-Area-Insets oben 24, unten 34, links/rechts 47 dp):
///
/// 5. Der Ergebnis-Dialog „Geschafft!“ ist komplett sichtbar – Sterne,
///    XP-/Geld-Chips, „Nochmal“ und „Weiter!“ –, ohne Scrollen und ohne
///    Overflow-Fehler.
/// 6. Der Ergebnis-Dialog hält Abstand ≥ Safe-Area-Insets zu Statusleiste und
///    Home-Balken ein (obere Kante ≥ oberes Inset, untere Kante ≤
///    Screen-Höhe − unteres Inset).
/// 7. Die Rakete ist vollständig innerhalb des Dialogs oder vollständig
///    außerhalb, nie halb dahinter und nie von der Statusleiste abgeschnitten.
///
/// Jeder Test startet die echte Anwendung (`MuenzRaketeApp`), öffnet
/// „Münzen sortieren“ (Kind mit 8 Jahren, Set 1 mit 4 Geldstücken:
/// 50 ct, 1 €, 5 €, 10 €),
/// spielt beide Phasen bis zum Ergebnis-Dialog „Geschafft!“ durch und prüft
/// Sichtbarkeit, Safe-Area-Abstände, Raketen-Lage sowie echte Bedienung von
/// „Nochmal“ und „Weiter!“.
///
/// Bildschirmfotos (kein Prüfkriterium) landen nach `build/abnahme-bilder/`.
void main() {
  autoUpdateGoldenFiles = true;

  setUp(GeldstadtSortieren.rundeZuruecksetzen);

  testWidgets(
    'AK5: Ergebnis-Dialog „Geschafft!“ ist komplett sichtbar – Sterne, '
    'XP-/Geld-Chips, „Nochmal“ und „Weiter!“ –, ohne Scrollen und ohne '
    'Overflow-Fehler auf allen sieben Prüfgrößen',
    (tester) async {
      for (final groesse in _siebenGroessen) {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        await _rundeBisErgebnisDialogSpielen(tester, groesse);

        // Kein Scrollable im Ergebnis-Dialog (kein Scrollzwang).
        expect(
          find.descendant(
            of: find.byKey(const Key('belohnung')),
            matching: find.byType(Scrollable),
          ),
          findsNothing,
          reason:
              '${groesse.name} (AK5): Im Ergebnis-Dialog darf kein Scrollable '
              'stecken.',
        );

        final dialogRect = tester.getRect(
          find.byKey(const Key('ergebnis-dialog')),
        );
        final karteRect = tester.getRect(
          find.byKey(const Key('belohnung_karte')),
        );

        // Titel „Geschafft!“, Sterne, XP-Chip, Geld-Chip, Nochmal, Weiter!
        expect(
          find.text('Geschafft!'),
          findsOneWidget,
          reason: '${groesse.name} (AK5): Titel „Geschafft!“ ist sichtbar.',
        );
        final pflichtElemente = <(String, Finder)>[
          ('Titel', find.byKey(const Key('belohnung_titel'))),
          ('Stern 1', find.byKey(const Key('belohnung_stern_0'))),
          ('Stern 2', find.byKey(const Key('belohnung_stern_1'))),
          ('Stern 3', find.byKey(const Key('belohnung_stern_2'))),
          ('XP-Chip', find.byKey(const Key('belohnung_xp'))),
          ('Geld-Chip', find.byKey(const Key('belohnung_geld'))),
          ('Nochmal-Knopf', find.byKey(const Key('dialog-nochmal'))),
          ('Weiter-Knopf', find.byKey(const Key('dialog-weiter'))),
        ];

        for (final (label, finder) in pflichtElemente) {
          expect(
            finder,
            findsOneWidget,
            reason: '${groesse.name} (AK5): $label muss im Dialog vorhanden sein.',
          );
          final rect = tester.getRect(finder);
          expect(
            _liegtVollstaendigIn(rect, karteRect),
            isTrue,
            reason:
                '${groesse.name} (AK5): $label ($rect) liegt vollständig '
                'innerhalb der Dialog-Karte ($karteRect).',
          );
          expect(
            _liegtVollstaendigIn(rect, dialogRect),
            isTrue,
            reason:
                '${groesse.name} (AK5): $label ($rect) liegt vollständig '
                'innerhalb des Ergebnis-Dialogs ($dialogRect).',
          );
          expect(
            _liegtVollstaendigIn(rect, groesse.safeArea),
            isTrue,
            reason:
                '${groesse.name} (AK5): $label ($rect) liegt vollständig '
                'innerhalb der sichtbaren Safe Area (${groesse.safeArea}).',
          );
        }

        // Beide Knöpfe ohne Scroll-Geste treffbar und groß genug für Kinder.
        for (final (label, key) in const [
          ('Nochmal', Key('dialog-nochmal')),
          ('Weiter!', Key('dialog-weiter')),
        ]) {
          final finder = find.byKey(key);
          expect(
            finder.hitTestable(),
            findsOneWidget,
            reason:
                '${groesse.name} (AK5): „$label“ ist ohne Scrollen treffbar.',
          );
          final size = tester.getSize(finder);
          expect(
            size.height,
            greaterThanOrEqualTo(touchMinimum - _toleranz),
            reason:
                '${groesse.name} (AK5): „$label“ erfüllt das Touch-Minimum '
                '(${size.height} dp).',
          );
        }

        // Knöpfe überlappen einander nicht.
        final nochmalRect = tester.getRect(
          find.byKey(const Key('dialog-nochmal')),
        );
        final weiterRect = tester.getRect(
          find.byKey(const Key('dialog-weiter')),
        );
        expect(
          _ueberlappt(nochmalRect, weiterRect),
          isFalse,
          reason:
              '${groesse.name} (AK5): „Nochmal“ ($nochmalRect) und „Weiter!“ '
              '($weiterRect) überlappen nicht.',
        );

        // Keine Overflow- oder Layout-Fehler.
        expect(
          tester.takeException(),
          isNull,
          reason: '${groesse.name} (AK5): Kein Laufzeit-/Overflow-Fehler.',
        );
        waechter.pruefen();

        // Bildschirmfotos für die drei Phone-Quer-Größen und repräsentative
        // Tablet-Größen (kein Prüfkriterium).
        await _fotoFuerGroesse(tester, groesse);

        // Echte Bedienung: „Nochmal“ startet das Minispiel ohne Scrollen neu.
        await tester.tap(find.byKey(const Key('dialog-nochmal')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ergebnis-dialog')),
          findsNothing,
          reason:
              '${groesse.name} (AK5): Tipp auf „Nochmal“ schließt den '
              'Ergebnis-Dialog.',
        );
        expect(
          find.byKey(const Key('spiel_screen_geldstadt_sortieren')),
          findsOneWidget,
          reason:
              '${groesse.name} (AK5): Nach „Nochmal“ ist das Minispiel wieder '
              'aktiv.',
        );
      }
    },
  );

  testWidgets(
    'AK6: Ergebnis-Dialog hält Abstand ≥ Safe-Area-Insets zu Statusleiste '
    'und Home-Balken ein (obere Kante ≥ oberes Inset, untere Kante ≤ '
    'Screen-Höhe − unteres Inset) auf allen sieben Prüfgrößen',
    (tester) async {
      for (final groesse in _siebenGroessen) {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        await _rundeBisErgebnisDialogSpielen(tester, groesse);

        final dialogRect = tester.getRect(
          find.byKey(const Key('ergebnis-dialog')),
        );
        final karteRect = tester.getRect(
          find.byKey(const Key('belohnung_karte')),
        );

        for (final (name, rect) in [
          ('Ergebnis-Dialog', dialogRect),
          ('Dialog-Karte', karteRect),
        ]) {
          expect(
            rect.top,
            greaterThanOrEqualTo(groesse.insets.top - _toleranz),
            reason:
                '${groesse.name} (AK6): $name obere Kante (${rect.top}) muss '
                '≥ oberes Safe-Area-Inset (${groesse.insets.top}) sein.',
          );
          expect(
            rect.bottom,
            lessThanOrEqualTo(
              groesse.groesse.height - groesse.insets.bottom + _toleranz,
            ),
            reason:
                '${groesse.name} (AK6): $name untere Kante (${rect.bottom}) '
                'muss ≤ Screen-Höhe − unteres Inset '
                '(${groesse.groesse.height - groesse.insets.bottom}) sein.',
          );
          expect(
            rect.left,
            greaterThanOrEqualTo(groesse.insets.left - _toleranz),
            reason:
                '${groesse.name} (AK6): $name linke Kante (${rect.left}) muss '
                '≥ linkes Safe-Area-Inset (${groesse.insets.left}) sein.',
          );
          expect(
            rect.right,
            lessThanOrEqualTo(
              groesse.groesse.width - groesse.insets.right + _toleranz,
            ),
            reason:
                '${groesse.name} (AK6): $name rechte Kante (${rect.right}) '
                'muss ≤ Screen-Breite − rechtes Inset '
                '(${groesse.groesse.width - groesse.insets.right}) sein.',
          );
        }

        waechter.pruefen();

        // „Weiter!“ führt zurück in die Geldstadt (bei Phone-Quer vorher
        // zurück auf Tablet-Größe, da der Ort-Screen erst in AP3 umgestellt
        // wird).
        await tester.tap(find.byKey(const Key('dialog-weiter')));
        if (groesse.istPhoneQuer) {
          alsAufloesung(tester, const Size(1280, 800));
        }
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ort_screen_geldstadt')),
          findsOneWidget,
          reason:
              '${groesse.name} (AK6): Tipp auf „Weiter!“ führt zurück in die '
              'Geldstadt.',
        );
      }
    },
  );

  testWidgets(
    'AK7: Die Rakete ist vollständig innerhalb des Dialogs oder vollständig '
    'außerhalb, nie halb dahinter und nie von der Statusleiste abgeschnitten '
    '– auf allen sieben Prüfgrößen',
    (tester) async {
      for (final groesse in _siebenGroessen) {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        await _rundeBisErgebnisDialogSpielen(tester, groesse);

        final dialogRect = tester.getRect(
          find.byKey(const Key('ergebnis-dialog')),
        );
        final karteRect = tester.getRect(
          find.byKey(const Key('belohnung_karte')),
        );
        final raketeFinder = find.byKey(const Key('dialog-rakete'));
        expect(
          raketeFinder,
          findsOneWidget,
          reason: '${groesse.name} (AK7): Dialog-Rakete muss vorhanden sein.',
        );
        final raketeRect = tester.getRect(raketeFinder);

        // 1. Nie von der Statusleiste oder den Safe-Area-Rändern abgeschnitten.
        expect(
          raketeRect.top,
          greaterThanOrEqualTo(groesse.insets.top - _toleranz),
          reason:
              '${groesse.name} (AK7): Rakete (${raketeRect.top}) darf nicht '
              'von der Statusleiste (${groesse.insets.top}) abgeschnitten sein.',
        );
        expect(
          _liegtVollstaendigIn(raketeRect, groesse.safeArea),
          isTrue,
          reason:
              '${groesse.name} (AK7): Rakete ($raketeRect) liegt vollständig '
              'in der Safe Area (${groesse.safeArea}).',
        );

        // 2. Vollständig innerhalb des Ergebnis-Dialogs.
        expect(
          _liegtVollstaendigIn(raketeRect, dialogRect),
          isTrue,
          reason:
              '${groesse.name} (AK7): Rakete ($raketeRect) liegt vollständig '
              'innerhalb von ergebnis-dialog ($dialogRect).',
        );

        // 3. Zur Dialog-Karte entweder vollständig darin (Phone-Quer kompakt)
        //    oder vollständig außerhalb (Tablet aufrecht) – nie halb dahinter.
        final ganzInKarte = _liegtVollstaendigIn(raketeRect, karteRect);
        final ganzAusserhalbKarte = !_ueberlappt(raketeRect, karteRect);
        expect(
          ganzInKarte || ganzAusserhalbKarte,
          isTrue,
          reason:
              '${groesse.name} (AK7): Rakete ($raketeRect) darf nicht halb '
              'hinter der Dialog-Karte ($karteRect) sitzen.',
        );

        if (groesse.istPhoneQuer) {
          expect(
            ganzInKarte,
            isTrue,
            reason:
                '${groesse.name} (AK7): Im kompakten Phone-Quer-Dialog liegt '
                'die Rakete vollständig innerhalb der Dialog-Karte.',
          );
        }

        // 4. Rakete überlappt keinen Inhalt der Karte (Titel, Sterne, Chips,
        //    Knöpfe).
        for (final (label, key) in const [
          ('Titel', Key('belohnung_titel')),
          ('Stern 1', Key('belohnung_stern_0')),
          ('Stern 2', Key('belohnung_stern_1')),
          ('Stern 3', Key('belohnung_stern_2')),
          ('XP-Chip', Key('belohnung_xp')),
          ('Geld-Chip', Key('belohnung_geld')),
          ('Nochmal', Key('dialog-nochmal')),
          ('Weiter!', Key('dialog-weiter')),
        ]) {
          final zielRect = tester.getRect(find.byKey(key));
          expect(
            _ueberlappt(raketeRect, zielRect),
            isFalse,
            reason:
                '${groesse.name} (AK7): Rakete ($raketeRect) überlappt $label '
                '($zielRect) nicht.',
          );
        }

        waechter.pruefen();
      }
    },
  );
}

/// Vier Geldwerte aus Aufgaben-Set 1 der mittleren Stufe (8–9 Jahre,
/// Annahme A2: 50 ct, 1 €, 5 €, 10 €).
const List<int> _vierWerte = [50, 100, 500, 1000];

/// Kantentoleranz in dp (Kantenberührung gilt nicht als Überlappung).
const double _toleranz = 0.5;

class _PruefFall {
  const _PruefFall({
    required this.name,
    required this.groesse,
    required this.insets,
    required this.istPhoneQuer,
  });

  final String name;
  final Size groesse;
  final FakeViewPadding insets;
  final bool istPhoneQuer;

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
    istPhoneQuer: false,
  ),
  _PruefFall(
    name: 'tablet_hoch_1200x1920',
    groesse: Size(1200, 1920),
    insets: FakeViewPadding(top: 32, bottom: 48),
    istPhoneQuer: false,
  ),
  _PruefFall(
    name: 'tablet_quer_1280x800',
    groesse: Size(1280, 800),
    insets: FakeViewPadding(top: 32, bottom: 48),
    istPhoneQuer: false,
  ),
  _PruefFall(
    name: 'tablet_quer_1920x1200',
    groesse: Size(1920, 1200),
    insets: FakeViewPadding(top: 32, bottom: 48),
    istPhoneQuer: false,
  ),
  _PruefFall(
    name: 'phone_quer_844x390',
    groesse: Size(844, 390),
    insets: FakeViewPadding(left: 47, top: 24, right: 47, bottom: 34),
    istPhoneQuer: true,
  ),
  _PruefFall(
    name: 'phone_quer_926x428',
    groesse: Size(926, 428),
    insets: FakeViewPadding(left: 47, top: 24, right: 47, bottom: 34),
    istPhoneQuer: true,
  ),
  _PruefFall(
    name: 'phone_quer_736x414',
    groesse: Size(736, 414),
    insets: FakeViewPadding(left: 47, top: 24, right: 47, bottom: 34),
    istPhoneQuer: true,
  ),
];

void _viewportSetzen(WidgetTester tester, _PruefFall fall) {
  alsAufloesung(tester, fall.groesse);
  tester.view.padding = fall.insets;
  tester.view.viewPadding = fall.insets;
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
}

/// Startet die echte `MuenzRaketeApp`, öffnet „Münzen sortieren“ (Kind mit
/// 8 Jahren: Set 1 mit vier Kisten) im Ziel-Viewport [fall] und spielt beide
/// Phasen (Zuordnen und Sortieren) durch, bis der Ergebnis-Dialog
/// „Geschafft!“ vollständig aufgebaut ist.
Future<void> _rundeBisErgebnisDialogSpielen(
  WidgetTester tester,
  _PruefFall fall,
) async {
  GeldstadtSortieren.rundeZuruecksetzen();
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
      sprache: FakeSpeechService(),
      persistenz: persistenz,
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));

  // Spielwelt → Geldstadt → „Münzen sortieren“ (Set 1, 4 Geldstücke).
  await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await tester.tap(find.byKey(const Key('spiel_karte_geldstadt_sortieren')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));

  if (fall.istPhoneQuer) {
    _viewportSetzen(tester, fall);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  // Phase 1: Alle vier Geldstücke richtig zuordnen.
  for (final cent in _vierWerte) {
    await ziehe(
      tester,
      find.byKey(Key('muenze-$cent')),
      find.byKey(Key('kiste-$cent')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  // Phase 2: Alle vier Geldstücke der Größe nach ins Regal sortieren.
  for (final (i, cent) in _vierWerte.indexed) {
    await ziehe(
      tester,
      find.byKey(Key('muenze-$cent')),
      find.byKey(Key('fach_$i')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  expect(
    find.byKey(const Key('ergebnis-dialog')),
    findsOneWidget,
    reason:
        '${fall.name}: Nach dem Abschluss beider Phasen erscheint der '
        'Ergebnis-Dialog „Geschafft!“.',
  );
}

bool _liegtVollstaendigIn(Rect innen, Rect aussen) =>
    innen.left >= aussen.left - _toleranz &&
    innen.top >= aussen.top - _toleranz &&
    innen.right <= aussen.right + _toleranz &&
    innen.bottom <= aussen.bottom + _toleranz;

bool _ueberlappt(Rect a, Rect b) {
  final schnitt = a.intersect(b);
  return schnitt.width > _toleranz && schnitt.height > _toleranz;
}

Future<void> _fotoFuerGroesse(WidgetTester tester, _PruefFall fall) async {
  final dateiname = switch (fall.name) {
    'phone_quer_844x390' => 'ap2-01-ergebnis-dialog-844x390',
    'phone_quer_736x414' => 'ap2-02-ergebnis-dialog-736x414',
    'phone_quer_926x428' => 'ap2-03-ergebnis-dialog-926x428',
    'tablet_quer_1280x800' => 'ap2-04-ergebnis-dialog-1280x800',
    'tablet_hoch_800x1280' => 'ap2-05-ergebnis-dialog-800x1280',
    _ => null,
  };
  if (dateiname != null) {
    await fotografieren(tester, dateiname);
  }
}
