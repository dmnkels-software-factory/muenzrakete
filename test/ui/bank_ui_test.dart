import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show RenderBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show
        BoxDecoration,
        Container,
        LinearGradient,
        Padding,
        Rect,
        Size,
        Text;
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/ui/theme.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';

import 'helpers/spiel_oeffnen.dart';
import 'helpers/ui_checks.dart';
import '../helfer/symbol_finder.dart';

/// UI-Qualität des Bank-Screens „Sparschwein/Bank“ (UI-Überholung AP4,
/// Kriterien 12–13 der Spezifikation).
///
/// Geprüft werden die harten Layout-Regeln auf der kleinsten und größten
/// Zielauflösung (1280×800 / 1920×1200), beide im Querformat – so läuft die
/// App auf den Tablets (Issue „Spielstand sicher speichern, …“, AP7):
///
/// - jedes interaktive Element sichtbar, an seiner Mitte treffbar, ≥ 48×48 dp
///   (Zieh-Objekte als „Zieh-Objekte“ sogar ≥ 64×64 dp – Entwurf Abschnitt 4)
/// - keine zwei interaktiven Elemente überlappen sich (paarweiser Rect-Check)
/// - kein `RenderFlex overflowed` / Layout-Fehler
/// - Layout-Regel des Entwurfs: Querformat Geldsack neben Schwein –
///   Zieh-Objekt und
///   Drop-Ziel gleichzeitig sichtbar
/// - SafeArea: mit simulierten Status-/Navigationsleisten liegt kein
///   interaktives Element in den Systemstreifen
/// - Kosmo-Blase auf voller Breite (AP3); 12 dp zwischen Kopfzeile, Szene,
///   Startkarte und Kosmo-Leiste (UI-Überholung 2, Teil 2 – AP8, Kriterium 5)
///
/// Dokumentierte Ausnahmen von den 48 dp: keine.
///
/// Der Screen wird über den echten Ablauf erreicht (Spielwelt → Bank-Kachel);
/// die Bank-Aktionen (Münze einzahlen, Sparziel feiern, Minispiel starten,
/// zurück zur Spielwelt) werden einmal komplett durchgespielt (AP4-Ziel).
void main() {
  /// Interaktive Elemente der Bank. Liegt Taschengeld im Geldsack
  /// ([muenzeImSack]), ist das Zieh-Objekt Teil der Prüfung; nach einer
  /// vollständigen Einzahlung bleibt der Geldsack leer.
  Map<String, Finder> interaktiv({required bool muenzeImSack}) => {
    'Zurück zur Spielwelt': find.byKey(const Key('ort_zurueck_button')),
    'Auswahl-Karte Sparabenteuer': find.byKey(const Key('bank_minigame_karte')),
    if (muenzeImSack) 'Zieh-Objekt 2 €': find.byKey(const Key('geldsack_200')),
    'Drop-Ziel Sparschwein': find.byKey(const Key('sparschwein_einzahlen')),
    // Das Lautsprecher-Piktogramm (40 dp) liegt IN der tappbaren
    // Sprechblase – Touch-Target ist die Blase selbst, nicht das Symbol
    // (dieselbe Konvention wie im Charakter-Screen).
    'Kosmos Sprechblase': find.byKey(const Key('companion_sprechblase')),
  };

  void pruefen(WidgetTester tester, {bool muenzeImSack = true}) {
    for (final eintrag in interaktiv(muenzeImSack: muenzeImSack).entries) {
      final istZiehObjekt = eintrag.key.startsWith('Zieh-Objekt');
      pruefeInteraktiv(
        tester,
        finder: eintrag.value,
        name: eintrag.key,
        minBreite: istZiehObjekt ? AppTouch.ziehObjekt : AppTouch.min,
        minHoehe: istZiehObjekt ? AppTouch.ziehObjekt : AppTouch.min,
      );
    }
    pruefeKeineUeberlappung(
      tester,
      interaktiv: interaktiv(muenzeImSack: muenzeImSack),
    );
  }

  /// SafeArea: Kein interaktives Element darf in den simulierten System-
  /// streifen (Statusleiste oben, Navigationsleiste unten) liegen.
  void pruefeSafeArea(WidgetTester tester) {
    final logisch = tester.view.physicalSize / tester.view.devicePixelRatio;
    final padding = tester.view.padding;
    final streifen = <String, Rect>{
      'Statusleiste': Offset.zero & Size(logisch.width, padding.top),
      'Navigationsleiste':
          Offset(0, logisch.height - padding.bottom) &
          Size(logisch.width, padding.bottom),
    };
    for (final eintrag in interaktiv(muenzeImSack: true).entries) {
      final box = globaleBox(tester, eintrag.value);
      for (final s in streifen.entries) {
        final schnitt = box.intersect(s.value);
        final drin =
            !schnitt.isEmpty && schnitt.width > 0.5 && schnitt.height > 0.5;
        expect(
          drin,
          isFalse,
          reason: '${eintrag.key} liegt in der ${s.key}: $schnitt.',
        );
      }
    }
  }

  for (final variant in zielAufloesungen) {
    testWidgets('Bank: Bedienbarkeit & Layout — ${variant.name}', (
      tester,
    ) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, variant.groesse);
      await bankOeffnen(tester);

      // Mit Startgeld liegt eine Münze im Geldsack …
      expect(find.byKey(const Key('geldsack_200')), findsOneWidget);
      expect(find.byKey(const Key('geldsack_leer')), findsNothing);
      expect(
        find.text('0,00 € / 5,00 €'),
        findsOneWidget,
        reason: 'Der Kontostand startet bei null.',
      );
      pruefen(tester);

      // Layout-Regel des Entwurfs: Querformat Geldsack links vom Schwein.
      final geldsack = globaleBox(tester, find.byKey(const Key('geldsack')));
      final schwein = globaleBox(
        tester,
        find.byKey(const Key('sparschwein_einzahlen')),
      );
      expect(
        geldsack.right,
        lessThanOrEqualTo(schwein.left + 0.5),
        reason: 'Querformat: der Geldsack steht links vom Sparschwein.',
      );
      waechter.pruefen();
    });
  }

  // Kosmo-Leiste (UI-Überholung 2, Teil 2 – AP3, Kriterium 13): Im Querformat
  // füllt die Blase die Breite zwischen Kosmo und der Startkarte des
  // Minispiels.
  group('Kosmo-Sprechblase auf voller Breite (AP3, AK13)', () {
    for (final variant in zielAufloesungen) {
      testWidgets(
        'Bank: Die Blase füllt die Breite neben Kosmo bis zur Startkarte — ${variant.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          alsAufloesung(tester, variant.groesse);
          await bankOeffnen(tester);

          pruefeKosmoLeiste(
            tester,
            text: KosmoTexte.bank,
            randRechts: variant.groesse.width - AppSpacing.s16,
            rechtsDaneben: find.byKey(const Key('bank_minigame_karte')),
            abstandRechts: AppSpacing.s24,
          );
          expect(
            tester.getRect(find.byKey(const Key('bank_minigame_karte'))).right,
            closeTo(variant.groesse.width - AppSpacing.s16, 0.5),
            reason:
                'Querformat: Die Startkarte steht rechts neben der Leiste '
                'am Rand.',
          );
          pruefen(tester);
          waechter.pruefen();
        },
      );
    }
  });

  /// Simuliert Status- (32 dp) und Navigationsleiste (48 dp) wie auf dem
  /// Fire HD 10.
  void mitSystemleisten(WidgetTester tester) {
    tester.view.padding = FakeViewPadding(
      top: 32,
      bottom: 48,
      left: 0,
      right: 0,
    );
    tester.view.viewPadding = FakeViewPadding(
      top: 32,
      bottom: 48,
      left: 0,
      right: 0,
    );
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
  }

  // SafeArea mit simulierten Systemleisten (Fire HD 10: Statusleiste oben,
  // Navigationsleiste unten) in der kleinsten Querformat-Auflösung – dem
  // knappesten Fall.
  for (final variant in zielAufloesungen.where(
    (v) => v.name == 'quer_1280x800',
  )) {
    testWidgets('Bank: SafeArea mit Systemleisten — ${variant.name}', (
      tester,
    ) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, variant.groesse);
      mitSystemleisten(tester);

      await bankOeffnen(tester);
      pruefen(tester);
      pruefeSafeArea(tester);
      waechter.pruefen();
    });
  }

  // 12 dp zwischen getrennten Blöcken (UI-Überholung 2, Teil 2 – AP8,
  // Kriterium 5): Kopfzeile, Sparziel-Karte, Geldsack, Sparschwein-Karte,
  // Startkarte „Sparabenteuer“ und Kosmo-Leiste der echten Bank – auch bei
  // knappem Platz (Querformat mit Systemleisten und vollem Geldsack): Die
  // Abstände bleiben fest, die Grafiken geben den Platz her.
  group('12 dp zwischen getrennten Blöcken (AP8, AK5)', () {
    /// Die Blöcke der Bank über ihre sichtbaren Schlüssel: Kopfzeile aus
    /// Zurück-Kreis und Titel „Bank“, die drei Karten der Szene, Startkarte
    /// des Minispiels und Kosmo-Leiste. Die Sparschwein-Karte ist der
    /// Padding-Vorfahre des Drop-Ziels (Karte = Padding mit 16 dp rundum).
    Map<String, Rect> bankBloecke(WidgetTester tester) {
      final kopfzeile = tester
          .getRect(find.byKey(const Key('ort_zurueck_button')))
          .expandToInclude(tester.getRect(find.text('Bank')));
      final schweinKarte = find
          .ancestor(
            of: find.byKey(const Key('sparschwein_einzahlen')),
            matching: find.byType(Padding),
          )
          .first;
      return {
        'Kopfzeile': kopfzeile,
        'Sparziel-Karte': tester.getRect(
          find.byKey(const Key('sparziel_anzeige')),
        ),
        'Geldsack': tester.getRect(find.byKey(const Key('geldsack'))),
        'Sparschwein-Karte': tester.getRect(schweinKarte),
        'Startkarte „Sparabenteuer“': tester.getRect(
          find.byKey(const Key('bank_minigame_karte')),
        ),
        'Kosmo-Leiste': tester.getRect(find.byKey(const Key('companion'))),
      };
    }

    for (final variant in zielAufloesungen) {
      testWidgets(
        'Bank: Kopfzeile, Sparziel, Geldsack, Sparschwein, Startkarte und Kosmo-Leiste liegen mindestens 12 dp auseinander — ${variant.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          alsAufloesung(tester, variant.groesse);
          await bankOeffnen(tester);

          final bloecke = bankBloecke(tester);
          pruefeMindestAbstand(bloecke, wo: 'Bank (${variant.name})');

          // Der Issue-Fehler 8 ist behoben: Die Startkarte steht klar neben
          // der Kosmo-Blase – nie 4 dp darüber und nie in ihrer Breite.
          final karte = bloecke['Startkarte „Sparabenteuer“']!;
          final kosmo = bloecke['Kosmo-Leiste']!;
          expect(
            karte.left,
            greaterThanOrEqualTo(kosmo.right + AppSpacing.s12 - 0.5),
            reason:
                'Querformat: Die Startkarte steht rechts neben der '
                'Kosmo-Leiste.',
          );
          pruefen(tester);
          waechter.pruefen();
        },
      );
    }

    testWidgets(
      'Bank bei knappem Platz: Querformat 1280×800 mit Systemleisten und fünf Geldstücken im Sack – die Abstände bleiben mindestens 12 dp, die Szene passt unskaliert',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, const Size(1280, 800));
        // Mit Systemleisten (80 dp weniger Höhe) und dem vollen Geldsack
        // (5-€-Schein, 2 €, 50 ct, 10 ct, 5 ct) wird die Szene enger.
        mitSystemleisten(tester);
        await bankOeffnen(tester, taschengeldCent: 765);
        expect(
          find.byKey(const Key('geldsack_500')),
          findsOneWidget,
          reason: 'Der Geldsack zeigt die fünf Geldstücke.',
        );

        final bloecke = bankBloecke(tester);
        pruefeMindestAbstand(
          bloecke,
          wo: 'Bank (quer 1280×800 mit Systemleisten, voller Geldsack)',
        );

        // Die Szene ist nicht eingeschraubt (FittedBox-Skalierung 1): Das
        // Sparschwein ist auf dem Bildschirm so groß wie im Layout – die
        // Touch-Targets bleiben unverkleinert, der Platz kommt aus der
        // Grafikgröße des Sparschweins (höchstens 320 dp), nicht aus den
        // Abständen.
        final schwein = find.byKey(const Key('sparschwein_einzahlen'));
        final schweinRect = tester.getRect(schwein);
        final schweinLayout = tester.renderObject<RenderBox>(schwein).size;
        expect(
          schweinRect.width,
          closeTo(schweinLayout.width, 0.5),
          reason: 'Das Sparschwein ist auf dem Screen so groß wie im Layout.',
        );
        expect(
          schweinRect.width,
          greaterThanOrEqualTo(200 - 0.5),
          reason: 'Das Sparschwein bleibt in seiner Untergrenze (200 dp).',
        );
        expect(
          schweinRect.width,
          lessThanOrEqualTo(320 + 0.5),
          reason:
              'Das Sparschwein wächst nicht über seine Normalgröße (320 dp).',
        );
        pruefen(tester);
        waechter.pruefen();
      },
    );

    testWidgets(
      'Gegenprobe: Die Messung meldet eine Startkarte 4 dp über der Kosmo-Blase und eine Sparziel-Karte, die in den Geldsack ragt',
      (tester) async {
        Rect r(double l, double t, double w, double h) =>
            Rect.fromLTWH(l, t, w, h);
        // Die Blöcke wie am alten Bank-Screen (Issue, Fehler 8).
        final alt = abstandBefunde({
          'Kopfzeile': r(16, 12, 400, 56),
          'Sparziel-Karte': r(100, 100, 400, 104),
          'Geldsack': r(100, 200, 400, 280),
          'Sparschwein-Karte': r(100, 490, 400, 260),
          'Startkarte „Sparabenteuer“': r(300, 756, 400, 96),
          'Kosmo-Leiste': r(16, 856, 1248, 104),
        });
        expect(
          alt.any(
            (b) =>
                b.contains('Startkarte') &&
                b.contains('Kosmo-Leiste') &&
                b.contains('4.0 dp'),
          ),
          isTrue,
          reason: 'Die Messung muss die alten 4 dp melden: ${alt.join(' ')}',
        );
        expect(
          alt.any(
            (b) =>
                b.contains('Sparziel-Karte') &&
                b.contains('Geldsack') &&
                b.contains('überlappen'),
          ),
          isTrue,
          reason:
              'Die Messung muss die überlappende Szene melden: ${alt.join(' ')}',
        );
        expect(
          abstandBefunde({
            'Kopfzeile': r(16, 12, 400, 56),
            'Sparziel-Karte': r(100, 100, 400, 104),
            'Geldsack': r(100, 216, 400, 280),
            'Sparschwein-Karte': r(100, 508, 400, 260),
            'Startkarte „Sparabenteuer“': r(300, 780, 400, 96),
            'Kosmo-Leiste': r(16, 888, 1248, 104),
          }),
          isEmpty,
          reason: 'Mit 12 dp überall ist die Messung still.',
        );
      },
    );
  });

  testWidgets(
    'Bank-Aktionen: Münze einzahlen, Sparziel feiern, Minispiel starten, zurück (AK22–AK24)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, const Size(1280, 800));

      // 1) Einzahlen: Die 2-€-Münze aus dem Geldsack in das Sparschwein
      //    ziehen – Kontostand und Füllstand wachsen sofort sichtbar.
      await bankOeffnen(tester, taschengeldCent: 200, sparzielCent: 500);
      await ziehe(
        tester,
        find.byKey(const Key('geldsack_200')),
        find.byKey(const Key('sparschwein_einzahlen')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.text('2,00 € / 5,00 €'),
        findsOneWidget,
        reason: 'Der Kontostand wächst mit der Einzahlung.',
      );
      expect(
        find.byKey(const Key('geldsack_leer')),
        findsOneWidget,
        reason:
            'Ohne Taschengeld erklärt der Geldsack freundlich, was zu tun ist.',
      );
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'Kurz vor dem Ziel wird noch nicht gefeiert.',
      );
      pruefen(tester, muenzeImSack: false);

      // 2) Sparziel feiern: Erreicht genau diese Einzahlung das Ziel, erscheint
      //    die Feier als modales Overlay – nur ihr Weiter-Button ist bedienbar.
      await bankOeffnen(tester, taschengeldCent: 500, sparzielCent: 500);
      await ziehe(
        tester,
        find.byKey(const Key('geldsack_500')),
        find.byKey(const Key('sparschwein_einzahlen')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsOneWidget,
        reason: 'Das Erreichen des Sparziels wird gefeiert.',
      );
      // Die drei Sterne der Feier – die einzigen Sterne auf dem Screen: Die
      // Minispiel-Karte darunter zeigt seit dem Issue „Minispiel-Karten:
      // Schwierigkeits-Sterne sehen wie verdiente Sterne aus“ keine Sterne
      // mehr, Sterne stehen in der Bank nur für erreichte Sterne.
      expect(
        find.descendant(
          of: find.byKey(const Key('sparziel_feier')),
          matching: symbol(Symbol.stern),
        ),
        findsNWidgets(3),
      );
      pruefeInteraktiv(
        tester,
        finder: find.byKey(const Key('sparziel_feier_weiter')),
        name: 'Feier-Weiter-Button',
      );
      // Während die Feier offen ist, ist die Bank darunter blockiert.
      expect(
        find.byKey(const Key('ort_zurueck_button')).hitTestable(),
        findsNothing,
        reason: 'Die Feier verhält sich wie ein Dialog: darunter gesperrt.',
      );
      await tester.tap(find.byKey(const Key('sparziel_feier_weiter')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('sparziel_feier')), findsNothing);
      expect(
        find.text('5,00 € / 10,00 €'),
        findsOneWidget,
        reason:
            'Nach der Feier startet das nächste Ziel (Issue „Sparziel '
            'bleibt nach der Feier bei 5 €“, AP1): Der Stand 5,00 € bleibt, '
            'das Ziel steht 5,00 € darüber – nicht mehr „5,00 € / 5,00 €“.',
      );
      pruefen(tester, muenzeImSack: false);

      // 3) Minispiel starten: Die Auswahl-Karte öffnet das Sparabenteuer.
      await tester.tap(find.byKey(const Key('bank_minigame_karte')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('spiel_screen_sparabenteuer_werfen')),
        findsOneWidget,
        reason: 'Die Auswahl-Karte muss das Minispiel öffnen.',
      );

      // 4) Zurück in die Spielwelt – vom Minispiel und von der Bank.
      await tester.tap(find.byKey(const Key('spiel_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('ort_screen_bank')), findsOneWidget);
      await tester.tap(find.byKey(const Key('ort_zurueck_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('ort_screen_bank')),
        findsNothing,
        reason: 'Der Zurück-Kreis führt zurück in die Spielwelt.',
      );
      waechter.pruefen();
    },
  );

  // Issue „Sparziel bleibt nach der Feier bei 5 €“ (AP1, K1–K3): Nach der
  // Feier startet ein neues, höheres Ziel. Der Fall aus dem Issue: Das
  // Schwein liegt mit 11,40 € über dem 5,00-€-Ziel, die Feier steht aus.
  testWidgets(
    'Bank: Nach der Sparziel-Feier liegt das Ziel in 5-€-Schritten über dem '
    'Stand (11,40 € / 15,00 €), überlebt den Neustart, und das nächste '
    'Erreichen feiert wieder (Issue „Sparziel bleibt nach der Feier bei 5 €“, '
    'AP1, K1–K3)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, const Size(1280, 800));

      final persistenz = InMemoryPersistence();
      final stand = GameState(
        persistenz: persistenz,
        taschengeldCent: 400,
        sparschweinCent: 1140,
        sparzielCent: 500,
        sparzielUngefeiert: true,
      );
      await stand.charakterErstellen(const Character());
      await stand.alterSetzen(7); // mit Alter startet die App direkt (AP2)

      // Eine neue [sitzung] wirkt wie ein App-Neustart (AK32): Der Spielstand
      // wird neu aus der Persistenz geladen.
      Future<void> bankOeffnen({int sitzung = 0}) async {
        await tester.pumpWidget(
          MuenzRaketeApp(
            sound: FakeSoundService(),
            sprache: FakeSpeechService(),
            persistenz: persistenz,
            sitzung: sitzung,
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ort_screen_bank')),
          findsOneWidget,
          reason: 'Die Bank-Kachel muss die Bank öffnen.',
        );
      }

      // 1) K1: Die Feier steht aus (Ziel 5,00 € erreicht); „Juhu!“ schließt
      //    sie, und die Bank zeigt den Stand gegen das neue Ziel.
      await bankOeffnen();
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsOneWidget,
        reason: 'K1: Das erreichte Sparziel wird gefeiert.',
      );
      await tester.tap(find.byKey(const Key('sparziel_feier_weiter')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('sparziel_feier')), findsNothing);
      expect(
        find.text('11,40 € / 15,00 €'),
        findsOneWidget,
        reason:
            'K1: Nach der Feier liegt das Ziel in 5,00-€-Schritten über '
            'dem Stand (500 → 1000 → 1500) – nicht mehr „11,40 € / 5,00 €“.',
      );
      pruefen(tester, muenzeImSack: false);
      waechter.pruefen();

      // 2) K2: Das angehobene Ziel ist mit der Feier gespeichert.
      final gespeichert = await GameState.laden(persistenz);
      expect(
        gespeichert.sparzielCent,
        1500,
        reason: 'K2: Das angehobene Ziel steht im Spielstand.',
      );
      expect(
        gespeichert.sparzielUngefeiert,
        isFalse,
        reason: 'K2: Die bestätigte Feier kommt nicht wieder.',
      );

      // 3) K2: Nach einem Neustart zeigt die Bank weiterhin „11,40 € / 15,00 €“
      //    und feiert das alte Ziel nicht erneut.
      await bankOeffnen(sitzung: 1);
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'K2: Nach dem Neustart kommt die Feier nicht wieder.',
      );
      expect(
        find.text('11,40 € / 15,00 €'),
        findsOneWidget,
        reason: 'K2: Das neue Ziel überlebt den Neustart.',
      );

      // 4) K3: Zwei 2-€-Münzen bringen den Stand auf 15,40 € – die erste
      //    bleibt unter dem Ziel, die zweite überspringt es (kein exakter
      //    Treffer nötig): Die Feier erscheint wieder, danach liegt das Ziel
      //    erneut über dem Stand.
      final muenze = find.byKey(const Key('geldsack_200')).first;
      await ziehe(
        tester,
        muenze,
        find.byKey(const Key('sparschwein_einzahlen')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.text('13,40 € / 15,00 €'),
        findsOneWidget,
        reason: 'K3: 13,40 € liegen noch unter dem neuen Ziel.',
      );
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'K3: Unter dem Ziel wird nicht gefeiert.',
      );
      await ziehe(
        tester,
        muenze,
        find.byKey(const Key('sparschwein_einzahlen')),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsOneWidget,
        reason: 'K3: Das neue Ziel ist erreicht – die Feier erscheint wieder.',
      );
      await tester.tap(find.byKey(const Key('sparziel_feier_weiter')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('sparziel_feier')), findsNothing);
      expect(
        find.text('15,40 € / 20,00 €'),
        findsOneWidget,
        reason:
            'K3: Danach liegt das Ziel erneut in 5,00-€-Schritten über '
            'dem Stand.',
      );
      pruefen(tester, muenzeImSack: false);
      waechter.pruefen();
    },
  );

  // Issue „Sparziel bleibt nach der Feier bei 5 €“ (AP2, K6/K7): Alte
  // Spielstände über dem Ziel werden beim Laden angehoben. Vor AP1 ließ die
  // Feier das Ziel bei 5,00 € – so stand die Bank dauerhaft auf „11,40 € /
  // 5,00 €“. Ein schon gefeiertes Ziel hebt das Laden auf 15,00 € (K6); ein
  // noch ungefeiertes bleibt für die Feier erhalten (K7) – erst „Juhu!“
  // hebt es (AP1).
  testWidgets(
    'Bank: Ein alter Spielstand über dem Ziel (11,40 € bei 5,00 €, schon '
    'gefeiert) lädt mit Ziel 15,00 € und zeigt „11,40 € / 15,00 €“ ohne Feier, '
    'auch nach erneutem Start; mit noch ungefeiertem Ziel erscheint die Feier '
    'wie gewohnt und hebt das Ziel erst danach (Issue „Sparziel bleibt nach der '
    'Feier bei 5 €“, AP2, K6–K7)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, const Size(1280, 800));

      /// Der Fall aus dem Issue als gespeicherter Stand: 11,40 € im Schwein,
      /// Ziel 5,00 €, Charakter mit Alter 7 (direkter Start in der Spielwelt).
      Map<String, Object?> spielstand({required bool ungefeiert}) =>
          GameState(
            character: const Character(),
            alter: 7,
            taschengeldCent: 0,
            sparschweinCent: 1140,
            sparzielCent: 500,
            sparzielUngefeiert: ungefeiert,
          ).toJson();

      /// Startet die App frisch aus [persistenz] (eine neue [sitzung] wirkt
      /// wie ein App-Neustart, AK32) und öffnet die Bank.
      Future<void> bankOeffnen(
        InMemoryPersistence persistenz, {
        int sitzung = 0,
      }) async {
        await tester.pumpWidget(
          MuenzRaketeApp(
            sound: FakeSoundService(),
            sprache: FakeSpeechService(),
            persistenz: persistenz,
            sitzung: sitzung,
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const Key('ort_karte_bank')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ort_screen_bank')),
          findsOneWidget,
          reason: 'Die Bank-Kachel muss die Bank öffnen.',
        );
      }

      // 1) K6: Das Ziel war schon gefeiert (so hat die App vor AP1 jeden
      //    Stand über dem Ziel geschrieben) – beim Laden wird es auf 15,00 €
      //    angehoben, die Bank zeigt den Stand gegen das neue Ziel und feiert
      //    das alte Ziel nicht nach.
      final gefeiert = InMemoryPersistence();
      await gefeiert.save(spielstand(ungefeiert: false));
      await bankOeffnen(gefeiert);
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'K6: Das alte Ziel war gefeiert – keine nachgeholte Feier.',
      );
      expect(
        find.text('11,40 € / 15,00 €'),
        findsOneWidget,
        reason: 'K6: Das Ziel ist beim Laden auf 15,00 € angehoben – nicht '
            'mehr „11,40 € / 5,00 €“.',
      );
      pruefen(tester, muenzeImSack: false);
      waechter.pruefen();
      expect(
        (await gefeiert.load())!['sparzielCent'],
        1500,
        reason: 'K6: Die Anhebung ist mit dem Laden gesichert.',
      );

      // 2) K6: „auch nach erneutem Laden“ – Neustart, unverändert.
      await bankOeffnen(gefeiert, sitzung: 1);
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'K6: Auch nach dem Neustart kommt keine Feier.',
      );
      expect(
        find.text('11,40 € / 15,00 €'),
        findsOneWidget,
        reason: 'K6: Das angehobene Ziel überlebt den erneuten Start.',
      );

      // 3) K7: Das Ziel ist noch ungefeiert (Feier stand aus) – das Laden
      //    lässt es bei 5,00 €, die Feier erscheint wie gewohnt, und erst
      //    „Juhu!“ hebt das Ziel (AP1) auf 15,00 €.
      final offen = InMemoryPersistence();
      await offen.save(spielstand(ungefeiert: true));
      await bankOeffnen(offen);
      expect(
        (await offen.load())!['sparzielCent'],
        500,
        reason: 'K7: Das Laden hat das ungefeierte Ziel nicht angehoben.',
      );
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsOneWidget,
        reason: 'K7: Die ausstehende Feier erscheint wie gewohnt.',
      );
      await tester.tap(find.byKey(const Key('sparziel_feier_weiter')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('sparziel_feier')), findsNothing);
      expect(
        find.text('11,40 € / 15,00 €'),
        findsOneWidget,
        reason: 'K7: Danach ist das Ziel 15,00 € – wie nach jeder Feier.',
      );
      expect(
        (await offen.load())!['sparzielCent'],
        1500,
        reason: 'K7: Das neue Ziel ist gespeichert.',
      );
      pruefen(tester, muenzeImSack: false);
      waechter.pruefen();
    },
  );

  // Issue „Sparziel bleibt nach der Feier bei 5 €“ (AP3, K8): Solange die
  // Feier offen ist, zeigt die Sparziel-Zeile links nie mehr als das Ziel.
  // Vor AP3 stand da der Stand über dem Ziel („11,40 € / 5,00 €“ – das Bild
  // aus dem Issue); jetzt „5,00 € / 5,00 €“. Rechter Betrag und Balken
  // bleiben unverändert, nach „Juhu!“ zeigt die Zeile den Stand gegen das
  // neue Ziel (AP1) – die Klemme greift nicht mehr.
  testWidgets(
    'Bank: Solange die Feier offen ist, zeigt die Sparziel-Zeile links nie '
    'mehr als das Ziel („5,00 € / 5,00 €“ statt „11,40 € / 5,00 €“), der '
    'Balken bleibt voll, und nach „Juhu!“ steht „11,40 € / 15,00 €“ (Issue '
    '„Sparziel bleibt nach der Feier bei 5 €“, AP3, K8)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, const Size(1280, 800));

      /// Füllstand des Fortschrittsbalkens der Sparziel-Anzeige (Stopp des
      /// Gold-Farbbands, 0 bis 1) – die Klemme darf ihn nicht verändern.
      double balkenFuellung() {
        for (final container in tester.widgetList<Container>(
          find.descendant(
            of: find.byKey(const Key('sparziel_anzeige')),
            matching: find.byType(Container),
          ),
        )) {
          final deko = container.decoration;
          final farbverlauf = deko is BoxDecoration ? deko.gradient : null;
          if (farbverlauf is LinearGradient) return farbverlauf.stops!.first;
        }
        fail('Die Sparziel-Anzeige hat keinen Fortschrittsbalken mit Farbband.');
      }

      String sparzielZeile() => tester
          .widget<Text>(find.byKey(const Key('sparziel_betrag')))
          .data!;

      // Der Fall aus dem Issue als gespeicherter Stand: 11,40 € im Schwein,
      // Ziel 5,00 €, Feier offen; Charakter mit Alter 7 (direkter Start).
      final persistenz = InMemoryPersistence();
      await persistenz.save(
        GameState(
          character: const Character(),
          alter: 7,
          sparschweinCent: 1140,
          sparzielCent: 500,
          sparzielUngefeiert: true,
        ).toJson(),
      );
      await tester.pumpWidget(
        MuenzRaketeApp(
          sound: FakeSoundService(),
          sprache: FakeSpeechService(),
          persistenz: persistenz,
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(const Key('ort_karte_bank')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('ort_screen_bank')),
        findsOneWidget,
        reason: 'Die Bank-Kachel muss die Bank öffnen.',
      );

      // 1) K8: Die Feier steht offen; links steht höchstens das Ziel.
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsOneWidget,
        reason: 'K8: Die Feier zum erreichten Ziel steht offen.',
      );
      expect(
        sparzielZeile(),
        '5,00 € / 5,00 €',
        reason:
            'K8: Links steht nie mehr als das Ziel – der Stand (11,40 €) '
            'ist geklemmt, solange die Feier offen ist.',
      );
      expect(
        find.text('11,40 € / 5,00 €'),
        findsNothing,
        reason: 'K8: Die Anzeige aus dem Issue erscheint nicht mehr.',
      );
      expect(
        balkenFuellung(),
        1.0,
        reason: 'K8: Der Balken bleibt voll – die Klemme ändert nur links.',
      );
      // Die Klemme ist reine Anzeige: Der Spielstand trägt weiter den Stand.
      expect(
        (await persistenz.load())!['sparschweinCent'],
        1140,
        reason: 'K8: Der Stand im Schwein bleibt bei 11,40 €.',
      );
      expect(
        (await persistenz.load())!['sparzielCent'],
        500,
        reason: 'K8: Das Ziel bleibt bis „Juhu!“ bei 5,00 €.',
      );
      waechter.pruefen();

      // 2) „Juhu!“: Das Ziel steht über dem Stand (AP1), die Zeile zeigt den
      //    Stand gegen das neue Ziel, der Balken bei 76 %.
      await tester.tap(find.byKey(const Key('sparziel_feier_weiter')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('sparziel_feier')), findsNothing);
      expect(
        sparzielZeile(),
        '11,40 € / 15,00 €',
        reason:
            'K8: Nach der Feier steht der Stand gegen das neue Ziel '
            '(500 → 1000 → 1500) – nicht mehr geklemmt.',
      );
      expect(
        find.text('5,00 € / 5,00 €'),
        findsNothing,
        reason: 'K8: Der geklemmte Zustand ist mit der Feier vorbei.',
      );
      expect(
        balkenFuellung(),
        closeTo(1140 / 1500, 0.001),
        reason: 'K8: Der Balken füllt sich Richtung 15,00 € (76 %).',
      );
      pruefen(tester, muenzeImSack: false);
      waechter.pruefen();

      // 3) Neustart: keine Feier, weiter „11,40 € / 15,00 €“.
      await tester.pumpWidget(
        MuenzRaketeApp(
          sound: FakeSoundService(),
          sprache: FakeSpeechService(),
          persistenz: persistenz,
          sitzung: 1,
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(const Key('ort_karte_bank')));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'K8: Nach dem Neustart kommt die bestätigte Feier nicht wieder.',
      );
      expect(
        sparzielZeile(),
        '11,40 € / 15,00 €',
        reason: 'K8: Das neue Ziel von 15,00 € überlebt den Neustart.',
      );
    },
  );

  // K8, exakter Treffer und Stand unter dem Ziel: Die Klemme ändert nur,
  // was über dem Ziel läge. Liegt der Stand genau auf dem Ziel (Feier offen)
  // oder darunter (keine Feier), zeigt die Zeile den Stand wie bisher.
  testWidgets(
    'Bank: Die Anzeige-Klemme ändert nichts, wenn der Stand nicht über dem '
    'Ziel liegt – exakter Treffer „5,00 € / 5,00 €“ mit offener Feier, '
    'darunter „2,00 € / 5,00 €“ ohne Feier (Issue „Sparziel bleibt nach der '
    'Feier bei 5 €“, AP3, K8)',
    (tester) async {
      final waechter = LayoutWaechter();
      addTearDown(waechter.stoppen);
      alsAufloesung(tester, const Size(1280, 800));

      String sparzielZeile() => tester
          .widget<Text>(find.byKey(const Key('sparziel_betrag')))
          .data!;

      // Exakter Treffer: 5,00 € im Schwein, Ziel 5,00 €, Feier offen.
      await bankOeffnen(
        tester,
        sparschweinCent: 500,
        sparzielCent: 500,
        sparzielUngefeiert: true,
      );
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsOneWidget,
        reason: 'K8: Das genau erreichte Ziel wird gefeiert.',
      );
      expect(
        sparzielZeile(),
        '5,00 € / 5,00 €',
        reason:
            'K8: Liegt der Stand nicht über dem Ziel, zeigt die Klemme den '
            'Stand unverändert an.',
      );

      // Stand unter dem Ziel: keine Feier, die Zeile zeigt den Stand.
      await bankOeffnen(tester, sparschweinCent: 200, sparzielCent: 500);
      expect(
        find.byKey(const Key('sparziel_feier')),
        findsNothing,
        reason: 'K8: Unter dem Ziel steht keine Feier.',
      );
      expect(
        sparzielZeile(),
        '2,00 € / 5,00 €',
        reason: 'K8: Unter dem Ziel zeigt die Zeile den Stand wie bisher.',
      );
      waechter.pruefen();
    },
  );
}
