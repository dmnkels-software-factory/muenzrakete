import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/registry/place_registry.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/dialog_karte.dart';
import 'package:muenzrakete/ui/widgets/levelup_feier.dart';
import 'package:muenzrakete/ui/widgets/rocket.dart';
import 'package:muenzrakete/ui/widgets/screen_scaffold.dart';

import '../helfer/bild_pixels.dart';
import '../helfer/pruefgroessen.dart';
import 'ui_kit.dart';
import 'ui2t2_kit.dart';

/// Abnahme der UI-Überholung 2 – Teil 2, AP4: Level-Feier.
///
/// Akzeptanzkriterien:
///
/// - 6 (Level-Feier): Die Rakete der Level-Feier verdeckt während der ganzen
///   Feier weder Kopfzeile noch Karte oder Texte; der „Weiter!“-Knopf ist
///   während der ganzen Feier treffbar. [test] – Wo die Rakete am Ende steht,
///   hat der Issue „Level-Aufstieg-Feier im Querformat: Rakete verdeckt
///   Kopfzeile“ (AP1) neu festgelegt: am oberen Rand der Karte als Halbbadge,
///   nicht mehr „außerhalb des Bilds“.
/// - 7 (Level-Feier): „Die Dialog-Karte der Level-Feier lässt keinen Inhalt
///   des Screens dahinter durchscheinen; der Abdunkler bleibt.“ [test]
///
/// Gespielter Ablauf wie für ein Kind, in beiden Prüfgrößen: Die App wird
/// mit einem fälligen, noch ungefeierten Level-Aufstieg (120 XP → Level 2)
/// geöffnet – so steht die Feier nach dem Laden direkt als Overlay über der
/// Spielwelt (wie nach „App während der Feier geschlossen“ oder nach der
/// Belohnung des dritten Minispiels). Dann wird die Start-Animation Schritt
/// für Schritt angesehen:
///
/// - **Anfang:** Die Rakete sitzt an der Kartenoberkante (Halbbadge) und ist
///   dort wirklich zu sehen (sonst wäre die Probe blind); die Animation läuft.
/// - **Flug:** In jedem Schritt gilt: Die Rakete überdeckt kein Kopfzeilen-
///   Element (Sterne, Level, XP, Münzen samt Knöpfen der Kopfzeile) und keinen
///   Text der Feier, die Karte steht still, „Weiter!“ ist treffbar. Karte und
///   Texte sind unterhalb der Rakete zwischen Anfang und Ende pixelgleich –
///   nur die Rakete selbst bewegt sich.
/// - **Ende:** Die Rakete sitzt am Anker auf der Kartenoberkante, im Bild –
///   sie verdeckt weder Kopfzeile noch Texte.
/// - **Abdunkler:** Nach „Weiter!“ ist die Spielwelt unverdunkelt zu sehen;
///   jede Stelle außerhalb der Karte ist mit Feier dunkler als ohne – der
///   Abdunkler ist geblieben. Danach zeigt das HUD „Level 2“, und nach einem
///   Neustart der App feiert sie nicht noch einmal.
///
/// Die Deckung der Karte (Kriterium 7) lässt sich in der laufenden App nicht
/// direkt nachweisen, weil die Feier modal ist und der Screen dahinter nicht
/// ausgetauscht werden kann. Deshalb ein zweiter, unabhängiger Nachweis mit
/// der echten Feier im echten Gerüst ([ScreenScaffold], wie die Spielwelt sie
/// einbaut) über einem grünen bzw. roten Screen mit Text: Innerhalb der Karte
/// müssen beide Aufnahmen pixelgleich sein, außerhalb der Karte verschieden
/// (dort scheint der Screen durch den Abdunkler). Die Gegenprobe mit dem
/// alten Aufbau (Deckfarbe und Glas-Verlauf in *einer* Fläche, Issue-Punkt 4)
/// muss den Screen durchlassen – sonst wäre das Issue nicht reproduziert.
/// Ein Struktur-Check in der echten App stellt her, dass die Feier dort
/// dieselbe Karte ([DialogKarte]) benutzt wie in diesem Nachweis.
///
/// Bildschirmfotos (kein Kriterium) landen in `build/abnahme-bilder/`: die
/// Feier am Ende der Animation in beiden Prüfgrößen, einmal zu Beginn der
/// Animation (Rakete unter ihrem Anker).
void main() {
  // Bildschirmfotos werden geschrieben, nicht verglichen (kein Kriterium).
  autoUpdateGoldenFiles = true;

  const feier = Key('levelup_feier');
  const rakete = Key('levelup_rakete');
  const karte = Key('levelup_karte');
  const weiter = Key('levelup_weiter');
  final feierFinder = find.byKey(feier);
  final raketenFinder = find.byKey(rakete);
  final kartenFinder = find.byKey(karte);
  final weiterFinder = find.byKey(weiter);

  /// Innenrand der Karte, ab dem gemessen wird (hinter dem Ecken-Radius).
  final kartenRand = AppRadius.karte + 2;

  /// Pumpt in Schritten von [schritt], bis [bedingung] erfüllt ist – höchstens
  /// [maxSchritte] Schritte. Meldet, ob die Bedingung erfüllt ist.
  Future<bool> pumpenBis(
    WidgetTester tester,
    bool Function() bedingung, {
    Duration schritt = const Duration(milliseconds: 20),
    int maxSchritte = 300,
  }) async {
    for (var i = 0; i < maxSchritte; i++) {
      if (bedingung()) return true;
      await tester.pump(schritt);
    }
    return bedingung();
  }

  /// Startet die App mit einem fälligen, noch ungefeierten Level-Aufstieg
  /// (120 XP → Level 2) und wartet nur, bis die Feier steht: Der Flug ist
  /// dann bei 0 %, die Grafiken sind aufgelöst.
  Future<void> feierOeffnen(WidgetTester tester) async {
    final persistenz = InMemoryPersistence();
    final stand = GameState(
      persistenz: persistenz,
      xp: 120,
      levelAufstiegAusstehend: true,
    );
    await stand.charakterErstellen(const Character());
    await tester.pumpWidget(
      MuenzRaketeApp(
        sound: FakeSoundService(),
        sprache: FakeSpeechService(),
        persistenz: persistenz,
      ),
    );
    final da = await pumpenBis(
      tester,
      () => feierFinder.evaluate().isNotEmpty,
      schritt: const Duration(milliseconds: 16),
      maxSchritte: 400,
    );
    expect(
      da,
      isTrue,
      reason: 'Nach dem Laden erscheint die Spielwelt mit der Level-Feier '
          '(der Aufstieg wartet im Spielstand).',
    );
    // Erster Ticker-Schlag (Startzeit, Flug bleibt bei 0 %), dann die PNGs
    // der App im echten Event-Loop auflösen.
    await tester.pump();
    await bilderAufloesen(tester);
  }

  /// Kopfzeilen-Elemente der Spielwelt unter der Feier: Sterne, Level-Anzeige,
  /// XP und Münzen (wie im Issue „Rakete verdeckt Kopfzeile“ genannt) samt den
  /// drei Knöpfen der Kopfzeile (Haus, Garderobe, Für Eltern – seit dem Issue
  /// „Eltern-Bereich mit Erwachsenen-Sperre …“ ersetzt `eltern_knopf` den
  /// Kosmo-Knopf) – nichts davon darf unter der Rakete liegen.
  const kopfzeilenKeys = [
    'hud',
    'hud_sterne',
    'hud_sterne_zahl',
    'hud_xp',
    'hud_xp_text',
    'hud_level_kreis',
    'hud_geld',
    'hud_geld_text',
    'welt_zurueck_button',
    'charakter_ankleiden_button',
    'eltern_knopf',
  ];

  /// Rechtecke aller sichtbaren Texte der Feier (Titel, Text, „Weiter!“).
  List<Rect> texteDerFeier(WidgetTester tester) => [
    for (final element in find
        .descendant(of: feierFinder, matching: find.byType(RichText))
        .evaluate())
      tester.getRect(find.byElementPredicate((e) => identical(e, element))),
  ];

  /// Die Rakete überdeckt weder ein Kopfzeilen-Element noch einen Text der
  /// Feier (Rechteck-Vergleich; reine Randberührung gilt nicht als Überlappung).
  void pruefeRaketeFrei(WidgetTester tester, String wo) {
    final raketenRect = tester.getRect(raketenFinder);
    for (final schluessel in kopfzeilenKeys) {
      expect(
        find.byKey(Key(schluessel)),
        findsOneWidget,
        reason: '$wo: Kopfzeilen-Element $schluessel steht im Baum.',
      );
      final rect = tester.getRect(find.byKey(Key(schluessel)));
      expect(
        raketenRect.overlaps(rect),
        isFalse,
        reason: '$wo: Die Rakete ($raketenRect) überdeckt das Kopfzeilen-'
            'Element $schluessel ($rect).',
      );
    }
    final texte = texteDerFeier(tester);
    expect(
      texte,
      isNotEmpty,
      reason: '$wo: In der Feier stehen Texte (Titel, Text, Knopf) – sonst '
          'prüft die Überlappung nichts.',
    );
    for (final rect in texte) {
      expect(
        raketenRect.overlaps(rect),
        isFalse,
        reason: '$wo: Die Rakete ($raketenRect) überdeckt den Text $rect.',
      );
    }
  }

  /// Stellen außerhalb der Karte, an denen der Screen dahinter durch den
  /// Abdunkler hindurch sichtbar ist: die vier Ecken jeder Ortskachel sowie
  /// links und rechts oben und in Bildmitte (je 24 dp eingezogen) – ohne die
  /// Stellen, die auf der Karte liegen.
  List<Offset> stellenAusserhalbDerKarte(WidgetTester tester, Rect karteRect) {
    final logisch = tester.view.physicalSize / tester.view.devicePixelRatio;
    final stellen = <Offset>[
      Offset(24, 24),
      Offset(logisch.width - 24, 24),
      Offset(24, logisch.height / 2),
      Offset(logisch.width - 24, logisch.height / 2),
    ];
    for (final ort in placeRegistry.places) {
      final kachel = tester.getRect(find.byKey(Key('ort_karte_${ort.id}')));
      for (final x in [kachel.left + 24, kachel.right - 24]) {
        for (final y in [kachel.top + 24, kachel.bottom - 24]) {
          stellen.add(Offset(x, y));
        }
      }
    }
    return stellen.where((p) => !karteRect.inflate(8).contains(p)).toList();
  }

  group('AP4 – Level-Feier in der echten App (Akzeptanzkriterien 6 und 7)', () {
    for (final groesse in pruefgroessen) {
      testWidgets(
        'AK6/AK7 Level-Feier — ${groesse.name}: App öffnen mit fälligem Aufstieg → Rakete sitzt als Halbbadge auf der Kartenoberkante und überdeckt während der ganzen Feier weder Kopfzeile noch Texte, die Karte bleibt still → Abdunkler bleibt → Weiter! → Level 2 im HUD, nach Neustart keine zweite Feier',
        (tester) async {
          alsAufloesung(tester, groesse.groesse);
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          await feierOeffnen(tester);
          // Layout-Fehler des Aufbaus melden und den Wächter beenden, bevor
          // die Prüfungen beginnen: Solange er `FlutterError.onError` ersetzt,
          // kann der Test-Rahmen einen scheiternden `expect` nicht melden und
          // wartet bis zum Timeout (assert in binding.dart, handleUncaughtError).
          // Danach meldet der Rahmen Layout-Fehler selbst.
          waechter.pruefen();

          final bildschirm = Offset.zero & groesse.groesse;
          final wo = 'Level-Feier ${groesse.name}';

          // Die Feier zeigt Titel, Text, Sterne und „Weiter!“.
          expect(
            find.text('Level 2!'),
            findsOneWidget,
            reason: '120 XP: Die Feier feiert Level 2.',
          );
          expect(
            find.text('Du bist größer geworden!'),
            findsOneWidget,
            reason: 'Der Text der Feier steht in der Karte.',
          );
          expect(
            weiterFinder,
            findsOneWidget,
            reason: '„Weiter!“ schließt die Feier.',
          );
          expect(
            find.descendant(of: feierFinder, matching: find.byType(DialogKarte)),
            findsOneWidget,
            reason:
                'Die Feier-Karte der echten App ist die DialogKarte – '
                'derselbe Baustein wie im Deckungs-Nachweis unten.',
          );

          final kartenRect = tester.getRect(kartenFinder);
          final kosmoRect = tester.getRect(find.byKey(const Key('levelup_kosmo')));
          expect(
            kosmoRect.overlaps(kartenRect),
            isFalse,
            reason: 'Kosmo steht über der Karte, nicht auf ihr.',
          );
          final texteInKarte = [
            for (final element in find
                .descendant(of: kartenFinder, matching: find.byType(RichText))
                .evaluate())
              tester.getRect(find.byElementPredicate((e) => identical(e, element))),
          ];
          expect(
            texteInKarte,
            isNotEmpty,
            reason: 'In der Karte stehen Texte (Titel, Text, Knopf).',
          );
          for (final rect in texteInKarte) {
            expect(
              kartenRect.contains(rect.topLeft) &&
                  kartenRect.contains(rect.bottomRight),
              isTrue,
              reason: 'Der Text $rect liegt vollständig in der Karte.',
            );
          }

          // --- Anfang: Die Rakete sitzt an der Kartenoberkante (Halbbadge,
          // Issue „Rakete verdeckt Kopfzeile“), die Start-Animation läuft.
          final anfang = await bilddaten(tester, feierFinder);
          final anfangsRect = tester.getRect(raketenFinder);
          expect(
            tester.getRect(raketenFinder),
            anfangsRect,
            reason: 'Die Aufnahme lässt die Animation nicht weiterlaufen.',
          );
          expect(
            anfangsRect.overlaps(bildschirm),
            isTrue,
            reason:
                'Zu Beginn der Feier ist die Rakete im Bild ($anfangsRect) – '
                'die Feier zeigt eine Rakete.',
          );
          expect(
            anfangsRect.overlaps(kartenRect),
            isTrue,
            reason:
                'Am Anfang sitzt die Rakete am oberen Rand der Karte '
                '($anfangsRect, Karte $kartenRect) – sie ragt über die '
                'Kartenoberkante, statt unter der Karte zu starten.',
          );
          expect(
            tester.hasRunningAnimations,
            isTrue,
            reason: 'Die Start-Animation der Rakete läuft noch.',
          );
          pruefeRaketeFrei(tester, '$wo, Anfang');

          // --- Flug: Schritt für Schritt ansehen. In jedem Moment überdeckt
          // die Rakete weder Kopfzeilen-Element noch Text, die Karte steht
          // still, „Weiter!“ ist treffbar.
          var schritte = 0;
          while (tester.hasRunningAnimations && schritte < 300) {
            await tester.pump(const Duration(milliseconds: 40));
            schritte++;
            pruefeRaketeFrei(tester, '$wo, Schritt $schritte');
            expect(
              weiterFinder.hitTestable(),
              findsOneWidget,
              reason:
                  '„Weiter!“ ist mitten in der Feier treffbar ($wo, Schritt '
                  '$schritte) – die Rakete verdeckt den Knopf nicht.',
            );
            expect(
              tester.getRect(kartenFinder),
              kartenRect,
              reason: 'Die Karte steht während der Animation still '
                  '($wo, Schritt $schritte).',
            );
            if (schritte == 1 && identical(groesse, pruefgroessen.first)) {
              // Bildschirmfoto (kein Kriterium): die Rakete zu Beginn der
              // Animation, noch unter ihrem Anker.
              await expectLater(
                find.byType(MuenzRaketeApp),
                matchesGoldenFile(
                  '../../build/abnahme-bilder/ap4-level-feier-mitten-${groesse.name}.png',
                ),
              );
            }
          }
          expect(
            schritte,
            greaterThan(0),
            reason: '$wo: Die Start-Animation war beim Öffnen noch nicht '
                'vorbei – sie wurde Schritt für Schritt angesehen.',
          );
          expect(
            tester.hasRunningAnimations,
            isFalse,
            reason: 'Die Animation ist endlich – geprüft wird der Endzustand.',
          );

          // --- Ende der Animation.
          final endeRect = tester.getRect(raketenFinder);
          final ende = await bilddaten(tester, feierFinder);
          expect(
            tester.getRect(raketenFinder),
            endeRect,
            reason: 'Die Aufnahme lässt die Animation nicht weiterlaufen.',
          );
          expect(
            endeRect.overlaps(bildschirm),
            isTrue,
            reason:
                'Am Ende sitzt die Rakete auf der Kartenoberkante und bleibt '
                'im Bild ($endeRect) – so will es der Issue „Rakete verdeckt '
                'Kopfzeile“: nicht mehr aus dem Bild hinaus.',
          );
          expect(
            endeRect.overlaps(kartenRect),
            isTrue,
            reason:
                'Am Ende sitzt die Rakete am oberen Rand der Karte ($endeRect, '
                'Karte $kartenRect).',
          );
          pruefeRaketeFrei(tester, '$wo, Ende');

          // --- Karte und Texte stehen still: Unterhalb der Rakete ist die
          // Karte zwischen Anfang und Ende pixelgleich (die Rakete hat diesen
          // Teil nie berührt); die Texte stehen an derselben Stelle.
          for (final rect in texteInKarte) {
            expect(
              endeRect.overlaps(rect),
              isFalse,
              reason: 'Am Ende überdeckt die Rakete den Text $rect nicht.',
            );
          }
          final unterDerRakete = Rect.fromLTRB(
            kartenRect.left + kartenRand,
            anfangsRect.bottom + 1,
            kartenRect.right - kartenRand,
            kartenRect.bottom - kartenRand,
          );
          final kartenPunkte = raster(unterDerRakete, rand: 0, schritt: 2).toList();
          expect(kartenPunkte, isNotEmpty);
          final unruhig = kartenPunkte
              .where((p) => anfang.an(p) != ende.an(p))
              .toList();
          expect(
            unruhig,
            isEmpty,
            reason:
                '$wo: Die Karte ist unterhalb der Rakete zwischen Anfang und '
                'Ende nicht pixelgleich (${unruhig.length} Pixel, erste '
                'Stelle: ${unruhig.isEmpty ? '-' : unruhig.first}) – die '
                'Animation bewegt die Karte oder ihre Texte.',
          );
          // Die Probe ist empfindlich: Die Rakete selbst hat sich zwischen
          // Anfang und Ende verschoben – in ihrem End-Rechteck ändert sich
          // das Bild.
          final raketenPunkte = raster(endeRect.deflate(4), rand: 0, schritt: 2).toList();
          final bewegt = raketenPunkte
              .where((p) => anfang.an(p) != ende.an(p))
              .toList();
          expect(
            bewegt,
            isNotEmpty,
            reason:
                '$wo: Die Rakete hat sich zwischen Anfang und Ende bewegt – '
                'in ihrem Bereich muss sich das Bild ändern, sonst wäre die '
                'Probe blind (${bewegt.length} von ${raketenPunkte.length} '
                'Stellen).',
          );

          await fotografieren(tester, 'ap4-level-feier-${groesse.name}');

          // --- Abdunkler bleibt, „Weiter!“ schließt die Feier.
          final stellen = stellenAusserhalbDerKarte(tester, kartenRect);
          expect(
            stellen.length,
            greaterThanOrEqualTo(6),
            reason: 'Genug Stellen außerhalb der Karte für den Abdunkler-'
                'Vergleich (${stellen.length}).',
          );
          await tester.tap(weiterFinder);
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            feierFinder,
            findsNothing,
            reason: 'Nach „Weiter!“ ist die Feier vorbei.',
          );
          final welt = await bilddaten(tester, find.byKey(const Key('hud')));
          for (final p in stellen) {
            expect(
              ende.an(p) == welt.an(p),
              isFalse,
              reason:
                  'Mit Feier und ohne Feier sieht die Stelle $p gleich aus – '
                  'dann gäbe es keinen Abdunkler (${ende.an(p)} vs. '
                  '${welt.an(p)}).',
            );
            expect(
              ende.an(p).r + ende.an(p).g + ende.an(p).b <
                  welt.an(p).r + welt.an(p).g + welt.an(p).b,
              isTrue,
              reason:
                  'Mit Feier muss die Stelle $p dunkler sein als ohne '
                  '(${ende.an(p)} vs. ${welt.an(p)}) – der Abdunkler geblieben.',
            );
          }
          expect(
            find.text('Level 2'),
            findsOneWidget,
            reason: 'Nach der Feier zeigt das HUD das neue Level.',
          );
          expect(
            find.text('20/100 XP'),
            findsOneWidget,
            reason: '120 XP: 20 XP sind schon ins neue Level geflossen.',
          );
          expect(
            find.byKey(const Key('ort_karte_geldstadt')).hitTestable(),
            findsOneWidget,
            reason: 'Die Spielwelt ist wieder bedienbar.',
          );
          final stand = await GameState.laden(
            tester.widget<MuenzRaketeApp>(find.byType(MuenzRaketeApp)).persistenz,
          );
          expect(
            stand.levelAufstiegAusstehend,
            isFalse,
            reason: 'Die bestätigte Feier ist im Spielstand gesichert.',
          );

          // Neustart der App: Die Feier kommt nicht wieder.
          await tester.pumpWidget(
            MuenzRaketeApp(
              sitzung: 1,
              sound: FakeSoundService(),
              sprache: FakeSpeechService(),
              persistenz: tester
                  .widget<MuenzRaketeApp>(find.byType(MuenzRaketeApp))
                  .persistenz,
            ),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            feierFinder,
            findsNothing,
            reason: 'Nach dem Neustart feiert die App den Aufstieg nicht '
                'noch einmal.',
          );
          expect(
            find.text('Level 2'),
            findsOneWidget,
            reason: 'Das HUD zeigt nach dem Neustart weiter Level 2.',
          );
        },
        timeout: const Timeout(Duration(minutes: 2)),
      );
    }

    testWidgets(
      'AK6 Tippt das Kind mitten im Flug auf Weiter!, verschwindet die Feier und die Spielwelt ist wieder bedienbar',
      (tester) async {
        alsAufloesung(tester, pruefgroessen.first.groesse);
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        await feierOeffnen(tester);
        waechter.pruefen();

        // Mitten in der Feier: Die Start-Animation der Rakete läuft noch
        // (die Rakete sitzt als Halbbadge auf der Kartenoberkante und gleitet
        // zu ihrem Anker – es gibt keinen Moment „hinter der Karte“ mehr).
        expect(
          tester.getRect(raketenFinder).overlaps(tester.getRect(kartenFinder)),
          isTrue,
          reason: 'Die Rakete sitzt auf der Kartenoberkante.',
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          tester.hasRunningAnimations,
          isTrue,
          reason: 'Mitten in der Feier läuft die Animation noch.',
        );
        pruefeRaketeFrei(tester, 'Level-Feier mitten in der Animation');
        await tester.tap(weiterFinder);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          feierFinder,
          findsNothing,
          reason: '„Weiter!“ beendet die Feier auch mitten in der Animation.',
        );
        expect(
          tester.takeException(),
          isNull,
          reason: 'Das Ende des Flugs mitten in der Feier wirft keinen Fehler.',
        );
        await tester.tap(find.byKey(const Key('ort_karte_geldstadt')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ort_screen_geldstadt')),
          findsOneWidget,
          reason: 'Nach der Feier öffnet ein Tap den Ort – die Welt ist frei.',
        );
      },
    );
  });

  group('AP4 – Deckung der Feier-Karte (Akzeptanzkriterium 7)', () {
    for (final groesse in pruefgroessen) {
      testWidgets(
        'AK7 Feier-Karte deckt ab — ${groesse.name}: Über grünem und rotem Screen zeigt die Karte pixelgleich dasselbe Bild; der alte Aufbau ließ den Screen durch',
        (tester) async {
          alsAufloesung(tester, groesse.groesse);
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);

          /// Der Screen hinter der Feier: eine grelle Fläche mit Text.
          Widget screen(Color hintergrund) => ColoredBox(
            color: hintergrund,
            child: const Center(
              child: Text(
                'SCHUBLADE 5 €',
                style: TextStyle(fontSize: 80, color: Color(0xFFFFFFFF)),
              ),
            ),
          );

          /// Feier über dem Screen; mit [alteKarte] stattdessen der Abdunkler
          /// mit einer Karte im alten Aufbau (Deckfarbe und Glas-Verlauf in
          /// einer Fläche – Issue-Punkt 4) als Gegenprobe.
          Widget baum(Color hintergrund, {bool alteKarte = false}) {
            if (alteKarte) {
              return MaterialApp(
                home: ScreenScaffold(
                  body: screen(hintergrund),
                  overlay: Positioned.fill(
                    key: const Key('alte_feier'),
                    child: ColoredBox(
                      color: AppColors.scrim,
                      child: Center(
                        child: SizedBox(
                          key: const Key('alte_karte'),
                          width: 600,
                          height: 160,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: AppColors.hintergrund,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  AppColors.weltraumLicht.withValues(alpha: 0.55),
                                  AppColors.hintergrund,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }
            return MaterialApp(
              home: ScreenScaffold(
                body: screen(hintergrund),
                overlay: LevelUpFeier(level: 2, beimWeiter: () {}),
              ),
            );
          }

          Future<({Bild bild, Rect karte})> aufnehmen(
            Color hintergrund, {
            bool alteKarte = false,
          }) async {
            await tester.pumpWidget(baum(hintergrund, alteKarte: alteKarte));
            await tester.pumpAndSettle(const Duration(milliseconds: 400));
            await bilderAufloesen(tester);
            final bild = await bilddaten(
              tester,
              find.byKey(alteKarte ? const Key('alte_feier') : feier),
            );
            return (
              bild: bild,
              karte: tester.getRect(
                find.byKey(alteKarte ? const Key('alte_karte') : karte),
              ),
            );
          }

          final gruen = await aufnehmen(const Color(0xFF00FF00));
          final rot = await aufnehmen(const Color(0xFFFF0000));
          // Gegenprobe: der alte Aufbau (Farbe und Verlauf in einer Fläche).
          final altGruen = await aufnehmen(const Color(0xFF00FF00), alteKarte: true);
          final altRot = await aufnehmen(const Color(0xFFFF0000), alteKarte: true);
          // Alle Bäume sind gebaut: Layout-Fehler melden und den Wächter beenden,
          // bevor die Prüfungen beginnen (sonst wartet ein scheiterndes expect
          // bis zum Timeout, siehe Feier-Test).
          waechter.pruefen();

          // Die Probe ist empfindlich: Außerhalb der Karte scheint der Screen
          // durch den Abdunkler (grün vs. rot).
          final logisch = groesse.groesse;
          final aussen = <Offset>[
            const Offset(20, 20),
            Offset(logisch.width - 20, 20),
            Offset(20, logisch.height - 20),
            Offset(logisch.width - 20, logisch.height - 20),
          ];
          for (final p in aussen) {
            expect(
              gruen.bild.an(p),
              isNot(rot.bild.an(p)),
              reason:
                  'Außerhalb der Karte muss der Screen durch den Abdunkler '
                  'sichtbar sein – sonst misst die Probe nichts ($p).',
            );
          }

          // Die Karte: kein Pixel hängt vom Screen dahinter ab.
          final punkte = raster(
            gruen.karte,
            rand: kartenRand,
            schritt: 3,
          ).toList();
          expect(punkte, isNotEmpty);
          final durchscheinend = punkte
              .where((p) => gruen.bild.an(p) != rot.bild.an(p))
              .toList();
          expect(
            durchscheinend,
            isEmpty,
            reason:
                '${durchscheinend.length} von ${punkte.length} Pixeln der '
                'Karte ändern sich mit dem Screen dahinter – die Karte deckt '
                'nicht ab (erste Stelle: '
                '${durchscheinend.isEmpty ? '-' : durchscheinend.first}).',
          );

          // Gegenprobe: Der alte Aufbau ließ den Screen durch die Karte.
          var altVerschieden = 0;
          for (final p in raster(altGruen.karte, rand: 6, schritt: 6)) {
            if (altGruen.bild.an(p) != altRot.bild.an(p)) altVerschieden++;
          }
          expect(
            altVerschieden,
            greaterThan(0),
            reason:
                'Der alte Aufbau (Farbe und Verlauf in einer Fläche) ist '
                'durchscheinend – so entstand das Issue; die Probe muss das '
                'sehen.',
          );
        },
      );
    }

    testWidgets(
      'AK6 Gegenprobe: Eine Rakete, die über der Karte liegt, ist in den Karten-Pixeln zu sehen – die Probe des Feier-Tests ist nicht blind',
      (tester) async {
        alsAufloesung(tester, pruefgroessen.first.groesse);
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);

        /// Abdunkler mit Karte in der Mitte – mit [raketeDarueber] eine Rakete
        /// im Stapel *über* der Karte (so würde eine verdeckende Rakete aussehen).
        Future<({Bild bild, Rect karte})> aufnehmen({
          bool raketeDarueber = false,
        }) async {
          await tester.pumpWidget(
            MaterialApp(
              home: ScreenScaffold(
                body: const ColoredBox(
                  color: AppColors.hintergrund,
                  child: Center(child: Text('20/100 XP')),
                ),
                overlay: Positioned.fill(
                  key: feier,
                  child: ColoredBox(
                    color: AppColors.scrim,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          key: karte,
                          width: 600,
                          height: 300,
                          child: DialogKarte(
                            child: const Center(child: Text('Level 2!')),
                          ),
                        ),
                        if (raketeDarueber)
                          const Rakete(key: rakete, size: 170, grad: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await bilderAufloesen(tester);
          return (
            bild: await bilddaten(tester, feierFinder),
            karte: tester.getRect(kartenFinder),
          );
        }

        final ohne = await aufnehmen();
        final mit = await aufnehmen(raketeDarueber: true);
        waechter.pruefen();
        expect(
          mit.karte,
          ohne.karte,
          reason: 'Die Karte liegt in beiden Aufnahmen an derselben Stelle.',
        );
        final punkte = raster(ohne.karte, rand: kartenRand, schritt: 2).toList();
        final verschieden = punkte
            .where((p) => ohne.bild.an(p) != mit.bild.an(p))
            .toList();
        expect(
          verschieden,
          isNotEmpty,
          reason:
              'Eine Rakete über der Karte muss in den Karten-Pixeln zu sehen '
              'sein (${verschieden.length} von ${punkte.length}) – sonst '
              'würde die Probe im Feier-Test eine verdeckende Rakete '
              'übersehen.',
        );
      },
    );
  });
}
