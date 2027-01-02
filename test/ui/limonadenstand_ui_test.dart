import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/fortschritt/freischaltung_regeln.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/spiele/welt5_schwierigkeit.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/ort_fortschritt.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/ui/screens/places/fleissstern/fleissstern_orte.dart';
import 'package:muenzrakete/ui/screens/places/fleissstern/limonadenstand_screen.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/pruefgroessen.dart';
import 'helpers/ui_checks.dart';

/// Limonadenstand auf dem Fleißstern (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP12 – Akzeptanzkriterien 1 bis 3, dazu der Welt-Abschluss
/// aus Kriterium 4 auf dem Spielstand; der UI-Test des Screens): Das Kind
/// kauft Krüge, legt einen Becherpreis fest und bedient die Kunden – am Ende
/// steht Gewinn, Gleichstand oder Verlust als Bild plus Münz-Reihe da, ohne
/// Lesen; Startkapital, Krugpreis, Preisspanne und Kundenzahl richten sich
/// nach der Altersstufe (Tabelle 1, Spalten 1–3: 5 / 8 / 10 €, Krug 1 / 2 /
/// 2 €, Becher 1–2 € / 1–3 € / 0,50–3 €, 4 / 5 / 6 Kunden); die Touch-Ziele
/// sind ≥ 48 dp, nichts überlappt, Kosmos Sätze passen vollständig in die
/// Blase.
///
/// Die Schlange zieht der Screen mit echtem Zufall – der Test liest das Geld
/// jedes Kunden aus seiner Münz-Reihe (wie das Kind zählt) und leitet daraus
/// den Ausgang ab: Wer genug Geld hat, kauft (Haken), sonst geht er (rotes
/// X), und sind die Krüge leer, geht ebenfalls einer ohne (leerer Becher).
/// Durchläufe wie ein Kind auf beiden Tablet-Größen (1280×800 und
/// 1920×1200): Fleißstern → Limonadenstand-Kachel (ohne Schloss) → Intro
/// mit vier Kunden und einem Krug → „Los!“ → Krüge kaufen (Plus bis fünf
/// Krüge, Restgeld zählt mit, Minus bis einer) → „Preis festlegen“ (1 €, 2 €;
/// die zahlenden Kunden leuchten) → „Verkaufen!“ → alle vier kaufen →
/// Belohnung „Gewinn gemacht!“ mit 3 Sternen → „Weiter“ zum Fleißstern mit
/// Häkchen, Zinsinsel gesperrt. Mit 9 Jahren fünf Kunden, Krug 2 €, Preis
/// bis 3 €: zum Preis 2 € gehen Kunden mit 1 € ohne (rotes X), Kasse und
/// Ergebnis folgen den Käufen; mit vier Krügen Verlust („Nochmal“, dieselbe
/// Schlange), mit einem Krug Gewinn (der fünfte Kunde: leerer Becher).
/// Mit 10 Jahren sechs Kunden, Ziffern in 40 sp ([AppText.zahl]: Restgeld,
/// Kasse, Krugpreis, Becherpreis und Ergebnis in voller Größe, beim Kunden
/// unter seinen Münzen; Review zu PR #51), 50 ct als halbe Münze, ein Krug
/// und Preis 0,50 € → Gleichstand. Sind Jobs und
/// Fleiß-Uhr schon geschafft, schafft der Gewinn den Fleißstern: Feier liegt
/// an, die Zinsinsel ist frei.
void main() {
  // -------------------------------------------------------------------------
  // AK1, AK2, AK3: Mit 7 Jahren durch die Runde – auf beiden Tablets.
  // -------------------------------------------------------------------------

  for (final (name: groessenName, groesse: groesse) in zielAufloesungen) {
    final wo = 'Limonadenstand auf $groessenName';
    testWidgets(
      'Limonadenstand auf $groessenName: Mit 7 Jahren erklärt Kosmo den Stand, „Los!“ öffnet den Einkauf (ein Krug 1 €, Restgeld 5 € in fünf 1-€-Stücken, vier Becher, vier Kunden mit 1 € oder 2 €); Plus kauft bis fünf Krüge (Restgeld zählt mit auf 0, 20 Becher, Plus sperrt), Minus bis einem; „Preis festlegen“ zeigt 1 € und leuchtende Kunden, Plus 2 € (nur Kunden mit 2 € leuchten), Minus zurück; „Verkaufen!“: jeder angetippte Kunde kauft (Haken, Kasse 1 € → 4 €, Becher weniger); vier Käufe → Belohnung „Gewinn gemacht!“ mit 3 Sternen, Ergebnis-Karte mit 3 € Gewinn; „Weiter“ führt zum Fleißstern mit Häkchen, Zinsinsel gesperrt; ohne Lesen, alle Touch-Ziele ≥ 48 dp, nichts überlappt, Kosmos Sätze passen in die Blase (AK1, AK2, AK3)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, groesse);
        final p = _Limo(tester);
        final dienste = await p.limoOeffnen();
        final sprache = dienste.sprache;
        final standDavor = p.stand();
        final sterneDavor = standDavor.sterne;
        final geldDavor = standDavor.taschengeldCent;
        final werte = LimonadenRegeln.fuer(Altersstufe.jahr6bis7);

        // Intro: Kosmo erklärt; ein Krug, vier Becher, vier Kunden; nichts ist frei.
        p.pruefeKosmo(
          sprache,
          sprache.aufrufe.length - 1,
          KosmoTexte.limonadeAnleitung,
          '$wo, Intro',
        );
        expect(p.los, findsOneWidget);
        expect(find.byKey(const Key('limo_schritt_0')), findsOneWidget);
        expect(find.byKey(const Key('limo_schritt_1')), findsOneWidget);
        expect(
          find.byKey(const Key('limo_schritt_2')),
          findsOneWidget,
          reason:
              '$wo, Intro: Der Drei-Schritt-Fortschritt steht in der Kopfzeile.',
        );
        final demo = p.assetNamenIn(p.reihe('limo_demo'));
        expect(
          demo,
          containsAll([
            LimonadenstandScreen.krugBild,
            LimonadenstandScreen.becherBild,
          ]),
          reason:
              '$wo, Intro: Die Bild-Demo zeigt Krug und Becher (ohne Worte).',
        );
        expect(
          demo.length,
          3,
          reason:
              '$wo, Intro: Die Bild-Demo zeigt genau Krug, Becher und eine Münze ($demo).',
        );
        expect(
          demo.any((pfad) => pfad.contains('muenze')),
          isTrue,
          reason:
              '$wo, Intro: Die Münze am Ende der Demo zeigt: Beim Verkaufen klingelt Geld.',
        );
        expect(
          p.krugPreis(),
          werte.krugCent,
          reason: '$wo, Intro: Der Krug kostet 1 €.',
        );
        expect(p.stueckeIn(p.reihe('limo_krug_preis')), [
          100,
        ], reason: '$wo, Intro: Bis Stufe 2 in 1-€-Stücken.');
        expect(
          p.zifferIn(p.reihe('limo_krug_preis')),
          isNull,
          reason: '$wo, Intro: Bis Stufe 2 keine Ziffer.',
        );
        expect(
          p.kruege(),
          1,
          reason: '$wo, Intro: Ein Krug ist voreingestellt.',
        );
        expect(
          p.zaehle('limo_becher'),
          werte.becherJeKrug,
          reason: '$wo, Intro: Ein Krug füllt vier Becher.',
        );
        expect(
          p.restgeld(),
          werte.startCent - werte.krugCent,
          reason:
              '$wo, Intro: Der voreingestellte Krug ist bezahlt – im Geldbeutel stehen 4 € vom Startkapital.',
        );
        expect(p.stueckeIn(p.reihe('limo_restgeld')), [
          100,
          100,
          100,
          100,
        ], reason: '$wo, Intro: 4 € als vier zählbare 1-€-Stücke.');
        expect(
          find.descendant(
            of: p.reihe('limo_einnahmen'),
            matching: find.byKey(const Key('muenz_reihe_leer')),
          ),
          findsOneWidget,
          reason: '$wo, Intro: Die Kasse ist leer.',
        );
        expect(
          p.kunden(),
          werte.kunden,
          reason: '$wo, Intro: Stufe 1 – vier Kunden.',
        );
        final geld = [for (var i = 0; i < 4; i++) p.kundeGeld(i)];
        for (var i = 0; i < 4; i++) {
          expect(
            werte.zahlungsbereitschaftCent,
            contains(geld[i]),
            reason:
                '$wo, Intro: Kunde $i hat 1 € oder 2 € dabei (${geld[i]} Cent).',
          );
          expect(
            p.kundeAusgang(i),
            isNull,
            reason: '$wo, Intro: Kunde $i ist noch nicht bedient.',
          );
          expect(
            p.kundeTippbar(i),
            isFalse,
            reason: '$wo, Intro: Kunde $i ist noch nicht antippbar.',
          );
        }
        final bilder = {
          for (var i = 0; i < 4; i++)
            ...p.assetNamenIn(p.reihe('limo_kunde_bild_$i')),
        };
        expect(
          bilder.length,
          4,
          reason:
              '$wo, Intro: Vier verschiedene Kunden-Bilder – ohne Lesen unterscheidbar.',
        );
        expect(p.assetNamenIn(p.reihe('limo_krug_bild')), {
          LimonadenstandScreen.krugBild,
        });
        expect(
          find.byType(TextField),
          findsNothing,
          reason: '$wo: Kein Textfeld – das Kind tippt nur.',
        );
        expect(find.byKey(const Key('limo_ergebnis')), findsNothing);
        p.pruefeLayout('$wo, Intro');

        // „Los!“ → Einkauf: Plus frei, Minus gesperrt (ein Krug bleibt).
        var zuvor = sprache.aufrufe.length;
        await p.tippen(p.los);
        expect(p.los, findsNothing);
        p.pruefeKosmo(sprache, zuvor, KosmoTexte.limonadeEinkaufen, '$wo, Los');
        expect(
          p.treffbar('limo_krug_plus'),
          isTrue,
          reason: '$wo, Los: Plus ist frei.',
        );
        expect(
          p.treffbar('limo_krug_minus'),
          isFalse,
          reason: '$wo, Los: Minus ist gesperrt – ein Krug bleibt.',
        );
        p.pruefeLayout('$wo, Einkauf');

        // Plus: zwei Krüge – Restgeld 3 €, acht Becher, Kosmo nennt die Krüge.
        zuvor = sprache.aufrufe.length;
        await p.tippen(p.knopf('limo_krug_plus'));
        p.pruefeKosmo(
          sprache,
          zuvor,
          KosmoTexte.limonadeKruege(2, 200),
          '$wo, zwei Krüge',
        );
        expect(p.kruege(), 2);
        expect(p.zaehle('limo_becher'), 8);
        expect(
          p.restgeld(),
          300,
          reason: '$wo, zwei Krüge: 5 € Start minus 2 €.',
        );
        expect(p.stueckeIn(p.reihe('limo_restgeld')).length, 3);
        expect(
          p.treffbar('limo_krug_minus'),
          isTrue,
          reason: '$wo, zwei Krüge: Minus ist frei.',
        );
        p.pruefeLayout('$wo, zwei Krüge');

        // Plus bis fünf Krüge: Restgeld 0 (Platzhalter), 20 Becher, Plus sperrt.
        for (var k = 3; k <= 5; k++) {
          zuvor = sprache.aufrufe.length;
          await p.tippen(p.knopf('limo_krug_plus'));
          expect(
            sprache.aufrufe.length,
            zuvor + 1,
            reason: '$wo, $k Krüge: Kosmo sagt einen Satz.',
          );
          expect(
            sprache.aufrufe.last,
            KosmoTexte.limonadeKruege(k, k * 100),
            reason: '$wo, $k Krüge: Kosmo nennt die Krüge.',
          );
          expect(p.kruege(), k);
        }
        expect(
          p.kruege(),
          werte.maxKruege,
          reason: '$wo: Fünf Krüge – das Startkapital ist verbraucht.',
        );
        expect(p.restgeld(), 0);
        expect(
          find.descendant(
            of: p.reihe('limo_restgeld'),
            matching: find.byKey(const Key('muenz_reihe_leer')),
          ),
          findsOneWidget,
          reason: '$wo, fünf Krüge: Der Geldbeutel ist leer.',
        );
        expect(
          p.zaehle('limo_becher'),
          20,
          reason: '$wo, fünf Krüge: 20 Becher.',
        );
        expect(
          p.treffbar('limo_krug_plus'),
          isFalse,
          reason: '$wo, fünf Krüge: Plus ist gesperrt.',
        );
        p.pruefeLayout('$wo, fünf Krüge');

        // Minus bis einem Krug.
        for (var k = 4; k >= 1; k--) {
          zuvor = sprache.aufrufe.length;
          await p.tippen(p.knopf('limo_krug_minus'));
          p.pruefeKosmo(
            sprache,
            zuvor,
            KosmoTexte.limonadeKruege(k, k * 100),
            '$wo, Minus auf $k',
          );
          expect(p.kruege(), k);
          expect(p.restgeld(), 500 - k * 100);
        }
        expect(p.zaehle('limo_becher'), 4);
        expect(
          p.treffbar('limo_krug_minus'),
          isFalse,
          reason: '$wo, ein Krug: Minus ist gesperrt.',
        );
        p.pruefeLayout('$wo, ein Krug');

        // „Preis festlegen“: 1 €, alle vier Kunden leuchten; Plus/Minus nach Spanne.
        zuvor = sprache.aufrufe.length;
        await p.tippen(p.knopf('limo_weiter_preis'));
        p.pruefeKosmo(sprache, zuvor, KosmoTexte.limonadePreis, '$wo, Preis');
        expect(
          p.becherPreis(),
          100,
          reason: '$wo, Preis: Der niedrigste Preis steht am Anfang.',
        );
        expect(p.stueckeIn(p.reihe('limo_becher_preis')), [100]);
        for (var i = 0; i < 4; i++) {
          expect(
            p.kundeLeuchtet(i),
            isTrue,
            reason: '$wo, Preis 1 €: Kunde $i kann bezahlen – er leuchtet.',
          );
        }
        expect(
          p.treffbar('limo_preis_minus'),
          isFalse,
          reason:
              '$wo, Preis: Minus ist gesperrt – 1 € ist der niedrigste Preis.',
        );
        expect(p.treffbar('limo_preis_plus'), isTrue);
        p.pruefeLayout('$wo, Preis 1 €');

        // Plus: 2 € – nur Kunden mit 2 € leuchten, Kosmo nennt ihre Zahl.
        zuvor = sprache.aufrufe.length;
        await p.tippen(p.knopf('limo_preis_plus'));
        p.pruefeKosmo(
          sprache,
          zuvor,
          KosmoTexte.limonadePreisGewaehlt(200, p.zahlendeKunden(200)),
          '$wo, Preis 2 €',
        );
        expect(p.becherPreis(), 200);
        expect(p.stueckeIn(p.reihe('limo_becher_preis')), [
          100,
          100,
        ], reason: '$wo, Preis 2 €: zwei 1-€-Stücke, gezählt nicht gerechnet.');
        for (var i = 0; i < 4; i++) {
          expect(
            p.kundeLeuchtet(i),
            geld[i] >= 200,
            reason:
                '$wo, Preis 2 €: Kunde $i mit ${geld[i]} Cent ${geld[i] >= 200 ? 'leuchtet' : 'ist gedämpft'}.',
          );
        }
        expect(
          p.treffbar('limo_preis_plus'),
          isFalse,
          reason:
              '$wo, Preis 2 €: Plus ist gesperrt – 2 € ist der höchste Preis.',
        );
        p.pruefeLayout('$wo, Preis 2 €');

        // Minus: zurück auf 1 €.
        zuvor = sprache.aufrufe.length;
        await p.tippen(p.knopf('limo_preis_minus'));
        p.pruefeKosmo(
          sprache,
          zuvor,
          KosmoTexte.limonadePreisGewaehlt(100, 4),
          '$wo, Preis zurück',
        );
        expect(p.becherPreis(), 100);
        p.pruefeLayout('$wo, Preis zurück');

        // „Verkaufen!“: nur der erste Kunde ist antippbar (Tipphand).
        zuvor = sprache.aufrufe.length;
        await p.tippen(p.knopf('limo_weiter_verkaufen'));
        p.pruefeKosmo(
          sprache,
          zuvor,
          KosmoTexte.limonadeVerkaufen,
          '$wo, Verkaufen',
        );
        for (var i = 0; i < 4; i++) {
          expect(
            p.kundeTippbar(i),
            i == 0,
            reason:
                '$wo, Verkaufen: ${i == 0 ? 'Kunde 0 ist an der Reihe' : 'Kunde $i wartet'}.',
          );
          expect(
            p.kundeLeuchtet(i),
            isTrue,
            reason:
                '$wo, Verkaufen: Kunde $i ist noch nicht bedient – volle Deckkraft.',
          );
        }
        expect(
          find.descendant(
            of: p.reihe('limo_kunde_0'),
            matching: find.byWidgetPredicate(
              (w) => w is SymbolBild && w.symbol == Symbol.tippen,
            ),
          ),
          findsOneWidget,
          reason: '$wo, Verkaufen: Die Tipphand zeigt den Kunden an der Reihe.',
        );
        p.pruefeLayout('$wo, Verkaufen');

        // Kunde 0 kauft (jeder hat mindestens 1 €): Haken, Kasse 1 €, ein Becher weniger.
        zuvor = sprache.aufrufe.length;
        await p.tippen(p.reihe('limo_kunde_fläche_0'));
        p.pruefeKosmo(
          sprache,
          zuvor,
          KosmoTexte.limonadeKauft(100),
          '$wo, Kunde 0',
        );
        expect(
          p.kundeAusgang(0),
          'kauft',
          reason: '$wo, Kunde 0: Haken über dem Kunden.',
        );
        expect(p.einnahmen(), 100);
        expect(p.stueckeIn(p.reihe('limo_einnahmen')), [100]);
        expect(
          p.kundeTippbar(0),
          isFalse,
          reason: '$wo, Kunde 0: Der bediente Kunde ist nicht mehr antippbar.',
        );
        expect(
          p.kundeLeuchtet(0),
          isFalse,
          reason: '$wo, Kunde 0: Der bediente Kunde ist gedämpft.',
        );
        expect(
          p.kundeTippbar(1),
          isTrue,
          reason: '$wo, Kunde 0: Kunde 1 ist an der Reihe.',
        );
        expect(
          p.becherVoll(),
          [0, 1, 2],
          reason:
              '$wo, Kunde 0: Ein Becher verkauft – drei volle Becher, der letzte gedämpft.',
        );
        p.pruefeLayout('$wo, Kunde 0');

        // Kunden 1 bis 3: der letzte bringt den Gewinn (4 € Einnahmen, 1 € Ausgaben).
        for (final i in [1, 2]) {
          zuvor = sprache.aufrufe.length;
          await p.tippen(p.reihe('limo_kunde_fläche_$i'));
          p.pruefeKosmo(
            sprache,
            zuvor,
            KosmoTexte.limonadeKauft(100 * (i + 1)),
            '$wo, Kunde $i',
          );
          expect(p.kundeAusgang(i), 'kauft');
          expect(p.einnahmen(), 100 * (i + 1));
          p.pruefeLayout('$wo, Kunde $i');
        }
        expect(
          p.belohnung,
          findsNothing,
          reason: '$wo: Vor dem letzten Kunden gibt es keine Belohnung.',
        );
        zuvor = sprache.aufrufe.length;
        await p.tippen(p.reihe('limo_kunde_fläche_3'));
        p.pruefeKosmo(
          sprache,
          zuvor,
          KosmoTexte.limonadeGewinn(300),
          '$wo, Gewinn',
        );
        expect(p.kundeAusgang(3), 'kauft');
        for (var i = 0; i < 4; i++) {
          expect(
            p.kundeTippbar(i),
            isFalse,
            reason:
                '$wo, Gewinn: Nach dem letzten Kunden ist niemand mehr antippbar.',
          );
        }

        // Ergebnis auf der Karte und Belohnung.
        p.pruefeErgebnis(
          ausgabenCent: 100,
          einnahmenCent: 400,
          wo: '$wo, Gewinn',
        );
        final standDanach = p.stand();
        expect(
          standDanach.sterne,
          sterneDavor + 3,
          reason: '$wo, Gewinn: Die Sterne des Orts zählen im Spielstand.',
        );
        expect(
          standDanach.taschengeldCent,
          geldDavor + LimonadenstandScreen.belohnungCent,
        );
        for (final name in [
          'belohnung_nochmal_button',
          'belohnung_weiter_button',
        ]) {
          p.pruefeZiel(find.byKey(Key(name)), '$wo, Belohnung $name');
        }
        p.pruefeLayout('$wo, Belohnung');
        pruefeKeineUeberlappung(
          tester,
          interaktiv: {
            'Nochmal': find.byKey(const Key('belohnung_nochmal_button')),
            'Weiter': find.byKey(const Key('belohnung_weiter_button')),
          },
        );

        // „Weiter“ → Fleißstern mit Häkchen; Zinsinsel bleibt gesperrt.
        await p.tippen(find.byKey(const Key('belohnung_weiter_button')));
        expect(
          find.byKey(const Key('ort_screen_limonadenstand')),
          findsNothing,
        );
        expect(
          find.text('Fleißstern'),
          findsOneWidget,
          reason: '$wo, Weiter: zurück auf dem Fleißstern.',
        );
        expect(
          find.descendant(
            of: p.kachel,
            matching: find.byKey(const Key('ort_haken')),
          ),
          findsOneWidget,
          reason: '$wo, Weiter: Die Limonadenstand-Kachel trägt ihr Häkchen.',
        );
        expect(
          find.byKey(const Key('planet_gesperrt_zinsinsel')),
          findsOneWidget,
          reason:
              '$wo, Weiter: Die Zinsinsel bleibt gesperrt – Jobs und Fleiß-Uhr fehlen noch.',
        );
        waechter.pruefen();
      },
    );
  }

  // -------------------------------------------------------------------------
  // AK1, AK2: Mit 9 Jahren – fünf Kunden, Krug 2 €, Preis bis 3 €; zum Preis
  // 2 € gehen Kunden mit 1 € ohne (rotes X), Kasse und Ergebnis folgen den
  // Käufen.
  // -------------------------------------------------------------------------

  testWidgets(
    'Limonadenstand mit 9 Jahren auf dem Fire HD 10: fünf Kunden, Krug 2 € als zwei 1-€-Stücke, Restgeld 8 €; vier Krüge (8 €, Restgeld leer, 16 Becher); Preis 1 € → 2 € → 3 € (Plus sperrt) → 2 €: Kunden mit 1 € sind gedämpft, mit 2 € oder 3 € leuchten; „Verkaufen!“: Kunden mit 1 € gehen mit rotem X (Kosmo: zu teuer), die anderen kaufen (Haken, Kasse 2 € je Kauf); Ergebnis, Sterne bzw. „Nochmal“ folgen dem Gewinn; ohne Lesen, alle Touch-Ziele ≥ 48 dp, nichts überlappt (AK1, AK2, AK3)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      final p = _Limo(tester);
      final dienste = await p.limoOeffnen(alter: 9);
      final sprache = dienste.sprache;
      final werte = LimonadenRegeln.fuer(Altersstufe.jahr8bis9);

      // Intro: Stufe 2.
      expect(p.krugPreis(), 200);
      expect(p.stueckeIn(p.reihe('limo_krug_preis')), [
        100,
        100,
      ], reason: '9 Jahre, Intro: Der Krug kostet 2 € als zwei 1-€-Stücke.');
      expect(
        p.zifferIn(p.reihe('limo_krug_preis')),
        isNull,
        reason: '9 Jahre, Intro: Bis Stufe 2 keine Ziffer.',
      );
      expect(
        p.restgeld(),
        600,
        reason:
            '9 Jahre, Intro: 8 € Start minus der voreingestellte Krug (2 €).',
      );
      expect(
        p.stueckeIn(p.reihe('limo_restgeld')).length,
        6,
        reason: '9 Jahre, Intro: 6 € als sechs zählbare 1-€-Stücke.',
      );
      expect(p.kunden(), 5, reason: '9 Jahre, Intro: Fünf Kunden.');
      final geld = [for (var i = 0; i < 5; i++) p.kundeGeld(i)];
      for (var i = 0; i < 5; i++) {
        expect(
          werte.zahlungsbereitschaftCent,
          contains(geld[i]),
          reason: '9 Jahre, Intro: Kunde $i hat 1 €, 2 € oder 3 € dabei.',
        );
        expect(
          p.zifferIn(p.reihe('limo_kunde_geld_$i')),
          isNull,
          reason: '9 Jahre, Intro: Kunden-Geld ohne Ziffer.',
        );
      }
      p.pruefeLayout('9 Jahre, Intro');

      // Einkauf: vier Krüge (das Maximum bei 8 € Start).
      await p.tippen(p.los);
      for (var k = 2; k <= 4; k++) {
        final zuvor = sprache.aufrufe.length;
        await p.tippen(p.knopf('limo_krug_plus'));
        expect(
          sprache.aufrufe.length,
          zuvor + 1,
          reason: '9 Jahre, $k Krüge: Kosmo sagt einen Satz.',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.limonadeKruege(k, k * 200),
          reason: '9 Jahre, $k Krüge: Kosmo nennt die Krüge.',
        );
        expect(p.kruege(), k);
      }
      expect(p.kruege(), werte.maxKruege);
      expect(p.restgeld(), 0);
      expect(p.zaehle('limo_becher'), 16);
      expect(
        p.treffbar('limo_krug_plus'),
        isFalse,
        reason: '9 Jahre: Vier Krüge – Plus ist gesperrt.',
      );
      p.pruefeLayout('9 Jahre, vier Krüge');

      // Preis: 1 € → 2 € → 3 € → 2 €; Leuchten nach Geld.
      var zuvor = sprache.aufrufe.length;
      await p.tippen(p.knopf('limo_weiter_preis'));
      expect(p.becherPreis(), 100);
      for (var i = 0; i < 5; i++) {
        expect(
          p.kundeLeuchtet(i),
          isTrue,
          reason: '9 Jahre, Preis 1 €: Jeder Kunde kann bezahlen.',
        );
      }
      p.pruefeLayout('9 Jahre, Preis 1 €');
      zuvor = sprache.aufrufe.length;
      await p.tippen(p.knopf('limo_preis_plus'));
      p.pruefeKosmo(
        sprache,
        zuvor,
        KosmoTexte.limonadePreisGewaehlt(200, p.zahlendeKunden(200)),
        '9 Jahre, Preis 2 €',
      );
      expect(p.becherPreis(), 200);
      p.pruefeLayout('9 Jahre, Preis 2 €');
      zuvor = sprache.aufrufe.length;
      await p.tippen(p.knopf('limo_preis_plus'));
      p.pruefeKosmo(
        sprache,
        zuvor,
        KosmoTexte.limonadePreisGewaehlt(300, p.zahlendeKunden(300)),
        '9 Jahre, Preis 3 €',
      );
      expect(p.becherPreis(), 300);
      expect(
        p.stueckeIn(p.reihe('limo_becher_preis')).length,
        3,
        reason: '9 Jahre, Preis 3 €: drei 1-€-Stücke.',
      );
      for (var i = 0; i < 5; i++) {
        expect(
          p.kundeLeuchtet(i),
          geld[i] >= 300,
          reason: '9 Jahre, Preis 3 €: Nur Kunden mit 3 € leuchten.',
        );
      }
      expect(
        p.treffbar('limo_preis_plus'),
        isFalse,
        reason: '9 Jahre: 3 € ist der höchste Preis.',
      );
      p.pruefeLayout('9 Jahre, Preis 3 €');
      zuvor = sprache.aufrufe.length;
      await p.tippen(p.knopf('limo_preis_minus'));
      p.pruefeKosmo(
        sprache,
        zuvor,
        KosmoTexte.limonadePreisGewaehlt(200, p.zahlendeKunden(200)),
        '9 Jahre, Preis zurück auf 2 €',
      );
      expect(p.becherPreis(), 200);
      p.pruefeLayout('9 Jahre, Preis 2 €');

      // Verkaufen zum Preis 2 €: 1-€-Kunden gehen (rotes X), die anderen kaufen.
      zuvor = sprache.aufrufe.length;
      await p.tippen(p.knopf('limo_weiter_verkaufen'));
      var kaeufe = 0;
      for (var i = 0; i < 5; i++) {
        expect(
          p.kundeTippbar(i),
          isTrue,
          reason: '9 Jahre, Verkauf: Kunde $i ist an der Reihe.',
        );
        for (var j = 0; j < 5; j++) {
          if (j != i) {
            expect(
              p.kundeTippbar(j),
              isFalse,
              reason: '9 Jahre, Verkauf: Nur Kunde $i ist antippbar.',
            );
          }
        }
        p.pruefeLayout('9 Jahre, Verkauf vor Kunde $i');
        if (i == 4) {
          // Der letzte Kunde: Kosmo sagt den Ergebnis-Satz (unten geprüft).
          zuvor = sprache.aufrufe.length;
          await p.tippen(p.reihe('limo_kunde_fläche_4'));
          break;
        }
        zuvor = sprache.aufrufe.length;
        final kauft = geld[i] >= 200;
        await p.tippen(p.reihe('limo_kunde_fläche_$i'));
        if (kauft) {
          kaeufe++;
          p.pruefeKosmo(
            sprache,
            zuvor,
            KosmoTexte.limonadeKauft(200 * kaeufe),
            '9 Jahre, Kunde $i',
          );
          expect(
            p.kundeAusgang(i),
            'kauft',
            reason: '9 Jahre, Kunde $i mit ${geld[i]} Cent: Haken.',
          );
          expect(p.einnahmen(), 200 * kaeufe);
        } else {
          p.pruefeKosmo(
            sprache,
            zuvor,
            KosmoTexte.limonadeZuTeuer,
            '9 Jahre, Kunde $i',
          );
          expect(
            p.kundeAusgang(i),
            'zuTeuer',
            reason: '9 Jahre, Kunde $i mit ${geld[i]} Cent: rotes X.',
          );
          expect(
            p.einnahmen(),
            200 * kaeufe,
            reason: '9 Jahre, Kunde $i: Die Kasse bleibt.',
          );
        }
        expect(
          p.kundeLeuchtet(i),
          isFalse,
          reason: '9 Jahre, Kunde $i: Der bediente Kunde ist gedämpft.',
        );
      }
      if (geld[4] >= 200) kaeufe++;
      final einnahmenCent = 200 * kaeufe;
      final gewinn = einnahmenCent - 800;
      expect(p.kundeAusgang(4), geld[4] >= 200 ? 'kauft' : 'zuTeuer');
      for (var i = 0; i < 5; i++) {
        expect(
          p.kundeAusgang(i),
          geld[i] >= 200 ? 'kauft' : 'zuTeuer',
          reason: '9 Jahre: Kunde $i mit ${geld[i]} Cent zum Preis 2 €.',
        );
        expect(
          p.kundeTippbar(i),
          isFalse,
          reason:
              '9 Jahre: Nach dem letzten Kunden ist niemand mehr antippbar.',
        );
      }
      expect(
        sprache.aufrufe.length,
        zuvor + 1,
        reason: '9 Jahre: Kosmo sagt einen Satz zum Ergebnis.',
      );
      expect(
        sprache.aufrufe.last,
        gewinn > 0
            ? KosmoTexte.limonadeGewinn(gewinn)
            : gewinn == 0
            ? KosmoTexte.limonadeGleichstand
            : KosmoTexte.limonadeVerlust(-gewinn),
        reason: '9 Jahre: Kosmo nennt das Ergebnis ($gewinn Cent).',
      );
      p.pruefeBlase('9 Jahre, Ergebnis');
      p.pruefeErgebnis(
        ausgabenCent: 800,
        einnahmenCent: einnahmenCent,
        wo: '9 Jahre, Ergebnis',
      );
      p.pruefeLayout('9 Jahre, Ergebnis');

      // Nochmal (im Verlust) oder „Nochmal“ in der Belohnung: Intro mit
      // einem Krug, leerer Kasse, keinen Ausgangs-Symbolen.
      zuvor = sprache.aufrufe.length;
      await p.tippen(
        p.knopf(gewinn < 0 ? 'limo_nochmal' : 'belohnung_nochmal_button'),
      );
      p.pruefeKosmo(
        sprache,
        zuvor,
        KosmoTexte.limonadeNochmal,
        '9 Jahre, Nochmal',
      );
      expect(p.belohnung, findsNothing);
      expect(p.los, findsOneWidget);
      expect(p.kruege(), 1);
      expect(
        p.restgeld(),
        600,
        reason: 'Nochmal: 8 € Start minus der voreingestellte Krug (2 €).',
      );
      expect(p.einnahmen(), 0);
      expect(p.zaehle('limo_becher'), 4);
      for (var i = 0; i < 5; i++) {
        expect(
          p.kundeAusgang(i),
          isNull,
          reason: '9 Jahre, Nochmal: Kunde $i hat kein Ausgangs-Symbol mehr.',
        );
      }
      p.pruefeLayout('9 Jahre, Nochmal');
      waechter.pruefen();
    },
  );

  // -------------------------------------------------------------------------
  // AK1: Mit 9 Jahren – Verlust (vier Krüge, Preis 1 €) → „Nochmal“ mit
  // derselben Schlange → ein Krug: vier Kunden kaufen, der fünfte geht mit
  // leerem Becher, Gewinn 2 €, Belohnung „Gewinn gemacht!“ mit drei Sternen.
  // -------------------------------------------------------------------------

  testWidgets(
    'Limonadenstand mit 9 Jahren auf dem Fire HD 10: vier Krüge und Preis 1 € – alle fünf Kunden kaufen, doch 5 € Einnahmen gegen 8 € Ausgaben: Verlust 3 € als roter Pfeil auf der Ergebnis-Karte, Kosmo erklärt, „Nochmal“ statt Belohnung, der Ort bleibt offen; „Nochmal“ startet mit derselben Schlange (gleiches Geld, gleiche Bilder) und allem am Anfang; ein Krug und Preis 1 €: vier Kunden kaufen, der fünfte geht mit leerem Becher (Kosmo: ausverkauft) – 4 € gegen 2 €: Gewinn 2 € als grüner Pfeil, Belohnung „Gewinn gemacht!“ mit drei Sternen, Ort geschafft; ohne Lesen, alle Touch-Ziele ≥ 48 dp, nichts überlappt (AK1, AK2, AK3)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      final p = _Limo(tester);
      final dienste = await p.limoOeffnen(alter: 9);
      final sprache = dienste.sprache;
      final sterneDavor = p.stand().sterne;

      final geld = [for (var i = 0; i < 5; i++) p.kundeGeld(i)];
      final bilder = [
        for (var i = 0; i < 5; i++)
          p.assetNamenIn(p.reihe('limo_kunde_bild_$i')).single,
      ];

      Future<void> rundeBisVerkauf(int kruegeZiel) async {
        await p.tippen(p.los);
        for (var k = 2; k <= kruegeZiel; k++) {
          await p.tippen(p.knopf('limo_krug_plus'));
        }
        expect(p.kruege(), kruegeZiel);
        await p.tippen(p.knopf('limo_weiter_preis'));
        expect(
          p.becherPreis(),
          100,
          reason: '9 Jahre: Der Preis steht am Anfang auf 1 €.',
        );
      }

      // Runde 1: vier Krüge, Preis 1 € → fünf Käufe, Verlust 3 €.
      await rundeBisVerkauf(4);
      var zuvor = sprache.aufrufe.length;
      await p.tippen(p.knopf('limo_weiter_verkaufen'));
      expect(sprache.aufrufe.last, KosmoTexte.limonadeVerkaufen);
      for (var i = 0; i < 4; i++) {
        zuvor = sprache.aufrufe.length;
        await p.tippen(p.reihe('limo_kunde_fläche_$i'));
        p.pruefeKosmo(
          sprache,
          zuvor,
          KosmoTexte.limonadeKauft(100 * (i + 1)),
          '9 Jahre, Runde 1 Kunde $i',
        );
        expect(p.kundeAusgang(i), 'kauft');
        p.pruefeLayout('9 Jahre, Runde 1 Kunde $i');
      }
      // Der 16. Becher ist noch voll – der fünfte Kunde kauft auch.
      zuvor = sprache.aufrufe.length;
      await p.tippen(p.reihe('limo_kunde_fläche_4'));
      p.pruefeKosmo(
        sprache,
        zuvor,
        KosmoTexte.limonadeVerlust(300),
        '9 Jahre, Runde 1 Verlust',
      );
      expect(p.kundeAusgang(4), 'kauft');
      p.pruefeErgebnis(
        ausgabenCent: 800,
        einnahmenCent: 500,
        wo: '9 Jahre, Runde 1 Verlust',
      );
      expect(
        p.treffbar('limo_nochmal'),
        isTrue,
        reason: '9 Jahre, Runde 1: „Nochmal“ ist frei.',
      );
      p.pruefeLayout('9 Jahre, Runde 1 Verlust');
      expect(
        p.stand().sterne,
        sterneDavor,
        reason: '9 Jahre, Runde 1: Ein Verlust bringt keine Sterne.',
      );

      // „Nochmal“: dieselbe Schlange, alles am Anfang.
      zuvor = sprache.aufrufe.length;
      await p.tippen(p.knopf('limo_nochmal'));
      p.pruefeKosmo(
        sprache,
        zuvor,
        KosmoTexte.limonadeNochmal,
        '9 Jahre, Nochmal',
      );
      expect(p.los, findsOneWidget);
      expect(p.kruege(), 1);
      expect(
        p.restgeld(),
        600,
        reason: 'Nochmal: 8 € Start minus der voreingestellte Krug (2 €).',
      );
      expect(p.einnahmen(), 0);
      expect(p.zaehle('limo_becher'), 4);
      expect(
        find.byKey(const Key('limo_ergebnis')),
        findsNothing,
        reason: '9 Jahre, Nochmal: Die Ergebnis-Karte ist weg.',
      );
      expect(
        find.byKey(const Key('limo_krug_karte')),
        findsOneWidget,
        reason: '9 Jahre, Nochmal: Die Krug-Karte ist wieder da.',
      );
      for (var i = 0; i < 5; i++) {
        expect(
          p.kundeGeld(i),
          geld[i],
          reason: '9 Jahre, Nochmal: Kunde $i hat dasselbe Geld wie zuvor.',
        );
        expect(
          p.assetNamenIn(p.reihe('limo_kunde_bild_$i')).single,
          bilder[i],
          reason: '9 Jahre, Nochmal: Kunde $i hat dasselbe Bild wie zuvor.',
        );
        expect(p.kundeAusgang(i), isNull);
        expect(
          p.kundeTippbar(i),
          isFalse,
          reason: '9 Jahre, Nochmal: Im Intro ist kein Kunde antippbar.',
        );
      }
      p.pruefeLayout('9 Jahre, Nochmal');

      // Runde 2: der voreingestellte eine Krug, Preis 1 € → vier Käufe, der
      // fünfte: leerer Becher; 4 € gegen 2 €: Gewinn.
      await rundeBisVerkauf(1);
      expect(p.restgeld(), 600);
      expect(p.zaehle('limo_becher'), 4);
      p.pruefeLayout('9 Jahre, Runde 2 Einkauf');
      zuvor = sprache.aufrufe.length;
      await p.tippen(p.knopf('limo_weiter_verkaufen'));
      for (var i = 0; i < 4; i++) {
        zuvor = sprache.aufrufe.length;
        await p.tippen(p.reihe('limo_kunde_fläche_$i'));
        p.pruefeKosmo(
          sprache,
          zuvor,
          KosmoTexte.limonadeKauft(100 * (i + 1)),
          '9 Jahre, Runde 2 Kunde $i',
        );
        expect(p.kundeAusgang(i), 'kauft');
        p.pruefeLayout('9 Jahre, Runde 2 Kunde $i');
      }
      // Alle vier Becher verkauft → der fünfte Kunde geht ohne (leerer Becher).
      expect(
        p.becherVoll(),
        isEmpty,
        reason: '9 Jahre, Runde 2: Alle Becher sind verkauft.',
      );
      zuvor = sprache.aufrufe.length;
      await p.tippen(p.reihe('limo_kunde_fläche_4'));
      p.pruefeKosmo(
        sprache,
        zuvor,
        KosmoTexte.limonadeGewinn(200),
        '9 Jahre, Runde 2 Gewinn',
      );
      expect(
        p.kundeAusgang(4),
        'ausverkauft',
        reason: '9 Jahre, Runde 2: Der fünfte Kunde geht mit leerem Becher.',
      );
      expect(
        find.descendant(
          of: p.reihe('limo_kunde_ausgang_4'),
          matching: find.byType(Image),
        ),
        findsOneWidget,
        reason: '9 Jahre, Runde 2: Das Symbol ist ein Bild – ohne Lesen.',
      );
      p.pruefeErgebnis(
        ausgabenCent: 200,
        einnahmenCent: 400,
        wo: '9 Jahre, Runde 2 Gewinn',
      );
      expect(
        p.stand().sterne,
        sterneDavor + 3,
        reason: '9 Jahre, Runde 2: Drei Sterne für den Gewinn.',
      );
      expect(
        p
            .stand()
            .ortFortschritt(WeltId.fleissStern, LimonadenstandOrt.idWert)
            .sterne,
        3,
      );
      p.pruefeLayout('9 Jahre, Runde 2 Belohnung');
      waechter.pruefen();
    },
  );

  // -------------------------------------------------------------------------
  // AK2: Mit 10 Jahren – sechs Kunden, Krug 2 € als eine Münze, Ziffern,
  // 50 ct als halbe Münze, Preisschritte 50 ct.
  // -------------------------------------------------------------------------

  testWidgets(
    'Limonadenstand mit 10 Jahren auf dem Fire HD 10: sechs Kunden, Krug 2 € als eine 2-€-Münze, Restgeld 10 € mit Ziffer, Kunden-Geld mit Ziffer; Preis 0,50 € als halbe Münze mit Ziffer, Plus in 50-ct-Schritten bis 3 € (1,50 € mit halber Münze), Minus zurück; ein Krug (4 Becher) und Preis 0,50 €: vier Kunden kaufen (Kasse 2 €), Kunden 5 und 6 gehen mit leerem Becher; 2 € gegen 2 €: Gleichstand, Belohnung „Gleichstand!“ mit zwei Sternen; ohne Lesen, alle Touch-Ziele ≥ 48 dp, nichts überlappt (AK1, AK2, AK3)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      final p = _Limo(tester);
      final dienste = await p.limoOeffnen(alter: 10);
      final sprache = dienste.sprache;
      final werte = LimonadenRegeln.fuer(Altersstufe.jahr10);

      // Intro: Stufe 3.
      expect(p.krugPreis(), 200);
      expect(p.stueckeIn(p.reihe('limo_krug_preis')), [
        200,
      ], reason: '10 Jahre, Intro: Der Krug kostet 2 € als eine 2-€-Münze.');
      expect(
        p.zifferIn(p.reihe('limo_krug_preis')),
        '2 €',
        reason: '10 Jahre, Intro: Ab Stufe 3 steht die Ziffer daneben.',
      );
      expect(
        p.restgeld(),
        800,
        reason:
            '10 Jahre, Intro: 10 € Start minus der voreingestellte Krug (2 €).',
      );
      expect(
        p.zifferIn(p.reihe('limo_restgeld')),
        '8 €',
        reason: '10 Jahre, Intro: Das Restgeld mit Ziffer.',
      );
      expect(p.kunden(), 6, reason: '10 Jahre, Intro: Sechs Kunden.');
      final geld = [for (var i = 0; i < 6; i++) p.kundeGeld(i)];
      for (var i = 0; i < 6; i++) {
        expect(
          werte.zahlungsbereitschaftCent,
          contains(geld[i]),
          reason:
              '10 Jahre, Intro: Kunde $i hat 0,50 € bis 3 € dabei (${geld[i]} Cent).',
        );
        expect(
          p.zifferIn(p.reihe('limo_kunde_geld_$i')),
          isNotNull,
          reason: '10 Jahre, Intro: Kunden-Geld mit Ziffer.',
        );
      }
      expect(find.byKey(const Key('limo_kunde_5')), findsOneWidget);
      expect(find.byKey(const Key('limo_kunde_6')), findsNothing);
      p.pruefeLayout('10 Jahre, Intro');
      // Review zu PR #51: Die Ziffern ab Stufe 3 in 40 sp – Restgeld, Kasse
      // und Krugpreis in voller Größe; bei den Kunden unter den Münzen.
      p.pruefeZiffern40sp(
        '10 Jahre, Intro',
        unskaliert: {'limo_restgeld', 'limo_einnahmen', 'limo_krug_preis'},
      );
      for (var i = 0; i < 6; i++) {
        p.pruefeKundenZiffer(i, '10 Jahre, Intro');
      }

      // Preis: 0,50 € als halbe Münze; Plus in 50-ct-Schritten bis 3 €.
      var zuvor = sprache.aufrufe.length;
      await p.tippen(p.los);
      await p.tippen(p.knopf('limo_weiter_preis'));
      expect(p.becherPreis(), 50);
      expect(p.stueckeIn(p.reihe('limo_becher_preis')), [50]);
      expect(
        p.halbeMuenzeIn(p.reihe('limo_becher_preis')),
        isTrue,
        reason: '10 Jahre, Preis: 0,50 € als halbe Münze.',
      );
      expect(
        p.zifferIn(p.reihe('limo_becher_preis')),
        '0,50 €',
        reason: '10 Jahre, Preis: Die Ziffer nennt den Preis.',
      );
      expect(
        p.treffbar('limo_preis_minus'),
        isFalse,
        reason: '10 Jahre, Preis: 0,50 € ist der niedrigste Preis.',
      );
      for (var i = 0; i < 6; i++) {
        expect(
          p.kundeLeuchtet(i),
          isTrue,
          reason: '10 Jahre, Preis 0,50 €: Jeder Kunde kann bezahlen.',
        );
      }
      p.pruefeLayout('10 Jahre, Preis 0,50 €');

      zuvor = sprache.aufrufe.length;
      await p.tippen(p.knopf('limo_preis_plus'));
      p.pruefeKosmo(
        sprache,
        zuvor,
        KosmoTexte.limonadePreisGewaehlt(100, p.zahlendeKunden(100)),
        '10 Jahre, Preis 1 €',
      );
      expect(p.becherPreis(), 100);
      expect(
        p.halbeMuenzeIn(p.reihe('limo_becher_preis')),
        isFalse,
        reason: '10 Jahre, Preis 1 €: keine halbe Münze.',
      );
      p.pruefeLayout('10 Jahre, Preis 1 €');

      zuvor = sprache.aufrufe.length;
      await p.tippen(p.knopf('limo_preis_plus'));
      p.pruefeKosmo(
        sprache,
        zuvor,
        KosmoTexte.limonadePreisGewaehlt(150, p.zahlendeKunden(150)),
        '10 Jahre, Preis 1,50 €',
      );
      expect(p.becherPreis(), 150);
      expect(
        p.halbeMuenzeIn(p.reihe('limo_becher_preis')),
        isTrue,
        reason: '10 Jahre, Preis 1,50 €: ein Euro plus halbe Münze.',
      );
      expect(p.zifferIn(p.reihe('limo_becher_preis')), '1,50 €');
      p.pruefeLayout('10 Jahre, Preis 1,50 €');
      // Die Ziffer des Becherpreises steht unter Becher und Münzen, zwischen
      // den Knöpfen – in voller Größe (Review zu PR #51).
      p.pruefeZiffern40sp(
        '10 Jahre, Preis 1,50 €',
        unskaliert: {
          'limo_becher_preis',
          'limo_restgeld',
          'limo_einnahmen',
          'limo_krug_preis',
        },
      );
      final becher = tester.getRect(p.reihe('limo_becher_preis_bild'));
      final preisZiffer = tester.getRect(
        find.descendant(
          of: p.reihe('limo_becher_preis'),
          matching: find.byKey(const Key('muenz_reihe_ziffer')),
        ),
      );
      expect(
        preisZiffer.top,
        greaterThanOrEqualTo(becher.bottom - 0.5),
        reason: '10 Jahre, Preis 1,50 €: Die Ziffer steht unter dem Becher.',
      );

      // Weiter bis 3 € (Plus sperrt), dann zurück bis 0,50 €.
      var preis = 150;
      while (p.treffbar('limo_preis_plus')) {
        zuvor = sprache.aufrufe.length;
        await p.tippen(p.knopf('limo_preis_plus'));
        preis += 50;
        expect(p.becherPreis(), preis);
        expect(
          sprache.aufrufe.last,
          KosmoTexte.limonadePreisGewaehlt(preis, p.zahlendeKunden(preis)),
          reason: '10 Jahre, Preis $preis: Kosmo nennt Preis und Zahlende.',
        );
        expect(sprache.aufrufe.length, zuvor + 1);
      }
      expect(
        preis,
        werte.preisMaxCent,
        reason: '10 Jahre: 3 € ist der höchste Preis.',
      );
      expect(p.zifferIn(p.reihe('limo_becher_preis')), '3 €');
      for (var i = 0; i < 6; i++) {
        expect(
          p.kundeLeuchtet(i),
          geld[i] >= 300,
          reason: '10 Jahre, Preis 3 €: Nur Kunden mit 3 € leuchten.',
        );
      }
      p.pruefeLayout('10 Jahre, Preis 3 €');
      while (p.becherPreis() > werte.preisMinCent) {
        await p.tippen(p.knopf('limo_preis_minus'));
      }
      expect(p.becherPreis(), 50);
      expect(p.halbeMuenzeIn(p.reihe('limo_becher_preis')), isTrue);

      // Verkaufen: ein Krug, vier Becher, Preis 0,50 € – vier Käufe, dann
      // ausverkauft; 2 € gegen 2 €: Gleichstand.
      zuvor = sprache.aufrufe.length;
      await p.tippen(p.knopf('limo_weiter_verkaufen'));
      for (var i = 0; i < 4; i++) {
        zuvor = sprache.aufrufe.length;
        await p.tippen(p.reihe('limo_kunde_fläche_$i'));
        p.pruefeKosmo(
          sprache,
          zuvor,
          KosmoTexte.limonadeKauft(50 * (i + 1)),
          '10 Jahre, Kunde $i',
        );
        expect(p.kundeAusgang(i), 'kauft');
        expect(p.einnahmen(), 50 * (i + 1));
        p.pruefeLayout('10 Jahre, Kunde $i');
      }
      // Der fünfte Kunde: Die Krüge sind leer – Kosmo meldet es, der Kunde geht.
      zuvor = sprache.aufrufe.length;
      await p.tippen(p.reihe('limo_kunde_fläche_4'));
      p.pruefeKosmo(
        sprache,
        zuvor,
        KosmoTexte.limonadeAusverkauft,
        '10 Jahre, Kunde 4',
      );
      expect(p.kundeAusgang(4), 'ausverkauft');
      expect(
        p.einnahmen(),
        200,
        reason: '10 Jahre, Kunde 4: Ohne Becher keine Einnahmen.',
      );
      p.pruefeLayout('10 Jahre, Kunde 4');
      zuvor = sprache.aufrufe.length;
      await p.tippen(p.reihe('limo_kunde_fläche_5'));
      p.pruefeKosmo(
        sprache,
        zuvor,
        KosmoTexte.limonadeGleichstand,
        '10 Jahre, Kunde 5',
      );
      expect(p.kundeAusgang(5), 'ausverkauft');
      p.pruefeErgebnis(
        ausgabenCent: 200,
        einnahmenCent: 200,
        wo: '10 Jahre, Gleichstand',
      );
      expect(
        p.zifferIn(p.reihe('limo_ergebnis_ausgaben')),
        '2 €',
        reason: '10 Jahre, Gleichstand: Die Ausgaben mit Ziffer.',
      );
      expect(
        p.zifferIn(p.reihe('limo_ergebnis_einnahmen')),
        '2 €',
        reason: '10 Jahre, Gleichstand: Die Einnahmen mit Ziffer.',
      );
      // Ergebnis-Karte: Gewinn-Betrag (Ziffer unter den Münzen), Ausgaben und
      // Einnahmen mit Ziffer daneben – alles 40 sp in voller Größe.
      p.pruefeZiffern40sp(
        '10 Jahre, Gleichstand',
        unskaliert: {
          'limo_ergebnis_betrag',
          'limo_ergebnis_ausgaben',
          'limo_ergebnis_einnahmen',
          'limo_restgeld',
          'limo_einnahmen',
        },
      );
      expect(
        p.zifferIn(p.reihe('limo_ergebnis_betrag')),
        '0 €',
        reason: '10 Jahre, Gleichstand: Der Betrag ist 0 € – mit Ziffer.',
      );
      expect(
        p
            .stand()
            .ortFortschritt(WeltId.fleissStern, LimonadenstandOrt.idWert)
            .sterne,
        2,
      );
      p.pruefeLayout('10 Jahre, Belohnung');
      waechter.pruefen();
    },
  );

  // -------------------------------------------------------------------------
  // AK4: Jobs und Fleiß-Uhr schon geschafft – der Gewinn schließt den
  // Fleißstern ab: Feier liegt an, die Zinsinsel ist frei.
  // -------------------------------------------------------------------------

  testWidgets(
    'Limonadenstand mit 7 Jahren auf dem Fire HD 10 nach „Jobs“ und „Fleiß-Uhr“: Ist der Limonadenstand der letzte offene Ort, ist die Zinsinsel noch gesperrt; nach dem Gewinn (drei Sterne) ist der Fleißstern abgeschlossen – die Welt-Feier liegt im Spielstand an, die Zinsinsel ist freigeschaltet, nach „Weiter“ tragen alle drei Kacheln ihr Häkchen und die Zinsinsel trägt kein Schloss mehr (AK4, AK3)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      final p = _Limo(tester);
      await p.limoOeffnen(fleisssternVorherGeschafft: true);
      var stand = p.stand();
      expect(FreischaltungsRegeln.geschaffteOrte(stand, WeltId.fleissStern), 2);
      expect(
        FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.zinsinsel),
        isFalse,
        reason: 'AK4: Vor dem Limonadenstand ist die Zinsinsel gesperrt.',
      );
      expect(stand.weltFeierAusstehend, isNot(WeltId.fleissStern));

      // Ein Krug, Preis 1 € → vier Käufe → Gewinn.
      await p.tippen(p.los);
      await p.tippen(p.knopf('limo_weiter_preis'));
      await p.tippen(p.knopf('limo_weiter_verkaufen'));
      for (var i = 0; i < 4; i++) {
        await p.tippen(p.reihe('limo_kunde_fläche_$i'));
        expect(p.kundeAusgang(i), 'kauft');
        p.pruefeLayout('AK4, Kunde $i');
      }
      expect(p.belohnung, findsOneWidget);
      expect(p.belohnungsSterne(), 3);

      stand = p.stand();
      final ort = stand.ortFortschritt(
        WeltId.fleissStern,
        LimonadenstandOrt.idWert,
      );
      expect(
        ort.geschafft,
        isTrue,
        reason: 'AK4: Der Limonadenstand ist im Spielstand geschafft.',
      );
      expect(ort.sterne, 3);
      expect(FreischaltungsRegeln.geschaffteOrte(stand, WeltId.fleissStern), 3);
      expect(
        FreischaltungsRegeln.weltAbgeschlossen(stand, WeltId.fleissStern),
        isTrue,
        reason: 'AK4: Alle drei Orte des Fleißsterns geschafft.',
      );
      expect(
        stand.weltFeierAusstehend,
        WeltId.fleissStern,
        reason: 'AK4: Die Feier des Fleißsterns liegt an (Raketenteil und Konfetti in der Übersicht).',
      );
      expect(
        FreischaltungsRegeln.istFreigeschaltet(stand, WeltId.zinsinsel),
        isTrue,
        reason: 'AK4: Die Zinsinsel ist freigeschaltet.',
      );
      p.pruefeLayout('AK4, Belohnung');

      // „Weiter“ → Fleißstern mit drei Häkchen.
      await p.tippen(find.byKey(const Key('belohnung_weiter_button')));
      expect(find.byKey(const Key('ort_screen_limonadenstand')), findsNothing);
      for (final ort in ['jobs', 'fleissUhr', 'limonadenstand']) {
        expect(
          find.descendant(
            of: find.byKey(Key('ort_karte_$ort')),
            matching: find.byKey(const Key('ort_haken')),
          ),
          findsOneWidget,
          reason: 'AK4, Weiter: Die Kachel „$ort“ trägt ihr Häkchen.',
        );
      }
      expect(
        find.byKey(const Key('planet_gesperrt_zinsinsel')),
        findsNothing,
        reason: 'AK4, Weiter: Die Zinsinsel trägt kein Schloss mehr.',
      );
      waechter.pruefen();
    },
  );
}

/// Die Helfer des Limonadenstand-Tests: öffnen, tippen, lesen (Münz-Reihen,
/// Krüge, Becher, Kunden, Ausgänge), Kosmo, Layout und Ergebnis – alle mit
/// dem [tester] des jeweiligen Ablaufs.
class _Limo {
  _Limo(this.tester);

  final WidgetTester tester;

  Finder get los => find.byKey(const Key('limo_los'));
  Finder get belohnung => find.byKey(const Key('belohnung'));
  Finder get kachel => find.byKey(const Key('ort_karte_limonadenstand'));

  /// Öffnet den Fleißstern wie ein Kind: Spielstand mit allen Orten der
  /// Welten vor dem Fleißstern geschafft (und auf Wunsch mit „Jobs“ und
  /// „Fleiß-Uhr“) → App startet in der Spielwelt → Fleißstern antippen.
  /// Liefert die Fakes von Sprachausgabe und Sound.
  Future<({FakeSpeechService sprache, FakeSoundService sound})> sternOeffnen({
    int alter = 7,
    bool fleisssternVorherGeschafft = false,
  }) async {
    final persistenz = InMemoryPersistence();
    final sprache = FakeSpeechService();
    final sound = FakeSoundService();
    final stand = GameState(
      persistenz: persistenz,
      alter: alter,
      fortschritt: {
        for (final welt in WeltId.values.take(WeltId.fleissStern.index))
          welt: {
            for (final ort in WeltKatalog.orte(welt))
              ort: const OrtFortschritt(geschafft: true, sterne: 3),
          },
        if (fleisssternVorherGeschafft)
          WeltId.fleissStern: {
            for (final ort in const ['jobs', 'fleissUhr'])
              ort: const OrtFortschritt(geschafft: true, sterne: 3),
          },
      },
    );
    await stand.charakterErstellen(const Character());
    await tester.pumpWidget(
      MuenzRaketeApp(sound: sound, sprache: sprache, persistenz: persistenz),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('planet_fleissStern')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    return (sprache: sprache, sound: sound);
  }

  /// Öffnet den Limonadenstand wie ein Kind: Kachel (ohne Schloss) antippen.
  Future<({FakeSpeechService sprache, FakeSoundService sound})> limoOeffnen({
    int alter = 7,
    bool fleisssternVorherGeschafft = false,
  }) async {
    final dienste = await sternOeffnen(
      alter: alter,
      fleisssternVorherGeschafft: fleisssternVorherGeschafft,
    );
    expect(
      kachel,
      findsOneWidget,
      reason: 'Der Fleißstern zeigt die Kachel des Limonadenstands.',
    );
    expect(
      find.descendant(
        of: kachel,
        matching: find.byKey(const Key('ort_schloss')),
      ),
      findsNothing,
      reason: 'Die Kachel des Limonadenstands trägt kein Schloss – das Spiel ist offen.',
    );
    await tester.tap(kachel);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ort_screen_limonadenstand')),
      findsOneWidget,
      reason: 'Die Kachel öffnet den Limonadenstand.',
    );
    return dienste;
  }

  GameState stand() => ZustandScope.of(
    tester.element(find.byKey(const Key('ort_screen_limonadenstand'))),
  );

  Future<void> tippen(Finder ziel) async {
    await tester.tap(ziel);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  Finder reihe(String name) => find.byKey(Key(name));
  Finder knopf(String name) => find.byKey(Key(name));

  /// Ist das Element [name] gerade treffbar (da und nicht gesperrt)?
  bool treffbar(String name) =>
      find.byKey(Key(name)).hitTestable().evaluate().isNotEmpty;

  bool sichtbar(String name) => find.byKey(Key(name)).evaluate().isNotEmpty;

  /// Die Stücke einer Münz-Reihe in [bereich] (Cent, in Reihenfolge) – so,
  /// wie das Kind sie zählt.
  List<int> stueckeIn(Finder bereich) {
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

  /// Die Münzsumme einer Reihe in [bereich] (Cent).
  int centIn(Finder bereich) =>
      stueckeIn(bereich).fold(0, (summe, cent) => summe + cent);

  /// Die Ziffer einer Münz-Reihe (`null`, wenn keine steht).
  String? zifferIn(Finder bereich) {
    final texte = find
        .descendant(
          of: bereich,
          matching: find.byKey(const Key('muenz_reihe_ziffer')),
        )
        .evaluate();
    return texte.isEmpty ? null : (texte.first.widget as Text).data;
  }

  /// Ist in [bereich] ein 50-ct-Stück als halbe Münze zu sehen?
  bool halbeMuenzeIn(Finder bereich) {
    for (var i = 0; ; i++) {
      final muenze = find.descendant(
        of: bereich,
        matching: find.byKey(Key('muenz_$i')),
      );
      if (muenze.evaluate().isEmpty) return false;
      final stueck = tester.widget<GeldStueckWidget>(muenze);
      if (stueck.cent == 50) return stueck.halb;
    }
  }

  /// Ab Stufe 3 stehen alle Ziffern des Screens in 40 sp ([AppText.zahl];
  /// Entwurf: „Zahlen ab Stufe 3 40–56 sp“, Review zu PR #51) – und in den
  /// Reihen [unskaliert] in voller Größe: die Zeile ist 52 dp hoch, nichts
  /// verkleinert sie (globales Maß durch die FittedBoxen gerechnet).
  void pruefeZiffern40sp(String wo, {required Set<String> unskaliert}) {
    final ziffern = find.descendant(
      of: find.byKey(const Key('ort_screen_limonadenstand')),
      matching: find.byKey(const Key('muenz_reihe_ziffer')),
    );
    expect(ziffern, findsWidgets, reason: '$wo: Ab Stufe 3 stehen Ziffern.');
    for (final e in ziffern.evaluate()) {
      expect(
        (e.widget as Text).style,
        AppText.zahl,
        reason:
            '$wo: Jede Ziffer steht in 40 sp (AppText.zahl) – '
            '„${(e.widget as Text).data}”.',
      );
    }
    for (final name in unskaliert) {
      final ziffer = find.descendant(
        of: reihe(name),
        matching: find.byKey(const Key('muenz_reihe_ziffer')),
      );
      expect(
        ziffer,
        findsOneWidget,
        reason: '$wo: In „$name“ steht eine Ziffer.',
      );
      final rect = tester.getRect(ziffer);
      expect(
        rect.height,
        greaterThanOrEqualTo(51.5),
        reason:
            '$wo: Die Ziffer in „$name“ steht in voller Größe (52-dp-Zeile, '
            'nicht verkleinert): $rect.',
      );
    }
  }

  /// Das Geld der Kunden [i]: die Münzen stehen in voller Größe (28 dp), die
  /// Ziffer (40 sp) darunter – allein auf die Kartenbreite verkleinert, falls
  /// sie breiter ist als die Karte, und nie kleiner als die Münzen braucht.
  void pruefeKundenZiffer(int i, String wo) {
    final bereich = reihe('limo_kunde_geld_$i');
    final muenzen = find.descendant(
      of: bereich,
      matching: find.byKey(const Key('muenz_0')),
    );
    final ziffer = find.descendant(
      of: bereich,
      matching: find.byKey(const Key('muenz_reihe_ziffer')),
    );
    expect(ziffer, findsOneWidget, reason: '$wo: Kunde $i hat eine Ziffer.');
    expect(
      tester.getSize(muenzen).height,
      28,
      reason: '$wo: Die Münzen des Kunden $i bleiben 28 dp – zählbar.',
    );
    final muenzenRect = tester.getRect(muenzen);
    final zifferRect = tester.getRect(ziffer);
    expect(
      zifferRect.top,
      greaterThanOrEqualTo(muenzenRect.bottom - 0.5),
      reason: '$wo: Die Ziffer des Kunden $i steht unter den Münzen.',
    );
    final karte = tester.getRect(reihe('limo_kunde_$i'));
    expect(
      zifferRect.left >= karte.left - 0.5 &&
          zifferRect.right <= karte.right + 0.5,
      isTrue,
      reason:
          '$wo: Die Ziffer des Kunden $i liegt in der Karte ($zifferRect in $karte).',
    );
    expect(
      zifferRect.height,
      lessThanOrEqualTo(52.5),
      reason:
          '$wo: Die Ziffer des Kunden $i ist höchstens 40 sp ($zifferRect).',
    );
  }

  int restgeld() => centIn(reihe('limo_restgeld'));
  int einnahmen() => centIn(reihe('limo_einnahmen'));
  int krugPreis() => centIn(reihe('limo_krug_preis'));
  int becherPreis() => centIn(reihe('limo_becher_preis'));
  int ergebnisBetrag() => centIn(reihe('limo_ergebnis_betrag'));
  int ergebnisAusgaben() => centIn(reihe('limo_ergebnis_ausgaben'));
  int ergebnisEinnahmen() => centIn(reihe('limo_ergebnis_einnahmen'));

  /// Zahl der gezählten Dinge einer Reihe: `limo_krug_$i`, `limo_becher_$i`,
  /// `limo_kunde_$i`.
  int zaehle(String prafix) {
    var n = 0;
    while (sichtbar('${prafix}_$n')) {
      n++;
    }
    return n;
  }

  int kruege() => zaehle('limo_krug');
  int kunden() => zaehle('limo_kunde');

  /// Die vollen (nicht gedämpften) Becher des Vorrats, nach Nummer.
  List<int> becherVoll() {
    final voll = <int>[];
    for (var i = 0; sichtbar('limo_becher_$i'); i++) {
      final gedaempft = find
          .descendant(
            of: reihe('limo_becher_$i'),
            matching: find.byType(Opacity),
          )
          .evaluate()
          .isNotEmpty;
      if (!gedaempft) voll.add(i);
    }
    return voll;
  }

  /// Das Geld des Kunden [i] (Cent) – seine Münz-Reihe.
  int kundeGeld(int i) => centIn(reihe('limo_kunde_geld_$i'));

  /// Ist der Kunde [i] an der Reihe – lässt er sich antippen?
  bool kundeTippbar(int i) => treffbar('limo_kunde_fläche_$i');

  /// Leuchtet der Kunde [i] (volle Deckkraft der Karte) – beim Preis
  /// festlegen: Er kann den Becher bezahlen; im Verkauf: Er ist noch nicht
  /// bedient.
  bool kundeLeuchtet(int i) {
    final opas = find.descendant(
      of: reihe('limo_kunde_fläche_$i'),
      matching: find.byType(Opacity),
    );
    if (opas.evaluate().isEmpty) return true;
    return tester.widget<Opacity>(opas.first).opacity >= 0.99;
  }

  /// Wie der Kunde [i] gegangen ist: `kauft` (Haken), `zuTeuer` (rotes X),
  /// `ausverkauft` (leerer Becher) – `null`, solange er nicht bedient wurde.
  String? kundeAusgang(int i) {
    final symbol = reihe('limo_kunde_ausgang_$i');
    if (symbol.evaluate().isEmpty) return null;
    final haken = find.descendant(
      of: symbol,
      matching: find.byWidgetPredicate(
        (w) => w is SymbolBild && w.symbol == Symbol.haken,
      ),
    );
    if (haken.evaluate().isNotEmpty) return 'kauft';
    final bild = assetNamenIn(symbol).single;
    if (bild == LimonadenstandScreen.xRotBild) return 'zuTeuer';
    expect(
      bild,
      LimonadenstandScreen.becherLeerBild,
      reason: 'Kunde $i: Unbekanntes Ausgangs-Symbol $bild.',
    );
    return 'ausverkauft';
  }

  /// Asset-Pfade aller Bilder in [bereich] (ohne Doppelte), ohne die
  /// App-Symbole (Schloss, Haken, Sterne …) – nur die Piktogramme.
  Set<String> assetNamenIn(Finder bereich) => {
    for (final e
        in find
            .descendant(of: bereich, matching: find.byType(Image))
            .evaluate())
      ((e.widget as Image).image as AssetImage).assetName,
  }.where((pfad) => !pfad.contains('/symbole/')).toSet();

  String ergebnisBild() => assetNamenIn(reihe('limo_ergebnis_bild')).single;

  /// Die Zahl der Kunden mit mindestens [cent] Geld – aus ihren Reihen
  /// gezählt (das, was Kosmo in [KosmoTexte.limonadePreisGewaehlt] nennt).
  int zahlendeKunden(int cent) {
    var n = 0;
    for (var i = 0; i < kunden(); i++) {
      if (kundeGeld(i) >= cent) n++;
    }
    return n;
  }

  /// Vollen Sterne der Belohnung (0–3).
  int belohnungsSterne() {
    var voll = 0;
    for (var i = 0; i < 3; i++) {
      final stern = tester.widget<SymbolBild>(
        find.byKey(Key('belohnung_stern_$i')),
      );
      if (stern.symbol == Symbol.stern) voll++;
    }
    return voll;
  }

  /// Prüft, dass [ziel] gelayoutet ist: vorhanden, mindestens 48 × 48 dp und
  /// an der Mitte treffbar.
  void pruefeZiel(Finder ziel, String wo) {
    expect(ziel, findsOneWidget, reason: '$wo: Das Element steht da.');
    final rect = tester.getRect(ziel);
    expect(
      rect.width >= AppTouch.min && rect.height >= AppTouch.min,
      isTrue,
      reason: '$wo: Das Element ist ein Touch-Ziel ≥ 48 dp ($rect).',
    );
    expect(
      ziel.hitTestable(),
      findsOneWidget,
      reason: '$wo: Das Element ist treffbar.',
    );
  }

  /// Kosmos Satz steht vollständig in der Sprechblase (nicht gekürzt).
  void pruefeBlase(String wo) {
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
          '$wo: Kosmos Satz in der Sprechblase ist nicht gekürzt (${zeilenVon(absatz)} Zeilen).',
    );
  }

  /// Kosmo hat genau einen neuen Satz gesagt: [satz] ist an die
  /// Sprachausgabe gegangen und steht vollständig in der Blase.
  void pruefeKosmo(
    FakeSpeechService sprache,
    int zuvor,
    String satz,
    String wo,
  ) {
    expect(
      sprache.aufrufe.length,
      zuvor + 1,
      reason: '$wo: Kosmo sagt einen Satz.',
    );
    expect(sprache.aufrufe.last, satz, reason: '$wo: Kosmo sagt: „$satz“');
    expect(
      find.text(satz),
      findsOneWidget,
      reason: '$wo: Derselbe Satz steht in der Blase.',
    );
    pruefeBlase(wo);
  }

  /// Die Tippflächen der aktuellen Phase, die gerade angetippt werden können
  /// (treffbar): Zurück-Kreis, „Los!“ / „Weiter“ / „Verkaufen!“ / „Nochmal“,
  /// die freien Plus-/Minus-Knöpfe, der Kunde an der Reihe, in der Belohnung
  /// deren Knöpfe.
  Map<String, Finder> _treffbare() {
    final felder = <String, Finder>{};
    if (belohnung.evaluate().isEmpty) {
      felder['Zurück'] = find.byKey(const Key('spiel_zurueck_button'));
    }
    void ergaenze(String name) {
      if (treffbar(name)) felder[name] = find.byKey(Key(name));
    }

    for (final name in [
      'limo_los',
      'limo_weiter_preis',
      'limo_weiter_verkaufen',
      'limo_nochmal',
      'limo_krug_minus',
      'limo_krug_plus',
      'limo_preis_minus',
      'limo_preis_plus',
      'belohnung_nochmal_button',
      'belohnung_weiter_button',
    ]) {
      ergaenze(name);
    }
    for (var i = 0; i < 6; i++) {
      ergaenze('limo_kunde_fläche_$i');
    }
    return felder;
  }

  /// Alle Flächen der aktuellen Phase, auch die gerade gesperrten (Knöpfe im
  /// Intro, abgearbeitete Kunden): für Größe und Überlappung – dazu die
  /// Geld-Karte und die Ergebnis-Karte, die keine Touch-Ziele sind, aber
  /// nichts verdecken dürfen. In der Belohnung deckt das Overlay das Feld
  /// (gewollt): Dann zählen nur dessen Knöpfe.
  Map<String, Finder> _flaechen() {
    final felder = Map<String, Finder>.of(_treffbare());
    if (belohnung.evaluate().isNotEmpty) return felder;
    void ergaenze(String name) {
      final f = find.byKey(Key(name));
      if (f.evaluate().isNotEmpty) felder.putIfAbsent(name, () => f);
    }

    for (final name in [
      'limo_krug_minus',
      'limo_krug_plus',
      'limo_preis_minus',
      'limo_preis_plus',
      'limo_geld_karte',
      'limo_ergebnis',
    ]) {
      ergaenze(name);
    }
    for (var i = 0; i < 6; i++) {
      ergaenze('limo_kunde_fläche_$i');
    }
    return felder;
  }

  /// Prüft die harten Layout-Regeln der aktuellen Phase: alle Flächen
  /// ≥ 48 dp, die treffbaren an der Mitte treffbar, keine Überlappung,
  /// Kosmos Satz passt.
  void pruefeLayout(String wo) {
    final alle = _flaechen();
    for (final eintrag in alle.entries) {
      expect(
        eintrag.value,
        findsOneWidget,
        reason: '$wo, ${eintrag.key}: steht einmal da.',
      );
      final rect = tester.getRect(eintrag.value);
      expect(
        rect.width >= AppTouch.min && rect.height >= AppTouch.min,
        isTrue,
        reason: '$wo, ${eintrag.key}: Die Fläche ist ≥ 48 dp ($rect).',
      );
    }
    for (final eintrag in _treffbare().entries) {
      expect(
        eintrag.value.hitTestable(),
        findsOneWidget,
        reason: '$wo, ${eintrag.key}: treffbar.',
      );
    }
    pruefeKeineUeberlappung(tester, interaktiv: alle);
    pruefeBlase(wo);
  }

  /// Prüft das Ergebnis der Runde auf der Karte (`limo_ergebnis`) und im
  /// Spielstand: Bild nach dem Vorzeichen (Gewinn, Gleichstand, Verlust),
  /// Betrag, Ausgaben und Einnahmen als Münzsummen; nur Gewinn und
  /// Gleichstand tragen den Ort ein (Sterne nach [LimonadenRegeln]).
  void pruefeErgebnis({
    required int ausgabenCent,
    required int einnahmenCent,
    required String wo,
  }) {
    final gewinn = einnahmenCent - ausgabenCent;
    expect(
      ergebnisAusgaben(),
      ausgabenCent,
      reason: '$wo: Die Krüge zeigen die Ausgaben.',
    );
    expect(
      ergebnisEinnahmen(),
      einnahmenCent,
      reason: '$wo: Die Kasse zeigt die Einnahmen.',
    );
    expect(
      ergebnisBetrag(),
      gewinn.abs(),
      reason: '$wo: Der Betrag ist der Gewinn bzw. Verlust als Münz-Reihe.',
    );
    expect(
      einnahmen(),
      einnahmenCent,
      reason: '$wo: Die Kasse der Geld-Karte zählt die Einnahmen.',
    );
    if (gewinn > 0) {
      expect(
        ergebnisBild(),
        LimonadenstandScreen.gewinnBild,
        reason: '$wo: Gewinn – grüner Pfeil.',
      );
    } else if (gewinn == 0) {
      expect(
        ergebnisBild(),
        LimonadenstandScreen.gleichstandBild,
        reason: '$wo: Gleichstand – Waage.',
      );
    } else {
      expect(
        ergebnisBild(),
        LimonadenstandScreen.verlustBild,
        reason: '$wo: Verlust – roter Pfeil.',
      );
    }
    final ort = stand().ortFortschritt(
      WeltId.fleissStern,
      LimonadenstandOrt.idWert,
    );
    if (gewinn >= 0) {
      expect(
        belohnung,
        findsOneWidget,
        reason: '$wo: Gewinn oder Gleichstand – die Belohnung steht.',
      );
      expect(
        find.text(gewinn == 0 ? 'Gleichstand!' : 'Gewinn gemacht!'),
        findsOneWidget,
        reason: '$wo: Titel der Belohnung.',
      );
      expect(
        belohnungsSterne(),
        LimonadenRegeln.sterneFuerGewinn(gewinn),
        reason: '$wo: Sterne nach dem Gewinn.',
      );
      expect(
        ort.geschafft,
        isTrue,
        reason: '$wo: Der Ort ist im Spielstand geschafft.',
      );
      expect(ort.sterne, LimonadenRegeln.sterneFuerGewinn(gewinn));
      expect(
        centIn(reihe('limo_abzeichen_betrag')),
        gewinn.abs(),
        reason: '$wo: Das Abzeichen der Belohnung zeigt den Gewinn.',
      );
      expect(
        assetNamenIn(reihe('limo_abzeichen_bild')).single,
        ergebnisBild(),
        reason: '$wo: Das Abzeichen zeigt dasselbe Ergebnis-Bild.',
      );
    } else {
      expect(
        belohnung,
        findsNothing,
        reason: '$wo: Ein Verlust ist nicht geschafft – keine Belohnung.',
      );
      expect(
        find.byKey(const Key('limo_nochmal')),
        findsOneWidget,
        reason: '$wo: Nach dem Verlust steht „Nochmal“.',
      );
      expect(ort.geschafft, isFalse, reason: '$wo: Der Ort bleibt offen.');
    }
  }
}
