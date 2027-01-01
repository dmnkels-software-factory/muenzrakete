import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';

import 'ui_kit.dart' show LayoutWaechter;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap4_kit.dart';
import 'welten_ap5_kit.dart';

/// Abnahme AP4 (Issue „Sechs neue Welten mit 18 Minispielen“) – Brauchwas
/// betreten und Rucksack packen: die Akzeptanzkriterien des Pakets.
///
/// - AK1: „Brauchwas ist nach Freischaltung betretbar und zeigt drei Orte
///   ohne Lesen erkennbar.“
/// - AK2: „Kosmo stellt Brauchwas per Sprachausgabe vor.“
/// - AK3: „Beim Rucksack packen wählt das Kind für einen Ausflug aus, was es
///   wirklich braucht, ohne Lesen.“
/// - AK4: „Die Anzahl der Auswahlmöglichkeiten richtet sich nach der
///   Altersstufe (Tabelle 1).“
/// - AK5: „Die in diesem Paket neuen Bildschirme haben Touch-Ziele ≥ 48 dp und
///   keine Überlappungen.“
///
/// Gespielt wie von einem Kind auf dem Fire HD 10 quer (1280×800 dp) – ein
/// Ablauf auf dem Lenovo Tab M10 Plus (1920×1200 dp) – mit der echten App und
/// der echten Datei-Persistenz in einem echten Temporärverzeichnis als
/// „Gerätespeicher“. Gelesen wird nur, was auf dem Bildschirm steht: die
/// Sachen auf dem Tisch und im Rucksack über ihre Bilder, die Fächer, der
/// Fortschritts-Chip, Kosmos Sätze über die Sprachausgabe. Welchen Ausflug
/// die Szene zeigt und welche Sachen er braucht, erschließt der Test über den
/// Schlüssel der Szenen-Karte und den Ausflugs-Katalog – das Bild selbst kann
/// der Test nicht lesen, das Kind schon. Die Maße (Zahl der Sachen, Zahl der
/// nötigen) kommen aus Tabelle 1 der Spezifikation ([rucksackWerteJeStufe]).
///
/// Tabelle 1 nennt vier Stufen, die App hat drei Altersstufen (6–7, 8–9,
/// 10 Jahre): Geprüft werden die Spalten 1–3 auf diese Stufen – die vierte
/// Spalte hat in der App keine Entsprechung (wie in AP1 bis AP3).
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium. Namen „ap4-0-1-…“ bis „ap4-0-8-…“ – das
/// „0“ stellt sie in der Sichtprüfung vor Bilder früherer Issues desselben
/// Paket-Kürzels („ap4-…“), damit die neuen Brauchwas-Screens sichtbar sind.
void main() {
  autoUpdateGoldenFiles = true;

  /// Öffnet die App mit erster Welt und Wunschmond geschafft (der Brauchwas
  /// ist freigeschaltet), betritt den Brauchwas und öffnet das Rucksack-
  /// Packen – ein Kind von [alter] Jahren vor dem Spiel, auf dem Tablet
  /// [physisch] bei [dpr] (Standard Fire HD 10 quer).
  Future<Ap5Lauf> rucksackOeffnen(
    WidgetTester tester,
    LayoutWaechter waechter,
    int alter, {
    Size physisch = Ap5Lauf.fireHd10Quer,
    double dpr = 1.5,
  }) async {
    final lauf = Ap5Lauf.starten(tester, physisch: physisch, dpr: dpr);
    addTearDown(waechter.stoppen);
    lauf.hauptdateiSchreiben(
      lauf.standMitWelten(
        fertig: const [WeltId.welt1, WeltId.wunschmond],
        alter: alter,
      ),
    );
    await lauf.bestandskindOeffnen(alter);
    await lauf.brauchwasBetreten(wo: 'Rucksack öffnen ($alter Jahre)');
    await lauf.rucksackOeffnen(wo: 'Rucksack öffnen ($alter Jahre)');
    return lauf;
  }

  /// Die Bilder (Asset-Pfade) auf der Grafik-Fläche der Orts-Kachel [ort].
  Set<String> kachelBilder(Ap5Lauf lauf, String ort) => {
    for (final e
        in find
            .descendant(
              of: find.descendant(
                of: lauf.ortKachel(ort),
                matching: find.byKey(const Key('kachel_grafik')),
              ),
              matching: find.byType(Image),
            )
            .evaluate())
      ((e.widget as Image).image as AssetImage?)?.assetName ?? '',
  }..remove('');

  /// Deckkraft der Kachel [ort]: unter 1 heißt abgedunkelt (gesperrt).
  double abdunklung(Ap5Lauf lauf, String ort) => lauf.tester
      .widget<Opacity>(
        find
            .descendant(of: lauf.ortKachel(ort), matching: find.byType(Opacity))
            .first,
      )
      .opacity;

  /// Trägt die Kachel [ort] das Schloss (noch zu)?
  bool gesperrt(Ap5Lauf lauf, String ort) => find
      .descendant(
        of: lauf.ortKachel(ort),
        matching: find.byKey(const Key('ort_schloss')),
      )
      .evaluate()
      .isNotEmpty;

  /// Die Spiel-Screens der Orte (`ort_screen_<ort>`), die gerade stehen.
  Finder spielScreens() => find.byWidgetPredicate(
    (w) =>
        w.key is ValueKey<String> &&
        (w.key as ValueKey<String>).value.startsWith('ort_screen_'),
  );

  /// Das Intro des Rucksack-Packens mit den Werten der Stufe: Kosmo sagt das
  /// Ausflugsziel und die Regel per Sprachausgabe, die Szene ist ein Bild,
  /// auf dem Tisch liegen so viele Sachen mit Bildern wie die Stufe verlangt,
  /// der Rucksack hat so viele leere Fächer und der Fortschritts-Chip so viele
  /// Sterne wie nötige Sachen, „Los!“ steht da. Liefert Kosmos Satz.
  String pruefeRucksackIntro(
    Ap5Lauf lauf,
    RucksackStufeWerte stufe, {
    required String wo,
  }) {
    expect(
      lauf.sichtbar('ort_screen_rucksack'),
      isTrue,
      reason: '$wo: Das Rucksack-Packen steht auf dem Bildschirm.',
    );
    expect(
      lauf.sichtbar('rucksack_los'),
      isTrue,
      reason: '$wo: „Los!“ steht da.',
    );
    expect(
      lauf.sichtbar('rucksack_fertig'),
      isFalse,
      reason: '$wo: Vor „Los!“ gibt es keinen Haken.',
    );
    expect(
      lauf.sichtbar('belohnung'),
      isFalse,
      reason: '$wo: Keine Belohnung.',
    );
    final ausflug = lauf.rucksackAusflug();
    final satz = lauf.blasenText();
    expect(
      lauf.zuletztGesprochen(),
      satz,
      reason:
          '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht („$satz“).',
    );
    expect(
      lauf.sprache.hatGesprochen(satz),
      isTrue,
      reason: '$wo: Die Erklärung ist an die Sprachausgabe gegangen.',
    );
    expect(
      satz,
      contains(ausflug.ansage),
      reason: '$wo: Kosmo sagt das Ausflugsziel der Szene („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      contains('brauch'),
      reason:
          '$wo: Kosmo erklärt, dass nur in den Rucksack kommt, was man '
          'wirklich braucht („$satz“).',
    );
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Kosmos Erklärung ist kindgerecht.',
    );
    lauf.pruefeBlaseVollstaendig(wo);
    expect(
      lauf.rucksackSzeneTraegtBild(),
      isTrue,
      reason: '$wo: Die Szene zeigt den Ausflug als Bild.',
    );
    final sachen = lauf.rucksackSachenAufDemTisch();
    expect(
      sachen,
      hasLength(stufe.gegenstaende),
      reason:
          '$wo: Auf dem Tisch liegen ${stufe.gegenstaende} Sachen (Tabelle 1, '
          '${stufe.alter} Jahre).',
    );
    expect(
      sachen.toSet(),
      hasLength(stufe.gegenstaende),
      reason: '$wo: Alle Sachen sind verschieden (gelesen: $sachen).',
    );
    expect(
      lauf.rucksackFaecher(),
      stufe.benoetigt,
      reason:
          '$wo: Der Rucksack hat ${stufe.benoetigt} Fächer – so viele, wie der '
          'Ausflug braucht (Tabelle 1).',
    );
    expect(
      lauf.rucksackEingepackt(),
      isEmpty,
      reason: '$wo: Der Rucksack ist leer.',
    );
    expect(
      lauf.rucksackFortschrittSterne(),
      stufe.benoetigt,
      reason: '$wo: Der Fortschritts-Chip zeigt ${stufe.benoetigt} Sterne.',
    );
    expect(
      lauf.rucksackFortschrittVoll(),
      0,
      reason: '$wo: Noch ist nichts eingepackt – alle Sterne leer.',
    );
    expect(
      lauf.rucksackNoetigeAufDemTisch(),
      hasLength(stufe.benoetigt),
      reason:
          '$wo: Genau ${stufe.benoetigt} der Sachen braucht der Ausflug wirklich.',
    );
    expect(
      lauf.rucksackVersuchungenAufDemTisch(),
      hasLength(stufe.gegenstaende - stufe.benoetigt),
      reason:
          '$wo: Die übrigen ${stufe.gegenstaende - stufe.benoetigt} Sachen braucht '
          'der Ausflug nicht – das Kind muss auswählen.',
    );
    return satz;
  }

  /// Das Kind tippt die nötigen [noetige] Sachen nacheinander an: Jede
  /// wandert ins nächste Fach, der Fortschritts-Chip zählt hoch, Kosmo lobt
  /// mit genau einem kindgerechten Satz; die Belohnung kommt erst mit dem
  /// Haken.
  Future<void> einpacken(
    Ap5Lauf lauf,
    List<String> noetige, {
    required String wo,
  }) async {
    for (final (i, id) in noetige.indexed) {
      await lauf.rucksackEinpacken(id, wo: '$wo, Sache ${i + 1} („$id“)');
      expect(
        lauf.rucksackEingepackt()[i],
        id,
        reason: '$wo: „$id“ liegt an Stelle ${i + 1} im Rucksack.',
      );
      final satz = lauf.zuletztGesprochen();
      expect(
        hinweisIstSauber(satz),
        isTrue,
        reason: '$wo: Kosmos Satz ist kindgerecht („$satz“).',
      );
      expect(
        satz.toLowerCase(),
        anyOf(contains('stimmt'), contains('richtig'), contains('brauch')),
        reason: '$wo: Kosmo lobt die nötige Sache („$satz“).',
      );
      expect(
        lauf.sichtbar('belohnung'),
        isFalse,
        reason: '$wo: Erst der Haken beendet das Packen.',
      );
    }
  }

  /// Schließt die Belohnung mit „Weiter“ und prüft, dass das Kind auf dem
  /// Brauchwas steht, die Rucksack-Kachel Häkchen und [sterne] Sterne trägt,
  /// das HUD die Sterne zählt und der Fortschritt in der Datei auf dem Gerät
  /// steht. [weitereSterne]: Sterne früherer Erfolge derselben Sitzung.
  Future<void> weiterZurKachel(
    Ap5Lauf lauf, {
    required int sterne,
    required int hudSterneDavor,
    required String wo,
    int weitereSterne = 0,
  }) async {
    await lauf.tippen('belohnung_weiter_button');
    expect(
      find.byKey(const Key('ort_screen_rucksack')),
      findsNothing,
      reason: '$wo: „Weiter“ verlässt das Rucksack-Packen.',
    );
    expect(
      find.text('Brauchwas'),
      findsOneWidget,
      reason: '$wo: „Weiter“ führt zurück auf den Brauchwas.',
    );
    await lauf.levelFeierWegWennDa();
    expect(
      lauf.hakenDerKachel('rucksack'),
      isTrue,
      reason: '$wo: Die Rucksack-Kachel trägt das Häkchen (Ort geschafft).',
    );
    expect(
      lauf.sterneDerKachel('rucksack'),
      sterne,
      reason: '$wo: Die Rucksack-Kachel zeigt $sterne Sterne.',
    );
    expect(
      lauf.hudSterne(),
      hudSterneDavor + sterne + weitereSterne,
      reason:
          '$wo: Das HUD zählt die $sterne neuen Sterne'
          '${weitereSterne > 0 ? ' und die $weitereSterne vom ersten Erfolg' : ''}.',
    );
    await lauf.warteAufDatei(
      (d) =>
          lauf.dateiRucksack()?['geschafft'] == true &&
          lauf.dateiRucksack()?['sterne'] == sterne,
      'Der geschaffte Fortschritt des Rucksack-Packens',
    );
    expect(
      lauf.dateiRucksack(),
      {'geschafft': true, 'sterne': sterne},
      reason:
          '$wo: Die Datei auf dem Gerät hält den Ort mit $sterne Sternen fest.',
    );
    lauf.pruefeRucksackLayout('$wo (Brauchwas nach dem Spiel)');
  }

  // -------------------------------------------------------------------------
  // AK1/AK2: Brauchwas betreten, drei Orte ohne Lesen erkennbar, Kosmo
  //          stellt ihn per Sprachausgabe vor.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK1/AK2: Kind (7 Jahre) mit geschafftem Wunschmond öffnet die App auf dem Fire HD 10: Der Brauchwas trägt kein Schloss (die vier Planeten dahinter bleiben gesperrt); das Kind tippt ihn an – Kosmo stellt ihn per Sprachausgabe vor (ein Satz, gesprochen wie in der Blase, beginnt mit „Willkommen“, nennt den Brauchwas, kein Sperr-Hinweis, kindgerecht), unter der Planeten-Reihe steht „Brauchwas“; drei Orts-Kacheln (Rucksack packen, Einkaufswagen, Kosmo hat Hunger) mit paarweise verschiedenen Bildern, jede vollständig sichtbar, treffbar, ≥ 48 dp, nichts überlappt; „Rucksack packen“ ist offen (kein Schloss, nicht abgedunkelt) und öffnet sich auf einen Tipp, der Zurück-Pfeil führt zurück; ein Tipp auf die Sprechblase liest die Vorstellung erneut vor; die beiden anderen Orte sind ohne Lesen als „noch zu“ erkennbar (Schloss, abgedunkelt) – ein Tipp sagt Kosmo kindgerecht, dass hier noch zu ist, und öffnet kein Spiel; nach einem Neustart stellt Kosmo den Brauchwas wieder vor',
    (tester) async {
      final waechter = LayoutWaechter();
      final lauf = Ap5Lauf.starten(tester);
      addTearDown(waechter.stoppen);
      lauf.hauptdateiSchreiben(
        lauf.standMitWelten(
          fertig: const [WeltId.welt1, WeltId.wunschmond],
          alter: 7,
        ),
      );
      await lauf.bestandskindOeffnen(7);
      const wo = 'Brauchwas betreten, 7 Jahre';

      // 1. Betreten: Kosmo stellt den Brauchwas vor – gesprochen und in der Blase.
      final satz = await lauf.brauchwasBetreten(wo: wo);
      expect(
        satz.startsWith('Willkommen'),
        isTrue,
        reason: '$wo: Kosmo begrüßt zur neuen Welt (Satz: „$satz“).',
      );
      expect(
        satz,
        contains('Brauchwas'),
        reason: '$wo: Kosmo nennt den Brauchwas beim Namen (Satz: „$satz“).',
      );
      expect(
        satz.contains('noch geschlossen') || genannteFehlendeOrte(satz) > 0,
        isFalse,
        reason:
            '$wo: Kein Sperr-Hinweis – der Brauchwas ist frei (Satz: „$satz“).',
      );
      expect(
        hinweisIstSauber(satz),
        isTrue,
        reason: '$wo: Der Satz ist kindgerecht (Satz: „$satz“).',
      );
      expect(
        lauf.sprache.hatGesprochen(satz),
        isTrue,
        reason: '$wo: Der Satz ist an die Sprachausgabe gegangen.',
      );
      lauf.pruefeBlaseVollstaendig(wo);

      // 2. Drei Orte als Kacheln mit Bildern – ohne Lesen unterscheidbar.
      await lauf.bilderAufloesen();
      final bildschirm = Offset.zero & lauf.bildschirm;
      final bilderJeOrt = <String, Set<String>>{};
      for (final ort in brauchwasOrte) {
        final kachel = lauf.ortKachel(ort);
        final rect = tester.getRect(kachel);
        expect(
          rect.width >= 48 && rect.height >= 48,
          isTrue,
          reason: '$wo: Die Kachel „$ort“ ist ein Touch-Ziel ≥ 48 dp ($rect).',
        );
        expect(
          bildschirm.contains(rect.topLeft) &&
              bildschirm.contains(rect.bottomRight),
          isTrue,
          reason:
              '$wo: Die Kachel „$ort“ liegt vollständig auf dem Bildschirm.',
        );
        expect(
          kachel.hitTestable(),
          findsOneWidget,
          reason: '$wo: Die Kachel „$ort“ ist treffbar.',
        );
        final pfade = kachelBilder(lauf, ort);
        expect(
          pfade,
          isNotEmpty,
          reason:
              '$wo: Die Kachel „$ort“ trägt ein Bild – der Ort ist ohne '
              'Lesen zu erkennen.',
        );
        bilderJeOrt[ort] = pfade;
      }
      for (final a in brauchwasOrte) {
        for (final b in brauchwasOrte) {
          if (a == b) continue;
          expect(
            bilderJeOrt[a]!.intersection(bilderJeOrt[b]!),
            isEmpty,
            reason:
                '$wo: „$a“ und „$b“ zeigen verschiedene Bilder – die drei '
                'Orte sind ohne Lesen unterscheidbar.',
          );
        }
      }
      lauf.pruefeRucksackLayout(wo);
      await lauf.fotografieren('ap4-0-1-brauchwas-betreten-drei-orte');

      // 3. Ein Tipp auf die Blase liest die Vorstellung erneut vor.
      final zuvor = lauf.gesprochen.length;
      await lauf.tippen('companion_vorlesen');
      expect(
        lauf.gesprochen.length,
        zuvor + 1,
        reason: '$wo: Der Tipp auf die Blase lässt Kosmo noch einmal sprechen.',
      );
      expect(
        lauf.zuletztGesprochen(),
        satz,
        reason: '$wo: Erneut wird die Vorstellung vorgelesen.',
      );

      // 4. „Rucksack packen“ ist offen und öffnet sich; der Pfeil führt zurück.
      expect(
        gesperrt(lauf, 'rucksack'),
        isFalse,
        reason: '$wo: „Rucksack packen“ ist offen – kein Schloss.',
      );
      expect(
        abdunklung(lauf, 'rucksack'),
        1.0,
        reason: '$wo: „Rucksack packen“ ist nicht abgedunkelt.',
      );
      expect(
        lauf.hakenDerKachel('rucksack'),
        isFalse,
        reason: '$wo: Der Ort ist noch nicht geschafft.',
      );
      await lauf.rucksackOeffnen(wo: wo);
      await lauf.tippen('spiel_zurueck_button');
      expect(
        find.text('Brauchwas'),
        findsOneWidget,
        reason: '$wo: Nach dem Spiel steht das Kind weiter auf dem Brauchwas.',
      );
      expect(
        spielScreens(),
        findsNothing,
        reason: '$wo: Kein Spiel ist mehr offen.',
      );

      // 5. Die beiden anderen Orte: ohne Lesen erkennbar, ob sie offen oder
      //    noch zu sind. Noch zu: Schloss, abgedunkelt, ein Tipp sagt Kosmo
      //    kindgerecht und öffnet kein Spiel. Offen (mit einem späteren
      //    Paket): ein Tipp öffnet das Spiel.
      for (final ort in const ['einkaufswagen', 'kosmoHunger']) {
        final istGesperrt = gesperrt(lauf, ort);
        expect(
          abdunklung(lauf, ort) < 1.0,
          istGesperrt,
          reason:
              '$wo: „$ort“ ist ${istGesperrt ? 'abgedunkelt wie gesperrt' : 'nicht '
                        'abgedunkelt – offen'}: Ohne Lesen erkennbar, was spielbar ist.',
        );
        final zuvorOrt = lauf.gesprochen.length;
        await tester.tap(lauf.ortKachel(ort));
        await tester.pumpAndSettle();
        expect(
          lauf.gesprochen.length,
          zuvorOrt + 1,
          reason: '$wo: Kosmo reagiert auf den Tipp auf „$ort“ mit einem Satz.',
        );
        expect(
          lauf.zuletztGesprochen(),
          lauf.blasenText(),
          reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht.',
        );
        final hinweis = lauf.zuletztGesprochen();
        expect(
          hinweisIstSauber(hinweis),
          isTrue,
          reason: '$wo: Kosmos Satz ist kindgerecht („$hinweis“).',
        );
        if (istGesperrt) {
          expect(
            hinweis.toLowerCase(),
            contains('noch'),
            reason:
                '$wo: Kosmo sagt, dass „$ort“ noch nicht fertig ist („$hinweis“).',
          );
          expect(
            spielScreens(),
            findsNothing,
            reason: '$wo: Der Tipp auf den gesperrten Ort öffnet kein Spiel.',
          );
          expect(
            find.text('Brauchwas'),
            findsOneWidget,
            reason: '$wo: Das Kind steht weiter auf dem Brauchwas.',
          );
          lauf.pruefeRucksackLayout('$wo (nach dem Tipp auf „$ort“)');
          if (ort == 'einkaufswagen') {
            await lauf.fotografieren('ap4-0-2-brauchwas-ort-noch-zu-hinweis');
          }
        } else {
          expect(
            find.byKey(Key('ort_screen_$ort')),
            findsOneWidget,
            reason: '$wo: Der offene Ort „$ort“ öffnet sich auf einen Tipp.',
          );
          await lauf.tippen('spiel_zurueck_button');
          expect(
            find.text('Brauchwas'),
            findsOneWidget,
            reason: '$wo: Der Pfeil führt zurück auf den Brauchwas.',
          );
        }
      }

      // 6. Neustart: Kosmo stellt den Brauchwas wieder vor.
      await lauf.appOeffnen();
      expect(
        lauf.schlossAn(3),
        findsNothing,
        reason: 'Nach dem Neustart: Der Brauchwas ist weiter frei.',
      );
      final satzNachNeustart = await lauf.brauchwasBetreten(
        wo: 'Nach dem Neustart',
      );
      expect(
        satzNachNeustart,
        satz,
        reason:
            'Nach dem Neustart stellt Kosmo den Brauchwas wieder vor '
            '(derselbe Satz).',
      );
      for (final ort in brauchwasOrte) {
        expect(
          lauf.ortKachel(ort),
          findsOneWidget,
          reason: 'Nach dem Neustart: Der Brauchwas zeigt den Ort „$ort“.',
        );
      }
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // -------------------------------------------------------------------------
  // AK3: Der ganze Ablauf des Rucksack-Packens – ohne Lesen spielbar.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK3: Kind (7 Jahre) auf dem Fire HD 10 betritt den Brauchwas und tippt „Rucksack packen“ an: Kosmo sagt per Sprachausgabe das Ausflugsziel und die Regel (nur, was man wirklich braucht, dann der Haken), die Szene zeigt den Ausflug als Bild, auf dem Tisch liegen vier Sachen mit Bildern, im Rucksack zwei leere Fächer, „Los!“; nach „Los!“ ist der Haken da (Kosmo schweigt); der Haken zu früh: keine Belohnung, Kosmo zeigt ohne Vorwurf auf die Lücke; das Kind tippt eine Sache, die der Ausflug nicht braucht: sie wackelt, bleibt liegen, Kosmo erklärt ohne Vorwurf; die zwei nötigen Sachen wandern nacheinander in die Fächer, der Fortschritts-Chip zählt, Kosmo lobt; „Fertig!“: Belohnung „Rucksack fertig!“ mit 2 Sternen (zwei Fehlversuche), Kosmo jubelt; „Nochmal“ legt einen neuen Ausflug auf (Rucksack leer, Tisch voll, Kosmo sagt das neue Ziel); die zweite Runde fehlerfrei → 3 Sterne; „Weiter“ führt zum Brauchwas: Die Rucksack-Kachel trägt Häkchen und 3 Sterne, das HUD zählt 5 Sterne, der Fortschritt steht in der Datei und überlebt einen Neustart (der Schnäppchen-Stern bleibt gesperrt); keine Tastatur, jeder Knopf trägt ein Bild',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = rucksackWerteJeStufe[0];
      final lauf = await rucksackOeffnen(tester, waechter, stufe.alter);
      const wo = 'Rucksack packen, 7 Jahre';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

      // 1. Intro: Kosmo erklärt, Szene, Tisch, Fächer, „Los!“.
      pruefeRucksackIntro(lauf, stufe, wo: wo);
      lauf.pruefeRucksackOhneLesen(wo: '$wo (Intro)');
      lauf.pruefeRucksackLayout('$wo (Intro)');
      await lauf.fotografieren('ap4-0-3-rucksack-intro');

      // 2. „Los!“: Der Haken ist da, „Los!“ weg, Kosmo schweigt.
      final zuvorLos = lauf.gesprochen.length;
      await lauf.tippen('rucksack_los');
      expect(
        lauf.sichtbar('rucksack_los'),
        isFalse,
        reason: '$wo: „Los!“ ist weg.',
      );
      expect(
        lauf.sichtbar('rucksack_fertig'),
        isTrue,
        reason: '$wo: Der Haken ist da.',
      );
      expect(
        lauf.gesprochen.length,
        zuvorLos,
        reason: '$wo: Kosmo hat beim Start keinen neuen Satz gesagt.',
      );
      lauf.pruefeRucksackOhneLesen(wo: '$wo (Spielen)');
      lauf.pruefeRucksackLayout('$wo (Spielen)');

      // 3. Der Haken zu früh: keine Belohnung, Kosmo zeigt auf die Lücke.
      await lauf.rucksackHakenZuFrueh(wo: wo);
      lauf.pruefeRucksackLayout('$wo (Haken zu früh)');
      await lauf.fotografieren('ap4-0-4-rucksack-haken-zu-frueh');

      // 4. Eine Sache, die der Ausflug nicht braucht: wackelt, bleibt liegen.
      final versuchungen = lauf.rucksackVersuchungenAufDemTisch();
      expect(versuchungen, isNotEmpty, reason: '$wo: Es gibt eine Versuchung.');
      await lauf.rucksackVersuchungTippen(versuchungen.first, wo: wo);
      lauf.pruefeRucksackLayout('$wo (Versuchung)');
      await lauf.fotografieren('ap4-0-5-rucksack-versuchung-bleibt-liegen');

      // 5. Die nötigen Sachen einpacken.
      final noetige = lauf.rucksackNoetigeAufDemTisch();
      expect(
        noetige,
        hasLength(stufe.benoetigt),
        reason: '$wo: Zwei nötige Sachen.',
      );
      await einpacken(lauf, noetige, wo: wo);
      expect(
        lauf.rucksackEingepackt(),
        noetige,
        reason:
            '$wo: Die nötigen Sachen liegen in Einpack-Reihenfolge im Rucksack.',
      );
      expect(
        lauf.rucksackSachenAufDemTisch(),
        versuchungen,
        reason: '$wo: Auf dem Tisch liegen nur noch die Versuchungen.',
      );
      expect(
        lauf.rucksackFortschrittVoll(),
        stufe.benoetigt,
        reason: '$wo: Der Fortschritts-Chip ist voll.',
      );
      expect(
        lauf.sichtbar('belohnung'),
        isFalse,
        reason: '$wo: Erst der Haken beendet.',
      );
      lauf.pruefeRucksackOhneLesen(wo: '$wo (eingepackt)');
      lauf.pruefeRucksackLayout('$wo (eingepackt)');
      await lauf.fotografieren('ap4-0-6-rucksack-eingepackt');

      // 6. „Fertig!“: Belohnung mit 2 Sternen (zwei Fehlversuche).
      await lauf.rucksackFertig(wo: wo, sterne: 2);
      await lauf.warteAufDatei(
        (d) =>
            lauf.dateiRucksack()?['geschafft'] == true &&
            lauf.dateiRucksack()?['sterne'] == 2,
        'Der geschaffte Fortschritt des Rucksack-Packens',
      );
      lauf.pruefeRucksackLayout(
        '$wo (Belohnung)',
        bereich: find.byKey(const Key('belohnung')),
      );
      await lauf.fotografieren('ap4-0-7-rucksack-belohnung');

      // 7. „Nochmal“: ein neuer Ausflug – Rucksack leer, Tisch voll, Kosmo
      //    sagt das neue Ziel, das Spiel ist wieder am Anfang.
      const wo2 = '$wo (zweite Runde)';
      final zuvorNochmal = lauf.gesprochen.length;
      await lauf.tippen('belohnung_nochmal_button');
      expect(
        lauf.sichtbar('belohnung'),
        isFalse,
        reason: '$wo2: „Nochmal“ schließt die Belohnung.',
      );
      expect(
        lauf.rucksackEingepackt(),
        isEmpty,
        reason: '$wo2: Der Rucksack ist leer.',
      );
      expect(
        lauf.rucksackSachenAufDemTisch(),
        hasLength(stufe.gegenstaende),
        reason: '$wo2: Vier neue Sachen liegen auf dem Tisch.',
      );
      expect(
        lauf.rucksackFaecher(),
        stufe.benoetigt,
        reason: '$wo2: Zwei Fächer.',
      );
      expect(
        lauf.rucksackFortschrittVoll(),
        0,
        reason: '$wo2: Kein Stern voll.',
      );
      lauf.pruefeKosmoSpricht(zuvorNochmal, wo: '$wo2 (Nochmal)');
      final neuer = lauf.rucksackAusflug();
      expect(
        lauf.zuletztGesprochen(),
        contains(neuer.ansage),
        reason:
            '$wo2: Kosmo sagt das Ausflugsziel der neuen Runde („${lauf.zuletztGesprochen()}“).',
      );
      expect(
        hinweisIstSauber(lauf.zuletztGesprochen()),
        isTrue,
        reason: '$wo2: Kosmos Satz ist kindgerecht.',
      );
      lauf.pruefeRucksackLayout('$wo2 (Nochmal)');
      lauf.pruefeRucksackOhneLesen(wo: '$wo2 (Nochmal)');
      if (lauf.sichtbar('rucksack_los')) {
        await lauf.tippen('rucksack_los');
        lauf.pruefeRucksackLayout('$wo2 (Spielen)');
      } else {
        expect(
          lauf.sichtbar('rucksack_fertig'),
          isTrue,
          reason:
              '$wo2: Das Spiel ist nach „Nochmal“ gleich spielbar (Haken da).',
        );
      }

      // 8. Zweite Runde fehlerfrei → 3 Sterne.
      final noetige2 = lauf.rucksackNoetigeAufDemTisch();
      expect(
        noetige2,
        hasLength(stufe.benoetigt),
        reason: '$wo2: Zwei nötige Sachen.',
      );
      await einpacken(lauf, noetige2, wo: wo2);
      lauf.pruefeRucksackLayout('$wo2 (eingepackt)');
      await lauf.rucksackFertig(wo: wo2, sterne: 3);
      lauf.pruefeRucksackLayout(
        '$wo2 (Belohnung)',
        bereich: find.byKey(const Key('belohnung')),
      );

      // 9. „Weiter“ → Brauchwas: Häkchen und 3 Sterne, HUD, Datei; der
      //    Schnäppchen-Stern bleibt gesperrt (zwei Orte noch offen).
      await weiterZurKachel(
        lauf,
        sterne: 3,
        hudSterneDavor: hudSterneDavor,
        weitereSterne: 2,
        wo: wo2,
      );
      expect(
        lauf.schlossAn(4),
        findsOneWidget,
        reason:
            '$wo2: Der Schnäppchen-Stern bleibt gesperrt – der Brauchwas ist '
            'noch nicht abgeschlossen.',
      );
      await lauf.fotografieren('ap4-0-8-brauchwas-rucksack-haken');

      // 10. Neustart: Der Fortschritt bleibt.
      await lauf.appOeffnen();
      expect(
        lauf.schlossAn(3),
        findsNothing,
        reason: 'Nach dem Neustart: Der Brauchwas ist frei.',
      );
      await lauf.brauchwasBetreten(wo: 'Nach dem Neustart');
      expect(
        lauf.hakenDerKachel('rucksack'),
        isTrue,
        reason:
            'Nach dem Neustart: Die Rucksack-Kachel trägt ihr Häkchen weiter.',
      );
      expect(
        lauf.sterneDerKachel('rucksack'),
        3,
        reason: 'Nach dem Neustart: Die Rucksack-Kachel zeigt weiter 3 Sterne.',
      );
      expect(
        lauf.dateiRucksack(),
        {'geschafft': true, 'sterne': 3},
        reason: 'Nach dem Neustart: Der Fortschritt steht weiter in der Datei.',
      );
      expect(
        lauf.hauptdateiLesen()!['sterne'],
        hudSterneDavor + 5,
        reason: 'Nach dem Neustart: Die Datei zählt die Sterne beider Erfolge.',
      );
      expect(
        lauf.schlossAn(4),
        findsOneWidget,
        reason: 'Nach dem Neustart: Schnäppchen-Stern gesperrt.',
      );
      lauf.pruefeRucksackLayout('Nach dem Neustart (Brauchwas)');
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // -------------------------------------------------------------------------
  // AK4/AK5: Werte je Altersstufe – ein Kind von 7, 9 und 10 Jahren (die
  // drei Altersstufen der App) spielt dieselbe Runde: Zahl der Sachen und der
  // nötigen nach Tabelle 1; in jeder Phase sind alle Touch-Ziele ≥ 48 dp,
  // treffbar und nichts überlappt.
  // -------------------------------------------------------------------------

  for (final stufe in rucksackWerteJeStufe) {
    testWidgets(
      'AK4/AK5: Kind (${stufe.alter} Jahre) auf dem Fire HD 10 öffnet „Rucksack packen“: Auf dem Tisch liegen ${stufe.gegenstaende} Sachen mit Bildern, der Rucksack hat ${stufe.benoetigt} Fächer und der Fortschritts-Chip ${stufe.benoetigt} Sterne; genau ${stufe.benoetigt} der Sachen braucht der Ausflug, die übrigen ${stufe.gegenstaende - stufe.benoetigt} nicht; nach „Los!“ kommt der Haken zu früh (ein Fehlversuch, Kosmo zeigt auf die Lücke), dann tippt das Kind die ${stufe.benoetigt} nötigen Sachen ein – „Fertig!“ → Belohnung „Rucksack fertig!“ mit 2 Sternen; „Weiter“ → die Rucksack-Kachel trägt Häkchen und 2 Sterne, das HUD zählt sie, die Datei hält den Ort; in jeder Phase (Intro, Spielen, Haken zu früh, eingepackt, Belohnung, Brauchwas danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; keine Tastatur, jeder Knopf trägt ein Bild',
      (tester) async {
        final waechter = LayoutWaechter();
        final lauf = await rucksackOeffnen(tester, waechter, stufe.alter);
        final wo = 'Rucksack packen, ${stufe.alter} Jahre';
        final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

        // 1. Intro: Werte der Stufe auf dem Tisch und im Rucksack.
        pruefeRucksackIntro(lauf, stufe, wo: wo);
        lauf.pruefeRucksackOhneLesen(wo: '$wo (Intro)');
        lauf.pruefeRucksackLayout('$wo (Intro)');

        // 2. „Los!“ – der Haken zu früh (ein Fehlversuch).
        await lauf.tippen('rucksack_los');
        lauf.pruefeRucksackLayout('$wo (Spielen)');
        await lauf.rucksackHakenZuFrueh(wo: wo);
        lauf.pruefeRucksackLayout('$wo (Haken zu früh)');

        // 3. Die nötigen Sachen einpacken – nach jedem Tipp layout OK.
        final noetige = lauf.rucksackNoetigeAufDemTisch();
        for (final (i, id) in noetige.indexed) {
          await lauf.rucksackEinpacken(id, wo: '$wo, Sache ${i + 1} („$id“)');
          lauf.pruefeRucksackLayout('$wo (nach „$id“)');
        }
        expect(
          lauf.rucksackEingepackt(),
          noetige,
          reason: '$wo: Alle nötigen Sachen drin.',
        );
        expect(
          lauf.rucksackFortschrittVoll(),
          stufe.benoetigt,
          reason: '$wo: Chip voll.',
        );
        lauf.pruefeRucksackOhneLesen(wo: '$wo (eingepackt)');

        // 4. „Fertig!“ → 2 Sterne (ein Fehlversuch).
        await lauf.rucksackFertig(wo: wo, sterne: 2);
        lauf.pruefeRucksackLayout(
          '$wo (Belohnung)',
          bereich: find.byKey(const Key('belohnung')),
        );

        // 5. „Weiter“ → Kachel mit Häkchen und 2 Sternen.
        await weiterZurKachel(
          lauf,
          sterne: 2,
          hudSterneDavor: hudSterneDavor,
          wo: wo,
        );
        waechter.pruefen();
        expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      },
    );
  }

  // -------------------------------------------------------------------------
  // AK5: Auf dem Lenovo Tab M10 Plus (1920×1200 dp) derselbe Ablauf – in
  // jeder Phase sind alle Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK5: Kind (7 Jahre) auf dem Lenovo Tab M10 Plus (1920×1200 dp) im Rucksack-Packen: Intro mit Szene, vier Sachen, zwei Fächern und „Los!“; nach „Los!“ der Haken zu früh (Kosmo zeigt auf die Lücke), eine Versuchung wackelt und bleibt liegen, die zwei nötigen Sachen wandern in die Fächer, „Fertig!“ → Belohnung mit 2 Sternen; „Weiter“ → Brauchwas mit Häkchen und 2 Sternen; in jeder Phase (Intro, Spielen, Haken zu früh, Versuchung, eingepackt, Belohnung, Brauchwas danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; keine Tastatur, jeder Knopf trägt ein Bild',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = rucksackWerteJeStufe[0];
      final lauf = await rucksackOeffnen(
        tester,
        waechter,
        stufe.alter,
        physisch: Ap5Lauf.tabletGrossQuer,
        dpr: 1,
      );
      final wo = 'Rucksack packen, 7 Jahre, Lenovo';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;
      expect(
        lauf.bildschirm,
        Ap5Lauf.tabletGrossQuer,
        reason: '$wo: Der Ablauf läuft auf 1920×1200 dp.',
      );

      pruefeRucksackIntro(lauf, stufe, wo: wo);
      lauf.pruefeRucksackOhneLesen(wo: '$wo (Intro)');
      lauf.pruefeRucksackLayout('$wo (Intro)');
      await lauf.tippen('rucksack_los');
      lauf.pruefeRucksackLayout('$wo (Spielen)');
      await lauf.rucksackHakenZuFrueh(wo: wo);
      lauf.pruefeRucksackLayout('$wo (Haken zu früh)');
      final versuchungen = lauf.rucksackVersuchungenAufDemTisch();
      await lauf.rucksackVersuchungTippen(versuchungen.first, wo: wo);
      lauf.pruefeRucksackLayout('$wo (Versuchung)');
      final noetige = lauf.rucksackNoetigeAufDemTisch();
      for (final (i, id) in noetige.indexed) {
        await lauf.rucksackEinpacken(id, wo: '$wo, Sache ${i + 1} („$id“)');
        lauf.pruefeRucksackLayout('$wo (nach „$id“)');
      }
      await lauf.rucksackFertig(wo: wo, sterne: 2);
      lauf.pruefeRucksackLayout(
        '$wo (Belohnung)',
        bereich: find.byKey(const Key('belohnung')),
      );
      await weiterZurKachel(
        lauf,
        sterne: 2,
        hudSterneDavor: hudSterneDavor,
        wo: wo,
      );
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );
}
