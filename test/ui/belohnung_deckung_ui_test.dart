import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/dialog_karte.dart';

import '../helfer/bekannte_befunde.dart';
import '../helfer/pruefgroessen.dart';
import '../helfer/screen_pruefer.dart';
import 'helpers/spiel_oeffnen.dart';
import 'helpers/ui_checks.dart';

/// Belohnung nach dem Einkaufen in der echten App (UI-Überholung 2, Teil 2 –
/// AP5, Akzeptanzkriterium 7): Die Belohnungs-Karte lässt keinen Inhalt des
/// Minispiels dahinter durchscheinen; der Abdunkler bleibt.
///
/// Die Belohnung wird über den echten Ablauf geöffnet (Einkauf komplett
/// spielen: Apfel wählen, mit 2 € bezahlen, Wechselgeld holen) – in beiden
/// Querformat-Prüfgrößen (1280×800, 1920×1200 – die App läuft fest im
/// Querformat, Issue „Spielstand sicher speichern, …“, AP7), nach Ende
/// aller Animationen:
///
/// - Die Karte ist eine [DialogKarte] (deckende Unterlage) mit eigenem Key –
///   derselbe Baustein, den `test/unit/belohnung_deckung_test.dart` mit dem
///   Pixel-Nachweis (grüner vs. roter Screen dahinter) prüft.
/// - Kosmo sitzt mit 12 dp Abstand über der Karte, nicht auf ihrer Ecke
///   (Kriterium 5); Kosmo und Karte liegen vollständig im Bild.
/// - Der Screen-Prüfer meldet für die Elemente der Belohnung keinen Befund;
///   der AP5-Eintrag „Kosmo schwebt über der Ecke der Belohnungs-Karte“ ist
///   aus der Befund-Liste entfernt.
/// - „Nochmal“ und „Weiter!“ bleiben bedienbar (≥ 56 dp hoch, unverdeckt).
void main() {
  const karte = Key('belohnung_karte');
  const kosmo = Key('belohnung_kosmo');
  final overlay = find.byKey(const Key('belohnung'));

  group('AP5 – Belohnungs-Dialog deckt ab', () {
    for (final groesse in pruefgroessen) {
      testWidgets(
        'AK7 Belohnung — ${groesse.name}: Karte ist eine DialogKarte, Kosmo '
        '12 dp über der Karte, Screen-Prüfer ohne Befund, Knöpfe bedienbar',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          alsAufloesung(tester, groesse.groesse);
          await belohnungOeffnen(tester);
          waechter.stoppen();

          expect(
            tester.hasRunningAnimations,
            isFalse,
            reason:
                'Alle Feier-Animationen sind endlich – geprüft wird der '
                'Endzustand.',
          );

          // Kriterium 7: Die Karte ist eine DialogKarte mit deckender Unterlage.
          final dialogKarte = find.descendant(
            of: overlay,
            matching: find.byType(DialogKarte),
          );
          expect(
            dialogKarte,
            findsOneWidget,
            reason:
                'Die Belohnungs-Karte der echten App ist eine DialogKarte – '
                'derselbe Baustein wie im Deckungs-Nachweis '
                '(test/unit/belohnung_deckung_test.dart).',
          );
          expect(
            find.byKey(karte),
            findsOneWidget,
            reason: 'Die Karte trägt ihren eigenen Key (belohnung_karte).',
          );
          expect(
            tester.widget<DialogKarte>(dialogKarte).key,
            karte,
            reason: 'Der Key sitzt an der DialogKarte selbst.',
          );
          expect(
            find.text('Geschafft!'),
            findsOneWidget,
            reason: 'Titel, Sterne und Zähler stehen unverändert in der Karte.',
          );

          // Kriterium 5: Kosmo 12 dp über der Karte, mittig; alles im Bild.
          final kosmoRect = tester.getRect(find.byKey(kosmo));
          final kartenRect = tester.getRect(find.byKey(karte));
          final bildschirm = Offset.zero & groesse.groesse;
          expect(
            kartenRect.top - kosmoRect.bottom,
            closeTo(AppSpacing.s12, 0.5),
            reason:
                'Kosmo sitzt mit dem Mindestabstand über der Karte (vorher '
                'schwebte er über der linken oberen Ecke).',
          );
          expect(
            kosmoRect.center.dx,
            closeTo(kartenRect.center.dx, 0.5),
            reason: 'Kosmo steht mittig über der Karte.',
          );
          expect(
            kosmoRect.overlaps(kartenRect),
            isFalse,
            reason: 'Kosmo überdeckt keinen Teil der Karte.',
          );
          for (final (name, rect) in [
            ('Kosmo', kosmoRect),
            ('Karte', kartenRect),
          ]) {
            expect(
              bildschirm.contains(rect.topLeft) &&
                  bildschirm.contains(rect.bottomRight),
              isTrue,
              reason:
                  '$name ($rect) liegt vollständig im Bild ($bildschirm) – '
                  'die Belohnung wird in keiner Prüfgröße abgeschnitten.',
            );
          }

          // Der Screen-Prüfer: Der AP5-Eintrag ist aus der Befund-Liste
          // entfernt – jeder Befund an einem Element der Belohnung wäre rot.
          final befunde = await pruefeScreen(
            tester,
            screen: 'belohnung ${groesse.name}',
            modal: overlay,
          );
          final erlaubt = <String>{
            ...?bekannteBefunde['belohnung']?.keys,
            ...ausnahmen.keys,
          };
          final unerwartet = befunde
              .where((b) => !erlaubt.contains(b.schluessel))
              .toList();
          expect(
            unerwartet,
            isEmpty,
            reason:
                'Neuer Befund im Minispiel mit Belohnung (beheben): '
                '${befundeAlsQuelltext(unerwartet)}',
          );
          // Eingrenzung auf die Elemente der Belohnung (die Kosmo-Leiste des
          // Minispiels darunter hat ihren dokumentierten Ausnahme-Eintrag).
          final anDerBelohnung = befunde
              .where(
                (b) =>
                    !ausnahmen.containsKey(b.schluessel) &&
                    (b.schluessel.contains('belohnung') ||
                        b.schluessel.contains('kosmo.png')),
              )
              .toList();
          expect(
            anDerBelohnung,
            isEmpty,
            reason:
                'Keine Überlappung, kein knapper Abstand der Elemente der '
                'Belohnung: ${anDerBelohnung.join(', ')}',
          );

          // Bedienbarkeit unverändert: „Nochmal“ und „Weiter!“ ≥ 56 dp hoch.
          pruefeInteraktiv(
            tester,
            finder: find.byKey(const Key('belohnung_nochmal_button')),
            name: 'Nochmal-Button',
            minHoehe: AppTouch.comfort,
          );
          pruefeInteraktiv(
            tester,
            finder: find.byKey(const Key('belohnung_weiter_button')),
            name: 'Weiter-Button',
            minHoehe: AppTouch.comfort,
          );
          expect(
            find.byKey(const Key('spiel_zurueck_button')).hitTestable(),
            findsNothing,
            reason: 'Das Minispiel darunter bleibt gesperrt (Abdunkler-Overlay).',
          );
          waechter.pruefen();
        },
      );
    }

    test(
      'Die Befund-Liste führt keinen AP5-Eintrag mehr für die Belohnung',
      () {
        for (final eintrag
            in (bekannteBefunde['belohnung'] ?? const {}).entries) {
          expect(
            eintrag.value.contains('AP5'),
            isFalse,
            reason:
                '„${eintrag.key}“ ist AP5 zugeordnet, aber noch als offen '
                'gelistet – AP5 behoben, Eintrag entfernen (Liste schrumpft).',
          );
        }
      },
    );
  });
}
