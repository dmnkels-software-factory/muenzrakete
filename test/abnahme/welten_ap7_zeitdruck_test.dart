import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/spiel_uhr.dart';

import '../helfer/alters_abfrage.dart' show alterAendern;
import 'welten_ap5_kit.dart';
import 'welten_ap7_kit.dart';

/// Abnahme AP7 (Issue „Sechs neue Welten, Fortschritt je Welt, Raketenteile
/// und Schwierigkeit nach Alter“) – Zeitdruck der drei bisherigen Minispiele
/// nach Alter (Teil 1 des Pakets).
///
/// - AK1: „Einkaufsladen, Geldstadt und Bank/Sparabenteuer passen Beträge,
///   Münzen, Auswahlmöglichkeiten und **Zeitdruck** der Altersstufe an.“
/// - AK2: „Für Alter 6 und Alter 10 gelten die Schwierigkeitswerte aus den
///   Annahmen.“ – Annahme A2: 6–7 Jahre **kein Zeitdruck**, 8–9 leichter,
///   10 **spürbarer Zeitdruck**.
///
/// Gespielt wie ein Kind auf dem Fire HD 10 (quer) – mit der echten App und
/// der echten Datei-Persistenz (`DateiPersistenz` auf `IoDateisystem`) in
/// einem echten Temporärverzeichnis als „Gerätespeicher“ (Werkzeugkasten
/// AP5): Das Kind legt mit 6 Jahren einen Charakter an, öffnet nacheinander
/// Geldstadt, Einkaufsladen und Sparabenteuer (keine Uhr), ändert im
/// Charakterbogen sein Alter auf 8 (Uhr in allen drei Spielen) und auf 10
/// (die Uhr bleibt deutlich kürzer als mit 8 – spürbarer Zeitdruck), lässt
/// im Sparabenteuer die Uhr ablaufen (Kosmo sagt es, die Uhr beginnt von
/// vorn, das Spiel lässt sich zu Ende spielen und endet in der Belohnung),
/// startet die App neu (Alter 10 und die Uhr bleiben).
///
/// Die Beträge, Münzen und Auswahlmöglichkeiten je Altersstufe prüft
/// `welten_ap7_werte_test.dart`.
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium.
void main() {
  autoUpdateGoldenFiles = true;
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'AK1, AK2 (Zeitdruck): Neues Kind (6) öffnet Geldstadt, Einkaufsladen und Sparabenteuer → keine Uhr, Kosmo erklärt per Sprachausgabe → ändert im Charakterbogen auf 8 → in allen drei Spielen die Uhr → ändert auf 10 → die Uhr ist in allen drei Spielen deutlich kürzer (spürbarer Zeitdruck) → im Sparabenteuer läuft die Uhr ab: Kosmo sagt es per Sprachausgabe, die Uhr beginnt von vorn, das Spiel endet in der Belohnung, danach keine Uhr → Neustart: Alter 10 und die Uhr bleiben',
    (tester) async {
      final lauf = Ap5Lauf.starten(tester);
      await lauf.neuesKind(6);

      // 1. Alter 6: kein Zeitdruck (A2) – in keinem der drei Minispiele
      //    steht eine Uhr, auch nicht nach einigen Sekunden im Spiel; Kosmo
      //    erklärt jedes Spiel per Sprachausgabe.
      for (final spiel in ap7Spiele) {
        await lauf.ap7MinispielOeffnen(spiel);
        expect(
          find.byKey(SpielUhr.schluessel),
          findsNothing,
          reason: 'AK2: Alter 6 – „${spiel.kurz}“ hat keinen Zeitdruck '
              '(A2: kein Zeitdruck).',
        );
        await tester.pump(const Duration(seconds: 5));
        expect(
          find.byKey(SpielUhr.schluessel),
          findsNothing,
          reason: 'AK2: Alter 6 – auch nach 5 Sekunden im „${spiel.kurz}“ '
              'erscheint keine Uhr.',
        );
        expect(
          lauf.sprache.hatGesprochen(spiel.intro),
          isTrue,
          reason: 'AK3: Kosmo erklärt „${spiel.kurz}“ per Sprachausgabe '
              '(ohne Lesen).',
        );
        if (spiel.kurz == 'sparabenteuer') {
          await lauf.fotografieren('ap7-${spiel.kurz}-alter6-ohne-uhr');
        }
        await lauf.spielVerlassen();
      }

      // 2. Alter 8: leichter Zeitdruck – in allen drei Spielen steht die Uhr
      //    (Zahl und Balken, ≥ 48 dp, ohne Überlappung).
      await alterAendern(tester, 8);
      await lauf.warteAufDatei((d) => d['alter'] == 8, 'Das Alter 8');
      final sekundenMit8 = <String, int>{};
      for (final spiel in ap7Spiele) {
        await lauf.ap7MinispielOeffnen(spiel);
        lauf.pruefeUhr('Alter 8 – „${spiel.kurz}“');
        sekundenMit8[spiel.kurz] = lauf.uhrSekunden()!;
        expect(
          sekundenMit8[spiel.kurz],
          greaterThan(0),
          reason: 'AK1: Alter 8 – die Uhr im „${spiel.kurz}“ zeigt eine '
              'Zeit über null.',
        );
        if (spiel.kurz == 'sparabenteuer') {
          await lauf.fotografieren('ap7-sparabenteuer-alter8-uhr');
        }
        await lauf.spielVerlassen();
      }

      // 3. Alter 10: spürbarer Zeitdruck (A2) – die Uhr steht in allen drei
      //    Spielen und bleibt deutlich unter der Zeit mit 8 Jahren.
      await alterAendern(tester, 10);
      await lauf.warteAufDatei((d) => d['alter'] == 10, 'Das Alter 10');
      for (final spiel in ap7Spiele) {
        await lauf.ap7MinispielOeffnen(spiel);
        lauf.pruefeUhr('Alter 10 – „${spiel.kurz}“');
        final sekunden = lauf.uhrSekunden()!;
        expect(
          sekunden,
          lessThan(sekundenMit8[spiel.kurz]!),
          reason: 'AK2: Alter 10 – die Uhr im „${spiel.kurz}“ ist kürzer als '
              'mit 8 ($sekunden s < ${sekundenMit8[spiel.kurz]} s): '
              'spürbarer statt leichter Zeitdruck.',
        );
        expect(
          sekunden,
          lessThanOrEqualTo(30),
          reason: 'AK2: Alter 10 – die Uhr im „${spiel.kurz}“ gibt höchstens '
              '30 Sekunden ($sekunden s): Der Zeitdruck ist spürbar.',
        );
        if (spiel.kurz == 'einkaufsladen') {
          await lauf.fotografieren('ap7-einkaufsladen-alter10-uhr');
        }
        await lauf.spielVerlassen();
      }

      // 4. Alter 10, Sparabenteuer: Die Uhr läuft ab.
      final bank = ap7Spiele[2];
      await lauf.ap7MinispielOeffnen(bank);
      expect(
        lauf.sprache.hatGesprochen(KosmoTexte.zeitUm),
        isFalse,
        reason: 'Vor dem Ablauf hat Kosmo nichts zur Uhr gesagt.',
      );
      final voll = lauf.uhrSekunden()!;
      await lauf.uhrAblaufenLassen();
      expect(
        find.text(KosmoTexte.zeitUm),
        findsOneWidget,
        reason: 'AK3: Kosmo sagt nach dem Ablauf in der Sprechblase, dass die '
            'Uhr von vorn beginnt – ohne Vorwurf.',
      );
      expect(
        find.byKey(SpielUhr.schluessel),
        findsOneWidget,
        reason: 'AK1: Nach dem Ablauf bleibt die Uhr da und beginnt von vorn.',
      );
      expect(
        lauf.uhrSekunden(),
        greaterThanOrEqualTo(voll),
        reason: 'AK1: Die Uhr ist nach dem Ablauf wieder voll '
            '(≥ $voll s, gezeigt: ${lauf.uhrSekunden()} s).',
      );
      await lauf.fotografieren('ap7-sparabenteuer-alter10-uhr-abgelaufen');

      // 5. Das Spiel läuft weiter und endet in der Belohnung – ohne Abzug
      //    des Spielgelds, das Kind gespeichert hat; danach keine Uhr mehr.
      await lauf.sparabenteuerLoesen();
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason: 'AK3: Nach dem Ablauf lässt sich das Sparabenteuer zu Ende '
            'spielen – die Belohnung erscheint.',
      );
      expect(
        find.byKey(SpielUhr.schluessel),
        findsNothing,
        reason: 'AK1: Nach Spielende steht keine Uhr mehr.',
      );
      await lauf.zurueckInDieUebersicht();
      await lauf.levelFeierWegWennDa();
      await lauf.warteAufDatei(
        (d) => lauf.dateiGeschaffteOrte(WeltId.welt1).contains(Welt1Orte.bank),
        'Der geschaffte Ort Bank nach dem Spiel mit abgelaufener Uhr',
      );
      final datei = lauf.hauptdateiLesen()!;
      expect(
        datei['sparschweinCent'],
        greaterThan(0),
        reason: 'AK3: Das Spielgeld aus dem Sparabenteuer ist im Sparschwein '
            '(kein Abzug nach dem Ablauf der Uhr).',
      );

      // 6. Neustart: Alter 10 bleibt, die Uhr auch.
      await lauf.appOeffnen();
      expect(
        find.byKey(const Key('alters_abfrage_screen')),
        findsNothing,
        reason: 'Nach dem Neustart fragt die App das Alter nicht erneut ab.',
      );
      expect(
        lauf.hauptdateiLesen()!['alter'],
        10,
        reason: 'Alter 10 überlebt den Neustart.',
      );
      for (final spiel in ap7Spiele) {
        await lauf.ap7MinispielOeffnen(spiel);
        lauf.pruefeUhr('Neustart mit Alter 10 – „${spiel.kurz}“');
        expect(
          lauf.uhrSekunden(),
          lessThanOrEqualTo(30),
          reason: 'AK2: Nach dem Neustart gilt für „${spiel.kurz}“ weiter '
              'der spürbare Zeitdruck des 10-jährigen Kindes.',
        );
        await lauf.spielVerlassen();
      }

      expect(tester.takeException(), isNull, reason: 'Kein Fehler im Spiel.');
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );
}
