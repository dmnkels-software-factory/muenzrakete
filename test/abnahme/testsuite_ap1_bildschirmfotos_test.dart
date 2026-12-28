import 'package:flutter/widgets.dart' show Key;
import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';

import '../helfer/pruefgroessen.dart';
import '../ui/helpers/spiel_oeffnen.dart';
import '../ui/helpers/ui_checks.dart' show alsAufloesung;
import 'ui2t2_kit.dart' show fotografieren;

/// Bildschirmfotos zu AP1 (Issue „Testsuite verschlanken“ – Akzeptanzkriterium
/// 3): Der normale Lauf vergleicht seit AP1 je Screen genau ein Golden, in der
/// Auflösung der Zielgeräte (1920×1200). Diese Datei spielt dieselben Abläufe
/// wie die Golden-Tests der Entwicklung und fotografiert die Screens in
/// genau dieser Auflösung nach `build/abnahme-bilder/` – für den Blick des
/// Owners: So sieht der Screen im normalen Lauf aus, unverändert zur App.
///
/// Die Fotos sind kein Prüfkriterium – ein misslungenes Foto lässt keinen
/// Test scheitern. Die Abläufe selbst tippen und ziehen wie ein Kind und
/// prüfen nach jedem Schritt, dass der Screen steht.
///
/// Zwei Abläufe, acht Fotos (höchstens acht je Paket):
/// - Erster Start → Charakter erstellen → Spielwelt → Geldstadt → Minispiel
///   „Münzen sortieren“.
/// - Garderobe → Bank → 5 € einzahlen → Sparziel-Feier; dazu die Level-Feier
///   über der Spielwelt (die beiden Feiern haben seit AP1 ein Golden in
///   1920×1200).
///
/// Die übrigen Screens (Start-Begrüßung, Einkaufsladen, Sparabenteuer,
/// Belohnung) liegen als Goldens des normalen Laufs unter
/// `test/ui/goldens/*_quer_1920x1200.png`.
///
/// Die Fotos heißen `ap1-01-…` bis `ap1-08-…` (in der Reihenfolge der beiden
/// Abläufe): Ein früheres Issue hatte ebenfalls ein Paket AP1, dessen Fotos
/// `ap1-altstand-…` heißen – die Ziffern sortieren diese acht Bilder in der
/// alphabetischen Ausgabe vor jenen, damit keines abgeschnitten wird.
void main() {
  // Die Fotos werden immer geschrieben (nicht verglichen).
  autoUpdateGoldenFiles = true;

  // Deterministische Aufgaben für die Geldstadt, wie in den Golden-Tests.
  setUp(GeldstadtSortieren.rundeZuruecksetzen);

  testWidgets(
    'AP1: Erster Start → Charakter erstellen → Spielwelt → Geldstadt → '
    'Minispiel „Münzen sortieren“ – die Screens im normalen Lauf, in der '
    'Auflösung der Zielgeräte (1920×1200)',
    (tester) async {
      alsAufloesung(tester, aufloesungNormal.groesse);
      expect(
        tester.view.physicalSize,
        aufloesungNormal.groesse,
        reason:
            'Das Foto entsteht in 1920×1200 – der Auflösung des normalen '
            'Laufs (Akzeptanzkriterium 3).',
      );

      // 1. Erster Start ohne Spielstand: die Charakter-Erstellung.
      await appStarten(tester);
      expect(
        find.byKey(const Key('charakter_auswahl_karte')),
        findsOneWidget,
        reason: 'Ohne Spielstand startet die App in der Charakter-Erstellung.',
      );
      await _foto(tester, 'ap1-01-start-erstellung');

      // 2. „Fertig – los geht's!“ → Altersabfrage → die Spielwelt.
      await erstenCharakterErstellen(tester);
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Das Kind steht in der Spielwelt.',
      );
      await _foto(tester, 'ap1-02-spielwelt');

      // 3. Die Geldstadt-Kachel öffnet den Ort mit der Auswahl-Karte.
      await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('ort_screen_geldstadt')),
        findsOneWidget,
        reason: 'Die Kachel der Spielwelt öffnet die Geldstadt.',
      );
      expect(
        find.byKey(const Key('spiel_karte_geldstadt_sortieren')),
        findsOneWidget,
        reason: 'Im Ort steht die Auswahl-Karte des Minispiels.',
      );
      await _foto(tester, 'ap1-03-ort-geldstadt');

      // 4. Die Auswahl-Karte startet das Minispiel.
      await tester.tap(
        find.byKey(const Key('spiel_karte_geldstadt_sortieren')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('spiel_screen_geldstadt_sortieren')),
        findsOneWidget,
        reason: 'Die Auswahl-Karte öffnet das Minispiel.',
      );
      await _foto(tester, 'ap1-04-minispiel-geldstadt');
    },
  );

  testWidgets(
    'AP1: Garderobe → Bank → 5 € einzahlen → Sparziel-Feier; dazu die '
    'Level-Feier – die Screens im normalen Lauf, in der Auflösung der '
    'Zielgeräte (1920×1200)',
    (tester) async {
      alsAufloesung(tester, aufloesungNormal.groesse);
      expect(
        tester.view.physicalSize,
        aufloesungNormal.groesse,
        reason:
            'Das Foto entsteht in 1920×1200 – der Auflösung des normalen '
            'Laufs (Akzeptanzkriterium 3).',
      );

      // 1. Garderobe über den Garderoben-Knopf der Spielwelt (Level 2: Der
      //    Hut ist frei).
      await garderobeOeffnen(tester, xp: 100);
      expect(
        find.byKey(const Key('ankleide_screen')),
        findsOneWidget,
        reason: 'Der Garderoben-Knopf öffnet die Garderobe.',
      );
      await _foto(tester, 'ap1-05-garderobe');

      // 2. Die Bank mit 5,00 € Taschengeld und leerem Sparschwein (Ziel 5 €).
      await bankOeffnen(tester, taschengeldCent: 500, sparzielCent: 500);
      expect(
        find.byKey(const Key('ort_screen_bank')),
        findsOneWidget,
        reason: 'Die Bank-Kachel öffnet die Bank.',
      );
      await _foto(tester, 'ap1-06-bank');

      // 3. Das Kind zahlt 5 € ein – das Sparziel ist erreicht, die Feier
      //    steht.
      await ziehe(
        tester,
        find.byKey(const Key('geldsack_500')),
        find.byKey(const Key('sparschwein_einzahlen')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.text('Dein Sparziel ist erreicht!'),
        findsOneWidget,
        reason: 'Die Einzahlung erreicht das Sparziel – die Feier erscheint.',
      );
      await _foto(tester, 'ap1-07-bank-feier');

      // 4. Die Level-Feier: App mit fälligem, ungefeiertem Aufstieg öffnen.
      await levelFeierOeffnen(tester);
      expect(
        find.byKey(const Key('levelup_feier')),
        findsOneWidget,
        reason: 'Der ungefeierte Aufstieg wird in der Spielwelt gefeiert.',
      );
      await _foto(tester, 'ap1-08-level-feier');
    },
  );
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
