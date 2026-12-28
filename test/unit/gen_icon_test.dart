import 'package:flutter_test/flutter_test.dart';

import '../../tools/gen_icon.dart'
    show ueberschreibenErwuenscht, ueberschreibenFlag, waechterMeldung;

/// Wächter des ersetzten Icon-Generators `tools/gen_icon.dart` (Issue „Neue
/// Bilder übernehmen“, AP1 – App-Symbol mit Weltraum-Hintergrund übernehmen):
/// Die App-Icon-Dateien unter `android/app/src/main/res/mipmap-*/` sind vom
/// Owner freigegeben (K1, K13). Der frühere Generator zeichnet nur das alte
/// Motiv – ein Lauf ohne ausdrückliches Flag darf deshalb nichts schreiben,
/// sonst würde er die freigegebenen Symbole überschreiben. `main()` selbst
/// wird hier nicht aufgerufen (er setzt den Prozess-Endecode); geprüft sind
/// die Entscheidung und die Meldung, die `main()` daraus trifft.
void main() {
  group('Wächter des ersetzten Icon-Generators (K1, K13)', () {
    test('Ohne Argumente wird die Ausgabe abgelehnt', () {
      expect(
        ueberschreibenErwuenscht(const []),
        isFalse,
        reason:
            'Ein bloßer Lauf darf die freigegebenen Symbole nicht '
            'überschreiben (K1: alle zehn Dateien bleiben, wie freigegeben).',
      );
    });

    test('Andere Argumente erlauben die Ausgabe nicht', () {
      expect(
        ueberschreibenErwuenscht(const ['--force', '-y', '--update', '--help']),
        isFalse,
        reason:
            'Kein anderes Flag schaltet den Wächter aus – nur das '
            'ausdrückliche Überschreiben-Flag.',
      );
    });

    test('Nur das ausdrückliche Flag erlaubt die Ausgabe', () {
      expect(
        ueberschreibenErwuenscht(const [ueberschreibenFlag]),
        isTrue,
        reason:
            'Wer das frühere Symbol wirklich schreiben will, sagt das '
            'mit dem Flag.',
      );
      expect(
        ueberschreibenErwuenscht(const ['--misc', ueberschreibenFlag]),
        isTrue,
        reason: 'Das Flag zählt auch neben anderen Argumenten.',
      );
    });

    test(
      'Die Ablehnung nennt das Flag, den Grund und die geschützten Dateien',
      () {
        final meldung = waechterMeldung();

        expect(
          meldung,
          contains(ueberschreibenFlag),
          reason:
              'Wer abgelehnt wird, erfährt, wie der ausdrückliche Lauf heißt.',
        );
        expect(
          meldung,
          contains('android/app/src/main/res/mipmap-'),
          reason: 'Die Meldung sagt, welche Dateien geschützt werden.',
        );
        expect(
          meldung,
          contains('tools/gen_icon_vordergrund.dart'),
          reason:
              'Sie verweist auf das Werkzeug, das die kleineren Vordergründe '
              'der freigegebenen Bilder ableitet.',
        );
      },
    );
  });
}
