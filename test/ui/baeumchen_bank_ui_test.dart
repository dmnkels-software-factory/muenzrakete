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

/// Zinsinsel und Bäumchen-Bank (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP13 – Akzeptanzkriterien 1 bis 5): Die Zinsinsel ist nach
/// Freischaltung betretbar, Kosmo stellt sie per Sprachausgabe vor, und in
/// der Bäumchen-Bank legt das Kind Geld an, lässt Tage vergehen und erntet
/// die Zinsen – ohne Lesen, mit den Werten seiner Altersstufe, auf beiden
/// Tablet-Größen ohne Layout-Fehler.
///
/// Ablauf (7 Jahre, Stufe 1): Intro („Los!“) → fünf 1-€-Stücke aus dem
/// Beutel in die Erde tippen → der Tag-Knopf wird aktiv, „Ernten“ zu früh
/// ruft Kosmo auf den Plan (Wackler, ein Fehler) → drei Tage vergehen
/// lassen, das Bäumchen wechselt das Bild → Früchte (= 1 € Zinsen) →
/// „Ernten“ → Belohnung mit 2 Sternen → „Weiter“ zurück zur Zinsinsel mit
/// Häkchen; Herzstern bleibt gesperrt. Mit 9 Jahren zehn Stücke und vier
/// Tage, mit 10 Jahren ein 20-€-Schein, fünf Tage und Ziffern.
void main() {
  final los = find.byKey(const Key('bank_los'));
  final tag = find.byKey(const Key('bank_tag'));
  final ernten = find.byKey(const Key('bank_ernten'));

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

  /// Öffnet die Zinsinsel wie ein Kind: App startet in der Spielwelt →
  /// Zinsinsel antippen → Kachel der Bäumchen-Bank antippen.
  Future<FakeSpeechService> bankOeffnen(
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
    await tester.tap(find.byKey(const Key('ort_karte_baeumchenBank')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ort_screen_baeumchenBank')),
      findsOneWidget,
      reason: 'Die Kachel der Bäumchen-Bank öffnet das Spiel.',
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

  /// Die Stücke der Münz-Reihe in [bereich] in Reihenfolge (Cent je Stück).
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

  /// Die Wachstumsstufe des Bäumchen-Bildes (ValueKey `baeumchen_<stufe>`)
  /// – nach dem Setzen der Animationen ist genau ein Bild im Baum.
  int baumStufe(WidgetTester tester) {
    for (var stufe = 0; stufe <= 3; stufe++) {
      if (find.byKey(ValueKey('baeumchen_$stufe')).evaluate().isNotEmpty) {
        return stufe;
      }
    }
    fail('Kein Bäumchen-Bild im Baum.');
  }

  for (final (name: groessenName, groesse: groesse) in zielAufloesungen) {
    final wo = 'Bäumchen-Bank auf $groessenName';
    testWidgets(
      'Bäumchen-Bank auf $groessenName: „Los!“, fünf Münzen in die Erde, zu '
      'früh geerntet kostet Sterne, drei Tage später Früchte als Zinsen, '
      '„Ernten“ feiert, „Weiter“ führt zur Zinsinsel mit Häkchen – ohne '
      'Layout-Fehler (AK1, AK3, AK5)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, groesse);
        final sprache = await bankOeffnen(tester);

        // Intro: „Los!“ ist gelayoutet und treffbar, Kosmo erklärt vollständig.
        pruefeKnopf(tester, los, '$wo, Intro');
        pruefeBlase(tester, '$wo, Intro');
        expect(
          find.text(KosmoTexte.bankAnleitung),
          findsOneWidget,
          reason: '$wo, Intro: Kosmo erklärt das Spiel in der Blase.',
        );
        // Der Beutel liegt zur Schau, aber vor „Los!“ tut ein Tipp nichts.
        expect(
          find.byKey(const Key('bank_beutel')),
          findsOneWidget,
          reason: '$wo, Intro: Das Geld liegt sichtbar im Beutel.',
        );
        await tippen(tester, find.byKey(const Key('bank_beutel_muenze_0')));
        expect(
          muenzenCentListe(tester, find.byKey(const Key('bank_angelegt'))),
          isEmpty,
          reason: '$wo, Intro: Ein Tipp vor „Los!“ legt nichts in die Erde.',
        );
        expect(
          tag,
          findsNothing,
          reason: '$wo, Intro: Vor „Los!“ gibt es keinen Tag-Knopf.',
        );
        expect(
          find.byKey(const Key('bank_tag_gedaempft')),
          findsNothing,
          reason: '$wo, Intro: Auch keinen gedämpften.',
        );
        expect(
          sprache.aufrufe,
          contains(KosmoTexte.bankAnleitung),
          reason:
              '$wo, Intro: Kosmo liest die Anleitung per Sprachausgabe vor.',
        );
        // Fünf Tages-Symbole in der Kopfzeile, alle leer.
        for (var i = 1; i <= 5; i++) {
          expect(
            find.byKey(Key('bank_tag_$i')),
            i <= 3 ? findsOneWidget : findsNothing,
            reason: '$wo, Intro: Drei Tage in Stufe 1 (Tag $i).',
          );
        }
        expect(
          tester.widget<SymbolBild>(find.byKey(const Key('bank_tag_1'))).symbol,
          Symbol.sternLeer,
          reason: '$wo, Intro: Noch ist kein Tag vergangen.',
        );

        // „Los!“ startet: Der Beutel zeigt fünf 1-€-Stücke als Knöpfe, der
        // Tag-Knopf wartet gedämpft (nicht treffbar).
        await tippen(tester, los);
        expect(
          los,
          findsNothing,
          reason: '$wo: Nach „Los!“ verschwindet der Start-Knopf.',
        );
        expect(
          find.byKey(const Key('bank_beutel')),
          findsOneWidget,
          reason: '$wo: Der Beutel steht da.',
        );
        for (var i = 0; i < 5; i++) {
          pruefeKnopf(
            tester,
            find.byKey(Key('bank_beutel_muenze_$i')),
            '$wo, Beutel Stück $i',
          );
          expect(
            tester
                .widget<GeldStueckWidget>(
                  find.descendant(
                    of: find.byKey(Key('bank_beutel_muenze_$i')),
                    matching: find.byType(GeldStueckWidget),
                  ),
                )
                .cent,
            100,
            reason: '$wo, Beutel Stück $i: ein 1-€-Stück (zählbar).',
          );
        }
        expect(
          find.byKey(Key('bank_beutel_muenze_5')),
          findsNothing,
          reason: '$wo: Fünf Stücke in Stufe 1.',
        );
        expect(
          find.byKey(const Key('bank_tag_wartet')),
          findsOneWidget,
          reason: '$wo: Ohne angelegtes Geld wartet der Tag-Knopf gedämpft.',
        );
        expect(
          find.byKey(const Key('bank_tag_gedaempft')).hitTestable(),
          findsNothing,
          reason: '$wo: Der gedämpfte Tag-Knopf ist nicht treffbar.',
        );
        expect(
          ernten,
          findsNothing,
          reason: '$wo: Vor dem Anlegen gibt es nichts zu ernten.',
        );
        expect(
          muenzenCentListe(tester, find.byKey(const Key('bank_angelegt'))),
          isEmpty,
          reason: '$wo: Noch liegt kein Geld in der Erde.',
        );
        expect(
          baumStufe(tester),
          0,
          reason: '$wo: Das Bäumchen ist ein Setzling.',
        );
        expect(
          find.byKey(const Key('bank_zinsen_platzhalter')),
          findsOneWidget,
          reason: '$wo: Die Zins-Karte ist noch der Platzhalter.',
        );

        // Fünf Stücke tippen: Jeder Tipp legt ein Stück in die Erde; mit dem
        // letzten wird der Tag-Knopf aktiv und „Ernten“ erscheint.
        for (var i = 0; i < 5; i++) {
          await tippen(tester, find.byKey(Key('bank_beutel_muenze_0')));
        }
        expect(
          find.byKey(const Key('bank_beutel_leer')),
          findsOneWidget,
          reason: '$wo: Der Beutel ist leer und zeigt das Häkchen.',
        );
        expect(
          find.byKey(const Key('bank_beutel')),
          findsNothing,
          reason: '$wo: Keine Stücke mehr zum Tippen.',
        );
        expect(
          muenzenCentListe(tester, find.byKey(const Key('bank_angelegt'))),
          [100, 100, 100, 100, 100],
          reason: '$wo: 5 € liegen als fünf zählbare 1-€-Stücke in der Erde.',
        );
        expect(
          find.byKey(const Key('bank_tag_wartet')),
          findsNothing,
          reason: '$wo: Der Tag-Knopf wartet nicht mehr.',
        );
        pruefeKnopf(tester, tag, '$wo, angelegt');
        pruefeKnopf(tester, ernten, '$wo, angelegt');
        pruefeBlase(tester, '$wo, angelegt');
        expect(
          find.text(KosmoTexte.bankGeldAngelegt(500)),
          findsOneWidget,
          reason:
              '$wo, angelegt: Kosmo sagt, dass das Geld liegt und der Tag kommt.',
        );
        expect(
          tester.widget<SymbolBild>(find.byKey(const Key('bank_tag_1'))).symbol,
          Symbol.tippen,
          reason: '$wo, angelegt: Tag 1 ist der nächste.',
        );
        expect(
          tester.getRect(tag).overlaps(tester.getRect(ernten)),
          isFalse,
          reason: '$wo, angelegt: Tag- und Ernte-Knopf überlappen nicht.',
        );

        // Zu früh geerntet: Kosmo erklärt, das Spiel läuft weiter (ein Fehler).
        await tippen(tester, ernten);
        expect(
          find.byKey(const Key('belohnung')),
          findsNothing,
          reason: '$wo, zu früh: Keine Belohnung.',
        );
        expect(
          find.text(KosmoTexte.bankZuFrueh),
          findsOneWidget,
          reason: '$wo, zu früh: Kosmo sagt, dass das Geld Zeit braucht.',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.bankZuFrueh,
          reason: '$wo, zu früh: Kosmo liest den Hinweis vor.',
        );
        pruefeBlase(tester, '$wo, zu früh');
        pruefeKnopf(tester, tag, '$wo, zu früh');
        expect(
          baumStufe(tester),
          0,
          reason: '$wo, zu früh: Der Baum ist noch der Setzling.',
        );

        // Drei Tage vergehen lassen: Das Bäumchen wechselt das Bild, am
        // dritten Tag hängen die Früchte – die Zins-Karte zeigt 1 €.
        await tippen(tester, tag);
        expect(
          baumStufe(tester),
          1,
          reason: '$wo, Tag 1: Das Bäumchen ist gewachsen.',
        );
        expect(
          tester.widget<SymbolBild>(find.byKey(const Key('bank_tag_1'))).symbol,
          Symbol.stern,
          reason: '$wo, Tag 1: Tag 1 ist vergangen.',
        );
        expect(
          tester.widget<SymbolBild>(find.byKey(const Key('bank_tag_2'))).symbol,
          Symbol.tippen,
          reason: '$wo, Tag 1: Tag 2 ist der nächste.',
        );
        expect(
          find.text(KosmoTexte.bankTagVergegangen(1, 2)),
          findsOneWidget,
          reason: '$wo, Tag 1: Kosmo meldet den Tag.',
        );
        expect(
          find.byKey(const Key('bank_zinsen_platzhalter')),
          findsOneWidget,
          reason: '$wo, Tag 1: Noch keine Früchte.',
        );
        await tippen(tester, tag);
        expect(
          baumStufe(tester),
          2,
          reason: '$wo, Tag 2: Das Bäumchen ist größer.',
        );
        expect(
          find.byKey(const Key('bank_zinsen')),
          findsNothing,
          reason: '$wo, Tag 2: Noch keine Zinsen.',
        );
        expect(
          tag,
          findsOneWidget,
          reason: '$wo, Tag 2: Der Tag-Knopf ist noch da.',
        );
        await tippen(tester, tag);
        expect(
          baumStufe(tester),
          3,
          reason: '$wo, Tag 3: Das Bäumchen trägt Früchte.',
        );
        expect(
          find.byKey(const Key('bank_tag_3')),
          findsOneWidget,
          reason: '$wo, Tag 3: Das dritte Tages-Symbol steht da.',
        );
        expect(
          tester.widget<SymbolBild>(find.byKey(const Key('bank_tag_3'))).symbol,
          Symbol.stern,
          reason: '$wo, Tag 3: Alle Tage sind vergangen.',
        );
        expect(tag, findsNothing, reason: '$wo, Tag 3: Kein Tag mehr.');
        final zinsKarte = find.byKey(const Key('bank_zinsen'));
        expect(
          zinsKarte,
          findsOneWidget,
          reason: '$wo, Tag 3: Die Zins-Karte ist da.',
        );
        expect(
          find.descendant(
            of: zinsKarte,
            matching: find.byKey(const Key('bank_frucht')),
          ),
          findsOneWidget,
          reason: '$wo, Tag 3: Die Karte zeigt die Frucht.',
        );
        expect(muenzenCentListe(tester, zinsKarte), [
          100,
        ], reason: '$wo, Tag 3: Die Zinsen sind 1 € als ein 1-€-Stück.');
        expect(
          muenzenCentListe(tester, find.byKey(const Key('bank_angelegt'))),
          [100, 100, 100, 100, 100],
          reason: '$wo, Tag 3: Das angelegte Geld liegt weiter in der Erde.',
        );
        pruefeBlase(tester, '$wo, Tag 3');
        expect(
          find.text(KosmoTexte.bankFruechteReif(100)),
          findsOneWidget,
          reason: '$wo, Tag 3: Kosmo nennt die Früchte als Zinsen.',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.bankFruechteReif(100),
          reason: '$wo, Tag 3: Kosmo liest den Satz vor.',
        );
        pruefeKnopf(tester, ernten, '$wo, Tag 3');
        expect(
          tester.getRect(ernten).width,
          greaterThan(300),
          reason: '$wo, Tag 3: „Ernten“ füllt die Knopf-Zeile allein.',
        );
        expect(
          tester.getRect(zinsKarte).overlaps(tester.getRect(ernten)),
          isFalse,
          reason: '$wo, Tag 3: Zins-Karte und „Ernten“ überlappen nicht.',
        );

        // Ernten: Belohnung mit zwei Sternen (ein zu frühes Ernten).
        await tippen(tester, ernten);
        expect(
          find.byKey(const Key('belohnung')),
          findsOneWidget,
          reason: '$wo, Ernten: Die Belohnung erscheint.',
        );
        expect(
          find.byKey(const Key('bank_frucht_abzeichen')),
          findsOneWidget,
          reason: '$wo, Ernten: Die Frucht ist das Abzeichen.',
        );
        expect(
          find.byKey(const Key('belohnung_nochmal_button')),
          findsOneWidget,
          reason: '$wo, Ernten: Die Belohnung bietet „Nochmal“ an.',
        );

        // Weiter: zurück zur Zinsinsel, die Bäumchen-Bank trägt das Häkchen,
        // der Herzstern bleibt gesperrt.
        await tippen(tester, find.byKey(const Key('belohnung_weiter_button')));
        expect(
          find.byKey(const Key('ort_screen_baeumchenBank')),
          findsNothing,
          reason: '$wo: „Weiter“ verlässt die Bäumchen-Bank.',
        );
        expect(
          find.byKey(const Key('ort_karte_baeumchenBank')),
          findsOneWidget,
          reason: '$wo: Das Kind steht wieder auf der Zinsinsel.',
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('ort_karte_baeumchenBank')),
            matching: find.byKey(const Key('ort_haken')),
          ),
          findsOneWidget,
          reason:
              '$wo: Die Bäumchen-Bank trägt das Häkchen – der Ort ist geschafft.',
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('ort_karte_baeumchenBank')),
            matching: find.byKey(const Key('ort_sterne')),
          ),
          findsOneWidget,
          reason: '$wo: Die Kachel zeigt die Sterne.',
        );
        expect(
          find.byKey(const Key('planet_gesperrt_herzstern')),
          findsOneWidget,
          reason: '$wo: Der Herzstern bleibt gesperrt – zwei Orte fehlen noch.',
        );
      },
    );
  }

  testWidgets(
    'Zinsinsel: Nach der Freischaltung zeigt der Planet drei Orte ohne Lesen '
    'erkennbar – Bäumchen-Bank und Leihen offen, Sparen-oder-Leihen mit '
    'Schloss –, Kosmo stellt ihn per Sprachausgabe vor und erklärt die '
    'geschlossene Kachel (AK1, AK2)',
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

      // Vorher: Zinsinsel frei, Herzstern gesperrt.
      expect(
        find.byKey(const Key('planet_gesperrt_zinsinsel')),
        findsNothing,
        reason: 'AK1: Die Zinsinsel ist freigeschaltet.',
      );
      expect(
        find.byKey(const Key('planet_gesperrt_herzstern')),
        findsOneWidget,
        reason: 'AK1: Der Herzstern ist noch gesperrt.',
      );

      // Betreten: Kosmo stellt die Zinsinsel vor (Blase und Sprachausgabe).
      await tester.tap(find.byKey(const Key('planet_zinsinsel')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.text('Zinsinsel'),
        findsOneWidget,
        reason: 'AK1: Unter der Planeten-Reihe steht „Zinsinsel“.',
      );
      expect(
        sprache.aufrufe,
        contains(KosmoTexte.weltIntro(WeltId.zinsinsel)),
        reason: 'AK2: Kosmo stellt die Zinsinsel per Sprachausgabe vor.',
      );
      expect(
        find.text(KosmoTexte.weltIntro(WeltId.zinsinsel)),
        findsOneWidget,
        reason: 'AK2: Der Satz steht in der Blase.',
      );

      // Drei Kacheln mit verschiedenen Bildern; eine mit Schloss.
      final offen = find.byKey(const Key('ort_karte_baeumchenBank'));
      final leihen = find.byKey(const Key('ort_karte_leihen'));
      final sparenOderLeihen = find.byKey(
        const Key('ort_karte_sparenOderLeihen'),
      );
      for (final kachel in [offen, leihen, sparenOderLeihen]) {
        expect(kachel, findsOneWidget, reason: 'AK1: Drei Orte sind sichtbar.');
        expect(
          kachel.hitTestable(),
          findsOneWidget,
          reason: 'AK1: Die Kachel ist treffbar.',
        );
        final rect = tester.getRect(kachel);
        expect(
          rect.width >= AppTouch.min && rect.height >= AppTouch.min,
          isTrue,
          reason: 'AK1: Die Kachel ist ein Touch-Ziel ≥ 48 dp ($rect).',
        );
      }
      expect(
        tester.getRect(offen).overlaps(tester.getRect(leihen)),
        isFalse,
        reason: 'AK1: Die Kacheln überlappen nicht.',
      );
      expect(
        tester.getRect(leihen).overlaps(tester.getRect(sparenOderLeihen)),
        isFalse,
        reason: 'AK1: Die Kacheln überlappen nicht.',
      );
      for (final kachel in [offen, leihen]) {
        expect(
          find.descendant(
            of: kachel,
            matching: find.byKey(const Key('ort_schloss')),
          ),
          findsNothing,
          reason: 'AK1: Die Bäumchen-Bank und „Leihen kostet etwas“ sind offen.',
        );
      }
      expect(
        find.descendant(
          of: sparenOderLeihen,
          matching: find.byKey(const Key('ort_schloss')),
        ),
        findsOneWidget,
        reason: 'AK1: Sparen-oder-Leihen trägt das Schloss.',
      );
      // Ohne Lesen erkennbar: drei verschiedene Bilder (Bäumchen, Hand mit
      // Münzen, Sparschwein mit Fragezeichen und Münze mit Kreispfeil).
      expect(
        find.descendant(
          of: offen,
          matching: find.byKey(const Key('baeumchenBank_baum')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: leihen,
          matching: find.byKey(const Key('leihen_piktogramm')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sparenOderLeihen,
          matching: find.byKey(const Key('sparenOderLeihen_frage')),
        ),
        findsOneWidget,
      );

      // Eine geschlossene Kachel: Kosmo sagt, dass hier noch zu ist.
      final zuvor = sprache.aufrufe.length;
      await tester.tap(sparenOderLeihen);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        sprache.aufrufe.length,
        zuvor + 1,
        reason: 'AK1: Kosmo antwortet auf das Antippen mit einem Satz.',
      );
      expect(
        sprache.aufrufe.last,
        KosmoTexte.ortNochZu,
        reason: 'AK1: Kosmo sagt, dass hier noch zu ist.',
      );
      expect(
        find.byKey(const Key('ort_screen_sparenOderLeihen')),
        findsNothing,
        reason: 'AK1: Die geschlossene Kachel öffnet kein Spiel.',
      );
    },
  );

  for (final (alter, erwarteteStuecke, tage, zinsen) in [
    (9, 10, 4, <int>[100, 100]),
    (10, 1, 5, <int>[200, 200]),
  ]) {
    testWidgets(
      'Bäumchen-Bank mit $alter Jahren auf dem Fire HD 10: $erwarteteStuecke Stück(e) '
      'im Beutel, $tage Tage, Zinsen $zinsen ct – Ziffern ab 10 Jahren (AK2)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, pruefgroessen.first.groesse);
        await bankOeffnen(tester, alter: alter);
        await tippen(tester, los);
        for (var i = 0; i < erwarteteStuecke; i++) {
          pruefeKnopf(
            tester,
            find.byKey(Key('bank_beutel_muenze_$i')),
            'Alter $alter, Stück $i',
          );
        }
        expect(
          find.byKey(Key('bank_beutel_muenze_$erwarteteStuecke')),
          findsNothing,
          reason: 'Alter $alter: Genau $erwarteteStuecke Stück(e) im Beutel.',
        );
        for (var i = 1; i <= tage; i++) {
          expect(
            find.byKey(Key('bank_tag_$i')),
            findsOneWidget,
            reason: 'Alter $alter: $tage Tage.',
          );
        }
        expect(
          find.byKey(Key('bank_tag_${tage + 1}')),
          findsNothing,
          reason: 'Alter $alter: Kein Tag mehr als $tage.',
        );
        // Der Beutel ist bei zehn Stücken in mehreren Zeilen und überlappt
        // nichts.
        final bereich = tester.getRect(
          find.byKey(const Key('bank_beutel_bereich')),
        );
        final baum = tester.getRect(find.byKey(const Key('bank_baeumchen')));
        expect(
          bereich.overlaps(baum),
          isFalse,
          reason: 'Alter $alter: Beutel und Bäumchen überlappen nicht.',
        );
        for (var i = 0; i < erwarteteStuecke; i++) {
          await tippen(tester, find.byKey(Key('bank_beutel_muenze_0')));
        }
        final angelegt = find.byKey(const Key('bank_angelegt'));
        expect(
          muenzenCentListe(tester, angelegt).length,
          erwarteteStuecke,
          reason:
              'Alter $alter: Das Geld liegt in denselben Stücken in der Erde.',
        );
        final mitZiffer = alter >= 10;
        expect(
          find.descendant(
            of: angelegt,
            matching: find.byKey(const Key('muenz_reihe_ziffer')),
          ),
          mitZiffer ? findsOneWidget : findsNothing,
          reason: 'Alter $alter: Ziffer ab 10 Jahren.',
        );
        for (var i = 0; i < tage; i++) {
          await tippen(tester, tag);
        }
        expect(
          muenzenCentListe(tester, find.byKey(const Key('bank_zinsen'))),
          zinsen,
          reason: 'Alter $alter: Die Zinsen entsprechen Tabelle 1.',
        );
        if (mitZiffer) {
          // Entwurf Abschnitt 5: Zahlen ab Stufe 3 in 40–56 sp – die Zins-
          // Ziffer genau so groß wie die des angelegten Gelds (Hinweis der
          // Rolle Test zu PR #52), und in voller Größe, nicht verkleinert
          // durch die FittedBox der Reihe.
          for (final bereich in const [
            Key('bank_angelegt'),
            Key('bank_zinsen'),
          ]) {
            final ziffer = find.descendant(
              of: find.byKey(bereich),
              matching: find.byKey(const Key('muenz_reihe_ziffer')),
            );
            expect(ziffer, findsOneWidget, reason: 'Alter $alter: Ziffer in $bereich.');
            expect(
              tester.widget<Text>(ziffer).style,
              AppText.zahl,
              reason: 'Alter $alter: Die Ziffer in $bereich steht in 40 sp (AppText.zahl).',
            );
            final rect = tester.getRect(ziffer);
            expect(
              rect.height,
              greaterThanOrEqualTo(51.5),
              reason:
                  'Alter $alter: Die Ziffer in $bereich steht in voller Größe '
                  '(52-dp-Zeile, nicht verkleinert): $rect.',
            );
          }
          final karte = tester.getRect(find.byKey(const Key('bank_zinsen')));
          final zinsZiffer = tester.getRect(
            find.descendant(
              of: find.byKey(const Key('bank_zinsen')),
              matching: find.byKey(const Key('muenz_reihe_ziffer')),
            ),
          );
          expect(
            karte.contains(zinsZiffer.topLeft) &&
                karte.contains(zinsZiffer.bottomRight),
            isTrue,
            reason: 'Alter $alter: Die Zins-Ziffer liegt ganz in der Zins-Karte.',
          );
        } else {
          expect(
            find.descendant(
              of: find.byKey(const Key('bank_zinsen')),
              matching: find.byKey(const Key('muenz_reihe_ziffer')),
            ),
            findsNothing,
            reason: 'Alter $alter: Vor 10 Jahren keine Ziffer auf der Zins-Karte.',
          );
        }
        expect(
          baumStufe(tester),
          3,
          reason: 'Alter $alter: Nach $tage Tagen hängen Früchte.',
        );
        await tippen(tester, ernten);
        expect(
          find.byKey(const Key('belohnung')),
          findsOneWidget,
          reason: 'Alter $alter: Ohne Fehler → Belohnung.',
        );
      },
    );
  }

  testWidgets(
    '„Nochmal“ in der Belohnung der Bäumchen-Bank startet eine frische Runde '
    'mit vollem Beutel, die zweite Ernte feiert erneut (AK3)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, pruefgroessen.first.groesse);
      await bankOeffnen(tester);
      await tippen(tester, los);
      for (var i = 0; i < 5; i++) {
        await tippen(tester, find.byKey(Key('bank_beutel_muenze_0')));
      }
      for (var i = 0; i < 3; i++) {
        await tippen(tester, tag);
      }
      await tippen(tester, ernten);
      expect(find.byKey(const Key('belohnung')), findsOneWidget);
      await tippen(tester, find.byKey(const Key('belohnung_nochmal_button')));
      expect(
        find.byKey(const Key('belohnung')),
        findsNothing,
        reason: 'AK3: „Nochmal“ schließt die Belohnung.',
      );
      expect(
        find.byKey(const Key('bank_beutel_muenze_0')),
        findsOneWidget,
        reason: 'AK3: Der Beutel ist wieder voll.',
      );
      expect(
        baumStufe(tester),
        0,
        reason: 'AK3: Das Bäumchen ist wieder der Setzling.',
      );
      expect(
        find.text(KosmoTexte.bankNochmal),
        findsOneWidget,
        reason: 'AK3: Kosmo sagt: Alles auf Anfang.',
      );
      for (var i = 0; i < 5; i++) {
        await tippen(tester, find.byKey(Key('bank_beutel_muenze_0')));
      }
      for (var i = 0; i < 3; i++) {
        await tippen(tester, tag);
      }
      await tippen(tester, ernten);
      expect(
        find.byKey(const Key('belohnung')),
        findsOneWidget,
        reason: 'AK3: Die zweite Runde endet in der Belohnung.',
      );
    },
  );
}
