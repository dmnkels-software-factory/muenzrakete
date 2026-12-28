import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';

import '../helfer/layout_check.dart' show setzePruefViewport, tabletQuerKleinMitInsets;
import '../helfer/pruefgroessen.dart';
import '../helfer/spielstand_0_2_0.dart';

/// Abnahme AP2 des Blockers „Beim Level-Aufstieg liegt ‚Weiter!‘ außerhalb des
/// Bildes, das Kind hängt fest“ (#106), AK5: Ein Spielstand im Format 0.2.0
/// mit ausstehendem Level-Aufstieg kommt nach dem Update weiter – die Feier
/// erscheint vollständig, ist per „Weiter!“ oder Tipp beendbar, das Spiel ist
/// spielbar, und nach einem Neustart erscheint die Feier nicht erneut.
void main() {
  const pixel7ProQuer = Pruefgroesse(
    name: 'quer_891x411',
    groesse: Size(891, 411),
    insets: EdgeInsets.only(top: 24, bottom: 24),
  );
  final feier = find.byKey(const Key('levelup_feier'));

  for (final groesse in [pixel7ProQuer, tabletQuerKleinMitInsets]) {
    for (final perTipp in [false, true]) {
      testWidgets('AK5: Spielstand 0.2.0 auf ${groesse.name}, Feier per '
          '${perTipp ? 'Tipp neben die Karte' : '„Weiter!“'} beendet, '
          'Geldstadt spielbar, nach dem Neustart keine Feier', (tester) async {
        setzePruefViewport(tester, groesse);
        final persistenz = InMemoryPersistence();
        await persistenz.save(spielstand020());

        Future<void> starten(int sitzung) async {
          await tester.pumpWidget(
            MuenzRaketeApp(
              sound: FakeSoundService(),
              sprache: FakeSpeechService(),
              persistenz: persistenz,
              sitzung: sitzung,
            ),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
        }

        await starten(0);
        expect(feier, findsOneWidget);
        expect(find.text('Level $spielstand020Level!'), findsOneWidget);
        final sichtbar = groesse.insets.deflateRect(
          Offset.zero & groesse.groesse,
        );
        for (final key in ['levelup_karte', 'levelup_titel', 'levelup_weiter']) {
          final rect = tester.getRect(find.byKey(Key(key)));
          expect(
            sichtbar.inflate(0.5).expandToInclude(rect),
            sichtbar.inflate(0.5),
            reason: '$key liegt vollständig im sichtbaren Bereich.',
          );
        }

        if (perTipp) {
          await tester.tapAt(sichtbar.topLeft + const Offset(12, 12));
        } else {
          await tester.tap(find.byKey(const Key('levelup_weiter')));
        }
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(feier, findsNothing);
        final gespeichert = (await persistenz.load())!;
        expect(gespeichert['levelAufstiegAusstehend'], isFalse);
        expect(gespeichert['xp'], spielstand020Xp);

        await starten(1);
        expect(feier, findsNothing, reason: 'Die Feier kommt nicht wieder.');
        await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(
          find.byKey(const Key('spiel_karte_geldstadt_sortieren')),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('spiel_screen_geldstadt_sortieren')),
          findsOneWidget,
        );
      });
    }
  }
}
