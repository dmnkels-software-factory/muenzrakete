import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/fortschritts_ring.dart';
import 'package:muenzrakete/ui/widgets/planeten_karte.dart';

/// Markierung des gewählten Planeten (Issue „Planeten ohne sichtbare Namen,
/// Auswahl kaum erkennbar“, AP1, AK1): Der gewählte Planet trägt einen
/// 72-dp-Fortschrittsring mit 4-dp-Rahmen in [AppColors.primaerHell], die
/// nicht gewählten bleiben beim 64-dp-Ring ohne Rahmen. Gemessen wird die
/// tatsächlich gelegte Größe – nicht nur der Parameter –, denn Rahmen und
/// Innenabstand drücken den Ring, wenn die Karte zu klein ist.
void main() {
  /// Baut die Karten wie die Leiste des Screens: 80 dp hoch (Höhe der Karte
  /// des gewählten Planeten), jede Karte so breit wie ihr Inhalt.
  Future<void> reihe(WidgetTester tester, List<Widget> karten) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              height: PlanetenKarte.kartenGroesseGewaehlt,
              child: Row(mainAxisSize: MainAxisSize.min, children: karten),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  PlanetenKarte karte(
    WeltId welt, {
    bool ausgewaehlt = false,
    bool gesperrt = false,
    double massstab = 1,
  }) => PlanetenKarte(
    key: Key('planet_${welt.name}'),
    welt: welt,
    geschafft: 0,
    ausgewaehlt: ausgewaehlt,
    gesperrt: gesperrt,
    gesperrtHinweis: gesperrt ? 'Noch nicht frei.' : null,
    massstab: massstab,
  );

  Finder ring(WeltId welt) => find.byKey(Key('fortschritts_ring_${welt.name}'));

  /// Die äußerste Fläche der Karte: trägt beim gewählten Planeten den Rahmen.
  Finder flaeche(WeltId welt) => find.descendant(
    of: find.byKey(Key('planet_${welt.name}')),
    matching: find.byType(DecoratedBox),
  ).first;

  BoxDecoration dekoration(WidgetTester tester, WeltId welt) =>
      tester.widget<DecoratedBox>(flaeche(welt)).decoration as BoxDecoration;

  testWidgets(
    'Der gewählte Planet hat einen 72-dp-Fortschrittsring mit 4-dp-Rahmen in primaerHell (AK1)',
    (tester) async {
      await reihe(tester, [karte(WeltId.welt1, ausgewaehlt: true)]);

      // Der Parameter und die gelegte Größe stimmen überein: Der Ring wird
      // nicht von Rahmen oder Innenabstand zusammengedrückt.
      expect(
        tester.widget<FortschrittsRing>(ring(WeltId.welt1)).groesse,
        AppPlanet.ringGroesseGewaehlt,
        reason: 'AK1: Der Ring des gewählten Planeten ist 72 dp (Parameter).',
      );
      expect(
        tester.getSize(ring(WeltId.welt1)),
        const Size(AppPlanet.ringGroesseGewaehlt, AppPlanet.ringGroesseGewaehlt),
        reason: 'AK1: Der Ring des gewählten Planeten ist tatsächlich 72 dp '
            'groß – nicht kleiner, weil Rahmen und Abstand ihn drücken.',
      );

      final rahmen = dekoration(tester, WeltId.welt1);
      expect(
        rahmen.shape,
        BoxShape.circle,
        reason: 'AK1: Der Rahmen ist rund wie der Planet.',
      );
      expect(
        rahmen.border?.top.width,
        AppPlanet.rahmenBreiteGewaehlt,
        reason: 'AK1: Der Rahmen ist 4 dp breit.',
      );
      expect(
        rahmen.border?.top.color,
        AppColors.primaerHell,
        reason: 'AK1: Der Rahmen ist AppColors.primaerHell.',
      );

      // Die Karte (Ring plus Rand) füllt die Höhe der Leiste: Der Rahmen liegt
      // außen um den Ring, nicht über ihm.
      final ringRect = tester.getRect(ring(WeltId.welt1));
      final kartenRect = tester.getRect(flaeche(WeltId.welt1));
      expect(
        tester.getSize(flaeche(WeltId.welt1)),
        const Size(
          PlanetenKarte.kartenGroesseGewaehlt,
          PlanetenKarte.kartenGroesseGewaehlt,
        ),
        reason: 'AK1: Die Karte des gewählten Planeten ist 80 × 80 dp '
            '(72-dp-Ring plus 4-dp-Rahmen rundum) – die Leiste bleibt 88 dp.',
      );
      expect(
        kartenRect.width - ringRect.width,
        closeTo(2 * AppPlanet.rahmenBreiteGewaehlt, 0.01),
        reason: 'AK1: Links und rechts des Rings steht je der 4-dp-Rahmen.',
      );
      expect(
        kartenRect.center,
        ringRect.center,
        reason: 'AK1: Der Ring sitzt mittig im Rahmen.',
      );
    },
  );

  testWidgets(
    'Nicht gewählte Planeten bleiben unverändert: 64-dp-Ring ohne Rahmen (AK1)',
    (tester) async {
      await reihe(tester, [
        karte(WeltId.welt1, ausgewaehlt: true),
        karte(WeltId.wunschmond),
      ]);

      expect(
        tester.widget<FortschrittsRing>(ring(WeltId.wunschmond)).groesse,
        AppPlanet.ringGroesse,
        reason: 'AK1: Nicht gewählte Ringe bleiben bei 64 dp (Parameter).',
      );
      expect(
        tester.getSize(ring(WeltId.wunschmond)),
        const Size(AppPlanet.ringGroesse, AppPlanet.ringGroesse),
        reason: 'AK1: Nicht gewählte Ringe sind tatsächlich 64 dp groß.',
      );
      expect(
        dekoration(tester, WeltId.wunschmond).border,
        isNull,
        reason: 'AK1: Nur der gewählte Planet trägt einen Rahmen.',
      );
      expect(
        tester.getSize(flaeche(WeltId.wunschmond)),
        const Size(PlanetenKarte.kartenGroesse, PlanetenKarte.kartenGroesse),
        reason: 'AK1: Die nicht gewählte Karte bleibt 72 × 72 dp '
            '(64-dp-Ring plus 4 dp Rand).',
      );
      // Beide Karten stehen in einer Linie, ihre Ringe mittig auf einer Höhe.
      expect(
        tester.getRect(ring(WeltId.welt1)).center.dy,
        closeTo(tester.getRect(ring(WeltId.wunschmond)).center.dy, 0.01),
        reason: 'AK1: Die gewählte Karte ist größer, bleibt aber in der Reihe.',
      );
    },
  );

  testWidgets(
    'Ein gesperrter Planet ist nie als gewählt markiert – kein Rahmen, 64-dp-Ring',
    (tester) async {
      await reihe(tester, [karte(WeltId.wunschmond, ausgewaehlt: true, gesperrt: true)]);

      expect(
        tester.getSize(ring(WeltId.wunschmond)),
        const Size(AppPlanet.ringGroesse, AppPlanet.ringGroesse),
        reason: 'AK1: Ein gesperrter Planet bleibt beim 64-dp-Ring.',
      );
      expect(
        dekoration(tester, WeltId.wunschmond).border,
        isNull,
        reason: 'AK1: Ein gesperrter Planet trägt keinen hellen Rahmen.',
      );
    },
  );

  testWidgets(
    'Mit dem Maßstab des kompakten Layouts schrumpfen Ring, Rahmen und Karte gleichmäßig '
    'und das Touch-Ziel bleibt mindestens 48 dp',
    (tester) async {
      const massstab = 0.75;
      const mindest = AppTouch.min / PlanetenKarte.kartenGroesse;
      await reihe(tester, [
        karte(WeltId.welt1, ausgewaehlt: true, massstab: massstab),
        karte(WeltId.wunschmond, massstab: massstab),
        karte(WeltId.brauchwas, ausgewaehlt: true, massstab: mindest),
      ]);

      expect(
        tester.getSize(ring(WeltId.welt1)).width,
        closeTo(AppPlanet.ringGroesseGewaehlt * massstab, 0.01),
        reason: 'AK1: Der gewählte Ring skaliert mit dem Maßstab (72 × 0,75).',
      );
      expect(
        dekoration(tester, WeltId.welt1).border?.top.width,
        closeTo(AppPlanet.rahmenBreiteGewaehlt * massstab, 0.01),
        reason: 'Der Rahmen skaliert mit – die Karte bleibt 80 dp × Maßstab '
            'und passt in die verkleinerte Leiste.',
      );
      expect(
        tester.getSize(flaeche(WeltId.welt1)).width,
        closeTo(PlanetenKarte.kartenGroesseGewaehlt * massstab, 0.01),
        reason: 'AK1: Die gewählte Karte ist 80 dp × Maßstab breit.',
      );
      expect(
        tester.getSize(flaeche(WeltId.wunschmond)).width,
        closeTo(PlanetenKarte.kartenGroesse * massstab, 0.01),
        reason: 'AK1: Die nicht gewählte Karte ist 72 dp × Maßstab breit.',
      );
      // Kleinster Maßstab der Spielwelt: Die Karte ist noch ein Touch-Ziel.
      expect(
        tester.getSize(flaeche(WeltId.brauchwas)).width,
        greaterThanOrEqualTo(AppTouch.min),
        reason: 'Auch im kleinsten Maßstab bleibt die Karte ≥ 48 dp.',
      );
    },
  );
}
