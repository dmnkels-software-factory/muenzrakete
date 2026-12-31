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
import 'package:muenzrakete/ui/screens/places/wunschmond/sparschwein_rennen_screen.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/pruefgroessen.dart';
import 'helpers/ui_checks.dart';

/// Sparschwein-Rennen auf dem Wunschmond (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP2 – Akzeptanzkriterien 1 bis 3): Die Rakete des Kindes
/// wächst mit jedem gesparten Euro, das Rennen ist ohne Lesen spielbar, und
/// die Werte richten sich nach dem Alter.
///
/// Gespielt wie ein Kind auf beiden Tablet-Größen: Intro („Los!“) → Station
/// mit „Sparen“ / „Ausgeben“ → Misserfolg („Nochmal“) → neue Fahrt bis zur
/// Belohnung → zurück zum Wunschmond mit Häkchen; dazu mit 10 Jahren (fünf
/// Stationen, Münze 2 €, Ziel 4 €, Ziffern neben den Münzen) den Ablauf der
/// letzten Station und das Ende der Uhr. Jeder Knopf muss gelayoutet
/// (≥ 48 dp), treffbar und frei von Layout-Fehlern sein, Kosmos Sätze müssen
/// vollständig in der Sprechblase stehen, und die Rakete muss auf dem
/// Bildschirm sichtbar wachsen.
void main() {
  final los = find.byKey(const Key('rennen_los'));
  final sparen = find.byKey(const Key('rennen_sparen'));
  final ausgeben = find.byKey(const Key('rennen_ausgeben'));
  final nochmal = find.byKey(const Key('rennen_nochmal'));
  final uhr = find.byKey(const Key('spiel_uhr_sekunden'));

  /// Öffnet den Wunschmond wie ein Kind: Spielstand mit drei geschafften Orten
  /// der ersten Welt → App startet in der Spielwelt → Wunschmond antippen.
  /// Standardmäßig 7 Jahre (jüngste Stufe); mit [alter] gilt eine andere
  /// Stufe. Liefert den Fake der Sprachausgabe (die Aufrufe stehen in
  /// `aufrufe`).
  Future<FakeSpeechService> wunschmondOeffnen(
    WidgetTester tester, {
    int alter = 7,
  }) async {
    final persistenz = InMemoryPersistence();
    final sprache = FakeSpeechService();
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
        sprache: sprache,
        persistenz: persistenz,
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('planet_wunschmond')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ort_karte_sparschweinRennen')),
      findsOneWidget,
      reason: 'Der Wunschmond zeigt die Kachel des Sparschwein-Rennens.',
    );
    return sprache;
  }

  /// Öffnet das Rennen wie ein Kind: Spielstand mit drei geschafften Orten
  /// der ersten Welt → App startet in der Spielwelt → Wunschmond antippen →
  /// Kachel des Rennens antippen. Standardmäßig 7 Jahre (jüngste Stufe: 30 s,
  /// 3 Stationen, Münze 1 €, Ziel 2 €); mit [alter] gilt eine andere Stufe.
  Future<FakeSpeechService> rennenOeffnen(
    WidgetTester tester, {
    int alter = 7,
  }) async {
    final sprache = await wunschmondOeffnen(tester, alter: alter);
    expect(
      find.byKey(const Key('ort_karte_sparschweinRennen')),
      findsOneWidget,
      reason: 'Der Wunschmond zeigt die Kachel des Sparschwein-Rennens.',
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('ort_karte_sparschweinRennen')),
        matching: find.byKey(const Key('ort_schloss')),
      ),
      findsNothing,
      reason:
          'Die Kachel des Rennens trägt kein Schloss – das Spiel ist offen.',
    );
    await tester.tap(find.byKey(const Key('ort_karte_sparschweinRennen')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ort_screen_sparschweinRennen')),
      findsOneWidget,
      reason: 'Die Kachel des Rennens öffnet das Spiel.',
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

  /// Die Stücke der Münz-Reihe in [bereich] in Reihenfolge (Cent je Stück) –
  /// ob das Kind lauter 1-€-Stücke zählt (Stufen 1–2) oder die größte Münze
  /// sieht (ab Stufe 3).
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

  /// Summe der Münzen (Cent) in [bereich] – die Münz-Reihe, wie das Kind
  /// sie zählt.
  int muenzenCentIn(WidgetTester tester, Finder bereich) =>
      muenzenCentListe(tester, bereich).fold(0, (a, b) => a + b);

  /// Die Größe der Rakete auf dem Bildschirm (globale Ecken ihres
  /// Render-Kastens – enthält die Skalierungs-Stufe).
  Size raketeAufDemBildschirm(WidgetTester tester) {
    final box = tester.renderObject<RenderBox>(
      find.byKey(const Key('rennen_rakete')),
    );
    final lo = box.localToGlobal(Offset.zero);
    final hi = box.localToGlobal(box.size.bottomRight(Offset.zero));
    return Size((hi.dx - lo.dx).abs(), (hi.dy - lo.dy).abs());
  }

  /// Die obere Kante der Rakete auf dem Bildschirm (globale y-Position) –
  /// für das Abheben: Beim Ziel wandert sie nach oben, ohne dass die Rakete
  /// ihre Größe ändert; nach „Nochmal“ steht sie wieder an derselben Stelle.
  double raketeOben(WidgetTester tester) => tester
      .renderObject<RenderBox>(find.byKey(const Key('rennen_rakete')))
      .localToGlobal(Offset.zero)
      .dy;

  int uhrSekunden(WidgetTester tester) =>
      int.parse(tester.widget<Text>(uhr).data!);

  for (final (name: groessenName, groesse: groesse) in zielAufloesungen) {
    final wo = 'Sparschwein-Rennen auf $groessenName';
    testWidgets(
      'Sparschwein-Rennen auf $groessenName: „Los!“ startet bei Station 1 mit '
      'einer 1-€-Münze, „Ausgeben“ lässt die Rakete und das Schwein, wie sie '
      'sind, „Sparen“ lässt die Rakete wachsen, nach der letzten Station ohne '
      'Ziel bietet Kosmo „Nochmal“ an, eine neue Fahrt mit zweimal Sparen '
      'erreicht das Ziel – die Rakete hebt ab, bevor die Belohnung erscheint –, '
      '„Nochmal“ in der Belohnung startet frisch mit der Rakete wieder über dem '
      'Schwein, „Weiter“ führt zum Wunschmond mit Häkchen – ohne Layout-Fehler '
      '(AK1, AK3)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, groesse);
        final sprache = await rennenOeffnen(tester);
        final stand = ZustandScope.of(
          tester.element(find.byKey(const Key('ort_screen_sparschweinRennen'))),
        );
        final sterneDavor = stand.sterne;
        final geldDavor = stand.taschengeldCent;

        // Intro: „Los!“ ist gelayoutet und treffbar, Kosmo erklärt vollständig
        // und per Sprachausgabe; keine Entscheidung, keine Uhr, kein Schwein.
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
          find.text(KosmoTexte.rennenAnleitung),
          findsOneWidget,
          reason: '$wo, Intro: Kosmo erklärt das Spiel in der Blase.',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.rennenAnleitung,
          reason: '$wo, Intro: Kosmo liest die Erklärung vor.',
        );
        expect(
          sparen,
          findsNothing,
          reason: '$wo, Intro: Vor „Los!“ gibt es keine Entscheidung.',
        );
        expect(
          ausgeben,
          findsNothing,
          reason: '$wo, Intro: Vor „Los!“ gibt es keine Entscheidung.',
        );
        expect(
          uhr,
          findsNothing,
          reason: '$wo, Intro: Vor „Los!“ läuft keine Uhr.',
        );
        expect(
          muenzenCentIn(tester, find.byKey(const Key('rennen_ziel'))),
          200,
          reason: '$wo, Intro: Das Ziel ist 2 € (Stufe 1).',
        );
        expect(
          muenzenCentListe(tester, find.byKey(const Key('rennen_ziel'))),
          [100, 100],
          reason:
              '$wo, Intro: Das Ziel 2 € besteht aus zwei 1-€-Stücken wie das '
              'Gesparte im Schwein – zählbar, kein 2-€-Stück (Review PR #35).',
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('rennen_ziel')),
            matching: find.byKey(const Key('muenz_reihe_ziffer')),
          ),
          findsNothing,
          reason: '$wo, Intro: In Stufe 1 steht keine Ziffer am Ziel.',
        );
        expect(
          muenzenCentIn(tester, find.byKey(const Key('rennen_gespart'))),
          0,
          reason: '$wo, Intro: Das Schwein ist leer.',
        );
        expect(
          find.byKey(const Key('muenz_reihe_leer')),
          findsOneWidget,
          reason:
              '$wo, Intro: Das Schwein zeigt den Platzhalter „noch nichts“.',
        );
        expect(
          find.byKey(const Key('rennen_muenze')),
          findsNothing,
          reason: '$wo, Intro: Vor „Los!“ liegt keine Münze an der Station.',
        );
        for (var station = 1; station <= 3; station++) {
          expect(
            tester
                .widget<SymbolBild>(find.byKey(Key('rennen_station_$station')))
                .symbol,
            Symbol.sternLeer,
            reason: '$wo, Intro: Station $station ist noch leer.',
          );
        }
        expect(
          find.byKey(const Key('rennen_station_4')),
          findsNothing,
          reason: '$wo, Intro: Die Stufe hat drei Stationen.',
        );
        final raketeKlein = raketeAufDemBildschirm(tester);
        final zuvorLos = sprache.aufrufe.length;

        // „Los!“: Station 1 mit der 1-€-Münze, die Uhr läuft ab 30.
        await tippen(tester, los);
        expect(
          los,
          findsNothing,
          reason: '$wo: Nach „Los!“ verschwindet der Start-Knopf.',
        );
        pruefeKnopf(tester, sparen, '$wo, Station 1');
        pruefeKnopf(tester, ausgeben, '$wo, Station 1');
        // Wo die Rakete steht, solange nichts gespart ist (Stufe 1: 1,0) –
        // nach „Nochmal“ steht sie wieder genau hier.
        final raketeObenGestartet = raketeOben(tester);
        pruefeKeineUeberlappung(
          tester,
          interaktiv: {
            'Sparen': sparen,
            'Ausgeben': ausgeben,
            'Zurück': find.byKey(const Key('spiel_zurueck_button')),
          },
        );
        expect(
          muenzenCentIn(tester, find.byKey(const Key('rennen_muenze'))),
          100,
          reason: '$wo, Station 1: An der Station liegt 1 €.',
        );
        expect(
          uhrSekunden(tester),
          30,
          reason: '$wo, Station 1: Die Uhr beginnt bei 30 s.',
        );
        expect(
          tester
              .widget<SymbolBild>(find.byKey(const Key('rennen_station_1')))
              .symbol,
          Symbol.tippen,
          reason: '$wo, Station 1: Station 1 ist dran.',
        );
        expect(
          sprache.aufrufe.length,
          zuvorLos,
          reason:
              '$wo, Station 1: Kosmo hat beim Start keinen weiteren Satz '
              'gesagt – die Uhr startet mit voller Zeit.',
        );

        // „Ausgeben“ an Station 1: Münze weg (Blitz kurz sichtbar), Schwein
        // leer, Rakete unverändert, Kosmo sagt es; Station 2 ist dran.
        await tester.tap(ausgeben);
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          find.byKey(const Key('rennen_blitz_bild')),
          findsOneWidget,
          reason: '$wo, Ausgeben: Der Blitz zeigt, dass die Münze weg ist.',
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('rennen_blitz_bild')),
          findsNothing,
          reason: '$wo, Ausgeben: Der Blitz verschwindet wieder.',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.rennenAusgegeben,
          reason: '$wo, Ausgeben: Kosmo sagt, dass die Münze weg ist.',
        );
        expect(
          find.text(KosmoTexte.rennenAusgegeben),
          findsOneWidget,
          reason: '$wo, Ausgeben: Derselbe Satz steht in der Blase.',
        );
        pruefeBlase(tester, '$wo, Ausgeben');
        expect(
          muenzenCentIn(tester, find.byKey(const Key('rennen_gespart'))),
          0,
          reason: '$wo, Ausgeben: Die ausgegebene Münze ist nicht im Schwein.',
        );
        expect(
          muenzenCentIn(tester, find.byKey(const Key('rennen_muenze'))),
          100,
          reason: '$wo, Ausgeben: An Station 2 liegt die nächste Münze.',
        );
        expect(
          raketeAufDemBildschirm(tester).width,
          closeTo(raketeKlein.width, raketeKlein.width * 0.01),
          reason: '$wo, Ausgeben: Ohne Sparen bleibt die Rakete, wie sie war.',
        );
        expect(
          tester
              .widget<SymbolBild>(find.byKey(const Key('rennen_station_1')))
              .symbol,
          Symbol.stern,
          reason: '$wo, Ausgeben: Station 1 ist passiert.',
        );

        // „Sparen“ an Station 2: 1 € im Schwein, die Rakete ist gewachsen.
        await tippen(tester, sparen);
        expect(
          muenzenCentIn(tester, find.byKey(const Key('rennen_gespart'))),
          100,
          reason: '$wo, Sparen: 1 € liegt im Schwein.',
        );
        expect(
          muenzenCentListe(tester, find.byKey(const Key('rennen_gespart'))),
          [100],
          reason:
              '$wo, Sparen: Das Gesparte ist ein 1-€-Stück – genau eins der '
              'zwei Stücke am Ziel, der Rest ist am Ziel abzählbar.',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.rennenGespart,
          reason: '$wo, Sparen: Kosmo sagt, dass die Rakete gewachsen ist.',
        );
        pruefeBlase(tester, '$wo, Sparen');
        final raketeGewachsen = raketeAufDemBildschirm(tester);
        expect(
          raketeGewachsen.width,
          greaterThan(raketeKlein.width * 1.05),
          reason:
              '$wo, Sparen: Die Rakete ist auf dem Bildschirm gewachsen '
              '(${raketeKlein.width} → ${raketeGewachsen.width} dp).',
        );
        expect(
          raketeGewachsen.height,
          greaterThan(raketeKlein.height * 1.05),
          reason: '$wo, Sparen: Die Rakete ist auch höher.',
        );

        // „Sparen“ an Station 3: 2 € – das Ziel ist erreicht. Zuerst hebt die
        // Rakete ab (Entwurf: „Ziel erreicht → Rakete hebt ab“): Sie steigt
        // aus ihrem Slot, Kosmo sagt den Erfolg dazu, die Belohnung kommt erst
        // danach – mit 2 Sternen (einmal ausgegeben); Kosmo sagt den Erfolg
        // genau einmal, derselbe Satz steht in der Blase.
        final zuvor = sprache.aufrufe.length;
        final raketeObenDavor = raketeOben(tester);
        await tester.tap(sparen);
        // Erster Frame (die Animationen starten), dann 150 ms hinein: Die
        // Rakete ist schon ein Stück gestiegen.
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump(const Duration(milliseconds: 150));
        expect(
          raketeOben(tester),
          lessThan(raketeObenDavor - 1),
          reason:
              '$wo, Ziel: Die Rakete hebt ab – ihre obere Kante ist schon '
              'höher als davor ($raketeObenDavor → ${raketeOben(tester)} dp).',
        );
        expect(
          find.byKey(const Key('belohnung')),
          findsNothing,
          reason:
              '$wo, Ziel: Während die Rakete abhebt, ist die Belohnung '
              'noch nicht da – das Kind sieht sie steigen.',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.rennenGeschafft,
          reason: '$wo, Ziel: Kosmo sagt den Erfolg schon beim Abheben.',
        );
        expect(
          sprache.aufrufe.length,
          zuvor + 1,
          reason: '$wo, Ziel: Das ist der einzige neue Satz.',
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        final belohnung = find.byKey(const Key('belohnung'));
        expect(
          belohnung,
          findsOneWidget,
          reason: '$wo: 2 € im Schwein erreichen das Ziel – Belohnung.',
        );
        expect(
          sprache.aufrufe.length,
          zuvor + 1,
          reason: '$wo: Zum Erfolg spricht Kosmo genau einen Satz.',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.rennenGeschafft,
          reason: '$wo: Kosmo feiert, dass die Rakete abhebt.',
        );
        expect(
          find.text(KosmoTexte.rennenGeschafft),
          findsOneWidget,
          reason: '$wo: Derselbe Satz steht in der Blase.',
        );
        pruefeBlase(tester, '$wo, Belohnung');
        var voll = 0;
        for (var i = 0; i < 3; i++) {
          final stern = tester.widget<SymbolBild>(
            find.byKey(Key('belohnung_stern_$i')),
          );
          if (stern.symbol == Symbol.stern) voll++;
        }
        expect(voll, 2, reason: '$wo: Einmal ausgegeben → 2 Sterne.');
        expect(
          sparen,
          findsNothing,
          reason: '$wo: In der Belohnung gibt es keine Entscheidung.',
        );
        expect(
          nochmal,
          findsNothing,
          reason:
              '$wo: Im Spielfeld steht kein „Nochmal“ – die Belohnung hat '
              'ihren eigenen.',
        );
        expect(
          uhr,
          findsNothing,
          reason: '$wo: Nach dem Ziel läuft keine Uhr mehr.',
        );
        expect(
          muenzenCentIn(tester, find.byKey(const Key('rennen_gespart'))),
          200,
          reason: '$wo: Das Ziel (2 €) liegt im Schwein.',
        );
        expect(
          muenzenCentListe(tester, find.byKey(const Key('rennen_gespart'))),
          muenzenCentListe(tester, find.byKey(const Key('rennen_ziel'))),
          reason:
              '$wo: Schwein und Ziel zeigen dieselben Stücke – das Kind '
              'sieht am Zählen, dass das Ziel erreicht ist.',
        );
        expect(
          stand
              .ortFortschritt(WeltId.wunschmond, SparschweinRennenOrt.idWert)
              .sterne,
          2,
          reason: '$wo: Der Ort ist mit 2 Sternen im Spielstand.',
        );

        // „Nochmal“ in der Belohnung: frische Fahrt – Schwein leer, Rakete
        // klein, Uhr wieder voll, Kosmo erklärt erneut.
        pruefeKnopf(
          tester,
          find.byKey(const Key('belohnung_nochmal_button')),
          '$wo, Belohnung',
        );
        pruefeKnopf(
          tester,
          find.byKey(const Key('belohnung_weiter_button')),
          '$wo, Belohnung',
        );
        await tippen(tester, find.byKey(const Key('belohnung_nochmal_button')));
        expect(
          belohnung,
          findsNothing,
          reason: '$wo: „Nochmal“ in der Belohnung schließt sie.',
        );
        expect(
          find.text(KosmoTexte.rennenGeschafft),
          findsNothing,
          reason: '$wo: Vom Lob der ersten Fahrt steht nichts mehr.',
        );
        expect(
          find.text(KosmoTexte.rennenAnleitung),
          findsOneWidget,
          reason: '$wo: Kosmo erklärt das Rennen für die neue Fahrt.',
        );
        expect(
          sprache.aufrufe.last,
          KosmoTexte.rennenAnleitung,
          reason: '$wo: … und liest die Erklärung wieder vor.',
        );
        pruefeBlase(tester, '$wo, zweite Fahrt');
        expect(
          muenzenCentIn(tester, find.byKey(const Key('rennen_gespart'))),
          0,
          reason: '$wo, zweite Fahrt: Das Schwein ist leer.',
        );
        expect(
          muenzenCentIn(tester, find.byKey(const Key('rennen_muenze'))),
          100,
          reason: '$wo, zweite Fahrt: Wieder 1 € an Station 1.',
        );
        expect(
          uhrSekunden(tester),
          greaterThanOrEqualTo(28),
          reason:
              '$wo, zweite Fahrt: Die Uhr steht wieder nahe der vollen '
              'Renndauer (${uhrSekunden(tester)} s).',
        );
        expect(
          raketeAufDemBildschirm(tester).width,
          lessThan(raketeGewachsen.width),
          reason: '$wo, zweite Fahrt: Die Rakete ist wieder klein.',
        );
        expect(
          raketeOben(tester),
          closeTo(raketeObenGestartet, 0.5),
          reason:
              '$wo, zweite Fahrt: Die Rakete steht wieder über dem Schwein '
              '– an derselben Stelle wie beim Start '
              '($raketeObenGestartet → ${raketeOben(tester)} dp).',
        );
        expect(
          tester
              .widget<SymbolBild>(find.byKey(const Key('rennen_station_1')))
              .symbol,
          Symbol.tippen,
          reason: '$wo, zweite Fahrt: Station 1 ist wieder dran.',
        );
        pruefeKnopf(tester, sparen, '$wo, zweite Fahrt, Station 1');
        pruefeKnopf(tester, ausgeben, '$wo, zweite Fahrt, Station 1');

        // Zweimal sparen → 2 € → Belohnung mit 3 Sternen.
        await tippen(tester, sparen);
        await tippen(tester, sparen);
        expect(
          belohnung,
          findsOneWidget,
          reason: '$wo: Die zweite Fahrt erreicht das Ziel.',
        );
        voll = 0;
        for (var i = 0; i < 3; i++) {
          final stern = tester.widget<SymbolBild>(
            find.byKey(Key('belohnung_stern_$i')),
          );
          if (stern.symbol == Symbol.stern) voll++;
        }
        expect(voll, 3, reason: '$wo: Ohne Ausgeben → 3 Sterne.');
        expect(
          stand
              .ortFortschritt(WeltId.wunschmond, SparschweinRennenOrt.idWert)
              .sterne,
          3,
          reason: '$wo: Am Ort bleibt die bessere Sternzahl (3).',
        );
        expect(
          stand.sterne,
          sterneDavor + 5,
          reason: '$wo: Die Sterne beider Fahrten (2 + 3) sind gebucht.',
        );
        expect(
          stand.taschengeldCent,
          geldDavor + 2 * SparschweinRennenScreen.belohnungCent,
          reason: '$wo: Der Lohn beider Fahrten ist gebucht.',
        );

        // „Weiter“: zurück zum Wunschmond, die Kachel trägt das Häkchen.
        await tippen(tester, find.byKey(const Key('belohnung_weiter_button')));
        expect(
          find.byKey(const Key('ort_screen_sparschweinRennen')),
          findsNothing,
          reason: '$wo: „Weiter“ verlässt das Rennen.',
        );
        expect(
          find.byKey(const Key('ort_karte_sparschweinRennen')),
          findsOneWidget,
          reason: '$wo: Das Kind steht wieder auf dem Wunschmond.',
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('ort_karte_sparschweinRennen')),
            matching: find.byKey(const Key('ort_haken')),
          ),
          findsOneWidget,
          reason: '$wo: Das Rennen trägt das Häkchen – der Ort ist geschafft.',
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('ort_karte_sparschweinRennen')),
            matching: find.byKey(const Key('ort_stern_voll_2')),
          ),
          findsOneWidget,
          reason: '$wo: Die Kachel zeigt drei Sterne.',
        );
        waechter.pruefen();
      },
    );
  }

  testWidgets(
    'Sparschwein-Rennen mit 10 Jahren auf dem Fire HD 10: fünf Stationen in '
    'der Kopfzeile, die Uhr beginnt bei 50 s, die Münze an der Station ist '
    '2 € und das Ziel 4 € – beides mit Ziffer; überall „Ausgeben“ endet nach '
    'der fünften Station ohne Ziel („Nochmal“), und läuft die Uhr einer neuen '
    'Fahrt ab, endet auch das Rennen mit „Nochmal“ (AK2)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, querKlein.groesse);
      final sprache = await rennenOeffnen(tester, alter: 10);
      const wo = 'Sparschwein-Rennen mit 10 Jahren';

      // Fünf Stations-Symbole, kein sechstes; Ziel 4 € als zwei 2-€-Münzen
      // mit Ziffer (ab Stufe 3 die größte Münze zuerst, nicht in 1-€-Stücken
      // gestückelt – Review PR #35).
      expect(
        find.byKey(const Key('rennen_station_5')),
        findsOneWidget,
        reason: '$wo: Die Kopfzeile zeigt fünf Stationen (Tabelle 1, Stufe 3).',
      );
      expect(
        find.byKey(const Key('rennen_station_6')),
        findsNothing,
        reason: '$wo: Und keine sechste.',
      );
      final ziel = find.byKey(const Key('rennen_ziel'));
      expect(
        muenzenCentIn(tester, ziel),
        400,
        reason: '$wo: Das Ziel ist 4 €.',
      );
      expect(
        muenzenCentListe(tester, ziel),
        [200, 200],
        reason:
            '$wo: Ab Stufe 3 zeigt die Reihe die größte Münze zuerst – das '
            'Ziel 4 € als zwei 2-€-Stücke neben der Ziffer.',
      );
      expect(
        find.descendant(
          of: ziel,
          matching: find.byKey(const Key('muenz_reihe_ziffer')),
        ),
        findsOneWidget,
        reason: '$wo: Ab Stufe 3 steht die Ziffer neben den Münzen.',
      );
      expect(
        find.descendant(of: ziel, matching: find.text('4 €')),
        findsOneWidget,
        reason: '$wo: Die Ziffer nennt 4 €.',
      );

      // „Los!“: Münze 2 € (mit Ziffer), Uhr 50.
      await tippen(tester, los);
      final muenze = find.byKey(const Key('rennen_muenze'));
      expect(
        muenzenCentIn(tester, muenze),
        200,
        reason: '$wo: Die Münze an der Station ist 2 €.',
      );
      expect(muenzenCentListe(tester, muenze), [
        200,
      ], reason: '$wo: Ab Stufe 3 liegt ein 2-€-Stück an der Station.');
      expect(
        find.descendant(of: muenze, matching: find.text('2 €')),
        findsOneWidget,
        reason: '$wo: Die Münze trägt die Ziffer.',
      );
      expect(uhrSekunden(tester), 50, reason: '$wo: Die Uhr beginnt bei 50 s.');
      pruefeBlase(tester, wo);

      // Überall „Ausgeben“: nach fünf Stationen (nicht eher) „Nochmal“.
      for (var station = 1; station <= 5; station++) {
        expect(
          ausgeben,
          findsOneWidget,
          reason: '$wo: An Station $station steht „Ausgeben“.',
        );
        await tippen(tester, ausgeben);
        if (station < 5) {
          expect(
            nochmal,
            findsNothing,
            reason: '$wo: Nach Station $station geht es weiter.',
          );
          expect(
            uhr,
            findsOneWidget,
            reason: '$wo: Nach Station $station läuft die Uhr weiter.',
          );
        }
      }
      expect(
        ausgeben,
        findsNothing,
        reason:
            '$wo: Nach der fünften Station gibt es keine Entscheidung mehr.',
      );
      pruefeKnopf(tester, nochmal, '$wo, Nochmal');
      expect(
        find.text(KosmoTexte.rennenNichtGenug),
        findsOneWidget,
        reason: '$wo: Kosmo sagt, dass es nicht gereicht hat.',
      );
      expect(
        sprache.aufrufe.last,
        KosmoTexte.rennenNichtGenug,
        reason: '$wo: … per Sprachausgabe.',
      );
      pruefeBlase(tester, '$wo, Nochmal');
      expect(
        uhr,
        findsNothing,
        reason: '$wo: Nach Rennende steht keine Uhr mehr.',
      );
      expect(
        muenzenCentIn(tester, find.byKey(const Key('rennen_gespart'))),
        0,
        reason: '$wo: Nichts ist im Schwein.',
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('ort_karte_sparschweinRennen')),
          matching: find.byKey(const Key('ort_haken')),
        ),
        findsNothing,
        reason: '$wo: Ohne Erfolg ist der Ort nicht geschafft.',
      );

      // „Nochmal“: neue Fahrt, die Uhr läuft ab 50 – tippt das Kind nichts,
      // ist nach 50 s die Zeit um: Kosmo sagt es, „Nochmal“ steht da.
      await tippen(tester, nochmal);
      expect(
        nochmal,
        findsNothing,
        reason: '$wo: Nach „Nochmal“ fährt das Kind.',
      );
      expect(
        uhrSekunden(tester),
        greaterThanOrEqualTo(48),
        reason: '$wo: Die Uhr steht wieder nahe 50 s (${uhrSekunden(tester)}).',
      );
      expect(
        muenzenCentIn(tester, find.byKey(const Key('rennen_muenze'))),
        200,
        reason: '$wo: Wieder eine 2-€-Münze an Station 1.',
      );
      // Kosmos Erklärung lässt die Uhr schon zwei Sekunden laufen; bis kurz
      // vor Ablauf warten (zwei Sekunden Vorlauf für das Settlen der Blase).
      final rest = uhrSekunden(tester);
      await tester.pump(Duration(seconds: rest - 2));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        sparen,
        findsOneWidget,
        reason: '$wo: Kurz vor Ablauf läuft das Rennen noch.',
      );
      expect(
        uhrSekunden(tester),
        lessThanOrEqualTo(2),
        reason: '$wo: Die Uhr steht auf höchstens 2 s.',
      );
      final zuvor = sprache.aufrufe.length;
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        nochmal,
        findsOneWidget,
        reason: '$wo: Nach Ablauf der Zeit bietet Kosmo „Nochmal“ an.',
      );
      expect(
        sparen,
        findsNothing,
        reason: '$wo: Nach Ablauf der Zeit gibt es keine Entscheidung mehr.',
      );
      expect(
        find.byKey(const Key('belohnung')),
        findsNothing,
        reason: '$wo: Zeit um ist keine Belohnung.',
      );
      expect(
        sprache.aufrufe.length,
        zuvor + 1,
        reason: '$wo: Kosmo sagt genau einen Satz zur Uhr.',
      );
      expect(
        sprache.aufrufe.last,
        KosmoTexte.rennenZeitUm,
        reason: '$wo: … dass die Zeit um ist.',
      );
      expect(
        find.text(KosmoTexte.rennenZeitUm),
        findsOneWidget,
        reason: '$wo: Derselbe Satz steht in der Blase.',
      );
      pruefeBlase(tester, '$wo, Zeit um');
      pruefeKnopf(tester, nochmal, '$wo, Zeit um');
      expect(
        uhr,
        findsNothing,
        reason: '$wo: Die abgelaufene Uhr verschwindet.',
      );
      waechter.pruefen();
    },
  );

  // Review PR #35: Die Unterzeile der Rennen-Kachel endete mitten im Satz
  // („Rakete wächst mit“). Jetzt steht ein vollständiger, kurzer Satz da –
  // auf beiden Ziel-Tablets in einer Zeile, nicht abgeschnitten und nicht
  // unter das Minimum verkleinert; Key, Name und Piktogramm bleiben.
  final unterzeile = const SparschweinRennenOrt().unterzeile;
  for (final pruefgroesse in pruefgroessen) {
    final wo = 'Wunschmond auf ${pruefgroesse.name}';
    testWidgets(
      '$wo: Die Unterzeile der Rennen-Kachel ist ein vollständiger Satz in '
      'einer Zeile, nicht abgeschnitten und lesbar groß; Key, Name und '
      'Piktogramm sind unverändert',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, pruefgroesse.groesse);
        await wunschmondOeffnen(tester);

        final kachel = find.byKey(const Key('ort_karte_sparschweinRennen'));
        final unterzeileFinder = find.descendant(
          of: kachel,
          matching: find.byKey(const Key('kachel_unterzeile')),
        );
        expect(
          unterzeileFinder,
          findsOneWidget,
          reason: '$wo: Die Rennen-Kachel trägt eine Unterzeile.',
        );
        expect(
          find.descendant(of: kachel, matching: find.text(unterzeile)),
          findsOneWidget,
          reason:
              '$wo: Die Unterzeile steht vollständig auf der Kachel '
              '(„$unterzeile“).',
        );
        final absatz = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: unterzeileFinder,
            matching: find.byType(RichText),
          ),
        );
        expect(
          zeilenVon(absatz),
          1,
          reason: '$wo: Die Unterzeile steht in einer Zeile.',
        );
        expect(
          absatz.didExceedMaxLines,
          isFalse,
          reason: '$wo: Die Unterzeile ist nicht abgeschnitten.',
        );
        expect(
          absatz.text.style?.fontSize ?? 0,
          greaterThanOrEqualTo(AppText.kachelUnterzeileMin),
          reason:
              '$wo: Die Unterzeile bleibt lesbar (≥ '
              '${AppText.kachelUnterzeileMin} dp: '
              '${absatz.text.style?.fontSize}).',
        );

        // Key, Name und Piktogramm (Schwein mit Rakete) unverändert.
        expect(
          find.descendant(
            of: kachel,
            matching: find.byKey(const Key('kachel_name')),
          ),
          findsOneWidget,
          reason: '$wo: Die Kachel trägt weiter ihren Namen.',
        );
        expect(
          find.descendant(
            of: kachel,
            matching: find.text('Sparschwein-Rennen'),
          ),
          findsOneWidget,
          reason: '$wo: Der Name der Kachel ist unverändert.',
        );
        expect(
          find.descendant(
            of: kachel,
            matching: find.byWidgetPredicate(
              (w) => w is SymbolBild && w.symbol == Symbol.rakete,
            ),
          ),
          findsOneWidget,
          reason: '$wo: Das Piktogramm zeigt weiter die Rakete.',
        );
        waechter.pruefen();
      },
    );
  }
}
