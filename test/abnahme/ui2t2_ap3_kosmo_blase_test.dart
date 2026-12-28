import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderParagraph, TextPainter;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/registry/place_registry.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';

import '../helfer/alters_abfrage.dart';
import '../helfer/pruefgroessen.dart';
import '../helfer/symbol_finder.dart';
import 'ui2t2_ap8_kit.dart' show ueberlappen;
import 'ui_kit.dart';
import 'ui2t2_kit.dart';

/// Kantentoleranz der Messung in dp.
const toleranz = 0.5;

/// Luft der Leiste zum Bildschirmrand (Entwurf `02_welt_*`: 16 dp) und
/// Abstand zu einem Element rechts daneben (Kriterium 5: mindestens 12 dp).
const randMin = 8.0, randMax = 32.0;
const abstandMin = 12.0, abstandMax = 32.0;

/// Alte Obergrenze der Blase (Issue, Punkt 7) – heute deutlich übertroffen.
const alteObergrenze = 460.0;

/// Kosmos Begrüßung in der Spielwelt (Issue, Punkt 7).
const begruessung =
    'Hallo! Ich bin Kosmo, deine Rakete. Tippe auf einen Ort, dann fliegen wir los!';

/// Abnahme der UI-Überholung 2 – Teil 2, AP3: Kosmo-Sprechblase auf voller
/// Breite.
///
/// Akzeptanzkriterium 13: „Die Kosmo-Sprechblase nutzt die verfügbare Breite;
/// ein Satz, der in eine Zeile passt, steht in einer Zeile.“ [test]
///
/// Gespielter Ablauf wie für ein Kind, in allen vier Prüfgrößen: App öffnen →
/// Charakter gestalten → Raketen-Button → Spielwelt. Dann weiter tippen:
/// Geldstadt (Ort) → Minispiel „Münzen zuordnen“ → zurück → Bank → zurück →
/// Garderobe. Auf jedem dieser fünf Bildschirme spricht Kosmo; die Leiste
/// wird nach Ende aller Animationen vermessen – nur an den sichtbaren
/// Rechtecken und dem gelegten Text, ohne Schlüssel der Entwicklung außer
/// den Bestandteilen der Leiste selbst:
///
/// - **Verfügbare Breite:** Die Blase beginnt direkt rechts neben Kosmo und
///   reicht bis zum rechten Rand der Inhalte (links und rechts gleich viel
///   Luft wie im Entwurf `02_welt_*`; in der Spielwelt bündig mit dem
///   Kachelraster). Steht etwas rechts neben der Leiste (Bild-Demo im
///   Minispiel, Startkarte in der Bank quer), endet die Blase 12–32 dp davor
///   und überlappt es nicht. Die Blase ist breiter als die alte Obergrenze
///   von 460 dp (Issue: „auch bei 1920 dp Breite höchstens 460 dp breit“).
/// - **Eine Zeile, wenn es passt:** Der Text bekommt die ganze Innenbreite
///   der Blase (bis zum Lautsprecher). Passt der Satz in diese Breite, steht
///   er auf genau einer Zeile; passt er nicht, steht er auf so wenigen
///   Zeilen wie möglich, Umbrüche nur an Wortgrenzen, nie abgeschnitten.
///   „Passt“ gilt nur mit der Fließtext-Größe des Themes und ohne Zeichen,
///   die über ihre Box hinausragen (kein Verkleinern, kein Abschneiden statt
///   Umbruch).
///
/// Eine Gegenprobe zeigt, dass die Messung die alte Obergrenze (Leiste nur
/// 600 dp breit) und einen unnötigen Umbruch wirklich meldet. Bildschirmfotos
/// der Leiste auf allen fünf Bildschirmen landen in `build/abnahme-bilder/`.
///
/// Anpassung durch das Issue „Kosmo überlappt interaktive Elemente und
/// blockieren Minispiele“ (AP1, Entwurf „Kosmo mit reservierter Fläche statt
/// Overlay“): Der Ort Geldstadt liegt seitdem am reservierten Kosmo-Bereich.
/// Im Hochformat bleibt es die Fußzeile (Blase rechts neben Kosmo bis zum
/// Rand – unverändert); im Querformat steht Kosmo in einer 320 dp breiten
/// Seitenpalte links neben der Szene, die Blase unter ihm (Entwurf Abschnitt
/// 3 und 4). Dort gilt: Blase füllt die Breite der Palte, Text die ganze
/// Innenbreite der Blase, eine Zeile wenn es passt, Umbruch nur an
/// Wortgrenzen, nie abgeschnitten – die Regel „verfügbare Breite nutzen“
/// bleibt, nur die verfügbare Breite ist die der Palte. Spielwelt,
/// Minispiel, Bank und Garderobe prüfen unverändert die Zeile.
///
/// Nachfolge-Anpassung (AP2 desselben Issues): Auch das Minispiel hat eine
/// reservierte Kosmo-Fläche – Hochformat eine Fußzeile unter dem Spielfeld
/// mit der Bild-Demo **links** (fester Slot) und Kosmo + Blase rechts davon,
/// die Blase bis zum rechten Rand der Fläche; Querformat die 320-dp-
/// Seitenpalte links neben dem Spielfeld mit der Demo über Kosmo und der
/// Blase darunter. Die Regel „verfügbare Breite nutzen“ gilt weiter – die
/// verfügbare Breite ist die der reservierten Fläche –, dazu liegt Kosmo
/// (Figur, Blase, Demo) vollständig in seiner Fläche und die Fläche
/// überlappt das Spielfeld nicht. Spielwelt, Bank und Garderobe prüfen
/// unverändert die Zeile.
void main() {
  // Bildschirmfotos werden geschrieben, nicht verglichen (kein Kriterium).
  autoUpdateGoldenFiles = true;

  /// Vermisst die Leiste des aktuellen Bildschirms nach Ende aller
  /// Animationen und erwartet keine Befunde. Mit [palte] gilt die Messung
  /// der Seitenpalte (Kosmo oben, Blase darunter) statt der Zeile. Mit
  /// [kosmoFlaeche] (reservierte Fläche des Minispiels) und [demo] (seine
  /// Bild-Demo) gelten die Messungen der reservierten Fläche: Fußzeile mit
  /// Demo links bzw. Palte mit Demo über Kosmo.
  Future<void> leistePruefen(
    WidgetTester tester, {
    required String screen,
    required String groesse,
    Finder? rechtsDaneben,
    double? inhaltRechts,
    bool palte = false,
    Finder? kosmoFlaeche,
    Finder? demo,
  }) async {
    await pumpeFuerGolden(tester);
    expect(
      tester.hasRunningAnimations,
      isFalse,
      reason: 'Die Kosmo-Leiste wird erst nach Ende der Wipp-Animation '
          'vermessen.',
    );
    final befunde = messeKosmoLeiste(tester).befunde(
      rechtsDaneben:
          rechtsDaneben == null ? null : tester.getRect(rechtsDaneben),
      inhaltRechts: inhaltRechts,
      palte: palte,
      flaeche: kosmoFlaeche == null ? null : tester.getRect(kosmoFlaeche),
      demo: demo == null ? null : tester.getRect(demo),
    );
    expect(
      befunde,
      isEmpty,
      reason: 'Kosmo-Sprechblase auf „$screen“ ($groesse): '
          '${befunde.join(' ')}',
    );
  }

  for (final groesse in pruefgroessen) {
    // Fotos (höchstens 8 je Paket): kleinste und größte Prüfgröße (jeweils
    // hoch und quer) von Spielwelt, Minispiel und Bank; Garderobe und Ort je
    // einmal – jeder Screen unter seinem eigenen Namen, damit kein Foto ein
    // anderes überschreibt.
    final foto = groesse == pruefgroessen.first || groesse == pruefgroessen.last;
    final fotoOrt = groesse == pruefgroessen[1]
        ? 'ap3-geldstadt-ort-${groesse.name}'
        : null;
    final fotoGarderobe = groesse == pruefgroessen.first
        ? 'ap3-garderobe-${groesse.name}'
        : null;

    testWidgets(
      'AK13 Kosmo-Sprechblase auf voller Breite: Erster Start → Charakter → Spielwelt → Geldstadt → Minispiel → Bank → Garderobe – die Blase füllt überall die Breite neben Kosmo, ein Satz, der passt, steht in einer Zeile — ${groesse.name}',
      (tester) async {
        alsAufloesung(tester, groesse.groesse);
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);

        // Erster Start: Charakter gestalten, Raketen-Button, Spielwelt.
        await appStarten(tester);
        for (final schluessel in const ['frisur_chip_lang', 'haarfarbe_2']) {
          await tester.tap(find.byKey(Key(schluessel)));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
        }
        await tester.tap(find.byKey(const Key('start_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await alterBeantworten(tester, 7);
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Nach dem Raketen-Start steht das Kind in der Spielwelt.',
        );

        // --- Spielwelt: nichts rechts neben der Leiste, bündig mit dem
        // Raster der Ortskacheln. ---
        await leistePruefen(
          tester,
          screen: 'Spielwelt',
          groesse: groesse.name,
          inhaltRechts: [
            for (final ort in placeRegistry.places)
              tester.getRect(find.byKey(Key('ort_karte_${ort.id}'))).right,
          ].reduce(math.max),
        );
        final blasenBreite = tester
            .getRect(find.byKey(const Key('companion_sprechblase')))
            .width;
        expect(
          blasenBreite,
          greaterThan(alteObergrenze),
          reason: 'In der Spielwelt (${groesse.name}) ist die Blase '
              '${blasenBreite.toStringAsFixed(0)} dp breit – mehr als die alte '
              'Obergrenze von 460 dp, neben der der halbe Bildschirm leer '
              'blieb.',
        );
        final begruessungsText = tester
            .renderObject<RenderParagraph>(find.descendant(
              of: find.byKey(const Key('companion_text')),
              matching: find.byType(RichText),
            ))
            .text
            .toPlainText(includeSemanticsLabels: false);
        expect(
          begruessungsText,
          begruessung,
          reason: 'Kosmo begrüßt das Kind in der Spielwelt mit dem Satz aus '
              'dem Issue.',
        );
        if (foto) await fotografieren(tester, 'ap3-spielwelt-${groesse.name}');

        // --- Geldstadt (Ort): Begrüßung. Seit dem Issue „Kosmo überlappt
        // interaktive Elemente“ (Entwurf „Kosmo mit reservierter Fläche statt
        // Overlay“) hat der Ort eine reservierte Kosmo-Fläche: Im Hochformat
        // eine Fußzeile – Kosmo links, die Blase rechts daneben bis zum Rand
        // (unverändert); im Querformat eine Seitenpalte links neben der
        // Szene – Kosmo oben, die Blase darunter, 320 dp breit (Entwurf
        // Abschnitt 3 und 4). Die Blase nutzt jeweils die verfügbare Breite
        // ihrer Fläche. ---
        final palte = groesse.groesse.width > groesse.groesse.height;
        await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ort_screen_geldstadt')),
          findsOneWidget,
          reason: 'Ein Tap auf die Geldstadt-Kachel öffnet den Ort.',
        );
        await leistePruefen(
          tester,
          screen: 'Ort Geldstadt',
          groesse: groesse.name,
          palte: palte,
        );
        if (fotoOrt != null) await fotografieren(tester, fotoOrt);

        // --- Minispiel: Kosmo erklärt in seiner reservierten Fläche (Issue
        // „Kosmo überlappt interaktive Elemente“, AP2). Hochformat: Fußzeile
        // unter dem Spielfeld – Bild-Demo links in ihrem Slot, Kosmo rechts
        // daneben, die Blase füllt die Breite von Kosmo bis zum rechten Rand
        // der Fläche. Querformat: 320-dp-Seitenpalte links neben dem
        // Spielfeld – Demo über Kosmo, Blase darunter. Die Blase nutzt
        // jeweils die verfügbare Breite ihrer Fläche; die Fläche überlappt
        // das Spielfeld nicht. ---
        await tester.tap(find.byKey(const Key('spiel_karte_geldstadt_sortieren')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('spiel_screen_geldstadt_sortieren')),
          findsOneWidget,
          reason: 'Ein Tap auf die Auswahl-Karte startet das Minispiel.',
        );
        await leistePruefen(
          tester,
          screen: 'Minispiel „Münzen zuordnen“',
          groesse: groesse.name,
          palte: palte,
          kosmoFlaeche: find.byKey(const Key('companion_flaeche')),
          demo: find.byKey(const Key('anleitung_demo')),
        );
        final minispielFlaeche = tester.getRect(
          find.byKey(const Key('companion_flaeche')),
        );
        final minispielFeld = tester.getRect(
          find.byKey(const Key('spiel_feld')),
        );
        expect(
          ueberlappen(minispielFlaeche, minispielFeld),
          isFalse,
          reason: 'Kosmos Fläche $minispielFlaeche überlappt das Spielfeld '
              '$minispielFeld – die Fußzeile nimmt dem Spielfeld keinen Platz '
              'weg (Issue „Kosmo überlappt interaktive Elemente“).',
        );
        if (foto) {
          await fotografieren(tester, 'ap3-minispiel-geldstadt-${groesse.name}');
        }
        await tester.tap(find.byKey(const Key('spiel_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ort_screen_geldstadt')),
          findsOneWidget,
          reason: 'Der Zurück-Kreis im Minispiel führt zurück in den Ort.',
        );
        await tester.tap(find.byKey(const Key('ort_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Der Haus-Knopf im Ort führt zurück in die Spielwelt.',
        );

        // --- Bank: hoch nichts rechts daneben, quer die Startkarte. ---
        final quer = groesse.groesse.width > groesse.groesse.height;
        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ort_screen_bank')),
          findsOneWidget,
          reason: 'Ein Tap auf die Bank-Kachel öffnet die Bank.',
        );
        await leistePruefen(
          tester,
          screen: 'Bank',
          groesse: groesse.name,
          rechtsDaneben:
              quer ? find.byKey(const Key('bank_minigame_karte')) : null,
        );
        if (foto) await fotografieren(tester, 'ap3-bank-${groesse.name}');
        await tester.tap(find.byKey(const Key('ort_zurueck_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('welt_zurueck_button')),
          findsOneWidget,
          reason: 'Der Haus-Knopf in der Bank führt zurück in die Spielwelt.',
        );

        // --- Garderobe: Kosmo erklärt, nichts rechts neben der Leiste. ---
        await tester.tap(find.byKey(const Key('charakter_ankleiden_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ankleide_screen')),
          findsOneWidget,
          reason: 'Ein Tap auf die eigene Figur öffnet die Garderobe.',
        );
        await leistePruefen(tester, screen: 'Garderobe', groesse: groesse.name);
        if (fotoGarderobe != null) await fotografieren(tester, fotoGarderobe);

        waechter.pruefen();
      },
    );
  }

  testWidgets(
    'AK13 Gegenprobe: Die Messung meldet eine Leiste, die die Breite nicht nutzt (alte Obergrenze 460 dp), und einen Satz, der unnötig umbricht',
    (tester) async {
      alsAufloesung(tester, pruefgroessen.last.groesse);

      // (A) Die echte Leiste in einer Box, die nur 600 dp breit ist – so sah
      // die Zeile vorher aus: Kosmo plus Blase mit höchstens 460 dp, daneben
      // der halbe Bildschirm leer.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomLeft,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Companion(
                    text: begruessung,
                    size: 104,
                    sprache: FakeSpeechService(),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      final schmal = messeKosmoLeiste(tester);
      final befundeSchmal = schmal.befunde();
      expect(
        befundeSchmal.any((b) => b.contains('rechten Rand')),
        isTrue,
        reason: 'Die Messung muss melden, dass die Blase den rechten Rand '
            'nicht erreicht – die alte Obergrenze von 460 dp. Befunde: '
            '${befundeSchmal.join(' ')}',
      );
      expect(
        schmal.passtInEineZeile,
        isFalse,
        reason: 'In der schmalen Blase passt der Satz nicht in eine Zeile – '
            'die Messung darf ihn hier nicht als einzeilig erwarten.',
      );
      expect(
        schmal.zeilen,
        greaterThan(1),
        reason: 'In der schmalen Blase steht der Satz auf mehreren Zeilen '
            '(im Issue: drei Zeilen neben leerem halbem Bildschirm).',
      );

      // (B) Volle Breite, aber der Satz ist künstlich in zwei Zeilen getrennt,
      // obwohl er in eine passt – ein unnötiger Umbruch. (C) Volle Breite,
      // aber der Text ist auf 200 dp eingeengt – die Blase nutzt die Breite
      // nicht für den Text.
      Widget synthetischeLeiste(Widget hinweis) => MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                key: const Key('companion'),
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const SizedBox(
                    width: 104,
                    height: 104,
                    child: Image(
                      image: AssetImage('assets/images/kosmo.png'),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Material(
                      key: const Key('companion_sprechblase'),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(child: hinweis),
                            const SizedBox(width: 8),
                            DecoratedBox(
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                              ),
                              child: const Padding(
                                padding: EdgeInsets.all(8),
                                child: Icon(
                                  Icons.volume_up_rounded,
                                  key: Key('companion_vorlesen'),
                                  size: 32,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpWidget(
        synthetischeLeiste(
          const Text(
            'Hallo! Ich bin Kosmo,\ndeine Rakete.',
            key: Key('companion_text'),
            style: AppText.fliessFett,
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      final umbruch = messeKosmoLeiste(tester);
      final befundeUmbruch = umbruch.befunde();
      expect(
        umbruch.passtInEineZeile,
        isTrue,
        reason: 'Der kurze Satz passt in die Breite der Blase.',
      );
      expect(umbruch.zeilen, 2, reason: 'Er steht aber auf zwei Zeilen.');
      expect(
        befundeUmbruch.any((b) => b.contains('eine Zeile')),
        isTrue,
        reason: 'Die Messung muss den unnötigen Umbruch melden. Befunde: '
            '${befundeUmbruch.join(' ')}',
      );

      await tester.pumpWidget(
        synthetischeLeiste(
          const SizedBox(
            width: 200,
            child: Text(
              begruessung,
              key: Key('companion_text'),
              style: AppText.fliessFett,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      final eingeengt = messeKosmoLeiste(tester);
      final befundeEingeengt = eingeengt.befunde();
      expect(
        befundeEingeengt.any((b) => b.contains('angeboten')),
        isTrue,
        reason: 'Die Messung muss melden, dass der Text nicht die ganze '
            'Breite der Blase bekommt. Befunde: ${befundeEingeengt.join(' ')}',
      );

      // (D) Volle Breite, aber der Text wird verkleinert, damit er in eine
      // Zeile passt. (E) Volle Breite, aber ein langer Text wird ohne Umbruch
      // einfach abgeschnitten – beides ist kein „passt in eine Zeile“.
      await tester.pumpWidget(
        synthetischeLeiste(
          Text(
            begruessung,
            key: const Key('companion_text'),
            style: AppText.fliessFett.copyWith(fontSize: 9),
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      final verkleinert = messeKosmoLeiste(tester).befunde();
      expect(
        verkleinert.any((b) => b.contains('verkleinert')),
        isTrue,
        reason: 'Die Messung muss melden, dass der Text kleiner als die '
            'Fließtext-Größe ist. Befunde: ${verkleinert.join(' ')}',
      );

      await tester.pumpWidget(
        synthetischeLeiste(
          Text(
            '$begruessung $begruessung $begruessung',
            key: const Key('companion_text'),
            style: AppText.fliessFett,
            softWrap: false,
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      final abgeschnitten = messeKosmoLeiste(tester).befunde();
      expect(
        abgeschnitten.any((b) => b.contains('abgeschnitten')),
        isTrue,
        reason: 'Die Messung muss melden, dass der Text ohne Umbruch über '
            'seine Box hinausläuft. Befunde: ${abgeschnitten.join(' ')}',
      );
    },
  );
}

/// Zeilen eines gelegten Absatzes: verschiedene Höhen der Cursor-Position je
/// Zeichen (ein Absatz ohne Umbruch hat genau eine).
int zeilenZahl(RenderParagraph ro) {
  final text = ro.text.toPlainText(includeSemanticsLabels: false);
  final hoehen = <double>[];
  for (var i = 0; i < text.length; i++) {
    final y = ro.getOffsetForCaret(TextPosition(offset: i), Rect.zero).dy;
    if (!hoehen.any((h) => (h - y).abs() <= toleranz)) hoehen.add(y);
  }
  return hoehen.length;
}

/// Rechteck aller sichtbaren Zeichen eines Absatzes (ohne Leerraum): Flutter
/// meldet Auswahl-Boxen je Textlauf; Leerräume am Zeilenende dürfen über die
/// Box hinausragen, sichtbare Zeichen nicht.
Rect zeichenFlaeche(RenderParagraph ro, String text) {
  Rect? flaeche;
  var anfang = -1;
  for (var i = 0; i <= text.length; i++) {
    final leerraum = i == text.length || text[i].trim().isEmpty;
    if (!leerraum && anfang < 0) anfang = i;
    if (leerraum && anfang >= 0) {
      for (final box in ro.getBoxesForSelection(
        TextSelection(baseOffset: anfang, extentOffset: i),
      )) {
        final r = Rect.fromLTRB(box.left, box.top, box.right, box.bottom);
        flaeche = flaeche == null ? r : flaeche.expandToInclude(r);
      }
      anfang = -1;
    }
  }
  return flaeche ?? Rect.zero;
}

/// Messung der gebauten Kosmo-Leiste: Kosmo-Figur, Blase, Textbox, Zeilen.
///
/// Die Zeilen werden aus den Cursor-Positionen des Absatzes gelesen; ob der
/// Satz in eine Zeile passt, misst ein eigener [TextPainter] mit demselben
/// Text und Stil an unbegrenzter Breite (explizite Zeilenumbrüche zählen
/// als Leerzeichen – ein Satz, der in eine Zeile passt, steht in einer).
LeistenMessung messeKosmoLeiste(WidgetTester tester) {
  final bildschirm = tester.view.physicalSize / tester.view.devicePixelRatio;
  final leiste = find.byKey(const Key('companion'));
  final blasenFinder = find.byKey(const Key('companion_sprechblase'));
  final textFinder = find.byKey(const Key('companion_text'));
  // Die Kosmo-Figur: das einzige Bild der Leiste ohne Symbol (das
  // Lautsprecher-Symbol der Leiste ist seit den eigenen Symbolen auch ein
  // `Image`).
  final kosmoFinder =
      find.descendant(of: leiste, matching: bildOhneSymbol());
  final lautsprecherFinder = find.byKey(const Key('companion_vorlesen'));
  final kreisFinder = find
      .ancestor(of: lautsprecherFinder, matching: find.byType(DecoratedBox))
      .first;

  expect(leiste, findsOneWidget, reason: 'Die Kosmo-Leiste ist gebaut.');
  expect(blasenFinder, findsOneWidget, reason: 'Die Sprechblase ist gebaut.');
  expect(
    textFinder,
    findsOneWidget,
    reason: 'Der Hinweistext der Sprechblase ist gebaut.',
  );
  expect(kosmoFinder, findsOneWidget, reason: 'Kosmo steht links in der Leiste.');
  expect(
    kreisFinder,
    findsOneWidget,
    reason: 'Der Lautsprecher steht rechts in der Blase.',
  );

  final kosmo = tester.getRect(kosmoFinder);
  final blase = tester.getRect(blasenFinder);
  final text = tester.getRect(textFinder);
  final lautsprecher = tester.getRect(kreisFinder);
  final absatz = tester.renderObject<RenderParagraph>(
    find.descendant(of: textFinder, matching: find.byType(RichText)),
  );
  final inhalt = absatz.text.toPlainText(includeSemanticsLabels: false);
  final zeilen = zeilenZahl(absatz);
  // Die Breite, die der Text vom Layout bekommt (nicht nur die breiteste
  // Zeile, die er gerade belegt).
  final textVerfuegbar = absatz.constraints.maxWidth;

  TextPainter maler(
    String satz, {
    int? maxLines,
    double maxWidth = double.infinity,
  }) => TextPainter(
    text: TextSpan(text: satz, style: absatz.text.style),
    textDirection: absatz.textDirection,
    textScaler: absatz.textScaler,
    strutStyle: absatz.strutStyle,
    locale: absatz.locale,
    maxLines: maxLines,
  )..layout(maxWidth: maxWidth);
  final eineZeile = maler(inhalt.replaceAll('\n', ' '), maxLines: 1);
  final passtInEineZeile = eineZeile.width <= textVerfuegbar + toleranz;
  final zeilenMinimale = maler(
    inhalt,
    maxWidth: textVerfuegbar,
  ).computeLineMetrics().length;
  eineZeile.dispose();

  return LeistenMessung(
    bildschirm: bildschirm,
    kosmo: kosmo,
    blase: blase,
    text: text,
    textVerfuegbar: textVerfuegbar,
    lautsprecher: lautsprecher,
    inhalt: inhalt,
    zeilen: zeilen,
    passtInEineZeile: passtInEineZeile,
    zeilenMinimale: zeilenMinimale,
    abgeschnitten: absatz.didExceedMaxLines,
    brichtImWortUm: TextFund(
      element: textFinder.evaluate().single,
      paragraph: absatz,
      text: inhalt,
    ).brichtImWortUm(),
    schriftGroesse: absatz.text.style?.fontSize,
    zeichen: zeichenFlaeche(absatz, inhalt),
    textBreite: absatz.size.width,
  );
}

/// Vermessene Kosmo-Leiste eines Bildschirms.
class LeistenMessung {
  const LeistenMessung({
    required this.bildschirm,
    required this.kosmo,
    required this.blase,
    required this.text,
    required this.textVerfuegbar,
    required this.lautsprecher,
    required this.inhalt,
    required this.zeilen,
    required this.passtInEineZeile,
    required this.zeilenMinimale,
    required this.abgeschnitten,
    required this.brichtImWortUm,
    required this.schriftGroesse,
    required this.zeichen,
    required this.textBreite,
  });

  /// Logische Größe des Bildschirms.
  final Size bildschirm;

  /// Rechteck der Kosmo-Figur.
  final Rect kosmo;

  /// Rechteck der Sprechblase.
  final Rect blase;

  /// Rechteck des Hinweistextes (seine Box).
  final Rect text;

  /// Breite, die der Hinweistext vom Layout bekommt (maximale Zeilenbreite).
  final double textVerfuegbar;

  /// Rechteck des Lautsprecher-Kreises am rechten Blasenrand.
  final Rect lautsprecher;

  /// Angezeigter Hinweis.
  final String inhalt;

  /// Zeilen, auf denen der Hinweis steht.
  final int zeilen;

  /// Passt der Hinweis in eine Zeile der Textbox?
  final bool passtInEineZeile;

  /// Zeilen, die der Hinweis bei der Breite der Textbox mindestens braucht.
  final int zeilenMinimale;

  /// Überschreitet der Hinweis `maxLines` (Ellipse)?
  final bool abgeschnitten;

  /// Bricht der Hinweis mitten in einem Wort um?
  final bool brichtImWortUm;

  /// Schriftgröße des Hinweises in dp (Wurzel-Stil des Absatzes).
  final double? schriftGroesse;

  /// Rechteck der sichtbaren Zeichen des Hinweises (ohne Leerraum).
  final Rect zeichen;

  /// Breite der Textbox (Render-Objekt), in der die Zeichen liegen müssen.
  final double textBreite;

  /// Befunde gegen Kriterium 13 – leer, wenn die Leiste in Ordnung ist.
  ///
  /// [rechtsDaneben] ist das Rechteck eines Elements rechts neben der Leiste
  /// (Bild-Demo, Startkarte); dann endet die Blase davor. Sonst füllt sie die
  /// Breite bis zum rechten Rand der Inhalte; [inhaltRechts] ist deren rechte
  /// Kante (z. B. das Kachelraster), falls der Bildschirm eine hat.
  ///
  /// Mit [palte] steht Kosmo nicht in einer Zeile, sondern in der Seitenpalte
  /// der Orte (Issue „Kosmo überlappt interaktive Elemente“, Entwurf
  /// Abschnitt 3 und 4): Kosmo oben, die Blase darunter, 320 dp breit, links
  /// neben der Szene – die Blase füllt die Breite der Palte. Die Messungen
  /// am Text (ganze Innenbreite, eine Zeile wenn es passt, Umbruch nur an
  /// Wortgrenzen, nie abgeschnitten, Fließtext-Größe) gelten unverändert.
  ///
  /// [flaeche] ist die reservierte Kosmo-Fläche eines Screens (Minispiel,
  /// Issue „Kosmo überlappt interaktive Elemente“, AP2): Kosmo, Blase und
  /// Demo müssen vollständig in ihr liegen. Mit [demo] (Bild-Demo des
  /// Minispiels) gilt in der Zeile die Fußzeile des Minispiels – Demo links,
  /// Kosmo rechts daneben (12–32 dp), die Blase füllt die Breite von Kosmo
  /// bis zum rechten Rand der Fläche –; in der Palte steht die Demo über
  /// Kosmo.
  List<String> befunde({
    Rect? rechtsDaneben,
    double? inhaltRechts,
    bool palte = false,
    Rect? flaeche,
    Rect? demo,
  }) {
    final befunde = <String>[];
    const randAbweichung = 1.0;
    String dp(double wert) => wert.toStringAsFixed(1);

    bool liegtIn(Rect inner, Rect outer) =>
        inner.left >= outer.left - toleranz &&
        inner.right <= outer.right + toleranz &&
        inner.top >= outer.top - toleranz &&
        inner.bottom <= outer.bottom + toleranz;

    // --- Reservierte Fläche (Minispiel): Kosmo, Blase und Demo liegen
    // vollständig in ihr. ---
    if (flaeche != null) {
      for (final (name, rect) in [
        ('Kosmo', kosmo),
        ('Die Blase', blase),
        if (demo != null) ('Die Demo', demo),
      ]) {
        if (!liegtIn(rect, flaeche)) {
          befunde.add(
            '$name ragt aus der reservierten Kosmo-Fläche: $rect außerhalb '
            '$flaeche.',
          );
        }
      }
    }

    final luftLinks = kosmo.left;
    if (palte) {
      // --- Seitenpalte: Blase direkt unter Kosmo, beide bündig links, die
      // Blase so breit wie die Palte (320 dp), Kosmo vollständig sichtbar. ---
      const paltenBreite = 320.0;
      final knick = blase.top - kosmo.bottom;
      if (knick < -toleranz || knick > 16) {
        befunde.add(
          'Die Blase beginnt ${dp(knick)} dp unter Kosmo (erwartet 0–16 dp).',
        );
      }
      if (blase.overlaps(kosmo)) befunde.add('Die Blase überlappt Kosmo.');
      if ((blase.left - kosmo.left).abs() > randAbweichung) {
        befunde.add(
          'Die Blase beginnt ${dp(blase.left)} dp, Kosmo ${dp(kosmo.left)} dp '
          '– in der Seitenpalte stehen beide bündig links.',
        );
      }
      if ((blase.width - paltenBreite).abs() > randAbweichung) {
        befunde.add(
          'Die Blase ist ${dp(blase.width)} dp breit – die Seitenpalte des '
          'Entwurfs ist ${dp(paltenBreite)} dp breit; die Blase muss ihre '
          'ganze Breite nutzen.',
        );
      }
      if (luftLinks < randMin || luftLinks > randMax) {
        befunde.add(
          'Der linke Rand der Palte ist ${dp(luftLinks)} dp (erwartet '
          '8–32 dp).',
        );
      }
      if (kosmo.top < -toleranz ||
          blase.bottom > bildschirm.height + toleranz) {
        befunde.add(
          'Kosmo ragt über den Bildschirm hinaus: Figur $kosmo, Blase $blase.',
        );
      }
      // Bild-Demo des Minispiels: über Kosmo, ohne ihn oder die Blase zu
      // überdecken.
      if (demo != null) {
        if (demo.bottom > kosmo.top + toleranz) {
          befunde.add(
            'Die Demo endet ${dp(demo.bottom)} dp, Kosmo beginnt '
            '${dp(kosmo.top)} dp – in der Seitenpalte steht die Demo über '
            'Kosmo.',
          );
        }
        if (demo.overlaps(kosmo) || demo.overlaps(blase)) {
          befunde.add('Die Demo überlappt Kosmo oder die Blase.');
        }
      }
    } else {
      // --- Blase beginnt direkt rechts neben Kosmo. ---
      final knick = blase.left - kosmo.right;
      if (knick < -toleranz || knick > 16) {
        befunde.add(
          'Die Blase beginnt ${dp(knick)} dp rechts von Kosmo (erwartet 0–16 dp).',
        );
      }
      if (blase.overlaps(kosmo)) befunde.add('Die Blase überlappt Kosmo.');

      // --- Verfügbare Breite. ---
      final luftRechts = bildschirm.width - blase.right;
      if (demo != null) {
        // Fußzeile des Minispiels (Issue „Kosmo überlappt interaktive
        // Elemente“, AP2): Demo links, Kosmo rechts daneben, die Blase
        // füllt die Breite von Kosmo bis zum rechten Rand der reservierten
        // Fläche – und damit bis zum Rand der Inhalte.
        if (luftRechts < randMin || luftRechts > randMax) {
          befunde.add(
            'Die Blase endet ${dp(luftRechts)} dp vor dem rechten Rand '
            '(erwartet 8–32 dp) – sie nutzt die verfügbare Breite nicht.',
          );
        }
        if (flaeche != null &&
            (blase.right - flaeche.right).abs() > randAbweichung) {
          befunde.add(
            'Die Blase endet bei ${dp(blase.right)} dp, die Kosmo-Fläche bei '
            '${dp(flaeche.right)} dp – die Blase füllt die Breite der Fläche '
            'bis zu ihrem rechten Rand.',
          );
        }
        final abstandDemo = kosmo.left - demo.right;
        if (abstandDemo < abstandMin - toleranz ||
            abstandDemo > abstandMax) {
          befunde.add(
            'Kosmo beginnt ${dp(abstandDemo)} dp rechts der Demo (erwartet '
            '12–32 dp: getrennte Blöcke, ohne Lücke).',
          );
        }
        if (blase.overlaps(demo) || kosmo.overlaps(demo)) {
          befunde.add('Die Blase oder Kosmo überlappt die Demo.');
        }
        if (demo.left < -toleranz || demo.right > bildschirm.width + toleranz ||
            demo.top < -toleranz || demo.bottom > bildschirm.height + toleranz) {
          befunde.add('Die Demo ragt über den Bildschirm hinaus: $demo.');
        }
      } else if (rechtsDaneben == null) {
        if ((luftRechts - luftLinks).abs() > randAbweichung) {
          befunde.add(
            'Die Blase füllt die Breite nicht bis zum rechten Rand: rechts '
            '${dp(luftRechts)} dp Luft, links ${dp(luftLinks)} dp (Entwurf '
            '02_welt_*: gleicher Rand, kein fester Rand mehr).',
          );
        }
        if (luftLinks < randMin || luftLinks > randMax) {
          befunde.add(
            'Der linke Rand der Leiste ist ${dp(luftLinks)} dp (erwartet '
            '8–32 dp).',
          );
        }
        if (inhaltRechts != null &&
            (blase.right - inhaltRechts).abs() > randAbweichung) {
          befunde.add(
            'Die Blase endet bei ${dp(blase.right)} dp, die Inhalte des '
            'Bildschirms bei ${dp(inhaltRechts)} dp – sie nutzt nicht die volle '
            'Breite der Inhalte.',
          );
        }
      } else {
        final abstand = rechtsDaneben.left - blase.right;
        if (abstand < abstandMin - toleranz || abstand > abstandMax) {
          befunde.add(
            'Die Blase endet ${dp(abstand)} dp vor dem Element rechts daneben '
            '(erwartet 12–32 dp: nutzt die Breite bis dorthin, ohne es zu '
            'berühren).',
          );
        }
        if (blase.overlaps(rechtsDaneben)) {
          befunde.add('Die Blase überlappt das Element rechts daneben.');
        }
        // Die Leiste weicht dem Element aus – dann muss es ganz auf dem
        // Bildschirm stehen und unten bündig mit der Leiste enden.
        if (rechtsDaneben.top < -toleranz ||
            rechtsDaneben.bottom > bildschirm.height + toleranz ||
            rechtsDaneben.right > bildschirm.width + toleranz) {
          befunde.add(
            'Das Element rechts daneben ragt über den Bildschirm hinaus: '
            '$rechtsDaneben.',
          );
        }
        if ((rechtsDaneben.bottom - blase.bottom).abs() > toleranz) {
          befunde.add(
            'Das Element rechts daneben endet ${dp(rechtsDaneben.bottom)} dp, '
            'die Blase ${dp(blase.bottom)} dp – beide stehen in einer Reihe '
            'unten bündig.',
          );
        }
        final luftElement = bildschirm.width - rechtsDaneben.right;
        if ((luftElement - luftLinks).abs() > randAbweichung) {
          befunde.add(
            'Das Element rechts daneben endet ${dp(luftElement)} dp vom '
            'rechten Rand, die Leiste beginnt ${dp(luftLinks)} dp vom linken '
            '(erwartet: gleicher Rand).',
          );
        }
      }

      // --- Die Leiste steht unten mit Luft zum Rand, vollständig sichtbar. ---
      final luftUnten = bildschirm.height - math.max(blase.bottom, kosmo.bottom);
      if (luftUnten < randMin || luftUnten > randMax) {
        befunde.add(
          'Die Leiste endet ${dp(luftUnten)} dp über dem unteren Rand '
          '(erwartet 8–32 dp).',
        );
      }
      if (blase.top < -toleranz || blase.bottom > bildschirm.height + toleranz) {
        befunde.add('Die Blase ragt über den Bildschirm hinaus: $blase.');
      }
    }

    // --- Der Text bekommt die ganze Innenbreite der Blase. ---
    final innenLinks = text.left - blase.left;
    if (innenLinks < 4 || innenLinks > 32) {
      befunde.add(
        'Der Text beginnt ${dp(innenLinks)} dp nach dem linken Blasenrand '
        '(erwartet 4–32 dp).',
      );
    }
    final steg = lautsprecher.left - text.right;
    if (steg < 4 || steg > 24) {
      befunde.add(
        'Die Textbox endet ${dp(steg)} dp vor dem Lautsprecher (erwartet '
        '4–24 dp) – der Text bekommt nicht die ganze Breite der Blase.',
      );
    }
    // Blasenbreite minus linkem Innenrand, Abstand, Lautsprecher und höchstens
    // 32 dp rechtem Innenrand: so viel muss dem Text angeboten werden.
    final textErwartbar =
        blase.width - innenLinks - steg - lautsprecher.width - randMax;
    if (textVerfuegbar < textErwartbar - toleranz) {
      befunde.add(
        'Der Text bekommt nur ${dp(textVerfuegbar)} dp von ${dp(blase.width)} '
        'dp Blasenbreite angeboten (erwartet mindestens '
        '${dp(textErwartbar)} dp) – er würde unnötig umbrechen.',
      );
    }
    if (text.right > blase.right + toleranz ||
        text.bottom > blase.bottom + toleranz) {
      befunde.add('Die Textbox ragt aus der Blase: $text außerhalb $blase.');
    }

    // --- Eine Zeile, wenn der Satz passt; sonst so wenige wie möglich. ---
    if (inhalt.trim().isEmpty) {
      befunde.add('Die Blase zeigt keinen Text.');
    } else if (passtInEineZeile && zeilen != 1) {
      befunde.add(
        'Der Satz passt in eine Zeile (${dp(textVerfuegbar)} dp verfügbar), '
        'steht aber auf $zeilen Zeilen.',
      );
    } else if (!passtInEineZeile && zeilen != zeilenMinimale) {
      befunde.add(
        'Der Satz steht auf $zeilen Zeilen, obwohl $zeilenMinimale bei '
        '${dp(textVerfuegbar)} dp reichen würden – die Blase nutzt die '
        'Breite nicht.',
      );
    }

    // --- Umbrüche an Wortgrenzen, nie abgeschnitten. ---
    if (abgeschnitten) befunde.add('Der Hinweis ist abgeschnitten (Ellipse).');
    if (brichtImWortUm) {
      befunde.add('Der Hinweis bricht mitten in einem Wort um.');
    }
    // Ein Satz „passt“ nur mit der Schrift des Themes (Entwurf: Texte
    // unverändert) – nicht, weil er verkleinert oder ohne Umbruch abgeschnitten
    // wurde.
    final sollGroesse = AppText.fliessFett.fontSize;
    if (sollGroesse == null ||
        schriftGroesse == null ||
        schriftGroesse! < sollGroesse - toleranz) {
      befunde.add(
        'Der Hinweis steht in ${dp(schriftGroesse ?? 0)} dp statt der '
        'Fließtext-Größe ${dp(sollGroesse ?? 0)} dp – er passt nur, weil er '
        'verkleinert ist.',
      );
    }
    if (zeichen.right > textBreite + toleranz ||
        zeichen.left < -toleranz ||
        zeichen.right > blase.right + toleranz) {
      befunde.add(
        'Die Zeichen des Hinweises reichen bis ${dp(zeichen.right)} dp, die '
        'Textbox ist ${dp(textBreite)} dp breit – der Text wird abgeschnitten.',
      );
    }
    return befunde;
  }
}
