import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/ort_fortschritt.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/screens/places/wunschmond/eisdiele_screen.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/pruefgroessen.dart';
import 'helpers/ui_checks.dart';

/// Eisdiele auf dem Wunschmond (Issue „Sechs neue Welten mit 18 Minispielen“,
/// AP1 – Akzeptanzkriterien 4 und 5): Das Spiel lässt sich ohne Lesen spielen.
///
/// Nachbericht des Tests zu PR #33: Der „Los!“-Knopf lag als voll breiter
/// Button (`PrimaryCtaButton(vollerBreite: true)`) direkt in der `Row`
/// `eisdiele_knoepfe` – ohne Breitengrenze wurde er nicht gelayoutet
/// („BoxConstraints forces an infinite width“), die Eisdiele ließ sich nicht
/// starten; die „Nochmal“-Phase hatte dieselbe Struktur, und am letzten Tag
/// überdeckte der Tages-Satz („Mmmh, lecker!“) Kosmos Bewertung. Diese Tests
/// spielen den ganzen Ablauf auf beiden Tablet-Größen: Intro („Los!“) → Tage
/// mit „Eis kaufen“ / „Sparen“ → Misserfolg („Nochmal“) → neuer Versuch bis zur
/// Belohnung → zurück zum Wunschmond mit Häkchen; dazu mit 10 Jahren (acht
/// Tage, Eis 2 €) den freundlichen Hinweis ohne Geld. Jeder Knopf muss
/// gelayoutet (≥ 48 dp), treffbar und frei von Layout-Fehlern sein, und Kosmos
/// Sätze müssen vollständig in der Sprechblase stehen.
///
/// Review zu PR #33: Der „Nochmal“-Knopf der Belohnung tat nichts (die Logik
/// startete nur aus der Nochmal-Phase neu). Der letzte Test tippt ihn nach
/// dem Erfolg: Die Belohnung verschwindet, Tag 1 startet frisch, Kosmo
/// erklärt wieder, die zweite Runde feiert erneut mit eigenem Lohn, und
/// „Weiter“ führt zum Wunschmond mit Häkchen.
///
/// Hinweis des Tests zu PR #33: In der Nochmal-Phase fiel die Wunsch-Karte
/// auf den Platzhalter zurück, während Kosmo „Noch nicht genug für den
/// Wunsch!“ sagte. Jetzt bleibt der Wunsch dort stehen (Geschenk-Bild mit
/// dem Preis 4 € als Münzen), erst „Nochmal“ bringt den Platzhalter zurück.
void main() {
  final los = find.byKey(const Key('eisdiele_los'));
  final eisKaufen = find.byKey(const Key('eisdiele_eis_kaufen'));
  final sparen = find.byKey(const Key('eisdiele_sparen'));
  final nochmal = find.byKey(const Key('eisdiele_nochmal'));

  /// Öffnet die Eisdiele wie ein Kind: Spielstand mit drei geschafften Orten
  /// der ersten Welt → App startet in der Spielwelt → Wunschmond antippen →
  /// Kachel der Eisdiele antippen. Standardmäßig 7 Jahre (jüngste Stufe: fünf
  /// Tage, Eis 1 €, Wunsch 4 €); mit [alter] gilt eine andere Stufe.
  Future<void> eisdieleOeffnen(WidgetTester tester, {int alter = 7}) async {
    final persistenz = InMemoryPersistence();
    final stand = GameState(
      persistenz: persistenz,
      alter: alter,
      fortschritt: {
        WeltId.welt1: {
          for (final ort in Welt1Orte.alle)
            ort: const OrtFortschritt(geschafft: true, sterne: 3),
        },
      },
    );
    await stand.charakterErstellen(const Character());
    await tester.pumpWidget(
      MuenzRaketeApp(
        sound: FakeSoundService(),
        sprache: FakeSpeechService(),
        persistenz: persistenz,
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('planet_wunschmond')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('ort_karte_eisdiele')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ort_screen_eisdiele')),
      findsOneWidget,
      reason: 'Die Kachel der Eisdiele öffnet das Spiel.',
    );
  }

  /// Prüft, dass [knopf] gelayoutet ist: vorhanden, mindestens 48 × 48 dp
  /// und an der Mitte treffbar.
  void pruefeKnopf(WidgetTester tester, Finder knopf, String wo) {
    expect(knopf, findsOneWidget, reason: '$wo: Der Knopf steht da.');
    final rect = tester.getRect(knopf);
    expect(
      rect.width >= AppTouch.min && rect.height >= AppTouch.min,
      isTrue,
      reason: '$wo: Der Knopf ist ein Touch-Ziel ≥ 48 dp ($rect).',
    );
    expect(
      knopf.hitTestable(),
      findsOneWidget,
      reason: '$wo: Der Knopf ist treffbar.',
    );
  }

  /// Kosmos Satz steht vollständig in der Sprechblase (nicht gekürzt).
  void pruefeBlase(WidgetTester tester, String wo) {
    final absatz = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byKey(const Key('companion_text')),
        matching: find.byType(RichText),
      ),
    );
    expect(
      absatz.didExceedMaxLines,
      isFalse,
      reason:
          '$wo: Kosmos Satz in der Sprechblase ist nicht gekürzt '
          '(${zeilenVon(absatz)} Zeilen).',
    );
  }

  Future<void> tippen(WidgetTester tester, Finder knopf) async {
    await tester.tap(knopf);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Das Symbol des laufenden Tags (1-basiert) ist die Tipphand.
  void erwarteTag(WidgetTester tester, int tag, String wo) {
    expect(
      find.byKey(Key('eisdiele_tag_$tag')),
      findsOneWidget,
      reason: '$wo: Der Tag $tag steht in der Tages-Reihe.',
    );
    expect(
      tester.widget<SymbolBild>(find.byKey(Key('eisdiele_tag_$tag'))).symbol,
      Symbol.tippen,
      reason: '$wo: Tag $tag ist der laufende Tag.',
    );
  }

  /// Die Stücke der Münz-Reihe in [bereich] in Reihenfolge (Cent je Stück) –
  /// ob das Kind lauter 1-€-Stücke zählt (Stufen 1–2) oder die größte Münze
  /// sieht (ab Stufe 3); leer ohne Münzen.
  List<int> muenzenCentListe(WidgetTester tester, Finder bereich) {
    final stuecke = <int>[];
    for (var i = 0; ; i++) {
      final muenze = find.descendant(
        of: bereich,
        matching: find.byKey(Key('muenz_$i')),
      );
      if (muenze.evaluate().isEmpty) break;
      stuecke.add(tester.widget<GeldStueckWidget>(muenze).cent);
    }
    return stuecke;
  }

  for (final (name: groessenName, groesse: groesse) in zielAufloesungen) {
    final wo = 'Eisdiele auf $groessenName';
    testWidgets(
      'Eisdiele auf $groessenName: „Los!“ startet das Spiel, jeder Tag bietet '
      '„Eis kaufen“ und „Sparen“, nach einem Misserfolg startet „Nochmal“ neu, '
      'Sparen jeden Tag führt zur Belohnung und zurück zum Wunschmond mit '
      'Häkchen – ohne Layout-Fehler (AK4)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, groesse);
        await eisdieleOeffnen(tester);

        // Intro: „Los!“ ist gelayoutet und treffbar, Kosmo erklärt vollständig.
        pruefeKnopf(tester, los, '$wo, Intro');
        expect(
          find.descendant(
            of: los,
            matching: find.byWidgetPredicate(
              (w) => w is SymbolBild && w.symbol == Symbol.pfeilRechtsAktion,
            ),
          ),
          findsOneWidget,
          reason: '$wo, Intro: „Los!“ trägt den Koralle-Pfeil für den weißen '
              'Knopf – das weiße Play-Symbol wäre unsichtbar (PR #37).',
        );
        pruefeBlase(tester, '$wo, Intro');
        expect(
          find.text(KosmoTexte.eisdieleAnleitung),
          findsOneWidget,
          reason: '$wo, Intro: Kosmo erklärt das Spiel in der Blase.',
        );
        expect(
          eisKaufen,
          findsNothing,
          reason: '$wo, Intro: Vor „Los!“ gibt es keine Entscheidung.',
        );
        expect(
          sparen,
          findsNothing,
          reason: '$wo, Intro: Vor „Los!“ gibt es keine Entscheidung.',
        );

        // „Los!“ startet Tag 1 – die beiden Entscheidungs-Knöpfe stehen da.
        await tippen(tester, los);
        expect(
          los,
          findsNothing,
          reason: '$wo: Nach „Los!“ verschwindet der Start-Knopf.',
        );
        erwarteTag(tester, 1, wo);
        pruefeKnopf(tester, eisKaufen, '$wo, Tag 1');
        pruefeKnopf(tester, sparen, '$wo, Tag 1');
        expect(
          muenzenCentListe(tester, find.byKey(const Key('eisdiele_eis'))),
          [100],
          reason: '$wo, Tag 1: Das Eis kostet in Stufe 1 ein 1-€-Stück.',
        );
        expect(
          muenzenCentListe(tester, find.byKey(const Key('eisdiele_gespart'))),
          [100],
          reason:
              '$wo, Tag 1: Das Taschengeld des Tages liegt als ein 1-€-Stück '
              'im Schwein – ohne Lesen als „ein Euro“ zählbar.',
        );

        // Jeden Tag ein Eis (1 €): Am fünften Tag reicht nichts für den
        // Wunsch (4 €) – Kosmo bietet „Nochmal“ an, der Knopf ist gelayoutet.
        for (var tag = 1; tag <= 5; tag++) {
          expect(
            find.byKey(Key('eisdiele_tag_$tag')),
            findsOneWidget,
            reason: '$wo: Tag $tag läuft.',
          );
          await tippen(tester, eisKaufen);
        }
        expect(
          eisKaufen,
          findsNothing,
          reason: '$wo: Nach dem letzten Tag gibt es keine Entscheidung mehr.',
        );
        expect(
          sparen,
          findsNothing,
          reason: '$wo: Nach dem letzten Tag gibt es keine Entscheidung mehr.',
        );
        pruefeKnopf(tester, nochmal, '$wo, Nochmal');
        pruefeBlase(tester, '$wo, Nochmal');
        expect(
          find.text(KosmoTexte.eisdieleNochNichtGenug),
          findsOneWidget,
          reason: '$wo, Nochmal: Kosmo sagt, dass es nicht gereicht hat.',
        );

        // Hinweis des Tests zu PR #33: In der Nochmal-Phase bleibt der große
        // Wunsch stehen – als Geschenk-Bild mit dem Preis 4 € als Münzen –,
        // damit das Kind Wunschpreis und Sparschwein (3 €) vergleichen kann,
        // während Kosmo sagt, dass es nicht gereicht hat.
        final wunschKarte = find.byKey(const Key('eisdiele_wunsch'));
        expect(
          wunschKarte,
          findsOneWidget,
          reason: '$wo, Nochmal: Der große Wunsch bleibt stehen.',
        );
        expect(
          find.byKey(const Key('eisdiele_wunsch_platzhalter')),
          findsNothing,
          reason: '$wo, Nochmal: Kein Platzhalter mehr.',
        );
        expect(
          find.descendant(
            of: wunschKarte,
            matching: find.byWidgetPredicate(
              (w) => w is SymbolBild && w.symbol == Symbol.geschenk,
            ),
          ),
          findsOneWidget,
          reason:
              '$wo, Nochmal: Der Wunsch ist weiter als Geschenk zu erkennen.',
        );
        final wunschStuecke = muenzenCentListe(tester, wunschKarte);
        expect(
          wunschStuecke,
          [100, 100, 100, 100],
          reason:
              '$wo, Nochmal: Der Wunsch kostet weiter 4 € – in Stufe 1 als '
              'vier 1-€-Stücke wie das Gesparte im Schwein, zählbar ohne '
              'Wertzahl (Review PR #35).',
        );
        expect(
          wunschStuecke.fold(0, (a, b) => a + b),
          400,
          reason: '$wo, Nochmal: Die Münzen ergeben zusammen 4 €.',
        );
        expect(
          tester.getRect(wunschKarte).overlaps(tester.getRect(nochmal)),
          isFalse,
          reason:
              '$wo, Nochmal: Die Wunsch-Karte und der „Nochmal“-Knopf '
              'überlappen nicht.',
        );

        // „Nochmal“ startet frisch bei Tag 1 mit leerem Schwein – der Wunsch
        // wartet wieder bis Tag 3.
        await tippen(tester, nochmal);
        expect(
          nochmal,
          findsNothing,
          reason: '$wo: Nach „Nochmal“ verschwindet der Knopf.',
        );
        expect(
          find.byKey(const Key('eisdiele_wunsch_platzhalter')),
          findsOneWidget,
          reason:
              '$wo: In der neuen Runde ist der Platz wieder der Platzhalter.',
        );
        erwarteTag(tester, 1, wo);
        pruefeKnopf(tester, eisKaufen, '$wo, zweiter Versuch, Tag 1');
        pruefeKnopf(tester, sparen, '$wo, zweiter Versuch, Tag 1');

        // Fünf Tage sparen: Der Wunsch (4 €) ist erfüllt – Belohnung.
        for (var tag = 1; tag <= 5; tag++) {
          await tippen(tester, sparen);
        }
        expect(
          find.byKey(const Key('belohnung')),
          findsOneWidget,
          reason: '$wo: Sparen an allen fünf Tagen führt zur Belohnung.',
        );

        // Weiter: zurück zum Wunschmond, die Eisdiele trägt das Häkchen.
        await tippen(tester, find.byKey(const Key('belohnung_weiter_button')));
        expect(
          find.byKey(const Key('ort_screen_eisdiele')),
          findsNothing,
          reason: '$wo: „Weiter“ verlässt die Eisdiele.',
        );
        expect(
          find.byKey(const Key('ort_karte_eisdiele')),
          findsOneWidget,
          reason: '$wo: Das Kind steht wieder auf dem Wunschmond.',
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('ort_karte_eisdiele')),
            matching: find.byKey(const Key('ort_haken')),
          ),
          findsOneWidget,
          reason:
              '$wo: Die Eisdiele trägt das Häkchen – der Ort ist geschafft.',
        );
        waechter.pruefen();
      },
    );
  }

  testWidgets(
    'Eisdiele mit 10 Jahren auf dem Fire HD 10: acht Tage in der Kopfzeile, '
    'Eis kostet 2 € – am ersten Tag erklärt Kosmo ohne Geld freundlich, der Tag '
    'bleibt, und acht Tage sparen führen zur Belohnung (AK5)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      await eisdieleOeffnen(tester, alter: 10);
      const wo = 'Eisdiele mit 10 Jahren';

      // Acht Tages-Symbole, kein neuntes.
      expect(
        find.byKey(const Key('eisdiele_tag_8')),
        findsOneWidget,
        reason: '$wo: Die Kopfzeile zeigt acht Tage (Tabelle 1, Stufe 3).',
      );
      expect(
        find.byKey(const Key('eisdiele_tag_9')),
        findsNothing,
        reason: '$wo: Und keinen neunten Tag.',
      );
      expect(
        muenzenCentListe(tester, find.byKey(const Key('eisdiele_eis'))),
        [200],
        reason:
            '$wo: Ab Stufe 3 zeigt die Reihe die größte Münze zuerst – das '
            'Eis 2 € als ein 2-€-Stück neben der Ziffer, nicht gestückelt '
            '(Review PR #35).',
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('eisdiele_eis')),
          matching: find.byKey(const Key('muenz_reihe_ziffer')),
        ),
        findsOneWidget,
        reason: '$wo: Ab Stufe 3 steht die Ziffer neben dem Preis.',
      );
      pruefeKnopf(tester, los, '$wo, Intro');
      pruefeBlase(tester, '$wo, Intro');
      await tippen(tester, los);
      erwarteTag(tester, 1, wo);

      // Eis (2 €) am ersten Tag: Nur 1 € da – Kosmo erklärt, Tag 1 bleibt.
      await tippen(tester, eisKaufen);
      expect(
        find.text(KosmoTexte.eisdieleKeinGeld),
        findsOneWidget,
        reason: '$wo: Kosmo erklärt, dass das Geld nicht reicht.',
      );
      erwarteTag(tester, 1, wo);
      expect(
        eisKaufen,
        findsOneWidget,
        reason: '$wo: Das Kind darf weiter entscheiden.',
      );
      pruefeBlase(tester, '$wo, kein Geld');

      // Acht Tage sparen: 8 € ≥ 6 € – Belohnung.
      for (var tag = 1; tag <= 8; tag++) {
        await tippen(tester, sparen);
      }
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason: '$wo: Sparen an allen acht Tagen führt zur Belohnung.',
      );
      waechter.pruefen();
    },
  );

  testWidgets(
    'Eisdiele mit 9 Jahren auf dem Fire HD 10 mit Systemleisten: sechs Tage, '
    'Eis 1 €, der große Wunsch (5 €) erscheint am Tag 3 als fünf 1-€-Stücke, '
    'sechs Tage sparen füllen das Schwein mit sechs 1-€-Stücken – die längsten '
    'Reihen der Stufe 2 bleiben in ihren Karten, ohne Ziffer und ohne '
    'Layout-Fehler (Review PR #35, AK5)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      // Status- und Navigationsleiste des Tablets (Safe-Area-Insets).
      tester.view.padding = const FakeViewPadding(top: 32, bottom: 48);
      addTearDown(tester.view.resetPadding);
      await eisdieleOeffnen(tester, alter: 9);
      const wo = 'Eisdiele mit 9 Jahren';
      final eis = find.byKey(const Key('eisdiele_eis'));
      final wunsch = find.byKey(const Key('eisdiele_wunsch'));
      final gespart = find.byKey(const Key('eisdiele_gespart'));

      /// Liegt die Münz-Reihe der Karte [karte] vollständig in der Karte?
      void pruefeReiheInKarte(Finder karte, String name) {
        final karteRect = tester.getRect(karte);
        for (var i = 0; ; i++) {
          final muenze = find.descendant(
            of: karte,
            matching: find.byKey(Key('muenz_$i')),
          );
          if (muenze.evaluate().isEmpty) break;
          expect(
            karteRect.contains(tester.getRect(muenze).topLeft) &&
                karteRect.contains(tester.getRect(muenze).bottomRight),
            isTrue,
            reason:
                '$wo: Das Stück $i der Karte „$name“ liegt vollständig in '
                'ihrer Karte – die Reihe läuft nicht aus der Karte heraus.',
          );
        }
      }

      // Sechs Tages-Symbole (Tabelle 1, Stufe 2), kein siebtes; das Eis ist
      // ein 1-€-Stück.
      expect(
        find.byKey(const Key('eisdiele_tag_6')),
        findsOneWidget,
        reason: '$wo: Die Kopfzeile zeigt sechs Tage (Tabelle 1, Stufe 2).',
      );
      expect(
        find.byKey(const Key('eisdiele_tag_7')),
        findsNothing,
        reason: '$wo: Und keinen siebten Tag.',
      );
      expect(
        muenzenCentListe(tester, eis),
        [100],
        reason: '$wo, Intro: Das Eis kostet 1 € – ein 1-€-Stück.',
      );
      expect(
        find.descendant(
          of: eis,
          matching: find.byKey(const Key('muenz_reihe_ziffer')),
        ),
        findsNothing,
        reason: '$wo, Intro: In Stufe 2 steht keine Ziffer am Preis.',
      );

      // „Los!“: Tag 1 mit dem ersten 1 € im Schwein, noch kein Wunsch.
      await tippen(tester, los);
      erwarteTag(tester, 1, wo);
      expect(
        muenzenCentListe(tester, gespart),
        [100],
        reason: '$wo, Tag 1: Das Taschengeld des Tages – ein 1-€-Stück.',
      );
      expect(
        wunsch,
        findsNothing,
        reason: '$wo, Tag 1: Der große Wunsch steht noch nicht da.',
      );

      // Tag 1 und 2 sparen: Je Tag kommt ein 1-€-Stück dazu.
      await tippen(tester, sparen);
      erwarteTag(tester, 2, wo);
      expect(
        muenzenCentListe(tester, gespart),
        [100, 100],
        reason: '$wo, Tag 2: 2 € im Schwein – zwei Stücke.',
      );
      await tippen(tester, sparen);
      erwarteTag(tester, 3, wo);
      expect(
        muenzenCentListe(tester, gespart),
        [100, 100, 100],
        reason: '$wo, Tag 3: 3 € im Schwein – drei Stücke.',
      );

      // Tag 3: Der große Wunsch erscheint – 5 € als fünf 1-€-Stücke, ohne
      // Ziffer; die Reihe bleibt in ihrer Karte.
      expect(
        wunsch,
        findsOneWidget,
        reason: '$wo, Tag 3: Der große Wunsch ist erschienen (halbe Rundenzahl).',
      );
      expect(
        muenzenCentListe(tester, wunsch),
        [100, 100, 100, 100, 100],
        reason:
            '$wo, Tag 3: Der Wunsch kostet 5 € – fünf 1-€-Stücke wie im '
            'Schwein, zählbar statt als 2-€-Stücke (Review PR #35).',
      );
      expect(
        find.descendant(
          of: wunsch,
          matching: find.byKey(const Key('muenz_reihe_ziffer')),
        ),
        findsNothing,
        reason: '$wo, Tag 3: In Stufe 2 steht keine Ziffer am Wunsch.',
      );
      pruefeReiheInKarte(wunsch, 'wunsch');
      pruefeReiheInKarte(gespart, 'gespart');

      // Tag 3 bis 6 sparen: 6 € ≥ 5 € – Belohnung; das Schwein zeigt sechs
      // 1-€-Stücke, die längste Reihe der Stufe 2, vollständig in der Karte.
      for (var tag = 3; tag <= 6; tag++) {
        await tippen(tester, sparen);
      }
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason: '$wo: 6 € reichen für den Wunsch (5 €) – Belohnung.',
      );
      expect(
        muenzenCentListe(tester, gespart),
        [100, 100, 100, 100, 100, 100],
        reason: '$wo: Sechs Tage sparen – sechs 1-€-Stücke im Schwein.',
      );
      pruefeReiheInKarte(gespart, 'gespart');
      waechter.pruefen();
    },
  );

  testWidgets(
    'Eisdiele auf dem Fire HD 10: „Nochmal“ in der Belohnung schließt die '
    'Feier und startet Tag 1 neu, Kosmo erklärt wieder, die zweite Runde '
    'feiert mit eigenem Lohn, „Weiter“ führt zum Wunschmond mit Häkchen – '
    'ohne Layout-Fehler (AK4, Review PR #33)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      await eisdieleOeffnen(tester);
      const wo = 'Eisdiele, Nochmal in der Belohnung';
      final stand = ZustandScope.of(
        tester.element(find.byKey(const Key('ort_screen_eisdiele'))),
      );
      final sterneDavor = stand.sterne;
      final geldDavor = stand.taschengeldCent;
      final nochmalKnopf = find.byKey(const Key('belohnung_nochmal_button'));
      final weiterKnopf = find.byKey(const Key('belohnung_weiter_button'));
      final belohnung = find.byKey(const Key('belohnung'));

      /// Die vollen Sterne der stehenden Belohnung (0–3).
      int volleSterne() {
        var voll = 0;
        for (var i = 0; i < 3; i++) {
          final stern = tester.widget<SymbolBild>(
            find.byKey(Key('belohnung_stern_$i')),
          );
          if (stern.symbol == Symbol.stern) voll++;
        }
        return voll;
      }

      // Erste Runde: fünf Tage sparen → Belohnung mit 3 Sternen, Sterne und
      // Geld der ersten Runde stehen im Spielstand.
      await tippen(tester, los);
      for (var tag = 1; tag <= 5; tag++) {
        await tippen(tester, sparen);
      }
      expect(
        belohnung,
        findsOneWidget,
        reason: '$wo: Die erste Runde ist geschafft.',
      );
      expect(volleSterne(), 3, reason: '$wo: Ohne Eis → 3 Sterne.');
      expect(
        stand.sterne,
        sterneDavor + 3,
        reason: '$wo: Die Sterne der ersten Runde sind gebucht.',
      );
      expect(
        stand.taschengeldCent,
        geldDavor + EisdieleScreen.belohnungCent,
        reason: '$wo: Das Geld der ersten Runde ist gebucht.',
      );
      expect(
        stand.ortFortschritt(WeltId.wunschmond, EisdieleOrt.idWert).geschafft,
        isTrue,
        reason: '$wo: Der Ort gilt als geschafft.',
      );

      // Der „Nochmal“-Knopf der Belohnung ist ein Touch-Ziel neben „Weiter!“.
      pruefeKnopf(tester, nochmalKnopf, '$wo, Belohnung');
      pruefeKnopf(tester, weiterKnopf, '$wo, Belohnung');
      expect(
        tester.getRect(nochmalKnopf).overlaps(tester.getRect(weiterKnopf)),
        isFalse,
        reason: '$wo: „Nochmal“ und „Weiter!“ überlappen nicht.',
      );

      // „Nochmal“: Feier zu, Tag 1 mit 1 € im Schwein, Kosmo erklärt wieder.
      await tippen(tester, nochmalKnopf);
      expect(
        belohnung,
        findsNothing,
        reason: '$wo: Der Tipp auf „Nochmal“ schließt die Belohnung.',
      );
      expect(
        find.byKey(const Key('eisdiele_wunsch_gekauft')),
        findsNothing,
        reason:
            '$wo: Das Abzeichen des gekauften Wunsches ist mit der Feier weg.',
      );
      erwarteTag(tester, 1, wo);
      expect(
        tester
            .widget<SymbolBild>(find.byKey(const Key('eisdiele_tag_2')))
            .symbol,
        Symbol.sternLeer,
        reason: '$wo: Tag 2 ist wieder ein kommender Tag (kein Stern).',
      );
      expect(
        find.byKey(const Key('eisdiele_wunsch_platzhalter')),
        findsOneWidget,
        reason: '$wo: Der Wunsch wartet wieder bis Tag 3.',
      );
      pruefeKnopf(tester, eisKaufen, '$wo, zweite Runde, Tag 1');
      pruefeKnopf(tester, sparen, '$wo, zweite Runde, Tag 1');
      expect(
        nochmal,
        findsNothing,
        reason: '$wo: Kein „Nochmal“ im Spielfeld – die Runde läuft.',
      );
      expect(
        find.text(KosmoTexte.eisdieleAnleitung),
        findsOneWidget,
        reason: '$wo: Kosmo erklärt die Anleitung für die neue Runde.',
      );
      pruefeBlase(tester, '$wo, zweite Runde');
      expect(
        find.text(KosmoTexte.eisdieleWunschErfuellt),
        findsNothing,
        reason: '$wo: Vom Lob der ersten Runde steht nichts mehr.',
      );

      // Zweite Runde: ein Eis (1 €), sonst sparen → 4 € reichen → Belohnung
      // mit 2 Sternen; Sterne und Geld addieren sich, am Ort bleibt die
      // bessere Sternzahl.
      await tippen(tester, eisKaufen);
      for (var tag = 2; tag <= 5; tag++) {
        await tippen(tester, sparen);
      }
      expect(
        belohnung,
        findsOneWidget,
        reason: '$wo: Die zweite Runde ist geschafft.',
      );
      expect(volleSterne(), 2, reason: '$wo: Ein Eis → 2 Sterne.');
      expect(
        stand.sterne,
        sterneDavor + 5,
        reason:
            '$wo: 3 Sterne der ersten und 2 der zweiten Runde sind gebucht.',
      );
      expect(
        stand.taschengeldCent,
        geldDavor + 2 * EisdieleScreen.belohnungCent,
        reason: '$wo: Der Lohn beider Runden ist gebucht.',
      );
      expect(
        stand.ortFortschritt(WeltId.wunschmond, EisdieleOrt.idWert).sterne,
        3,
        reason: '$wo: Am Ort bleibt die bessere Sternzahl (3 aus Runde 1).',
      );

      // „Weiter“: zurück zum Wunschmond, die Kachel trägt das Häkchen.
      await tippen(tester, weiterKnopf);
      expect(
        find.byKey(const Key('ort_screen_eisdiele')),
        findsNothing,
        reason: '$wo: „Weiter“ verlässt die Eisdiele.',
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('ort_karte_eisdiele')),
          matching: find.byKey(const Key('ort_haken')),
        ),
        findsOneWidget,
        reason: '$wo: Die Eisdiele trägt das Häkchen – der Ort ist geschafft.',
      );
      waechter.pruefen();
    },
  );
}
