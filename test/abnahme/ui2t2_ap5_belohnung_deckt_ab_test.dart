import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/core/money/money.dart';
import 'package:muenzrakete/ui/screens/minigames/einkaufsladen/einkaufsladen_bezahlen.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/dialog_karte.dart';
import 'package:muenzrakete/ui/widgets/reward.dart';
import 'package:muenzrakete/ui/widgets/screen_scaffold.dart';

import '../helfer/bild_pixels.dart';
import '../helfer/pruefgroessen.dart';
import '../helfer/symbol_finder.dart';
import 'ui_kit.dart';
import 'ui2t2_kit.dart';

/// Abnahme der UI-Überholung 2 – Teil 2, AP5: Belohnungs-Dialog deckt ab.
///
/// Akzeptanzkriterium 7 (Belohnung): „Die Dialog-Karte der Belohnung lässt
/// keinen Inhalt des Screens dahinter durchscheinen; der Abdunkler bleibt.“
/// [test]
///
/// Gespielter Ablauf wie für ein Kind, in allen vier Prüfgrößen: App öffnen →
/// in der Spielwelt den Einkaufsladen antippen → Minispiel starten → Ball
/// wählen → mit 5 € und 2 € bezahlen → Wechselgeld aus der Schublade holen. Vor der
/// letzten Münze steht das Minispiel ohne Feier da (Aufnahme „ohne“), danach
/// die Belohnung (Aufnahme „mit“) – beide nach Ende aller Animationen.
/// Issue-Punkt 4: In dieser Belohnung standen „Schublade“, eine Münze und
/// „noch … €“ sichtbar hinter „Geschafft!“, den Sternen und dem XP-Chip.
///
/// Nachweis der Deckung über das Bild, das das Kind sieht:
///
/// 1. In der echten App liegt Inhalt des Minispiels unter der Karte (Texte
///    und Bilder, z. B. „Schublade“, „noch … €“, Münzen) – sonst liefe die
///    Probe ins Leere.
/// 2. Dieselbe Belohnung (gleiche Werte, derselbe Baustein) wird über einem
///    grünen und einem roten Screen mit Streifen gemalt. Die Karte muss in
///    allen drei Aufnahmen an derselben Stelle stehen und *pixelgleich*
///    aussehen: Kein Pixel der Karte hängt davon ab, was dahinter liegt –
///    auch nicht vom echten Minispiel.
/// 3. Außerhalb der Karte scheint der Screen durch den Abdunkler: Die Ecken
///    der echten Aufnahme unterscheiden sich von grün und rot, und mit
///    Feier ist es dort dunkler als ohne – der Abdunkler ist geblieben.
/// 4. Gegenprobe: Eine Karte im alten Aufbau (Deckfarbe und Glas-Verlauf in
///    *einer* Fläche) an derselben Stelle lässt grün und rot durch – die
///    Probe ist nicht blind.
///
/// Danach: „Weiter!“ → die Feier ist weg, der Abdunkler auch, das Kind steht
/// wieder im Einkaufsladen (Ort). Bildschirmfotos (kein Kriterium): die
/// Belohnung in allen vier Prüfgrößen, einmal der Ort nach „Weiter!“ – in
/// `build/abnahme-bilder/`.
void main() {
  // Bildschirmfotos werden geschrieben, nicht verglichen (kein Kriterium).
  autoUpdateGoldenFiles = true;

  const overlay = Key('belohnung');
  const karte = Key('belohnung_karte');
  const kosmo = Key('belohnung_kosmo');
  final overlayFinder = find.byKey(overlay);
  final kartenFinder = find.byKey(karte);
  final weiterFinder = find.byKey(const Key('belohnung_weiter_button'));
  final spielScreen = find.byKey(
    Key('spiel_screen_${EinkaufsladenBezahlen.idWert}'),
  );

  /// Innenrand der Karte, ab dem gemessen wird (hinter dem Ecken-Radius).
  final kartenRand = AppRadius.karte + 2;

  /// Grelle Farben der Screens hinter der Belohnung (Gegenproben).
  const gruen = Color(0xFF00E676);
  const rot = Color(0xFFFF1744);

  int helligkeit(({int r, int g, int b, int a}) c) => c.r + c.g + c.b;

  /// Der Screen hinter der Belohnung für die Farbaufnahmen: eine grelle
  /// Fläche in [farbe], darüber halbtransparente weiße und schwarze Streifen
  /// und ein großer gelber Text – unter der Karte liegt damit überall
  /// kontrastreicher Inhalt, der die Fläche durchscheinen lässt (so wie im
  /// Minispiel „Schublade“, Münzen und „noch … €“): Grüner und roter Screen
  /// unterscheiden sich auch unter den Streifen.
  Widget screen(Color farbe) => ColoredBox(
        color: farbe,
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 10; i++)
                    Container(
                      width: 760,
                      height: 56,
                      color: i.isEven
                          ? const Color(0x80FFFFFF)
                          : const Color(0x80000000),
                    ),
                ],
              ),
            ),
            const Center(
              child: Text(
                'Schublade 5 €',
                style: TextStyle(
                  fontSize: 96,
                  color: Color(0xFFFFEB3B),
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );

  /// Baut die Belohnung über [screen] – mit [alteKarte] stattdessen der
  /// Abdunkler mit einer Karte im alten Aufbau (Deckfarbe und Glas-Verlauf in
  /// *einer* Fläche, Issue-Punkt 4) an der Stelle [alteKarte] (Gegenprobe).
  Widget baum(Color farbe, {BelohnungsOverlay? belohnung, Rect? alteKarte}) {
    if (alteKarte != null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: ScreenScaffold(
          body: screen(farbe),
          overlay: Positioned.fill(
            key: overlay,
            child: ColoredBox(
              color: AppColors.scrim,
              child: Stack(
                children: [
                  Positioned.fromRect(
                    rect: alteKarte,
                    child: DecoratedBox(
                      key: karte,
                      decoration: BoxDecoration(
                        color: AppColors.hintergrund,
                        gradient: DialogKarte.glasVerlauf,
                        borderRadius: DialogKarte.ecken,
                        border: Border.all(color: AppColors.glassRand),
                        boxShadow: AppShadows.dialog,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: ScreenScaffold(body: screen(farbe), overlay: belohnung),
    );
  }

  /// Nimmt den Screen mit der Belohnung auf (nach Ende aller Animationen):
  /// Bild des Overlays, Rechteck der Karte.
  Future<({Bild bild, Rect karte})> aufnehmen(
    WidgetTester tester,
    Widget widget,
  ) async {
    await tester.pumpWidget(widget);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      tester.hasRunningAnimations,
      isFalse,
      reason: 'Geprüft wird nach Ende aller Animationen (Sterne, Zähler, '
          'Konfetti sind endlich).',
    );
    await bilderAufloesen(tester);
    return (
      bild: await bilddaten(tester, overlayFinder),
      karte: tester.getRect(kartenFinder),
    );
  }

  /// Ist [knoten] ein Nachfahre von [vorfahre] im Element-Baum?
  bool istNachfahreVon(Element knoten, Element vorfahre) {
    var gefunden = false;
    knoten.visitAncestorElements((element) {
      if (identical(element, vorfahre)) {
        gefunden = true;
        return false;
      }
      return true;
    });
    return gefunden;
  }

  /// Rechtecke der Texte und Bilder des Minispiels, die unter der Karte
  /// liegen (ohne die Belohnung selbst) – der Inhalt, der früher
  /// durchschien.
  List<Rect> inhaltUnterDerKarte(WidgetTester tester, Rect karteRect) {
    final screenElement = spielScreen.evaluate().single;
    final overlayElement = overlayFinder.evaluate().single;
    final flaechen = <Rect>[];
    for (final element in [
      ...find.byType(RichText).evaluate(),
      ...find.byType(Image).evaluate(),
    ]) {
      if (!istNachfahreVon(element, screenElement) ||
          istNachfahreVon(element, overlayElement)) {
        continue;
      }
      final ro = element.renderObject;
      if (ro is! RenderBox) continue;
      final rect = ro.localToGlobal(Offset.zero) & ro.size;
      final schnitt = rect.intersect(karteRect);
      if (schnitt.width > 8 && schnitt.height > 8) flaechen.add(rect);
    }
    return flaechen;
  }

  group('AP5 – Belohnungs-Dialog deckt ab (Akzeptanzkriterium 7)', () {
    for (final groesse in pruefgroessen) {
      testWidgets(
        'AK7 Belohnung — ${groesse.name}: Einkauf abschließen → die „Geschafft!“-Karte lässt nichts aus dem Minispiel durchscheinen → Abdunkler bleibt → Weiter! → zurück im Einkaufsladen',
        (tester) async {
          alsAufloesung(tester, groesse.groesse);
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          final bildschirm = Offset.zero & groesse.groesse;

          // --- Der Einkauf, wie das Kind ihn spielt: App öffnen (mit
          // Spielstand → Spielwelt) → Einkaufsladen → Minispiel → Ball
          // (5,50 €, Stufe 8–9) → 5 € und 2 € auf die Kasse → erste
          // Wechselgeld-Münze (1 €) ins Fach.
          await appStarten(tester, mitSpielstand: true);
          await tester.tap(find.byKey(const Key('ort_karte_einkaufsladen')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await tester.tap(
            find.byKey(Key('spiel_karte_${EinkaufsladenBezahlen.idWert}')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await tester.tap(find.byKey(const Key('ware_ball')));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await ziehe(
            tester,
            find.byKey(const Key('geldstueck_500')),
            find.byKey(const Key('kasse')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await ziehe(
            tester,
            find.byKey(const Key('geldstueck_200')),
            find.byKey(const Key('kasse')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await ziehe(
            tester,
            find.byKey(const Key('schublade_100')),
            find.byKey(const Key('wechselgeld_fach')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          // Layout-Fehler des Aufbaus melden und den Wächter beenden, bevor
          // die Prüfungen beginnen (siehe AP4-Test): Solange er
          // `FlutterError.onError` ersetzt, kann der Test-Rahmen einen
          // scheiternden `expect` nicht melden. Danach meldet der Rahmen
          // Layout-Fehler selbst.
          waechter.pruefen();

          // --- Noch eine Münze offen: kein Abdunkler, das Minispiel hell.
          expect(
            overlayFinder,
            findsNothing,
            reason: 'Vor der letzten Münze steht noch keine Belohnung.',
          );
          expect(
            find.byKey(const Key('schublade_50')),
            findsOneWidget,
            reason: 'Die 50-ct-Münze liegt noch in der Schublade – der '
                'Einkauf ist noch nicht abgeschlossen.',
          );
          // Der Weltraum-Hintergrund ist seit PR #45 ein Asset (Dekorations-
          // Bild) statt einer Code-Zeichnung. Der Test-Runner dekodiert ihn
          // außerhalb der Fake-Async-Uhr: erst auflösen, dann aufnehmen.
          // Wie in der Feier-Aufnahme muss er auch hier aufgelöst sein,
          // sonst ist die „ohne“-Aufnahme auf schnellen Runnern noch
          // transparent und die Abdunkler-Probe vergleicht Hintergrund mit
          // Nichts (die „mit“-Aufnahme wartet über `fotografieren`).
          await bilderAufloesen(tester);
          final ohne = await bilddaten(tester, spielScreen);

          // --- Letzte Münze ins Fach: Die Belohnung erscheint.
          await ziehe(
            tester,
            find.byKey(const Key('schublade_50')),
            find.byKey(const Key('wechselgeld_fach')),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            overlayFinder,
            findsOneWidget,
            reason: 'Der vollständige Einkauf endet in der Belohnungs-Feier.',
          );
          expect(
            tester.hasRunningAnimations,
            isFalse,
            reason: 'Alle Feier-Animationen sind endlich – geprüft wird der '
                'Endzustand, den das Kind sieht.',
          );

          // Die Feier zeigt Titel, Sterne, Zähler und Knöpfe.
          expect(
            find.text('Geschafft!'),
            findsOneWidget,
            reason: 'Die Belohnung trägt ihren Titel.',
          );
          expect(
            symbol(Symbol.stern),
            findsNWidgets(3),
            reason: 'Fehlerfrei gespielt: drei Sterne (eigene Symbole).',
          );
          expect(
            find.text('+${EinkaufsladenBezahlen.belohnungXp} XP'),
            findsOneWidget,
            reason: 'Der XP-Zähler steht am Endwert.',
          );
          expect(
            find.text('+${Geld.anzeigen(EinkaufsladenBezahlen.belohnungCent)}'),
            findsOneWidget,
            reason: 'Der Geld-Zähler steht am Endwert.',
          );
          expect(
            find.text('Nochmal'),
            findsOneWidget,
            reason: '„Nochmal“ startet den Einkauf neu.',
          );
          expect(
            find.text('Weiter!'),
            findsOneWidget,
            reason: '„Weiter!“ schließt die Feier.',
          );

          // Struktur: Die Karte der echten App ist die DialogKarte (deckende
          // Unterlage unter dem Glas-Verlauf) mit eigenem Key – derselbe
          // Baustein wie in den Farbaufnahmen unten.
          final dialogKarte = find.descendant(
            of: overlayFinder,
            matching: find.byType(DialogKarte),
          );
          expect(
            dialogKarte,
            findsOneWidget,
            reason: 'Die Belohnungs-Karte der echten App ist eine '
                'DialogKarte (deckende Unterlage).',
          );
          expect(
            tester.widget<DialogKarte>(dialogKarte).key,
            karte,
            reason: 'Der Key sitzt an der DialogKarte selbst.',
          );

          // Kosmo sitzt über der Karte, nicht auf ihr; die Karte liegt
          // vollständig im Bild.
          final kartenRect = tester.getRect(kartenFinder);
          final kosmoRect = tester.getRect(find.byKey(kosmo));
          expect(
            kosmoRect.overlaps(kartenRect),
            isFalse,
            reason: 'Kosmo steht über der Karte und verdeckt keinen Teil von '
                'ihr ($kosmoRect vs. $kartenRect).',
          );
          expect(
            bildschirm.contains(kartenRect.topLeft) &&
                bildschirm.contains(kartenRect.bottomRight),
            isTrue,
            reason: 'Die Karte ($kartenRect) liegt vollständig im Bild '
                '($bildschirm) – sie wird nicht abgeschnitten.',
          );

          // Unter der Karte liegt Inhalt des Minispiels – die Deckungs-Probe
          // misst damit etwas („noch … €“, Münzen im Wechselgeld-Fach).
          final darunter = inhaltUnterDerKarte(tester, kartenRect);
          expect(
            darunter,
            isNotEmpty,
            reason: 'Unter der Karte ($kartenRect) muss Inhalt des '
                'Minispiels liegen, sonst prüft die Deckungs-Probe nichts.',
          );

          await fotografieren(tester, 'ap5-belohnung-${groesse.name}');
          final echt = await bilddaten(tester, overlayFinder);
          final echteBelohnung = tester.widget<BelohnungsOverlay>(
            find.byType(BelohnungsOverlay),
          );

          // --- Abdunkler: Mit Feier ist es außerhalb der Karte dunkler als
          // ohne (Ecken des Bilds – dort liegt in beiden Aufnahmen nur der
          // Hintergrund).
          final aussen = <Offset>[
            const Offset(8, 8),
            Offset(bildschirm.width - 8, 8),
            Offset(8, bildschirm.height - 8),
            Offset(bildschirm.width - 8, bildschirm.height - 8),
          ];
          for (final p in aussen) {
            expect(
              helligkeit(echt.an(p)),
              lessThan(helligkeit(ohne.an(p))),
              reason: 'Mit Feier muss die Ecke $p dunkler sein als ohne '
                  '(${echt.an(p)} vs. ${ohne.an(p)}) – der Abdunkler ist '
                  'geblieben.',
            );
          }

          // --- Weiter!: Feier und Abdunkler weg, das Kind steht im Ort.
          await tester.tap(weiterFinder);
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            overlayFinder,
            findsNothing,
            reason: '„Weiter!“ schließt die Belohnung.',
          );
          expect(
            find.byKey(const Key('ort_screen_einkaufsladen')),
            findsOneWidget,
            reason: '„Weiter!“ führt aus der Feier zurück in den '
                'Einkaufsladen.',
          );
          final nachWeiter = await bilddaten(
            tester,
            find.byKey(const Key('ort_screen_einkaufsladen')),
          );
          for (final p in aussen) {
            expect(
              helligkeit(nachWeiter.an(p)),
              greaterThan(helligkeit(echt.an(p))),
              reason: 'Nach „Weiter!“ ist die Ecke $p wieder hell '
                  '(${nachWeiter.an(p)} vs. ${echt.an(p)}) – der Abdunkler ist '
                  'mit der Feier verschwunden.',
            );
          }
          if (groesse == pruefgroessen.first) {
            await fotografieren(
              tester,
              'ap5-einkaufsladen-nach-weiter-${groesse.name}',
            );
          }

          // --- Deckung: dieselbe Belohnung (gleiche Werte, derselbe
          // Baustein) über grünem und rotem Screen.
          final belohnung = BelohnungsOverlay(
            sterne: echteBelohnung.sterne,
            xpGewinn: echteBelohnung.xpGewinn,
            centGewinn: echteBelohnung.centGewinn,
            titel: echteBelohnung.titel,
            spruch: echteBelohnung.spruch,
            abzeichen: echteBelohnung.abzeichen,
            beimNochmal:
                echteBelohnung.beimNochmal == null ? null : () {},
          );
          final aufGruen = await aufnehmen(
            tester,
            baum(gruen, belohnung: belohnung),
          );
          final aufRot = await aufnehmen(tester, baum(rot, belohnung: belohnung));
          final altGruen = await aufnehmen(
            tester,
            baum(gruen, alteKarte: kartenRect),
          );
          final altRot = await aufnehmen(
            tester,
            baum(rot, alteKarte: kartenRect),
          );

          // Dieselbe Karte an derselben Stelle – sonst sagt der Pixel-
          // Vergleich nichts.
          expect(
            aufGruen.karte,
            kartenRect,
            reason: 'Über grünem Screen steht die Karte an derselben Stelle '
                'wie in der echten App (${aufGruen.karte} vs. $kartenRect).',
          );
          expect(
            aufRot.karte,
            kartenRect,
            reason: 'Über rotem Screen steht die Karte an derselben Stelle '
                'wie in der echten App (${aufRot.karte} vs. $kartenRect).',
          );

          // Die Probe ist empfindlich: Außerhalb der Karte scheint der Screen
          // durch den Abdunkler – grün vs. rot, und das echte Minispiel gegen
          // grün.
          for (final p in aussen) {
            expect(
              aufGruen.bild.an(p),
              isNot(aufRot.bild.an(p)),
              reason: 'Außerhalb der Karte muss der Screen durch den '
                  'Abdunkler sichtbar sein – sonst misst die Probe nichts '
                  '($p).',
            );
            expect(
              echt.an(p),
              isNot(aufGruen.bild.an(p)),
              reason: 'Außerhalb der Karte zeigt die echte Aufnahme das '
                  'echte Minispiel durch den Abdunkler, nicht etwas anderes '
                  '($p).',
            );
          }

          // Die Karte: Kein Pixel hängt vom Screen dahinter ab – weder in der
          // echten App (Minispiel dahinter) noch über den Farbscreens.
          final punkte = raster(
            kartenRect,
            rand: kartenRand,
            schritt: 3,
          ).toList();
          expect(punkte, isNotEmpty);
          String befund(List<Offset> stellen) => stellen.isEmpty
              ? '-'
              : '${stellen.length} von ${punkte.length} Pixeln, erste '
                  'Stelle ${stellen.first}';
          final echtAbweichend = punkte
              .where((p) => echt.an(p) != aufGruen.bild.an(p))
              .toList();
          expect(
            echtAbweichend,
            isEmpty,
            reason: 'In der echten App sieht die Karte anders aus als über '
                'grünem Screen (${befund(echtAbweichend)}) – Inhalt des '
                'Minispiels dahinter scheint durch die Karte.',
          );
          final gruenAbweichend = punkte
              .where((p) => aufGruen.bild.an(p) != aufRot.bild.an(p))
              .toList();
          expect(
            gruenAbweichend,
            isEmpty,
            reason: 'Die Karte zeigt über grünem und rotem Screen '
                'verschiedene Pixel (${befund(gruenAbweichend)}) – sie deckt '
                'nicht ab.',
          );

          // Gegenprobe: Der alte Aufbau (Deckfarbe und Glas-Verlauf in einer
          // Fläche) an derselben Stelle lässt den Screen durch – so entstand
          // das Issue; die Probe muss das sehen.
          final altPunkte = raster(
            altGruen.karte,
            rand: 6,
            schritt: 6,
          ).toList();
          var altVerschieden = 0;
          for (final p in altPunkte) {
            if (altGruen.bild.an(p) != altRot.bild.an(p)) altVerschieden++;
          }
          expect(
            altVerschieden / altPunkte.length,
            greaterThanOrEqualTo(0.1),
            reason: 'Der alte Aufbau ist durchscheinend ($altVerschieden von '
                '${altPunkte.length} Pixeln verschieden) – weniger als 10 % '
                'hießen: Die Probe wäre blind.',
          );
        },
        timeout: const Timeout(Duration(minutes: 2)),
      );
    }
  });
}
