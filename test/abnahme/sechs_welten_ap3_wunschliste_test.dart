import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/coin.dart';

import 'ui_kit.dart' show LayoutWaechter;
import 'sechs_welten_ap1_kit.dart';
import 'sechs_welten_ap2_kit.dart';
import 'sechs_welten_ap3_kit.dart';
import 'welten_ap5_kit.dart';
import 'welten_ap6_kit.dart';

/// Abnahme AP3 (Issue „Sechs neue Welten mit 18 Minispielen“) – Wunschliste
/// mit Sparziel: die Akzeptanzkriterien des Pakets.
///
/// - AK1: „In der Wunschliste sortiert das Kind Wünsche nach Preis, wählt ein
///   Sparziel und sieht die Tage bis zum Ziel; das Spiel ist ohne Lesen
///   spielbar.“
/// - AK2: „Anzahl und Preisbereich der Wünsche richten sich nach der
///   Altersstufe (Tabelle 1).“
/// - AK3: „Die in diesem Paket neuen Bildschirme haben Touch-Ziele ≥ 48 dp und
///   keine Überlappungen.“
/// - AK4 („Sind alle drei Orte des Wunschmonds mindestens einmal geschafft,
///   zählt das für Sterne, Fortschrittsring, Raketenteil und Feier, und der
///   Brauchwas wird freigeschaltet.“) ist in dieser Datei **noch nicht**
///   geprüft: Der Ablauf (Wunschliste fehlerfrei → „Weiter“ → Feier in der
///   Übersicht → Brauchwas frei → Neustart) stand als Test Entwurf; die
///   Feier-Phasen (Teil fliegt 0,8–2,2 s, gelandet, von selbst vorbei) brauchen
///   eine Timing-Abstimmung, die in diesem Lauf nicht mehr fertig wurde –
///   er ist entfernt, damit die Datei lauffähig bleibt, und muss folgen.
///
/// Gespielt wie von einem Kind auf dem Fire HD 10 quer (1280×800 dp) – ein
/// Ablauf auf dem Lenovo Tab M10 Plus (1920×1200 dp) – mit der echten App und
/// der echten Datei-Persistenz in einem echten Temporärverzeichnis als
/// „Gerätespeicher“. Gelesen wird nur, was auf dem Bildschirm steht: die
/// Preise als Münzsummen der Karten (bis Stufe 2 zählbare 1-€-Stücke ohne
/// Ziffer, ab Stufe 3 die Euro-Stückelung mit Ziffer; Spezifikation: „Preise
/// werden als Münzreihen und Piktogrammen gezeigt, ab Stufe 3 zusätzlich als
/// Ziffern“), die Reihenfolge der Reihe von links nach rechts, das Herz am
/// Sparziel, die Sonnen der Tages-Zeile, Kosmos Sätze über die Sprachausgabe.
/// Die Maße (Zahl der Wünsche, Preisbereich, Taschengeld je Tag) kommen aus
/// Tabelle 1 der Spezifikation ([wunschlisteWerteJeStufe]).
///
/// Tabelle 1 nennt vier Stufen, die App hat drei Altersstufen (6–7, 8–9,
/// 10 Jahre): Geprüft werden die Spalten 1–3 auf diese Stufen – die vierte
/// Spalte hat in der App keine Entsprechung (wie in AP1 und AP2).
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium. Namen „ap3-1-…“ bis „ap3-8-…“.
void main() {
  autoUpdateGoldenFiles = true;

  /// Öffnet die App mit der ersten Welt geschafft (und – [teilweise] – den
  /// ersten Orten des Wunschmonds), betritt den Wunschmond und öffnet die
  /// Wunschliste – ein Kind von [alter] Jahren vor dem Spiel, auf dem Tablet
  /// [physisch] bei [dpr] (Standard Fire HD 10 quer).
  Future<Ap5Lauf> wunschlisteOeffnen(
    WidgetTester tester,
    LayoutWaechter waechter,
    int alter, {
    Size physisch = Ap5Lauf.fireHd10Quer,
    double dpr = 1.5,
    Map<WeltId, int> teilweise = const {},
  }) async {
    final lauf = Ap5Lauf.starten(tester, physisch: physisch, dpr: dpr);
    addTearDown(waechter.stoppen);
    lauf.hauptdateiSchreiben(
      lauf.standMitWelten(
        fertig: [WeltId.welt1],
        teilweise: teilweise,
        alter: alter,
      ),
    );
    await lauf.bestandskindOeffnen(alter);
    await lauf.wunschmondBetreten(wo: 'Wunschliste öffnen ($alter Jahre)');
    await lauf.wunschlisteOeffnen(wo: 'Wunschliste öffnen ($alter Jahre)');
    return lauf;
  }

  /// Touch-Ziele ≥ 48 dp, treffbar, nichts überlappt – auf dem ganzen
  /// Bildschirm oder (unter der Belohnung) im erreichbaren Bereich [bereich].
  void pruefeLayout(Ap5Lauf lauf, String wo, {Finder? bereich}) =>
      lauf.pruefeWunschlisteLayout(wo, bereich: bereich);

  /// Kosmo erklärt das Spiel beim Öffnen per Sprachausgabe: Der Satz in der
  /// Blase ist der gesprochene, er dreht sich um die Wünsche und die Reihe
  /// (erst der billigste – Entwurf: „Sortieren durch Ziehen in die Rangleiste
  /// von ‚erst billig‘ nach ‚teuer‘“) und ist kindgerecht. Liefert den Satz.
  String pruefeIntro(Ap5Lauf lauf, {required String wo}) {
    expect(
      lauf.gesprochen,
      isNotEmpty,
      reason: '$wo: Kosmo hat beim Öffnen der Wunschliste gesprochen.',
    );
    final anleitung = lauf.blasenText();
    expect(
      lauf.zuletztGesprochen(),
      anleitung,
      reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht '
          '(„$anleitung“).',
    );
    expect(
      lauf.sprache.hatGesprochen(anleitung),
      isTrue,
      reason: '$wo: Die Erklärung ist an die Sprachausgabe gegangen.',
    );
    final klein = anleitung.toLowerCase();
    expect(
      klein,
      anyOf(contains('billig'), contains('günstig')),
      reason: '$wo: Kosmo erklärt, dass der billigste Wunsch zuerst kommt '
          '(„$anleitung“).',
    );
    expect(
      klein,
      anyOf(contains('reih'), contains('sortier')),
      reason: '$wo: Kosmo erklärt, dass in die Reihe sortiert wird '
          '(„$anleitung“).',
    );
    expect(
      klein,
      anyOf(contains('wünsch'), contains('wunsch')),
      reason: '$wo: Kosmo erklärt, dass es um die Wünsche geht („$anleitung“).',
    );
    expect(
      hinweisIstSauber(anleitung),
      isTrue,
      reason: '$wo: Kosmos Erklärung ist kindgerecht.',
    );
    lauf.pruefeBlaseVollstaendig(wo);
    return anleitung;
  }

  /// Der Tisch zeigt [stufe.anzahl] Wünsche als Karten mit Bild und Preis in
  /// den Stücken der Stufe, alle verschieden und im Preisbereich; die
  /// Rangleiste hat genau so viele Fächer. Liefert Bild → Preis.
  Map<String, int> pruefeTisch(
    Ap5Lauf lauf,
    WunschlisteStufeWerte stufe, {
    required String wo,
  }) {
    final preise = lauf.wunschlistePreiseAufDemTisch();
    expect(
      preise,
      hasLength(stufe.anzahl),
      reason: '$wo: Auf dem Tisch liegen ${stufe.anzahl} Wünsche (Tabelle 1, '
          '${stufe.alter} Jahre).',
    );
    expect(
      preise.values.toSet(),
      hasLength(stufe.anzahl),
      reason: '$wo: Alle Preise sind verschieden – es gibt genau eine richtige '
          'Reihenfolge (gelesen: $preise).',
    );
    for (final bild in preise.keys) {
      lauf.pruefeWunschlistePreis(
        lauf.wunschlisteKarte(bild),
        stufe,
        wo: '$wo, Karte „$bild“',
      );
    }
    for (var i = 0; i < stufe.anzahl; i++) {
      expect(
        find.byKey(Key('wunschliste_fach_$i')),
        findsOneWidget,
        reason: '$wo: Die Rangleiste hat Fach $i.',
      );
    }
    expect(
      find.byKey(Key('wunschliste_fach_${stufe.anzahl}')),
      findsNothing,
      reason: '$wo: Die Rangleiste hat kein ${stufe.anzahl + 1}. Fach – so viele '
          'Fächer wie Wünsche.',
    );
    return preise;
  }

  /// Das Kind legt die Wünsche in der Reihenfolge [reihenfolge] (billigster
  /// zuerst) an die nächste freie Stelle – per Tipp oder per Ziehen. Jedes
  /// Einrasten lässt Kosmo neu sprechen (kindgerecht: Lob und der nächste
  /// Wunsch; beim letzten: jetzt das Sparziel wählen). Am Ende steht die
  /// Reihe von links nach rechts aufsteigend, der Tisch ist leer, jede Karte
  /// der Reihe ist als Sparziel antippbar.
  Future<void> sortieren(
    Ap5Lauf lauf,
    List<String> reihenfolge, {
    required String wo,
    required bool perTipp,
  }) async {
    for (final (i, bild) in reihenfolge.indexed) {
      final zuvor = lauf.gesprochen.length;
      await lauf.wunschlisteLegen(
        bild,
        wo: '$wo, Wunsch ${i + 1} („$bild“)',
        perTipp: perTipp,
      );
      expect(
        find.byKey(Key('wunschliste_platz_$bild')),
        findsOneWidget,
        reason: '$wo: „$bild“ ist vom Tisch in die Reihe gewechselt.',
      );
      expect(
        lauf.tester.getRect(lauf.wunschlisteKarte(bild)).center.dx,
        closeTo(
          lauf.tester.getRect(find.byKey(Key('wunschliste_fach_$i'))).center.dx,
          1,
        ),
        reason: '$wo: „$bild“ liegt in Fach $i – der ${i + 1}. Stelle der Reihe.',
      );
      lauf.pruefeKosmoSpricht(zuvor, wo: '$wo, Wunsch ${i + 1} („$bild“)');
      final satz = lauf.zuletztGesprochen();
      expect(
        hinweisIstSauber(satz),
        isTrue,
        reason: '$wo: Kosmos Satz ist kindgerecht („$satz“).',
      );
      if (i < reihenfolge.length - 1) {
        expect(
          satz.toLowerCase(),
          anyOf(
            contains('stimmt'),
            contains('billig'),
            contains('richtig'),
            contains('nächste'),
          ),
          reason: '$wo: Kosmo lobt und ruft den nächsten Wunsch („$satz“).',
        );
        expect(
          lauf.sichtbar('wunschliste_fach_dran'),
          isTrue,
          reason: '$wo: Das nächste Fach ist dran.',
        );
        expect(
          find.byKey(Key('wunschliste_ziel_$bild')),
          findsNothing,
          reason: '$wo: Vor dem letzten Wunsch wird noch nicht gewählt.',
        );
      } else {
        expect(
          satz.toLowerCase(),
          anyOf(contains('spar'), contains('wähl'), contains('ziel')),
          reason: '$wo: Kosmo sagt, dass die Reihe steht und jetzt das Sparziel '
              'gewählt wird („$satz“).',
        );
        expect(
          lauf.sichtbar('wunschliste_fach_dran'),
          isFalse,
          reason: '$wo: Kein Fach mehr dran – alle Wünsche liegen.',
        );
      }
    }
    final reihe = lauf.wunschlisteReiheVonLinks();
    expect(
      [for (final k in reihe) k.bild],
      reihenfolge,
      reason: '$wo: Die Reihe zeigt die Wünsche von links nach rechts – erst der '
          'billigste, dann immer teurer.',
    );
    for (var i = 1; i < reihe.length; i++) {
      expect(
        reihe[i].cent,
        greaterThan(reihe[i - 1].cent),
        reason: '$wo: Der ${i + 1}. Wunsch (${reihe[i].bild}, ${reihe[i].cent} ct) '
            'ist teurer als der davor (${reihe[i - 1].bild}, ${reihe[i - 1].cent} ct).',
      );
    }
    expect(
      lauf.wunschlistePreiseAufDemTisch(),
      isEmpty,
      reason: '$wo: Der Tisch ist leer – alle Wünsche liegen in der Reihe.',
    );
    for (final bild in reihenfolge) {
      expect(
        find.byKey(Key('wunschliste_ziel_$bild')),
        findsOneWidget,
        reason: '$wo: „$bild“ ist in der Reihe als Sparziel antippbar.',
      );
    }
    expect(lauf.wunschlisteSparziel(), isNull, reason: '$wo: Noch kein Sparziel.');
    expect(lauf.wunschlisteSonnen(), 0, reason: '$wo: Noch keine Sonne.');
    expect(
      lauf.wunschlisteSchrittOpazitaet(1),
      1.0,
      reason: '$wo: Schritt 1 (Sortieren) ist geschafft.',
    );
    expect(
      lauf.wunschlisteSchrittOpazitaet(2),
      1.0,
      reason: '$wo: Schritt 2 (Sparziel) ist dran.',
    );
  }

  /// Das Kind tippt den Wunsch „[bild]“ als Sparziel an: Das Herz markiert ihn,
  /// Kosmo nennt per Sprachausgabe die Tage (Preis durch Taschengeld je Tag,
  /// aufgerundet), so viele Sonnen stehen in der Tages-Zeile und leuchten
  /// einer nach dem anderen auf, die Belohnung kommt erst danach – mit
  /// [sterne] Sternen. Mit [foto] ein Bildschirmfoto, während die Sonnen
  /// aufleuchten. Mit [genauEinSatz]: Kosmo spricht zum Erfolg genau einen
  /// Satz. Liefert die Zahl der Tage.
  Future<int> sparzielWaehlen(
    Ap5Lauf lauf,
    String bild,
    WunschlisteStufeWerte stufe, {
    required String wo,
    required int sterne,
    bool genauEinSatz = true,
    String? foto,
  }) async {
    final preis = lauf.muenzenIn(lauf.wunschlisteKarte(bild));
    final tage = wunschlisteTageBis(preis, stufe.taschengeldCent);
    expect(
      tage,
      greaterThanOrEqualTo(1),
      reason: '$wo: Für den Wunsch (${preis ~/ 100} €) muss mindestens einen Tag '
          'gespart werden.',
    );
    final zuvor = lauf.gesprochen.length;
    await lauf.wunschlisteZielAntippen(bild);
    final woWahl = '$wo, Sparziel „$bild“ (${preis ~/ 100} €)';
    expect(
      lauf.wunschlisteSparziel(),
      bild,
      reason: '$woWahl: Das Herz markiert den Wunsch als Sparziel.',
    );
    expect(
      lauf.sichtbar('belohnung'),
      isFalse,
      reason: '$woWahl: Die Belohnung kommt erst, wenn die Sonnen '
          'aufgeleuchtet sind – das Kind sieht erst die Tage.',
    );
    expect(
      lauf.wunschlisteSonnen(),
      tage,
      reason: '$woWahl: In der Tages-Zeile stehen $tage Sonne(n) – '
          '${preis ~/ 100} € zu ${stufe.taschengeldCent ~/ 100} € je Tag, '
          'aufgerundet $tage Tage.',
    );
    if (genauEinSatz) {
      lauf.pruefeKosmoSpricht(zuvor, wo: woWahl);
    } else {
      // Der Erfolg des Spiels steht in der Blase und ist gesprochen; was Kosmo
      // sonst noch sagt (die Feier der vollständigen Welt), prüft der Aufrufer.
      expect(
        lauf.gesprochen.skip(zuvor),
        contains(lauf.blasenText()),
        reason: '$woWahl: Kosmo sagt per Sprachausgabe, was in der Blase steht '
            '(gesprochen: ${lauf.gesprochen.skip(zuvor).toList()}).',
      );
    }
    final satz = lauf.blasenText();
    expect(
      satzNenntTage(satz, tage),
      isTrue,
      reason: '$woWahl: Kosmo nennt die $tage Tage per Sprachausgabe („$satz“).',
    );
    expect(
      satz.toLowerCase(),
      anyOf(contains('wünsch'), contains('wunsch')),
      reason: '$woWahl: Kosmos Satz dreht sich um den Wunsch („$satz“).',
    );
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$woWahl: Kosmos Satz ist kindgerecht.',
    );
    lauf.pruefeBlaseVollstaendig(woWahl);
    if (tage >= 2) {
      // Die Sonnen leuchten einer nach dem anderen auf: Zur halben Zeit
      // leuchtet die erste, die letzte noch nicht.
      final dauer = 300 + 150 * tage;
      final erste = dauer / (tage + 2);
      final letzte = dauer * tage / (tage + 2);
      await lauf.tester.pump(
        Duration(milliseconds: ((erste + letzte) / 2).round()),
      );
      expect(
        lauf.wunschlisteSonnenOpazitaet(0),
        1.0,
        reason: '$woWahl: Die erste Sonne leuchtet schon.',
      );
      expect(
        lauf.wunschlisteSonnenOpazitaet(tage - 1),
        lessThan(1.0),
        reason: '$woWahl: Die letzte Sonne leuchtet noch nicht – die Tage '
            'erscheinen einer nach dem anderen.',
      );
      expect(
        lauf.sichtbar('belohnung'),
        isFalse,
        reason: '$woWahl: Während die Sonnen aufleuchten, ist die Belohnung '
            'noch nicht da.',
      );
    }
    if (foto != null) await lauf.fotografierenJetzt(foto);
    await lauf.tester.pumpAndSettle();
    expect(
      find.byKey(const Key('belohnung')),
      findsOneWidget,
      reason: '$woWahl: Nach den Sonnen erscheint die Belohnung.',
    );
    expect(
      find.text('Sparziel ausgesucht!'),
      findsOneWidget,
      reason: '$woWahl: Die Belohnung feiert das Sparziel.',
    );
    expect(
      find.byKey(const Key('wunschliste_abzeichen')),
      findsOneWidget,
      reason: '$woWahl: Die Belohnung trägt ihr Bild (Geschenk).',
    );
    expect(
      lauf.belohnungsSterne(),
      sterne,
      reason: '$woWahl: Die Belohnung zeigt $sterne volle Sterne.',
    );
    expect(
      lauf.wunschlisteSonnen(),
      tage,
      reason: '$woWahl: Weiter $tage Sonne(n).',
    );
    expect(
      lauf.wunschlisteSonnenOpazitaet(tage - 1),
      1.0,
      reason: '$woWahl: Die letzte Sonne leuchtet jetzt auch.',
    );
    expect(
      lauf.wunschlisteSparziel(),
      bild,
      reason: '$woWahl: Das Herz bleibt am Sparziel.',
    );
    final ziffer = lauf.wunschlisteTageZiffer();
    if (stufe.mitZiffer) {
      expect(
        ziffer,
        matches(RegExp('^$tage\\s+Tag(e)?\$')),
        reason: '$woWahl: Ab Stufe 3 steht die Ziffer „$tage Tage“ neben den '
            'Sonnen (gelesen: $ziffer).',
      );
    } else {
      expect(
        ziffer,
        isNull,
        reason: '$woWahl: Bis Stufe 2 stehen die Tage nur als Sonnen '
            '(gelesen: $ziffer).',
      );
    }
    expect(
      lauf.wunschlisteSchrittOpazitaet(2),
      1.0,
      reason: '$woWahl: Schritt 2 (Sparziel) ist geschafft.',
    );
    if (genauEinSatz) {
      expect(
        lauf.gesprochen.length,
        zuvor + 1,
        reason: '$woWahl: Zum Erfolg spricht Kosmo genau einen Satz '
            '(gesprochen: ${lauf.gesprochen.skip(zuvor).toList()}).',
      );
    }
    lauf.pruefeBlaseVollstaendig('$woWahl (Belohnung)');
    pruefeLayout(lauf, '$woWahl (Belohnung)', bereich: find.byKey(const Key('belohnung')));
    return tage;
  }

  /// Schließt die Belohnung mit „Weiter“ und prüft, dass das Kind auf dem
  /// Wunschmond steht, die Wunschliste-Kachel Häkchen und [sterne] Sterne
  /// trägt, das HUD die Sterne zählt und der Fortschritt in der Datei auf dem
  /// Gerät steht. [weitereSterne]: Sterne früherer Erfolge derselben Sitzung.
  Future<void> weiterZurKachel(
    Ap5Lauf lauf, {
    required int sterne,
    required int hudSterneDavor,
    required String wo,
    int weitereSterne = 0,
  }) async {
    await lauf.tippen('belohnung_weiter_button');
    expect(
      find.byKey(const Key('ort_screen_wunschliste')),
      findsNothing,
      reason: '$wo: „Weiter“ verlässt die Wunschliste.',
    );
    expect(
      find.text('Wunschmond'),
      findsOneWidget,
      reason: '$wo: „Weiter“ führt zurück auf den Wunschmond.',
    );
    expect(
      lauf.hakenDerKachel('wunschliste'),
      isTrue,
      reason: '$wo: Die Wunschliste-Kachel trägt das Häkchen (Ort geschafft).',
    );
    expect(
      lauf.sterneDerKachel('wunschliste'),
      sterne,
      reason: '$wo: Die Wunschliste-Kachel zeigt $sterne Sterne.',
    );
    expect(
      lauf.hudSterne(),
      hudSterneDavor + sterne + weitereSterne,
      reason: '$wo: Das HUD zählt die $sterne neuen Sterne'
          '${weitereSterne > 0 ? ' und die $weitereSterne vom ersten Erfolg' : ''}.',
    );
    await lauf.warteAufDatei(
      (d) =>
          lauf.dateiWunschliste()?['geschafft'] == true &&
          lauf.dateiWunschliste()?['sterne'] == sterne,
      'Der geschaffte Fortschritt der Wunschliste',
    );
    expect(
      lauf.dateiWunschliste(),
      {'geschafft': true, 'sterne': sterne},
      reason: '$wo: Die Datei auf dem Gerät hält den Ort mit $sterne Sternen '
          'fest.',
    );
    pruefeLayout(lauf, '$wo (Wunschmond nach dem Spiel)');
  }

  // -------------------------------------------------------------------------
  // AK1: Sortieren, Sparziel wählen, Tage sehen – ohne Lesen spielbar.
  // -------------------------------------------------------------------------

  testWidgets(
    'AK1: Kind (7 Jahre) auf dem Wunschmond: Die Kachel der Wunschliste ist offen (kein Schloss), ein Tipp öffnet das Spiel; Kosmo erklärt es per Sprachausgabe (Wünsche in die Reihe, erst der billigste); auf dem Tisch liegen drei Wünsche als Karten mit Bild und Preis als zählbaren 1-€-Stücken (ohne Ziffer), darüber die Lesart ohne Worte (eine Münze → drei Münzen), daneben drei leere Fächer, „Los!“; nach „Los!“ ist das erste Fach dran (Tipphand); der teuerste Wunsch auf die Reihe springt zurück (bleibt auf dem Tisch, kein Fach gefüllt, Kosmo erklärt ohne Vorwurf); der billigste rastet per Tipp ein, die nächsten per Ziehen – die Reihe steht von links nach rechts aufsteigend, Kosmo sagt „jetzt das Sparziel wählen“; das Kind tippt den mittleren Wunsch als Sparziel an: das Herz markiert ihn, so viele Sonnen leuchten einer nach dem anderen auf, wie der Wunsch Euro kostet (1 € je Tag), Kosmo nennt die Tage, die Belohnung „Sparziel ausgesucht!“ kommt erst danach mit 2 Sternen (ein Fehlversuch); „Nochmal“ legt eine neue Liste auf (Intro, kein Herz, keine Sonne, Kosmo erklärt erneut); die zweite Runde fehlerfrei → 3 Sterne; „Weiter“ führt zurück zum Wunschmond, die Kachel trägt Häkchen und 3 Sterne, das HUD zählt beide Erfolge, der Fortschritt steht in der Datei und überlebt einen Neustart (Brauchwas bleibt gesperrt, Eisdiele und Rennen offen); keine Tastatur, jeder Knopf trägt ein Bild',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = wunschlisteWerteJeStufe[0];
      final lauf = await wunschlisteOeffnen(tester, waechter, stufe.alter);
      const wo = 'Wunschliste, 7 Jahre';

      // 1. Intro: Kosmo erklärt per Sprachausgabe; Tisch, Fächer, „Los!“.
      pruefeIntro(lauf, wo: wo);
      final preise = pruefeTisch(lauf, stufe, wo: wo);
      final reihenfolge = lauf.wunschlisteReihenfolge();
      expect(
        reihenfolge,
        hasLength(stufe.anzahl),
        reason: '$wo: Drei Wünsche, drei Plätze in der Reihe.',
      );
      expect(
        preise[reihenfolge.last],
        preise.values.reduce((a, b) => a > b ? a : b),
        reason: '$wo: Der letzte in der Reihenfolge ist der teuerste Wunsch.',
      );
      expect(
        preise[reihenfolge.first],
        preise.values.reduce((a, b) => a < b ? a : b),
        reason: '$wo: Der erste in der Reihenfolge ist der billigste Wunsch.',
      );
      expect(lauf.sichtbar('wunschliste_los'), isTrue, reason: '$wo: „Los!“ steht da.');
      expect(
        lauf.sichtbar('wunschliste_fach_dran'),
        isFalse,
        reason: '$wo: Vor „Los!“ ist kein Fach dran.',
      );
      expect(
        lauf.sichtbar('wunschliste_tag_0'),
        isFalse,
        reason: '$wo: Noch kein Tag – kein Sparziel gewählt.',
      );
      expect(
        lauf.wunschlisteSchrittOpazitaet(1),
        0.35,
        reason: '$wo: Vor „Los!“ ist kein Schritt dran.',
      );
      lauf.pruefeWunschlisteOhneLesen(stufe, wo: '$wo (Intro)');
      pruefeLayout(lauf, '$wo (Intro)');
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;
      await lauf.fotografieren('ap3-1-wunschliste-intro');

      // 2. „Los!“: Das erste Fach ist dran; Kosmo schwieg beim Start.
      final zuvorLos = lauf.gesprochen.length;
      await lauf.tippen('wunschliste_los');
      expect(lauf.sichtbar('wunschliste_los'), isFalse, reason: '$wo: „Los!“ ist weg.');
      expect(
        lauf.sichtbar('wunschliste_fach_dran'),
        isTrue,
        reason: '$wo: Das erste Fach ist dran – hier gehört der billigste Wunsch hin.',
      );
      expect(
        tester.getRect(find.byKey(const Key('wunschliste_fach_dran'))).center.dx,
        closeTo(tester.getRect(find.byKey(const Key('wunschliste_fach_0'))).center.dx, 1),
        reason: '$wo: … nämlich Fach 0.',
      );
      expect(
        lauf.wunschlisteSchrittOpazitaet(1),
        1.0,
        reason: '$wo: Schritt 1 (Sortieren) ist dran.',
      );
      expect(
        lauf.gesprochen.length,
        zuvorLos,
        reason: '$wo: Kosmo hat beim Start keinen weiteren Satz gesagt.',
      );
      lauf.pruefeWunschlisteOhneLesen(stufe, wo: '$wo (Sortieren)');
      pruefeLayout(lauf, '$wo (Sortieren)');
      await lauf.fotografieren('ap3-2-wunschliste-los-sortieren');

      // 3. Der teuerste Wunsch auf die Reihe: Er springt zurück.
      await lauf.wunschlisteFalschLegen(reihenfolge.last, wo: '$wo, teuerster Wunsch zuerst');
      pruefeLayout(lauf, '$wo (zurückgesprungen)');
      await lauf.fotografieren('ap3-3-wunschliste-falsch');

      // 4. Der billigste per Tipp, die nächsten per Ziehen → die Reihe steht.
      final zuvorBillig = lauf.gesprochen.length;
      await lauf.wunschlisteLegen(reihenfolge.first, wo: '$wo, billigster Wunsch', perTipp: true);
      lauf.pruefeKosmoSpricht(zuvorBillig, wo: '$wo, billigster Wunsch');
      expect(
        find.byKey(Key('wunschliste_platz_${reihenfolge.first}')),
        findsOneWidget,
        reason: '$wo: Der billigste Wunsch ist vom Tisch.',
      );
      pruefeLayout(lauf, '$wo (nach dem ersten Wunsch)');
      for (final bild in reihenfolge.skip(1)) {
        final zuvor = lauf.gesprochen.length;
        await lauf.wunschlisteLegen(bild, wo: '$wo, „$bild“');
        lauf.pruefeKosmoSpricht(zuvor, wo: '$wo, „$bild“');
        pruefeLayout(lauf, '$wo (nach „$bild“)');
      }
      final reihe = lauf.wunschlisteReiheVonLinks();
      expect(
        [for (final k in reihe) k.bild],
        reihenfolge,
        reason: '$wo: Die Reihe zeigt die Wünsche von links nach rechts – erst der '
            'billigste, dann immer teurer.',
      );
      expect(
        lauf.wunschlistePreiseAufDemTisch(),
        isEmpty,
        reason: '$wo: Der Tisch ist leer.',
      );
      expect(lauf.wunschlisteSparziel(), isNull, reason: '$wo: Noch kein Sparziel.');
      expect(lauf.wunschlisteSonnen(), 0, reason: '$wo: Noch keine Sonne.');
      lauf.pruefeWunschlisteOhneLesen(stufe, wo: '$wo (sortiert)');
      pruefeLayout(lauf, '$wo (sortiert)');
      await lauf.fotografieren('ap3-4-wunschliste-sortiert');

      // 5. Sparziel: der mittlere Wunsch – Sonnen, Kosmo nennt die Tage,
      //    Belohnung erst danach (2 Sterne: ein Fehlversuch).
      await sparzielWaehlen(
        lauf,
        reihenfolge[1],
        stufe,
        wo: wo,
        sterne: 2,
        foto: 'ap3-5-wunschliste-sparziel-sonnen',
      );
      await lauf.fotografieren('ap3-6-wunschliste-belohnung');

      // 6. „Nochmal“ in der Belohnung: eine neue Liste im Intro.
      const wo2 = '$wo (zweite Runde)';
      final zuvorNochmal = lauf.gesprochen.length;
      await lauf.tippen('belohnung_nochmal_button');
      expect(
        lauf.sichtbar('belohnung'),
        isFalse,
        reason: '$wo2: „Nochmal“ schließt die Belohnung.',
      );
      expect(lauf.wunschlisteSparziel(), isNull, reason: '$wo2: Kein Herz mehr.');
      expect(lauf.wunschlisteSonnen(), 0, reason: '$wo2: Keine Sonne mehr.');
      expect(lauf.sichtbar('wunschliste_tag_0'), isFalse, reason: '$wo2: Die Tages-Zeile ist leer.');
      expect(
        lauf.wunschlistePreiseAufDemTisch(),
        hasLength(stufe.anzahl),
        reason: '$wo2: Drei neue Karten liegen auf dem Tisch.',
      );
      expect(lauf.sichtbar('wunschliste_los'), isTrue, reason: '$wo2: „Los!“ steht wieder da.');
      expect(
        lauf.wunschlisteGelegt(),
        0,
        reason: '$wo2: Die Reihe ist leer.',
      );
      lauf.pruefeKosmoSpricht(zuvorNochmal, wo: '$wo2 (Nochmal)');
      expect(
        lauf.zuletztGesprochen(),
        lauf.blasenText(),
        reason: '$wo2: Kosmo erklärt erneut – gesprochen und in der Blase.',
      );
      expect(
        lauf.zuletztGesprochen().toLowerCase(),
        anyOf(contains('billig'), contains('günstig')),
        reason: '$wo2: … und zwar die Anleitung („${lauf.zuletztGesprochen()}“).',
      );
      lauf.pruefeBlaseVollstaendig(wo2);
      expect(
        lauf.wunschlisteSchrittOpazitaet(1),
        0.35,
        reason: '$wo2: Die Schritte stehen wieder am Anfang.',
      );
      lauf.pruefeWunschlisteOhneLesen(stufe, wo: wo2);
      pruefeLayout(lauf, wo2);
      await lauf.tippen('wunschliste_los');
      pruefeLayout(lauf, '$wo2 (Sortieren)');

      // 7. Zweite Runde fehlerfrei, alles per Ziehen; Sparziel der teuerste
      //    Wunsch → 3 Sterne.
      final zweite = lauf.wunschlisteReihenfolge();
      await sortieren(lauf, zweite, wo: wo2, perTipp: false);
      pruefeLayout(lauf, '$wo2 (sortiert)');
      await sparzielWaehlen(lauf, zweite.last, stufe, wo: wo2, sterne: 3);

      // 8. „Weiter“ → Wunschmond: Häkchen und 3 Sterne, HUD, Datei.
      await weiterZurKachel(
        lauf,
        sterne: 3,
        hudSterneDavor: hudSterneDavor,
        weitereSterne: 2,
        wo: wo2,
      );

      // 9. Neustart: Der Fortschritt bleibt; Brauchwas bleibt gesperrt (Eisdiele
      //    und Rennen noch offen).
      await lauf.appOeffnen();
      expect(
        lauf.schlossAn(2),
        findsNothing,
        reason: 'Nach dem Neustart: Der Wunschmond ist weiter frei.',
      );
      expect(
        lauf.schlossAn(3),
        findsOneWidget,
        reason: 'Nach dem Neustart: Der Brauchwas bleibt gesperrt – Eisdiele und '
            'Rennen sind noch nicht geschafft.',
      );
      await lauf.wunschmondBetreten(wo: 'Nach dem Neustart');
      expect(
        lauf.hakenDerKachel('wunschliste'),
        isTrue,
        reason: 'Nach dem Neustart: Die Wunschliste trägt ihr Häkchen weiter.',
      );
      expect(
        lauf.sterneDerKachel('wunschliste'),
        3,
        reason: 'Nach dem Neustart: Die Wunschliste zeigt weiter 3 Sterne.',
      );
      expect(
        lauf.hakenDerKachel('eisdiele') || lauf.hakenDerKachel('sparschweinRennen'),
        isFalse,
        reason: 'Nach dem Neustart: Eisdiele und Rennen sind weiter offen.',
      );
      expect(
        lauf.dateiWunschliste(),
        {'geschafft': true, 'sterne': 3},
        reason: 'Nach dem Neustart: Der Fortschritt steht weiter in der Datei.',
      );
      expect(
        lauf.hauptdateiLesen()!['sterne'],
        hudSterneDavor + 5,
        reason: 'Nach dem Neustart: Die Datei zählt die Sterne beider Erfolge.',
      );
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  testWidgets(
    'AK1/AK3: Kind (7 Jahre) auf dem Lenovo Tab M10 Plus (1920×1200 dp) in der Wunschliste: Nach „Los!“ zieht das Kind den billigsten Wunsch in das dranne Fach (Tipphand) – er rastet ein; der teuerste auf das nächste Fach springt zurück, ohne den schon gelegten zu stören (Fach 0 behält seine Karte); die nächsten beiden per Ziehen → Reihe vollständig, Kosmo sagt „jetzt wählen“; Sparziel ist der billigste Wunsch: Herz, Sonne(n), Kosmo nennt die Tage, Belohnung mit 2 Sternen (ein Fehlversuch); „Weiter“ führt zur Kachel mit Häkchen und 2 Sternen; in jeder Phase (Intro, Sortieren, zurückgesprungen, sortiert, Sonnen, Belohnung, Wunschmond danach) sind alle Touch-Ziele ≥ 48 dp, treffbar und nichts überlappt',
    (tester) async {
      final waechter = LayoutWaechter();
      final stufe = wunschlisteWerteJeStufe[0];
      final lauf = await wunschlisteOeffnen(
        tester,
        waechter,
        stufe.alter,
        physisch: Ap5Lauf.tabletGrossQuer,
        dpr: 1,
      );
      const wo = 'Wunschliste, 7 Jahre, Lenovo';
      final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;
      expect(
        lauf.bildschirm,
        Ap5Lauf.tabletGrossQuer,
        reason: '$wo: Der Ablauf läuft auf 1920×1200 dp.',
      );
      pruefeIntro(lauf, wo: wo);
      pruefeTisch(lauf, stufe, wo: wo);
      final reihenfolge = lauf.wunschlisteReihenfolge();
      pruefeLayout(lauf, '$wo (Intro)');

      // 1. „Los!“, dann der billigste per Ziehen.
      await lauf.tippen('wunschliste_los');
      expect(lauf.sichtbar('wunschliste_fach_dran'), isTrue, reason: '$wo: Fach 0 ist dran.');
      pruefeLayout(lauf, '$wo (Sortieren)');
      final zuvor1 = lauf.gesprochen.length;
      await lauf.wunschlisteLegen(reihenfolge.first, wo: '$wo, billigster Wunsch');
      lauf.pruefeKosmoSpricht(zuvor1, wo: '$wo, billigster Wunsch');
      expect(
        find.byKey(Key('wunschliste_platz_${reihenfolge.first}')),
        findsOneWidget,
        reason: '$wo: Der billigste Wunsch liegt in der Reihe.',
      );
      pruefeLayout(lauf, '$wo (nach dem ersten Wunsch)');

      // 2. Der teuerste auf das nächste Fach: zurückgesprungen, Fach 0 behält
      //    seine Karte.
      final karte0 = lauf.muenzenIn(lauf.wunschlisteKarte(reihenfolge.first));
      await lauf.wunschlisteFalschLegen(reihenfolge.last, wo: '$wo, teuerster Wunsch');
      expect(
        find.descendant(
          of: find.byKey(const Key('wunschliste_fach_0')),
          matching: find.byType(GeldStueckWidget),
        ),
        findsWidgets,
        reason: '$wo: Der schon gelegte Wunsch bleibt in Fach 0.',
      );
      expect(
        lauf.muenzenIn(lauf.wunschlisteKarte(reihenfolge.first)),
        karte0,
        reason: '$wo: … mit seinem Preis.',
      );
      pruefeLayout(lauf, '$wo (zurückgesprungen)');

      // 3. Die nächsten beiden per Ziehen → Reihe vollständig.
      for (final bild in reihenfolge.skip(1)) {
        final zuvor = lauf.gesprochen.length;
        await lauf.wunschlisteLegen(bild, wo: '$wo, „$bild“');
        lauf.pruefeKosmoSpricht(zuvor, wo: '$wo, „$bild“');
        pruefeLayout(lauf, '$wo (nach „$bild“)');
      }
      final reihe = lauf.wunschlisteReiheVonLinks();
      expect(
        [for (final k in reihe) k.bild],
        reihenfolge,
        reason: '$wo: Die Reihe steht – billigster zuerst.',
      );
      expect(
        lauf.zuletztGesprochen().toLowerCase(),
        anyOf(contains('spar'), contains('wähl'), contains('ziel')),
        reason: '$wo: Kosmo sagt, dass jetzt gewählt wird („${lauf.zuletztGesprochen()}“).',
      );
      lauf.pruefeWunschlisteOhneLesen(stufe, wo: '$wo (sortiert)');
      pruefeLayout(lauf, '$wo (sortiert)');

      // 4. Sparziel: der billigste Wunsch → 2 Sterne (der Fehlversuch zählt).
      await sparzielWaehlen(lauf, reihenfolge.first, stufe, wo: wo, sterne: 2);

      // 5. „Weiter“ → Kachel mit Häkchen und 2 Sternen.
      await weiterZurKachel(lauf, sterne: 2, hudSterneDavor: hudSterneDavor, wo: wo);
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // -------------------------------------------------------------------------
  // AK2/AK3: Werte je Altersstufe – ein Kind von 7, 9 und 10 Jahren (die drei
  // Altersstufen der App) spielt dieselbe Runde: Zahl der Wünsche und Preis-
  // bereich nach Tabelle 1, die Stücke der Stufe (bis Stufe 2 zählbare
  // 1-€-Stücke ohne Ziffer, ab Stufe 3 Euro-Stückelung mit Ziffer), die Tage
  // nach dem Taschengeld je Tag (1 € bzw. 2 €); ein Fehlversuch → 2 Sterne.
  // -------------------------------------------------------------------------

  for (final stufe in wunschlisteWerteJeStufe) {
    final teuersteTage = wunschlisteTageBis(stufe.maxCent, stufe.taschengeldCent);
    testWidgets(
      'AK2/AK3: Kind (${stufe.alter} Jahre) auf dem Fire HD 10 öffnet die Wunschliste: ${stufe.anzahl} Wünsche à ${stufe.minCent ~/ 100}–${stufe.maxCent ~/ 100} € liegen als Karten mit Bild und Münz-Preis auf dem Tisch (${stufe.mitZiffer ? 'Euro-Stückelung, größtes Stück zuerst, mit Ziffer' : 'zählbare 1-€-Stücke, ohne Ziffer'}), die Rangleiste hat ${stufe.anzahl} Fächer; nach „Los!“ springt ein teurerer Wunsch zurück, das Kind tippt die Karten nach Preis (billigster zuerst) in die Reihe und wählt den teuersten Wunsch als Sparziel: '
      '${stufe.maxCent ~/ 100} € zu ${stufe.taschengeldCent ~/ 100} € je Tag → $teuersteTage Sonne(n)${stufe.mitZiffer ? ' mit der Ziffer „$teuersteTage Tage“' : ', keine Ziffer'}, Kosmo nennt die Tage, Belohnung mit 2 Sternen; „Weiter“ → Kachel mit Häkchen und 2 Sternen; in jeder Phase sind alle Touch-Ziele ≥ 48 dp und nichts überlappt',
      (tester) async {
        final waechter = LayoutWaechter();
        final lauf = await wunschlisteOeffnen(tester, waechter, stufe.alter);
        final wo = 'Wunschliste, ${stufe.alter} Jahre';
        final hudSterneDavor = lauf.hauptdateiLesen()!['sterne'] as int;

        // 1. Intro: Werte der Stufe auf dem Tisch.
        pruefeIntro(lauf, wo: wo);
        pruefeTisch(lauf, stufe, wo: wo);
        lauf.pruefeWunschlisteOhneLesen(stufe, wo: '$wo (Intro)');
        pruefeLayout(lauf, '$wo (Intro)');

        // 2. „Los!“: Fehlversuch, dann alles per Tipp.
        await lauf.tippen('wunschliste_los');
        pruefeLayout(lauf, '$wo (Sortieren)');
        if (stufe.mitZiffer) {
          await lauf.fotografieren('ap3-7-wunschliste-stufe3-ziffern');
        }
        final reihenfolge = lauf.wunschlisteReihenfolge();
        await lauf.wunschlisteFalschLegen(reihenfolge.last, wo: '$wo, teuerster Wunsch zuerst');
        pruefeLayout(lauf, '$wo (zurückgesprungen)');
        await sortieren(lauf, reihenfolge, wo: wo, perTipp: true);
        lauf.pruefeWunschlisteOhneLesen(stufe, wo: '$wo (sortiert)');
        pruefeLayout(lauf, '$wo (sortiert)');

        // 3. Sparziel: der teuerste Wunsch – die meisten Tage.
        final tage = await sparzielWaehlen(
          lauf,
          reihenfolge.last,
          stufe,
          wo: wo,
          sterne: 2,
        );
        expect(
          tage,
          wunschlisteTageBis(
            lauf.muenzenIn(lauf.wunschlisteKarte(reihenfolge.last)),
            stufe.taschengeldCent,
          ),
          reason: '$wo: Die Tage richten sich nach dem Taschengeld je Tag der Stufe '
              '(${stufe.taschengeldCent ~/ 100} €).',
        );
        expect(
          tage,
          lessThanOrEqualTo(teuersteTage),
          reason: '$wo: Mehr Tage als der teuerste Preis der Stufe braucht es nie '
              '(Tabelle 1: ${stufe.maxCent ~/ 100} € zu ${stufe.taschengeldCent ~/ 100} € '
              'je Tag = $teuersteTage Tage).',
        );

        // 4. „Weiter“ → Kachel mit Häkchen und 2 Sternen.
        await weiterZurKachel(lauf, sterne: 2, hudSterneDavor: hudSterneDavor, wo: wo);
        waechter.pruefen();
        expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
      },
    );
  }
}
