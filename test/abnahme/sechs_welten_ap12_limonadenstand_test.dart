import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/rakete/raketenteil.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/companion.dart' show KosmoTexte;
import 'package:muenzrakete/ui/widgets/konfetti_regen.dart';
import 'package:muenzrakete/ui/widgets/muenz_reihe.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/bild_pixels.dart' show Bild;
import 'ui_kit.dart' show LayoutWaechter;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap10_kit.dart'
    show SechsWeltenAp10Schritte, fleissSternOrte;
import 'sechs_welten_ap12_kit.dart';
import 'welten_ap5_kit.dart';
import 'welten_ap6_kit.dart';

/// Abnahme AP12 (Issue „Sechs neue Welten mit 18 Minispielen“) –
/// Limonadenstand: die Akzeptanzkriterien des Pakets.
///
/// - AK1: „Im Limonadenstand kauft das Kind ein, legt einen Preis fest und
///   verkauft; Gewinn oder Verlust sind ohne Lesen erkennbar.“
/// - AK2: „Beträge richten sich nach der Altersstufe (Tabelle 1).“
/// - AK3: „Die in diesem Paket neuen Bildschirme haben Touch-Ziele ≥ 48 dp
///   und keine Überlappungen.“
/// - AK4: „Sind alle drei Orte des Fleißsterns mindestens einmal geschafft,
///   zählt das für Sterne, Fortschrittsring, Raketenteil und Feier, und die
///   Zinsinsel wird freigeschaltet.“
///
/// Gespielt wie von einem Kind auf dem Fire HD 10 quer (1280×800 dp) – ein
/// Ablauf auf dem Lenovo Tab M10 Plus (1920×1200 dp) – mit der echten App und
/// der echten Datei-Persistenz in einem echten Temporärverzeichnis als
/// „Gerätespeicher“. Gelesen wird nur, was auf dem Bildschirm steht: die
/// Limonadenstand-Kachel ohne Schloss, Kosmos Sätze über die Sprachausgabe,
/// der Geldbeutel und die Kasse als Münz-Reihen, die gekauften Krüge und der
/// Becher-Vorrat als Bilder, der Becherpreis als Münzen, die Kunden mit ihrem
/// Geld und ihren Ausgängen (Haken, rotes X, leerer Becher), die
/// Ergebnis-Karte (grüner Pfeil, Waage, roter Pfeil mit Münz-Reihen) und das
/// Abzeichen der Belohnung. Die Werte kommen aus Tabelle 1 der Spezifikation
/// ([limoWerteJeStufe]): 5 / 8 / 10 € Start, Krug 1 / 2 / 2 €, Becher 1–2 € /
/// 1–3 € / 0,50–3 €, 4 / 5 / 6 Kunden.
///
/// Tabelle 1 nennt vier Stufen, die App hat drei Altersstufen (6–7, 8–9,
/// 10 Jahre): Geprüft werden die Spalten 1–3 auf diese Stufen – die vierte
/// Spalte hat in der App keine Entsprechung (wie in AP1 bis AP11).
///
/// Die Schlange der Kunden zieht der Screen aus dem Zufall; weil schon im
/// Intro jeder Kunde mit seinem Geld sichtbar ist, lesen die Tests das Geld
/// vom Bildschirm und wählen Krüge und Preis so, dass der Ausgang sicher
/// ist: Bei 7 Jahren kaufen zum Preis von 1 € alle vier Kunden (jeder hat 1 €
/// oder 2 €) – mit fünf Krügen (5 €) werden 4 € eingenommen (Verlust), mit
/// einem Krug (1 €) 4 € (Gewinn), mit vier Krügen (4 €) 4 € (Gleichstand).
/// Bei 9 Jahren kauft zum Preis von 1 € jeder der fünf Kunden, ein Krug füllt
/// vier Becher (Gewinn 2 €); bei 10 Jahren zum Preis von 50 ct jeder der sechs
/// Kunden (Gleichstand, 2 €), mit der halben Münze als Preis.
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium. Namen „ap12-0-1-…“ bis „ap12-0-8-…“ – das
/// „0“ stellt sie in der Sichtprüfung vor Bilder früherer Issues desselben
/// Paket-Kürzels („ap12-…“), damit die neuen Limonadenstand-Screens sichtbar
/// sind.
void main() {
  autoUpdateGoldenFiles = true;

  /// Öffnet die App mit erster Welt, Wunschmond, Brauchwas und
  /// Schnäppchen-Stern geschafft (der Fleißstern ist freigeschaltet) – ein
  /// Kind von [alter] Jahren vor dem Spiel, auf dem Tablet [physisch] bei
  /// [dpr] (Standard Fire HD 10 quer).
  Future<Ap5Lauf> appMitFleissstern(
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
        ],
        alter: alter,
      ),
    );
    await lauf.bestandskindOeffnen(alter);
    return lauf;
  }

  /// Öffnet die App, betritt den Fleißstern und öffnet den Limonadenstand –
  /// ein Kind von [alter] Jahren vor dem Intro.
  Future<Ap5Lauf> limoFuerKind(
    WidgetTester tester,
    LayoutWaechter waechter,
    int alter, {
    Size physisch = Ap5Lauf.fireHd10Quer,
    double dpr = 1.5,
  }) async {
    final lauf = await appMitFleissstern(
      tester,
      waechter,
      alter,
      physisch: physisch,
      dpr: dpr,
    );
    await lauf.fleissSternBetreten(wo: 'Limonadenstand öffnen ($alter Jahre)');
    await lauf.limoOeffnen(wo: 'Limonadenstand öffnen ($alter Jahre)');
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

  /// Das Geld der ganzen Schlange, wie es auf dem Bildschirm steht (Cent).
  List<int> schlangenGeld(Ap5Lauf lauf) =>
      [for (var i = 0; i < lauf.limoKunden(); i++) lauf.limoKundeGeld(i)];

  /// Bedient alle Kunden der Reihe nach: Jeder mit mindestens [preisCent]
  /// kauft, solange Becher voll sind; danach geht jeder ohne (leerer
  /// Becher). Zählt die Einnahmen mit. Liefert den letzten Ausgang.
  Future<LimoAusgang> alleBedienen(
    Ap5Lauf lauf,
    LimoStufeWerte stufe, {
    required int kruege,
    required int preisCent,
    required String wo,
  }) async {
    var einnahmen = 0;
    var becher = kruege * 4;
    LimoAusgang? letzter;
    for (var i = 0; i < stufe.kunden; i++) {
      final kauft = becher > 0 && lauf.limoKundeGeld(i) >= preisCent;
      if (kauft) {
        einnahmen += preisCent;
        becher--;
      }
      letzter = kauft
          ? LimoAusgang.kauft
          : (lauf.limoKundeGeld(i) >= preisCent
                ? LimoAusgang.ausverkauft
                : LimoAusgang.zuTeuer);
      await lauf.limoKundeBedienen(
        i,
        ausgang: letzter,
        einnahmenDanach: einnahmen,
        preisCent: preisCent,
        letzter: i == stufe.kunden - 1,
        wo: '$wo, Kunde ${i + 1}',
      );
      if (i < stufe.kunden - 1) {
        lauf.pruefeLimoLayout('$wo (nach Kunde ${i + 1})');
      }
    }
    return letzter!;
  }

  /// Die Farbe des Fortschrittsrings [ring] an 24 Stellen rund um den Ring –
  /// auf der Mittellinie des 8 dp breiten Rings, wie das Kind sie sieht (wie
  /// in [Ap6Schritte.ringFarbe]).
  List<Rgba> ringStellen(Ap5Lauf lauf, Finder ring, Bild bild) {
    final rechteck = lauf.tester.getRect(ring);
    final mitte = rechteck.center;
    final radius = rechteck.longestSide / 2;
    final werte = <Rgba>[];
    for (var winkel = 0; winkel < 360; winkel += 15) {
      final bogen = winkel * math.pi / 180;
      final stelle = mitte + Offset(math.cos(bogen), math.sin(bogen)) * radius;
      final wert = bild.an(stelle);
      if (wert.a >= 0) werte.add(wert);
    }
    expect(
      werte,
      hasLength(24),
      reason: 'Der Ring liegt vollständig im Bild ($rechteck).',
    );
    return werte;
  }

  /// Der Text des Text-Widgets mit dem Schlüssel [schluessel].
  String text(WidgetTester tester, String schluessel) =>
      tester.widget<Text>(find.byKey(Key(schluessel))).data!;

  // -------------------------------------------------------------------------
  // AK1/AK3: Der ganze Ablauf – mit 7 Jahren (Tabelle 1, Stufe 1) den
  //          Limonadenstand spielen: Kachel offen, Kosmo erklärt, nach
  //          „Los!“ fünf Krüge kaufen (das Startkapital ist aufgebraucht),
  //          Preis festlegen (alle Kunden leuchten), verkaufen: alle vier
  //          Kunden kaufen → 4 € in der Kasse, 5 € am Krug → Verlust (roter
  //          Pfeil), Kosmo sagt es ohne Vorwurf, „Nochmal“ mit derselben
  //          Schlange; ein Krug → Gewinn (grüner Pfeil, Belohnung), „Nochmal“
  //          in der Feier, vier Krüge → Gleichstand (Waage); „Weiter“ zum
  //          Fleißstern, Neustart; ohne Lesen; Touch-Ziele und Layout in
  //          jeder Phase.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK1/AK3: Kind (7 Jahre) mit geschafftem Schnäppchen-Stern öffnet die App auf dem Fire HD 10: Auf dem Fleißstern (Kosmo stellt ihn vor) sind alle drei Orte offen (kein Schloss, nichts abgedunkelt – Jobs, Fleiß-Uhr, Limonadenstand); ein Tipp auf die Limonadenstand-Kachel öffnet das Spiel: Kosmo erklärt per Sprachausgabe („Dein eigener Stand! …“), der Geldbeutel zeigt 4 € als vier zählbare 1-€-Stücke (5 € Startkapital minus der erste Krug), die Kasse ist leer, der Krug kostet 1 €, ein Krug und vier volle Becher, vier Kunden mit verschiedenen Bildern und ihrem Geld (1 € oder 2 €) warten schon sichtbar, drei Schritte im Fortschritt, „Los!“; nach „Los!“ sagt Kosmo vom Krügekauf: viermal Plus → fünf Krüge, zwanzig Becher, der Beutel leer, Plus gesperrt; „Preis festlegen“: der Becher zeigt 1 €, alle vier Kunden leuchten, Plus → 2 € (nur die Kunden mit 2 € leuchten, Kosmo nennt den Preis und die Zahl), Plus gesperrt, Minus → 1 €, Minus gesperrt; „Verkaufen!“: der erste Kunde ist allein antippbar (Tipphand); vier Kunden der Reihe nach – jeder kauft (Haken über ihm, 1 € mehr in der Kasse, ein Becher weniger), Kosmo nennt die Kasse; nach dem vierten die Ergebnis-Karte: roter Pfeil, 5 € am Krug, 4 € in der Kasse, 1 € Verlust als Münzen – ohne Lesen erkennbar; Kosmo sagt den Verlust ohne Vorwurf (gesprochen wie in der Blase), „Nochmal“ mit Symbol, keine Belohnung; „Nochmal“ → „Los!“, ein Krug, 4 € im Beutel, Kasse leer, dieselben vier Kunden mit demselben Geld; die zweite Runde mit einem Krug zum Preis von 1 € → vier Kunden kaufen → Ergebnis-Karte mit grünem Pfeil, 1 € am Krug, 4 € in der Kasse, 3 € Gewinn, Belohnung „Gewinn gemacht!“ mit 3 Sternen und dem grünen Pfeil mit 3 € als Abzeichen, Kosmo jubelt über den Gewinn; „Nochmal“ in der Feier → „Los!“, neue Schlange; die dritte Runde mit vier Krügen → 4 € in der Kasse, 4 € am Krug: Waage, Belohnung „Gleichstand!“ mit 2 Sternen, Kosmo sagt „Gleich viel!“; „Weiter“ führt zum Fleißstern: Die Limonadenstand-Kachel trägt Häkchen und 3 Sterne, das HUD zählt 5 Sterne, der Fortschritt steht in der Datei und überlebt einen Neustart (Kachel mit Häkchen und 3 Sternen, Kosmo stellt den Fleißstern wieder vor, die Zinsinsel gesperrt); keine Tastatur, jeder Knopf trägt ein Bild, alle Beträge sind Münzen, Krüge, Becher, Kunden und das Ergebnis sind Bilder, nirgends ein Rechenausdruck; in jeder Phase sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; komplett offline',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = limoWerteJeStufe[0];
      final lauf = await appMitFleissstern(tester, waechter, stufe.alter);
      const wo = 'Limonadenstand, 7 Jahre';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

      // 1. Übersicht: Der Fleißstern ist frei, die Zinsinsel und der
      //    Herzstern gesperrt.
      expect(
        lauf.schlossAn(5),
        findsNothing,
        reason: '$wo: Der Fleißstern trägt kein Schloss – freigeschaltet.',
      );

      // 2. Betreten: Kosmo stellt den Fleißstern vor.
      final satz = await lauf.fleissSternBetreten(wo: wo);
      expect(
        satz,
        KosmoTexte.weltIntroFleissStern,
        reason: '$wo: Kosmo sagt die Vorstellung des Fleißsterns.',
      );
      expect(
        lauf.sprache.hatGesprochen(satz),
        isTrue,
        reason: '$wo: Die Vorstellung ist an die Sprachausgabe gegangen.',
      );

      // 3. Die drei Kacheln: paarweise verschiedene Bilder, jedes ein
      //    Touch-Ziel ≥ 48 dp, vollständig auf dem Bildschirm; alle drei
      //    offen – kein Schloss, nichts abgedunkelt (kein Ort des Fleißsterns
      //    ist seit AP12 gesperrt).
      await lauf.bilderAufloesen();
      final bildschirm = Offset.zero & lauf.bildschirm;
      final bilderJeOrt = <String, Set<String>>{};
      for (final ort in fleissSternOrte) {
        final kachel = lauf.ortKachel(ort);
        final rect = tester.getRect(kachel);
        expect(
          rect.width >= 48 && rect.height >= 48,
          isTrue,
          reason: '$wo: Die Kachel „$ort“ ist ein Touch-Ziel ≥ 48 dp ($rect).',
        );
        expect(
          bildschirm.contains(rect.topLeft) && bildschirm.contains(rect.bottomRight),
          isTrue,
          reason: '$wo: Die Kachel „$ort“ liegt vollständig auf dem Bildschirm.',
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
              '$wo: Die Kachel „$ort“ trägt ein Bild – der Ort ist ohne Lesen zu '
              'erkennen.',
        );
        bilderJeOrt[ort] = pfade;
        expect(
          gesperrt(lauf, ort),
          isFalse,
          reason: '$wo: „$ort“ trägt kein Schloss – offen.',
        );
        expect(
          abdunklung(lauf, ort),
          1.0,
          reason: '$wo: „$ort“ ist nicht abgedunkelt – ohne Lesen erkennbar, dass es spielbar ist.',
        );
      }
      for (final a in fleissSternOrte) {
        for (final b in fleissSternOrte) {
          if (a == b) continue;
          expect(
            bilderJeOrt[a]!.intersection(bilderJeOrt[b]!),
            isEmpty,
            reason:
                '$wo: „$a“ und „$b“ zeigen verschiedene Bilder – die drei Orte '
                'sind ohne Lesen unterscheidbar.',
          );
        }
      }
      lauf.pruefeLimoLayout('$wo (Fleißstern)');
      await lauf.fotografieren('ap12-0-1-fleissstern-limonadenstand-offen');

      // 4. Der Limonadenstand öffnet sich; Zurück-Pfeil, erneut öffnen.
      await lauf.limoOeffnen(wo: wo);
      await lauf.tippen('spiel_zurueck_button');
      expect(
        find.text('Fleißstern'),
        findsOneWidget,
        reason: '$wo: Nach dem Spiel steht das Kind weiter auf dem Fleißstern.',
      );
      expect(
        find.byKey(const Key('ort_screen_limonadenstand')),
        findsNothing,
        reason: '$wo: Kein Spiel ist mehr offen.',
      );
      await lauf.limoOeffnen(wo: '$wo (erneut öffnen)');

      // 5. Intro: Kosmo erklärt, Beutel 5 €, Kasse leer, Krug 1 €, vier
      //    Becher, vier Kunden mit Geld, „Los!“.
      final intro = lauf.pruefeLimoIntro(stufe, wo: wo);
      expect(
        intro,
        KosmoTexte.limonadeAnleitung,
        reason: '$wo: Kosmo erklärt den Limonadenstand.',
      );
      lauf.pruefeLimoOhneLesen(stufe: stufe, wo: '$wo (Intro)');
      lauf.pruefeLimoLayout('$wo (Intro)');
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap12-0-2-limonadenstand-intro');

      // Im Intro lässt sich noch kein Kunde und kein Knopf antippen.
      final zuvorIntro = lauf.gesprochen.length;
      await tester.tap(find.byKey(const Key('limo_kunde_0')), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(lauf.limoKundeAusgang(0), isNull, reason: '$wo: Vor „Los!“ wird kein Kunde bedient.');
      expect(lauf.gesprochen.length, zuvorIntro, reason: '$wo: Kosmo sagt vor „Los!“ nichts Neues.');

      // 6. „Los!“: Kosmo erklärt den Krügekauf; viermal Plus → fünf Krüge,
      //    zwanzig Becher, der Beutel leer, Plus gesperrt.
      final satzLos = await lauf.limoLosTippen(wo: wo);
      expect(satzLos, KosmoTexte.limonadeEinkaufen, reason: '$wo: Kosmo ruft zum Krügekauf.');
      lauf.pruefeLimoLayout('$wo (nach Los)');
      for (var n = 2; n <= 5; n++) {
        await lauf.limoKrugPlus(stufe: stufe, wo: '$wo (Krug $n)');
      }
      lauf.pruefeLimoKrugGrenze(maxKruege: 5, wo: '$wo (fünf Krüge)');
      expect(lauf.limoKundeGeld(0), greaterThanOrEqualTo(100), reason: '$wo: Die Schlange wartet weiter sichtbar mit ihrem Geld.');
      lauf.pruefeLimoReihe(find.byKey(const Key('limo_restgeld')), stufe, 0, wo: '$wo (Beutel leer)');
      lauf.pruefeLimoOhneLesen(stufe: stufe, wo: '$wo (Einkaufen)');
      lauf.pruefeLimoLayout('$wo (Einkaufen, fünf Krüge)');
      await lauf.fotografieren('ap12-0-3-limonadenstand-einkaufen-fuenf-kruege');

      // 7. „Preis festlegen“: 1 €, alle vier leuchten; Plus → 2 € (nur die
      //    mit 2 €), Plus gesperrt; Minus → 1 €, Minus gesperrt.
      final satzPreis = await lauf.limoWeiterPreis(stufe, wo: wo);
      expect(satzPreis, KosmoTexte.limonadePreis, reason: '$wo: Kosmo fragt nach dem Becherpreis.');
      lauf.pruefeLimoOhneLesen(stufe: stufe, wo: '$wo (Preis)');
      lauf.pruefeLimoLayout('$wo (Preis, 1 €)');
      await lauf.fotografieren('ap12-0-4-limonadenstand-preis-leuchtend');
      final zweiEuroKunden = schlangenGeld(lauf).where((g) => g >= 200).length;
      expect(zweiEuroKunden, inInclusiveRange(0, 4), reason: '$wo: Die Schlange hat 1-€- und 2-€-Geldbündel (Tabelle 1).');
      await lauf.limoPreisAendern(stufe: stufe, plus: true, wo: '$wo (Plus → 2 €)');
      expect(lauf.limoKnopfAktiv('limo_preis_plus'), isFalse, reason: '$wo: 2 € ist der höchste Preis – Plus gesperrt (Tabelle 1: Becher 1–2 €).');
      lauf.pruefeLimoLayout('$wo (Preis, 2 €)');
      await lauf.limoPreisAendern(stufe: stufe, plus: false, wo: '$wo (Minus → 1 €)');
      expect(lauf.limoKnopfAktiv('limo_preis_minus'), isFalse, reason: '$wo: 1 € ist der niedrigste Preis – Minus gesperrt.');

      // 8. „Verkaufen!“: vier Kunden der Reihe nach – jeder kauft; nach dem
      //    vierten der Verlust.
      final satzVerkauf = await lauf.limoWeiterVerkaufen(wo: wo);
      expect(satzVerkauf, KosmoTexte.limonadeVerkaufen, reason: '$wo: Kosmo ruft zum Bedienen auf.');
      lauf.pruefeLimoLayout('$wo (Verkaufen, Kunde 1 dran)');
      await lauf.limoKundeBedienen(
        0,
        ausgang: LimoAusgang.kauft,
        einnahmenDanach: 100,
        preisCent: 100,
        letzter: false,
        wo: '$wo, Kunde 1',
      );
      lauf.pruefeLimoOhneLesen(stufe: stufe, wo: '$wo (Verkauf)');
      lauf.pruefeLimoLayout('$wo (nach Kunde 1)');
      for (var i = 1; i < 4; i++) {
        await lauf.limoKundeBedienen(
          i,
          ausgang: LimoAusgang.kauft,
          einnahmenDanach: 100 * (i + 1),
          preisCent: 100,
          letzter: i == 3,
          wo: '$wo, Kunde ${i + 1}',
        );
        if (i < 3) lauf.pruefeLimoLayout('$wo (nach Kunde ${i + 1})');
      }
      expect(lauf.limoBecherVoll(), 16, reason: '$wo: Zwanzig Becher, vier verkauft – sechzehn voll.');
      expect(lauf.limoEinnahmen(), 400, reason: '$wo: Die Kasse hält 4 € (vier Becher zu 1 €).');
      lauf.pruefeLimoVerlust(stufe: stufe, ausgabenCent: 500, einnahmenCent: 400, wo: wo);
      lauf.pruefeLimoOhneLesen(stufe: stufe, wo: '$wo (Verlust)');
      lauf.pruefeLimoLayout('$wo (Verlust)');
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap12-0-5-limonadenstand-verlust-nochmal');
      expect(
        lauf.dateiLimo(),
        isNull,
        reason: '$wo: Ein Verlust schreibt keinen Fortschritt.',
      );

      // 9. „Nochmal“ → Intro mit derselben Schlange; die zweite Runde mit
      //    einem Krug → Gewinn.
      final geldDavor = schlangenGeld(lauf);
      await lauf.limoNochmalTippen(stufe: stufe, geldDavor: geldDavor, wo: wo);
      lauf.pruefeLimoIntro(stufe, wo: '$wo (nach Nochmal)');
      lauf.pruefeLimoLayout('$wo (nach Nochmal)');
      const wo2 = '$wo (zweite Runde)';
      await lauf.limoLosTippen(wo: wo2);
      await lauf.limoWeiterPreis(stufe, wo: wo2);
      await lauf.limoWeiterVerkaufen(wo: wo2);
      await alleBedienen(lauf, stufe, kruege: 1, preisCent: 100, wo: wo2);
      lauf.pruefeLimoErgebnis(stufe, bild: 'gewinn', ausgabenCent: 100, einnahmenCent: 400, betragCent: 300, wo: '$wo2 (Gewinn)');
      // Ohne Lesen: mehr Münzen in der Kasse als am Krug → Gewinn.
      expect(
        lauf.limoErgebnisEinnahmen(),
        greaterThan(lauf.limoErgebnisAusgaben()),
        reason: '$wo2: In der Kasse liegen mehr Münzen als am Krug – der Gewinn ist an den Münzen zu sehen.',
      );
      lauf.pruefeLimoBelohnung(
        titel: 'Gewinn gemacht!',
        sterne: 3,
        bild: 'gewinn',
        betragCent: 300,
        satz: KosmoTexte.limonadeGewinn(300),
        wo: wo2,
      );
      lauf.pruefeLimoOhneLesen(stufe: stufe, wo: '$wo2 (Belohnung)');
      lauf.pruefeLimoLayout('$wo2 (Belohnung)', bereich: find.byKey(const Key('belohnung')));
      await lauf.warteAufDatei(
        (d) => lauf.dateiLimo()?['geschafft'] == true && lauf.dateiLimo()?['sterne'] == 3,
        'Der geschaffte Limonadenstand (Gewinn, 3 Sterne)',
      );
      await lauf.bilderAufloesen();
      await lauf.fotografieren('ap12-0-6-limonadenstand-gewinn-belohnung');

      // 10. „Nochmal“ in der Feier → neue Runde mit neuer Schlange; die
      //     dritte Runde mit vier Krügen → Gleichstand.
      const wo3 = '$wo (dritte Runde)';
      await lauf.limoBelohnungNochmal(stufe: stufe, wo: wo3);
      lauf.pruefeLimoIntro(stufe, wo: '$wo3 (Intro)');
      lauf.pruefeLimoLayout('$wo3 (Intro)');
      await lauf.limoLosTippen(wo: wo3);
      for (var n = 2; n <= 4; n++) {
        await lauf.limoKrugPlus(stufe: stufe, wo: '$wo3 (Krug $n)');
      }
      expect(lauf.limoRestgeld(), 100, reason: '$wo3: Vier Krüge zu 1 € – 1 € bleibt im Beutel.');
      await lauf.limoWeiterPreis(stufe, wo: wo3);
      await lauf.limoWeiterVerkaufen(wo: wo3);
      await alleBedienen(lauf, stufe, kruege: 4, preisCent: 100, wo: wo3);
      lauf.pruefeLimoErgebnis(stufe, bild: 'gleichstand', ausgabenCent: 400, einnahmenCent: 400, betragCent: 0, wo: '$wo3 (Gleichstand)');
      lauf.pruefeLimoBelohnung(
        titel: 'Gleichstand!',
        sterne: 2,
        bild: 'gleichstand',
        betragCent: 0,
        satz: KosmoTexte.limonadeGleichstand,
        wo: wo3,
      );
      lauf.pruefeLimoOhneLesen(stufe: stufe, wo: '$wo3 (Belohnung)');
      lauf.pruefeLimoLayout('$wo3 (Belohnung)', bereich: find.byKey(const Key('belohnung')));

      // 11. „Weiter“ → Fleißstern: Häkchen und 3 Sterne (das beste Ergebnis),
      //     HUD zählt beide Erfolge, Datei; die Zinsinsel gesperrt.
      await lauf.limoWeiterZurKachel(
        sterne: 3,
        hudSterneDavor: hudSterneDavor,
        weitereSterne: 2,
        wo: wo3,
      );
      expect(
        lauf.hakenDerKachel('jobs'),
        isFalse,
        reason: '$wo3: „Jobs“ ist in diesem Ablauf nicht gespielt – kein Haken.',
      );
      expect(
        lauf.hakenDerKachel('fleissUhr'),
        isFalse,
        reason: '$wo3: „Fleiß-Uhr“ ist in diesem Ablauf nicht gespielt – kein Haken.',
      );

      // 12. Neustart: Der Fortschritt bleibt, die Kachel trägt Haken und
      //     Sterne weiter, Kosmo stellt den Fleißstern wieder vor. Vorher
      //     wartet das Testkind, bis die App beide Erfolge gesichert hat.
      await lauf.warteAufDatei(
        (d) => d['sterne'] == hudSterneDavor + 5,
        'Die Sterne beider Erfolge in der Datei auf dem Gerät',
      );
      await lauf.appOeffnen();
      expect(
        lauf.schlossAn(5),
        findsNothing,
        reason: 'Nach dem Neustart: Der Fleißstern ist frei.',
      );
      expect(
        lauf.schlossAn(6),
        findsOneWidget,
        reason: 'Nach dem Neustart: Die Zinsinsel bleibt gesperrt.',
      );
      expect(
        lauf.hudSterne(),
        hudSterneDavor + 5,
        reason: 'Nach dem Neustart: Das HUD zählt die Sterne beider Erfolge.',
      );
      await lauf.planetAntippen(5);
      expect(
        lauf.blasenText(),
        KosmoTexte.weltIntroFleissStern,
        reason: 'Nach dem Neustart: Kosmo stellt den Fleißstern wieder vor.',
      );
      expect(
        lauf.hakenDerKachel('limonadenstand'),
        isTrue,
        reason: 'Nach dem Neustart: Die Limonadenstand-Kachel trägt ihr Häkchen weiter.',
      );
      expect(
        lauf.sterneDerKachel('limonadenstand'),
        3,
        reason: 'Nach dem Neustart: Die Kachel zeigt weiter 3 Sterne (das beste Ergebnis).',
      );
      expect(
        lauf.dateiLimo(),
        {'geschafft': true, 'sterne': 3},
        reason: 'Nach dem Neustart: Der Fortschritt steht weiter in der Datei.',
      );
      lauf.pruefeLimoLayout('Nach dem Neustart (Fleißstern)');
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // -------------------------------------------------------------------------
  // AK2/AK3: Werte je Altersstufe – ein Kind von 7, 9 und 10 Jahren (die
  //          drei Altersstufen der App) spielt dieselbe Runde: Startkapital
  //          als Münzen (5 / 8 / 10 €), Krugpreis (1 / 2 / 2 €), Preisspanne
  //          am Plus/Minus (1–2 € / 1–3 € / 0,50–3 € in 50-ct-Schritten mit
  //          halber Münze), Kundenzahl (4 / 5 / 6), Kauf-Grenze am
  //          Startkapital; dann ein sicheres Ende (Gewinn / Gewinn /
  //          Gleichstand) – in jeder Phase sind alle Touch-Ziele ≥ 48 dp,
  //          treffbar und nichts überlappt; ab 10 Jahren jede Ziffer in
  //          40 sp (AppText.zahl), in den Reihen unverkleinert, in ihrer
  //          Karte, nichts überlappend (pruefeLimoZiffern im Kit).
  // -------------------------------------------------------------------------

  for (final stufe in limoWerteJeStufe) {
    final maxKruege = stufe.startCent ~/ stufe.krugCent;
    final plusSchritte = (stufe.preisMaxCent - stufe.preisMinCent) ~/ stufe.preisSchrittCent;
    // Der sichere Ausgang: ein Krug zum niedrigsten Preis – alle Kunden
    // kaufen, bis die vier Becher leer sind.
    final preisSicher = stufe.preisMinCent;
    final einnahmenSicher = 4 * preisSicher;
    final ausgabenSicher = stufe.krugCent;
    final gewinnSicher = einnahmenSicher - ausgabenSicher;
    final bildSicher = gewinnSicher > 0 ? 'gewinn' : 'gleichstand';
    final titelSicher = gewinnSicher > 0 ? 'Gewinn gemacht!' : 'Gleichstand!';
    final sterneSicher = gewinnSicher > 0 ? 3 : 2;
    final satzSicher = gewinnSicher > 0
        ? KosmoTexte.limonadeGewinn(gewinnSicher)
        : KosmoTexte.limonadeGleichstand;
    testWidgets(
      'AK2/AK3: Kind (${stufe.alter} Jahre) auf dem Fire HD 10 öffnet den Limonadenstand: Der Geldbeutel zeigt ${MuenzReihe.kurz(stufe.startCent - stufe.krugCent)} als ${stufe.einEuroStuecke ? 'zählbare 1-€-Stücke ohne Ziffer' : 'Münzen mit 40-sp-Ziffer daneben (AppText.zahl, unverkleinert)'} (Tabelle 1: ${MuenzReihe.kurz(stufe.startCent)} Startkapital minus der erste Krug zu ${MuenzReihe.kurz(stufe.krugCent)}), der Krug ${MuenzReihe.kurz(stufe.krugCent)} (Tabelle 1), ${stufe.kunden} Kunden (Tabelle 1); nach „Los!“ Plus am Krug bis ${maxKruege} Krüge – der Beutel leer, Plus gesperrt (Kauf-Grenze am Startkapital), Minus zurück auf einen; „Preis festlegen“: der niedrigste Preis ${MuenzReihe.kurz(stufe.preisMinCent)}${stufe.preisMinCent == 50 ? ' als halbe Münze' : ''}, Plus ${plusSchritte}× bis ${MuenzReihe.kurz(stufe.preisMaxCent)} – Plus gesperrt (Tabelle 1: Becher ${MuenzReihe.kurz(stufe.preisMinCent)}–${MuenzReihe.kurz(stufe.preisMaxCent)}), Kosmo nennt bei jedem Schritt Preis und zahlende Kunden, Minus ${plusSchritte}× zurück – Minus gesperrt; „Verkaufen!“: ein Krug zum Preis von ${MuenzReihe.kurz(preisSicher)} – die ersten vier Kunden kaufen (die übrigen gehen ohne Becher: ausverkauft), ${MuenzReihe.kurz(einnahmenSicher)} in der Kasse, ${MuenzReihe.kurz(ausgabenSicher)} am Krug → $bildSicher; Belohnung „$titelSicher“ mit $sterneSicher Sternen, Kosmo sagt das Ergebnis; „Weiter“ → die Limonadenstand-Kachel trägt Häkchen und Sterne, das HUD zählt sie, die Datei hält den Ort; in jeder Phase (Intro, Einkaufen, Preis, Verkauf, Belohnung, Fleißstern danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt${stufe.mitZiffer ? ', und jede Ziffer auf dem Screen steht in 40 sp (AppText.zahl), in den Reihen in voller Größe (52-dp-Zeile), bei den Kunden unter den zählbaren Münzen, vollständig in ihrer Karte und nichts überlappend' : ''}; keine Tastatur, jeder Knopf trägt ein Bild, kein Rechenausdruck; komplett offline',
      (tester) async {
        final waechter = LayoutWaechter();
        final lauf = await limoFuerKind(tester, waechter, stufe.alter);
        final wo = 'Limonadenstand, ${stufe.alter} Jahre';
        final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

        // 1. Intro mit den Werten der Stufe.
        lauf.pruefeLimoIntro(stufe, wo: wo);
        lauf.pruefeLimoOhneLesen(stufe: stufe, wo: '$wo (Intro)');
        lauf.pruefeLimoLayout('$wo (Intro)');

        // 2. Einkaufen: Plus bis zur Kauf-Grenze, Minus zurück.
        await lauf.limoLosTippen(wo: wo);
        for (var n = 2; n <= maxKruege; n++) {
          await lauf.limoKrugPlus(stufe: stufe, wo: '$wo (Krug $n)');
        }
        lauf.pruefeLimoKrugGrenze(maxKruege: maxKruege, wo: '$wo ($maxKruege Krüge)');
        lauf.pruefeLimoLayout('$wo ($maxKruege Krüge)');
        for (var n = maxKruege; n > 1; n--) {
          await lauf.limoKrugMinus(stufe: stufe, wo: '$wo (Krug $n → ${n - 1})');
        }
        expect(lauf.limoKnopfAktiv('limo_krug_minus'), isFalse, reason: '$wo: Ein Krug bleibt – Minus gesperrt.');
        expect(lauf.limoRestgeld(), stufe.startCent - stufe.krugCent, reason: '$wo: Ein Krug gekauft, der Rest im Beutel.');

        // 3. Preis: vom niedrigsten bis zum höchsten Preis und zurück – die
        //    Preisspanne der Stufe, die Kunden leuchten nach ihrem Geld.
        await lauf.limoWeiterPreis(stufe, wo: wo);
        if (stufe.preisMinCent == 50) {
          expect(
            lauf.limoHalbeMuenzeIn(find.byKey(const Key('limo_becher_preis'))),
            isTrue,
            reason: '$wo: 50 ct stehen als halbe Münze – ab Stufe 3 feinere Beträge (Tabelle 1).',
          );
        }
        lauf.pruefeLimoLayout('$wo (Preis, niedrigster)');
        for (var s = 1; s <= plusSchritte; s++) {
          final preis = await lauf.limoPreisAendern(stufe: stufe, plus: true, wo: '$wo (Plus $s/$plusSchritte)');
          expect(preis, stufe.preisMinCent + s * stufe.preisSchrittCent, reason: '$wo: Der Preis steigt um ${MuenzReihe.kurz(stufe.preisSchrittCent)} je Tipp.');
          if (stufe.preisMinCent == 50 && preis == 150) {
            expect(
              lauf.limoStueckeIn(find.byKey(const Key('limo_becher_preis'))),
              [100, 50],
              reason: '$wo: 1,50 € als ein 1-€-Stück und eine halbe Münze.',
            );
            lauf.pruefeLimoLayout('$wo (Preis, 1,50 €)');
            await lauf.bilderAufloesen();
            await lauf.fotografieren('ap12-0-7-limonadenstand-stufe-10-ziffern-halbe-muenze');
          }
        }
        expect(lauf.limoBecherPreis(), stufe.preisMaxCent, reason: '$wo: Der höchste Preis der Stufe steht (Tabelle 1: ${MuenzReihe.kurz(stufe.preisMaxCent)}).');
        expect(lauf.limoKnopfAktiv('limo_preis_plus'), isFalse, reason: '$wo: Am höchsten Preis ist Plus gesperrt – die Spanne der Stufe.');
        lauf.pruefeLimoLayout('$wo (Preis, höchster)');
        for (var s = plusSchritte; s >= 1; s--) {
          await lauf.limoPreisAendern(stufe: stufe, plus: false, wo: '$wo (Minus $s/$plusSchritte)');
        }
        expect(lauf.limoBecherPreis(), stufe.preisMinCent, reason: '$wo: Der niedrigste Preis der Stufe steht.');
        expect(lauf.limoKnopfAktiv('limo_preis_minus'), isFalse, reason: '$wo: Am niedrigsten Preis ist Minus gesperrt.');

        // 4. Verkaufen: ein Krug zum niedrigsten Preis – die ersten vier
        //    Kunden kaufen, die übrigen gehen ohne Becher.
        await lauf.limoWeiterVerkaufen(wo: wo);
        lauf.pruefeLimoLayout('$wo (Verkaufen, Kunde 1 dran)');
        var einnahmen = 0;
        for (var i = 0; i < stufe.kunden; i++) {
          final kauft = i < 4;
          einnahmen += kauft ? preisSicher : 0;
          await lauf.limoKundeBedienen(
            i,
            ausgang: kauft ? LimoAusgang.kauft : LimoAusgang.ausverkauft,
            einnahmenDanach: einnahmen,
            preisCent: preisSicher,
            letzter: i == stufe.kunden - 1,
            wo: '$wo, Kunde ${i + 1}',
          );
          if (i < stufe.kunden - 1) lauf.pruefeLimoLayout('$wo (nach Kunde ${i + 1})');
        }
        expect(lauf.limoBecherVoll(), 0, reason: '$wo: Alle vier Becher verkauft.');
        lauf.pruefeLimoErgebnis(
          stufe,
          bild: bildSicher,
          ausgabenCent: ausgabenSicher,
          einnahmenCent: einnahmenSicher,
          betragCent: gewinnSicher.abs(),
          wo: '$wo (Ergebnis)',
        );
        lauf.pruefeLimoBelohnung(
          titel: titelSicher,
          sterne: sterneSicher,
          bild: bildSicher,
          betragCent: gewinnSicher.abs(),
          satz: satzSicher,
          wo: wo,
        );
        lauf.pruefeLimoOhneLesen(stufe: stufe, wo: '$wo (Belohnung)');
        lauf.pruefeLimoLayout('$wo (Belohnung)', bereich: find.byKey(const Key('belohnung')));

        // 5. „Weiter“ → Kachel mit Häkchen und Sternen.
        await lauf.limoWeiterZurKachel(sterne: sterneSicher, hudSterneDavor: hudSterneDavor, wo: wo);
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
    'AK3: Kind (7 Jahre) auf dem Lenovo Tab M10 Plus (1920×1200 dp) im Limonadenstand: Intro mit Geldbeutel (5 €), Krug (1 €), vier Bechern und vier Kunden; nach „Los!“ ein Krug, „Preis festlegen“ (alle leuchten), „Verkaufen!“: vier Kunden kaufen der Reihe nach → 4 € in der Kasse, 3 € Gewinn → Belohnung „Gewinn gemacht!“ mit 3 Sternen; „Weiter“ → Fleißstern mit Häkchen und Sternen; in jeder Phase (Intro, Einkaufen, Preis, Verkauf, Belohnung, Fleißstern danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; Kosmos Sätze passen vollständig in die Blase; keine Tastatur, jeder Knopf trägt ein Bild, kein Rechenausdruck; komplett offline',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = limoWerteJeStufe[0];
      final lauf = await limoFuerKind(
        tester,
        waechter,
        stufe.alter,
        physisch: Ap5Lauf.tabletGrossQuer,
        dpr: 1,
      );
      final wo = 'Limonadenstand, 7 Jahre, Lenovo';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;
      expect(
        lauf.bildschirm,
        Ap5Lauf.tabletGrossQuer,
        reason: '$wo: Der Ablauf läuft auf 1920×1200 dp.',
      );

      lauf.pruefeLimoIntro(stufe, wo: wo);
      lauf.pruefeLimoOhneLesen(stufe: stufe, wo: '$wo (Intro)');
      lauf.pruefeLimoLayout('$wo (Intro)');
      await lauf.limoLosTippen(wo: wo);
      lauf.pruefeLimoLayout('$wo (nach Los)');
      await lauf.limoKrugPlus(stufe: stufe, wo: '$wo (Krug 2)');
      lauf.pruefeLimoLayout('$wo (zwei Krüge)');
      await lauf.limoKrugMinus(stufe: stufe, wo: '$wo (Krug 2 → 1)');
      await lauf.limoWeiterPreis(stufe, wo: wo);
      lauf.pruefeLimoLayout('$wo (Preis)');
      await lauf.limoPreisAendern(stufe: stufe, plus: true, wo: '$wo (Plus → 2 €)');
      lauf.pruefeLimoLayout('$wo (Preis, 2 €)');
      await lauf.limoPreisAendern(stufe: stufe, plus: false, wo: '$wo (Minus → 1 €)');
      await lauf.limoWeiterVerkaufen(wo: wo);
      lauf.pruefeLimoLayout('$wo (Verkaufen)');
      await alleBedienen(lauf, stufe, kruege: 1, preisCent: 100, wo: wo);
      lauf.pruefeLimoErgebnis(stufe, bild: 'gewinn', ausgabenCent: 100, einnahmenCent: 400, betragCent: 300, wo: '$wo (Gewinn)');
      lauf.pruefeLimoBelohnung(
        titel: 'Gewinn gemacht!',
        sterne: 3,
        bild: 'gewinn',
        betragCent: 300,
        satz: KosmoTexte.limonadeGewinn(300),
        wo: wo,
      );
      lauf.pruefeLimoLayout('$wo (Belohnung)', bereich: find.byKey(const Key('belohnung')));
      await lauf.limoWeiterZurKachel(sterne: 3, hudSterneDavor: hudSterneDavor, wo: wo);
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // -------------------------------------------------------------------------
  // AK4: Der dritte Ort des Fleißsterns – Sterne, Fortschrittsring,
  //      Raketenteil (Antenne) und Feier; die Zinsinsel wird freigeschaltet.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK4: Kind (7 Jahre) auf dem Fire HD 10, erste Welt, Wunschmond, Brauchwas und Schnäppchen-Stern geschafft, auf dem Fleißstern „Jobs“ und „Fleiß-Uhr“ geschafft: In der Übersicht trägt die Rakete Flügel, Lackierung, Antrieb und Fenster, die Zinsinsel das Schloss, der Ring des Fleißsterns ist zu zwei Dritteln gefüllt; auf dem Fleißstern tragen „Jobs“ und „Fleiß-Uhr“ das Häkchen, die Limonadenstand-Kachel nicht; das Kind spielt den Limonadenstand (ein Krug zum Preis von 1 €, vier Kunden kaufen → „Gewinn gemacht!“: 3 Sterne); unter der Belohnung steht keine Feier und Kosmo sagt nur den Satz des Spiels; nach „Weiter“ erscheint die Feier des Fleißsterns in der Übersicht – Kosmo lobt per Sprachausgabe den Fleißstern und die „Antenne“ (nach dem Satz des Spiels), die Antenne fliegt ein –, sie endet von selbst; danach trägt der Fleißstern den Stern im geschlossenen Ring, die Rakete fünf Teile in Farbe, das HUD zählt 3 Sterne, die Zinsinsel ist ohne Schloss (der Herzstern weiter gesperrt) und Kosmo stellt sie vor; alles steht in der Datei und überlebt einen Neustart ohne erneute Feier; in jeder Phase sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt; komplett offline',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = limoWerteJeStufe[0];
      final lauf = Ap5Lauf.starten(tester);
      addTearDown(waechter.stoppen);
      lauf.hauptdateiSchreiben(
        lauf.standMitWelten(
          fertig: const [WeltId.welt1, WeltId.wunschmond, WeltId.brauchwas, WeltId.schnaepchenStern],
          teilweise: const {WeltId.fleissStern: 2},
          alter: stufe.alter,
        ),
      );
      await lauf.bestandskindOeffnen(stufe.alter);
      const wo = 'Abschluss des Fleißsterns';
      final planetFarbe = bildpunkt(planetenDerSpezifikation[4].farbe!);
      final ringStern = find.byKey(const Key('fortschritts_ring_fleissStern'));
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;
      expect(hudSterneDavor, 0, reason: '$wo: Das Kind hat noch keine Sterne.');
      final feierLob = KosmoTexte.weltGefeiert(WeltId.fleissStern, Raketenteil.antenne);

      // 1. Übersicht vorher: Teile 1–4 an der Rakete, die Zinsinsel gesperrt,
      //    keine Feier, der Ring des Fleißsterns zu zwei Dritteln gefüllt.
      lauf.pruefeTeile({1, 2, 3, 4}, wo: '$wo, Übersicht vorher');
      expect(
        lauf.schlossAn(6),
        findsOneWidget,
        reason: '$wo: Vorher ist die Zinsinsel gesperrt.',
      );
      expect(
        find.byKey(const Key('welt_feier')),
        findsNothing,
        reason: '$wo: Vorher steht keine Feier.',
      );
      var bild = await lauf.bildaufnahme();
      var stellen = ringStellen(lauf, ringStern, bild);
      expect(
        stellen.where((c) => farbAbstand(c, planetFarbe) <= 16).length,
        greaterThanOrEqualTo(12),
        reason: '$wo: Vorher ist der Ring zu zwei Dritteln in Planetenfarbe gefüllt (gelesen: $stellen).',
      );
      expect(
        stellen.where((c) => farbAbstand(c, ringOffen) <= 16),
        isNotEmpty,
        reason: '$wo: Vorher ist ein Drittel des Rings noch offen – der Fortschrittsring zeigt den fehlenden Ort (gelesen: $stellen).',
      );
      expect(
        lauf.symbolAn(5, Symbol.stern),
        findsNothing,
        reason: '$wo: Vorher trägt der Planet keinen Stern.',
      );

      // 2. Fleißstern: zwei Kacheln mit Häkchen, die Limonadenstand-Kachel
      //    offen ohne Häkchen.
      await lauf.fleissSternBetreten(wo: wo);
      for (final ort in const ['jobs', 'fleissUhr']) {
        expect(
          lauf.hakenDerKachel(ort),
          isTrue,
          reason: '$wo: Der Ort „$ort“ ist schon geschafft.',
        );
      }
      expect(
        lauf.hakenDerKachel('limonadenstand'),
        isFalse,
        reason: '$wo: Der Limonadenstand ist noch nicht geschafft.',
      );
      expect(
        gesperrt(lauf, 'limonadenstand'),
        isFalse,
        reason: '$wo: Der Limonadenstand ist offen – kein Schloss.',
      );

      // 3. Dritter Ort – Limonadenstand: ein Krug zum Preis von 1 € → 3 Sterne.
      //    Unter der Belohnung steht keine Feier, Kosmo hat nur den Satz des
      //    Spiels gesagt.
      await lauf.limoOeffnen(wo: wo);
      lauf.pruefeLimoIntro(stufe, wo: wo);
      lauf.pruefeLimoLayout('$wo (Intro)');
      await lauf.limoLosTippen(wo: wo);
      await lauf.limoWeiterPreis(stufe, wo: wo);
      await lauf.limoWeiterVerkaufen(wo: wo);
      await alleBedienen(lauf, stufe, kruege: 1, preisCent: 100, wo: wo);
      lauf.pruefeLimoBelohnung(
        titel: 'Gewinn gemacht!',
        sterne: 3,
        bild: 'gewinn',
        betragCent: 300,
        satz: KosmoTexte.limonadeGewinn(300),
        wo: wo,
      );
      final spielSatz = lauf.zuletztGesprochen();
      final indexSpielSatz = lauf.gesprochen.indexOf(spielSatz);
      expect(
        find.byKey(const Key('welt_feier')),
        findsNothing,
        reason: '$wo: Unter der Belohnung des dritten Orts steht keine Feier.',
      );
      expect(
        lauf.sprache.hatGesprochen(feierLob),
        isFalse,
        reason: '$wo: Unter dem Spiel spricht Kosmo kein Feier-Lob (gesprochen: ${lauf.gesprochen.skip(indexSpielSatz).toList()}).',
      );
      expect(
        lauf.zuletztGesprochen(),
        spielSatz,
        reason: '$wo: Kosmo sagt den Satz des Spiels – ungestört.',
      );
      await lauf.warteAufDatei(
        (d) => lauf.dateiGeschaffteOrte(WeltId.fleissStern).length == 3,
        'Alle drei Orte des Fleißsterns',
      );
      expect(lauf.dateiGeschaffteOrte(WeltId.fleissStern), {
        'jobs',
        'fleissUhr',
        'limonadenstand',
      }, reason: '$wo: Die Datei auf dem Gerät hält alle drei Orte geschafft.');
      expect(
        lauf.hauptdateiLesen()!['sterne'],
        3,
        reason: '$wo: Die Datei zählt die 3 Sterne des Limonadenstands.',
      );
      lauf.pruefeLimoLayout('$wo (Belohnung)', bereich: find.byKey(const Key('belohnung')));

      // 4. „Weiter“ → zurück in der Übersicht: Erst jetzt erscheint die
      //    Feier des Fleißsterns. Nur so weit pumpen, bis das Spiel vom
      //    Bildschirm gewichen ist – ein pumpAndSettle liefe durch die Feier
      //    hindurch und beendete sie, bevor das Kind sie sieht.
      await tester.tap(find.byKey(const Key('belohnung_weiter_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('ort_screen_limonadenstand')),
        findsNothing,
        reason: '$wo: „Weiter“ hat das Spiel verlassen.',
      );
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: '$wo: Das Kind steht in der Übersicht.',
      );
      // Kommt die Level-Feier dazu, tippt das Kind erst „Weiter!“.
      if (lauf.sichtbar('levelup_feier')) {
        await tester.tap(find.byKey(const Key('levelup_weiter')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }
      for (final schluessel in const [
        'welt_feier',
        'welt_feier_karte',
        'welt_feier_kosmo',
        'welt_feier_planet',
        'welt_feier_rakete',
        'welt_feier_teil',
      ]) {
        expect(
          find.byKey(Key(schluessel)),
          findsOneWidget,
          reason: '$wo: Die Feier zeigt „$schluessel“.',
        );
      }
      expect(
        find.byType(KonfettiRegen),
        findsOneWidget,
        reason: '$wo: Sternregen – die Feier ist eine Animation.',
      );
      expect(
        text(tester, 'welt_feier_titel'),
        KosmoTexte.weltLob(WeltId.fleissStern),
        reason: '$wo: Die Feier feiert den Fleißstern.',
      );
      expect(
        text(tester, 'welt_feier_teil_text'),
        KosmoTexte.raketenteilLob(Raketenteil.antenne),
        reason: '$wo: Der Fleißstern bringt das fünfte Teil, die Antenne (A1: Teil n für Welt n).',
      );
      expect(
        lauf.sprache.hatGesprochen(feierLob),
        isTrue,
        reason: '$wo: Kosmo feiert den Fleißstern per Sprachausgabe (gesprochen: ${lauf.gesprochen.skip(indexSpielSatz).toList()}).',
      );
      expect(
        lauf.gesprochen.indexOf(feierLob),
        greaterThan(indexSpielSatz),
        reason: '$wo: Das Feier-Lob kommt nach dem Satz des Spiels.',
      );
      expect(
        lauf.zuletztGesprochen(),
        feierLob,
        reason: '$wo: Kosmos letzter Satz ist das Feier-Lob.',
      );
      expect(
        find.byKey(const Key('welt_feier_rakete_teil_antenne_fehlt')),
        findsOneWidget,
        reason: '$wo: Noch ist das Teil unterwegs – die Rakete der Feier zeigt die Silhouette.',
      );
      expect(
        lauf.schlossAn(6),
        findsNothing,
        reason: '$wo: Die Zinsinsel trägt kein Schloss mehr – freigeschaltet.',
      );
      expect(
        find.byKey(const Key('planet_gesperrt_zinsinsel')),
        findsNothing,
        reason: '$wo: Die Zinsinsel ist nicht mehr als gesperrt markiert.',
      );
      expect(
        lauf.schlossAn(7),
        findsOneWidget,
        reason: '$wo: Der Herzstern dahinter bleibt gesperrt.',
      );
      lauf.pruefeLimoLayout('$wo (Feier)');
      await lauf.fotografierenJetzt('ap12-0-8-fleissstern-feier-zinsinsel-frei');

      // 5. Die Antenne fliegt zur Rakete und sitzt; die Feier endet von selbst.
      await tester.pump(const Duration(milliseconds: 1000));
      final flug1 = tester.getRect(find.byKey(const Key('welt_feier_teil')));
      await tester.pump(const Duration(milliseconds: 600));
      final flug2 = tester.getRect(find.byKey(const Key('welt_feier_teil')));
      expect(
        flug2.top,
        greaterThan(flug1.top + 1),
        reason: '$wo: Das Teil fliegt – es wandert im Bild zur Rakete ($flug1 → $flug2).',
      );
      await tester.pump(const Duration(milliseconds: 700));
      expect(
        find.byKey(const Key('welt_feier_teil')),
        findsNothing,
        reason: '$wo: Der Flug ist vorbei.',
      );
      expect(
        find.byKey(const Key('welt_feier_rakete_teil_antenne')),
        findsOneWidget,
        reason: '$wo: Die Antenne sitzt in Farbe an der Rakete der Feier.',
      );
      expect(
        find.byKey(const Key('welt_feier_rakete_teil_antenne_fehlt')),
        findsNothing,
        reason: '$wo: Die Silhouette ist weg.',
      );
      expect(
        find.byKey(const Key('welt_feier')),
        findsOneWidget,
        reason: '$wo: Nach gut 2 s feiert die Übersicht noch.',
      );
      final vonSelbstWeg = await lauf.pumpenBis(
        () => !lauf.sichtbar('welt_feier'),
        maximal: const Duration(seconds: 3),
      );
      expect(
        vonSelbstWeg,
        isTrue,
        reason: '$wo: Die Feier endet nach kurzer Zeit von selbst.',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('welt_feier')),
        findsNothing,
        reason: '$wo: Die Feier ist weg.',
      );
      await lauf.warteAufDatei(
        (d) => (d['weltenUngefeiert'] as List?)?.isEmpty ?? true,
        'Das Ende der Feier',
      );

      // 6. Übersicht nach der Feier: Stern im geschlossenen Ring, Rakete mit
      //    fünf Teilen, HUD 3 Sterne, Zinsinsel frei, Herzstern gesperrt.
      expect(
        lauf.symbolAn(5, Symbol.stern),
        findsOneWidget,
        reason: '$wo: Nach dem Abschluss trägt der Planet den Stern.',
      );
      expect(
        lauf.symbolAn(5, Symbol.rakete),
        findsNothing,
        reason: '$wo: Die Rakete im Planeten ist dem Stern gewichen.',
      );
      bild = await lauf.bildaufnahme();
      stellen = ringStellen(lauf, ringStern, bild);
      expect(
        stellen.where((c) => farbAbstand(c, planetFarbe) > 16),
        isEmpty,
        reason: '$wo: Der Ring des Fleißsterns ist überall in der Planetenfarbe geschlossen (gelesen: $stellen).',
      );
      expect(
        stellen.where((c) => farbAbstand(c, ringOffen) <= 16),
        isEmpty,
        reason: '$wo: Keine Stelle des Rings zeigt mehr die Farbe des offenen Rings #2A3A5C (gelesen: $stellen).',
      );
      lauf.pruefeTeile({1, 2, 3, 4, 5}, wo: '$wo, Übersicht nach der Feier');
      expect(lauf.hudSterne(), 3, reason: '$wo: Das HUD zählt 3 Sterne.');
      expect(
        lauf.schlossAn(6),
        findsNothing,
        reason: '$wo: Die Zinsinsel ist freigeschaltet.',
      );
      expect(
        lauf.schlossAn(7),
        findsOneWidget,
        reason: '$wo: Der Herzstern bleibt gesperrt.',
      );
      lauf.pruefeLimoLayout('$wo (Übersicht nach der Feier)');

      // 7. Der Fleißstern: alle drei Kacheln mit Häkchen und 3 Sternen.
      await lauf.planetAntippen(5);
      expect(
        find.text('Fleißstern'),
        findsOneWidget,
        reason: '$wo: Der Fleißstern ist betreten.',
      );
      for (final ort in fleissSternOrte) {
        expect(
          lauf.hakenDerKachel(ort),
          isTrue,
          reason: '$wo: Ort „$ort“ geschafft.',
        );
        expect(
          lauf.sterneDerKachel(ort),
          3,
          reason: '$wo: Kachel „$ort“ mit 3 Sternen.',
        );
      }
      lauf.pruefeLimoLayout('$wo (Fleißstern nach der Feier)');

      // 8. Die Zinsinsel: Kosmo stellt sie per Sprachausgabe vor.
      final zuvor = lauf.gesprochen.length;
      await lauf.planetAntippen(6);
      expect(
        lauf.gesprochen.length,
        zuvor + 1,
        reason: '$wo: Kosmo antwortet auf das Antippen mit einem Satz.',
      );
      expect(
        lauf.blasenText(),
        KosmoTexte.weltIntro(WeltId.zinsinsel),
        reason: '$wo: Kosmo stellt die Zinsinsel vor.',
      );
      expect(
        lauf.zuletztGesprochen(),
        lauf.blasenText(),
        reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht.',
      );
      expect(
        find.text('Zinsinsel'),
        findsOneWidget,
        reason: '$wo: Unter der Planeten-Reihe steht „Zinsinsel“ – der Planet ist betreten.',
      );

      // 9. Neustart: Alles bleibt – keine erneute Feier, Rakete mit fünf
      //    Teilen, Zinsinsel frei, drei Häkchen, Datei.
      await lauf.appOeffnen();
      expect(
        find.byKey(const Key('welt_feier')),
        findsNothing,
        reason: '$wo: Nach dem Neustart feiert die App nicht noch einmal.',
      );
      lauf.pruefeTeile({1, 2, 3, 4, 5}, wo: '$wo, nach dem Neustart');
      expect(
        lauf.schlossAn(6),
        findsNothing,
        reason: '$wo: Nach dem Neustart ist die Zinsinsel frei.',
      );
      expect(lauf.hudSterne(), 3, reason: '$wo: Nach dem Neustart zählt das HUD 3 Sterne.');
      expect(
        lauf.dateiGeschaffteOrte(WeltId.fleissStern),
        {'jobs', 'fleissUhr', 'limonadenstand'},
        reason: '$wo: Nach dem Neustart hält die Datei alle drei Orte des Fleißsterns geschafft.',
      );
      await lauf.planetAntippen(5);
      for (final ort in fleissSternOrte) {
        expect(
          lauf.hakenDerKachel(ort),
          isTrue,
          reason: '$wo: Nach dem Neustart: Ort „$ort“ geschafft.',
        );
        expect(
          lauf.sterneDerKachel(ort),
          3,
          reason: '$wo: Nach dem Neustart: Kachel „$ort“ mit 3 Sternen.',
        );
      }
      lauf.pruefeLimoLayout('$wo (Fleißstern nach dem Neustart)');
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );
}
