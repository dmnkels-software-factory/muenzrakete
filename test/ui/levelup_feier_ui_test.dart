import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/dialog_karte.dart';
import 'package:muenzrakete/ui/widgets/feier_layout.dart';
import 'package:muenzrakete/ui/widgets/rocket.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

import '../helfer/bekannte_befunde.dart';
import '../helfer/bild_pixels.dart';
import '../helfer/layout_check.dart'
    show
        setzePruefViewport,
        tabletHochGross,
        tabletHochKlein,
        tabletQuerKleinMitInsets;
import '../helfer/pruefgroessen.dart';
import '../helfer/screen_pruefer.dart';
import '../helfer/spielstand_0_2_0.dart';
import 'helpers/spiel_oeffnen.dart';
import 'helpers/ui_checks.dart';

/// Level-Feier in der echten Spielwelt (Issue „Level-Aufstieg-Feier im
/// Querformat: Rakete verdeckt Kopfzeile“, AP1, Akzeptanzkriterien 1, 2, 3
/// und 5): Das ruhige Bild – Kopfzeile frei, Rakete als Halbbadge auf der
/// Karte, Karte vertikal mittig, „Weiter!“ im Bild, Bedienung unverändert.
///
/// Die Feier wird über den echten Ablauf geöffnet (App startet mit fälligem,
/// noch ungefeiertem Level-Aufstieg direkt in der Spielwelt mit der Feier als
/// modalem Overlay) – nach Ende der Animation, in den Querformat-Größen
/// 1280×800, 1920×1200 und 2576×1189 dp (die App läuft fest im Querformat,
/// Issue „Spielstand sicher speichern, …“, AP7) und zum Schutz des
/// Hochformats in 800×1280 und 1200×1920 dp mit Systemleisten.
///
/// Alle Prüfungen sind rechteckbasiert (`getRect`, inklusive
/// Transformationen):
///
/// - Kopfzeile (Sterne, Level, XP, Münzen) und „Weiter!“ liegen vollständig
///   im Bild (Kriterium 1).
/// - Die 110-dp-Rakete sitzt als Halbbadge auf der Kartenoberkante und
///   schneidet kein Kopfzeilen-Element, keinen Text und kein Symbol der Feier
///   (Kriterium 2); Kosmo sitzt mit 12 dp Luft über ihr.
/// - Die Karte steht in der Fläche zwischen Kopfzeile und unterem Rand
///   vertikal mittig (Kriterium 1).
/// - Der Screen-Prüfer meldet für die Feier keinen Befund; „Weiter!“ bleibt
///   bedienbar (≥ 56 dp, unverdeckt), die Spielwelt gesperrt (Kriterium 3).
///
/// Dazu ein Pixel-Nachweis über der echten Spielwelt: Karte und Texte stehen
/// während der Start-Animation still (pixelgleich am Anfang und am Ende),
/// während die Rakete sich im Korridor bewegt – die Probe ist empfindlich.
void main() {
  const rakete = Key('levelup_rakete');
  const karte = Key('levelup_karte');
  const kosmo = Key('levelup_kosmo');
  const weiter = Key('levelup_weiter');
  final feier = find.byKey(const Key('levelup_feier'));

  /// Kopfzeilen-Elemente der Spielwelt unter der Feier: Sterne, Level, XP,
  /// Münzen samt Zahl – alles, was die Rakete nicht verdecken darf.
  const kopfzeile = [
    Key('hud'),
    Key('hud_sterne'),
    Key('hud_sterne_zahl'),
    Key('hud_xp'),
    Key('hud_xp_text'),
    Key('hud_level_kreis'),
    Key('hud_geld'),
    Key('hud_geld_text'),
  ];

  /// Rechtecke aller sichtbaren Texte und Symbole *der Feier* (die Spielwelt
  /// dahinter liegt unter dem Abdunkler; ihre Texte zählt die Spezifikation
  /// nicht: „alle sichtbaren Text-Widgets der Feier“).
  List<Rect> texteUndSymbole(WidgetTester tester) => [
    for (final element in find
        .descendant(of: find.byKey(const Key('levelup_feier')), matching: find.byType(RichText))
        .evaluate())
      tester.getRect(find.byElementPredicate((e) => identical(e, element))),
    for (final element in find
        .descendant(of: find.byKey(const Key('levelup_feier')), matching: find.byType(SymbolBild))
        .evaluate())
      tester.getRect(find.byElementPredicate((e) => identical(e, element))),
  ];

  /// Unterkante der Kopfzeile der Spielwelt (Reihe plus 8 dp Padding darunter).
  double kopfzeileUnten(WidgetTester tester) {
    final reihe = [
      for (final key in const [
        Key('welt_zurueck_button'),
        Key('hud'),
        Key('charakter_ankleiden_button'),
        Key('eltern_knopf'),
      ])
        tester.getRect(find.byKey(key)),
    ];
    final unten = reihe.map((r) => r.bottom).reduce((a, b) => a > b ? a : b);
    return unten + AppSpacing.s8;
  }

  /// Prüft das ruhige Bild nach Ende der Animation in der eingestellten
  /// Größe: [bildUnten] ist der untere Safe-Area-Rand (dp).
  void pruefeRuhigesBild(WidgetTester tester, {required Size bild, required double bildUnten, required String wo}) {
    expect(
      tester.hasRunningAnimations,
      isFalse,
      reason: '$wo: Die Animation ist endlich – geprüft wird der Endzustand.',
    );

    // Kriterium 1: Kopfzeile vollständig im Bild.
    for (final key in kopfzeile) {
      final rect = tester.getRect(find.byKey(key));
      expect(
        rect.left >= 0 && rect.top >= 0 && rect.right <= bild.width && rect.bottom <= bild.height,
        isTrue,
        reason: '$wo: Kopfzeilen-Element $key liegt vollständig im Bild ($rect).',
      );
    }

    final bildschirm = Offset.zero & bild;
    final kartenRect = tester.getRect(find.byKey(karte));
    final raketenRect = tester.getRect(find.byKey(rakete));
    final kosmoRect = tester.getRect(find.byKey(kosmo));
    final weiterRect = tester.getRect(find.byKey(weiter));
    final kopfUnten = kopfzeileUnten(tester);

    // Kriterium 1: Rakete 110 dp als Halbbadge auf der Kartenoberkante.
    expect(
      raketenRect.size,
      const Size.square(FeierLayout.raketeGroesse),
      reason: '$wo: Die Rakete ist 110 dp klein (vorher 170 dp).',
    );
    expect(
      raketenRect.top,
      closeTo(kartenRect.top - FeierLayout.raketeUeberstand, 0.5),
      reason: '$wo: Die halbe Rakete ragt über die Kartenoberkante ($raketenRect, Karte $kartenRect).',
    );
    expect(
      raketenRect.center.dx,
      closeTo(kartenRect.center.dx, 0.5),
      reason: '$wo: Die Rakete sitzt mittig auf der Kartenoberkante.',
    );
    expect(
      raketenRect.top,
      greaterThanOrEqualTo(kopfUnten + FeierLayout.minAbstandKopfzeile),
      reason: '$wo: Die Rakete hält 12 dp Luft zur Unterkante der Kopfzeile '
          '($kopfUnten) – sie sitzt nicht über der Kopfzeile.',
    );

    // Kriterium 2: Die Rakete schneidet kein Kopfzeilen-Element, keinen Text
    // und kein Symbol.
    for (final key in kopfzeile) {
      final rect = tester.getRect(find.byKey(key));
      expect(
        raketenRect.overlaps(rect),
        isFalse,
        reason: '$wo: Die Rakete ($raketenRect) überdeckt das Kopfzeilen-Element $key ($rect).',
      );
    }
    for (final rect in texteUndSymbole(tester)) {
      expect(
        raketenRect.overlaps(rect),
        isFalse,
        reason: '$wo: Die Rakete ($raketenRect) überdeckt Text oder Symbol $rect.',
      );
    }

    // Kosmo über der Rakete (12 dp Luft), nicht auf Karte oder Rakete.
    expect(
      raketenRect.top - kosmoRect.bottom,
      closeTo(FeierLayout.kosmoAbstand, 0.5),
      reason: '$wo: Kosmo sitzt mit 12 dp Luft über der Rakete.',
    );
    expect(
      kosmoRect.overlaps(kartenRect) || kosmoRect.overlaps(raketenRect),
      isFalse,
      reason: '$wo: Kosmo überlappt weder Karte noch Rakete.',
    );
    expect(
      kosmoRect.top,
      greaterThanOrEqualTo(kopfUnten + FeierLayout.minAbstandKopfzeile),
      reason: '$wo: Kosmo hält 12 dp Luft zur echten Kopfzeile ($kopfUnten) – '
          'die Spielwelt muss der Feier die richtige Kopfhöhe nennen.',
    );

    // Kriterium 1: Karte in der Fläche zwischen Kopfzeile und unterem Rand
    // vertikal mittig (die Klemmregel darf auf den Zielgrößen höchstens wenige
    // dp versetzen), „Weiter!“ vollständig im Bild und in der Karte.
    final kartenMitte = (kartenRect.top + kartenRect.bottom) / 2;
    expect(
      kartenMitte,
      closeTo((kopfUnten + bildUnten) / 2, 3.0),
      reason: '$wo: Die Karte steht vertikal mittig zwischen Kopfzeile '
          '($kopfUnten) und unterem Rand ($bildUnten): Kartenmitte '
          '${kartenMitte.toStringAsFixed(1)}.',
    );
    expect(
      kartenRect.bottom + FeierLayout.minAbstandUnten,
      lessThanOrEqualTo(bildUnten + 0.5),
      reason: '$wo: Die Karte ($kartenRect) endet 12 dp über dem unteren Rand.',
    );
    expect(
      bildschirm.contains(weiterRect.topLeft) && bildschirm.contains(weiterRect.bottomRight),
      isTrue,
      reason: '$wo: Der „Weiter!“-Knopf ($weiterRect) liegt vollständig im Bild.',
    );
    expect(
      kartenRect.contains(weiterRect.topLeft) && kartenRect.contains(weiterRect.bottomRight),
      isTrue,
      reason: '$wo: Der „Weiter!“-Knopf liegt innerhalb der Karte.',
    );
    expect(
      kartenRect.width,
      lessThanOrEqualTo(FeierLayout.kartenMaxBreite + 0.5),
      reason: '$wo: Die Karte ist höchstens ${FeierLayout.kartenMaxBreite} dp breit (${kartenRect.width.toStringAsFixed(1)}).',
    );

    // Texte und Aufbau unverändert.
    expect(
      find.descendant(of: feier, matching: find.byType(DialogKarte)),
      findsOneWidget,
      reason: 'Die Feier-Karte ist eine DialogKarte (deckende Unterlage).',
    );
    expect(find.text('Level 2!'), findsOneWidget, reason: 'Die Feier zeigt den Titel (120 XP → Level 2).');
    expect(find.text('Du bist größer geworden!'), findsOneWidget, reason: 'Texte unverändert.');
    expect(find.text('Weiter!'), findsOneWidget, reason: 'Der Knopf heißt weiter „Weiter!“.');
  }

  group('AP1 – Level-Feier im Querformat: Kopfzeile frei, Rakete auf der Karte, Karte mittig', () {
    for (final groesse in [querKlein, querGross, phoneQuerGross]) {
      testWidgets(
        'AK1/AK2/AK3 Level-Feier — ${groesse.name}: Kopfzeile sichtbar, Rakete '
        'überdeckt nichts, Karte mittig, „Weiter!“ im Bild, Bedienung unverändert',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          alsAufloesung(tester, groesse.groesse);
          await levelFeierOeffnen(tester);
          waechter.stoppen();

          pruefeRuhigesBild(
            tester,
            bild: groesse.groesse,
            bildUnten: groesse.groesse.height,
            wo: groesse.name,
          );

          final befunde = await pruefeScreen(
            tester,
            screen: 'levelup_feier ${groesse.name}',
            modal: feier,
          );
          final erlaubt = <String>{
            ...?bekannteBefunde['levelup_feier']?.keys,
            ...ausnahmen.keys,
          };
          final unerwartet = befunde.where((b) => !erlaubt.contains(b.schluessel)).toList();
          expect(
            unerwartet,
            isEmpty,
            reason: 'Neuer Befund in der Level-Feier (beheben): ${befundeAlsQuelltext(unerwartet)}',
          );
          expect(
            befunde.where((b) => b.schluessel.contains('levelup_')),
            isEmpty,
            reason: 'Keine Überlappung, kein knapper Abstand der Elemente der Feier: ${befunde.join(', ')}',
          );

          // Bedienbarkeit unverändert: „Weiter!“ ≥ 56 dp, unverdeckt.
          pruefeInteraktiv(
            tester,
            finder: find.byKey(weiter),
            name: 'Feier-Weiter-Button',
            minHoehe: AppTouch.comfort,
          );
          expect(
            find.byKey(const Key('charakter_ankleiden_button')).hitTestable(),
            findsNothing,
            reason: 'Die Spielwelt darunter bleibt gesperrt.',
          );
          waechter.pruefen();
        },
      );
    }

    for (final groesse in [tabletHochKlein, tabletHochGross]) {
      testWidgets(
        'AK5 Level-Feier im Hochformat — ${groesse.name}: Kopfzeile, Kosmo, Rakete, Karte und „Weiter!“ vollständig im Bild, Rakete überdeckt nichts',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          setzePruefViewport(tester, groesse);
          await levelFeierOeffnen(tester);
          waechter.stoppen();

          pruefeRuhigesBild(
            tester,
            bild: groesse.groesse,
            bildUnten: groesse.groesse.height - groesse.insets.bottom,
            wo: groesse.name,
          );
          // Kopfzeile achtet die Statusleiste.
          expect(
            tester.getRect(find.byKey(const Key('hud'))).top,
            greaterThanOrEqualTo(groesse.insets.top - 0.5),
            reason: '${groesse.name}: Die Kopfzeile beginnt unter der Statusleiste.',
          );
          waechter.pruefen();
        },
      );
    }

    test('Die Befund-Liste führt keinen offenen Eintrag für die Level-Feier', () {
      expect(
        bekannteBefunde['levelup_feier'] ?? const <String, String>{},
        isEmpty,
        reason: 'Die Level-Feier besteht die Kriterien 1 bis 5 ohne Befund.',
      );
    });

    testWidgets(
      'AK2/AK3 Level-Feier über der echten Spielwelt: Während die Rakete zu ihrem Anker gleitet, stehen Karte und Texte still',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, pruefgroessen.first.groesse);

        // App mit fälliger Feier starten, aber die Animation nicht ablaufen lassen.
        final persistenz = InMemoryPersistence();
        final stand = GameState(
          persistenz: persistenz,
          xp: 120,
          levelAufstiegAusstehend: true,
        );
        await stand.charakterErstellen(const Character());
        await stand.alterSetzen(7); // mit Alter: direkter Start (AP2)
        await tester.pumpWidget(
          MuenzRaketeApp(
            sound: FakeSoundService(),
            sprache: FakeSpeechService(),
            persistenz: persistenz,
          ),
        );
        var versuche = 0;
        while (feier.evaluate().isEmpty && versuche < 200) {
          await tester.pump(const Duration(milliseconds: 16));
          versuche++;
        }
        expect(feier, findsOneWidget, reason: 'Die Feier steht über der Spielwelt (Animation noch am Anfang).');
        // Erster Ticker-Schlag (Startzeit, 0 %) – dann zählt jede Pumpe.
        await tester.pump();
        await bilderAufloesen(tester);
        waechter.stoppen();

        final bildschirm = Offset.zero & pruefgroessen.first.groesse;
        final kartenRect = tester.getRect(find.byKey(karte));
        final anfangsRect = tester.getRect(find.byKey(rakete));
        expect(
          anfangsRect.top,
          closeTo(kartenRect.top - FeierLayout.raketeUeberstand + FeierLayout.raketeKorridor, 0.5),
          reason: 'Am Anfang steht die Rakete 10 dp unter ihrem Anker.',
        );
        expect(
          anfangsRect.overlaps(bildschirm),
          isTrue,
          reason: 'Die Rakete ist von Anfang an im Bild – auf der Karte.',
        );
        expect(
          tester.hasRunningAnimations,
          isTrue,
          reason: 'Die Animation läuft noch.',
        );

        // Anfang: Karte und ihre Texte aufnehmen.
        final anfang = await bilddaten(tester, feier);
        final texteInKarte = [
          for (final element in find.descendant(of: find.byKey(karte), matching: find.byType(RichText)).evaluate())
            tester.getRect(find.byElementPredicate((e) => identical(e, element))),
        ];
        expect(texteInKarte, isNotEmpty, reason: 'In der Karte stehen Texte.');
        for (final rect in texteInKarte) {
          expect(
            anfangsRect.overlaps(rect),
            isFalse,
            reason: 'Am Anfang überdeckt die Rakete den Text $rect nicht.',
          );
        }
        // Ende: Animation beendet, Rakete am Anker.
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(tester.hasRunningAnimations, isFalse);
        final endeRect = tester.getRect(find.byKey(rakete));
        final ende = await bilddaten(tester, feier);
        expect(
          endeRect.top,
          closeTo(kartenRect.top - FeierLayout.raketeUeberstand, 0.5),
          reason: 'Am Ende steht die Rakete am Anker (Halbbadge).',
        );
        expect(tester.getRect(find.byKey(karte)), kartenRect, reason: 'Die Karte steht still.');
        for (final rect in texteInKarte) {
          expect(endeRect.overlaps(rect), isFalse, reason: 'Am Ende überdeckt die Rakete den Text $rect nicht.');
        }

        // Karte unterhalb der Rakete (Texte, Sterne, Knopf) ist pixelgleich –
        // die Rakete hat diesen Teil nie berührt; nur sie selbst ist 10 dp
        // höher gezeichnet.
        final textBereich = Rect.fromLTRB(
          kartenRect.left + AppSpacing.s24,
          kartenRect.top + FeierLayout.kartenInnenOben,
          kartenRect.right - AppSpacing.s24,
          kartenRect.bottom - AppSpacing.s8,
        );
        final kartenPunkte = raster(textBereich, rand: 1, schritt: 4).toList();
        expect(kartenPunkte, isNotEmpty, reason: 'Der Text-Bereich der Karte hat Fläche.');
        final unruhig = kartenPunkte.where((p) => anfang.an(p) != ende.an(p)).toList();
        expect(
          unruhig,
          isEmpty,
          reason: 'Die Karte ändert sich zwischen Anfang und Ende unterhalb der Rakete – dann berührte die Rakete sie (${unruhig.length} Pixel, erste Stelle: ${unruhig.isEmpty ? '-' : unruhig.first}).',
        );
        // Die Rakete selbst hat sich bewegt: In ihrem Anker-Bereich ist das
        // Bild am Ende anders (die Spitze ist 10 dp höher gezeichnet).
        final raketenPunkte = raster(endeRect.deflate(4), rand: 1, schritt: 4).toList();
        final bewegt = raketenPunkte.where((p) => anfang.an(p) != ende.an(p)).toList();
        expect(
          bewegt,
          isNotEmpty,
          reason: 'Die Rakete ist zwischen Anfang und Ende 10 dp gewandert – '
              'im Raketen-Bereich muss sich das Bild ändern, sonst bewegt sich '
              'nichts (${bewegt.length} von ${raketenPunkte.length} Stellen).',
        );
        waechter.pruefen();
      },
    );
  });

  // Blocker „Beim Level-Aufstieg liegt ‚Weiter!‘ außerhalb des Bildes“, AP1:
  // Auf Phone-Quer-Bildschirmen (kompaktes Gerüst) passt die Feier komplett
  // ins Bild, zeigt nur eine Rakete und schließt auf einen Tipp überall –
  // die Abnahme liegt in `test/abnahme/feier_level_kompakt_test.dart`, hier
  // die Regressionsprüfung der Entwicklung in der echten App.
  group('AP1 – Level-Feier im kompakten Phone-Querformat: alles im Bild, eine Rakete, Tipp schließt', () {
    const pixel7ProQuer = Pruefgroesse(
      name: 'quer_891x411',
      groesse: Size(891, 411),
      insets: EdgeInsets.only(top: 24, bottom: 24),
    );
    const kleinesPhoneQuer = Pruefgroesse(
      name: 'quer_667x375',
      groesse: Size(667, 375),
      insets: EdgeInsets.only(top: 24, bottom: 24),
    );

    for (final groesse in const [pixel7ProQuer, kleinesPhoneQuer]) {
      testWidgets(
        'AK1/AK2/AK3 Level-Feier kompakt — ${groesse.name}: Karte, Titel, „Weiter!“ '
        'und Rakete liegen vollständig in der Safe Area, kein separates Kosmo-Bild, '
        'ein Tipp neben der Karte schließt die Feier und die Welt ist bedienbar',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          setzePruefViewport(tester, groesse);
          await levelFeierOeffnen(tester);
          waechter.pruefen();
          final wo = 'Level-Feier kompakt ${groesse.name}';
          final safe = groesse.safeArea;

          for (final key in const [
            Key('levelup_karte'),
            Key('levelup_titel'),
            Key('levelup_weiter'),
            Key('levelup_rakete'),
          ]) {
            final rect = tester.getRect(find.byKey(key));
            expect(
              safe.contains(rect.topLeft) && safe.contains(rect.bottomRight),
              isTrue,
              reason: '$wo (AK1): $key liegt vollständig in der Safe Area – $rect in $safe.',
            );
          }
          final textRect = tester.getRect(find.text('Du bist größer geworden!'));
          expect(
            safe.contains(textRect.topLeft) && safe.contains(textRect.bottomRight),
            isTrue,
            reason: '$wo (AK1): „Du bist größer geworden!“ liegt vollständig in der Safe Area – $textRect.',
          );
          expect(
            find.byKey(const Key('levelup_kosmo')),
            findsNothing,
            reason: '$wo (AK2): Das separate Kosmo-Bild (die zweite Rakete) fehlt kompakt.',
          );
          expect(
            find.descendant(
              of: find.byKey(const Key('levelup_feier')),
              matching: find.byType(Rakete),
            ),
            findsOneWidget,
            reason: '$wo (AK2): Genau eine Rakete – die auf der Karte.',
          );
          expect(
            find.byKey(const Key('levelup_weiter')).hitTestable(),
            findsOneWidget,
            reason: '$wo: „Weiter!“ ist treffbar.',
          );

          // AK3: Tipp neben der Karte schließt die Feier; die Welt ist frei.
          final karte = tester.getRect(find.byKey(const Key('levelup_karte')));
          await tester.tapAt(Offset(karte.left / 2, karte.center.dy));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            find.byKey(const Key('levelup_feier')),
            findsNothing,
            reason: '$wo (AK3): Ein Tipp irgendwo auf der Feier schließt sie.',
          );
          expect(
            find.text('Level 2'),
            findsOneWidget,
            reason: '$wo: Nach der Feier zeigt das HUD das neue Level.',
          );
          expect(
            find.byKey(const Key('ort_karte_geldstadt')).hitTestable(),
            findsOneWidget,
            reason: '$wo: Die Spielwelt ist wieder bedienbar.',
          );
        },
        timeout: const Timeout(Duration(minutes: 2)),
      );
    }
  });

  // Blocker „Beim Level-Aufstieg liegt ‚Weiter!‘ außerhalb des Bildes“, AP2
  // (AK5): Ein vor dem Update gespeicherter Spielstand im Format 0.2.0 mit
  // ausstehendem Aufstieg kommt nach dem Update weiter – in der echten App,
  // vom Dateiinhalt bis zum Weiterspielen. Die Fixtur
  // (`test/helfer/spielstand_0_2_0.dart`) ist der Fall aus dem Issue: 830 XP
  // → „Level 9!“, Alter 6, alle Orte der ersten Welt geschafft, der Aufstieg
  // noch ungefeiert – auf dem Pixel 7 Pro hing das Kind genau hier fest.
  // Das Modell (Lesen, Verbrauchen, Neustart) prüft `kern_modell_test.dart`.
  group('AP2 – Level-Feier mit einem Spielstand im Format 0.2.0: nach dem Update weiterspielen (AK5)', () {
    /// Pixel 7 Pro im Querformat – das Gerät aus dem Issue: 891×411 dp, davon
    /// 24 dp Statusleiste oben und 24 dp Gestenleiste unten.
    const pixel7ProQuer = Pruefgroesse(
      name: 'quer_891x411',
      groesse: Size(891, 411),
      insets: EdgeInsets.only(top: 24, bottom: 24),
    );

    /// Kleinste Tablet-Zielauflösung mit den Systemleisten des Projekts.
    const tablet = tabletQuerKleinMitInsets;

    /// Öffnet die App mit dem Spielstand 0.2.0 aus der „Datei“: Die
    /// In-Memory-Persistenz trägt den dekodierten JSON-Text der Fixtur, die
    /// App lädt ihn wie nach dem Update (kein Schreibvorgang davor) und
    /// startet direkt in der Spielwelt – mit der Feier. Gewartet wird, bis
    /// die Feier steht (Animation beendet, Grafiken aufgelöst).
    Future<InMemoryPersistence> altstandOeffnen(WidgetTester tester) async {
      final persistenz = InMemoryPersistence();
      await persistenz.save(spielstand020());
      await tester.pumpWidget(
        MuenzRaketeApp(
          sound: FakeSoundService(),
          sprache: FakeSpeechService(),
          persistenz: persistenz,
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        feier,
        findsOneWidget,
        reason: 'Der Aufstieg aus dem Stand 0.2.0 wartet im Spielstand – '
            'nach dem Laden erscheint die Feier in der Spielwelt.',
      );
      await bilderAufloesen(tester);
      return persistenz;
    }

    /// AK5 „Die Feier erscheint vollständig“: Karte, Titel, zweite Textzeile,
    /// „Weiter!“ und Rakete liegen vollständig in der Safe Area – und (Tablet)
    /// das Kosmo-Bild ebenso; die Feier feiert den Aufstieg des alten Stands.
    void pruefeFeierVollstaendig(WidgetTester tester, Pruefgroesse groesse) {
      final wo = 'Stand 0.2.0 auf ${groesse.name}';
      final safe = groesse.safeArea;
      final elemente = <String, Rect>{
        'Karte': tester.getRect(find.byKey(karte)),
        'Titel „Level 9!“': tester.getRect(find.byKey(const Key('levelup_titel'))),
        '„Du bist größer geworden!“': tester.getRect(find.text('Du bist größer geworden!')),
        '„Weiter!“': tester.getRect(find.byKey(weiter)),
        'Rakete': tester.getRect(find.byKey(rakete)),
        if (find.byKey(kosmo).evaluate().isNotEmpty)
          'Kosmo': tester.getRect(find.byKey(kosmo)),
      };
      for (final eintrag in elemente.entries) {
        final rect = eintrag.value;
        expect(
          safe.contains(rect.topLeft) && safe.contains(rect.bottomRight),
          isTrue,
          reason: '$wo (AK5): ${eintrag.key} liegt vollständig im Bild – '
              '$rect in $safe.',
        );
      }
      expect(
        find.text('Level 9!'),
        findsOneWidget,
        reason: '$wo (AK5): Die Feier feiert den Aufstieg aus dem alten Stand '
            '– „Level 9!“ wie im Issue.',
      );
      expect(
        find.byKey(weiter).hitTestable(),
        findsOneWidget,
        reason: '$wo (AK5): „Weiter!“ ist treffbar.',
      );
    }

    /// AK5 „beendbar, spielbar, nach Neustart keine Feier“ – nach „Weiter!“
    /// oder dem Tipp: Die Feier ist weg, das HUD zeigt Level 9, der Aufstieg
    /// ist im gespeicherten Stand abgeschlossen (der Rest des Standes
    /// bleibt), nach einem Neustart feiert die App nicht erneut, und das
    /// Spiel läuft weiter: Ort öffnen, Minispiel starten.
    Future<void> pruefeWeiterGespielt(
      WidgetTester tester,
      InMemoryPersistence persistenz,
      String wo,
    ) async {
      expect(feier, findsNothing, reason: '$wo (AK5): Die Feier ist beendet.');
      expect(
        find.text('Level 9'),
        findsOneWidget,
        reason: '$wo (AK5): Das HUD zeigt nach der Feier das neue Level 9.',
      );
      final stand = await GameState.laden(persistenz);
      expect(
        stand.levelAufstiegAusstehend,
        isFalse,
        reason: '$wo (AK5): Der Aufstieg ist im gespeicherten Stand '
            'abgeschlossen – bliebe er true, käme die Feier zurück.',
      );
      expect(stand.level, spielstand020Level, reason: '$wo: Das Level bleibt.');
      expect(stand.xp, spielstand020Xp, reason: '$wo: Der Fortschritt bleibt.');
      expect(stand.sterne, 27, reason: '$wo: Die Sterne bleiben.');
      expect(stand.alter, 6, reason: '$wo: Das Alter bleibt.');

      // Neustart der App (neue Sitzung, Spielstand aus der Persistenz): Die
      // Feier kommt nicht wieder.
      await tester.pumpWidget(
        MuenzRaketeApp(
          sitzung: 1,
          sound: FakeSoundService(),
          sprache: FakeSpeechService(),
          persistenz: persistenz,
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        feier,
        findsNothing,
        reason: '$wo (AK5): Nach dem Neustart feiert die App den Aufstieg '
            'nicht noch einmal – das Kind hängt nicht mehr fest.',
      );
      expect(
        find.text('Level 9'),
        findsOneWidget,
        reason: '$wo (AK5): Das HUD zeigt nach dem Neustart weiter Level 9.',
      );

      // Das Spiel läuft weiter: Ort öffnen, Minispiel starten.
      final ortKarte = find.byKey(const Key('ort_karte_geldstadt'));
      expect(
        ortKarte.hitTestable(),
        findsOneWidget,
        reason: '$wo (AK5): Die Spielwelt ist nach der Feier bedienbar.',
      );
      await tester.tap(ortKarte);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('ort_screen_geldstadt')),
        findsOneWidget,
        reason: '$wo (AK5): Ein Tap öffnet den Ort – das Spiel läuft weiter.',
      );
      await tester.tap(find.byKey(const Key('spiel_karte_geldstadt_sortieren')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('spiel_screen_geldstadt_sortieren')),
        findsOneWidget,
        reason: '$wo (AK5): Das Minispiel startet – das Spiel ist spielbar.',
      );
    }

    for (final groesse in const [pixel7ProQuer, tablet]) {
      testWidgets(
        'AK5 Level-Feier mit Spielstand 0.2.0 — ${groesse.name}: App öffnen → '
        'die Feier erscheint vollständig („Level 9!“) → „Weiter!“ schließt sie, '
        'der Aufstieg ist gespeichert → Neustart ohne Feier → Ort und Minispiel '
        'öffnen',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          setzePruefViewport(tester, groesse);
          final persistenz = await altstandOeffnen(tester);
          waechter.pruefen();

          pruefeFeierVollstaendig(tester, groesse);

          await tester.tap(find.byKey(weiter));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await pruefeWeiterGespielt(tester, persistenz, 'Stand 0.2.0 auf ${groesse.name}');
        },
        timeout: const Timeout(Duration(minutes: 2)),
      );
    }

    testWidgets(
      'AK5 Level-Feier mit Spielstand 0.2.0 — ${pixel7ProQuer.name}, per Tipp: '
      'Ein Tipp neben der Karte beendet die Feier genauso wie „Weiter!“ → '
      'Aufstieg gespeichert → Neustart ohne Feier → Ort und Minispiel öffnen',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        setzePruefViewport(tester, pixel7ProQuer);
        final persistenz = await altstandOeffnen(tester);
        waechter.pruefen();

        pruefeFeierVollstaendig(tester, pixel7ProQuer);

        final karteRect = tester.getRect(find.byKey(karte));
        await tester.tapAt(Offset(karteRect.left / 2, karteRect.center.dy));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await pruefeWeiterGespielt(
          tester,
          persistenz,
          'Stand 0.2.0 auf ${pixel7ProQuer.name}, Tipp',
        );
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );
  });
}
