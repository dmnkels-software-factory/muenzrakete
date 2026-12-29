import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/dateisystem.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/alter_stufe.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/alters_dialog.dart';
import 'package:muenzrakete/ui/widgets/alters_picker.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/alters_abfrage.dart' show alterBeantworten;
import '../helfer/layout_check.dart' show setzePruefViewport;
import '../helfer/pruefgroessen.dart' show phoneQuer844;
import 'ui_kit.dart' show LayoutWaechter, pumpeFuerGolden;
import 'welten_kit.dart' show NetzFaenger, SpeicherProtokoll, altstandVersion1;

/// Abnahme AP1 (Issue „Eltern-Bereich mit Erwachsenen-Sperre, Ton-Schalter
/// und Alter fehlt“) – Eltern-Bereich mit Sperre öffnen und Alter ändern.
///
/// - AK1: „Der Knopf „Für Eltern“ (Key `eltern_knopf`, `Symbol.schloss`,
///   Label „Für Eltern“) ersetzt den bisherigen Alters-Knopf `kosmo_knopf` in
///   der Spielwelt; das Alter lässt sich von der Spielwelt aus nicht mehr
///   ändern.“
/// - AK2: „Tippen auf den Knopf öffnet die Sperre mit einer Rechenaufgabe
///   a × b und einem Ziffernfeld; beide Faktoren sind zufällig aus 12–19 und
///   verschieden.“
/// - AK3: „Eine falsche Lösung öffnet den Eltern-Bereich nicht; nach drei
///   falschen Lösungen schließt die Sperre.“
/// - AK4: „Nach der richtigen Lösung öffnet sich die Eltern-Seite; das dort
///   mit dem Alters-Picker eingestellte Alter wird gespeichert und überlebt
///   den Neustart.“
/// - AK5: „Die Pflichtabfrage des Alters beim ersten Start bleibt
///   unverändert.“
///
/// Gespielt wie ein Kind und seine Eltern auf dem Tablet (Fire HD 10 quer:
/// 1920×1200 px bei DPR 1,5 → 1280×800 dp) – mit der echten App und der
/// echten Datei-Persistenz (`DateiPersistenz` auf `IoDateisystem`) in einem
/// echten Temporärverzeichnis als „Gerätespeicher“ (Muster aus
/// `welten_ap3_alter_aendern_test.dart`). Ein Neustart ist ein kompletter
/// Neustart (neue App-Instanz, Spielstand aus der Datei geladen). Geprüft
/// wird das Sichtbare (Knopf, Sperre, Eltern-Seite, Picker, Spielwelt) und
/// die Datei auf dem „Gerät“ – nicht interne Zwischenwerte.
///
/// Die Sperre würfelt ihre Aufgabe bei jedem Öffnen neu; die Aufgabe wird vom
/// Bildschirm gelesen (Key `sperre_aufgabe`, Text „17 × 14“) und gelöst, die
/// Ziffern über das Ziffernfeld getippt.
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium, lassen keinen Test scheitern.
void main() {
  autoUpdateGoldenFiles = true;
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Der Knopf „Für Eltern“ der Spielwelt.
  final elternKnopf = find.byKey(const Key('eltern_knopf'));

  /// Prüft den Knopf „Für Eltern“ oben rechts (AK1): Key `eltern_knopf`,
  /// antippbar, rund und mindestens 48 dp, oben rechts, mindestens
  /// [mindestAbstand] rechts vom Garderoben-Knopf (12 dp im Tablet-Layout, 8 dp
  /// im kompakten Phone-Querformat), mit dem Schloss-Symbol und dem Label
  /// „Für Eltern“ für den Screenreader – und ohne Alter als Zahl.
  void pruefeElternKnopf(
    WidgetTester tester,
    String wo, {
    double mindestAbstand = AppSpacing.s12,
  }) {
    expect(
      elternKnopf,
      findsOneWidget,
      reason: '$wo: Genau ein Knopf „Für Eltern“ (Key eltern_knopf) steht in '
          'der Spielwelt (AK1).',
    );
    expect(
      elternKnopf.hitTestable(),
      findsOneWidget,
      reason: '$wo: Der Knopf „Für Eltern“ ist antippbar (AK1).',
    );
    final rect = tester.getRect(elternKnopf);
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    expect(
      rect.center.dx,
      greaterThan(screen.width / 2),
      reason: '$wo: Der Knopf steht rechts ($rect bei $screen).',
    );
    expect(
      rect.center.dy,
      lessThan(screen.height / 2),
      reason: '$wo: Der Knopf steht oben ($rect bei $screen).',
    );
    expect(
      rect.width,
      greaterThanOrEqualTo(AppTouch.min),
      reason: '$wo: Der Knopf ist mindestens $AppTouch.min dp breit.',
    );
    expect(
      rect.height,
      greaterThanOrEqualTo(AppTouch.min),
      reason: '$wo: Der Knopf ist mindestens $AppTouch.min dp hoch.',
    );
    expect(
      rect.width,
      closeTo(rect.height, 0.5),
      reason: '$wo: Der Knopf ist rund – Breite und Höhe sind gleich.',
    );
    final garderobe = tester.getRect(
      find.byKey(const Key('charakter_ankleiden_button')),
    );
    expect(
      rect.left - garderobe.right,
      greaterThanOrEqualTo(mindestAbstand - 0.5),
      reason: '$wo: Der Knopf liegt mindestens $mindestAbstand dp rechts vom '
          'Garderoben-Knopf ($rect zu $garderobe).',
    );
    expect(
      find.descendant(
        of: elternKnopf,
        matching: find.byWidgetPredicate(
          (w) => w is SymbolBild && w.symbol == Symbol.schloss,
        ),
      ),
      findsOneWidget,
      reason: '$wo: Der Knopf zeigt das Schloss (Symbol.schloss, AK1).',
    );
    expect(
      find.descendant(
        of: elternKnopf,
        matching: find.byWidgetPredicate(
          (w) => w is SymbolBild && w.symbol != Symbol.schloss,
        ),
      ),
      findsNothing,
      reason: '$wo: Kein anderes Symbol im Knopf.',
    );
    expect(
      find.descendant(of: elternKnopf, matching: find.byType(Text)),
      findsNothing,
      reason: '$wo: Der Knopf zeigt kein Alter als Zahl mehr – der frühere '
          'Alters-Knopf ist ersetzt (AK1).',
    );
    final semantik = tester.ensureSemantics();
    try {
      final daten = tester.getSemantics(elternKnopf).getSemanticsData();
      expect(
        daten.label,
        'Für Eltern',
        reason: '$wo: Der Knopf heißt für den Screenreader „Für Eltern“ (AK1).',
      );
      expect(
        daten.flagsCollection.isButton,
        isTrue,
        reason: '$wo: Der Screenreader erkennt den Knopf als Knopf.',
      );
    } finally {
      semantik.dispose();
    }
    expect(
      find.byKey(const Key('kosmo_knopf')),
      findsNothing,
      reason: '$wo: Der frühere Alters-Knopf kosmo_knopf ist weg (AK1).',
    );
  }

  /// Prüft, dass auf dem Bildschirm nichts ist, womit sich das Alter ändern
  /// lässt: kein Alters-Picker, kein Charakterbogen, keine Eltern-Seite.
  void pruefeKeinAlterWaehlbar(WidgetTester tester, String wo) {
    expect(
      find.byType(AltersPicker),
      findsNothing,
      reason: '$wo: Hier gibt es keinen Alters-Picker (AK1).',
    );
    for (final alter in wahlbareAlter) {
      expect(
        find.byKey(AltersPicker.schluessel(alter)),
        findsNothing,
        reason: '$wo: Kein Knopf für Alter $alter (AK1).',
      );
    }
    expect(
      find.byKey(const Key('alter_karte')),
      findsNothing,
      reason: '$wo: Kein Charakterbogen offen (AK1).',
    );
    expect(
      find.byKey(const Key('charakterbogen_kopf')),
      findsNothing,
      reason: '$wo: Kein Charakterbogen-Kopf im Baum (AK1).',
    );
    expect(
      find.byKey(const Key('eltern_screen')),
      findsNothing,
      reason: '$wo: Die Eltern-Seite ist nicht offen (AK1).',
    );
  }

  /// Liest die Aufgabe der offenen Sperre: (a, b) aus „a × b“.
  (int, int) aufgabeLesen(WidgetTester tester) {
    final text = tester.widget<Text>(find.byKey(const Key('sperre_aufgabe')));
    final teile = text.data!.split(' × ');
    expect(teile.length, 2, reason: 'Die Aufgabe steht als „a × b“ da.');
    return (int.parse(teile[0]), int.parse(teile[1]));
  }

  /// Text der Eingabezeile der Sperre (getippte Ziffern oder Platzhalter).
  String eingabeText(WidgetTester tester) => tester
      .widget<Text>(find.byKey(const Key('sperre_eingabe_text')))
      .data!;

  group('AP1 – Knopf „Für Eltern“ ersetzt den Alters-Knopf (AK1)', () {
    testWidgets(
      'Erster Start auf dem Fire HD 10 (quer): Charakter anlegen und Alter 7 wählen → Spielwelt → oben rechts steht der runde Knopf „Für Eltern“ (eltern_knopf, Schloss-Symbol, Label „Für Eltern“, ≥ 48 dp, 12 dp rechts vom Garderoben-Knopf), kein kosmo_knopf, kein Alters-Picker in der Welt → Tipp auf die eigene Figur, Garderobe und Planeten ändern das Alter nicht → Neustart: derselbe Knopf',
      (tester) async {
        final lauf = _Lauf(tester);
        lauf.einrichten();
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        lauf.alsFireHd10();
        await lauf.kindAnlegen(7);

        pruefeElternKnopf(tester, 'Spielwelt nach der Anmeldung');
        pruefeKeinAlterWaehlbar(tester, 'Spielwelt');
        await lauf.fotografieren('ap1-spielwelt-eltern-knopf');

        // Das Kind tippt alles an, was es sieht: Figur, Garderobe, Planet.
        // Nirgends lässt sich das Alter wählen.
        await tester.tap(find.byKey(const Key('charakter_anzeige')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        pruefeKeinAlterWaehlbar(tester, 'Nach dem Tipp auf die Figur');
        expect(
          find.byKey(const Key('welt_zurueck_button')).hitTestable(),
          findsOneWidget,
          reason: 'Nach dem Tipp auf die Figur bleibt die Spielwelt.',
        );

        await tester.tap(find.byKey(const Key('charakter_ankleiden_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ankleide_screen')),
          findsOneWidget,
          reason: 'Der Garderoben-Knopf öffnet die Garderobe.',
        );
        pruefeKeinAlterWaehlbar(tester, 'Garderobe');
        await tester.tap(find.byKey(const Key('ankleide_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('welt_zurueck_button')).hitTestable(),
          findsOneWidget,
          reason: 'Zurück aus der Garderobe: Spielwelt.',
        );

        final planet = find.byKey(const Key('planet_welt1'));
        await tester.tap(planet);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        pruefeKeinAlterWaehlbar(tester, 'Nach dem Tipp auf den Planeten');

        expect(
          lauf.hauptdateiLesen()!['alter'],
          7,
          reason: 'Das Alter 7 steht unverändert in der Datei (AK1).',
        );

        // Kompletter Neustart: derselbe Knopf, kein kosmo_knopf.
        final protokoll = await lauf.appOeffnen();
        expect(protokoll.speicherungen, isEmpty);
        expect(
          find.byKey(const Key('alters_abfrage_screen')),
          findsNothing,
          reason: 'Mit gespeichertem Alter kommt keine Abfrage.',
        );
        pruefeElternKnopf(tester, 'Spielwelt nach dem Neustart');
        pruefeKeinAlterWaehlbar(tester, 'Spielwelt nach dem Neustart');

        expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
        waechter.pruefen();
      },
    );
  });

  group('AP1 – Sperre mit Rechenaufgabe und Ziffernfeld (AK2)', () {
    testWidgets(
      'Knopf „Für Eltern“ antippen → die Sperre zeigt „Für Eltern“, „Wie viel ist“, eine Aufgabe a × b und ein Ziffernfeld 1–9 / Löschen 0 OK (3×4, jede Taste ≥ 48 dp und treffbar, keine Tastatur) → Ziffern tippen erscheint in der Eingabezeile, Löschen entfernt sie, OK ohne Eingabe macht nichts → über 30 Öffnungen sind beide Faktoren immer 12–19 und verschieden, und es kommen verschiedene Aufgaben',
      (tester) async {
        final lauf = _Lauf(tester);
        lauf.einrichten();
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        lauf.alsFireHd10();
        await lauf.kindAnlegen(8);

        await lauf.sperreOeffnen();
        expect(
          find.text('Für Eltern'),
          findsOneWidget,
          reason: 'Die Sperre trägt den Titel „Für Eltern“.',
        );
        expect(
          find.text('Wie viel ist'),
          findsOneWidget,
          reason: 'Die Sperre fragt „Wie viel ist“.',
        );
        expect(
          tester.widget<Text>(find.byKey(const Key('sperre_aufgabe'))).data,
          matches(RegExp(r'^\d{1,3} × \d{1,3}$')),
          reason: 'Die Aufgabe steht als „a × b“ auf dem Bildschirm.',
        );
        expect(
          find.byKey(const Key('sperre_zurueck')),
          findsOneWidget,
          reason: 'Die Sperre hat einen „Zurück“-Knopf.',
        );
        expect(
          find.byKey(const Key('eltern_screen')),
          findsNothing,
          reason: 'Die Sperre liegt vor dem Eltern-Bereich – er ist nicht offen.',
        );

        // Ziffernfeld: 1–9, Löschen, 0, OK – alles da, treffbar, ≥ 48 dp.
        final tasten = <String>[
          for (var z = 1; z <= 9; z++) 'ziffer_$z',
          'ziffernfeld_loeschen',
          'ziffer_0',
          'ziffernfeld_ok',
        ];
        final rechtecke = <String, Rect>{};
        for (final taste in tasten) {
          final finder = find.byKey(Key(taste));
          expect(
            finder,
            findsOneWidget,
            reason: 'Die Taste „$taste“ steht im Ziffernfeld (AK2).',
          );
          expect(
            finder.hitTestable(),
            findsOneWidget,
            reason: 'Die Taste „$taste“ ist antippbar (AK2).',
          );
          final groesse = tester.getSize(finder);
          expect(
            groesse.width,
            greaterThanOrEqualTo(AppTouch.min),
            reason: 'Die Taste „$taste“ ist mindestens 48 dp breit.',
          );
          expect(
            groesse.height,
            greaterThanOrEqualTo(AppTouch.min),
            reason: 'Die Taste „$taste“ ist mindestens 48 dp hoch.',
          );
          rechtecke[taste] = tester.getRect(finder);
        }
        for (final a in tasten) {
          for (final b in tasten) {
            if (a.compareTo(b) >= 0) continue;
            expect(
              rechtecke[a]!.overlaps(rechtecke[b]!),
              isFalse,
              reason: 'Die Tasten „$a“ und „$b“ überlappen nicht.',
            );
          }
        }
        // Raster 3×4: 1 2 3 / 4 5 6 / 7 8 9 / Löschen 0 OK.
        bool gleicheZeile(String a, String b) =>
            (rechtecke[a]!.top - rechtecke[b]!.top).abs() < 0.5;
        bool gleicheSpalte(String a, String b) =>
            (rechtecke[a]!.left - rechtecke[b]!.left).abs() < 0.5;
        const zeilen = [
          ['ziffer_1', 'ziffer_2', 'ziffer_3'],
          ['ziffer_4', 'ziffer_5', 'ziffer_6'],
          ['ziffer_7', 'ziffer_8', 'ziffer_9'],
          ['ziffernfeld_loeschen', 'ziffer_0', 'ziffernfeld_ok'],
        ];
        for (final zeile in zeilen) {
          expect(
            gleicheZeile(zeile[0], zeile[1]) && gleicheZeile(zeile[1], zeile[2]),
            isTrue,
            reason: '${zeile.join(', ')} liegen in einer Reihe (AK2).',
          );
          expect(
            rechtecke[zeile[0]]!.left < rechtecke[zeile[1]]!.left &&
                rechtecke[zeile[1]]!.left < rechtecke[zeile[2]]!.left,
            isTrue,
            reason: '${zeile.join(', ')} liegen in dieser Reihenfolge von '
                'links nach rechts (AK2).',
          );
        }
        for (var spalte = 0; spalte < 3; spalte++) {
          expect(
            gleicheSpalte(zeilen[0][spalte], zeilen[3][spalte]),
            isTrue,
            reason: '${zeilen[0][spalte]} und ${zeilen[3][spalte]} liegen '
                'untereinander (Raster 3×4, AK2).',
          );
        }
        for (var zeile = 1; zeile < 4; zeile++) {
          expect(
            rechtecke[zeilen[zeile][0]]!.top > rechtecke[zeilen[zeile - 1][0]]!.top,
            isTrue,
            reason: 'Reihe ${zeile + 1} liegt unter Reihe $zeile (AK2).',
          );
        }
        expect(
          tester.widget(find.byKey(const Key('ziffernfeld_loeschen'))),
          isA<Material>(),
          reason: '„Löschen“ ist eine Fläche (Texttaste), kein Symbol.',
        );
        expect(
          find.text('Löschen'),
          findsOneWidget,
          reason: 'Die Taste heißt „Löschen“.',
        );
        expect(
          find.text('OK'),
          findsOneWidget,
          reason: 'Die Taste heißt „OK“.',
        );
        for (var z = 0; z <= 9; z++) {
          expect(
            find.text('$z'),
            findsOneWidget,
            reason: 'Die Ziffer $z steht einmal im Ziffernfeld.',
          );
        }
        // Keine Tastatur: das Ziffernfeld ist die Eingabe.
        expect(
          find.byType(TextField),
          findsNothing,
          reason: 'Kein Textfeld – die Lösung wird getippt, nicht getippt '
              'und geschrieben.',
        );
        expect(
          tester.testTextInput.hasAnyClients,
          isFalse,
          reason: 'Keine Tastatur angemeldet.',
        );
        expect(
          eingabeText(tester),
          '?',
          reason: 'Die Eingabezeile ist leer (Platzhalter).',
        );
        await lauf.fotografieren('ap1-sperre');

        // OK ohne Eingabe macht nichts; Ziffern erscheinen, Löschen entfernt.
        await lauf.okTippen();
        expect(
          find.byKey(const Key('sperre_screen')),
          findsOneWidget,
          reason: '„OK“ mit leerer Eingabe macht nichts.',
        );
        expect(
          find.byKey(const Key('sperre_hinweis')),
          findsNothing,
          reason: '„OK“ mit leerer Eingabe zählt keinen Fehler.',
        );
        await lauf.zifferTippen(5);
        expect(eingabeText(tester), '5', reason: 'Die 5 steht in der Eingabe.');
        await lauf.zifferTippen(7);
        expect(
          eingabeText(tester),
          '57',
          reason: 'Die 7 wird angehängt: 57.',
        );
        await lauf.loeschenTippen();
        expect(
          eingabeText(tester),
          '5',
          reason: '„Löschen“ entfernt die letzte Ziffer.',
        );
        await lauf.loeschenTippen();
        expect(
          eingabeText(tester),
          '?',
          reason: '„Löschen“ leert die Eingabe.',
        );

        // „Zurück“ schließt die Sperre zur Spielwelt, ohne etwas zu öffnen.
        await tester.tap(find.byKey(const Key('sperre_zurueck')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('sperre_screen')),
          findsNothing,
          reason: '„Zurück“ schließt die Sperre.',
        );
        expect(
          find.byKey(const Key('welt_zurueck_button')).hitTestable(),
          findsOneWidget,
          reason: 'Nach „Zurück“ steht die Spielwelt.',
        );
        expect(
          find.byKey(const Key('eltern_screen')),
          findsNothing,
          reason: '„Zurück“ öffnet den Eltern-Bereich nicht.',
        );

        // Stichprobe über viele Öffnungen: jeder Faktor 12–19, a ≠ b, und
        // es kommen verschiedene Aufgaben (Zufall, nicht eine feste Aufgabe).
        final aufgaben = <String>{};
        final faktorA = <int>{};
        final faktorB = <int>{};
        var summeA = 0;
        var summeB = 0;
        const oeffnungen = 30;
        for (var i = 0; i < oeffnungen; i++) {
          await lauf.sperreOeffnen();
          final (a, b) = aufgabeLesen(tester);
          expect(
            a,
            inInclusiveRange(12, 19),
            reason: 'Öffnung ${i + 1}: Faktor a = $a liegt in 12–19 (AK2).',
          );
          expect(
            b,
            inInclusiveRange(12, 19),
            reason: 'Öffnung ${i + 1}: Faktor b = $b liegt in 12–19 (AK2).',
          );
          expect(
            a,
            isNot(b),
            reason: 'Öffnung ${i + 1}: Die Faktoren $a und $b sind verschieden '
                '(AK2).',
          );
          aufgaben.add('$a × $b');
          faktorA.add(a);
          faktorB.add(b);
          summeA += a;
          summeB += b;
          await tester.tap(find.byKey(const Key('sperre_zurueck')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
        }
        expect(
          aufgaben.length,
          greaterThanOrEqualTo(8),
          reason: 'Über $oeffnungen Öffnungen kommen verschiedene Aufgaben '
              '(gesehen: ${aufgaben.length}); die Aufgabe wird neu gewürfelt, '
              'nicht nur beim ersten Öffnen (AK2).',
        );
        expect(
          faktorA.length,
          greaterThanOrEqualTo(4),
          reason: 'Auch der erste Faktor variiert (gesehen: $faktorA, AK2).',
        );
        expect(
          faktorB.length,
          greaterThanOrEqualTo(4),
          reason: 'Auch der zweite Faktor variiert (gesehen: $faktorB, AK2).',
        );
        expect(
          summeA / oeffnungen,
          inInclusiveRange(13, 18),
          reason: 'Der erste Faktor ist über alle Öffnungen gleichmäßig über '
              '12–19 verteilt (Mittelwert ${summeA / oeffnungen}, AK2).',
        );
        expect(
          summeB / oeffnungen,
          inInclusiveRange(13, 18),
          reason: 'Der zweite Faktor ist über alle Öffnungen gleichmäßig über '
              '12–19 verteilt (Mittelwert ${summeB / oeffnungen}, AK2).',
        );
        expect(
          lauf.hauptdateiLesen()!['alter'],
          8,
          reason: 'Öffnen und Schließen der Sperre ändern das Alter nicht.',
        );

        expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
        waechter.pruefen();
      },
    );

    testWidgets(
      'Auf dem Phone im Querformat (844×390 dp mit Safe-Area-Insets, kleinste Quer-Prüfgröße mit Safe-Area, Gerät aus der Beobachtung) zeigt die Sperre Titel, Aufgabe, Eingabezeile und das ganze Ziffernfeld ohne Scrollen, ohne Overflow und jede Taste treffbar',
      (tester) async {
        final lauf = _Lauf(tester);
        lauf.einrichten();
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        lauf.alsFireHd10();
        await lauf.kindAnlegen(8);

        lauf.alsPhoneQuer();
        await lauf.appOeffnen();
        pruefeElternKnopf(
          tester,
          'Phone quer: Spielwelt',
          mindestAbstand: AppSpacing.s8,
        );
        await lauf.sperreOeffnen();

        final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
        for (final taste in const [
          'sperre_aufgabe',
          'sperre_eingabe',
          'ziffernfeld',
          'sperre_zurueck',
        ]) {
          final rect = tester.getRect(find.byKey(Key(taste)));
          expect(
            rect.top >= 0 && rect.bottom <= screen.height,
            isTrue,
            reason: 'Phone quer: „$taste“ steht ohne Scrollen im Bild ($rect '
                'bei $screen).',
          );
        }
        for (var z = 0; z <= 9; z++) {
          expect(
            find.byKey(Key('ziffer_$z')).hitTestable(),
            findsOneWidget,
            reason: 'Phone quer: Die Ziffer $z ist treffbar.',
          );
        }
        for (final taste in const ['ziffernfeld_loeschen', 'ziffernfeld_ok']) {
          final finder = find.byKey(Key(taste));
          expect(
            finder.hitTestable(),
            findsOneWidget,
            reason: 'Phone quer: „$taste“ ist treffbar.',
          );
          expect(
            tester.getSize(finder).shortestSide,
            greaterThanOrEqualTo(AppTouch.min),
            reason: 'Phone quer: „$taste“ ist mindestens 48 dp.',
          );
        }
        await lauf.fotografieren('ap1-sperre-phone-quer');
        waechter.pruefen();
      },
    );
  });

  group('AP1 – Falsche Lösung öffnet nichts, nach drei Fehlern schließt die Sperre (AK3)', () {
    testWidgets(
      'Sperre öffnen → falsche Lösung tippen und OK → kein Eltern-Bereich, Hinweis „Das stimmt nicht. Noch 2 Versuche.“, Eingabe leer, neue Aufgabe → zweite falsche Lösung → „Noch 1 Versuch.“ → dritte falsche Lösung → Sperre zu, Spielwelt steht, die Eltern-Seite wurde nie gezeigt → erneut öffnen: kein Hinweis, erst drei weitere Fehler schließen wieder',
      (tester) async {
        final lauf = _Lauf(tester);
        lauf.einrichten();
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        lauf.alsFireHd10();
        await lauf.kindAnlegen(9);

        /// Tippt eine Lösung, die nie stimmt (19 × 19 = 361 ist das Maximum),
        /// und tippt OK.
        Future<void> falschTippen() async {
          for (final z in [9, 9, 9]) {
            await lauf.zifferTippen(z);
          }
          await lauf.okTippen();
        }

        Future<void> pruefeElternBereichNieGezeigt() async {
          expect(
            find.byKey(const Key('eltern_screen')),
            findsNothing,
            reason: 'Die falsche Lösung öffnet den Eltern-Bereich nicht (AK3).',
          );
          expect(
            find.byKey(const Key('eltern_karte')),
            findsNothing,
            reason: 'Keine Einstellungskarte des Eltern-Bereichs im Baum (AK3).',
          );
          expect(
            find.byType(AltersPicker),
            findsNothing,
            reason: 'Kein Alters-Picker erreichbar (AK3).',
          );
          expect(
            lauf.hauptdateiLesen()!['alter'],
            9,
            reason: 'Das Alter 9 ist unverändert in der Datei (AK3).',
          );
        }

        await lauf.sperreOeffnen();
        expect(
          find.byKey(const Key('sperre_hinweis')),
          findsNothing,
          reason: 'Vor dem ersten Fehler steht kein Hinweis da.',
        );

        // 1. Fehler.
        await falschTippen();
        expect(
          find.byKey(const Key('sperre_screen')),
          findsOneWidget,
          reason: 'Nach dem ersten Fehler bleibt die Sperre stehen (AK3).',
        );
        await pruefeElternBereichNieGezeigt();
        expect(
          find.text('Das stimmt nicht. Noch 2 Versuche.'),
          findsOneWidget,
          reason: 'Nach dem ersten Fehler nennt der Hinweis zwei Versuche.',
        );
        expect(
          eingabeText(tester),
          '?',
          reason: 'Nach dem Fehler ist die Eingabe geleert.',
        );
        final (a2, b2) = aufgabeLesen(tester);
        expect(
          a2,
          inInclusiveRange(12, 19),
          reason: 'Nach dem Fehler steht wieder eine gültige Aufgabe da '
              '($a2 × $b2).',
        );
        expect(
          b2,
          inInclusiveRange(12, 19),
          reason: 'Nach dem Fehler steht wieder eine gültige Aufgabe da '
              '($a2 × $b2).',
        );
        expect(
          find.text('Das stimmt nicht. Noch 1 Versuch.'),
          findsNothing,
          reason: 'Noch sind zwei Versuche übrig.',
        );
        await lauf.fotografieren('ap1-sperre-fehler');

        // 2. Fehler.
        await falschTippen();
        expect(
          find.byKey(const Key('sperre_screen')),
          findsOneWidget,
          reason: 'Nach dem zweiten Fehler bleibt die Sperre stehen (AK3).',
        );
        await pruefeElternBereichNieGezeigt();
        expect(
          find.text('Das stimmt nicht. Noch 1 Versuch.'),
          findsOneWidget,
          reason: 'Nach dem zweiten Fehler nennt der Hinweis einen Versuch.',
        );
        expect(
          find.text('Das stimmt nicht. Noch 2 Versuche.'),
          findsNothing,
          reason: 'Der alte Hinweis ist weg.',
        );
        expect(
          eingabeText(tester),
          '?',
          reason: 'Nach dem zweiten Fehler ist die Eingabe geleert.',
        );

        // 3. Fehler: Die Sperre schließt zur Spielwelt.
        await falschTippen();
        expect(
          find.byKey(const Key('sperre_screen')),
          findsNothing,
          reason: 'Nach dem dritten Fehler schließt die Sperre (AK3).',
        );
        expect(
          find.byKey(const Key('ziffernfeld')),
          findsNothing,
          reason: 'Das Ziffernfeld ist mit der Sperre weg.',
        );
        await pruefeElternBereichNieGezeigt();
        expect(
          find.byKey(const Key('welt_zurueck_button')).hitTestable(),
          findsOneWidget,
          reason: 'Nach dem dritten Fehler steht die bedienbare Spielwelt '
              '(AK3).',
        );

        // Erneut öffnen: Die Sperre beginnt von vorn – kein Hinweis, und
        // wieder braucht es drei Fehler bis zum Schließen.
        await lauf.sperreOeffnen();
        expect(
          find.byKey(const Key('sperre_hinweis')),
          findsNothing,
          reason: 'Beim nächsten Öffnen beginnt die Sperre ohne Hinweis.',
        );
        expect(eingabeText(tester), '?', reason: 'Die Eingabe ist leer.');
        await falschTippen();
        expect(
          find.byKey(const Key('sperre_screen')),
          findsOneWidget,
          reason: 'Nach dem Öffnen zählt der Fehlerzähler wieder von null: '
              'der erste Fehler schließt nicht.',
        );
        expect(
          find.text('Das stimmt nicht. Noch 2 Versuche.'),
          findsOneWidget,
          reason: 'Der Fehlerzähler beginnt wieder bei zwei Versuchen.',
        );
        await falschTippen();
        expect(
          find.byKey(const Key('sperre_screen')),
          findsOneWidget,
          reason: 'Der zweite Fehler schließt nicht.',
        );
        await falschTippen();
        expect(
          find.byKey(const Key('sperre_screen')),
          findsNothing,
          reason: 'Der dritte Fehler schließt die Sperre erneut (AK3).',
        );
        await pruefeElternBereichNieGezeigt();

        expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
        waechter.pruefen();
      },
    );
  });

  group('AP1 – Richtige Lösung öffnet die Eltern-Seite, das Alter überlebt den Neustart (AK4)', () {
    testWidgets(
      'Kind mit Alter 6 → Knopf „Für Eltern“ → Sperre mit der richtigen Lösung → die Eltern-Seite „Für Eltern“ öffnet sich mit „Alter des Kindes“ und dem Alters-Picker (6–10, ≥ 72 dp, Alter 6 hervorgehoben, ohne Tastatur) → 9 antippen → sofort in der Datei, 9 ist hervorgehoben → „Zurück“ → Spielwelt ohne Sperre → Neustart: Spielwelt ohne Abfrage, Datei 9 → Eltern-Seite erneut: 9 hervorgehoben',
      (tester) async {
        final lauf = _Lauf(tester);
        lauf.einrichten();
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        lauf.alsFireHd10();
        await lauf.kindAnlegen(6);
        final protokoll = await lauf.appOeffnen();
        expect(protokoll.speicherungen, isEmpty);

        /// Prüft die offene Eltern-Seite: Titel, Zeile „Alter des Kindes“,
        /// genau die Knöpfe 6–10 (≥ 72 dp, ohne Überlappung), [gewaehlt]
        /// hervorgehoben, „Zurück“ vorhanden, keine Tastatur.
        void pruefeElternSeite(int gewaehlt, String wo) {
          expect(
            find.byKey(const Key('eltern_screen')),
            findsOneWidget,
            reason: '$wo: Die Eltern-Seite ist offen (AK4).',
          );
          expect(
            find.text('Für Eltern'),
            findsOneWidget,
            reason: '$wo: Die Eltern-Seite trägt den Titel „Für Eltern“.',
          );
          expect(
            find.text('Alter des Kindes'),
            findsOneWidget,
            reason: '$wo: Die Zeile heißt „Alter des Kindes“.',
          );
          expect(
            find.byKey(const Key('eltern_zurueck')).hitTestable(),
            findsOneWidget,
            reason: '$wo: „Zurück“ steht antippbar da.',
          );
          expect(
            find.byKey(const Key('sperre_screen')),
            findsNothing,
            reason: '$wo: Die Sperre ist hinter der Eltern-Seite weg.',
          );
          expect(
            find.byKey(const Key('ziffernfeld')),
            findsNothing,
            reason: '$wo: Kein Ziffernfeld mehr auf der Eltern-Seite.',
          );
          final rechtecke = <int, Rect>{};
          for (final alter in wahlbareAlter) {
            final knopf = find.byKey(AltersPicker.schluessel(alter));
            expect(
              knopf,
              findsOneWidget,
              reason: '$wo: Der Alters-Picker hat den Knopf $alter (AK4).',
            );
            expect(
              knopf.hitTestable(),
              findsOneWidget,
              reason: '$wo: Der Knopf $alter ist antippbar (AK4).',
            );
            final groesse = tester.getSize(knopf);
            expect(
              groesse.shortestSide,
              greaterThanOrEqualTo(AltersPicker.knopfGroesse),
              reason: '$wo: Der Knopf $alter ist mindestens 72 dp groß.',
            );
            expect(
              find.byKey(AltersPicker.huellenSchluessel(alter, 'eltern_')),
              findsOneWidget,
              reason: '$wo: Der Knopf $alter trägt die Hülle '
                  'eltern_alters_knopf_$alter.',
            );
            rechtecke[alter] = tester.getRect(knopf);
            expect(
              knopfFarbe(tester, alter),
              alter == gewaehlt ? AppColors.aktion : AppColors.karte,
              reason: alter == gewaehlt
                  ? '$wo: Das Alter $alter ist hervorgehoben (AK4).'
                  : '$wo: Der Knopf $alter ist nicht hervorgehoben.',
            );
          }
          for (final a in wahlbareAlter) {
            for (final b in wahlbareAlter) {
              if (a >= b) continue;
              expect(
                rechtecke[a]!.overlaps(rechtecke[b]!),
                isFalse,
                reason: '$wo: Knopf $a und Knopf $b überlappen nicht.',
              );
            }
          }
          for (final a in [5, 11, 0]) {
            expect(
              find.byKey(AltersPicker.schluessel(a)),
              findsNothing,
              reason: '$wo: Außerhalb von 6–10 gibt es keinen Knopf ($a).',
            );
          }
          expect(
            find.byType(TextField),
            findsNothing,
            reason: '$wo: Kein Textfeld – nur Antippen.',
          );
          expect(
            tester.testTextInput.hasAnyClients,
            isFalse,
            reason: '$wo: Keine Tastatur angemeldet.',
          );
        }

        await lauf.sperreOeffnen();
        await lauf.sperreLoesen();
        pruefeElternSeite(6, 'Eltern-Seite nach dem Öffnen');
        await lauf.fotografieren('ap1-eltern-seite');

        // 9 antippen: sofort gespeichert und hervorgehoben – ohne weiteren
        // Knopf.
        await tester.tap(find.byKey(AltersPicker.schluessel(9)));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        pruefeElternSeite(9, 'Eltern-Seite nach der Wahl');
        await lauf.warteAufDatei((d) => d['alter'] == 9, 'Das Alter 9');
        expect(
          lauf.hauptdateiLesen()!['character'],
          isNotNull,
          reason: 'Der Charakter bleibt beim Ändern erhalten.',
        );
        await lauf.fotografieren('ap1-eltern-seite-gewaehlt');

        // „Zurück“ kehrt zur Spielwelt zurück – nicht zur Sperre.
        await tester.tap(find.byKey(const Key('eltern_zurueck')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('eltern_screen')),
          findsNothing,
          reason: '„Zurück“ schließt die Eltern-Seite.',
        );
        expect(
          find.byKey(const Key('sperre_screen')),
          findsNothing,
          reason: '„Zurück“ führt nicht erneut zur Sperre.',
        );
        expect(
          find.byKey(const Key('welt_zurueck_button')).hitTestable(),
          findsOneWidget,
          reason: 'Nach „Zurück“ steht die bedienbare Spielwelt.',
        );
        expect(
          protokoll.speicherungen.length,
          1,
          reason: 'Genau der Tipp auf die 9 hat gespeichert – nicht auch das '
              'Öffnen und Schließen.',
        );

        // Kompletter Neustart: Alter 9 kommt aus der Datei, keine Abfrage.
        final protokollNeu = await lauf.appOeffnen();
        expect(protokollNeu.speicherungen, isEmpty);
        expect(
          find.byKey(const Key('alters_abfrage_screen')),
          findsNothing,
          reason: 'Nach dem Neustart kommt keine Altersabfrage.',
        );
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Nach dem Neustart steht das Kind direkt in der Spielwelt.',
        );
        expect(
          lauf.hauptdateiLesen()!['alter'],
          9,
          reason: 'Das im Eltern-Bereich eingestellte Alter 9 überlebt den '
              'Neustart (AK4).',
        );

        // Der Weg ist wiederholbar: erneut hinter der Sperre, 9 voreingestellt.
        await lauf.sperreOeffnen();
        await lauf.sperreLoesen();
        pruefeElternSeite(9, 'Eltern-Seite nach dem Neustart');

        expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
        waechter.pruefen();
      },
    );

    testWidgets(
      'Eltern-Seite ohne Wahl mit „Zurück“ verlassen: Das Alter bleibt unverändert, es wird nichts gespeichert → auf dem Phone im Querformat (844×390 dp mit Safe-Area-Insets) steht die Eltern-Seite mit „Zurück“, dem Alters-Picker und dem gewählten Alter ohne Overflow vollständig im Bild',
      (tester) async {
        final lauf = _Lauf(tester);
        lauf.einrichten();
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        lauf.alsFireHd10();
        await lauf.kindAnlegen(7);
        final protokoll = await lauf.appOeffnen();
        expect(protokoll.speicherungen, isEmpty);

        await lauf.sperreOeffnen();
        await lauf.sperreLoesen();
        expect(
          find.byKey(const Key('eltern_screen')),
          findsOneWidget,
          reason: 'Die richtige Lösung öffnet die Eltern-Seite.',
        );
        await tester.tap(find.byKey(const Key('eltern_zurueck')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('welt_zurueck_button')).hitTestable(),
          findsOneWidget,
          reason: '„Zurück“ ohne Wahl kehrt zur Spielwelt zurück.',
        );
        expect(
          lauf.hauptdateiLesen()!['alter'],
          7,
          reason: 'Ohne Wahl bleibt das Alter 7 in der Datei.',
        );
        expect(
          protokoll.speicherungen,
          isEmpty,
          reason: 'Öffnen und „Zurück“ haben nichts gespeichert.',
        );

        lauf.alsPhoneQuer();
        await lauf.appOeffnen();
        pruefeElternKnopf(
          tester,
          'Phone quer: Spielwelt',
          mindestAbstand: AppSpacing.s8,
        );
        await lauf.sperreOeffnen();
        await lauf.sperreLoesen();
        expect(
          find.byKey(const Key('eltern_screen')),
          findsOneWidget,
          reason: 'Phone quer: Die richtige Lösung öffnet die Eltern-Seite.',
        );
        final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
        for (final schluessel in const [
          'eltern_zurueck',
          'eltern_karte',
          'alters_picker',
        ]) {
          final rect = tester.getRect(find.byKey(Key(schluessel)));
          expect(
            rect.top >= 0 && rect.bottom <= screen.height,
            isTrue,
            reason: 'Phone quer: „$schluessel“ steht ohne Scrollen im Bild '
                '($rect bei $screen).',
          );
        }
        for (final alter in wahlbareAlter) {
          expect(
            find.byKey(AltersPicker.schluessel(alter)).hitTestable(),
            findsOneWidget,
            reason: 'Phone quer: Der Knopf $alter ist treffbar.',
          );
        }
        expect(
          knopfFarbe(tester, 7),
          AppColors.aktion,
          reason: 'Phone quer: Das Alter 7 ist voreingestellt.',
        );
        await lauf.fotografieren('ap1-eltern-seite-phone-quer');
        waechter.pruefen();
      },
    );
  });

  group('AP1 – Pflichtabfrage des Alters beim ersten Start bleibt (AK5)', () {
    testWidgets(
      'Erster Start ohne Spielstand: Charakter gestalten → „Fertig – los geht’s!“ → Kosmo fragt „Wie alt bist du? Tippe auf deine Zahl.“ mit den fünf Knöpfen 6–10 (Pflicht: kein Schließen-Knopf, kein „Los geht’s!“ vor der Wahl, Zurück-Geste und Tipp daneben schließen nichts, keine Spielwelt dahinter) → 8 tippen → „Los geht’s!“ → Spielwelt, Datei 8 → Neustart: keine Abfrage',
      (tester) async {
        final lauf = _Lauf(tester);
        lauf.einrichten();
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        lauf.alsFireHd10();

        await lauf.appOeffnen();
        expect(
          find.byKey(const Key('charakter_vorschau')),
          findsOneWidget,
          reason: 'Ohne Spielstand beginnt die App in der Charaktererstellung.',
        );
        expect(
          find.byKey(const Key('eltern_knopf')),
          findsNothing,
          reason: 'In der Charaktererstellung gibt es keinen Eltern-Knopf.',
        );
        await tester.tap(find.byKey(const Key('frisur_chip_locken')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('start_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));

        // Die Pflichtabfrage: Kosmos Karte, fünf Knöpfe, kein Weg vorbei.
        final karte = find.byKey(const Key('alter_karte'));
        expect(karte, findsOneWidget, reason: 'Die Altersabfrage steht da.');
        expect(
          find.byKey(const Key('sperre_screen')),
          findsNothing,
          reason: 'Die Pflichtabfrage hat keine Sperre.',
        );
        expect(
          find.text(KosmoTexte.alterFragen),
          findsOneWidget,
          reason: 'Kosmo fragt „Wie alt bist du? Tippe auf deine Zahl.“',
        );
        expect(
          lauf.sprache.hatGesprochen(KosmoTexte.alterFragen),
          isTrue,
          reason: 'Kosmo liest die Frage vor.',
        );
        for (final alter in wahlbareAlter) {
          final knopf = find.byKey(AltersPicker.schluessel(alter));
          expect(
            knopf.hitTestable(),
            findsOneWidget,
            reason: 'Der Knopf $alter steht antippbar da (AK5).',
          );
          expect(
            tester.getSize(knopf).shortestSide,
            greaterThanOrEqualTo(AltersPicker.knopfGroesse),
            reason: 'Der Knopf $alter ist mindestens 72 dp groß (AK5).',
          );
        }
        expect(
          find.byKey(AltersDialog.schliessKnopf),
          findsNothing,
          reason: 'Die Pflichtabfrage zeigt keinen Schließen-Knopf (AK5).',
        );
        expect(
          find.byKey(AltersDialog.weiterKnopf),
          findsNothing,
          reason: 'Vor der Wahl gibt es kein „Los geht’s!“ (AK5).',
        );
        expect(
          find.byType(TextField),
          findsNothing,
          reason: 'Keine Tastatur – nur Antippen (AK5).',
        );
        await lauf.fotografieren('ap1-pflichtabfrage-erster-start');

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          karte,
          findsOneWidget,
          reason: 'Die Zurück-Geste schließt die Pflichtabfrage nicht (AK5).',
        );
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          karte,
          findsOneWidget,
          reason: 'Ein Tipp neben die Karte schließt die Pflichtabfrage '
              'nicht (AK5).',
        );
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsNothing,
          reason: 'Vor der Wahl steht die Spielwelt nicht (AK5).',
        );
        expect(
          lauf.hauptdateiLesen(),
          isNull,
          reason: 'Ohne Wahl gibt es noch keinen Spielstand.',
        );

        // Der einzige Weg weiter: ein Alter wählen und „Los geht’s!“.
        await tester.tap(find.byKey(AltersPicker.schluessel(8)));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(AltersDialog.weiterKnopf),
          findsOneWidget,
          reason: 'Nach der Wahl erscheint „Los geht’s!“.',
        );
        await tester.tap(find.byKey(AltersDialog.weiterKnopf));
        await lauf.warteBis(
          () => lauf.sichtbar('welt_zurueck_button'),
          '„Los geht’s!“ hat nicht in die Spielwelt geführt.',
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await lauf.warteAufDatei(
          (d) => d['alter'] == 8 && d['character'] != null,
          'Der neue Spielstand mit Alter 8',
        );
        expect(karte, findsNothing, reason: 'Nach der Wahl ist die Abfrage weg.');
        expect(
          find.byKey(const Key('alters_abfrage_screen')),
          findsNothing,
          reason: 'Die Abfrage der Charaktererstellung ist kein Start-Screen.',
        );
        pruefeElternKnopf(tester, 'Spielwelt nach der Anmeldung');

        // Neustart: kein erneutes Fragen.
        await lauf.appOeffnen();
        expect(
          find.byKey(const Key('alters_abfrage_screen')),
          findsNothing,
          reason: 'Mit gespeichertem Alter kommt beim Neustart keine Abfrage.',
        );
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Nach dem Neustart steht das Kind in der Spielwelt.',
        );
        expect(lauf.hauptdateiLesen()!['alter'], 8);

        expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
        waechter.pruefen();
      },
    );

    testWidgets(
      'Spielstand ohne Alter auf dem Gerät (Altstand): Die App öffnen → die einmalige Abfrage fragt das Alter, ohne Schließen-Knopf und ohne Sperre → 8 tippen und „Los geht’s!“ → Spielwelt → Neustart: direkt in der Spielwelt, Datei 8',
      (tester) async {
        final lauf = _Lauf(tester);
        lauf.einrichten();
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        lauf.alsFireHd10();
        lauf.hauptdateiSchreiben(
          altstandVersion1(
            charakter: const Character(
              frisur: Frisur.locken,
              gesichtsform: Gesichtsform.eckig,
              haarfarbe: Color(0xFFE7C86E),
              anzugfarbe: Color(0xFF4FC3F7),
            ),
          ),
        );
        expect(
          lauf.hauptdateiLesen()!.containsKey('alter'),
          isFalse,
          reason: 'Vorab: Der Altstand hat kein Alter.',
        );

        await lauf.appOeffnen();
        expect(
          find.byKey(const Key('alters_abfrage_screen')),
          findsOneWidget,
          reason: 'Ohne Alter startet die App mit der Pflichtabfrage (AK5).',
        );
        expect(
          find.byKey(const Key('sperre_screen')),
          findsNothing,
          reason: 'Vor der Pflichtabfrage steht keine Sperre (AK5).',
        );
        expect(
          find.byKey(const Key('alter_karte')),
          findsOneWidget,
          reason: 'Kosmos Karte steht da.',
        );
        for (final alter in wahlbareAlter) {
          expect(
            find.byKey(AltersPicker.schluessel(alter)).hitTestable(),
            findsOneWidget,
            reason: 'Der Knopf $alter steht antippbar da (AK5).',
          );
        }
        expect(
          find.byKey(AltersDialog.schliessKnopf),
          findsNothing,
          reason: 'Die Pflichtabfrage zeigt keinen Schließen-Knopf (AK5).',
        );
        expect(
          find.byKey(AltersDialog.weiterKnopf),
          findsNothing,
          reason: 'Vor der Wahl gibt es kein „Los geht’s!“ (AK5).',
        );
        await alterBeantworten(tester, 8);
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Nach der Wahl steht das Kind in der Spielwelt.',
        );
        await lauf.warteAufDatei((d) => d['alter'] == 8, 'Das Alter 8');

        await lauf.appOeffnen();
        expect(
          find.byKey(const Key('alters_abfrage_screen')),
          findsNothing,
          reason: 'Die Abfrage kommt beim Neustart nicht erneut (AK5).',
        );
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Nach dem Neustart steht das Kind in der Spielwelt.',
        );
        expect(lauf.hauptdateiLesen()!['alter'], 8);

        expect(lauf.netz.versuche, 0, reason: 'Alles läuft komplett offline.');
        waechter.pruefen();
      },
    );
  });
}

/// Farbe der Fläche des Zahlenknopfs [alter] im [AltersPicker] (hervorgehoben
/// = Aktionsfarbe, sonst Kartenfläche).
Color knopfFarbe(WidgetTester tester, int alter) => tester
    .widget<Material>(
      find
          .descendant(
            of: find.byKey(AltersPicker.schluessel(alter)),
            matching: find.byType(Material),
          )
          .first,
    )
    .color!;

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
  final FakeSpeechService sprache = FakeSpeechService();
  final FakeSoundService sound = FakeSoundService();

  /// Richtet den Gerätespeicher ein und fängt das Netzwerk ab.
  void einrichten() {
    geraeteSpeicher = Directory.systemTemp.createTempSync(
      'muenzrakete_eltern_ap1_',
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
  /// mit Safe-Area-Insets 47/24/47/34 dp) – kleinste Quer-Prüfgröße mit
  /// Safe-Area, das Gerät aus der Beobachtung des Issues (Pixel 7 Pro quer).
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
      reason: 'Der Knopf „Für Eltern“ öffnet die Sperre (AK2).',
    );
    expect(
      find.byKey(const Key('sperre_aufgabe')),
      findsOneWidget,
      reason: 'Die Sperre zeigt eine Rechenaufgabe (AK2).',
    );
    expect(
      find.byKey(const Key('ziffernfeld')),
      findsOneWidget,
      reason: 'Die Sperre zeigt das Ziffernfeld (AK2).',
    );
  }

  Future<void> zifferTippen(int ziffer) async {
    await tester.tap(find.byKey(Key('ziffer_$ziffer')));
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> loeschenTippen() async {
    await tester.tap(find.byKey(const Key('ziffernfeld_loeschen')));
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> okTippen() async {
    await tester.tap(find.byKey(const Key('ziffernfeld_ok')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Löst die offene Sperre wie ein Erwachsener: Aufgabe vom Bildschirm
  /// lesen, die Ziffern der Lösung tippen, „OK“ antippen. Danach steht die
  /// Eltern-Seite.
  Future<void> sperreLoesen() async {
    final text = tester.widget<Text>(find.byKey(const Key('sperre_aufgabe')));
    final teile = text.data!.split(' × ');
    final loesung = int.parse(teile[0]) * int.parse(teile[1]);
    for (final ziffer in '$loesung'.split('')) {
      await zifferTippen(int.parse(ziffer));
    }
    expect(
      find.byKey(const Key('eltern_screen')),
      findsNothing,
      reason: 'Vor „OK“ ist die Eltern-Seite noch nicht offen.',
    );
    await okTippen();
    expect(
      find.byKey(const Key('eltern_screen')),
      findsOneWidget,
      reason: 'Die richtige Lösung öffnet die Eltern-Seite (AK4).',
    );
  }
}
