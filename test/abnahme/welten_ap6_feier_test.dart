import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/rakete/raketenteil.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/state/ort_fortschritt.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/core/welten/welt_katalog.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/konfetti_regen.dart';

import 'ui_kit.dart' show LayoutWaechter;
import 'welten_ap5_kit.dart';
import 'welten_ap6_kit.dart';

/// Abnahme AP6 (Issue „Sechs neue Welten, Fortschritt je Welt, Raketenteile
/// und Schwierigkeit nach Alter“) – Welt abschließen: Raketenteil und Feier.
///
/// - AK3: „Eine vollständig geschaffte Welt wird mit einer Animation gefeiert,
///   Kosmo lobt per Sprachausgabe.“
/// - AK4: „Die Feier endet nach kurzer Zeit von selbst, die Übersicht ist
///   wieder bedienbar.“
/// - AK5: „Raketenteile bleiben nach Neustart erhalten.“
///
/// Gespielt wie von einem Kind auf dem Fire HD 10 – mit der echten App und
/// der echten Datei-Persistenz in einem echten Temporärverzeichnis als
/// „Gerätespeicher“:
///
/// 1. Ein neues Kind (7) spielt die drei Orte der bisherigen Welt. Mit dem
///    dritten Ort (Einkaufsladen) wird die Welt vollständig: Beim Rückkehren
///    in die Übersicht feiert sie die App – Sternregen, der vollständige
///    Planet mit geschlossenem Ring in der Planetenfarbe (vom ersten Frame
///    an, Entwurf Abschnitt 4 und 5), das neue Raketenteil fliegt ein, Kosmo
///    lobt per Sprachausgabe –, die Feier endet von selbst, die Übersicht ist
///    wieder bedienbar, und die Rakete trägt danach den Flügel – auch nach
///    einem Neustart.
/// 2. Ein Kind, das den Wunschmond gerade vollständig geschafft hat, als die
///    App zuging: Beim Start feiert die App den Wunschmond – mit dem Teil,
///    das zum Wunschmond gehört („neue Farbe“ = Lackierung) –, und der Ring
///    des Wunschmonds steht im ersten Frame geschlossen in der
///    Planetenfarbe des Wunschmonds (#C77DFF), so wie in der Übersicht.
///
/// Die Maße kommen aus der Spezifikation (R3, R5) und ihren Annahmen (A1:
/// sieben Teile in fester Reihenfolge, Teil n für Welt n; A4: Feier 3–5 s,
/// endet automatisch in der Übersicht) und dem Entwurf (Kosmos Sätze „Juhu!
/// Du hast {welt} komplett geschafft!“ und „Deine Rakete bekommt {teil}!“).
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium.
void main() {
  autoUpdateGoldenFiles = true;

  /// Der Text eines Text-Widgets mit dem Schlüssel [schluessel].
  String text(WidgetTester tester, String schluessel) =>
      tester.widget<Text>(find.byKey(Key(schluessel))).data!;

  /// Kosmos Sätze, die [welt] feiern („komplett geschafft“) und das Teil
  /// [teilGesprochen] nennen – aus der Sprachausgabe.
  List<String> lobFuer(
    Ap5Lauf lauf, {
    required String welt,
    required String teil,
  }) => [
    for (final satz in lauf.gesprochen)
      if (satz.contains(welt) &&
          satz.contains('komplett geschafft') &&
          RegExp('Rakete bekommt $teil!').hasMatch(satz))
        satz,
  ];

  /// Die Feier zum Abschluss der Welt steht im Bild – mit allem, was das
  /// Kind sieht: Kosmo über der Karte, der vollständige Planet, die Rakete
  /// mit der Silhouette des neuen Teils, das einfliegende Teil, Sternregen.
  void pruefeFeierSteht(Ap5Lauf lauf, {required String wo}) {
    for (final schluessel in const [
      'welt_feier',
      'welt_feier_karte',
      'welt_feier_kosmo',
      'welt_feier_planet',
      'welt_feier_rakete',
    ]) {
      expect(
        find.byKey(Key(schluessel)),
        findsOneWidget,
        reason: '$wo: Die Feier zeigt „$schluessel“.',
      );
    }
    expect(
      find.byKey(const Key('welt_feier_teil')),
      findsOneWidget,
      reason: '$wo: Das neue Raketenteil fliegt ein.',
    );
    expect(
      find.byType(KonfettiRegen),
      findsOneWidget,
      reason: '$wo: Sternregen – die Feier ist eine Animation.',
    );
    expect(
      lauf.planetFinder(2).hitTestable(),
      findsNothing,
      reason:
          '$wo: Die Feier liegt über der Übersicht (das Kind tippt nicht '
          'durch sie hindurch).',
    );
  }

  testWidgets(
    'AK3, AK4, AK5: Neues Kind (7) spielt auf dem Fire HD 10 die Bank, die Geldstadt und den Einkaufsladen: Die Rakete zeigt zuerst kein Teil in Farbe; mit dem dritten Ort wird die bisherige Welt vollständig – in der Übersicht erscheint die Feier mit Sternregen, dem vollständigen Planeten mit geschlossenem Ring in der Planetenfarbe, Kosmo lobt per Sprachausgabe Welt und Flügel, das Flügel-Teil fliegt ein und setzt sich an die Rakete; ohne Antippen endet die Feier nach wenigen Sekunden von selbst, die Übersicht ist wieder bedienbar (Wunschmond antippbar) und die Rakete trägt den Flügel in Farbe – nach einem Neustart unverändert',
    (tester) async {
      final lauf = Ap5Lauf.starten(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      await lauf.neuesKind(7);

      // 1. Am Anfang: kein Teil in Farbe, alle sieben als Silhouette – und
      //    kein roter Flügel zu sehen.
      lauf.pruefeTeile({}, wo: 'Neues Kind in der Übersicht');
      var bild = await lauf.bildaufnahme();
      final roteFlaeche = await lauf.flaecheInProzent(
        bild,
        tester.getRect(find.byKey(const Key('rakete'))),
        istRot,
      );
      expect(
        roteFlaeche,
        lessThan(0.2),
        reason:
            'AK2: Ohne geschaffte Welt ist kein Flügel in Farbe zu sehen '
            '(rote Fläche $roteFlaeche %).',
      );
      await lauf.fotografieren('ap6-rakete-ohne-teile');

      // 2. Erster und zweiter Ort – noch kein Teil.
      await lauf.sparabenteuerSpielen();
      await lauf.levelFeierWegWennDa();
      await lauf.warteAufDatei(
        (d) => lauf.dateiGeschaffteOrte(WeltId.welt1).contains(Welt1Orte.bank),
        'Der Fortschritt der Bank',
      );
      lauf.pruefeTeile({}, wo: 'Nach der Bank (1 von 3 Orten)');
      expect(
        find.byKey(const Key('welt_feier')),
        findsNothing,
        reason: 'AK3: Erst eine vollständige Welt wird gefeiert.',
      );

      await lauf.geldstadtSpielen();
      await lauf.levelFeierWegWennDa();
      await lauf.warteAufDatei(
        (d) => lauf
            .dateiGeschaffteOrte(WeltId.welt1)
            .contains(Welt1Orte.geldstadt),
        'Der Fortschritt der Geldstadt',
      );
      lauf.pruefeTeile({}, wo: 'Nach der Geldstadt (2 von 3 Orten)');
      expect(
        find.byKey(const Key('welt_feier')),
        findsNothing,
        reason: 'AK3: Nach zwei von drei Orten gibt es nichts zu feiern.',
      );

      // 3. Dritter Ort: Einkaufsladen – die Belohnung meldet den Fortschritt.
      await lauf.einkaufsladenBisBelohnungWeg();
      await lauf.warteAufDatei(
        (d) => lauf
            .dateiGeschaffteOrte(WeltId.welt1)
            .contains(Welt1Orte.einkaufsladen),
        'Der Fortschritt des Einkaufsladens',
      );
      expect(lauf.dateiGeschaffteOrte(WeltId.welt1), {
        Welt1Orte.bank,
        Welt1Orte.geldstadt,
        Welt1Orte.einkaufsladen,
      }, reason: 'Alle drei Orte der bisherigen Welt sind geschafft.');

      // 4. Zurück in die Übersicht: Die Feier erscheint (kommt die Level-Feier
      //    dazu, tippt das Kind erst „Weiter!“).
      final zuvor = lauf.gesprochen.length;
      final levelFeierDazwischen = await lauf.ortVerlassenBisFeier();
      pruefeFeierSteht(lauf, wo: 'Beim Auftauchen der Feier');
      debugPrint('AP6: Level-Feier vor der Welt-Feier: $levelFeierDazwischen');

      // 4b. Der Ring der vollständigen Welt steht im ersten Frame der Feier
      //     geschlossen – in der Planetenfarbe der gefeierten Welt (die
      //     Farbe, die der Ring des Planeten in der Übersicht zeigt), nicht
      //     als offener Ring.
      final ringDerFeier = await lauf.ringFarbeDerFeier();

      // 5. Kosmo lobt – auf der Karte und per Sprachausgabe: Welt und Teil.
      final titel = text(tester, 'welt_feier_titel');
      final teilText = text(tester, 'welt_feier_teil_text');
      expect(
        titel,
        contains('komplett geschafft'),
        reason:
            'AK3: Die Feier sagt, dass die Welt komplett geschafft ist '
            '(„$titel“).',
      );
      expect(
        titel,
        contains('Juhu'),
        reason: 'AK3: Die Feier ist ein Lob („$titel“).',
      );
      expect(
        teilText,
        'Deine Rakete bekommt Flügel!',
        reason:
            'AK1/AK3: Die bisherige Welt bringt das erste Teil, die '
            'Flügel (A1) – auf der Karte steht „$teilText“.',
      );
      final lob = lobFuer(lauf, welt: 'MünzRakete', teil: 'Flügel');
      expect(
        lob,
        isNotEmpty,
        reason:
            'AK3: Kosmo lobt per Sprachausgabe Welt und neues Teil '
            '(gesprochen: ${lauf.gesprochen.skip(zuvor)}).',
      );
      expect(
        lauf.gesprochen.skip(zuvor),
        contains(KosmoTexte.weltGefeiert(WeltId.welt1, Raketenteil.fluegel)),
        reason:
            'AK3: Kosmo sagt den Lob-Satz aus den Kosmo-Texten per '
            'Sprachausgabe.',
      );
      expect(
        find.byKey(const Key('welt_feier_rakete_teil_fluegel_fehlt')),
        findsOneWidget,
        reason:
            'Noch ist das Teil unterwegs: Die Rakete der Feier zeigt die '
            'Silhouette.',
      );
      expect(
        find.byKey(const Key('welt_feier_rakete_teil_fluegel')),
        findsNothing,
        reason: 'Der Flügel ist noch nicht gelandet.',
      );

      // 6. Animation: Das Teil fliegt auf die Rakete zu (bewegt sich im Bild).
      await tester.pump(const Duration(milliseconds: 1000));
      final flug1 = tester.getRect(find.byKey(const Key('welt_feier_teil')));
      await tester.pump(const Duration(milliseconds: 600));
      final flug2 = tester.getRect(find.byKey(const Key('welt_feier_teil')));
      expect(
        flug2.top,
        greaterThan(flug1.top + 1),
        reason:
            'AK3: Das Teil fliegt – es wandert im Bild zur Rakete '
            '($flug1 → $flug2).',
      );
      await lauf.fotografierenJetzt('ap6-feier-beginn');

      // 6b. Der Sternregen: Wo die Sterne jetzt stehen (freie Fläche über
      //      der Karte, ohne die schwebende Rakete der Übersicht), heben sie
      //      sich später vom Bild ohne Sterne ab.
      final regen = tester.widget<KonfettiRegen>(find.byType(KonfettiRegen));
      final karte = tester.getRect(find.byKey(const Key('welt_feier_karte')));
      final sterne =
          sternPositionen(
            regen,
            tester.getRect(find.byType(KonfettiRegen)),
          ).where(
            (p) =>
                p.dy >= 0 &&
                p.dy < karte.top - 20 &&
                p.dx >= 0 &&
                p.dx < lauf.bildschirm.width &&
                (p.dx < 560 || p.dx > 720),
          );
      final mitSternen = await lauf.aufnahmeJetzt();

      // 7. Gelandet: Das Teil sitzt in Farbe an der Rakete der Feier; die
      //    Feier steht noch (A4: 3–5 s).
      await tester.pump(const Duration(milliseconds: 700));
      expect(
        find.byKey(const Key('welt_feier_teil')),
        findsNothing,
        reason: 'Der Flug ist vorbei.',
      );
      expect(
        find.byKey(const Key('welt_feier_rakete_teil_fluegel')),
        findsOneWidget,
        reason: 'AK3: Der Flügel sitzt in Farbe an der Rakete der Feier.',
      );
      expect(
        find.byKey(const Key('welt_feier_rakete_teil_fluegel_fehlt')),
        findsNothing,
        reason: 'Die Silhouette ist weg.',
      );
      expect(
        find.byKey(const Key('welt_feier')),
        findsOneWidget,
        reason:
            'AK4: Nach gut 2 s feiert die Übersicht noch – das Kind sieht '
            'das Ergebnis (A4: 3–5 s).',
      );
      await lauf.fotografierenJetzt('ap6-feier-teil-gelandet');

      // 7b. Der Sternregen ist vorbei (2,6 s), die Feier steht noch (gut
      //     2,5 s): Das Bild ohne Sterne an denselben Stellen – die Sterne
      //     haben sich dort mindestens sichtbar vom Bild abgehoben.
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        find.byKey(const Key('welt_feier')),
        findsOneWidget,
        reason: 'AK4: Nach gut 2,5 s feiert die Übersicht noch.',
      );
      final ohneSternen = await lauf.aufnahmeJetzt();
      final kontraste = [
        for (final p in sterne) unterschiedAn(mitSternen, ohneSternen, p),
      ]..sort();
      expect(
        kontraste,
        isNotEmpty,
        reason: 'AK3: Über der Karte der Feier fallen Sterne (Sternregen).',
      );
      final median = kontraste[kontraste.length ~/ 2];
      debugPrint(
        'AP6: Sternregen-Kontrast an ${kontraste.length} Sternen: '
        '$kontraste (Median $median)',
      );
      expect(
        median,
        greaterThanOrEqualTo(40),
        reason:
            'AK3: Der Sternregen ist im Bild zu sehen – an den Stellen der '
            'Sterne hebt sich das Bild vom Bild ohne Sterne ab (Median des '
            'größten Kanalunterschieds $median von 255; gemessen $kontraste). '
            'Ein Stern hinter dem Abdunkeln der Feier erreicht nur 9–14 '
            '(Review zu PR #97): Er muss über dem Abdunkeln und der Karte '
            'liegen (gemessen nach der Korrektur: 65–79).',
      );

      // 8. Von selbst vorbei – ohne Antippen.
      final vonSelbstWeg = await lauf.pumpenBis(
        () => !lauf.sichtbar('welt_feier'),
        maximal: const Duration(seconds: 3),
      );
      expect(
        vonSelbstWeg,
        isTrue,
        reason:
            'AK4: Die Feier endet nach kurzer Zeit von selbst (A4: 3–5 s; '
            'hier höchstens 6 s nach ihrem Erscheinen).',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('welt_feier')),
        findsNothing,
        reason: 'AK4: Die Feier ist weg.',
      );
      // Das Ende sichert die App auf dem Gerät – so feiert sie nach einem
      // Neustart nicht noch einmal.
      await lauf.warteAufDatei(
        (d) => (d['weltenUngefeiert'] as List?)?.isEmpty ?? true,
        'Das Ende der Feier',
      );

      // 9. Die Übersicht ist bedienbar: Die Rakete trägt den Flügel in
      //    Farbe, und der jetzt freie Wunschmond lässt sich antippen – Kosmo
      //    stellt ihn vor.
      lauf.pruefeTeile({1}, wo: 'Nach der Feier');
      bild = await lauf.bildaufnahme();
      pruefeRingGeschlossen(
        ringDerFeier,
        farbe: lauf.ringFarbe(
          find.byKey(const Key('fortschritts_ring_welt1')),
          bild,
        ),
        wo: 'Feier zur bisherigen Welt',
      );
      final roteFlaecheDanach = await lauf.flaecheInProzent(
        bild,
        tester.getRect(find.byKey(const Key('rakete'))),
        istRot,
      );
      expect(
        roteFlaecheDanach,
        greaterThan(2),
        reason:
            'AK1/AK2: Der Flügel ist ohne Lesen als rote Fläche an der '
            'Rakete zu sehen (rote Fläche $roteFlaecheDanach %, vorher '
            '$roteFlaeche %).',
      );
      await lauf.fotografieren('ap6-rakete-fluegel-nach-feier');
      final vorDemTipp = lauf.gesprochen.length;
      await lauf.planetAntippen(2);
      expect(
        lauf.gesprochen.length,
        greaterThan(vorDemTipp),
        reason:
            'AK4: '
            'Nach der Feier reagiert die Übersicht auf das Antippen.',
      );
      expect(
        lauf.blasenText(),
        contains('Wunschmond'),
        reason:
            'AK4: Der Wunschmond ist frei und Kosmo stellt ihn vor '
            '(„${lauf.blasenText()}“).',
      );

      // 10. Neustart: Der Flügel bleibt.
      await lauf.appOeffnen();
      lauf.pruefeTeile({1}, wo: 'Nach dem Neustart');
      bild = await lauf.bildaufnahme();
      final roteFlaecheNeustart = await lauf.flaecheInProzent(
        bild,
        tester.getRect(find.byKey(const Key('rakete'))),
        istRot,
      );
      expect(
        roteFlaecheNeustart,
        greaterThan(2),
        reason:
            'AK5: Nach dem Neustart ist der Flügel weiter in Farbe an der '
            'Rakete (rote Fläche $roteFlaecheNeustart %).',
      );
      await lauf.fotografieren('ap6-rakete-fluegel-nach-neustart');
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      waechter.pruefen();
    },
  );

  testWidgets(
    'AK1, AK3: Kind, das den Wunschmond gerade vollständig geschafft hat, bevor die App zuging (Spielstand auf dem Gerät): Beim Start feiert die App den Wunschmond – Kosmo lobt per Sprachausgabe den Wunschmond und „neue Farbe“, die Lackierung fliegt ein, der Ring des Wunschmonds steht vom ersten Frame an geschlossen in seiner Planetenfarbe; nach der Feier tragen Flügel und Lackierung die Rakete der Übersicht',
    (tester) async {
      final lauf = Ap5Lauf.starten(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);

      // Der Stand, wie die App ihn nach dem dritten Ort des Wunschmonds
      // schreibt: Die bisherige Welt komplett und gefeiert, im Wunschmond der
      // dritte Ort gerade geschafft.
      final orte = WeltKatalog.orte(WeltId.wunschmond);
      final stand = GameState(
        character: const Character(),
        alter: 8,
        fortschritt: {
          WeltId.welt1: {
            for (final ort in WeltKatalog.orte(WeltId.welt1))
              ort: const OrtFortschritt(geschafft: true, sterne: 3),
          },
          WeltId.wunschmond: {
            for (final ort in orte.take(2))
              ort: const OrtFortschritt(geschafft: true, sterne: 3),
          },
        },
      );
      await stand.ortGeschafft(WeltId.wunschmond, orte[2], sterne: 3);
      lauf.hauptdateiSchreiben(stand.toJson());

      // 1. Start: Die Feier zum Abschluss des Wunschmonds steht im Bild.
      await lauf.appOeffnenBisFeier();
      pruefeFeierSteht(lauf, wo: 'Beim Start');
      final titel = text(tester, 'welt_feier_titel');
      final teilText = text(tester, 'welt_feier_teil_text');
      expect(
        titel,
        contains('Wunschmond'),
        reason: 'AK3: Gefeiert wird der Wunschmond („$titel“).',
      );
      expect(
        titel,
        contains('komplett geschafft'),
        reason:
            'AK3: Die Feier sagt, dass die Welt komplett geschafft ist '
            '(„$titel“).',
      );
      expect(
        teilText,
        'Deine Rakete bekommt neue Farbe!',
        reason:
            'AK1: Teil 2 gehört zu Welt 2 – der Wunschmond bringt die '
            'Lackierung („neue Farbe“, A1); auf der Karte steht „$teilText“.',
      );
      expect(
        find.byKey(const Key('welt_feier_rakete_teil_lackierung_fehlt')),
        findsOneWidget,
        reason: 'Die Rakete der Feier zeigt die Silhouette der Lackierung.',
      );
      final lob = lobFuer(lauf, welt: 'Wunschmond', teil: 'neue Farbe');
      expect(
        lob,
        isNotEmpty,
        reason:
            'AK3: Kosmo lobt per Sprachausgabe den '
            'Wunschmond und das neue Teil (gesprochen: ${lauf.gesprochen}).',
      );
      expect(
        lauf.gesprochen,
        contains(
          KosmoTexte.weltGefeiert(WeltId.wunschmond, Raketenteil.lackierung),
        ),
        reason:
            'AK3: Kosmo sagt den Lob-Satz aus den Kosmo-Texten per '
            'Sprachausgabe.',
      );

      // 1b. Der Ring des vollständigen Wunschmonds steht im ersten Frame der
      //     Feier geschlossen – in der Planetenfarbe des Wunschmonds
      //     (#C77DFF, Entwurf Abschnitt 5), nicht als offener Ring.
      final ringDerFeier = await lauf.ringFarbeDerFeier();
      pruefeRingGeschlossen(
        ringDerFeier,
        farbe: bildpunkt(planetenDerSpezifikation[1].farbe!),
        wo: 'Feier zum Wunschmond',
      );
      await lauf.fotografierenJetzt('ap6-feier-wunschmond');

      // 2. Gelandet, dann von selbst vorbei.
      await tester.pump(const Duration(milliseconds: 2600));
      expect(
        find.byKey(const Key('welt_feier_rakete_teil_lackierung')),
        findsOneWidget,
        reason: 'AK3: Die Lackierung sitzt in Farbe an der Rakete der Feier.',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('welt_feier')),
        findsNothing,
        reason: 'AK4: Die Feier ist vorbei.',
      );

      // 3. Die Rakete der Übersicht trägt beide Teile.
      lauf.pruefeTeile({1, 2}, wo: 'Nach der Feier zum Wunschmond');
      final bild = await lauf.bildaufnahme();
      expect(
        farbAbstand(
          ringDerFeier,
          lauf.ringFarbe(
            find.byKey(const Key('fortschritts_ring_wunschmond')),
            bild,
          ),
        ),
        lessThanOrEqualTo(16),
        reason:
            'AK3: Der Ring der Feier zeigt dieselbe Farbe wie der Ring des '
            'Wunschmonds in der Übersicht (3 von 3 Orten).',
      );
      final violetteFlaeche = await lauf.flaecheInProzent(
        bild,
        tester.getRect(find.byKey(const Key('rakete'))),
        istViolett,
      );
      expect(
        violetteFlaeche,
        greaterThan(1),
        reason:
            'AK1/AK2: Die Lackierung ist ohne Lesen als violette Fläche '
            'an der Rakete zu sehen (violette Fläche $violetteFlaeche %).',
      );
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      waechter.pruefen();
    },
  );
}
