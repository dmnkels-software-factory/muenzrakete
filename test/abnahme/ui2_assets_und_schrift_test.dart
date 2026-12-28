import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';

import '../helfer/alters_abfrage.dart';
import 'ui_kit.dart';

/// UI-Überholung 2 (Weltraum-Design, Teil 1: Fundament), Kriterium 4: „Die
/// gebündelten Assets und Schriften werden gefunden (kein "Unable to load
/// asset", kein Poppins-Fallback).“
///
/// Geprüft wird wie für ein Kind auf dem Tablet: App öffnen, Charakter
/// gestalten (alle Frisuren, Gesichter, Farben durchprobieren), in der
/// Spielwelt jeden Ort öffnen, jedes Minispiel spielen, einkaufen, zur
/// Belohnung kommen, in der Garderobe Outfits anziehen, Level-Feier feiern.
/// Nach jedem Bildschirm wird geprüft, was das Kind sieht:
///
/// - Jede Grafik auf dem Bildschirm hat wirklich ein geladenes, dekodiertes
///   Bild (`RenderImage.image`) – keine leere Fläche, kein
///   „Unable to load asset“. Die Bilder werden dazu im echten Event-Loop
///   aufgelöst (`pumpeFuerGolden`), ein fehlendes Asset meldet `precacheImage`
///   als Fehler.
/// - Jeder sichtbare Text ist in Poppins gesetzt (die Icons in
///   MaterialIcons); kein Text fällt auf die Systemschrift zurück.
/// - Die Schrift, die die App tatsächlich rendert, ist die gebündelte
///   Poppins-Datei (proportional, nicht die quadratische Ersatzschrift).
void main() {
  // Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
  // Registry): werden immer neu geschrieben und lassen keinen Test scheitern.
  autoUpdateGoldenFiles = true;

  /// Fire HD 10 quer (1920×1200 px, DPR 1,5 → 1280×800 dp) und hochkant
  /// (1200×1920 px → 800×1280 dp).
  void alsFireHd10(WidgetTester tester, {bool hochkant = false}) {
    tester.view.physicalSize =
        hochkant ? const Size(1200, 1920) : const Size(1920, 1200);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> settle(WidgetTester tester) => tester.pumpAndSettle(const Duration(milliseconds: 400));

  Future<void> tippe(WidgetTester tester, String schluessel) async {
    await tester.tap(find.byKey(Key(schluessel)));
    await settle(tester);
  }

  /// Zieht per Drag-and-drop (Finger) [von] auf [zu].
  Future<void> ziehe(WidgetTester tester, String von, String zu) async {
    final start = tester.getCenter(find.byKey(Key(von)));
    final ziel = tester.getCenter(find.byKey(Key(zu)));
    await tester.dragFrom(start, ziel - start);
    await settle(tester);
  }

  Future<void> appStarten(WidgetTester tester, PersistenceService persistenz,
      {int sitzung = 0}) async {
    await tester.pumpWidget(MuenzRaketeApp(
      sound: FakeSoundService(),
      sprache: FakeSpeechService(),
      persistenz: persistenz,
      sitzung: sitzung,
    ));
    await settle(tester);
  }

  /// Alle sichtbaren Texte tragen Poppins (Icons: MaterialIcons) und die
  /// Poppins-Datei ist wirklich geladen (proportional statt quadratisch).
  void pruefePoppins(WidgetTester tester, String bildschirm) {
    final texte = find.byType(RichText).evaluate().toList();
    final fremd = <String>[];
    TextStyle? poppinsStil;
    for (final element in texte) {
      final rich = element.widget as RichText;
      if (rich.text.toPlainText().trim().isEmpty) continue;
      final familien = <String>{};
      TextStyle? stil;
      void sammle(InlineSpan span) {
        if (span.style?.fontFamily != null) {
          familien.add(span.style!.fontFamily!);
          stil ??= span.style;
        }
        if (span is TextSpan) span.children?.forEach(sammle);
      }

      sammle(rich.text);
      if (familien.contains('Poppins')) poppinsStil ??= stil;
      if (familien.isEmpty ||
          familien.any((f) => f != 'Poppins' && f != 'MaterialIcons')) {
        fremd.add('„${rich.text.toPlainText()}“ → $familien');
      }
    }

    expect(
      texte,
      isNotEmpty,
      reason: '$bildschirm: Auf dem Bildschirm steht Text.',
    );
    expect(
      fremd,
      isEmpty,
      reason: '$bildschirm: Dieser Text ist nicht in Poppins gesetzt und '
          'fällt auf die Systemschrift zurück: $fremd.',
    );
    expect(
      poppinsStil,
      isNotNull,
      reason: '$bildschirm: Mindestens ein Text nutzt Poppins.',
    );

    double breite(String text) => (TextPainter(
          text: TextSpan(text: text, style: poppinsStil),
          textDirection: TextDirection.ltr,
        )..layout())
            .width;

    final verhaeltnis = breite('MMMM') / breite('iiii');
    expect(
      verhaeltnis,
      greaterThan(2.0),
      reason: '$bildschirm: Poppins muss als gebündelte Datei geladen sein '
          '(Breitenverhältnis MMMM/iiii = $verhaeltnis); 1,0 hieße Ersatzschrift '
          'statt Poppins.',
    );
  }

  /// Prüft den aktuellen Bildschirm: alle Grafiken geladen, keine Asset-
  /// Fehler, alle Texte in Poppins, kein Overflow/keine Layout-Exception.
  Future<void> pruefeBildschirm(
    WidgetTester tester,
    String bildschirm, {
    String? foto,
    bool texte = true,
  }) async {
    final waechter = LayoutWaechter();
    addTearDown(waechter.stoppen);

    await pumpeFuerGolden(tester);

    final bilder = sichtbareBilder(tester);
    final nichtGeladen = [
      for (final e in bilder)
        if (!bildGeladen(e)) assetPfadVon(e),
    ];
    final assetFehler = waechter.gefunden
        .where((f) => f.contains('nable to load asset'))
        .toList();
    waechter.pruefen();

    expect(
      bilder,
      isNotEmpty,
      reason: '$bildschirm: Das Weltraum-Design zeigt PNG-Grafiken '
          '(Münzen, Scheine, Waren, Charakter-Ebenen, Kosmo, Orte).',
    );
    expect(
      assetFehler,
      isEmpty,
      reason: '$bildschirm: Grafik nicht im Bundle gefunden („Unable to load '
          'asset“): $assetFehler',
    );
    expect(
      nichtGeladen,
      isEmpty,
      reason: '$bildschirm: Diese Grafiken bleiben auf dem Bildschirm leer, '
          'obwohl sie geladen werden sollten: $nichtGeladen.',
    );
    if (texte) pruefePoppins(tester, bildschirm);

    if (foto != null) {
      // Bildschirmfoto für den Owner (kein Prüfkriterium).
      await expectLater(
        find.byType(MuenzRaketeApp),
        matchesGoldenFile('../../build/abnahme-bilder/$foto.png'),
      );
    }
  }

  testWidgets(
    'Kind spielt alle Orte und Minispiele durch: jede Grafik erscheint, kein „Unable to load asset“, jeder Text in Poppins (UI-Überholung 2, Kriterium 4)',
    (tester) async {
      alsFireHd10(tester);
      await appStarten(tester, InMemoryPersistence());
      expect(find.byKey(const Key('charakter_vorschau')), findsOneWidget,
          reason: 'Ohne Spielstand beginnt die App in der Erstellung.');

      // Charakter gestalten: alle Frisuren, Gesichter, Haar- und Anzugfarben
      // durchprobieren – jede Ebene (Haare hinten/vorn, Knöpfe, Körper, Kopf,
      // Gesicht) muss aus dem Bundle kommen. Seit AP6 der UI-Überholung 2
      // (Anforderung 9: Auswahl-Chips statt Pfeil-Karussell) wird jede Option
      // direkt über ihren Chip `frisur_chip_<Option>` / `gesicht_chip_<Option>`
      // gewählt.
      for (var i = 0; i < Frisur.values.length; i++) {
        final f = Frisur.values[i];
        await tippe(tester, 'frisur_chip_${f.name}');
        await pruefeBildschirm(tester, 'Frisur ${f.kurzLabel}', texte: i == 0);
      }
      for (final g in Gesichtsform.values) {
        await tippe(tester, 'gesicht_chip_${g.name}');
        await pruefeBildschirm(tester, 'Gesicht ${g.kurzLabel}', texte: false);
      }
      for (var i = 0; i < 6; i++) {
        await tippe(tester, 'haarfarbe_$i');
        await pruefeBildschirm(tester, 'Haarfarbe $i', texte: false);
      }
      for (var i = 0; i < 6; i++) {
        await tippe(tester, 'anzugfarbe_$i');
        await pruefeBildschirm(tester, 'Anzugfarbe $i', texte: false);
      }
      await pruefeBildschirm(tester, 'Charakter-Erstellung',
          foto: 'u2-charakter-erstellung-quer');

      // Raketen-Button → Altersabfrage (AP2) → Spielwelt.
      await tippe(tester, 'start_button');
      await alterBeantworten(tester, 8);
      expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget,
          reason: 'Nach der Erstellung steht das Kind in der Spielwelt.');
      await pruefeBildschirm(tester, 'Spielwelt', foto: 'u2-spielwelt-quer');

      // Garderobe.
      await tippe(tester, 'charakter_ankleiden_button');
      expect(find.byKey(const Key('ankleide_screen')), findsOneWidget);
      await pruefeBildschirm(tester, 'Garderobe');
      await tippe(tester, 'ankleide_zurueck_button');
      expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);

      // Einkaufsladen: Ort, dann Minispiel mit Waren und Geldstücken.
      await tippe(tester, 'ort_karte_einkaufsladen');
      expect(find.byKey(const Key('ort_screen_einkaufsladen')), findsOneWidget);
      await pruefeBildschirm(tester, 'Ort Einkaufsladen');
      await tippe(tester, 'spiel_karte_einkaufsladen_bezahlen');
      expect(find.byKey(const Key('spiel_screen_einkaufsladen_bezahlen')),
          findsOneWidget);
      await pruefeBildschirm(tester, 'Minispiel Einkaufsladen',
          foto: 'u2-spiel-einkaufsladen-quer');

      // Fehlerfreier Einkauf (Ball, 5,50 € der Stufe 8–9, mit 5 € und 2 €
      // bezahlt, Wechselgeld geholt) → Belohnung mit Kosmo.
      await tippe(tester, 'ware_ball');
      await ziehe(tester, 'geldstueck_500', 'kasse');
      await ziehe(tester, 'geldstueck_200', 'kasse');
      await ziehe(tester, 'schublade_100', 'wechselgeld_fach');
      await ziehe(tester, 'schublade_50', 'wechselgeld_fach');
      expect(find.byKey(const Key('belohnung')), findsOneWidget,
          reason: 'Der vollständige Einkauf endet in der Belohnung.');
      await pruefeBildschirm(tester, 'Belohnung', foto: 'u2-belohnung-quer');

      // Weiter → Ort, Haus-Button → Welt.
      await tippe(tester, 'belohnung_weiter_button');
      expect(find.byKey(const Key('ort_zurueck_button')), findsOneWidget);
      await tippe(tester, 'ort_zurueck_button');
      expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);

      // Geldstadt: Ort mit Stadtszene, dann Minispiel mit Münzen und Scheinen.
      await tippe(tester, 'ort_karte_geldstadt');
      expect(find.byKey(const Key('ort_screen_geldstadt')), findsOneWidget);
      await pruefeBildschirm(tester, 'Ort Geldstadt');
      await tippe(tester, 'spiel_karte_geldstadt_sortieren');
      expect(find.byKey(const Key('spiel_screen_geldstadt_sortieren')),
          findsOneWidget);
      await pruefeBildschirm(tester, 'Minispiel Geldstadt',
          foto: 'u2-spiel-geldstadt-quer');
      await tippe(tester, 'spiel_zurueck_button');
      expect(find.byKey(const Key('ort_zurueck_button')), findsOneWidget);
      await tippe(tester, 'ort_zurueck_button');
      expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);

      // Bank mit Sparschwein, Geldsack und Münzen/Scheinen; dann Sparabenteuer.
      await tippe(tester, 'ort_karte_bank');
      expect(find.byKey(const Key('ort_screen_bank')), findsOneWidget);
      await pruefeBildschirm(tester, 'Bank', foto: 'u2-bank-quer');
      await tippe(tester, 'bank_minigame_karte');
      expect(find.byKey(const Key('spiel_screen_sparabenteuer_werfen')),
          findsOneWidget);
      await pruefeBildschirm(tester, 'Minispiel Sparabenteuer');
      await tippe(tester, 'spiel_zurueck_button');
      expect(find.byKey(const Key('ort_zurueck_button')), findsOneWidget);
      await tippe(tester, 'ort_zurueck_button');
      expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);

      // Neustart der App: der gespeicherte Charakter erscheint wieder –
      // seine Ebenen kommen erneut aus dem Bundle.
      await appStarten(tester, InMemoryPersistence(), sitzung: 1);
      await pruefeBildschirm(tester, 'Spielwelt nach Neustart');
    },
  );

  testWidgets(
    'Kind zieht in der Garderobe Hut, Kappe und Sternbrille an: die Outfit-Ebenen erscheinen auf der Figur (UI-Überholung 2, Kriterium 4)',
    (tester) async {
      alsFireHd10(tester, hochkant: true);
      final persistenz = InMemoryPersistence();
      // Fortschritt, ab dem alle drei Outfits frei sind (Hut ab Level 2,
      // Kappe ab 6, Sternbrille ab 12 Sternen).
      final stand = GameState(persistenz: persistenz, xp: 200, sterne: 12);
      await stand.charakterErstellen(
        const Character(frisur: Frisur.zipfel, gesichtsform: Gesichtsform.eckig),
      );
      await appStarten(tester, persistenz);
      expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget,
          reason: 'Mit Spielstand startet die App in der Spielwelt.');

      await tippe(tester, 'charakter_ankleiden_button');
      expect(find.byKey(const Key('ankleide_screen')), findsOneWidget);
      for (final teil in const ['hut', 'kappe', 'brille']) {
        await tippe(tester, 'outfit_karte_$teil');
        expect(find.byKey(Key('outfit_angelegt_$teil')), findsOneWidget,
            reason: '$teil ist nach dem Antippen angezogen.');
      }
      await pruefeBildschirm(tester, 'Garderobe mit allen Outfits',
          foto: 'u2-garderobe-outfits-hoch');
    },
  );

  testWidgets(
    'Kind öffnet die App mit fälliger Level-Feier: Kosmo und der gefeierte Bildschirm erscheinen (UI-Überholung 2, Kriterium 4)',
    (tester) async {
      alsFireHd10(tester, hochkant: true);
      final persistenz = InMemoryPersistence();
      final stand = GameState(
        persistenz: persistenz,
        xp: 120,
        levelAufstiegAusstehend: true,
      );
      await stand.charakterErstellen(const Character());
      await appStarten(tester, persistenz);
      expect(find.byKey(const Key('levelup_feier')), findsOneWidget,
          reason: 'Der ungefeierte Aufstieg wird in der Spielwelt gefeiert.');
      await pruefeBildschirm(tester, 'Level-Feier', foto: 'u2-level-feier-hoch');

      await tippe(tester, 'levelup_weiter');
      expect(find.byKey(const Key('levelup_feier')), findsNothing,
          reason: 'Nach „Weiter!“ ist die Feier vorbei.');
      await pruefeBildschirm(tester, 'Spielwelt');
    },
  );
}
