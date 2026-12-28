import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Rect, Size;
import 'package:muenzrakete/core/state/outfit.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/character_view.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';

import 'helpers/spiel_oeffnen.dart';
import 'helpers/ui_checks.dart';
import '../helfer/symbol_finder.dart';

/// UI-Qualität des Charakter-Screens „Garderobe“ (UI-Überholung AP3,
/// Kriterien 9–10 der Spezifikation).
///
/// Geprüft werden die harten Layout-Regeln auf der kleinsten und größten
/// Zielauflösung (1280×800 / 1920×1200), beide im Querformat – so läuft die
/// App auf den Tablets (Issue „Spielstand sicher speichern, …“, AP7):
///
/// - jedes interaktive Element sichtbar, an seiner Mitte treffbar, ≥ 48×48 dp
///   (Outfit-Kacheln als „Item-Kacheln“ sogar ≥ 64×64 dp – Entwurf Abschnitt 4)
/// - keine zwei interaktiven Elemente überlappen sich (paarweiser Rect-Check)
/// - kein `RenderFlex overflowed` / Layout-Fehler
/// - Layout-Regel des Entwurfs: Querformat Figur links / Panel rechts
/// - SafeArea: mit simulierten Status-/Navigationsleisten liegt kein
///   interaktives Element in den Systemstreifen
///
/// Dokumentierte Ausnahmen von den 48 dp: keine.
///
/// Der Screen wird über den echten Ablauf erreicht (Spielwelt →
/// Garderoben-Knopf); die Charakter-Aktionen (anziehen, ausziehen, gesperrte
/// Teile erklären) werden einmal komplett durchgespielt (AP3-Ziel).
void main() {
  /// Interaktive Elemente der Garderobe.
  Map<String, Finder> interaktiv() => {
    'Zurück zur Spielwelt': find.byKey(const Key('ankleide_zurueck_button')),
    'Kosmos Sprechblase': find.byKey(const Key('companion_sprechblase')),
    'Auswahl-Kachel Ohne': find.byKey(const Key('outfit_karte_ohne')),
    for (final teil in OutfitTeil.values)
      'Auswahl-Kachel ${teil.label}': find.byKey(
        Key('outfit_karte_${teil.id}'),
      ),
  };

  /// Die Kacheln sind Item-Kacheln des Entwurfs: mindestens 64×64 dp.
  const kachelMin = (AppTouch.ziehObjekt, AppTouch.ziehObjekt);

  void pruefen(WidgetTester tester) {
    final elemente = interaktiv();
    for (final eintrag in elemente.entries) {
      final (minB, minH) = eintrag.key.startsWith('Auswahl-Kachel')
          ? kachelMin
          : (AppTouch.min, AppTouch.min);
      pruefeInteraktiv(
        tester,
        finder: eintrag.value,
        name: eintrag.key,
        minBreite: minB,
        minHoehe: minH,
      );
    }
    pruefeKeineUeberlappung(tester, interaktiv: elemente);
  }

  /// SafeArea: Kein interaktives Element darf in den simulierten System-
  /// streifen (Statusleiste oben, Navigationsleiste unten) liegen.
  void pruefeSafeArea(WidgetTester tester) {
    final logisch = tester.view.physicalSize / tester.view.devicePixelRatio;
    final padding = tester.view.padding;
    final streifen = <String, Rect>{
      'Statusleiste': Offset.zero & Size(logisch.width, padding.top),
      'Navigationsleiste':
          Offset(0, logisch.height - padding.bottom) &
          Size(logisch.width, padding.bottom),
    };
    for (final eintrag in interaktiv().entries) {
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

  for (final variant in zielAufloesungen) {
    testWidgets('Garderobe: Bedienbarkeit & Layout — ${variant.name}', (
      tester,
    ) async {
      final waechter = LayoutWaechter();
      alsAufloesung(tester, variant.groesse);
      await garderobeOeffnen(tester);

      // Ohne Fortschritt sind alle drei Teile da und gesperrt (AK29).
      for (final teil in OutfitTeil.values) {
        expect(
          find.byKey(Key('outfit_gesperrt_${teil.id}')),
          findsOneWidget,
          reason: '${teil.label} zeigt seine Bedingung als Piktogramm.',
        );
      }
      expect(
        find.text('Level 2'),
        findsOneWidget,
        reason: 'Der Hut nennt seine Bedingung: Rakete plus Level-Zahl.',
      );

      pruefen(tester);

      // Layout-Regel des Entwurfs: Querformat Figur links, Panel rechts.
      final figur = globaleBox(
        tester,
        find.byKey(const Key('ankleide_vorschau')),
      );
      final panel = globaleBox(
        tester,
        find.byKey(const Key('outfit_karte_hut')),
      );
      expect(
        figur.right,
        lessThanOrEqualTo(panel.left + 0.5),
        reason: 'Querformat: die Figur steht links vom Panel.',
      );
      waechter.pruefen();
    });
  }

  // Kosmo-Sprechblase auf voller Breite (UI-Überholung 2, Teil 2 – AP3,
  // Kriterium 13): In der Garderobe steht nichts rechts neben Kosmo – die
  // Blase füllt die Breite bis zum Rand, auch wenn Kosmo einen Tipp sagt.
  group('Kosmo-Sprechblase auf voller Breite (AP3, AK13)', () {
    for (final variant in zielAufloesungen) {
      testWidgets(
        'Garderobe: Die Blase füllt die Breite von Kosmo bis zum Rand, auch beim Tipp zu einem gesperrten Teil — ${variant.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          alsAufloesung(tester, variant.groesse);
          await garderobeOeffnen(tester);

          pruefeKosmoLeiste(
            tester,
            text: KosmoTexte.ankleide,
            randRechts: variant.groesse.width - AppSpacing.s16,
          );
          // Ein längerer Tipp (gesperrtes Teil): gleiche Leiste, Umbrüche nur
          // an Wortgrenzen.
          await tester.tap(find.byKey(const Key('outfit_karte_kappe')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(find.text(KosmoTexte.outfitGesperrt), findsOneWidget);
          pruefeKosmoLeiste(
            tester,
            text: KosmoTexte.outfitGesperrt,
            randRechts: variant.groesse.width - AppSpacing.s16,
          );
          pruefen(tester);
          waechter.pruefen();
        },
      );
    }
  });

  // Reihe „Kopf“ und Aufbau nach Entwurf `10_ankleide_*` (UI-Überholung 2,
  // Teil 2 – AP7): „Ohne“, „Zauberhut“, „Kappe“ und „Sternbrille“ stehen als
  // Kacheln in einer Karte direkt rechts neben
  // (Querformat) der Vorschau; zwischen Kopfzeile, Vorschau, Reihe und
  // Kosmo-Leiste liegen 12 dp – kein Leerraum mehr zwischen Vorschau und
  // Liste. Das Kleiderbügel-Feld der Kopfzeile ist entfernt.
  group('Reihe „Kopf“ und Abstände (AP7, Kriterien 10 und 12)', () {
    for (final variant in zielAufloesungen) {
      testWidgets(
        'Garderobe: Kopf-Reihe mit „Ohne“ direkt an der Vorschau, 12 dp zwischen den Blöcken, kein Kleiderbügel — ${variant.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          alsAufloesung(tester, variant.groesse);
          await garderobeOeffnen(tester, xp: 200, sterne: 12); // alles frei.

          // Die Auswahl der Reihe „Kopf“ wie im Entwurf – genau „Ohne“ ist aktiv.
          const reihe = ['ohne', 'hut', 'kappe', 'brille'];
          for (final schluessel in reihe) {
            expect(
              find.byKey(Key('outfit_karte_$schluessel')),
              findsOneWidget,
              reason: 'Die Kopf-Reihe zeigt „$schluessel“.',
            );
          }
          expect(find.text('Ohne'), findsOneWidget);
          expect(find.text('Zauberhut'), findsOneWidget);
          expect(find.text('Kappe'), findsOneWidget);
          expect(find.text('Sternbrille'), findsOneWidget);
          expect(
            find.byKey(const Key('outfit_angelegt_ohne')),
            findsOneWidget,
            reason: 'Ohne Kopf-Teil ist „Ohne“ aktiv.',
          );
          for (final schluessel in const ['hut', 'kappe', 'brille']) {
            expect(
              find.byKey(Key('outfit_angelegt_$schluessel')),
              findsNothing,
              reason: 'Genau eine Auswahl ist aktiv (Kriterium 10).',
            );
          }

          // Kein funktionsloses Kleiderbügel-Feld mehr in der Kopfzeile.
          expect(
            symbol(Symbol.kleidung),
            findsNothing,
            reason: 'Das Kleiderbügel-Feld ist entfernt (Kriterium 12).',
          );
          expect(
            find.text('Deine Garderobe'),
            findsOneWidget,
            reason: 'Der Titel bleibt in der Kopfzeile.',
          );

          // Kacheln: alle gleich breit, ≥ 64 dp, in einer Reihe (vier
          // Spalten) oder in zwei Spalten – je nach Breite der Karte.
          final kacheln = [
            for (final schluessel in reihe)
              tester.getRect(find.byKey(Key('outfit_karte_$schluessel'))),
          ];
          final breiten = kacheln.map((r) => r.width).toSet();
          expect(
            breiten.length,
            1,
            reason: 'Alle Kacheln sind gleich breit: $kacheln',
          );
          final spalten = kacheln.map((r) => r.left).toSet().length;
          expect(
            spalten,
            anyOf(4, 2),
            reason: 'Vier in einer Reihe oder zwei Spalten (Entwurf).',
          );
          final zeilen = kacheln.map((r) => r.top).toSet().length;
          expect(
            spalten * zeilen,
            4,
            reason: 'Vier Kacheln füllen das Raster ohne Lücke.',
          );
          // „Ohne“ steht vorne: links in der ersten Reihe.
          expect(kacheln.first.left, lessThanOrEqualTo(kacheln[1].left));

          // 12 dp zwischen den getrennten Blöcken (Kriterium 5, AP7).
          final zurueck = tester.getRect(
            find.byKey(const Key('ankleide_zurueck_button')),
          );
          final vorschau = tester.getRect(
            find.byKey(const Key('ankleide_figur_karte')),
          );
          final reiheKarte = tester.getRect(
            find.byKey(const Key('ankleide_auswahl_karte')),
          );
          final kosmo = tester.getRect(find.byKey(const Key('companion')));
          expect(
            vorschau.top - zurueck.bottom,
            closeTo(AppSpacing.s12, 0.5),
            reason: '12 dp zwischen Kopfzeile und Vorschau-Karte.',
          );
          expect(
            reiheKarte.left - vorschau.right,
            closeTo(AppSpacing.s12, 0.5),
            reason: 'Querformat: die Reihe steht rechts neben der Vorschau (12 dp).',
          );
          expect(
            reiheKarte.top,
            closeTo(vorschau.top, 0.5),
            reason: 'Beide Karten füllen die Höhe (unverändert).',
          );
          expect(
            kosmo.top - reiheKarte.bottom,
            greaterThanOrEqualTo(AppSpacing.s12 - 0.5),
            reason: 'Mindestens 12 dp zwischen der Karte und der Kosmo-Leiste.',
          );
          expect(
            kosmo.top - vorschau.bottom,
            greaterThanOrEqualTo(AppSpacing.s12 - 0.5),
            reason: 'Mindestens 12 dp zwischen der Vorschau-Karte und der Kosmo-Leiste.',
          );

          pruefen(tester);
          waechter.pruefen();
        },
      );
    }

    testWidgets(
      'Garderobe: Ein neues Kopf-Teil ersetzt das alte, „Ohne“ zieht alles ab — auch in der Reihen-Vorschau bleibt genau eine Auswahl aktiv',
      (tester) async {
        final waechter = LayoutWaechter();
        alsAufloesung(tester, const Size(1280, 800));
        await garderobeOeffnen(tester, xp: 200, sterne: 12); // alles frei.

        Set<String> aktiv() => {
          for (final schluessel in const ['ohne', 'hut', 'kappe', 'brille'])
            if (find
                .byKey(Key('outfit_angelegt_$schluessel'))
                .evaluate()
                .isNotEmpty)
              schluessel,
        };
        Set<OutfitTeil> vorschau() => tester
            .widget<CharacterView>(find.byKey(const Key('ankleide_vorschau')))
            .outfits;

        expect(aktiv(), {'ohne'}, reason: 'Am Anfang ist „Ohne“ aktiv.');
        await tester.tap(find.byKey(const Key('outfit_karte_hut')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(aktiv(), {'hut'});
        expect(vorschau(), {OutfitTeil.hut});
        pruefen(tester);

        await tester.tap(find.byKey(const Key('outfit_karte_kappe')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(aktiv(), {'kappe'}, reason: 'Die Kappe ersetzt den Zauberhut.');
        expect(vorschau(), {
          OutfitTeil.kappe,
        }, reason: 'Hut und Kappe sitzen nie gleichzeitig auf dem Kopf.');
        pruefen(tester);

        await tester.tap(find.byKey(const Key('outfit_karte_ohne')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(aktiv(), {'ohne'});
        expect(vorschau(), isEmpty);
        waechter.pruefen();
      },
    );
  });

  // SafeArea mit simulierten Systemleisten (Fire HD 10: Statusleiste oben,
  // Navigationsleiste unten) in der kleinsten Querformat-Auflösung – dem
  // knappesten Fall.
  for (final variant in zielAufloesungen.where(
    (v) => v.name == 'quer_1280x800',
  )) {
    testWidgets('Garderobe: SafeArea mit Systemleisten — ${variant.name}', (
      tester,
    ) async {
      final waechter = LayoutWaechter();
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

      await garderobeOeffnen(tester);
      pruefen(tester);
      pruefeSafeArea(tester);
      waechter.pruefen();
    });
  }

  // Aufbau der Garderobe im Querformat (Review zu AP10, Entwurf
  // `10_ankleide_quer`): Vorschau-Karte und Auswahl-Karte stehen gleich hoch
  // nebeneinander, mit 12 dp dazwischen; die Auswahl-Karte füllt die Höhe
  // bis zur Kosmo-Leiste; der Kopf-Ausschnitt jeder Kachel hat das feste Maß
  // `AppGarderobe.kopfVorschau`. (Die Hochformat-Teilung 2 : 3 aus demselben
  // Review ist mit den Hochformat-Prüfungen entfallen, Issue „Spielstand
  // sicher speichern, …“, AP7 – die App läuft fest im Querformat.)
  group('Garderobe im Querformat (Review zu AP10)', () {
    for (final variant in zielAufloesungen) {
      testWidgets(
        'Garderobe: Vorschau und Kopf-Reihe gleich hoch nebeneinander, 12 dp dazwischen, Kopf-Ausschnitt im festen Maß — ${variant.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          alsAufloesung(tester, variant.groesse);
          await garderobeOeffnen(tester, xp: 200, sterne: 12); // alles frei.

          final vorschau = tester.getRect(
            find.byKey(const Key('ankleide_figur_karte')),
          );
          final reihe = tester.getRect(
            find.byKey(const Key('ankleide_auswahl_karte')),
          );
          final kosmo = tester.getRect(find.byKey(const Key('companion')));
          expect(
            reihe.left - vorschau.right,
            closeTo(AppSpacing.s12, 0.5),
            reason: 'Querformat: 12 dp zwischen Vorschau-Karte und Kopf-Reihe.',
          );
          expect(
            kosmo.top - reihe.bottom,
            closeTo(AppSpacing.s12, 0.5),
            reason:
                'Die Auswahl-Karte füllt die Höhe bis zur Kosmo-Leiste '
                '(12 dp Luft) – kein Leerraum mehr darunter.',
          );
          expect(
            reihe.height,
            closeTo(vorschau.height, 0.5),
            reason:
                'Querformat (unverändert): Vorschau und Liste sind gleich '
                'hoch.',
          );

          // Kopf-Ausschnitt jeder Kachel: quadratisch, liegt vollständig in
          // seiner Kachel, im Querformat das feste Maß.
          for (final schluessel in const ['ohne', 'hut', 'kappe', 'brille']) {
            final kachel = tester.getRect(
              find.byKey(Key('outfit_karte_$schluessel')),
            );
            final ausschnitt = tester.getRect(
              find.byKey(Key('outfit_vorschau_$schluessel')),
            );
            expect(
              ausschnitt.width,
              closeTo(ausschnitt.height, 0.5),
              reason: 'Der Kopf-Ausschnitt „$schluessel“ ist quadratisch.',
            );
            expect(
              kachel.contains(ausschnitt.topLeft) &&
                  kachel.contains(ausschnitt.bottomRight),
              isTrue,
              reason:
                  'Der Kopf-Ausschnitt „$schluessel“ liegt vollständig in '
                  'seiner Kachel ($ausschnitt in $kachel).',
            );
            // Der Figuren-Maßstab im Ausschnitt folgt der Größe im festen
            // Verhältnis – der Ausschnitt zeigt bei jedem Maß Kopf und Teil.
            final figur = tester.getSize(
              find.descendant(
                of: find.byKey(Key('outfit_vorschau_$schluessel')),
                matching: find.byType(CharacterView),
              ),
            );
            expect(
              figur.width,
              closeTo(AppGarderobe.kopfMassstabFuer(ausschnitt.width), 0.5),
              reason:
                  'Die Figur im Kopf-Ausschnitt „$schluessel“ liegt im '
                  'festen Verhältnis zum Ausschnitt (Hut und Kopf füllen ihn).',
            );
            expect(
              ausschnitt.width,
              closeTo(AppGarderobe.kopfVorschau, 0.5),
              reason:
                  'Querformat (unverändert): Kopf-Ausschnitt im festen Maß '
                  '${AppGarderobe.kopfVorschau} dp.',
            );
          }

          // Bedienbar, keine Überlappung,
          // kein Overflow, und alle Kacheln vollständig im Bild.
          pruefen(tester);
          final bild = Offset.zero & variant.groesse;
          for (final schluessel in const ['ohne', 'hut', 'kappe', 'brille']) {
            final kachel = tester.getRect(
              find.byKey(Key('outfit_karte_$schluessel')),
            );
            expect(
              kachel.topLeft.dx >= 0 &&
                  kachel.topLeft.dy >= 0 &&
                  kachel.bottomRight.dx <= bild.width &&
                  kachel.bottomRight.dy <= bild.height,
              isTrue,
              reason:
                  'Die Kachel „$schluessel“ liegt vollständig im Bild '
                  '($kachel, Bild $bild).',
            );
          }
          waechter.pruefen();
        },
      );
    }
  });

  testWidgets(
    'Charakter-Aktionen: anziehen, ausziehen und gesperrte Teile erklären (AK29/AK30)',
    (tester) async {
      final waechter = LayoutWaechter();
      alsAufloesung(tester, const Size(1280, 800));
      await garderobeOeffnen(tester, xp: 100); // Level 2 → Hut frei.

      // Der Hut ist frei, Kappe und Brille bleiben gesperrt.
      expect(find.byKey(const Key('outfit_gesperrt_hut')), findsNothing);
      expect(find.byKey(const Key('outfit_gesperrt_kappe')), findsOneWidget);

      // Anlegen: sofort sichtbar in der großen Vorschau …
      await tester.tap(find.byKey(const Key('outfit_karte_hut')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('outfit_angelegt_hut')), findsOneWidget);
      expect(
        tester
            .widget<CharacterView>(find.byKey(const Key('ankleide_vorschau')))
            .outfits,
        contains(OutfitTeil.hut),
        reason: 'Die große Figur trägt den Hut sofort (AK30).',
      );
      pruefen(tester);

      // … zweiter Tipp zieht ihn wieder aus.
      await tester.tap(find.byKey(const Key('outfit_karte_hut')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('outfit_angelegt_hut')), findsNothing);

      // Gesperrtes Teil: freundlicher Tipp statt Kauf oder Vorwurf.
      await tester.tap(find.byKey(const Key('outfit_karte_kappe')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.text(KosmoTexte.outfitGesperrt), findsOneWidget);

      // Haus-Button zurück in die Spielwelt.
      await tester.tap(find.byKey(const Key('ankleide_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
      waechter.pruefen();
    },
  );
}
