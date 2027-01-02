import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/companion.dart' show KosmoTexte;
import 'package:muenzrakete/ui/widgets/muenz_reihe.dart';
import 'package:muenzrakete/ui/widgets/sparschwein.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import 'ui_kit.dart' show LayoutWaechter;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap13_kit.dart';
import 'welten_ap5_kit.dart';

/// Abnahme AP13 (Issue „Sechs neue Welten mit 18 Minispielen“) – Zinsinsel
/// betreten und Bäumchen-Bank: die Akzeptanzkriterien des Pakets.
///
/// - AK1: „Die Zinsinsel ist nach Freischaltung betretbar und zeigt drei Orte
///   ohne Lesen erkennbar.“
/// - AK2: „Kosmo stellt die Zinsinsel per Sprachausgabe vor.“
/// - AK3: „In der Bäumchen-Bank legt das Kind Geld an; nach einigen Spieltagen
///   wachsen Früchte als Zinsen; das Spiel ist ohne Lesen spielbar.“
/// - AK4: „Betrag und Spardauer richten sich nach der Altersstufe
///   (Tabelle 1).“
/// - AK5: „Die in diesem Paket neuen Bildschirme haben Touch-Ziele ≥ 48 dp
///   und keine Überlappungen.“
///
/// Gespielt wie von einem Kind auf dem Fire HD 10 quer (1280×800 dp) – ein
/// Ablauf auf dem Lenovo Tab M10 Plus (1920×1200 dp) – mit der echten App und
/// der echten Datei-Persistenz in einem echten Temporärverzeichnis als
/// „Gerätespeicher“. Gelesen wird nur, was auf dem Bildschirm steht: die
/// Kacheln der Zinsinsel mit ihren Bildern und Schlössern, Kosmos Sätze über
/// die Sprachausgabe, die Münzen im Beutel, auf dem Hügel und auf der
/// Zins-Karte als Münz-Reihen, das Bäumchen als Bild (Setzling … Früchte),
/// die Tages-Reihe als Symbole und die Belohnung. Die Werte kommen aus
/// Tabelle 1 der Spezifikation ([bankWerteJeStufe]): 5 / 10 / 20 € anlegen,
/// 3 / 4 / 5 Tage, +1 / 2 / 4 € Zinsen.
///
/// Tabelle 1 nennt vier Stufen, die App hat drei Altersstufen (6–7, 8–9,
/// 10 Jahre): Geprüft werden die Spalten 1–3 auf diese Stufen – die vierte
/// Spalte hat in der App keine Entsprechung (wie in AP1 bis AP12).
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium. Namen „ap13-0-1-…“ bis „ap13-0-8-…“ – das
/// „0“ stellt sie in der Sichtprüfung vor Bilder früherer Issues desselben
/// Paket-Kürzels („ap13-…“), damit die neuen Zinsinsel-Screens sichtbar sind.
void main() {
  autoUpdateGoldenFiles = true;

  /// Öffnet die App mit erster Welt, Wunschmond, Brauchwas, Schnäppchen-Stern
  /// und Fleißstern geschafft (die Zinsinsel ist freigeschaltet) – ein Kind
  /// von [alter] Jahren vor dem Spiel, auf dem Tablet [physisch] bei [dpr]
  /// (Standard Fire HD 10 quer).
  Future<Ap5Lauf> appMitZinsinsel(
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
        fertig: const [
          WeltId.welt1,
          WeltId.wunschmond,
          WeltId.brauchwas,
          WeltId.schnaepchenStern,
          WeltId.fleissStern,
        ],
        alter: alter,
      ),
    );
    await lauf.bestandskindOeffnen(alter);
    return lauf;
  }

  /// Öffnet die App, betritt die Zinsinsel und öffnet die Bäumchen-Bank –
  /// ein Kind von [alter] Jahren vor dem Intro.
  Future<Ap5Lauf> bankFuerKind(
    WidgetTester tester,
    LayoutWaechter waechter,
    int alter, {
    Size physisch = Ap5Lauf.fireHd10Quer,
    double dpr = 1.5,
  }) async {
    final lauf = await appMitZinsinsel(
      tester,
      waechter,
      alter,
      physisch: physisch,
      dpr: dpr,
    );
    await lauf.zinsinselBetreten(wo: 'Bäumchen-Bank öffnen ($alter Jahre)');
    await lauf.bankOeffnen(wo: 'Bäumchen-Bank öffnen ($alter Jahre)');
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

  /// Die Zeichen auf der Grafik-Fläche der Orts-Kachel [ort], wie das Kind
  /// sie ohne Lesen sieht: Bilder, Symbole und Figuren (z. B. das
  /// Sparschwein).
  Set<String> kachelZeichen(Ap5Lauf lauf, String ort) => {
    for (final e
        in find
            .descendant(
              of: find.descendant(
                of: lauf.ortKachel(ort),
                matching: find.byKey(const Key('kachel_grafik')),
              ),
              matching: find.byWidgetPredicate(
                (w) => w is Image || w is SymbolBild || w is Sparschwein,
              ),
            )
            .evaluate())
      switch (e.widget) {
        final Image bild => 'bild:${(bild.image as AssetImage?)?.assetName ?? ''}',
        final SymbolBild symbol => 'symbol:${symbol.symbol.name}',
        _ => 'figur:${e.widget.runtimeType}',
      },
  }..remove('bild:');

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
  Finder ortScreens() => find.byWidgetPredicate(
    (w) =>
        w.key is ValueKey<String> &&
        (w.key as ValueKey<String>).value.startsWith('ort_screen_'),
  );

  // -------------------------------------------------------------------------
  // AK1/AK2: Die Zinsinsel betreten, drei Orte ohne Lesen erkennbar, Kosmo
  //          stellt sie per Sprachausgabe vor.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK1/AK2: Kind (7 Jahre) öffnet die App auf dem Fire HD 10: Solange der Fleißstern nicht geschafft ist, trägt die Zinsinsel das Schloss und ein Tipp sagt kindgerecht, dass auf dem Fleißstern noch drei Orte fehlen; mit geschafftem Fleißstern (Neustart) trägt sie kein Schloss (der Herzstern dahinter bleibt gesperrt); das Kind tippt sie an – Kosmo stellt sie per Sprachausgabe vor (ein Satz, gesprochen wie in der Blase, beginnt mit „Willkommen“, nennt die Zinsinsel, sagt, dass Geld wachsen kann, kein Sperr-Hinweis, kindgerecht), unter der Planeten-Reihe steht „Zinsinsel“; drei Orts-Kacheln (Bäumchen-Bank, Leihen kostet etwas, Erst sparen oder gleich leihen) mit Bildern, paarweise verschieden, jede vollständig sichtbar, treffbar, ≥ 48 dp, nichts überlappt; „Bäumchen-Bank“ und „Leihen kostet etwas“ sind offen (kein Schloss, nicht abgedunkelt, noch kein Häkchen), jede mit einem Bild, das nur auf ihr vorkommt; nur „Erst sparen oder gleich leihen“ trägt Schloss und Abdunkelung; ein Tipp auf die gesperrte Kachel lässt Kosmo kindgerecht sagen, dass hier noch zu ist, und öffnet kein Spiel; die Bäumchen-Bank öffnet sich auf einen Tipp, der Zurück-Pfeil führt zurück; ein Tipp auf die Sprechblase liest die Vorstellung erneut vor; nach einem Neustart stellt Kosmo die Zinsinsel wieder vor',
    (tester) async {
      final waechter = LayoutWaechter();
      final lauf = Ap5Lauf.starten(tester);
      addTearDown(waechter.stoppen);
      const wo = 'Zinsinsel betreten, 7 Jahre';

      // 0. Vor der Freischaltung: Der Fleißstern ist noch nicht geschafft –
      //    die Zinsinsel gesperrt, der Tipp sagt kindgerecht, was fehlt.
      lauf.hauptdateiSchreiben(
        lauf.standMitWelten(
          fertig: const [
            WeltId.welt1,
            WeltId.wunschmond,
            WeltId.brauchwas,
            WeltId.schnaepchenStern,
          ],
          alter: 7,
        ),
      );
      await lauf.bestandskindOeffnen(7);
      expect(
        lauf.schlossAn(6),
        findsOneWidget,
        reason: '$wo: Vorher ist die Zinsinsel gesperrt.',
      );
      expect(
        find.byKey(const Key('planet_gesperrt_zinsinsel')),
        findsOneWidget,
        reason: '$wo: Vorher ist die Zinsinsel als gesperrt markiert.',
      );
      final zuvorSperre = lauf.gesprochen.length;
      await lauf.planetAntippen(6);
      final sperrHinweis = lauf.blasenText();
      expect(
        lauf.gesprochen.length,
        zuvorSperre + 1,
        reason: '$wo: Kosmo reagiert auf den Tipp auf die gesperrte Zinsinsel mit einem Satz.',
      );
      expect(
        lauf.zuletztGesprochen(),
        sperrHinweis,
        reason: '$wo: Kosmo sagt den Hinweis per Sprachausgabe („$sperrHinweis“).',
      );
      expect(
        satzNenntPlanet(sperrHinweis, 6),
        isTrue,
        reason: '$wo: Kosmo nennt die Zinsinsel beim Namen („$sperrHinweis“).',
      );
      expect(
        hinweisNenntFehlendeOrte(sperrHinweis, 3),
        isTrue,
        reason: '$wo: Kosmo sagt, dass auf dem Fleißstern noch drei Orte fehlen („$sperrHinweis“).',
      );
      expect(
        hinweisNenntAktuelleWelt(sperrHinweis, aktuelleWelt: 5),
        isTrue,
        reason: '$wo: Der Hinweis nennt den Fleißstern – die Welt, an der noch etwas fehlt („$sperrHinweis“).',
      );
      expect(
        hinweisIstSauber(sperrHinweis),
        isTrue,
        reason: '$wo: Der Hinweis ist kindgerecht („$sperrHinweis“).',
      );
      expect(
        lauf.ortKachel('baeumchenBank'),
        findsNothing,
        reason: '$wo: Die gesperrte Zinsinsel zeigt keine Orte.',
      );
      lauf.pruefeBankLayout('$wo (gesperrte Zinsinsel)');

      // 1. Freischaltung: Der Fleißstern ist geschafft – Neustart des Geräts
      //    mit diesem Spielstand.
      lauf.hauptdateiSchreiben(
        lauf.standMitWelten(
          fertig: const [
            WeltId.welt1,
            WeltId.wunschmond,
            WeltId.brauchwas,
            WeltId.schnaepchenStern,
            WeltId.fleissStern,
          ],
          alter: 7,
        ),
      );
      await lauf.appOeffnen();
      expect(
        lauf.schlossAn(6),
        findsNothing,
        reason: '$wo: Nach der Freischaltung trägt die Zinsinsel kein Schloss.',
      );
      expect(
        find.byKey(const Key('planet_gesperrt_zinsinsel')),
        findsNothing,
        reason: '$wo: Die Zinsinsel ist nicht mehr als gesperrt markiert.',
      );

      // 2. Betreten: Kosmo stellt die Zinsinsel vor – gesprochen und in der
      //    Blase.
      final satz = await lauf.zinsinselBetreten(wo: wo);
      expect(
        satz,
        KosmoTexte.weltIntroZinsinsel,
        reason: '$wo: Kosmo sagt die Vorstellung der Zinsinsel.',
      );
      expect(
        satz.startsWith('Willkommen'),
        isTrue,
        reason: '$wo: Kosmo begrüßt zur neuen Welt (Satz: „$satz“).',
      );
      expect(
        satz,
        contains('Zinsinsel'),
        reason: '$wo: Kosmo nennt die Zinsinsel beim Namen (Satz: „$satz“).',
      );
      expect(
        satz.toLowerCase(),
        anyOf(contains('wächst'), contains('wachsen'), contains('anleg')),
        reason: '$wo: Kosmo sagt, dass hier Geld wachsen kann (Satz: „$satz“).',
      );
      expect(
        satz.contains('noch geschlossen') || genannteFehlendeOrte(satz) > 0,
        isFalse,
        reason: '$wo: Kein Sperr-Hinweis – die Zinsinsel ist frei (Satz: „$satz“).',
      );
      expect(
        hinweisIstSauber(satz),
        isTrue,
        reason: '$wo: Der Satz ist kindgerecht (Satz: „$satz“).',
      );
      expect(
        lauf.sprache.hatGesprochen(satz),
        isTrue,
        reason: '$wo: Die Vorstellung ist an die Sprachausgabe gegangen.',
      );
      lauf.pruefeBlaseVollstaendig(wo);

      // 3. Drei Orte als Kacheln mit Bildern – ohne Lesen unterscheidbar.
      await lauf.bilderAufloesen();
      final bildschirm = Offset.zero & lauf.bildschirm;
      final zeichenJeOrt = <String, Set<String>>{};
      for (final ort in zinsinselOrte) {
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
        expect(
          kachelBilder(lauf, ort),
          isNotEmpty,
          reason:
              '$wo: Die Kachel „$ort“ trägt ein Bild – der Ort ist ohne '
              'Lesen zu erkennen.',
        );
        zeichenJeOrt[ort] = kachelZeichen(lauf, ort);
      }
      for (final a in zinsinselOrte) {
        for (final b in zinsinselOrte) {
          if (a == b) continue;
          expect(
            zeichenJeOrt[a],
            isNot(zeichenJeOrt[b]),
            reason:
                '$wo: „$a“ und „$b“ zeigen Verschiedenes – die drei Orte '
                'sind ohne Lesen unterscheidbar (${zeichenJeOrt[a]} / ${zeichenJeOrt[b]}).',
          );
        }
      }
      final andereBilder = kachelBilder(lauf, 'leihen').union(
        kachelBilder(lauf, 'sparenOderLeihen'),
      );
      expect(
        kachelBilder(lauf, 'baeumchenBank').difference(andereBilder),
        isNotEmpty,
        reason:
            '$wo: Die Bäumchen-Bank-Kachel trägt ein Bild, das nur auf ihr '
            'vorkommt – der spielbare Ort ist ohne Lesen eindeutig.',
      );
      // Die Bäumchen-Bank (AP13) und „Leihen kostet etwas“ (AP14) sind offen;
      // nur „Erst sparen oder gleich leihen“ (AP15) ist noch zu – Schloss
      // und Abdunkelung.
      for (final ort in const ['baeumchenBank', 'leihen']) {
        expect(
          gesperrt(lauf, ort),
          isFalse,
          reason: '$wo: „$ort“ trägt kein Schloss – offen.',
        );
        expect(
          abdunklung(lauf, ort),
          1.0,
          reason: '$wo: „$ort“ ist nicht abgedunkelt – ohne Lesen erkennbar spielbar.',
        );
        expect(
          lauf.hakenDerKachel(ort),
          isFalse,
          reason: '$wo: „$ort“ ist noch nicht geschafft.',
        );
      }
      for (final ort in const ['sparenOderLeihen']) {
        expect(
          gesperrt(lauf, ort),
          isTrue,
          reason: '$wo: „$ort“ trägt das Schloss – ohne Lesen erkennbar noch zu.',
        );
        expect(
          abdunklung(lauf, ort),
          lessThan(1.0),
          reason: '$wo: „$ort“ ist abgedunkelt – gesperrt.',
        );
      }
      lauf.pruefeBankLayout(wo);
      await lauf.fotografieren('ap13-0-1-zinsinsel-betreten-drei-orte');

      // 4. Ein Tipp auf die Blase liest die Vorstellung erneut vor.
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

      // 5. Ein Tipp auf die noch-zu-Kachel („Erst sparen oder gleich leihen“):
      //    Kosmo sagt kindgerecht, dass hier noch zu ist; kein Spiel öffnet
      //    sich, das Schloss bleibt.
      final zuvorZu = lauf.gesprochen.length;
      await tester.tap(lauf.ortKachel('sparenOderLeihen'));
      await tester.pumpAndSettle();
      expect(
        lauf.gesprochen.length,
        zuvorZu + 1,
        reason: '$wo: Kosmo reagiert auf den Tipp auf die gesperrte Kachel mit einem Satz.',
      );
      expect(
        lauf.zuletztGesprochen(),
        lauf.blasenText(),
        reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht.',
      );
      expect(
        hinweisIstSauber(lauf.blasenText()),
        isTrue,
        reason: '$wo: Kosmos Satz ist kindgerecht („${lauf.blasenText()}“).',
      );
      expect(
        ortScreens(),
        findsNothing,
        reason: '$wo: Die gesperrte Kachel öffnet kein Spiel.',
      );
      expect(
        gesperrt(lauf, 'sparenOderLeihen'),
        isTrue,
        reason: '$wo: Das Schloss bleibt auf der Kachel.',
      );
      expect(
        find.text('Zinsinsel'),
        findsOneWidget,
        reason: '$wo: Das Kind steht weiter auf der Zinsinsel.',
      );

      // 6. Die Bäumchen-Bank öffnet sich; der Pfeil führt zurück.
      await lauf.bankOeffnen(wo: wo);
      await lauf.tippen('spiel_zurueck_button');
      expect(
        find.text('Zinsinsel'),
        findsOneWidget,
        reason: '$wo: Nach dem Spiel steht das Kind weiter auf der Zinsinsel.',
      );
      expect(
        ortScreens(),
        findsNothing,
        reason: '$wo: Kein Spiel ist mehr offen.',
      );

      // 7. Neustart: Kosmo stellt die Zinsinsel wieder vor.
      await lauf.appOeffnen();
      expect(
        lauf.schlossAn(6),
        findsNothing,
        reason: 'Nach dem Neustart: Die Zinsinsel ist weiter frei.',
      );
      final satzNachNeustart = await lauf.zinsinselBetreten(
        wo: 'Nach dem Neustart',
      );
      expect(
        satzNachNeustart,
        satz,
        reason:
            'Nach dem Neustart stellt Kosmo die Zinsinsel wieder vor '
            '(derselbe Satz).',
      );
      for (final ort in zinsinselOrte) {
        expect(
          lauf.ortKachel(ort),
          findsOneWidget,
          reason: 'Nach dem Neustart: Die Zinsinsel zeigt den Ort „$ort“.',
        );
      }
      lauf.pruefeBankLayout('Nach dem Neustart (Zinsinsel)');
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // -------------------------------------------------------------------------
  // AK3/AK5: Der ganze Ablauf – mit 7 Jahren (Tabelle 1, Stufe 1): Kosmo
  //          erklärt, das Kind legt fünf 1-€-Stücke in die Erde, lässt drei
  //          Tage vergehen (das Bäumchen wächst), erntet einmal zu früh
  //          (Wackler, Kosmo erklärt ohne Vorwurf), dann mit reifen Früchten
  //          die Zinsen (1 €) → Belohnung mit 2 Sternen; „Nochmal“ → zweite
  //          Runde ohne Fehler → 3 Sterne; „Weiter“ zur Zinsinsel, Neustart;
  //          ohne Lesen; Touch-Ziele und Layout in jeder Phase.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK3/AK5: Kind (7 Jahre) mit geschafftem Fleißstern öffnet auf dem Fire HD 10 die Bäumchen-Bank: Kosmo erklärt per Sprachausgabe („Leg dein Geld in die Erde! …“), der Beutel zeigt 5 € als fünf zählbare 1-€-Stücke (noch nicht tippbar), das Bäumchen ist ein Setzling, die Zins-Karte ein Fragezeichen, drei leere Tages-Sterne, die Bild-Demo (Münze → Setzling → Sonne → Bäumchen mit Früchten), „Los!“; nach „Los!“ tippt das Kind die Stücke der Reihe nach in die Erde – jedes wandert aus dem Beutel auf den Hügel, Kosmo zählt mit („Schon 1 Euro in der Erde! …“), die Sonne bleibt gedämpft; mit dem fünften Stück: Beutel leer mit Häkchen, die Sonne ist frei, „Ernten“ steht da, Kosmo ruft zum ersten Tag; Tag 1: das Bäumchen wächst (Bild wechselt), ein Tages-Stern voll, Kosmo sagt den Tag; „Ernten“ zu früh: das Bäumchen wackelt, Kosmo erklärt ohne Vorwurf („Noch nicht! Das Geld braucht Zeit …“), keine Belohnung, die Sonne bleibt frei; Tag 2, Tag 3: das Bäumchen trägt Früchte, die Zins-Karte zeigt die Frucht mit 1 € als Münze, Kosmo sagt „Schau, Früchte! Das sind deine Zinsen …“, nur noch „Ernten“; „Ernten“ → Belohnung „Früchte geerntet!“ mit 2 Sternen (ein zu frühes Ernten) und der Frucht als Abzeichen, Kosmo jubelt per Sprachausgabe („Juhu! Du hast 1 Euro Zinsen geerntet: Jetzt sind es 6 Euro!“), der Ort steht mit 2 Sternen in der Datei; „Nochmal“ → frische Runde mit vollem Beutel (Kosmo „Alles auf Anfang! …“); die zweite Runde ohne Fehler → 3 Sterne; „Weiter“ führt zur Zinsinsel: Die Kachel trägt Häkchen und 3 Sterne, das HUD zählt 5 Sterne, „Erst sparen oder gleich leihen“ bleibt gesperrt, „Leihen kostet etwas“ bleibt offen (noch ohne Häkchen), der Herzstern bleibt gesperrt, der Fortschritt steht in der Datei und überlebt einen Neustart; keine Tastatur, jeder Knopf trägt ein Bild, alle Beträge sind Münzen ohne Ziffer, Bäumchen, Sonne, Frucht und Beutel sind Bilder, kein Rechenausdruck; in jeder Phase sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; komplett offline',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = bankWerteJeStufe[0];
      final lauf = await bankFuerKind(tester, waechter, stufe.alter);
      const wo = 'Bäumchen-Bank, 7 Jahre';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

      // 1. Intro: Kosmo erklärt, Beutel mit fünf Stücken, Setzling,
      //    Fragezeichen, drei leere Tage, „Los!“.
      lauf.pruefeBankIntro(stufe, wo: wo);
      lauf.pruefeBankOhneLesen(stufe: stufe, wo: '$wo (Intro)');
      lauf.pruefeBankLayout('$wo (Intro)');
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap13-0-2-baeumchen-bank-intro');
      // Im Intro lässt sich keine Münze antippen.
      final zuvorIntro = lauf.gesprochen.length;
      await tester.tap(find.byKey(const Key('bank_beutel_muenze_0')), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(
        lauf.bankBeutelStuecke(),
        stufe.beutelStuecke,
        reason: '$wo: Vor „Los!“ wandert keine Münze in die Erde.',
      );
      expect(
        lauf.gesprochen.length,
        zuvorIntro,
        reason: '$wo: Vor „Los!“ sagt Kosmo nichts Neues.',
      );

      // 2. „Los!“: Die Münzen sind tippbar, die Sonne gedämpft.
      await lauf.bankLosTippen(wo: wo);
      lauf.pruefeBankOhneLesen(stufe: stufe, wo: '$wo (nach Los)');
      lauf.pruefeBankLayout('$wo (nach Los)');

      // 3. Vier Stücke: Kosmo zählt mit, die Sonne bleibt gedämpft.
      for (var nr = 1; nr < stufe.beutelStuecke.length; nr++) {
        await lauf.bankMuenzeAnlegen(stufe, nr: nr, wo: '$wo (Münze $nr)');
      }
      lauf.pruefeBankOhneLesen(stufe: stufe, wo: '$wo (vier Münzen)');
      lauf.pruefeBankLayout('$wo (vier Münzen)');
      // Das fünfte Stück: alles liegt in der Erde, die Sonne ist frei.
      await lauf.bankMuenzeAnlegen(
        stufe,
        nr: stufe.beutelStuecke.length,
        wo: '$wo (Münze ${stufe.beutelStuecke.length})',
      );
      lauf.pruefeBankOhneLesen(stufe: stufe, wo: '$wo (alles angelegt)');
      lauf.pruefeBankLayout('$wo (alles angelegt)');
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap13-0-3-baeumchen-bank-geld-angelegt');

      // 4. Tag 1: Das Bäumchen wächst, ein Stern voll, Kosmo sagt den Tag.
      await lauf.bankTagTippen(stufe, tagDanach: 1, wo: wo);
      expect(
        lauf.bankBaumStufe(),
        greaterThan(0),
        reason: '$wo: Nach dem ersten Tag ist das Bäumchen sichtbar gewachsen.',
      );
      lauf.pruefeBankOhneLesen(stufe: stufe, wo: '$wo (Tag 1)');
      lauf.pruefeBankLayout('$wo (Tag 1)');
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap13-0-4-baeumchen-bank-tag-1-baum-waechst');

      // 5. Zu frühes Ernten: Wackler, Kosmo erklärt, die Tage laufen weiter.
      await lauf.bankZuFruehErnten(wo: wo);
      lauf.pruefeBankOhneLesen(stufe: stufe, wo: '$wo (zu früh geerntet)');
      lauf.pruefeBankLayout('$wo (zu früh geerntet)');
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap13-0-5-baeumchen-bank-zu-frueh-ernten');

      // 6. Tag 2 und Tag 3: Früchte reif – Zins-Karte mit Frucht und 1 €.
      await lauf.bankTagTippen(stufe, tagDanach: 2, wo: wo);
      lauf.pruefeBankLayout('$wo (Tag 2)');
      await lauf.bankTagTippen(stufe, tagDanach: 3, wo: wo);
      expect(
        lauf.bankZinsenCent(),
        100,
        reason: '$wo: Die Zinsen sind 1 € – ohne Lesen als eine Münze zu zählen (Tabelle 1).',
      );
      expect(lauf.bankZinsenZiffer(), isNull, reason: '$wo: Bis Stufe 2 keine Ziffer – nur Münzen.');
      lauf.pruefeBankOhneLesen(stufe: stufe, wo: '$wo (Früchte reif)');
      lauf.pruefeBankLayout('$wo (Früchte reif)');
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap13-0-6-baeumchen-bank-fruechte-reif');

      // 7. Ernten → Belohnung mit 2 Sternen (ein zu frühes Ernten).
      final indexVorErnte = lauf.gesprochen.length;
      await lauf.bankErnten(wo: wo);
      await lauf.pruefeBankBelohnung(stufe, sterne: 2, wo: wo);
      expect(
        lauf.gesprochen.skip(indexVorErnte).toList(),
        [KosmoTexte.bankFertig(100, 600)],
        reason: '$wo: Zum Ernten sagt Kosmo nur den Satz der Ernte – ungestört.',
      );
      expect(
        lauf.hauptdateiLesen()!['sterne'],
        hudSterneDavor + 2,
        reason: '$wo: Die Datei zählt die 2 Sterne des ersten Durchlaufs.',
      );
      lauf.pruefeBankOhneLesen(stufe: stufe, wo: '$wo (Belohnung)');
      lauf.pruefeBankLayout('$wo (Belohnung)', bereich: find.byKey(const Key('belohnung')));
      await lauf.fotografieren('ap13-0-7-baeumchen-bank-belohnung');

      // 8. „Nochmal“: frische Runde; die zweite Runde ohne Fehler → 3 Sterne.
      await lauf.bankBelohnungNochmal(stufe, wo: wo);
      lauf.pruefeBankOhneLesen(stufe: stufe, wo: '$wo (nach Nochmal)');
      lauf.pruefeBankLayout('$wo (nach Nochmal)');
      for (var nr = 1; nr <= stufe.beutelStuecke.length; nr++) {
        await lauf.bankMuenzeAnlegen(stufe, nr: nr, wo: '$wo (zweite Runde, Münze $nr)');
      }
      for (var tag = 1; tag <= stufe.spardauer; tag++) {
        await lauf.bankTagTippen(stufe, tagDanach: tag, wo: '$wo (zweite Runde, Tag $tag)');
      }
      lauf.pruefeBankLayout('$wo (zweite Runde, Früchte reif)');
      await lauf.bankErnten(wo: '$wo (zweite Runde)');
      await lauf.pruefeBankBelohnung(stufe, sterne: 3, wo: '$wo (zweite Runde)');
      expect(
        lauf.hauptdateiLesen()!['sterne'],
        hudSterneDavor + 5,
        reason: '$wo: Die Datei zählt 2 + 3 Sterne – die bessere Sternzahl bleibt am Ort.',
      );
      lauf.pruefeBankLayout('$wo (Belohnung, zweite Runde)', bereich: find.byKey(const Key('belohnung')));

      // 9. „Weiter“ → Zinsinsel: Häkchen und 3 Sterne, HUD zählt, Datei;
      //    „Erst sparen oder gleich leihen“ weiter gesperrt, „Leihen kostet
      //    etwas“ offen (AP14, hier nicht gespielt – kein Häkchen), Herzstern
      //    gesperrt.
      await lauf.bankWeiterZurKachel(
        sterne: 3,
        hudSterneDavor: hudSterneDavor,
        weitereSterne: 2,
        wo: wo,
      );
      expect(
        gesperrt(lauf, 'sparenOderLeihen'),
        isTrue,
        reason: '$wo: „Erst sparen oder gleich leihen“ trägt weiter das Schloss.',
      );
      expect(
        abdunklung(lauf, 'sparenOderLeihen'),
        lessThan(1.0),
        reason: '$wo: „Erst sparen oder gleich leihen“ bleibt abgedunkelt – gesperrt.',
      );
      expect(
        gesperrt(lauf, 'leihen'),
        isFalse,
        reason: '$wo: „Leihen kostet etwas“ trägt kein Schloss – seit AP14 offen.',
      );
      expect(
        abdunklung(lauf, 'leihen'),
        1.0,
        reason: '$wo: „Leihen kostet etwas“ ist nicht abgedunkelt – spielbar.',
      );
      expect(
        lauf.hakenDerKachel('leihen'),
        isFalse,
        reason: '$wo: „Leihen kostet etwas“ ist in diesem Ablauf nicht gespielt – noch kein Häkchen.',
      );

      // 10. Neustart: Der Fortschritt bleibt.
      await lauf.appOeffnen();
      expect(
        lauf.schlossAn(6),
        findsNothing,
        reason: '$wo: Nach dem Neustart ist die Zinsinsel frei.',
      );
      await lauf.zinsinselBetreten(wo: '$wo (Neustart)');
      expect(
        lauf.hakenDerKachel('baeumchenBank'),
        isTrue,
        reason: '$wo: Nach dem Neustart trägt die Kachel das Häkchen.',
      );
      expect(
        lauf.sterneDerKachel('baeumchenBank'),
        3,
        reason: '$wo: Nach dem Neustart zeigt die Kachel 3 Sterne.',
      );
      expect(
        lauf.hudSterne(),
        hudSterneDavor + 5,
        reason: '$wo: Nach dem Neustart zählt das HUD 5 Sterne.',
      );
      expect(
        lauf.dateiBank(),
        {'geschafft': true, 'sterne': 3},
        reason: '$wo: Nach dem Neustart hält die Datei den Ort mit 3 Sternen.',
      );
      lauf.pruefeBankLayout('$wo (Zinsinsel nach dem Neustart)');
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // -------------------------------------------------------------------------
  // AK4/AK5: Die Werte je Altersstufe (Tabelle 1, Spalten 1–3) – mit 7, 9
  //          und 10 Jahren denselben Durchlauf ohne Fehler bis zur Belohnung:
  //          5 / 10 / 20 € als zählbare 1-€-Stücke (bei 10 Jahren ein
  //          20-€-Schein) im Beutel und auf dem Hügel, 3 / 4 / 5 Tages-Sterne,
  //          Zinsen 1 / 2 / 4 € als Münzen (bei 10 Jahren mit Ziffer), Kosmo
  //          nennt die Beträge in Worten; in jeder Phase sind alle
  //          Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt.
  // -------------------------------------------------------------------------

  for (final stufe in bankWerteJeStufe) {
    final stueckeText = stufe.beutelStuecke.length == 1
        ? 'ein 20-€-Schein'
        : '${stufe.beutelStuecke.length} zählbare 1-€-Stücke${stufe.beutelStuecke.length > 5 ? ' (zwei Reihen zu fünf)' : ''}';
    testWidgets(
      'AK4/AK5: Kind (${stufe.alter} Jahre) auf dem Fire HD 10 öffnet die Bäumchen-Bank: Der Beutel zeigt ${MuenzReihe.kurz(stufe.angelegtCent)} als $stueckeText${stufe.mitZiffer ? ' mit 40-sp-Ziffer daneben, sobald das Geld in der Erde liegt' : ' ohne Ziffer'} (Tabelle 1), die Tages-Reihe ${stufe.spardauer} Sterne (Tabelle 1: Spardauer); nach „Los!“ legt das Kind ${stufe.beutelStuecke.length == 1 ? 'den Schein' : 'alle ${stufe.beutelStuecke.length} Stücke der Reihe nach'} in die Erde – auf dem Hügel steht ${MuenzReihe.kurz(stufe.angelegtCent)} in voll großer, zählbarer Größe, Kosmo zählt mit und ruft zum ersten Tag; ${stufe.spardauer}× die Sonne: je Tag ein Stern mehr, das Bäumchen wächst, Kosmo sagt die Tage; nach Tag ${stufe.spardauer} trägt das Bäumchen Früchte und die Zins-Karte zeigt die Frucht mit ${MuenzReihe.kurz(stufe.zinsenCent)} als ${stufe.zinsStuecke.length == 1 ? 'einer Münze' : '${stufe.zinsStuecke.length} Münzen'}${stufe.mitZiffer ? ' und der Ziffer „${MuenzReihe.kurz(stufe.zinsenCent)}“' : ' ohne Ziffer'} (Tabelle 1: +${MuenzReihe.kurz(stufe.zinsenCent)} Zinsen), Kosmo nennt die Zinsen; „Ernten“ → Belohnung „Früchte geerntet!“ mit 3 Sternen, Kosmo sagt „${KosmoTexte.bankFertig(stufe.zinsenCent, stufe.angelegtCent + stufe.zinsenCent)}“; „Weiter“ → Zinsinsel: Kachel mit Häkchen und 3 Sternen, das HUD zählt, die Datei hält den Ort, der Herzstern bleibt gesperrt; keine Tastatur, jeder Knopf trägt ein Bild, kein Rechenausdruck; in jeder Phase (Intro, Anlegen, Tage, Früchte, Belohnung, Zinsinsel danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; komplett offline',
      (tester) async {
        final waechter = LayoutWaechter();
        final lauf = await bankFuerKind(tester, waechter, stufe.alter);
        final wo = 'Bäumchen-Bank, ${stufe.alter} Jahre';
        final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

        // 1. Intro mit den Werten der Stufe.
        lauf.pruefeBankIntro(stufe, wo: wo);
        lauf.pruefeBankOhneLesen(stufe: stufe, wo: '$wo (Intro)');
        lauf.pruefeBankLayout('$wo (Intro)');

        // 2. Anlegen: alle Stücke der Reihe nach.
        await lauf.bankLosTippen(wo: wo);
        lauf.pruefeBankLayout('$wo (nach Los)');
        for (var nr = 1; nr <= stufe.beutelStuecke.length; nr++) {
          await lauf.bankMuenzeAnlegen(stufe, nr: nr, wo: '$wo (Münze $nr)');
        }
        // Die Stücke auf dem Hügel in voller Größe (nicht verkleinert) –
        // zählbar; zehn Stücke in zwei Reihen zu fünf.
        final groessen = lauf.bankStueckGroessenIn(find.byKey(const Key('bank_angelegt')));
        expect(
          groessen,
          hasLength(1),
          reason: '$wo: Alle Stücke auf dem Hügel sind gleich groß (gelesen: $groessen).',
        );
        expect(
          groessen.single.hoehe,
          greaterThanOrEqualTo(36),
          reason: '$wo: Die Stücke auf dem Hügel stehen in voller Größe (rund 40 dp hoch, ein Schein etwas flacher) – nicht verkleinert (gelesen: $groessen).',
        );
        if (stufe.beutelStuecke.length == 10) {
          final zeilen = <double, int>{};
          for (var i = 0; i < 10; i++) {
            final oben = tester.getRect(find.byKey(Key('muenz_$i'))).top;
            zeilen[oben] = (zeilen[oben] ?? 0) + 1;
          }
          expect(
            zeilen.values,
            everyElement(5),
            reason: '$wo: Zehn Stücke stehen in zwei Reihen zu fünf – zählbar in voller Größe (gelesen: $zeilen).',
          );
        }
        lauf.pruefeBankOhneLesen(stufe: stufe, wo: '$wo (alles angelegt)');
        lauf.pruefeBankLayout('$wo (alles angelegt)');

        // 3. Die Tage der Spardauer – je Tag ein Stern mehr.
        for (var tag = 1; tag <= stufe.spardauer; tag++) {
          await lauf.bankTagTippen(stufe, tagDanach: tag, wo: '$wo (Tag $tag)');
          if (tag == 1 || tag == stufe.spardauer) {
            lauf.pruefeBankOhneLesen(stufe: stufe, wo: '$wo (Tag $tag)');
            lauf.pruefeBankLayout('$wo (Tag $tag)');
          }
        }
        expect(
          lauf.bankTage().voll,
          stufe.spardauer,
          reason: '$wo: Nach der Spardauer sind alle ${stufe.spardauer} Tages-Sterne voll.',
        );
        expect(
          lauf.bankZinsenCent(),
          stufe.zinsenCent,
          reason: '$wo: Die Zinsen sind ${MuenzReihe.kurz(stufe.zinsenCent)} (Tabelle 1).',
        );
        if (stufe.mitZiffer) {
          expect(
            lauf.bankZinsenZiffer(),
            MuenzReihe.kurz(stufe.zinsenCent),
            reason: '$wo: Ab Stufe 3 steht die Ziffer neben den Zinsen.',
          );
          expect(
            lauf.bankAngelegtZiffer(),
            MuenzReihe.kurz(stufe.angelegtCent),
            reason: '$wo: Ab Stufe 3 steht die Ziffer neben dem angelegten Geld.',
          );
          await lauf.bilderAufloesen();
          await lauf.fotografieren('ap13-0-8-baeumchen-bank-stufe-10-ziffern');
        }

        // 4. Ernten → Belohnung mit 3 Sternen; Kosmo nennt Zinsen und Geld.
        await lauf.bankErnten(wo: wo);
        await lauf.pruefeBankBelohnung(stufe, sterne: 3, wo: wo);
        lauf.pruefeBankOhneLesen(stufe: stufe, wo: '$wo (Belohnung)');
        lauf.pruefeBankLayout('$wo (Belohnung)', bereich: find.byKey(const Key('belohnung')));
        expect(
          lauf.hauptdateiLesen()!['sterne'],
          hudSterneDavor + 3,
          reason: '$wo: Die Datei zählt die 3 Sterne.',
        );

        // 5. „Weiter“ → Zinsinsel mit Häkchen und Sternen.
        await lauf.bankWeiterZurKachel(sterne: 3, hudSterneDavor: hudSterneDavor, wo: wo);
        waechter.pruefen();
        expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      },
    );
  }

  // -------------------------------------------------------------------------
  // AK5: Auf dem Lenovo Tab M10 Plus (1920×1200 dp) derselbe Ablauf – in
  //      jeder Phase sind alle Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK5: Kind (7 Jahre) auf dem Lenovo Tab M10 Plus (1920×1200 dp) in der Bäumchen-Bank: Intro mit Beutel (fünf 1-€-Stücke), Setzling, Fragezeichen und drei Tages-Sternen; nach „Los!“ fünf Stücke in die Erde (Sonne frei), Tag 1 (Bäumchen wächst), zu früh geerntet (Wackler, Kosmo erklärt), Tag 2 und 3 (Früchte mit 1 €), „Ernten“ → Belohnung „Früchte geerntet!“ mit 2 Sternen; „Weiter“ → Zinsinsel mit Häkchen und Sternen; in jeder Phase (Intro, Anlegen, Tage, Früchte, Belohnung, Zinsinsel danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; Kosmos Sätze passen vollständig in die Blase; keine Tastatur, jeder Knopf trägt ein Bild, kein Rechenausdruck; komplett offline',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = bankWerteJeStufe[0];
      final lauf = await bankFuerKind(
        tester,
        waechter,
        stufe.alter,
        physisch: Ap5Lauf.tabletGrossQuer,
        dpr: 1,
      );
      const wo = 'Bäumchen-Bank, 7 Jahre, Lenovo';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;
      expect(
        lauf.bildschirm,
        Ap5Lauf.tabletGrossQuer,
        reason: '$wo: Der Ablauf läuft auf 1920×1200 dp.',
      );
      lauf.pruefeBankLayout('$wo (Zinsinsel)');

      lauf.pruefeBankIntro(stufe, wo: wo);
      lauf.pruefeBankOhneLesen(stufe: stufe, wo: '$wo (Intro)');
      lauf.pruefeBankLayout('$wo (Intro)');
      await lauf.bankLosTippen(wo: wo);
      lauf.pruefeBankLayout('$wo (nach Los)');
      for (var nr = 1; nr <= stufe.beutelStuecke.length; nr++) {
        await lauf.bankMuenzeAnlegen(stufe, nr: nr, wo: '$wo (Münze $nr)');
        if (nr == 1 || nr == stufe.beutelStuecke.length) {
          lauf.pruefeBankLayout('$wo (Münze $nr)');
        }
      }
      await lauf.bankTagTippen(stufe, tagDanach: 1, wo: wo);
      lauf.pruefeBankLayout('$wo (Tag 1)');
      await lauf.bankZuFruehErnten(wo: wo);
      lauf.pruefeBankLayout('$wo (zu früh geerntet)');
      for (var tag = 2; tag <= stufe.spardauer; tag++) {
        await lauf.bankTagTippen(stufe, tagDanach: tag, wo: wo);
        lauf.pruefeBankLayout('$wo (Tag $tag)');
      }
      lauf.pruefeBankOhneLesen(stufe: stufe, wo: '$wo (Früchte reif)');
      await lauf.bankErnten(wo: wo);
      await lauf.pruefeBankBelohnung(stufe, sterne: 2, wo: wo);
      lauf.pruefeBankOhneLesen(stufe: stufe, wo: '$wo (Belohnung)');
      lauf.pruefeBankLayout('$wo (Belohnung)', bereich: find.byKey(const Key('belohnung')));
      await lauf.bankWeiterZurKachel(sterne: 2, hudSterneDavor: hudSterneDavor, wo: wo);
      lauf.pruefeBankLayout('$wo (Zinsinsel nach dem Spiel)');
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );
}
