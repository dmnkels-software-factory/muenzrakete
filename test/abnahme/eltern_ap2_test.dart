import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/dateisystem.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/service_scope.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/ui/screens/eltern/eltern_screen.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';

import '../helfer/alters_abfrage.dart' show alterBeantworten, sperreLoesen;
import '../helfer/layout_check.dart' show setzePruefViewport;
import '../helfer/pruefgroessen.dart' show phoneQuer844;
import 'ui_kit.dart' show LayoutWaechter, pumpeFuerGolden;
import 'welten_kit.dart' show NetzFaenger, SpeicherProtokoll, altstandVersion1;

/// Abnahme AP2 (Issue „Eltern-Bereich mit Erwachsenen-Sperre, Ton-Schalter
/// und Alter fehlt“) – Töne und Sprachausgabe ausschalten und speichern.
///
/// - AK6: „Der Ton-Schalter ist über den Knopf „Für Eltern“ von der Spielwelt
///   aus erreichbar; sein Zustand überlebt den Neustart.“
/// - AK7: „Töne aus: FakeSoundService bleibt leer (play stumm, stop bleibt
///   wirksam). Sprache aus: FakeSpeechService bleibt leer (speak stumm, stop
///   bleibt wirksam).“
/// - AK8: „soundAn und spracheAn überleben das Neuladen des Spielstands; ein
///   alter Spielstand ohne diese Felder lädt mit true.“
///
/// Gespielt wie ein Elternteil und sein Kind auf dem Tablet (Fire HD 10 quer:
/// 1920×1200 px bei DPR 1,5 → 1280×800 dp) – mit der echten App und der
/// echten Datei-Persistenz (`DateiPersistenz` auf `IoDateisystem`) in einem
/// echten Temporärverzeichnis als „Gerätespeicher“ (Muster aus
/// `eltern_ap1_test.dart`). Ein Neustart ist ein kompletter Neustart (neue
/// App-Instanz, Spielstand aus der Datei geladen); die aufzeichnenden Fakes
/// für Sound und Sprache sind dieselben Instanzen über alle Neustarts hinweg,
/// sodass jeder wirklich ausgegebene Ton und jede Ansage nachweisbar ist.
///
/// Der Eltern-Bereich ist nur hinter der Erwachsenen-Sperre erreichbar; die
/// Aufgabe wird vom Bildschirm gelesen (Key `sperre_aufgabe`) und über das
/// Ziffernfeld gelöst (`sperreLoesen`). Die Sperre spielt bei jedem Tastentipp
/// den Klick – auch das folgt dem Ton-Schalter und wird mitgezählt.
///
/// Zum Wortlaut von AK7: Der Sound-Dienst der App hat laut Schnittstelle kein
/// `stop` (nur `play`); geprüft wird deshalb bei „Töne aus“ nur, dass `play`
/// stumm bleibt. Beim Sprach-Dienst gibt es `stop`, und die Eltern-Seite
/// beendet beim Ausschalten eine laufende Ausgabe – dafür zählt ein eigener
/// Fake die `stop`-Aufrufe (der Basis-Fake zeichnet sie nicht auf).
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium, lassen keinen Test scheitern.
void main() {
  autoUpdateGoldenFiles = true;
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Der Schalter „Töne“ (Key am `Switch`).
  const toene = ElternScreen.toeneSchluessel;

  /// Der Schalter „Sprachausgabe“ (Key am `Switch`).
  const spracheSchalter = ElternScreen.spracheSchluessel;

  /// Steht der Schalter mit [schluessel] auf „an“? (Sichtbarer Zustand des
  /// Switch – die Eltern-Seite speist ihn aus dem Spielstand.)
  bool schalterAn(WidgetTester tester, Key schluessel) =>
      tester.widget<Switch>(find.byKey(schluessel)).value;

  /// Prüft die offene Eltern-Seite: Titel „Für Eltern“, die Beschriftungen
  /// „Töne“ und „Sprachausgabe“, beide Schalter vorhanden und antippbar in den
  /// erwarteten Stellungen, „Zurück“ vorhanden, kein Ziffernfeld mehr.
  void pruefeElternSeite(
    WidgetTester tester,
    String wo, {
    required bool toeneAn,
    required bool spracheAn,
  }) {
    expect(
      find.byKey(ElternScreen.schluessel),
      findsOneWidget,
      reason: '$wo: Die Eltern-Seite ist offen.',
    );
    expect(
      find.text('Für Eltern'),
      findsOneWidget,
      reason: '$wo: Die Eltern-Seite trägt den Titel „Für Eltern“.',
    );
    // Wortlaut aus der Spezifikation (Anforderungen 5 bzw. Annahmen), nicht
    // aus dem Code: Die Schalter heißen „Töne“ und „Sprachausgabe“.
    expect(
      find.text('Töne'),
      findsOneWidget,
      reason: '$wo: Der Ton-Schalter heißt „Töne“ (AK6).',
    );
    expect(
      find.text('Sprachausgabe'),
      findsOneWidget,
      reason: '$wo: Der Sprach-Schalter heißt „Sprachausgabe“.',
    );
    for (final (schluessel, name, erwartet) in [
      (toene, 'Töne', toeneAn),
      (spracheSchalter, 'Sprachausgabe', spracheAn),
    ]) {
      final finder = find.byKey(schluessel);
      expect(
        finder,
        findsOneWidget,
        reason: '$wo: Der Schalter „$name“ steht auf der Eltern-Seite (AK6).',
      );
      expect(
        finder.hitTestable(),
        findsOneWidget,
        reason: '$wo: Der Schalter „$name“ ist antippbar (AK6).',
      );
      expect(
        schalterAn(tester, schluessel),
        erwartet,
        reason: '$wo: Der Schalter „$name“ steht auf '
            '${erwartet ? 'an' : 'aus'}.',
      );
    }
    expect(
      find.byKey(ElternScreen.zurueckSchluessel).hitTestable(),
      findsOneWidget,
      reason: '$wo: „Zurück“ steht antippbar da.',
    );
    expect(
      find.byKey(const Key('ziffernfeld')),
      findsNothing,
      reason: '$wo: Kein Ziffernfeld mehr auf der Eltern-Seite.',
    );
  }

  group('AP2 – Ton-Schalter erreichbar, Zustand überlebt den Neustart (AK6)', () {
    testWidgets(
      'Kind mit Alter 7 auf dem Fire HD 10 → mit Tönen an klickt jeder Knopf → Knopf „Für Eltern“ → Sperre lösen → die Eltern-Seite zeigt „Töne“ und „Sprachausgabe“, beide an → „Töne“ ausschalten: Schalter aus, soundAn false in der Datei, der Bestätigungsklick bleibt stumm → „Zurück“ → Garderobe öffnen, „Für Eltern“ erneut tippen und die Sperre lösen: kein Ton → Neustart: Garderobe stumm, Eltern-Seite zeigt „Töne“ aus → einschalten: Schalter an, Datei true, Klick hörbar → „Zurück“ und Neustart: Knöpfe klicken wieder, Schalter an',
      (tester) async {
        final lauf = _Lauf(tester);
        lauf.einrichten();
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        lauf.alsFireHd10();
        await lauf.kindAnlegen(7);

        // Vorher: Mit Tönen an kommt jeder Klick an (Garderobe öffnen).
        var basis = lauf.sound.abgespielt.length;
        await lauf.garderobeHuepfen();
        expect(
          lauf.sound.abgespielt.length,
          basis + 1,
          reason: 'Vorab: Mit Tönen an klickt das Öffnen der Garderobe – der '
              'Fake zeichnet auf.',
        );

        // Der Weg zum Ton-Schalter führt nur über „Für Eltern“ und die Sperre.
        expect(
          find.byKey(toene),
          findsNothing,
          reason: 'In der Spielwelt gibt es keinen Ton-Schalter (AK6).',
        );
        await lauf.elternBereichOeffnen();
        pruefeElternSeite(
          tester,
          'Eltern-Seite nach dem Öffnen',
          toeneAn: true,
          spracheAn: true,
        );
        await lauf.fotografieren('ap2-eltern-seite');

        // „Töne“ ausschalten: sofort gespeichert, der Klick danach ist stumm.
        basis = lauf.sound.abgespielt.length;
        await lauf.schalterTippen(toene);
        pruefeElternSeite(
          tester,
          'Eltern-Seite nach dem Ausschalten',
          toeneAn: false,
          spracheAn: true,
        );
        await lauf.warteAufDatei(
          (d) => d['soundAn'] == false,
          'soundAn false',
        );
        expect(
          lauf.hauptdateiLesen()!['spracheAn'],
          true,
          reason: 'Der Sprach-Schalter bleibt von „Töne“ unberührt.',
        );
        expect(
          lauf.sound.abgespielt.length,
          basis,
          reason: 'AK7: Der Klick nach dem Ausschalten kommt nicht mehr an.',
        );
        await lauf.fotografieren('ap2-eltern-seite-toene-aus');

        // Zurück in die Spielwelt: alles, was sonst klickt, bleibt stumm.
        await lauf.zurueckVonEltern();
        expect(
          lauf.sound.abgespielt.length,
          basis,
          reason: '„Zurück“ bleibt mit Tönen aus stumm.',
        );
        await lauf.garderobeHuepfen();
        expect(
          lauf.sound.abgespielt.length,
          basis,
          reason: 'Garderobe öffnen und zurück: kein Ton.',
        );
        await lauf.sperreOeffnen();
        expect(
          lauf.sound.abgespielt.length,
          basis,
          reason: 'Der Knopf „Für Eltern“ bleibt stumm.',
        );
        await sperreLoesen(tester);
        expect(
          lauf.sound.abgespielt.length,
          basis,
          reason: 'Auch die Tastentipps der Sperre folgen dem Ton-Schalter.',
        );
        pruefeElternSeite(
          tester,
          'Eltern-Seite beim zweiten Öffnen',
          toeneAn: false,
          spracheAn: true,
        );

        // Kompletter Neustart: Töne bleiben aus, der Schalter zeigt „aus“.
        await lauf.appOeffnen();
        await lauf.garderobeHuepfen();
        expect(
          lauf.sound.abgespielt.length,
          basis,
          reason: 'Nach dem Neustart bleiben die Töne aus (AK6).',
        );
        await lauf.elternBereichOeffnen();
        pruefeElternSeite(
          tester,
          'Eltern-Seite nach dem Neustart',
          toeneAn: false,
          spracheAn: true,
        );
        expect(
          lauf.hauptdateiLesen()!['soundAn'],
          false,
          reason: 'soundAn false steht in der Datei auf dem Gerät (AK6).',
        );

        // Wieder einschalten: gespeichert, der Bestätigungsklick kommt an.
        await lauf.schalterTippen(toene);
        pruefeElternSeite(
          tester,
          'Eltern-Seite nach dem Einschalten',
          toeneAn: true,
          spracheAn: true,
        );
        await lauf.warteAufDatei((d) => d['soundAn'] == true, 'soundAn true');
        expect(
          lauf.sound.abgespielt.length,
          basis + 1,
          reason: 'Der Klick nach dem Einschalten ist wieder zu hören.',
        );
        await lauf.zurueckVonEltern();
        expect(
          lauf.sound.abgespielt.length,
          basis + 2,
          reason: '„Zurück“ klickt wieder.',
        );
        await lauf.garderobeHuepfen();
        expect(
          lauf.sound.abgespielt.length,
          basis + 3,
          reason: 'Die Garderobe klickt beim Öffnen wieder.',
        );

        // Auch „an“ überlebt den Neustart.
        await lauf.appOeffnen();
        await lauf.elternBereichOeffnen();
        pruefeElternSeite(
          tester,
          'Eltern-Seite nach dem zweiten Neustart',
          toeneAn: true,
          spracheAn: true,
        );

        expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
        waechter.pruefen();
      },
    );
  });

  group('AP2 – Töne aus und Sprache aus: die Fakes bleiben leer (AK7)', () {
    testWidgets(
      'Kind mit Alter 7 auf dem Fire HD 10 → Eltern-Bereich → „Töne“ und „Sprachausgabe“ ausschalten: beim Ausschalten der Sprache endet eine laufende Ausgabe (stop kommt an), kein Klick, keine Ansage → „Zurück“ → Garderobe öffnen und Planet antippen: Kosmo sagt etwas Neues, aber Sound- und Sprach-Fake bleiben unverändert → Neustart: Kosmos Begrüßung bleibt aus, Garderobe stumm → rufen die Screens der App ihre Dienste auf (ServiceScope): play und speak kommen nicht an, stop kommt an → beide Schalter wieder an: play und speak werden weitergeleitet',
      (tester) async {
        final lauf = _Lauf(tester);
        lauf.einrichten();
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        lauf.alsFireHd10();
        await lauf.kindAnlegen(7);

        await lauf.elternBereichOeffnen();
        await lauf.schalterTippen(toene);
        await lauf.warteAufDatei(
          (d) => d['soundAn'] == false,
          'soundAn false',
        );
        var toeneBasis = lauf.sound.abgespielt.length;
        final sprachBasis = lauf.sprache.aufrufe.length;
        final stopBasis = lauf.sprache.stops;

        await lauf.schalterTippen(spracheSchalter);
        pruefeElternSeite(
          tester,
          'Eltern-Seite mit beiden Schaltern aus',
          toeneAn: false,
          spracheAn: false,
        );
        await lauf.warteAufDatei(
          (d) => d['spracheAn'] == false && d['soundAn'] == false,
          'soundAn und spracheAn false',
        );
        expect(
          lauf.sound.abgespielt.length,
          toeneBasis,
          reason: 'AK7: Der Klick nach dem Ausschalten der Sprache ist stumm.',
        );
        expect(
          lauf.sprache.aufrufe.length,
          sprachBasis,
          reason: 'AK7: Beim Ausschalten kommt keine Ansage an.',
        );
        expect(
          lauf.sprache.stops,
          stopBasis + 1,
          reason: 'AK7: Beim Ausschalten endet eine laufende Ausgabe – stop '
              'geht durch den Schalter hindurch an den Dienst.',
        );
        await lauf.fotografieren('ap2-eltern-seite-beides-aus');

        // Das Kind spielt: Alles, was sonst klingt oder spricht, bleibt stumm.
        await lauf.zurueckVonEltern();
        await lauf.garderobeHuepfen();
        expect(
          lauf.sound.abgespielt.length,
          toeneBasis,
          reason: 'AK7: Garderobe öffnen und zurück – FakeSoundService bleibt '
              'leer.',
        );
        expect(
          find.byKey(const Key('planet_wunschmond')).hitTestable(),
          findsOneWidget,
          reason: 'Der zweite Planet steht in der Leiste.',
        );
        final kosmoVor = tester
            .widget<Text>(find.byKey(const Key('companion_text')))
            .data;
        await tester.tap(find.byKey(const Key('planet_wunschmond')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        final kosmoNach = tester
            .widget<Text>(find.byKey(const Key('companion_text')))
            .data;
        expect(
          kosmoNach,
          isNot(kosmoVor),
          reason: 'Der Tipp auf den gesperrten Planeten kam an: Kosmo sagt '
              'jetzt den Sperr-Hinweis statt der Welt-Begrüßung '
              '(„$kosmoNach“).',
        );
        expect(
          lauf.sprache.aufrufe.length,
          sprachBasis,
          reason: 'AK7: Kosmo zeigt den neuen Satz, spricht ihn aber nicht – '
              'FakeSpeechService bleibt leer.',
        );
        expect(
          lauf.sprache.stops,
          stopBasis + 1,
          reason: 'AK7: Ohne speak gibt es auch kein mittelbares stop.',
        );
        expect(
          lauf.sound.abgespielt.length,
          toeneBasis,
          reason: 'AK7: Der Planeten-Tipp bleibt stumm.',
        );

        // Kompletter Neustart: Auch Kosmos Begrüßung beim Start bleibt aus.
        await lauf.appOeffnen();
        expect(
          find.text(KosmoTexte.welt),
          findsOneWidget,
          reason: 'Nach dem Neustart steht Kosmos Begrüßung da.',
        );
        expect(
          lauf.sprache.aufrufe.length,
          sprachBasis,
          reason: 'AK7: Nach dem Neustart bleibt die Begrüßung stumm – '
              'FakeSpeechService bleibt leer.',
        );
        await lauf.garderobeHuepfen();
        expect(
          lauf.sound.abgespielt.length,
          toeneBasis,
          reason: 'AK7: Nach dem Neustart bleibt die Garderobe stumm – '
              'FakeSoundService bleibt leer.',
        );

        // Die Dienste, die die Screens der App über den ServiceScope bekommen:
        // play und speak kommen nicht an, stop kommt an.
        final dienste = ServiceScope.maybeOf(
          tester.element(find.byKey(const Key('welt_zurueck_button'))),
        );
        expect(dienste, isNotNull, reason: 'Die App stellt ihre Dienste bereit.');
        await dienste!.sound.play(SoundEffekt.klick);
        await dienste.sprache.speak('Probe');
        expect(
          lauf.sound.abgespielt.length,
          toeneBasis,
          reason: 'AK7: Töne aus – play stumm, FakeSoundService bleibt leer.',
        );
        expect(
          lauf.sprache.aufrufe.length,
          sprachBasis,
          reason: 'AK7: Sprache aus – speak stumm, FakeSpeechService bleibt '
              'leer.',
        );
        expect(
          lauf.sprache.stops,
          stopBasis + 1,
          reason: 'AK7: Das stumme speak ruft kein stop auf.',
        );
        await dienste.sprache.stop();
        expect(
          lauf.sprache.stops,
          stopBasis + 2,
          reason: 'AK7: stop bleibt wirksam – es kommt durch den Schalter '
              'hindurch an den Dienst.',
        );

        // Zur Kontrolle: Mit beiden Schaltern an werden play und speak wieder
        // weitergeleitet – die Stille lag am Schalter, nicht am Dienst.
        await lauf.elternBereichOeffnen();
        await lauf.schalterTippen(toene);
        await lauf.warteAufDatei((d) => d['soundAn'] == true, 'soundAn true');
        await lauf.schalterTippen(spracheSchalter);
        await lauf.warteAufDatei(
          (d) => d['spracheAn'] == true && d['soundAn'] == true,
          'soundAn und spracheAn true',
        );
        toeneBasis = lauf.sound.abgespielt.length;
        final diensteAn = ServiceScope.maybeOf(
          tester.element(find.byKey(ElternScreen.schluessel)),
        )!;
        await diensteAn.sound.play(SoundEffekt.klick);
        await diensteAn.sprache.speak('Probe');
        expect(
          lauf.sound.abgespielt.length,
          toeneBasis + 1,
          reason: 'Mit Tönen an kommt play wieder an.',
        );
        expect(
          lauf.sprache.aufrufe.last,
          'Probe',
          reason: 'Mit Sprache an kommt speak wieder an.',
        );
        expect(
          lauf.sprache.aufrufe.length,
          sprachBasis + 1,
          reason: 'Genau die eine Probe-Ansage kam dazu.',
        );

        expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
        waechter.pruefen();
      },
    );
  });

  group('AP2 – soundAn und spracheAn überleben das Neuladen (AK8)', () {
    testWidgets(
      'Spielstand im Format von vor AP2 (ohne soundAn und spracheAn, mit Alter 7) liegt auf dem Gerät → App öffnen: Spielwelt, Kosmo begrüßt, die Garderobe klickt, in der Eltern-Seite stehen beide Schalter auf an → beide ausschalten → Neustart: Eltern-Seite zeigt beide aus → „Sprachausgabe“ einschalten → Neustart: Kosmo begrüßt, die Garderobe bleibt stumm, Eltern-Seite zeigt Sprache an und Töne aus',
      (tester) async {
        final lauf = _Lauf(tester);
        lauf.einrichten();
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        lauf.alsFireHd10();
        lauf.hauptdateiSchreiben({
          ...altstandVersion1(
            charakter: const Character(
              frisur: Frisur.locken,
              gesichtsform: Gesichtsform.eckig,
              haarfarbe: Color(0xFFE7C86E),
              anzugfarbe: Color(0xFF4FC3F7),
            ),
          ),
          'alter': 7,
        });
        final alt = lauf.hauptdateiLesen()!;
        expect(
          alt.containsKey('soundAn'),
          isFalse,
          reason: 'Vorab: Der alte Spielstand hat kein soundAn.',
        );
        expect(
          alt.containsKey('spracheAn'),
          isFalse,
          reason: 'Vorab: Der alte Spielstand hat kein spracheAn.',
        );

        await lauf.appOeffnen();
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Mit Alter im Spielstand startet die App in der Spielwelt.',
        );
        expect(
          lauf.sprache.hatGesprochen(KosmoTexte.welt),
          isTrue,
          reason: 'AK8: Ein alter Spielstand lädt mit Sprachausgabe an – Kosmo '
              'begrüßt.',
        );
        var basis = lauf.sound.abgespielt.length;
        await lauf.garderobeHuepfen();
        expect(
          lauf.sound.abgespielt.length,
          basis + 1,
          reason: 'AK8: Ein alter Spielstand lädt mit Tönen an.',
        );
        await lauf.elternBereichOeffnen();
        pruefeElternSeite(
          tester,
          'Eltern-Seite mit dem alten Spielstand',
          toeneAn: true,
          spracheAn: true,
        );
        await lauf.fotografieren('ap2-eltern-seite-altstand');

        // Beide ausschalten – jeder Klick speichert sofort.
        await lauf.schalterTippen(toene);
        await lauf.warteAufDatei(
          (d) => d['soundAn'] == false,
          'soundAn false',
        );
        await lauf.schalterTippen(spracheSchalter);
        await lauf.warteAufDatei(
          (d) => d['spracheAn'] == false && d['soundAn'] == false,
          'soundAn und spracheAn false',
        );
        expect(
          lauf.hauptdateiLesen()!['alter'],
          7,
          reason: 'Die Schalter ändern das Alter nicht.',
        );
        final sprachBasis = lauf.sprache.aufrufe.length;

        // Kompletter Neustart: Beide Werte kommen aus der Datei zurück.
        await lauf.appOeffnen();
        expect(
          lauf.sprache.aufrufe.length,
          sprachBasis,
          reason: 'Nach dem Neustart bleibt Kosmos Begrüßung stumm – '
              'spracheAn false kam zurück (AK8).',
        );
        basis = lauf.sound.abgespielt.length;
        await lauf.garderobeHuepfen();
        expect(
          lauf.sound.abgespielt.length,
          basis,
          reason: 'Nach dem Neustart bleibt die Garderobe stumm – soundAn '
              'false kam zurück (AK8).',
        );
        await lauf.elternBereichOeffnen();
        pruefeElternSeite(
          tester,
          'Eltern-Seite nach dem Neustart',
          toeneAn: false,
          spracheAn: false,
        );

        // Nur die Sprache wieder an: Die Werte sind unabhängig voneinander
        // gespeichert und überleben je für sich.
        await lauf.schalterTippen(spracheSchalter);
        await lauf.warteAufDatei(
          (d) => d['spracheAn'] == true && d['soundAn'] == false,
          'spracheAn true bei soundAn false',
        );
        await lauf.zurueckVonEltern();
        await lauf.appOeffnen();
        expect(
          lauf.sprache.aufrufe.length,
          sprachBasis + 1,
          reason: 'Mit spracheAn true begrüßt Kosmo nach dem Neustart genau '
              'einmal.',
        );
        expect(
          lauf.sprache.aufrufe.last,
          KosmoTexte.welt,
          reason: 'Die neue Ansage ist Kosmos Begrüßung.',
        );
        basis = lauf.sound.abgespielt.length;
        await lauf.garderobeHuepfen();
        expect(
          lauf.sound.abgespielt.length,
          basis,
          reason: 'soundAn false ist daneben erhalten geblieben (AK8).',
        );
        await lauf.elternBereichOeffnen();
        pruefeElternSeite(
          tester,
          'Eltern-Seite nach dem zweiten Neustart',
          toeneAn: false,
          spracheAn: true,
        );
        await lauf.fotografieren('ap2-eltern-seite-sprache-an-toene-aus');

        expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
        waechter.pruefen();
      },
    );
  });

  group('AP2 – Eltern-Seite mit beiden Schaltern auf dem Phone im Querformat', () {
    testWidgets(
      'Auf dem Phone im Querformat (844×390 dp mit Safe-Area-Insets, Gerät aus der Beobachtung) zeigt die Eltern-Seite „Töne“ und „Sprachausgabe“ nebeneinander, „Zurück“ und den Alters-Picker ohne Overflow vollständig im Bild, beide Schalter treffbar und umschaltbar',
      (tester) async {
        final lauf = _Lauf(tester);
        lauf.einrichten();
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        lauf.alsFireHd10();
        await lauf.kindAnlegen(7);

        lauf.alsPhoneQuer();
        await lauf.appOeffnen();
        await lauf.elternBereichOeffnen();
        pruefeElternSeite(
          tester,
          'Phone quer: Eltern-Seite',
          toeneAn: true,
          spracheAn: true,
        );

        final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
        for (final schluessel in [
          ElternScreen.zurueckSchluessel,
          ElternScreen.kartenSchluessel,
          toene,
          spracheSchalter,
          const Key('alters_picker'),
        ]) {
          final rect = tester.getRect(find.byKey(schluessel));
          expect(
            rect.top >= 0 && rect.bottom <= screen.height,
            isTrue,
            reason: 'Phone quer: Der Bereich von $schluessel steht ohne '
                'Scrollen im Bild ($rect bei $screen).',
          );
        }
        final rectToene = tester.getRect(find.byKey(toene));
        final rectSprache = tester.getRect(find.byKey(spracheSchalter));
        expect(
          (rectToene.top - rectSprache.top).abs() < 0.5,
          isTrue,
          reason: 'Phone quer: Die beiden Schalter stehen nebeneinander '
              '($rectToene zu $rectSprache).',
        );
        expect(
          rectToene.overlaps(rectSprache),
          isFalse,
          reason: 'Phone quer: Die Schalter überlappen nicht.',
        );
        await lauf.schalterTippen(toene);
        await lauf.warteAufDatei(
          (d) => d['soundAn'] == false,
          'soundAn false',
        );
        expect(
          schalterAn(tester, toene),
          false,
          reason: 'Phone quer: Der Ton-Schalter lässt sich umschalten.',
        );
        await lauf.fotografieren('ap2-eltern-seite-phone-quer');
        waechter.pruefen();
      },
    );
  });
}

/// Sprach-Fake, der zusätzlich die `stop`-Aufrufe zählt: Der Basis-Fake
/// zeichnet sie nicht auf, für „stop bleibt wirksam“ (AK7) braucht der Test
/// sie. `speak` des Basis-Fakes ruft intern `stop` – bei „Sprache an“ zählt
/// also auch jede Ansage einen stop mit; der Test wertet nur Differenzen aus.
class _ZaehlSpracheFake extends FakeSpeechService {
  /// Anzahl der Aufrufe von `stop`.
  int stops = 0;

  @override
  Future<void> stop() async {
    stops++;
  }
}

/// Ein Ablauf auf dem „Gerät“: echtes Temporärverzeichnis als Speicher,
/// Netzwerk-Fänger, aufzeichnende Fakes für Sound und Sprache, die App als
/// ganze Instanz (Neustart = neue Instanz).
class _Lauf {
  _Lauf(this.tester);

  final WidgetTester tester;

  /// „Gerätespeicher“: echtes Temporärverzeichnis mit der Spielstanddatei.
  late Directory geraeteSpeicher;
  late File hauptDatei;

  /// Netzwerk-Fänger, Sprachausgabe und Sound des laufenden Tests.
  final NetzFaenger netz = NetzFaenger();
  final _ZaehlSpracheFake sprache = _ZaehlSpracheFake();
  final FakeSoundService sound = FakeSoundService();

  /// Richtet den Gerätespeicher ein und fängt das Netzwerk ab.
  void einrichten() {
    geraeteSpeicher = Directory.systemTemp.createTempSync(
      'muenzrakete_eltern_ap2_',
    );
    hauptDatei = File(
      '${geraeteSpeicher.path}${Platform.pathSeparator}'
      '${DateiPersistenz.dateiName}',
    );
    final vorher = HttpOverrides.current;
    HttpOverrides.global = netz;
    addTearDown(() => HttpOverrides.global = vorher);
    addTearDown(() async {
      try {
        await geraeteSpeicher.delete(recursive: true);
      } on FileSystemException {
        // Reste im Temporärverzeichnis sind für die Prüfung ohne Belang.
      }
    });
  }

  /// Fire HD 10 quer (1920×1200 px, DPR 1,5 → 1280×800 dp).
  void alsFireHd10() {
    tester.view.physicalSize = const Size(1920, 1200);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// Phone im Querformat: die Phone-Quer-Prüfgröße des Projekts (844×390 dp
  /// mit Safe-Area-Insets) – das Gerät aus der Beobachtung des Issues.
  void alsPhoneQuer() {
    setzePruefViewport(tester, phoneQuer844);
  }

  bool sichtbar(String schluessel) =>
      find.byKey(Key(schluessel)).evaluate().isNotEmpty;

  /// Wartet, bis [bereit] zutrifft: Pumpt Frames und lässt den echten
  /// Event-Loop für Datei-Ein-/Ausgabe laufen.
  Future<void> warteBis(bool Function() bereit, String grund) async {
    for (var versuch = 0; versuch < 2000; versuch++) {
      await tester.pump();
      if (bereit()) return;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    fail(grund);
  }

  /// Öffnet die App komplett neu (frische App-Instanz, lädt aus der Datei im
  /// „Gerätespeicher“) und liefert das Speicher-Protokoll.
  Future<SpeicherProtokoll> appOeffnen() async {
    await tester.pumpWidget(const SizedBox());
    final protokoll = SpeicherProtokoll(const IoDateisystem(), geraeteSpeicher);
    final persistenz = DateiPersistenz(
      verzeichnis: () async => geraeteSpeicher,
      dateisystem: protokoll,
    );
    await tester.pumpWidget(
      MuenzRaketeApp(persistenz: persistenz, sound: sound, sprache: sprache),
    );
    await warteBis(
      () =>
          sichtbar('welt_zurueck_button') ||
          sichtbar('alters_abfrage_screen') ||
          sichtbar('charakter_vorschau') ||
          sichtbar('start_button'),
      'Die App hat den Startbildschirm nach 40 s nicht erreicht.',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    return protokoll;
  }

  Map<String, Object?>? hauptdateiLesen() => hauptDatei.existsSync()
      ? jsonDecode(hauptDatei.readAsStringSync()) as Map<String, Object?>
      : null;

  void hauptdateiSchreiben(Map<String, Object?> stand) {
    geraeteSpeicher.createSync(recursive: true);
    hauptDatei.writeAsStringSync(jsonEncode(stand));
  }

  Future<void> warteAufDatei(
    bool Function(Map<String, Object?> datei) erwartet,
    String was,
  ) =>
      warteBis(
        () {
          final datei = hauptdateiLesen();
          return datei != null && erwartet(datei);
        },
        '$was steht nicht in der Spielstanddatei auf dem Gerät.',
      );

  /// Bildschirmfoto nach `build/abnahme-bilder/` – kein Prüfkriterium.
  Future<void> fotografieren(String name) async {
    try {
      await pumpeFuerGolden(tester);
      await expectLater(
        find.byType(MuenzRaketeApp),
        matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
      );
    } catch (e) {
      debugPrint('Bildschirmfoto $name konnte nicht erstellt werden: $e');
    }
  }

  /// Legt beim ersten Start ohne Spielstand einen Charakter (Locken) mit
  /// [alter] an und wartet, bis die Spielwelt und die Datei stehen.
  Future<void> kindAnlegen(int alter) async {
    await appOeffnen();
    expect(
      find.byKey(const Key('charakter_vorschau')),
      findsOneWidget,
      reason: 'Ohne Spielstand beginnt die App in der Charaktererstellung.',
    );
    await tester.tap(find.byKey(const Key('frisur_chip_locken')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('start_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await alterBeantworten(tester, alter);
    await warteBis(
      () => sichtbar('welt_zurueck_button'),
      '„Los geht\'s!“ hat nicht in die Spielwelt geführt.',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await warteAufDatei(
      (d) => d['alter'] == alter && d['character'] != null,
      'Der neue Spielstand mit Alter $alter',
    );
  }

  /// Tippt in der Spielwelt den Knopf „Für Eltern“: Die Sperre öffnet sich.
  Future<void> sperreOeffnen() async {
    expect(
      find.byKey(const Key('welt_zurueck_button')),
      findsOneWidget,
      reason: 'Zum Öffnen der Sperre steht das Kind in der Spielwelt.',
    );
    await tester.tap(find.byKey(const Key('eltern_knopf')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('sperre_screen')),
      findsOneWidget,
      reason: 'Der Knopf „Für Eltern“ öffnet die Sperre (AK6).',
    );
    expect(
      find.byKey(const Key('sperre_aufgabe')),
      findsOneWidget,
      reason: 'Die Sperre zeigt eine Rechenaufgabe.',
    );
    expect(
      find.byKey(const Key('ziffernfeld')),
      findsOneWidget,
      reason: 'Die Sperre zeigt das Ziffernfeld.',
    );
  }

  /// Öffnet den Eltern-Bereich wie ein Erwachsener: Knopf „Für Eltern“ in
  /// der Spielwelt, Sperre lösen. Danach steht die Eltern-Seite.
  Future<void> elternBereichOeffnen() async {
    await sperreOeffnen();
    await sperreLoesen(tester);
  }

  /// Legt den Schalter mit [schluessel] um, wie ein Erwachsener ihn antippt.
  Future<void> schalterTippen(Key schluessel) async {
    await tester.tap(find.byKey(schluessel));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// „Zurück“ auf der Eltern-Seite: zurück in die Spielwelt.
  Future<void> zurueckVonEltern() async {
    await tester.tap(find.byKey(ElternScreen.zurueckSchluessel));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('welt_zurueck_button')).hitTestable(),
      findsOneWidget,
      reason: '„Zurück“ kehrt zur Spielwelt zurück.',
    );
  }

  /// Das Kind öffnet die Garderobe und geht wieder zurück – das Öffnen spielt
  /// mit Tönen an einen Klick (die Garderobe selbst spielt beim Zurück keinen),
  /// mit Tönen aus keinen.
  Future<void> garderobeHuepfen() async {
    await tester.tap(find.byKey(const Key('charakter_ankleiden_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ankleide_screen')),
      findsOneWidget,
      reason: 'Der Garderoben-Knopf öffnet die Garderobe.',
    );
    await tester.tap(find.byKey(const Key('ankleide_zurueck_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('welt_zurueck_button')).hitTestable(),
      findsOneWidget,
      reason: 'Aus der Garderobe zurück steht die Spielwelt.',
    );
  }
}
