import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/fortschritt/fortschritt_regeln.dart';
import 'package:muenzrakete/core/fortschritt/freischaltung_regeln.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/ort_fortschritt.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/area_tile.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/fortschritts_ring.dart';
import 'package:muenzrakete/ui/widgets/planeten_karte.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

/// Fortschritt je Welt und Ort (Issue „Sechs neue Welten …“, AP4, R1) sowie
/// Welt-Katalog, Freischaltung und gesperrte Planeten (AP5, R2).
void main() {
  group('FortschrittRegeln (AP4)', () {
    test('leitet geschaffte Orte (0/3 bis 3/3) und Abschluss aus dem Stand ab', () async {
      final stand = GameState(persistenz: null);

      expect(
        FortschrittRegeln.geschaffteOrte(stand, WeltId.welt1, Welt1Orte.alle),
        0,
        reason: 'Ohne gespielten Ort sind 0 von 3 Orten geschafft.',
      );
      expect(
        FortschrittRegeln.weltAnteil(stand, WeltId.welt1, Welt1Orte.alle),
        0.0,
      );
      expect(
        FortschrittRegeln.weltAbgeschlossen(stand, WeltId.welt1, Welt1Orte.alle),
        isFalse,
      );

      await stand.ortGeschafft(WeltId.welt1, Welt1Orte.geldstadt, sterne: 2);
      expect(
        FortschrittRegeln.geschaffteOrte(stand, WeltId.welt1, Welt1Orte.alle),
        1,
      );

      await stand.ortGeschafft(WeltId.welt1, Welt1Orte.einkaufsladen, sterne: 3);
      expect(
        FortschrittRegeln.geschaffteOrte(stand, WeltId.welt1, Welt1Orte.alle),
        2,
      );
      expect(
        FortschrittRegeln.weltAbgeschlossen(stand, WeltId.welt1, Welt1Orte.alle),
        isFalse,
      );

      await stand.ortGeschafft(WeltId.welt1, Welt1Orte.bank, sterne: 1);
      expect(
        FortschrittRegeln.geschaffteOrte(stand, WeltId.welt1, Welt1Orte.alle),
        3,
      );
      expect(
        FortschrittRegeln.weltAnteil(stand, WeltId.welt1, Welt1Orte.alle),
        1.0,
      );
      expect(
        FortschrittRegeln.weltAbgeschlossen(stand, WeltId.welt1, Welt1Orte.alle),
        isTrue,
        reason: 'Mit allen drei Orten ist Welt 1 abgeschlossen.',
      );
    });

    test('liefert bei fehlendem Spielstand 0 und offenen Ort', () {
      expect(
        FortschrittRegeln.geschaffteOrte(null, WeltId.welt1, Welt1Orte.alle),
        0,
      );
      expect(
        FortschrittRegeln.fuerOrt(null, WeltId.welt1, Welt1Orte.geldstadt),
        OrtFortschritt.nichts,
      );
    });
  });

  group('FortschrittsRing Widget (AP4)', () {
    for (final anzahl in [0, 1, 2, 3]) {
      testWidgets('FortschrittsRing zeigt $anzahl/3 ohne Text', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: FortschrittsRing(
                  geschafft: anzahl,
                  gesamt: 3,
                  farbe: AppColors.planetWelt1,
                  child: const SymbolBild(Symbol.rakete, groesse: 24),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        expect(
          find.bySemanticsLabel('$anzahl von 3 Orten geschafft'),
          findsOneWidget,
          reason: 'Der Fortschrittsring meldet $anzahl von 3 Orten.',
        );
        expect(
          find.byType(Text),
          findsNothing,
          reason: 'Der Fortschrittsring funktioniert ohne Lesen.',
        );
      });
    }

    testWidgets(
      'FortschrittsRing füllt sich standardmäßig von 0 auf, ohne Füll-Animation steht er vom ersten Frame an beim Ziel',
      (tester) async {
        Future<CircularProgressIndicator> bauen({
          required bool fuellenAnimieren,
        }) async {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Center(
                  child: FortschrittsRing(
                    // Eigener Schlüssel je Variante: Der zweite Bau ist ein
                    // frischer Ring (wie in der Feier), keine Fortsetzung
                    // der 600-ms-Füllung des ersten.
                    key: ValueKey(fuellenAnimieren),
                    geschafft: 3,
                    farbe: AppColors.planetWunschmond,
                    fuellenAnimieren: fuellenAnimieren,
                    child: const SizedBox(),
                  ),
                ),
              ),
            ),
          );
          // Nur der Frame des Erscheinens, ohne Zeitverlauf.
          await tester.pump();
          return tester.widget<CircularProgressIndicator>(
            find.byType(CircularProgressIndicator),
          );
        }

        final fuellend = await bauen(fuellenAnimieren: true);
        expect(
          fuellend.value,
          0.0,
          reason: 'Standard: Der Ring startet leer und füllt sich in 600 ms.',
        );
        expect(
          fuellend.color,
          AppColors.planetWunschmond,
          reason: 'Die Farbe kommt aus der Planetenfarbe.',
        );

        final sofort = await bauen(fuellenAnimieren: false);
        expect(
          sofort.value,
          1.0,
          reason: 'Ohne Füll-Animation (Feier, AK3): Der Ring ist schon im '
              'ersten Frame geschlossen.',
        );
        expect(
          sofort.color,
          AppColors.planetWunschmond,
          reason: 'Auch der sofort geschlossene Ring trägt die Planetenfarbe.',
        );
      },
    );
  });

  group('Welt-Katalog und Freischaltung (AP5)', () {
    test('sieben Welten stehen in fester Reihenfolge, die bisherige zuerst (AK1)', () {
      // AK1: bisherige Welt, Wunschmond, Brauchwas, Schnäppchen-Stern,
      // Fleißstern, Zinsinsel, Herzstern.
      expect(
        WeltKatalog.welten.map((welt) => welt.id),
        WeltId.values,
        reason: 'Der Katalog führt die Welten in der Reihenfolge von WeltId.',
      );
      expect(
        WeltKatalog.welten.map((welt) => welt.name),
        [
          'MünzRakete',
          'Wunschmond',
          'Brauchwas',
          'Schnäppchen-Stern',
          'Fleißstern',
          'Zinsinsel',
          'Herzstern',
        ],
        reason: 'Die Planeten stehen in der Reihenfolge des Issues.',
      );
      expect(
        WeltKatalog.welt(WeltId.welt1).orte.map((ort) => ort.id),
        Welt1Orte.alle,
        reason: 'Die bisherige Welt bleibt die erste mit ihren drei Orten.',
      );
      final ids = <String>{};
      for (final welt in WeltKatalog.welten) {
        expect(
          welt.orte,
          hasLength(3),
          reason: '${welt.name} hat drei Orte (R2).',
        );
        expect(welt.auf, isNotEmpty, reason: '${welt.name}: Sagbar mit „auf“.');
        for (final ort in welt.orte) {
          expect(ids.add(ort.id), isTrue, reason: 'Orts-ID ${ort.id} ist einzig.');
        }
      }
      expect(
        WeltKatalog.orte(WeltId.wunschmond),
        ['eisdiele', 'sparschweinRennen', 'wunschliste'],
        reason: 'Die Orte des Wunschmonds folgen dem Issue.',
      );
    });

    test('nächste Welt schaltet frei, sobald alle drei Orte geschafft sind (AK2)', () async {
      final stand = GameState(persistenz: null);
      expect(
        FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.welt1),
        isTrue,
        reason: 'Die bisherige Welt ist immer frei.',
      );
      for (final welt in WeltId.values.skip(1)) {
        expect(
          FreischaltungsRegeln.istFreigeschaltet(stand, welt),
          isFalse,
          reason: '${welt.name} ist ohne geschaffte Orte gesperrt.',
        );
      }
      expect(
        FreischaltungsRegeln.aktuelleWelt(stand),
        WeltId.welt1,
        reason: 'Gestartet wird in der ersten Welt.',
      );

      await stand.ortGeschafft(WeltId.welt1, Welt1Orte.geldstadt, sterne: 1);
      await stand.ortGeschafft(WeltId.welt1, Welt1Orte.einkaufsladen, sterne: 3);
      expect(
        FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.wunschmond),
        isFalse,
        reason: 'Zwei von drei Orten reichen noch nicht.',
      );

      await stand.ortGeschafft(WeltId.welt1, Welt1Orte.bank, sterne: 1);
      expect(
        FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.wunschmond),
        isTrue,
        reason: 'Der dritte Ort schaltet den Wunschmond frei.',
      );
      expect(
        FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.brauchwas),
        isFalse,
        reason: 'Brauchwas bleibt gesperrt, bis der Wunschmond geschafft ist.',
      );
      expect(
        FreischaltungsRegeln.aktuelleWelt(stand),
        WeltId.wunschmond,
        reason: 'Weiter geht es auf dem Wunschmond.',
      );

      for (final ort in WeltKatalog.orte(WeltId.wunschmond)) {
        await stand.ortGeschafft(WeltId.wunschmond, ort, sterne: 2);
      }
      expect(
        FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.brauchwas),
        isTrue,
        reason: 'Drei Orte auf dem Wunschmond schalten Brauchwas frei.',
      );
      expect(
        FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.schnaepchenStern),
        isFalse,
        reason: 'Die Reihenfolge bleibt fest: nicht zwei Welten auf einmal.',
      );

      // Die Freigabe steht nur im Fortschritt – nach dem Neustart (Laden aus
      // der Datei) kommt sie aus dem Spielstand zurück.
      final geladen = GameState.ausJson(stand.toJson());
      expect(
        FreischaltungsRegeln.istFreigeschaltet(geladen, WeltId.brauchwas),
        isTrue,
        reason: 'Die Freischaltung überlebt den Neustart.',
      );
      expect(
        FreischaltungsRegeln.istFreigeschaltet(geladen, WeltId.schnaepchenStern),
        isFalse,
      );
    });

    test('Gesperrt-Hinweis nennt kindgerecht, was noch fehlt (AK3, A5)', () async {
      final stand = GameState(persistenz: null);
      expect(
        FreischaltungsRegeln.gesperrtGrund(stand, WeltId.welt1),
        isNull,
        reason: 'Die freie Welt hat keinen Sperr-Grund.',
      );

      final grund = FreischaltungsRegeln.gesperrtGrund(stand, WeltId.herzstern)!;
      expect(grund.offeneOrte, 3);
      expect(grund.aktuelleWelt.id, WeltId.welt1);
      expect(
        KosmoTexte.weltGesperrt(grund),
        'Herzstern ist noch geschlossen. Hier musst du noch 3 Orte schaffen.',
        reason: 'Am Anfang fehlen alle drei Orte der bisherigen Welt.',
      );

      await stand.ortGeschafft(WeltId.welt1, Welt1Orte.geldstadt, sterne: 2);
      await stand.ortGeschafft(WeltId.welt1, Welt1Orte.bank, sterne: 2);
      expect(
        KosmoTexte.weltGesperrt(
          FreischaltungsRegeln.gesperrtGrund(stand, WeltId.wunschmond)!,
        ),
        'Wunschmond ist noch geschlossen. Hier musst du noch einen Ort schaffen.',
        reason: 'Bei einem fehlenden Ort steht „einen Ort“ (A5).',
      );

      await stand.ortGeschafft(WeltId.welt1, Welt1Orte.einkaufsladen, sterne: 3);
      await stand.ortGeschafft(WeltId.wunschmond, 'eisdiele', sterne: 3);
      expect(
        KosmoTexte.weltGesperrt(
          FreischaltungsRegeln.gesperrtGrund(stand, WeltId.brauchwas)!,
        ),
        'Brauchwas ist noch geschlossen. Auf dem Wunschmond musst du noch 2 '
        'Orte schaffen.',
        reason: 'Es fehlen die Orte der Welt, an der das Kind gerade ist.',
      );
      expect(
        KosmoTexte.weltGesperrt(
          FreischaltungsRegeln.gesperrtGrund(stand, WeltId.zinsinsel)!,
        ),
        'Zinsinsel ist noch geschlossen. Auf dem Wunschmond musst du noch 2 '
        'Orte schaffen.',
        reason: 'Auch weiter hinten genannt Kosmo den nächsten Schritt.',
      );
    });

    test('Welt-Intros: jede neue Welt hat ihren eigenen Kosmo-Satz', () {
      expect(KosmoTexte.weltIntro(WeltId.welt1), KosmoTexte.welt);
      for (final welt in WeltId.values.skip(1)) {
        final intro = KosmoTexte.weltIntro(welt);
        expect(
          intro,
          startsWith('Willkommen '),
          reason: '${welt.name}: Kosmo stellt die Welt vor.',
        );
        expect(
          intro,
          contains(WeltKatalog.welt(welt).name),
          reason: '${welt.name}: Der Satz nennt die Welt.',
        );
      }
    });
  });

  group('PlanetenKarte gesperrt (AP5, AK3)', () {
    Future<void> baue(WidgetTester tester, {required bool gesperrt}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: PlanetenKarte(
                key: const Key('planet_test'),
                welt: WeltId.wunschmond,
                geschafft: 0,
                gesperrt: gesperrt,
                gesperrtHinweis: gesperrt ? 'Noch nicht frei.' : null,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Finder symbol(Symbol symbol) => find.byWidgetPredicate(
      (w) => w is SymbolBild && w.symbol == symbol,
    );

    testWidgets('gesperrter Planet zeigt Schloss statt Rakete, abgedunkelt und ohne Text', (
      tester,
    ) async {
      await baue(tester, gesperrt: true);
      final planet = find.byKey(const Key('planet_test'));

      expect(
        find.descendant(of: planet, matching: symbol(Symbol.schloss)),
        findsOneWidget,
        reason: 'AK3: Das Schloss macht die Sperre ohne Lesen erkennbar.',
      );
      expect(
        find.descendant(of: planet, matching: symbol(Symbol.rakete)),
        findsNothing,
        reason: 'Die Rakete steht nur auf freien Planeten.',
      );
      final abgedunkelt = tester.widget<Opacity>(
        find.descendant(of: planet, matching: find.byType(Opacity)),
      );
      expect(
        abgedunkelt.opacity,
        PlanetenKarte.gesperrtOpazitaet,
        reason: 'AK3: Gesperrte Planeten sind auf 55 % abgedunkelt.',
      );
      expect(
        tester.getSize(planet).width,
        greaterThanOrEqualTo(AppTouch.min),
        reason: 'Auch gesperrt bleibt der Planet antippbar (≥ 48 dp).',
      );
      expect(
        find.bySemanticsLabel(RegExp('Wunschmond: gesperrt. Noch nicht frei.')),
        findsOneWidget,
        reason: 'Die Barrierefreiheit nennt die Sperre und den Hinweis.',
      );
      expect(
        find.descendant(of: planet, matching: find.byType(Text)),
        findsNothing,
        reason: 'Der Hinweis steht nicht auf dem Planeten – Kosmo sagt ihn.',
      );
    });

    testWidgets('freier Planet zeigt die Rakete in voller Farbe und kein Schloss', (
      tester,
    ) async {
      await baue(tester, gesperrt: false);
      final planet = find.byKey(const Key('planet_test'));

      expect(
        find.descendant(of: planet, matching: symbol(Symbol.rakete)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: planet, matching: symbol(Symbol.schloss)),
        findsNothing,
        reason: 'Ein freier Planet trägt kein Schloss.',
      );
      expect(
        find.descendant(of: planet, matching: find.byType(Opacity)),
        findsNothing,
        reason: 'Ein freier Planet ist nicht abgedunkelt.',
      );
    });
  });

  group('AreaTile Fortschritt (AP4)', () {
    testWidgets('offener Ort zeigt kein Häkchen und keine Sterne', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 300,
              height: 200,
              child: AreaTile(
                name: 'Geldstadt',
                piktogramm: const SymbolBild(Symbol.kiste, groesse: 48),
                akzentfarbe: AppColors.blau,
                fortschritt: OrtFortschritt.nichts,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(find.byKey(const Key('ort_haken')), findsNothing);
      expect(find.byKey(const Key('ort_sterne')), findsNothing);
    });

    testWidgets('geschaffter Ort zeigt Häkchen und erreichte Sterne (2 von 3)', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 300,
              height: 200,
              child: AreaTile(
                name: 'Geldstadt',
                piktogramm: const SymbolBild(Symbol.kiste, groesse: 48),
                akzentfarbe: AppColors.blau,
                fortschritt: const OrtFortschritt(geschafft: true, sterne: 2),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(
        find.byKey(const Key('ort_haken')),
        findsOneWidget,
        reason: 'Geschaffter Ort zeigt ein Häkchen.',
      );
      expect(find.byKey(const Key('ort_stern_voll_0')), findsOneWidget);
      expect(find.byKey(const Key('ort_stern_voll_1')), findsOneWidget);
      expect(find.byKey(const Key('ort_stern_leer_2')), findsOneWidget);
    });
  });

  testWidgets(
    'Übersicht zeigt Fortschrittsring und Ort-Häkchen und überlebt Neustart (AP4)',
    (tester) async {
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz);
      await stand.charakterErstellen(const Character());
      await stand.alterSetzen(7);
      await stand.ortGeschafft(WeltId.welt1, Welt1Orte.geldstadt, sterne: 2);
      await stand.ortGeschafft(
        WeltId.welt1,
        Welt1Orte.einkaufsladen,
        sterne: 3,
      );

      // Erster Start mit gespeichertem Fortschritt.
      await tester.pumpWidget(
        MuenzRaketeApp(
          sound: FakeSoundService(),
          sprache: FakeSpeechService(),
          persistenz: persistenz,
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(
        find.byKey(const Key('fortschritts_ring_welt1')),
        findsOneWidget,
        reason: 'Welt 1 zeigt ihren Fortschrittsring in der Übersicht.',
      );
      expect(
        find.bySemanticsLabel('2 von 3 Orten geschafft'),
        findsOneWidget,
        reason: 'Zwei von drei Orten in Welt 1 sind geschafft.',
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('ort_karte_geldstadt')),
          matching: find.byKey(const Key('ort_haken')),
        ),
        findsOneWidget,
        reason: 'Geldstadt zeigt ein Häkchen.',
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('ort_karte_geldstadt')),
          matching: find.byKey(const Key('ort_stern_voll_1')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('ort_karte_geldstadt')),
          matching: find.byKey(const Key('ort_stern_leer_2')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('ort_karte_einkaufsladen')),
          matching: find.byKey(const Key('ort_stern_voll_2')),
        ),
        findsOneWidget,
        reason: 'Einkaufsladen zeigt alle 3 erreichten Sterne.',
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('ort_karte_bank')),
          matching: find.byKey(const Key('ort_haken')),
        ),
        findsNothing,
        reason: 'Die noch offene Bank zeigt kein Häkchen.',
      );

      // Neustart der App mit derselben Persistenz.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        MuenzRaketeApp(
          sound: FakeSoundService(),
          sprache: FakeSpeechService(),
          persistenz: persistenz,
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(
        find.bySemanticsLabel('2 von 3 Orten geschafft'),
        findsOneWidget,
        reason: 'Der Fortschrittsring überlebt den Neustart.',
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('ort_karte_geldstadt')),
          matching: find.byKey(const Key('ort_haken')),
        ),
        findsOneWidget,
        reason: 'Das Häkchen an der Geldstadt überlebt den Neustart.',
      );
    },
  );
}
