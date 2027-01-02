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
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/pruefgroessen.dart';
import 'helpers/ui_checks.dart';

/// „Leihen kostet etwas“ auf der Zinsinsel (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP14 – Akzeptanzkriterien 1 bis 3): Das Kind leiht von Kosmo
/// 5 € (fünf 1-€-Stücke), legt sie Stück für Stück zurück, versucht „Fertig“
/// ohne die rote Münze (Kosmo erklärt: Geliehenes kommt teurer zurück – ein
/// Fehlversuch), gibt die rote Münze aus seinem eigenen Beutel dazu und hat
/// den Ort geschafft – ohne Lesen, mit den Werten seiner Altersstufe, auf
/// beiden Tablet-Größen ohne Layout-Fehler (Touch-Ziele ≥ 48 dp, nichts
/// überlappt, Kosmo hält Abstand zu seiner Angebots-Karte und zur Kopfzeile).
/// Mit 9 Jahren dieselben Beträge, mit 10 Jahren fünf 2-€-Stücke
/// (10 € / 12 €) und Ziffern.
void main() {
  final los = find.byKey(const Key('leihen_los'));
  final nehmen = find.byKey(const Key('leihen_nehmen'));
  final fertig = find.byKey(const Key('leihen_fertig'));
  final roteMuenze = find.byKey(const Key('leihen_rote_muenze'));

  /// Spielstand: alle Orte der Welten 1 bis 5 geschafft – die Zinsinsel ist
  /// freigeschaltet, der Herzstern nicht.
  GameState standFuer(InMemoryPersistence persistenz, int alter) => GameState(
    persistenz: persistenz,
    alter: alter,
    fortschritt: {
      for (final welt in WeltId.values.take(5))
        welt: {
          for (final ort in WeltKatalog.orte(welt))
            ort: const OrtFortschritt(geschafft: true, sterne: 3),
        },
    },
  );

  /// Öffnet „Leihen kostet etwas“ wie ein Kind: App startet in der
  /// Spielwelt → Zinsinsel antippen → Kachel „Leihen kostet etwas“ antippen.
  Future<FakeSpeechService> leihenOeffnen(
    WidgetTester tester, {
    int alter = 7,
  }) async {
    final persistenz = InMemoryPersistence();
    final stand = standFuer(persistenz, alter);
    await stand.charakterErstellen(const Character());
    final sprache = FakeSpeechService();
    await tester.pumpWidget(
      MuenzRaketeApp(
        sound: FakeSoundService(),
        sprache: sprache,
        persistenz: persistenz,
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('planet_zinsinsel')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('ort_karte_leihen')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ort_screen_leihen')),
      findsOneWidget,
      reason: 'Die Kachel „Leihen kostet etwas“ öffnet das Spiel.',
    );
    return sprache;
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

  /// Vollen Sterne der Belohnung (0–3).
  int belohnungsSterne(WidgetTester tester) {
    var voll = 0;
    for (var i = 0; i < 3; i++) {
      final stern = tester.widget<SymbolBild>(
        find.byKey(Key('belohnung_stern_$i')),
      );
      if (stern.symbol == Symbol.stern) voll++;
    }
    return voll;
  }

  /// Die Stücke im Angebot Kosmos (Cent je Stück, in Reihenfolge).
  List<int> angebotStuecke(WidgetTester tester) {
    final stuecke = <int>[];
    for (var i = 0; ; i++) {
      final muenze = find.byKey(Key('leihen_angebot_muenze_$i'));
      if (muenze.evaluate().isEmpty) break;
      stuecke.add(tester.widget<GeldStueckWidget>(muenze).cent);
    }
    return stuecke;
  }

  /// Die gefüllten Fächer der Rückgabe (Cent je Fach; die rote Münze als
  /// negativer Wert).
  List<int> slots(WidgetTester tester) {
    final stuecke = <int>[];
    for (var i = 0; i < 6; i++) {
      final gelb = find.byKey(Key('leihen_slot_muenze_$i'));
      if (gelb.evaluate().isEmpty) {
        stuecke.add(0);
      } else if (i == 5) {
        stuecke.add(-1);
      } else {
        stuecke.add(tester.widget<GeldStueckWidget>(gelb).cent);
      }
    }
    return stuecke;
  }

  /// Kosmo (Raketenfigur mit der Flamme unten) und seine Angebots-Karte
  /// halten Abstand (AK3; Sichtprüfung zu PR #53, Foto ap14-0-7 – mit den
  /// Ziffern ab der dritten Stufe stand die höhere Karte an der Flamme): Die
  /// Karte überlappt die Figur nicht und beginnt mindestens 12 dp unter ihr
  /// (Kriterium 5: mindestens 12 dp zwischen getrennten Blöcken; die Szene
  /// setzt 16 dp, in der eingepassten Intro-Zeile entsprechend mitverkleinert),
  /// und auch zur Kopfzeile des Rahmens hält die Figur mindestens 12 dp.
  void pruefeKosmoKarte(WidgetTester tester, String wo) {
    final kosmo = tester.getRect(find.byKey(const Key('leihen_kosmo')));
    final angebot = tester.getRect(find.byKey(const Key('leihen_angebot')));
    final kopf = tester.getRect(find.byKey(const Key('spiel-kopf')));
    expect(
      ueberlappenSichtbar(kosmo, angebot),
      isFalse,
      reason: '$wo: Die Angebots-Karte überlappt Kosmo nicht ($angebot in $kosmo).',
    );
    expect(
      kosmo.bottom,
      lessThanOrEqualTo(angebot.top - AppSpacing.s12 + kantenToleranz),
      reason: '$wo: Mindestens 12 dp zwischen Kosmos Flamme und der Angebots-Karte '
          '(die Karte beginnt ${angebot.top - kosmo.bottom} dp unter der Figur).',
    );
    expect(
      kosmo.top,
      greaterThanOrEqualTo(kopf.bottom + AppSpacing.s12 - kantenToleranz),
      reason: '$wo: Mindestens 12 dp zwischen der Kopfzeile und Kosmo '
          '(${kosmo.top - kopf.bottom} dp).',
    );
  }

  /// Layout ohne Overlay (AK3): Jedes Touch-Ziel des Screens ist mindestens
  /// 48 × 48 dp, die Tipp-Flächen überlappen einander nicht, die Karten der
  /// Szene und die Knopf-Zeile überlappen nicht, Kosmo hält Abstand zu seiner
  /// Karte und zur Kopfzeile, Kosmos Satz ist nicht gekürzt. Im Overlay
  /// (Belohnung) sind dessen Knöpfe ≥ 48 dp und überlappen nicht.
  void pruefeLayout(WidgetTester tester, String wo) {
    final imOverlay = find.byKey(const Key('belohnung')).evaluate().isNotEmpty;
    if (imOverlay) {
      pruefeKnopf(tester, find.byKey(const Key('belohnung_weiter_button')), wo);
      pruefeKnopf(tester, find.byKey(const Key('belohnung_nochmal_button')), wo);
      expect(
        tester
            .getRect(find.byKey(const Key('belohnung_weiter_button')))
            .overlaps(tester.getRect(find.byKey(const Key('belohnung_nochmal_button')))),
        isFalse,
        reason: '$wo: „Weiter“ und „Nochmal“ überlappen nicht.',
      );
      return;
    }
    final feld = find.byKey(const Key('ort_screen_leihen'));
    final tipps = find.descendant(of: feld, matching: find.byType(InkWell));
    final rects = <Rect>[];
    for (final element in tipps.evaluate()) {
      final rect = tester.getRect(
        find.byWidgetPredicate((w) => identical(w, element.widget)),
      );
      expect(
        rect.width >= AppTouch.min && rect.height >= AppTouch.min,
        isTrue,
        reason: '$wo: Touch-Ziel ≥ 48 dp ($rect).',
      );
      rects.add(rect);
    }
    expect(rects.length, greaterThanOrEqualTo(2),
        reason: '$wo: Mindestens der Zurück-Kreis und ein Knopf sind Tipp-Flächen.');
    for (var i = 0; i < rects.length; i++) {
      for (var j = i + 1; j < rects.length; j++) {
        expect(
          rects[i].overlaps(rects[j]),
          isFalse,
          reason: '$wo: Touch-Ziele überlappen nicht ($i/${rects[i]} und $j/${rects[j]}).',
        );
      }
    }
    final angebot = tester.getRect(find.byKey(const Key('leihen_angebot')));
    final rueckgabe = tester.getRect(find.byKey(const Key('leihen_rueckgabe')));
    final deinGeld = tester.getRect(find.byKey(const Key('leihen_dein_geld')));
    final knoepfe = tester.getRect(find.byKey(const Key('leihen_knoepfe')));
    expect(angebot.overlaps(rueckgabe), isFalse,
        reason: '$wo: Angebot und Rückgabe-Leiste überlappen nicht.');
    expect(angebot.overlaps(deinGeld), isFalse, reason: '$wo: Angebot und „Dein Geld“ überlappen nicht.');
    expect(rueckgabe.overlaps(deinGeld), isFalse,
        reason: '$wo: Rückgabe-Leiste und „Dein Geld“ überlappen nicht.');
    expect(deinGeld.overlaps(knoepfe), isFalse,
        reason: '$wo: „Dein Geld“ und die Knopf-Zeile überlappen nicht.');
    pruefeKosmoKarte(tester, wo);
    pruefeBlase(tester, wo);
  }

  for (final (name: groessenName, groesse: groesse) in zielAufloesungen) {
    final wo = 'Leihen auf $groessenName';
    testWidgets(
      'Leihen kostet etwas auf $groessenName: Kosmo leiht fünf Stücke, das Kind '
      'gibt sie zurück, „Fertig“ ohne die rote Münze kostet Sterne, mit der roten '
      'Münze ist der Ort geschafft, „Nochmal“ und „Weiter“ führen zur Zinsinsel '
      'mit Häkchen – ohne Layout-Fehler (AK1, AK3)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, groesse);
        final sprache = await leihenOeffnen(tester);

        // Intro: „Los!“ ist gelayoutet und treffbar, Kosmo erklärt vollständig;
        // Kosmo hält fünf 1-€-Stücke, die Fächer sind leer, die rote Münze liegt
        // gedämpft im eigenen Beutel (kein Tipp).
        pruefeKnopf(tester, los, '$wo, Intro');
        pruefeLayout(tester, '$wo, Intro');
        expect(
          find.text(KosmoTexte.leihenAnleitung),
          findsOneWidget,
          reason: '$wo, Intro: Kosmo erklärt das Spiel in der Blase.',
        );
        expect(
          sprache.aufrufe,
          contains(KosmoTexte.leihenAnleitung),
          reason: '$wo, Intro: Kosmo liest die Anleitung per Sprachausgabe vor.',
        );
        expect(angebotStuecke(tester), [100, 100, 100, 100, 100],
            reason: '$wo, Intro: Kosmo bietet 5 € als fünf zählbare Stücke.');
        expect(slots(tester), [0, 0, 0, 0, 0, 0],
            reason: '$wo, Intro: Noch ist nichts zurückgegeben.');
        expect(find.byKey(const Key('leihen_geliehene_platzhalter')), findsOneWidget,
            reason: '$wo, Intro: Vor „Los!“ liegt kein Geld beim Kind.');
        expect(
          find.ancestor(of: roteMuenze, matching: find.byType(InkWell)),
          findsNothing,
          reason: '$wo, Intro: Die rote Münze ist vor dem Nehmen kein Knopf.',
        );
        expect(find.byKey(const Key('leihen_rote_stueck')), findsNothing,
            reason: '$wo, Intro: Die rote Münze liegt gedämpft im Beutel.');
        expect(find.byKey(const Key('leihen_angebot_ziffer')), findsNothing,
            reason: '$wo, Intro: In Stufe 1 steht keine Ziffer da.');
        await tippen(tester, find.byKey(const Key('leihen_rote_muenze')));
        expect(slots(tester), [0, 0, 0, 0, 0, 0],
            reason: '$wo, Intro: Ein Tippen vor „Los!“ legt nichts zurück.');
        expect(tester.widget<SymbolBild>(find.byKey(const Key('leihen_fortschritt_0'))).symbol,
            Symbol.sternLeer, reason: '$wo, Intro: Der Fortschritt ist leer.');
        expect(fertig, findsNothing, reason: '$wo, Intro: Kein „Fertig“-Knopf.');

        // „Los!“: Kosmo hält die Hand hin.
        await tippen(tester, los);
        expect(los, findsNothing, reason: '$wo: Nach „Los!“ verschwindet der Start-Knopf.');
        pruefeKnopf(tester, nehmen, '$wo, Nehmen');
        pruefeLayout(tester, '$wo, Nehmen');
        expect(find.text(KosmoTexte.leihenNehmen), findsOneWidget,
            reason: '$wo: Kosmo ruft zum Nehmen auf.');
        expect(sprache.aufrufe.last, KosmoTexte.leihenNehmen);

        // Geld nehmen: Die fünf Stücke liegen beim Kind als Knöpfe, Kosmos
        // Hand ist leer, „Fertig“ wartet gedämpft.
        await tippen(tester, nehmen);
        expect(nehmen, findsNothing, reason: '$wo: Der Nehmen-Knopf ist weg.');
        for (var i = 0; i < 5; i++) {
          pruefeKnopf(tester, find.byKey(Key('leihen_geliehene_muenze_$i')), '$wo, Stück $i');
          expect(
            tester.widget<GeldStueckWidget>(find.descendant(
              of: find.byKey(Key('leihen_geliehene_muenze_$i')),
              matching: find.byType(GeldStueckWidget),
            )).cent,
            100,
            reason: '$wo, Stück $i: ein 1-€-Stück.',
          );
        }
        expect(find.byKey(const Key('leihen_geliehene_muenze_5')), findsNothing,
            reason: '$wo: Fünf Stücke in Stufe 1.');
        expect(find.byKey(const Key('leihen_angebot_leer')), findsOneWidget,
            reason: '$wo: Kosmos Hand ist leer.');
        expect(find.byKey(const Key('leihen_fertig_wartet')), findsOneWidget,
            reason: '$wo: Ohne zurückgegebene Stücke wartet „Fertig“ gedämpft.');
        expect(find.byKey(const Key('leihen_fertig_gedaempft')).hitTestable(), findsNothing,
            reason: '$wo: Der gedämpfte Knopf ist nicht treffbar.');
        pruefeKnopf(tester, roteMuenze, '$wo, rote Münze im Beutel');
        pruefeLayout(tester, '$wo, genommen');
        expect(find.text(KosmoTexte.leihenGeliehen(500)), findsOneWidget,
            reason: '$wo: Kosmo erklärt die Rückgabe samt roter Münze.');
        expect(sprache.aufrufe.last, KosmoTexte.leihenGeliehen(500));

        // Stück für Stück zurück: Jeder Tipp füllt das nächste Fach, Kosmo zählt.
        for (var i = 1; i <= 5; i++) {
          await tippen(tester, find.byKey(const Key('leihen_geliehene_muenze_0')));
          expect(slots(tester), [for (var j = 0; j < 6; j++) j < i ? 100 : 0],
              reason: '$wo, Stück $i: $i Fächer sind gefüllt, die rote Münze fehlt.');
          expect(find.text(KosmoTexte.leihenStueckZurueck(i, 5)), findsOneWidget,
              reason: '$wo, Stück $i: Kosmo zählt mit.');
          expect(sprache.aufrufe.last, KosmoTexte.leihenStueckZurueck(i, 5));
          pruefeLayout(tester, '$wo, Stück $i');
        }
        expect(find.byKey(const Key('leihen_geliehene_leer')), findsOneWidget,
            reason: '$wo: Alle geliehenen Stücke sind beim Kind weg – Häkchen.');
        expect(find.byKey(const Key('leihen_fertig_wartet')), findsNothing,
            reason: '$wo: „Fertig“ ist aktiv.');
        pruefeKnopf(tester, fertig, '$wo, alle Stücke zurück');
        expect(find.byKey(const Key('belohnung')), findsNothing,
            reason: '$wo: Ohne die rote Münze ist der Ort nicht geschafft.');
        expect(find.byKey(const Key('leihen_fortschritt_4')), findsOneWidget);

        // „Fertig“ ohne die rote Münze: Kosmo erklärt, ein Fehlversuch.
        await tippen(tester, fertig);
        expect(find.text(KosmoTexte.leihenRoteFehlt), findsOneWidget,
            reason: '$wo: Kosmo sagt, dass die rote Münze fehlt – Leihen kostet.');
        expect(sprache.aufrufe.last, KosmoTexte.leihenRoteFehlt);
        expect(find.byKey(const Key('belohnung')), findsNothing,
            reason: '$wo: Keine Belohnung ohne die rote Münze.');
        pruefeKnopf(tester, roteMuenze, '$wo, nach dem Fehlversuch');
        pruefeLayout(tester, '$wo, nach dem Fehlversuch');

        // Die rote Münze aus dem eigenen Beutel: Alles zurück – Belohnung mit
        // zwei Sternen (ein Fehlversuch).
        await tippen(tester, roteMuenze);
        expect(slots(tester), [100, 100, 100, 100, 100, -1],
            reason: '$wo: Fünf Stücke und die rote Münze liegen in der Rückgabe.');
        expect(find.byKey(const Key('belohnung')), findsOneWidget,
            reason: '$wo: Die Belohnung erscheint.');
        expect(find.byKey(const Key('leihen_abzeichen')), findsOneWidget,
            reason: '$wo: Die Hand mit dem Geld ist das Abzeichen.');
        expect(find.byKey(const Key('belohnung_nochmal_button')), findsOneWidget,
            reason: '$wo: Die Belohnung bietet „Nochmal“ an.');
        expect(belohnungsSterne(tester), 2, reason: '$wo: Ein Fehlversuch – zwei Sterne.');
        expect(sprache.aufrufe.last, KosmoTexte.leihenFertig(500, 600, 100),
            reason: '$wo: Kosmo liest vor: 6 € zurück, 5 € bekommen – Leihen kostet 1 €.');
        pruefeLayout(tester, '$wo, Belohnung');
        expect(fertig, findsNothing, reason: '$wo: Nach dem Erfolg gibt es keinen Knopf mehr.');

        // „Nochmal“: Kosmo hält das Geld wieder hin; alles zurück bringt drei
        // Sterne.
        await tippen(tester, find.byKey(const Key('belohnung_nochmal_button')));
        expect(find.byKey(const Key('belohnung')), findsNothing, reason: '$wo: Die Belohnung ist weg.');
        expect(angebotStuecke(tester), [100, 100, 100, 100, 100],
            reason: '$wo: Kosmo bietet wieder fünf Stücke an.');
        expect(slots(tester), [0, 0, 0, 0, 0, 0], reason: '$wo: Die Rückgabe ist leer.');
        expect(find.text(KosmoTexte.leihenNochmal), findsOneWidget);
        pruefeKnopf(tester, nehmen, '$wo, Nochmal');
        await tippen(tester, nehmen);
        for (var i = 0; i < 5; i++) {
          await tippen(tester, find.byKey(const Key('leihen_geliehene_muenze_0')));
        }
        await tippen(tester, roteMuenze);
        expect(find.byKey(const Key('belohnung')), findsOneWidget,
            reason: '$wo: Der zweite Durchlauf ist geschafft.');
        expect(belohnungsSterne(tester), 3, reason: '$wo: Ohne Fehlversuch – drei Sterne.');

        // Weiter: zurück zur Zinsinsel, die Kachel trägt das Häkchen, der
        // Herzstern bleibt gesperrt (Sparen-oder-Leihen fehlt noch).
        await tippen(tester, find.byKey(const Key('belohnung_weiter_button')));
        expect(find.byKey(const Key('ort_screen_leihen')), findsNothing,
            reason: '$wo: „Weiter“ verlässt das Spiel.');
        expect(find.byKey(const Key('ort_karte_leihen')), findsOneWidget,
            reason: '$wo: Das Kind steht wieder auf der Zinsinsel.');
        expect(
          find.descendant(
            of: find.byKey(const Key('ort_karte_leihen')),
            matching: find.byKey(const Key('ort_haken')),
          ),
          findsOneWidget,
          reason: '$wo: Die Kachel trägt das Häkchen – der Ort ist geschafft.',
        );
        expect(find.byKey(const Key('planet_gesperrt_herzstern')), findsOneWidget,
            reason: '$wo: Der Herzstern bleibt gesperrt – ein Ort fehlt noch.');
        expect(waechter.gefunden, isEmpty, reason: '$wo: Kein Layout-Fehler.');
      },
    );
  }

  for (final (alter, stueck, angebotZiffer, rueckgabeZiffer, roteZiffer) in [
    (9, 100, null, null, null),
    (10, 200, '10 €', '12 €', '2 €'),
  ]) {
    testWidgets(
      'Leihen kostet etwas mit $alter Jahren auf dem Fire HD 10: fünf '
      '${stueck ~/ 100}-€-Stücke${alter == 10 ? ' mit Ziffern (10 € / 12 € / 2 €)' : ' ohne Ziffern'} '
      '– Werte der Altersstufe (AK2, AK3)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, pruefgroessen.first.groesse);
        final sprache = await leihenOeffnen(tester, alter: alter);

        expect(angebotStuecke(tester), List.filled(5, stueck),
            reason: 'AK2: Fünf Stücke zu ${stueck ~/ 100} € bei $alter Jahren.');
        final zifferAngebot = find.byKey(const Key('leihen_angebot_ziffer'));
        if (angebotZiffer == null) {
          expect(zifferAngebot, findsNothing, reason: 'AK2: Bis 9 Jahre keine Ziffern.');
        } else {
          expect(tester.widget<Text>(zifferAngebot).data, angebotZiffer,
              reason: 'AK2: Ab 10 Jahren steht die Ziffer des geliehenen Betrags da.');
        }
        pruefeLayout(tester, '$alter Jahre, Intro');
        await tippen(tester, los);
        await tippen(tester, nehmen);
        pruefeLayout(tester, '$alter Jahre, genommen');
        expect(find.text(KosmoTexte.leihenGeliehen(stueck * 5)), findsOneWidget,
            reason: 'AK2: Kosmo nennt den Betrag der Stufe.');
        // Die rote Münze ist so groß wie die Stücke der Stufe (2 €: volle Kante).
        if (stueck == 200) {
          final roteRect = tester.getRect(find.byKey(const Key('leihen_rote_stueck')));
          final stueckRect = tester.getRect(find.descendant(
            of: find.byKey(const Key('leihen_geliehene_muenze_0')),
            matching: find.byType(GeldStueckWidget),
          ));
          expect((roteRect.width - stueckRect.width).abs(), lessThan(2),
              reason: 'AK2: Die rote 2-€-Münze ist so groß wie ein 2-€-Stück.');
        }
        for (var i = 0; i < 5; i++) {
          await tippen(tester, find.byKey(const Key('leihen_geliehene_muenze_0')));
        }
        expect(slots(tester), [stueck, stueck, stueck, stueck, stueck, 0]);
        // Alle Stücke zurück (Foto ap14-0-7 des Reviews): Die höhere Karte
        // mit der 40-sp-Ziffer hält bei 10 Jahren auf dem Fire HD 10 Abstand
        // zu Kosmos Flamme und zur Kopfzeile.
        pruefeLayout(tester, '$alter Jahre, alle Stücke zurück');
        if (rueckgabeZiffer != null) {
          expect(tester.widget<Text>(find.byKey(const Key('leihen_rueckgabe_ziffer'))).data,
              '10 €', reason: 'AK2: Die Rückgabe zählt mit (noch ohne die rote Münze).');
        }
        await tippen(tester, roteMuenze);
        expect(slots(tester), [stueck, stueck, stueck, stueck, stueck, -1]);
        if (rueckgabeZiffer != null) {
          expect(tester.widget<Text>(find.byKey(const Key('leihen_rueckgabe_ziffer'))).data,
              rueckgabeZiffer, reason: 'AK2: 12 € zurückgegeben.');
          expect(tester.widget<Text>(find.byKey(const Key('leihen_rote_ziffer'))).data,
              roteZiffer, reason: 'AK2: Die rote Münze kostet 2 €.');
        }
        expect(sprache.aufrufe.last, KosmoTexte.leihenFertig(stueck * 5, stueck * 6, stueck),
            reason: 'AK2: Kosmo nennt die Beträge der Stufe.');
        pruefeLayout(tester, '$alter Jahre, Belohnung');
        expect(waechter.gefunden, isEmpty, reason: '$alter Jahre: Kein Layout-Fehler.');
      },
    );
  }

  testWidgets(
    'Zinsinsel: „Leihen kostet etwas“ ist offen (kein Schloss), „Erst sparen '
    'oder gleich leihen“ trägt das Schloss – beide Kacheln mit verschiedenen '
    'Bildern (AK1)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, pruefgroessen.first.groesse);
      final persistenz = InMemoryPersistence();
      final stand = standFuer(persistenz, 7);
      await stand.charakterErstellen(const Character());
      final sprache = FakeSpeechService();
      await tester.pumpWidget(
        MuenzRaketeApp(
          sound: FakeSoundService(),
          sprache: sprache,
          persistenz: persistenz,
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(const Key('planet_zinsinsel')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      final leihen = find.byKey(const Key('ort_karte_leihen'));
      final sparenOderLeihen = find.byKey(const Key('ort_karte_sparenOderLeihen'));
      expect(
        find.descendant(of: leihen, matching: find.byKey(const Key('ort_schloss'))),
        findsNothing,
        reason: 'AK1: „Leihen kostet etwas“ ist seit AP14 offen.',
      );
      expect(
        find.descendant(of: sparenOderLeihen, matching: find.byKey(const Key('ort_schloss'))),
        findsOneWidget,
        reason: 'AK1: „Erst sparen oder gleich leihen“ ist noch zu.',
      );
      expect(
        find.descendant(of: leihen, matching: find.byKey(const Key('leihen_piktogramm'))),
        findsOneWidget,
        reason: 'AK1: Die Leihen-Kachel zeigt die Hand mit dem Geld.',
      );
      expect(
        tester.getRect(leihen).overlaps(tester.getRect(sparenOderLeihen)),
        isFalse,
        reason: 'AK1: Die Kacheln überlappen nicht.',
      );
      await tester.tap(leihen);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('ort_screen_leihen')), findsOneWidget,
          reason: 'AK1: Die Kachel öffnet das Spiel.');
      expect(sprache.aufrufe, contains(KosmoTexte.leihenAnleitung),
          reason: 'AK1: Kosmo erklärt das Spiel per Sprachausgabe.');
    },
  );
}
