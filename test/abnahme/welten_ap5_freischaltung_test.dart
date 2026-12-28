import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';

import 'ui_kit.dart' show LayoutWaechter;
import 'welten_ap5_kit.dart';

/// Abnahme AP5 (Issue „Sechs neue Welten, Fortschritt je Welt, Raketenteile
/// und Schwierigkeit nach Alter“) – Weltenreihenfolge, Freischaltung und
/// gesperrte Planeten.
///
/// - AK2: „Die nächste Welt schaltet frei, sobald alle drei Orte der
///   aktuellen Welt mindestens einmal geschafft sind.“
///
/// Ob ein Planet frei oder gesperrt ist, lesen die Tests an dem, was das
/// Kind sieht und hört: dem Schloss auf dem Planeten und dem Satz, den
/// Kosmo beim Antippen sagt (gesperrt: was noch fehlt; frei: seine Begrüßung
/// zur Welt).
///
/// Gespielt wie von einem Kind auf dem Fire HD 10 – mit der echten App und
/// der echten Datei-Persistenz in einem echten Temporärverzeichnis als
/// „Gerätespeicher“:
///
/// 1. Ein neues Kind spielt die drei Orte der bisherigen Welt in anderer
///    Reihenfolge und wiederholt einen davon: Der Wunschmond wird erst frei,
///    als der dritte **verschiedene** Ort geschafft ist – und nur er. Nach
///    einem Neustart ist er weiter frei.
/// 2. Ein Bestandskind (Alter Spielstand von vor der Welt-Struktur): Die
///    bereits gespielten Minispiele zählen als geschafft (R8) – der
///    Wunschmond ist sofort frei.
/// 3. Die Regel gilt für jede Welt der Kette: Ist auch der Wunschmond
///    vollständig geschafft, schaltet genau Brauchwas frei.
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium.
void main() {
  autoUpdateGoldenFiles = true;

  /// Die geschafften Orte der bisherigen Welt, die in der Datei auf dem
  /// „Gerät“ stehen.
  Set<String> dateiOrte(Ap5Lauf lauf) =>
      lauf.dateiGeschaffteOrte(WeltId.welt1);

  /// Prüft am Bildschirm, welche der sieben Planeten frei sind: [frei] sind
  /// die Stellen ohne Schloss, alle übrigen tragen ihr Schloss.
  void pruefeFreie(Ap5Lauf lauf, {required Set<int> frei, required String wo}) {
    expect(
      lauf.planeten(),
      hasLength(7),
      reason: '$wo: Die Leiste zeigt weiter sieben Planeten.',
    );
    for (var stelle = 1; stelle <= 7; stelle++) {
      expect(
        lauf.schlossAn(stelle),
        frei.contains(stelle) ? findsNothing : findsOneWidget,
        reason:
            '$wo: Der Planet an Stelle $stelle ist '
            '${frei.contains(stelle) ? 'frei (kein Schloss)' : 'gesperrt (Schloss)'}.',
      );
    }
  }

  /// Das Kind tippt den gesperrten Planeten an [stelle] an: Kosmo sagt
  /// kindgerecht, was fehlt – in der Welt [aktuelleWelt] noch [fehlende]
  /// Orte –, denselben Satz, der in der Sprechblase steht.
  Future<void> pruefeGesperrtHinweis(
    Ap5Lauf lauf, {
    required int stelle,
    required int fehlende,
    required int aktuelleWelt,
    required String wo,
  }) async {
    final zuvor = lauf.gesprochen.length;
    await lauf.planetAntippen(stelle);
    final satz = lauf.blasenText();
    expect(
      lauf.gesprochen.length,
      zuvor + 1,
      reason: '$wo: Kosmo antwortet auf das Antippen mit einem Satz.',
    );
    expect(
      lauf.zuletztGesprochen(),
      satz,
      reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht.',
    );
    expect(
      satzNenntPlanet(satz, stelle),
      isTrue,
      reason: '$wo: Kosmo nennt den angetippten Planeten beim Namen.',
    );
    expect(
      hinweisNenntNurDieseZahl(satz, fehlende),
      isTrue,
      reason:
          '$wo: Der Hinweis sagt, dass noch $fehlende Ort(e) fehlen – nicht '
          'mehr und nicht weniger (Satz: „$satz“).',
    );
    expect(
      hinweisNenntAktuelleWelt(satz, aktuelleWelt: aktuelleWelt),
      isTrue,
      reason: '$wo: Der Hinweis nennt die Welt, an der noch etwas fehlt.',
    );
    expect(
      hinweisIstSauber(satz),
      isTrue,
      reason: '$wo: Der Hinweis ist kindgerecht (Satz: „$satz“).',
    );
    lauf.pruefeBlaseVollstaendig(wo);
    expect(
      lauf.schlossAn(stelle),
      findsOneWidget,
      reason: '$wo: Der Planet bleibt gesperrt.',
    );
  }

  testWidgets(
    'AK2: Neues Kind (7) spielt die bisherige Welt – erst die Bank, dann die Geldstadt, dann die Geldstadt noch einmal: der Wunschmond bleibt gesperrt, und Kosmo zählt mit, was fehlt (noch drei, noch zwei, noch einen Ort); sobald der Einkaufsladen als dritter verschiedener Ort geschafft ist, ist der Wunschmond frei (kein Schloss, volle Farbe) – die fünf Planeten dahinter weiter gesperrt; Kosmo begrüßt zum Wunschmond, und nach einem Neustart ist alles so geblieben',
    (tester) async {
      final lauf = Ap5Lauf.starten(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      await lauf.neuesKind(7);

      // 1. Am Anfang ist nur die bisherige Welt frei; im Wunschmond fehlen
      //    noch alle drei Orte.
      pruefeFreie(lauf, frei: {1}, wo: 'Neues Kind in der Übersicht');
      await pruefeGesperrtHinweis(
        lauf,
        stelle: 2,
        fehlende: 3,
        aktuelleWelt: 1,
        wo: 'Am Anfang',
      );
      expect(dateiOrte(lauf), isEmpty, reason: 'Noch ist kein Ort geschafft.');

      // 2. Erster Ort: Sparabenteuer (Bank) – beliebige Reihenfolge.
      await lauf.sparabenteuerSpielen();
      await lauf.levelFeierWegWennDa();
      await lauf.warteAufDatei(
        (d) => dateiOrte(lauf).contains(Welt1Orte.bank),
        'Der Fortschritt der Bank',
      );
      expect(dateiOrte(lauf), {Welt1Orte.bank});
      pruefeFreie(lauf, frei: {1}, wo: 'Nach der Bank (1 von 3 Orten)');
      await pruefeGesperrtHinweis(
        lauf,
        stelle: 2,
        fehlende: 2,
        aktuelleWelt: 1,
        wo: 'Nach der Bank',
      );

      // 3. Zweiter Ort: Geldstadt – es fehlt noch einer.
      await lauf.geldstadtSpielen();
      await lauf.levelFeierWegWennDa();
      await lauf.warteAufDatei(
        (d) => dateiOrte(lauf).contains(Welt1Orte.geldstadt),
        'Der Fortschritt der Geldstadt',
      );
      expect(dateiOrte(lauf), {Welt1Orte.bank, Welt1Orte.geldstadt});
      pruefeFreie(
        lauf,
        frei: {1},
        wo: 'Nach der Geldstadt (2 von 3 Orten)',
      );
      await pruefeGesperrtHinweis(
        lauf,
        stelle: 2,
        fehlende: 1,
        aktuelleWelt: 1,
        wo: 'Nach der Geldstadt',
      );

      // 4. Wiederholung zählt nicht als dritter Ort: Die Geldstadt noch
      //    einmal – der Einkaufsladen fehlt weiterhin. (Mit 120 XP feiert
      //    die Übersicht den Level-Aufstieg; das Kind tippt „Weiter“.)
      await lauf.geldstadtSpielen();
      await lauf.levelFeierWegWennDa();
      await lauf.warteAufDatei(
        (d) => (d['xp'] as int) >= 120,
        'Die Belohnung der wiederholten Geldstadt',
      );
      expect(
        dateiOrte(lauf),
        {Welt1Orte.bank, Welt1Orte.geldstadt},
        reason: 'AK2: Eine Wiederholung ersetzt den fehlenden dritten Ort '
            'nicht.',
      );
      pruefeFreie(
        lauf,
        frei: {1},
        wo: 'Nach der wiederholten Geldstadt (weiter 2 von 3)',
      );
      await pruefeGesperrtHinweis(
        lauf,
        stelle: 2,
        fehlende: 1,
        aktuelleWelt: 1,
        wo: 'Nach der wiederholten Geldstadt',
      );

      // 5. Dritter verschiedener Ort: Einkaufsladen – sofort frei.
      await lauf.einkaufsladenSpielen();
      await lauf.levelFeierWegWennDa();
      await lauf.warteAufDatei(
        (d) => dateiOrte(lauf).contains(Welt1Orte.einkaufsladen),
        'Der Fortschritt des Einkaufsladens',
      );
      expect(
        dateiOrte(lauf),
        {Welt1Orte.bank, Welt1Orte.geldstadt, Welt1Orte.einkaufsladen},
        reason: 'Alle drei Orte der bisherigen Welt stehen in der Datei.',
      );
      pruefeFreie(lauf, frei: {1, 2}, wo: 'Nach dem dritten Ort');
      for (var stelle = 3; stelle <= 7; stelle++) {
        expect(
          lauf.schlossAn(stelle),
          findsOneWidget,
          reason:
              'AK2: Nur die nächste Welt schaltet frei – der Planet an '
              'Stelle $stelle bleibt gesperrt.',
        );
      }
      // Der freie Wunschmond zeigt seine Farbe in voller Stärke.
      final bild = await lauf.bildaufnahme();
      final voll = bildpunkt(planetenDerSpezifikation[1].farbe!);
      final farbe = await lauf.scheibenFarbe(2, bild);
      expect(
        farbAbstand(farbe, voll),
        lessThanOrEqualTo(6),
        reason:
            'Nach dem dritten Ort leuchtet der Wunschmond in seiner Farbe '
            '(${hex(voll)}) statt gedimmt – gemessen ${hex(farbe)}.',
      );
      await lauf.fotografieren('ap5-wunschmond-frei-nach-drei-orten');

      // 6. Das Kind betritt den freien Wunschmond: Kosmo begrüßt zur Welt,
      //    kein Sperr-Hinweis mehr.
      final zuvor = lauf.gesprochen.length;
      await lauf.planetAntippen(2);
      final begruessung = lauf.blasenText();
      expect(lauf.gesprochen.length, zuvor + 1, reason: 'Kosmo antwortet.');
      expect(
        lauf.zuletztGesprochen(),
        begruessung,
        reason: 'Kosmo sagt per Sprachausgabe, was in der Blase steht.',
      );
      expect(
        begruessung.contains('Wunschmond'),
        isTrue,
        reason: 'Kosmo begrüßt zum Wunschmond (Satz: „$begruessung“).',
      );
      expect(
        genannteFehlendeOrte(begruessung) > 0 ||
            begruessung.contains('noch geschlossen'),
        isFalse,
        reason:
            'AK2: Vom freien Wunschmond sagt Kosmo keinen Sperr-Hinweis '
            '(Satz: „$begruessung“).',
      );
      await lauf.fotografieren('ap5-wunschmond-vorgestellt');

      // 7. Dahinter geht es weiter zu: Kosmo nennt jetzt den Wunschmond als
      //    die Welt, an der noch alle drei Orte fehlen.
      await pruefeGesperrtHinweis(
        lauf,
        stelle: 3,
        fehlende: 3,
        aktuelleWelt: 2,
        wo: 'Nach dem dritten Ort, Brauchwas',
      );
      waechter.pruefen();

      // 8. Neustart: Die Freischaltung kommt aus dem gespeicherten
      //    Fortschritt zurück.
      await lauf.appOeffnen();
      expect(
        find.byKey(const Key('alters_abfrage_screen')),
        findsNothing,
        reason: 'Mit Alter im Spielstand startet die App direkt.',
      );
      pruefeFreie(lauf, frei: {1, 2}, wo: 'Nach dem Neustart');
      expect(
        dateiOrte(lauf),
        {Welt1Orte.bank, Welt1Orte.geldstadt, Welt1Orte.einkaufsladen},
        reason: 'Der Fortschritt der drei Orte steht weiter in der Datei.',
      );
      for (final ort in Welt1Orte.alle) {
        expect(
          find.byKey(Key('ort_karte_$ort')),
          findsOneWidget,
          reason:
              'Nach dem Neustart steht das Kind wieder in der bisherigen '
              'Welt (Ort „$ort“).',
        );
      }
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  testWidgets(
    'AK2: Bestandskind mit altem Spielstand (Version 1, ohne Welt-Struktur: 5 Sterne, 130 XP) öffnet die aktualisierte App und tippt sein Alter an: Die drei bereits gespielten Minispiele zählen als geschafft – der Wunschmond ist sofort frei, die fünf Planeten dahinter gesperrt; nach einem Neustart ist es unverändert',
    (tester) async {
      final lauf = Ap5Lauf.starten(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      lauf.hauptdateiSchreiben(lauf.altstand());
      expect(
        lauf.hauptdateiLesen()!.containsKey('fortschritt'),
        isFalse,
        reason: 'Vorab: Der alte Stand hat keine Welt-Struktur.',
      );

      // 1. Die aktualisierte App öffnen: Kosmo fragt das Alter, dann steht
      //    das Kind in der Übersicht – die nächste Welt ist frei.
      await lauf.bestandskindOeffnen(9);
      pruefeFreie(lauf, frei: {1, 2}, wo: 'Bestandskind nach dem Update');
      expect(
        dateiOrte(lauf),
        {Welt1Orte.geldstadt, Welt1Orte.einkaufsladen, Welt1Orte.bank},
        reason:
            'AK2 (R8): Die bereits gespielten Minispiele zählen als '
            'geschafft – alle drei Orte der bisherigen Welt stehen in der '
            'Datei.',
      );
      await lauf.fotografieren('ap5-altstand-wunschmond-frei');
      await pruefeGesperrtHinweis(
        lauf,
        stelle: 3,
        fehlende: 3,
        aktuelleWelt: 2,
        wo: 'Bestandskind nach dem Update, Brauchwas',
      );

      // 2. Neustart: unverändert.
      await lauf.appOeffnen();
      pruefeFreie(lauf, frei: {1, 2}, wo: 'Bestandskind nach dem Neustart');
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  testWidgets(
    'AK2: Kind, das die bisherige Welt und den Wunschmond vollständig geschafft hat (Spielstand auf dem Gerät): genau Brauchwas schaltet als Nächstes frei, Schnäppchen-Stern, Fleißstern, Zinsinsel und Herzstern bleiben gesperrt, und Kosmo sagt, dass auf Brauchwas noch drei Orte fehlen',
    (tester) async {
      final lauf = Ap5Lauf.starten(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      lauf.hauptdateiSchreiben(
        lauf.standMitWelten(fertig: [WeltId.welt1, WeltId.wunschmond]),
      );
      await lauf.bestandskindOeffnen(8);

      pruefeFreie(lauf, frei: {1, 2, 3}, wo: 'Bisherige Welt und Wunschmond geschafft');
      // (Kein Bildschirmfoto: derselbe Hinweis in der Variante „Auf dem …“
      // zeigt schon die AK3-Abnahme; das Paket bleibt bei acht Bildern.)
      await pruefeGesperrtHinweis(
        lauf,
        stelle: 4,
        fehlende: 3,
        aktuelleWelt: 3,
        wo: 'Bisherige Welt und Wunschmond geschafft, Schnäppchen-Stern',
      );
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );
}
