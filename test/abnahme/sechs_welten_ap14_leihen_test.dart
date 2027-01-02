import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/companion.dart' show KosmoTexte;
import 'package:muenzrakete/ui/widgets/muenz_reihe.dart';

import 'ui_kit.dart' show LayoutWaechter;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap13_kit.dart';
import 'sechs_welten_ap14_kit.dart';
import 'welten_ap5_kit.dart';

/// Abnahme AP14 (Issue „Sechs neue Welten mit 18 Minispielen“) – „Leihen
/// kostet etwas“: die Akzeptanzkriterien des Pakets.
///
/// - AK1: „Das Kind leiht von Kosmo 5 € und muss 6 € zurückgeben; ohne Lesen
///   erkennt es, dass Leihen kostet.“
/// - AK2: „Die Beträge richten sich nach der Altersstufe (Tabelle 1).“
/// - AK3: „Die in diesem Paket neuen Bildschirme haben Touch-Ziele ≥ 48 dp
///   und keine Überlappungen.“
///
/// Gespielt wie von einem Kind auf dem Fire HD 10 quer (1280×800 dp) – ein
/// Ablauf auf dem Lenovo Tab M10 Plus (1920×1200 dp) – mit der echten App und
/// der echten Datei-Persistenz in einem echten Temporärverzeichnis als
/// „Gerätespeicher“. Gelesen wird nur, was auf dem Bildschirm steht: die
/// Kachel auf der Zinsinsel, Kosmos Sätze über die Sprachausgabe, die Stücke
/// auf Kosmos Hand, beim Kind und in der Rückgabe-Leiste als Münzen, die rote
/// Münze als Bild, die Sterne im Chip und die Belohnung. Die Werte kommen aus
/// Tabelle 1 der Spezifikation ([leihWerteJeStufe]): 5 / 5 / 10 € leihen,
/// 6 / 6 / 12 € zurück.
///
/// Tabelle 1 nennt vier Stufen, die App hat drei Altersstufen (6–7, 8–9,
/// 10 Jahre): Geprüft werden die Spalten 1–3 auf diese Stufen – die vierte
/// Spalte hat in der App keine Entsprechung (wie in AP1 bis AP13).
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium. Namen „ap14-0-1-…“ bis „ap14-0-8-…“ – das
/// „0“ stellt sie in der Sichtprüfung vor Bilder früherer Issues desselben
/// Paket-Kürzels („ap14-…“), damit die neuen Leihen-Screens sichtbar sind.
void main() {
  autoUpdateGoldenFiles = true;

  /// Öffnet die App mit erster Welt, Wunschmond, Brauchwas, Schnäppchen-Stern
  /// und Fleißstern geschafft (die Zinsinsel ist freigeschaltet) und betritt
  /// die Zinsinsel – ein Kind von [alter] Jahren vor den Orts-Kacheln, auf dem
  /// Tablet [physisch] bei [dpr] (Standard Fire HD 10 quer).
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
    await lauf.zinsinselBetreten(wo: 'Leihen öffnen ($alter Jahre)');
    return lauf;
  }

  /// Öffnet die App, betritt die Zinsinsel und öffnet „Leihen kostet etwas“
  /// – ein Kind von [alter] Jahren vor dem Intro.
  Future<Ap5Lauf> leihenFuerKind(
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
    await lauf.leihOeffnen(wo: 'Leihen öffnen ($alter Jahre)');
    return lauf;
  }

  /// Der Durchlauf ohne Fehler: Geld nehmen, fünf Stücke, rote Münze –
  /// Belohnung.
  Future<void> rundeOhneFehler(Ap5Lauf lauf, LeihStufeWerte stufe, String wo) async {
    await lauf.leihGeldNehmen(stufe, wo: wo);
    for (var nr = 1; nr <= leihStueckZahl; nr++) {
      await lauf.leihStueckZurueck(stufe, nr: nr, wo: '$wo (Stück $nr)');
    }
    await lauf.leihRoteZurueck(wo: wo);
  }

  // -------------------------------------------------------------------------
  // AK1/AK3: Der ganze Ablauf – mit 7 Jahren (Tabelle 1, Stufe 1): Kosmo
  //          erklärt, das Kind nimmt 5 € als fünf 1-€-Stücke, legt sie
  //          zurück, tippt „Fertig“ ohne die rote Münze (Wackler, Kosmo
  //          erklärt, kein Erfolg), dann die rote Münze → Belohnung mit
  //          2 Sternen („6 Euro zurückgegeben, aber nur 5 Euro bekommen.
  //          Leihen kostet 1 Euro!“); „Nochmal“ → zweite Runde ohne Fehler →
  //          3 Sterne; „Weiter“ zur Zinsinsel, Neustart; ohne Lesen;
  //          Touch-Ziele und Layout in jeder Phase.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK1/AK3: Kind (7 Jahre) mit geschafftem Fleißstern betritt auf dem Fire HD 10 die Zinsinsel: Die Kachel „Leihen kostet etwas“ ist offen (kein Schloss, nicht abgedunkelt, noch kein Häkchen) und trägt ein Bild, das nur auf ihr vorkommt; „Erst sparen oder gleich leihen“ trägt weiter das Schloss; ein Tipp öffnet das Spiel: Kosmo erklärt per Sprachausgabe („Kosmo leiht dir Geld! Gib es zurück – plus eine rote Münze: Leihen kostet etwas!“), auf seiner Hand liegen 5 € als fünf 1-€-Stücke, die Rückgabe-Leiste zeigt fünf goldene und ein rotes Fach (leer), im eigenen Beutel die gedämpfte rote Münze, im Chip fünf leere Sterne, die Bild-Demo (Hand → Stück → rote Münze → Haken), „Los!“; nach „Los!“: „Geld nehmen“ mit der Hand als Bild, Kosmo ruft zum Nehmen; „Geld nehmen“: die fünf Stücke liegen beim Kind (tippbar, 64 dp), Kosmo hält die leere Hand und sagt „Hier sind 5 Euro! Gib alle Stücke zurück – und die rote Münze aus deinem Beutel!“, die rote Münze im Beutel ist tippbar, „Fertig“ steht gedämpft und ist nicht treffbar; das Kind legt die Stücke der Reihe nach zurück – jedes wandert in sein Fach, der Chip zählt, Kosmo zählt mit („Schon 1 von 5 Stücken zurück!“); mit dem fünften: Häkchen bei Kind, „Fertig“ wird aktiv, Kosmo sagt „Alle 5 Stücke sind zurück! Jetzt fehlt nur noch die rote Münze!“; „Fertig“ ohne die rote Münze: die Leiste wackelt, Kosmo erklärt („Da fehlt noch die rote Münze aus deinem Beutel! Geliehenes kommt teurer zurück!“), keine Belohnung, nichts in der Datei; die rote Münze aus dem eigenen Beutel → Belohnung „Alles zurückgegeben!“ mit 2 Sternen und der Hand als Abzeichen, Kosmo jubelt per Sprachausgabe („Juhu! Du hast 6 Euro zurückgegeben, aber nur 5 Euro bekommen. Leihen kostet 1 Euro!“), der Ort steht mit 2 Sternen in der Datei; „Nochmal“ → frische Runde (Kosmo hält wieder die fünf Stücke, „Alles auf Anfang! Kosmo leiht dir wieder Geld!“); die zweite Runde ohne Fehler → 3 Sterne; „Weiter“ führt zur Zinsinsel: Die Kachel trägt Häkchen und 3 Sterne, das HUD zählt 5 Sterne, „Erst sparen oder gleich leihen“ bleibt gesperrt, der Herzstern bleibt gesperrt, der Fortschritt steht in der Datei und überlebt einen Neustart; keine Tastatur, jeder Knopf trägt ein Bild, alle Beträge sind Münzen ohne Ziffer, Kosmo, Hand, Beutel und rote Münze sind Bilder, kein Rechenausdruck; in jeder Phase sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; komplett offline',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = leihWerteJeStufe[0];
      final lauf = await appMitZinsinsel(tester, waechter, stufe.alter);
      const wo = 'Leihen, 7 Jahre';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

      // 0. Die Kachel auf der Zinsinsel: offen (kein Schloss, nicht
      //    abgedunkelt, noch kein Häkchen), mit einem eigenen Bild; nur
      //    „Erst sparen oder gleich leihen“ trägt weiter das Schloss.
      expect(
        lauf.leihGesperrt('leihen'),
        isFalse,
        reason: '$wo: „Leihen kostet etwas“ trägt kein Schloss – offen.',
      );
      expect(
        lauf.leihAbdunklung('leihen'),
        1.0,
        reason: '$wo: „Leihen kostet etwas“ ist nicht abgedunkelt – ohne Lesen erkennbar spielbar.',
      );
      expect(
        lauf.hakenDerKachel('leihen'),
        isFalse,
        reason: '$wo: „Leihen kostet etwas“ ist noch nicht geschafft.',
      );
      expect(
        lauf.leihKachelBilder('leihen'),
        {leihHandName},
        reason: '$wo: Die Kachel „Leihen kostet etwas“ zeigt die Hand mit dem Geld.',
      );
      expect(
        lauf.leihKachelBilder('leihen').intersection(
          lauf.leihKachelBilder('baeumchenBank').union(lauf.leihKachelBilder('sparenOderLeihen')),
        ),
        isEmpty,
        reason: '$wo: Das Bild der Leihen-Kachel kommt nur auf ihr vor – ohne Lesen eindeutig.',
      );
      expect(
        lauf.leihKachelZeichen('leihen'),
        isNot(lauf.leihKachelZeichen('sparenOderLeihen')),
        reason: '$wo: „Leihen kostet etwas“ und „Erst sparen oder gleich leihen“ zeigen Verschiedenes.',
      );
      expect(
        lauf.leihGesperrt('sparenOderLeihen'),
        isTrue,
        reason: '$wo: „Erst sparen oder gleich leihen“ trägt weiter das Schloss (AP15).',
      );
      expect(
        lauf.leihAbdunklung('sparenOderLeihen'),
        lessThan(1.0),
        reason: '$wo: „Erst sparen oder gleich leihen“ ist abgedunkelt – gesperrt.',
      );
      lauf.pruefeLeihLayout('$wo (Zinsinsel)');
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap14-0-1-zinsinsel-leihen-offen');
      await lauf.leihOeffnen(wo: wo);

      // 1. Intro: Kosmo erklärt, fünf Stücke auf der Hand, sechs leere Fächer.
      lauf.pruefeLeihIntro(stufe, wo: wo);
      lauf.pruefeLeihOhneLesen(stufe: stufe, wo: '$wo (Intro)');
      lauf.pruefeLeihLayout('$wo (Intro)');
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap14-0-2-leihen-intro');
      // Im Intro lässt sich keine Münze antippen.
      final zuvorIntro = lauf.gesprochen.length;
      await tester.tap(find.byKey(const Key('leihen_angebot_muenze_0')), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(
        lauf.leihGelieheneBeimKind(),
        isEmpty,
        reason: '$wo: Vor „Los!“ wandert kein Stück zum Kind.',
      );
      expect(
        lauf.gesprochen.length,
        zuvorIntro,
        reason: '$wo: Vor „Los!“ sagt Kosmo nichts Neues.',
      );

      // 2. „Los!“ → „Geld nehmen“.
      await lauf.leihLosTippen(wo: wo);
      lauf.pruefeLeihOhneLesen(stufe: stufe, wo: '$wo (nach Los)');
      lauf.pruefeLeihLayout('$wo (nach Los)');

      // 3. Geld nehmen: fünf tippbare Stücke, rote Münze tippbar, „Fertig“ gedämpft.
      await lauf.leihGeldNehmen(stufe, wo: wo);
      lauf.pruefeLeihOhneLesen(stufe: stufe, wo: '$wo (Geld genommen)');
      lauf.pruefeLeihLayout('$wo (Geld genommen)');
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap14-0-3-leihen-geld-genommen');

      // 4. Vier Stücke zurück: Kosmo zählt mit, „Fertig“ bleibt gedämpft.
      for (var nr = 1; nr < leihStueckZahl; nr++) {
        await lauf.leihStueckZurueck(stufe, nr: nr, wo: '$wo (Stück $nr)');
      }
      lauf.pruefeLeihOhneLesen(stufe: stufe, wo: '$wo (vier Stücke)');
      lauf.pruefeLeihLayout('$wo (vier Stücke)');
      // Das fünfte Stück: Häkchen, „Fertig“ aktiv.
      await lauf.leihStueckZurueck(stufe, nr: leihStueckZahl, wo: '$wo (Stück $leihStueckZahl)');
      lauf.pruefeLeihOhneLesen(stufe: stufe, wo: '$wo (fünf Stücke zurück)');
      lauf.pruefeLeihLayout('$wo (fünf Stücke zurück)');
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap14-0-4-leihen-fuenf-stuecke-zurueck');

      // 5. „Fertig“ ohne die rote Münze: Wackler, Kosmo erklärt, kein Erfolg.
      await lauf.leihFertigOhneRote(wo: wo);
      lauf.pruefeLeihOhneLesen(stufe: stufe, wo: '$wo (Fertig ohne rote Münze)');
      lauf.pruefeLeihLayout('$wo (Fertig ohne rote Münze)');
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap14-0-5-leihen-fertig-ohne-rote-muenze');

      // 6. Die rote Münze → Belohnung mit 2 Sternen (ein Fehlversuch).
      final indexVorRote = lauf.gesprochen.length;
      await lauf.leihRoteZurueck(wo: wo);
      await lauf.pruefeLeihBelohnung(stufe, sterne: 2, wo: wo);
      expect(
        lauf.gesprochen.skip(indexVorRote).toList(),
        [KosmoTexte.leihenFertig(500, 600, 100)],
        reason: '$wo: Zur roten Münze sagt Kosmo nur den Satz der Belohnung – ungestört.',
      );
      expect(
        lauf.hauptdateiLesen()!['sterne'],
        hudSterneDavor + 2,
        reason: '$wo: Die Datei zählt die 2 Sterne des ersten Durchlaufs.',
      );
      lauf.pruefeLeihOhneLesen(stufe: stufe, wo: '$wo (Belohnung)');
      lauf.pruefeLeihLayout('$wo (Belohnung)', bereich: find.byKey(const Key('belohnung')));
      await lauf.fotografieren('ap14-0-6-leihen-belohnung-zwei-sterne');

      // 7. „Nochmal“: frische Runde; die zweite Runde ohne Fehler → 3 Sterne.
      await lauf.leihBelohnungNochmal(stufe, wo: wo);
      lauf.pruefeLeihOhneLesen(stufe: stufe, wo: '$wo (nach Nochmal)');
      lauf.pruefeLeihLayout('$wo (nach Nochmal)');
      await rundeOhneFehler(lauf, stufe, '$wo (zweite Runde)');
      await lauf.pruefeLeihBelohnung(stufe, sterne: 3, wo: '$wo (zweite Runde)');
      expect(
        lauf.hauptdateiLesen()!['sterne'],
        hudSterneDavor + 5,
        reason: '$wo: Die Datei zählt 2 + 3 Sterne – die bessere Sternzahl bleibt am Ort.',
      );
      lauf.pruefeLeihLayout('$wo (Belohnung, zweite Runde)', bereich: find.byKey(const Key('belohnung')));

      // 8. „Weiter“ → Zinsinsel: Häkchen und 3 Sterne, HUD zählt, Datei;
      //    „Erst sparen oder gleich leihen“ weiter gesperrt, Herzstern gesperrt.
      await lauf.leihWeiterZurKachel(
        sterne: 3,
        hudSterneDavor: hudSterneDavor,
        weitereSterne: 2,
        wo: wo,
      );
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap14-0-8-zinsinsel-leihen-haken');

      // 9. Neustart: Der Fortschritt bleibt.
      await lauf.appOeffnen();
      expect(
        lauf.schlossAn(6),
        findsNothing,
        reason: '$wo: Nach dem Neustart ist die Zinsinsel frei.',
      );
      await lauf.zinsinselBetreten(wo: '$wo (Neustart)');
      expect(
        lauf.hakenDerKachel('leihen'),
        isTrue,
        reason: '$wo: Nach dem Neustart trägt die Kachel das Häkchen.',
      );
      expect(
        lauf.sterneDerKachel('leihen'),
        3,
        reason: '$wo: Nach dem Neustart zeigt die Kachel 3 Sterne.',
      );
      expect(
        lauf.hudSterne(),
        hudSterneDavor + 5,
        reason: '$wo: Nach dem Neustart zählt das HUD 5 Sterne.',
      );
      expect(
        lauf.dateiLeihen(),
        {'geschafft': true, 'sterne': 3},
        reason: '$wo: Nach dem Neustart hält die Datei den Ort mit 3 Sternen.',
      );
      lauf.pruefeLeihLayout('$wo (Zinsinsel nach dem Neustart)');
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // -------------------------------------------------------------------------
  // AK2/AK3: Die Beträge je Altersstufe (Tabelle 1, Spalten 1–3) – mit 7, 9
  //          und 10 Jahren denselben Durchlauf ohne Fehler bis zur Belohnung:
  //          5 / 5 / 10 € als fünf gleich große Stücke (1-€-Stücke bis
  //          9 Jahre, 2-€-Stücke mit 10 Jahren) auf Kosmos Hand, beim Kind und
  //          in der Rückgabe; die rote Münze dazu; Kosmo nennt die Beträge in
  //          Worten (6 / 6 / 12 € zurück, 1 / 1 / 2 € Kosten); Ziffern erst ab
  //          10 Jahren (40 sp); in jeder Phase sind alle Touch-Ziele ≥ 48 dp,
  //          treffbar und nichts überlappt.
  // -------------------------------------------------------------------------

  for (final stufe in leihWerteJeStufe) {
    final stueckeText = stufe.stueckCent == 100 ? 'fünf 1-€-Stücken' : 'fünf 2-€-Stücken';
    testWidgets(
      'AK2/AK3: Kind (${stufe.alter} Jahre) auf dem Fire HD 10 öffnet „Leihen kostet etwas“: Kosmo erklärt, auf seiner Hand liegen ${MuenzReihe.kurz(stufe.geliehenCent)} als $stueckeText (Tabelle 1: geliehener Betrag)${stufe.mitZiffer ? ' mit der 40-sp-Ziffer „${MuenzReihe.kurz(stufe.geliehenCent)}“, die Rückgabe auf „0 €“ und die Ziffer „${MuenzReihe.kurz(leihKostenCent(stufe))}“ an der roten Münze' : ' ohne jede Ziffer'}; nach „Los!“ und „Geld nehmen“ liegen dieselben fünf Stücke beim Kind, Kosmo sagt „${KosmoTexte.leihenGeliehen(stufe.geliehenCent)}“; das Kind legt alle fünf der Reihe nach zurück (je Fach ein Stück, Kosmo zählt mit)${stufe.mitZiffer ? ', die Rückgabe-Ziffer zählt auf „${MuenzReihe.kurz(stufe.geliehenCent)}“' : ''}; die rote Münze aus dem eigenen Beutel → Belohnung „Alles zurückgegeben!“ mit 3 Sternen, Kosmo sagt „${KosmoTexte.leihenFertig(stufe.geliehenCent, stufe.zurueckCent, leihKostenCent(stufe))}“${stufe.mitZiffer ? ', die Rückgabe-Ziffer steht auf „${MuenzReihe.kurz(stufe.zurueckCent)}“ (Tabelle 1: zurückzugebender Betrag)' : ''}; „Weiter“ → Zinsinsel: Kachel mit Häkchen und 3 Sternen, das HUD zählt, die Datei hält den Ort, „Erst sparen oder gleich leihen“ und der Herzstern bleiben gesperrt; keine Tastatur, jeder Knopf trägt ein Bild, kein Rechenausdruck; in jeder Phase (Intro, Nehmen, Stücke, Belohnung, Zinsinsel danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; komplett offline',
      (tester) async {
        final waechter = LayoutWaechter();
        final lauf = await leihenFuerKind(tester, waechter, stufe.alter);
        final wo = 'Leihen, ${stufe.alter} Jahre';
        final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

        // 1. Intro mit den Werten der Stufe.
        lauf.pruefeLeihIntro(stufe, wo: wo);
        lauf.pruefeLeihOhneLesen(stufe: stufe, wo: '$wo (Intro)');
        lauf.pruefeLeihLayout('$wo (Intro)');

        // 2. Nehmen und die fünf Stücke zurück.
        await lauf.leihLosTippen(wo: wo);
        lauf.pruefeLeihLayout('$wo (nach Los)');
        await lauf.leihGeldNehmen(stufe, wo: wo);
        lauf.pruefeLeihOhneLesen(stufe: stufe, wo: '$wo (Geld genommen)');
        lauf.pruefeLeihLayout('$wo (Geld genommen)');
        for (var nr = 1; nr <= leihStueckZahl; nr++) {
          await lauf.leihStueckZurueck(stufe, nr: nr, wo: '$wo (Stück $nr)');
          if (nr == 1 || nr == leihStueckZahl) {
            lauf.pruefeLeihLayout('$wo (Stück $nr)');
          }
        }
        lauf.pruefeLeihOhneLesen(stufe: stufe, wo: '$wo (fünf Stücke zurück)');
        if (stufe.mitZiffer) {
          // Die Ziffern ab Stufe 3 in 40 sp, die Stücke in voller Größe.
          expect(
            lauf.leihZifferGroesse('leihen_rueckgabe_ziffer'),
            40,
            reason: '$wo: Die Rückgabe-Ziffer steht in 40 sp (Entwurf: Zahlen 40–56 sp).',
          );
          expect(
            lauf.leihZifferGroesse('leihen_rote_ziffer'),
            40,
            reason: '$wo: Die Ziffer an der roten Münze steht in 40 sp.',
          );
          expect(
            lauf.leihZiffer('leihen_rote_ziffer'),
            MuenzReihe.kurz(leihKostenCent(stufe)),
            reason: '$wo: Die Ziffer an der roten Münze nennt den Preis des Leihens (Tabelle 1: ${MuenzReihe.kurz(leihKostenCent(stufe))}).',
          );
          await lauf.bilderAufloesen();
          await lauf.fotografieren('ap14-0-7-leihen-stufe-10-ziffern');
        }

        // 3. Die rote Münze → Belohnung mit 3 Sternen; Kosmo nennt die Beträge.
        await lauf.leihRoteZurueck(wo: wo);
        await lauf.pruefeLeihBelohnung(stufe, sterne: 3, wo: wo);
        lauf.pruefeLeihOhneLesen(stufe: stufe, wo: '$wo (Belohnung)');
        lauf.pruefeLeihLayout('$wo (Belohnung)', bereich: find.byKey(const Key('belohnung')));
        expect(
          lauf.hauptdateiLesen()!['sterne'],
          hudSterneDavor + 3,
          reason: '$wo: Die Datei zählt die 3 Sterne.',
        );

        // 4. „Weiter“ → Zinsinsel mit Häkchen und Sternen.
        await lauf.leihWeiterZurKachel(sterne: 3, hudSterneDavor: hudSterneDavor, wo: wo);
        waechter.pruefen();
        expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      },
    );
  }

  // -------------------------------------------------------------------------
  // AK3: Auf dem Lenovo Tab M10 Plus (1920×1200 dp) derselbe Ablauf – in
  //      jeder Phase sind alle Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK3: Kind (7 Jahre) auf dem Lenovo Tab M10 Plus (1920×1200 dp) in „Leihen kostet etwas“: Intro mit fünf 1-€-Stücken auf Kosmos Hand, sechs leeren Fächern und der gedämpften roten Münze im Beutel; nach „Los!“ und „Geld nehmen“ fünf tippbare Stücke beim Kind, rote Münze tippbar, „Fertig“ gedämpft; fünf Stücke zurück („Fertig“ aktiv), „Fertig“ ohne die rote Münze (Wackler, Kosmo erklärt), die rote Münze → Belohnung „Alles zurückgegeben!“ mit 2 Sternen; „Weiter“ → Zinsinsel mit Häkchen und Sternen; in jeder Phase (Intro, Nehmen, Stücke, Fehlversuch, Belohnung, Zinsinsel danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; Kosmos Sätze passen vollständig in die Blase; keine Tastatur, jeder Knopf trägt ein Bild, kein Rechenausdruck; komplett offline',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = leihWerteJeStufe[0];
      final lauf = await leihenFuerKind(
        tester,
        waechter,
        stufe.alter,
        physisch: Ap5Lauf.tabletGrossQuer,
        dpr: 1,
      );
      const wo = 'Leihen, 7 Jahre, Lenovo';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;
      expect(
        lauf.bildschirm,
        Ap5Lauf.tabletGrossQuer,
        reason: '$wo: Der Ablauf läuft auf 1920×1200 dp.',
      );
      lauf.pruefeLeihLayout('$wo (Zinsinsel)');

      lauf.pruefeLeihIntro(stufe, wo: wo);
      lauf.pruefeLeihOhneLesen(stufe: stufe, wo: '$wo (Intro)');
      lauf.pruefeLeihLayout('$wo (Intro)');
      await lauf.leihLosTippen(wo: wo);
      lauf.pruefeLeihLayout('$wo (nach Los)');
      await lauf.leihGeldNehmen(stufe, wo: wo);
      lauf.pruefeLeihLayout('$wo (Geld genommen)');
      for (var nr = 1; nr <= leihStueckZahl; nr++) {
        await lauf.leihStueckZurueck(stufe, nr: nr, wo: '$wo (Stück $nr)');
        lauf.pruefeLeihLayout('$wo (Stück $nr)');
      }
      await lauf.leihFertigOhneRote(wo: wo);
      lauf.pruefeLeihLayout('$wo (Fertig ohne rote Münze)');
      await lauf.leihRoteZurueck(wo: wo);
      await lauf.pruefeLeihBelohnung(stufe, sterne: 2, wo: wo);
      lauf.pruefeLeihOhneLesen(stufe: stufe, wo: '$wo (Belohnung)');
      lauf.pruefeLeihLayout('$wo (Belohnung)', bereich: find.byKey(const Key('belohnung')));
      await lauf.leihWeiterZurKachel(sterne: 2, hudSterneDavor: hudSterneDavor, wo: wo);
      lauf.pruefeLeihLayout('$wo (Zinsinsel nach dem Spiel)');
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );
}
