import 'dart:io';

import 'package:flutter/rendering.dart' show RenderParagraph;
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
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/alters_abfrage.dart';
import '../helfer/pruefgroessen.dart';
import 'ui2t2_kit.dart' show fotografieren;
import 'ui_kit.dart';

/// Abnahme AP1 – „Münze antippen und Hinweis zum Ziehen bekommen“ (Issue
/// „Münze nur angetippt: keine Hilfe, dass man ziehen muss“).
///
/// Ein Kind (6) tippt im Minispiel eine Münze an, statt sie zu ziehen – bislang
/// passierte nichts. Jetzt sagt Kosmo „Halte die Münze fest und zieh sie mit
/// dem Finger!“ – sichtbar in der Blase und gesprochen –, ohne einen Fehler zu
/// zählen oder einen Betrag zu ändern; das Ziehen bleibt wie bisher.
///
/// Gespielt wird wie ein Kind: App öffnen → Charakter → Alter → Spielwelt →
/// Ort → Minispiel (Bank: Spielwelt → Bank-Kachel). In **jedem** Spiel mit
/// ziehbaren Münzen wird eine Münze angetippt, dann gezogen und das Spiel
/// fehlerfrei zu Ende gespielt: Drei volle Sterne beweisen, dass der Tipp
/// keinen Fehler gezählt hat. Die Sprachausgabe und die Töne laufen über die
/// Fakes der App (`FakeSpeechService.aufrufe`, `FakeSoundService.abgespielt`).
/// Ein Quelltext-Test stellt sicher, dass die Liste der Spiele vollständig
/// ist: Jede Datei unter `lib/`, die ein Zieh-Stück baut, muss hier gespielt
/// werden.
///
/// Akzeptanzkriterien:
/// - **AK1:** Tipp zeigt und spricht den Hinweis; kein Fehler, kein Betrag.
/// - **AK2:** Ziehen funktioniert wie bisher.
/// - **AK3:** Der Hinweis wirkt in allen Spielen mit ziehbaren Münzen, auch
///   in der Bank.
///
/// Bildschirmfotos nach `build/abnahme-bilder/` (kein Prüfkriterium).
void main() {
  autoUpdateGoldenFiles = true;

  /// Ein Tipp darf keinen Fehler auslösen: Diese Kosmo-Tipps meldet ein Spiel
  /// nur nach einem echten Fehler (falsche Kiste, zu große Münze, zu viel
  /// Wechselgeld) – zusammen mit [SoundEffekt.hinweis].
  const fehlerTipps = [
    KosmoTexte.geldstadtTippKiste,
    KosmoTexte.geldstadtTippRechts,
    KosmoTexte.geldstadtTippLinks,
    KosmoTexte.einkaufsladenTippZuViel,
    KosmoTexte.sparabenteuerTippZuGross,
  ];

  /// Die Geldstadt beginnt jede Runde mit Set 1 der Altersstufe (mit 7 Jahren:
  /// 1 €, 2 €, 5 €).
  setUp(GeldstadtSortieren.rundeZuruecksetzen);

  /// Der Zusatz-Hinweis-Kanal ist eine Instanz der App: Vor jedem Test ist er
  /// leer, damit nichts aus einem früheren Test nachwirkt.
  setUp(KosmoZusatzHinweis.instanz.zuruecksetzen);

  // ---- AK1 + AK2 + AK3: Bank -----------------------------------------------

  testWidgets(
    'Bank auf 1920×1200: Tipp auf die Münze im Geldsack zeigt und spricht '
    'Kosmos Hinweis zum Ziehen, Kontostand bleibt, kein Fehler; danach zahlen '
    'Ziehen und Einzahlen wie bisher (AK1, AK2, AK3)',
    (tester) async {
      alsAufloesung(tester, querGross.groesse);
      final sprache = FakeSpeechService();
      final sound = FakeSoundService();
      await _bankOeffnen(
        tester,
        sprache: sprache,
        sound: sound,
        taschengeldCent: 200,
        sparzielCent: 500,
      );
      expect(
        find.byKey(const Key('geldsack_200')),
        findsOneWidget,
        reason: 'Das Taschengeld (2 €) liegt als ziehbare Münze im Geldsack.',
      );

      // Der Tipp: Kosmo sagt, wie man zieht – der Kontostand steht still.
      final vorher = _protokoll(sprache, sound);
      await _tippe(tester, 'geldsack_200');
      _pruefeTippZeigtHinweis(
        tester,
        screenSchluessel: 'ort_screen_bank',
        anleitung: KosmoTexte.bank,
        vorher: vorher,
        sprache: sprache,
        sound: sound,
        fehlerTipps: fehlerTipps,
      );
      _pruefeKontostand(
        tester,
        '0,00 € / 5,00 €',
        muenze: 'geldsack_200',
        wo: 'nach dem Tipp',
      );
      expect(
        find.byKey(const Key('geldsack_leer')),
        findsNothing,
        reason: 'AK1: Der Tipp hat nichts aus dem Geldsack genommen.',
      );
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'AK1: Der Tipp hat nichts eingezahlt – keine Feier.',
      );
      await _foto(tester, 'ap1-bank-muenze-angetippt');

      // Der Zug: Er das Ziehen zahlt ein – wie bisher.
      await _ziehe(tester, 'geldsack_200', 'sparschwein_einzahlen');
      expect(
        find.text('2,00 € / 5,00 €'),
        findsOneWidget,
        reason: 'AK2: Das Ziehen zahlt die Münze wie bisher ein.',
      );
      expect(
        find.byKey(const Key('geldsack_leer')),
        findsOneWidget,
        reason: 'AK2: Der Geldsack ist nach der Einzahlung leer.',
      );
      expect(
        find.text(KosmoTexte.zieheMuenze),
        findsNothing,
        reason: 'AK2: Nach dem Zug verschwindet der Zieh-Hinweis.',
      );
      expect(
        find.text(KosmoTexte.bank),
        findsOneWidget,
        reason: 'Nach dem Zug zeigt Kosmo wieder seine Bank-Anleitung.',
      );
      expect(
        sprache.aufrufe.skip(vorher.sprache),
        [KosmoTexte.zieheMuenze],
        reason: 'AK2: Der Zug liest die Anleitung nicht erneut vor.',
      );
    },
  );

  testWidgets(
    'Bank im Phone-Querformat 844×390: Tipp auf den kompakt gestapelten '
    'Geldsack (zwei 2-€-Münzen mit Anzahl-Abzeichen) und auf die einzelne '
    'Münze danach zeigt und spricht den Hinweis, danach zahlen Ziehen und '
    'Einzahlen wie bisher (AK1, AK2, AK3)',
    (tester) async {
      _phoneQuer(tester);
      final sprache = FakeSpeechService();
      final sound = FakeSoundService();
      // 4,00 € = 2 €, 2 €: Die zwei 2-€-Münzen liegen im kompakten Geldsack
      // als ein Zieh-Objekt mit Abzeichen „2×“.
      await _bankOeffnen(
        tester,
        sprache: sprache,
        sound: sound,
        taschengeldCent: 400,
        sparzielCent: 500,
      );
      expect(
        find.byKey(const Key('geldsack_anzahl_200')),
        findsOneWidget,
        reason: 'Der kompakte Geldsack stapelt die zwei 2-€-Münzen.',
      );

      final vorher = _protokoll(sprache, sound);
      await _tippe(tester, 'geldsack_200');
      _pruefeTippZeigtHinweis(
        tester,
        screenSchluessel: 'ort_screen_bank',
        anleitung: KosmoTexte.bank,
        vorher: vorher,
        sprache: sprache,
        sound: sound,
        fehlerTipps: fehlerTipps,
      );
      _pruefeKontostand(
        tester,
        '0,00 € / 5,00 €',
        muenze: 'geldsack_200',
        wo: 'nach dem Tipp im Phone-Querformat',
      );
      expect(
        find.byKey(const Key('geldsack_anzahl_200')),
        findsOneWidget,
        reason: 'AK1: Der Tipp lässt den Stapel unberührt (weiter „2×“).',
      );
      await _foto(tester, 'ap1-bank-phone-muenze-angetippt');

      await _ziehe(tester, 'geldsack_200', 'sparschwein_einzahlen');
      expect(
        find.text('2,00 € / 5,00 €'),
        findsOneWidget,
        reason: 'AK2: Das Ziehen zahlt genau eine der beiden Münzen ein.',
      );
      expect(
        find.text(KosmoTexte.zieheMuenze),
        findsNothing,
        reason: 'AK2: Nach dem Zug verschwindet der Zieh-Hinweis.',
      );

      // Nach dem Zug bleibt eine einzelne 2-€-Münze: Der Stapel löst sich auf,
      // die Münze liegt nun als einzelnes kompaktes Zieh-Stück ohne Abzeichen –
      // auch dieses bekommt den Hinweis.
      expect(
        find.byKey(const Key('geldsack_anzahl_200')),
        findsNothing,
        reason: 'AK2: Der Stapel ist nach dem Zug auf eine Münze geschrumpft.',
      );
      expect(
        find.byKey(const Key('geldsack_200')),
        findsOneWidget,
        reason: 'Die zweite 2-€-Münze liegt noch im Geldsack.',
      );
      final vorZweitemTipp = _protokoll(sprache, sound);
      await _tippe(tester, 'geldsack_200');
      _pruefeTippZeigtHinweis(
        tester,
        screenSchluessel: 'ort_screen_bank',
        anleitung: KosmoTexte.bank,
        vorher: vorZweitemTipp,
        sprache: sprache,
        sound: sound,
        fehlerTipps: fehlerTipps,
      );
      _pruefeKontostand(
        tester,
        '2,00 € / 5,00 €',
        muenze: 'geldsack_200',
        wo: 'nach dem zweiten Tipp',
      );

      // Der zweite Zug: Auch nach dem Tipp lässt sich die Münze ziehen.
      await _ziehe(tester, 'geldsack_200', 'sparschwein_einzahlen');
      expect(
        find.text('4,00 € / 5,00 €'),
        findsOneWidget,
        reason: 'AK2: Auch die letzte Münze lässt sich nach dem Tipp ziehen.',
      );
      expect(
        find.byKey(const Key('geldsack_leer')),
        findsOneWidget,
        reason: 'AK2: Der Geldsack ist nach der zweiten Einzahlung leer.',
      );
    },
  );

  // ---- AK1 + AK2 + AK3: Münzen sortieren (Geldstadt) ------------------------

  testWidgets(
    'Münzen sortieren auf 1920×1200: Tipp auf die 2-€-Münze zeigt und spricht '
    'Kosmos Hinweis zum Ziehen, alle Stücke bleiben, kein Fehler; danach '
    'klappt Zuordnen und Sortieren wie bisher und die Runde bringt drei Sterne '
    '(AK1, AK2, AK3)',
    (tester) async {
      alsAufloesung(tester, querGross.groesse);
      final sprache = FakeSpeechService();
      final sound = FakeSoundService();
      await _minispielOeffnen(
        tester,
        sprache: sprache,
        sound: sound,
        ort: 'geldstadt',
        spielKarte: 'geldstadt_sortieren',
        screen: 'spiel_screen_geldstadt_sortieren',
      );
      expect(
        find.byKey(const Key('phase_zuordnen')),
        findsOneWidget,
        reason: 'Die Runde beginnt mit dem Zuordnen.',
      );
      for (final cent in const [100, 200, 500]) {
        expect(
          find.byKey(Key('geldstueck_$cent')),
          findsOneWidget,
          reason: 'Mit 7 Jahren liegen 1 €, 2 € und 5 € oben (fehlend: $cent).',
        );
      }

      // Der Tipp auf die 2-€-Münze.
      final vorher = _protokoll(sprache, sound);
      await _tippe(tester, 'geldstueck_200');
      _pruefeTippZeigtHinweis(
        tester,
        screenSchluessel: 'spiel_screen_geldstadt_sortieren',
        anleitung: KosmoTexte.geldstadtZuordnen,
        vorher: vorher,
        sprache: sprache,
        sound: sound,
        fehlerTipps: fehlerTipps,
      );
      expect(
        find.byKey(const Key('phase_zuordnen')),
        findsOneWidget,
        reason: 'AK1: Der Tipp wechselt die Phase nicht.',
      );
      for (final cent in const [100, 200, 500]) {
        expect(
          find.byKey(Key('geldstueck_$cent')),
          findsOneWidget,
          reason: 'AK1: Der Tipp hat kein Stück in eine Kiste gelegt ($cent).',
        );
      }
      await _foto(tester, 'ap1-muenzen-sortieren-muenze-angetippt');

      // Der Zug: Alle drei Stücke in ihre Kisten – die Phase wechselt.
      await _ziehe(tester, 'geldstueck_200', 'kiste_200');
      expect(
        find.byKey(const Key('geldstueck_200')),
        findsNothing,
        reason: 'AK2: Die angetippte Münze lässt sich danach ganz normal ziehen.',
      );
      await _ziehe(tester, 'geldstueck_100', 'kiste_100');
      await _ziehe(tester, 'geldstueck_500', 'kiste_500');
      expect(
        find.byKey(const Key('phase_sortieren')),
        findsOneWidget,
        reason: 'AK2: Nach dem Zuordnen beginnt das Sortieren wie bisher.',
      );
      expect(
        find.text(KosmoTexte.geldstadtSortieren),
        findsOneWidget,
        reason: 'Kosmo erklärt die Sortier-Phase.',
      );
      expect(
        find.text(KosmoTexte.zieheMuenze),
        findsNothing,
        reason: 'Mit dem neuen Hinweis der Phase weicht der Zieh-Hinweis.',
      );

      // Das Sortieren: ins Regal – die Runde endet fehlerfrei.
      await _ziehe(tester, 'geldstueck_100', 'fach_0');
      await _ziehe(tester, 'geldstueck_200', 'fach_1');
      await _ziehe(tester, 'geldstueck_500', 'fach_2');
      _pruefeFehlerfreieRunde(tester, 'Münzen sortieren');
      expect(
        sprache.aufrufe.where((t) => t == KosmoTexte.zieheMuenze),
        hasLength(1),
        reason: 'AK1: Der Hinweis wurde über die ganze Runde genau einmal '
            'gesprochen – beim Tipp.',
      );
    },
  );

  // ---- AK1 + AK2 + AK3: Einkaufen ------------------------------------------

  testWidgets(
    'Einkaufen auf 1920×1200: Tipp auf die Münze im Beutel und auf das '
    'Wechselgeld in der Schublade zeigt und spricht Kosmos Hinweis zum Ziehen, '
    'Kasse bleibt unverändert, kein Fehler; danach klappen Bezahlen und '
    'Wechselgeld wie bisher und die Runde bringt drei Sterne (AK1, AK2, AK3)',
    (tester) async {
      alsAufloesung(tester, querGross.groesse);
      final sprache = FakeSpeechService();
      final sound = FakeSoundService();
      await _minispielOeffnen(
        tester,
        sprache: sprache,
        sound: sound,
        ort: 'einkaufsladen',
        spielKarte: 'einkaufsladen_bezahlen',
        screen: 'spiel_screen_einkaufsladen_bezahlen',
      );
      await _tippe(tester, 'ware_apfel');
      expect(
        find.byKey(const Key('phase_bezahlen')),
        findsOneWidget,
        reason: 'Die Ware ist gewählt – die Bezahl-Phase steht.',
      );

      // Der Tipp auf die Münze im Beutel.
      var vorher = _protokoll(sprache, sound);
      await _tippe(tester, 'geldstueck_200');
      _pruefeTippZeigtHinweis(
        tester,
        screenSchluessel: 'spiel_screen_einkaufsladen_bezahlen',
        anleitung: KosmoTexte.einkaufsladenBezahlen,
        vorher: vorher,
        sprache: sprache,
        sound: sound,
        fehlerTipps: fehlerTipps,
      );
      expect(
        find.text('noch 1,00 €'),
        findsOneWidget,
        reason: 'AK1: Der Tipp zahlt nichts – die Kasse zeigt den vollen Preis.',
      );
      expect(
        find.byKey(const Key('phase_bezahlen')),
        findsOneWidget,
        reason: 'AK1: Der Tipp wechselt die Phase nicht.',
      );
      expect(
        find.byKey(const Key('geldstueck_200')),
        findsOneWidget,
        reason: 'AK1: Die Münze liegt noch im Beutel.',
      );
      await _foto(tester, 'ap1-einkaufen-muenze-angetippt');

      // Der Zug: Die 2-€-Münze auf die Kasse – Wechselgeld-Phase.
      await _ziehe(tester, 'geldstueck_200', 'kasse');
      expect(
        find.byKey(const Key('phase_wechselgeld')),
        findsOneWidget,
        reason: 'AK2: Das Bezahlen funktioniert wie bisher.',
      );
      expect(
        find.text(KosmoTexte.einkaufsladenWechselgeld),
        findsOneWidget,
        reason: 'Kosmo erklärt die Wechselgeld-Phase.',
      );
      expect(
        find.text(KosmoTexte.zieheMuenze),
        findsNothing,
        reason: 'Mit dem neuen Hinweis der Phase weicht der Zieh-Hinweis.',
      );

      // Auch das Wechselgeld in der Schublade ist eine ziehbare Münze.
      vorher = _protokoll(sprache, sound);
      await _tippe(tester, 'schublade_100');
      _pruefeTippZeigtHinweis(
        tester,
        screenSchluessel: 'spiel_screen_einkaufsladen_bezahlen',
        anleitung: KosmoTexte.einkaufsladenWechselgeld,
        vorher: vorher,
        sprache: sprache,
        sound: sound,
        fehlerTipps: fehlerTipps,
      );
      expect(
        find.byKey(const Key('phase_wechselgeld')),
        findsOneWidget,
        reason: 'AK1: Der Tipp auf die Schublade holt kein Wechselgeld.',
      );

      // Der Zug: 1 € Wechselgeld zurück – die Runde endet fehlerfrei.
      await _ziehe(tester, 'schublade_100', 'wechselgeld_fach');
      _pruefeFehlerfreieRunde(tester, 'Einkaufen');
    },
  );

  // ---- AK1 + AK2 + AK3: Sparabenteuer --------------------------------------

  testWidgets(
    'Sparabenteuer auf 1920×1200: Tipp auf die 5-€-Ablenk-Münze zeigt und '
    'spricht Kosmos Hinweis zum Ziehen statt des Fehlers, Sparziel bleibt, kein '
    'Fehler; danach wirft das Ziehen die Münzen wie bisher ins Schwein und die '
    'Runde bringt drei Sterne (AK1, AK2, AK3)',
    (tester) async {
      alsAufloesung(tester, querGross.groesse);
      final sprache = FakeSpeechService();
      final sound = FakeSoundService();
      await _minispielOeffnen(
        tester,
        sprache: sprache,
        sound: sound,
        ort: 'bank',
        spielKarte: 'sparabenteuer_werfen',
        screen: 'spiel_screen_sparabenteuer_werfen',
      );
      expect(
        find.text('noch 3,00 €'),
        findsOneWidget,
        reason: 'Mit 7 Jahren: Runde 3 € aus 2 € und 1 € plus Ablenk-Münze 5 €.',
      );
      for (final cent in const [100, 200, 500]) {
        expect(
          find.byKey(Key('geldstueck_$cent')),
          findsOneWidget,
          reason: 'Alle drei Münzen liegen oben (fehlend: $cent).',
        );
      }

      // Der Tipp auf die 5-€-Münze: kein Fehler-Tipp, sondern der Zieh-Hinweis.
      final vorher = _protokoll(sprache, sound);
      await _tippe(tester, 'geldstueck_500');
      _pruefeTippZeigtHinweis(
        tester,
        screenSchluessel: 'spiel_screen_sparabenteuer_werfen',
        anleitung: KosmoTexte.sparabenteuerAnleitung,
        vorher: vorher,
        sprache: sprache,
        sound: sound,
        fehlerTipps: fehlerTipps,
      );
      expect(
        find.text('noch 3,00 €'),
        findsOneWidget,
        reason: 'AK1: Der Tipp wirft nichts – das Sparziel steht noch.',
      );
      await _foto(tester, 'ap1-sparabenteuer-muenze-angetippt');

      // Der Zug: 2 € und 1 € ins Schwein – die Runde ist voll.
      await _ziehe(tester, 'geldstueck_200', 'sparschwein_einzahlen');
      expect(
        find.text('noch 1,00 €'),
        findsOneWidget,
        reason: 'AK2: Das Ziehen wirft die Münze wie bisher ins Schwein.',
      );
      expect(
        find.byKey(const Key('geldstueck_200')),
        findsNothing,
        reason: 'AK2: Die Münze liegt nicht mehr in der Reihe.',
      );
      await _ziehe(tester, 'geldstueck_100', 'sparschwein_einzahlen');
      _pruefeFehlerfreieRunde(tester, 'Sparabenteuer');
      expect(
        sprache.aufrufe,
        isNot(contains(KosmoTexte.sparabenteuerTippZuGross)),
        reason: 'AK1: Der Tipp auf die zu große Münze war kein Fehler.',
      );
    },
  );

  // ---- AK3: Die Liste der Spiele ist vollständig ------------------------------

  test(
    'Jede Stelle unter lib/, die ein Zieh-Stück baut, gehört zu einem der vier '
    'hier gespielten Spiele und reicht den Hinweis weiter (AK3)',
    () {
      // Die Bausteine selbst sind kein Spiel: [GameDragItem] liefert den
      // Hinweis nur, wenn ein Spiel ihn reicht; die Münze (coin.dart) tut das
      // als Standard.
      const bausteine = {
        'lib/ui/widgets/game_drag_item.dart',
        'lib/ui/widgets/coin.dart',
      };
      // Die Spiele, die diese Datei oben über den echten Weg spielt (Tipp →
      // Hinweis, danach Ziehen).
      const gespielt = {
        'lib/ui/screens/places/bank/bank.dart': 'Bank',
        'lib/ui/screens/minigames/geldstadt/geldstadt_sortieren.dart':
            'Münzen sortieren',
        'lib/ui/screens/minigames/einkaufsladen/einkaufsladen_bezahlen.dart':
            'Einkaufen',
        'lib/ui/screens/minigames/sparabenteuer/sparabenteuer_werfen.dart':
            'Sparabenteuer',
      };
      // Ein Aufruf eines Zieh-Bausteins („GameDragItem<int>(…“ oder
      // „ZiehbaresGeldstueck(…“) im ausführbaren Code.
      final aufruf = RegExp(r'\b(?:GameDragItem<[^>]+>|ZiehbaresGeldstueck)\s*\(');
      final direkt = RegExp(r'\bGameDragItem<');
      // Pfad → baut die Datei ein GameDragItem direkt (statt über die Münze)?
      final gefunden = <String, bool>{};
      for (final datei in _libDateien()) {
        final pfad = _relativ(datei);
        if (bausteine.contains(pfad)) continue;
        final code = _ohneKommentare(datei.readAsStringSync());
        if (aufruf.hasMatch(code)) gefunden[pfad] = direkt.hasMatch(code);
      }

      final ohneSpiel = gefunden.keys.where((d) => !gespielt.containsKey(d));
      final nichtMehrDa = gespielt.keys.where((d) => !gefunden.containsKey(d));
      expect(
        ohneSpiel.toList(),
        isEmpty,
        reason: 'AK3: „Alle Spiele mit ziehbaren Münzen“ heißt: Jede Datei unter '
            'lib/, die ein Zieh-Stück baut, wird in dieser Datei über den '
            'echten Weg gespielt (Tipp → Hinweis, danach Ziehen). Baut ein '
            'Zieh-Stück, hat aber keinen Ablauf hier: $ohneSpiel '
            '(Gespielt: ${gespielt.keys.toList()}).',
      );
      expect(
        nichtMehrDa.toList(),
        isEmpty,
        reason: 'AK3: Diese Datei spielt ein Spiel, das kein Zieh-Stück mehr '
            'baut – der Ablauf gehört dann entfernt: $nichtMehrDa.',
      );
      for (final eintrag in gefunden.entries) {
        if (!eintrag.value) continue;
        expect(
          _ohneKommentare(
            File('${_projektVerzeichnis().path}/${eintrag.key}')
                .readAsStringSync(),
          ),
          contains('beimAntippen:'),
          reason: 'AK3: „${eintrag.key}“ baut ein GameDragItem direkt – ohne '
              'beimAntippen bekäme die Münze dort keinen Hinweis (nur '
              'ZiehbaresGeldstueck hat ihn als Standard).',
        );
      }
    },
  );
}

// ---- Gemeinsame Abläufe und Helfer ------------------------------------------

/// Länge der Sprach- und Ton-Protokolle vor dem Tipp.
typedef _Protokoll = ({int sprache, int sound});

_Protokoll _protokoll(FakeSpeechService sprache, FakeSoundService sound) =>
    (sprache: sprache.aufrufe.length, sound: sound.abgespielt.length);

/// Phone-Querformat (844×390 dp) mit Safe-Area-Insets (Notch, Home-Balken) –
/// das Format des Owner-Berichts (Pixel 7 Pro quer): Die Bank baut dort den
/// kompakten Geldsack.
void _phoneQuer(WidgetTester tester) {
  const insets = FakeViewPadding(left: 47, top: 24, right: 47, bottom: 34);
  tester.view.physicalSize = phoneQuer844.groesse;
  tester.view.devicePixelRatio = 1.0;
  tester.view.padding = insets;
  tester.view.viewPadding = insets;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
}

/// Startet die App mit den zählenden Fakes (Sprache, Ton) und einer Persistenz.
Future<void> _appStarten(
  WidgetTester tester, {
  required FakeSpeechService sprache,
  required FakeSoundService sound,
  InMemoryPersistence? persistenz,
}) async {
  await tester.pumpWidget(
    MuenzRaketeApp(
      sound: sound,
      sprache: sprache,
      persistenz: persistenz ?? InMemoryPersistence(),
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

/// Erster Start wie ein Kind ihn erlebt: Raketen-Button → Kosmo fragt das
/// Alter (7 Jahre, jüngste Stufe) → Spielwelt.
Future<void> _charakterUndStart(WidgetTester tester, {int alter = 7}) async {
  expect(
    find.byKey(const Key('start_button')),
    findsOneWidget,
    reason: 'Ohne Spielstand startet die App in der Charakter-Erstellung.',
  );
  await _tippe(tester, 'start_button');
  await alterBeantworten(tester, alter);
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  expect(
    find.byKey(const Key('welt_zurueck_button')),
    findsOneWidget,
    reason: 'Nach dem Raketen-Start steht das Kind in der Spielwelt.',
  );
}

/// Spielwelt → Ort ([ort]) → Minispiel ([spielKarte]) über die echten Kacheln;
/// [screen] ist der Key des Minispiel-Screens.
Future<void> _minispielOeffnen(
  WidgetTester tester, {
  required FakeSpeechService sprache,
  required FakeSoundService sound,
  required String ort,
  required String spielKarte,
  required String screen,
}) async {
  await _appStarten(tester, sprache: sprache, sound: sound);
  await _charakterUndStart(tester);
  await _tippe(tester, 'ort_karte_$ort');
  expect(
    find.byKey(Key('ort_screen_$ort')),
    findsOneWidget,
    reason: 'Die Kachel öffnet den Ort „$ort“.',
  );
  await _tippe(tester, 'spiel_karte_$spielKarte');
  expect(
    find.byKey(Key(screen)),
    findsOneWidget,
    reason: 'Die Auswahl-Karte muss das Minispiel öffnen.',
  );
}

/// Öffnet die Bank über den echten Ablauf: Spielstand mit Taschengeld und
/// Sparziel → App startet in der Spielwelt → Bank-Kachel. Kosmo begrüßt.
Future<void> _bankOeffnen(
  WidgetTester tester, {
  required FakeSpeechService sprache,
  required FakeSoundService sound,
  required int taschengeldCent,
  required int sparzielCent,
}) async {
  final persistenz = InMemoryPersistence();
  final stand = GameState(
    persistenz: persistenz,
    taschengeldCent: taschengeldCent,
    sparzielCent: sparzielCent,
  );
  await stand.charakterErstellen(const Character());
  await stand.alterSetzen(7); // mit Alter startet die App direkt (AP2)
  await _appStarten(
    tester,
    sprache: sprache,
    sound: sound,
    persistenz: persistenz,
  );
  await _tippe(tester, 'ort_karte_bank');
  expect(
    find.byKey(const Key('ort_screen_bank')),
    findsOneWidget,
    reason: 'Die Bank-Kachel muss die Bank öffnen.',
  );
  expect(
    find.text(KosmoTexte.bank),
    findsOneWidget,
    reason: 'Kosmo begrüßt in der Bank mit seiner Anleitung.',
  );
}

/// Tippt das Element mit Key [schluessel] an – wie ein Finger, der ohne zu
/// ziehen wieder abhebt – und wartet die Rückmeldung ab.
Future<void> _tippe(WidgetTester tester, String schluessel) async {
  final finder = find.byKey(Key(schluessel));
  expect(
    finder.hitTestable(),
    findsOneWidget,
    reason: '„$schluessel“ muss antippbar sein (sichtbar, nicht verdeckt).',
  );
  await tester.tap(finder);
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

/// Zieht das Element [von] auf [zu] (Drag-and-drop) und wartet die Animation.
Future<void> _ziehe(WidgetTester tester, String von, String zu) async {
  final start = tester.getCenter(find.byKey(Key(von)));
  final ziel = tester.getCenter(find.byKey(Key(zu)));
  await tester.dragFrom(start, ziel - start);
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
}

/// AK1 nach einem Tipp: Kosmo zeigt den Zieh-Hinweis **im offenen Screen**
/// (und nur dort – die eingehängten Bildschirme darunter bleiben stumm), hat
/// ihn genau einmal gesprochen, die [anleitung] verdrängt und keinen Fehler
/// ausgelöst: kein Fehler-Tipp, kein Hinweis-Sound.
void _pruefeTippZeigtHinweis(
  WidgetTester tester, {
  required String screenSchluessel,
  required String anleitung,
  required _Protokoll vorher,
  required FakeSpeechService sprache,
  required FakeSoundService sound,
  required List<String> fehlerTipps,
}) {
  final imScreen = find.descendant(
    of: find.byKey(Key(screenSchluessel)),
    matching: find.text(KosmoTexte.zieheMuenze),
  );
  expect(
    imScreen,
    findsOneWidget,
    reason: 'AK1: Nach dem Tipp auf die Münze steht Kosmos Hinweis '
        '„${KosmoTexte.zieheMuenze}“ in der Blase des offenen Screens '
        '„$screenSchluessel“.',
  );
  expect(
    find.text(KosmoTexte.zieheMuenze),
    findsOneWidget,
    reason: 'AK1: Nur der Kosmo des obersten Bildschirms zeigt den Hinweis.',
  );
  expect(
    find.text(anleitung),
    findsNothing,
    reason: 'AK1: Der Zieh-Hinweis verdrängt die Anleitung „$anleitung“.',
  );
  expect(
    sprache.aufrufe.skip(vorher.sprache),
    [KosmoTexte.zieheMuenze],
    reason: 'AK1: Der Hinweis wird genau einmal gesprochen (gesprochen wurde: '
        '${sprache.aufrufe.skip(vorher.sprache).toList()}).',
  );
  expect(
    sound.abgespielt.skip(vorher.sound),
    isNot(contains(SoundEffekt.hinweis)),
    reason: 'AK1: Ein Tipp ist kein Fehler – kein Hinweis-Sound.',
  );
  for (final tipp in fehlerTipps) {
    expect(
      find.text(tipp),
      findsNothing,
      reason: 'AK1: Der Tipp löst keinen Fehler-Tipp aus („$tipp“).',
    );
  }
  // Der Hinweis steht vollständig da – nicht mit Auslassung gekürzt.
  final blase = find.byKey(const Key('companion_text'));
  expect(
    blase,
    findsOneWidget,
    reason: 'AK1: Genau eine Sprechblase ist auf dem Bildschirm.',
  );
  expect(
    tester.widget<Text>(blase).data,
    KosmoTexte.zieheMuenze,
    reason: 'AK1: Die Blase zeigt den vollständigen Satz.',
  );
  expect(
    tester.renderObject<RenderParagraph>(blase).didExceedMaxLines,
    isFalse,
    reason: 'AK1: Der Hinweis passt vollständig in die Blase – keine '
        'Auslassung.',
  );
}

/// Der Kontostand der Bank steht auf [text] und die Münze [muenze] liegt noch.
void _pruefeKontostand(
  WidgetTester tester,
  String text, {
  required String muenze,
  required String wo,
}) {
  expect(
    find.text(text),
    findsOneWidget,
    reason: 'AK1: Der Kontostand steht $wo noch auf „$text“.',
  );
  expect(
    find.byKey(Key(muenze)),
    findsOneWidget,
    reason: 'AK1: Die angetippte Münze liegt $wo noch im Geldsack.',
  );
}

/// Die Runde ist mit der Belohnung zu Ende und alle drei Sterne sind voll –
/// der Tipp vorher hat keinen Fehler gezählt.
void _pruefeFehlerfreieRunde(WidgetTester tester, String spiel) {
  expect(
    find.byKey(const Key('belohnung')),
    findsOneWidget,
    reason: 'AK2: Die Runde „$spiel“ ist nach dem Ziehen zu Ende.',
  );
  for (var i = 0; i < 3; i++) {
    final stern = find.byKey(Key('belohnung_stern_$i'));
    expect(stern, findsOneWidget, reason: 'Die Belohnung zeigt Stern $i.');
    expect(
      tester.widget<SymbolBild>(stern).symbol,
      Symbol.stern,
      reason: 'AK1: Der Tipp auf die Münze hat in „$spiel“ keinen Fehler '
          'gezählt – alle drei Sterne sind voll.',
    );
  }
}

/// Bildschirmfoto nach `build/abnahme-bilder/` – kein Prüfkriterium, ein
/// misslungenes Foto lässt keinen Test scheitern.
Future<void> _foto(WidgetTester tester, String name) async {
  try {
    await fotografieren(tester, name);
  } catch (fehler) {
    printOnFailure('Bildschirmfoto „$name“ nicht entstanden: $fehler');
  }
}

// ---- Quelltext-Suche für AK3 -------------------------------------------------

/// Projektverzeichnis (mit `pubspec.yaml`), von `flutter test` aus nach oben
/// gesucht.
Directory _projektVerzeichnis() {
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

/// Alle Dart-Dateien unter `lib/`.
List<File> _libDateien() => Directory('${_projektVerzeichnis().path}/lib')
    .listSync(recursive: true)
    .whereType<File>()
    .where((datei) => datei.path.endsWith('.dart'))
    .toList();

/// Pfad relativ zum Projektverzeichnis, mit `/` auch unter Windows.
String _relativ(File datei) => datei.path
    .substring(_projektVerzeichnis().path.length + 1)
    .replaceAll('\\', '/');

/// Code ohne Kommentare (Zeilennummern bleiben erhalten) – Dokumentation
/// über die Bausteine zählt nicht als Aufruf.
String _ohneKommentare(String quelltext) => quelltext
    .replaceAllMapped(
      RegExp(r'/\*[\s\S]*?\*/'),
      (m) => List<String>.filled('\n'.allMatches(m[0]!).length, '\n').join(),
    )
    .split('\n')
    .map((zeile) => zeile.trimLeft().startsWith('//') ? '' : zeile)
    .join('\n');
