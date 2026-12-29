import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show ByteData;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/dateisystem.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/alters_dialog.dart';
import 'package:muenzrakete/ui/widgets/alters_picker.dart';
import 'package:muenzrakete/ui/widgets/charakterbogen.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';

import '../helfer/alters_abfrage.dart' show charakterbogenZeigen, sperreLoesen;
import '../helfer/layout_check.dart'
    show setzePruefViewport, tabletQuerKleinMitInsets;
import '../helfer/pruefgroessen.dart';
import '../ui/helpers/spiel_oeffnen.dart' show appStarten;
import '../ui/helpers/ui_checks.dart' show LayoutWaechter, pumpeFuerGolden;
import 'ui2t2_kit.dart' show fotografieren;
import 'welten_kit.dart' show SpeicherProtokoll;

/// Abnahme AP1 (Issue „Alters-Dialog im Querformat“) – Alters-Auswahl im
/// Querformat korrigiert (Alters-Dialog und Charakterbogen).
///
/// - AK1: „Golden-Tests des Alters-Dialogs und des Charakterbogens in
///   1280×800 und 2576×1189 (Quer) sowie 800×1280 (Hoch): Alle fünf Knöpfe
///   (6 bis 10) liegen vollständig innerhalb der Karten-Grenzen.“
/// - AK2: „Im Querformat ist die Karte vertikal zentriert; Kosmo-Text, Kopf
///   (Figur und Zahl) und Knöpfe passen ohne Überlauf hinein.“
/// - AK3: „Schriftgrößen von Kosmo-Text und großen Zahlen sind unverändert;
///   die Korrektur nutzt Abstände und Platzierung.“
/// - AK4: „Ein Test tippt im Querformat auf den Knopf 10 und belegt, dass das
///   Alter auf 10 gesetzt wird.“
/// - AK5: „Die Goldens sind neu erzeugt; die Vorher-Fassung ist nicht mehr
///   enthalten (Golden-Vergleich läuft gegen die neuen Bilder grün).“
///
/// Anpassung an das Issue „Eltern-Bereich mit Erwachsenen-Sperre, Ton-Schalter
/// und Alter fehlt“ (AP1): Der Charakterbogen ist aus der App nicht mehr
/// erreichbar (das Alter ändert sich nur noch im Eltern-Bereich hinter der
/// Sperre). Seine Layout- und Golden-Prüfungen (AK1–AK3, AK5) öffnen ihn
/// deshalb direkt über der Spielwelt (Helfer `charakterbogenZeigen`) – der
/// Dialog und seine Goldens sind unverändert Teil der Suite. Dass das Alter
/// „auf 10 gesetzt wird“ (AK4), prüft jetzt der Weg des Eltern-Bereichs:
/// Knopf „Für Eltern“ → Sperre lösen → Eltern-Seite, 10 hervorgehoben und in
/// der Datei.
///
/// Gespielt wie ein Kind auf dem Tablet (Fire HD 10 quer, logische Pixel bei
/// devicePixelRatio 1 – Annahme der Spezifikation): App öffnen → Charakter
/// steht (Standard) → „Fertig – los geht's!“ → Kosmo fragt „Wie alt bist
/// du?“ → die Karte mit den fünf Zahlenknöpfen. Der Charakterbogen zeigt
/// denselben Aufbau mit der eigenen Figur und dem bisherigen Alter im Kopf.
///
/// Zu den Prüfgrößen (Spezifikation, Annahmen): 1280×800 (Fire HD 10 quer),
/// 2576×1189 (Phone-Quer) und 800×1280 (Hochformat), alle mit
/// devicePixelRatio 1.0. Für 1280×800 und 2576×1189 liegen die Goldens der
/// Spezifikation in der einen Golden-Suite des Projekts (`test/ui/goldens`,
/// verglichen in `test/ui/goldens_test.dart` und
/// `test/langsam/goldens_langsam_test.dart`); sie werden hier nicht ein
/// zweites Mal über `matchesGoldenFile` referenziert (Issue „Spielstand sicher
/// speichern“, AP6: jede Golden-Datei an genau einer Stelle), sondern der
/// aktuelle Bildschirm wird mit demselben Vergleich (`GoldenFileComparator`)
/// gegen die committeten Bilder geprüft. Ein Golden im Hochformat ist seit
/// „AP7 – Hochformat-Prüfungen entfernen“ (App läuft fest im Querformat)
/// im Golden-Set nicht erlaubt – die Hochformat-Größe prüfen hier die
/// Rect-Tests (AK1) und ein Bildschirmfoto nach `build/abnahme-bilder/`.
///
/// Die Karte wird über die Testschlüssel des Entwurfs gefunden
/// (`alters_karte`, `kosmo_text`, `alters_knopf_6` … `alters_knopf_10`; der
/// Charakterbogen stellt `cb_` voran) und gegen die sichtbare Dialog-Karte
/// (`alter_karte`) und die sichtbaren Zahlen gespiegelt. Die Schriftgrößen
/// sind die Werte vor der Korrektur, fest hinterlegt (Spezifikation,
/// Annahmen): Kosmo-Text 18, Knopf-Zahl 28, große Zahl im Kopf 40.
void main() {
  autoUpdateGoldenFiles = true;

  /// Hochformat-Prüfgröße der Spezifikation (800×1280, keine Insets).
  const hochKlein = Pruefgroesse(
    name: 'hoch_800x1280',
    groesse: Size(800, 1280),
  );

  /// Die Prüfgrößen des Akzeptanzkriteriums 1 – quer, quer (Phone), hoch –
  /// dazu das kleinste Tablet mit Systemleisten (Statusleiste 32,
  /// Navigationsleiste 48 dp: so sieht ein echtes Fire HD 10 aus).
  const pruefgroessen = <Pruefgroesse>[
    querKlein,
    phoneQuerGross,
    hochKlein,
    tabletQuerKleinMitInsets,
  ];

  bool sichtbar(String schluessel) =>
      find.byKey(Key(schluessel)).evaluate().isNotEmpty;

  bool istQuerformat(Pruefgroesse groesse) =>
      groesse.groesse.width > groesse.groesse.height;

  /// Schlüssel der Karten-Hülle für die Ansicht (Entwurf: `alters_karte`,
  /// Charakterbogen `cb_alters_karte`).
  Key kartenSchluessel(bool bogen) =>
      AltersDialog.kartenSchluessel(bogen ? Charakterbogen.schluesselPraefix : '');

  /// Schlüssel der Kosmo-Leiste für die Ansicht.
  Key kosmoSchluessel(bool bogen) =>
      AltersDialog.kosmoSchluessel(bogen ? Charakterbogen.schluesselPraefix : '');

  /// Schlüssel der Knopf-Hülle für [alter] in der Ansicht.
  Key knopfSchluessel(bool bogen, int alter) => AltersPicker.huellenSchluessel(
    alter,
    bogen ? Charakterbogen.schluesselPraefix : '',
  );

  /// Öffnet die Ansicht wie ein Kind sie sieht: der Alters-Dialog beim
  /// ersten Start („Fertig – los geht's!“), der Charakterbogen über der
  /// Spielwelt (vorher Alter 7 gewählt; seit dem Eltern-Bereich führt kein
  /// Knopf der App mehr zum Bogen – er wird direkt geöffnet).
  Future<void> ansichtOeffnen(WidgetTester tester, {required bool bogen}) async {
    await appStarten(tester);
    await tester.tap(find.byKey(const Key('start_button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    if (!bogen) {
      expect(
        find.byKey(const Key('alter_karte')),
        findsOneWidget,
        reason: '„Fertig – los geht\'s!“ öffnet den Alters-Dialog.',
      );
      return;
    }
    // Erster Start mit Alter 7 → Spielwelt → Charakterbogen darüber.
    await tester.tap(find.byKey(AltersPicker.schluessel(7)));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(AltersDialog.weiterKnopf));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('welt_zurueck_button')),
      findsOneWidget,
      reason: '„Los geht\'s!“ führt in die Spielwelt.',
    );
    await charakterbogenZeigen(tester);
    expect(
      find.byKey(const Key('charakterbogen_kopf')),
      findsOneWidget,
      reason: 'Der Charakterbogen steht über der Spielwelt.',
    );
  }

  /// Farbe der Fläche des Zahlenknopfs [alter] (hervorgehoben = Aktionsfarbe).
  Color knopfFarbe(WidgetTester tester, bool bogen, int alter) => tester
      .widget<Material>(
        find
            .descendant(
              of: find.byKey(knopfSchluessel(bogen, alter)),
              matching: find.byType(Material),
            )
            .first,
      )
      .color!;

  /// Farbe der Fläche des Zahlenknopfs [alter] im Alters-Picker der
  /// Eltern-Seite (Hüllen mit Vorsatz `eltern_`).
  Color elternKnopfFarbe(WidgetTester tester, int alter) => tester
      .widget<Material>(
        find
            .descendant(
              of: find.byKey(AltersPicker.huellenSchluessel(alter, 'eltern_')),
              matching: find.byType(Material),
            )
            .first,
      )
      .color!;

  /// Öffnet den Eltern-Bereich aus der Spielwelt wie ein Erwachsener: Knopf
  /// „Für Eltern“ antippen, die Sperre lösen (Helfer `sperreLoesen`). Danach
  /// steht die Eltern-Seite mit „Alter des Kindes“.
  Future<void> elternBereichOeffnen(WidgetTester tester) async {
    expect(
      find.byKey(const Key('eltern_knopf')).hitTestable(),
      findsOneWidget,
      reason: 'Der Knopf „Für Eltern“ steht antippbar in der Spielwelt.',
    );
    await tester.tap(find.byKey(const Key('eltern_knopf')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await sperreLoesen(tester);
    expect(
      find.text('Alter des Kindes'),
      findsOneWidget,
      reason: 'Die Eltern-Seite zeigt die Zeile „Alter des Kindes“.',
    );
    expect(
      find.text('Für Eltern'),
      findsOneWidget,
      reason: 'Die Eltern-Seite trägt den Titel „Für Eltern“.',
    );
  }

  /// Liegt [innen] auf allen Seiten vollständig in [aussen] (Toleranz
  /// eines halben Pixels für gerundete Kanten)?
  bool liegtIn(Rect innen, Rect aussen) =>
      innen.left >= aussen.left - 0.5 &&
      innen.right <= aussen.right + 0.5 &&
      innen.top >= aussen.top - 0.5 &&
      innen.bottom <= aussen.bottom + 0.5;

  String kurz(Rect r) =>
      '(${r.left.toStringAsFixed(1)}, ${r.top.toStringAsFixed(1)})–'
      '(${r.right.toStringAsFixed(1)}, ${r.bottom.toStringAsFixed(1)})';

  /// AK1, AK2 und Anforderung 4 für die offene Ansicht: Alle fünf Knöpfe
  /// liegen vollständig in der Karte und sind ohne Scrollen treffbar; im
  /// Querformat ist die Karte vertikal (und horizontal) mittig; Kosmo-Text,
  /// Kopf und Knöpfe passen ohne Überlauf oder Clipping hinein.
  void pruefeKarte(
    WidgetTester tester, {
    required Pruefgroesse groesse,
    required bool bogen,
    required String wo,
  }) {
    final karte = tester.getRect(find.byKey(kartenSchluessel(bogen)));
    expect(
      tester.getRect(find.byKey(const Key('alter_karte'))),
      karte,
      reason: '$wo: Die Karten-Hülle des Entwurfs ist die sichtbare Karte.',
    );

    // AK1: alle fünf Knöpfe vollständig in der Karte.
    for (final alter in wahlbareAlter) {
      final knopf = find.byKey(knopfSchluessel(bogen, alter));
      expect(knopf, findsOneWidget, reason: '$wo: Knopf $alter steht auf der Karte.');
      final rect = tester.getRect(knopf);
      final zahl = tester.getRect(
        find.descendant(of: knopf, matching: find.text('$alter')),
      );
      expect(
        liegtIn(zahl, rect),
        isTrue,
        reason: '$wo: Der Schlüssel von Knopf $alter gehört zur Fläche mit der '
            'sichtbaren Zahl $alter (Zahl ${kurz(zahl)}, Knopf ${kurz(rect)}).',
      );
      expect(
        liegtIn(rect, karte),
        isTrue,
        reason: '$wo (AK1): Knopf $alter liegt vollständig innerhalb der '
            'Karte – Knopf ${kurz(rect)}, Karte ${kurz(karte)}.',
      );
      expect(
        knopf.hitTestable(),
        findsOneWidget,
        reason: '$wo (Anforderung 4): Knopf $alter ist ohne Scrollen treffbar.',
      );
    }
    expect(
      find.descendant(
        of: find.byKey(const Key('alter_karte')),
        matching: find.byType(Scrollable),
      ),
      findsNothing,
      reason: '$wo (Anforderung 4): Die Karte braucht kein Scrollen.',
    );

    // AK2: Kosmo-Leiste, Kopf (Figur und Zahl) und Knopfreihe passen hinein.
    final kosmo = tester.getRect(find.byKey(kosmoSchluessel(bogen)));
    expect(
      liegtIn(kosmo, karte),
      isTrue,
      reason: '$wo (AK2): Die Kosmo-Leiste liegt in der Karte – '
          'Kosmo ${kurz(kosmo)}, Karte ${kurz(karte)}.',
    );
    expect(
      tester
          .renderObject<RenderParagraph>(
            find.descendant(
              of: find.byKey(const Key('alter_karte')),
              matching: find.byKey(const Key('companion_text')),
            ),
          )
          .didExceedMaxLines,
      isFalse,
      reason: '$wo (AK2): Der Kosmo-Text ist vollständig zu sehen (kein Clipping).',
    );
    final picker = tester.getRect(
      find.descendant(
        of: find.byKey(const Key('alter_karte')),
        matching: find.byKey(const Key('alters_picker')),
      ),
    );
    expect(
      liegtIn(picker, karte),
      isTrue,
      reason: '$wo (AK2): Die Knopfreihe liegt in der Karte – '
          'Reihe ${kurz(picker)}, Karte ${kurz(karte)}.',
    );
    if (bogen) {
      for (final schluessel in const [
        'charakterbogen_kopf',
        'charakterbogen_figur',
      ]) {
        final rect = tester.getRect(
          find.descendant(
            of: find.byKey(const Key('alter_karte')),
            matching: find.byKey(Key(schluessel)),
          ),
        );
        expect(
          liegtIn(rect, karte),
          isTrue,
          reason: '$wo (AK2): „$schluessel“ liegt in der Karte – '
              '${kurz(rect)} in ${kurz(karte)}.',
        );
      }
      final grosseZahl = tester.getRect(
        find.byKey(CharakterKopf.grosseZahlHuelle),
      );
      expect(
        liegtIn(grosseZahl, karte),
        isTrue,
        reason: '$wo (AK2): Die große Zahl des Kopfes liegt in der Karte – '
            '${kurz(grosseZahl)} in ${kurz(karte)}.',
      );
    }

    // Die Karte liegt im nutzbaren Bereich (Safe Area) des Bildschirms.
    final safe = groesse.safeArea;
    expect(
      liegtIn(karte, safe),
      isTrue,
      reason: '$wo: Die Karte liegt vollständig auf dem Bildschirm – '
          '${kurz(karte)} in ${kurz(safe)}.',
    );

    // AK2: Im Querformat ist die Karte vertikal mittig (gleicher Freiraum
    // oben und unten, Toleranz 1 dp) – und nach dem Entwurf auch horizontal.
    if (istQuerformat(groesse)) {
      final oben = karte.top - safe.top;
      final unten = safe.bottom - karte.bottom;
      expect(
        (oben - unten).abs(),
        lessThanOrEqualTo(1.0),
        reason: '$wo (AK2): Die Karte ist vertikal zentriert – Freiraum oben '
            '${oben.toStringAsFixed(1)} dp, unten ${unten.toStringAsFixed(1)} dp '
            '(Toleranz 1 dp).',
      );
      final links = karte.left - safe.left;
      final rechts = safe.right - karte.right;
      expect(
        (links - rechts).abs(),
        lessThanOrEqualTo(1.0),
        reason: '$wo: Die Karte ist horizontal zentriert – Freiraum links '
            '${links.toStringAsFixed(1)} dp, rechts ${rechts.toStringAsFixed(1)} dp.',
      );
    }
  }

  /// AK3: Die Schriftgrößen sind unverändert (Werte vor der Korrektur):
  /// Kosmo-Text 18, Knopf-Zahl 28, große Zahl im Kopf 40 – in jeder Größe,
  /// auch wo der Platz knapp wird.
  void pruefeSchriften(WidgetTester tester, {required bool bogen, required String wo}) {
    final kosmoText = tester.widget<Text>(
      find.descendant(
        of: find.byKey(kosmoSchluessel(bogen)),
        matching: find.byKey(const Key('companion_text')),
      ),
    );
    expect(
      kosmoText.style?.fontSize,
      18,
      reason: '$wo (AK3): Der Kosmo-Text behält seine Schriftgröße 18.',
    );
    for (final alter in wahlbareAlter) {
      final zahl = tester.widget<Text>(
        find.descendant(
          of: find.byKey(knopfSchluessel(bogen, alter)),
          matching: find.text('$alter'),
        ),
      );
      expect(
        zahl.style?.fontSize,
        28,
        reason: '$wo (AK3): Die große Zahl $alter behält ihre Schriftgröße 28.',
      );
    }
    if (bogen) {
      final grosseZahl = tester.widget<Text>(
        find.byKey(CharakterKopf.alterZahl),
      );
      expect(
        grosseZahl.style?.fontSize,
        40,
        reason: '$wo (AK3): Die große Zahl im Kopf behält ihre Schriftgröße 40.',
      );
    }
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` – kein Prüfkriterium, ein
  /// misslungenes Foto lässt keinen Test scheitern.
  Future<void> foto(WidgetTester tester, String name) async {
    try {
      await fotografieren(tester, name);
    } catch (fehler) {
      printOnFailure('Bildschirmfoto „$name“ nicht entstanden: $fehler');
    }
  }

  // -------------------------------------------------------------------------
  // AK1 + AK2 + AK3: Karte, Knöpfe und Schriften in den Prüfgrößen
  // -------------------------------------------------------------------------

  for (final groesse in pruefgroessen) {
    for (final bogen in [false, true]) {
      final ansicht = bogen ? 'Charakterbogen' : 'Alters-Dialog';
      final format = istQuerformat(groesse) ? 'quer' : 'hoch';
      final name = '${groesse.groesse.width.toInt()}×${groesse.groesse.height.toInt()}';
      testWidgets(
        '$ansicht in $name ($format): Alle fünf Knöpfe 6–10 liegen vollständig in '
        'der Karte, im Querformat steht sie vertikal mittig, Kosmo-Text, Kopf und '
        'Knöpfe passen ohne Überlauf hinein, die Schriften sind unverändert '
        '(AK1, AK2, AK3)',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          setzePruefViewport(tester, groesse);
          await ansichtOeffnen(tester, bogen: bogen);
          final wo = '$ansicht in $name';

          expect(
            tester.view.devicePixelRatio,
            1.0,
            reason: '$wo: Logische Pixel bei devicePixelRatio 1 (Annahme der Spezifikation).',
          );
          pruefeKarte(tester, groesse: groesse, bogen: bogen, wo: wo);
          pruefeSchriften(tester, bogen: bogen, wo: wo);

          waechter.pruefen();

          // Bildschirmfoto für den Owner (die drei Prüfgrößen der Spezifikation).
          if (groesse != tabletQuerKleinMitInsets) {
            await foto(
              tester,
              'ap1-${bogen ? 'charakterbogen' : 'alters-dialog'}-$format-'
              '${groesse.groesse.width.toInt()}x${groesse.groesse.height.toInt()}',
            );
          }
        },
      );
    }
  }

  // -------------------------------------------------------------------------
  // AK4: Tipp auf den Knopf 10 setzt das Alter auf 10 (Querformat)
  // -------------------------------------------------------------------------

  group('AK4: Ein Tipp auf den Knopf 10 setzt das Alter auf 10', () {
    late Directory geraeteSpeicher;
    late File hauptDatei;

    setUp(() {
      geraeteSpeicher = Directory.systemTemp.createTempSync(
        'muenzrakete_ap1_alters_dialog_',
      );
      hauptDatei = File(
        '${geraeteSpeicher.path}${Platform.pathSeparator}'
        '${DateiPersistenz.dateiName}',
      );
    });

    tearDown(() async {
      try {
        await geraeteSpeicher.delete(recursive: true);
      } on FileSystemException {
        // Reste im Temporärverzeichnis sind für die Prüfung ohne Belang.
      }
    });

    /// Wartet, bis [bereit] zutrifft: pumpt Frames und lässt den echten
    /// Event-Loop für die Datei-Ein-/Ausgabe laufen.
    Future<void> warteBis(
      WidgetTester tester,
      bool Function() bereit,
      String grund,
    ) async {
      for (var versuch = 0; versuch < 2000; versuch++) {
        await tester.pump();
        if (bereit()) return;
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
      }
      fail(grund);
    }

    Map<String, Object?>? hauptdateiLesen() => hauptDatei.existsSync()
        ? jsonDecode(hauptDatei.readAsStringSync()) as Map<String, Object?>
        : null;

    Future<void> warteAufDatei(
      WidgetTester tester,
      bool Function(Map<String, Object?> datei) erwartet,
      String was,
    ) => warteBis(
      tester,
      () {
        final datei = hauptdateiLesen();
        return datei != null && erwartet(datei);
      },
      '$was steht nicht in der Spielstanddatei auf dem Gerät.',
    );

    /// Öffnet die echte App mit echter Datei-Persistenz im
    /// „Gerätespeicher“ (Feuer HD 10 quer: 1280×800 dp, DPR 1).
    Future<void> appOeffnen(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      final protokoll = SpeicherProtokoll(const IoDateisystem(), geraeteSpeicher);
      await tester.pumpWidget(
        MuenzRaketeApp(
          persistenz: DateiPersistenz(
            verzeichnis: () async => geraeteSpeicher,
            dateisystem: protokoll,
          ),
          sound: FakeSoundService(),
          sprache: FakeSpeechService(),
        ),
      );
      await warteBis(
        tester,
        () => sichtbar('start_button') || sichtbar('welt_zurueck_button'),
        'Die App hat den Startbildschirm nach 40 s nicht erreicht.',
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    }

    testWidgets(
      'AK4: Im Querformat (1280×800) tippt das Kind beim ersten Start auf den '
      'Knopf 10 – Kosmo bestätigt „Du bist 10“, 10 ist hervorgehoben, das Alter 10 '
      'steht sofort in der Spielstanddatei, und nach „Los geht\'s!“ zeigt der '
      'Eltern-Bereich die 10',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        setzePruefViewport(tester, querKlein);
        await appOeffnen(tester);
        expect(
          find.byKey(const Key('charakter_vorschau')),
          findsOneWidget,
          reason: 'Ohne Spielstand beginnt die App in der Charaktererstellung.',
        );

        // „Fertig – los geht's!“ → Kosmo fragt das Alter.
        await tester.tap(find.byKey(const Key('start_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('alter_karte')),
          findsOneWidget,
          reason: '„Fertig – los geht\'s!“ öffnet den Alters-Dialog.',
        );
        expect(
          find.byKey(AltersDialog.weiterKnopf),
          findsNothing,
          reason: 'Vor der Wahl gibt es keinen Weiter-Knopf.',
        );
        pruefeKarte(tester, groesse: querKlein, bogen: false, wo: 'Alters-Dialog vor der Wahl');

        // Der Tipp auf den Knopf 10.
        await tester.tap(find.byKey(knopfSchluessel(false, 10)));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // Sichtbar: Kosmo bestätigt, 10 ist hervorgehoben, „Los geht's!“ steht.
        expect(
          find.text(KosmoTexte.alterBestaetigt(10)),
          findsOneWidget,
          reason: 'AK4: Nach dem Tipp auf 10 bestätigt Kosmo das Alter 10.',
        );
        expect(
          knopfFarbe(tester, false, 10),
          AppColors.aktion,
          reason: 'AK4: Der Knopf 10 ist hervorgehoben.',
        );
        expect(
          knopfFarbe(tester, false, 6),
          isNot(AppColors.aktion),
          reason: 'AK4: Die übrigen Knöpfe sind nicht hervorgehoben.',
        );
        expect(
          find.byKey(AltersDialog.weiterKnopf),
          findsOneWidget,
          reason: 'Nach der Wahl erscheint „Los geht\'s!“.',
        );
        // Auch mit „Los geht's!“ bleibt alles in der mittigen Karte.
        pruefeKarte(tester, groesse: querKlein, bogen: false, wo: 'Alters-Dialog nach der Wahl');
        expect(
          liegtIn(tester.getRect(find.byKey(AltersDialog.weiterKnopf)), tester.getRect(find.byKey(kartenSchluessel(false)))),
          isTrue,
          reason: '„Los geht\'s!“ liegt in der Karte.',
        );
        await foto(tester, 'ap1-alters-dialog-10-gewaehlt-quer-1280x800');

        // Gespeichert: Das Alter 10 steht sofort nach dem Tipp in der
        // Spielstanddatei auf dem Gerät – noch vor „Los geht's!“.
        await warteAufDatei(
          tester,
          (d) => d['alter'] == 10,
          'Das Alter 10 nach dem Tipp auf den Knopf 10',
        );

        // „Los geht's!“ → Spielwelt; der Spielstand ist mit Alter 10 angelegt.
        await tester.tap(find.byKey(AltersDialog.weiterKnopf));
        // Mit echter Datei-Persistenz legt die App den Spielstand erst mit
        // der echten Datei an – die Spielwelt kommt nach dem Speichern.
        await warteBis(
          tester,
          () => sichtbar('welt_zurueck_button'),
          '„Los geht\'s!“ hat nicht in die Spielwelt geführt.',
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await warteAufDatei(
          tester,
          (d) => d['alter'] == 10 && d['character'] != null,
          'Der angelegte Spielstand mit Alter 10',
        );

        // Das gewählte Alter 10 zeigt die App jetzt im Eltern-Bereich (seit
        // dem Issue „Eltern-Bereich mit Erwachsenen-Sperre …“ ist der
        // Charakterbogen nicht mehr erreichbar): Knopf „Für Eltern“ → Sperre
        // lösen → Eltern-Seite, 10 hervorgehoben.
        await elternBereichOeffnen(tester);
        for (final alter in wahlbareAlter) {
          final knopf = find.byKey(AltersPicker.huellenSchluessel(alter, 'eltern_'));
          expect(knopf, findsOneWidget, reason: 'AK4: Der Eltern-Bereich hat den Knopf $alter.');
          expect(knopf.hitTestable(), findsOneWidget, reason: 'AK4: Der Knopf $alter ist treffbar.');
          expect(
            liegtIn(tester.getRect(knopf), tester.getRect(find.byKey(const Key('eltern_karte')))),
            isTrue,
            reason: 'AK4: Knopf $alter liegt vollständig in der Karte des Eltern-Bereichs.',
          );
        }
        expect(
          elternKnopfFarbe(tester, 10),
          AppColors.aktion,
          reason: 'AK4: Im Eltern-Bereich ist der Knopf 10 hervorgehoben – das '
              'gewählte Alter 10 steht in der App.',
        );
        for (final anderes in wahlbareAlter.where((a) => a != 10)) {
          expect(
            elternKnopfFarbe(tester, anderes),
            isNot(AppColors.aktion),
            reason: 'AK4: Der Knopf $anderes ist nicht hervorgehoben.',
          );
        }
        waechter.pruefen();
      },
    );

    testWidgets(
      'AK4: Im Querformat (1280×800) ändert ein Erwachsener im Eltern-Bereich '
      'das Alter von 7 auf 10 – der Knopf 10 springt hervor, das Alter 10 steht '
      'sofort in der Spielstanddatei, „Zurück“ kehrt in die Spielwelt, und der '
      'Eltern-Bereich zeigt beim nächsten Öffnen weiter die 10',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        setzePruefViewport(tester, querKlein);
        await appOeffnen(tester);

        // Erster Start mit Alter 7 → Spielwelt.
        await tester.tap(find.byKey(const Key('start_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(AltersPicker.schluessel(7)));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(AltersDialog.weiterKnopf));
        // Mit echter Datei-Persistenz legt die App den Spielstand erst mit
        // der echten Datei an – die Spielwelt kommt nach dem Speichern.
        await warteBis(
          tester,
          () => sichtbar('welt_zurueck_button'),
          '„Los geht\'s!“ hat nicht in die Spielwelt geführt.',
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await warteAufDatei(
          tester,
          (d) => d['alter'] == 7 && d['character'] != null,
          'Der angelegte Spielstand mit Alter 7',
        );

        // Eltern-Bereich öffnen: Knopf „Für Eltern“ → Sperre → Eltern-Seite,
        // das bisherige Alter 7 voreingestellt, kein „Los geht's!“ (jeder
        // Tipp wirkt sofort).
        await elternBereichOeffnen(tester);
        expect(
          elternKnopfFarbe(tester, 7),
          AppColors.aktion,
          reason: 'Der Eltern-Bereich zeigt das bisherige Alter 7 voreingestellt.',
        );
        expect(
          find.byKey(AltersDialog.weiterKnopf),
          findsNothing,
          reason: 'Es gibt keinen „Los geht\'s!“-Knopf – jeder Tipp wirkt sofort.',
        );
        for (final alter in wahlbareAlter) {
          expect(
            liegtIn(
              tester.getRect(find.byKey(AltersPicker.huellenSchluessel(alter, 'eltern_'))),
              tester.getRect(find.byKey(const Key('eltern_karte'))),
            ),
            isTrue,
            reason: 'Knopf $alter liegt vollständig in der Karte des Eltern-Bereichs '
                '(vor der Wahl).',
          );
        }
        await foto(tester, 'ap1-eltern-bereich-7-voreingestellt-quer-1280x800');

        // Der Tipp auf den Knopf 10 im Eltern-Bereich.
        await tester.tap(find.byKey(AltersPicker.huellenSchluessel(10, 'eltern_')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // Sichtbar: 10 ist hervorgehoben, 7 nicht mehr.
        expect(
          elternKnopfFarbe(tester, 10),
          AppColors.aktion,
          reason: 'AK4: Der Tipp auf den Knopf 10 hebt die 10 hervor.',
        );
        expect(
          elternKnopfFarbe(tester, 7),
          isNot(AppColors.aktion),
          reason: 'AK4: Das bisherige Alter 7 ist nicht mehr hervorgehoben.',
        );
        for (final alter in wahlbareAlter) {
          expect(
            liegtIn(
              tester.getRect(find.byKey(AltersPicker.huellenSchluessel(alter, 'eltern_'))),
              tester.getRect(find.byKey(const Key('eltern_karte'))),
            ),
            isTrue,
            reason: 'Knopf $alter liegt vollständig in der Karte des Eltern-Bereichs '
                '(nach der Wahl).',
          );
        }
        await foto(tester, 'ap1-eltern-bereich-10-gewaehlt-quer-1280x800');

        // Gespeichert: Das Alter 10 steht sofort nach dem Tipp in der Datei.
        await warteAufDatei(
          tester,
          (d) => d['alter'] == 10 && d['character'] != null,
          'Das Alter 10 nach dem Tipp auf den Knopf 10 im Eltern-Bereich',
        );

        // „Zurück“ kehrt in die Spielwelt; der Eltern-Bereich zeigt beim
        // nächsten Öffnen weiter die 10.
        await tester.tap(find.byKey(const Key('eltern_zurueck')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('eltern_screen')),
          findsNothing,
          reason: '„Zurück“ schließt den Eltern-Bereich.',
        );
        expect(
          find.byKey(const Key('sperre_screen')),
          findsNothing,
          reason: '„Zurück“ führt nicht erneut zur Sperre.',
        );
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Nach „Zurück“ steht das Kind wieder in der Spielwelt.',
        );
        await elternBereichOeffnen(tester);
        expect(
          elternKnopfFarbe(tester, 10),
          AppColors.aktion,
          reason: 'AK4: Das Alter 10 bleibt im Eltern-Bereich erhalten.',
        );
        waechter.pruefen();
      },
    );
  });

  // -------------------------------------------------------------------------
  // AK5: Goldens neu erzeugt, Vorher-Fassung nicht mehr enthalten
  // -------------------------------------------------------------------------

  /// Die Prüfgrößen mit Golden je Ansicht: 1920×1200 im normalen Lauf
  /// (`test/ui/goldens_test.dart`), 1280×800 und 2576×1189 im langsamen Lauf
  /// (`test/langsam/goldens_langsam_test.dart`).
  const goldenGroessen = [querKlein, querGross, phoneQuerGross];
  const goldenPraefixe = ['alters_dialog_', 'charakterbogen_'];

  test(
    'AK5: Die Goldens von Alters-Dialog und Charakterbogen liegen in 1280×800, '
    '1920×1200 und 2576×1189 neu erzeugt in der einen Golden-Suite – jede Datei '
    'wird genau einmal und streng verglichen, und kein Golden der Vorher-Fassung '
    'liegt mehr im Projekt',
    () {
      final projekt = _projekt();
      String relativ(FileSystemEntity eintrag) =>
          eintrag.path.substring(projekt.path.length + 1);

      // (a) Die sechs Goldens existieren – als PNG in der Prüfgröße
      //     (devicePixelRatio 1: Bilddatei = logische Größe).
      final suites = ['test/ui/goldens_test.dart', 'test/langsam/goldens_langsam_test.dart'];
      final pngs = Directory('${projekt.path}/test')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.png'))
          .toList();
      for (final praefix in goldenPraefixe) {
        for (final groesse in goldenGroessen) {
          final name = '$praefix${groesse.name}.png';
          final datei = File('${projekt.path}/test/ui/goldens/$name');
          expect(
            datei.existsSync(),
            isTrue,
            reason: 'AK5: Das Golden $name liegt in der Golden-Suite '
                '(test/ui/goldens) – die Goldens sind neu erzeugt.',
          );
          final (breite: b, hoehe: h) = _pngGroesse(datei);
          expect(
            (b, h),
            (groesse.groesse.width.toInt(), groesse.groesse.height.toInt()),
            reason: 'AK5: $name ist in der Prüfgröße ${groesse.name} erzeugt '
                '(devicePixelRatio 1) – gefunden $b×$h Pixel.',
          );

          // (b) Genau ein Vergleich in der Golden-Suite, streng (kein
          //     autoUpdateGoldenFiles), 1920×1200 im normalen Lauf, die
          //     weiteren Größen im langsamen Lauf.
          final stellen = [
            for (final suite in suites)
              if (File('${projekt.path}/$suite').readAsLinesSync().any(
                (zeile) => !zeile.trimLeft().startsWith('//') && zeile.contains('$praefix${groesse.name}.png'),
              ))
                suite,
          ];
          final erwartet = groesse == aufloesungNormal ? 'test/ui/goldens_test.dart' : 'test/langsam/goldens_langsam_test.dart';
          expect(
            stellen,
            [erwartet],
            reason: 'AK5: $name wird genau einmal verglichen – und zwar in '
                '$erwartet (gefunden: ${stellen.join(', ')}).',
          );
        }
      }
      for (final suite in suites) {
        final code = File('${projekt.path}/$suite').readAsLinesSync().where((z) => !z.trimLeft().startsWith('//')).join('\n');
        expect(
          RegExp(r'autoUpdateGoldenFiles\s*=\s*true').hasMatch(code),
          isFalse,
          reason: 'AK5: $suite vergleicht streng – setzt autoUpdateGoldenFiles nicht '
              'auf true (sonst liefe der Vergleich gegen jedes Bild grün).',
        );
      }

      // (c) Keine Vorher-Fassung: Unter test/ liegt von beiden Ansichten
      //     genau diese sechs Bilder – kein Golden unter anderem Namen, kein
      //     zweiter Golden-Ordner.
      final alle = pngs.map(relativ).where((p) => p.contains('alters_dialog') || p.contains('charakterbogen')).toList()..sort();
      expect(
        alle,
        [for (final p in goldenPraefixe) for (final g in goldenGroessen) 'test/ui/goldens/$p${g.name}.png']..sort(),
        reason: 'AK5: Die Vorher-Fassung ist nicht mehr enthalten – von Alters-Dialog '
            'und Charakterbogen liegen nur die neu erzeugten Goldens im Projekt.',
      );
    },
  );

  // Der aktuelle Bildschirm ist pixelgleich mit dem committeten Golden –
  // derselbe Vergleich, den `matchesGoldenFile` fährt (GoldenFileComparator),
  // nur ohne eine zweite Golden-Referenz in der Abnahme-Suite (AP6).
  Future<void> pruefeGleichGolden(WidgetTester tester, String praefix, Pruefgroesse groesse) async {
    final element = tester.element(find.byType(MuenzRaketeApp));
    final png = await tester.runAsync(() async {
      final bild = await captureImage(element);
      final bytes = await bild.toByteData(format: ui.ImageByteFormat.png);
      return bytes!.buffer.asUint8List();
    });
    final golden = File(
      '${_projekt().path}/test/ui/goldens/$praefix${groesse.name}.png',
    ).readAsBytesSync();
    final vergleich = await tester.runAsync(
      () => GoldenFileComparator.compareLists(png!, golden),
    );
    final diff = vergleich!.diffPercent;
    vergleich.dispose();
    expect(
      vergleich.passed,
      isTrue,
      reason: 'AK5: Der Golden-Vergleich läuft gegen das neue Bild '
          '$praefix${groesse.name}.png grün – der aktuelle Bildschirm weicht '
          'um ${diff.toStringAsFixed(3)} % der Pixel ab (Goldens nicht neu erzeugt '
          'oder Layout geändert).',
    );
  }

  for (final (praefix, bogen) in [('alters_dialog_', false), ('charakterbogen_', true)]) {
    final ansicht = bogen ? 'Charakterbogen' : 'Alters-Dialog';
    for (final groesse in goldenGroessen) {
      testWidgets(
        'AK5: Golden $ansicht — ${groesse.name}: der aktuelle Bildschirm ist '
        'pixelgleich mit dem neu erzeugten Golden',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          setzePruefViewport(tester, groesse);
          await ansichtOeffnen(tester, bogen: bogen);
          await pumpeFuerGolden(tester);
          waechter.pruefen();
          await pruefeGleichGolden(tester, praefix, groesse);
        },
      );
    }
  }
}

/// Pixelmaße einer PNG-Datei aus dem IHDR-Chunk (Bytes 16–23).
({int breite, int hoehe}) _pngGroesse(File datei) {
  final bytes = datei.readAsBytesSync();
  expect(
    bytes.sublist(0, 8),
    [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
    reason: '${datei.path} ist keine PNG-Datei.',
  );
  final kopf = ByteData.sublistView(bytes);
  return (breite: kopf.getUint32(16), hoehe: kopf.getUint32(20));
}

/// Projektverzeichnis (mit `pubspec.yaml`), von `flutter test` aus nach oben
/// gesucht.
Directory _projekt() {
  var verzeichnis = Directory.current.absolute;
  while (true) {
    if (File('${verzeichnis.path}/pubspec.yaml').existsSync()) {
      return verzeichnis;
    }
    final eltern = verzeichnis.parent;
    if (eltern.path == verzeichnis.path) {
      fail(
        'Kein Projektverzeichnis mit pubspec.yaml oberhalb von '
        '${Directory.current.path} gefunden.',
      );
    }
    verzeichnis = eltern;
  }
}
