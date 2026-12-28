import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier;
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
import 'package:muenzrakete/ui/widgets/dialog_karte.dart';

import '../helfer/layout_check.dart';
import '../helfer/pruefgroessen.dart';
import 'sentry_kit.dart' show ohneKommentare;
import 'ui2t2_kit.dart' show fotografieren, ziehe;
import 'ui_kit.dart' show LayoutWaechter;

/// Abnahme zu UI-Überholung 2 – Teil 3, AP4 („Abnahme härten: Überlappungs-
/// Check erweitern, Phone-Quer-Größen absichern“).
///
/// Akzeptanzkriterium 10: „Der Überlappungs-Check der Abnahme erfasst nicht
/// bedienbare Elemente (Hinweis-Leiste, Rakete/Maske, Chips) gegen Kisten und
/// Dialog sowie Dialog-Überlauf (untere Dialog-Kante ≤ Screen-Höhe − unteres
/// Inset); eine Gegenprobe mit absichtlich überlappendem Layout und
/// überlaufendem Dialog schlägt an.“ [test]
///
/// Akzeptanzkriterium 11 (Prüfart auf [test] präzisiert): „Die drei
/// Phone-Quer-Größen 844×390, 926×428 und 736×414 dp mit Safe-Area-Insets sind
/// im Abnahme-Golden-Set – je eine Golden-Datei für „Münzen sortieren“ und den
/// Ergebnis-Dialog unter `test/ui/goldens/`, von den Strukturtests der Abnahme
/// als Pflichtabdeckung gefordert –, und der erweiterte Layout-Check läuft auf
/// den bestehenden Quer-Goldens (1280×800, 1920×1200) und den drei neuen
/// Phone-Quer-Größen ohne Befund.“ [test]
///
/// Der Check ist `test/helfer/layout_check.dart` (reine Geometrie-Funktionen
/// und der Baum-Check `pruefeErweiterteLayoutRegeln`). Diese Datei beweist
/// vier Dinge, jedes aus der Spezifikation abgeleitet:
///
/// 1. **Reine Gegenproben** – Geometrie der Owner-Screenshots (844×390 dp,
///    Insets 47/24/34) und aller sieben Prüfgrößen: Leiste über der unteren
///    Hälfte aller vier Kisten (Screenshot 3), Rakete über dem Rand der
///    5-ct-Kiste, Fortschritts-Chip und HUD-Chips über Kisten, XP-/Geld-Chips
///    im Dialog, Dialog bündig am Rand (Screenshot 1), Dialog mit
///    abgeschnittenen Knöpfen (Screenshot 2). Jeder Fall schlägt an; reine
///    Randberührung („Kisten-Raster endet oberhalb der Leiste“) nicht.
/// 2. **Gegenproben am Widget-Baum** – nachgebaute Bäume mit den Keys der App
///    (fixiertes Overlay, überlaufender Ergebnis-Dialog und generischer
///    `Dialog`, überlappende/ragende Chips im Dialog, Rakete halb hinter der
///    Karte oder in der Statusleiste, fehlende Maske) schlagen über
///    `pruefeErweiterteLayoutRegeln` an; dasselbe Layout regelgerecht aufgebaut
///    bleibt still (kein Fehlalarm).
/// 3. **Auf der echten App (`MuenzRaketeApp`)** – das Kind öffnet „Münzen
///    sortieren“ über Spielwelt und Geldstadt (Kind mit 8 Jahren: Set 1 mit
///    vier Kisten: 50 ct, 1 €, 5 €, 10 €), löst einen Fehler-Tipp aus und spielt beide Phasen bis
///    zum Ergebnis-Dialog „Geschafft!“ durch. Leiste, Rakete, Chip, Kopfzeile,
///    alle Kisten, Münzen, Fächer und Dialog-Teile stehen genau einmal im Baum
///    (sonst überspränge der Check sie und wäre grün, ohne zu prüfen), und auf
///    allen sieben Prüfgrößen bleibt der Check ohne Befund. Eine über die
///    echten Kisten gelegte Leiste (Screenshot 3) schlägt gegen jede echte
///    Kiste an, ein um 20 dp zu tief sitzender echter Dialog als Überlauf.
/// 4. **Golden-Set und Verdrahtung des erweiterten Checks (AK11)** – alle sechs
///    Phone-Quer-Goldens liegen in den exakten Pixelmaßen unter
///    `test/ui/goldens/`, und jeder Golden-Vergleich der bestehenden
///    Quer-Goldens (1280×800, 1920×1200) sowie der drei Phone-Quer-Größen ruft
///    `erwarteErweiterteLayoutRegeln` auf (für Phone-Quer mit Safe-Area-Insets
///    über `setzePruefViewport`). Die Pflichtabdeckung prüfen zusätzlich
///    `ui2t2_ap10_goldens_test.dart` und `testsuite_ap7_nur_querformat_test.dart`.
///
/// Bildschirmfotos (kein Prüfkriterium, 8 echte App-Ansichten für die
/// Sichtprüfung) landen nach `build/abnahme-bilder/`.
void main() {
  autoUpdateGoldenFiles = true;

  group(
    'AK10 – Reine Gegenproben: Leiste, Rakete, Chips gegen Kisten und Dialog '
    'sowie Dialog-Überlauf',
    () {
      test(
        'AK10: Nur Randberührung (bis 0,5 dp) gilt nicht als Überlappung, ein '
        'gemeinsamer Flächenanteil ab 1 dp schon',
        () {
          const feld = Rect.fromLTWH(0, 0, 100, 100);

          expect(
            rechteckeUeberlappen(feld, const Rect.fromLTWH(100, 0, 50, 50)),
            isFalse,
            reason: 'Bündig rechts daneben ist keine Überlappung (AK10).',
          );
          expect(
            istRandberuehrung(feld, const Rect.fromLTWH(100, 0, 50, 50)),
            isTrue,
            reason: 'Bündig daneben ist eine Randberührung (AK10).',
          );
          expect(
            istRandberuehrung(feld, const Rect.fromLTWH(0, 100.25, 50, 50)),
            isTrue,
            reason: '0,25 dp Luft liegt in der Kantentoleranz von 0,5 dp (AK10).',
          );
          expect(
            rechteckeUeberlappen(feld, const Rect.fromLTWH(99.75, 0, 50, 50)),
            isFalse,
            reason: '0,25 dp Schnitt liegt in der Kantentoleranz (AK10).',
          );
          expect(
            rechteckeUeberlappen(feld, const Rect.fromLTWH(99, 0, 50, 50)),
            isTrue,
            reason: '1 dp gemeinsame Fläche ist eine Überlappung (AK10).',
          );
          expect(
            istRandberuehrung(feld, const Rect.fromLTWH(99, 0, 50, 50)),
            isFalse,
            reason: 'Bei 1 dp Schnitt ist es keine Randberührung mehr (AK10).',
          );
        },
      );

      test(
        'AK10: Eine Hinweis-Leiste über der unteren Hälfte aller vier Kisten '
        '(Screenshot 3) meldet der Check gegen jede Kiste und als „Raster '
        'überragt die Leiste“ – unter dem Raster bleibt er still',
        () {
          final kisten = {
            for (final (i, cent) in _vierWerte.indexed)
              'kiste-$cent': Rect.fromLTWH(60 + i * 164, 170, 152, 104),
          };
          const raster = Rect.fromLTWH(60, 170, 644, 104);

          // Screenshot 3: halbtransparente Leiste über der unteren Hälfte
          // aller vier Kisten (50 ct, 1 €, 5 €, 10 €).
          const leisteUeberKisten = Rect.fromLTWH(60, 222, 644, 56);
          final befunde = ueberlappungsCheckNichtBedienbar(
            nichtBedienbar: {'Hinweis-Leiste': leisteUeberKisten},
            ziele: kisten,
            paarweiseNichtBedienbar: false,
          );
          expect(
            befunde,
            hasLength(4),
            reason:
                'Die Leiste über allen vier Kisten ist genau vier '
                'Überlappungen – eine je Kiste (AK10): ${befunde.join(' | ')}',
          );
          for (final name in kisten.keys) {
            expect(
              befunde.any(
                (b) =>
                    b.contains('Überlappung') &&
                    b.contains('Hinweis-Leiste') &&
                    b.contains(name),
              ),
              isTrue,
              reason:
                  'Die Leiste über $name muss als Überlappung gemeldet werden '
                  '(AK10): ${befunde.join(' | ')}',
            );
          }
          final rasterBefunde = kistenUeberLeisteCheck(
            kistenRaster: raster,
            hinweisLeiste: leisteUeberKisten,
          );
          expect(
            rasterBefunde.any(
              (b) => b.contains('Kisten-Raster ↔ Hinweis-Leiste'),
            ),
            isTrue,
            reason:
                'Das Raster überlappt die Leiste (AK10): '
                '${rasterBefunde.join(' | ')}',
          );
          expect(
            rasterBefunde.any((b) => b.contains('überragt um')),
            isTrue,
            reason:
                'Das Raster endet nicht oberhalb der Leiste (AK10): '
                '${rasterBefunde.join(' | ')}',
          );

          // Gegenstück: Leiste bündig unter dem Raster (Randberührung) – still.
          const leisteUnterRaster = Rect.fromLTWH(236, 274, 561, 48);
          expect(
            ueberlappungsCheckNichtBedienbar(
              nichtBedienbar: {'Hinweis-Leiste': leisteUnterRaster},
              ziele: kisten,
              paarweiseNichtBedienbar: false,
            ),
            isEmpty,
            reason: 'Leiste unter dem Raster überlappt keine Kiste (AK10).',
          );
          expect(
            kistenUeberLeisteCheck(
              kistenRaster: raster,
              hinweisLeiste: leisteUnterRaster,
            ),
            isEmpty,
            reason: 'Das Raster endet oberhalb der Leiste (AK10).',
          );

          // 1,5 dp zu hoch: bereits Überlappung und „überragt“.
          final zuHoch = leisteUnterRaster.translate(
            0,
            -1 - layoutCheckToleranz,
          );
          expect(
            ueberlappungsCheckNichtBedienbar(
              nichtBedienbar: {'Hinweis-Leiste': zuHoch},
              ziele: kisten,
              paarweiseNichtBedienbar: false,
            ),
            hasLength(3),
            reason:
                '1,5 dp über dem Raster überlappt die Leiste drei Kisten '
                '(AK10).',
          );
          expect(
            kistenUeberLeisteCheck(kistenRaster: raster, hinweisLeiste: zuHoch),
            isNotEmpty,
            reason: '1,5 dp Überstand des Rasters wird gemeldet (AK10).',
          );

          // Gegen bedienbare Elemente: Leiste über dem Zurück-Knopf.
          final ueberKnopf = ueberlappungsCheckNichtBedienbar(
            nichtBedienbar: {
              'Hinweis-Leiste': const Rect.fromLTWH(60, 30, 200, 48),
            },
            ziele: {
              'spiel_zurueck_button': const Rect.fromLTWH(47, 24, 48, 48),
            },
            paarweiseNichtBedienbar: false,
          );
          expect(
            ueberKnopf.single.contains('spiel_zurueck_button'),
            isTrue,
            reason:
                'Die Leiste über dem Zurück-Knopf wird gegen das bedienbare '
                'Element gemeldet (AK10): ${ueberKnopf.single}',
          );
        },
      );

      test(
        'AK10: Rakete über dem linken Rand der 50-ct-Kiste, Fortschritts-Chip '
        'über Kiste und Rakete sowie HUD-Chips über Kisten werden gemeldet',
        () {
          const kiste5 = Rect.fromLTWH(60, 170, 152, 104);
          const kiste50 = Rect.fromLTWH(224, 170, 152, 104);
          const rakete = Rect.fromLTWH(44, 236, 72, 64);
          const chip = Rect.fromLTWH(0, 236, 96, 40);

          final befunde = ueberlappungsCheckNichtBedienbar(
            nichtBedienbar: {'Rakete': rakete, 'Fortschritts-Chip': chip},
            ziele: {'kiste-50': kiste5, 'kiste-100': kiste50},
          );
          expect(
            befunde,
            hasLength(3),
            reason:
                'Rakete ↔ kiste-50, Fortschritts-Chip ↔ kiste-50 und Rakete ↔ '
                'Fortschritts-Chip – mehr ist nicht überlappt (AK10): '
                '${befunde.join(' | ')}',
          );
          expect(
            befunde.any(
              (b) =>
                  b.contains('Überlappung') &&
                  b.contains('Rakete') &&
                  b.contains('kiste-50'),
            ),
            isTrue,
            reason: 'Rakete über kiste-50 muss gemeldet werden (AK10).',
          );
          expect(
            befunde.any(
              (b) =>
                  b.contains('Überlappung') &&
                  b.contains('Fortschritts-Chip') &&
                  b.contains('kiste-50'),
            ),
            isTrue,
            reason: 'Fortschritts-Chip über kiste-50 muss gemeldet werden (AK10).',
          );
          expect(
            befunde.any(
              (b) =>
                  b.contains('Überlappung') &&
                  b.contains('Rakete') &&
                  b.contains('Fortschritts-Chip'),
            ),
            isTrue,
            reason:
                'Rakete über Fortschritts-Chip muss gemeldet werden (AK10).',
          );
          expect(
            befunde.any((b) => b.contains('kiste-100')),
            isFalse,
            reason: 'Die 50-ct-Kiste hat keinen Kontakt – kein Fehlalarm (AK10).',
          );

          // HUD-Chips (nicht bedienbar) über den Kisten.
          final hud = ueberlappungsCheckNichtBedienbar(
            nichtBedienbar: {
              'HUD-XP': const Rect.fromLTWH(200, 150, 120, 48),
              'HUD-Geld': const Rect.fromLTWH(340, 150, 120, 48),
            },
            ziele: {'kiste-50': kiste5, 'kiste-100': kiste50},
            paarweiseNichtBedienbar: false,
          );
          expect(
            hud.map((b) => b.split(' (').first).toSet(),
            {
              'Überlappung: HUD-XP ↔ kiste-50',
              'Überlappung: HUD-XP ↔ kiste-100',
              'Überlappung: HUD-Geld ↔ kiste-100',
            },
            reason:
                'Beide HUD-Chips über den Kisten werden gemeldet (AK10): '
                '${hud.join(' | ')}',
          );
        },
      );

      test(
        'AK10: Im Ergebnis-Dialog überlappende und aus dem Dialog ragende '
        'XP-/Geld-Chips werden gemeldet; nebeneinander bleibt der Check still',
        () {
          const bildschirm = Size(844, 390);
          const insets = EdgeInsets.fromLTRB(47, 24, 47, 34);
          const dialog = Rect.fromLTWH(142, 71, 560, 240);
          const xpChip = Rect.fromLTWH(342, 190, 160, 40);

          final ueberlappend = dialogInhaltUndRaketeCheck(
            dialog: dialog,
            karte: dialog,
            bildschirm: bildschirm,
            insets: insets,
            inhalte: {
              'XP-Chip': xpChip,
              'Geld-Chip': const Rect.fromLTWH(480, 190, 150, 40),
            },
          );
          expect(
            ueberlappend.single.contains('XP-Chip') &&
                ueberlappend.single.contains('Geld-Chip') &&
                ueberlappend.single.contains('Überlappung im Dialog'),
            isTrue,
            reason:
                'Geld-Chip über XP-Chip wird im Dialog gemeldet (AK10): '
                '${ueberlappend.single}',
          );

          final ragend = dialogInhaltUndRaketeCheck(
            dialog: dialog,
            karte: dialog,
            bildschirm: bildschirm,
            insets: insets,
            inhalte: {
              'XP-Chip': xpChip,
              'Geld-Chip': const Rect.fromLTWH(640, 190, 150, 40),
            },
          );
          expect(
            ragend.any(
              (b) => b.contains('Geld-Chip') && b.contains('ragt über'),
            ),
            isTrue,
            reason:
                'Geld-Chip, der aus dem Dialog herausragt, wird gemeldet '
                '(AK10): ${ragend.join(' | ')}',
          );

          expect(
            dialogInhaltUndRaketeCheck(
              dialog: dialog,
              karte: dialog,
              bildschirm: bildschirm,
              insets: insets,
              inhalte: {
                'XP-Chip': xpChip,
                'Geld-Chip': const Rect.fromLTWH(514, 190, 150, 40),
              },
            ),
            isEmpty,
            reason: 'Chips nebeneinander im Dialog: kein Befund (AK10).',
          );
        },
      );

      test(
        'AK10: Dialog-Überlauf – bündig am Bildschirmrand (Screenshot 1), '
        'Knöpfe unter dem Home-Balken (Screenshot 2), in der Statusleiste und '
        'im seitlichen Inset – wird auf allen sieben Prüfgrößen gemeldet; '
        'innerhalb der Safe Area bleibt der Check still',
        () {
          // Die sieben Prüfgrößen aus der Spezifikation mit ihren Insets.
          expect(
            [for (final g in siebenPruefgroessen) (g.groesse, g.insets)],
            [
              (const Size(800, 1280), tabletSystemleistenInsets),
              (const Size(1200, 1920), tabletSystemleistenInsets),
              (const Size(1280, 800), tabletSystemleistenInsets),
              (const Size(1920, 1200), tabletSystemleistenInsets),
              (const Size(844, 390), phoneQuerSafeAreaInsets),
              (const Size(926, 428), phoneQuerSafeAreaInsets),
              (const Size(736, 414), phoneQuerSafeAreaInsets),
            ],
            reason:
                'Der Check nutzt genau die sieben Prüfgrößen der Spezifikation '
                '(AK10/AK11): '
                '${siebenPruefgroessen.map((g) => '${g.name} ${g.groesse}').join(', ')}',
          );
          expect(
            tabletSystemleistenInsets,
            const EdgeInsets.only(top: 32, bottom: 48),
            reason: 'Tablet-Insets wie in #27 (oben 32, unten 48 dp).',
          );
          expect(
            phoneQuerSafeAreaInsets,
            const EdgeInsets.fromLTRB(47, 24, 47, 34),
            reason: 'Phone-Quer-Insets laut Spezifikation (47/24/34 dp).',
          );

          for (final g in siebenPruefgroessen) {
            final breite = g.groesse.width;
            final hoehe = g.groesse.height;
            final erlaubtUnten = hoehe - g.insets.bottom;

            // Regelkonform: Dialog füllt die Safe Area bis genau an den
            // Home-Balken.
            final sauber = Rect.fromLTWH(
              g.insets.left,
              g.insets.top,
              breite - g.insets.left - g.insets.right,
              erlaubtUnten - g.insets.top,
            );
            expect(
              dialogUeberlaufCheck(
                dialog: sauber,
                bildschirm: g.groesse,
                insets: g.insets,
              ),
              isEmpty,
              reason:
                  '${g.name}: Dialog innerhalb der Safe Area hat keinen Befund '
                  '(AK10).',
            );

            // Screenshot 1: Karte bündig am Bildschirmrand – Home-Balken liegt
            // auf der Karte (horizontal innerhalb der Safe Area).
            final dialogBreite = breite - g.insets.left - g.insets.right - 32;
            final dialogLinks = g.insets.left + 16;
            final buendigAmRand = Rect.fromLTWH(
              dialogLinks,
              g.insets.top + 10,
              dialogBreite,
              hoehe - g.insets.top - 10,
            );
            final befundRand = dialogUeberlaufCheck(
              dialog: buendigAmRand,
              bildschirm: g.groesse,
              insets: g.insets,
            );
            expect(
              befundRand.any(
                (b) =>
                    b.contains('Dialog-Überlauf') && b.contains('untere Kante'),
              ),
              isTrue,
              reason:
                  '${g.name}: Unterkante ${buendigAmRand.bottom} am '
                  'Bildschirmrand muss als Überlauf gegen die erlaubte '
                  'Unterkante $erlaubtUnten gemeldet werden (AK10): '
                  '${befundRand.join(' | ')}',
            );

            // Screenshot 2: Dialog ragt über die Unterkante hinaus.
            final ueberDieKante = buendigAmRand.translate(0, 40);
            final befundUeber = dialogUeberlaufCheck(
              dialog: ueberDieKante,
              bildschirm: g.groesse,
              insets: g.insets,
            );
            expect(
              befundUeber.any(
                (b) =>
                    b.contains('Dialog-Überlauf') &&
                    b.contains('untere Kante') &&
                    b.contains('Screen-Höhe') &&
                    b.contains('− unteres Inset'),
              ),
              isTrue,
              reason:
                  '${g.name}: Der Überlauf nennt die Regel „Screen-Höhe − '
                  'unteres Inset“ (AK10): ${befundUeber.join(' | ')}',
            );

            // Ein dp über der erlaubten Unterkante genügt.
            final einDpZuTief = Rect.fromLTWH(
              dialogLinks,
              g.insets.top,
              dialogBreite,
              erlaubtUnten + 1 - g.insets.top,
            );
            expect(
              dialogUeberlaufCheck(
                dialog: einDpZuTief,
                bildschirm: g.groesse,
                insets: g.insets,
              ),
              hasLength(1),
              reason:
                  '${g.name}: 1 dp unter der erlaubten Kante ist ein Überlauf '
                  '(AK10).',
            );

            // Kopf in der Statusleiste: obere Kante < oberes Inset.
            final inDerStatusleiste = Rect.fromLTWH(
              dialogLinks,
              g.insets.top - 10,
              dialogBreite,
              200,
            );
            final befundOben = dialogUeberlaufCheck(
              dialog: inDerStatusleiste,
              bildschirm: g.groesse,
              insets: g.insets,
            );
            expect(
              befundOben.any(
                (b) =>
                    b.contains('Dialog-Überlauf') && b.contains('obere Kante'),
              ),
              isTrue,
              reason:
                  '${g.name}: Obere Kante in der Statusleiste wird gemeldet '
                  '(AK10): ${befundOben.join(' | ')}',
            );

            // Seitliche Insets (Phone-Quer: Notch links, Home-Balken rechts).
            if (g.insets.left > 0) {
              final imSeitlichenInset = Rect.fromLTWH(
                10,
                g.insets.top,
                dialogBreite,
                200,
              );
              final befundSeitlich = dialogUeberlaufCheck(
                dialog: imSeitlichenInset,
                bildschirm: g.groesse,
                insets: g.insets,
              );
              expect(
                befundSeitlich.any(
                  (b) =>
                      b.contains('Dialog-Überlauf') &&
                      b.contains('linke Kante'),
                ),
                isTrue,
                reason:
                    '${g.name}: Linke Kante im Notch-Inset wird gemeldet '
                    '(AK10): ${befundSeitlich.join(' | ')}',
              );
            }
          }
        },
      );
    },
  );

  group(
    'AK10 – Gegenproben am Widget-Baum: Der erweiterte Check schlägt an',
    () {
      testWidgets(
        'AK10: Hinweis-Leiste, Rakete und Fortschritts-Chip als fixiertes '
        'Overlay über den vier Kisten (Screenshot 3) melden jede getroffene '
        'Kiste und die verdeckte Kiste-Mitte – dieselben Elemente als Fußzeile '
        'unter dem Raster bleiben still',
        (tester) async {
          setzePruefViewport(tester, phoneQuer844);
          await tester.pumpWidget(
            _screen([
              _kistenRaster(links: 60, oben: 160),
              _kasten(
                const Key('fortschritts-chip'),
                const Rect.fromLTWH(60, 216, 96, 40),
                Colors.purple,
              ),
              _kasten(
                const Key('maskottchen'),
                const Rect.fromLTWH(44, 210, 72, 64),
                Colors.orange,
              ),
              _kasten(
                const Key('hinweis-leiste'),
                const Rect.fromLTWH(236, 206, 561, 56),
                Colors.black87,
              ),
            ]),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));

          final befunde = pruefeErweiterteLayoutRegeln(
            tester,
            wo: 'Gegenprobe fixiertes Overlay',
          );
          for (final cent in const [100, 500, 1000]) {
            expect(
              befunde.any(
                (b) =>
                    b.contains('Hinweis-Leiste') && b.contains('kiste-$cent'),
              ),
              isTrue,
              reason:
                  'Leiste über kiste-$cent muss gemeldet werden (AK10): '
                  '${befunde.join(' | ')}',
            );
          }
          expect(
            befunde.any((b) => b.contains('Rakete') && b.contains('kiste-50')),
            isTrue,
            reason:
                'Rakete über kiste-50 muss gemeldet werden (AK10): '
                '${befunde.join(' | ')}',
          );
          expect(
            befunde.any(
              (b) =>
                  b.contains('Fortschritts-Chip') && b.contains('kiste-50'),
            ),
            isTrue,
            reason:
                'Fortschritts-Chip über kiste-50 muss gemeldet werden (AK10).',
          );
          expect(
            befunde.any(
              (b) =>
                  b.contains('Rakete') && b.contains('Fortschritts-Chip'),
            ),
            isTrue,
            reason:
                'Rakete über Fortschritts-Chip muss gemeldet werden (AK10).',
          );
          expect(
            befunde.any((b) => b.contains('Kisten-Raster')),
            isTrue,
            reason:
                'Das Raster überragt die Leiste (AK10): ${befunde.join(' | ')}',
          );
          expect(
            befunde.any(
              (b) => b.contains('kiste-100') && b.contains('verdeckt'),
            ),
            isTrue,
            reason:
                'kiste-100 ist unter der Leiste an der Mitte verdeckt (AK10): '
                '${befunde.join(' | ')}',
          );

          // Gegenstück: dieselben Elemente regelgerecht als Fußzeile unter dem
          // Raster (Randberührung) – still.
          await tester.pumpWidget(
            _screen([
              _kistenRaster(links: 60, oben: 160),
              _kasten(
                const Key('fortschritts-chip'),
                const Rect.fromLTWH(60, 264, 96, 40),
                Colors.purple,
              ),
              _kasten(
                const Key('maskottchen'),
                const Rect.fromLTWH(172, 264, 72, 64),
                Colors.orange,
              ),
              _kasten(
                const Key('hinweis-leiste'),
                const Rect.fromLTWH(256, 264, 524, 48),
                Colors.black87,
              ),
            ]),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          erwarteErweiterteLayoutRegeln(
            tester,
            wo: 'Sauberes Layout: Fußzeile unter dem Raster',
            pruefeOhneScrollable: true,
          );
        },
      );

      testWidgets(
        'AK10: Ergebnis-Dialog mit abgeschnittenen Knöpfen unter dem '
        'Home-Balken (Screenshot 2), bündig am Rand (Screenshot 1), '
        'überlappenden XP-/Geld-Chips sowie generischer überlaufender Dialog '
        'schlagen an; innerhalb der Safe Area bleibt der Check still',
        (tester) async {
          setzePruefViewport(tester, phoneQuer844); // 844×390, Insets 47/24/34

          // Screenshot 2: Karte reicht über die Unterkante hinaus (y 60..420),
          // Knöpfe sind abgeschnitten und nicht treffbar.
          await tester.pumpWidget(
            _gegenprobeDialog(
              karte: const Rect.fromLTWH(142, 60, 560, 360),
              knoepfe: const Rect.fromLTWH(162, 364, 520, 56),
            ),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));

          final ueberlauf = pruefeErweiterteLayoutRegeln(
            tester,
            wo: 'Gegenprobe Dialog-Überlauf',
          );
          expect(
            ueberlauf.any(
              (b) =>
                  b.contains('Dialog-Überlauf') && b.contains('untere Kante'),
            ),
            isTrue,
            reason:
                'Untere Dialog-Kante 420 > 390 − 34 = 356 muss gemeldet '
                'werden (AK10): ${ueberlauf.join(' | ')}',
          );
          expect(
            ueberlauf.any(
              (b) =>
                  b.contains('dialog-weiter') &&
                  b.contains('nicht ohne Scrollen treffbar'),
            ),
            isTrue,
            reason:
                '„Weiter!“ ist abgeschnitten und nicht treffbar (AK10): '
                '${ueberlauf.join(' | ')}',
          );
          expect(
            ueberlauf.any(
              (b) =>
                  b.contains('dialog-nochmal') &&
                  b.contains('nicht ohne Scrollen treffbar'),
            ),
            isTrue,
            reason:
                '„Nochmal“ ist abgeschnitten und nicht treffbar (AK10): '
                '${ueberlauf.join(' | ')}',
          );

          // Screenshot 1: Karte bündig am Bildschirmrand (oben 14 < 24,
          // unten 390 > 356).
          await tester.pumpWidget(
            _gegenprobeDialog(
              karte: const Rect.fromLTWH(142, 14, 560, 376),
              knoepfe: const Rect.fromLTWH(162, 306, 520, 56),
            ),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          final buendig = pruefeErweiterteLayoutRegeln(
            tester,
            wo: 'Gegenprobe Dialog bündig am Rand',
          );
          expect(
            buendig.any(
              (b) =>
                  b.contains('obere Kante') &&
                  b.contains('oberes Safe-Area-Inset'),
            ),
            isTrue,
            reason:
                'Obere Kante in der Statusleiste muss gemeldet werden (AK10): '
                '${buendig.join(' | ')}',
          );
          expect(
            buendig.any(
              (b) =>
                  b.contains('untere Kante') &&
                  b.contains('erlaubte Unterkante'),
            ),
            isTrue,
            reason:
                'Unterkante am Home-Balken muss gemeldet werden (AK10): '
                '${buendig.join(' | ')}',
          );

          // Chips im Ergebnis-Dialog überlappen einander und ragen aus der
          // Karte hinaus.
          await tester.pumpWidget(
            _gegenprobeDialog(
              karte: const Rect.fromLTWH(142, 40, 560, 290),
              knoepfe: const Rect.fromLTWH(162, 250, 520, 56),
              xpChip: const Rect.fromLTWH(342, 180, 160, 40),
              geldChip: const Rect.fromLTWH(480, 180, 260, 40),
            ),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          final chipBefunde = pruefeErweiterteLayoutRegeln(
            tester,
            wo: 'Gegenprobe Chips im Dialog',
          );
          expect(
            chipBefunde.any(
              (b) =>
                  b.contains('Überlappung im Dialog') &&
                  b.contains('XP-Chip') &&
                  b.contains('Geld-Chip'),
            ),
            isTrue,
            reason:
                'XP-Chip und Geld-Chip im Dialog überlappen (AK10): '
                '${chipBefunde.join(' | ')}',
          );
          expect(
            chipBefunde.any(
              (b) => b.contains('Geld-Chip') && b.contains('ragt über'),
            ),
            isTrue,
            reason:
                'Aus dem Dialog ragender Geld-Chip wird gemeldet (AK10): '
                '${chipBefunde.join(' | ')}',
          );

          // Generischer Material-Dialog (z. B. ohne SafeArea), der das untere
          // Inset überschreitet.
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Center(
                  child: Dialog(
                    insetPadding: EdgeInsets.zero,
                    child: SizedBox(
                      width: 400,
                      height: 360,
                      child: Center(
                        child: ElevatedButton(
                          onPressed: () {},
                          child: const Text('OK'),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          final generischUeberlauf = pruefeErweiterteLayoutRegeln(
            tester,
            wo: 'Gegenprobe generischer Dialog-Überlauf',
          );
          expect(
            generischUeberlauf.any(
              (b) =>
                  b.contains('Dialog-Überlauf') && b.contains('untere Kante'),
            ),
            isTrue,
            reason:
                'Auch ein generischer Material-Dialog über (Höhe − unteres '
                'Inset) schlägt an (AK10): ${generischUeberlauf.join(' | ')}',
          );

          // Gegenstück: Ergebnis-Dialog mit Chips und Knöpfen innerhalb der
          // Safe Area – still.
          await tester.pumpWidget(
            _gegenprobeDialog(
              karte: const Rect.fromLTWH(142, 24, 560, 332),
              knoepfe: const Rect.fromLTWH(162, 284, 520, 56),
              xpChip: const Rect.fromLTWH(242, 220, 160, 40),
              geldChip: const Rect.fromLTWH(414, 220, 160, 40),
            ),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          erwarteErweiterteLayoutRegeln(
            tester,
            wo: 'Sauberer Dialog innerhalb der Safe Area',
            pruefeOhneScrollable: true,
          );
        },
      );

      testWidgets(
        'AK10: Rakete halb hinter der Dialog-Karte (Screenshot 1) und von der '
        'Statusleiste abgeschnitten schlagen an; vollständig auf der Karte '
        'bleibt der Check still',
        (tester) async {
          setzePruefViewport(tester, phoneQuer844);
          // Karte y 110..330; die Rakete (108×144) ragt 60 dp über die
          // Karten-Oberkante hinaus: halb hinter der Karte.
          await tester.pumpWidget(
            _gegenprobeDialog(
              karte: const Rect.fromLTWH(142, 110, 560, 220),
              knoepfe: const Rect.fromLTWH(162, 254, 520, 56),
              rakete: const Rect.fromLTWH(182, 50, 108, 144),
            ),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));

          final halb = pruefeErweiterteLayoutRegeln(
            tester,
            wo: 'Gegenprobe Rakete halb hinter der Karte',
          );
          expect(
            halb.any((b) => b.contains('halb hinter/über')),
            isTrue,
            reason:
                'Die halb hinter der Karte sitzende Rakete muss gemeldet '
                'werden (AK10/AK7): ${halb.join(' | ')}',
          );
          expect(
            halb.any(
              (b) =>
                  b.contains('Dialog-Rakete') &&
                  b.contains('nicht vollständig innerhalb'),
            ),
            isTrue,
            reason:
                'Die Rakete ragt aus dem Ergebnis-Dialog hinaus (AK10): '
                '${halb.join(' | ')}',
          );

          // Von der Statusleiste abgeschnitten: Kopf der Rakete bei y = 10 (< 24).
          await tester.pumpWidget(
            _gegenprobeDialog(
              karte: const Rect.fromLTWH(142, 110, 560, 220),
              knoepfe: const Rect.fromLTWH(162, 254, 520, 56),
              rakete: const Rect.fromLTWH(182, 10, 108, 144),
            ),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          final statusleiste = pruefeErweiterteLayoutRegeln(
            tester,
            wo: 'Gegenprobe Rakete in der Statusleiste',
          );
          expect(
            statusleiste.any(
              (b) =>
                  b.contains('Dialog-Rakete') && b.contains('obere Kante'),
            ),
            isTrue,
            reason:
                'Die von der Statusleiste abgeschnittene Rakete muss gemeldet '
                'werden (AK10): ${statusleiste.join(' | ')}',
          );

          // Gegenstück: kompakte Variante – Rakete vollständig auf der Karte
          // links, Knopf-Reihe rechts daneben; still.
          await tester.pumpWidget(
            _gegenprobeDialog(
              karte: const Rect.fromLTWH(142, 110, 560, 220),
              knoepfe: const Rect.fromLTWH(286, 192, 396, 56),
              rakete: const Rect.fromLTWH(162, 148, 108, 144),
            ),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          erwarteErweiterteLayoutRegeln(
            tester,
            wo: 'Saubere Rakete vollständig auf der Karte',
            pruefeOhneScrollable: true,
          );
        },
      );

      testWidgets(
        'AK10: Eine fehlende Dialog-Maske (Hintergrund-Knopf bleibt trotz '
        'offenem Dialog treffbar) schlägt an; ein echter showDialog mit '
        'Barriere bleibt still, und die Dialog-Knöpfe sind treffbar',
        (tester) async {
          setzePruefViewport(tester, phoneQuer844);

          // Sauber: der echte Weg über showDialog (ModalBarrier des Frameworks).
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (context) => Center(
                    child: ElevatedButton(
                      key: const Key('hintergrund_knopf'),
                      onPressed: () => showDialog<void>(
                        context: context,
                        useSafeArea: true,
                        builder: (dialogContext) => KeyedSubtree(
                          key: const Key('ergebnis-dialog'),
                          child: DialogKarte(
                            key: const Key('belohnung_karte'),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text('Geschafft!'),
                                  const SizedBox(height: 16),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      OutlinedButton(
                                        key: const Key('dialog-nochmal'),
                                        onPressed: () =>
                                            Navigator.of(dialogContext).pop(),
                                        child: const Text('Nochmal'),
                                      ),
                                      const SizedBox(width: 12),
                                      ElevatedButton(
                                        key: const Key('dialog-weiter'),
                                        onPressed: () =>
                                            Navigator.of(dialogContext).pop(),
                                        child: const Text('Weiter!'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      child: const Text('Öffnen'),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.byKey(const Key('hintergrund_knopf')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.byKey(const Key('ergebnis-dialog')),
            findsOneWidget,
            reason: 'Der Dialog ist über showDialog geöffnet.',
          );
          erwarteErweiterteLayoutRegeln(
            tester,
            wo: 'Sauberer showDialog mit Maske',
            pruefeOhneScrollable: true,
            pruefeDialogMaskeMit: true,
          );

          // Defekt: Dialog ohne Barriere – der Hintergrund-Knopf bleibt
          // treffbar.
          await tester.pumpWidget(
            _screen([
              Positioned(
                left: 60,
                top: 40,
                child: ElevatedButton(
                  key: const Key('hintergrund_knopf'),
                  onPressed: () {},
                  child: const Text('Hinten'),
                ),
              ),
              _dialogKarte(
                karte: const Rect.fromLTWH(242, 110, 560, 220),
                knoepfe: const Rect.fromLTWH(262, 254, 520, 56),
              ),
            ]),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          final ohneMaske = pruefeErweiterteLayoutRegeln(
            tester,
            wo: 'Gegenprobe fehlende Maske',
          );
          expect(
            ohneMaske.any(
              (b) =>
                  b.contains('Maske sperrt den Hintergrund nicht') &&
                  b.contains('hintergrund_knopf'),
            ),
            isTrue,
            reason:
                'Der trotz offenem Dialog treffbare Hintergrund-Knopf muss '
                'als fehlende Maske gemeldet werden (AK10): '
                '${ohneMaske.join(' | ')}',
          );
        },
      );
    },
  );

  group(
    'AK10 – Auf der echten App: Der Check läuft ohne Befund und hat die '
    'Elemente wirklich gesehen',
    () {
      testWidgets(
        'AK10: Kind spielt „Münzen sortieren“ bis zum Ergebnis-Dialog '
        '„Geschafft!“ – Leiste, Rakete, Chip, Kisten, Münzen, Fächer und '
        'Dialog-Teile stehen genau einmal im Baum und der erweiterte Check '
        'bleibt auf allen sieben Prüfgrößen ohne Befund; derselbe Dialog 20 dp '
        'tiefer gilt als Überlauf',
        (tester) async {
          for (final groesse in siebenPruefgroessen) {
            final waechter = LayoutWaechter();
            addTearDown(waechter.stoppen);
            await _geldstadtVierKistenOeffnen(tester, groesse);

            // Phase Zuordnen: Leiste, Rakete, Chip, Kopfzeile und alle vier
            // Kisten und Münzen stehen genau einmal im Baum.
            _erwarteGenauEinmal(
              tester,
              wo: groesse.name,
              schluessel: const [
                'hinweis-leiste',
                'maskottchen',
                'fortschritts-chip',
                'kisten-raster',
                'spiel-kopf',
                'aufgabentext',
                'kiste-50',
                'kiste-100',
                'kiste-500',
                'kiste-1000',
                'muenze-50',
                'muenze-100',
                'muenze-500',
                'muenze-1000',
              ],
            );
            erwarteErweiterteLayoutRegeln(
              tester,
              wo: 'Münzen sortieren Zuordnen (${groesse.name})',
              pruefeOhneScrollable: true,
            );
            await _fotoFuerGeldstadt(tester, groesse);

            // Falscher Zug → Kosmo spricht, die Rakete wippt: auch mitten in
            // der Animation überlappt nichts.
            await ziehe(
              tester,
              find.byKey(const Key('muenze-50')),
              find.byKey(const Key('kiste-1000')),
            );
            for (final ms in const [120, 260]) {
              await tester.pump(Duration(milliseconds: ms));
              erwarteErweiterteLayoutRegeln(
                tester,
                wo: 'Münzen sortieren Fehler-Tipp +$ms ms (${groesse.name})',
              );
            }
            await tester.pumpAndSettle(const Duration(milliseconds: 400));
            expect(
              find.text(KosmoTexte.geldstadtTippKiste),
              findsOneWidget,
              reason:
                  '${groesse.name}: Nach dem falschen Zug steht der Tipp in '
                  'der Hinweis-Leiste.',
            );
            erwarteErweiterteLayoutRegeln(
              tester,
              wo: 'Münzen sortieren Fehler-Tipp ruhig (${groesse.name})',
            );

            // Phase 1 lösen → Phase Sortieren (vier Fächer).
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
              reason:
                  '${groesse.name}: Nach dem Zuordnen beginnt das Sortieren.',
            );
            _erwarteGenauEinmalFach(tester, groesse.name);
            erwarteErweiterteLayoutRegeln(
              tester,
              wo: 'Münzen sortieren Sortieren (${groesse.name})',
              pruefeOhneScrollable: true,
            );

            // Phase 2 lösen → Ergebnis-Dialog „Geschafft!“.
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
                  '${groesse.name}: Nach der Runde steht der Ergebnis-Dialog.',
            );
            expect(
              find.text('Geschafft!'),
              findsOneWidget,
              reason: '${groesse.name}: Der Dialog heißt „Geschafft!“.',
            );
            _erwarteGenauEinmal(
              tester,
              wo: groesse.name,
              schluessel: const [
                'belohnung',
                'ergebnis-dialog',
                'belohnung_karte',
                'dialog-rakete',
                'belohnung_titel',
                'belohnung_stern_0',
                'belohnung_stern_1',
                'belohnung_stern_2',
                'belohnung_xp',
                'belohnung_geld',
                'dialog-nochmal',
                'dialog-weiter',
              ],
            );
            erwarteErweiterteLayoutRegeln(
              tester,
              wo: 'Ergebnis-Dialog „Geschafft!“ (${groesse.name})',
              pruefeOhneScrollable: true,
              pruefeDialogMaskeMit: true,
            );

            // Nach Ende der Stern- und Zähler-Animation (in dieser Runde mit
            // einem Fehler-Tipp leuchten zwei Sterne) bleibt der Dialog ohne
            // Befund.
            await tester.pump(const Duration(seconds: 3));
            await tester.pumpAndSettle(const Duration(milliseconds: 400));
            expect(
              find.text('Geschafft!'),
              findsOneWidget,
              reason:
                  '${groesse.name}: Der Ergebnis-Dialog steht nach den '
                  'Animationen weiter.',
            );
            erwarteErweiterteLayoutRegeln(
              tester,
              wo: 'Ergebnis-Dialog „Geschafft!“ nach den Animationen '
                  '(${groesse.name})',
              pruefeOhneScrollable: true,
              pruefeDialogMaskeMit: true,
            );
            await _fotoFuerDialog(tester, groesse);

            // Gegenprobe mit der echten Dialog-Geometrie: 20 dp unter der
            // erlaubten Unterkante (Screenshot 2) schlägt an.
            final dialogRect = tester.getRect(
              find.byKey(const Key('ergebnis-dialog')),
            );
            expect(
              dialogUeberlaufCheck(
                dialog: dialogRect,
                bildschirm: groesse.groesse,
                insets: groesse.insets,
              ),
              isEmpty,
              reason:
                  '${groesse.name}: Der echte Dialog hält alle Safe-Area-'
                  'Abstände ein ($dialogRect).',
            );
            final zuTief = dialogRect.translate(
              0,
              groesse.groesse.height -
                  groesse.insets.bottom -
                  dialogRect.bottom +
                  20,
            );
            expect(
              dialogUeberlaufCheck(
                dialog: zuTief,
                bildschirm: groesse.groesse,
                insets: groesse.insets,
              ).any((b) => b.contains('untere Kante')),
              isTrue,
              reason:
                  '${groesse.name}: 20 dp über der erlaubten Unterkante '
                  'schlagen den Überlauf-Check an.',
            );

            // Die Maske aus Sicht des Kindes: Ein Tipp auf den Zurück-Knopf
            // hinter dem Dialog trifft die Maske; „Weiter!“ führt zurück.
            final zurueck = find.byKey(const Key('spiel_zurueck_button'));
            expect(
              zurueck.hitTestable(),
              findsNothing,
              reason:
                  '${groesse.name}: Der Hintergrund ist hinter der Maske '
                  'nicht treffbar.',
            );
            await tester.tapAt(tester.getCenter(zurueck));
            await tester.pumpAndSettle(const Duration(milliseconds: 400));
            expect(
              find.byKey(const Key('ergebnis-dialog')),
              findsOneWidget,
              reason:
                  '${groesse.name}: Ein Tipp neben den Dialog schließt ihn '
                  'nicht – die Maske fängt ihn ab.',
            );

            await tester.tap(find.byKey(const Key('dialog-weiter')));
            await tester.pumpAndSettle(const Duration(milliseconds: 400));
            expect(
              find.byKey(const Key('ort_screen_geldstadt')),
              findsOneWidget,
              reason:
                  '${groesse.name}: „Weiter!“ führt zurück in die Geldstadt.',
            );
            waechter.pruefen();
          }
        },
      );

      testWidgets(
        'AK10: Gegenprobe am echten Screen – eine über die echten vier Kisten '
        'gelegte Leiste (Screenshot 3) meldet der Check gegen jede echte Kiste '
        'und als verdeckte Kiste-Mitte; nach dem Wegnehmen ist er wieder still',
        (tester) async {
          for (final groesse in [phoneQuer844, tabletQuerKleinMitInsets]) {
            final waechter = LayoutWaechter();
            addTearDown(waechter.stoppen);
            final sichtbar = ValueNotifier(false);
            addTearDown(sichtbar.dispose);
            var ueberdeckung = Rect.zero;
            await _geldstadtVierKistenOeffnen(
              tester,
              groesse,
              ueberdeckung: (sichtbar, () => ueberdeckung),
            );

            final raster = tester.getRect(
              find.byKey(const Key('kisten-raster')),
            );
            final leiste = tester.getRect(
              find.byKey(const Key('hinweis-leiste')),
            );
            expect(
              raster.bottom,
              lessThanOrEqualTo(leiste.top + layoutCheckToleranz),
              reason:
                  '${groesse.name}: Vor der Gegenprobe endet das Raster '
                  'oberhalb der echten Leiste.',
            );
            erwarteErweiterteLayoutRegeln(
              tester,
              wo: 'Echter Screen vor der Gegenprobe (${groesse.name})',
            );

            // Screenshot 3 nachgestellt: halbtransparente Fläche über der
            // unteren Hälfte aller vier echten Kisten.
            ueberdeckung = Rect.fromLTWH(
              raster.left,
              raster.center.dy - 6,
              raster.width,
              raster.height / 2 + 6,
            );
            sichtbar.value = true;
            await tester.pumpAndSettle(const Duration(milliseconds: 400));

            final befunde = pruefeErweiterteLayoutRegeln(
              tester,
              wo: 'Gegenprobe am echten Screen (${groesse.name})',
              extraNichtBedienbar: {
                'Hinweis-Leiste (Gegenprobe)': find.byKey(
                  const Key('gegenprobe-hinweis-leiste'),
                ),
              },
            );
            for (final cent in _vierWerte) {
              expect(
                befunde.any(
                  (b) =>
                      b.contains('Hinweis-Leiste (Gegenprobe)') &&
                      b.contains('kiste-$cent'),
                ),
                isTrue,
                reason:
                    '${groesse.name}: Die Leiste über der echten kiste-$cent '
                    'muss gemeldet werden (AK10): ${befunde.join(' | ')}',
              );
              expect(
                befunde.any(
                  (b) =>
                      (b.contains('kiste-$cent') ||
                          b.contains('kiste_$cent')) &&
                      b.contains('verdeckt'),
                ),
                isTrue,
                reason:
                    '${groesse.name}: Die echte kiste-$cent ist an ihrer '
                    'Mitte verdeckt – für das Kind nicht mehr treffbar '
                    '(AK10): ${befunde.join(' | ')}',
              );
            }

            // Gegenprobe beenden: Ohne die Fläche ist der Check wieder still.
            sichtbar.value = false;
            await tester.pumpAndSettle(const Duration(milliseconds: 400));
            erwarteErweiterteLayoutRegeln(
              tester,
              wo: 'Echter Screen nach der Gegenprobe (${groesse.name})',
            );
            waechter.pruefen();
          }
        },
      );
    },
  );

  group(
    'AK11 – Golden-Set und erweiterter Layout-Check auf den bestehenden '
    'Quer-Goldens und den drei neuen Phone-Quer-Größen',
    () {
      test(
        'AK11: Alle sechs Phone-Quer-Goldens liegen in exakten Pixelmaßen mit '
        'Safe-Area-Insets im Golden-Set, und jeder Quer-Golden-Vergleich '
        '(1280×800, 1920×1200 und alle drei Phone-Quer-Größen) ruft den '
        'erweiterten Layout-Check auf',
        () {
          final projekt = _projekt();

          // 1. Exakt drei Phone-Quer-Größen mit konservativen Safe-Area-Insets
          //    (47/24/34 dp) und je eine PNG-Datei in exakten Maßen für
          //    „Münzen sortieren“ und den Ergebnis-Dialog unter test/ui/goldens/.
          expect(
            [
              for (final g in phoneQuerGroessen)
                (g.name, g.groesse, g.insets),
            ],
            [
              ('quer_844x390', const Size(844, 390), phoneQuerSafeAreaInsets),
              ('quer_926x428', const Size(926, 428), phoneQuerSafeAreaInsets),
              ('quer_736x414', const Size(736, 414), phoneQuerSafeAreaInsets),
            ],
            reason:
                'Die drei Phone-Quer-Größen mit Safe-Area-Insets stehen in '
                'phoneQuerGroessen (AK11).',
          );
          expect(
            phoneQuerSafeAreaInsets,
            const EdgeInsets.fromLTRB(47, 24, 47, 34),
            reason: 'Safe-Area-Insets laut Spezifikation: 47/24/34 dp (AK11).',
          );

          for (final praefix in const ['minispiel_geldstadt', 'belohnung']) {
            for (final g in phoneQuerGroessen) {
              final datei = File(
                '${projekt.path}/test/ui/goldens/${praefix}_${g.name}.png',
              );
              expect(
                datei.existsSync(),
                isTrue,
                reason:
                    'Phone-Quer-Golden ${praefix}_${g.name}.png muss im '
                    'Golden-Set liegen (AK11).',
              );
              final (breite: b, hoehe: h) = _pngGroesse(datei);
              expect(
                (b, h),
                (g.groesse.width.toInt(), g.groesse.height.toInt()),
                reason:
                    '${praefix}_${g.name}.png muss exakt '
                    '${g.groesse.width.toInt()}×${g.groesse.height.toInt()} px '
                    'groß sein (AK11).',
              );
            }
          }

          // 2. Jeder bestehende Quer-Golden-Vergleich (1920×1200 in
          //    goldens_test.dart und welt_screen_ui_test.dart, 1280×800 und
          //    die drei Phone-Quer-Größen in goldens_langsam_test.dart) ruft
          //    den erweiterten Layout-Check auf; die Phone-Quer-Goldens setzen
          //    dabei die Safe-Area-Insets über setzePruefViewport.
          final normaleSuite = _pruefeGoldenSuiteMitLayoutCheck(
            File('${projekt.path}/test/ui/goldens_test.dart'),
          );
          expect(
            normaleSuite.goldenTests,
            greaterThanOrEqualTo(11),
            reason:
                'test/ui/goldens_test.dart vergleicht alle regulären '
                '1920×1200-Goldens (AK11).',
          );
          expect(
            normaleSuite.ohneCheck,
            isEmpty,
            reason:
                'Jeder Golden-Test in test/ui/goldens_test.dart muss '
                'erwarteErweiterteLayoutRegeln aufrufen (AK11): '
                '${normaleSuite.ohneCheck.join('; ')}',
          );

          final weltSuite = _pruefeGoldenSuiteMitLayoutCheck(
            File('${projekt.path}/test/ui/welt_screen_ui_test.dart'),
          );
          expect(
            weltSuite.goldenTests,
            1,
            reason:
                'test/ui/welt_screen_ui_test.dart vergleicht das '
                '1920×1200-Golden der Spielwelt (AK11).',
          );
          expect(
            weltSuite.ohneCheck,
            isEmpty,
            reason:
                'Das Spielwelt-Golden muss erwarteErweiterteLayoutRegeln '
                'aufrufen (AK11): ${weltSuite.ohneCheck.join('; ')}',
          );

          final langsamDatei = File(
            '${projekt.path}/test/langsam/goldens_langsam_test.dart',
          );
          final langsamCode = ohneKommentare(langsamDatei.readAsStringSync());
          final helferMitCheckUndInsets = <String>[];
          for (final helfer in const [
            'bereiteGeldstadtPhoneQuerVor',
            'bereiteBelohnungPhoneQuerVor',
          ]) {
            final abschnitt = _helferAbschnitt(langsamCode, helfer);
            expect(
              abschnitt,
              isNotNull,
              reason:
                  'test/langsam/goldens_langsam_test.dart braucht den '
                  'Phone-Quer-Helfer $helfer (AK11).',
            );
            expect(
              abschnitt!.contains('setzePruefViewport(') &&
                  abschnitt.contains('erwarteErweiterteLayoutRegeln('),
              isTrue,
              reason:
                  '$helfer muss sowohl Safe-Area-Insets (setzePruefViewport) '
                  'als auch den erweiterten Layout-Check '
                  '(erwarteErweiterteLayoutRegeln) ausführen (AK11).',
            );
            helferMitCheckUndInsets.add(helfer);
          }

          final langsamSuite = _pruefeGoldenSuiteMitLayoutCheck(
            langsamDatei,
            gepruefteHelfer: helferMitCheckUndInsets,
          );
          expect(
            langsamSuite.goldenTests,
            greaterThanOrEqualTo(18),
            reason:
                'test/langsam/goldens_langsam_test.dart vergleicht alle 12 '
                '1280×800-Goldens plus die 6 Phone-Quer-Goldens (AK11).',
          );
          expect(
            langsamSuite.ohneCheck,
            isEmpty,
            reason:
                'Jeder 1280×800- und Phone-Quer-Golden-Test in '
                'test/langsam/goldens_langsam_test.dart muss den erweiterten '
                'Layout-Check ausführen (AK11): '
                '${langsamSuite.ohneCheck.join('; ')}',
          );
          for (final g in phoneQuerGroessen) {
            expect(
              langsamCode.contains('minispiel_geldstadt_${g.name}.png') &&
                  langsamCode.contains('belohnung_${g.name}.png'),
              isTrue,
              reason:
                  'goldens_langsam_test.dart vergleicht beide Goldens für '
                  '${g.name} (AK11).',
            );
          }
        },
      );
    },
  );
}

/// Vier Geldwerte aus Aufgaben-Set 1 von „Münzen sortieren“ für die mittlere
/// Stufe (8–9 Jahre, Annahme A2: 50 ct, 1 €, 5 €, 10 € – der Fall mit vier
/// Kisten).
const List<int> _vierWerte = [50, 100, 500, 1000];

/// Jeder der [schluessel] steht genau einmal im Baum – sonst würde der Check
/// das Element überspringen (null oder zwei Treffer) und ohne Prüfung grün
/// bleiben.
void _erwarteGenauEinmal(
  WidgetTester tester, {
  required String wo,
  required List<String> schluessel,
}) {
  for (final s in schluessel) {
    expect(
      find.byKey(Key(s)),
      findsOneWidget,
      reason:
          '$wo: Element „$s“ muss genau einmal im Baum stehen – der Check '
          'überspringt es sonst und wäre grün, ohne etwas zu prüfen (AK10).',
    );
  }
}

void _erwarteGenauEinmalFach(WidgetTester tester, String wo) {
  _erwarteGenauEinmal(
    tester,
    wo: wo,
    schluessel: const [
      'hinweis-leiste',
      'maskottchen',
      'fortschritts-chip',
      'kisten-raster',
      'fach_0',
      'fach_1',
      'fach_2',
      'fach_3',
      'muenze-50',
      'muenze-100',
      'muenze-500',
      'muenze-1000',
    ],
  );
}

/// Startet die echte `MuenzRaketeApp` in [groesse] mit Spielstand und öffnet
/// „Münzen sortieren“ über den echten Weg: Spielwelt → Geldstadt → Minispiel
/// (Kind mit 8 Jahren: Set 1 mit vier Kisten).
Future<void> _geldstadtVierKistenOeffnen(
  WidgetTester tester,
  Pruefgroesse groesse, {
  (ValueNotifier<bool> sichtbar, Rect Function() rechteck)? ueberdeckung,
}) async {
  GeldstadtSortieren.rundeZuruecksetzen();
  setzePruefViewport(tester, groesse);
  final persistenz = InMemoryPersistence();
  final stand = GameState(persistenz: persistenz);
  await stand.charakterErstellen(const Character());
  await stand.alterSetzen(8);

  final app = MuenzRaketeApp(
    key: UniqueKey(),
    sound: FakeSoundService(),
    sprache: FakeSpeechService(),
    persistenz: persistenz,
  );
  if (ueberdeckung == null) {
    await tester.pumpWidget(app);
  } else {
    await tester.pumpWidget(
      _GegenprobeRahmen(
        app: app,
        sichtbar: ueberdeckung.$1,
        rechteck: ueberdeckung.$2,
      ),
    );
  }
  await tester.pumpAndSettle(const Duration(milliseconds: 400));

  await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  await tester.tap(find.byKey(const Key('spiel_karte_geldstadt_sortieren')));
  await tester.pumpAndSettle(const Duration(milliseconds: 400));

  expect(
    find.byKey(const Key('spiel_screen_geldstadt_sortieren')),
    findsOneWidget,
    reason:
        '${groesse.name}: „Münzen sortieren“ ist über Spielwelt und '
        'Geldstadt geöffnet.',
  );
  for (final cent in _vierWerte) {
    expect(
      find.byKey(Key('kiste-$cent')),
      findsOneWidget,
      reason:
          '${groesse.name}: Aufgaben-Set 1 (8–9 Jahre) zeigt die vier Kisten '
          '(fehlend: kiste-$cent).',
    );
  }
}

/// Wurzel der echten App mit eingeblendetem Gegenprobe-Overlay.
class _GegenprobeRahmen extends StatelessWidget {
  const _GegenprobeRahmen({
    required this.app,
    required this.sichtbar,
    required this.rechteck,
  });

  final Widget app;
  final ValueListenable<bool> sichtbar;
  final Rect Function() rechteck;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: [
          app,
          ValueListenableBuilder<bool>(
            valueListenable: sichtbar,
            builder: (context, an, _) => an
                ? _kasten(
                    const Key('gegenprobe-hinweis-leiste'),
                    rechteck(),
                    Colors.black54,
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

/// Einfacher Screen-Rahmen für die Widget-Baum-Gegenproben.
Widget _screen(List<Widget> children) =>
    MaterialApp(key: UniqueKey(), home: Scaffold(body: Stack(children: children)));

/// Kisten-Raster wie „Münzen sortieren“: vier Ablage-Kisten mit den App-Keys
/// (kiste-5, kiste-50, kiste-100, kiste-1000) nebeneinander, 152×104 dp mit
/// 12 dp Lücke.
Widget _kistenRaster({required double links, required double oben}) {
  return Positioned(
    left: links,
    top: oben,
    width: 644,
    height: 104,
    child: Row(
      key: const Key('kisten-raster'),
      children: [
        for (final (i, cent) in _vierWerte.indexed) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              key: Key('kiste-$cent'),
              onTap: () {},
              child: const SizedBox.expand(),
            ),
          ),
        ],
      ],
    ),
  );
}

/// Fläche mit Key an fester Position (wie ein fixiertes Overlay).
Widget _kasten(Key key, Rect rechteck, Color farbe) => Positioned(
  left: rechteck.left,
  top: rechteck.top,
  width: rechteck.width,
  height: rechteck.height,
  child: Container(key: key, color: farbe),
);

/// Ergebnis-Dialog (Keys der App) an fester Position: Karte, Knopf-Reihe,
/// optional Rakete sowie XP- und Geld-Chip.
Widget _gegenprobeDialog({
  required Rect karte,
  required Rect knoepfe,
  Rect? rakete,
  Rect? xpChip,
  Rect? geldChip,
}) => _screen([
  _dialogKarte(
    karte: karte,
    knoepfe: knoepfe,
    rakete: rakete,
    xpChip: xpChip,
    geldChip: geldChip,
  ),
]);

Widget _dialogKarte({
  required Rect karte,
  required Rect knoepfe,
  Rect? rakete,
  Rect? xpChip,
  Rect? geldChip,
}) {
  return Positioned(
    left: karte.left,
    top: karte.top,
    width: karte.width,
    height: karte.height,
    child: KeyedSubtree(
      key: const Key('ergebnis-dialog'),
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              key: const Key('belohnung_karte'),
              color: Colors.indigo,
            ),
          ),
          if (rakete != null)
            Positioned(
              left: rakete.left - karte.left,
              top: rakete.top - karte.top,
              width: rakete.width,
              height: rakete.height,
              child: Container(
                key: const Key('dialog-rakete'),
                color: Colors.orange,
              ),
            ),
          if (xpChip != null)
            Positioned(
              left: xpChip.left - karte.left,
              top: xpChip.top - karte.top,
              width: xpChip.width,
              height: xpChip.height,
              child: Container(
                key: const Key('belohnung_xp'),
                color: Colors.teal,
              ),
            ),
          if (geldChip != null)
            Positioned(
              left: geldChip.left - karte.left,
              top: geldChip.top - karte.top,
              width: geldChip.width,
              height: geldChip.height,
              child: Container(
                key: const Key('belohnung_geld'),
                color: Colors.amber,
              ),
            ),
          Positioned(
            left: knoepfe.left - karte.left,
            top: knoepfe.top - karte.top,
            width: knoepfe.width,
            height: knoepfe.height,
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const Key('dialog-nochmal'),
                    onPressed: () {},
                    child: const Text('Nochmal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    key: const Key('dialog-weiter'),
                    onPressed: () {},
                    child: const Text('Weiter!'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Acht repräsentative Bildschirmfotos (alle drei Phone-Quer-Größen und
/// Tablet 1280×800 für „Münzen sortieren“ und den Ergebnis-Dialog „Geschafft!“,
/// ≤ 8 Bilder je Paket) – kein Prüfkriterium, darf keinen Test scheitern lassen.
Future<void> _fotoFuerGeldstadt(
  WidgetTester tester,
  Pruefgroesse groesse,
) async {
  final name = switch (groesse.name) {
    'quer_844x390' => 'ap4-01-geldstadt-844x390',
    'quer_926x428' => 'ap4-02-geldstadt-926x428',
    'quer_736x414' => 'ap4-03-geldstadt-736x414',
    'tablet_quer_1280x800' => 'ap4-04-geldstadt-1280x800',
    _ => null,
  };
  if (name != null) await _foto(tester, name);
}

Future<void> _fotoFuerDialog(WidgetTester tester, Pruefgroesse groesse) async {
  final name = switch (groesse.name) {
    'quer_844x390' => 'ap4-05-ergebnis-dialog-844x390',
    'quer_926x428' => 'ap4-06-ergebnis-dialog-926x428',
    'quer_736x414' => 'ap4-07-ergebnis-dialog-736x414',
    'tablet_quer_1280x800' => 'ap4-08-ergebnis-dialog-1280x800',
    _ => null,
  };
  if (name != null) await _foto(tester, name);
}

/// Bildschirmfoto nach `build/abnahme-bilder/` – kein Prüfkriterium, ein
/// misslungenes Foto lässt den Test nicht scheitern.
Future<void> _foto(WidgetTester tester, String name) async {
  try {
    await fotografieren(tester, name);
  } on TestFailure catch (fehler) {
    printOnFailure('Bildschirmfoto „$name“ nicht entstanden: $fehler');
  }
}

/// Projektverzeichnis (mit `pubspec.yaml`), von `flutter test` aus nach oben
/// gesucht.
Directory _projekt() {
  var verzeichnis = Directory.current.absolute;
  while (true) {
    if (File('${verzeichnis.path}/pubspec.yaml').existsSync()) {
      return verzeichnis;
    }
    final eltern = verzeichnis.parent;
    if (eltern.path == verzeichnis.path) {
      fail(
        'Kein Projektverzeichnis mit pubspec.yaml oberhalb von '
        '${Directory.current.path} gefunden.',
      );
    }
    verzeichnis = eltern;
  }
}

/// Pixelmaße einer PNG-Datei aus dem IHDR-Chunk (Bytes 16–23).
({int breite, int hoehe}) _pngGroesse(File datei) {
  final kopf = datei.readAsBytesSync().sublist(0, 24);
  expect(kopf.sublist(0, 8), [
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
  ], reason: '${datei.path} ist keine PNG-Datei.');
  final bytes = ByteData.sublistView(kopf);
  return (breite: bytes.getUint32(16), hoehe: bytes.getUint32(20));
}

/// Extrahiert den Körper einer lokalen Hilfsfunktion `Future<void> [name](…){…}`
/// über ausgewogene geschweifte Klammern.
String? _helferAbschnitt(String code, String name) {
  final start = code.indexOf('Future<void> $name(');
  if (start < 0) return null;
  final oeffnen = code.indexOf('{', start);
  if (oeffnen < 0) return null;
  var tiefe = 0;
  for (var i = oeffnen; i < code.length; i++) {
    final zeichen = code[i];
    if (zeichen == '{') {
      tiefe++;
    } else if (zeichen == '}') {
      tiefe--;
      if (tiefe == 0) return code.substring(start, i + 1);
    }
  }
  return null;
}

/// Prüft je `testWidgets`-Block einer Golden-Suite, ob jeder Golden-Vergleich
/// direkt `erwarteErweiterteLayoutRegeln(` oder einen der [gepruefteHelfer]
/// aufruft.
({int goldenTests, List<String> ohneCheck}) _pruefeGoldenSuiteMitLayoutCheck(
  File datei, {
  List<String> gepruefteHelfer = const [],
}) {
  final code = ohneKommentare(datei.readAsStringSync());
  final bloecke = code.split(RegExp(r'\btestWidgets\s*\('));
  final goldenMuster = RegExp(r'\bmatchesGoldenFile\s*\(');
  var goldenTests = 0;
  final ohneCheck = <String>[];

  for (var i = 1; i < bloecke.length; i++) {
    final block = bloecke[i];
    if (!goldenMuster.hasMatch(block) || block.contains('abnahme-bilder')) {
      continue;
    }
    goldenTests++;
    final hatCheck =
        block.contains('erwarteErweiterteLayoutRegeln(') ||
        gepruefteHelfer.any((h) => block.contains('$h('));
    if (!hatCheck) {
      final titel =
          RegExp(r'''['"]([^'"]+)['"]''').firstMatch(block)?.group(1) ??
          'Block #$i';
      ohneCheck.add('${datei.uri.pathSegments.last}: $titel');
    }
  }
  return (goldenTests: goldenTests, ohneCheck: ohneCheck);
}
