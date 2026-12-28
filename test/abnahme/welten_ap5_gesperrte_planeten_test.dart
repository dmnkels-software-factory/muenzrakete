import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart' show Symbol;

import 'ui_kit.dart'
    show
        LayoutWaechter,
        pruefeBedienbarkeit,
        pruefeKeineUeberlappung,
        pumpeFuerGolden;
import 'welten_ap5_kit.dart';

/// Abnahme AP5 (Issue „Sechs neue Welten, Fortschritt je Welt, Raketenteile
/// und Schwierigkeit nach Alter“) – Weltenreihenfolge, Freischaltung und
/// gesperrte Planeten.
///
/// - AK3: „Gesperrte Planeten sind sichtbar, klar gesperrt (Schloss) und
///   zeigen kindgerecht, was noch fehlt.“
/// - AK4: „Antippt das Kind einen gesperrten Planeten, sagt Kosmo per
///   Sprachausgabe, was noch fehlt.“
///
/// Was „klar gesperrt“ und „kindgerecht“ heißt, nehmen die Tests aus der
/// Spezifikation und dem Entwurf, nicht aus dem Code:
///
/// - sichtbar: jeder der sechs gesperrten Planeten steht vollständig auf dem
///   Bildschirm, ist treffbar und mindestens 48 dp groß (R2: „gesperrte
///   Planeten sind sichtbar“);
/// - klar gesperrt: das Schloss ist als Bild wirklich zu sehen, und der
///   Planet ist abgedunkelt – im Entwurf auf 55 % –, behält aber seine Farbe;
/// - was noch fehlt: Kosmos Satz in der Sprechblase nennt die Zahl der
///   offenen Orte und die Welt, in der sie liegen, ohne Vorwurf und ohne
///   stehengebliebenen Platzhalter (A5: „Auf dem Wunschmond musst du noch
///   zwei Orte schaffen.“);
/// - Sprachausgabe: derselbe Satz geht an den Sprachdienst der App (in den
///   Tests eine Aufzeichnung) – und das bei jedem Antippen neu.
/// - aktuell (Review zu PR #71, R2 „nennen kindgerecht, was fehlt“): Nach
///   jedem geschafften Ort zählt der Hinweis in Blase und Sprachausgabe mit
///   (drei → zwei → ein Ort), ohne dass das Kind den Planeten neu antippt;
///   ist der Planet frei, steht und klingt kein Sperr-Satz mehr neben ihm.
///
/// Gespielt wie von einem Kind auf dem Fire HD 10 – mit der echten App und
/// der echten Datei-Persistenz in einem echten Temporärverzeichnis als
/// „Gerätespeicher“.
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium.
void main() {
  autoUpdateGoldenFiles = true;

  /// Deckkraft, mit der ein gesperrter Planet im Entwurf gezeichnet wird
  /// („auf 55 % abgedunkelt“) – mit Luft nach beiden Seiten: deutlich
  /// dunkler als frei, aber noch klar zu erkennen.
  const gesperrtDeckkraftMin = 0.40;
  const gesperrtDeckkraftMax = 0.70;

  testWidgets(
    'AK3: Neues Kind (7) in der Übersicht auf dem Fire HD 10: Die sechs gesperrten Planeten sind vollständig zu sehen, treffbar und tragen ein sichtbares Schloss; sie sind deutlich abgedunkelt und zeigen dabei weiter ihre Farbe, die bisherige Welt nicht; tippt das Kind den Wunschmond an, steht in Kosmos Sprechblase kindgerecht, was fehlt – in der bisherigen Welt noch alle drei Orte –, und die Übersicht bleibt bedienbar',
    (tester) async {
      final lauf = Ap5Lauf.starten(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      await lauf.neuesKind(7);
      const wo = 'Neues Kind in der Übersicht';
      expect(lauf.planeten(), hasLength(7), reason: 'Sieben Planeten.');

      // 1. Sichtbar: jeder Planet vollständig auf dem Bildschirm, treffbar,
      //    mindestens 48 dp, ohne Text.
      final bildschirm = Offset.zero & lauf.bildschirm;
      final bild = await lauf.bildaufnahme();
      for (var stelle = 1; stelle <= 7; stelle++) {
        final rect = lauf.rechteck(lauf.planet(stelle));
        expect(
          bildschirm.contains(rect.topLeft) &&
              bildschirm.contains(rect.bottomRight),
          isTrue,
          reason:
              'AK3 (R2): Der Planet an Stelle $stelle ist vollständig '
              'sichtbar – gesperrte Planeten bleiben zu sehen.',
        );
        expect(
          lauf.planetFinder(stelle).hitTestable(),
          findsOneWidget,
          reason:
              'AK3: Der Planet an Stelle $stelle ist treffbar – das Kind '
              'kann ihn antippen.',
        );
        expect(
          rect.width,
          greaterThanOrEqualTo(48),
          reason: 'AK3: Der Planet an Stelle $stelle ist mindestens 48 dp '
              'breit (R10).',
        );
        expect(
          rect.height,
          greaterThanOrEqualTo(48),
          reason: 'AK3: Der Planet an Stelle $stelle ist mindestens 48 dp '
              'hoch (R10).',
        );
        expect(
          lauf.textAn(stelle),
          findsNothing,
          reason:
              'AK3: Auf dem Planeten an Stelle $stelle steht kein Text – '
              'gesperrt oder frei ist ohne Lesen zu sehen.',
        );
      }

      // 2. Die bisherige Welt steht offen da: kein Schloss, dafür die Rakete
      //    – frei und gesperrt unterscheiden sich ohne Lesen.
      expect(
        lauf.schlossAn(1),
        findsNothing,
        reason: 'AK3: Die bisherige Welt ist nicht gesperrt.',
      );
      expect(
        lauf.symbolAn(1, Symbol.rakete),
        findsOneWidget,
        reason: 'AK3: Die freie bisherige Welt zeigt die Rakete.',
      );

      // 3. Klar gesperrt: Schloss als Bild, wirklich zu sehen; der Planet
      //    ist abgedunkelt und behält seine Farbe.
      for (var stelle = 2; stelle <= 7; stelle++) {
        final name = planetenDerSpezifikation[stelle - 1].name;
        final karte = lauf.rechteck(lauf.planet(stelle));
        expect(
          lauf.schlossAn(stelle),
          findsOneWidget,
          reason: 'AK3: „$name“ trägt sein Schloss.',
        );
        final schloss = tester.getRect(lauf.schlossAn(stelle));
        expect(
          karte.contains(schloss.topLeft) && karte.contains(schloss.bottomRight),
          isTrue,
          reason: 'AK3: Das Schloss von „$name“ liegt ganz auf dem Planeten.',
        );
        final sichtbar = await lauf.sichtbarerAnteil(
          bild,
          schloss,
          abstand: 20,
        );
        expect(
          sichtbar,
          greaterThanOrEqualTo(0.10),
          reason:
              'AK3: Das Schloss auf „$name“ ist auf dem Bildschirm zu '
              'sehen ($sichtbar seiner Fläche heben sich vom Planeten ab).',
        );
        // Das Schloss steht an Stelle der Rakete (A5: „gedimmter Planet mit
        // Schloss-Symbol“) – die freie Welt trägt die Rakete, nicht das
        // Schloss; die gesperrten tragen kein Rakete- und kein Stern-Symbol.
        expect(
          lauf.symbolAn(stelle, Symbol.rakete),
          findsNothing,
          reason: 'AK3: Auf dem gesperrten „$name“ steht keine Rakete – das '
              'Schloss allein zeigt: noch zu.',
        );
        expect(
          lauf.symbolAn(stelle, Symbol.stern),
          findsNothing,
          reason: 'AK3: Auf dem gesperrten „$name“ steht kein Stern – er ist '
              'noch nicht geschafft.',
        );

        final farbe = await lauf.scheibenFarbe(stelle, bild);
        final grund = await lauf.hintergrundAn(stelle, bild);
        final voll = bildpunkt(planetenDerSpezifikation[stelle - 1].farbe!);
        final anteil = deckkraft(farbe, voll, grund);
        expect(
          anteil,
          inInclusiveRange(gesperrtDeckkraftMin, gesperrtDeckkraftMax),
          reason:
              'AK3: „$name“ ist abgedunkelt – mit etwa 55 % Deckkraft vor '
              'dem Hintergrund (Entwurf); gemessen ${anteil.toStringAsFixed(2)} '
              '(Planet ${hex(farbe)}, Hintergrund ${hex(grund)}).',
        );
        expect(
          farbAbstand(
            farbe,
            mischung(anteil, voll, grund),
          ),
          lessThanOrEqualTo(10),
          reason:
              'AK3: Abgedunkelt behält „$name“ seine Farbe aus dem Entwurf '
              '(${hex(voll)}) – gemessen ${hex(farbe)}.',
        );
      }
      await lauf.fotografieren('ap5-sechs-planeten-gesperrt-mit-schloss');

      // 4. Was fehlt: Das Kind tippt den Wunschmond an.
      final zuvor = lauf.gesprochen.length;
      await lauf.planetAntippen(2);
      final satz = lauf.blasenText();
      expect(
        lauf.gesprochen.length,
        zuvor + 1,
        reason: 'AK3: Kosmo antwortet auf das Antippen mit einem Satz.',
      );
      expect(
        lauf.zuletztGesprochen(),
        satz,
        reason: 'AK3: Kosmo sagt per Sprachausgabe, was in der Blase steht.',
      );
      expect(
        satzNenntPlanet(satz, 2),
        isTrue,
        reason: 'AK3: Kosmo nennt den angetippten Wunschmond beim Namen.',
      );
      expect(
        hinweisNenntNurDieseZahl(satz, 3),
        isTrue,
        reason:
            'AK3: Der Hinweis sagt, dass noch alle drei Orte fehlen – so '
            'viele, wie in der Übersicht ohne Häkchen stehen (Satz: „$satz“).',
      );
      expect(
        hinweisNenntAktuelleWelt(satz, aktuelleWelt: 1),
        isTrue,
        reason:
            'AK3: Der Hinweis nennt die Welt, in der die Orte fehlen – die '
            'bisherige Welt, in der das Kind steht (Satz: „$satz“).',
      );
      expect(
        hinweisIstSauber(satz),
        isTrue,
        reason: 'AK3: Der Hinweis ist kindgerecht (Satz: „$satz“).',
      );
      expect(
        satz.length,
        lessThanOrEqualTo(110),
        reason: 'AK3: Der Hinweis ist kurz – ein Satz für Kinder („$satz“).',
      );
      lauf.pruefeBlaseVollstaendig(wo);
      // Die Zahl im Satz passt zu dem, was das Kind sieht: Kein Ort der
      // bisherigen Welt trägt ein Häkchen.
      for (final ort in Welt1Orte.alle) {
        expect(
          find.descendant(
            of: find.byKey(Key('ort_karte_$ort')),
            matching: find.byKey(const Key('ort_haken')),
          ),
          findsNothing,
          reason:
              'AK3: Der Ort „$ort“ ist noch offen – er zählt zu den drei '
              'fehlenden Orten.',
        );
      }
      await lauf.fotografieren('ap5-gesperrter-wunschmond-hinweis');

      // 5. Die Übersicht bleibt bedienbar: der Wunschmond weiter gesperrt,
      //    die drei Orte der bisherigen Welt da, nichts verdeckt.
      expect(
        lauf.schlossAn(2),
        findsOneWidget,
        reason: 'AK3: Der Wunschmond bleibt gesperrt.',
      );
      for (final ort in Welt1Orte.alle) {
        expect(
          find.byKey(Key('ort_karte_$ort')),
          findsOneWidget,
          reason: 'AK3: Die Übersicht zeigt weiter den Ort „$ort“.',
        );
      }
      await pumpeFuerGolden(tester);
      pruefeBedienbarkeit(tester);
      pruefeKeineUeberlappung(tester);
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  testWidgets(
    'AK3: Kind, der die bisherige Welt vollständig geschafft hat und auf dem Wunschmond einen von drei Orten (Spielstand auf dem Gerät): Brauchwas ist gesperrt, und Kosmo sagt kindgerecht, was noch fehlt – auf dem Wunschmond noch zwei Orte (Annahme A5) –, während der Wunschmond selbst frei ist',
    (tester) async {
      final lauf = Ap5Lauf.starten(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      lauf.hauptdateiSchreiben(
        lauf.standMitWelten(
          fertig: [WeltId.welt1],
          teilweise: {WeltId.wunschmond: 1},
        ),
      );
      await lauf.bestandskindOeffnen(8);
      const wo = 'Auf dem Wunschmond fehlen zwei Orte';

      for (var stelle = 1; stelle <= 2; stelle++) {
        expect(
          lauf.schlossAn(stelle),
          findsNothing,
          reason: '$wo: Der Planet an Stelle $stelle ist frei.',
        );
      }
      for (var stelle = 3; stelle <= 7; stelle++) {
        expect(
          lauf.schlossAn(stelle),
          findsOneWidget,
          reason: '$wo: Der Planet an Stelle $stelle ist gesperrt.',
        );
      }

      // Das Kind tippt Brauchwas an: Kosmo sagt, wo und was noch fehlt.
      final zuvor = lauf.gesprochen.length;
      await lauf.planetAntippen(3);
      final satz = lauf.blasenText();
      expect(lauf.gesprochen.length, zuvor + 1, reason: 'Kosmo antwortet.');
      expect(
        lauf.zuletztGesprochen(),
        satz,
        reason: '$wo: Kosmo sagt per Sprachausgabe, was in der Blase steht.',
      );
      expect(
        satzNenntPlanet(satz, 3),
        isTrue,
        reason: '$wo: Kosmo nennt den angetippten Brauchwas beim Namen.',
      );
      expect(
        hinweisNenntNurDieseZahl(satz, 2),
        isTrue,
        reason:
            '$wo (A5): Im Wunschmond ist ein Ort geschafft – es fehlen noch '
            'zwei (Satz: „$satz“).',
      );
      expect(
        hinweisNenntAktuelleWelt(satz, aktuelleWelt: 2),
        isTrue,
        reason:
            '$wo (A5): „Auf dem Wunschmond musst du noch zwei Orte '
            'schaffen.“ – der Hinweis nennt den Wunschmond (Satz: „$satz“).',
      );
      expect(
        hinweisIstSauber(satz),
        isTrue,
        reason: '$wo: Der Hinweis ist kindgerecht (Satz: „$satz“).',
      );
      expect(
        satz.length,
        lessThanOrEqualTo(110),
        reason: '$wo: Der Hinweis ist kurz („$satz“).',
      );
      lauf.pruefeBlaseVollstaendig(wo);
      await lauf.fotografieren('ap5-hinweis-auf-dem-wunschmond-noch-zwei-orte');
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  testWidgets(
    'AK4: Kind, das in der bisherigen Welt zwei von drei Orten geschafft hat (Spielstand auf dem Gerät): Vorher hat Kosmo noch keinen Sperr-Hinweis gesagt; tippt das Kind den gesperrten Wunschmond an, sagt Kosmo per Sprachausgabe genau den Satz, der in der Sprechblase steht – in der bisherigen Welt fehlt noch ein Ort –; ein weiterer Tipp auf den Planeten und ein Tipp auf die Sprechblase lassen ihn es wieder sagen; die fünf anderen gesperrten Planeten sagt er jeweils mit ihrem Namen an; den freien Planeten der bisherigen Welt begrüßt er ohne Sperr-Hinweis',
    (tester) async {
      final lauf = Ap5Lauf.starten(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      lauf.hauptdateiSchreiben(
        lauf.standMitWelten(fertig: [], teilweise: {WeltId.welt1: 2}),
      );
      await lauf.bestandskindOeffnen(8);

      // 1. Vorher: kein Sperr-Hinweis.
      expect(
        lauf.gesprochen.any((s) => genannteFehlendeOrte(s) > 0),
        isFalse,
        reason: 'AK4: Ohne Antippen hat Kosmo keinen Sperr-Hinweis gesagt.',
      );
      expect(
        lauf.schlossAn(2),
        findsOneWidget,
        reason: 'Vorab: Der Wunschmond ist gesperrt (2 von 3 Orten geschafft).',
      );

      // 2. Antippen → Sprachausgabe mit dem Satz aus der Blase.
      final zuvor = lauf.gesprochen.length;
      await lauf.planetAntippen(2);
      expect(
        lauf.gesprochen.length,
        zuvor + 1,
        reason: 'AK4: Das Antippen lässt Kosmo genau einmal sprechen.',
      );
      final satz = lauf.zuletztGesprochen();
      expect(
        satz,
        lauf.blasenText(),
        reason:
            'AK4: Kosmo sagt per Sprachausgabe denselben Satz, der in der '
            'Sprechblase steht.',
      );
      expect(
        hinweisNenntNurDieseZahl(satz, 1),
        isTrue,
        reason: 'AK4: Kosmo sagt, dass noch ein Ort fehlt (Satz: „$satz“).',
      );
      expect(
        hinweisNenntAktuelleWelt(satz, aktuelleWelt: 1),
        isTrue,
        reason: 'AK4: Kosmo sagt, wo der Ort fehlt (Satz: „$satz“).',
      );

      // 3. Wiederholen: noch einmal der Planet, dann die Sprechblase.
      await lauf.planetAntippen(2);
      expect(
        lauf.gesprochen.length,
        zuvor + 2,
        reason: 'AK4: Ein zweiter Tipp auf den Planeten lässt Kosmo wieder '
            'sprechen – ohne Lesen kommt das Kind an den Hinweis.',
      );
      expect(
        lauf.zuletztGesprochen(),
        satz,
        reason: 'AK4: Es ist wieder derselbe Hinweis.',
      );
      await tester.tap(find.byKey(const Key('companion_sprechblase')));
      await tester.pumpAndSettle();
      expect(
        lauf.gesprochen.length,
        zuvor + 3,
        reason: 'AK4: Ein Tipp auf Kosmos Sprechblase lässt ihn den Hinweis '
            'noch einmal sagen.',
      );
      expect(
        lauf.zuletztGesprochen(),
        satz,
        reason: 'AK4: Über die Sprechblase kommt wieder derselbe Hinweis.',
      );

      // 4. Jeder andere gesperrte Planet: Kosmo sagt ihn mit Namen an und
      //    nennt weiter den einen fehlenden Ort.
      for (var stelle = 3; stelle <= 7; stelle++) {
        final name = planetenDerSpezifikation[stelle - 1].name;
        final davor = lauf.gesprochen.length;
        await lauf.planetAntippen(stelle);
        expect(
          lauf.gesprochen.length,
          davor + 1,
          reason: 'AK4: Das Antippen von „$name“ lässt Kosmo sprechen.',
        );
        final gesagt = lauf.zuletztGesprochen();
        expect(
          gesagt,
          lauf.blasenText(),
          reason: 'AK4: Kosmo sagt, was in der Sprechblase steht ($name).',
        );
        expect(
          satzNenntPlanet(gesagt, stelle),
          isTrue,
          reason: 'AK4: Kosmo nennt „$name“ beim Namen (Satz: „$gesagt“).',
        );
        expect(
          hinweisNenntNurDieseZahl(gesagt, 1),
          isTrue,
          reason: 'AK4: Kosmo sagt weiter, was fehlt (Satz: „$gesagt“).',
        );
      }

      // 5. Der freie Planet der bisherigen Welt: Begrüßung, kein
      //    Sperr-Hinweis.
      final davor = lauf.gesprochen.length;
      await lauf.planetAntippen(1);
      expect(
        lauf.gesprochen.length,
        davor + 1,
        reason: 'Das Antippen der bisherigen Welt lässt Kosmo sprechen.',
      );
      final begruessung = lauf.zuletztGesprochen();
      expect(
        begruessung,
        lauf.blasenText(),
        reason: 'Kosmo sagt, was in der Sprechblase steht.',
      );
      expect(
        genannteFehlendeOrte(begruessung) > 0 ||
            begruessung.contains('noch geschlossen'),
        isFalse,
        reason:
            'AK4: Die freie bisherige Welt bekommt keinen Sperr-Hinweis '
            '(Satz: „$begruessung“).',
      );
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );

  // Review zu Pull Request #71: Kosmos Sperr-Hinweis veraltete nach jedem
  // geschafften Ort – die Blase (und die Sprachausgabe beim Antippen der
  // Blase) sagte weiter „noch drei Orte“, obwohl der Ring schon 1/3 zeigte,
  // und nach dem dritten Ort stand der Sperr-Satz neben dem freien Planeten.
  // R2 verlangt, dass der Hinweis kindgerecht sagt, was **noch** fehlt.
  testWidgets(
    'AK3/AK4: Neues Kind (7) tippt den gesperrten Wunschmond an (Kosmo: noch drei Orte), spielt die Bank und kehrt zurück: Sprechblase und Sprachausgabe nennen ohne neues Antippen „noch 2 Orte“; nach der Geldstadt „noch einen Ort“; nach dem Einkaufsladen als drittem Ort steht neben dem freien Wunschmond (kein Schloss, Rakete) kein Sperr-Satz mehr, sondern Kosmos Begrüßung der bisherigen Welt – und Kosmo hat nach dem dritten Ort keinen Sperr-Satz gesagt',
    (tester) async {
      final lauf = Ap5Lauf.starten(tester);
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      await lauf.neuesKind(7);
      const wo = 'Sperr-Hinweis zählt mit dem Fortschritt';
      // Kosmos Begrüßung bei der Ankunft in der bisherigen Welt – sie steht
      // wieder in der Blase, sobald der Hinweis erledigt ist.
      final ankunft = lauf.zuletztGesprochen();

      // 1. Das Kind (0 von 3 Orten) tippt den gesperrten Wunschmond an:
      //    Kosmo sagt, dass in der bisherigen Welt noch alle drei fehlen.
      await lauf.planetAntippen(2);
      final drei = lauf.blasenText();
      expect(
        lauf.zuletztGesprochen(),
        drei,
        reason: '$wo: Kosmo sagt den Hinweis per Sprachausgabe.',
      );
      expect(
        satzNenntPlanet(drei, 2) &&
            hinweisNenntNurDieseZahl(drei, 3) &&
            hinweisNenntAktuelleWelt(drei, aktuelleWelt: 1),
        isTrue,
        reason: '$wo: Vorab – im Wunschmond fehlen noch drei Orte '
            '(Satz: „$drei“).',
      );

      // 2. Die Bank spielen und zurück in die Übersicht: Der Ring der
      //    bisherigen Welt zeigt 1/3 – ohne neues Antippen nennt die Blase
      //    jetzt zwei fehlende Orte, und Kosmo hat diesen Satz gesagt.
      await lauf.sparabenteuerSpielen();
      await lauf.levelFeierWegWennDa();
      await lauf.warteAufDatei(
        (d) => lauf.dateiGeschaffteOrte(WeltId.welt1).contains(Welt1Orte.bank),
        'Der Fortschritt der Bank',
      );
      expect(
        lauf.schlossAn(2),
        findsOneWidget,
        reason: '$wo: Nach einem Ort ist der Wunschmond weiter gesperrt.',
      );
      expect(
        find.descendant(
          of: find.byKey(Key('ort_karte_${Welt1Orte.bank}')),
          matching: find.byKey(const Key('ort_haken')),
        ),
        findsOneWidget,
        reason: '$wo: Die Bank trägt in der Übersicht ihr Häkchen (1/3).',
      );
      final zwei = lauf.blasenText();
      expect(
        satzNenntPlanet(zwei, 2),
        isTrue,
        reason: '$wo: Die Blase bezieht sich weiter auf den Wunschmond '
            '(Satz: „$zwei“).',
      );
      expect(
        hinweisNenntNurDieseZahl(zwei, 2),
        isTrue,
        reason:
            '$wo (R2): Nach der Bank sagt Kosmo, dass noch zwei Orte fehlen – '
            'nicht mehr die drei von vor dem Spiel (Satz: „$zwei“).',
      );
      expect(
        hinweisNenntAktuelleWelt(zwei, aktuelleWelt: 1),
        isTrue,
        reason: '$wo: Der Hinweis nennt die Welt, in der sie fehlen '
            '(Satz: „$zwei“).',
      );
      expect(
        hinweisIstSauber(zwei),
        isTrue,
        reason: '$wo: Der Hinweis ist kindgerecht (Satz: „$zwei“).',
      );
      lauf.pruefeBlaseVollstaendig(wo);
      expect(
        lauf.gesprochen.where((s) => s == zwei).isNotEmpty,
        isTrue,
        reason:
            '$wo (AK4): Kosmo hat den aktualisierten Hinweis per '
            'Sprachausgabe gesagt, ohne dass das Kind neu antippen musste '
            '(Satz: „$zwei“).',
      );
      expect(
        lauf.gesprochen.skip(lauf.gesprochen.lastIndexOf(drei) + 1).where(
          (s) => genannteFehlendeOrte(s) == 3,
        ),
        isEmpty,
        reason:
            '$wo (R2): Nach der Bank hat Kosmo keinen Hinweis mit drei '
            'fehlenden Orten mehr gesagt.',
      );
      await lauf.fotografieren('ap5-hinweis-zaehlt-mit-nach-der-bank');

      // 3. Noch ein Tipp auf die Blase: Kosmo wiederholt den aktuellen Satz.
      await tester.tap(find.byKey(const Key('companion_sprechblase')));
      await tester.pumpAndSettle();
      expect(
        lauf.zuletztGesprochen(),
        zwei,
        reason: '$wo (AK4): Über die Sprechblase hört das Kind den aktuellen '
            'Hinweis – nicht den veralteten.',
      );

      // 4. Die Geldstadt: noch ein Ort.
      await lauf.geldstadtSpielen();
      await lauf.levelFeierWegWennDa();
      await lauf.warteAufDatei(
        (d) =>
            lauf.dateiGeschaffteOrte(WeltId.welt1).contains(Welt1Orte.geldstadt),
        'Der Fortschritt der Geldstadt',
      );
      final einer = lauf.blasenText();
      expect(
        satzNenntPlanet(einer, 2) &&
            hinweisNenntNurDieseZahl(einer, 1) &&
            hinweisNenntAktuelleWelt(einer, aktuelleWelt: 1),
        isTrue,
        reason:
            '$wo (R2): Nach zwei Orten fehlt noch einer – die Blase zählt '
            'mit (Satz: „$einer“).',
      );
      expect(
        lauf.zuletztGesprochen(),
        einer,
        reason: '$wo (AK4): Kosmo hat den Hinweis mit dem einen fehlenden Ort '
            'gesagt (Satz: „$einer“).',
      );
      expect(
        lauf.schlossAn(2),
        findsOneWidget,
        reason: '$wo: Nach zwei Orten ist der Wunschmond weiter gesperrt.',
      );

      // 5. Der Einkaufsladen als dritter Ort: Der Wunschmond ist frei – neben
      //    ihm steht kein Sperr-Satz mehr, sondern Kosmos Begrüßung; Kosmo
      //    hat nach dem letzten Sperr-Hinweis keinen Sperr-Satz gesagt.
      await lauf.einkaufsladenSpielen();
      await lauf.levelFeierWegWennDa();
      await lauf.warteAufDatei(
        (d) => lauf.dateiGeschaffteOrte(
          WeltId.welt1,
        ).contains(Welt1Orte.einkaufsladen),
        'Der Fortschritt des Einkaufsladens',
      );
      expect(
        lauf.schlossAn(2),
        findsNothing,
        reason: '$wo (AK2): Nach dem dritten Ort ist der Wunschmond frei.',
      );
      expect(
        lauf.symbolAn(2, Symbol.rakete),
        findsOneWidget,
        reason: '$wo: Der freie Wunschmond zeigt die Rakete statt des '
            'Schlosses.',
      );
      final satz = lauf.blasenText();
      expect(
        satz.contains('noch geschlossen') || genannteFehlendeOrte(satz) > 0,
        isFalse,
        reason:
            '$wo (R2): Neben dem freien Wunschmond steht kein Sperr-Satz '
            '(Satz: „$satz“).',
      );
      expect(
        satz,
        ankunft,
        reason:
            '$wo: Stattdessen steht Kosmos Begrüßung der bisherigen Welt in '
            'der Blase (A8: Name und Optik bleiben).',
      );
      expect(
        lauf.zuletztGesprochen(),
        satz,
        reason: '$wo (AK4): Kosmo hat zuletzt die Begrüßung gesagt, keinen '
            'Sperr-Satz (Satz: „${lauf.zuletztGesprochen()}“).',
      );
      expect(
        lauf.gesprochen
            .skip(lauf.gesprochen.lastIndexOf(einer) + 1)
            .where((s) => s.contains('noch geschlossen')),
        isEmpty,
        reason:
            '$wo (R2): Nach dem dritten Ort hat Kosmo keinen Sperr-Satz mehr '
            'gesagt – nichts vom „noch geschlossenen“ Wunschmond neben dem '
            'freien Planeten.',
      );
      lauf.pruefeBlaseVollstaendig(wo);

      // 6. Die Übersicht bleibt bedienbar; Kosmo wiederholt auf Antippen
      //    der Blase die Begrüßung.
      await tester.tap(find.byKey(const Key('companion_sprechblase')));
      await tester.pumpAndSettle();
      expect(
        lauf.zuletztGesprochen(),
        satz,
        reason: '$wo (AK4): Über die Sprechblase hört das Kind weiter die '
            'Begrüßung, keinen Sperr-Satz.',
      );
      for (final ort in Welt1Orte.alle) {
        expect(
          find.byKey(Key('ort_karte_$ort')),
          findsOneWidget,
          reason: '$wo: Die Übersicht zeigt weiter den Ort „$ort“.',
        );
      }
      await pumpeFuerGolden(tester);
      pruefeBedienbarkeit(tester);
      pruefeKeineUeberlappung(tester);
      waechter.pruefen();
      expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
    },
  );
}
