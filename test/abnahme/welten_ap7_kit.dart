import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/ui/screens/minigames/einkaufsladen/einkaufsladen_bezahlen.dart';
import 'package:muenzrakete/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart';
import 'package:muenzrakete/ui/screens/minigames/sparabenteuer/sparabenteuer_werfen.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/spiel_uhr.dart';
import 'package:muenzrakete/ui/widgets/ware.dart';

import 'welten_ap5_kit.dart';

/// Werkzeugkasten der Abnahme zu AP7 (Issue „Sechs neue Welten, Fortschritt
/// je Welt, Raketenteile und Schwierigkeit nach Alter“): Schwierigkeit der
/// drei bisherigen Minispiele nach Alter.
///
/// Die Abläufe starten die echte App mit der echten Datei-Persistenz über den
/// Werkzeugkasten von AP5 ([Ap5Lauf]). Dazu kommen die Schritte, die AP7
/// braucht: die Spiel-Uhr lesen ([Ap7Schritte.uhrSichtbar],
/// [Ap7Schritte.uhrSekunden], [Ap7Schritte.pruefeUhr]) und prüfen, dass die
/// Minispiele ohne Tastatur und mit Bildern spielbar bleiben. Die Minispiele
/// selbst lösen die Abläufe **ohne jede feste Erwartung an die Spielwerte**
/// über die Schritte des Werkzeugkastens AP5 ([Ap5Lauf.einkaufsladenLoesen],
/// [Ap5Lauf.sparabenteuerLoesen]): Das Kind liest vom Bildschirm, was offen
/// ist ([Ap5Lauf.textIn], [Ap5Lauf.schluesselMitPraefix],
/// [Ap5Lauf.geldCent]), und legt die passende Münze.

/// Die drei bisherigen Minispiele der ersten Welt mit ihrem Weg ab der
/// Übersicht und dem Satz, mit dem Kosmo das Kind beim Start empfängt.
const List<
  ({String kurz, String ort, String karte, String screen, String intro})
>
ap7Spiele = [
  (
    kurz: 'geldstadt',
    ort: Welt1Orte.geldstadt,
    karte: 'spiel_karte_${GeldstadtSortieren.idWert}',
    screen: 'spiel_screen_${GeldstadtSortieren.idWert}',
    intro: KosmoTexte.geldstadtZuordnen,
  ),
  (
    kurz: 'einkaufsladen',
    ort: Welt1Orte.einkaufsladen,
    karte: 'spiel_karte_${EinkaufsladenBezahlen.idWert}',
    screen: 'spiel_screen_${EinkaufsladenBezahlen.idWert}',
    intro: KosmoTexte.einkaufsladenWaehlen,
  ),
  (
    kurz: 'sparabenteuer',
    ort: Welt1Orte.bank,
    karte: 'bank_minigame_karte',
    screen: 'spiel_screen_${SparAbenteuerWerfen.idWert}',
    intro: KosmoTexte.sparabenteuerAnleitung,
  ),
];

/// Die Schritte der AP7-Abnahme auf einem laufenden [Ap5Lauf].
extension Ap7Schritte on Ap5Lauf {
  /// Steht die Spiel-Uhr im offenen Minispiel?
  bool uhrSichtbar() => find.byKey(SpielUhr.schluessel).evaluate().isNotEmpty;

  /// Die Zahl, die die Uhr gerade zeigt (Sekunden); `null` ohne Uhr.
  int? uhrSekunden() {
    final zahl = find.byKey(const Key('spiel_uhr_sekunden'));
    if (zahl.evaluate().isEmpty) return null;
    return int.parse(tester.widget<Text>(zahl).data!);
  }

  /// Prüft die Uhr, wie ein Kind sie sieht (R10, Entwurf Abschnitt 4): groß
  /// genug zum Erkennen (≥ 48 dp), vollständig auf dem Bildschirm, ohne
  /// Überlappung mit dem Zurück-Knopf – und ohne Worte: eine Zahl und ein
  /// Balken.
  void pruefeUhr(String wo) {
    final uhr = find.byKey(SpielUhr.schluessel);
    expect(uhr, findsOneWidget, reason: '$wo: Die Uhr steht im Minispiel.');
    final rechteck = tester.getRect(uhr);
    expect(
      rechteck.height,
      greaterThanOrEqualTo(AppTouch.min),
      reason: '$wo: Die Uhr ist mindestens 48 dp hoch.',
    );
    expect(
      rechteck.width,
      greaterThanOrEqualTo(AppTouch.min),
      reason: '$wo: Die Uhr ist mindestens 48 dp breit.',
    );
    final flaeche = Offset.zero & bildschirm;
    expect(
      flaeche.contains(rechteck.topLeft) &&
          flaeche.contains(rechteck.bottomRight),
      isTrue,
      reason:
          '$wo: Die Uhr liegt vollständig auf dem Bildschirm '
          '($rechteck).',
    );
    final zurueck = tester.getRect(
      find.byKey(const Key('spiel_zurueck_button')),
    );
    expect(
      zurueck.overlaps(rechteck),
      isFalse,
      reason: '$wo: Die Uhr überlappt den Zurück-Knopf nicht.',
    );
    expect(
      find.byKey(const Key('spiel_uhr_sekunden')),
      findsOneWidget,
      reason: '$wo: Die Uhr zeigt die Zeit als Zahl.',
    );
    expect(
      find.byKey(const Key('spiel_uhr_balken')),
      findsOneWidget,
      reason: '$wo: Die Uhr zeigt die Zeit als Balken – ohne Worte.',
    );
    final texte = find.descendant(of: uhr, matching: find.byType(Text));
    for (final element in texte.evaluate()) {
      final daten = (element.widget as Text).data;
      expect(
        daten,
        matches(RegExp(r'^\d+$')),
        reason:
            '$wo: In der Uhr steht nur eine Zahl, kein Satz '
            '($daten) – Zeitdruck ist ohne Lesen ablesbar.',
      );
    }
  }

  /// Verlässt das offene Minispiel ohne es zu spielen (Zurück im Spiel,
  /// Zurück im Ort) und steht wieder in der Übersicht.
  Future<void> spielVerlassen() async {
    await tester.tap(find.byKey(const Key('spiel_zurueck_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ort_zurueck_button')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('welt_zurueck_button')),
      findsOneWidget,
      reason: 'Das Kind steht wieder in der Übersicht.',
    );
  }

  /// Lässt die Uhr des offenen Minispiels ablaufen: pumpt Sekunde um Sekunde,
  /// bis Kosmo den Satz [KosmoTexte.zeitUm] gesagt hat – höchstens
  /// [maximal] Sekunden.
  Future<void> uhrAblaufenLassen({int maximal = 60}) async {
    for (
      var sekunde = 0;
      sekunde < maximal && !sprache.hatGesprochen(KosmoTexte.zeitUm);
      sekunde++
    ) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(
      sprache.hatGesprochen(KosmoTexte.zeitUm),
      isTrue,
      reason:
          'Nach höchstens $maximal Sekunden ist die Uhr abgelaufen und '
          'Kosmo sagt „${KosmoTexte.zeitUm}“.',
    );
  }

  /// Öffnet das Minispiel [spiel] über die Übersicht und prüft, dass es
  /// offen ist.
  Future<void> ap7MinispielOeffnen(
    ({String kurz, String ort, String karte, String screen, String intro})
    spiel,
  ) async {
    await minispielOeffnen(spiel.ort, find.byKey(Key(spiel.karte)));
    expect(
      find.byKey(Key(spiel.screen)),
      findsOneWidget,
      reason: 'Das Minispiel „${spiel.kurz}“ ist offen.',
    );
  }

  /// Prüft, dass im offenen Minispiel nichts zu tippen oder zu lesen ist,
  /// was eine Tastatur bräuchte: kein Textfeld, kein Eingabe-Client.
  void pruefeOhneTastatur(String wo) {
    expect(
      find.byType(TextField),
      findsNothing,
      reason: '$wo: Kein Textfeld – das Kind tippt und zieht nur.',
    );
    expect(
      find.byType(EditableText),
      findsNothing,
      reason: '$wo: Kein Eingabefeld – keine Tastatur.',
    );
    expect(
      tester.testTextInput.hasAnyClients,
      isFalse,
      reason: '$wo: Keine Tastatur angemeldet.',
    );
  }

  /// Prüft, dass jede Warenkarte im Regal ein Bild trägt – das Kind erkennt
  /// die Ware, ohne ihren Namen zu lesen.
  void pruefeWarenMitBild(String wo) {
    final waren = schluesselMitPraefix('ware');
    expect(waren, isNotEmpty, reason: '$wo: Das Regal zeigt Waren.');
    for (final ware in waren) {
      expect(
        find.descendant(
          of: find.byKey(Key('ware_$ware')),
          matching: find.byType(WareBild),
        ),
        findsOneWidget,
        reason: '$wo: Die Ware „$ware“ ist als Bild zu erkennen.',
      );
    }
  }

  /// Prüft, dass jedes Geldstück mit dem Schlüssel-Präfix [praefix] als
  /// Bild (Münze oder Schein) zu erkennen ist.
  void pruefeGeldMitBild(String praefix, String wo) {
    final werte = schluesselMitPraefix(praefix);
    expect(werte, isNotEmpty, reason: '$wo: Es liegen Geldstücke ($praefix).');
    for (final wert in werte) {
      expect(
        find.descendant(
          of: find.byKey(Key('${praefix}_$wert')),
          matching: find.byType(GeldStueckWidget),
        ),
        findsWidgets,
        reason: '$wo: Das Geldstück $wert ist als Bild zu erkennen.',
      );
    }
  }
}
